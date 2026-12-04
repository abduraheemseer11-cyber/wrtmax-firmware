# WrtMax Padavan — Phicomm K2 v22.4 (PSG1218)

مشروع بناء مخصص لراوتر **Phicomm K2 v22.4 / PSG1218** باستخدام Padavan **3.4.3.9-099** (Linux 3.4.x، منصة Ralink MT7620).

> هذا مستودع بناء Firmware، وليس ملف TRX جاهزًا. ينتج GitHub Actions ملف `.trx` بعد تشغيل البناء على خوادم GitHub.

## إعدادات WrtMax الافتراضية

- الجهاز: Phicomm K2 v22.4 / PSG1218، MT7620، إصدار 64 MB RAM.
- LAN IP: `192.168.1.20/24`.
- DHCP server: معطّل افتراضيًا (يظل DHCP من MikroTik هو المسؤول).
- وضع التشغيل: Access Point (`sw_mode=3`).
- اسم الجهاز: `WrtMax-K2`.
- 2.4 GHz: `AbduRaheem_2G`، قناة 6، شبكة مفتوحة.
- 5 GHz: `AbduRaheem_5G`، قناة 36، شبكة مفتوحة.
- بلد/منطقة الراديو: `PA` (Panama) في إعدادات Padavan الافتراضية.
- إصدار البرنامج: `3.4.3.9-099`.

**مهم للطاقة اللاسلكية:** Padavan يستخدم قيمة `TxPower` الخاصة بتعريف MediaTek (نسبة/قيمة خاصة بالدرايفر)، وليست وحدة dBm مباشرة. لذلك يضبط المشروع القيمة على `100` كحد إعداد الدرايفر، ولا يدّعي أنها 35 dBm أو 23 dBm. قدرة الإرسال الفعلية يحددها الدرايفر والعتاد والقيود التنظيمية.

## البناء عبر GitHub Actions

1. أنشئ مستودع GitHub جديدًا وارفع محتويات هذا المجلد.
2. افتح **Actions → Build WrtMax Padavan (PSG1218)**.
3. اضغط **Run workflow**.
4. نزّل Artifact باسم `WrtMax-Padavan-PSG1218`، ويحتوي صورة `.trx` وملف SHA256 وسجل البناء.

يمكن تشغيل البناء محليًا على Ubuntu 22.04 x86_64:

```bash
sudo apt update
sudo apt install -y git fakeroot build-essential bc bison flex gawk gettext \
  libncurses5-dev libssl-dev zlib1g-dev python3 python3-docutils unzip xz-utils \
  libtool-bin cmake pkg-config rsync
./scripts/build.sh
```

الناتج يوضع في `output/`.

## بنية المشروع

```text
.github/workflows/build-padavan.yml   GitHub Actions
assets/wrtmax-logo.png                شعار WrtMax الأصلي
config/wrtmax.env                     الإعدادات المراد تطبيقها
scripts/build.sh                      جلب Padavan وبناء PSG1218
scripts/apply_wrtmax.py               تكييف إعدادات Padavan الافتراضية
scripts/validate.sh                   فحوصات قبل البناء
```

## تنبيه توافق مهم

مشروع OpenWrt السابق يحتوي LuCI وucode وnftables وواجهات/حزم مكتوبة خصيصًا لـ OpenWrt. هذه المكونات **لا تعمل على Padavan** ولا يمكن نقلها بمجرد نسخها؛ لذلك لم أضعها داخل صورة Padavan على أنها تعمل. هذه النسخة تنقل إعدادات الجهاز والشبكة واللاسلكي الأساسية وتستخدم واجهة Padavan الأصلية. إعادة بناء لوحة WrtMax المتقدمة (Quick Setup/VLAN/Spectrum/Guard/Loop Protection) كصفحات Padavan مستقلة هي مرحلة تطوير منفصلة، ويجب تنفيذها واختبارها على مصدر Padavan قبل وصفها بأنها مكتملة.

## التحذير قبل التفليش

- تحقق من أن اللوحة هي **PSG1218 K2** وأن الذاكرة 64 MB، وليس K2P أو K2P/PSG1218 بنسخة عتاد مختلفة.
- احتفظ بنسخة احتياطية من EEPROM/ART/NVRAM وبيانات Breed قبل أي تفليش.
- صورة Padavan الناتجة `.trx` مخصصة لهدف PSG1218؛ لا تستخدمها على جهاز آخر.
- الانتقال من OpenWrt إلى Padavan ليس تحديثًا عاديًا عبر `sysupgrade`. استخدم مسار الاستعادة/التحميل المناسب للوحة (غالبًا Breed) وتأكد من سلامة الصورة قبل الكتابة.
- لا يتضمن هذا المشروع bootloader أو أوامر كتابة partitions.

## المصدر

يعتمد البناء على مصدر Padavan `hanwckf/rt-n56u`، قالب `trunk/configs/templates/PSG1218.config` وأمر البناء الرسمي `fakeroot ./build_firmware_modify PSG1218`. يضبط `versions.inc` إلى `FIRMWARE_ROOTFS_VER=3.9` و`FIRMWARE_BUILDS_VER=099`.
