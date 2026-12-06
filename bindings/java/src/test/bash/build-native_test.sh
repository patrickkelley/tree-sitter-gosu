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
case "${1:-}" in
  -m) printf '%s\n' "$FAKE_ARCH" ;;
  *) printf '%s\n' "$FAKE_UNAME" ;;
esac
EOF
chmod +x "$TMP/uname"

cat > "$TMP/custom-cc" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
touch "$CUSTOM_CC_MARKER"
exec "$(dirname -- "${BASH_SOURCE[0]}")/cc" "$@"
EOF
chmod +x "$TMP/custom-cc"

expected_core="$REPO_ROOT/src/parser.c"
expected_scanner="$REPO_ROOT/src/scanner.c"
expected_templates="$REPO_ROOT/templates/src/parser.c"

run_case() {
  local uname_value="$1"
  local arch_value="$2"
  local expected_relpath="$3"
  local expected_flag="$4"
  local case_id="${uname_value}-${arch_value}"
  local build_dir="$TMP/native-$case_id"
  local expected_output="$build_dir/$expected_relpath"

  export FAKE_CC_ARGS="$TMP/cc-args-$case_id.txt"
  export FAKE_UNAME="$uname_value"
  export FAKE_ARCH="$arch_value"
  (
    cd "$REPO_ROOT/bindings/java"
    unset CC
    BUILD_DIR="$build_dir" PATH="$TMP:$PATH" bash src/main/bash/build-native.sh >/dev/null
  )

  [[ -s "$FAKE_CC_ARGS" ]] || fail "fake cc was not invoked for $case_id"
  grep -Fxq -- "$expected_core" "$FAKE_CC_ARGS" || fail "core parser path should be $expected_core ($case_id)"
  grep -Fxq -- "$expected_scanner" "$FAKE_CC_ARGS" || fail "scanner path should be $expected_scanner ($case_id)"
  grep -Fxq -- "$expected_templates" "$FAKE_CC_ARGS" || fail "templates parser path should be $expected_templates ($case_id)"
  grep -Fxq -- "-O2" "$FAKE_CC_ARGS" || fail "-O2 should be passed for $case_id"
  grep -Fxq -- "-std=c11" "$FAKE_CC_ARGS" || fail "-std=c11 should be passed for $case_id"
  grep -Fxq -- "$expected_flag" "$FAKE_CC_ARGS" || fail "compiler flag $expected_flag should be passed for $case_id"
  grep -Fxq -- "$expected_output" "$FAKE_CC_ARGS" || fail "native library output should be $expected_output ($case_id)"
  [[ -s "$expected_output" ]] || fail "expected native library at $expected_output ($case_id)"
  ! grep -Fq -- "$REPO_ROOT/bindings/src/parser.c" "$FAKE_CC_ARGS" || fail "compiler was invoked with a source path under bindings/"
  ! grep -Fq -- "$REPO_ROOT/bindings/java/target/native/" "$FAKE_CC_ARGS" || fail "BUILD_DIR override should prevent writing into bindings/java/target/native/"
}

run_case "Linux" "x86_64" "linux-x86_64/libtreesitter_gosu.so" "-fPIC"
run_case "Linux" "aarch64" "linux-aarch64/libtreesitter_gosu.so" "-fPIC"
run_case "Darwin" "arm64" "macos-aarch64/libtreesitter_gosu.dylib" "-dynamiclib"
run_case "Darwin" "x86_64" "macos-x86_64/libtreesitter_gosu.dylib" "-dynamiclib"
run_case "MINGW64_NT-10.0" "x86_64" "windows-x86_64/treesitter_gosu.dll" "-shared"

# Verify CC environment variable override is honored.
custom_build="$TMP/native-custom-cc"
export FAKE_CC_ARGS="$TMP/cc-args-custom.txt"
export CUSTOM_CC_MARKER="$TMP/custom-cc.used"
export FAKE_UNAME="Linux"
export FAKE_ARCH="x86_64"
(
  cd "$REPO_ROOT/bindings/java"
  CC="$TMP/custom-cc" BUILD_DIR="$custom_build" PATH="$TMP:$PATH" \
    bash src/main/bash/build-native.sh >/dev/null
)
[[ -f "$CUSTOM_CC_MARKER" ]] || fail "CC override should invoke custom compiler instead of cc"
[[ -s "$custom_build/linux-x86_64/libtreesitter_gosu.so" ]] || fail "CC override should build native library"

# Verify Cygwin is explicitly rejected.
export FAKE_UNAME="CYGWIN_NT-10.0"
export FAKE_ARCH="x86_64"
cygwin_stderr="$TMP/cygwin.err"
if (
  cd "$REPO_ROOT/bindings/java"
  unset CC
  BUILD_DIR="$TMP/native-cygwin" PATH="$TMP:$PATH" \
    bash src/main/bash/build-native.sh >/dev/null 2>"$cygwin_stderr"
); then
  fail "CYGWIN_NT-10.0 should fail instead of producing a Cygwin-linked DLL"
fi
grep -Fq "Cygwin" "$cygwin_stderr" || fail "Cygwin error message should explain why Cygwin is rejected"

echo "PASS: build-native.sh compiles repository-root grammar sources across platforms and architectures into BUILD_DIR"
