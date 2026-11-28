#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$SCRIPT_DIR/review-status.sh"

TARGET="${1:-pr}"
LOG_DIR="${REVIEW_LOG_DIR:-/tmp/opencode/review-fix-loop}"
mkdir -p "$LOG_DIR"

iteration=0
while true; do
  iteration=$((iteration + 1))
  review_log="$LOG_DIR/review-$iteration.log"
  fix_log="$LOG_DIR/fix-$iteration.log"
  token="REVIEW_LOOP_${iteration}_${RANDOM}_$$"

  echo "== Review iteration $iteration: /review $TARGET TOKEN=$token =="
  opencode run --auto --title "review-loop-review-$iteration" "/review $TARGET TOKEN=$token" 2>&1 | tee "$review_log"

  status=$(review_status "$review_log" "$token")
  if [[ "$status" == clean ]]; then
    echo "Review reported no issues after $iteration iteration(s); stopping."
    exit 0
  fi

  if [[ "$status" != issues ]]; then
    echo "Review command did not emit $token: CLEAN or $token: ISSUES; refusing to guess." >&2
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
