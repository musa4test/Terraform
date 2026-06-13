#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

MASTER_IP="10.233.203.165"

echo "===== Creating Ceph MON and MGR on all nested nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "===== Processing $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Ceph IP check ---"
ip -br addr | grep "172.16.10." || {
  echo "ERROR: Ceph network IP missing"
  exit 1
}

echo "--- Create MON if possible ---"
pveceph mon create || echo "MON may already exist on this node"

echo "--- Create MGR if possible ---"
pveceph mgr create || echo "MGR may already exist on this node"

echo "--- Local Ceph services ---"
systemctl --no-pager --type=service | grep -E "ceph-mon|ceph-mgr" || true
REMOTE

done

echo
echo "===== Final Ceph status from pveN165 ====="
ssh -o BatchMode=yes root@"$MASTER_IP" "
ceph -s
echo
ceph mon stat
echo
ceph mgr stat
"

echo "Ceph MON/MGR setup completed."
