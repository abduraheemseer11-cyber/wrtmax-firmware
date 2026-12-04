#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${PADAVAN_WORKDIR:-$ROOT/work}"
SRC="$WORK/rt-n56u"
OUT="$ROOT/output"
TOOLCHAIN_BASE="$SRC/toolchain-mipsel"
EXPECTED_GCC="$TOOLCHAIN_BASE/toolchain-3.4.x/bin/mipsel-linux-uclibc-gcc"
# استخدام الإصدار v1.1 الأحدث من أداة الترجمة
TOOLCHAIN_URL="https://github.com/hanwckf/padavan-toolchain/releases/download/v1.1/mipsel-linux-uclibc.tar.xz"

mkdir -p "$WORK" "$OUT"

# ---- 1. Clone / update Padavan source -----------------------------------
if [[ ! -d "$SRC/.git" ]]; then
  git clone --depth=1 https://github.com/bf007c/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# ---- 2. Download and extract prebuilt toolchain -------------------------
if [[ ! -x "$EXPECTED_GCC" ]]; then
  echo "Prebuilt toolchain not found at expected path. Downloading..."
  mkdir -p "$TOOLCHAIN_BASE/toolchain-3.4.x"
  
  curl -L -o /tmp/mipsel-toolchain.tar.xz "$TOOLCHAIN_URL"
  tar -xf /tmp/mipsel-toolchain.tar.xz -C "$TOOLCHAIN_BASE/toolchain-3.4.x"
  rm -f /tmp/mipsel-toolchain.tar.xz

  # التحقق من المسار، وإذا لم يكن موجوداً نبحث عن المترجم وننشئ رابطاً رمزياً
  if [[ ! -x "$EXPECTED_GCC" ]]; then
    echo "GCC not found at expected path after extraction. Searching..."
    FOUND_GCC=$(find "$TOOLCHAIN_BASE" -name "mipsel-linux-uclibc-gcc" -type f 2>/dev/null | head -n 1)
    if [[ -n "$FOUND_GCC" ]]; then
      echo "Found GCC at $FOUND_GCC, creating symlink to $EXPECTED_GCC"
      mkdir -p "$(dirname "$EXPECTED_GCC")"
      ln -sf "$FOUND_GCC" "$EXPECTED_GCC"
    else
      echo "ERROR: Could not find mipsel-linux-uclibc-gcc anywhere under $TOOLCHAIN_BASE" >&2
      exit 1
    fi
  fi
fi

# ---- 3. Verify the toolchain can execute --------------------------------
if ! "$EXPECTED_GCC" --version >/dev/null 2>&1; then
  cat >&2 <<'EOF'
ERROR: The prebuilt MIPS toolchain cannot execute on this host.
       This almost always means the 32-bit runtime libraries are missing.

Fix on Ubuntu / Debian:
    sudo apt-get update
    sudo apt-get install -y libc6-i386 lib32stdc++6 lib32z1
EOF
  exit 1
fi

# ---- 4. Patch Padavan with WrtMax defaults ------------------------------
python3 "$ROOT/scripts/apply_wrtmax.py" "$SRC"

# ---- 5. Sanity-check repo config ----------------------------------------
bash "$ROOT/scripts/validate.sh"

# ---- 6. Build the firmware ----------------------------------------------
cd "$SRC/trunk"
chmod +x ./build_firmware_modify ./clear_tree 2>/dev/null || true
./clear_tree
fakeroot ./build_firmware_modify PSG1218

# ---- 7. Collect the produced image(s) -----------------------------------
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
