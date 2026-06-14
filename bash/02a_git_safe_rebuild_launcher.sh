#!/usr/bin/env bash
set -euo pipefail

# Safe Git preflight launcher for H4 rebuild runner.
#
# Problem solved:
# git pull --rebase fails if local files are modified.
#
# This script:
# 1. Saves a safety diff
# 2. Stashes local changes if needed
# 3. Pulls latest GitHub version
# 4. Runs the full rebuild runner
#
# Usage:
#   ./bash/02a_git_safe_rebuild_launcher.sh check
#   ./bash/02a_git_safe_rebuild_launcher.sh run
#   START_AT=16 ./bash/02a_git_safe_rebuild_launcher.sh run
#
# For demo, use run without --yes so every rebuild step pauses.

PROJECT_DIR="/root/git_project/sayeed"
SAFETY_DIR="$PROJECT_DIR/local_git_safety"
STAMP="$(date +%Y%m%d_%H%M%S)"

ACTION="${1:-check}"
START_AT="${START_AT:-1}"

cd "$PROJECT_DIR"
mkdir -p "$SAFETY_DIR"

echo "============================================================"
echo "Git Safe Rebuild Launcher"
echo "============================================================"
echo "Project: $PROJECT_DIR"
echo "Action:  $ACTION"
echo "START_AT: $START_AT"
echo

echo "===== Current Git status ====="
git status --short
echo

echo "===== Save local diff safety copy ====="
DIFF_FILE="$SAFETY_DIR/git_diff_before_rebuild_${STAMP}.patch"
STATUS_FILE="$SAFETY_DIR/git_status_before_rebuild_${STAMP}.txt"

git status > "$STATUS_FILE"
git diff > "$DIFF_FILE" || true

echo "Saved:"
echo "$STATUS_FILE"
echo "$DIFF_FILE"
echo

echo "===== Check if working tree is clean ====="
if git diff --quiet && git diff --cached --quiet && [ -z "$(git ls-files --others --exclude-standard)" ]; then
  echo "OK: Git working tree is clean."
  NEED_STASH="no"
else
  echo "WARNING: Git working tree has local changes or untracked files."
  NEED_STASH="yes"
fi

if [ "$ACTION" = "check" ]; then
  echo
  echo "===== CHECK MODE RESULT ====="
  if [ "$NEED_STASH" = "yes" ]; then
    echo "Git is not clean."
    echo "Run mode will stash local changes safely before pull/rebuild."
  else
    echo "Git is clean."
  fi
  echo "No pull and no rebuild was executed."
  exit 0
fi

if [ "$ACTION" != "run" ]; then
  echo "Usage:"
  echo "./bash/02a_git_safe_rebuild_launcher.sh check"
  echo "./bash/02a_git_safe_rebuild_launcher.sh run"
  echo "START_AT=16 ./bash/02a_git_safe_rebuild_launcher.sh run"
  exit 1
fi

echo
echo "===== Human confirmation ====="
echo "This launcher may stash local changes, pull latest GitHub code, then run:"
echo "START_AT=$START_AT ./bash/02_run_full_rebuild_with_pause.sh run"
echo
echo "Type exactly RUN_SAFE_REBUILD to continue:"
read -r CONFIRM

if [ "$CONFIRM" != "RUN_SAFE_REBUILD" ]; then
  echo "Confirmation did not match. Nothing was changed."
  exit 2
fi

echo
echo "===== Stash local changes if needed ====="
if [ "$NEED_STASH" = "yes" ]; then
  STASH_MSG="auto-safety-stash-before-rebuild-${STAMP}"
  git stash push -u -m "$STASH_MSG"
  echo "Local changes saved in Git stash:"
  git stash list | head -5
else
  echo "No stash needed."
fi

echo
echo "===== Pull latest from GitHub ====="
git pull --rebase origin main

echo
echo "===== Run master rebuild runner ====="
START_AT="$START_AT" ./bash/02_run_full_rebuild_with_pause.sh run

echo
echo "===== Finished ====="
echo "Safe rebuild launcher completed."
echo
echo "If anything important was stashed, view it with:"
echo "git stash list"
echo
echo "To inspect latest stash later:"
echo "git stash show -p stash@{0}"
