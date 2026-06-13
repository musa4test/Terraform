#!/usr/bin/env python3
"""
02_run_powershell_report.py

Python controller for Windows Server automation demo.

Purpose:
- Show that Python can control a PowerShell-based Windows automation workflow.
- Later, this script will copy the PowerShell script to Windows Server and run it over SSH.
"""

from pathlib import Path
import subprocess
import sys

# Editable variables
WINDOWS_IP = "CHANGE_ME_WINDOWS_IP"
WINDOWS_USER = "Administrator"

BASE_DIR = Path(__file__).resolve().parents[1]
POWERSHELL_SCRIPT = BASE_DIR / "powershell" / "01_windows_server_report.ps1"


def run_command(command: list[str]) -> None:
    print(f"\nRunning command:\n{' '.join(command)}\n")
    subprocess.run(command, check=True)


def main() -> int:
    print("===== Python to PowerShell Demo Controller =====")

    print(f"Base folder: {BASE_DIR}")
    print(f"PowerShell script: {POWERSHELL_SCRIPT}")

    if not POWERSHELL_SCRIPT.exists():
        print("ERROR: PowerShell script not found.")
        return 1

    print("\nCurrent mode: DRY RUN")
    print("This confirms the Python controller can find the PowerShell script.")
    print("Later we will edit WINDOWS_IP and WINDOWS_USER, then enable real SSH execution.")

    print("\nPlanned future commands:")
    print(f"scp {POWERSHELL_SCRIPT} {WINDOWS_USER}@{WINDOWS_IP}:C:/Temp/01_windows_server_report.ps1")
    print(f"ssh {WINDOWS_USER}@{WINDOWS_IP} powershell.exe -ExecutionPolicy Bypass -File C:/Temp/01_windows_server_report.ps1")

    print("\n===== Python controller check completed =====")
    return 0


if __name__ == "__main__":
    sys.exit(main())
