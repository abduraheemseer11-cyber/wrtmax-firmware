#!/bin/sh
# WrtMax post_wan_script.sh  (WAN up / bridge changes)
# Re-assert STP + hardware NAT + port isolation after any network restart.
W=/etc/storage/wrtmax
[ -x $W/port-guard.sh ] && $W/port-guard.sh apply
[ -f /proc/sys/net/ipv4/hwnat ] 2>/dev/null
nvram set hw_nat_mode=1
