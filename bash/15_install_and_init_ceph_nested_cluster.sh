#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
CEPH_NETWORK="172.16.10.0/24"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "===== Installing Ceph packages on all nested nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "===== Installing Ceph on $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Installing Ceph packages from no-subscription repo ---"
pveceph install --repository no-subscription

echo "--- Ceph package/version check ---"
ceph --version || true
REMOTE

done

echo
echo "===== Initializing Ceph on pveN165 ====="

ssh -o BatchMode=yes root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

echo "--- Hostname ---"
hostname

if [ -f /etc/pve/ceph.conf ]; then
  echo "Ceph config already exists. Skipping pveceph init."
else
  echo "--- Running pveceph init with network $CEPH_NETWORK ---"
  pveceph init --network "$CEPH_NETWORK"
fi

echo "--- Creating first MON on pveN165 ---"
pveceph mon create || true

echo "--- Creating first MGR on pveN165 ---"
pveceph mgr create || true

echo "--- Ceph status ---"
ceph status || true

echo "--- Ceph config ---"
cat /etc/pve/ceph.conf
REMOTE

echo
echo "Ceph install/init script completed."
