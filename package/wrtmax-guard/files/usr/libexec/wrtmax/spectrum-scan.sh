#!/bin/sh
# WrtMax silent spectrum scan: picks the cleanest channel and applies it.
# 2.4 GHz candidates: 1 6 11.  5 GHz candidates depend on the configured width.
# Runs only when the guard daemon reports 0 clients for scan_after_minutes.

LOCK=/tmp/wrtmax-scan.lock
[ -e "$LOCK" ] && exit 0
trap 'rm -f $LOCK' EXIT
touch "$LOCK"

changed=0

iface_of_radio() {  # radioN -> first AP interface on it
	local r="$1" i
	for i in $(ls /sys/class/net 2>/dev/null); do
		[ -e "/sys/class/net/$i/phy80211" ] || continue
		[ "$(cat /sys/class/net/$i/phy80211/name 2>/dev/null)" = "phy${r#radio}" ] || continue
		iwinfo "$i" info 2>/dev/null | grep -q 'Mode: Master' && { echo "$i"; return; }
	done
}

# score <iface> <band 2g|5g> <width> <current_channel> -> prints best channel
score() {
	local ifn="$1" band="$2" width="$3" cur="$4" cands
	if [ "$band" = 2g ]; then
		cands="1 6 11"
	else
		case "$width" in
		80) cands="36 52 100 116 132 149" ;;
		40) cands="36 44 52 60 100 108 116 124 132 140 149 157" ;;
		*)  cands="36 40 44 48 52 56 60 64 100 104 108 112 116 120 124 128 132 136 140 149 153 157 161 165" ;;
		esac
	fi
	{
		iw dev "$ifn" scan ap-force 2>/dev/null | sed 's/^/SCAN /'
		iw dev "$ifn" survey dump 2>/dev/null | sed 's/^/SURV /'
	} | awk -v band="$band" -v width="$width" -v cur="$cur" -v cands="$cands" '
	function freq(c) { return band=="2g" ? 2407+5*c : 5000+5*c }
	/^SCAN BSS /            { inbss=1; next }
	/^SCAN[ \t]+freq:/      { f=int($3); next }
	/^SCAN[ \t]+signal:/    { s=$3+0; if (f>0) { n++; bf[n]=f; bs[n]=s }; f=0; next }
	/^SURV[ \t]+frequency:/ { sf=int($3); next }
	/^SURV[ \t]+noise:/     { noise[sf]=$3+0; next }
	/^SURV[ \t]+channel active time:/ { act[sf]=$5+0; next }
	/^SURV[ \t]+channel busy time:/   { busy[sf]=$5+0; next }
	END {
		nc=split(cands, c, " ")
		w = (band=="2g") ? 20 : width+0; if (w<20) w=20
		best=""; bestscore=1e9
		for (i=1;i<=nc;i++) {
			ch=c[i]; fc=freq(ch)
			center = fc + (w-20)/2
			sc=0
			for (k=1;k<=n;k++) {
				d = bf[k]-center; if (d<0) d=-d
				if (d < (w+20)/2) sc += (100 + bs[k]) > 0 ? (100 + bs[k]) : 0
			}
			if (act[fc] > 0) sc += 2 * (busy[fc] * 100 / act[fc])
			if (noise[fc] != "" && noise[fc] > -92) sc += (noise[fc] + 92) * 2
			if (ch == cur) sc -= 8   # hysteresis: prefer to stay
			if (sc < bestscore) { bestscore=sc; best=ch }
		}
		print best
	}'
}

for radio in $(uci -q show wireless | sed -n "s/^wireless\.\(radio[0-9]*\)=wifi-device/\1/p"); do
	band="$(uci -q get wireless.$radio.band)"
	[ -n "$band" ] || continue
	case "$band" in 2g|5g) ;; *) continue ;; esac
	ifn="$(iface_of_radio $radio)"
	[ -n "$ifn" ] || continue
	cur="$(uci -q get wireless.$radio.channel)"
	htmode="$(uci -q get wireless.$radio.htmode)"
	width="$(echo "$htmode" | tr -dc '0-9')"; [ -n "$width" ] || width=20
	best="$(score "$ifn" "$band" "$width" "$cur")"
	case "$best" in ''|*[!0-9]*) continue ;; esac
	if [ "$best" != "$cur" ]; then
		logger -t wrtmax-scan "$radio ($band): channel $cur -> $best"
		uci set wireless.$radio.channel="$best"
		changed=1
	else
		logger -t wrtmax-scan "$radio ($band): channel $cur already cleanest"
	fi
done

if [ "$changed" = 1 ]; then
	uci commit wireless
	wifi reload
fi
exit 0
