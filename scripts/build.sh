#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${PADAVAN_WORKDIR:-$ROOT/work}"
SRC="$WORK/rt-n56u"
OUT="$ROOT/output"
TOOLCHAIN_DIR="$SRC/toolchain-mipsel"
GCC="$TOOLCHAIN_DIR/toolchain-3.4.x/bin/mipsel-linux-uclibc-gcc"
TOOLCHAIN_URL="https://github.com/hanwckf/padavan-toolchain/releases/download/v1.0/mipsel-linux-uclibc.tar.xz"

mkdir -p "$WORK" "$OUT"

# ---- 1. Clone / update Padavan source -----------------------------------
if [[ ! -d "$SRC/.git" ]]; then
  git clone --depth=1 https://github.com/bf007c/rt-n56u.git "$SRC"
else
  git -C "$SRC" fetch --depth=1 origin master
  git -C "$SRC" reset --hard origin/master
fi

# ---- 2. Ensure prebuilt MIPS toolchain exists ---------------------------
# Download and extract the prebuilt toolchain directly, bypassing dl_toolchain.sh
if [[ ! -x "$GCC" ]]; then
  echo "Prebuilt toolchain not found. Downloading from hanwckf..."
  mkdir -p "$TOOLCHAIN_DIR/toolchain-3.4.x"
  # Download the toolchain tarball and extract it into the expected directory
  curl -L -o /tmp/mipsel-toolchain.tar.xz "$TOOLCHAIN_URL"
  tar -xf /tmp/mipsel-toolchain.tar.xz -C "$TOOLCHAIN_DIR/toolchain-3.4.x"
  rm -f /tmp/mipsel-toolchain.tar.xz
  
  # The tarball might extract its contents directly or into a subfolder.
  # We check and adjust if needed to ensure the GCC binary is at the expected path.
  if [[ ! -x "$GCC" && -x "$TOOLCHAIN_DIR/toolchain-3.4.x/bin/mipsel-linux-uclibc-gcc" ]]; then
    echo "Toolchain extracted to bin/ directly."
  elif [[ ! -x "$GCC" ]]; then
    # Fallback: search for the GCC binary and symlink or move if necessary
    FOUND_GCC=$(find "$TOOLCHAIN_DIR" -name "mipsel-linux-uclibc-gcc" -type f | head -n 1)
    if [[ -n "$FOUND_GCC" ]]; then
      echo "Found GCC at $FOUND_GCC, ensuring correct path..."
      ln -sf "$FOUND_GCC" "$GCC"
    fi
  fi
fi

# ---- 3. Verify the toolchain can execute (catches missing 32-bit libs) --
if ! "$GCC" --version >/dev/null 2>&1; then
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
