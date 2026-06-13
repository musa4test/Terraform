# Current s17 Status

## Host
- Hostname: s17
- Proxmox version: 9.2.2
- Management IP: 10.233.203.217/24 on vmbr0

## Networks
- vmbr0: Management / WAN network - 10.233.203.217/24
- vmbr1: Internal VM network - 192.168.1.217/24
- vmbr2: Cluster / Corosync network - 192.168.10.17/24
- vmbr3: Ceph storage network - 172.16.10.17/24

## Important running VMs
- VMID 333: OPNsense firewall
- VMID 136: Windows Server 2025
- VMID 117: Proxmox Backup Server
- VMID 999: Ansible controller
- VMID 911: k3u master
- VMID 912: k3u worker 1
- VMID 913: k3u worker 2

## Storage
- ceph-rbd: active
- PBS: active
- pbs-store1: active
- local-lvm: active
