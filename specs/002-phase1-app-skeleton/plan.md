# Implementation Plan: المرحلة 1 — الهيكل الأساسي

**Branch**: `002-phase1-app-skeleton` (فرع العمل: `claude/project-thread-xu5t0p`) | **Date**: 2026-12-06 | **Spec**: [spec.md](./spec.md)

## Summary

تطبيق Flutter لأندرويد بطبقات واضحة: **ثيم** من tokens المعتمدة، **محتوى** يُقرأ من JSON كما هو إلى نماذج Dart مع تحقق، **تقدّم** محلي بـ shared_preferences، و**قواعد** القفل والفتح كدوال نقية. الشاشات (الخطوات 2–4) تبني فوق هذا بدون ما تلمس المنطق.

## Technical Context

**Language/Version**: Dart 3.14 / Flutter 3.50.2 stable (2026-12-04)
**Primary Dependencies**: `material_ui` (Material صار حزمة منفصلة من Flutter 3.47)، `flutter_riverpod` 3 (بدون توليد كود)، `shared_preferences`، `flutter_svg` (الأيقونات والشخصيات من `design/`).
**Storage**: shared_preferences: مفتاح `progress.v1` (JSON واحد للتقدّم، فيه `schema`) ومفتاح `settings.v1`.
**Testing**: `flutter test` (unit + widget). الاختبارات تقرأ المحتوى الحقيقي من الـ assets.
**Target Platform**: Android (minSdk حسب Flutter). applicationId: `com.ehsibhasah.app` — ثابت للأبد بعد النشر.
**Project Type**: mobile-app، مشروع واحد في جذر المستودع.
**Constraints**: أوفلاين كامل للدروس، الخط مضمّن، لا مفاتيح في الكود.
**Scale/Scope**: 6 وحدات، 50 درساً (~250KB JSON) تتحمّل مرة وحدة في الذاكرة.

## Constitution Check

| المبدأ | الحالة | كيف |
|---|---|---|
| I المحتوى كما هو | ✅ | JSON ما تغيّر؛ النماذج تطابق البنية، واختبار يقارن كل حقل بالخام |
| II المراحل بالترتيب | ✅ | المرحلة 0 معتمدة؛ الخطوة 1 بس، والشاشات لاحقاً |
| III Flutter/Android/RTL | ✅ | `Locale('ar')` + `Directionality.rtl`؛ المصطلحات EN في `termEn` (LTR) |
| IV بدون سيرفر | ✅ | shared_preferences + تصدير/استيراد JSON (`BackupCodec`) |
| V أوفلاين | ✅ | المحتوى والخط في الـ assets؛ ما فيه أي طلب شبكة |
| VI مفتاح Gemini | ✅ (لا ينطبق بعد) | ما فيه مفاتيح؛ المساعد في المرحلة 3 بـ flutter_secure_storage |
| VII الشخصيتان | ✅ (لا ينطبق بعد) | تُضاف في الخطوة 2 من `design/characters/` |
| VIII تصميم هادي + إنجاز | ✅ | العنبري خارج ColorScheme عمداً (اختبار يتأكد)، ومتاح بس عبر `context.colors.achievement` |
| IX الأسلوب البسيط | ✅ | نصوص الواجهة والأخطاء بلهجة بسيطة |

## Project Structure

```text
lib/
├── main.dart                     # يفتح التخزين ويشغّل ProviderScope
├── app.dart                      # MaterialApp: عربي RTL، فاتح/داكن، themeMode من الإعدادات
├── core/theme/
│   ├── app_tokens.dart           # كل قيم tokens.json (ألوان، خط، مسافات، زوايا، أحجام، حركة)
│   └── app_theme.dart            # ThemeData + AppColors + AppTypography + context.colors/type
├── content/
│   ├── content_repository.dart   # ContentRepository.load() ← ContentLibrary
│   └── models/                   # Unit, Lesson, Term, WorkedExample, Exercise, UnitTestQuestion, PlacementTest
├── progress/
│   ├── models/progress.dart      # Progress, UnitTestRecord, StreakState, PlacementResult
│   ├── models/app_settings.dart  # AppSettings (الوضع الليلي، حجم خط الشرح، الأصوات، التذكير)
│   ├── progress_store.dart       # ProgressStore (SharedPrefs / InMemory) + BackupCodec
│   ├── progression_rules.dart    # قواعد القفل والفتح والنجاح ونقاط الضعف وتحديد المستوى
│   └── progress_controller.dart  # Riverpod providers: progress, settings, content, rules
└── features/boot/boot_screen.dart  # مؤقتة (تُستبدل في الخطوة 2)

test/{content,progress,theme,widget}/
assets/{content,fonts,brand}/
android/                          # applicationId com.ehsibhasah.app، الاسم «احسبها صح»، الأيقونة من الشعار
.github/workflows/flutter.yml     # analyze + test + build apk ← Artifact
```

## قرارات معمارية

1. **Riverpod بدون codegen**: معروف، يسهّل الاختبار (`overrideWithValue`)، وما يحتاج build_runner. الشاشات تقرأ `progressProvider` و`rulesProvider` و`settingsProvider` و`contentProvider`.
2. **التقدّم JSON واحد في shared_preferences** بدل hive: البيانات صغيرة، والتصدير للنسخة الاحتياطية يصير نفس الصيغة. `schema` للترقية لاحقاً. التالف ما يُمسح: يُنسخ في `progress.corrupt`.
3. **القواعد دوال نقية** (`ProgressionRules(content, progress)`) — كل منطق القفل/الفتح في مكان واحد ومختبر، والشاشات ما تكرره.
4. **الدروس داخل الوحدة بالترتيب** (من النموذج المعتمد: «مقفل: خلّص اللي قبله أول»). الوحدات المتجاوزة بتحديد المستوى أو المجتازة: كل دروسها مفتوحة.
5. **الخط**: Readex Pro متغيّر في Google Fonts، استخرجنا منه 4 نسخ ثابتة (400/500/600/700، HEXP=0) بـ fontTools لأن Flutter يربط `fontWeight` بالملفات الثابتة بشكل مضمون.
6. **outline في ColorScheme** = `outlineStrong` و`outlineVariant` = `outline` (دلالات Material 3). القيمتين متاحتين في `context.colors.palette`.
7. **المعادلات بودجت `MathText` بدل flutter_math_fork**: المحتوى نص عادي (مثل `1/4 + 1/6 = ؟`) مو LaTeX. `MathText` يعزل كل مقطع رياضي LTR داخل النص العربي ويرسم الكسور فوق بعض بخط Readex Pro، بنفس منطق النموذج المعتمد (`design/screens/src/screens.src.js`). أخف وأوضح وبنفس خط الهوية، واختبار يتأكد إن كل نصوص المحتوى تمر بدون فقد. الدستور يقول «مثل flutter_math_fork» كمثال، فما فيه مخالفة. لو احتجنا معادلات معقّدة لاحقاً (جذور متداخلة، مصفوفات) نضيفه.
8. **الشاشات**: `lib/features/` (shell، home، map، lesson، settings، stats، placeholder). القفل والفتح كله من `rulesProvider`. التمرين اللي انكشف جوابه بعد خطأين يرجع في آخر الدور، عشان قاعدة «الدرس يكتمل لما تنحل التمارين الثلاثة صح (ولو بعد محاولات)».
9. **مؤجّل لمراحل لاحقة** (بنصوص «قريباً» واضحة): اختبار الوحدة والرسم التفاعلي الأول (المرحلة 2)، معيار المساعد (3)، باقي الرسوم التفاعلية (4)، اختبار تحديد المستوى والتذكير والنسخة الاحتياطية والبلاغات ونقاط الضعف (5). أول تشغيل يبدأ من الوحدة 1 مباشرة لين ينبني اختبار تحديد المستوى.
10. **APK**: بيئة العمل السحابية ما توصل لـ Android SDK (dl.google.com محجوب)، فالبناء في GitHub Actions، والـ APK يطلع كـ Artifact. توقيع release بمفتاح debug مؤقتاً (للتجربة، مو للنشر).

## Complexity Tracking

لا مخالفات.
