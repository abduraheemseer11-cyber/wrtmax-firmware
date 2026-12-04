# WrtMax Padavan — Phicomm K2 v22.4 (PSG1218)

مشروع بناء مخصص لراوتر **Phicomm K2 v22.4 / PSG1218** (فلاش 8MB) باستخدام Padavan **3.4.3.9-099** (Linux 3.4.x، منصة Ralink MT7620).

> هذا مستودع بناء Firmware، وليس ملف TRX جاهزًا. ينتج GitHub Actions ملف `.trx` بعد تشغيل البناء على خوادم GitHub.

## إعدادات WrtMax الافتراضية

- الجهاز: Phicomm K2 v22.4 / PSG1218، MT7620، ذاكرة فلاش 8MB، إصدار 64 MB RAM.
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
  libtool-bin cmake pkg-config rsync lib32z1
./scripts/build.sh
