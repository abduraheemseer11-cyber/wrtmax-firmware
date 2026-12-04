#!/usr/bin/env bash
# Verify the final OpenWrt .config after defconfig and IPv6 enforcement.
set -Eeuo pipefail

OWRT="${1:-openwrt}"
CONFIG="$OWRT/.config"

if [[ ! -f "$CONFIG" ]]; then
    echo "ERROR: configuration file not found: $CONFIG" >&2
    exit 2
fi

need=(
  'CONFIG_TARGET_ramips_mt7620_DEVICE_phicomm_k2-v22.4=y'
  'CONFIG_TARGET_ROOTFS_SQUASHFS=y'
  'CONFIG_PACKAGE_wpad-mbedtls=y'
  'CONFIG_PACKAGE_wrtmax-guard=y'
  'CONFIG_PACKAGE_luci-app-wrtmax=y'
  'CONFIG_PACKAGE_luci-theme-wrtmax=y'
  'CONFIG_PACKAGE_usteer=y'
  'CONFIG_PACKAGE_mini_snmpd=y'
)

bad=(
  'CONFIG_TARGET_ROOTFS_INITRAMFS=y'
  'CONFIG_IPV6=y'
  'CONFIG_PACKAGE_odhcp6c=y'
  'CONFIG_PACKAGE_odhcpd-ipv6only=y'
  'CONFIG_PACKAGE_ip6tables=y'
  'CONFIG_PACKAGE_ip6tables-nft=y'
  'CONFIG_PACKAGE_wpad-basic-mbedtls=y'
)

rc=0
for item in "${need[@]}"; do
    if ! grep -Fqx -- "$item" "$CONFIG"; then
        echo "MISSING: $item"
        rc=1
    fi
done

for item in "${bad[@]}"; do
    if grep -Fqx -- "$item" "$CONFIG"; then
        echo "UNWANTED: $item"
        rc=1
    fi
done

if (( rc != 0 )); then
    echo "ERROR: OpenWrt .config validation failed." >&2
    exit "$rc"
fi

echo "Configuration validation passed."
echo "NOTE: mstpd is not selected because its package source was absent from the supplied feed setup."
