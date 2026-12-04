#!/usr/bin/env bash
# Inject WrtMax packages, overlay files and seed config into an OpenWrt tree.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"

if [[ ! -d "$OWRT/package" ]]; then
    echo "ERROR: OpenWrt package directory not found: $OWRT/package" >&2
    exit 1
fi
if [[ ! -f "$ROOT/config/seed.config" ]]; then
    echo "ERROR: seed config not found: $ROOT/config/seed.config" >&2
    exit 1
fi
for p in wrtmax-guard luci-app-wrtmax luci-theme-wrtmax; do
    src="$ROOT/package/$p"
    if [[ ! -d "$src" ]]; then
        echo "ERROR: required WrtMax package directory is missing: $src" >&2
        exit 1
    fi
    rm -rf -- "$OWRT/package/$p"
    mkdir -p -- "$OWRT/package"
    cp -a -- "$src" "$OWRT/package/$p"
done

# Merge the overlay instead of deleting the OpenWrt files/ directory.
if [[ -d "$ROOT/files" ]]; then
    mkdir -p -- "$OWRT/files"
    cp -a -- "$ROOT/files/." "$OWRT/files/"
else
    echo "ERROR: overlay directory is missing: $ROOT/files" >&2
    exit 1
fi

cp -- "$ROOT/config/seed.config" "$OWRT/.config"
echo "WrtMax packages, overlay and seed config injected into: $OWRT"
