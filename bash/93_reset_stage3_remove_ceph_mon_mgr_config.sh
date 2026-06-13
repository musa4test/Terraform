#!/usr/bin/env bash
set -euo pipefail

# Stage 3 reset:
# - Remove Ceph MGR daemons
# - Remove Ceph MON daemons
# - Stop leftover Ceph services
# - Remove /etc/pve/ceph.conf if safe
#
# Safety: requires exact confirmation argument.
# This does NOT remove Proxmox cluster membership.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE3_CEPH_MON_MGR"

MASTER_IP="10.233.203.165"

NODES=(
  "pveN167:10.233.203.167"
  "pveN166:10.233.203.166"
  "pveN165:10.233.203.165"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will remove Ceph MON/MGR services and Ceph config."
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/93_reset_stage3_remove_ceph_mon_mgr_config.sh $REQUIRED_CONFIRM"
  exit 2
fi

echo "============================================================"
echo "RESET STAGE 3: Remove Ceph MON/MGR and config"
echo "============================================================"

echo
echo "===== Before: Ceph state ====="
ssh root@"$MASTER_IP" "
ceph -s || true
echo
pveceph status || true
echo
ceph mon dump || true
echo
ceph mgr stat || true
"

echo
echo "===== Remove Ceph MGR daemons ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Remove MGR $NAME / $IP -----"
  ssh root@"$IP" bash -s <<REMOTE
set -euo pipefail
NAME="$NAME"

echo "--- Hostname ---"
hostname

echo "--- Destroy MGR if present ---"
if systemctl list-units --type=service --all | grep -q "ceph-mgr@\$NAME.service"; then
  pveceph mgr destroy "\$NAME" || true
else
  echo "MGR service not found for \$NAME"
fi

echo "--- Stop/disable leftover MGR service ---"
systemctl stop "ceph-mgr@\$NAME" 2>/dev/null || true
systemctl disable "ceph-mgr@\$NAME" 2>/dev/null || true
REMOTE
done

echo
echo "===== Remove Ceph MON daemons ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Remove MON $NAME / $IP -----"
  ssh root@"$IP" bash -s <<REMOTE
set -euo pipefail
NAME="$NAME"

echo "--- Hostname ---"
hostname

echo "--- Destroy MON if present ---"
if systemctl list-units --type=service --all | grep -q "ceph-mon@\$NAME.service"; then
  pveceph mon destroy "\$NAME" || true
else
  echo "MON service not found for \$NAME"
fi

echo "--- Stop/disable leftover MON service ---"
systemctl stop "ceph-mon@\$NAME" 2>/dev/null || true
systemctl disable "ceph-mon@\$NAME" 2>/dev/null || true
REMOTE
done

echo
echo "===== Stop remaining Ceph targets/services on all nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Cleanup services on $NAME / $IP -----"
  ssh root@"$IP" "
    hostname
    systemctl stop ceph.target ceph-mon.target ceph-mgr.target ceph-osd.target 2>/dev/null || true
    systemctl reset-failed 2>/dev/null || true
    systemctl --no-pager --type=service | grep -E 'ceph-mon|ceph-mgr|ceph-osd' || echo 'OK: no active Ceph daemon services'
  "
done

echo
echo "===== Remove Ceph config from /etc/pve if present ====="
ssh root@"$MASTER_IP" "
if [ -f /etc/pve/ceph.conf ]; then
  echo 'Removing /etc/pve/ceph.conf'
  rm -f /etc/pve/ceph.conf
else
  echo '/etc/pve/ceph.conf already removed'
fi
"

echo
echo "===== Final Stage 3 verification ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Verify $NAME / $IP -----"
  ssh root@"$IP" "
    hostname
    echo '--- Ceph services ---'
    systemctl --no-pager --type=service | grep -E 'ceph-mon|ceph-mgr|ceph-osd' || echo 'OK: no active Ceph daemon services'

    echo '--- Ceph config ---'
    ls -l /etc/pve/ceph.conf 2>/dev/null || echo 'OK: /etc/pve/ceph.conf not present'

    echo '--- Ceph data folders ---'
    ls -d /var/lib/ceph/mon/* 2>/dev/null || true
    ls -d /var/lib/ceph/mgr/* 2>/dev/null || true
    ls -d /var/lib/ceph/osd/* 2>/dev/null || true
  "
done

echo
echo "Stage 3 Ceph MON/MGR/config reset completed."
