import sys,os,base64
OUT=sys.argv[1]
sys.path.insert(0,os.path.dirname(__file__)); from gen import CONCEPTS
idea={'A':'حلقة الصفر تنفتح ويطلع منها «صح»: تبدأ من الصفر وتوصل للإجابة الصحيحة.',
 'B':'علامة «يساوي» وخطها الثاني ينتهي بعلامة «صح»: الحساب يوصلك للصح. بسيط وقوي كأيقونة.',
 'C':'درج يبدأ من الصفر العربي (٠) ويوصل للنجمة: التعلّم خطوة بخطوة.',
 'D':'صفّور نفسه هو الشعار: الصفر بعيون وابتسامة، ودود ويربط الهوية بالشخصية.'}
def u(p): return 'data:image/svg+xml;base64,'+base64.b64encode(open(p,'rb').read()).decode()
cards=''
for k,c in CONCEPTS.items():
    d=f'{OUT}/option-{k}'
    cards+=f'''<div class="card"><div class="hd"><span class="tag">{ {"A":"١","B":"٢","C":"٣","D":"٤"}[k] }</span><h2>{c["name"]}</h2></div>
<p>{idea[k]}</p>
<div class="row"><img class="ic" src="{u(d+'/icon.svg')}"><img class="ic" src="{u(d+'/icon-dark.svg')}">
<div class="small"><img src="{u(d+'/icon.svg')}" width="48"><img src="{u(d+'/icon-dark.svg')}" width="48"><span>48dp</span></div></div>
<img class="lk" src="{u(d+'/lockup-light.svg')}"><img class="lk" src="{u(d+'/lockup-dark.svg')}"></div>'''
html=f'''<!doctype html><html dir="rtl"><meta charset="utf-8"><style>
@font-face{{font-family:R;src:url(file:///tmp/logo/fonts/readex-pro-arabic-400-normal.woff2)}}
@font-face{{font-family:R;font-weight:700;src:url(file:///tmp/logo/fonts/readex-pro-arabic-700-normal.woff2)}}
body{{margin:0;background:#F3F8F7;font-family:R;color:#0F3D3A;padding:48px;width:1504px}}
h1{{margin:0 0 6px;font-size:40px}} .sub{{margin:0 0 32px;color:#4B6B68;font-size:20px}}
.grid{{display:grid;grid-template-columns:1fr 1fr;gap:28px}}
.card{{background:#fff;border-radius:28px;padding:28px;box-shadow:0 2px 10px rgba(15,61,58,.06)}}
.hd{{display:flex;align-items:center;gap:12px}} h2{{margin:0;font-size:30px}}
.tag{{background:#25A398;color:#fff;border-radius:50%;width:44px;height:44px;display:grid;place-items:center;font-size:24px;font-weight:700}}
p{{font-size:19px;line-height:1.7;color:#35514F;margin:12px 0 18px;min-height:64px}}
.row{{display:flex;gap:18px;align-items:center;margin-bottom:18px}} .ic{{width:170px;height:170px}}
.small{{display:flex;flex-direction:column;gap:10px;align-items:center;color:#6B8885;font-size:15px;margin-inline-start:auto;padding:14px;border:1px dashed #cfe2df;border-radius:16px}}
.lk{{display:block;height:96px;margin-top:10px;border-radius:12px;border:1px solid #e3eeec}}
.sw{{display:flex;gap:10px;margin:0 0 28px}} .sw div{{padding:8px 14px;border-radius:12px;font-size:15px}}
</style><h1>احسبها صح: خيارات الشعار</h1>
<p class="sub">كل خيار: أيقونة التطبيق (فاتح وداكن)، بحجم 48dp، والشعار مع الاسم على خلفية فاتحة وداكنة.</p>
<div class="sw"><div style="background:#25A398;color:#fff">فيروزي صفّور <bdi dir="ltr">#25A398</bdi></div><div style="background:#0F3D3A;color:#fff">حبر <bdi dir="ltr">#0F3D3A</bdi></div><div style="background:#E8F6F3">نعناعي <bdi dir="ltr">#E8F6F3</bdi></div><div style="background:#FFB020">لون الإنجاز <bdi dir="ltr">#FFB020</bdi></div></div>
<div class="grid">{cards}</div></html>'''
open(f'{OUT}/options-board.html','w').write(html)
