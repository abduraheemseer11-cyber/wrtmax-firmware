#!/usr/bin/env bash
# Keep ONLY the sysupgrade image (never initramfs-kernel.bin) in ./output
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"; VER="${2:-24.10.8}"
NAME="openwrt-${VER}-ramips-mt7620-phicomm_k2-v22.4-squashfs-sysupgrade.bin"
SRC="$OWRT/bin/targets/ramips/mt7620/$NAME"
[ -f "$SRC" ] || { echo "image not found: $SRC" >&2; ls "$OWRT/bin/targets/ramips/mt7620" >&2; exit 1; }
mkdir -p "$ROOT/output"; rm -f "$ROOT"/output/*
cp "$SRC" "$ROOT/output/"
( cd "$ROOT/output" && sha256sum "$NAME" > "$NAME.sha256" )
ls -l "$ROOT/output"
