#!/bin/sh
# Optional per-IP bandwidth limiter template (DISABLED by default: wrtmax_bwlimit=0).
# Enable: nvram set wrtmax_bwlimit=15 (Mbit) ; nvram commit ; reboot.  Edit IPS for clients.
RATE=$(nvram get wrtmax_bwlimit)
IPS="192.168.1.101 192.168.1.102"       # example clients (edit)
IF=br0
case "$1" in
 start)
   [ "$RATE" = "0" -o -z "$RATE" ] && exit 0
   tc qdisc del dev $IF root 2>/dev/null
   tc qdisc add dev $IF root handle 1: htb default 999
   tc class add dev $IF parent 1: classid 1:999 htb rate 1000mbit
   n=10
   for ip in $IPS; do
     tc class add dev $IF parent 1: classid 1:$n htb rate ${RATE}mbit ceil ${RATE}mbit
     tc filter add dev $IF protocol ip parent 1: prio 1 u32 match ip dst $ip flowid 1:$n
     n=$((n+1))
   done ;;
 stop) tc qdisc del dev $IF root 2>/dev/null ;;
esac
