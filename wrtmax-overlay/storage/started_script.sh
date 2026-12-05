#!/bin/sh
# WrtMax started_script.sh  (runs after Padavan services are up)
W=/etc_ro/wrtmax; [ -d /etc/storage/wrtmax ] && W=/etc/storage/wrtmax
mkdir -p /etc/storage/wrtmax
for f in wrtmax-apply.sh port-guard.sh smart-rf.sh reset-handler.sh bwlimit.sh; do
  [ -f /etc/storage/wrtmax/$f ] || cp /etc_ro/wrtmax/$f /etc/storage/wrtmax/$f 2>/dev/null
  chmod 755 /etc/storage/wrtmax/$f 2>/dev/null
done
W=/etc/storage/wrtmax
$W/wrtmax-apply.sh boot
$W/port-guard.sh start &
$W/reset-handler.sh &
[ "$(nvram get wrtmax_smart_rf)" = "1" ] && $W/smart-rf.sh &
[ "$(nvram get wrtmax_bwlimit)" != "0" ] && $W/bwlimit.sh start &
