#!/usr/bin/env python3
"""يبني design/screens/screens.html (نموذج تفاعلي + معرض الشاشات) من:
- screens.src.css و screens.src.js (التصميم والمنطق)
- assets/content/*.json (المحتوى كما هو)
- design/characters/svg و design/identity/icons و patterns و design/logo/icon.svg

التشغيل:  python3 design/screens/src/build_screens.py
الصور:    node design/screens/src/shoot.js
"""
import json, re
from pathlib import Path

HERE = Path(__file__).resolve().parent
DESIGN = HERE.parent.parent
REPO = DESIGN.parent
CONTENT = REPO / "assets" / "content"


def svg_clean(s):
    s = re.sub(r"<\?xml.*?\?>", "", s)
    s = re.sub(r"<title>.*?</title>\n?", "", s)
    return s.strip()


units = [json.loads((CONTENT / f).read_text(encoding="utf-8")) for f in
         ["unit1_numbers.json", "unit2_fractions.json", "unit3_algebra.json",
          "unit4_geometry.json", "unit5_statistics.json", "unit6_functions.json"]]

chars = {}
for f in sorted((DESIGN / "characters" / "svg").glob("*.svg")):
    s = svg_clean(f.read_text(encoding="utf-8"))
    s = re.sub(r' id="[^"]*"', "", s)          # أكثر من نسخة في الصفحة: نشيل المعرّفات
    chars[f.stem] = s
icons = {f.stem: svg_clean(f.read_text(encoding="utf-8")) for f in sorted((DESIGN / "identity" / "icons").glob("*.svg"))}
logo = svg_clean((DESIGN / "logo" / "icon.svg").read_text(encoding="utf-8"))
pat = {"symbols": svg_clean((DESIGN / "identity" / "patterns" / "symbols.svg").read_text(encoding="utf-8")),
       "zero": svg_clean((DESIGN / "identity" / "patterns" / "zero-rings.svg").read_text(encoding="utf-8"))}

assets = {
    "u1": units[0], "u2": units[1],
    "units": [{"id": u["unit_id"], "title_ar": u["title_ar"], "title_en": u["title_en"], "count": len(u["lessons"])} for u in units],
    "chars": chars, "icons": icons, "logo": logo, "pat": pat,
}

# ---------- الأقسام والجوالات ----------
# كل جوال: (spec, التسمية). spec = خصائص Phone في screens.src.js
def ph(screen, theme, cap, key, **kw):
    spec = {"screen": screen, "theme": theme, **kw}
    return (spec, cap, key)

SECTIONS = [
    ("home", "الرئيسية", "صفّور يرحّب + السلسلة + «كمّل درسك»", [
        "صفّور بحالة الترحيب (120dp+) وفقاعة كلام تذكّر بالسلسلة.",
        "السلسلة اليومية: آخر 7 أيام، واليوم بإطار عنبري منقّط لين يحل درس (العنبري للشعلة والإنجاز بس).",
        "بطاقة الدرس الحالي بزر كبير 64dp «كمّل درسك» يفتح الدرس مباشرة.",
        "اقتراحات: نقطة ضعف للمراجعة، واختصار لمعيار. نمط «رموز هادية» في الرأس فقط.",
    ], [ph("home", "light", "الرئيسية", "home-light"), ph("home", "dark", "الرئيسية", "home-dark")]),

    ("map", "خريطة الدروس", "طريق متعرّج، كل محطة درس", [
        "محطات 64dp: المكتمل فيروزي بعلامة ✓، الحالي بحلقة تنبض وصفّور جنبه و«ابدأ من هنا»، والمقفل رمادي بقفل.",
        "الطريق مكتمل لين الدرس الحالي، وبعده منقّط. آخره «اختبار الوحدة» (ينفتح بعد كل الدروس).",
        "شرائح الوحدات الست فوق، وحلقة تقدّم الوحدة. الوحدة 1 مكتملة واختبارها بنجمة عنبرية (إنجاز).",
        "عناوين الدروس من ملفات المحتوى كما هي.",
    ], [ph("map", "light", "الوحدة 2 (الحالية)", "map-light"), ph("map", "dark", "الوحدة 2 (الحالية)", "map-dark"),
        ph("map", "light", "الوحدة 1 مكتملة", "map-unit1-light", unit=1)]),

    ("lesson", "الدرس", "بطاقات قصيرة تُسحب مثل القصص، بترتيب دليل المحتوى", [
        "7 بطاقات بالترتيب: من الحياة ← الشرح والمصطلحات ← جرّب بنفسك (رسم تفاعلي) ← الخطوات ← مثال محلول خطوة خطوة ← وين تستخدمها ← التمارين.",
        "شرائط تقدّم فوق تمتلئ من اليمين، والسحب يمين = التالي، مع زرّي «السابق/التالي» لمن ما يحب السحب.",
        "معيار في الزاوية (64dp) يفتح المساعد بسياق الدرس. وزر «بلّغ عن خطأ» فوق.",
        "الرسم التفاعلي «شريط الكسور (fraction_bar)»: غيّر عدد القطع لين يتوحّد المقام، والعنبري يظهر بس لما توصل.",
        "المعادلات والكسور LTR داخل النص العربي، والكسر يُكتب فوق بعض. حجم خط الشرح يتغيّر من الإعدادات.",
    ], [ph("lesson", "light", "3: جرّب بنفسك", "lesson-light", card=2, fb=6),
        ph("lesson", "dark", "3: جرّب بنفسك", "lesson-dark", card=2, fb=6),
        ph("lesson", "light", "1: من الحياة", "lesson-1-real-light", card=0),
        ph("lesson", "light", "2: الشرح والمصطلحات", "lesson-2-explain-light", card=1),
        ph("lesson", "light", "4: الخطوات", "lesson-4-steps-light", card=3),
        ph("lesson", "dark", "5: مثال محلول خطوة خطوة", "lesson-5-worked-dark", card=4, ws=2),
        ph("lesson", "light", "6: وين تستخدمها", "lesson-6-where-light", card=5),
        ph("lesson", "light", "7: التمارين", "lesson-7-go-light", card=6),
        ph("lesson", "light", "خط الشرح «كبير جداً» (1.3×)", "lesson-1-xlarge-light", card=0, ls=1.3)]),

    ("exercise", "التمارين", "تلميح بعد أول خطأ، والجواب بعد الثاني", [
        "الضغط على خيار يتحقق فوراً. الخيارات 72dp بزوايا 16.",
        "خطأ أول: الخيار أحمر هادي بعلامة ✗ وهزّة خفيفة، وبطاقة تلميح من معيار فيها نص hint من الملف. بدون صوت خطأ.",
        "خطأ ثاني: الجواب الصحيح يتحدد بالفيروزي (مو عنبري، لأنه مو إنجاز) مع «ليش؟ اسأل معيار».",
        "صح: الخيار عنبري، وورقة «صح عليك!» بنمط حلقات الصفر وصفّور يحتفل. بعد الثالث: شاشة «خلّصت الدرس!».",
    ], [ph("exercise", "light", "خطأ أول ← تلميح", "exercise-light", state="wrong1"),
        ph("exercise", "dark", "خطأ أول ← تلميح", "exercise-dark", state="wrong1"),
        ph("exercise", "light", "خطأ ثاني ← الجواب الصحيح", "exercise-wrong2-light", state="wrong2"),
        ph("exercise", "light", "إجابة صحيحة", "exercise-correct-light", state="correct"),
        ph("exercise", "dark", "إجابة صحيحة", "exercise-correct-dark", state="correct"),
        ph("exercise", "light", "إكمال الدرس", "exercise-done-light", state="done"),
        ph("exercise", "dark", "إكمال الدرس", "exercise-done-dark", state="done")]),

    ("quiz", "الاختبار", "اختبار الوحدة: النجاح من 6/8", [
        "أسئلة unit_test كما هي، بدون تلميحات وبدون تصحيح أثناء الاختبار. نقاط التقدّم فوق.",
        "نجاح: الدرجة بالعنبري، حلقات الصفر وكونفيتي 40 قطعة، وبطاقة «انفتحت الوحدة 2».",
        "رسوب: بدون أحمر ولا عنبري. صفّور يشجّع، والدروس المرتبطة بالأسئلة الخاطئة (lesson_id) تطلع كنقاط ضعف بزر «راجع».",
    ], [ph("quiz", "light", "نتيجة النجاح", "quiz-light", state="pass"),
        ph("quiz", "dark", "نتيجة النجاح", "quiz-dark", state="pass"),
        ph("quiz", "light", "سؤال أثناء الاختبار", "quiz-question-light", state="q", qi=2, sel=1),
        ph("quiz", "light", "رسوب + الدروس المقترحة", "quiz-fail-light", state="fail"),
        ph("quiz", "dark", "رسوب + الدروس المقترحة", "quiz-fail-dark", state="fail")]),

    ("stats", "الإحصائيات ونقاط الضعف", "تقدّمك كله في شاشة وحدة", [
        "ثلاث أرقام: الدروس المكتملة، السلسلة (والأطول)، ودقّة التمارين.",
        "نقاط الضعف أول شيء: من أسئلة الاختبار الخاطئة (lesson_id) وتكرار الأخطاء في التمارين، وكل وحدة بزر «راجع».",
        "نشاط الأسبوع، وتقدّم الوحدات الست، ودرجات الاختبارات بكل محاولة.",
    ], [ph("stats", "light", "الإحصائيات", "stats-light"), ph("stats", "dark", "الإحصائيات", "stats-dark")]),

    ("assistant", "المساعد (معيار)", "معيار وجه المحادثة", [
        "يفتح بسياق الدرس الحالي (شريط «أسأل عن») ويرسل لـ Gemini هذا السياق بس.",
        "ردود قصيرة بتلميح واحد وسؤال عن الخطوة الجاية، واقتراحات جاهزة تحت.",
        "الحالات: يفكّر (الهوائي ينبض ونقاط تنطّ)، بدون مفتاح (دعوة للشاشة الإرشادية)، بدون إنترنت، وانتهاء الحد المجاني بنص دليل المحتوى.",
    ], [ph("assistant", "light", "محادثة", "assistant-light"), ph("assistant", "dark", "محادثة", "assistant-dark"),
        ph("assistant", "light", "يفكّر…", "assistant-thinking-light", state="thinking"),
        ph("assistant", "light", "بدون مفتاح", "assistant-nokey-light", state="nokey"),
        ph("assistant", "dark", "بدون مفتاح", "assistant-nokey-dark", state="nokey"),
        ph("assistant", "light", "بدون إنترنت", "assistant-offline-light", state="offline"),
        ph("assistant", "dark", "خلص الحد المجاني", "assistant-limit-dark", state="limit")]),

    ("settings", "الإعدادات", "كل شيء في مكان واحد", [
        "الوضع الليلي (حسب الجوال / فاتح / داكن)، وحجم خط الشرح بأربع درجات مع معاينة حيّة.",
        "التذكير اليومي بوقت يختاره المتعلّم، والأصوات.",
        "مفتاح Gemini: حالته مخفي، مع «غيّر» و«اختبر»، وشاشة إرشادية من 3 خطوات.",
        "النسخة الاحتياطية (تصدير / استيراد / Google Drive) وتصدير بلاغات الأخطاء.",
    ], [ph("settings", "light", "الإعدادات", "settings-light"), ph("settings", "dark", "الإعدادات", "settings-dark"),
        ph("keyguide", "light", "شاشة مفتاح Gemini الإرشادية", "settings-keyguide-light"),
        ph("keyguide", "dark", "شاشة مفتاح Gemini الإرشادية", "settings-keyguide-dark")]),
]


def phone_html(spec, key, idx):
    full = spec["screen"] in {"home", "map", "stats", "settings", "keyguide"} or spec.get("state") == "fail"
    attrs = f'data-spec=\'{json.dumps(spec, ensure_ascii=False)}\' data-key="{idx:02d}-{key}" data-long="{1 if full else 0}"'
    return f'<div class="device"><div class="ph" {attrs}></div></div>'


sections_html, overview_l, overview_d = "", "", ""
for n, (sid, title, sub, about, figs) in enumerate(SECTIONS, 1):
    row = ""
    for spec, cap, key in figs:
        tag = '<b class="d">داكن</b>' if spec["theme"] == "dark" else '<b class="l">فاتح</b>'
        row += f'<figure class="fig">{phone_html(spec, key, n)}<figcaption>{cap}{tag}</figcaption></figure>'
    sections_html += (f'<section class="sec" id="{sid}"><h2><span class="n">{n}</span>{title}<small>{sub}</small></h2>'
                      f'<ul class="about">{"".join(f"<li>{a}</li>" for a in about)}</ul><div class="row">{row}</div></section>')
    for spec, cap, key in figs[:2]:
        cell = (f'<div class="cell"><div class="ovmini"><div class="ph" data-spec=\'{json.dumps(spec, ensure_ascii=False)}\'></div></div>'
                f'<span>{n}. {title.split(" (")[0]}</span></div>')
        if spec["theme"] == "light": overview_l += cell
        else: overview_d += cell

nav = "".join(f'<a href="#{s[0]}">{i}. {s[1]}</a>' for i, s in enumerate(SECTIONS, 1))
go = [("home", "الرئيسية"), ("map", "الخريطة"), ("lesson", "درس"), ("exercise", "تمرين"), ("quiz", "اختبار الوحدة 1"),
      ("stats", "إحصائيات"), ("assistant", "معيار"), ("assistant:nokey", "معيار بدون مفتاح"), ("settings", "الإعدادات")]

css = (HERE / "screens.src.css").read_text(encoding="utf-8")
js = (HERE / "screens.src.js").read_text(encoding="utf-8")
assets_js = "window.__ASSETS__=" + json.dumps(assets, ensure_ascii=False, separators=(",", ":")) + ";"

html = f'''<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>احسبها صح — تصاميم الشاشات</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Readex+Pro:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>{css}</style>
</head>
<body>
<header class="page-hero"><div class="bgpat"></div><div class="wrap">
 <div>
  <div style="font-size:14px;font-weight:600;opacity:.85">المرحلة 0 · الخطوة 4 · مسودة للاعتماد</div>
  <h1>الشاشات الثمان<br>بالهوية المعتمدة</h1>
  <p class="lead">جرّب الجوال اللي جنبك: كل الأزرار تشتغل. كمّل الدرس واسحب البطاقات، حل التمارين وشوف التلميح والاحتفال، ادخل اختبار الوحدة 1 من الخريطة، وكلّم معيار. المحتوى كله من ملفات الدروس كما هو (الدرس u2l3 واختبار الوحدة 1).</p>
  <div class="ctrl"><span class="seg"><button data-ctl-theme="light">فاتح</button><button data-ctl-theme="dark">داكن</button></span>
   <span class="seg">{"".join(f'<button data-ctl-ls="{s}">{t}</button>' for s, t in [(0.9,"خط صغير"),(1,"عادي"),(1.15,"كبير"),(1.3,"كبير جداً")])}</span></div>
  <div class="chips">{"".join(f'<a href="#" data-ctl-go="{k}">{t}</a>' for k, t in go)}</div>
  <div class="chips" style="margin-top:10px">{nav}</div>
 </div>
 <div class="proto-wrap"><div class="device"><div class="ph" id="proto"></div></div><span class="cap">نموذج تفاعلي · 360×780dp</span></div>
</div></header>

<section id="overview"><div class="ovh"><div><h2>اللوحة: 8 شاشات × وضعين</h2><p>فوق الفاتح وتحت الداكن. التفاصيل والحالات تحت كل شاشة.</p></div></div>
<div class="ov">{overview_l}{overview_d}</div></section>

{sections_html}

<div class="foot">المصدر: <code>design/screens/src/</code> · الألوان والخط والمسافات من <code>design/identity/tokens.json</code> · الشخصيات من <code>design/characters/svg</code> · المحتوى من <code>assets/content/</code> بدون تعديل. الشاشات تصميم فقط، ما فيها كود Flutter.</div>
<script>{assets_js}</script>
<script>{js}</script>
</body>
</html>
'''
out = DESIGN / "screens" / "screens.html"
out.write_text(html, encoding="utf-8")
print(f"wrote {out} ({len(html)//1024} KB)")
