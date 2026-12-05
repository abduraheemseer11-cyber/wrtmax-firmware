# Ship WrtMax scripts into the firmware image: copies them to user/rc/wrtmax/ and
# patches the stock romfs step so they are installed to /etc/storage defaults.
import sys,os,shutil,re
tr,sd=sys.argv[1],sys.argv[2]
dst=os.path.join(tr,"romfs-wrtmax"); os.makedirs(dst,exist_ok=True)
for f in os.listdir(sd): shutil.copy(os.path.join(sd,f),dst)
mk=os.path.join(tr,"user/rc/Makefile")
if os.path.exists(mk):
    s=open(mk).read()
    if "romfs-wrtmax" not in s:
        cmds="\tmkdir -p $(ROMFSDIR)/etc_ro/wrtmax\n\tcp -f $(ROOTDIR)/romfs-wrtmax/*.sh $(ROMFSDIR)/etc_ro/wrtmax/\n\tchmod 755 $(ROMFSDIR)/etc_ro/wrtmax/*.sh\n"
        s2=re.sub(r'^(romfs:[^\n]*\n)',lambda m:m.group(1)+cmds,s,count=1,flags=re.M)
        if s2==s: print("WARN: no 'romfs:' target in user/rc/Makefile; add install of romfs-wrtmax manually")
        else: open(mk,"w").write(s2); print("rc Makefile: scripts -> /etc_ro/wrtmax/")
print("Scripts are in /etc_ro/wrtmax/ (read-only); first-boot copy to /etc/storage is done by wrtmax-firstboot (see started_script.sh)")
