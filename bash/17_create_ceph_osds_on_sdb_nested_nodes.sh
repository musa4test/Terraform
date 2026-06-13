#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
OSD_DISK="/dev/sdb"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "===== Creating Ceph OSDs on $OSD_DISK ====="
echo "WARNING: This uses $OSD_DISK on each nested Proxmox node."
echo "Only continue if $OSD_DISK is the empty 40G Ceph disk."
echo

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "===== Processing $NAME / $IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<REMOTE
set -euo pipefail

OSD_DISK="$OSD_DISK"

echo "--- Hostname ---"
hostname

echo "--- Disk check ---"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT "\$OSD_DISK" || {
  echo "ERROR: \$OSD_DISK not found"
  exit 1
}

echo "--- Existing OSD list ---"
ceph osd tree || true

echo "--- Creating OSD on \$OSD_DISK ---"
pveceph osd create "\$OSD_DISK"

echo "--- OSD service check ---"
systemctl --no-pager --type=service | grep ceph-osd || true
REMOTE

done

echo
echo "===== Final Ceph status from pveN165 ====="
ssh -o BatchMode=yes root@"$MASTER_IP" "
ceph -s
echo
ceph osd tree
"

echo "Ceph OSD creation completed."
