#!/usr/bin/env bash
set -euo pipefail

# Recover SSH to nested Proxmox nodes and then run project check mode.
# Password is read from local file, not stored in Git.

PROJECT_DIR="/root/git_project/sayeed"
PASSWORD_FILE="/root/local_secrets/nested_pve_root_password.txt"
SSH_KEY="/root/.ssh/id_rsa"
CHECK_RUNNER="$PROJECT_DIR/bash/00_run_project_from_git.sh"

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

echo "============================================================"
echo "SSH Recovery + Project Check Runner"
echo "============================================================"

cd "$PROJECT_DIR"

echo "===== Check local password file ====="
if [ ! -f "$PASSWORD_FILE" ]; then
  echo "ERROR: Password file missing: $PASSWORD_FILE"
  exit 1
fi

echo "OK: password file exists locally"

echo
echo "===== Check required tools ====="
if ! command -v sshpass >/dev/null 2>&1; then
  echo "sshpass missing. Installing..."
  apt update
  apt install -y sshpass
fi

if [ ! -f "$SSH_KEY" ]; then
  echo "SSH key missing. Creating SSH key..."
  ssh-keygen -t rsa -b 4096 -f "$SSH_KEY" -N ""
else
  echo "OK: SSH key exists: $SSH_KEY"
fi

echo
echo "===== Recover SSH access to nested nodes ====="

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo
  echo "----- $NAME / $IP -----"

  echo "Testing current passwordless SSH..."
  if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new root@"$IP" "hostname && echo SSH_OK"; then
    echo "OK: Passwordless SSH already works for $NAME"
    continue
  fi

  echo "Passwordless SSH failed. Starting recovery for $NAME"

  echo "Checking ping..."
  ping -c 2 "$IP"

  echo "Cleaning old SSH host key..."
  ssh-keygen -R "$IP" >/dev/null 2>&1 || true

  echo "Adding new SSH host key..."
  ssh-keyscan -H "$IP" >> /root/.ssh/known_hosts 2>/dev/null || true

  echo "Copying SSH key using local password file..."
  sshpass -f "$PASSWORD_FILE" ssh-copy-id \
    -i "${SSH_KEY}.pub" \
    -o StrictHostKeyChecking=accept-new \
    root@"$IP"

  echo "Testing passwordless SSH after recovery..."
  ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new root@"$IP" "hostname && echo SSH_OK"

  echo "OK: SSH recovered for $NAME"
done

echo
echo "===== Run project check runner ====="
if [ ! -x "$CHECK_RUNNER" ]; then
  chmod +x "$CHECK_RUNNER"
fi

"$CHECK_RUNNER"

echo
echo "SSH recovery and project check completed successfully."
