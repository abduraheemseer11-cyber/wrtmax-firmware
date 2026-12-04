#!/usr/bin/env bash
# Fail early if defconfig dropped something that matters.
# On failure, prints diagnostics and fix hints.
set -uo pipefail
OWRT="${1:-openwrt}"; cd "$OWRT"

need=(
  'CONFIG_TARGET_ramips_mt7620_DEVICE_phicomm_k2-v22.4=y'
  'CONFIG_PACKAGE_wpad-mbedtls=y'
  'CONFIG_PACKAGE_wrtmax-guard=y'
  'CONFIG_PACKAGE_luci-app-wrtmax=y'
  'CONFIG_PACKAGE_luci-theme-wrtmax=y'
  'CONFIG_PACKAGE_mstpd=y'
  'CONFIG_PACKAGE_usteer=y'
  'CONFIG_PACKAGE_mini_snmpd=y'
)
bad=(
  'CONFIG_TARGET_ROOTFS_INITRAMFS=y'
  'CONFIG_IPV6=y'
  'CONFIG_PACKAGE_odhcp6c=y'
  'CONFIG_PACKAGE_ip6tables=y'
  'CONFIG_PACKAGE_wpad-basic-mbedtls=y'
)

rc=0
for n in "${need[@]}"; do
  grep -qx "$n" .config || { echo "MISSING: $n"; rc=1; }
done
for b in "${bad[@]}"; do
  grep -qx "$b" .config && { echo "UNWANTED: $b"; rc=1; }
done

if [ $rc -ne 0 ]; then
  echo ""
  echo "===================== DIAGNOSTICS ====================="
  echo "--- mstpd lines in .config ---"
  grep -i "mstpd" .config || echo "(none found)"
  echo ""
  echo "--- IPv6 / ipv6 lines in .config (top-level) ---"
  grep -E "^#? ?CONFIG_IPV6" .config || echo "(none found)"
  echo ""
  echo "--- odhcp6c / ip6tables lines ---"
  grep -E "odhcp6c|ip6tables" .config || echo "(none found)"
  echo ""
  echo "--- does mstpd exist in feeds? ---"
  if ls feeds/*/net/mstpd 2>/dev/null; then
    echo "mstpd package FOUND in feeds."
  else
    echo "mstpd NOT found under feeds/*/net/ — searching..."
    grep -rl "PKG_NAME:=mstpd" feeds/ 2>/dev/null || echo "not found anywhere"
  fi
  echo ""
  echo "===================== FIX HINTS ======================="
  echo "1) To include mstpd, ensure config/seed.config has:"
  echo "       CONFIG_PACKAGE_mstpd=y"
  echo "2) To disable IPv6, ensure config/seed.config has EXACTLY:"
  echo "       # CONFIG_IPV6 is not set"
  echo "   (do NOT write 'CONFIG_IPV6=n' — Kconfig needs the 'is not set' form)"
  echo "3) inject.sh now force-appends both options. Re-run inject.sh,"
  echo "   then 'make defconfig' again, then re-check."
  echo "======================================================="
fi
exit $rc
