# Gemini CLI Helper

Gemini CLI is used as an optional AI assistant for this project.

## Purpose

Gemini CLI can help with:

- Reviewing Bash scripts
- Explaining errors
- Summarizing log output
- Generating troubleshooting notes
- Preparing demo explanations

## Important rule

Gemini CLI is not the automation source of truth.

The real source of truth is Git.
The real automation runner is Bash.
Python controls workflow logic.
PowerShell configures Windows Server.

## Safe use

Use Gemini CLI to review or explain commands before running them.

Do not use Gemini CLI to automatically delete Proxmox, Ceph, HA, VM, token, or secret configuration.
