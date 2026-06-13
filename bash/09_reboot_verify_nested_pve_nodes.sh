#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "===== Rebooting nested Proxmox nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "Rebooting $NAME / $IP"
  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" "reboot" || true
done

echo
echo "Waiting 60 seconds for reboot..."
sleep 60

echo
echo "===== Verifying nodes after reboot ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "Checking $NAME / $IP"

  for TRY in {1..20}; do
    if ping -c 1 -W 2 "$IP" >/dev/null 2>&1; then
      if ssh -o BatchMode=yes -o ConnectTimeout=5 root@"$IP" "hostname && pveversion | head -1" >/tmp/h4-node-check.txt 2>/dev/null; then
        cat /tmp/h4-node-check.txt
        echo "OK: $NAME is reachable"
        break
      fi
    fi

    echo "Waiting for $NAME..."
    sleep 10

    if [ "$TRY" -eq 20 ]; then
      echo "ERROR: $NAME / $IP did not come back correctly"
      exit 1
    fi
  done

  echo
done

echo "All nested Proxmox nodes rebooted and verified."
