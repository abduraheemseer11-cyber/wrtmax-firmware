#!/usr/bin/env bash
# Copy WrtMax packages, overlay files and .config seed into an OpenWrt tree.
# Also force critical options that "make defconfig" may silently drop.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"

for p in wrtmax-guard luci-app-wrtmax luci-theme-wrtmax; do
	rm -rf "$OWRT/package/$p"; cp -r "$ROOT/package/$p" "$OWRT/package/$p"
done
rm -rf "$OWRT/files"; cp -r "$ROOT/files" "$OWRT/files"
cp "$ROOT/config/seed.config" "$OWRT/.config"

# 🔧 Force critical options AFTER copying seed, so "make defconfig"
#    cannot silently drop them (belt-and-suspenders).
{
  echo ""
  echo "# ===== WrtMax forced config (added by inject.sh) ====="
  # mstpd: spanning-tree daemon (must be present in .config)
  echo "CONFIG_PACKAGE_mstpd=y"
  # IPv6: disabled to save flash on 8 MB K2
  echo "# CONFIG_IPV6 is not set"
} >> "$OWRT/.config"

echo "injected into $OWRT"
echo "--- forced options ---"
grep -E "mstpd|^# CONFIG_IPV6" "$OWRT/.config" || true
