Drop `*.patch` files here (git format, paths relative to the OpenWrt root, e.g.
`target/linux/ramips/patches-6.6/9xx-name.patch`). `scripts/patch-kernel.sh`
copies every patch into the ramips patch directory and appends
`config-fragment` to the mt7620 kernel config.
