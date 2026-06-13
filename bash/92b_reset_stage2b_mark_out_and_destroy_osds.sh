#!/usr/bin/env bash
set -euo pipefail

# Stage 2B reset:
# - Mark Ceph OSDs out
# - Stop Ceph OSD services
# - Destroy OSDs cleanly
#
# Safety: requires exact confirmation argument.
# This does NOT remove Ceph MON/MGR or Proxmox cluster membership.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE2B_DESTROY_OSDS"

MASTER_IP="10.233.203.165"

OSD_TARGETS=(
  "0:pveN165:10.233.203.165"
  "1:pveN166:10.233.203.166"
  "2:pveN167:10.233.203.167"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will mark out and destroy:"
  echo "osd.0, osd.1, osd.2"
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/92b_reset_stage2b_mark_out_and_destroy_osds.sh $REQUIRED_CONFIRM"
  exit 2
fi

echo "============================================================"
echo "RESET STAGE 2B: Mark out and destroy Ceph OSDs"
echo "============================================================"

echo
echo "===== Before: Ceph state ====="
ssh root@"$MASTER_IP" "
ceph -s || true
echo
ceph osd tree || true
echo
ceph osd dump | grep '^osd' || true
"

echo
echo "===== Mark OSDs OUT from Ceph cluster ====="
ssh root@"$MASTER_IP" "
ceph osd out 0 || true
ceph osd out 1 || true
ceph osd out 2 || true
sleep 10
ceph osd tree || true
ceph osd dump | grep '^osd' || true
"

echo
echo "===== Stop and destroy OSDs on owner nodes ====="

for TARGET in "${OSD_TARGETS[@]}"; do
  OSD_ID="$(echo "$TARGET" | cut -d: -f1)"
  NODE_NAME="$(echo "$TARGET" | cut -d: -f2)"
  NODE_IP="$(echo "$TARGET" | cut -d: -f3)"

  echo
  echo "----- osd.${OSD_ID} on ${NODE_NAME} / ${NODE_IP} -----"

  ssh root@"$NODE_IP" bash -s <<REMOTE
set -euo pipefail

OSD_ID="$OSD_ID"

echo "--- Hostname ---"
hostname

echo "--- Stop OSD service if present ---"
systemctl stop "ceph-osd@\$OSD_ID" 2>/dev/null || true
systemctl disable "ceph-osd@\$OSD_ID" 2>/dev/null || true

echo "--- Destroy OSD with Proxmox pveceph ---"
if ceph osd tree | grep -q "osd.\$OSD_ID"; then
  pveceph osd destroy "\$OSD_ID" --cleanup 1 || pveceph osd destroy "\$OSD_ID" || true
else
  echo "osd.\$OSD_ID not found in tree. Skipping pveceph destroy."
fi

echo "--- Local OSD directory check ---"
ls -ld "/var/lib/ceph/osd/ceph-\$OSD_ID" 2>/dev/null || echo "OSD directory removed or not present"

echo "--- Local disk/LVM check ---"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT | grep -E 'sdb|ceph|osd|lvm' || true
REMOTE

done

echo
echo "===== Final OSD verification ====="
ssh root@"$MASTER_IP" "
ceph -s || true
echo
ceph osd stat || true
echo
ceph osd tree || true
echo
ceph osd dump | grep '^osd' || true
echo
pvesm status || true
"

echo
echo "Stage 2B OSD cleanup completed."
