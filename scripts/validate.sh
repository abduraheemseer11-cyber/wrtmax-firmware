#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 -m py_compile "$ROOT/scripts/apply_wrtmax.py"
python3 - <<'PY' "$ROOT/config/wrtmax.env"
from pathlib import Path
import sys
p=Path(sys.argv[1]); d={}
for line in p.read_text().splitlines():
    line=line.strip()
    if not line or line.startswith('#'): continue
    k,v=line.split('=',1); d[k]=v
required={"LAN_IP":"192.168.1.20","DHCP_SERVER":"0","SW_MODE":"3","HOSTNAME":"WrtMax-K2","SSID_2G":"AbduRaheem_2G","SSID_5G":"AbduRaheem_5G","CHANNEL_2G":"6","CHANNEL_5G":"36","IPV6":"0"}
for k,v in required.items():
    assert d.get(k)==v, f"{k}: expected {v}, got {d.get(k)}"
print('WrtMax configuration validation passed.')
PY
