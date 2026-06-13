#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "===== CLUSTER STATUS FROM $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- pvecm status ---"
pvecm status

echo "--- pvecm nodes ---"
pvecm nodes

echo "--- Corosync config check ---"
test -f /etc/pve/corosync.conf && echo "corosync.conf exists"

echo "--- Done ---"
REMOTE

  echo
done

echo "Nested Proxmox cluster verification completed."
