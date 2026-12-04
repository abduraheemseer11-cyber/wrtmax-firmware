# WrtMax feature porting notes

OpenWrt-only components in the previous project were intentionally not copied into Padavan:

- LuCI controllers/views and LuCI theme (Lua/ucode/JS) are not Padavan WebUI modules.
- rpcd/ubus ACL JSON, procd init scripts, UCI defaults, nftables bridge rules and OpenWrt package Makefiles are not native Padavan interfaces.
- The old C `wrtmax-guard` daemon was written against the OpenWrt configuration/runtime and requires a Padavan-specific port before inclusion.
- OpenWrt's `usteer`, `ustp`, `swconfig` package selection and `iw`-based spectrum script cannot be assumed to exist or behave identically in Padavan.

The initial Padavan port applies only settings that map directly to Padavan NVRAM defaults. VLAN/port isolation, RSTP/loop protection, spectrum scanning, auto-upgrade and a complete WrtMax dashboard are not claimed as implemented.
