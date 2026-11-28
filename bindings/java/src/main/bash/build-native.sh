#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
BUILD="$ROOT/bindings/java/target/native"
mkdir -p "$BUILD"

os=$(uname -s)
case "$os" in
  Darwin*) suffix=dylib; flags=(-dynamiclib) ;;
  MINGW*|MSYS*|CYGWIN*) suffix=dll; flags=(-shared) ;;
  *) suffix=so; flags=(-shared -fPIC) ;;
esac

# Build one library containing both exported language symbols.
cc "${flags[@]}" -I"$ROOT/src" -I"$ROOT/src/tree_sitter" \
  "$ROOT/src/parser.c" "$ROOT/src/scanner.c" \
  "$ROOT/templates/src/parser.c" \
  -o "$BUILD/libtreesitter_gosu.$suffix"
