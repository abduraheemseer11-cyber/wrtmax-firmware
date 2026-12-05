#!/bin/sh
# wrtmax-apply.sh [boot|live]
# Translates wrtmax_* nvram settings (written by QuickSetup.asp) into Padavan nvram
# and MediaTek .dat profile tweaks. Idempotent. Best-effort: verify var names on your fork.
g(){ nvram get "$1"; }
gd(){ v=$(nvram get "$1"); [ -n "$v" ] && echo "$v" || echo "$2"; }   # get with default
s(){ nvram set "$1=$2"; }
MODE=$(gd wrtmax_mode ap)
CHG=0
set_if(){ [ "$(g $1)" = "$2" ] || { s $1 "$2"; CHG=1; }; }

# --- first boot: enforce factory defaults once ---
if [ "$(g wrtmax_firstboot_done)" != "1" ]; then
  s wrtmax_firstboot_done 1; CHG=1
fi

# English UI once (user can change later in Administration)
if [ "$(g wrtmax_lang_set)" != "1" ]; then s preferred_lang EN; s wrtmax_lang_set 1; CHG=1; fi

set_if lan_ipaddr  "$(gd wrtmax_lan_ip 192.168.1.20)"
set_if lan_netmask "$(gd wrtmax_lan_mask 255.255.255.0)"
set_if rt_ssid "$(gd wrtmax_ssid2 AbduRaheem_2G)"; set_if wl_ssid "$(gd wrtmax_ssid5 AbduRaheem_5G)"
set_if rt_channel "$(gd wrtmax_ch2 6)"; set_if wl_channel "$(gd wrtmax_ch5 36)"
set_if rt_country_code PA; set_if wl_country_code PA
set_if rt_ap_isolate 1; set_if wl_ap_isolate 1
set_if rt_HT_BW 0; set_if wl_HT_BW 1

if [ "$(g wrtmax_wifi_pw_enable)" = "1" ] && [ -n "$(g wrtmax_wifi_pw)" ]; then
  for p in rt wl; do set_if ${p}_auth_mode psk2; set_if ${p}_crypto aes; set_if ${p}_wpa_psk "$(g wrtmax_wifi_pw)"; done
else
  for p in rt wl; do set_if ${p}_auth_mode open; done
fi

case "$MODE" in
  ap)
    set_if sw_mode 3; set_if dhcp_enable_x 0; set_if lan_proto_x 0
    set_if lan_gateway "$(gd wrtmax_gateway 192.168.1.1)" ;;
  pppoe)
    set_if sw_mode 1
    set_if wan_proto pppoe
    set_if wan_pppoe_user "$(g wrtmax_pppoe_user)"
    set_if wan_pppoe_passwd "$(g wrtmax_pppoe_pass)"
    if [ -n "$(g wrtmax_pppoe_dns)" ]; then set_if wan_dnsenable_x 0; set_if wan_dns1_x "$(g wrtmax_pppoe_dns)"; fi
    set_if dhcp_enable_x $([ "$(g wrtmax_pppoe_nodhcp)" = 1 ] && echo 0 || echo 1) ;;
  wds)
    set_if sw_mode 3
    case "$(g wrtmax_wds_mode)" in
      ap) M=0;; bridge) M=2;; repeater) M=4;; lazy) M=3;; *) M=2;; esac
    set_if rt_mode_x $M; set_if wl_mode_x $M
    set_if rt_wdsapply_x 1; set_if wl_wdsapply_x 1
    [ -n "$(g wrtmax_wds_mac)" ] && { set_if rt_wdslist "$(g wrtmax_wds_mac)"; set_if wl_wdslist "$(g wrtmax_wds_mac)"; } ;;
  mesh)
    set_if sw_mode 3
    # AP-Client / Universal repeater: target SSID from the WDS fields
    set_if rt_sta_ssid "$(g wrtmax_wds_ssid)"; set_if rt_sta_wpa_psk "$(g wrtmax_wds_key)" ;;
esac

# Telnet/SSH/DNS closed
set_if sshd_enable 0; set_if telnetd 0
killall dropbear telnetd 2>/dev/null
killall dnsmasq 2>/dev/null   # AP mode: port 53 closed (PPPoE router mode keeps dnsmasq)
[ "$MODE" = "pppoe" ] && /sbin/dnsmasq 2>/dev/null

# Persist and, if nvram changed at boot, reboot ONCE so the wifi/LAN config is regenerated (max 2 tries, no loops).
N=$(gd wrtmax_reboots 0)
if [ $CHG = 1 ]; then
  if [ "$1" = boot ] && [ "$N" -lt 2 ]; then
    s wrtmax_reboots $((N+1)); nvram commit; /sbin/mtd_storage.sh save 2>/dev/null; sleep 2; logger -t wrtmax "settings changed -> reboot"; reboot; exit 0
  fi
  nvram commit; /sbin/mtd_storage.sh save 2>/dev/null
elif [ "$N" != 0 ]; then s wrtmax_reboots 0; nvram commit; fi

# --- MediaTek .dat tweaks (applied after Padavan generates them) ---
DATCHG=0
patch_dat(){ # file key value
  [ -f "$1" ] || return
  if grep -q "^$2=" "$1"; then
    grep -q "^$2=$3\$" "$1" || { sed -i "s/^$2=.*/$2=$3/" "$1"; DATCHG=1; }
  else echo "$2=$3" >> "$1"; DATCHG=1; fi
}
BSS=$(( $(g wrtmax_guests) + 1 )); [ $BSS -gt 8 ] && BSS=8
for D in /etc/Wireless/RT2860/RT2860.dat /etc/Wireless/iNIC/iNIC_ap.dat /etc/Wireless/MT7612/MT7612.dat; do
  patch_dat $D CountryCode PA
  patch_dat $D FtSupport 1
  patch_dat $D RRMEnable 1
  patch_dat $D WNMEnable 1
  patch_dat $D NoForwarding 1
  patch_dat $D BssidNum $BSS
  patch_dat $D TxPower 100
  patch_dat $D CountryRegion 5; patch_dat $D CountryRegionABand 7
done
patch_dat /etc/Wireless/RT2860/RT2860.dat MaxStaNum 25
patch_dat /etc/Wireless/RT2860/RT2860.dat HT_BW 0
for D in /etc/Wireless/iNIC/iNIC_ap.dat /etc/Wireless/MT7612/MT7612.dat; do patch_dat $D MaxStaNum 35; done

if [ $DATCHG = 1 ]; then for i in ra0 rai0; do ifconfig $i down 2>/dev/null; ifconfig $i up 2>/dev/null; done; fi
[ -x /etc_ro/wrtmax/port-guard.sh ] && /etc_ro/wrtmax/port-guard.sh apply
exit 0
