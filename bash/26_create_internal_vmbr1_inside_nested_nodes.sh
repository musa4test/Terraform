#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165:ens21"
  "pveN166:10.233.203.166:ens21"
  "pveN167:10.233.203.167:ens21"
)

BRIDGE_NAME="vmbr1"

echo "===== Creating internal LAN bridge ${BRIDGE_NAME} inside nested Proxmox nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  REST="${NODE#*:}"
  IP="${REST%%:*}"
  IFACE="${REST##*:}"

  echo
  echo "===== Processing $NAME / $IP / $IFACE ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<REMOTE
set -euo pipefail

BRIDGE_NAME="$BRIDGE_NAME"
IFACE="$IFACE"

echo "--- Hostname ---"
hostname

echo "--- Check interface exists ---"
ip link show "\$IFACE" >/dev/null

echo "--- Backup network config ---"
cp /etc/network/interfaces /root/interfaces.backup-before-vmbr1-\$(date +%Y%m%d-%H%M%S)

echo "--- Remove old H4 internal LAN block ---"
sed -i '/# H4-INTERNAL-LAN-START/,/# H4-INTERNAL-LAN-END/d' /etc/network/interfaces

echo "--- Add bridge block ---"
cat >> /etc/network/interfaces <<NETCFG

# H4-INTERNAL-LAN-START
# Internal VM LAN bridge for Lubuntu, Windows Server, Docker, Terraform/Ansible clones
# No IP address here. Guest VMs use this bridge.
auto \$IFACE
iface \$IFACE inet manual

auto \$BRIDGE_NAME
iface \$BRIDGE_NAME inet manual
        bridge-ports \$IFACE
        bridge-stp off
        bridge-fd 0
# H4-INTERNAL-LAN-END
NETCFG

echo "--- Bring interface up manually first ---"
ip link set "\$IFACE" up || true

echo "--- Apply network config ---"
if command -v ifreload >/dev/null 2>&1; then
  ifreload -a
else
  ifdown "\$BRIDGE_NAME" 2>/dev/null || true
  ifup "\$BRIDGE_NAME"
fi

sleep 3

echo "--- Verify /etc/network/interfaces block ---"
grep -A15 -B2 "H4-INTERNAL-LAN-START" /etc/network/interfaces

echo "--- Verify bridge ---"
ip -br addr | grep -E "\$IFACE|\$BRIDGE_NAME|vmbr0" || true

echo "--- Bridge link ---"
bridge link | grep "\$BRIDGE_NAME" || true

echo "--- Done on \$(hostname) ---"
REMOTE

done

echo
echo "Internal LAN bridge vmbr1 created on all nested nodes."
