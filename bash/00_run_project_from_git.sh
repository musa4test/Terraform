#!/usr/bin/env bash
set -euo pipefail

# H4 Proxmox Git Project Runner
# Version: CHECK MODE ONLY
# This script does not rebuild or delete anything.
# It checks Git status, SSH access, required scripts, and planned run order.

PROJECT_DIR="/root/git_project/sayeed"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

SCRIPTS=(
  "03_prepare_repos_nested_pve_nodes.sh"
  "04_setup_ssh_keys_nested_pve_nodes.sh"
  "05_verify_nested_pve_nodes.sh"
  "07_verify_ssh_only_nested_pve_nodes.sh"
  "08_set_hosts_nested_pve_nodes.sh"
  "09_reboot_verify_nested_pve_nodes.sh"
  "10_create_nested_cluster_on_pveN165.sh"
  "11_join_pveN166_pveN167_to_nested_cluster.sh"
  "12_verify_nested_cluster_status.sh"
  "13_check_ceph_readiness_nested_cluster.sh"
  "14_set_ceph_and_cluster_network_nested_nodes.sh"
  "15_install_and_init_ceph_nested_cluster.sh"
  "16_create_ceph_mon_mgr_on_all_nested_nodes.sh"
  "17_create_ceph_osds_on_sdb_nested_nodes.sh"
  "18_create_ceph_pool_and_storage.sh"
  "19_create_ha_test_vm_on_ceph_storage.sh"
  "20_test_vm_migration_between_nested_nodes.sh"
  "21_add_vm120_to_ha_and_verify.sh"
  "22_test_ha_controlled_migration_vm120.sh"
  "23_collect_final_evidence_snapshot.sh"
  "24_ceph_dashboard_attempt_and_note.sh"
  "25_add_internal_lan_nic_to_nested_nodes.sh"
  "26_create_internal_vmbr1_inside_nested_nodes.sh"
  "27_create_lubuntu_template_vm_shell_on_ceph.sh"
)

echo "============================================================"
echo "H4 Proxmox Git Project Runner - CHECK MODE"
echo "============================================================"
echo

cd "$PROJECT_DIR"

echo "===== Git status ====="
git status
echo

echo "===== Remote repository ====="
git remote -v
echo

echo "===== SSH check for nested Proxmox nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "--- $NAME / $IP ---"
  ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new root@"$IP" \
    "hostname && echo SSH_OK" || {
      echo "ERROR: SSH failed to $NAME / $IP"
      exit 1
    }
done
echo

echo "===== Required script check ====="
MISSING=0

for SCRIPT in "${SCRIPTS[@]}"; do
  FILE="$PROJECT_DIR/bash/$SCRIPT"

  if [ -f "$FILE" ]; then
    echo "OK: $SCRIPT"
  else
    echo "MISSING: $SCRIPT"
    MISSING=1
  fi
done

echo

if [ "$MISSING" -eq 1 ]; then
  echo "ERROR: One or more required scripts are missing."
  exit 1
fi

echo "===== Planned rebuild/demo run order ====="
COUNT=1
for SCRIPT in "${SCRIPTS[@]}"; do
  printf "%02d. bash/%s\n" "$COUNT" "$SCRIPT"
  COUNT=$((COUNT + 1))
done

echo
echo "===== CHECK MODE RESULT ====="
echo "All required scripts exist."
echo "SSH to all nested nodes works."
echo "No rebuild commands were executed."
echo
echo "Next future version can add RUN mode with confirmation before each step."
