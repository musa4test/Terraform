#!/usr/bin/env bash
set -euo pipefail

# Physical s17 script
# Adds one extra NIC to each nested Proxmox VM for internal LAN usage.
# Internal LAN bridge on physical s17: vmbr1 = 192.168.1.0/24

PHYSICAL_BRIDGE="vmbr1"
NEW_NET_ID="net3"

NESTED_VMS=(
  "103:pveN165"
  "104:pveN166"
  "113:pveN167"
)

echo "===== Add internal LAN NIC to nested Proxmox VMs ====="

echo "--- Physical host ---"
hostname

echo "--- Check physical bridge ${PHYSICAL_BRIDGE} ---"
ip -br addr show "${PHYSICAL_BRIDGE}" || {
  echo "ERROR: ${PHYSICAL_BRIDGE} does not exist on physical s17."
  exit 1
}

echo
echo "--- Current nested VM network config before change ---"
for ENTRY in "${NESTED_VMS[@]}"; do
  VMID="${ENTRY%%:*}"
  NAME="${ENTRY##*:}"

  echo
  echo "===== VM ${VMID} / ${NAME} before ====="
  qm status "${VMID}" || true
  qm config "${VMID}" | grep -E "name|net[0-9]" || true
done

echo
echo "===== Adding ${NEW_NET_ID} on ${PHYSICAL_BRIDGE} ====="

for ENTRY in "${NESTED_VMS[@]}"; do
  VMID="${ENTRY%%:*}"
  NAME="${ENTRY##*:}"

  echo
  echo "===== Processing VM ${VMID} / ${NAME} ====="

  if qm config "${VMID}" | grep -q "^${NEW_NET_ID}:"; then
    echo "${NEW_NET_ID} already exists on VM ${VMID}. No change."
  else
    echo "Adding ${NEW_NET_ID} to VM ${VMID}"
    qm set "${VMID}" --"${NEW_NET_ID}" virtio,bridge="${PHYSICAL_BRIDGE}",firewall=0
  fi

  echo "--- VM ${VMID} network config after change ---"
  qm config "${VMID}" | grep -E "name|net[0-9]" || true
done

echo
echo "===== IMPORTANT NEXT STEP ====="
echo "If the new NIC does not appear inside pveN165/pveN166/pveN167,"
echo "reboot the nested nodes one by one, not all at the same time."
echo
echo "After this, run script 26 to create vmbr1 inside nested nodes."
