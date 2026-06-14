#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
CLUSTER_NAME="h4nested"

echo "===== Creating Proxmox cluster on pveN165 ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

echo "--- Current hostname ---"
hostname

echo "--- Checking existing cluster ---"
if [ -f /etc/pve/corosync.conf ]; then
  echo "ERROR: Cluster config already exists. Stop."
  pvecm status || true
  exit 1
fi

echo "--- Creating cluster: $CLUSTER_NAME ---"
pvecm create "$CLUSTER_NAME" --link0 "$MASTER_IP"

echo "--- Cluster status ---"
sleep 2
pvecm status || echo "Note: pvecm status reported an error, but cluster creation may have succeeded. Check verification output."

echo "Cluster created on pveN165."
REMOTE

echo "Done."
