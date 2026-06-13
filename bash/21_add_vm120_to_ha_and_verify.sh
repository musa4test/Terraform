#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
VMID="120"
HA_RESOURCE="vm:${VMID}"

echo "===== Adding VM ${VMID} to Proxmox HA ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

VMID="$VMID"
HA_RESOURCE="$HA_RESOURCE"

echo "--- Hostname ---"
hostname

echo "--- Cluster check ---"
pvecm status | grep -E "Name:|Nodes:|Quorate:"

echo "--- Ceph health check ---"
ceph -s | grep -E "health:|mon:|mgr:|osd:"

echo "--- VM config check ---"
qm config "\$VMID" | grep -E "name|scsi0|net0|memory|cores"

echo "--- VM status before HA ---"
qm status "\$VMID" || true

echo "--- Current HA config before change ---"
ha-manager config || true

echo "--- Add VM to HA resource list if missing ---"
if ha-manager config | grep -qx "\$HA_RESOURCE"; then
  echo "HA resource already exists: \$HA_RESOURCE"
  ha-manager set "\$HA_RESOURCE" --state started
else
  ha-manager add "\$HA_RESOURCE" --state started
fi

echo "--- HA config after change ---"
ha-manager config

echo "--- HA status ---"
ha-manager status

echo "--- VM status after HA ---"
qm status "\$VMID" || true

echo "VM \$VMID is now HA-managed."
REMOTE

echo "Done."
