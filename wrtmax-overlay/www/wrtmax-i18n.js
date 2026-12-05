/* WrtMax client-side Arabic layer.  Padavan itself is set to English (preferred_lang=EN);
   this file translates known English UI strings to Arabic in the browser (EN | AR switch in the top bar).
   Unknown strings simply stay in English. Add entries to AR below to extend coverage. */
(function(){
  var AR={
  "Quick Setup":"الإعداد السريع","Dashboard":"لوحة التحكم","Status":"الحالة","System":"النظام","Services":"الخدمات","Network":"الشبكة","Logout":"تسجيل الخروج",
  "Network Map":"خريطة الشبكة","Wireless":"اللاسلكي","Wireless Network":"الشبكة اللاسلكية","LAN":"الشبكة المحلية LAN","WAN":"الإنترنت WAN","Internet":"الإنترنت",
  "Firewall":"جدار الحماية","Administration":"الإدارة","System Log":"سجل النظام","USB Application":"تطبيقات USB","Customization":"التخصيص","Advanced Settings":"الإعدادات المتقدمة",
  "Basic":"الأساسي","Advanced":"متقدم","General":"عام","Professional":"احترافي","Access Point":"نقطة وصول","Router":"راوتر","Gateway":"البوابة",
  "Save":"حفظ","Apply":"تطبيق","Cancel":"إلغاء","Reboot":"إعادة تشغيل","Restart":"إعادة التشغيل","Reset":"إعادة ضبط","Restore":"استعادة","Backup":"نسخ احتياطي",
  "Upload":"رفع","Download":"تنزيل","Refresh":"تحديث","Add":"إضافة","Delete":"حذف","Edit":"تعديل","Enable":"تمكين","Disable":"تعطيل","Enabled":"مفعّل","Disabled":"معطّل",
  "Yes":"نعم","No":"لا","OK":"موافق","Close":"إغلاق","Next":"التالي","Back":"رجوع","Finish":"إنهاء","Clear":"مسح","Search":"بحث","Scan":"فحص","Connect":"اتصال",
  "Disconnect":"قطع الاتصال","Connected":"متصل","Disconnected":"غير متصل","Online":"متصل","Offline":"غير متصل","Name":"الاسم","Description":"الوصف",
  "Password":"كلمة المرور","User Name":"اسم المستخدم","Username":"اسم المستخدم","Login":"تسجيل الدخول","Language":"اللغة","Time Zone":"المنطقة الزمنية","Date":"التاريخ","Time":"الوقت",
  "Uptime":"مدة التشغيل","Firmware Version":"إصدار الفيرموير","Firmware Upgrade":"تحديث الفيرموير","Firmware":"الفيرموير","Backup / Restore":"النسخ الاحتياطي / الاستعادة",
  "Admin Password":"كلمة مرور المدير","Factory Defaults":"إعدادات المصنع","Restore Default":"استعادة الافتراضي","Settings":"الإعدادات","Setting":"الإعداد","Mode":"الوضع",
  "Operation Mode":"وضع التشغيل","Select Operation Mode":"اختر وضع التشغيل","Current Mode":"الوضع الحالي","Current mode:":"الوضع الحالي:","WAN Settings":"إعدادات WAN",
  "Wireless Settings":"إعدادات اللاسلكي","More Settings":"المزيد من الإعدادات","Save & Apply":"حفظ وتطبيق","PPPoE Dial-up":"اتصال PPPoE","WDS Bridge":"جسر WDS","MESH System":"نظام MESH",
  "Router + WAN login":"راوتر + دخول WAN","Default - MikroTik Hotspot":"الافتراضي - هوتسبوت ميكروتيك","Wireless bridge":"جسر لاسلكي","AP-Client / Repeater":"عميل AP / مكرر",
  "IPv4 Address":"عنوان IPv4","Netmask":"قناع الشبكة","Add VLAN (ID, optional)":"إضافة VLAN (المعرّف، اختياري)","WDS Mode":"وضع WDS","Mesh Type":"نوع Mesh","WAN Interface":"واجهة WAN",
  "PPPoE Username":"اسم مستخدم PPPoE","PPPoE Password":"كلمة مرور PPPoE","Custom DNS":"DNS مخصص","Disable DHCP Server":"تعطيل خادم DHCP","Remote MAC":"MAC البعيد","Remote SSID":"SSID البعيد",
  "Encryption":"التشفير","Link Key":"مفتاح الربط","SSID 2.4 GHz":"اسم الشبكة 2.4 جيجاهرتز","SSID 5 GHz":"اسم الشبكة 5 جيجاهرتز","Channel 2.4 GHz":"قناة 2.4 جيجاهرتز","Channel 5 GHz":"قناة 5 جيجاهرتز",
  "MORE GUEST.SSID":"شبكات ضيوف إضافية","Wi-Fi Password Protection":"حماية الواي فاي بكلمة مرور","Wi-Fi Password":"كلمة مرور الواي فاي","Lock physical Reset button":"قفل زر الريسيت الفعلي",
  "Smart idle RF optimizer":"محسّن الترددات الذكي عند الخمول","MikroTik DHCP server MAC":"MAC لخادم DHCP ميكروتيك","AP Only":"AP فقط","Bridge":"جسر","Repeater":"مكرر","AP-Client":"عميل AP",
  "Universal Repeater":"مكرر شامل","WDS Mesh link":"رابط WDS Mesh","None":"بدون","Open":"مفتوح","Unchecked = Open Wi-Fi (MikroTik Hotspot)":"بدون تفعيل = واي فاي مفتوح (هوتسبوت ميكروتيك)",
  "Wireless Name (SSID)":"اسم الشبكة (SSID)","SSID":"اسم الشبكة (SSID)","Channel":"القناة","Channel Bandwidth":"عرض نطاق القناة","Authentication Method":"طريقة المصادقة","WPA Encryption":"تشفير WPA",
  "WPA Pre-Shared Key":"المفتاح المشترك WPA","Hide SSID":"إخفاء SSID","Transmit Power":"قوة الإرسال","Country Code":"رمز الدولة","Site Survey":"مسح الشبكات المجاورة",
  "Station List":"قائمة الأجهزة المتصلة","Connected Clients":"الأجهزة المتصلة","Client List":"قائمة العملاء","IP Address":"عنوان IP","MAC Address":"عنوان MAC","Subnet Mask":"قناع الشبكة الفرعية",
  "DNS Server":"خادم DNS","DHCP Server":"خادم DHCP","Static IP":"IP ثابت","Automatic IP":"IP تلقائي","Router IP":"عنوان IP للراوتر","Host Name":"اسم الجهاز","Lease Time":"مدة التأجير",
  "Port Forwarding":"تحويل المنافذ","Virtual Server":"الخادم الافتراضي","Static Routes":"المسارات الثابتة","Routing":"التوجيه","Filter":"تصفية","MAC Filter":"تصفية MAC","URL Filter":"تصفية الروابط",
  "Access Control":"التحكم بالوصول","Connections":"الاتصالات","General Log":"السجل العام","Wireless Log":"سجل اللاسلكي","Performance":"الأداء","Tweaks":"التحسينات","Miscellaneous":"متفرقات",
  "Scheduler":"المجدول","Scripts":"السكربتات","Run Command":"تنفيذ أمر","Console":"وحدة التحكم","Wake on LAN":"التشغيل عبر الشبكة","Watchdog":"المراقب Watchdog","Switch":"السويتش",
  "Multicast":"البث المتعدد","Ethernet":"إيثرنت","Port":"المنفذ","Speed":"السرعة","Link":"الرابط","Traffic":"حركة البيانات","Bandwidth":"عرض النطاق","Upload Speed":"سرعة الرفع",
  "Download Speed":"سرعة التنزيل","CPU":"المعالج","Memory":"الذاكرة","Load Average":"متوسط الحمل","Total":"الإجمالي","Free":"الفارغ","Used":"المستخدم","Help":"مساعدة","About":"حول",
  "Please wait...":"الرجاء الانتظار...","Wireless Mode":"وضع اللاسلكي","2.4GHz":"2.4 جيجاهرتز","5GHz":"5 جيجاهرتز","Wireless Bridge":"الجسر اللاسلكي","Roaming":"التجوال","Guest Network":"شبكة الضيوف",
  "Hostname":"اسم المضيف","Domain":"النطاق","Manual":"يدوي","Auto":"تلقائي","Default":"الافتراضي","Current":"الحالي","Version":"الإصدار","Model":"الطراز","Information":"معلومات","Warning":"تحذير","Error":"خطأ"
  };
  var keys=Object.keys(AR).sort(function(a,b){return b.length-a.length});
  var lang='en'; try{lang=localStorage.getItem('wm_lang')||'en'}catch(e){}
  function norm(s){return s.replace(/\s+/g,' ').trim()}
  function tr(s){
    var n=norm(s); if(!n) return s;
    if(AR[n]) return s.replace(n,AR[n]);
    if(n.length>60||!/[A-Za-z]/.test(n)) return s;
    var out=s,hit=false;
    for(var i=0;i<keys.length;i++){
      var k=keys[i]; if(k.length<4) continue;
      var re=new RegExp('(^|[^A-Za-z])'+k.replace(/[.*+?^${}()|[\]\\]/g,'\\$&')+'(?![A-Za-z])','g');
      if(re.test(out)){ out=out.replace(re,function(m,p){return p+AR[k]}); hit=true; }
    }
    return hit?out:s;
  }
  var SKIP={SCRIPT:1,STYLE:1,TEXTAREA:1,CODE:1,PRE:1};
  function walk(root){
    var w=document.createTreeWalker(root,NodeFilter.SHOW_TEXT,null,false),n,list=[];
    while((n=w.nextNode())){var p=n.parentNode; if(!p||SKIP[p.nodeName]||(p.closest&&p.closest('.wm-lang,[data-wm-skip]')))continue; list.push(n)}
    list.forEach(function(t){var v=t.nodeValue,r=tr(v); if(r!==v)t.nodeValue=r});
    (root.querySelectorAll?root.querySelectorAll('[placeholder],[title],input[type=button],input[type=submit],input[type=reset]'):[]).forEach(function(e){
      ['placeholder','title'].forEach(function(a){var v=e.getAttribute(a); if(v){var r=tr(v); if(r!==v)e.setAttribute(a,r)}});
      if(/^(button|submit|reset)$/i.test(e.type||'')&&e.value){var r=tr(e.value); if(r!==e.value)e.value=r}
    });
  }
  var busy=false,tm=null;
  function run(){ if(lang!=='ar')return; if(busy)return; busy=true; try{walk(document.body)}catch(e){} busy=false }
  window.WM_I18N={
    lang:function(){return lang},
    set:function(l){try{localStorage.setItem('wm_lang',l)}catch(e){} location.reload()},
    init:function(){
      if(lang!=='ar'){document.documentElement.setAttribute('lang','en');document.documentElement.setAttribute('dir','ltr');return;}
      document.documentElement.setAttribute('lang','ar'); document.documentElement.setAttribute('dir','rtl'); document.body.setAttribute('dir','rtl');
      var q=document.getElementById('qs'); if(q){q.setAttribute('dir','rtl')}
      var dr=document.getElementById('wm-drawer'); if(dr){dr.style.direction='rtl';dr.style.textAlign='right'}
      run();
      new MutationObserver(function(){clearTimeout(tm);tm=setTimeout(run,150)}).observe(document.body,{childList:true,subtree:true,characterData:true});
    }
  };
})();
