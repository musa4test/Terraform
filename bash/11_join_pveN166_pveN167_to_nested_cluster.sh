#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

JOIN_NODES=(
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "===== Joining pveN166 and pveN167 to nested Proxmox cluster ====="

for NODE in "${JOIN_NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "===== Checking $NAME / $IP before join ====="

  ssh -o BatchMode=yes root@"$IP" "hostname; pvecm status || true; qm list || true"

  echo
  echo "===== Joining $NAME to cluster master $MASTER_IP ====="
  echo "If asked, enter root password for pveN165 / $MASTER_IP"

  ssh -tt root@"$IP" "pvecm add $MASTER_IP --link0 $IP"

  echo
  echo "===== $NAME join command finished ====="
done

echo
echo "===== Final cluster status from pveN165 ====="
ssh root@"$MASTER_IP" "pvecm status"

echo "Join script completed."
