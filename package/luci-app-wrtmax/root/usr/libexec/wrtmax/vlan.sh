#!/bin/sh
# usage: vlan.sh add <id>
# Executes the WrtMax "Add VLAN" automation (UCI only; caller commits/reloads):
#  1. 802.1q device  br-lan.<ID>
#  2. bridge device  Pro<ID> (port br-lan.<ID>, IPv6 off)
#  3. interface      VLAN<ID> proto none, device Pro<ID>
#  4. every 2.4G/5G AP wifi-iface -> network VLAN<ID>
# Extra (hardware pass-through): switch VLAN <ID> tagged on uplink+CPU and the
# resulting <cpu>.<ID> netdev is also placed in Pro<ID>, so tagged frames from
# the MikroTik reach the VLAN's SSIDs.
. /usr/libexec/wrtmax/lib.sh

[ "$1" = add ] || { echo "usage: $0 add <id>" >&2; exit 1; }
ID="$2"
case "$ID" in ''|*[!0-9]*) echo "VLAN id must be numeric" >&2; exit 1 ;; esac
[ "$ID" -ge 2 ] && [ "$ID" -le 4094 ] || { echo "VLAN id must be 2-4094" >&2; exit 1; }

NET="VLAN$ID"; BR="Pro$ID"; CPU="$(wm_cpu_if)"

uci set network.dev_brlan_$ID=device
uci set network.dev_brlan_$ID.type='8021q'
uci set network.dev_brlan_$ID.ifname='br-lan'
uci set network.dev_brlan_$ID.vid="$ID"
uci set network.dev_brlan_$ID.name="br-lan.$ID"

uci set network.$BR=device
uci set network.$BR.type='bridge'
uci set network.$BR.name="$BR"
uci set network.$BR.ipv6='0'
uci -q delete network.$BR.ports
uci add_list network.$BR.ports="br-lan.$ID"

uci set network.$NET=interface
uci set network.$NET.proto='none'
uci set network.$NET.device="$BR"

# physical VLAN pass-through on the switch
UP="$(uci -q get wrtmax.main.uplink_port)"; CP="$(uci -q get wrtmax.main.cpu_port)"
if uci -q show network | grep -q "=switch_vlan" && [ -n "$UP" ] && [ -n "$CP" ]; then
	S="swvlan_$ID"
	uci set network.$S=switch_vlan
	uci set network.$S.device="$(uci -q get network.@switch[0].name || echo switch0)"
	uci set network.$S.vlan="$ID"
	uci set network.$S.vid="$ID"
	uci set network.$S.ports="${UP}t ${CP}t"
	uci add_list network.$BR.ports="$CPU.$ID"
fi

for s in $(wm_ifaces); do
	case "$(uci -q get wireless.$s.wrtmax_role)" in mesh|wds) continue ;; esac
	[ "$(uci -q get wireless.$s.mode)" = ap ] || continue
	uci set wireless.$s.network="$NET"
done

uci -q get wrtmax.main.vlans | grep -qw "$ID" || uci add_list wrtmax.main.vlans="$ID"
echo "VLAN $ID configured (br-lan.$ID -> $BR -> $NET)"
