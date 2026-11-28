#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$TEST_DIR/../../../../.." && pwd)
TMP=$(mktemp -d)

cleanup() {
  rm -rf "$TMP"
  rm -rf "$REPO_ROOT/bindings/bindings"
  rm -f "$REPO_ROOT/bindings/java/target/native/libtreesitter_gosu.so"
}
trap cleanup EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

cat > "$TMP/cc" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$@" > "$FAKE_CC_ARGS"
out=""
previous=""
for argument in "$@"; do
  if [[ "$previous" == "-o" ]]; then
    out="$argument"
  fi
  previous="$argument"
done
[[ -n "$out" ]]
mkdir -p "$(dirname "$out")"
printf 'fake-native-library' > "$out"
EOF
chmod +x "$TMP/cc"

export FAKE_CC_ARGS="$TMP/cc-args.txt"
(
  cd "$REPO_ROOT/bindings/java"
  PATH="$TMP:$PATH" bash src/main/bash/build-native.sh >/dev/null
)

[[ -s "$FAKE_CC_ARGS" ]] || fail "fake cc was not invoked"

expected_core="$REPO_ROOT/src/parser.c"
expected_scanner="$REPO_ROOT/src/scanner.c"
expected_templates="$REPO_ROOT/templates/src/parser.c"
expected_output="$REPO_ROOT/bindings/java/target/native/libtreesitter_gosu.so"

grep -Fxq "$expected_core" "$FAKE_CC_ARGS" || fail "core parser path should be $expected_core"
grep -Fxq "$expected_scanner" "$FAKE_CC_ARGS" || fail "scanner path should be $expected_scanner"
grep -Fxq "$expected_templates" "$FAKE_CC_ARGS" || fail "templates parser path should be $expected_templates"
grep -Fxq "$expected_output" "$FAKE_CC_ARGS" || fail "native library output should be $expected_output"
! grep -Fq "$REPO_ROOT/bindings/src/parser.c" "$FAKE_CC_ARGS" || fail "compiler was invoked with a source path under bindings/"

echo "PASS: build-native.sh compiles repository-root grammar sources into bindings/java/target/native"
