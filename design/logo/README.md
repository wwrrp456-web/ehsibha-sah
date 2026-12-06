# الشعار (المرحلة 0 — الخطوة 1)

**الحالة**: ✅ اعتمد سعيد الخيار ١ «صفر يصير صح» (2026-12-06).

## الشعار المعتمد (في هذا المجلد)

- `icon.svg` / `icon-dark.svg` + `icon-512.png`, `icon-1024.png`, `icon-dark-512.png`, `icon-dark-1024.png`: أيقونة التطبيق.
- `lockup-light.svg|png` / `lockup-dark.svg|png`: الأيقونة مع الاسم (خط Readex Pro 700).
- الفكرة: حلقة الصفر تنفتح ويطلع منها «صح» بلون الإنجاز: تبدأ من الصفر وتوصل للإجابة الصحيحة.

مجلد `options/` يبقى أرشيفاً للخيارات اللي انعرضت.

لوحة المقارنة: [`options-board.png`](options-board.png)

| # | الخيار | الفكرة | خط الاسم |
|---|---|---|---|
| ١ | صفر يصير صح (`options/option-A`) | حلقة الصفر تنفتح ويطلع منها «صح» | Readex Pro 700 |
| ٢ | يساوي صح (`options/option-B`) | علامة «=» خطها الثاني ينتهي بعلامة «صح» | Alexandria 800 |
| ٣ | خطوة بخطوة (`options/option-C`) | درج يبدأ من الصفر العربي (٠) ويوصل للنجمة | Tajawal 800 |
| ٤ | صفّور (`options/option-D`) | صفّور نفسه: الصفر بعيون وابتسامة | Baloo Bhaijaan 2 800 |

## ملفات كل خيار

- `icon.svg` / `icon-dark.svg`: أيقونة التطبيق (1024×1024) فاتحة وداكنة.
- `icon-512.png`, `icon-1024.png` (ونفسها `-dark`): نسخ PNG.
- `lockup-light.svg` / `lockup-dark.svg` (+ PNG): الأيقونة مع اسم «احسبها صح» (RTL: الأيقونة يمين).

كل ملفات SVG مستقلة: النص محوّل لمسارات (paths)، فما تحتاج خطوط مثبّتة.

## الألوان المستخدمة (مبدئية، تُعتمد في خطوة الهوية)

| الدور | HEX |
|---|---|
| فيروزي صفّور | `#25A398` (تدرّج `#2DB5A9` ← `#1B8178`) |
| فيروزي فاتح (الوضع الداكن) | `#5FD3C6` |
| حبر (النص) | `#0F3D3A` |
| نعناعي (خلفية فاتحة) | `#E8F6F3` |
| خلفية داكنة | `#0E1E1D` / `#123331` |
| لون الإنجاز | `#FFB020` |

## إعادة التوليد

السكربتات في `src/` (Python: `fonttools`, `uharfbuzz`, `brotli`, `cairosvg`؛ و Playwright للوحة).
الخطوط مجانية (OFL) من Google Fonts عبر حزم `@fontsource/*` (ملفات `*-arabic-*-normal.woff2`)، تُوضع في مجلد يحدده `FONTS_DIR`.

```bash
FONTS_DIR=/path/to/fonts python3 src/gen.py          # يولّد options/
python3 src/board.py options && node src/shot.js "$PWD/options/options-board.html" options-board.png 2
```

## بعد الاعتماد

يُنسخ الخيار المعتمد إلى `design/logo/` مباشرة (SVG + PNG 512 و1024)، وتُجهَّز طبقات الأيقونة المتكيّفة لأندرويد (Adaptive Icon: خلفية + مقدّمة) في مرحلة البناء.
