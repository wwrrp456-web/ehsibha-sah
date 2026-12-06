# Data Model: المرحلة 1

## المحتوى (للقراءة فقط، من assets/content/)

النماذج في `lib/content/models/` تطابق `assets/content/README.md` حرفياً. أسماء Dart بـ camelCase والـ JSON كما هو.

| JSON | Dart | ملاحظات |
|---|---|---|
| `unit_id, title_ar, title_en, description, lessons[], unit_test[]` | `Unit` | `lessonById(id)` |
| `id, title_ar, title_en, real_life, explanation, terms[], steps[], worked_example, where_used, interactive, exercises[]` | `Lesson` | + `unitId`, `number` من `id`؛ `cards` بترتيب شاشة الدرس |
| `{ar, en}` | `Term` | |
| `{problem, solution_steps[], answer}` | `WorkedExample` | |
| `interactive` | `InteractiveType?` | 10 قيم، null مسموح |
| `{q, choices[], answer_index, hint}` | `Exercise` | |
| `{q, choices[], answer_index, lesson_id}` | `UnitTestQuestion` | |
| `placement_test.json` | `PlacementTest` + `PlacementQuestion` | `dont_know_label`, `scoring_rule` |

التحقق عند التحميل يرمي `ContentFormatException` فيها مسار الحقل (مثل `unit1(u1l2).exercises[0].hint`).

## التقدّم (shared_preferences، مفتاح `progress.v1`)

```json
{
  "schema": 1,
  "completed_lessons": { "u1l1": "2026-12-06" },
  "exercise_mistakes": { "u1l2": 3 },
  "unit_tests": { "1": { "attempts": 2, "best": 7, "last": 7, "total": 8, "passed": true, "last_wrong_lessons": ["u1l4"] } },
  "placement": { "start_unit": 1, "taken_on": "2026-12-06", "skipped_test": false },
  "streak": { "current": 5, "best": 5, "last_active_day": "2026-12-06", "active_days": ["2026-12-02", "..."] }
}
```

- الأيام محلية بصيغة `yyyy-MM-dd`.
- `placement: null` = ما سوّى اختبار تحديد المستوى (يُعرض أول تشغيل).
- `passed` يبقى true بعد أول نجاح.
- `active_days` آخر 60 يوم.

## الإعدادات (مفتاح `settings.v1`)

```json
{ "theme_mode": "system|light|dark", "lesson_text_scale": "small|normal|large|xlarge", "sound": true, "reminder_minutes": 1230 }
```

## النسخة الاحتياطية (`BackupCodec`)

```json
{ "format": "ehsibha-sah-backup", "version": 1, "exported_at": "...", "progress": { ... }, "settings": { ... } }
```
