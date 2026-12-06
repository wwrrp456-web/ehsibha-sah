#!/usr/bin/env python3
"""يبني لوحة الشخصيات (board.html تفاعلية بالحركات) من ملفات svg/ و motion.json.

التشغيل:  python3 design/characters/src/build_board.py
الصورة:   node design/logo/src/shot.js $PWD/design/characters/board.html design/characters/board.png 2
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
M = json.loads((ROOT / "motion.json").read_text(encoding="utf-8"))
STATES = [("welcome", "ترحيب"), ("thinking", "تفكير"), ("celebrate", "احتفال"), ("encourage", "تشجيع")]
CHARS = [("saffour", "صفّور", "صفر صغير فيروزي، رفيق المتعلّم: يرحّب، يشجّع، يحتفل، ويذكّر بالسلسلة."),
         ("meyar", "معيار", "روبوت ودود على صدره «=»، يشرح ويلمّح، ووجه المساعد (Gemini). الهوائي يضوي لما يفكّر.")]


def inline(ch, st):
    s = (ROOT / "svg" / f"{ch}-{st}.svg").read_text(encoding="utf-8")
    s = re.sub(r"<title>.*?</title>\n", "", s)
    return s.replace("<svg ", f'<svg class="ch {ch} s-{st}" ', 1)


def card(ch, st, label):
    info = M[ch]["states"][st]
    moves = "".join(f"<li>{m}</li>" for m in info["motion"][:3])
    return (f'<div class="card"><div class="stage" onclick="replay(this)">{inline(ch, st)}</div>'
            f'<div class="meta"><div class="st">{label} <span>{st}</span></div>'
            f'<div class="where">{info["where"]}</div>'
            f'<div class="dur">{info["duration"]}ms · {info["loop"]}</div>'
            f'<ul>{moves}</ul></div></div>')


rows = ""
for ch, name, desc in CHARS:
    rows += f'<section><h2>{name} <small>{desc}</small></h2><div class="grid">'
    rows += "".join(card(ch, st, lb) for st, lb in STATES)
    rows += "</div></section>"

sizes = '<section><h2>اختبار الأحجام <small>200 / 120 / 64dp: الحالة لازم تبان حتى في 64</small></h2><div class="sizes">'
for ch, name, _ in CHARS:
    for st, lb in STATES:
        sizes += f'<div class="sz">' + "".join(f'<div style="width:{w}px;height:{w}px">{inline(ch, st)}</div>' for w in (120, 64)) + f'<span>{name} · {lb}</span></div>'
sizes += "</div></section>"

dark = '<section class="dark"><h2>الوضع الليلي <small>نفس الرسمة بدون تغيير: الأبيض والفيروزي يرسمون الحدود على الخلفية الداكنة</small></h2><div class="drow">'
for ch, _, _ in CHARS:
    for st, _ in STATES:
        dark += f'<div class="dcell">{inline(ch, st)}</div>'
dark += "</div></section>"

layers = '''<section><h2>جاهزة للتحريك (Lottie) <small>كل حالة SVG بإطار 240×240 وطبقات بأسماء ثابتة، ونقطة الارتكاز مكتوبة في data-pivot</small></h2>
<div class="layers"><div><h3>صفّور</h3><code>shadow · feet › foot-right / foot-left · body › face-plate · face › cheeks / eyes › eye-right, eye-left / brow / mouth · arm-right · arm-left · fx / fx-back · tilt / jump</code></div>
<div><h3>معيار</h3><code>shadow · feet · torso › chest-equals · head › antenna › antenna-light › bulb / glow-inner / glow-outer / rays · ears · screen · face › eyes / mouth › dot-1..3 · arm-right · arm-left · fx / fx-back · tilt / jump</code></div>
<div><h3>القواعد</h3><ul><li>رمشة كل 4 ثواني بس وهي ساكنة، وما فيه حركة دائمة غيرها.</li><li>العنبري والكونفيتي في «احتفال» بس (قاعدة الإنجاز).</li><li>احتفال واحد في نفس اللحظة، والضغط يخلّصه.</li><li>تقليل الحركة: SVG ثابت مع fade 150ms.</li></ul></div></div></section>'''

CSS = '''
@font-face{font-family:"Readex Pro";src:local("Readex Pro")}
*{box-sizing:border-box}body{margin:0;background:#F6FAF9;color:#0F3D3A;font-family:"Readex Pro",sans-serif;direction:rtl}
header{background:#167A71;color:#fff;padding:40px 56px 36px;position:relative;overflow:hidden}
header h1{margin:0;font-size:40px;font-weight:700}header p{margin:8px 0 0;font-size:18px;opacity:.9;max-width:760px;line-height:1.7}
header .duo{position:absolute;left:48px;top:14px;display:flex;gap:4px}header .duo svg{width:150px;height:150px}
section{padding:28px 56px}h2{font-size:26px;margin:0 0 18px}h2 small{display:block;font-size:15px;font-weight:400;color:#4A6764;margin-top:4px}
.grid{display:grid;grid-template-columns:repeat(4,1fr);gap:18px}
.card{background:#fff;border-radius:24px;box-shadow:0 2px 8px #0F3D3A14;overflow:hidden}
.stage{background:#E8F6F3;display:flex;justify-content:center;padding:10px;cursor:pointer}.stage svg{width:220px;height:220px;overflow:visible}
.meta{padding:14px 18px 18px}.st{font-size:20px;font-weight:700}.st span{font-size:13px;color:#4A6764;font-weight:400;direction:ltr;display:inline-block}
.where{font-size:14px;color:#167A71;margin:6px 0;line-height:1.6}.dur{font-size:12px;color:#4A6764;margin-bottom:6px}
ul{margin:0;padding-inline-start:18px;font-size:13px;line-height:1.7;color:#4A6764}
.sizes{display:grid;grid-template-columns:repeat(8,1fr);gap:10px}.sz{background:#fff;border-radius:16px;padding:10px;display:flex;flex-direction:column;align-items:center;gap:4px}
.sz span{font-size:12px;color:#4A6764}.sz svg{width:100%;height:100%}
.dark{background:#0E1E1D;color:#E6F4F1}.dark h2 small{color:#9DBDB8}
.drow{display:grid;grid-template-columns:repeat(8,1fr);gap:10px}.dcell{background:#152B29;border-radius:16px;padding:6px}.dcell svg{width:100%;height:auto;display:block}
.layers{display:grid;grid-template-columns:1fr 1fr 1fr;gap:18px}.layers>div{background:#fff;border-radius:24px;padding:18px}
h3{margin:0 0 8px;font-size:17px}code{direction:ltr;display:block;text-align:left;font-size:13px;line-height:1.9;color:#167A71;font-family:ui-monospace,monospace}
footer{padding:16px 56px 32px;font-size:13px;color:#4A6764}
/* ---- معاينة الحركات (تقريبية، المرجع motion.json) ---- */
.ch g[data-pivot]{transform-box:view-box}
.play .s-welcome #arm-left{animation:wave 1.6s cubic-bezier(.2,0,0,1) 1}
.play .s-welcome #fx{animation:fxwave 1.6s 1}
.play .s-thinking #bubble-1{animation:pop .5s cubic-bezier(.175,.885,.32,1.275) both}
.play .s-thinking #bubble-2{animation:pop .5s .15s cubic-bezier(.175,.885,.32,1.275) both}
.play .s-thinking #bubble-3{animation:pop .5s .3s cubic-bezier(.175,.885,.32,1.275) both}
.play .s-thinking #antenna-light{animation:glow 1.2s ease-in-out 3}
.play .s-thinking #dot-1{animation:dot .6s 3}.play .s-thinking #dot-2{animation:dot .6s .15s 3}.play .s-thinking #dot-3{animation:dot .6s .3s 3}
.s-celebrate > g{transform-origin:120px 210px}
.play .s-celebrate > g{animation:jump 1.2s cubic-bezier(.2,0,0,1) 1}
.play .s-celebrate #fx-back{animation:burst 1.2s cubic-bezier(.05,.7,.1,1) 1;transform-origin:120px 120px}
.play .s-celebrate #rays{animation:pop .4s .2s cubic-bezier(.175,.885,.32,1.275) both;transform-origin:120px 28px}
.play .s-encourage #arm-left{animation:thumb .4s cubic-bezier(.175,.885,.32,1.275) both}
.play .s-encourage #fx{animation:pop .5s .35s cubic-bezier(.175,.885,.32,1.275) both;transform-origin:210px 90px}
.blink #eyes{animation:blink 4s infinite}
@keyframes wave{0%,100%{transform:rotate(0)}15%,55%{transform:rotate(18deg)}35%,75%{transform:rotate(-10deg)}}
@keyframes fxwave{0%,100%{opacity:0}20%,60%{opacity:1}40%,80%{opacity:.2}}
@keyframes pop{from{transform:scale(0);opacity:0}to{transform:scale(1);opacity:1}}
@keyframes glow{0%,100%{opacity:.55;transform:scale(.9)}50%{opacity:1;transform:scale(1.1)}}
@keyframes dot{0%,100%{transform:translateY(0)}40%{transform:translateY(-4px)}}
@keyframes jump{0%{transform:translateY(0)}12%{transform:translateY(6px) scaleY(.94)}40%{transform:translateY(-22px)}70%{transform:translateY(0)}80%{transform:translateY(2px) scaleY(.97)}100%{transform:translateY(0)}}
@keyframes burst{0%{transform:scale(.2) rotate(-20deg);opacity:0}30%{opacity:1}100%{transform:scale(1) rotate(0);opacity:1}}
@keyframes thumb{from{transform:rotate(-40deg)}to{transform:rotate(0)}}
@keyframes blink{0%,94%,100%{transform:scaleY(1)}97%{transform:scaleY(.1)}}
'''
JS = '''
document.querySelectorAll('.ch g[data-pivot]').forEach(g=>{const [x,y]=g.dataset.pivot.split(' ');g.style.transformOrigin=x+'px '+y+'px'});
function replay(el){el.classList.remove('play');void el.offsetWidth;el.classList.add('play')}
if(!location.search.includes('static')){document.querySelectorAll('.stage').forEach((s,i)=>setTimeout(()=>replay(s),300+i*150));document.querySelectorAll('.stage').forEach(s=>s.classList.add('blink'))}
'''

html = f'''<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>احسبها صح — الشخصيتان صفّور ومعيار</title><style>{CSS}</style></head><body>
<header><h1>صفّور ومعيار</h1><p>شخصيتا «احسبها صح» بالحالات الأربع: ترحيب، تفكير، احتفال، تشجيع. نفس خط الهوية وألوانها، والعنبري بس لحظة الإنجاز. اضغط على أي رسمة تشوف حركتها.</p>
<div class="duo">{inline("meyar", "welcome")}{inline("saffour", "welcome")}</div></header>
{rows}{sizes}{dark}{layers}
<footer>المرحلة 0، الخطوة 3 · مسودة للاعتماد · المصدر: design/characters/src/gen_characters.py · الحركات: motion.json</footer>
<script>{JS}</script></body></html>'''
(ROOT / "board.html").write_text(html, encoding="utf-8")
print("wrote board.html")
