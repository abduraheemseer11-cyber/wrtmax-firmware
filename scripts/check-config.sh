#!/usr/bin/env bash
# Fail early if defconfig dropped something that matters.
set -euo pipefail
OWRT="${1:-openwrt}"; cd "$OWRT"
need=( 'CONFIG_TARGET_ramips_mt7620_DEVICE_phicomm_k2-v22.4=y' 'CONFIG_PACKAGE_wpad-mbedtls=y'
       'CONFIG_PACKAGE_wrtmax-guard=y' 'CONFIG_PACKAGE_luci-app-wrtmax=y' 'CONFIG_PACKAGE_luci-theme-wrtmax=y'
       'CONFIG_PACKAGE_ustp=y' 'CONFIG_PACKAGE_usteer=y' 'CONFIG_PACKAGE_mini_snmpd=y' )
bad=( 'CONFIG_TARGET_ROOTFS_INITRAMFS=y' 'CONFIG_IPV6=y' 'CONFIG_PACKAGE_odhcp6c=y' 'CONFIG_PACKAGE_ip6tables=y' 'CONFIG_PACKAGE_odhcpd=y' 'CONFIG_PACKAGE_odhcpd-ipv6only=y'
      'CONFIG_PACKAGE_luci-proto-ipv6=y' 'CONFIG_PACKAGE_ipv6helper=y' 'CONFIG_PACKAGE_ip6tables-nft=y'
      'CONFIG_PACKAGE_kmod-nft-ipv6=y' 'CONFIG_PACKAGE_kmod-nf-conntrack6=y'
      'CONFIG_PACKAGE_wpad-basic-mbedtls=y' )
rc=0
for n in "${need[@]}"; do grep -qx "$n" .config || { echo "MISSING: $n"; rc=1; }; done
for b in "${bad[@]}";  do grep -qx "$b" .config && { echo "UNWANTED: $b"; rc=1; }; done
exit $rc
