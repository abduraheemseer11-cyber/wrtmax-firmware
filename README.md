# WrtMax Firmware — Phicomm K2 v22.4 (OpenWrt 24.10.x)

Custom OpenWrt build for the **Phicomm K2 v22.4** (MT7620A, 8 MB flash, 64 MB RAM).
Output: `openwrt-24.10.8-ramips-mt7620-phicomm_k2-v22.4-squashfs-sysupgrade.bin` only (initramfs disabled).

## Repository layout
```
.github/workflows/build-firmware.yml   CI: clone -> feeds -> patch -> build -> Release
Makefile                               make build | lint | clean
config/seed.config                     .config seed (IPv6 off, wpad-mbedtls, LuCI minify...)
assets/logo.png                        original WrtMax logo
patches/kernel/                        *.patch + config-fragment
patches/wireless-regdb/db.txt          unlocked regulatory DB
scripts/                               build.sh inject.sh patch-*.sh prepare-theme.sh check-config.sh collect.sh
files/                                 firmware overlay (uci-defaults, reset button, nft rules, init)
package/wrtmax-guard/                  C daemon + spectrum scan + auto-upgrade
package/luci-app-wrtmax/               Lua controller/views + shell backend (apply.sh, vlan.sh)
package/luci-theme-wrtmax/             ucode templates, CSS, JS menu, login page
```

## Upload the logo / push to GitHub / download the firmware
1. Create an empty repository on GitHub (e.g. `wrtmax-firmware`).
2. Unzip this project. The logo is already in `assets/logo.png`; the optimised 256 px copy used inside the
   firmware is `package/luci-theme-wrtmax/htdocs/luci-static/wrtmax/logo.png`
   (replace `assets/logo.png` with another image and the CI re-generates the small copy).
3. Push:
   ```
   cd wrtmax-firmware
   git init && git add . && git commit -m "WrtMax firmware"
   git branch -M main
   git remote add origin https://github.com/<you>/wrtmax-firmware.git
   git push -u origin main
   ```
4. Open **Actions → Build WrtMax firmware → Run workflow** (or just push). First build takes 1–2 h.
5. Download the `.bin` (+ `.sha256`) from **Releases** (or the workflow Artifacts). Check with `sha256sum -c`.
6. Flash via the stock web UI / U-Boot / `sysupgrade -n firmware.bin`.

Local build: `make build` (Ubuntu 22.04 with the OpenWrt build dependencies).

## Things to know before flashing (read this)
* **Never built or flashed by the author of this scaffold.** Syntax-checked only (C compiled, shell `sh -n`, YAML parsed,
  channel scoring and port-guard logic exercised with fake `iw`/`swconfig`). Expect to fix small things on the first
  real build. Keep a TFTP/U-Boot recovery path ready.
* **LuCI in 24.10 is ucode/JS.** The Lua controller/views run through `luci-compat` (adds flash use). The theme uses
  ucode templates (`header.ut`, `footer.ut`, `sysauth.ut`) modelled on `luci-theme-bootstrap`; if a template variable
  differs in your exact tag, compare with `feeds/luci/themes/luci-theme-bootstrap/ucode/template/themes/bootstrap/`.
* **Open Wi-Fi + unlocked regdb**: no DFS flags means no radar detection and high TX power. Legal responsibility is yours.
  The MT7620 2.4 GHz driver clamps `txpower 35` to what the hardware supports.
* **Firewall**: only 80/443 (+161/udp SNMP, ICMP echo) are accepted from LAN; SSH rule is present but disabled —
  enable `WrtMax-ssh` under Network → Firewall if you need it (failsafe mode still works).
* **ebtables**: implemented with nftables' `bridge` family (same kernel backend as `ebtables-nft`).
* **Port isolation**: each client port is its own switch VLAN + `isolated` flag on the bridge; uplink = former WAN port
  (port numbers come from the stock board config, stored in `/etc/config/wrtmax`).
* **Add VLAN**: creates exactly `br-lan.ID`, bridge `ProID`, interface `VLANID`, and moves both radios to it. It also adds
  the switch VLAN tagged on uplink+CPU and puts `eth0.ID` in `ProID` so tagged frames from MikroTik really arrive.
* **WMM/noack**: OpenWrt exposes no `noack` option; WMM is on and U-APSD is off for fast hotspot redirect.
* **Jumbo**: MTU 1600 on `eth0`/`br-lan` (room for EoIP/QinQ), not 9000.
* **Auto-upgrade** needs a reboot (~1 min); it only runs after 6 h with 0 clients, verifies sha256 and `sysupgrade -T`.
* The profile name `phicomm_k2-v22.4` is the real OpenWrt device name; confirm tag `v24.10.8` exists
  (workflow input `openwrt_version` lets you pick another).

### Build configuration notes

- The build uses OpenWrt's `ustp` package for STP/RSTP; it no longer selects the unavailable `mstpd` package.
- The build patches OpenWrt's global IPv6 Kconfig default to `n` before `make defconfig`, then verifies that IPv6 and IPv6 userspace packages remain disabled.
