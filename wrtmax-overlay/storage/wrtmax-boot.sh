#!/bin/sh
# WrtMax boot script: launched by a hook compiled into rc (see tools/patch_boothook.py).
mkdir /var/run/wrtmax-boot.lock 2>/dev/null || exit 0     # run once per boot
W=/etc_ro/wrtmax
sleep 8                                                    # let services/wifi settle
$W/wrtmax-apply.sh boot
$W/port-guard.sh start &
[ "$(nvram get wrtmax_smart_rf)" = "1" ] && $W/smart-rf.sh &
[ "$(nvram get wrtmax_bwlimit)" != "0" ] && [ -n "$(nvram get wrtmax_bwlimit)" ] && $W/bwlimit.sh start &
# reset-handler.sh is NOT started: GPIO is unverified and the stock watchdog handles the button
# (the lock is enforced by the watchdog patch). Start it manually only after verifying RESET_GPIO.
exit 0
