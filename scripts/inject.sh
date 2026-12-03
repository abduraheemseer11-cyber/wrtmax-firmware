#!/usr/bin/env bash
# Copy WrtMax packages, overlay files and .config seed into an OpenWrt tree.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"
for p in wrtmax-guard luci-app-wrtmax luci-theme-wrtmax; do
	rm -rf "$OWRT/package/$p"; cp -r "$ROOT/package/$p" "$OWRT/package/$p"
done
rm -rf "$OWRT/files"; cp -r "$ROOT/files" "$OWRT/files"
cp "$ROOT/config/seed.config" "$OWRT/.config"
echo "injected into $OWRT"
