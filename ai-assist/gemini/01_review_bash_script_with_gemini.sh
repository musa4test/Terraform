#!/usr/bin/env bash
set -euo pipefail

# Safe Gemini CLI review script
# This does not run or change Proxmox/Ceph/HA.
# It only reviews a Bash script and saves notes locally.

SCRIPT_TO_REVIEW="${1:-bash/00_run_project_from_git.sh}"
OUTDIR="local_ai_reviews"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUTFILE="$OUTDIR/gemini_review_${STAMP}.txt"

mkdir -p "$OUTDIR"

if ! command -v gemini >/dev/null 2>&1; then
  echo "ERROR: gemini CLI is not installed."
  exit 1
fi

if [ ! -f "$SCRIPT_TO_REVIEW" ]; then
  echo "ERROR: Script not found: $SCRIPT_TO_REVIEW"
  exit 1
fi

echo "===== Gemini Bash Script Review ====="
echo "Script: $SCRIPT_TO_REVIEW"
echo "Output: $OUTFILE"

{
  echo "Review this Bash script for safety, syntax, missing checks, and dangerous commands."
  echo "Do not rewrite everything. Give short practical notes."
  echo
  echo "SCRIPT START"
  cat "$SCRIPT_TO_REVIEW"
  echo "SCRIPT END"
} | gemini > "$OUTFILE"

echo "Review saved:"
echo "$OUTFILE"
