#!/usr/bin/env bash
set -euo pipefail

# Verify nested Proxmox cluster.
# This script verifies cluster health only.
# HA old timestamp is printed as information, but does not fail this step.
# HA is tested later by the HA-specific scripts.

MASTER_IP="10.233.203.165"
CLUSTER_NAME="h4nested"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "============================================================"
echo "Verify nested Proxmox cluster status"
echo "============================================================"

echo
echo "===== Master cluster status ====="
STATUS="$(ssh root@"$MASTER_IP" "pvecm status")"
echo "$STATUS"

FOUND_NAME="$(echo "$STATUS" | awk -F: '/^Name:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
FOUND_NODES="$(echo "$STATUS" | awk -F: '/^Nodes:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
FOUND_QUORATE="$(echo "$STATUS" | awk -F: '/^Quorate:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"

echo
echo "===== Parsed cluster state ====="
echo "Expected cluster: $CLUSTER_NAME"
echo "Found cluster:    ${FOUND_NAME:-EMPTY}"
echo "Expected nodes:   3"
echo "Found nodes:      ${FOUND_NODES:-EMPTY}"
echo "Expected quorum:  Yes"
echo "Found quorum:     ${FOUND_QUORATE:-EMPTY}"

if [ "$FOUND_NAME" != "$CLUSTER_NAME" ]; then
  echo "ERROR: Wrong cluster name."
  exit 1
fi

if [ "$FOUND_NODES" != "3" ]; then
  echo "ERROR: Cluster does not show 3 nodes."
  exit 1
fi

if [ "$FOUND_QUORATE" != "Yes" ]; then
  echo "ERROR: Cluster is not quorate."
  exit 1
fi

echo
echo "===== Check cluster node membership ====="
NODES_OUTPUT="$(ssh root@"$MASTER_IP" "pvecm nodes")"
echo "$NODES_OUTPUT"

for EXPECTED_NODE in pveN165 pveN166 pveN167; do
  if echo "$NODES_OUTPUT" | grep -q "$EXPECTED_NODE"; then
    echo "OK: $EXPECTED_NODE is in cluster membership"
  else
    echo "ERROR: $EXPECTED_NODE missing from cluster membership"
    exit 1
  fi
done

echo
echo "===== Check SSH, pve-cluster, corosync on all nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- $NAME / $IP -----"

  ssh root@"$IP" "
    hostname

    echo '--- SSH ---'
    echo SSH_OK

    echo '--- pve-cluster ---'
    systemctl is-active pve-cluster

    echo '--- corosync ---'
    systemctl is-active corosync

    echo '--- corosync config files ---'
    ls -l /etc/pve/corosync.conf 2>/dev/null || true
    ls -l /etc/corosync/corosync.conf 2>/dev/null || true
  "
done

echo
echo "===== HA status information only ====="
ssh root@"$MASTER_IP" "ha-manager status || true"

echo
echo "===== Storage status information only ====="
ssh root@"$MASTER_IP" "pvesm status || true"

echo
echo "===== VM list information only ====="
ssh root@"$MASTER_IP" "qm list || true"

echo
echo "OK: Nested Proxmox cluster verification passed."
