#!/usr/bin/env bash
set -e

echo "===== s17 BASIC CHECK ====="
echo

echo "Hostname:"
hostname

echo
echo "IP addresses:"
ip -br addr

echo
echo "Default route:"
ip route

echo
echo "Proxmox version:"
pveversion

echo
echo "VM list:"
qm list

echo
echo "Storage:"
pvesm status
