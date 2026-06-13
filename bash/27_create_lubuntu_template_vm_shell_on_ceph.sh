#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

VMID="9000"
VMNAME="lubuntu-cloudinit-template"
STORAGE_ID="h4-ceph-rbd"
BRIDGE="vmbr1"

ISO_NAME="lubuntu-24.04.4-desktop-amd64.iso"
ISO_URL="https://cdimage.ubuntu.com/lubuntu/releases/24.04/release/lubuntu-24.04.4-desktop-amd64.iso"
ISO_PATH="/var/lib/vz/template/iso/${ISO_NAME}"

echo "===== Create Lubuntu template VM shell on Ceph ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

VMID="$VMID"
VMNAME="$VMNAME"
STORAGE_ID="$STORAGE_ID"
BRIDGE="$BRIDGE"
ISO_NAME="$ISO_NAME"
ISO_URL="$ISO_URL"
ISO_PATH="$ISO_PATH"

echo "--- Hostname ---"
hostname

echo "--- Check Ceph storage ---"
pvesm status | grep -E "Name|\$STORAGE_ID"

echo "--- Check internal bridge ---"
ip -br addr show "\$BRIDGE"

echo "--- Prepare ISO folder ---"
mkdir -p /var/lib/vz/template/iso

echo "--- Download Lubuntu ISO if missing ---"
if [ -f "\$ISO_PATH" ]; then
  echo "ISO already exists: \$ISO_PATH"
else
  echo "Downloading: \$ISO_URL"
  wget -O "\$ISO_PATH" "\$ISO_URL"
fi

echo "--- ISO file check ---"
ls -lh "\$ISO_PATH"

echo "--- Check VMID ---"
if qm status "\$VMID" >/dev/null 2>&1; then
  echo "ERROR: VMID \$VMID already exists. Stop here to avoid overwriting."
  qm config "\$VMID" || true
  exit 1
fi

echo "--- Create VM shell ---"
qm create "\$VMID" \
  --name "\$VMNAME" \
  --memory 4096 \
  --cores 2 \
  --cpu host \
  --net0 virtio,bridge="\$BRIDGE",firewall=0 \
  --scsihw virtio-scsi-single \
  --scsi0 "\$STORAGE_ID:40" \
  --ide2 "local:iso/\$ISO_NAME,media=cdrom" \
  --boot order=ide2\\;scsi0 \
  --ostype l26 \
  --agent enabled=1 \
  --tablet 1 \
  --onboot 0

echo "--- VM config ---"
qm config "\$VMID"

echo
echo "VM shell created."
echo "Next manual step:"
echo "1. Open Proxmox GUI: https://10.233.203.165:8006"
echo "2. Go to VM \$VMID"
echo "3. Console"
echo "4. Start VM"
echo "5. Install Lubuntu normally"
echo "6. After install, shutdown VM"
REMOTE

echo "Done."
