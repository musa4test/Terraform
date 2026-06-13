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

  echo "===== Setting hostname and hosts file on $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<REMOTE
set -euo pipefail

hostnamectl set-hostname "$NAME"

cp /etc/hosts /root/hosts.backup-before-h4-cluster-\$(date +%Y%m%d-%H%M%S)

cat > /etc/hosts <<'HOSTS'
127.0.0.1 localhost.localdomain localhost
10.233.203.165 pveN165.local pveN165
10.233.203.166 pveN166.local pveN166
10.233.203.167 pveN167.local pveN167
HOSTS

echo "--- hostname ---"
hostname

echo "--- /etc/hosts ---"
cat /etc/hosts
REMOTE

done

echo "Hostnames and hosts files updated."
echo "Next step: reboot all 3 nested Proxmox nodes."
