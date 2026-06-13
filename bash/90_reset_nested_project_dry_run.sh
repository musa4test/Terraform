#!/usr/bin/env bash
set -euo pipefail

# DRY-RUN ONLY
# This script does not delete or change anything.
# It shows what must be removed before rebuilding from Git.

MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "============================================================"
echo "H4 Nested Proxmox Reset Plan - DRY RUN ONLY"
echo "============================================================"
echo

echo "This script will NOT delete anything."
echo "It only checks the current state and shows reset targets."
echo

echo "===== 1. Cluster status ====="
ssh root@"$MASTER_IP" "pvecm status || true"
echo

echo "===== 2. HA status/config ====="
ssh root@"$MASTER_IP" "
echo '--- HA config ---'
ha-manager config || true
echo
echo '--- HA status ---'
ha-manager status || true
"
echo

echo "===== 3. VM list on all nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "----- $NAME / $IP -----"
  ssh root@"$IP" "hostname; qm list || true"
  echo
done

echo "===== 4. Ceph status ====="
ssh root@"$MASTER_IP" "
ceph -s || true
echo
echo '--- OSD tree ---'
ceph osd tree || true
echo
echo '--- Pools ---'
ceph osd pool ls detail || true
"
echo

echo "===== 5. Proxmox storage ====="
ssh root@"$MASTER_IP" "pvesm status || true"
echo

echo "===== 6. Network state ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "----- $NAME / $IP -----"
  ssh root@"$IP" "hostname; ip -br addr | grep -E 'vmbr0|vmbr1|192.168.10|172.16.10' || true"
  echo
done

echo "============================================================"
echo "RESET TARGETS FOR NEXT SCRIPT"
echo "============================================================"
echo "Will remove later, only after confirmation:"
echo
echo "1. HA resource: vm:120"
echo "2. Test VMs/templates if present:"
echo "   - VM 120  ha-test-ceph-vm"
echo "   - VM 9000 lubuntu-cloudinit-template"
echo "3. Proxmox RBD storage: h4-ceph-rbd"
echo "4. Ceph pool: h4-ceph-pool"
echo "5. Ceph OSDs on sdb"
echo "6. Ceph MON/MGR configuration"
echo "7. Proxmox cluster membership/config"
echo
echo "This was DRY RUN only. Nothing was changed."
