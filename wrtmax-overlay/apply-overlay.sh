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
# Inject responsive viewport and WrtMax shell into every ASP page.
for f in "$WWW"/*.asp; do
  if ! grep -qi 'name="viewport"' "$f"; then
    sed -i 's#</head>#<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=5, viewport-fit=cover"></head>#I' "$f"
  fi
  if ! grep -q 'wrtmax-shell.js' "$f"; then
    sed -i 's#</head>#<link rel="stylesheet" href="/wrtmax.css"><script src="/wrtmax-i18n.js"></script><script src="/wrtmax-shell.js"></script></head>#I' "$f"
  fi
done
# Replace common legacy logo filenames with WrtMax artwork where present.
for logo in logo.gif logo.jpg padavan.png padavan.gif asus_logo.png; do
  [ ! -f "$WWW/$logo" ] || cp "$HERE/assets/logo.png" "$WWW/$logo"
done
# Replace legacy product/firmware branding in rendered text and script labels.
grep -rIl -e "Padavan" -e "ASUS" "$WWW" --include=*.asp --include=*.js --include=*.css 2>/dev/null | while IFS= read -r f; do
  sed -i 's/Padavan/WrtMax/g; s/ASUS/WrtMax/g' "$f"
done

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
