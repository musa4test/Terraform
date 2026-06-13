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

  echo "===== VERIFY $NAME / $IP ====="

  ping -c 2 "$IP"

  ssh -o StrictHostKeyChecking=accept-new root@"$IP" 'bash -s' <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Proxmox version ---"
pveversion

echo "--- IP summary ---"
ip -br addr

echo "--- Repository files ---"
ls -1 /etc/apt/sources.list.d/

echo "--- Check enterprise repo disabled ---"
grep -R "enterprise.proxmox.com" /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null || echo "No enterprise repo active"

echo "--- APT update check ---"
apt update >/tmp/h4-apt-update-check.log
tail -5 /tmp/h4-apt-update-check.log

echo "--- Done on $(hostname) ---"
REMOTE

done

echo "All nested Proxmox nodes verified."
