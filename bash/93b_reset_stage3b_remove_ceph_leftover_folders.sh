#!/usr/bin/env bash
set -euo pipefail

# Stage 3B reset:
# - Remove leftover Ceph local data folders after MON/MGR/OSD services are stopped.
# - Remove /etc/pve/ceph.conf if it reappears.
#
# Safety: requires exact confirmation argument.
# This does NOT remove Proxmox cluster membership.
# This does NOT remove Ceph packages.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE3B_CEPH_LEFTOVERS"

MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will remove leftover Ceph folders:"
  echo "- /var/lib/ceph/mon/ceph-*"
  echo "- /var/lib/ceph/mgr/ceph-*"
  echo "- /var/lib/ceph/osd/ceph-*"
  echo "- /etc/pve/ceph.conf if present"
  echo
  echo "It will NOT remove the Proxmox cluster."
  echo "It will NOT remove Ceph packages."
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/93b_reset_stage3b_remove_ceph_leftover_folders.sh $REQUIRED_CONFIRM"
  exit 2
fi

echo "============================================================"
echo "RESET STAGE 3B: Remove leftover Ceph folders"
echo "============================================================"

echo
echo "===== Remove shared Ceph config if present ====="
ssh root@"$MASTER_IP" "
if [ -f /etc/pve/ceph.conf ]; then
  echo 'Removing /etc/pve/ceph.conf'
  rm -f /etc/pve/ceph.conf
else
  echo 'OK: /etc/pve/ceph.conf not present'
fi
"

echo
echo "===== Remove leftover local Ceph daemon folders ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Cleaning $NAME / $IP -----"

  ssh root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Verify no active Ceph daemon services ---"
if systemctl --no-pager --type=service | grep -E 'ceph-mon|ceph-mgr|ceph-osd'; then
  echo "ERROR: Active Ceph daemon service found. Stop services before deleting folders."
  exit 1
else
  echo "OK: no active Ceph daemon services"
fi

echo "--- Stop Ceph targets again just in case ---"
systemctl stop ceph.target ceph-mon.target ceph-mgr.target ceph-osd.target 2>/dev/null || true
systemctl reset-failed 2>/dev/null || true

echo "--- Backup folder list before cleanup ---"
find /var/lib/ceph -maxdepth 3 -type d | sort || true

echo "--- Remove only daemon-specific leftover folders ---"
rm -rf /var/lib/ceph/mon/ceph-* 2>/dev/null || true
rm -rf /var/lib/ceph/mgr/ceph-* 2>/dev/null || true
rm -rf /var/lib/ceph/osd/ceph-* 2>/dev/null || true

echo "--- Folder list after cleanup ---"
find /var/lib/ceph -maxdepth 3 -type d | sort || true

echo "--- Disk check: sdb should be plain disk ---"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT | grep -E 'sdb|ceph|osd|lvm' || true
REMOTE

done

echo
echo "===== Final verification ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Verify $NAME / $IP -----"
  ssh root@"$IP" "
    hostname

    echo '--- Ceph services ---'
    systemctl --no-pager --type=service | grep -E 'ceph-mon|ceph-mgr|ceph-osd' || echo 'OK: no active Ceph daemon services'

    echo '--- ceph.conf ---'
    ls -l /etc/pve/ceph.conf 2>/dev/null || echo 'OK: /etc/pve/ceph.conf not present'

    echo '--- Leftover daemon folders ---'
    ls -d /var/lib/ceph/mon/ceph-* 2>/dev/null || true
    ls -d /var/lib/ceph/mgr/ceph-* 2>/dev/null || true
    ls -d /var/lib/ceph/osd/ceph-* 2>/dev/null || true

    echo '--- Proxmox cluster still alive ---'
    pvecm status | grep -E 'Name:|Nodes:|Quorate:' || true
  "
done

echo
echo "Stage 3B Ceph leftover cleanup completed."
