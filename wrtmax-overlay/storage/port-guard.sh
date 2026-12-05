#!/bin/sh
# port-guard.sh [start|apply|stop]
# Anti-loop (STP), rogue-DHCP block, MT7620 switch port isolation, cable-short watchdog.
# !! Port numbers / MIB offsets are board specific. Verify on a real K2 with:
#    switch reg r 0x4000 ; mii_mgr -g -p 0 -r 1  (see README "Hardware verification")
BR=br0
WAN_PORT=4                 # blue uplink (MT7620 port 4 on K2)
LAN_PORTS="0 1 2 3"        # yellow ports
CPU_PORT=6
MIB_RXERR_OFF=0x4010       # per-port MIB base = 0x4000 + 0x100*port ; RX bad/err counter (VERIFY)
MIB_RXPKT_OFF=0x4020       # RX good packet counter (VERIFY)
STORM_PPS=50000            # packets/10s per port considered a storm
ERR_LIMIT=2000
LED_GPIO=""                # set front LED gpio if known, e.g. 43 (VERIFY)
PID=/var/run/port-guard.pid

hex(){ printf '0x%x' "$1"; }
isolate(){
  # port matrix: LAN port may only talk to WAN + CPU (reg 0x2n04 bits 23:16)
  MASK=$(( (1<<WAN_PORT) | (1<<CPU_PORT) ))
  for p in $LAN_PORTS; do
    R=$(hex $((0x2004 + 0x100*p)))
    V=$(switch reg r $R 2>/dev/null | sed -n 's/.*= *\(0x\)\?\([0-9a-fA-F]*\).*/\2/p' | head -1)
    [ -z "$V" ] && V=ff0003
    NEW=$(( (0x$V & 0xff00ffff) | (MASK<<16) ))
    switch reg w $R $(hex $NEW) 2>/dev/null
  done
  # Linux bridge isolated flag (if iproute2 'bridge' exists)
  if command -v bridge >/dev/null 2>&1; then
    for i in $(ls /sys/class/net/$BR/brif 2>/dev/null); do
      case $i in ra*|rai*|apcli*) bridge link set dev $i isolated on 2>/dev/null;; esac
    done
  fi
}
rogue_dhcp(){
  ebtables -F FORWARD 2>/dev/null; ebtables -F INPUT 2>/dev/null
  MAC=$(nvram get wrtmax_dhcp_server_mac)
  # never accept DHCP server replies (UDP sport 67) from Wi-Fi
  for i in ra0 rai0 ra1 ra2 ra3 ra4 rai1 rai2 rai3 rai4 apcli0 apclii0; do
    ebtables -A FORWARD -i $i -p IPv4 --ip-proto udp --ip-sport 67 --ip-dport 68 -j DROP 2>/dev/null
    ebtables -A INPUT   -i $i -p IPv4 --ip-proto udp --ip-sport 67 --ip-dport 68 -j DROP 2>/dev/null
  done
  # if MikroTik's MAC is configured, only that MAC may answer DHCP on the wire
  if [ -n "$MAC" ]; then
    ebtables -A FORWARD -p IPv4 --ip-proto udp --ip-sport 67 --ip-dport 68 -s ! $MAC -j DROP 2>/dev/null
  fi
  # only in AP mode with static LAN IP (a DHCP client would need UDP 68)
  if [ "$(nvram get wrtmax_mode)" = "ap" ] && [ "$(nvram get lan_proto_x)" = "0" ]; then
    iptables -C INPUT -p udp --dport 67:68 -j DROP 2>/dev/null || iptables -I INPUT -p udp --dport 67:68 -j DROP 2>/dev/null
  fi
}
apply(){
  brctl stp $BR on 2>/dev/null
  brctl setbridgeprio $BR 61440 2>/dev/null   # never become root bridge
  isolate; rogue_dhcp
}
phy(){ # port up|down
  if [ "$2" = down ]; then mii_mgr -s -p $1 -r 0 -v 0x0800 >/dev/null 2>&1
  else mii_mgr -s -p $1 -r 0 -v 0x1140 >/dev/null 2>&1; fi
}
led(){ [ -n "$LED_GPIO" ] && gpio l $LED_GPIO $1 $1 0 0 0 0 2>/dev/null; }
rd(){ switch reg r $(hex $((0x4000 + 0x100*$1 + ($2 - 0x4000)))) 2>/dev/null | sed -n 's/.*= *\(0x\)\?\([0-9a-fA-F]*\).*/\2/p' | head -1; }
watch(){
  for p in $LAN_PORTS; do eval "LP$p=0; LE$p=0"; done
  while :; do
    sleep 10
    for p in $LAN_PORTS; do
      E=$(rd $p $MIB_RXERR_OFF); K=$(rd $p $MIB_RXPKT_OFF)
      E=$((0x${E:-0})); K=$((0x${K:-0}))
      eval "PE=\$LE$p; PK=\$LP$p"
      dE=$((E-PE)); dK=$((K-PK)); eval "LE$p=$E; LP$p=$K"
      [ $PK -eq 0 ] && continue   # first sample
      if [ $dK -gt $STORM_PPS ] || [ $dE -gt $ERR_LIMIT ]; then
        logger -t port-guard "port $p storm/short (pkts=$dK err=$dE) -> PHY down"
        phy $p down; led 1
        ( sleep 120; phy $p up; led 0 ) &   # auto-retry after 2 min
      fi
    done
  done
}
case "$1" in
  start) apply
         # PHY power-down watchdog is OPT-IN (nvram set wrtmax_guard_phy=1) until MIB offsets are verified on your board
         if [ "$(nvram get wrtmax_guard_phy)" = "1" ]; then [ -f $PID ] && kill $(cat $PID) 2>/dev/null; watch & echo $! > $PID; fi ;;
  apply) apply ;;
  stop)  [ -f $PID ] && kill $(cat $PID); ebtables -F 2>/dev/null ;;
  *) echo "usage: $0 start|apply|stop";;
esac
