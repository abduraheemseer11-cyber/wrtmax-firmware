#!/bin/sh
# WrtMax shared helpers (sourced by apply.sh, vlan.sh and uci-defaults)

wm_q() { uci -q get "wrtmax.quick.$1"; }

# radio name for a band (2g|5g)
wm_radio() {
	local want="$1" r b ch
	for r in $(uci -q show wireless | sed -n 's/^wireless\.\(radio[0-9]*\)=wifi-device/\1/p'); do
		b="$(uci -q get wireless.$r.band)"
		if [ -z "$b" ]; then
			ch="$(uci -q get wireless.$r.channel)"
			case "$ch" in ''|auto) ;; *) [ "$ch" -le 14 ] 2>/dev/null && b=2g || b=5g ;; esac
		fi
		[ "$b" = "$want" ] && { echo "$r"; return; }
	done
}

# all wifi-iface section names
wm_ifaces() { uci -q show wireless | sed -n 's/^wireless\.\([^.=]*\)=wifi-iface/\1/p'; }

# the primary AP iface of a radio (no wrtmax_role tag)
wm_main_iface() {
	local s
	for s in $(wm_ifaces); do
		[ "$(uci -q get wireless.$s.device)" = "$1" ] || continue
		[ -z "$(uci -q get wireless.$s.wrtmax_role)" ] || continue
		echo "$s"; return
	done
}

# delete every wifi-iface with the given wrtmax_role
wm_del_role() {
	local s
	for s in $(wm_ifaces); do
		[ "$(uci -q get wireless.$s.wrtmax_role)" = "$1" ] && uci -q delete "wireless.$s"
	done
}

# security helper: wm_sec <section> <password-or-empty>
wm_sec() {
	local s="$1" pw="$2"
	if [ -n "$pw" ]; then
		uci set wireless.$s.encryption='psk2+ccmp'
		uci set wireless.$s.key="$pw"
		uci set wireless.$s.ieee80211w='1'
		uci set wireless.$s.ieee80211r='1'
		uci set wireless.$s.mobility_domain='4f57'
		uci set wireless.$s.ft_over_ds='0'
		uci set wireless.$s.ft_psk_generate_local='1'
	else
		uci set wireless.$s.encryption='none'
		uci -q delete wireless.$s.key
		uci -q delete wireless.$s.ieee80211w
		uci -q delete wireless.$s.ieee80211r
		uci -q delete wireless.$s.mobility_domain
		uci -q delete wireless.$s.ft_over_ds
		uci -q delete wireless.$s.ft_psk_generate_local
	fi
}

# roaming / latency / isolation settings common to every AP iface
wm_ap_common() {
	local s="$1"
	uci set wireless.$s.mode='ap'
	uci set wireless.$s.isolate='1'
	uci set wireless.$s.wmm='1'
	uci set wireless.$s.uapsd='0'
	uci set wireless.$s.dtim_period='1'
	uci set wireless.$s.ieee80211k='1'
	uci set wireless.$s.bss_transition='1'
	uci set wireless.$s.wnm_sleep_mode='0'
	uci set wireless.$s.maxassoc='24'
}

# wm_apply_radio <radio> <ssid> <channel> <htmode> <txpower> <password> <network>
wm_apply_radio() {
	local r="$1" ssid="$2" ch="$3" ht="$4" tx="$5" pw="$6" net="$7" s
	[ -n "$r" ] || return 0
	uci set wireless.$r.disabled='0'
	uci set wireless.$r.country='US'
	uci set wireless.$r.channel="$ch"
	uci set wireless.$r.htmode="$ht"
	uci set wireless.$r.txpower="$tx"
	s="$(wm_main_iface $r)"
	[ -n "$s" ] || { s="wrtmax_main_$r"; uci set wireless.$s=wifi-iface; uci set wireless.$s.device="$r"; }
	uci set wireless.$s.ssid="$ssid"
	uci set wireless.$s.network="$net"
	wm_ap_common "$s"
	wm_sec "$s" "$pw"
	uci -q delete wireless.$s.hidden
}

# wm_guests <count> <ssid> <password> <network>
wm_guests() {
	local n="$1" ssid="$2" pw="$3" net="$4" r i s
	wm_del_role guest
	[ "${n:-0}" -gt 0 ] 2>/dev/null || return 0
	for r in $(wm_radio 2g) $(wm_radio 5g); do
		i=1
		while [ "$i" -le "$n" ]; do
			s="wrtmax_guest_${r}_$i"
			uci set wireless.$s=wifi-iface
			uci set wireless.$s.device="$r"
			uci set wireless.$s.wrtmax_role='guest'
			uci set wireless.$s.ssid="${ssid}_Guest$i"
			uci set wireless.$s.network="$net"
			wm_ap_common "$s"
			wm_sec "$s" "$pw"
			i=$((i + 1))
		done
	done
}

# CPU-facing netdev (eth0) derived from the bridge ports
wm_cpu_if() {
	local p
	p="$(uci -q get network.brlan.ports | awk '{print $1}')"
	[ -n "$p" ] || p="$(uci -q get network.@device[0].ports | awk '{print $1}')"
	p="${p%%.*}"
	echo "${p:-eth0}"
}

# dns block on/off (on = router refuses DNS, MikroTik handles it)
wm_dns_block() {
	if [ "$1" = on ]; then
		uci -q set firewall.wrtmax_dns.enabled='1'
		uci -q set dhcp.@dnsmasq[0].port='0'
	else
		uci -q set firewall.wrtmax_dns.enabled='0'
		uci -q delete dhcp.@dnsmasq[0].port
	fi
}
