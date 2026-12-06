"""يبني style-guide.html من القالب. تشغيل: python3 src/build_guide.py"""
import os, json, base64, re, html
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(H); LOGO=os.path.join(R,'..','logo')
import sys; sys.path.insert(0,H); from gen_assets import ICONS, LABELS, icon_svg
src=open(os.path.join(H,'style-guide.src.html')).read()
def icon(name, cls=''):
    s=icon_svg(ICONS[name]).strip()
    s=s.replace('width="24" height="24"','aria-hidden="true"')
    return s.replace('<svg',f'<svg class="{cls}"') if cls else s
def pat(name, color=None):
    s=open(os.path.join(R,'patterns',name+'.svg')).read()
    if color:
        s=s.replace('#000',color)
    return 'data:image/svg+xml;base64,'+base64.b64encode(s.encode()).decode()
src=re.sub(r'\{\{PAT:([a-z-]+)(?::(#[0-9A-Fa-f]+))?\}\}',lambda m:pat(m.group(1),m.group(2)),src)
src=re.sub(r'\{\{ICON:([a-z]+)(?::([a-z-]+))?\}\}',lambda m:icon(m.group(1),m.group(2) or ''),src)
logo=open(os.path.join(LOGO,'icon.svg')).read().replace('width="1024" height="1024"','role="img" aria-label="شعار احسبها صح"')
src=src.replace('{{LOGO}}',logo)
def phone(dark):
    c='ph d' if dark else 'ph'
    chs=[('-2',''),('0',''),('-9','c'),('4','')]
    btns=''.join(f'<div class="ch {k}"><span class="ltr">{v}</span>{icon("correct","i-c")}{icon("wrong","i-w")}</div>' for v,k in chs)
    return (f'<div class="{c}"><div class="scr"><div class="bars">'+'<i class="f"></i>'*6+'<i></i></div>'
            f'<div class="top"><span>التمرين 1 من 3</span><span class="streak" style="font-size:15px">{icon("streak")}4</span></div>'
            f'<p class="q">أي عدد أصغر؟</p><div style="display:grid;gap:10px">{btns}</div>'
            f'<div class="win"><span class="zz">{icon("star")}</span><span>صح عليك! الأبعد لليسار هو الأصغر</span></div>'
            f'<div class="cta">التالي</div></div></div>')
src=src.replace('{{PHONE_L}}',phone(False)).replace('{{PHONE_D}}',phone(True))
src=src.replace('{{ICONS_JSON}}',json.dumps({k:icon(k) for k in ICONS},ensure_ascii=False)).replace('{{LABELS_JSON}}',json.dumps(LABELS,ensure_ascii=False))
src=src.replace('{{ILLUSTRATION}}',open(os.path.join(H,'illustration-sample.svg')).read())
src=src.replace('{{CODE}}',html.escape(open(os.path.join(H,'flutter-snippet.dart')).read()))
src=src.replace('class="ltr"','class="ltr" dir="ltr"')
open(os.path.join(R,'style-guide.html'),'w').write(src); print('built',len(src)//1024,'KB')
