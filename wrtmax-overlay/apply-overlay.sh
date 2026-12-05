#!/bin/bash
# Usage: apply-overlay.sh /path/to/rt-n56u
set -e
SRC="${1:?path to rt-n56u}"; HERE="$(cd "$(dirname "$0")" && pwd)"
TR="$SRC/trunk"; WWW="$TR/user/www/n56u_ribbon_fixed"
[ -d "$WWW" ] || { echo "ribbon theme dir not found: $WWW"; exit 1; }

echo "[1/6] Kernel/config hardening (PSG1218)"
python3 "$HERE/tools/patch_config.py" "$TR/configs/templates/PSG1218.config"

echo "[2/6] Web UI assets"
cp "$HERE/assets/logo.png" "$HERE/assets/logo-small.png" "$WWW/"
mkdir -p "$WWW/images"; cp "$HERE/assets/logo.png" "$HERE/assets/logo-small.png" "$WWW/images/"
cp "$HERE/www/QuickSetup.asp" "$HERE/www/wrtmax.css" "$HERE/www/wrtmax-shell.js" "$HERE/www/wrtmax-i18n.js" "$WWW/"
# Remove Chinese translation dictionaries from the shipped web UI; English remains the default.
while IFS= read -r -d '' f; do
  n=$(basename "$f" | tr '[:upper:]' '[:lower:]')
  case "$n" in cn*.dict|zh*.dict|chinese*.dict) rm -f "$f"; echo "Removed Chinese language dictionary: $n";; esac
done < <(find "$WWW" -type f -print0)
# inject css/js into every page
for f in "$WWW"/*.asp; do
  grep -q wrtmax-shell.js "$f" && continue
  sed -i 's#</head>#<link rel="stylesheet" href="/wrtmax.css"><script src="/wrtmax-i18n.js"></script><script src="/wrtmax-shell.js"></script></head>#I' "$f"
done
# branding text
grep -rIl -e "ASUS" -e "Padavan" "$WWW" --include=*.asp --include=*.js 2>/dev/null | xargs -r sed -i 's/Padavan/WrtMax/g'

echo "[3/6] NVRAM defaults + variables"
python3 "$HERE/tools/patch_defaults.py" "$TR"
python3 "$HERE/tools/patch_variables.py" "$TR"

echo "[4/6] Reset-button lock hook + boot hook"
python3 "$HERE/tools/patch_reset.py" "$TR"
python3 "$HERE/tools/patch_boothook.py" "$TR"

echo "[5/6] Storage scripts"
mkdir -p "$TR/romfs-wrtmax"

python3 "$HERE/tools/embed_scripts.py" "$TR" "$HERE/storage"

echo "[6/6] Done"
