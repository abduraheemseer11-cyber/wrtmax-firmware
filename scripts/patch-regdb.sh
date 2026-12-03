#!/usr/bin/env bash
# Replace wireless-regdb's db.txt with the WrtMax one (all 5 GHz channels, high power).
# Runs the package "prepare" step first so the replacement survives into the build.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"
cd "$OWRT"
make package/firmware/wireless-regdb/clean >/dev/null 2>&1 || true
make -j"$(nproc)" package/firmware/wireless-regdb/prepare V=s
DIR="$(find build_dir -maxdepth 3 -type d -name 'wireless-regdb-*' | head -n1)"
[ -n "$DIR" ] || { echo "wireless-regdb build dir not found" >&2; exit 1; }
cp "$ROOT/patches/wireless-regdb/db.txt" "$DIR/db.txt"
echo "regdb patched: $DIR/db.txt"
