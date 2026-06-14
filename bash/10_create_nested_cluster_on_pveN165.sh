#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
CLUSTER_NAME="h4nested"

echo "===== Creating Proxmox cluster on pveN165 ====="

ssh root@"$MASTER_IP" bash -s -- "$CLUSTER_NAME" "$MASTER_IP" <<'REMOTE'
set -euo pipefail

CLUSTER_NAME="$1"
MASTER_IP="$2"

echo "--- Current hostname ---"
hostname

echo "--- Checking existing cluster ---"
if [ -f /etc/pve/corosync.conf ] || [ -f /etc/corosync/corosync.conf ]; then
  echo "Cluster config already exists."

  STATUS="$(pvecm status 2>/dev/null || true)"
  echo "$STATUS"

  FOUND_NAME="$(echo "$STATUS" | awk -F: '/^Name:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
  FOUND_QUORATE="$(echo "$STATUS" | awk -F: '/^Quorate:/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"

  echo "--- Parsed cluster state ---"
  echo "Expected name: $CLUSTER_NAME"
  echo "Found name:    ${FOUND_NAME:-EMPTY}"
  echo "Quorate:       ${FOUND_QUORATE:-EMPTY}"

  if [ "$FOUND_NAME" = "$CLUSTER_NAME" ] && [ "$FOUND_QUORATE" = "Yes" ]; then
    echo "OK: Cluster $CLUSTER_NAME already exists and is quorate."
    echo "Cluster create step is already complete. Continuing safely."
    exit 0
  fi

  echo "ERROR: Cluster config exists, but it is not the expected healthy cluster."
  exit 1
fi

echo "--- Creating cluster: $CLUSTER_NAME ---"
pvecm create "$CLUSTER_NAME" --link0 "$MASTER_IP"

echo "--- Wait for cluster service ---"
sleep 5

echo "--- Cluster status ---"
pvecm status

echo "Cluster created on pveN165."
REMOTE
