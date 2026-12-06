"""يولّد أيقونات الهوية والأنماط (SVG). تشغيل: python3 src/gen_assets.py"""
import os, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
ICONS = {
 'home':      '<path d="M4 10.5 12 4l8 6.5V18.5a1.5 1.5 0 0 1-1.5 1.5H15v-5H9v5H5.5A1.5 1.5 0 0 1 4 18.5Z"/>',
 'map':       '<circle cx="5" cy="19" r="2"/><path d="M7 19h5a3.5 3.5 0 0 0 0-7h-1a3.5 3.5 0 0 1 0-7h6"/><circle cx="19" cy="5" r="2"/>',
 'lesson':    '<path d="M12 6.5C10 5 7 4.5 4 5v13.5c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5Z"/><path d="M12 6.5V20"/>',
 'practice':  '<path d="M4 20l1-5L15.5 4.5a2 2 0 0 1 2.8 0l1.2 1.2a2 2 0 0 1 0 2.8L9 19Z"/><path d="M13.5 6.5l4 4"/>',
 'quiz':      '<rect x="5" y="4.5" width="14" height="16" rx="2.5"/><path d="M9.5 3h5v3h-5z"/><path d="M9 13l2 2 4-4"/>',
 'stats':     '<rect x="4" y="12" width="4" height="8" rx="1.5"/><rect x="10" y="7" width="4" height="13" rx="1.5"/><rect x="16" y="4" width="4" height="16" rx="1.5"/>',
 'assistant': '<rect x="4.5" y="8" width="15" height="11" rx="3.5"/><path d="M12 8V5.5"/><circle cx="12" cy="4.2" r="1.3"/><circle cx="9.5" cy="13.5" r="1" fill="currentColor" stroke="none"/><circle cx="14.5" cy="13.5" r="1" fill="currentColor" stroke="none"/><path d="M2.5 12.5V15M21.5 12.5V15"/>',
 'settings':  '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
 'streak':    '<path d="M12 21c-3.9 0-6.5-2.6-6.5-6.2 0-3.3 2.4-5 3.6-7.6.4 1.6 1.3 2.6 2.4 3 .2-3 1.4-5.5 3.6-7.2-.3 3 3.4 5.2 3.4 9.6 0 4.1-2.6 8.4-6.5 8.4Z"/>',
 'lock':      '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5v-3a4 4 0 0 1 8 0v3"/>',
 'correct':   '<circle cx="12" cy="12" r="9"/><path d="M8 12.3l2.7 2.7L16 9.5"/>',
 'wrong':     '<circle cx="12" cy="12" r="9"/><path d="M9.2 9.2l5.6 5.6M14.8 9.2l-5.6 5.6"/>',
 'hint':      '<path d="M9.5 18h5M10.5 21h3"/><path d="M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3Z"/>',
 'star':      '<path d="M12 3.8l2.5 5.1 5.6.8-4 4 .9 5.6-5-2.7-5 2.7.9-5.6-4-4 5.6-.8Z"/>',
 'back':      '<path d="M5 12h14M13 6l6 6-6 6"/>',
 'sound':     '<path d="M4 9.5h3l5-4v13l-5-4H4Z"/><path d="M16 9a4 4 0 0 1 0 6M18.5 6.5a7.5 7.5 0 0 1 0 11"/>',
 'moon':      '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5Z"/>',
 'bell':      '<path d="M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15Z"/><path d="M10 21h4"/>',
 'report':    '<path d="M5 21V4"/><path d="M5 4.5h11l-2 4 2 4H5"/>',
 'backup':    '<path d="M7 18a4.5 4.5 0 0 1-.5-9 6 6 0 0 1 11.5 1.5A3.75 3.75 0 0 1 17.5 18"/><path d="M12 19v-7M9.5 14.5 12 12l2.5 2.5"/>',
 'key':       '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M17 6l2.5 2.5M14.5 8.5l2 2"/>',
 'offline':   '<path d="M4 9.5a12 12 0 0 1 16 0M7 13a7.5 7.5 0 0 1 10 0M10 16.5a3 3 0 0 1 4 0"/><path d="M4 4l16 16"/>',
}
LABELS = {'home':'الرئيسية','map':'خريطة الدروس','lesson':'الدرس','practice':'التمارين','quiz':'الاختبار','stats':'الإحصائيات','assistant':'المساعد (معيار)','settings':'الإعدادات','streak':'السلسلة','lock':'مقفل','correct':'صح','wrong':'خطأ','hint':'تلميح','star':'نجمة/إنجاز','back':'رجوع (RTL)','sound':'الأصوات','moon':'الوضع الليلي','bell':'التذكير','report':'بلّغ عن خطأ','backup':'نسخة احتياطية','key':'مفتاح Gemini','offline':'بدون إنترنت'}

def icon_svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" '
            'stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>\n')

# ---------- patterns (single colour = currentColor-like black; tint at runtime) ----------
def plus(x,y,s):  return f'<path d="M{x-s} {y}h{2*s}M{x} {y-s}v{2*s}"/>'
def minus(x,y,s): return f'<path d="M{x-s} {y}h{2*s}"/>'
def times(x,y,s): d=s*0.75; return f'<path d="M{x-d} {y-d}l{2*d} {2*d}M{x+d} {y-d}l{-2*d} {2*d}"/>'
def divide(x,y,s):return f'<path d="M{x-s} {y}h{2*s}"/><circle cx="{x}" cy="{y-s*0.75}" r="1.4" fill="#000" stroke="none"/><circle cx="{x}" cy="{y+s*0.75}" r="1.4" fill="#000" stroke="none"/>'
def equals(x,y,s):return f'<path d="M{x-s} {y-s*0.4}h{2*s}M{x-s} {y+s*0.4}h{2*s}"/>'
def zero(x,y,s):
    return f'<ellipse cx="{x}" cy="{y}" rx="{s*0.7:.1f}" ry="{s:.1f}"/>'
def zero_open(x,y,s):
    rx, ry = s*0.75, s
    a1, a2 = math.radians(10), math.radians(300)
    x1,y1 = x+rx*math.cos(a1), y+ry*math.sin(a1); x2,y2 = x+rx*math.cos(a2), y+ry*math.sin(a2)
    return f'<path d="M{x1:.1f} {y1:.1f}A{rx} {ry} 0 1 1 {x2:.1f} {y2:.1f}"/>'
def pct(x,y,s):  return f'<path d="M{x+s*.8} {y-s*.8}L{x-s*.8} {y+s*.8}"/><circle cx="{x-s*.55}" cy="{y-s*.55}" r="{s*.28}"/><circle cx="{x+s*.55}" cy="{y+s*.55}" r="{s*.28}"/>'

def tile(w, body, sw=2.5):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {w}" width="{w}" height="{w}" fill="none" '
            f'stroke="#000" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{body}</svg>\n')

def symbols():
    items = [(plus,24,22,8),(zero,78,30,9),(times,132,20,8),(divide,52,76,8),(equals,108,70,8),(minus,148,96,7),
             (pct,20,124,8),(plus,80,128,7),(times,128,140,7),(zero,34,168-14,0)]  # last one ignored if r=0
    body=''.join(f(x,y,s) for f,x,y,s in items if s)
    return tile(160, body)

def grid():
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">'
            '<path d="M0 .5H24M.5 0V24" stroke="#000" stroke-width="1" fill="none"/></svg>\n')
def dots():
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 20 20" width="20" height="20">'
            '<circle cx="10" cy="10" r="1.4" fill="#000"/></svg>\n')
def zero_rings():
    # open zero arcs from the logo, at varying sizes, plus small check marks; two "inks": teal (#25A398) & amber (#FFB020)
    def ring(cx,cy,r,rot,col,sw):
        rx, ry = r*0.81, r
        a1, a2 = math.radians(2), math.radians(292)
        x1,y1 = cx+rx*math.cos(a1), cy+ry*math.sin(a1); x2,y2 = cx+rx*math.cos(a2), cy+ry*math.sin(a2)
        return f'<path transform="rotate({rot} {cx} {cy})" d="M{x1:.1f} {y1:.1f}A{rx} {ry} 0 1 1 {x2:.1f} {y2:.1f}" stroke="{col}" stroke-width="{sw}"/>'
    def chk(x,y,s,col,sw): return f'<path d="M{x-s} {y}l{s*.8} {s*.8}l{s*1.6} {-s*1.8}" stroke="{col}" stroke-width="{sw}"/>'
    T,A='#25A398','#FFB020'
    body = (ring(60,62,34,-15,T,9)+ring(178,46,18,20,A,6)+ring(170,170,40,35,T,10)+ring(54,186,16,-40,A,6)+
            chk(118,112,10,A,6)+chk(212,118,6,T,4)+chk(22,120,6,T,4)+chk(118,214,7,A,5))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 240" width="240" height="240" fill="none" '
            f'stroke-linecap="round" stroke-linejoin="round">{body}</svg>\n')

def confetti():
    T,A,M='#25A398','#FFB020','#8FD9CF'
    shapes=[(plus,20,20,8,A),(times,60,20,8,T),(equals,100,20,8,M),(divide,140,20,8,A),(zero,180,20,9,T),
            ('chk',220,20,8,A)]
    out=''
    for f,x,y,s,c in shapes:
        if f=='chk': out+=f'<g stroke="{c}"><path d="M{x-s} {y}l{s*.8} {s*.8}l{s*1.6} {-s*1.8}"/></g>'
        else: out+=f'<g stroke="{c}">'+f(x,y,s).replace('#000',c)+'</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 40" width="240" height="40" fill="none" '
            f'stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round">{out}</svg>\n')

if __name__=='__main__':
    for n,b in ICONS.items():
        open(os.path.join(ROOT,'icons',n+'.svg'),'w').write(icon_svg(b))
    P=os.path.join(ROOT,'patterns')
    open(os.path.join(P,'symbols.svg'),'w').write(symbols())
    open(os.path.join(P,'grid.svg'),'w').write(grid())
    open(os.path.join(P,'dots.svg'),'w').write(dots())
    open(os.path.join(P,'zero-rings.svg'),'w').write(zero_rings())
    open(os.path.join(P,'confetti-shapes.svg'),'w').write(confetti())
    print(len(ICONS),'icons; patterns ok')

def export_png_tiles():
    """PNG @3x لاستخدامها في Flutter كـ DecorationImage(repeat) — symbols تتلوّن بـ ColorFilter(srcIn)"""
    import cairosvg
    P=os.path.join(ROOT,'patterns'); out=os.path.join(P,'png'); os.makedirs(out,exist_ok=True)
    for n in ['symbols','zero-rings','dots','grid']:
        cairosvg.svg2png(url=os.path.join(P,n+'.svg'), write_to=os.path.join(out,f'{n}@3x.png'), scale=3)

if __name__=='__main__':
    export_png_tiles()
