#!/usr/bin/env bash
set -euo pipefail

# H4 Full Rebuild Runner
# Purpose:
# - Run rebuild scripts step by step
# - Pause before each step
# - Verify after each step
# - Save logs
#
# Usage:
#   ./bash/02_run_full_rebuild_with_pause.sh check
#   ./bash/02_run_full_rebuild_with_pause.sh run
#   ./bash/02_run_full_rebuild_with_pause.sh run --yes
#   START_AT=16 ./bash/02_run_full_rebuild_with_pause.sh run

PROJECT_DIR="/root/git_project/sayeed"
LOG_DIR="$PROJECT_DIR/run_logs"
RUN_ID="$(date +%Y%m%d_%H%M%S)"

MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

STEPS=(
  "03_prepare_repos_nested_pve_nodes.sh|Prepare repositories on nested Proxmox nodes"
  "04_setup_ssh_keys_nested_pve_nodes.sh|Setup SSH keys"
  "05_verify_nested_pve_nodes.sh|Verify nested Proxmox nodes"
  "07_verify_ssh_only_nested_pve_nodes.sh|Verify passwordless SSH"
  "08_set_hosts_nested_pve_nodes.sh|Set hosts file entries"
  "09_reboot_verify_nested_pve_nodes.sh|Reboot and verify nodes"
  "10_create_nested_cluster_on_pveN165.sh|Create Proxmox cluster on pveN165"
  "11_join_pveN166_pveN167_to_nested_cluster.sh|Join pveN166 and pveN167"
  "12_verify_nested_cluster_status.sh|Verify cluster status"
  "13_check_ceph_readiness_nested_cluster.sh|Check Ceph readiness"
  "14_set_ceph_and_cluster_network_nested_nodes.sh|Set Ceph and cluster networks"
  "15_install_and_init_ceph_nested_cluster.sh|Install and initialize Ceph"
  "16_create_ceph_mon_mgr_on_all_nested_nodes.sh|Create Ceph MON and MGR"
  "17a_fix_ceph_bootstrap_osd_keyring.sh|Fix Ceph bootstrap OSD keyring before OSD creation"
  "17_create_ceph_osds_on_sdb_nested_nodes.sh|Create Ceph OSDs"
  "18_create_ceph_pool_and_storage.sh|Create Ceph pool and RBD storage"
  "19_create_ha_test_vm_on_ceph_storage.sh|Create HA test VM on Ceph"
  "20_test_vm_migration_between_nested_nodes.sh|Test VM migration"
  "21_add_vm120_to_ha_and_verify.sh|Add VM 120 to HA"
  "22_test_ha_controlled_migration_vm120.sh|Test HA controlled migration"
  "23_collect_final_evidence_snapshot.sh|Collect final evidence"
  "24_ceph_dashboard_attempt_and_note.sh|Show Ceph Dashboard note/limitation"
  "25_add_internal_lan_nic_to_nested_nodes.sh|Add/check internal LAN NIC"
  "26_create_internal_vmbr1_inside_nested_nodes.sh|Create/check internal vmbr1"
  "27_create_lubuntu_template_vm_shell_on_ceph.sh|Create Lubuntu template VM shell"
)

ACTION="${1:-check}"
AUTO_YES="${2:-}"

# Resume support:
# START_AT=1 means start from the beginning.
# Example:
#   START_AT=16 ./bash/02_run_full_rebuild_with_pause.sh run
START_AT="${START_AT:-1}"

if ! [[ "$START_AT" =~ ^[0-9]+$ ]]; then
  echo "ERROR: START_AT must be a number."
  exit 1
fi

mkdir -p "$LOG_DIR"
cd "$PROJECT_DIR"

pause_before_step() {
  local step_no="$1"
  local script="$2"
  local desc="$3"

  if [ "$AUTO_YES" = "--yes" ]; then
    return 0
  fi

  echo
  echo "============================================================"
  echo "NEXT STEP $step_no"
  echo "Script: bash/$script"
  echo "Task:   $desc"
  echo "============================================================"
  echo "Press ENTER to run, type s to skip, or type q to quit."
  read -r ANSWER

  case "$ANSWER" in
    q|Q)
      echo "Stopped by user."
      exit 0
      ;;
    s|S)
      return 10
      ;;
    *)
      return 0
      ;;
  esac
}

verify_basic() {
  local label="$1"

  echo
  echo "===== Verification after: $label ====="

  echo "--- SSH check ---"
  for NODE in "${NODES[@]}"; do
    NAME="${NODE%%:*}"
    IP="${NODE##*:}"
    echo "[$NAME / $IP]"
    ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new root@"$IP" "hostname && echo SSH_OK" || true
  done

  echo
  echo "--- Cluster/Ceph/Storage quick check from $MASTER_IP ---"
  ssh -o BatchMode=yes -o ConnectTimeout=5 root@"$MASTER_IP" "
    echo 'Hostname:'
    hostname

    echo
    echo 'Cluster:'
    pvecm status 2>/dev/null | grep -E 'Name:|Nodes:|Quorate:' || echo 'Not clustered yet or cluster not ready'

    echo
    echo 'Storage:'
    pvesm status || true

    echo
    echo 'Ceph:'
    ceph -s 2>/dev/null | grep -E 'health:|mon:|mgr:|osd:|pools:|pgs:' || echo 'Ceph not ready or not installed yet'

    echo
    echo 'HA:'
    ha-manager status 2>/dev/null || echo 'HA not ready or no HA resources yet'

    echo
    echo 'VM list:'
    qm list || true
  " || true
}

check_files() {
  echo "===== Full rebuild runner CHECK mode ====="
  echo "Project: $PROJECT_DIR"
  echo

  echo "===== Git status ====="
  git status
  echo

  echo "===== Required script check ====="
  local missing=0
  local count=1

  for STEP in "${STEPS[@]}"; do
    SCRIPT="${STEP%%|*}"
    DESC="${STEP##*|}"
    FILE="$PROJECT_DIR/bash/$SCRIPT"

    if [ -f "$FILE" ]; then
      bash -n "$FILE"
      printf "OK %02d: %-55s %s\n" "$count" "$SCRIPT" "$DESC"
    else
      printf "MISSING %02d: %s\n" "$count" "$SCRIPT"
      missing=1
    fi

    count=$((count + 1))
  done

  echo
  if [ "$missing" -eq 1 ]; then
    echo "ERROR: Some scripts are missing."
    exit 1
  fi

  echo "CHECK completed. No rebuild scripts were executed."
}

run_steps() {
  echo "===== Full rebuild started ====="
  echo "Run ID: $RUN_ID"
  echo "Logs: $LOG_DIR"
  echo

  git pull --rebase origin main

  local count=1

  for STEP in "${STEPS[@]}"; do
    SCRIPT="${STEP%%|*}"
    DESC="${STEP##*|}"
    FILE="$PROJECT_DIR/bash/$SCRIPT"
    LOG_FILE="$LOG_DIR/rebuild_${RUN_ID}_${count}_${SCRIPT}.log"

    if [ "$count" -lt "$START_AT" ]; then
      echo "Skipping already completed step $count: $SCRIPT"
      count=$((count + 1))
      continue
    fi

    if [ ! -f "$FILE" ]; then
      echo "ERROR: Missing script: $FILE"
      exit 1
    fi

    bash -n "$FILE"

    set +e
    pause_before_step "$count" "$SCRIPT" "$DESC"
    PAUSE_RC="$?"
    set -e

    if [ "$PAUSE_RC" -eq 10 ]; then
      echo "Skipped step $count: $SCRIPT"
      count=$((count + 1))
      continue
    fi

    echo
    echo "===== RUNNING STEP $count: $SCRIPT ====="
    echo "Description: $DESC"
    echo "Log file: $LOG_FILE"

    set +e
    bash "$FILE" 2>&1 | tee "$LOG_FILE"
    STEP_RC="${PIPESTATUS[0]}"
    set -e

    verify_basic "$SCRIPT" 2>&1 | tee -a "$LOG_FILE"

    if [ "$STEP_RC" -ne 0 ]; then
      echo
      echo "ERROR: Step failed: $SCRIPT"
      echo "Check log: $LOG_FILE"
      exit "$STEP_RC"
    fi

    echo
    echo "OK: Step $count completed: $SCRIPT"
    count=$((count + 1))
  done

  echo
  echo "===== Full rebuild completed successfully ====="
}

case "$ACTION" in
  check)
    check_files
    ;;
  run)
    check_files
    run_steps
    ;;
  *)
    echo "Usage:"
    echo "./bash/02_run_full_rebuild_with_pause.sh check"
    echo "./bash/02_run_full_rebuild_with_pause.sh run"
    echo "./bash/02_run_full_rebuild_with_pause.sh run --yes"
    echo "START_AT=16 ./bash/02_run_full_rebuild_with_pause.sh run"
    exit 1
    ;;
esac
