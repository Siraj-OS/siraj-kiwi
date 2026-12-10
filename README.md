> [Read in English](README.en.md)

# ملفات بناء توزيعة سراج بـ KIWI-NG (`siraj-kiwi`)

هنا موجود توصيف وبناء صورة الـ Live ISO وأقراص التشغيل لتوزيعة **سراج (Siraj OS 1.0 - نور)** المبنية على فيدورا 45 مع واجهة KDE Plasma.

## إيه اللي جوه الصورة؟

- **النواة والأداء:** نواة **CachyOS** مع إعدادات `cachyos-settings` لاستجابة أسرع على الديسكتوب.
- **المظهر والثيم الافتراضي:** ثيم **زمرد (Zumurrud)** مع نمط **Darkly** (شريط عنوان عائم، أزرار Traffic Lights، وتبويبات في المنتصف)، ألوان التحديد الخضراء `#59CD90`، وأيقونات **Papirus** بكل ألوانها مع مجلدات خضراء افتراضياً وأيقونة سراج في قائمة ابدأ.
- **الخطوط العربية والإنجليزية:** خط **IBM Plex Sans Arabic** كخط عربي افتراضي على مستوى النظام كله، مع **IBM Plex Sans** للإنجليزي، و**JetBrainsMono Nerd Font** للطرفية والبرمجة، بالإضافة لأشهر الخطوط العربية الأساسية (مثل `Amiri` و`Noto Arabic` و`Vazirmatn` و`KACST`).
- **البرامج الافتراضية:**
  - **Waterfox** كمتصفح افتراضي ومزود مسبقاً بـ: uBlock Origin، SponsorBlock، Enhancer for YouTube، HaramBlur، HaramMute، وQuran Tab.
  - **Kwi** (`org.kde.kwi` عبر Flathub) كطرفية افتراضية للنظام بدل Konsole.
  - **VSCodium** (من إصدارات GitHub الرسمية) مع ثيم `Green Night Theme` وأيقونات `Flow Icons` و`Fluent Icons`.
  - **LibreOffice** كامل مع حزمة اللغة العربية وتكامل KDE (`libreoffice-kf6`).
  - **Wine وأدواته + Bottles** (`wine`, `winetricks`, `wine-mono`, `wine-dxvk`, `com.usebottles.bottles`) لتشغيل برامج ويندوز بسهولة.
  - **التواصل والوسائط:** **Telegram** (`org.telegram.desktop`)، و**ZapZap** للواتساب، و**ArtCraft Launcher** (`ai.storyteller.artcraft-launcher`).
- **المُثبّت:** **Calamares** مع إعدادات سراج وBtrfs وتكامل بوت فيدورا.

## البروفايلات المتاحة

- `KDE-Desktop-Live`: نسخة Live ISO للتجربة والتثبيت.
- `KDE-Desktop-Disk`: نسخة قرص جاهزة للتشغيل المباشر.

## طريقة البناء

ثبّت أدوات `kiwi` على فيدورا وشغّل أمر البناء:

```bash
sudo dnf install -y kiwi kiwi-systemdeps distribution-gpg-keys
sudo ./kiwi-build --kiwi-file=Siraj.kiwi --image-type=iso --image-profile=KDE-Desktop-Live --output-dir=../Siraj-ISO-Output
```

أو تقدر تشغّل `kiwi-ng` مباشرة:

```bash
sudo kiwi-ng --type=iso --profile=KDE-Desktop-Live --kiwi-file=Siraj.kiwi system build --description ./ --target-dir ../Siraj-ISO-Output-build
```

## الرخصة

مرخّص تحت رخصة [GPL-3.0-or-later](COPYING).
