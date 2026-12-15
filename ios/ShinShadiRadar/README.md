# ShinShadi Radar — تطبيق iOS + ويدجت + مركز التحكم (Control Center)

تطبيق iOS أصلي بالكامل (SwiftUI + WidgetKit + iOS 18 ControlWidget + AppIntents) مرتبط مباشرة بموقع وواجهة برمجة **[ShinShadi Radar](https://shinshadi-radar.vercel.app/)**.

---

## المميزات المدمجة

### 1. تطبيق آيفون أصلي (Native SwiftUI)
- **تصميم Bungie Marathon التكتيكي** بنفس الهوية البصرية للموقع (`#CCFF00` Volt، `#060709` Obsidian، `#FF2A4B` Crimson، `#00E5FF` Signal) مع دعم كامل للغة العربية (RTL) والوضع الليلي والنهاري.
- **مزامنة حية كل 5 دقائق** مع `https://shinshadi-radar.vercel.app/api/news` + عداد تنازلي وسحب للتحديث (Pull-to-Refresh).
- **جميع الأقسام والفلاتر الفرعية**: ألعاب فيديو، تقييم ألعاب (Metacritic / OpenCritic / Rotten Tomatoes / IMDb)، ترفيه (سينما / أنمي / مانجا / مانهوا)، PC، وسيارات.
- **استوديو المشاركة الذكي** لـ X وواتساب + المحفوظات + نشر خبر محلي + **وضع الموقع المباشر (WebView)** للتبديل بضغطة زر.

### 2. الويدجت (Home Screen & Lock Screen — WidgetKit)
- **ويدجت رادار الأخبار (`ShinShadi Radar`)**:
  - مقاسات الشاشة الرئيسية: **صغير (`Small`)، متوسط (`Medium`)، وكبير (`Large`)**.
  - ويدجت شاشة القفل: **مستطيل (`Rectangular`)، سطري (`Inline`)، ودائري (`Circular`)**.
  - **قابل للتخصيص**: اضغط مطولاً على الويدجت ← **تحرير الأداة (Edit Widget)** لاختيار أي قسم (`الكل`، `ألعاب فيديو`، `تقييم ألعاب`، `ترفيه`، `PC`، `سيارات`).
  - **زر تحديث تفاعلي** مباشر داخل الويدجت بدون فتح التطبيق!
- **ويدجت التقييمات الحية (`تقييمات ShinShadi Radar`)**:
  - يعرض درجات النقاد من **Metacritic و OpenCritic و Rotten Tomatoes و IMDb** مباشرة على الشاشة الرئيسية وشاشة القفل.

### 3. إضافات مركز التحكم (iOS 18+ Control Center)
1. **فتح ShinShadi Radar (`OpenRadarControl`)**: زر سريع يفتح التطبيق مباشرة على القسم الذي تختاره (يمكنك إضافة أكثر من زر، مثلاً زر للألعاب وزر للتقييمات وزر للسيارات!).
2. **تحديث الرادار (`RefreshRadarControl`)**: زر تحديث صامت بضغطة واحدة من مركز التحكم يجلب أحدث الأخبار ويحدّث جميع الويدجت فوراً.
3. **عاجل الرادار (`BreakingRadarControl`)**: يعرض عدد الأخبار العاجلة الحية ويفتح آخر خبر عاجل مباشرة (يعمل أيضاً كزر في شاشة القفل وزر الأكشن Action Button).

---

## طريقة التشغيل على الآيفون

### الطريقة الأولى: عبر Xcode على Mac (موصى بها)
1. افتح المشروع:
   ```bash
   open ios/ShinShadiRadar/ShinShadiRadar.xcodeproj
   ```
   *(أو أعد توليده باستخدام `xcodegen generate` من داخل `ios/ShinShadiRadar`)*
2. في إعدادات المشروع داخل Xcode، اختر كل من التارجت `ShinShadiRadar` و `ShinShadiRadarWidgets`:
   - من تبويب **Signing & Capabilities** اختر **Team** (حساب Apple ID الخاص بك).
   - عدّل **Bundle Identifier** إذا لزم الأمر (مثلاً `com.yourname.shinshadi.radar` و `com.yourname.shinshadi.radar.widgets`).
   - تأكد من تطابق **App Group** في كلا التارجتين (`group.com.shinshadi.radar` أو عدّلها في `Shared/RadarConfig.swift` والـ entitlements لتطابق مجموعتك).
3. وصّل الآيفون واختره من أعلى Xcode ثم اضغط **Run (⌘R)**.

### الطريقة الثانية: البناء السحابي عبر GitHub Actions (لمستخدمي Windows)
- تم تضمين ملف `.github/workflows/ios-build.yml` يبني التطبيق والويدجت ومركز التحكم تلقائياً على خادم `macos-15` (Xcode 16) ويصدر ملف `ShinShadiRadar-unsigned.ipa` في **Artifacts** لتثبيته عبر **AltStore / SideStore / Sideloadly**.

---

## طريقة إضافة الويدجت ومركز التحكم على الآيفون
- **الشاشة الرئيسية**: اضغط مطولاً على مكان فارغ ← **تحرير (Edit)** ← **إضافة أداة (Add Widget)** ← ابحث عن **ShinShadi Radar**.
- **مركز التحكم (iOS 18+)**: اسحب من أعلى اليمين لفتح مركز التحكم ← اضغط **`+`** في الأعلى ← **إضافة عنصر تحكم (Add a Control)** ← ابحث عن **ShinShadi Radar** واختر:
  - `فتح ShinShadi Radar` (اضغط عليه في وضع التحرير لاختيار القسم)
  - `تحديث ShinShadi Radar`
  - `عاجل ShinShadi Radar`
