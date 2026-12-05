# WrtMax – Padavan firmware for Phicomm K2 (PSG1218)

GitHub Actions project that clones a maintained Padavan fork (default `hanwckf/rt-n56u`), builds the mipsel toolchain,
injects the **WrtMax** overlay (dark-purple UI, Quick Setup, hardened defaults, protection scripts) and builds `PSG1218`.

## Use
1. Create a GitHub repo and push this folder.
2. Your logo is already at `wrtmax-overlay/assets/logo.png` (+ `logo-small.png`). To change it, replace both files (small = 64×64).
3. **Actions → Build WrtMax Padavan (Phicomm K2 PSG1218) → Run workflow.** (First run ≈ 1–2 h if the toolchain compiles from source.)
4. Download artifact `WrtMax-PSG1218` (`.trx`/`.bin` + `SHA256SUMS.txt`). The job fails if the image is > 7,900,000 bytes (`MAX_SIZE` in the workflow; the K2 8 MB flash firmware partition is ≈7.75 MB).
5. Flash via the stock/Breed web updater. **Keep a Breed bootloader backup first.**

## What the overlay does
| Area | Implementation |
|---|---|
| Hardening | `tools/patch_config.py` disables dropbear/ssh/extra services in `PSG1218.config`; defaults set `sshd_enable=0`, `telnetd=0`; `wrtmax-apply.sh` kills dnsmasq in AP mode. HTTP 80 + HTTPS 443 only |
| Defaults | `tools/patch_defaults.py` edits `user/shared/defaults.c` (Padavan has no `defaults.h`): AP mode, `192.168.1.20`, DHCP off, country `PA`, SSIDs `AbduRaheem_2G/5G`, ch 6/36, isolation, `wrtmax_*` vars |
| Quick Setup | `www/QuickSetup.asp` posts `wrtmax_*` vars (registered in `httpd/variables.c` by `patch_variables.py`) and reboots; `wrtmax-apply.sh` translates them to Padavan nvram + `.dat` tweaks (FT/RRM/WNM, TxPower 100, MaxStaNum 25/35, BssidNum) |
| Theme | `www/wrtmax.css` + `wrtmax-shell.js` are injected into every `.asp`; hides ASUS chrome, adds top bar (logo + ☰) and single-column purple drawer; login logo; Quick Setup is the landing page |
| Scripts | `storage/`: `port-guard.sh` (STP, rogue DHCP block, switch isolation, storm watchdog), `smart-rf.sh`, `reset-handler.sh`, `bwlimit.sh` (off; `nvram set wrtmax_bwlimit=15`), `post_wan_script.sh`, `started_script.sh` |
| MikroTik | `hw_nat_mode=1`, `snmpd` community `wrtmax-ro` |

## IMPORTANT – not hardware-tested
This project was generated without access to the router or the Padavan source tree, so these must be verified on a real K2 / fork:
* **Patch targets** (`defaults.c`, `variables.c`, `rc/Makefile`, watchdog reset hook) differ between forks. Each patch script prints `WARN`/`note` lines in the Actions log when it can't find its anchor — read them.
* **Switch port numbers & MIB offsets** in `port-guard.sh` (WAN=4, LAN=0–3, CPU=6; `0x2n04` port-matrix register; counters at `0x4010/0x4020`), the **reset-button GPIO** (`13`) and **LED GPIO** are placeholders. Check with `switch reg r`, `mii_mgr`, `gpio`.
* **LAN-to-LAN isolation** is done with the MT7620 port-matrix. Because all ports share the CPU/bridge, strict isolation may additionally need per-port VLANs; the script also sets the bridge `isolated` flag on Wi-Fi ports when `bridge` exists.
* Stock Padavan supports 1 guest SSID per radio; `MORE GUEST.SSID 0–4` sets `BssidNum` in the `.dat` files — MBSS behaviour depends on the driver.
* Web menu link filenames in `wrtmax-shell.js` (System/Services/Network sub-pages) follow common Padavan names; adjust to your fork.
* Image size: a build with SNMP+HTTPS+ebtables+tc should fit; if not, disable more options in `patch_config.py`.
* MikroTik gateway default is `192.168.1.1`; change in `patch_defaults.py` if different.
* The requirement text gives two size limits (7.8 MB and 6 MB); the workflow uses the hard 7.9 MB limit.

## After flashing (IMPORTANT)
* A re-flash does **not** erase the router's saved settings (nvram + /etc/storage live in a separate flash partition). WrtMax now runs its boot script from the read-only firmware (`/etc_ro/wrtmax/`), via a hook patched into `rc`, so it works even on top of old saved settings.
* On the first boot the script applies the WrtMax defaults (IP `192.168.1.20`, SSIDs `AbduRaheem_2G/5G`, country PA) and **reboots once** automatically. Wait ~2 minutes.
* DHCP is disabled by design (AP mode for MikroTik). Until the router is on the MikroTik network, set a **static IP on your PC**: first boot (before the auto-reboot) the stock address is `192.168.123.1` (PC `192.168.123.2/24`); afterwards `192.168.1.20` (PC `192.168.1.50/24`, gateway `192.168.1.1`). Default Padavan login is `admin` / `admin`.
* If anything misbehaves, hold the reset button ~10 s to return to Padavan defaults.
* `port-guard.sh`'s PHY power-down watchdog and `reset-handler.sh` are **off** until their GPIO/MIB values are verified on the board (enable the watchdog with `nvram set wrtmax_guard_phy=1`).
* The workflow's `WrtMax-diagnostics` artifact now also contains `PSG1218.config`, `board.h` and the patch logs — send it back if SSID/IP still don't change.
