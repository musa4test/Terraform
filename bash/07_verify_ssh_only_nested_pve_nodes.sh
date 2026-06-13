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

  echo "===== SSH TEST: $NAME / $IP ====="
  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" "hostname && echo SSH_OK"
done

echo "Passwordless SSH is working on all nested Proxmox nodes."
