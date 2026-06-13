#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "===== $NAME / $IP ====="

  ssh -o StrictHostKeyChecking=accept-new root@"$IP" 'bash -s' <<'REMOTE'
set -euo pipefail

BACKUP_DIR="/root/repo-backup-$(date +%Y%m%d-%H%M%S)"
DISABLED_DIR="/root/repo-disabled-files"
mkdir -p "$BACKUP_DIR" "$DISABLED_DIR"

cp -a /etc/apt/sources.list "$BACKUP_DIR/sources.list" 2>/dev/null || true
cp -a /etc/apt/sources.list.d "$BACKUP_DIR/sources.list.d" 2>/dev/null || true

echo "Disabling enterprise and old Ceph source files..."
for FILE in \
  /etc/apt/sources.list.d/pve-enterprise.sources \
  /etc/apt/sources.list.d/pve-enterprise.list \
  /etc/apt/sources.list.d/ceph.sources \
  /etc/apt/sources.list.d/ceph.list
do
  if [ -f "$FILE" ]; then
    mv "$FILE" "$DISABLED_DIR/$(basename "$FILE").disabled.$(date +%Y%m%d-%H%M%S)"
  fi
done

echo "Cleaning enterprise lines from main sources.list..."
sed -i -E 's|^([^#].*enterprise\.proxmox\.com.*)$|# disabled by H4 demo script: \1|' /etc/apt/sources.list 2>/dev/null || true

echo "Adding Proxmox VE no-subscription repository..."
cat > /etc/apt/sources.list.d/pve-no-subscription.sources <<'PVE_REPO'
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: trixie
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
PVE_REPO

echo "Adding Ceph Squid no-subscription repository..."
cat > /etc/apt/sources.list.d/ceph-no-subscription.sources <<'CEPH_REPO'
Types: deb
URIs: http://download.proxmox.com/debian/ceph-squid
Suites: trixie
Components: no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
CEPH_REPO

apt update

echo "Repository setup completed on $(hostname)"
REMOTE

done

echo "All nested Proxmox nodes completed."
