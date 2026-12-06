#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$TEST_DIR/../../../../.." && pwd)
TMP=$(mktemp -d)

cleanup() {
  rm -rf "$TMP"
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

cat > "$TMP/uname" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$FAKE_UNAME"
EOF
chmod +x "$TMP/uname"

expected_core="$REPO_ROOT/src/parser.c"
expected_scanner="$REPO_ROOT/src/scanner.c"
expected_templates="$REPO_ROOT/templates/src/parser.c"

run_case() {
  local uname_value="$1"
  local expected_filename="$2"
  local expected_flag="$3"
  local build_dir="$TMP/native-$uname_value"
  local expected_output="$build_dir/$expected_filename"

  export FAKE_CC_ARGS="$TMP/cc-args-$uname_value.txt"
  export FAKE_UNAME="$uname_value"
  (
    cd "$REPO_ROOT/bindings/java"
    BUILD_DIR="$build_dir" PATH="$TMP:$PATH" bash src/main/bash/build-native.sh >/dev/null
  )

  [[ -s "$FAKE_CC_ARGS" ]] || fail "fake cc was not invoked for $uname_value"
  grep -Fxq -- "$expected_core" "$FAKE_CC_ARGS" || fail "core parser path should be $expected_core ($uname_value)"
  grep -Fxq -- "$expected_scanner" "$FAKE_CC_ARGS" || fail "scanner path should be $expected_scanner ($uname_value)"
  grep -Fxq -- "$expected_templates" "$FAKE_CC_ARGS" || fail "templates parser path should be $expected_templates ($uname_value)"
  grep -Fxq -- "$expected_flag" "$FAKE_CC_ARGS" || fail "compiler flag $expected_flag should be passed for $uname_value"
  grep -Fxq -- "$expected_output" "$FAKE_CC_ARGS" || fail "native library output should be $expected_output ($uname_value)"
  [[ -s "$expected_output" ]] || fail "expected native library at $expected_output ($uname_value)"
  ! grep -Fq -- "$REPO_ROOT/bindings/src/parser.c" "$FAKE_CC_ARGS" || fail "compiler was invoked with a source path under bindings/"
  ! grep -Fq -- "$REPO_ROOT/bindings/java/target/native/" "$FAKE_CC_ARGS" || fail "BUILD_DIR override should prevent writing into bindings/java/target/native/"
}

run_case "Linux" "libtreesitter_gosu.so" "-fPIC"
run_case "Darwin" "libtreesitter_gosu.dylib" "-dynamiclib"
run_case "MINGW64_NT-10.0" "treesitter_gosu.dll" "-shared"

echo "PASS: build-native.sh compiles repository-root grammar sources across platforms into BUILD_DIR"
