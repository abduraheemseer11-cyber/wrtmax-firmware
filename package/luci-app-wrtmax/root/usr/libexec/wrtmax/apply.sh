#!/bin/sh
# Applies wrtmax.quick.* to network / wireless / dhcp / firewall.
# Values come from UCI only and are always passed quoted - no shell evaluation.
. /usr/libexec/wrtmax/lib.sh

MODE="$(wm_q mode)"
SSID="$(wm_q ssid)"; [ -n "$SSID" ] || SSID="AbduRaheem"
PW="$(wm_q wpass)"
CH2="$(wm_q ch2)"; [ -n "$CH2" ] || CH2=5
CH5="$(wm_q ch5)"; [ -n "$CH5" ] || CH5=116
NET=lan

apply_lan() {
	local ip nm gw
	ip="$(wm_q ipaddr)"; nm="$(wm_q netmask)"; gw="$(wm_q gateway)"
	uci set network.lan.proto='static'
	uci set network.lan.ipaddr="${ip:-192.168.1.20}"
	uci set network.lan.netmask="${nm:-255.255.255.0}"
	if [ -n "$gw" ]; then uci set network.lan.gateway="$gw"; else uci -q delete network.lan.gateway; fi
	uci set dhcp.lan.ignore='1'
	wm_dns_block on
}

apply_wifi() {
	local r2 r5 v
	r2="$(wm_radio 2g)"; r5="$(wm_radio 5g)"
	v="$(wm_q vlan)"
	[ -n "$v" ] && NET="VLAN$v"
	wm_apply_radio "$r2" "$SSID" "$CH2" HT20  35 "$PW" "$NET"
	wm_apply_radio "$r5" "$SSID" "$CH5" VHT40 23 "$PW" "$NET"
	wm_guests "$(wm_q guests)" "$SSID" "$PW" "$NET"
	wm_del_role wds; wm_del_role mesh
	for r in $r2 $r5; do uci -q delete wireless.$r.wds; done
}

apply_vlan() {
	local v; v="$(wm_q vlan)"
	[ -n "$v" ] || return 0
	/usr/libexec/wrtmax/vlan.sh add "$v"
}

apply_wds() {
	local type id enc key r s
	type="$(wm_q wds_type)"; id="$(wm_q wds_id)"; enc="$(wm_q wds_enc)"; key="$(wm_q wds_key)"
	[ -n "$id" ] || id="${SSID}_WDS"
	r="$(wm_radio 5g)"; s="wrtmax_wds_$r"
	uci set wireless.$s=wifi-iface
	uci set wireless.$s.device="$r"
	uci set wireless.$s.wrtmax_role='wds'
	uci set wireless.$s.ssid="$id"
	uci set wireless.$s.network='lan'
	uci set wireless.$s.wds='1'
	if [ "$type" = receiver ]; then uci set wireless.$s.mode='sta'; else uci set wireless.$s.mode='ap'; uci set wireless.$s.isolate='0'; fi
	case "$enc" in
	psk2) uci set wireless.$s.encryption='psk2+ccmp'; uci set wireless.$s.key="$key" ;;
	sae)  uci set wireless.$s.encryption='sae'; uci set wireless.$s.key="$key"; uci set wireless.$s.ieee80211w='2' ;;
	hide) uci set wireless.$s.encryption='none'; [ "$type" = receiver ] || uci set wireless.$s.hidden='1' ;;
	*)    uci set wireless.$s.encryption='none' ;;
	esac
}

apply_mesh() {
	local id enc key r s
	id="$(wm_q mesh_id)"; enc="$(wm_q mesh_enc)"; key="$(wm_q mesh_key)"
	[ -n "$id" ] || id="${SSID}_MESH"
	for r in $(wm_radio 2g) $(wm_radio 5g); do
		s="wrtmax_mesh_$r"
		uci set wireless.$s=wifi-iface
		uci set wireless.$s.device="$r"
		uci set wireless.$s.wrtmax_role='mesh'
		uci set wireless.$s.mode='mesh'
		uci set wireless.$s.mesh_id="$id"
		uci set wireless.$s.mesh_fwding='1'
		uci set wireless.$s.network='lan'
		if [ "$enc" = sae ]; then
			uci set wireless.$s.encryption='sae'; uci set wireless.$s.key="$key"
		else
			uci set wireless.$s.encryption='none'; uci -q delete wireless.$s.key
		fi
	done
}

apply_pppoe() {
	local dev user pass dns v
	dev="$(wm_q wan_if)"; [ -n "$dev" ] || dev="br-lan"
	user="$(wm_q pppoe_user)"; pass="$(wm_q pppoe_pass)"; dns="$(wm_q dns)"
	uci set network.wan=interface
	uci set network.wan.proto='pppoe'
	uci set network.wan.device="$dev"
	uci set network.wan.username="$user"
	uci set network.wan.password="$pass"
	uci set network.wan.ipv6='0'
	uci -q delete network.wan.dns
	if [ -n "$dns" ]; then
		uci set network.wan.peerdns='0'
		for v in $(echo "$dns" | tr ',;' '  '); do uci add_list network.wan.dns="$v"; done
	else
		uci -q delete network.wan.peerdns
	fi
	if [ "$(wm_q disable_dhcp)" = 1 ]; then
		uci set dhcp.lan.ignore='1'; wm_dns_block on
	else
		uci -q delete dhcp.lan.ignore
		uci set dhcp.lan.start='100'; uci set dhcp.lan.limit='150'; uci set dhcp.lan.leasetime='12h'
		wm_dns_block off
	fi
}

case "$MODE" in
pppoe) apply_pppoe ;;
ap)   apply_lan; apply_wifi; apply_vlan ;;
wds)  apply_lan; apply_wifi; apply_vlan; apply_wds ;;
mesh) apply_lan; apply_wifi; apply_vlan; apply_mesh ;;
*) echo "unknown mode '$MODE'" >&2; exit 1 ;;
esac

uci set wrtmax.quick.applied_mode="$MODE"
uci commit network; uci commit wireless; uci commit dhcp; uci commit firewall; uci commit wrtmax

# detach: the HTTP response must reach the browser before the network restarts
( sleep 3
  /etc/init.d/network reload
  /etc/init.d/firewall reload
  /etc/init.d/dnsmasq restart
  /etc/init.d/wrtmax-net restart
  wifi reload ) >/dev/null 2>&1 &
exit 0
