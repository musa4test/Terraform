#!/usr/bin/env bash
set -euo pipefail

VMID="120"
MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

ssh_opts=(-o BatchMode=yes -o StrictHostKeyChecking=accept-new)

ip_for_node() {
  local wanted="$1"
  for entry in "${NODES[@]}"; do
    local node="${entry%%:*}"
    local ip="${entry##*:}"
    if [[ "$node" == "$wanted" ]]; then
      echo "$ip"
      return 0
    fi
  done
  return 1
}

find_vm_node() {
  for entry in "${NODES[@]}"; do
    local node="${entry%%:*}"
    if ssh "${ssh_opts[@]}" root@"$MASTER_IP" "test -f /etc/pve/nodes/$node/qemu-server/$VMID.conf"; then
      echo "$node"
      return 0
    fi
  done
  return 1
}

show_location() {
  echo
  echo "===== VM $VMID LOCATION CHECK ====="

  local current_node
  current_node="$(find_vm_node || true)"

  if [[ -z "${current_node:-}" ]]; then
    echo "ERROR: Could not find VM $VMID config in cluster."
    exit 1
  fi

  local current_ip
  current_ip="$(ip_for_node "$current_node")"

  echo "Current owner node: $current_node / $current_ip"
  ssh "${ssh_opts[@]}" root@"$current_ip" "qm status $VMID; qm config $VMID | grep -E 'name|scsi0|net0|memory|cores'"

  echo
  echo "--- Local qm list from each node ---"
  for entry in "${NODES[@]}"; do
    local node="${entry%%:*}"
    local ip="${entry##*:}"
    echo "Node: $node / $ip"
    ssh "${ssh_opts[@]}" root@"$ip" "qm list | grep -w '$VMID' || echo 'VM $VMID not local on $node'"
  done
}

migrate_to() {
  local target_node="$1"

  local current_node
  current_node="$(find_vm_node)"

  if [[ "$current_node" == "$target_node" ]]; then
    echo
    echo "VM $VMID is already on $target_node. Skipping migration."
    show_location
    return 0
  fi

  local current_ip
  current_ip="$(ip_for_node "$current_node")"

  echo
  echo "===== Migrating VM $VMID from $current_node to $target_node ====="

  local status
  status="$(ssh "${ssh_opts[@]}" root@"$current_ip" "qm status $VMID | awk '{print \$2}'")"

  if [[ "$status" == "running" ]]; then
    ssh "${ssh_opts[@]}" root@"$current_ip" "qm migrate $VMID $target_node --online"
  else
    ssh "${ssh_opts[@]}" root@"$current_ip" "qm migrate $VMID $target_node"
  fi

  sleep 5

  local new_node
  new_node="$(find_vm_node)"

  if [[ "$new_node" != "$target_node" ]]; then
    echo "ERROR: VM $VMID expected on $target_node but found on $new_node"
    exit 1
  fi

  show_location
}

echo "===== Testing VM migration between nested Proxmox nodes ====="

echo "--- Cluster check ---"
ssh "${ssh_opts[@]}" root@"$MASTER_IP" "pvecm status | grep -E 'Name:|Nodes:|Quorate:'"

echo "--- Ceph health check ---"
ssh "${ssh_opts[@]}" root@"$MASTER_IP" "ceph -s | grep -E 'health:|mon:|mgr:|osd:'"

echo "--- Storage check ---"
ssh "${ssh_opts[@]}" root@"$MASTER_IP" "pvesm status | grep -E 'Name|h4-ceph-rbd'"

show_location

migrate_to "pveN166"
migrate_to "pveN167"
migrate_to "pveN165"

echo
echo "VM migration test completed successfully."
