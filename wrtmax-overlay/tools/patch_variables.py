# Registers wrtmax_* nvram vars so the web UI (start_apply.htm) may save them.
import sys,re,os
tr=sys.argv[1]; p=os.path.join(tr,"user/httpd/variables.c")
s=open(p).read()
names="mode lan_ip lan_mask ssid2 ssid5 ch2 ch5 guests wifi_pw_enable wifi_pw pppoe_user pppoe_pass pppoe_dns pppoe_nodhcp vlan_id wds_mode wds_mac wds_ssid wds_enc wds_key mesh_type reset_lock smart_rf dhcp_server_mac bwlimit".split()
arr="struct variable variables_WrtMax[] = {\n"+"".join('\t{"wrtmax_%s", "", NULL, EVM_RESTART_NONE, EVF_MUST_WR},\n'%n for n in names)+"\t{0,0,0,0}\n};\n\n"
m=re.search(r'struct svcLink svcLinks\s*\[\s*\]',s)
if not m: print("WARN: svcLinks not found -> add variables_WrtMax manually"); sys.exit(0)
s=s[:m.start()]+arr+s[m.start():]
m=re.search(r'struct svcLink svcLinks\s*\[\s*\]\s*=\s*\{',s)
s=s[:m.end()]+'\n\t{"WrtMax", variables_WrtMax},'+s[m.end():]
open(p,'w').write(s); print("variables.c patched")
