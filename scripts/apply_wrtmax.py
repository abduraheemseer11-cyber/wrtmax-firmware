#!/usr/bin/env python3
"""Apply WrtMax defaults to the Padavan PSG1218 source tree safely."""
from pathlib import Path
import re, sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "../padavan")
trunk = root / "trunk"
config = trunk / "configs/templates/PSG1218.config"
defaults = trunk / "user/shared/defaults.c"
versions = trunk / "versions.inc"
for p in (config, defaults, versions):
    if not p.is_file():
        raise SystemExit(f"Required Padavan source file missing: {p}")

# Ensure the exact PSG1218/MT7620 board profile, retaining board-specific driver settings.
cfg = config.read_text(errors="replace")
if 'CONFIG_FIRMWARE_PRODUCT_ID="PSG1218"' not in cfg or 'CONFIG_PRODUCT=MT7620' not in cfg:
    raise SystemExit("PSG1218 template does not identify the expected MT7620 board")
cfg = re.sub(r'(?m)^CONFIG_FIRMWARE_ENABLE_IPV6=y$', 'CONFIG_FIRMWARE_ENABLE_IPV6=n', cfg)
config.write_text(cfg)

# The Padavan defaults table is the correct persistent-default layer for this firmware.
s = defaults.read_text(errors="replace")
values = {
    "lan_ipaddr": "192.168.1.20",
    "lan_netmask": "255.255.255.0",
    "lan_gateway": "192.168.1.1",
    "lan_proto_x": "0",
    "lan_dhcpd_x": "0",
    "dhcp_enable_x": "0",
    "sw_mode": "3",
    "computer_name": "WrtMax-K2",
    "rt_country_code": "PA",
    "wl_country_code": "PA",
    "rt_ssid": "AbduRaheem_2G",
    "rt_ssid2": "AbduRaheem_2G",
    "rt_channel": "6",
    "rt_auth_mode": "open",
    "rt_TxPower": "100",
    "wl_ssid": "AbduRaheem_5G",
    "wl_ssid2": "AbduRaheem_5G",
    "wl_channel": "36",
    "wl_auth_mode": "open",
    "wl_TxPower": "100",
}
for key, value in values.items():
    pattern = re.compile(r'(\{\s*"' + re.escape(key) + r'"\s*,\s*)"[^"]*"(\s*\})')
    s, n = pattern.subn(lambda m: m.group(1) + '"' + value + '"' + m.group(2), s, count=1)
    if n != 1:
        raise SystemExit(f"Could not safely set Padavan NVRAM default: {key} (matches={n})")
# Do not change driver TxPower semantics; this is not a dBm value.
defaults.write_text(s)

v = versions.read_text(errors="replace")
v = re.sub(r'(?m)^FIRMWARE_ROOTFS_VER=.*$', 'FIRMWARE_ROOTFS_VER=3.9', v)
v = re.sub(r'(?m)^FIRMWARE_BUILDS_VER=.*$', 'FIRMWARE_BUILDS_VER=099', v)
versions.write_text(v)

# Keep the WrtMax logo in the source web assets as a branded resource.
logo = Path(__file__).resolve().parents[1] / "assets/wrtmax-logo.png"
web_images = trunk / "user/www/images"
web_images.mkdir(parents=True, exist_ok=True)
(web_images / "wrtmax-logo.png").write_bytes(logo.read_bytes())
print("WrtMax defaults applied to Padavan PSG1218 source.")
