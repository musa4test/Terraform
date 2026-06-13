#!/usr/bin/env bash
set -euo pipefail

# H4 Full Reset Runner
# Purpose:
# - Run reset scripts step by step
# - Pause before each dangerous step
# - Verify after each step
# - Save logs
#
# Usage:
#   ./bash/95_run_full_reset_with_pause.sh check
#   ./bash/95_run_full_reset_with_pause.sh run RESET_FULL_NESTED_PROJECT
#
# This script is destructive when run mode is used.

PROJECT_DIR="/root/git_project/sayeed"
LOG_DIR="$PROJECT_DIR/run_logs"
RUN_ID="$(date +%Y%m%d_%H%M%S)"

MASTER_IP="10.233.203.165"

GLOBAL_CONFIRM="${2:-}"
REQUIRED_GLOBAL_CONFIRM="RESET_FULL_NESTED_PROJECT"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

# Format:
# script|description|argument|required/optional_allow_fail
STEPS=(
  "90_reset_nested_project_dry_run.sh|Dry-run reset overview||required"
  "91_reset_stage1_remove_ha_and_test_vms.sh|Remove HA resource and demo VMs|RESET_STAGE1_HA_VMS|required"
  "92_reset_stage2_remove_ceph_storage_pool_osds.sh|Remove Ceph storage and pool, OSD part may fail before 92B|RESET_STAGE2_CEPH_OSDS|optional_allow_fail"
  "92b_reset_stage2b_mark_out_and_destroy_osds.sh|Mark out and destroy Ceph OSDs|RESET_STAGE2B_DESTROY_OSDS|required"
  "93_reset_stage3_remove_ceph_mon_mgr_config.sh|Stop/remove Ceph MON/MGR and ceph.conf|RESET_STAGE3_CEPH_MON_MGR|required"
  "93b_reset_stage3b_remove_ceph_leftover_folders.sh|Remove leftover Ceph folders|RESET_STAGE3B_CEPH_LEFTOVERS|required"
  "94_reset_stage4_remove_proxmox_cluster.sh|Remove Proxmox cluster/corosync config|RESET_STAGE4_PROXMOX_CLUSTER|required"
)

ACTION="${1:-check}"

mkdir -p "$LOG_DIR"
cd "$PROJECT_DIR"

pause_before_step() {
  local step_no="$1"
  local script="$2"
  local desc="$3"

  echo
  echo "============================================================"
  echo "RESET STEP $step_no"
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

verify_reset_state() {
  local label="$1"

  echo
  echo "===== Reset verification after: $label ====="

  for NODE in "${NODES[@]}"; do
    NAME="${NODE%%:*}"
    IP="${NODE##*:}"

    echo
    echo "----- $NAME / $IP -----"
    ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new root@"$IP" "
      hostname

      echo '--- VM list ---'
      qm list || true

      echo '--- Storage ---'
      pvesm status || true

      echo '--- Ceph services ---'
      systemctl --no-pager --type=service | grep -E 'ceph-mon|ceph-mgr|ceph-osd' || echo 'OK: no active Ceph daemon services'

      echo '--- ceph.conf ---'
      ls -l /etc/pve/ceph.conf 2>/dev/null || echo 'OK: no ceph.conf'

      echo '--- corosync ---'
      systemctl is-active corosync 2>/dev/null || true

      echo '--- pve-cluster ---'
      systemctl is-active pve-cluster 2>/dev/null || true

      echo '--- pvecm ---'
      pvecm status 2>/dev/null | grep -E 'Name:|Nodes:|Quorate:' || echo 'Not clustered or cluster removed'
    " || true
  done
}

check_files() {
  echo "===== Full reset runner CHECK mode ====="
  echo "Project: $PROJECT_DIR"
  echo

  echo "===== Git status ====="
  git status
  echo

  local missing=0
  local count=1

  echo "===== Required reset script check ====="
  for STEP in "${STEPS[@]}"; do
    IFS='|' read -r SCRIPT DESC ARG BEHAVIOR <<< "$STEP"
    FILE="$PROJECT_DIR/bash/$SCRIPT"

    if [ -f "$FILE" ]; then
      bash -n "$FILE"
      printf "OK %02d: %-60s %s\n" "$count" "$SCRIPT" "$DESC"
    else
      printf "MISSING %02d: %s\n" "$count" "$SCRIPT"
      missing=1
    fi

    count=$((count + 1))
  done

  echo
  if [ "$missing" -eq 1 ]; then
    echo "ERROR: Some reset scripts are missing."
    exit 1
  fi

  echo "CHECK completed. No reset scripts were executed."
}

run_steps() {
  if [ "$GLOBAL_CONFIRM" != "$REQUIRED_GLOBAL_CONFIRM" ]; then
    echo "============================================================"
    echo "SAFETY LOCK ACTIVE"
    echo "============================================================"
    echo "This will run the full destructive reset workflow."
    echo
    echo "To run for real:"
    echo "./bash/95_run_full_reset_with_pause.sh run $REQUIRED_GLOBAL_CONFIRM"
    exit 2
  fi

  echo "===== Full reset started ====="
  echo "Run ID: $RUN_ID"
  echo "Logs: $LOG_DIR"

  local count=1

  for STEP in "${STEPS[@]}"; do
    IFS='|' read -r SCRIPT DESC ARG BEHAVIOR <<< "$STEP"
    FILE="$PROJECT_DIR/bash/$SCRIPT"
    LOG_FILE="$LOG_DIR/reset_${RUN_ID}_${count}_${SCRIPT}.log"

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
      echo "Skipped reset step $count: $SCRIPT"
      count=$((count + 1))
      continue
    fi

    echo
    echo "===== RUNNING RESET STEP $count: $SCRIPT ====="
    echo "Description: $DESC"
    echo "Log file: $LOG_FILE"

    set +e
    if [ -n "$ARG" ]; then
      bash "$FILE" "$ARG" 2>&1 | tee "$LOG_FILE"
    else
      bash "$FILE" 2>&1 | tee "$LOG_FILE"
    fi
    STEP_RC="${PIPESTATUS[0]}"
    set -e

    verify_reset_state "$SCRIPT" 2>&1 | tee -a "$LOG_FILE"

    if [ "$STEP_RC" -ne 0 ]; then
      if [ "$BEHAVIOR" = "optional_allow_fail" ]; then
        echo
        echo "WARNING: Step failed but is allowed to continue: $SCRIPT"
        echo "Reason: next script fixes the expected partial state."
      else
        echo
        echo "ERROR: Reset step failed: $SCRIPT"
        echo "Check log: $LOG_FILE"
        exit "$STEP_RC"
      fi
    fi

    echo
    echo "OK: Reset step $count completed or handled: $SCRIPT"
    count=$((count + 1))
  done

  echo
  echo "===== Full reset workflow completed ====="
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
    echo "./bash/95_run_full_reset_with_pause.sh check"
    echo "./bash/95_run_full_reset_with_pause.sh run RESET_FULL_NESTED_PROJECT"
    exit 1
    ;;
esac
