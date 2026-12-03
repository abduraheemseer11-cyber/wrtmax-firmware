#!/usr/bin/env bash
# Apply WrtMax kernel patches + kernel config fragment to the OpenWrt tree.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"

shopt -s nullglob
pdir=("$OWRT"/target/linux/ramips/patches-*)
if [ ${#pdir[@]} -gt 0 ]; then
	for p in "$ROOT"/patches/kernel/*.patch; do
		echo "kernel patch: $(basename "$p")"
		cp "$p" "${pdir[0]}/"
	done
fi
for cfg in "$OWRT"/target/linux/ramips/mt7620/config-*; do
	echo "kernel config fragment -> $(basename "$cfg")"
	cat "$ROOT/patches/kernel/config-fragment" >> "$cfg"
done
