#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${PADAVAN_WORKDIR:-$ROOT/work}"
SRC="$WORK/rt-n56u"
OUT="$ROOT/output"
TOOLCHAIN="$SRC/toolchain-mipsel"

mkdir -p "$WORK" "$OUT"

# ---- 1. Clone / update Padavan source -----------------------------------
if [[ ! -d "$SRC/.git" ]]; then
  git clone --depth=1 https://github.com/hanwckf/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# ---- 2. Ensure prebuilt MIPS toolchain exists ---------------------------
# NOTE: dl_toolchain.sh extracts directly into $TOOLCHAIN (bin/, lib/, ...).
#       So we check for the actual gcc binary, not a sub-directory name.
if [[ ! -x "$TOOLCHAIN/bin/mipsel-linux-uclibc-gcc" ]]; then
  (
    cd "$TOOLCHAIN"
    bash ./dl_toolchain.sh
  )
fi

# ---- 3. Verify the toolchain can execute (catches missing 32-bit libs) --
if ! "$TOOLCHAIN/bin/mipsel-linux-uclibc-gcc" --version >/dev/null 2>&1; then
  cat >&2 <<'EOF'
ERROR: The prebuilt MIPS toolchain cannot execute on this host.
       This almost always means the 32-bit runtime libraries are missing
       (the toolchain binaries are 32-bit, the runner is 64-bit).

Fix on Ubuntu / Debian:
    sudo apt-get update
    sudo apt-get install -y libc6-i386 lib32stdc++6

Or add this step to your GitHub Actions workflow BEFORE scripts/build.sh:

    - name: Install 32-bit compatibility libraries
      run: sudo apt-get install -y libc6-i386 lib32stdc++6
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
