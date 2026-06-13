#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

SSH_KEY="/root/.ssh/id_rsa"
SSH_PUB="/root/.ssh/id_rsa.pub"

if [ ! -f "$SSH_KEY" ] || [ ! -f "$SSH_PUB" ]; then
  echo "SSH key not found. Creating root SSH key on s17..."
  ssh-keygen -t rsa -b 4096 -f "$SSH_KEY" -N ""
fi

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "===== Copying SSH key to $NAME / $IP ====="

  ssh-copy-id -o StrictHostKeyChecking=accept-new -i "$SSH_PUB" root@"$IP"

  echo "Testing passwordless SSH to $NAME..."
  ssh -o BatchMode=yes root@"$IP" "hostname && echo SSH_OK"
done

echo "SSH key setup completed for all nested Proxmox nodes."
