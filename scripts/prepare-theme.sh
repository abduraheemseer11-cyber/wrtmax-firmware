#!/usr/bin/env bash
# 1) copy LuCI's stock widget CSS (from luci-theme-bootstrap) into the WrtMax theme
# 2) rebuild the small logo from assets/logo.png (256 px, palette PNG) to save flash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OWRT="${1:-$ROOT/openwrt}"
THEME="$OWRT/package/luci-theme-wrtmax/htdocs/luci-static/wrtmax"
SRC="$(find "$OWRT/feeds/luci/themes/luci-theme-bootstrap" -name cascade.css | head -n1)"
[ -n "$SRC" ] || { echo "bootstrap cascade.css not found - run feeds first" >&2; exit 1; }
cp "$SRC" "$THEME/cascade-base.css"
if command -v convert >/dev/null && command -v pngquant >/dev/null; then
	convert "$ROOT/assets/logo.png" -resize 256x256 "$THEME/logo-tmp.png"
	pngquant --force --quality 70-90 --output "$THEME/logo.png" "$THEME/logo-tmp.png"
	rm -f "$THEME/logo-tmp.png"
fi
ls -l "$THEME/logo.png" "$THEME/cascade-base.css"
