#!/usr/bin/env bash
set -euo pipefail

# Stage 2 reset:
# - Remove Proxmox RBD storage h4-ceph-rbd
# - Remove Ceph pool h4-ceph-pool
# - Destroy Ceph OSDs osd.0, osd.1, osd.2
#
# Safety: this script requires exact confirmation argument.
# It does NOT remove Ceph MON/MGR or Proxmox cluster membership.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE2_CEPH_OSDS"

MASTER_IP="10.233.203.165"
STORAGE_ID="h4-ceph-rbd"
POOL_NAME="h4-ceph-pool"

OSD_TARGETS=(
  "0:pveN165:10.233.203.165"
  "1:pveN166:10.233.203.166"
  "2:pveN167:10.233.203.167"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will remove:"
  echo "1. Proxmox RBD storage: $STORAGE_ID"
  echo "2. Ceph pool: $POOL_NAME"
  echo "3. Ceph OSDs: osd.0, osd.1, osd.2"
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/92_reset_stage2_remove_ceph_storage_pool_osds.sh $REQUIRED_CONFIRM"
  exit 2
fi

echo "============================================================"
echo "RESET STAGE 2: Remove Ceph storage, pool and OSDs"
echo "============================================================"

echo
echo "===== Before reset: Ceph and storage status ====="
ssh root@"$MASTER_IP" "
echo '--- Ceph status ---'
ceph -s || true

echo
echo '--- OSD tree ---'
ceph osd tree || true

echo
echo '--- Proxmox storage ---'
pvesm status || true

echo
echo '--- Ceph pools ---'
ceph osd pool ls detail || true
"

echo
echo "===== Remove Proxmox RBD storage if present ====="
ssh root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

STORAGE_ID="$STORAGE_ID"

if pvesm status | awk '{print \$1}' | grep -qx "\$STORAGE_ID"; then
  echo "Removing Proxmox storage: \$STORAGE_ID"
  pvesm remove "\$STORAGE_ID"
else
  echo "Storage not present: \$STORAGE_ID"
fi

echo "--- Storage after removal attempt ---"
pvesm status || true
REMOTE

echo
echo "===== Remove Ceph pool if present ====="
ssh root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

POOL_NAME="$POOL_NAME"

if ceph osd pool ls | grep -qx "\$POOL_NAME"; then
  echo "Removing Ceph pool with pveceph: \$POOL_NAME"
  pveceph pool destroy "\$POOL_NAME" --force 1 || {
    echo "pveceph pool destroy failed. Trying Ceph native pool delete."
    ceph config set mon mon_allow_pool_delete true
    ceph osd pool rm "\$POOL_NAME" "\$POOL_NAME" --yes-i-really-really-mean-it
  }
else
  echo "Pool not present: \$POOL_NAME"
fi

echo "--- Pools after removal attempt ---"
ceph osd pool ls detail || true
REMOTE

echo
echo "===== Destroy Ceph OSDs ====="

for TARGET in "${OSD_TARGETS[@]}"; do
  OSD_ID="$(echo "$TARGET" | cut -d: -f1)"
  NODE_NAME="$(echo "$TARGET" | cut -d: -f2)"
  NODE_IP="$(echo "$TARGET" | cut -d: -f3)"

  echo
  echo "----- Destroy osd.${OSD_ID} on ${NODE_NAME} / ${NODE_IP} -----"

  ssh root@"$NODE_IP" bash -s <<REMOTE
set -euo pipefail

OSD_ID="$OSD_ID"

echo "--- Hostname ---"
hostname

echo "--- OSD details before destroy ---"
pveceph osd details "\$OSD_ID" || true

echo "--- Destroy OSD ---"
if ceph osd tree | grep -q "osd.\$OSD_ID"; then
  pveceph osd destroy "\$OSD_ID" --cleanup 1 || pveceph osd destroy "\$OSD_ID"
else
  echo "osd.\$OSD_ID not found. Skipping."
fi

echo "--- OSD tree after local destroy attempt ---"
ceph osd tree || true
REMOTE

done

echo
echo "===== Final Stage 2 verification ====="
ssh root@"$MASTER_IP" "
echo '--- Ceph status ---'
ceph -s || true

echo
echo '--- OSD tree ---'
ceph osd tree || true

echo
echo '--- Proxmox storage ---'
pvesm status || true

echo
echo '--- Pools ---'
ceph osd pool ls detail || true
"

echo
echo "Stage 2 reset completed."
