#!/usr/bin/env bash
set -euo pipefail

# Stage 4 reset:
# - Remove Proxmox cluster/corosync configuration from nested nodes
# - Restart pve-cluster in standalone mode
#
# Safety: requires exact confirmation argument.
# This does NOT delete the nested Proxmox VMs from physical s17.
# This does NOT delete network config.
# This does NOT remove packages.

CONFIRM="${1:-}"
REQUIRED_CONFIRM="RESET_STAGE4_PROXMOX_CLUSTER"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

if [ "$CONFIRM" != "$REQUIRED_CONFIRM" ]; then
  echo "============================================================"
  echo "SAFETY LOCK ACTIVE"
  echo "============================================================"
  echo "This script will remove Proxmox cluster/corosync config from:"
  echo "- pveN165"
  echo "- pveN166"
  echo "- pveN167"
  echo
  echo "It will make the nodes standalone again."
  echo
  echo "Nothing has been changed."
  echo
  echo "To run for real, use:"
  echo "./bash/94_reset_stage4_remove_proxmox_cluster.sh $REQUIRED_CONFIRM"
  exit 2
fi

echo "============================================================"
echo "RESET STAGE 4: Remove Proxmox cluster/corosync config"
echo "============================================================"

echo
echo "===== Before reset: cluster status on all nodes ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- $NAME / $IP -----"
  ssh root@"$IP" "
    hostname
    pvecm status || true
    echo
    systemctl is-active corosync 2>/dev/null || true
    systemctl is-active pve-cluster 2>/dev/null || true
  "
done

echo
echo "===== Stop HA and Corosync on all nodes first ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Stop cluster services on $NAME / $IP -----"
  ssh root@"$IP" "
    hostname
    systemctl stop pve-ha-crm 2>/dev/null || true
    systemctl stop pve-ha-lrm 2>/dev/null || true
    systemctl stop corosync 2>/dev/null || true
    systemctl disable corosync 2>/dev/null || true
    systemctl is-active corosync 2>/dev/null || true
  "
done

echo
echo "===== Reset cluster files locally on each node ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Reset local cluster config on $NAME / $IP -----"

  ssh root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

STAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="/root/h4_cluster_reset_backup_${STAMP}"

echo "--- Hostname ---"
hostname

echo "--- Create backup folder ---"
mkdir -p "$BACKUP_DIR"

echo "--- Backup cluster files if present ---"
cp -a /etc/pve/corosync.conf "$BACKUP_DIR/corosync.conf.from-etc-pve" 2>/dev/null || true
cp -a /etc/corosync/corosync.conf "$BACKUP_DIR/corosync.conf.from-etc-coro" 2>/dev/null || true
cp -a /etc/corosync/authkey "$BACKUP_DIR/authkey" 2>/dev/null || true

echo "Backup folder: $BACKUP_DIR"

echo "--- Stop pve-cluster and pmxcfs ---"
systemctl stop pve-cluster 2>/dev/null || true
killall pmxcfs 2>/dev/null || true
sleep 3

echo "--- Start pmxcfs in local mode ---"
pmxcfs -l &
PMXCFS_PID="$!"
sleep 5

echo "--- Remove cluster config from pmxcfs and corosync ---"
rm -f /etc/pve/corosync.conf 2>/dev/null || true
rm -f /etc/corosync/corosync.conf 2>/dev/null || true
rm -f /etc/corosync/authkey 2>/dev/null || true
rm -rf /var/lib/corosync/* 2>/dev/null || true

echo "--- Stop local pmxcfs mode ---"
kill "$PMXCFS_PID" 2>/dev/null || true
killall pmxcfs 2>/dev/null || true
sleep 3

echo "--- Start pve-cluster standalone ---"
systemctl start pve-cluster
sleep 5

echo "--- Ensure corosync remains stopped/disabled ---"
systemctl stop corosync 2>/dev/null || true
systemctl disable corosync 2>/dev/null || true

echo "--- Final local checks ---"
echo "pve-cluster:"
systemctl is-active pve-cluster 2>/dev/null || true

echo "corosync:"
systemctl is-active corosync 2>/dev/null || true

echo "corosync files:"
ls -l /etc/pve/corosync.conf 2>/dev/null || echo "OK: no /etc/pve/corosync.conf"
ls -l /etc/corosync/corosync.conf 2>/dev/null || echo "OK: no /etc/corosync/corosync.conf"

echo "pvecm status:"
pvecm status || true
REMOTE

done

echo
echo "===== Final Stage 4 verification ====="
for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- Verify $NAME / $IP -----"
  ssh root@"$IP" "
    hostname

    echo '--- pve-cluster ---'
    systemctl is-active pve-cluster 2>/dev/null || true

    echo '--- corosync ---'
    systemctl is-active corosync 2>/dev/null || true

    echo '--- cluster files ---'
    ls -l /etc/pve/corosync.conf 2>/dev/null || echo 'OK: no /etc/pve/corosync.conf'
    ls -l /etc/corosync/corosync.conf 2>/dev/null || echo 'OK: no /etc/corosync/corosync.conf'

    echo '--- pvecm status ---'
    pvecm status || true
  "
done

echo
echo "Stage 4 Proxmox cluster reset completed."
