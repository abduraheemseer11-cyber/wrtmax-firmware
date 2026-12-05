# Makes the firmware itself run /etc_ro/wrtmax/* at boot, independent of /etc/storage user scripts
# (those persist in flash and are never overwritten by a re-flash).
import sys,os,re,glob
tr=sys.argv[1]
hooks=[("started_script","/etc_ro/wrtmax/wrtmax-boot.sh"),("post_wan_script","/etc_ro/wrtmax/post_wan_script.sh")]
cfiles=sorted(set(glob.glob(tr+"/user/rc/**/*.c",recursive=True)+glob.glob(tr+"/user/shared/**/*.c",recursive=True)))
done=set()
for p in cfiles:
    L=open(p,errors="ignore").read().split("\n"); out=[]; ch=False
    for i,l in enumerate(L):
        for base,cmd in hooks:
            if base in done or base not in l: continue
            if not re.match(r'^\s+[A-Za-z_][\w]*\s*\(.*\)\s*;\s*$',l): continue
            if re.match(r'^\s*(return|if|else|for|while|case|#)',l): continue
            prev=next((x for x in reversed(L[:i]) if x.strip()),"")
            if re.match(r'^\s*(if|else|for|while)\b',prev) and not prev.rstrip().endswith("{"): continue
            ind=re.match(r'^\s*',l).group(0)
            out.append('%ssystem("%s >/dev/null 2>&1 &"); /* WrtMax boot hook */'%(ind,cmd)); done.add(base); ch=True
            print("boot hook (%s) inserted before %s:%d -> %s"%(base,os.path.relpath(p,tr),i+1,l.strip()[:100]))
        out.append(l)
    if ch:
        t="\n".join(out)
        if "stdlib.h" not in t: t="#include <stdlib.h>\n"+t
        open(p,"w").write(t)
for base,_ in hooks:
    if base not in done:
        print("WARN: no C hook point for %s; lines mentioning it:"%base)
        for p in cfiles:
            for i,l in enumerate(open(p,errors="ignore").read().split("\n")):
                if base in l: print("   %s:%d: %s"%(os.path.relpath(p,tr),i+1,l.strip()[:140]))
# fallback: ship default script files that call our hook (only if the tree has such files)
for base,cmd in hooks:
    for f in glob.glob(tr+"/**/%s.sh"%base,recursive=True):
        if "/stage/" in f or "/images/" in f: continue
        t=open(f,errors="ignore").read()
        if "wrtmax" not in t and t.startswith("#!"):
            open(f,"w").write(t.rstrip("\n")+"\n\n# WrtMax\n[ -x %s ] && %s &\n"%(cmd,cmd)); print("default script patched:",os.path.relpath(f,tr))
