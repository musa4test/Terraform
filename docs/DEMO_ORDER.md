# H4 Nested Proxmox Demo Order

This repository contains the clean setup and verification scripts for the H4 nested Proxmox demo on physical host s17.

## Demo goal

Show that a working Proxmox infrastructure can be rebuilt and verified from Git using Bash scripts.

The demo proves:

- Git workflow
- Nested Proxmox cluster
- 3-node cluster quorum
- Ceph shared storage
- Ceph MON/MGR/OSD setup
- RBD storage for VM disks
- Live VM migration
- Proxmox HA resource management
- HA-controlled migration
- Final evidence collection

## Lab nodes

| Role | Hostname | IP |
|---|---|---|
| Physical controller | s17 | 10.233.203.217 |
| Nested Proxmox node 1 | pveN165 | 10.233.203.165 |
| Nested Proxmox node 2 | pveN166 | 10.233.203.166 |
| Nested Proxmox node 3 | pveN167 | 10.233.203.167 |

## Internal networks

| Network | Purpose |
|---|---|
| 10.233.203.0/24 | Management network |
| 192.168.10.0/24 | Cluster/Corosync test network |
| 172.16.10.0/24 | Ceph storage network |

## Important storage and VM

| Item | Value |
|---|---|
| Ceph pool | h4-ceph-pool |
| Proxmox RBD storage | h4-ceph-rbd |
| HA test VM | VMID 120 |
| VM name | ha-test-ceph-vm |
| VM disk | h4-ceph-rbd:vm-120-disk-0 |

## Clean demo script order

Run scripts from the repository root:

```bash
cd /root/git_project/sayeed
