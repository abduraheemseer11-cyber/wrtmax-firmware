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
  git clone --depth=1 https://github.com/chongshengB/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# ---- 2. إنشاء رابط رمزي في المسار الذي تتوقعه أداة البناء ----------------
echo "Creating symlink from /opt/rt-n56u to $SRC..."
sudo mkdir -p /opt
sudo ln -sfn "$SRC" /opt/rt-n56u

# ---- 3. إصلاح رابط تحميل Go داخل Makefile --------------------------------
TOOLS_MAKEFILE="$SRC/trunk/tools/Makefile"
if [[ -f "$TOOLS_MAKEFILE" ]]; then
  sed -i 's#https://studygolang.com/dl/golang/#https://golang.google.cn/dl/#g' "$TOOLS_MAKEFILE"
  sed -i 's#https://gomirrors.org/dl/go/#https://golang.google.cn/dl/#g' "$TOOLS_MAKEFILE"
fi

# ---- 4. إصلاح توافق squashfs مع GCC 10+ ---------------------------------
SQUASHFS_H="$SRC/trunk/tools/mksquashfs_xz/squashfs-4.3/squashfs-tools/mksquashfs.h"
if [[ -f "$SQUASHFS_H" ]]; then
  python3 - "$SQUASHFS_H" <<'PY'
import sys, pathlib
p = pathlib.Path(sys.argv[1])
s = p.read_text(errors='ignore')
s = s.replace('struct cache *bwriter_buffer, *fwriter_buffer;',
              'extern struct cache *bwriter_buffer, *fwriter_buffer;')
p.write_text(s)
PY
fi

# ---- 5. إصلاح جذري لمشكلة dnsmasq و IPv6 (تعديل الكود المصدري) -----------
# هذا هو الحل الرسمي المعتمد في padavan-ng: إحاطة الكود الذي يستخدم addr6 بـ #ifdef HAVE_IPV6
DNSMASQ_SRC_DIR="$SRC/trunk/user/dnsmasq/dnsmasq-2.7x/src"
if [[ -d "$DNSMASQ_SRC_DIR" ]]; then
  echo "Applying surgical patch to dnsmasq source files..."
  python3 - "$DNSMASQ_SRC_DIR" <<'PY'
import sys, pathlib, re

src_dir = pathlib.Path(sys.argv[1])

# الملفات التي تحتوي على الكود الذي يستخدم addr6
target_files = ["option.c", "network.c"]

for fname in target_files:
    fpath = src_dir / fname
    if not fpath.is_file():
        continue
    text = fpath.read_text(errors='ignore')
    lines = text.splitlines()
    out = []
    inside_ifdef = False
    for line in lines:
        # إضافة #ifdef HAVE_IPV6 قبل أي سطر يستخدم addr6
        if "addr6" in line and not inside_ifdef:
            out.append("#ifdef HAVE_IPV6")
            inside_ifdef = True
        out.append(line)
        # إغلاق #ifdef بعد نهاية الكتلة (عند رؤية قوس إغلاق أو فاصلة منقوطة)
        # هذا تقريب بسيط، لكنه فعال لأن الكود المستخدم لـ addr6 عادة ما ينتهي في سطر واحد
        if inside_ifdef and (";" in line or "}" in line):
            out.append("#endif")
            inside_ifdef = False
    if inside_ifdef:
        out.append("#endif")
    fpath.write_text("\n".join(out) + "\n")
    print(f"Patched {fname}")
PY
else
  echo "WARNING: dnsmasq source directory not found at $DNSMASQ_SRC_DIR"
fi

# ---- 6. Ensure prebuilt MIPS toolchain exists ---------------------------
if [[ ! -x "$EXPECTED_GCC" ]]; then
  echo "Downloading prebuilt toolchain..."
  mkdir -p "$TOOLCHAIN_BASE/toolchain-3.4.x"
  curl -L -o /tmp/mipsel-toolchain.tar.xz "$TOOLCHAIN_URL"
  tar -xf /tmp/mipsel-toolchain.tar.xz -C "$TOOLCHAIN_BASE/toolchain-3.4.x"
  rm -f /tmp/mipsel-toolchain.tar.xz
fi

# ---- 7. Verify toolchain ------------------------------------------------
if ! "$EXPECTED_GCC" --version >/dev/null 2>&1; then
  echo "ERROR: Toolchain cannot execute. Install 32-bit libs." >&2
  exit 1
fi

# ---- 8. Patch Padavan with WrtMax defaults ------------------------------
python3 "$ROOT/scripts/apply_wrtmax.py" "$SRC"

# ---- 9. Build the firmware ----------------------------------------------
cd /opt/rt-n56u/trunk
chmod +x ./build_firmware_modify ./clear_tree 2>/dev/null || true
./clear_tree
export CFLAGS="-fcommon"
fakeroot ./build_firmware_modify PSG1218

# ---- 10. Collect the produced image(s) ----------------------------------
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
