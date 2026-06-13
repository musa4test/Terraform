#!/usr/bin/env bash
set -euo pipefail

MASTER_IP="10.233.203.165"
VMID="120"
HA_RESOURCE="vm:${VMID}"

TARGETS=(
  "pveN166"
  "pveN167"
  "pveN165"
)

echo "===== HA controlled migration test for VM ${VMID} ====="

ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MASTER_IP" bash -s <<REMOTE
set -euo pipefail

VMID="$VMID"
HA_RESOURCE="$HA_RESOURCE"

TARGETS=(
  "pveN166"
  "pveN167"
  "pveN165"
)

show_status() {
  echo
  echo "--- HA status ---"
  ha-manager status

  echo
  echo "--- HA config ---"
  ha-manager config

  echo
  echo "--- VM owner check ---"
  for NODE in pveN165 pveN166 pveN167; do
    if test -f "/etc/pve/nodes/\$NODE/qemu-server/\$VMID.conf"; then
      echo "VM \$VMID config owner: \$NODE"
    fi
  done
}

wait_for_target() {
  local target="\$1"

  echo
  echo "Waiting for \$HA_RESOURCE to become started on \$target ..."

  for TRY in {1..30}; do
    if ha-manager status | grep -Fq "service \$HA_RESOURCE (\$target, started)"; then
      echo "OK: \$HA_RESOURCE is started on \$target"
      return 0
    fi

    echo "Waiting... try \$TRY/30"
    sleep 5
  done

  echo "ERROR: \$HA_RESOURCE did not become started on \$target in time"
  ha-manager status
  exit 1
}

echo "--- Cluster check ---"
pvecm status | grep -E "Name:|Nodes:|Quorate:"

echo "--- Ceph health check ---"
ceph -s | grep -E "health:|mon:|mgr:|osd:"

echo "--- Verify HA resource exists ---"
if ! ha-manager config | grep -qx "\$HA_RESOURCE"; then
  echo "ERROR: \$HA_RESOURCE is not configured in HA"
  exit 1
fi

show_status

for TARGET in "\${TARGETS[@]}"; do
  echo
  echo "===== HA migrating \$HA_RESOURCE to \$TARGET ====="
  ha-manager migrate "\$HA_RESOURCE" "\$TARGET"
  wait_for_target "\$TARGET"
  show_status
done

echo
echo "HA controlled migration test completed successfully."
REMOTE

echo "Done."
