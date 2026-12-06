# WrtMax – Padavan firmware project for Phicomm K2 (PSG1218)

GitHub Actions project for building the Padavan-based PSG1218 firmware with the WrtMax interface overlay.

## Build

1. Push this repository to GitHub.
2. Open **Actions → Build WrtMax Padavan (Phicomm K2 PSG1218)** and run the workflow.
3. Download `WrtMax-PSG1218` after a successful run. The workflow checks **every generated TRX/BIN image** against the requested hard limit of **7,000,000 bytes** and fails if any image is larger.
4. Keep a verified bootloader/recovery backup before flashing.

The 7MB limit is a build-time gate, not a claim that this source archive has already been built. The actual image size can only be confirmed by running the GitHub Actions build against the selected Padavan base and toolchain. Optional SNMP and HTTPS packages are disabled in the size-oriented configuration; the base firmware's ordinary web administration remains available. Core Padavan configuration pages and handlers are retained.

## WrtMax interface

- Replaces the stock navigation with a responsive WrtMax sidebar and top bar on all injected Padavan ASP pages.
- Automatically imports the original firmware's available menu links, groups them into Wireless, Network, Security, System, Monitoring and Other settings, and hides the original navigation chrome. This preserves access to the underlying Padavan configuration pages and their original handlers.
- Applies a unified WrtMax visual theme to the stock settings pages rather than replacing Padavan's configuration backend.
- Keeps Quick Setup as the central WrtMax configuration page for operation mode, LAN, WAN/PPPoE, wireless, WDS/Mesh and additional settings.
- English is the default UI language. An Arabic translation layer is included; untranslated labels remain English. Chinese `.dict` translation files are removed from the shipped web tree and Chinese choices are filtered from language selectors where present.
- SSID inputs accept Unicode text and emoji subject to the Wi-Fi SSID limit of **32 UTF-8 bytes**. Some legacy wireless driver builds may still reject particular Unicode/emoji sequences; browser-side validation cannot override a driver limitation.

## Preserved defaults

The overlay continues to set the requested defaults:

- LAN address: `192.168.1.20`
- 2.4GHz SSID: `AbduRaheem_2G`
- 5GHz SSID: `AbduRaheem_5G`
- Country code: `PA`
- 2.4GHz channel: `6`
- 5GHz channel: `36`
- AP mode with DHCP server disabled

Other board and wireless defaults are not intentionally rewritten by the UI redesign. Existing WrtMax storage scripts and their opt-in safety controls are retained.

## Important hardware notes

This repository is an overlay/build project and has not been validated on a physical router in this session. The generated image must be tested on the exact PSG1218 hardware revision. In particular, wireless Unicode handling, WDS/Mesh mode behavior, switch register offsets, GPIO assignments, and the final flash partition fit require device-side verification. The firmware build is expected to stop if the resulting image exceeds 7,000,000 bytes.

## Project layout

- `.github/workflows/build-wrtmax-padavan.yml` – reproducible GitHub Actions build and image-size gate.
- `wrtmax-overlay/www/` – Quick Setup, WrtMax navigation shell, translations and theme.
- `wrtmax-overlay/tools/` – source-tree patchers for Padavan defaults, variables, reset/boot hooks and build options.
- `wrtmax-overlay/storage/` – WrtMax runtime scripts embedded into the firmware.


## Responsive WrtMax UI update
- Adds a device-width viewport to every ASP page, including legacy settings pages.
- Keeps the WrtMax navigation drawer closed by default on desktop and mobile so content uses the available width.
- Hides common Padavan/ASUS legacy logo and chrome selectors without removing original ASP/CGI settings handlers.
- Adds mobile-first layout rules for forms, tables, tabs, buttons, and Quick Setup.
- Original Padavan settings handlers remain the backend; the visible shell is WrtMax rather than a rewrite of every backend form.
