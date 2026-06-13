#!/usr/bin/env bash
set -euo pipefail

NODES=(
  "pveN165:10.233.203.165"
  "pveN166:10.233.203.166"
  "pveN167:10.233.203.167"
)

TOKEN_USER="terraform@pve"
TOKEN_NAME="h4-demo-token"
LOCAL_SECRET_DIR="/root/local_secrets"
LOCAL_SECRET_FILE="$LOCAL_SECRET_DIR/nested_pve_terraform_tokens_$(date +%Y%m%d_%H%M%S).txt"

mkdir -p "$LOCAL_SECRET_DIR"
chmod 700 "$LOCAL_SECRET_DIR"

echo "Terraform API token creation started."
echo "Token output will be saved locally only:"
echo "$LOCAL_SECRET_FILE"
echo

for NODE in "${NODES[@]}"; do
  NAME="${NODE%%:*}"
  IP="${NODE##*:}"

  echo "===== Creating API token on $NAME / $IP ====="

  {
    echo "===== $NAME / $IP ====="
    ssh -o StrictHostKeyChecking=accept-new root@"$IP" bash -s <<REMOTE
set -euo pipefail

TOKEN_USER="$TOKEN_USER"
TOKEN_NAME="$TOKEN_NAME"

if ! pveum user list | awk '{print \$1}' | grep -qx "\$TOKEN_USER"; then
  pveum user add "\$TOKEN_USER" --comment "Terraform demo user"
fi

pveum aclmod / --user "\$TOKEN_USER" --role Administrator

if pveum user token list "\$TOKEN_USER" | awk '{print \$1}' | grep -qx "\$TOKEN_NAME"; then
  echo "Token already exists: \$TOKEN_USER!\$TOKEN_NAME"
  echo "IMPORTANT: Proxmox does not show old token secret again."
  echo "Delete and recreate manually if the secret was lost."
else
  pveum user token add "\$TOKEN_USER" "\$TOKEN_NAME" --privsep 0 --expire 0
fi
REMOTE
    echo
  } | tee -a "$LOCAL_SECRET_FILE"

done

chmod 600 "$LOCAL_SECRET_FILE"

echo
echo "Done."
echo "Token secrets are stored locally only:"
echo "$LOCAL_SECRET_FILE"
echo "Do NOT commit token output to Git."
