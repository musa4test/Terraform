#!/usr/bin/env bash
set -euo pipefail

# 03_run_windows_demo.sh
# Main Bash runner for the Windows Server automation demo.
# Demo chain:
# Git -> Bash -> Python -> PowerShell -> Windows Server

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PYTHON_SCRIPT="$PROJECT_ROOT/windows-demo/python/02_run_powershell_report.py"

echo "===== Windows Server Automation Demo Runner ====="

echo "--- Project root ---"
echo "$PROJECT_ROOT"

echo "--- Check Python ---"
python3 --version

echo "--- Check Python controller exists ---"
test -f "$PYTHON_SCRIPT"

echo "--- Run Python controller ---"
python3 "$PYTHON_SCRIPT"

echo
echo "===== Bash runner completed ====="
echo "Demo chain proven:"
echo "Git -> Bash -> Python -> PowerShell plan"
