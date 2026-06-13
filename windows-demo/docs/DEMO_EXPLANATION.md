# Git to Bash to Python to PowerShell Demo Explanation

## Demo title

Infrastructure Automation with Git, Bash, Python and PowerShell

## Main idea

This demo shows how one automation workflow can control both Linux and Windows tasks.

## Flow

Git repository
  -> Bash runner
    -> Python controller
      -> PowerShell script
        -> Windows Server

## What each tool does

| Tool | Role |
|---|---|
| Git | Stores the automation files and keeps version history |
| Bash | Starts the automation from the Linux/Proxmox side |
| Python | Controls the workflow and can generate or call scripts |
| PowerShell | Configures Windows Server |
| Proxmox | Runs the virtual machines and infrastructure |

## What has already been proven

- The files are stored in Git.
- Bash can start the automation.
- Python can find the PowerShell script.
- The workflow is ready for real Windows Server execution after SSH or WinRM is enabled.

## What will happen when Windows Server is ready

1. Install Windows Server manually or with unattended setup.
2. Enable OpenSSH or WinRM on Windows Server.
3. Edit the Windows IP in the Python controller.
4. Bash starts Python.
5. Python copies the PowerShell script to Windows.
6. Python runs the PowerShell script remotely.
7. PowerShell verifies or configures Windows Server.

## Short oral explanation

I use Git as the source of truth.  
From the Git project, I run a Bash script.  
The Bash script starts a Python controller.  
Python controls the automation flow and prepares the PowerShell execution.  
PowerShell is used for Windows Server configuration.  
This proves cross-platform infrastructure automation.
