#!/bin/sh
# WrtMax idle-time auto upgrade from a local update server.
# Server publishes latest.json: {"version":"x","file":"fw.bin","sha256":"..."}
# Only runs when wrtmax.update.enabled=1, there are 0 Wi-Fi clients, the image
# passes `sysupgrade -T` and its sha256 matches. Downtime = one reboot (~60 s).

[ "$(uci -q get wrtmax.update.enabled)" = "1" ] || exit 0
URL="$(uci -q get wrtmax.update.url)"
[ -n "$URL" ] || exit 0
case "$URL" in http://*|https://*) ;; *) logger -t wrtmax-upgrade "bad url"; exit 1 ;; esac

TMP=/tmp/wrtmax-upgrade; rm -rf "$TMP"; mkdir -p "$TMP"
trap 'rm -rf $TMP' EXIT

uclient-fetch -q -T 20 -O "$TMP/latest.json" "$URL" || { logger -t wrtmax-upgrade "fetch failed"; exit 1; }

json_get() { jsonfilter -i "$TMP/latest.json" -e "@.$1"; }
ver="$(json_get version)"; file="$(json_get file)"; sum="$(json_get sha256)"
case "$file" in ''|*/*|*..*) logger -t wrtmax-upgrade "bad file name"; exit 1 ;; esac
case "$sum" in *[!0-9a-fA-F]*|'') logger -t wrtmax-upgrade "bad sha256"; exit 1 ;; esac

cur="$(cat /etc/wrtmax_version 2>/dev/null)"
[ -n "$ver" ] && [ "$ver" != "$cur" ] || exit 0

BASE="${URL%/*}"
uclient-fetch -q -T 120 -O "$TMP/fw.bin" "$BASE/$file" || { logger -t wrtmax-upgrade "download failed"; exit 1; }
[ "$(sha256sum "$TMP/fw.bin" | cut -d' ' -f1)" = "$(echo "$sum" | tr A-F a-f)" ] || { logger -t wrtmax-upgrade "sha256 mismatch"; exit 1; }
sysupgrade -T "$TMP/fw.bin" || { logger -t wrtmax-upgrade "image rejected by sysupgrade -T"; exit 1; }

# last check: still nobody connected
for i in $(ls /sys/class/net); do
	[ -e /sys/class/net/$i/phy80211 ] || continue
	iwinfo "$i" assoclist 2>/dev/null | grep -q '^[0-9A-Fa-f][0-9A-Fa-f]:' && { logger -t wrtmax-upgrade "client appeared - postponed"; exit 0; }
done

logger -t wrtmax-upgrade "upgrading $cur -> $ver"
echo "$ver" > /etc/wrtmax_version
sysupgrade "$TMP/fw.bin"
