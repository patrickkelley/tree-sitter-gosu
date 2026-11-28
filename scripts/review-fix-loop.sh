#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-pr}"
LOG_DIR="${REVIEW_LOG_DIR:-/tmp/opencode/review-fix-loop}"
mkdir -p "$LOG_DIR"

iteration=0
while true; do
  iteration=$((iteration + 1))
  review_log="$LOG_DIR/review-$iteration.log"
  fix_log="$LOG_DIR/fix-$iteration.log"

  echo "== Review iteration $iteration: /review $TARGET =="
  opencode run --auto --title "review-loop-review-$iteration" "/review $TARGET" 2>&1 | tee "$review_log"

  if grep -q 'REVIEW_STATUS: CLEAN' "$review_log"; then
    echo "Review reported no issues after $iteration iteration(s); stopping."
    exit 0
  fi

  if ! grep -q 'REVIEW_STATUS: ISSUES' "$review_log"; then
    echo "Review command did not emit REVIEW_STATUS; refusing to guess." >&2
    exit 1
  fi

  echo "== Applying review findings from iteration $iteration =="
  {
    echo "Fix every finding from the review below. Add or update failing tests before implementation changes where practical. Run the relevant tests and repository verification. Commit and push the changes to the current branch."
    echo
    echo "--- REVIEW OUTPUT ---"
    cat "$review_log"
    echo "--- END REVIEW OUTPUT ---"
  } > "$LOG_DIR/fix-prompt-$iteration.txt"

  opencode run --auto --title "review-loop-fix-$iteration" -f "$LOG_DIR/fix-prompt-$iteration.txt" "$(cat "$LOG_DIR/fix-prompt-$iteration.txt")" 2>&1 | tee "$fix_log"
done
