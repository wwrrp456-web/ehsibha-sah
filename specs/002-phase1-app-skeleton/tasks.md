# Tasks: المرحلة 1 — الهيكل الأساسي

**Input**: [spec.md](./spec.md)، [plan.md](./plan.md)، [data-model.md](./data-model.md)

الصيغة: `[ID] [P?] [Story] الوصف`. `[P]` = يقدر يمشي بالتوازي. النموذج المقترح بين قوسين.

## Phase 1: Setup (US1 — Opus) ✅

- [x] T001 [US1] إنشاء مشروع Flutter لأندرويد في الجذر (`flutter create --platforms=android`)، applicationId `com.ehsibhasah.app`، الاسم «احسبها صح»
- [x] T002 [P] [US1] تضمين Readex Pro (4 أوزان ثابتة) + `OFL.txt` في `assets/fonts/`
- [x] T003 [P] [US1] أيقونة التطبيق من `design/logo/icon-1024.png` وشاشة البداية بلون الخلفية (فاتح/داكن)
- [x] T004 [US1] `pubspec.yaml`: الحزم، ملفات المحتوى السبعة، الخط
- [x] T005 [P] [US1] `analysis_options.yaml` (strict-casts، strict-raw-types)
- [x] T006 [P] [US1] GitHub Actions: analyze + test + build apk ← Artifact

## Phase 2: Foundational (US1 — Opus) ✅

- [x] T007 [US1] `lib/core/theme/app_tokens.dart` من `tokens.json`
- [x] T008 [US1] `lib/core/theme/app_theme.dart`: ColorScheme + AppColors + AppTypography + ثيمات المكوّنات
- [x] T009 [P] [US1] نماذج المحتوى في `lib/content/models/` مع التحقق
- [x] T010 [US1] `ContentRepository` + `ContentLibrary`
- [x] T011 [P] [US1] نماذج التقدّم والإعدادات + `BackupCodec`
- [x] T012 [US1] `ProgressStore` (SharedPrefs / InMemory)
- [x] T013 [US1] `ProgressionRules` (القفل والفتح، 6/8، نقاط الضعف، تحديد المستوى، الخطوة الجاية)
- [x] T014 [US1] Riverpod providers + `ProgressController` + `SettingsController`
- [x] T015 [US1] `app.dart` (عربي RTL، themeMode) + `main.dart` + شاشة مؤقتة
- [x] T016 [P] [US1] الاختبارات: المحتوى، التحقق، القواعد، التخزين، المتحكم، مزامنة tokens، smoke

**Checkpoint**: اعتمدها سعيد (2026-12-06) وطلب يكمل باقي المرحلة بدمج واحد.

## Phase 3: US2 — الرئيسية وخريطة الدروس ✅

- [x] T017 [US2] `flutter_svg` + نسخ أيقونات `design/identity/icons/` وشخصيات `design/characters/svg/` إلى `assets/`
- [x] T018 [US2] الهيكل: شريط سفلي بخمس تبويبات (72dp) + التنقل
- [x] T019 [US2] الرئيسية: صفّور يرحّب، السلسلة (آخر 7 أيام من `streak.activeDays`)، بطاقة «كمّل درسك» من `rules.nextStep()`
- [x] T020 [US2] خريطة الدروس: الطريق المتعرّج، حالات المحطة من `rules.lessonStatus()`، اختبار الوحدة آخره، شرائح الوحدات
- [x] T021 [P] [US2] حالة فاضية لتبويب معيار، وإحصائيات أساسية، وإعدادات (الوضع الليلي، حجم الخط، الأصوات)
- [x] T022 [US2] اختبارات widget للخريطة (جديد ← u1l1 حالي، بعد الإكمال ← u1l2)

## Phase 4: US3 — الدرس والتمارين ✅

- [x] T023 [US3] ودجت `MathText`: نص مختلط (عربي RTL + معادلات LTR معزولة) وكسور فوق بعض (بدل flutter_math_fork، انظر plan.md)
- [x] T024 [US3] شاشة الدرس: بطاقات `lesson.cards` بالسحب + السابق/التالي + شرائط التقدّم
- [x] T025 [US3] المثال المحلول خطوة خطوة؛ بطاقة «جرّب بنفسك» مؤقتة (الرسوم في المرحلة 2)
- [x] T026 [US3] التمارين: `feedbackAfterWrong` (تلميح ← جواب)، حركات الصح والخطأ، `recordExerciseMistake`
- [x] T027 [US3] إكمال الدرس: `completeLesson` + احتفال الإكمال
- [x] T028 [US3] احترام «حجم خط الشرح» 1.3 بدون قص

## Phase 5: US4 — الحفظ والمراجعة ونسخة الجوال ✅

- [x] T029 [US4] ربط كل الشاشات بالتقدّم وفحص إعادة الفتح
- [x] T030 [US4] مراجعة Opus شاملة (الدستور + التصاميم)
- [x] T031 [US4] APK من GitHub Actions وتجربة سعيد على الجوال

**Checkpoint**: المرحلة 1 كاملة. `flutter analyze` صفر مشاكل، `flutter test` 65/65، والـ APK من GitHub Actions. صور المراجعة: `flutter test tool/screenshots/shots_test.dart`.

## Dependencies

Phase 1 ← Phase 2 ← US2 ← US3 ← US4. داخل كل مرحلة المهام `[P]` مستقلة.
