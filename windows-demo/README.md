# Windows Server Automation Demo

## Demo idea

This folder shows how Linux-based automation can control Windows Server configuration.

## Automation flow

Git repository
  -> Bash runner
    -> Python controller
      -> PowerShell script
        -> Windows Server configuration

## Tool roles

| Tool | Role |
|---|---|
| Git | Stores and versions the automation files |
| Bash | Starts the automation from Linux |
| Python | Controls the workflow and can generate files |
| PowerShell | Configures Windows Server |
| Proxmox | Hosts the Windows Server VM |

## What this demo proves

This demo proves cross-platform infrastructure automation.  
A Linux controller can start a Bash script, Bash can run Python, Python can call PowerShell, and PowerShell can configure Windows Server.

## Planned Windows tasks

- Enable SSH or WinRM
- Configure hostname and IP
- Install Windows roles
- Configure AD DS, DNS, DHCP, IIS
- Create users, groups and shares
- Verify services
