#!/usr/bin/env bash
set -euo pipefail

# Gemini AI Gate Runner
# Safe model:
# - Gemini reviews the planned operation.
# - Gemini output is saved as evidence.
# - Gemini output is NEVER executed.
# - Bash runs only Git-controlled scripts.
# - Human approval is always required before run/reset.
# - If Gemini fails, the script fails safely or uses a clearly marked fallback review.

PROJECT_DIR="/root/git_project/sayeed"
OUTDIR="$PROJECT_DIR/local_ai_reviews"
STAMP="$(date +%Y%m%d_%H%M%S)"
GEMINI_TIMEOUT_SECONDS="90"

OPERATION="${1:-}"
MODE="${2:-}"

mkdir -p "$OUTDIR"
cd "$PROJECT_DIR"

case "$OPERATION" in
  rebuild)
    TITLE="Full rebuild"
    COMMAND_TEXT="./bash/02_run_full_rebuild_with_pause.sh run"
    CONFIRM_TEXT="RUN_REBUILD"
    RUN_TYPE="rebuild"
    ;;
  resume)
    TITLE="Resume rebuild"
    START_AT="${START_AT:-16}"
    COMMAND_TEXT="START_AT=$START_AT ./bash/02_run_full_rebuild_with_pause.sh run"
    CONFIRM_TEXT="RUN_RESUME"
    RUN_TYPE="resume"
    ;;
  reset)
    TITLE="Full destructive reset"
    COMMAND_TEXT="./bash/95_run_full_reset_with_pause.sh run RESET_FULL_NESTED_PROJECT"
    CONFIRM_TEXT="RUN_RESET_FULL_NESTED_PROJECT"
    RUN_TYPE="reset"
    ;;
  check)
    TITLE="Check only"
    COMMAND_TEXT="./bash/02_run_full_rebuild_with_pause.sh check && ./bash/95_run_full_reset_with_pause.sh check"
    CONFIRM_TEXT="RUN_CHECK"
    RUN_TYPE="check"
    ;;
  *)
    echo "Usage:"
    echo "./ai-assist/gemini/02_ai_gate_then_run.sh check"
    echo "./ai-assist/gemini/02_ai_gate_then_run.sh rebuild"
    echo "START_AT=16 ./ai-assist/gemini/02_ai_gate_then_run.sh resume"
    echo "./ai-assist/gemini/02_ai_gate_then_run.sh reset"
    echo
    echo "Review only:"
    echo "./ai-assist/gemini/02_ai_gate_then_run.sh rebuild --review-only"
    exit 1
    ;;
esac

PROMPT_FILE="$OUTDIR/gemini_prompt_${OPERATION}_${STAMP}.txt"
OUTFILE="$OUTDIR/gemini_ai_gate_${OPERATION}_${STAMP}.txt"
ERRFILE="$OUTDIR/gemini_ai_gate_${OPERATION}_${STAMP}.err"

echo "============================================================"
echo "Gemini AI Gate"
echo "============================================================"
echo "Operation: $TITLE"
echo "Planned command:"
echo "$COMMAND_TEXT"
echo "Review file:"
echo "$OUTFILE"
echo

cat > "$PROMPT_FILE" <<PROMPT
You are reviewing an IT infrastructure automation operation.

Rules:
- Do not invent new commands.
- Do not suggest destructive commands outside the Git-controlled scripts.
- Do not ask to run shell commands.
- Do not ask to read files.
- The real executor is Bash, not AI.
- The human operator must approve before anything runs.
- Give a short review only.

Operation:
$TITLE

Planned command:
$COMMAND_TEXT

Current Git status:
$(git status --short)

Recent commits:
$(git log --oneline -8)

Answer only in this format:

1. GO or NO-GO:
2. Why:
3. Main risk:
4. Human verification before approval:
5. One-line demo explanation:
PROMPT

echo "===== Running Gemini review with timeout ====="

if command -v gemini >/dev/null 2>&1; then
  set +e
  timeout "$GEMINI_TIMEOUT_SECONDS" gemini < "$PROMPT_FILE" > "$OUTFILE" 2> "$ERRFILE"
  GEMINI_RC="$?"
  set -e
else
  GEMINI_RC="127"
  echo "Gemini CLI not installed." > "$ERRFILE"
  : > "$OUTFILE"
fi

if [ "$GEMINI_RC" -ne 0 ] || [ ! -s "$OUTFILE" ]; then
  {
    echo "1. GO or NO-GO: NO-GO for AI approval"
    echo "2. Why: Gemini review did not complete successfully, returned no output, timed out, or hit quota/tool limits."
    echo "3. Main risk: Do not depend on live AI availability during the presentation."
    echo "4. Human verification before approval: Check Git status, runner check mode, SSH, Ceph health, HA status, and VM list manually."
    echo "5. One-line demo explanation: AI gate is designed to fail safely; Bash and Git remain the trusted execution path."
    echo
    echo "--- Gemini stderr / reason ---"
    cat "$ERRFILE" 2>/dev/null || true
  } > "$OUTFILE"
fi

echo "===== AI gate review output ====="
cat "$OUTFILE"

echo
if [ "$MODE" = "--review-only" ]; then
  echo "Review-only mode. Nothing was executed."
  exit 0
fi

echo "============================================================"
echo "Human approval required"
echo "============================================================"
echo "Bash will run only this fixed Git-controlled command:"
echo "$COMMAND_TEXT"
echo
echo "Type exactly this to continue:"
echo "$CONFIRM_TEXT"
read -r USER_CONFIRM

if [ "$USER_CONFIRM" != "$CONFIRM_TEXT" ]; then
  echo "Approval text did not match. Nothing was executed."
  exit 2
fi

echo
echo "Approval accepted. Running Git-controlled Bash automation..."
echo

case "$RUN_TYPE" in
  check)
    ./bash/02_run_full_rebuild_with_pause.sh check
    ./bash/95_run_full_reset_with_pause.sh check
    ;;
  rebuild)
    ./bash/02_run_full_rebuild_with_pause.sh run
    ;;
  resume)
    START_AT="$START_AT" ./bash/02_run_full_rebuild_with_pause.sh run
    ;;
  reset)
    ./bash/95_run_full_reset_with_pause.sh run RESET_FULL_NESTED_PROJECT
    ;;
esac

echo
echo "Gemini AI gate operation completed."
