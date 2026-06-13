#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "===== Fix Ceph bootstrap OSD keyring ====="

ssh root@"$MASTER_IP" bash -s <<'REMOTE'
set -euo pipefail

echo "--- Hostname ---"
hostname

echo "--- Ceph status before key fix ---"
ceph -s || true

echo "--- Ensure /etc/pve/priv exists ---"
mkdir -p /etc/pve/priv

echo "--- Ensure client.bootstrap-osd exists ---"
if ceph auth get client.bootstrap-osd >/dev/null 2>&1; then
  echo "client.bootstrap-osd already exists"
else
  ceph auth get-or-create client.bootstrap-osd mon 'profile bootstrap-osd'
fi

echo "--- Fix bootstrap-osd caps ---"
ceph auth caps client.bootstrap-osd mon 'profile bootstrap-osd'

echo "--- Export keyring to Proxmox shared path ---"
ceph auth get client.bootstrap-osd -o /etc/pve/priv/ceph.client.bootstrap-osd.keyring
chmod 600 /etc/pve/priv/ceph.client.bootstrap-osd.keyring

echo "--- Check auth and keyring ---"
ceph auth get client.bootstrap-osd
ls -l /etc/pve/priv/ceph.client.bootstrap-osd.keyring
REMOTE

echo
echo "===== Copy bootstrap keyring to local OSD bootstrap path on all nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- $NAME / $IP -----"

  ssh root@"$IP" bash -s <<'REMOTE'
set -euo pipefail

hostname

mkdir -p /var/lib/ceph/bootstrap-osd

cp /etc/pve/priv/ceph.client.bootstrap-osd.keyring /var/lib/ceph/bootstrap-osd/ceph.keyring
chown -R ceph:ceph /var/lib/ceph/bootstrap-osd || true
chmod 600 /var/lib/ceph/bootstrap-osd/ceph.keyring

echo "--- Keyring check ---"
ls -l /etc/pve/priv/ceph.client.bootstrap-osd.keyring
ls -l /var/lib/ceph/bootstrap-osd/ceph.keyring
REMOTE

done

echo
echo "===== Final check ====="
ssh root@"$MASTER_IP" "
ceph -s || true
ceph auth get client.bootstrap-osd || true
"

echo
echo "Ceph bootstrap OSD keyring fix completed."
