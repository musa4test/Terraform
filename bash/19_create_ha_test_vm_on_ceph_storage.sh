#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

VMID="120"
VMNAME="ha-test-ceph-vm"
STORAGE_ID="h4-ceph-rbd"
BRIDGE="vmbr0"

echo "===== Creating HA test VM on Ceph shared storage ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

VMID="$VMID"
VMNAME="$VMNAME"
STORAGE_ID="$STORAGE_ID"
BRIDGE="$BRIDGE"

echo "--- Hostname ---"
hostname

echo "--- Check cluster ---"
pvecm status | grep -E "Name:|Nodes:|Quorate:"

echo "--- Check Ceph storage ---"
pvesm status | grep -E "Name|$STORAGE_ID"

echo "--- Check if VMID already exists ---"
if qm status "\$VMID" >/dev/null 2>&1; then
  echo "VM \$VMID already exists. Showing config only."
  qm config "\$VMID"
else
  echo "--- Creating VM \$VMID on Ceph storage ---"
  qm create "\$VMID" \
    --name "\$VMNAME" \
    --memory 512 \
    --cores 1 \
    --cpu host \
    --net0 virtio,bridge="\$BRIDGE",firewall=0 \
    --scsihw virtio-scsi-single \
    --scsi0 "\$STORAGE_ID:4" \
    --boot order=scsi0 \
    --ostype l26 \
    --agent enabled=0 \
    --onboot 0
fi

echo "--- VM config ---"
qm config "\$VMID"

echo "--- Start VM for test ---"
qm start "\$VMID" || true
sleep 5

echo "--- VM status ---"
qm status "\$VMID"

echo "--- Cluster VM list ---"
qm list

echo "HA test VM creation completed."
REMOTE

echo "Done."
