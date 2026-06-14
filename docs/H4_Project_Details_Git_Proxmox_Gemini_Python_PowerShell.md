# H4 IaC Project Details

## 1. Project purpose

This project demonstrates Infrastructure as Code in a practical Proxmox lab.

The main idea:

- GitHub stores the trusted automation files.
- Bash runs the real infrastructure automation.
- Proxmox hosts the nested Proxmox nodes and VMs.
- Ceph provides shared storage.
- HA is tested using a small demo VM.
- Gemini CLI is used as an AI review gate.
- Python controls workflow logic for Windows automation.
- PowerShell configures Windows Server.

---

## 2. Main project information

| Item | Value |
|---|---|
| Controller node | s17 |
| Project folder | `/root/git_project/sayeed` |
| GitHub repo | `git@github.com:musa4test/proxmox.git` |
| Main rebuild runner | `bash/02_run_full_rebuild_with_pause.sh` |
| Safe Git launcher | `bash/02a_git_safe_rebuild_launcher.sh` |
| Full reset runner | `bash/95_run_full_reset_with_pause.sh` |
| Gemini AI gate | `ai-assist/gemini/02_ai_gate_then_run.sh` |
| Windows demo folder | `windows-demo/` |

---

## 3. IP plan

| Node | Role | Management IP | Cluster IP | Ceph IP |
|---|---|---|---|---|
| pveN165 | Nested Proxmox node 1 | 10.233.203.165 | 192.168.10.165 | 172.16.10.165 |
| pveN166 | Nested Proxmox node 2 | 10.233.203.166 | 192.168.10.166 | 172.16.10.166 |
| pveN167 | Nested Proxmox node 3 | 10.233.203.167 | 192.168.10.167 | 172.16.10.167 |

---

## 4. Network purpose

| Network | Purpose |
|---|---|
| 10.233.203.0/24 | Management, SSH, Proxmox GUI |
| 192.168.10.0/24 | Corosync / Proxmox cluster communication |
| 172.16.10.0/24 | Ceph storage communication |
| vmbr1 | Internal VM LAN bridge |

---

## 5. Proxmox GUI URLs

```text
https://10.233.203.165:8006
https://10.233.203.166:8006
https://10.233.203.167:8006
```

---

## 6. Full workflow

```text
GitHub repository
  |
  v
s17 controller
  |
  v
Git pull / Git push
  |
  v
Bash runners
  |
  v
SSH to pveN165 / pveN166 / pveN167
  |
  v
Proxmox cluster h4nested
  |
  v
Ceph MON / MGR / OSD
  |
  v
h4-ceph-rbd shared storage
  |
  v
HA test VM 120 and Lubuntu template VM 9000
```

Windows extension:

```text
GitHub
  |
  v
Bash
  |
  v
Python controller
  |
  v
PowerShell script
  |
  v
Windows Server configuration
```

AI gate:

```text
Gemini CLI reviews
  |
  v
Human approves
  |
  v
Bash executes Git-controlled scripts
```

---

## 7. Git commands

Go to project folder:

```bash
cd /root/git_project/sayeed
```

Check Git status:

```bash
git status
```

Check remote:

```bash
git remote -v
```

Expected remote:

```text
origin  git@github.com:musa4test/proxmox.git (fetch)
origin  git@github.com:musa4test/proxmox.git (push)
```

Pull latest code:

```bash
git pull --rebase origin main
```

Add, commit and push:

```bash
git add .
git commit -m "Describe the change"
git push
```

Show latest commits:

```bash
git log --oneline -10
```

---

## 8. Safe Git launcher

Check only:

```bash
cd /root/git_project/sayeed
./bash/02a_git_safe_rebuild_launcher.sh check
```

Run rebuild safely:

```bash
cd /root/git_project/sayeed
./bash/02a_git_safe_rebuild_launcher.sh run
```

Confirmation text:

```text
RUN_SAFE_REBUILD
```

Resume from step 8:

```bash
cd /root/git_project/sayeed
START_AT=8 ./bash/02a_git_safe_rebuild_launcher.sh run
```

---

## 9. Full rebuild runner

Check scripts only:

```bash
cd /root/git_project/sayeed
./bash/02_run_full_rebuild_with_pause.sh check
```

Run full rebuild with pause:

```bash
cd /root/git_project/sayeed
./bash/02_run_full_rebuild_with_pause.sh run
```

Resume from step 16:

```bash
cd /root/git_project/sayeed
START_AT=16 ./bash/02_run_full_rebuild_with_pause.sh run
```

Pause options:

```text
ENTER = run step
s     = skip step
q     = quit
```

---

## 10. Full reset runner

Check reset scripts:

```bash
cd /root/git_project/sayeed
./bash/95_run_full_reset_with_pause.sh check
```

Run full reset:

```bash
cd /root/git_project/sayeed
./bash/95_run_full_reset_with_pause.sh run RESET_FULL_NESTED_PROJECT
```

---

## 11. Main rebuild script order

| Step | Script | Purpose |
|---:|---|---|
| 1 | 03_prepare_repos_nested_pve_nodes.sh | Prepare repositories |
| 2 | 04_setup_ssh_keys_nested_pve_nodes.sh | Setup SSH keys |
| 3 | 05_verify_nested_pve_nodes.sh | Verify nodes |
| 4 | 07_verify_ssh_only_nested_pve_nodes.sh | Verify SSH |
| 5 | 08_set_hosts_nested_pve_nodes.sh | Set hosts entries |
| 6 | 09_reboot_verify_nested_pve_nodes.sh | Reboot and verify |
| 7 | 10_create_nested_cluster_on_pveN165.sh | Create cluster |
| 8 | 11_join_pveN166_pveN167_to_nested_cluster.sh | Join nodes |
| 9 | 12_verify_nested_cluster_status.sh | Verify cluster |
| 10 | 13_check_ceph_readiness_nested_cluster.sh | Check Ceph readiness |
| 11 | 14_set_ceph_and_cluster_network_nested_nodes.sh | Set Ceph networks |
| 12 | 15_install_and_init_ceph_nested_cluster.sh | Install/init Ceph |
| 13 | 16_create_ceph_mon_mgr_on_all_nested_nodes.sh | Create Ceph MON/MGR |
| 14 | 17a_fix_ceph_bootstrap_osd_keyring.sh | Fix OSD keyring |
| 15 | 17_create_ceph_osds_on_sdb_nested_nodes.sh | Create OSDs |
| 16 | 18_create_ceph_pool_and_storage.sh | Create pool/storage |
| 17 | 19_create_ha_test_vm_on_ceph_storage.sh | Create HA test VM |
| 18 | 20_test_vm_migration_between_nested_nodes.sh | Test migration |
| 19 | 21_add_vm120_to_ha_and_verify.sh | Add VM to HA |
| 20 | 22_test_ha_controlled_migration_vm120.sh | Test HA migration |
| 21 | 23_collect_final_evidence_snapshot.sh | Collect evidence |
| 22 | 24_ceph_dashboard_attempt_and_note.sh | Dashboard note |
| 23 | 25_add_internal_lan_nic_to_nested_nodes.sh | Add/check internal NIC |
| 24 | 26_create_internal_vmbr1_inside_nested_nodes.sh | Create/check vmbr1 |
| 25 | 27_create_lubuntu_template_vm_shell_on_ceph.sh | Create Lubuntu VM shell |

---

## 12. Gemini CLI AI gate

Safe rule:

```text
Gemini reviews.
Bash executes.
Git stores source of truth.
Human approves.
```

Safe review only:

```bash
cd /root/git_project/sayeed
./ai-assist/gemini/02_ai_gate_then_run.sh check --review-only
```

AI review before rebuild:

```bash
cd /root/git_project/sayeed
./ai-assist/gemini/02_ai_gate_then_run.sh rebuild --review-only
```

AI gate and real check:

```bash
cd /root/git_project/sayeed
./ai-assist/gemini/02_ai_gate_then_run.sh check
```

Confirmation text:

```text
RUN_CHECK
```

AI gate and resume rebuild:

```bash
cd /root/git_project/sayeed
START_AT=16 ./ai-assist/gemini/02_ai_gate_then_run.sh resume
```

Confirmation text:

```text
RUN_RESUME
```

AI gate and full reset:

```bash
cd /root/git_project/sayeed
./ai-assist/gemini/02_ai_gate_then_run.sh reset
```

Confirmation text:

```text
RUN_RESET_FULL_NESTED_PROJECT
```

---

## 13. Python and PowerShell Windows demo

Folder structure:

```text
windows-demo/
├── bash/
├── python/
└── powershell/
```

Run demo:

```bash
cd /root/git_project/sayeed
./windows-demo/bash/03_run_windows_demo.sh
```

Relationship:

```text
Git -> Bash -> Python -> PowerShell -> Windows Server
```

Future Windows automation tasks:

- Enable SSH or WinRM
- Configure hostname and IP
- Install AD DS
- Configure DNS
- Configure DHCP
- Install IIS
- Create users and groups
- Verify services

---

## 14. Proxmox verification commands

Cluster:

```bash
ssh root@10.233.203.165 "pvecm status; pvecm nodes"
```

Ceph:

```bash
ssh root@10.233.203.165 "ceph -s; ceph osd tree; ceph osd stat"
```

Storage:

```bash
ssh root@10.233.203.165 "pvesm status"
```

HA:

```bash
ssh root@10.233.203.165 "ha-manager status; ha-manager config"
```

VM list:

```bash
ssh root@10.233.203.165 "qm list"
```

Network:

```bash
for IP in 10.233.203.165 10.233.203.166 10.233.203.167; do
  echo "===== $IP ====="
  ssh root@$IP "hostname; ip -br addr | grep -E 'vmbr0|vmbr1|192.168.10|172.16.10' || true"
done
```

---

## 15. Ubuntu Cloud-Init template concept

| Item | Value |
|---|---|
| Template VMID | 9100 |
| Template name | ubuntu-2404-cloudinit-template |
| Storage | h4-ceph-rbd |
| Bridge | vmbr1 |
| Login | root / Passw0rd |

Cloud-Init purpose:

- Inject username and password
- Inject SSH key
- Set DHCP or static IP
- Set DNS
- Allow Terraform to clone the template
- Allow Ansible to configure the cloned VM

---

## 16. Final demo command list

```bash
cd /root/git_project/sayeed

git remote -v
git status
git log --oneline -5

./bash/02a_git_safe_rebuild_launcher.sh check

./ai-assist/gemini/02_ai_gate_then_run.sh check --review-only

./bash/02_run_full_rebuild_with_pause.sh check

ssh root@10.233.203.165 "pvecm status; ceph -s; ha-manager status; qm list"

./windows-demo/bash/03_run_windows_demo.sh
```

---

## 17. Presentation explanation

This project demonstrates Infrastructure as Code in a Proxmox environment.

GitHub is the source of truth.  
The controller pulls scripts from GitHub.  
Bash runs the real automation.  
The scripts build a Proxmox cluster, Ceph shared storage, HA VM, migration test and VM template.  
If a script fails, the runner stops safely.  
After troubleshooting, I can resume from the correct step using START_AT.  
Gemini CLI is added as an AI review gate, but it cannot execute destructive changes directly.  
Python and PowerShell show how the same automation model can extend to Windows Server.
