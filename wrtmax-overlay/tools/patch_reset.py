# Best-effort: make the stock watchdog ignore the reset button when wrtmax_reset_lock=1
import sys,re,os,glob
tr=sys.argv[1]; done=False
for p in glob.glob(os.path.join(tr,"user/rc/**/*.c"),recursive=True):
    s=open(p,errors="ignore").read()
    if "BTN_RESET" not in s and "reset_button" not in s.lower(): continue
    m=re.search(r'(static\s+(?:void|int)\s+\w*reset\w*\s*\([^)]*\)\s*\{)',s,re.I)
    if m and "wrtmax_reset_lock" not in s:
        ret="return;" if re.match(r'static\s+void',m.group(1)) else "return 0;"
        s=s.replace(m.group(1),m.group(1)+'\n\tif (nvram_get_int("wrtmax_reset_lock") == 1) '+ret+'\n',1)
        open(p,"w").write(s); print("reset lock hooked in",p); done=True; break
if not done: print("WARN: reset handler not auto-patched; reset-handler.sh enforces lock in userspace only")
