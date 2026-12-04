#!/usr/bin/env bash
# Disable OpenWrt's global IPv6 build option before make defconfig.
# Some 24.10 source revisions declare IPV6 as "def_bool y", overriding
# the disabled value in the supplied seed .config.
set -euo pipefail

OWRT="${1:?Usage: disable-ipv6.sh /path/to/openwrt}"
CFG="$OWRT/config/Config-build.in"
[ -f "$CFG" ] || { echo "ERROR: missing $CFG" >&2; exit 1; }

python3 - "$CFG" <<'PY'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
text = path.read_text()
lines = text.splitlines(keepends=True)

start = next((i for i, line in enumerate(lines) if line.strip() == "config IPV6"), None)
if start is None:
    raise SystemExit("ERROR: config IPV6 block not found in config/Config-build.in")

end = len(lines)
for i in range(start + 1, len(lines)):
    line = lines[i]
    if line.strip() and not line[0].isspace() and not line.lstrip().startswith("#"):
        end = i
        break

block = "".join(lines[start:end])
if re.search(r"(?m)^[ \t]*def_bool[ \t]+y[ \t]*$", block):
    block = re.sub(
        r"(?m)^([ \t]*)def_bool[ \t]+y[ \t]*$",
        lambda m: m.group(1) + 'bool "Enable IPv6 support in packages"\n' + m.group(1) + "default n",
        block,
        count=1,
    )
elif re.search(r"(?m)^[ \t]*default[ \t]+y[ \t]*$", block):
    block = re.sub(
        r"(?m)^([ \t]*)default[ \t]+y[ \t]*$",
        lambda m: m.group(1) + "default n",
        block,
        count=1,
    )
elif re.search(r"(?m)^[ \t]*def_bool[ \t]+n[ \t]*$", block) or re.search(r"(?m)^[ \t]*default[ \t]+n[ \t]*$", block):
    pass
else:
    raise SystemExit("ERROR: unsupported config IPV6 block; refusing unsafe edit")

lines[start:end] = [block]
path.write_text("".join(lines))
print("IPv6 Kconfig default disabled:", path)
PY

grep -n -A4 '^config IPV6' "$CFG"
