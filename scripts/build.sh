#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${PADAVAN_WORKDIR:-$ROOT/work}"
SRC="$WORK/rt-n56u"
OUT="$ROOT/output"

mkdir -p "$WORK" "$OUT"

if [[ ! -d "$SRC/.git" ]]; then
  git clone --depth=1 https://github.com/hanwckf/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# Use the matching Padavan 3.4.x prebuilt MIPS toolchain.
if [[ ! -d "$SRC/toolchain-mipsel/toolchain-3.4.x" ]]; then
  (
    cd "$SRC/toolchain-mipsel"
    bash ./dl_toolchain.sh
  )
fi

python3 "$ROOT/scripts/apply_wrtmax.py" "$SRC"

# Run through bash so GitHub Actions does not require the executable bit.
bash "$ROOT/scripts/validate.sh"

cd "$SRC/trunk"
chmod +x ./build_firmware_modify ./clear_tree 2>/dev/null || true
./clear_tree
fakeroot ./build_firmware_modify PSG1218

mapfile -t images < <(
  find images -maxdepth 1 -type f \( -iname '*.trx' -o -iname '*.bin' \) -print | sort
)

if (( ${#images[@]} == 0 )); then
  echo "ERROR: Padavan build produced no firmware image under trunk/images" >&2
  exit 1
fi

for f in "${images[@]}"; do
  cp -f "$f" "$OUT/"
done

(
  cd "$OUT"
  sha256sum * > SHA256SUMS
)

printf 'Padavan build completed. Images:\n'
find "$OUT" -maxdepth 1 -type f -printf '%f %s bytes\n' | sort
