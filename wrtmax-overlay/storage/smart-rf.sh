#!/bin/sh
# smart-rf.sh : Idle RF optimizer & eco power saver. Enabled only if wrtmax_smart_rf=1.
# 0 clients for 4h -> lower TX power ; 0 clients for 6h -> pick cleanest channel.
IDLE=0; LOW=0; SCAN=0
cnt(){ N=0; for i in ra0 rai0; do c=$(iwpriv $i show stainfo 2>/dev/null | grep -c -E '^[0-9A-Fa-f]{2}:'); N=$((N+c)); done; echo $N; }
best_ch(){ # $1 iface, rest candidate channels
  IF=$1; shift; BEST=""; MIN=999
  iwpriv $IF set SiteSurvey=1 >/dev/null 2>&1; sleep 6
  S=$(iwpriv $IF get_site_survey 2>/dev/null)
  for c in "$@"; do n=$(echo "$S" | awk -v c="$c" '$2==c' | wc -l); [ $n -lt $MIN ] && { MIN=$n; BEST=$c; }; done
  echo $BEST
}
while :; do
  sleep 300
  [ "$(nvram get wrtmax_smart_rf)" = "1" ] || { IDLE=0; LOW=0; SCAN=0; continue; }
  if [ "$(cnt)" -gt 0 ]; then
    IDLE=0
    if [ $LOW = 1 ]; then iwpriv ra0 set TxPower=100; iwpriv rai0 set TxPower=100; LOW=0; fi
    SCAN=0; continue
  fi
  IDLE=$((IDLE+300))
  if [ $IDLE -ge 14400 ] && [ $LOW = 0 ]; then iwpriv ra0 set TxPower=30; iwpriv rai0 set TxPower=30; LOW=1; logger -t smart-rf "eco: TX power lowered"; fi
  if [ $IDLE -ge 21600 ] && [ $SCAN = 0 ]; then
    c2=$(best_ch ra0 1 6 11);  [ -n "$c2" ] && nvram set rt_channel=$c2 && iwpriv ra0 set Channel=$c2
    c5=$(best_ch rai0 36 40 44 48 149 153 157 161); [ -n "$c5" ] && nvram set wl_channel=$c5 && iwpriv rai0 set Channel=$c5
    nvram commit; SCAN=1; logger -t smart-rf "scanned: 2G=$c2 5G=$c5"
  fi
done
