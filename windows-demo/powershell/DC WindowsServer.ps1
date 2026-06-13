# ======================================================================
# Danish key board setting 
# ======================================================================

Set-WinUserLanguageList -LanguageList da-DK -Force
$current = Get-WinUserLanguageList
$current.Add("da-DK")
Set-WinUserLanguageList $current -Force
Set-WinDefaultInputMethodOverride -InputTip "0406:00000406"

#or

$LangList = Get-WinUserLanguageList
$LangList[0].InputMethodTips.Clear()
$LangList[0].InputMethodTips.Add("0406:00000406")
Set-WinUserLanguageList $LangList -Force


# ======================================================================
# Always update 
# ======================================================================

Update-Help

# Do you have the Hyper-V module available?
Get-Module -ListAvailable Hyper-V

# Are you actually on the Hyper-V host?
Get-VM  # if you get a list of VMs you're on a host, otherwise error
Get-Service vmms  # Hyper-V Virtual Machine Management service

# Full role + management tools (reboot required)
Install-WindowsFeature -Name Hyper-V -IncludeManagementTools -Restart

# Install Hyper-V PowerShell tools (no GUI role components)
Install-WindowsFeature -Name Hyper-V-PowerShell


Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All

dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
wsl --set-default-version 2
wsl --list --verbose


Restart-Computer


# ======================================================================
# STEP 1: TESTING + TROUBLESHOOTING COMMANDS
# ======================================================================
#--------------------------------------------------------------------------------------------------
# TESTING  network connected and status 
Get-NetIPAddress 
Get-NetIPAddress | Format-table 
Get-NetIPConfiguration 

# Hent netværkskortets navn hent interface Indeks eller interface Alias 
Get-NetAdapter  

# TEST VM      
Get-VMNetworkAdapter -VMName "HQ-DC01" | Select-Object VMName, Name, SwitchName, MacAddress
Get-VMSwitch | Select-Object Name, SwitchType, NetAdapterInterfaceDescription
Test-Connection -ComputerName 192.168.60.10 -Count 3

route -p add 192.168.39.0 mask 255.255.255.0 192.168.60.10

# 192.168.39.0 my home network Windows IP Configuration

Ethernet adapter Ethernet:

   Connection-specific DNS Suffix  . : 
   Link-local IPv6 Address . . . . . : fe80::6037:dad8:c63f:f1f6%5
   IPv4 Address. . . . . . . . . . . : 192.168.60.10
   Subnet Mask . . . . . . . . . . . : 255.255.255.0
   Default Gateway . . . . . . . . . : 192.168.60.254

Ethernet adapter Ethernet 2:

   Connection-specific DNS Suffix  . : jensen.local
   Link-local IPv6 Address . . . . . : fe80::d19e:94c0:298:fd91%3
   IPv4 Address. . . . . . . . . . . : 192.168.39.133
   Subnet Mask . . . . . . . . . . . : 255.255.255.0
   Default Gateway . . . . . . . . . : 192.168.39.1


# VERIFY ROUTING TABLE

Test-Connection -ComputerName 192.168.39.133 -Count 3

tracert 192.168.39.1
tracert 8.8.8.8

Get-NetRoute -AddressFamily IPv4

Get-NetAdapter | Select-Object Name, InterfaceDescription, ifIndex, Status | Sort-Object ifIndex
Get-NetAdapter | Select-Object ifIndex, Name, LinkSpeed, MacAddress


# TESTING ROLES
 
# Tjek installationen 
Get-WindowsFeature | Where-Object {$_.InstallState -eq "Installed"} 
Get-WindowsFeature -ComputerName DC1 


# TESTING DNS  
Get-DnsServerResourceRecord -ZoneName "MMS.local"
Get-DnsServerZone -Name "MMS.local"

Get-DnsServerZone
Get-DnsServerResourceRecord -ZoneName "MMS.local"
Get-DnsServerResourceRecord -ZoneName "MMS.local" -RRType "A"
Get-DnsServerResourceRecord -ZoneName "MMS.local" -Name "hq-dc01"
Get-DnsServerResourceRecord -ComputerName "HQ-DC01" -ZoneName "MMS.local" -Name "hq-dc01"

Get-DnsServerZone -Name "60.168.192.in-addr.arpa"   # adjust to your reverse zone name
Get-DnsServerResourceRecord -ZoneName "10.168.192.in-addr.arpa" -RRType PTR

Get-DnsServerResourceRecord -ZoneName "MMS.local" -Name "hq-dc01" | Select-Object -Property HostName,RecordType,RecordData



# TESTING DHCP
# Verify Scopes and Reservations 
Get-DhcpServerv4Scope | Format-Table -AutoSize 

Get-DhcpServerv4Reservation | Format-Table -AutoSize 

# TESTING Brugere  
# Finiding af brugere 
Get-ADUser -Identity “soho” -Properties * 

Get-ADGroupMember "soho"
  
$logonDate = (get-date).AddDays(-30) 
Get-ADUser -Filter{lastLogon -le $logonDate} 
 
# Deaktiveret bruger 
Get-ADUser -Filter{enabled -ne $True} 

#Check Group Type (DL or Security)
Get-ADGroup -Identity Direktion -Properties GroupCategory | Select-Object Name, GroupCategory
 
#Verifying Permissions and Access Control
Get-Acl -Path "\\DC1\Direktion" | Format-List 


# TESTING FOLDER STRUCTURE
tree "C:\MMS" /f

Get-ChildItem -Path 'C:\MMS' -Recurse -Force | Select-Object FullName

cmd /c "tree C:\MMS /f"



# TESTING FILE  PERMISSION
 # Check and Set NTFS permissions on directories

# Check permission
$BaseMap = "C:\MMS"

icacls "$BaseMap\"
icacls "$BaseMap\Direktion"
icacls "$BaseMap\Direktion\AdminOpgaver" 
icacls "$BaseMap\Salg" 
icacls "$BaseMap\Indkøb"
icacls "$BaseMap\Administration" 
icacls "$BaseMap\Personale"

icacls "$BaseMap\Personale\Personnalesager"
icacls "$BaseMap\Økonomi" 
icacls "$BaseMap\IT-afdeling"
icacls "$BaseMap\IT-afdeling\Programmer"
icacls "$BaseMap\Produktion\Production"
icacls "$BaseMap\Produktion\Lager" 
icacls "$BaseMap\Produktion\Reparation"
icacls "$BaseMap\Produktion\Reparation\Repsedler" 
icacls "$BaseMap\Manualer" 
icacls "$BaseMap\Manualer" 


# TESTING FILE SHARE 
#  Checking Network shares if exist
Get-SmbShare


# TESTING GPO
Get-GPO -All | select-object -ExpandProperty Displayname 

# TESTING BACKUP
Get-WinEvent -LogName Microsoft-Windows-Backup 

# TESTING QUOTA

fsutil quota query C:


# ======================================================================
## Physical computer  DC SETUP ##########################################
# ======================================================================

# Skift navn på pc og servere 
Rename-Computer HQ-DC01 –Restart 
 
# Indstilling af IP-adressC: rigtig pc 
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.3 -PrefixLength 16 -DefaultGateway 192.168.1.1 
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.1.1

Set-DnsClientServerAddress -InterfaceIndex 2 -ServerAddresses ("192.168.1.3", "127.0.0.1")
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses ("192.168.1.3", "127.0.0.1")

 # Virtuel pc: InterfaceIndex (f.eks. 4). Du skal bruge det tal, kommandoen returnerer  
New-NetIPAddress –InterfaceIndex 4 –IPAddress 192.168.1.2 -DefaultGateway 192.168.1.1 –PrefixLength 24  

Set-DNSClientServerAddress –InterfaceIndex 4 –ServerAddresses 192.168.


# ======================================================================
# CLEANUP OLD SWITCHES + VMS
# ======================================================================
Get-VMSwitch | Where-Object { $_.Name -ne "Default Switch" } | Remove-VMSwitch -Force
#Get-VM | Remove-VM -Force
#Remove-Item -Recurse -Force "D:\VMs2\*" -ErrorAction SilentlyContinue

# ======================================================================
# VARIABLES
# ======================================================================

$BasePath   = "D:\VMs2"
$ISO_Server = "D:\ISO\S22.iso"
$ISO_Client = "D:\ISO\Win11.iso"
#$ISO_DC     = "D:\ISO\autounattend_server.iso"
#$ISO_RODC   = "D:\ISO\autounattend_rodc.iso"
#$ISO_ClientAU = "D:\ISO\autounattend_client.iso"

# ======================================================================
# CREATE SWITCHES
# ======================================================================
# ===== VARS (edit if needed) =====
$WANSwitch     = "WAN-SW"
$HQSwitch      = "HQ-SW"
$OdenseSwitch  = "Odense-SW"
$AarhusSwitch  = "Aarhus-SW"
$WANAdapter    = "Ethernet"   # physical adapter to bind WAN-SW to

# ======================================================================
# CREATE SWITCHES (no loops, each command separate)
# ======================================================================

if (!(Get-VMSwitch -Name $WANSwitch -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name $WANSwitch -NetAdapterName $WANAdapter -AllowManagementOS $true
}

if (!(Get-VMSwitch -Name $HQSwitch -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name $HQSwitch -SwitchType Internal
}

if (!(Get-VMSwitch -Name $OdenseSwitch -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name $OdenseSwitch -SwitchType Internal
}

if (!(Get-VMSwitch -Name $AarhusSwitch -ErrorAction SilentlyContinue)) {
    New-VMSwitch -Name $AarhusSwitch -SwitchType Internal
}


# find the exact adapter name first
Get-NetAdapter

# then create the external vSwitch (no -SwitchType)
New-VMSwitch -Name 'MMS' -NetAdapterName 'Ethernet' -AllowManagementOS $true



# ======================================================================
# HQ - Domain Controller
# ======================================================================
New-VM -Name HQ-DC01 -MemoryStartupBytes 2GB -NewVHDPath "$BasePath\HQ-DC01\HQ-DC01.vhdx" -NewVHDSizeBytes 100GB -SwitchName $HQSwitch -Generation 2 -Path "$BasePath\HQ-DC01"
Set-VM -Name HQ-DC01 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 512MB -MemoryMaximumBytes 4GB
Add-VMNetworkAdapter -VMName HQ-DC01 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName HQ-DC01 -Path $ISO_Server
Set-VMFirmware -VMName HQ-DC01 -FirstBootDevice (Get-VMDvdDrive -VMName HQ-DC01)

# HQ - File/Backup Server
New-VM -Name HQ-SRV01 -MemoryStartupBytes 2GB -NewVHDPath "$BasePath\HQ-SRV01\HQ-SRV01.vhdx" -NewVHDSizeBytes 100GB -SwitchName $HQSwitch -Generation 2 -Path "$BasePath\HQ-SRV01"
Set-VM -Name HQ-SRV01 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 512MB -MemoryMaximumBytes 4GB
Add-VMNetworkAdapter -VMName HQ-SRV01 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName HQ-SRV01 -Path $ISO_Server
Set-VMFirmware -VMName HQ-SRV01 -FirstBootDevice (Get-VMDvdDrive -VMName HQ-SRV01)

# HQ - Application Server
New-VM -Name HQ-SRV02 -MemoryStartupBytes 2GB -NewVHDPath "$BasePath\HQ-SRV02\HQ-SRV02.vhdx" -NewVHDSizeBytes 100GB -SwitchName $HQSwitch -Generation 2 -Path "$BasePath\HQ-SRV02"
Set-VM -Name HQ-SRV02 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 512MB -MemoryMaximumBytes 4GB
Add-VMNetworkAdapter -VMName HQ-SRV02 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName HQ-SRV02 -Path $ISO_Server
Set-VMFirmware -VMName HQ-SRV02 -FirstBootDevice (Get-VMDvdDrive -VMName HQ-SRV02)

# HQ - Client
New-VM -Name HQ-CL01 -MemoryStartupBytes 1GB -NewVHDPath "$BasePath\HQ-CL01\HQ-CL01.vhdx" -NewVHDSizeBytes 60GB -SwitchName $HQSwitch -Generation 2 -Path "$BasePath\HQ-CL01"
Set-VM -Name HQ-CL01 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 256MB -MemoryMaximumBytes 2GB
Add-VMNetworkAdapter -VMName HQ-CL01 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName HQ-CL01 -Path $ISO_Client
Set-VMFirmware -VMName HQ-CL01 -FirstBootDevice (Get-VMDvdDrive -VMName HQ-CL01)

# ======================================================================
# Odense - RODC + Client
# ======================================================================
New-VM -Name ODN-RODC -MemoryStartupBytes 2GB -NewVHDPath "$BasePath\ODN-RODC\ODN-RODC.vhdx" -NewVHDSizeBytes 80GB -SwitchName $OdenseSwitch -Generation 2 -Path "$BasePath\ODN-RODC"
Set-VM -Name ODN-RODC -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 512MB -MemoryMaximumBytes 4GB
Add-VMNetworkAdapter -VMName ODN-RODC -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName ODN-RODC -Path $ISO_Server
Set-VMFirmware -VMName ODN-RODC -FirstBootDevice (Get-VMDvdDrive -VMName ODN-RODC)

New-VM -Name ODN-CL01 -MemoryStartupBytes 1GB -NewVHDPath "$BasePath\ODN-CL01\ODN-CL01.vhdx" -NewVHDSizeBytes 60GB -SwitchName $OdenseSwitch -Generation 2 -Path "$BasePath\ODN-CL01"
Set-VM -Name ODN-CL01 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 256MB -MemoryMaximumBytes 2GB
Add-VMNetworkAdapter -VMName ODN-CL01 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName ODN-CL01 -Path $ISO_Client
Set-VMFirmware -VMName ODN-CL01 -FirstBootDevice (Get-VMDvdDrive -VMName ODN-CL01)

# ======================================================================
# Aarhus - RODC + Client
# ======================================================================
New-VM -Name AAR-RODC -MemoryStartupBytes 2GB -NewVHDPath "$BasePath\AAR-RODC\AAR-RODC.vhdx" -NewVHDSizeBytes 80GB -SwitchName $AarhusSwitch -Generation 2 -Path "$BasePath\AAR-RODC"
Set-VM -Name AAR-RODC -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 512MB -MemoryMaximumBytes 4GB
Add-VMNetworkAdapter -VMName AAR-RODC -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName AAR-RODC -Path $ISO_Server
Set-VMFirmware -VMName AAR-RODC -FirstBootDevice (Get-VMDvdDrive -VMName AAR-RODC)

New-VM -Name AAR-CL01 -MemoryStartupBytes 1GB -NewVHDPath "$BasePath\AAR-CL01\AAR-CL01.vhdx" -NewVHDSizeBytes 60GB -SwitchName $AarhusSwitch -Generation 2 -Path "$BasePath\AAR-CL01"
Set-VM -Name AAR-CL01 -ProcessorCount 2 -DynamicMemory -MemoryMinimumBytes 256MB -MemoryMaximumBytes 2GB
Add-VMNetworkAdapter -VMName AAR-CL01 -SwitchName $WANSwitch -Name "WAN"
Add-VMDvdDrive -VMName AAR-CL01 -Path $ISO_Client
Set-VMFirmware -VMName AAR-CL01 -FirstBootDevice (Get-VMDvdDrive -VMName AAR-CL01)


<#
    VLAN Tagging Script for Hyper-V VMs
    - Works with a single External vSwitch connected to a Cisco trunk
    - Set VLAN per VM to place it in the correct subnet/scope
    - Edit VM names and VLAN IDs as needed
#>


# =========================
# Vlan Tagging : GLOBAL SETTINGS
# =========================
$ExternalSwitch = "External-SW"   # <-- Change to your External vSwitch name

# =========================
# HQ - BALLERUP
# =========================
# VLAN 10 – Sales
Set-VMNetworkAdapterVlan -VMName "HQ-Sales-VM" -Access -VlanId 10
# VLAN 20 – Development
Set-VMNetworkAdapterVlan -VMName "HQ-Dev-VM" -Access -VlanId 20
# VLAN 30 – Production
Set-VMNetworkAdapterVlan -VMName "HQ-Prod-VM" -Access -VlanId 30
# VLAN 40 – IT
Set-VMNetworkAdapterVlan -VMName "HQ-IT-VM" -Access -VlanId 40
# VLAN 60 – Domain Controller / Server Network
Set-VMNetworkAdapterVlan -VMName "HQ-DC01" -Access -VlanId 60
# VLAN 99 – Management
Set-VMNetworkAdapterVlan -VMName "HQ-MGMT-VM" -Access -VlanId 99

# =========================
# ODENSE
# =========================
# VLAN 110 – Production
Set-VMNetworkAdapterVlan -VMName "ODN-Prod-VM" -Access -VlanId 110
# VLAN 120 – Development
Set-VMNetworkAdapterVlan -VMName "ODN-Dev-VM" -Access -VlanId 120
# VLAN 130 – Sales
Set-VMNetworkAdapterVlan -VMName "ODN-Sales-VM" -Access -VlanId 130
# VLAN 160 – RODC / Servers
Set-VMNetworkAdapterVlan -VMName "ODN-RODC" -Access -VlanId 160
# VLAN 199 – Management
Set-VMNetworkAdapterVlan -VMName "ODN-MGMT-VM" -Access -VlanId 199

# =========================
# AARHUS
# =========================
# VLAN 210 – Production
Set-VMNetworkAdapterVlan -VMName "AAR-Prod-VM" -Access -VlanId 210
# VLAN 220 – Development
Set-VMNetworkAdapterVlan -VMName "AAR-Dev-VM" -Access -VlanId 220
# VLAN 230 – Sales
Set-VMNetworkAdapterVlan -VMName "AAR-Sales-VM" -Access -VlanId 230
# VLAN 260 – RODC / Servers
Set-VMNetworkAdapterVlan -VMName "AAR-RODC" -Access -VlanId 260
# VLAN 299 – Management
Set-VMNetworkAdapterVlan -VMName "AAR-MGMT-VM" -Access -VlanId 299

# =========================
# OPTIONAL: VERIFY VLAN TAGS
# =========================
Get-VMNetworkAdapter | Select-Object VMName, SwitchName, @{Name='VLAN';Expression={$_.VlanSetting.AccessVlanId}}

# show all VMs (should list AAR-RODC on the host)
Get-VM | Format-Table Name, State, CPUUsage, MemoryAssigned -AutoSize

# list network adapters for the VM (names + switch)
Get-VMNetworkAdapter -VMName "AAR-RODC" | Format-Table -Auto Name, SwitchName, MacAddress, Status

# if VM has multiple adapters, get detailed info
Get-VMNetworkAdapter -VMName "AAR-RODC" | Format-List *

# set VLAN on a specific adapter (replace <adapter name> if multiple)
Set-VMNetworkAdapterVlan -VMName "AAR-RODC" -VMNetworkAdapterName "Network Adapter" -Access -VlanId 260

# verify the VLAN setting after change
Get-VMNetworkAdapter -VMName "AAR-RODC" | Format-List Name, SwitchName, VlanSettingData, *Vlan*



# Run this in PowerShell as Administrator

# 1. Check if Hyper-V PowerShell module exists
if (-not (Get-Module -ListAvailable -Name Hyper-V)) {
    Write-Host "Hyper-V PowerShell module not found. Installing..."
    Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Management-PowerShell -All -NoRestart
    Write-Host "Installation complete. Please restart your computer and re-run this script."
    exit
}

# 2. Import Hyper-V module
Import-Module Hyper-V -ErrorAction Stop
Write-Host "Hyper-V module imported successfully."

# 3. Run the VLAN command
$vmName = "AAR-RODC"
$vlanId = 260

try {
    Set-VMNetworkAdapterVlan -VMName $vmName -Access -VlanId $vlanId
    Write-Host "VLAN $vlanId successfully applied to VM '$vmName'."
}
catch {
    Write-Host "Failed to set VLAN. Error details:"
    Write-Host $_
}


<#
    Set-VM-VLANs-Static.ps1
    -----------------------
    Static VLAN tagging script for all VMs across 3 locations.
    - Edit VM names and VLAN IDs to match your setup.
    - Requires an External vSwitch connected to a trunk port.
#>

# ========== Global Settings ==========
$ExternalSwitch = "External-SW"   # <-- Change this if your External vSwitch is named differently

Write-Host "=== VLAN Tagging - Static Configuration ===" -ForegroundColor Cyan

# =========================
# HQ - BALLERUP
# =========================
Set-VMNetworkAdapterVlan -VMName "HQ-DC01"       -Access -VlanId 60
Set-VMNetworkAdapterVlan -VMName "HQ-Sales-VM"   -Access -VlanId 10
Set-VMNetworkAdapterVlan -VMName "HQ-Dev-VM"     -Access -VlanId 20
Set-VMNetworkAdapterVlan -VMName "HQ-Prod-VM"    -Access -VlanId 30
Set-VMNetworkAdapterVlan -VMName "HQ-IT-VM"      -Access -VlanId 40
Set-VMNetworkAdapterVlan -VMName "HQ-MGMT-VM"    -Access -VlanId 99

# =========================
# ODENSE
# =========================
Set-VMNetworkAdapterVlan -VMName "ODN-RODC"      -Access -VlanId 160
Set-VMNetworkAdapterVlan -VMName "ODN-Prod-VM"   -Access -VlanId 110
Set-VMNetworkAdapterVlan -VMName "ODN-Dev-VM"    -Access -VlanId 120
Set-VMNetworkAdapterVlan -VMName "ODN-Sales-VM"  -Access -VlanId 130
Set-VMNetworkAdapterVlan -VMName "ODN-MGMT-VM"   -Access -VlanId 199

# =========================
# AARHUS
# =========================
Set-VMNetworkAdapterVlan -VMName "AAR-RODC"      -Access -VlanId 260
Set-VMNetworkAdapterVlan -VMName "AAR-Prod-VM"   -Access -VlanId 210
Set-VMNetworkAdapterVlan -VMName "AAR-Dev-VM"    -Access -VlanId 220
Set-VMNetworkAdapterVlan -VMName "AAR-Sales-VM"  -Access -VlanId 230
Set-VMNetworkAdapterVlan -VMName "AAR-MGMT-VM"   -Access -VlanId 299

# =========================
# Verify
# =========================
Write-Host "`n✅ VLAN tagging complete. Current configuration:" -ForegroundColor Green
Get-VMNetworkAdapter | Select VMName, SwitchName, @{Name='VLAN';Expression={$_.VlanSetting.AccessVlanId}}


<#
    Set-VM-VLANs-Interactive.ps1
    ---------------------------
    Interactive VLAN tagging script.
    - Enter VM names and VLAN IDs when prompted.
    - Type 'done' to stop entering VMs.
#>

Write-Host "=== VLAN Tagging - Interactive Mode ===" -ForegroundColor Cyan
Write-Host "Enter VM names and VLAN IDs one by one. Type 'done' when finished.`n" -ForegroundColor Yellow

while ($true) {
    $vmName = Read-Host "Enter VM Name (or 'done' to finish)"
    if ($vmName -eq "done") { break }

    $vlanId = Read-Host "Enter VLAN ID for $vmName"
    if (-not ($vlanId -as [int])) {
        Write-Host "❌ VLAN ID must be a number. Try again." -ForegroundColor Red
        continue
    }

    try {
        Set-VMNetworkAdapterVlan -VMName $vmName -Access -VlanId $vlanId -ErrorAction Stop
        Write-Host "✅ VLAN $vlanId applied to $vmName" -ForegroundColor Green
    }
    catch {
        Write-Host "❌ Failed to apply VLAN on $vmName. $_" -ForegroundColor Red
    }
}

Write-Host "`n📊 Final VLAN assignments:" -ForegroundColor Cyan
Get-VMNetworkAdapter | Select VMName, SwitchName, @{Name='VLAN';Expression={$_.VlanSetting.AccessVlanId}}


# ======================================================
# NAT + Routing Script for Hyper-V Lab → School Network
# Using .254 as gateway (HSRP VIP on Cisco)
# ======================================================

# 1️⃣ Enable IP routing on the host
Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters" -Name "IPEnableRouter" -Value 1 -Force

# 2️⃣ Define all VLAN subnets
$vlans = @(
    "192.168.10.0/24",  # HQ_Prod
    "192.168.20.0/24",  # HQ_Dev
    "192.168.30.0/24",  # HQ_Sales
    "192.168.40.0/24",  # HQ_Finance
    "192.168.50.0/24",  # HQ_HR
    "192.168.60.0/24",  # HQ_IT
    "192.168.70.0/24",  # HQ_Apps
    "192.168.99.0/24",  # HQ_Mgmt

    "192.168.110.0/24", # ODN_Prod
    "192.168.120.0/24", # ODN_Dev
    "192.168.130.0/24", # ODN_Sales
    "192.168.140.0/24", # ODN_Finance
    "192.168.150.0/24", # ODN_HR
    "192.168.160.0/24", # ODN_IT
    "192.168.170.0/24", # ODN_Apps
    "192.168.199.0/24", # ODN_Mgmt

    "192.168.210.0/24", # AAR_Prod
    "192.168.220.0/24", # AAR_Dev
    "192.168.230.0/24", # AAR_Sales
    "192.168.240.0/24", # AAR_Finance
    "192.168.250.0/24", # AAR_HR
    "192.168.215.0/24", # AAR_IT
    "192.168.225.0/24", # AAR_Apps
    "192.168.200.0/24"  # AAR_Mgmt
)

# ⚠️ NOTE:
# We are NOT assigning IPs (.1) to the host here because .254 is the Cisco HSRP VIP.
# The host will NAT any traffic from these subnets regardless.

# 3️⃣ Create NAT rules for each subnet
foreach ($vlan in $vlans) {
    try {
        $natName = "NAT_" + ($vlan.Split('/')[0] -replace "\.","_")
        New-NetNat -Name $natName -InternalIPInterfaceAddressPrefix $vlan -ErrorAction Stop
        Write-Host "🌐 NAT enabled for $vlan" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ NAT already exists for $vlan or cannot be created." -ForegroundColor Yellow
    }
}

# 4️⃣ Display NAT configuration and sessions
Write-Host "`n=== Active NAT Rules ===" -ForegroundColor Cyan
Get-NetNat | Format-Table Name, InternalIPInterfaceAddressPrefix

Write-Host "`n=== Current Routes for Lab Networks ===" -ForegroundColor Cyan
Get-NetRoute | Where-Object { $_.DestinationPrefix -like "192.168.*" } | Format-Table DestinationPrefix, InterfaceAlias, NextHop

# ===============================================
# Add VLAN-Tagged NICs to All Lab VMs
# Robin - FATS Technologies A/S
# ===============================================

# Set the name of your external virtual switch
$ExternalSwitch = "WAN-SW"

# Define VLAN assignments per site
$VLANs = @(
    @{ VM = "01 HQ-DC01";     Name = "HQ-IT";       VlanId = 60 },
    @{ VM = "02 HQ-SRV01";    Name = "HQ-Apps";     VlanId = 70 },
    @{ VM = "03 HQ-File";     Name = "HQ-Prod";     VlanId = 10 },
    @{ VM = "04 HQ-Client";   Name = "HQ-Sales";    VlanId = 30 },
    @{ VM = "05 ODN-RODC";    Name = "ODN-Prod";    VlanId = 110 },
    @{ VM = "06 ODN-SRV01";   Name = "ODN-Dev";     VlanId = 120 },
    @{ VM = "07 AAR-RODC";    Name = "AAR-Prod";    VlanId = 210 },
    @{ VM = "08 AAR-SRV01";   Name = "AAR-Dev";     VlanId = 220 }
)

foreach ($entry in $VLANs) {
    $vmName   = $entry.VM
    $nicName  = $entry.Name
    $vlanId   = $entry.VlanId

    Write-Host "➡️ Adding NIC '$nicName' (VLAN $vlanId) to $vmName ..." -ForegroundColor Cyan

    # 1️⃣ Add a new network adapter to the VM
    Add-VMNetworkAdapter -VMName $vmName -SwitchName $ExternalSwitch -Name $nicName -ErrorAction SilentlyContinue

    # 2️⃣ Enable VLAN tagging
    Set-VMNetworkAdapterVlan -VMName $vmName -VMNetworkAdapterName $nicName -Access -VlanId $vlanId

    # 3️⃣ Enable MAC spoofing (optional but useful for DHCP relay scenarios)
    Set-VMNetworkAdapter -VMName $vmName -VMNetworkAdapterName $nicName -MacAddressSpoofing On

    Write-Host "✅ Added VLAN $vlanId adapter '$nicName' to $vmName" -ForegroundColor Green
}

Write-Host "`n🎉 VLAN-tagged NICs have been added successfully to all defined VMs!" -ForegroundColor Yellow

# Optional: list all network adapters on all VMs
Get-VMNetworkAdapter | Select-Object VMName, Name, SwitchName, VlanSetting


# -------------------------
# Host: Create & attach 2 VHDX per VM (if missing)
# -------------------------
Import-Module Hyper-V

$BasePath = "D:\Hyper-V\VHDs"        # <- change to your base path
$VMList = @('HQ-DC01','HQ-SRV01','HQ-SRV02','HQ-CL01','ODN-RODC','ODN-CL01','AAR-RODC','AAR-CL01')
$DataDiskSize = 100GB                # size for each data disk (adjust if needed)
$VhdType = 'Dynamic'                # Dynamic or Fixed

foreach ($vm in $VMList) {
    $vmFolder = Join-Path $BasePath $vm
    if (-not (Test-Path $vmFolder)) { New-Item -Path $vmFolder -ItemType Directory -Force | Out-Null }

    # define vhd paths
    $vhd1 = Join-Path $vmFolder ("{0}-Data1.vhdx" -f $vm)
    $vhd2 = Join-Path $vmFolder ("{0}-Data2.vhdx" -f $vm)

    # create VHDs if missing
    if (-not (Test-Path $vhd1)) {
        Write-Host "Creating $vhd1"
        New-VHD -Path $vhd1 -SizeBytes $DataDiskSize -Dynamic:$($VhdType -eq 'Dynamic') | Out-Null
    } else { Write-Host "$vhd1 already exists - skipping creation" }

    if (-not (Test-Path $vhd2)) {
        Write-Host "Creating $vhd2"
        New-VHD -Path $vhd2 -SizeBytes $DataDiskSize -Dynamic:$($VhdType -eq 'Dynamic') | Out-Null
    } else { Write-Host "$vhd2 already exists - skipping creation" }

    # attach if not already attached
    $existingVhds = Get-VMHardDiskDrive -VMName $vm -ErrorAction SilentlyContinue
    $attachedPaths = $existingVhds.Path

    function Get-Next-ScsiLocation($vmName) {
        $used = (Get-VMHardDiskDrive -VMName $vmName -ErrorAction SilentlyContinue |
                 Where-Object { $_.ControllerType -eq 'SCSI' } |
                 Select-Object -ExpandProperty ControllerLocation) -as [int[]]
        if (-not $used) { $used = @() }
        for ($i=0; $i -lt 64; $i++) {
            if ($used -notcontains $i) { return $i }
        }
        throw "No free SCSI location available for VM $vmName"
    }

    if ($attachedPaths -notcontains $vhd1) {
        $loc = Get-Next-ScsiLocation -vmName $vm
        Add-VMHardDiskDrive -VMName $vm -Path $vhd1 -ControllerType SCSI -ControllerNumber 0 -ControllerLocation $loc
        Write-Host "Attached $vhd1 to $vm (SCSI location $loc)"
    } else { Write-Host "$vhd1 already attached to $vm - skipping" }

    if ($attachedPaths -notcontains $vhd2) {
        $loc = Get-Next-ScsiLocation -vmName $vm
        Add-VMHardDiskDrive -VMName $vm -Path $vhd2 -ControllerType SCSI -ControllerNumber 0 -ControllerLocation $loc
        Write-Host "Attached $vhd2 to $vm (SCSI location $loc)"
    } else { Write-Host "$vhd2 already attached to $vm - skipping" }
}


# ======================================================================
# STEP 2: NETWORK CONFIGURATION (HQ-DC01 Example)
# ======================================================================




# INSIDE VMs #####################################################################################################

# HQ-DC01 (Domain Controller)
Rename-Computer -NewName "HQ-DC01" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.10 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","127.0.0.1")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# HQ-SRV01 (File/Backup)
Rename-Computer -NewName "HQ-SRV01" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.11 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8") 

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# HQ-SRV02 (Application)
Rename-Computer -NewName "HQ-SRV02" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.12 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# HQ-CL01 (Client)
Rename-Computer -NewName "HQ-CL01" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.20 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# ODN-RODC (Odense RODC)
Rename-Computer -NewName "ODN-RODC" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.21 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# ODN-CL01 (Odense Client)
Rename-Computer -NewName "ODN-CL01" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.22 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# AAR-RODC (Aarhus RODC)
Rename-Computer -NewName "AAR-RODC" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.23 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart

# AAR-CL01 (Aarhus Client)
Rename-Computer -NewName "AAR-CL01" -Force
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.1.24 -PrefixLength 24 -DefaultGateway 192.168.1.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses @("192.168.1.10","8.8.8.8")

# create credential from plain text (insecure but works)
$domCred = New-Object System.Management.Automation.PSCredential(
  'MMS\Administrator',
  (ConvertTo-SecureString 'Passw0rd' -AsPlainText -Force)
)

# join domain and restart
Add-Computer -DomainName 'MMS.local' -Credential $domCred -Force -Restart


#####################################################################################################################
# VERY IMPORTANT

# EXTERNAL AND INTERNAL SWITCH CONNECTION SHARE
###############################################################################

# IP router in VM run inside the DC VM as Admin : HQ-DC01

Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters' -Name 'IPEnableRouter' -Value 1
# allow forwarding traffic through firewall (temporary easy rule)
New-NetFirewallRule -DisplayName "Allow IP Forwarding (lab)" -Direction Inbound -Action Allow -Protocol Any -Profile Any
# reboot to apply IP routing
Restart-Computer -Force

Get-NetIPConfiguration
Get-NetRoute | Sort-Object DestinationPrefix


route -p add 192.168.39.0 mask 255.255.255.0 192.168.60.10

New-NetRoute -DestinationPrefix "192.168.39.0/24" -NextHop 192.168.60.10 -InterfaceIndex (Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1).ifIndex


# TEST FROM ANY COMPUTER

Test-Connection -ComputerName 192.168.39.133 -Count 3
tracert 192.168.39.133



# ======================================================================
# VARIABLES
# ======================================================================

# --- HQ SERVER IPS ---
$HQ_DC01_IP      = "192.168.60.10"
$HQ_SRV01_IP     = "192.168.60.20"
$HQ_SRV02_IP     = "192.168.70.30"
$HQ_CL01_IP      = "192.168.60.100"

# --- ODN SERVER IPS ---
$ODN_RODC_IP     = "192.168.160.10"
$ODN_CL01_IP     = "192.168.160.100"

# --- AAR SERVER IPS ---
$AAR_RODC_IP     = "192.168.215.10"
$AAR_CL01_IP     = "192.168.215.100"

# --- Gateways (HSRP VIPs) ---
$GW_HQ_VLAN60    = "192.168.60.254"
$GW_HQ_VLAN70    = "192.168.70.254"
$GW_ODN_VLAN60   = "192.168.160.254"
$GW_AAR_VLAN60   = "192.168.215.254"

# --- DNS ---
$Dns_HQ_DC       = "192.168.60.10"

# --- WAN LINKS ---
$WAN_HQ_ODN_A    = "192.168.100.1"
$WAN_ODN_B       = "192.168.100.2"
$WAN_HQ_AAR_A    = "192.168.100.5"
$WAN_AAR_B       = "192.168.100.6"

# --- MOXA MAPPING ---
$Moxa_Router_HQ  = "COM25"
$Moxa_Switch_HQ  = "COM26"
$Moxa_Router_ODN = "COM27"
$Moxa_Switch_ODN = "COM28"
$Moxa_Router_AAR = "COM29"
$Moxa_Switch_AAR = "COM30"



Rename-Computer -NewName "HQ-DC01" -Force -Restart
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress $HQ_DC01_IP -PrefixLength 24 -DefaultGateway $GW_HQ_VLAN60
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses ("127.0.0.1")

# HQ-SRV01
Rename-Computer -NewName "HQ-SRV01" -Force -Restart
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress $HQ_SRV01_IP -PrefixLength 24 -DefaultGateway $GW_HQ_VLAN60
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses $Dns_HQ_DC

# HQ-SRV02
Rename-Computer -NewName "HQ-SRV02" -Force -Restart
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress $HQ_SRV02_IP -PrefixLength 24 -DefaultGateway $GW_HQ_VLAN70
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses $Dns_HQ_DC

# HQ-CL01
Rename-Computer -NewName "HQ-CL01" -Force -Restart
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress $HQ_CL01_IP -PrefixLength 24 -DefaultGateway $GW_HQ_VLAN60
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses $Dns_HQ_DC





# ======================================================================
# STEP 3: INSTALL ROLES
# ======================================================================

Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-WindowsFeature DNS -IncludeManagementTools
Install-WindowsFeature GPMC -IncludeManagementTools

Install-ADDSDomainController


# ======================================================================
# STEP 4: PROMOTE HQ-DC01 TO FOREST ROOT DC
# ======================================================================

$DomainName      = "MMS.local"
$NetBIOSName     = "MMS"
$DSRMPassword    = ConvertTo-SecureString "Passw0rd" -AsPlainText -Force
$DefaultUserPwd  = ConvertTo-SecureString "Passw0rd" -AsPlainText -Force


Install-ADDSForest `
  -DomainName $DomainName `
  -DomainNetbiosName $NetBIOSName `
  -InstallDNS `
  -SafeModeAdministratorPassword $DSRMPassword `
  -Force


# Create Sites + RODC Accounts
New-ADReplicationSite -Name "Odense-Site"
New-ADReplicationSite -Name "Aarhus-Site"

Add-ADDSReadOnlyDomainControllerAccount -DomainName $DomainName -Name "ODN-RODC" -SiteName "Odense-Site"
Add-ADDSReadOnlyDomainControllerAccount -DomainName $DomainName -Name "AAR-RODC" -SiteName "Aarhus-Site"


  
# ======================================================================
# STEP 7: RODC AURHUS AND ODENSE VMS
# ======================================================================


Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
Import-Module ADDSDeployment


# This will prompt for domain admin credential and for the DSRM password
Install-ADDSDomainController `
  -ReadOnlyReplica `
  -DomainName "MMS.local" `
  -InstallDNS `
  -SiteName "Odense" `
  -DatabasePath "C:\Windows\NTDS" `
  -LogPath "C:\Windows\NTDS" `
  -SYSVOLPath "C:\Windows\SYSVOL" `
  -NoGlobalCatalog `
  -Force



# ======================================================================
# STEP 3: INSTALL ROLES
# ======================================================================


Install-WindowsFeature RSAT-AD-PowerShell -IncludeManagementTools
Install-WindowsFeature Web-Server -IncludeManagementTools
Install-WindowsFeature Web-FTP-Server -IncludeManagementTools
Install-WindowsFeature FS-FileServer -IncludeManagementTools

# ======================================================================
# STEP56: DHCP SCOPES
# ======================================================================
Install-WindowsFeature DHCP -IncludeManagementTools

# ======================================================================
# DHCP + DNS CONFIGURATION FOR GREEN IT PROJECT (HQ, ODN, AAR)
# ======================================================================

$DomainName = "MMS.local"
$DCIPv4     = "192.168.60.10"     # HQ-DC01 IP
$DnsServers = @("192.168.60.10")

# ====== IMPORT MODULES ======
Import-Module ActiveDirectory
Import-Module GroupPolicy
Import-Module DhcpServer
Import-Module DnsServer

# ====== CLEANUP OLD CONFIG ======
Write-Host "Cleaning up old DHCP scopes + failover..."
Get-DhcpServerv4Scope | Remove-DhcpServerv4Scope -Force -ErrorAction SilentlyContinue
Get-DhcpServerv4Failover | Remove-DhcpServerv4Failover -Force -ErrorAction SilentlyContinue

# ====== DHCP: AUTHORIZE + DEFAULTS ======
Add-DhcpServerInDC -DnsName "$env:COMPUTERNAME.$DomainName" -IpAddress $DCIPv4 -ErrorAction SilentlyContinue
Set-DhcpServerv4DnsSetting -ComputerName $env:COMPUTERNAME -DynamicUpdates Always -DeleteDnsRROnLeaseExpiry $true

# ====== ROUTERS (.254 = HSRP VIPs) ======
$Routers = @{
    # HQ
    "192.168.10.0"  = "192.168.10.254"
    "192.168.20.0"  = "192.168.20.254"
    "192.168.30.0"  = "192.168.30.254"
    "192.168.40.0"  = "192.168.40.254"
    "192.168.50.0"  = "192.168.50.254"
    "192.168.60.0"  = "192.168.60.254"
    "192.168.70.0"  = "192.168.70.254"
    "192.168.99.0"  = "192.168.99.254"
    # Odense
    "192.168.110.0" = "192.168.110.254"
    "192.168.120.0" = "192.168.120.254"
    "192.168.130.0" = "192.168.130.254"
    "192.168.140.0" = "192.168.140.254"
    "192.168.150.0" = "192.168.150.254"
    "192.168.160.0" = "192.168.160.254"
    "192.168.170.0" = "192.168.170.254"
    "192.168.199.0" = "192.168.199.254"
    # Aarhus
    "192.168.210.0" = "192.168.210.254"
    "192.168.220.0" = "192.168.220.254"
    "192.168.230.0" = "192.168.230.254"
    "192.168.240.0" = "192.168.240.254"
    "192.168.250.0" = "192.168.250.254"
    "192.168.215.0" = "192.168.215.254"
    "192.168.225.0" = "192.168.225.254"
    "192.168.200.0" = "192.168.200.254"   # FIXED: Aarhus Mgmt
}

# ====== REVERSE DNS ZONES ======
foreach ($scope in $Routers.Keys) {
    try {
        Add-DnsServerPrimaryZone -NetworkId "$scope/24" -ReplicationScope "Domain" -DynamicUpdate Secure -ErrorAction Stop
        Write-Host "Created reverse zone for $scope"
    } catch {
        Write-Warning "Zone for $scope already exists, skipping..."
    }
}

# ====== DHCP SCOPES (pool .50–.200 per VLAN) ======
foreach ($scope in $Routers.Keys) {
    $octets  = $scope.Split(".")
    $base    = "$($octets[0]).$($octets[1]).$($octets[2])"
    $start   = "$base.50"
    $end     = "$base.200"
    $scopeId = $scope

    $name = switch ($scope) {
        # HQ
        "192.168.10.0"  {"HQ_Prod"}
        "192.168.20.0"  {"HQ_Dev"}
        "192.168.30.0"  {"HQ_Sales"}
        "192.168.40.0"  {"HQ_Finance"}
        "192.168.50.0"  {"HQ_HR"}
        "192.168.60.0"  {"HQ_IT"}
        "192.168.70.0"  {"HQ_Apps"}
        "192.168.99.0"  {"HQ_Mgmt"}
        # ODN
        "192.168.110.0" {"ODN_Prod"}
        "192.168.120.0" {"ODN_Dev"}
        "192.168.130.0" {"ODN_Sales"}
        "192.168.140.0" {"ODN_Finance"}
        "192.168.150.0" {"ODN_HR"}
        "192.168.160.0" {"ODN_IT"}
        "192.168.170.0" {"ODN_Apps"}
        "192.168.199.0" {"ODN_Mgmt"}
        # AAR
        "192.168.210.0" {"AAR_Prod"}
        "192.168.220.0" {"AAR_Dev"}
        "192.168.230.0" {"AAR_Sales"}
        "192.168.240.0" {"AAR_Finance"}
        "192.168.250.0" {"AAR_HR"}
        "192.168.215.0" {"AAR_IT"}
        "192.168.225.0" {"AAR_Apps"}
        "192.168.200.0" {"AAR_Mgmt"}
    }

    Write-Host "Creating DHCP Scope: $name ($scope)"
    try {
        Add-DhcpServerv4Scope -Name $name -StartRange $start -EndRange $end -SubnetMask 255.255.255.0 -State Active -ErrorAction Stop
        Set-DhcpServerv4OptionValue -ScopeId $scopeId -Router $Routers[$scope] -DnsServer $DnsServers -DnsDomain $DomainName
    } catch {
        Write-Warning "Scope $name ($scope) already exists or failed: $($_.Exception.Message)"
    }
}

# ====== DHCP FAILOVER ======
$PartnerODN = "ODN-RODC.MMS.local"
$PartnerAAR = "AAR-RODC.MMS.local"

try {
    Add-DhcpServerv4Failover -Name "HQ-ODN-Failover" `
        -ScopeId 192.168.10.0,192.168.20.0,192.168.30.0,192.168.40.0,192.168.50.0,192.168.60.0,192.168.70.0,192.168.99.0, `
                 192.168.110.0,192.168.120.0,192.168.130.0,192.168.140.0,192.168.150.0,192.168.160.0,192.168.170.0,192.168.199.0 `
        -PartnerServer $PartnerODN -SharedSecret "MMSSecret" -AutoStateTransition $true -LoadBalancePercent 50
} catch {
    Write-Warning "HQ-ODN Failover already exists or failed: $($_.Exception.Message)"
}

try {
    Add-DhcpServerv4Failover -Name "HQ-AAR-Failover" `
        -ScopeId 192.168.10.0,192.168.20.0,192.168.30.0,192.168.40.0,192.168.50.0,192.168.60.0,192.168.70.0,192.168.99.0, `
                 192.168.210.0,192.168.220.0,192.168.230.0,192.168.240.0,192.168.250.0,192.168.215.0,192.168.225.0,192.168.200.0 `
        -PartnerServer $PartnerAAR -SharedSecret "MMSSecret" -AutoStateTransition $true -LoadBalancePercent 50
} catch {
    Write-Warning "HQ-AAR Failover already exists or failed: $($_.Exception.Message)"
}

Write-Host "✅ DHCP + DNS setup complete for HQ, Odense, Aarhus."

    

# ======================================================================
#Alternate script  DHCP + DNS + FAILOVER CONFIGURATION
# Green IT Solutions (HQ, Odense, Aarhus)
# ======================================================================
# ================================
# Robust DHCP + DNS zone + Failover creator
# Run as Administrator on DHCP/DNS server (HQ-DC01)
# This script validates subnets, skips invalid ones, and logs actions.
# ================================

# CONFIG
$DomainName = "MMS.local"
$DCIPv4     = "192.168.60.10"
$DnsServers = @($DCIPv4)

$PartnerODN = "ODN-RODC.MMS.local"
$PartnerAAR = "AAR-RODC.MMS.local"

$Routers = @{
    "192.168.10.0"  = "192.168.10.254"
    "192.168.20.0"  = "192.168.20.254"
    "192.168.30.0"  = "192.168.30.254"
    "192.168.40.0"  = "192.168.40.254"
    "192.168.50.0"  = "192.168.50.254"
    "192.168.60.0"  = "192.168.60.254"
    "192.168.70.0"  = "192.168.70.254"
    "192.168.99.0"  = "192.168.99.254"

    "192.168.110.0" = "192.168.110.254"
    "192.168.120.0" = "192.168.120.254"
    "192.168.130.0" = "192.168.130.254"
    "192.168.140.0" = "192.168.140.254"
    "192.168.150.0" = "192.168.150.254"
    "192.168.160.0" = "192.168.160.254"
    "192.168.170.0" = "192.168.170.254"
    "192.168.199.0" = "192.168.199.254"

    "192.168.210.0" = "192.168.210.254"
    "192.168.220.0" = "192.168.220.254"
    "192.168.230.0" = "192.168.230.254"
    "192.168.240.0" = "192.168.240.254"
    "192.168.250.0" = "192.168.250.254"
    "192.168.261.0" = "192.168.261.254"   # <- NOTE: 261 is still invalid; script will skip it and warn
    "192.168.225.0" = "192.168.225.254"   # <- NOTE: 225 invalid; will be skipped
    "192.168.235.0" = "192.168.235.254"   # <- NOTE: 235 invalid; will be skipped
}

# The subnet list for reverse zones (can be same as Router.Keys but with /24)
$Subnets = $Routers.Keys | ForEach-Object { "$_/24" }

# Logging
$Log = "$env:TEMP\dhcp-dns-setup-$(Get-Date -Format yyyyMMdd-HHmmss).log"
"Starting run at $(Get-Date)" | Tee-Object -FilePath $Log

# Helper: validate base IPv4 (first 3 octets must be 0..255)
function Test-ValidSubnet {
    param($netWithPrefix)   # e.g. "192.168.10.0/24"
    try {
        $parts = ($netWithPrefix -split '/')[0].Split('.')
        if ($parts.Count -ne 4) { return $false }
        foreach ($p in $parts) {
            $n = [int]$p
            if ($n -lt 0 -or $n -gt 255) { return $false }
        }
        return $true
    } catch { return $false }
}

# Create reverse DNS zones (for /24s)
foreach ($subnet in $Subnets) {
    if (-not (Test-ValidSubnet $subnet)) {
        "Skipping invalid subnet: $subnet" | Tee-Object -FilePath $Log -Append
        continue
    }
    try {
        # Add-DnsServerPrimaryZone -NetworkId expects subnet (e.g. "192.168.10.0/24")
        if (-not (Get-DnsServerZone -NetworkId $subnet -ErrorAction SilentlyContinue)) {
            Add-DnsServerPrimaryZone -NetworkId $subnet -ReplicationScope "Domain" -DynamicUpdate Secure -ErrorAction Stop
            "Created DNS reverse zone for $subnet" | Tee-Object -FilePath $Log -Append
        } else {
            "DNS reverse zone already exists for $subnet" | Tee-Object -FilePath $Log -Append
        }
    } catch {
        "Failed to create reverse DNS zone for $subnet : $_" | Tee-Object -FilePath $Log -Append
    }
}

# Create DHCP scopes (Start .50 -> .200)
foreach ($scopeBase in $Routers.Keys) {
    if (-not (Test-ValidSubnet "$scopeBase/24")) {
        "Skipping invalid DHCP base '$scopeBase' (invalid octet)" | Tee-Object -FilePath $Log -Append
        continue
    }

    $octets = $scopeBase.Split('.')
    $start = "$($octets[0]).$($octets[1]).$($octets[2]).50"
    $end   = "$($octets[0]).$($octets[1]).$($octets[2]).200"

    $name = switch ($scopeBase) {
        "192.168.10.0"  {"HQ_Prod"}
        "192.168.20.0"  {"HQ_Dev"}
        "192.168.30.0"  {"HQ_Sales"}
        "192.168.40.0"  {"HQ_Finance"}
        "192.168.50.0"  {"HQ_HR"}
        "192.168.60.0"  {"HQ_IT"}
        "192.168.70.0"  {"HQ_Apps"}
        "192.168.99.0"  {"HQ_Mgmt"}

        "192.168.110.0" {"ODN_Prod"}
        "192.168.120.0" {"ODN_Dev"}
        "192.168.130.0" {"ODN_Sales"}
        "192.168.140.0" {"ODN_Finance"}
        "192.168.150.0" {"ODN_HR"}
        "192.168.160.0" {"ODN_IT"}
        "192.168.170.0" {"ODN_Apps"}
        "192.168.199.0" {"ODN_Mgmt"}

        "192.168.210.0" {"AAR_Prod"}
        "192.168.220.0" {"AAR_Dev"}
        "192.168.230.0" {"AAR_Sales"}
        "192.168.240.0" {"AAR_Finance"}
        "192.168.250.0" {"AAR_HR"}
        default {"SCOPE-$scopeBase"}
    }

    try {
        # Add scope if not exist: ScopeId must be the network address (e.g. 192.168.10.0)
        $existing = Get-DhcpServerv4Scope -ScopeId $scopeBase -ErrorAction SilentlyContinue
        if ($existing) {
            "Scope $scopeBase already exists (Name: $($existing.Name))" | Tee-Object -FilePath $Log -Append
        } else {
            Add-DhcpServerv4Scope -Name $name -StartRange $start -EndRange $end -SubnetMask "255.255.255.0" -State Active -ErrorAction Stop
            "Created DHCP scope $name ($scopeBase) -> $start - $end" | Tee-Object -FilePath $Log -Append

            # set options
            Set-DhcpServerv4OptionValue -ScopeId $scopeBase -Router $Routers[$scopeBase] -DnsServer $DnsServers -DnsDomain $DomainName
            "Set DHCP options for $scopeBase (router $($Routers[$scopeBase]))" | Tee-Object -FilePath $Log -Append
        }
    } catch {
        "Failed creating scope $scopeBase : $_" | Tee-Object -FilePath $Log -Append
    }
}

# Sample reservations (only add if scope exists)
$reservations = @(
    @{Scope='192.168.10.0'; IP='192.168.10.10'; ClientId='AA-BB-CC-10-00-01'; Name='PRN-HQ-Prod'},
    @{Scope='192.168.160.0'; IP='192.168.160.10'; ClientId='AA-BB-CC-16-00-01'; Name='ODN-RODC'},
    @{Scope='192.168.215.0'; IP='192.168.215.10'; ClientId='AA-BB-CC-26-00-01'; Name='AAR-RODC'}  # note: last one invalid - will be skipped
)
foreach ($r in $reservations) {
    if (-not (Test-ValidSubnet "$($r.Scope)/24")) {
        "Skipping reservation for invalid scope $($r.Scope)" | Tee-Object -FilePath $Log -Append
        continue
    }
    try {
        Add-DhcpServerv4Reservation -ScopeId $r.Scope -IPAddress $r.IP -ClientId $r.ClientId -Name $r.Name -Description "Reserved by script" -ErrorAction Stop
        "Added reservation $($r.IP) in $($r.Scope)" | Tee-Object -FilePath $Log -Append
    } catch {
        "Failed to add reservation $($r.IP) in $($r.Scope) : $_" | Tee-Object -FilePath $Log -Append
    }
}

# DHCP failover creation: build ScopeId array of valid scopes (only existing ones)
$allScopeIds = Get-DhcpServerv4Scope | Select-Object -ExpandProperty ScopeId
$hbSet1 = @('192.168.10.0','192.168.20.0','192.168.30.0','192.168.40.0','192.168.50.0','192.168.60.0','192.168.70.0','192.168.99.0',
            '192.168.110.0','192.168.120.0','192.168.130.0','192.168.140.0','192.168.150.0','192.168.160.0','192.168.170.0','192.168.199.0')
$hbSet1 = $hbSet1 | Where-Object { $_ -in $allScopeIds }

if ($hbSet1.Count -gt 0) {
    try {
        Add-DhcpServerv4Failover -Name "HQ-ODN-Failover" -ScopeId ($hbSet1) -PartnerServer $PartnerODN -SharedSecret "MMSSecret" -LoadBalancePercent 50 -ErrorAction Stop
        "Created failover HQ-ODN for scopes: $($hbSet1 -join ',')" | Tee-Object -FilePath $Log -Append
    } catch {
        "Failed to create HQ-ODN failover: $_" | Tee-Object -FilePath $Log -Append
    }
} else {
    "No valid scopes found for HQ-ODN failover; skipping." | Tee-Object -FilePath $Log -Append
}

$hbSet2 = @('192.168.10.0','192.168.20.0','192.168.30.0','192.168.40.0','192.168.50.0','192.168.60.0','192.168.70.0','192.168.99.0',
            '192.168.210.0','192.168.220.0','192.168.230.0','192.168.240.0','192.168.250.0')
$hbSet2 = $hbSet2 | Where-Object { $_ -in $allScopeIds }

if ($hbSet2.Count -gt 0) {
    try {
        Add-DhcpServerv4Failover -Name "HQ-AAR-Failover" -ScopeId ($hbSet2) -PartnerServer $PartnerAAR -SharedSecret "MMSSecret" -LoadBalancePercent 50 -ErrorAction Stop
        "Created failover HQ-AAR for scopes: $($hbSet2 -join ',')" | Tee-Object -FilePath $Log -Append
    } catch {
        "Failed to create HQ-AAR failover: $_" | Tee-Object -FilePath $Log -Append
    }
} else {
    "No valid scopes found for HQ-AAR failover; skipping." | Tee-Object -FilePath $Log -Append
}

"Finished at $(Get-Date)" | Tee-Object -FilePath $Log -Append
Write-Host "Script finished. Log: $Log"





# ======================================================================
# STEP 5: DNS ZONES + GATEWAY + DC RECORDS (with CNAMES)
# ======================================================================

# ====== CLEANUP OLD CONFIG ======
Write-Host "Cleaning up old DNS zones..."
Get-DnsServerZone | Remove-DnsServerZone -Force -ErrorAction SilentlyContinue


# TESTING DNS

Get-DnsServerZone
Get-DnsServerResourceRecord -ZoneName "MMS.local"
Get-DnsServerResourceRecord -ZoneName "MMS.local" -RRType "A"
Get-DnsServerResourceRecord -ZoneName "MMS.local" -Name "hq-dc01"
Get-DnsServerResourceRecord -ComputerName "HQ-DC01" -ZoneName "MMS.local" -Name "hq-dc01"

Get-DnsServerZone -Name "60.168.192.in-addr.arpa"   # adjust to your reverse zone name
Get-DnsServerResourceRecord -ZoneName "10.168.192.in-addr.arpa" -RRType PTR

Get-DnsServerResourceRecord -ZoneName "MMS.local" -Name "hq-dc01" | Select-Object -Property HostName,RecordType,RecordData








<#
  dns-build-fixed.ps1
  - Run as Administrator on DNS server
  - Creates forward zones, validated reverse zones, A records, PTRs and site-specific CNAMEs
  - Idempotent
#>

# ----- CONFIG -----
$Zone = "MMS.local"

$ForwardZones = @($Zone, "hq.$Zone", "odn.$Zone", "aar.$Zone")

$HQReverse  = "192.168.10.0","192.168.20.0","192.168.30.0","192.168.40.0","192.168.50.0","192.168.60.0","192.168.70.0","192.168.99.0"
$ODNReverse = "192.168.110.0","192.168.120.0","192.168.130.0","192.168.140.0","192.168.150.0","192.168.160.0","192.168.170.0","192.168.199.0"
$AARReverse = "192.168.210.0","192.168.220.0","192.168.230.0","192.168.240.0","192.168.250.0","192.168.215.0","192.168.225.0","192.168.200.0"
# <-- FIX invalid entries here: 215/225 are invalid if >255 — change them before running if needed

$VLANs = @{
  "HQ-Prod-GW" = "192.168.10.254"; "HQ-Dev-GW" = "192.168.20.254";
  "HQ-Sales-GW" = "192.168.30.254"; "HQ-Finance-GW" = "192.168.40.254";
  "HQ-HR-GW" = "192.168.50.254"; "HQ-IT-GW" = "192.168.60.254";
  "HQ-Apps-GW" = "192.168.70.254"; "HQ-Mgmt-GW" = "192.168.99.254";

  "ODN-Prod-GW" = "192.168.110.254"; "ODN-Dev-GW" = "192.168.120.254";
  "ODN-Sales-GW" = "192.168.130.254"; "ODN-Finance-GW" = "192.168.140.254";
  "ODN-HR-GW" = "192.168.150.254"; "ODN-IT-GW" = "192.168.160.254";
  "ODN-Apps-GW" = "192.168.170.254"; "ODN-Mgmt-GW" = "192.168.199.254";

  "AAR-Prod-GW" = "192.168.210.254"; "AAR-Dev-GW" = "192.168.220.254";
  "AAR-Sales-GW" = "192.168.230.254"; "AAR-Finance-GW" = "192.168.240.254";
  "AAR-HR-GW" = "192.168.250.254"; "AAR-IT-GW" = "192.168.215.254";   # <--- INVALID: change this to <=255
  "AAR-Apps-GW" = "192.168.225.254";                                  # <--- INVALID: change this
  "AAR-Mgmt-GW" = "192.168.200.254"
}

$DCRecords = @{
  "hq-dc01" = "192.168.60.10"
  "odn-rodc" = "192.168.160.10"
  "aar-rodc" = "192.168.215.10"   # <--- INVALID: change to a valid IP for aar-rodc
}

$Log = Join-Path $env:TEMP ("dns-build-fixed-{0:yyyyMMdd-HHmmss}.log" -f (Get-Date))
"Run started: $(Get-Date)" | Out-File -FilePath $Log -Encoding utf8

# ----- Helpers -----
function Test-IPv4 { param($ip) if (-not $ip) {return $false}; $parts=$ip.Split('.'); if ($parts.Count -ne 4) {return $false}; foreach($p in $parts){ if(-not ($p -match '^\d+$')){return $false}; if(([int]$p -lt 0)-or([int]$p -gt 255)){return $false}}; return $true }

function Normalize-ToNetwork0 { param($s) $raw=$s.Trim(); if($raw -match '^(?<ip>[\d\.]+)\/\d+$'){$ip=$Matches['ip']} else {$ip=$raw}; $parts=$ip.Split('.'); if($parts.Count -ne 4){return $null}; for($i=0;$i -lt 4;$i++){ if(-not ($parts[$i] -match '^\d+$')){return $null}}; return "$($parts[0]).$($parts[1]).$($parts[2]).0/24" }

function Get-ReverseZoneNameFromBase { param($base) $o=$base.Split('.'); return "$($o[2]).$($o[1]).$($o[0]).in-addr.arpa" }

# ----- Create forward zones -----
Write-Host "== Creating forward zones ==" -ForegroundColor Cyan
foreach($fz in $ForwardZones){
  if(-not (Get-DnsServerZone -Name $fz -ErrorAction SilentlyContinue)){
    Add-DnsServerPrimaryZone -Name $fz -ReplicationScope "Forest" -ErrorAction Stop
    "$((Get-Date).ToString()) Created forward zone $fz" | Out-File -FilePath $Log -Append
    Write-Host "Created forward zone $fz"
  } else { Write-Host "Forward zone $fz exists - skipping" }
}

# ----- Create reverse zones -----
Write-Host "`n== Creating reverse zones ==" -ForegroundColor Cyan
$allReverse = $HQReverse + $ODNReverse + $AARReverse
foreach($b in $allReverse){
  $nid = Normalize-ToNetwork0 $b
  if(-not $nid){ Write-Warning "Invalid base: $b - skipping"; "$((Get-Date).ToString()) Invalid base: $b" | Out-File -FilePath $Log -Append; continue }
  $baseNet=$nid.Split('/')[0]; $rev=Get-ReverseZoneNameFromBase -base $baseNet
  if(-not (Get-DnsServerZone -Name $rev -ErrorAction SilentlyContinue)){
    try{
      Add-DnsServerPrimaryZone -NetworkId $nid -ReplicationScope "Forest" -DynamicUpdate Secure -ErrorAction Stop
      "$((Get-Date).ToString()) Created reverse zone $rev for $nid" | Out-File -FilePath $Log -Append
      Write-Host "Created reverse zone $rev for $nid"
    } catch { Write-Warning "Failed to create $rev ($nid): $($_.Exception.Message)"; "$((Get-Date).ToString()) Failed to create $rev ($nid): $($_.Exception.Message)" | Out-File -FilePath $Log -Append }
  } else { Write-Host "Reverse zone $rev exists - skipping" }
}

# ----- Create A records -----
Write-Host "`n== Creating A records ==" -ForegroundColor Cyan
$created=@(); $skipped=@()
foreach($entry in $VLANs.GetEnumerator()){
  $name=$entry.Key; $ip=$entry.Value
  if(-not (Test-IPv4 $ip)){ $skipped += "Invalid IP for $name : $ip"; Write-Warning "Invalid IP for $name : $ip"; continue }
  if(-not (Get-DnsServerResourceRecord -ZoneName $Zone -Name $name -ErrorAction SilentlyContinue)){
    Add-DnsServerResourceRecordA -Name $name -ZoneName $Zone -IPv4Address $ip -CreatePtr -ErrorAction Stop
    $created += "A $name -> $ip"; Write-Host "Created A $name -> $ip"
  } else { $skipped += "A exists: $name"; Write-Host "A exists: $name - skipping" }
}

# ----- Create site-specific CNAMEs (fix from earlier) -----
Write-Host "`n== Creating site-specific CNAMEs ==" -ForegroundColor Cyan
foreach($entry in $VLANs.GetEnumerator()){
  $name=$entry.Key
  # derive siteShort = prefix before first dash (HQ/ODN/AAR)
  $siteShort = ($name.Split('-')[0]).ToLower()
  # short label = name without prefix and without -GW (e.g. "AAR-Prod-GW" -> "prod")
  $shortLabel = ($name -replace '^[^-]+-','') -replace '-GW',''
  $shortLabel = $shortLabel.ToLower()

  # choose target zone for short label
  $targetZone = switch($siteShort) { 'hq' { "hq.$Zone" } 'odn' { "odn.$Zone" } 'aar' { "aar.$Zone" } default { $Zone } }

  # create CNAME in site zone (e.g. prod.aar.MMS.local -> AAR-Prod-GW.MMS.local)
  if (Get-DnsServerZone -Name $targetZone -ErrorAction SilentlyContinue) {
    if(-not (Get-DnsServerResourceRecord -ZoneName $targetZone -Name $shortLabel -ErrorAction SilentlyContinue)) {
      try {
        Add-DnsServerResourceRecordCName -Name $shortLabel -ZoneName $targetZone -HostNameAlias "$name.$Zone" -ErrorAction Stop
        $created += "CNAME $shortLabel.$targetZone -> $name.$Zone"
        Write-Host "Created CNAME $shortLabel.$targetZone -> $name.$Zone"
      } catch {
        $skipped += "Failed creating CNAME $shortLabel.$targetZone -> $name.$Zone : $($_.Exception.Message)"
        Write-Warning "Failed creating CNAME $shortLabel.$targetZone -> $name.$Zone : $($_.Exception.Message)"
      }
    } else {
      $skipped += "CNAME exists: $shortLabel.$targetZone"
      Write-Host "CNAME exists: $shortLabel.$targetZone - skipping"
    }
  } else {
    $skipped += "Site-zone missing: $targetZone - can't create CNAME for $name"
    Write-Warning "Site-zone missing: $targetZone - can't create CNAME for $name"
  }
}

# ----- DC A records -----
Write-Host "`n== Creating DC A records ==" -ForegroundColor Cyan
foreach($k in $DCRecords.Keys){
  $ip = $DCRecords[$k]
  if(-not (Test-IPv4 $ip)){ $skipped += "Invalid DC IP for ${k}: ${ip}"; Write-Warning "Invalid DC IP for ${k}: ${ip}"; continue }
  if(-not (Get-DnsServerResourceRecord -ZoneName $Zone -Name $k -ErrorAction SilentlyContinue)) {
    Add-DnsServerResourceRecordA -Name $k -ZoneName $Zone -IPv4Address $ip -CreatePtr -ErrorAction Stop
    $created += "A $k -> $ip"; Write-Host "Created A $k -> $ip"
  } else { $skipped += "DC A exists: $k"; Write-Host "DC A exists: $k - skipping" }
}


######################################################################################################
######################################################################################################





# ======================================================================
# STEP 7: RODC AURHUS AND ODENSE VMS
# ======================================================================


Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
Import-Module ADDSDeployment


# This will prompt for domain admin credential and for the DSRM password
Install-ADDSDomainController `
  -ReadOnlyReplica `
  -DomainName "MMS.local" `
  -InstallDNS `
  -SiteName "Odense" `
  -DatabasePath "C:\Windows\NTDS" `
  -LogPath "C:\Windows\NTDS" `
  -SYSVOLPath "C:\Windows\SYSVOL" `
  -NoGlobalCatalog `
  -Force









# ======================================================================
# STEP 7: OU TREE
# ======================================================================


# Remove the extra OU "MMS.local" under the domain
Remove-ADOrganizationalUnit -Identity "OU=MMS.local,DC=MMS,DC=local" -Recursive -Confirm:$false


# --- PATHS ---
$Root       = "C:\MMS"
$UsersRoot  = "$Root\Brugere"
$ProfRoot   = "C:\RoamingProfiles"
$WebRoot    = "C:\inetpub\wwwroot\index.html"


# ======================================================================
# STEP 6: OU TREE
# ======================================================================

# --- DOMAIN ROOT DN ---
$DN = "DC=MMS,DC=local"

New-ADOrganizationalUnit -Name "MMSXXX" -Path $DN -ProtectedFromAccidentalDeletion $true

# ====== OU TREE (explicit style) ======
New-ADOrganizationalUnit -Name "Locations" -Path $DN -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Ballerup" -Path "OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Odense"   -Path "OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Aarhus"   -Path "OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true

# Departments container for each site
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Odense,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Aarhus,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true

# Computers container
New-ADOrganizationalUnit -Name "Computers" -Path "OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Computers" -Path "OU=Odense,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Computers" -Path "OU=Aarhus,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true

# Groups container
New-ADOrganizationalUnit -Name "Groups" -Path "OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Groups" -Path "OU=Odense,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Groups" -Path "OU=Aarhus,OU=Locations,$DN"   -ProtectedFromAccidentalDeletion $true

# ====== Departments under HQ (Ballerup) ======
New-ADOrganizationalUnit -Name "Direktion"  -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Oekonomi"   -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Personale"  -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Indkoeb"    -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "IT"         -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Ballerup,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true

# ====== Departments under Odense ======
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Odense,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Odense,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Odense,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true

# ====== Departments under Aarhus ======
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Aarhus,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Aarhus,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Aarhus,OU=Locations,$DN" -ProtectedFromAccidentalDeletion $true


# ======================================================================
# STEP 7: OU TREE
# ======================================================================

# Define the OU you want to remove
$OU = "OU=MMS,DC=MMS,DC=local"

# Disable accidental deletion protection
Set-ADOrganizationalUnit -Identity $OU -ProtectedFromAccidentalDeletion $false

# Remove the OU and all objects inside
Remove-ADOrganizationalUnit -Identity $OU -Recursive -Confirm:$false


# --- DOMAIN ROOT DN ---
$DN = "DC=MMS,DC=local"

# ====== ROOT CONTAINER ======
New-ADOrganizationalUnit -Name "MMS" -Path $DN -ProtectedFromAccidentalDeletion $true

# ====== LOCATIONS ======
New-ADOrganizationalUnit -Name "Locations" -Path "OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Ballerup"  -Path "OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Odense"    -Path "OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Aarhus"    -Path "OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true

# ====== COMMON CONTAINERS ======
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Odense,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Departments" -Path "OU=Aarhus,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true

New-ADOrganizationalUnit -Name "Computers" -Path "OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Computers" -Path "OU=Odense,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Computers" -Path "OU=Aarhus,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true

New-ADOrganizationalUnit -Name "Groups" -Path "OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Groups" -Path "OU=Odense,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Groups" -Path "OU=Aarhus,OU=Locations,OU=MMS,$DN"   -ProtectedFromAccidentalDeletion $true

# ====== DEPARTMENTS under HQ (Ballerup) ======
New-ADOrganizationalUnit -Name "Direktion"  -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Oekonomi"   -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Personale"  -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Indkoeb"    -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "IT"         -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true

# ====== DEPARTMENTS under Odense ======
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true

# ====== DEPARTMENTS under Aarhus ======
New-ADOrganizationalUnit -Name "Produktion" -Path "OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Udvikling"  -Path "OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true
New-ADOrganizationalUnit -Name "Salg"       -Path "OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -ProtectedFromAccidentalDeletion $true

# ======================================================================
# STEP 8: GROUPS (EXAMPLE)
# ======================================================================

# ====== GROUPS (IGDLA: Global user groups + Domain Local resource groups) ======
New-ADGroup -Name "GG_DIREKTION_Ballerup_Users"  -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_OEKONOMI_Ballerup_Users"   -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_PERSONALE_Ballerup_Users"  -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_INDKOEB_Ballerup_Users"    -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_IT_Ballerup_Users"         -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_PRODUKTION_Ballerup_Users" -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_UDVIKLING_Ballerup_Users"  -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_SALG_Ballerup_Users"       -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_PRODUKTION_Odense_Users"   -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_UDVIKLING_Odense_Users"    -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_SALG_Odense_Users"         -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_PRODUKTION_Aarhus_Users"   -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_UDVIKLING_Aarhus_Users"    -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "GG_SALG_Aarhus_Users"         -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"

New-ADGroup -Name "DL_Ballerup_Direktion_Share_RW"   -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Okonomi_Share_RW"    -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Personale_Share_RW"   -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Indkob_Share_RW"     -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_IT_Share_RW"          -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Produktion_Share_RW"  -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Udvikling_Share_RW"   -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Ballerup_Salg_Share_RW"        -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Ballerup,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Odense_Produktion_Share_RW"    -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Odense_Udvikling_Share_RW"     -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Odense_Salg_Share_RW"          -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Odense,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Aarhus_Produktion_Share_RW"    -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Aarhus_Udvikling_Share_RW"     -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"
New-ADGroup -Name "DL_Aarhus_Salg_Share_RW"          -GroupScope DomainLocal -GroupCategory Security -Path "OU=Groups,OU=Aarhus,OU=Locations,OU=MMS,$DN"



##############################################################################################################################################
##############################################################################################################################################


# ======================================================================
# STEP 9: USERS (EXAMPLE)
# ======================================================================

# ====== DOMAIN VARS (edit to your env) ======
$DomainName   = "MMS.local"
$DN           = "DN=MMS,DC=local"

# ====== DEFAULT PASSWORD (edit freely) ======
$PasswordPlain = "Passw0rd"                              # <- set any password here
$DefaultPwd    = ConvertTo-SecureString $PasswordPlain -AsPlainText -Force

# ====== USERS (all names from the case) ======
New-ADUser -Name "Adam Bang" -GivenName "Adam" -Surname "Bang" -SamAccountName "adam.bang" -UserPrincipalName "adam.bang@$DomainName" -Path "OU=Direktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Anne Dam" -GivenName "Anne" -Surname "Dam" -SamAccountName "anne.dam" -UserPrincipalName "anne.dam@$DomainName" -Path "OU=Direktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Felix Schou" -GivenName "Felix" -Surname "Schou" -SamAccountName "felix.schou" -UserPrincipalName "felix.schou@$DomainName" -Path "OU=Direktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Patrick Nyholm" -GivenName "Patrick" -Surname "Nyholm" -SamAccountName "patrick.nyholm" -UserPrincipalName "patrick.nyholm@$DomainName" -Path "OU=Direktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Pernille Munk" -GivenName "Pernille" -Surname "Munk" -SamAccountName "pernille.munk" -UserPrincipalName "pernille.munk@$DomainName" -Path "OU=Oekonomi,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Mads Talvin" -GivenName "Mads" -Surname "Talvin" -SamAccountName "mads.talvin" -UserPrincipalName "mads.talvin@$DomainName" -Path "OU=Oekonomi,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Thormod Nagel" -GivenName "Thormod" -Surname "Nagel" -SamAccountName "thormod.nagel" -UserPrincipalName "thormod.nagel@$DomainName" -Path "OU=Oekonomi,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Patricia Juul" -GivenName "Patricia" -Surname "Juul" -SamAccountName "patricia.juul" -UserPrincipalName "patricia.juul@$DomainName" -Path "OU=Personale,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Gustav Lie" -GivenName "Gustav" -Surname "Lie" -SamAccountName "gustav.lie" -UserPrincipalName "gustav.lie@$DomainName" -Path "OU=Personale,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Karoline Rasmussen" -GivenName "Karoline" -Surname "Rasmussen" -SamAccountName "karoline.rasmussen" -UserPrincipalName "karoline.rasmussen@$DomainName" -Path "OU=Personale,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Penny Sommer" -GivenName "Penny" -Surname "Sommer" -SamAccountName "penny.sommer" -UserPrincipalName "penny.sommer@$DomainName" -Path "OU=Indkoeb,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Nikolaj Toft" -GivenName "Nikolaj" -Surname "Toft" -SamAccountName "nikolaj.toft" -UserPrincipalName "nikolaj.toft@$DomainName" -Path "OU=Indkoeb,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Umar Due" -GivenName "Umar" -Surname "Due" -SamAccountName "umar.due" -UserPrincipalName "umar.due@$DomainName" -Path "OU=Indkoeb,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Gunner Nørd" -GivenName "Gunner" -Surname "Nørd" -SamAccountName "gunner.nord" -UserPrincipalName "gunner.nord@$DomainName" -Path "OU=IT,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Karina Kold" -GivenName "Karina" -Surname "Kold" -SamAccountName "karina.kold" -UserPrincipalName "karina.kold@$DomainName" -Path "OU=IT,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Gert Knudsen" -GivenName "Gert" -Surname "Knudsen" -SamAccountName "gert.knudsen" -UserPrincipalName "gert.knudsen@$DomainName" -Path "OU=IT,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Kalle Lund" -GivenName "Kalle" -Surname "Lund" -SamAccountName "kalle.lund" -UserPrincipalName "kalle.lund@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Hjalte Isaksen" -GivenName "Hjalte" -Surname "Isaksen" -SamAccountName "hjalte.isaksen" -UserPrincipalName "hjalte.isaksen@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Magnus Rud" -GivenName "Magnus" -Surname "Rud" -SamAccountName "magnus.rud" -UserPrincipalName "magnus.rud@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Petra Norup" -GivenName "Petra" -Surname "Norup" -SamAccountName "petra.norup" -UserPrincipalName "petra.norup@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Nanna Svendsen" -GivenName "Nanna" -Surname "Svendsen" -SamAccountName "nanna.svendsen" -UserPrincipalName "nanna.svendsen@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Rune Mose" -GivenName "Rune" -Surname "Mose" -SamAccountName "rune.mose" -UserPrincipalName "rune.mose@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Dan Andersen" -GivenName "Dan" -Surname "Andersen" -SamAccountName "dan.andersen" -UserPrincipalName "dan.andersen@$DomainName" -Path "OU=Salg,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Anton Friis" -GivenName "Anton" -Surname "Friis" -SamAccountName "anton.friis" -UserPrincipalName "anton.friis@$DomainName" -Path "OU=Salg,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Erik Karlsen" -GivenName "Erik" -Surname "Karlsen" -SamAccountName "erik.karlsen" -UserPrincipalName "erik.karlsen@$DomainName" -Path "OU=Salg,OU=Departments,OU=Ballerup,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Marcus Nordam" -GivenName "Marcus" -Surname "Nordam" -SamAccountName "marcus.nordam" -UserPrincipalName "marcus.nordam@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Mohammed Amid" -GivenName "Mohammed" -Surname "Amid" -SamAccountName "mohammed.amid" -UserPrincipalName "mohammed.amid@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Torben Vinter" -GivenName "Torben" -Surname "Vinter" -SamAccountName "torben.vinter" -UserPrincipalName "torben.vinter@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Vagn Meld" -GivenName "Vagn" -Surname "Meld" -SamAccountName "vagn.meld" -UserPrincipalName "vagn.meld@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Rasmus Nissen" -GivenName "Rasmus" -Surname "Nissen" -SamAccountName "rasmus.nissen" -UserPrincipalName "rasmus.nissen@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Omar Othmann" -GivenName "Omar" -Surname "Othmann" -SamAccountName "omar.othmann" -UserPrincipalName "omar.othmann@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Rikke Melling" -GivenName "Rikke" -Surname "Melling" -SamAccountName "rikke.melling" -UserPrincipalName "rikke.melling@$DomainName" -Path "OU=Salg,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Nadia Overby" -GivenName "Nadia" -Surname "Overby" -SamAccountName "nadia.overby" -UserPrincipalName "nadia.overby@$DomainName" -Path "OU=Salg,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Sebastian Risum" -GivenName "Sebastian" -Surname "Risum" -SamAccountName "sebastian.risum" -UserPrincipalName "sebastian.risum@$DomainName" -Path "OU=Salg,OU=Departments,OU=Odense,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Rebecca Gram" -GivenName "Rebecca" -Surname "Gram" -SamAccountName "rebecca.gram" -UserPrincipalName "rebecca.gram@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Helena Karlsen" -GivenName "Helena" -Surname "Karlsen" -SamAccountName "helena.karlsen" -UserPrincipalName "helena.karlsen@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Kasper Jagd" -GivenName "Kasper" -Surname "Jagd" -SamAccountName "kasper.jagd" -UserPrincipalName "kasper.jagd@$DomainName" -Path "OU=Produktion,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Kaja Langvad" -GivenName "Kaja" -Surname "Langvad" -SamAccountName "kaja.langvad" -UserPrincipalName "kaja.langvad@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Ivan Gade" -GivenName "Ivan" -Surname "Gade" -SamAccountName "ivan.gade" -UserPrincipalName "ivan.gade@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Gudrun Hammer" -GivenName "Gudrun" -Surname "Hammer" -SamAccountName "gudrun.hammer" -UserPrincipalName "gudrun.hammer@$DomainName" -Path "OU=Udvikling,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true

New-ADUser -Name "Herman Iversen" -GivenName "Herman" -Surname "Iversen" -SamAccountName "herman.iversen" -UserPrincipalName "herman.iversen@$DomainName" -Path "OU=Salg,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Knud Jepsen" -GivenName "Knud" -Surname "Jepsen" -SamAccountName "knud.jepsen" -UserPrincipalName "knud.jepsen@$DomainName" -Path "OU=Salg,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true
New-ADUser -Name "Ida Plough" -GivenName "Ida" -Surname "Plough" -SamAccountName "ida.plough" -UserPrincipalName "ida.plough@$DomainName" -Path "OU=Salg,OU=Departments,OU=Aarhus,OU=Locations,OU=MMS,$DN" -AccountPassword $DefaultPwd -ChangePasswordAtLogon $true -Enabled $true


##############################################################################################################################################
##############################################################################################################################################

# ====== NEST USERS INTO THEIR GLOBAL GROUPS ======
Add-ADGroupMember -Identity "GG_DIREKTION_Ballerup_Users"  -Members "adam.bang","anne.dam","felix.schou","patrick.nyholm"
Add-ADGroupMember -Identity "GG_OEKONOMI_Ballerup_Users"   -Members "pernille.munk","mads.talvin","thormod.nagel"
Add-ADGroupMember -Identity "GG_PERSONALE_Ballerup_Users"  -Members "patricia.juul","gustav.lie","karoline.rasmussen"
Add-ADGroupMember -Identity "GG_INDKOEB_Ballerup_Users"    -Members "penny.sommer","nikolaj.toft","umar.due"
Add-ADGroupMember -Identity "GG_IT_Ballerup_Users"         -Members "gunner.nord","karina.kold","gert.knudsen"
Add-ADGroupMember -Identity "GG_PRODUKTION_Ballerup_Users" -Members "kalle.lund","hjalte.isaksen","magnus.rud"
Add-ADGroupMember -Identity "GG_UDVIKLING_Ballerup_Users"  -Members "petra.norup","nanna.svendsen","rune.mose"
Add-ADGroupMember -Identity "GG_SALG_Ballerup_Users"       -Members "dan.andersen","anton.friis","erik.karlsen"

Add-ADGroupMember -Identity "GG_PRODUKTION_Odense_Users"   -Members "marcus.nordam","mohammed.amid","torben.vinter"
Add-ADGroupMember -Identity "GG_UDVIKLING_Odense_Users"    -Members "vagn.meld","rasmus.nissen","omar.othmann"
Add-ADGroupMember -Identity "GG_SALG_Odense_Users"         -Members "rikke.melling","nadia.overby","sebastian.risum"

Add-ADGroupMember -Identity "GG_PRODUKTION_Aarhus_Users"   -Members "rebecca.gram","helena.karlsen","kasper.jagd"
Add-ADGroupMember -Identity "GG_UDVIKLING_Aarhus_Users"    -Members "kaja.langvad","ivan.gade","gudrun.hammer"
Add-ADGroupMember -Identity "GG_SALG_Aarhus_Users"         -Members "herman.iversen","knud.jepsen","ida.plough"

# ====== NEST GLOBAL GROUPS -> DOMAIN LOCAL (IGDLA ready for shares) ======
Add-ADGroupMember -Identity "DL_Ballerup_Direktion_Share_RW"  -Members "GG_DIREKTION_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Oekonomi_Share_RW"   -Members "GG_OEKONOMI_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Personale_Share_RW"  -Members "GG_PERSONALE_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Indkoeb_Share_RW"    -Members "GG_INDKOEB_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_IT_Share_RW"         -Members "GG_IT_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Produktion_Share_RW" -Members "GG_PRODUKTION_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Udvikling_Share_RW"  -Members "GG_UDVIKLING_Ballerup_Users"
Add-ADGroupMember -Identity "DL_Ballerup_Salg_Share_RW"       -Members "GG_SALG_Ballerup_Users"

Add-ADGroupMember -Identity "DL_Odense_Produktion_Share_RW"   -Members "GG_PRODUKTION_Odense_Users"
Add-ADGroupMember -Identity "DL_Odense_Udvikling_Share_RW"    -Members "GG_UDVIKLING_Odense_Users"
Add-ADGroupMember -Identity "DL_Odense_Salg_Share_RW"         -Members "GG_SALG_Odense_Users"

Add-ADGroupMember -Identity "DL_Aarhus_Produktion_Share_RW"   -Members "GG_PRODUKTION_Aarhus_Users"
Add-ADGroupMember -Identity "DL_Aarhus_Udvikling_Share_RW"    -Members "GG_UDVIKLING_Aarhus_Users"
Add-ADGroupMember -Identity "DL_Aarhus_Salg_Share_RW"         -Members "GG_SALG_Aarhus_Users"





##############################################################################################################################################
##############################################################################################################################################
# ============================================================
# Create index.html with HTML content
# ============================================================
$DCIPv4 = "192.168.60.10"
$HtmlPath = "C:\inetpub\wwwroot\index.html"

Set-Content -Path $HtmlPath -Value "<html>"
Add-Content -Path $HtmlPath -Value "  <head>"
Add-Content -Path $HtmlPath -Value "    <title>HQ Ballerup: Green IT Solutions</title>"
Add-Content -Path $HtmlPath -Value "  </head>"
Add-Content -Path $HtmlPath -Value "  <body style='background-color:#f0f0f0; text-align:center; font-family:Arial, sans-serif;'>"
Add-Content -Path $HtmlPath -Value "    <h1 style='font-size:48px; color:#003366;'>Green IT solutions — IIS OK</h1>"
Add-Content -Path $HtmlPath -Value "    <ul style='font-size:32px; list-style-position:inside; display:inline-block; text-align:left; margin-top:20px;'>"
Add-Content -Path $HtmlPath -Value "      <li>Frederik</li>"
Add-Content -Path $HtmlPath -Value "      <li>Adam</li>"
Add-Content -Path $HtmlPath -Value "      <li>Tam</li>"
Add-Content -Path $HtmlPath -Value "      <li>Sayeed</li>"
Add-Content -Path $HtmlPath -Value "    </ul>"
Add-Content -Path $HtmlPath -Value "    <p>Hold: 1205hf25083dai (040825-101025)</p>"
Add-Content -Path $HtmlPath -Value "    <p>Data og kommunikation uddannelse — speciale i infrastruktur</p>"
Add-Content -Path $HtmlPath -Value "  </body>"
Add-Content -Path $HtmlPath -Value "</html>"

# ============================================================
# Ensure Default Web Site exists
# ============================================================
if (-not (Get-Website | Where-Object { $_.Name -eq "Default Web Site" })) {
    New-Website -Name "Default Web Site" -Port 80 -PhysicalPath "C:\inetpub\wwwroot" -Force
}

# ============================================================
# Add web bindings (replace $DCIPv4 with your DC IP variable)
# ============================================================
$DCIPv4 = "192.168.60.10"
New-WebBinding -Name "Default Web Site" -IPAddress $DCIPv4 -Port 80 -Protocol http

New-WebBinding -Name "Default Web Site" -IPAddress "192.168.60.10" -Port 80 -Protocol http   # example secondary







# ======================================================================
# STEP 11: SHARES + GPOs
# ======================================================================


# ===== base roots =====
$Root = "C:\MMS"
New-Item -Path $Root -ItemType Directory -Force
New-Item -Path "$Root\Locations" -ItemType Directory -Force
New-Item -Path "C:\RoamingProfiles" -ItemType Directory -Force

# ===== Ballerup (all departments) =====
New-Item -Path "$Root\Locations\Ballerup" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Direktion" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Okonomi" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Personale" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Indkob" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\IT" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Produktion" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Udvikling" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Ballerup\Salg" -ItemType Directory -Force

# ===== Odense (three departments) =====
New-Item -Path "$Root\Locations\Odense" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Odense\Produktion" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Odense\Udvikling" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Odense\Salg" -ItemType Directory -Force

# ===== Aarhus (three departments) =====
New-Item -Path "$Root\Locations\Aarhus" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Aarhus\Produktion" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Aarhus\Udvikling" -ItemType Directory -Force
New-Item -Path "$Root\Locations\Aarhus\Salg" -ItemType Directory -Force

# ===== optional: user home root =====
New-Item -Path "$Root\Brugere" -ItemType Directory -Force



# TESTING FOLDER STRUCTURE

tree "C:\MMS" /f

Get-ChildItem -Path 'C:\MMS' -Recurse -Force | Select-Object FullName

cmd /c "tree C:\MMS /f"




# ======================================================================
# STEP 10: SHARES + GPOs
# ======================================================================


# Import Group Policy module (in case not loaded)
Import-Module GroupPolicy

# Define OU Path
$OUPath = "OU=MMS,DC=MMS,DC=local"

# ============================================================
# GPO: Disable Command Prompt
# ============================================================
New-GPO -Name "CMD disable" -Comment "Disable command prompt for users"
New-GPLink -Name "CMD disable" -Target $OUPath

# ============================================================
# GPO: Map Network Drives
# ============================================================
New-GPO -Name "Drive Maps" -Comment "Map departmental network drives"
New-GPLink -Name "Drive Maps" -Target $OUPath

# ============================================================
# GPO: Roaming Profile Settings
# ============================================================
New-GPO -Name "Roaming Profile" -Comment "Set roaming profile paths"
New-GPLink -Name "Roaming Profile" -Target $OUPath

# ============================================================
# GPO: Home Drive H:
# ============================================================
New-GPO -Name "Home Drive H:" -Comment "Assign H: drive as home directory"
New-GPLink -Name "Home Drive H:" -Target $OUPath



# ====== BASELINE GPOs ======
New-GPO -Name "GPO_Workstation_Baseline" -Comment "Firewall ON, Defender ON, Windows Update Auto"
New-GPO -Name "GPO_Server_Baseline" -Comment "Server firewall ON, RDP limited, NTP/security tweaks"
New-GPLink -Name "GPO_Workstation_Baseline" -Target "OU=Computers,OU=Ballerup,OU=Locations,OU=MMS,$DN" -LinkEnabled Yes
New-GPLink -Name "GPO_Workstation_Baseline" -Target "OU=Computers,OU=Odense,OU=Locations,OU=MMS,$DN" -LinkEnabled Yes
New-GPLink -Name "GPO_Workstation_Baseline" -Target "OU=Computers,OU=Aarhus,OU=Locations,OU=MMS,$DN" -LinkEnabled Yes

# ====== GPO SETTINGS (simple) ======
Set-GPRegistryValue -Name "GPO_Workstation_Baseline" -Key "HKLM\SOFTWARE\Policies\Microsoft\WindowsFirewall\DomainProfile" -ValueName "EnableFirewall" -Type DWord -Value 1
Set-GPRegistryValue -Name "GPO_Workstation_Baseline" -Key "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection" -ValueName "DisableRealtimeMonitoring" -Type DWord -Value 0
Set-GPRegistryValue -Name "GPO_Workstation_Baseline" -Key "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" -ValueName "NoAutoUpdate" -Type DWord -Value 0
Set-GPRegistryValue -Name "GPO_Workstation_Baseline" -Key "HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU" -ValueName "AUOptions" -Type DWord -Value 4

# ============================================================
# GREEN IT SOLUTIONS - GPO Setup
# Domain: MMS.local
# ============================================================

Import-Module GroupPolicy

# Define OU Path
$OUPath = "OU=MMS,DC=MMS,DC=local"

# ============================================================
# GPO: Disable Command Prompt
# ============================================================
New-GPO -Name "CMD disable" -Comment "Disable command prompt for users" | Out-Null
New-GPLink -Name "CMD disable" -Target $OUPath



New-Item -Path $UsersRoot -ItemType Directory -Force
New-Item -Path $ProfRoot -ItemType Directory -Force

New-SmbShare -Name "Users$" -Path $UsersRoot -FullAccess "Domain Admins"
New-SmbShare -Name "RoamingProfiles$" -Path $ProfRoot -FullAccess "Domain Admins"

New-GPO -Name "Workstation Baseline"
New-GPLink -Name "Workstation Baseline" -Target "OU=MMS,DC=MMS,DC=local"






# Create-HomeFolders-And-Set-ADHomeDrive.ps1
# Run as Administrator on the file-server (or a machine with appropriate rights).
# Edit variables below to match your env before running.

# ====== VARIABLES - edit these ======
$DomainName      = "MMS.local"                     # DNS domain
$ADSearchBase    = "OU=Locations,OU=MMS,DC=MMS,DC=local"  # where your users live
$FileServer      = "HQ-DC01"                              # hostname used in UNC for home/profile share (change if different)
$HomeShareName   = "Users$"
$ProfileShareName= "RoamingProfiles$"
$HomeRootPath    = "C:\MMS\Users"                  # local path to store home folders
$ProfileRootPath = "C:\RoamingProfiles"                # local path for roaming profiles
$HomeDriveLetter = "H:"

# ====== Prepare environment ======
Import-Module ActiveDirectory -ErrorAction Stop

# Ensure root folders exist
New-Item -Path $HomeRootPath -ItemType Directory -Force | Out-Null
New-Item -Path $ProfileRootPath -ItemType Directory -Force | Out-Null

# Create SMB shares if missing (requires running as admin and SMB feature available)
if (-not (Get-SmbShare -Name $HomeShareName -ErrorAction SilentlyContinue)) {
    Write-Host "Creating SMB share $HomeShareName -> $HomeRootPath"
    New-SmbShare -Name $HomeShareName -Path $HomeRootPath -FullAccess "$env:USERDOMAIN\Domain Admins" -ChangeAccess "$env:USERDOMAIN\IT" -ContinuouslyAvailable $false -FolderEnumerationMode AccessBased -ErrorAction Stop
}
if (-not (Get-SmbShare -Name $ProfileShareName -ErrorAction SilentlyContinue)) {
    Write-Host "Creating SMB share $ProfileShareName -> $ProfileRootPath"
    New-SmbShare -Name $ProfileShareName -Path $ProfileRootPath -FullAccess "$env:USERDOMAIN\Domain Admins" -ChangeAccess "$env:USERDOMAIN\IT" -ErrorAction Stop
}

# ====== Collect users (returns PSCustomObject array) ======
$users = Get-ADUser -Filter * -SearchBase $ADSearchBase -Properties SamAccountName,GivenName,Surname | Sort-Object SamAccountName

# Summary list
$result = @()

foreach ($u in $users) {
    $sam = $u.SamAccountName
    $display = if ($u.GivenName -or $u.Surname) { "$($u.GivenName) $($u.Surname)" } else { $sam }
    $homeFolderLocal  = Join-Path $HomeRootPath $sam
    $profileFolderLocal = Join-Path $ProfileRootPath $sam
    $homeUNC = "\\$FileServer\$HomeShareName\$sam"
    $profileUNC = "\\$FileServer\$ProfileShareName\$sam"

    # Create folders if they don't exist
    if (-not (Test-Path $homeFolderLocal)) {
        New-Item -Path $homeFolderLocal -ItemType Directory -Force | Out-Null
        Write-Host "Created home folder: $homeFolderLocal"
    } else { Write-Host "Home folder exists: $homeFolderLocal" }

    if (-not (Test-Path $profileFolderLocal)) {
        New-Item -Path $profileFolderLocal -ItemType Directory -Force | Out-Null
        Write-Host "Created profile folder: $profileFolderLocal"
    } else { Write-Host "Profile folder exists: $profileFolderLocal" }

    # Set NTFS permissions:
    # - Administrators (BUILTIN\Administrators) = FullControl
    # - SYSTEM = FullControl
    # - Domain Admins = FullControl
    # - User = Modify (so they can work in their home)
    try {
        $acl = Get-Acl -Path $homeFolderLocal

        # Protect the folder from inheriting weird permissions if you want:
        $acl.SetAccessRuleProtection($true, $false)  # protect: disable inheritance, do not keep inherited

        # Add rules
        $adminsRule = New-Object System.Security.AccessControl.FileSystemAccessRule("BUILTIN\Administrators","FullControl","ContainerInherit, ObjectInherit","None","Allow")
        $systemRule = New-Object System.Security.AccessControl.FileSystemAccessRule("NT AUTHORITY\SYSTEM","FullControl","ContainerInherit, ObjectInherit","None","Allow")

        # Domain Admins (use domain from env)
        $domain = ($DomainName -split '\.')[0]  # naive NetBIOS from domainname (e.g., MMS)
        $domainAdmins = "$domain\Domain Admins"
        $domainAdminsRule = New-Object System.Security.AccessControl.FileSystemAccessRule($domainAdmins,"FullControl","ContainerInherit, ObjectInherit","None","Allow")

        # User modify rule
        $userAccount = "$domain\$sam"
        $userRule = New-Object System.Security.AccessControl.FileSystemAccessRule($userAccount,"Modify","ContainerInherit, ObjectInherit","None","Allow")

        # Clear existing rules for a fresh set (optional)
        $acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) }

        $acl.AddAccessRule($adminsRule)
        $acl.AddAccessRule($systemRule)
        $acl.AddAccessRule($domainAdminsRule)
        $acl.AddAccessRule($userRule)

        # Apply ACL
        Set-Acl -Path $homeFolderLocal -AclObject $acl

        # Mirror same permissions to profile folder (optional: profile could be more restrictive)
        $aclProfile = $acl
        Set-Acl -Path $profileFolderLocal -AclObject $aclProfile

        $permStatus = "OK"
    } catch {
        Write-Warning "Failed to set ACL for $homeFolderLocal : $_"
        $permStatus = "Failed ACL"
    }

    # Set AD attributes: HomeDirectory, HomeDrive, ProfilePath
    try {
        Set-ADUser -Identity $sam -HomeDirectory $homeUNC -HomeDrive $HomeDriveLetter -ProfilePath $profileUNC -ErrorAction Stop
        $adStatus = "AD updated"
    } catch {
        Write-Warning "Failed to set AD attributes for $sam : $_"
        $adStatus = "AD update failed"
    }

    # Save to summary array
    $result += [PSCustomObject]@{
        SamAccountName = $sam
        DisplayName    = $display
        LocalHomePath  = $homeFolderLocal
        LocalProfilePath = $profileFolderLocal
        UNC_Home       = $homeUNC
        UNC_Profile    = $profileUNC
        HomeDrive      = $HomeDriveLetter
        Permissions    = $permStatus
        AD_Status      = $adStatus
        Timestamp      = (Get-Date)
    }
}

# Export a CSV summary to script folder
$summaryPath = Join-Path (Get-Location) "HomeFolders_Summary.csv"
$result | Export-Csv -Path $summaryPath -NoTypeInformation -Force

Write-Host ""
Write-Host "Done. Summary exported to $summaryPath"




# Create home directories for each user
# Define the users array based on SamAccountNames
Get-ADUser -Identity $user

$users = @("soho", "lelu", "olod", "stbe", "thhe", "johy", "bebe", "bibo", "jato", "kibo", "loma", "nipo", "viha", "maje", "ulha", "kuni", "haje", "anla", "mime", "guno", "kape", "liko", "jejo", "sufe", "guje", "ibfr", "habj", "toge", "frce", "toba", "bjhe", "egha")

# Create home directories and apply permissions
foreach ($user in $users) {
    # Check if user exists in Active Directory
    $adUser = Get-ADUser -Filter { SamAccountName -eq $user } -ErrorAction SilentlyContinue
    
    if ($adUser) {
        # Create the user's home directory
        New-Item -Path "$BaseMap\Brugere\$user" -ItemType Directory -Force
        
        # Apply permission for each user's folder
        icacls "$BaseMap\Brugere\$user" /grant "${user}:(OI)(CI)(F)"
    } else {
        Write-Host "User $user does not exist in Active Directory. Skipping..."
    }
}

# Enable and Configure Disk Quotas

# Loop through each user and apply the quota
foreach ($user in $users) {
    # Get the user directory path
    $userDir = "$BaseMap\Brugere\$user"
    
    # Check if the user's directory exists
    if (Test-Path $userDir) {
        # Apply the 500MB quota for this user
        fsutil quota modify $userDir 450000000 500000000
        Write-Output "Applied 500MB quota to $userDir with a 450MB warning"
    } else {
        Write-Output "Directory for user $user does not exist. Skipping..."
    }
} 

fsutil quota query C:

# Base path for roaming profiles
$Base = "C:\"

# Create the RoamingProfile directory with full permissions for Authenticated Users
New-Item -Path "$Base\RoamingProfile" -ItemType Directory -Force
icacls "$Base\RoamingProfile" /grant "Authenticated Users:(OI)(CI)F"

# Import Active Directory module to ensure Set-ADUser works
Import-Module ActiveDirectory

# List of all user account names (SamAccountNames) to process
$users = @("soho", "lelu", "olod", "stbe", "thhe", "johy", "bebe", "bibo", "jato", "kibo", "loma", "nipo", "viha", "maje", "ulha", "kuni", "haje", "anla", "mime", "guno", "kape", "liko", "jejo", "sufe", "guje", "ibfr", "habj", "toge", "frce", "toba", "bjhe", "egha")

# Set the profile path in Active Directory for each user
foreach ($user in $users) {
    Set-ADUser -Identity $user -ProfilePath "\\DC1\RoamingProfiles\$user"
}

………………………………………………………………………………………………………………………………………………………………………………………


# Create G2Firma and set permissions

icacls "C:\G2Firma" /reset /t /c


icacls "C:\G2Firma" /grant "NT AUTHORITY\Authenticated Users:(RX)"
icacls "C:\G2Firma" /grant "BUILTIN\Administrators:(OI)(CI)(F)"
icacls "C:\G2Firma" /grant "NT AUTHORITY\SYSTEM:(OI)(CI)(F)"
icacls "C:\G2Firma" /grant "CREATOR OWNER:(OI)(CI)(IO)(F)"


# Define the base map (root directory for all other folders)
$BaseMap = "C:\G2Firma"
icacls "$BaseMap\"


# Set permissions using icacls
# DL groups are assigned based on the provided structure

icacls "$BaseMap\Direktion" /grant "DL_Direktion_M:(OI)(CI)(M)"
icacls "$BaseMap\Salg" /grant "DL_Salgafdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\Indkøb" /grant "DL_Indkøbsafdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\Administration" /grant "DL_Administrationsafdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\Personale" /grant "DL_Personaleafdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\Økonomi" /grant "DL_Økonomiafdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\IT-afdeling" /grant "DL_IT-Afdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\IT-afdeling\Programmer" /grant "DL_IT-Afdeling_M:(OI)(CI)(M)"
icacls "$BaseMap\Produktion\Production" /grant "DL_Produktionsafdeling_M:(OI)(CI)(M)"

# Specific user 'guno' for the Lager folder
icacls "$BaseMap\Produktion\Lager" /grant "guno:(OI)(CI)(M)"


# Direktion and set permissions

icacls "C:\G2Firma\Direktion" /grant "GRUPPE2\DL_Direktion_M:(OI)(CI)(M)"




# share and drive map
# Share the root of the E drive
New-SmbShare -Name "E" -Path "C:\" -FullAccess "Authenticated Users","CREATOR OWNER","SYSTEM","Administrators"

# Define base folder path
$BaseMap = "C:\G2Firma"

# Share each folder created under G2Firma
New-SmbShare -Name "G2Firma" -Path "$BaseMap" -FullAccess "Authenticated Users","CREATOR OWNER","SYSTEM","Administrators" 

# Share for Home folder
New-SmbShare -Name "Home" -Path "$BaseMap\Brugere" -CachingMode None

# Share for Direktion folder
New-SmbShare -Name "Direktion" -Path "$BaseMap\Direktion" -CachingMode None

# Share for Salg folder
New-SmbShare -Name "Salg" -Path "$BaseMap\Salg" -CachingMode None

# Share for Indkøb folder
New-SmbShare -Name "Indkøb" -Path "$BaseMap\Indkøb" -CachingMode None

# Share for Administration folder
New-SmbShare -Name "Administration" -Path "$BaseMap\Administration" -CachingMode None

# Share for Personale folder
New-SmbShare -Name "Personale" -Path "$BaseMap\Personale" -CachingMode None

# Share for Økonomi folder
New-SmbShare -Name "Økonomi" -Path "$BaseMap\Økonomi" -CachingMode None

# Share for Produktion folder
New-SmbShare -Name "Produktion" -Path "$BaseMap\Produktion" -CachingMode None

# Subfolder shares 
New-SmbShare -Name "AdminOpgaver" -Path "$BaseMap\Direktion\AdminOpgaver"  -CachingMode None
New-SmbShare -Name "Personalesager" -Path "$BaseMap\Personale\Personalesager" -CachingMode None
New-SmbShare -Name "Programmer" -Path "$BaseMap\IT-afdeling\Programmer" -CachingMode None
New-SmbShare -Name "Production" -Path "$BaseMap\Produktion\Production" -CachingMode None
New-SmbShare -Name "Lager" -Path "$BaseMap\Produktion\Lager" -CachingMode None
New-SmbShare -Name "Reparation" -Path "$BaseMap\Produktion\Reparation" -CachingMode None
New-SmbShare -Name "Repsedler" -Path "$BaseMap\Produktion\Reparation\Repsedler" -CachingMode None

# Special folders 
New-SmbShare -Name "Manualer" -Path "$BaseMap\Manualer" -CachingMode None
New-SmbShare -Name "Værkfører" -Path "$BaseMap\Værkfører" -CachingMode None
New-SmbShare -Name "Ledelse" -Path "$BaseMap\Ledelse" -CachingMode None
New-SmbShare -Name "Bestyrelsesmøder" -Path "$BaseMap\Bestyrelsesmøder" -CachingMode None
New-SmbShare -Name "SalgIndkøb" -Path "$BaseMap\SalgIndkøb" -CachingMode None
New-SmbShare -Name "ElevLæring" -Path "$BaseMap\ElevLæring" -CachingMode None
New-SmbShare -Name "Personaleforening" -Path "$BaseMap\Personaleforening" -CachingMode None

#  Map drive for the current user's
#  Map drive H: for the current user's home directory
New-PSDrive -Name "H" -PSProvider "FileSystem" -Root "\\DC1\Home" -Persist
 
#  Map drive J: for department folders
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Direktion" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Salg" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Indkøb" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Administration" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Personale" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Økonomi" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Produktion" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Produktion\Produktion" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Produktion\Lager" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Produktion\Reparation" -Persist
New-PSDrive -Name "J" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\IT-afdeling" -Persist

#  Map drive G: for Manualer
New-PSDrive -Name "G" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Manualer" -Persist
 
#  Map drive K: for Admin Opgaver
New-PSDrive -Name "K" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Direktion\AdminOpgaver" -Persist 

#  Map drive P: for Personalesager
New-PSDrive -Name "P" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Personale\Personalesager" -Persist 

#  Map drive F: for Programmer
New-PSDrive -Name "F" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\IT-afdeling\Programmer" -Persist 

#  Map drive V: for Værkførere
New-PSDrive -Name "V" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Værkfører" -Persist 

#  Map drive L: for Ledelse
New-PSDrive -Name "L" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Ledelse" -Persist 

#  Map drive T: for Bestyrelsesmøder
New-PSDrive -Name "T" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Bestyrelsesmøder" -Persist

#  Map drive R: for Repsedler
New-PSDrive -Name "R" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Produktion\Reparation\Repsedler" -Persist
 
#  Map drive S:and I: for SalgIndkøb
New-PSDrive -Name "S" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\SalgIndkøb" -Persist
New-PSDrive -Name "I" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\SalgIndkøb" -Persist
 
#  Map drive O: for ElevLærling
New-PSDrive -Name "O" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\ElevLæring" -Persist 


#  Map drive A: for Personaleforening
New-PSDrive -Name "A" -PSProvider "FileSystem" -Root "\\DC1\G2Firma\Personaleforening" -Persist 

#  Checking Network shares if exist
Get-SmbShare
