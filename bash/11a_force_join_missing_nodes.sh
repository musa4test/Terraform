#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
CLUSTER_NAME="h4nested"

JOIN_NODES=(
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "============================================================"
echo "Force join missing nested Proxmox nodes"
echo "============================================================"

echo
echo "===== Master cluster status before join ====="
ssh root@"$MASTER_IP" "
hostname
pvecm status || true
pvecm nodes || true
"

for NODE in "${JOIN_NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "============================================================"
  echo "JOIN CHECK: $NAME / $IP"
  echo "============================================================"

  echo "----- Check if $NAME already has cluster config -----"
  if ssh root@"$IP" "test -f /etc/pve/corosync.conf || test -f /etc/corosync/corosync.conf"; then
    echo "OK: $NAME already has cluster config. Skipping join."
    ssh root@"$IP" "pvecm status || true"
    continue
  fi

  echo "----- Clean possible old join leftovers on $NAME -----"
  ssh root@"$IP" "
    hostname
    systemctl stop corosync 2>/dev/null || true
    rm -f /etc/corosync/corosync.conf
    rm -f /etc/pve/corosync.conf 2>/dev/null || true
    systemctl restart pve-cluster
    sleep 3
    systemctl is-active pve-cluster
  "

  echo "----- Join $NAME to master cluster $MASTER_IP -----"
  echo "If it asks for password, use: Passw0rd"
  ssh -tt root@"$IP" "pvecm add $MASTER_IP --link0 $IP"

  echo "----- Verify $NAME after join -----"
  ssh root@"$IP" "
    hostname
    pvecm status || true
    systemctl is-active corosync || true
  "
done

echo
echo "===== Wait 20 seconds for cluster membership ====="
sleep 20

echo
echo "===== Final cluster status from master ====="
ssh root@"$MASTER_IP" "
pvecm status
echo
pvecm nodes
"

echo
echo "Force join script completed."
