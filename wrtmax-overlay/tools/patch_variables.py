# Registers wrtmax_* nvram vars so the web UI (start_apply.htm) may save them.
# v2: macro names differ between forks (EVM_RESTART_NONE / EVF_MUST_WR do not exist in hanwckf) -> detect, else use 0.
import sys,re,os,glob
tr=sys.argv[1]; p=os.path.join(tr,"user/httpd/variables.c")
s=open(p).read()
hdrs="".join(open(h,errors="ignore").read() for h in glob.glob(os.path.join(tr,"user/httpd/*.h"))+glob.glob(os.path.join(tr,"user/shared/*.h"))+glob.glob(os.path.join(tr,"user/shared/include/*.h")))
def macro(name): return name if re.search(r'\b%s\b'%name,hdrs+s.split("struct variable")[0]) else "0"
EV="0"                    # no service restart on save; QuickSetup uses action_script=reboot
FL=macro("EVF_MUST_WR")   # falls back to 0 when undefined
print("variables.c: event_mask=%s flags=%s"%(EV,FL))
names="mode lan_ip lan_mask ssid2 ssid5 ch2 ch5 guests wifi_pw_enable wifi_pw pppoe_user pppoe_pass pppoe_dns pppoe_nodhcp vlan_id wds_mode wds_mac wds_ssid wds_enc wds_key mesh_type reset_lock smart_rf dhcp_server_mac bwlimit".split()
arr="struct variable variables_WrtMax[] = {\n"+"".join('\t{"wrtmax_%s", "", NULL, %s, %s},\n'%(n,EV,FL) for n in names)+"\t{0,0,0,0,0}\n};\n\n"
m=re.search(r'struct svcLink svcLinks\s*\[\s*\]',s)
if not m: print("WARN: svcLinks not found -> add variables_WrtMax manually"); sys.exit(0)
s=s[:m.start()]+arr+s[m.start():]
m=re.search(r'struct svcLink svcLinks\s*\[\s*\]\s*=\s*\{',s)
s=s[:m.end()]+'\n\t{"WrtMax", variables_WrtMax},'+s[m.end():]
open(p,'w').write(s); print("variables.c patched")
