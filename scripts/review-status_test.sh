#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

source "$ROOT/scripts/review-status.sh"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

token="REVIEW_LOOP_TEST_TOKEN"

printf '+REVIEW_STATUS: CLEAN\n' > "$TMP/diff.log"
status=$(review_status "$TMP/diff.log" "$token")
[[ "$status" == unknown ]] || fail "a literal status in diff text must not count as clean (got $status)"

printf '\033[0m%s: CLEAN\033[0m\n' "$token" > "$TMP/clean.log"
status=$(review_status "$TMP/clean.log" "$token")
[[ "$status" == clean ]] || fail "an exact tokenized clean status must be detected (got $status)"

printf '%s: ISSUES\n' "$token" > "$TMP/issues.log"
status=$(review_status "$TMP/issues.log" "$token")
[[ "$status" == issues ]] || fail "an exact tokenized issues status must be detected (got $status)"

echo "PASS: review status detection is token-scoped and exact"
