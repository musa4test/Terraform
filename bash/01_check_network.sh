#!/usr/bin/env bash
set -e

echo "===== s17 NETWORK CHECK ====="
echo

echo "Bridge summary:"
ip -br addr | grep -E 'vmbr|nic' || true

echo
echo "Routes:"
ip route

echo
echo "Proxmox network config:"
cat /etc/network/interfaces
