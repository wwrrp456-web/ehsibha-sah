# احسبها صح (Ehsibha Sah)

تطبيق أندرويد بـ Flutter لتعلّم الرياضيات من الصفر (من مستوى الإعدادية)، بشرح عربي بسيط وأمثلة من الحياة اليومية، مع مساعد ذكي يعمل بـ Gemini API المجاني.

- 6 وحدات، 50 درساً، 150 تمريناً، اختبارات وحدات، واختبار تحديد مستوى — كلها جاهزة في `assets/content/`.
- شخصيتان: **صفّور** (صفر يشجّع ويحتفل) و**معيار** (روبوت يشرح، وهو وجه المساعد).
- بدون سيرفر وبدون حسابات، والدروس تشتغل بدون إنترنت.

## الحالة

المراحل 0 إلى 5 منفّذة ومدموجة في `main`. الحالة التفصيلية وملاحظات التسليم في [`docs/STATUS.md`](docs/STATUS.md).
ملف الـ APK يُبنى تلقائياً من الكود عبر GitHub Actions، والنسخ الجاهزة في [Releases](https://github.com/wwrrp456-web/ehsibha-sah/releases).

## للمطوّرين والـ agents

ابدأ من [`AGENTS.md`](AGENTS.md). المشروع يستخدم [GitHub Spec Kit](https://github.com/github/spec-kit): الدستور في `.specify/memory/constitution.md`، والمواصفات في `specs/`.

## المراجع

- [وثيقة الفكرة وخطة البناء](docs/idea-and-build-plan.md) ([الأصل docx](docs/idea-and-build-plan.docx))
- [دليل المحتوى](assets/content/README.md)

## فهرس المستودع (أين كل شيء)

| المجلد / الملف | المحتوى |
|---|---|
| [`docs/STATUS.md`](docs/STATUS.md) | حالة كل مرحلة وملاحظات للمطوّر اللي بعدك. ابدأ منه. |
| [`docs/idea-and-build-plan.md`](docs/idea-and-build-plan.md) | وثيقة الفكرة وخطة البناء (المرجع الأساسي)، والأصل [`docx`](docs/idea-and-build-plan.docx). |
| [`docs/content-review/`](docs/content-review/) | مراجعة المحتوى، وصيغ ملفات التوضيحات و«من حياتك» والمراجعة. |
| [`AGENTS.md`](AGENTS.md) · [`CLAUDE.md`](CLAUDE.md) | تعليمات أي agent يشتغل على المشروع. |
| [`.specify/memory/constitution.md`](.specify/memory/constitution.md) | الدستور: القواعد الثابتة للمشروع. |
| [`specs/`](specs/) | مواصفات وخطط ومهام كل مرحلة، و[`ROADMAP.md`](specs/ROADMAP.md). |
| [`design/logo/`](design/logo/) | الشعار المعتمد (فاتح وداكن، SVG وPNG) والخيارات الأربعة ولوحة المقارنة. |
| [`design/identity/`](design/identity/) | الهوية البصرية: لوحتا الفاتح والداكن، `tokens.json`، الأيقونات، الأنماط، دليل الأسلوب. |
| [`design/characters/`](design/characters/) | صفّور ومعيار بحالاتهما الأربع (SVG + PNG)، `board.html/png`، `motion.json`. |
| [`design/screens/`](design/screens/) | الشاشات الثمان فاتح وداكن: `screens.html` تفاعلي، `board.png`، وصور كل شاشة. |
| [`assets/content/`](assets/content/) | حزمة المحتوى المعتمدة (الدروس والتمارين والاختبارات). تُستخدم كما هي. |
| `assets/` (الباقي) | الخط والأيقونات والشخصيات والأصوات و«من حياتك» والتوضيحات المستخدمة داخل التطبيق. |
| [`lib/`](lib/) · [`test/`](test/) | كود التطبيق Flutter واختباراته. |
| [`tool/`](tool/) | سكربتات مساعدة (توليد الأصوات، لقطات الشاشات). |
| [`.github/workflows/flutter.yml`](.github/workflows/flutter.yml) | الاختبار وبناء الـ APK ونشره في Releases. |

> لا مفاتيح API في المستودع: مفتاح Gemini يدخله المستخدم داخل التطبيق ويُحفظ مشفّراً على الجوال.
