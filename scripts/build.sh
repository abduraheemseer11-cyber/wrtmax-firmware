#!/usr/bin/env bash
# Full local build: clone -> feeds -> inject -> patches -> defconfig -> compile.
# Usage: scripts/build.sh [openwrt_version]   (default 24.10.8)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VER="${1:-${OPENWRT_VERSION:-24.10.8}}"
OWRT="$ROOT/openwrt"

[ -d "$OWRT/.git" ] || git clone --depth 1 --branch "v$VER" https://github.com/openwrt/openwrt.git "$OWRT"
cd "$OWRT"
bash "$ROOT/scripts/disable-ipv6.sh" "$OWRT"
./scripts/feeds update -a
./scripts/feeds install -a
bash "$ROOT/scripts/inject.sh" "$OWRT"
bash "$ROOT/scripts/prepare-theme.sh" "$OWRT"
bash "$ROOT/scripts/patch-kernel.sh" "$OWRT"
make defconfig
bash "$ROOT/scripts/check-config.sh" "$OWRT"
make download -j8
bash "$ROOT/scripts/patch-regdb.sh" "$OWRT"
make -j"$(nproc)" || make -j1 V=s
bash "$ROOT/scripts/collect.sh" "$OWRT" "$VER"
