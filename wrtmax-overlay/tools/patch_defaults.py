import sys,re,os
tr=sys.argv[1]; p=os.path.join(tr,"user/shared/defaults.c")
s=open(p).read()
D={
 "sw_mode":"3","lan_ipaddr":"192.168.1.20","lan_netmask":"255.255.255.0","lan_gateway":"192.168.1.1",
 "dhcp_enable_x":"0","hw_nat_mode":"1","sshd_enable":"0","telnetd":"0","telnetd_enable":"0",
 "rt_country_code":"PA","rt_ssid":"AbduRaheem_2G","rt_channel":"6","rt_HT_BW":"0","rt_ap_isolate":"1","rt_auth_mode":"open",
 "wl_country_code":"PA","wl_ssid":"AbduRaheem_5G","wl_channel":"36","wl_HT_BW":"1","wl_ap_isolate":"1","wl_auth_mode":"open",
 "snmpd_enable":"1","snmpd_ro":"wrtmax-ro","snmpd_community":"wrtmax-ro","http_proto":"2",
}
W={
 "wrtmax_mode":"ap","wrtmax_lan_ip":"192.168.1.20","wrtmax_lan_mask":"255.255.255.0","wrtmax_ssid2":"AbduRaheem_2G",
 "wrtmax_ssid5":"AbduRaheem_5G","wrtmax_ch2":"6","wrtmax_ch5":"36","wrtmax_guests":"0","wrtmax_wifi_pw_enable":"0",
 "wrtmax_wifi_pw":"","wrtmax_pppoe_user":"","wrtmax_pppoe_pass":"","wrtmax_pppoe_dns":"","wrtmax_pppoe_nodhcp":"0",
 "wrtmax_vlan_id":"","wrtmax_wds_mode":"bridge","wrtmax_wds_mac":"","wrtmax_wds_ssid":"","wrtmax_wds_enc":"none","wrtmax_wds_key":"",
 "wrtmax_mesh_type":"apcli","wrtmax_reset_lock":"0","wrtmax_smart_rf":"0","wrtmax_dhcp_server_mac":"","wrtmax_bwlimit":"0",
}
miss=[]
for k,v in D.items():
    pat=re.compile(r'(\{\s*"%s"\s*,\s*)"[^"]*"'%re.escape(k))
    if pat.search(s): s=pat.sub(lambda m:m.group(1)+'"%s"'%v,s,1)
    else: miss.append(k)
ins="".join('\t{ "%s", "%s" },\n'%(k,v) for k,v in W.items())
m=re.search(r'router_defaults\s*\[\s*\]\s*=\s*\{',s)
if m: s=s[:m.end()]+"\n"+ins+s[m.end():]
else: print("WARN: router_defaults[] not found; WrtMax vars not injected")
open(p,'w').write(s)
print("defaults patched; keys absent in this fork (wrtmax-apply.sh sets them at boot):",miss)
