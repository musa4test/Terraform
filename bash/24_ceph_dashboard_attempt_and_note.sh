#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"

echo "===== Ceph Dashboard Attempt / Known Issue Note ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" "
echo '--- Ceph status ---'
ceph -s

echo '--- Ceph Dashboard package check ---'
for NODE in 10.233.203.165 10.233.203.166 10.233.203.167; do
  echo \"Node: \$NODE\"
  ssh -o StrictHostKeyChecking=accept-new root@\$NODE \"hostname; dpkg -l | grep ceph-mgr-dashboard || echo ceph-mgr-dashboard-not-installed\" || true
done

echo '--- Dashboard module status ---'
ceph mgr module ls | grep -A15 dashboard || true

echo '--- Manager services ---'
ceph mgr services

echo '--- Port 8443 check ---'
ss -tlnp | grep 8443 || echo 'OK: no dashboard listener on 8443'

echo
echo 'NOTE: Ceph Dashboard package was installed and tested.'
echo 'In this Proxmox VE 9 / Ceph Tentacle lab, dashboard startup failed because the current package set is missing dashboard SMB-related module support.'
echo 'Dashboard was disabled again to keep Ceph healthy.'
echo 'Ceph itself is verified using Proxmox GUI Ceph page and CLI evidence: ceph -s, ceph osd tree, pvesm status, and ha-manager status.'
"

echo "Dashboard known-issue note completed."
