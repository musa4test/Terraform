#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

POOL_NAME="h4-ceph-pool"
STORAGE_ID="h4-ceph-rbd"

echo "===== Creating Ceph pool and Proxmox RBD storage ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

POOL_NAME="$POOL_NAME"
STORAGE_ID="$STORAGE_ID"

echo "--- Hostname ---"
hostname

echo "--- Ceph status before pool ---"
ceph -s

echo "--- Existing pools ---"
ceph osd pool ls || true

if ceph osd pool ls | grep -qx "\$POOL_NAME"; then
  echo "Pool already exists: \$POOL_NAME"
else
  echo "--- Creating Ceph pool: \$POOL_NAME ---"
  pveceph pool create "\$POOL_NAME" --size 3 --min_size 2 --pg_num 32
fi

echo "--- Enable RBD application on pool ---"
ceph osd pool application enable "\$POOL_NAME" rbd || true

echo "--- Existing Proxmox storage ---"
pvesm status || true

if pvesm status | awk '{print \$1}' | grep -qx "\$STORAGE_ID"; then
  echo "Storage already exists: \$STORAGE_ID"
else
  echo "--- Adding Proxmox RBD storage: \$STORAGE_ID ---"
  pvesm add rbd "\$STORAGE_ID" \
    --pool "\$POOL_NAME" \
    --content images,rootdir \
    --krbd 0
fi

echo "--- Final Ceph status ---"
ceph -s

echo "--- Final OSD tree ---"
ceph osd tree

echo "--- Final Proxmox storage status ---"
pvesm status

echo "Ceph pool and Proxmox storage setup completed."
REMOTE

echo "Done."
