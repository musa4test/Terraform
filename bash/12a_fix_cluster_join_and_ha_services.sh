#!/usr/bin/env bash
set -euo pipefail

# Fix after cluster join:
# - Detect if pveN166/pveN167 are not joined
# - Run join script only if needed
# - Restart/refresh Corosync and HA services
# - Wait for 3-node quorum

PROJECT_DIR="/root/git_project/sayeed"
MASTER_IP="10.233.203.165"
CLUSTER_NAME="h4nested"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

cd "$PROJECT_DIR"

echo "============================================================"
echo "Fix cluster join and HA service state"
echo "============================================================"

echo
echo "===== Check current cluster state on master ====="
ssh root@"$MASTER_IP" "
hostname
pvecm status || true
pvecm nodes || true
"

NEED_JOIN="no"

echo
echo "===== Check if all nodes have corosync config ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- $NAME / $IP -----"

  if ssh root@"$IP" "test -f /etc/pve/corosync.conf || test -f /etc/corosync/corosync.conf"; then
    echo "OK: $NAME has cluster config"
  else
    echo "MISSING: $NAME has no cluster config"
    if [ "$NAME" != "pveN165" ]; then
      NEED_JOIN="yes"
    fi
  fi
done

echo
echo "===== Check node count from master ====="
NODE_COUNT="$(ssh root@"$MASTER_IP" "pvecm status 2>/dev/null | awk -F: '/^Nodes:/ {gsub(/^[ \t]+|[ \t]+$/, \"\", \$2); print \$2; exit}'" || true)"
echo "Node count seen by master: ${NODE_COUNT:-EMPTY}"

if [ "${NODE_COUNT:-0}" != "3" ]; then
  NEED_JOIN="yes"
fi

if [ "$NEED_JOIN" = "yes" ]; then
  echo
  echo "===== Cluster is not 3 nodes yet. Running join script ====="
  bash "$PROJECT_DIR/bash/11_join_pveN166_pveN167_to_nested_cluster.sh"
else
  echo
  echo "OK: Join step looks already completed."
fi

echo
echo "===== Restart/refresh cluster and HA services ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Refresh $NAME / $IP -----"

  ssh root@"$IP" "
    hostname

    echo '--- Restart pve-cluster ---'
    systemctl restart pve-cluster

    echo '--- Restart corosync only if config exists ---'
    if [ -f /etc/corosync/corosync.conf ] || [ -f /etc/pve/corosync.conf ]; then
      systemctl restart corosync || true
    else
      echo 'No corosync config on this node'
    fi

    echo '--- Restart Proxmox daemons ---'
    systemctl restart pvedaemon pveproxy || true

    echo '--- Restart HA services ---'
    systemctl restart pve-ha-lrm || true
    systemctl restart pve-ha-crm || true

    echo '--- Service states ---'
    echo -n 'pve-cluster: '; systemctl is-active pve-cluster || true
    echo -n 'corosync: '; systemctl is-active corosync || true
    echo -n 'pve-ha-lrm: '; systemctl is-active pve-ha-lrm || true
    echo -n 'pve-ha-crm: '; systemctl is-active pve-ha-crm || true
  "
done

echo
echo "===== Wait for 3-node quorum ====="
for TRY in {1..30}; do
  echo "Try $TRY/30"

  STATUS="$(ssh root@"$MASTER_IP" "pvecm status 2>/dev/null || true")"
  echo "$STATUS" | grep -E 'Name:|Nodes:|Quorate:' || true

  FOUND_NAME="$(echo "$STATUS" | awk -F: '/^Name:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
  FOUND_NODES="$(echo "$STATUS" | awk -F: '/^Nodes:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
  FOUND_QUORATE="$(echo "$STATUS" | awk -F: '/^Quorate:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"

  if [ "$FOUND_NAME" = "$CLUSTER_NAME" ] && [ "$FOUND_NODES" = "3" ] && [ "$FOUND_QUORATE" = "Yes" ]; then
    echo "OK: Cluster is 3 nodes and quorate."
    break
  fi

  sleep 5
done

echo
echo "===== Final cluster and HA status ====="
ssh root@"$MASTER_IP" "
pvecm status
echo
pvecm nodes
echo
ha-manager status || true
"

echo
echo "Cluster join and HA service refresh completed."
