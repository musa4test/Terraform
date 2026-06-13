#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
OUTDIR="/root/git_project/sayeed/evidence"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUTFILE="$OUTDIR/h4_nested_proxmox_final_evidence_$STAMP.txt"

mkdir -p "$OUTDIR"

{
  echo "============================================================"
  echo "H4 Nested Proxmox Final Evidence Snapshot"
  echo "Generated: $(date)"
  echo "Controller host: $(hostname)"
  echo "============================================================"
  echo

  echo "===== Git status on s17 ====="
  cd /root/git_project/sayeed
  git status
  echo
  git log --oneline -10
  echo

  echo "===== Cluster status from pveN165 ====="
  ssh root@"$MASTER_IP" "pvecm status"
  echo

  echo "===== Cluster nodes ====="
  ssh root@"$MASTER_IP" "pvecm nodes"
  echo

  echo "===== Ceph status ====="
  ssh root@"$MASTER_IP" "ceph -s"
  echo

  echo "===== Ceph OSD tree ====="
  ssh root@"$MASTER_IP" "ceph osd tree"
  echo

  echo "===== Ceph pools ====="
  ssh root@"$MASTER_IP" "ceph osd pool ls detail"
  echo

  echo "===== Proxmox storage status ====="
  ssh root@"$MASTER_IP" "pvesm status"
  echo

  echo "===== HA configuration ====="
  ssh root@"$MASTER_IP" "ha-manager config"
  echo

  echo "===== HA status ====="
  ssh root@"$MASTER_IP" "ha-manager status"
  echo

  echo "===== VM 120 config owner check ====="
  ssh root@"$MASTER_IP" "
    for NODE in pveN165 pveN166 pveN167; do
      if test -f /etc/pve/nodes/\$NODE/qemu-server/120.conf; then
        echo VM 120 config owner: \$NODE
      fi
    done
  "
  echo

  echo "===== VM 120 config ====="
  ssh root@"$MASTER_IP" "qm config 120 || true"
  echo

  echo "===== VM 120 status ====="
  ssh root@"$MASTER_IP" "qm status 120 || true"
  echo

  echo "===== Network check on all nested nodes ====="
  for IP in 10.233.203.165 10.233.203.166 10.233.203.167; do
    echo "--- $IP ---"
    ssh root@"$IP" "hostname; ip -br addr | grep -E 'vmbr0|192.168.10|172.16.10'"
    echo
  done

  echo "===== Script list in Git project ====="
  ls -lh /root/git_project/sayeed/bash
  echo

  echo "============================================================"
  echo "Evidence snapshot completed"
  echo "============================================================"

} | tee "$OUTFILE"

echo
echo "Evidence file created:"
echo "$OUTFILE"
