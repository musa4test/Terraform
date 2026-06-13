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

  echo "===== CEPH READINESS CHECK: $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Cluster status short ---"
pvecm status | grep -E "Name:|Nodes:|Quorate:|Expected votes|Total votes|Quorum:"

echo "--- Network interfaces ---"
ip -br addr

echo "--- Ceph network check ---"
ip -br addr | grep "172.16.10." || echo "WARNING: No 172.16.10.x Ceph IP found"

echo "--- Existing Ceph config check ---"
if [ -f /etc/pve/ceph.conf ]; then
  echo "WARNING: /etc/pve/ceph.conf already exists"
else
  echo "OK: No existing Ceph config"
fi

echo "--- Disk list ---"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT

echo "--- Empty 40G disk candidates ---"
lsblk -dn -o NAME,SIZE,TYPE | grep "40G" || echo "No 40G raw disk found"

echo "--- Done ---"
REMOTE

  echo
done

echo "Ceph readiness check completed."
