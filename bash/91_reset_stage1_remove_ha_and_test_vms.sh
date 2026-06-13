#!/usr/bin/env bash
set -euo pipefail

# Stage 1 reset:
# - Remove HA resource vm:120
# - Destroy demo VMs 120 and 9000
#
# Safety: this script requires exact confirmation argument.
# It does NOT remove Ceph, OSDs, cluster, or nested Proxmox nodes.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE1_HA_VMS"

MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

TARGET_VMS=(
  "120:ha-test-ceph-vm"
  "9000:lubuntu-cloudinit-template"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will remove HA resource vm:120 and destroy VMs 120 and 9000."
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/91_reset_stage1_remove_ha_and_test_vms.sh $REQUIRED_CONFIRM"
  exit 2
fi

node_ip() {
  local wanted="$1"
  for NODE in "${NODES[@]}"; do
    local name="${NODE%%:*}"
    local ip="${NODE##*:}"
    if [ "$name" = "$wanted" ]; then
      echo "$ip"
      return 0
    fi
  done
  return 1
}

find_vm_owner_node() {
  local vmid="$1"

  ssh root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail
for NODE in pveN165 pveN166 pveN167; do
  if [ -f "/etc/pve/nodes/\$NODE/qemu-server/${vmid}.conf" ]; then
    echo "\$NODE"
    exit 0
  fi
done
exit 1
REMOTE
}

echo "============================================================"
echo "RESET STAGE 1: Remove HA resource and demo VMs"
echo "============================================================"

echo
echo "===== Before reset: HA config/status ====="
ssh root@"$MASTER_IP" "
ha-manager config || true
echo
ha-manager status || true
"

echo
echo "===== Remove HA resource vm:120 if present ====="
ssh root@"$MASTER_IP" "
if ha-manager config | grep -q '^vm:120'; then
  echo 'Disabling HA resource vm:120'
  ha-manager set vm:120 --state disabled || true
  sleep 5

  echo 'Removing HA resource vm:120'
  ha-manager remove vm:120 || true
else
  echo 'HA resource vm:120 not present'
fi

echo '--- HA config after removal attempt ---'
ha-manager config || true
"

echo
echo "===== Destroy target VMs ====="

for VM in "${TARGET_VMS[@]}"; do
  VMID="${VM%%:*}"
  VMNAME="${VM##*:}"

  echo
  echo "----- VM $VMID / $VMNAME -----"

  OWNER_NODE="$(find_vm_owner_node "$VMID" || true)"

  if [ -z "$OWNER_NODE" ]; then
    echo "VM $VMID not found in cluster. Skipping."
    continue
  fi

  OWNER_IP="$(node_ip "$OWNER_NODE")"

  echo "VM $VMID owner node: $OWNER_NODE / $OWNER_IP"

  ssh root@"$OWNER_IP" bash -s <<REMOTE
set -euo pipefail

VMID="$VMID"

echo "--- Current VM status ---"
qm status "\$VMID" || true

echo "--- Stop VM if running ---"
if qm status "\$VMID" 2>/dev/null | grep -q "status: running"; then
  qm shutdown "\$VMID" --timeout 30 || qm stop "\$VMID" --skiplock || true
fi

echo "--- Unlock VM if locked ---"
qm unlock "\$VMID" 2>/dev/null || true

echo "--- Destroy VM and its disks ---"
qm destroy "\$VMID" --purge 1 --destroy-unreferenced-disks 1 || qm destroy "\$VMID" --purge 1

echo "VM \$VMID removed."
REMOTE

done

echo
echo "===== After reset: VM list on all nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "----- $NAME / $IP -----"
  ssh root@"$IP" "hostname; qm list || true"
done

echo
echo "===== After reset: HA config/status ====="
ssh root@"$MASTER_IP" "
ha-manager config || true
echo
ha-manager status || true
"

echo
echo "Stage 1 reset completed."
