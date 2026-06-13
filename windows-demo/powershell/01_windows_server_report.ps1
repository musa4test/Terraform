# 01_windows_server_report.ps1
# Safe report script for Windows Server automation demo
# This script does not change the server.

Write-Host "===== Windows Server Automation Report ====="

Write-Host "`n--- Computer name ---"
hostname

Write-Host "`n--- Windows version ---"
Get-ComputerInfo | Select-Object WindowsProductName, WindowsVersion, OsHardwareAbstractionLayer

Write-Host "`n--- IP configuration ---"
Get-NetIPAddress |
Where-Object {$_.AddressFamily -eq "IPv4"} |
Select-Object InterfaceAlias, IPAddress, PrefixLength

Write-Host "`n--- Network adapters ---"
Get-NetAdapter | Select-Object Name, Status, LinkSpeed, MacAddress

Write-Host "`n--- Important services ---"
Get-Service sshd, WinRM -ErrorAction SilentlyContinue |
Select-Object Name, Status, StartType

Write-Host "`n--- Installed Windows roles/features sample ---"
Get-WindowsFeature |
Where-Object {$_.Installed -eq $true} |
Select-Object -First 20 Name, DisplayName, InstallState

Write-Host "`n===== Report completed ====="
