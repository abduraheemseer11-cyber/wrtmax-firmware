#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${PADAVAN_WORKDIR:-$ROOT/work}"
SRC="$WORK/rt-n56u"
OUT="$ROOT/output"
TOOLCHAIN_BASE="$SRC/toolchain-mipsel"
EXPECTED_GCC="$TOOLCHAIN_BASE/toolchain-3.4.x/bin/mipsel-linux-uclibc-gcc"
TOOLCHAIN_URL="https://github.com/hanwckf/padavan-toolchain/releases/download/v1.1/mipsel-linux-uclibc.tar.xz"

mkdir -p "$WORK" "$OUT"

# ---- 1. Clone / update Padavan source -----------------------------------
if [[ ! -d "$SRC/.git" ]]; then
  git clone --depth=1 https://github.com/bf007c/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# ---- 2. Patch squashfs for GCC 10+ compatibility -------------------------
SQUASHFS_H="$SRC/trunk/tools/mksquashfs_xz/squashfs-4.3/squashfs-tools/mksquashfs.h"
if [[ -f "$SQUASHFS_H" ]]; then
  echo "Applying GCC 10+ compatibility patch to mksquashfs.h..."
  # استخدام sed للبحث عن السطر واستبداله بطريقة أكثر مرونة
  sed -i 's/^struct cache \*bwriter_buffer, \*fwriter_buffer;/extern struct cache *bwriter_buffer, *fwriter_buffer;/' "$SQUASHFS_H"
  # التحقق من نجاح التعديل
  if grep -q "extern struct cache \*bwriter_buffer" "$SQUASHFS_H"; then
    echo "Patch applied successfully."
  else
    echo "WARNING: Patch might not have been applied correctly. Trying alternative method..."
    # طريقة بديلة: البحث عن السطر الذي يحتوي على المتغيرين واستبداله
    sed -i '/struct cache \*bwriter_buffer, \*fwriter_buffer;/c\extern struct cache *bwriter_buffer, *fwriter_buffer;' "$SQUASHFS_H"
  fi
else
  echo "WARNING: mksquashfs.h not found at $SQUASHFS_H. Skipping patch."
fi

# ---- 3. Ensure prebuilt MIPS toolchain exists ---------------------------
if [[ ! -x "$EXPECTED_GCC" ]]; then
  echo "Downloading prebuilt toolchain..."
  mkdir -p "$TOOLCHAIN_BASE/toolchain-3.4.x"
  curl -L -o /tmp/mipsel-toolchain.tar.xz "$TOOLCHAIN_URL"
  tar -xf /tmp/mipsel-toolchain.tar.xz -C "$TOOLCHAIN_BASE/toolchain-3.4.x"
  rm -f /tmp/mipsel-toolchain.tar.xz

  if [[ ! -x "$EXPECTED_GCC" ]]; then
    FOUND_GCC=$(find "$TOOLCHAIN_BASE" -name "mipsel-linux-uclibc-gcc" -type f 2>/dev/null | head -n 1)
    if [[ -n "$FOUND_GCC" ]]; then
      mkdir -p "$(dirname "$EXPECTED_GCC")"
      ln -sf "$FOUND_GCC" "$EXPECTED_GCC"
    fi
  fi
fi

# ---- 4. Verify toolchain ------------------------------------------------
if ! "$EXPECTED_GCC" --version >/dev/null 2>&1; then
  echo "ERROR: Toolchain cannot execute. Install 32-bit libs." >&2
  exit 1
fi

# ---- 5. Patch Padavan with WrtMax defaults ------------------------------
python3 "$ROOT/scripts/apply_wrtmax.py" "$SRC"

# ---- 6. Sanity-check repo config ----------------------------------------
bash "$ROOT/scripts/validate.sh"

# ---- 7. Build the firmware ----------------------------------------------
cd "$SRC/trunk"
chmod +x ./build_firmware_modify ./clear_tree 2>/dev/null || true
./clear_tree

# إضافة CFLAGS="-fcommon" كخيار احتياطي لضمان نجاح البناء
# هذا الخيار يجعل المترجم يتصرف كما في الإصدارات القديمة
export CFLAGS="-fcommon"
fakeroot ./build_firmware_modify PSG1218

# ---- 8. Collect the produced image(s) -----------------------------------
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
