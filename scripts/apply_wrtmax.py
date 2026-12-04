#!/usr/bin/env python3
"""Apply WrtMax defaults to the Padavan PSG1218 source tree safely."""
from pathlib import Path
import os
import re
import sys


# Matches a C initializer RHS inside `{ "key", <value> }`.
# Accepts: optional cast + (string literal | macro call | numeric literal).
C_VALUE = (
    r'(?:\([A-Za-z_][\w\s\*]*\)\s*)?'                  # optional cast e.g. (char *)0
    r'(?:'
    r'"(?:\\.|[^"\\])*"'                                # "string literal"
    r'|[A-Za-z_][A-Za-z0-9_]*(?:\([^{}]*\))?'           # MACRO or MACRO(...)
    r'|[0-9]+[uUlL]*'                                   # 6, 100, 100UL
    r')'
)

STRICT = os.environ.get("WRTMAX_STRICT", "0") == "1"


def replace_nvram_default(source: str, key: str, value: str) -> tuple[str, int]:
    """
    Replace the C initializer value for an NVRAM key.

    Padavan defaults.c uses string literals, macros (DEF_LAN_ADDR),
    and sometimes placeholders like (char *)0. Accept all forms but only
    inside the matching { "key", value } initializer. Replace every
    occurrence: some defaults (notably sw_mode) occur in #if branches.
    """
    pattern = re.compile(
        r'(?P<prefix>\{\s*"' + re.escape(key) + r'"\s*,\s*)'
        + r'(?P<old>' + C_VALUE + r')'
        + r'(?P<suffix>\s*\})'
    )
    escaped = value.replace("\\", "\\\\").replace('"', '\\"')
    replacement = lambda m: m.group("prefix") + '"' + escaped + '"' + m.group("suffix")
    return pattern.subn(replacement, source)


def replace_version(source: str, key: str, value: str) -> str:
    pattern = re.compile(r"(?m)^" + re.escape(key) + r"=.*$")
    updated, count = pattern.subn(f"{key}={value}", source)
    if count != 1:
        raise SystemExit(f"Could not safely set {key} in versions.inc (matches={count})")
    return updated


def main() -> None:
    root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path("../padavan").resolve()

    trunk = root / "trunk"
    config = trunk / "configs/templates/PSG1218.config"
    defaults = trunk / "user/shared/defaults.c"
    versions = trunk / "versions.inc"

    for path in (config, defaults, versions):
        if not path.is_file():
            raise SystemExit(f"Required Padavan source file missing: {path}")

    # ---- 1. Board profile + IPv6 toggle ----------------------------------
    cfg = config.read_text(encoding="utf-8", errors="replace")
    if ('CONFIG_FIRMWARE_PRODUCT_ID="PSG1218"' not in cfg
            or "CONFIG_PRODUCT=MT7620" not in cfg):
        raise SystemExit("PSG1218 template does not identify the expected MT7620 board")

    cfg, ipv6_count = re.subn(
        r"(?m)^CONFIG_FIRMWARE_ENABLE_IPV6=y$",
        "CONFIG_FIRMWARE_ENABLE_IPV6=n",
        cfg,
    )
    if ipv6_count > 1:
        raise SystemExit(f"Unexpected duplicate IPv6 config entries (matches={ipv6_count})")
    config.write_text(cfg, encoding="utf-8")

    # ---- 2. NVRAM defaults -----------------------------------------------
    values = {
        "lan_ipaddr":       "192.168.1.20",
        "lan_netmask":      "255.255.255.0",
        "lan_gateway":      "192.168.1.1",
        "lan_proto_x":      "0",
        "lan_dhcpd_x":      "0",
        "dhcp_enable_x":    "0",
        "sw_mode":          "3",
        "computer_name":    "WrtMax-K2",
        "rt_country_code":  "PA",
        "wl_country_code":  "PA",
        "rt_ssid":          "AbduRaheem_2G",
        "rt_ssid2":         "AbduRaheem_2G",
        "rt_channel":       "6",
        "rt_auth_mode":     "open",
        "rt_TxPower":       "100",
        "wl_ssid":          "AbduRaheem_5G",
        "wl_ssid2":         "AbduRaheem_5G",
        "wl_channel":       "36",
        "wl_auth_mode":     "open",
        "wl_TxPower":       "100",
    }

    source = defaults.read_text(encoding="utf-8", errors="replace")
    applied, missing = 0, []
    for key, value in values.items():
        source, count = replace_nvram_default(source, key, value)
        if count < 1:
            missing.append(key)
            print(f"WARN: NVRAM default not found, skipped: {key}")
            continue
        applied += 1
        print(f"Set {key}={value} ({count} initializer(s))")

    if applied == 0:
        raise SystemExit(
            "Could not apply ANY NVRAM defaults — defaults.c format is likely incompatible "
            "with this fork. Inspect trunk/user/shared/defaults.c."
        )
    if STRICT and missing:
        raise SystemExit(f"WRTMAX_STRICT=1 but {len(missing)} NVRAM key(s) were missing: {missing}")
    print(f"Applied {applied}/{len(values)} NVRAM defaults; missing: {missing or 'none'}")

    defaults.write_text(source, encoding="utf-8")

    # ---- 3. Versions ------------------------------------------------------
    version_text = versions.read_text(encoding="utf-8", errors="replace")
    version_text = replace_version(version_text, "FIRMWARE_ROOTFS_VER", "3.9")
    version_text = replace_version(version_text, "FIRMWARE_BUILDS_VER", "099")
    versions.write_text(version_text, encoding="utf-8")

    # ---- 4. WrtMax logo ---------------------------------------------------
    candidates = [
        Path(__file__).resolve().parents[1] / "assets/wrtmax-logo.png",
        Path(__file__).resolve().parent / "wrtmax-logo.png",
    ]
    logo = next((p for p in candidates if p.is_file()), None)
    if logo is None:
        raise SystemExit(
            "Required WrtMax logo missing; looked at: "
            + ", ".join(str(p) for p in candidates)
        )
    web_images = trunk / "user/www/images"
    web_images.mkdir(parents=True, exist_ok=True)
    (web_images / "wrtmax-logo.png").write_bytes(logo.read_bytes())

    print("WrtMax defaults applied to Padavan PSG1218 source.")


if __name__ == "__main__":
    main()
