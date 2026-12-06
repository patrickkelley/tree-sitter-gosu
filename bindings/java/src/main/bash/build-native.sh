#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../../.." && pwd)
BUILD="${BUILD_DIR:-$ROOT/bindings/java/target/native}"
mkdir -p "$BUILD"

case "$(uname -s)" in
  Darwin*)
    lib="$BUILD/libtreesitter_gosu.dylib"
    cc -dynamiclib -I"$ROOT/src" -I"$ROOT/src/tree_sitter" \
      "$ROOT/src/parser.c" "$ROOT/src/scanner.c" \
      "$ROOT/templates/src/parser.c" -o "$lib"
    ;;
  MINGW*|MSYS*|CYGWIN*)
    lib="$BUILD/treesitter_gosu.dll"
    cc -shared -I"$ROOT/src" -I"$ROOT/src/tree_sitter" \
      "$ROOT/src/parser.c" "$ROOT/src/scanner.c" \
      "$ROOT/templates/src/parser.c" -o "$lib"
    ;;
  *)
    lib="$BUILD/libtreesitter_gosu.so"
    cc -shared -fPIC -I"$ROOT/src" -I"$ROOT/src/tree_sitter" \
      "$ROOT/src/parser.c" "$ROOT/src/scanner.c" \
      "$ROOT/templates/src/parser.c" -o "$lib"
    ;;
esac

test -s "$lib"
printf 'Built %s\n' "$lib"
