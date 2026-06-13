#!/usr/bin/env bash
set -euo pipefail

# Format:
# name:mgmt_ip:cluster_iface:cluster_ip:ceph_iface:ceph_ip
NODES=(
  "pveN165:10.233.203.165:ens19:192.168.10.165:ens20:172.16.10.165"
  "pveN166:10.233.203.166:ens19:192.168.10.166:ens20:172.16.10.166"
  "pveN167:10.233.203.167:nic1:192.168.10.167:nic2:172.16.10.167"
)

for NODE in "${NODES[@]}"; do
  IFS=":" read -r NAME MGMT_IP CLUSTER_IF CLUSTER_IP CEPH_IF CEPH_IP <<< "$NODE"

  echo "===== Configuring networks on $NAME / $MGMT_IP ====="

  ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new root@"$MGMT_IP" bash -s <<REMOTE
set -euo pipefail

CLUSTER_IF="$CLUSTER_IF"
CLUSTER_IP="$CLUSTER_IP"
CEPH_IF="$CEPH_IF"
CEPH_IP="$CEPH_IP"

BACKUP="/root/interfaces.backup-before-h4-net-\$(date +%Y%m%d-%H%M%S)"
cp /etc/network/interfaces "\$BACKUP"

sed -i '/# H4-DEMO-NETWORK-START/,/# H4-DEMO-NETWORK-END/d' /etc/network/interfaces

cat >> /etc/network/interfaces <<NETCFG

# H4-DEMO-NETWORK-START
# Cluster/Corosync test network - no gateway
auto \$CLUSTER_IF
iface \$CLUSTER_IF inet static
        address \$CLUSTER_IP/24

# Ceph storage network - no gateway
auto \$CEPH_IF
iface \$CEPH_IF inet static
        address \$CEPH_IP/24
# H4-DEMO-NETWORK-END
NETCFG

echo "--- New H4 network block ---"
sed -n '/# H4-DEMO-NETWORK-START/,/# H4-DEMO-NETWORK-END/p' /etc/network/interfaces

echo "--- Applying network config ---"
ifreload -a

echo "--- IP summary ---"
ip -br addr | grep -E "vmbr0|\$CLUSTER_IF|\$CEPH_IF|192.168.10|172.16.10"

echo "Network config done on \$(hostname)"
REMOTE

done

echo "All nested node Ceph/cluster networks configured."
