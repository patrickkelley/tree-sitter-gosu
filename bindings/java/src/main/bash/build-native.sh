#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../../../.." && pwd)
BUILD="${BUILD_DIR:-$ROOT/bindings/java/target/native}"
CC="${CC:-cc}"

raw_arch=$(uname -m | tr '[:upper:]' '[:lower:]')
case "$raw_arch" in
  x86_64|amd64) arch="x86_64" ;;
  aarch64|arm64) arch="aarch64" ;;
  *) arch="$raw_arch" ;;
esac

case "$(uname -s)" in
  Darwin*)
    os="macos"
    filename="libtreesitter_gosu.dylib"
    flags=(-dynamiclib)
    ;;
  MINGW*|MSYS*)
    os="windows"
    filename="treesitter_gosu.dll"
    flags=(-shared)
    ;;
  CYGWIN*)
    echo "Cygwin is not supported for native Windows JVM libraries; use MSYS2/MinGW-w64." >&2
    exit 1
    ;;
  *)
    os="linux"
    filename="libtreesitter_gosu.so"
    flags=(-shared -fPIC)
    ;;
esac

out_dir="$BUILD/$os-$arch"
mkdir -p "$out_dir"
lib="$out_dir/$filename"

"$CC" -O2 -std=c11 "${flags[@]}" \
  -I"$ROOT/src" \
  "$ROOT/src/parser.c" "$ROOT/src/scanner.c" \
  "$ROOT/templates/src/parser.c" -o "$lib"

test -s "$lib"
printf 'Built %s\n' "$lib"
