import math, sys, cairosvg, os
sys.path.insert(0, os.path.dirname(__file__))
from shape import text_path
F=os.environ.get('FONTS_DIR','/tmp/logo/fonts')+'/'
OUT=sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(__file__),'..','options')
os.makedirs(OUT,exist_ok=True)
# palette
TEAL='#25A398'; TEAL_D='#1B8178'; TEAL_L='#5FD3C6'; INK='#0F3D3A'; MINT='#E8F6F3'
AMBER='#FFB020'; WHITE='#FFFFFF'; DARK='#0E1E1D'; DARK_T='#E6F4F1'

def ell(cx,cy,rx,ry,t):
    t=math.radians(t); return cx+rx*math.cos(t), cy+ry*math.sin(t)
def arc(cx,cy,rx,ry,t1,t2):
    x1,y1=ell(cx,cy,rx,ry,t1); x2,y2=ell(cx,cy,rx,ry,t2)
    large=1 if (t2-t1)%360>180 else 0
    return f'M{x1:.1f} {y1:.1f} A{rx} {ry} 0 {large} 1 {x2:.1f} {y2:.1f}'
def star(cx,cy,R,r,n=5,rot=-90):
    pts=[]
    for i in range(2*n):
        a=math.radians(rot+i*180/n); rr=R if i%2==0 else r
        pts.append(f'{cx+rr*math.cos(a):.1f},{cy+rr*math.sin(a):.1f}')
    return 'M'+' L'.join(pts)+'Z'
def sparkle(cx,cy,R):
    w=R*0.28
    return (f'M{cx} {cy-R} Q{cx+w*0.35} {cy-w*0.35} {cx+R} {cy} Q{cx+w*0.35} {cy+w*0.35} {cx} {cy+R} '
            f'Q{cx-w*0.35} {cy+w*0.35} {cx-R} {cy} Q{cx-w*0.35} {cy-w*0.35} {cx} {cy-R}Z')

def bg_teal(id):
    return (f'<defs><linearGradient id="g{id}" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="#2DB5A9"/><stop offset="1" stop-color="{TEAL_D}"/></linearGradient></defs>'
            f'<rect width="1024" height="1024" rx="232" fill="url(#g{id})"/>')

# ---- marks (drawn on 1024 canvas). each returns (bg, fg) so we can do adaptive layers
def mark_A(dark=False):
    """صفر يصير صح: حلقة الصفر مفتوحة، يطلع منها علامة صح"""
    fg=(f'<path d="{arc(500,512,215,265,2,292)}" fill="none" stroke="{WHITE}" stroke-width="96" stroke-linecap="round"/>'
        f'<path d="M405 515 L495 605 L770 285" fill="none" stroke="{AMBER}" stroke-width="96" stroke-linecap="round" stroke-linejoin="round"/>')
    return bg_teal('A'), fg
def mark_B(dark=False):
    """يساوي صح: علامة = خطها الثاني ينتهي بعلامة صح"""
    fg=(f'<path d="M300 400 H724" stroke="{WHITE}" stroke-width="100" stroke-linecap="round"/>'
        f'<path d="M300 610 H520 L600 690 L760 470" fill="none" stroke="{AMBER}" stroke-width="100" stroke-linecap="round" stroke-linejoin="round"/>')
    return bg_teal('B'), fg
def mark_C(dark=False):
    """خطوة بخطوة: درج يبدأ من الصفر العربي (٠) ويوصل للنجمة"""
    stairs='M770 780 L770 650 L630 650 L630 520 L490 520 L490 390 L300 390 L300 780 Z'
    fg=(f'<g transform="translate(-22 40)"><path d="{stairs}" fill="{WHITE}" stroke="{WHITE}" stroke-width="44" stroke-linejoin="round"/>'
        f'<path d="M700 690 L736 726 L700 762 L664 726Z" fill="{TEAL_D}"/>'
        f'<path d="{star(395,250,118,52)}" fill="{AMBER}" stroke="{AMBER}" stroke-width="28" stroke-linejoin="round"/></g>')
    return bg_teal('C'), fg
def mark_D(dark=False):
    """صفّور نفسه: الصفر بعيون وابتسامة"""
    bg=f'<rect width="1024" height="1024" rx="232" fill="{"#123331" if dark else MINT}"/>'
    ring=TEAL_L if dark else TEAL
    face= DARK_T if dark else INK
    fg=(f'<ellipse cx="512" cy="530" rx="215" ry="262" fill="none" stroke="{ring}" stroke-width="104"/>'
        f'<circle cx="452" cy="488" r="38" fill="{face}"/><circle cx="572" cy="488" r="38" fill="{face}"/>'
        f'<circle cx="465" cy="474" r="12" fill="{WHITE}"/><circle cx="585" cy="474" r="12" fill="{WHITE}"/>'
        f'<path d="M448 584 Q512 650 576 584" fill="none" stroke="{face}" stroke-width="28" stroke-linecap="round"/>'
        f'<path d="{sparkle(770,268,80)}" fill="{AMBER}"/><path d="{sparkle(838,384,34)}" fill="{AMBER}"/>')
    return bg, fg

CONCEPTS={
 'A':dict(mark=mark_A,font='readex-pro-arabic-700-normal',name='صفر يصير صح'),
 'B':dict(mark=mark_B,font='alexandria-arabic-800-normal',name='يساوي صح'),
 'C':dict(mark=mark_C,font='tajawal-arabic-800-normal',name='خطوة بخطوة'),
 'D':dict(mark=mark_D,font='baloo-bhaijaan-2-arabic-800-normal',name='صفّور'),
}
def svg(w,h,body,title=''):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}"><title>{title}</title>{body}</svg>\n'

def icon(k,dark=False):
    bg,fg=CONCEPTS[k]['mark'](dark)
    if dark and k!='D':
        bg='<rect width="1024" height="1024" rx="232" fill="#123331"/>'; fg=fg.replace(WHITE,TEAL_L)
    return bg+fg
def wordmark(k,x_right,base,size,dark):
    f=F+CONCEPTS[k]['font']+'.woff2'
    c1= DARK_T if dark else INK; c2= TEAL_L if dark else TEAL
    d1,w1=text_path(f,'احسبها',size,x_right,base,anchor='end')
    gap=size*0.26
    d2,w2=text_path(f,'صح',size,x_right-w1-gap,base,anchor='end')
    return f'<path d="{d1}" fill="{c1}"/><path d="{d2}" fill="{c2}"/>', w1+gap+w2
def lockup(k,dark):
    # RTL: الأيقونة يمين، الاسم يسار
    S=300; pad=60; size=170; base=300
    wm,ww=wordmark(k,0,0,size,dark)  # measure
    W=int(pad+ww+50+S+pad); H=420
    body=f'<rect width="{W}" height="{H}" fill="{DARK if dark else WHITE}"/>' if True else ''
    body+=f'<g transform="translate({W-pad-S},{(H-S)/2}) scale({S/1024})">{icon(k,dark)}</g>'
    wm,_=wordmark(k,W-pad-S-50,base,size,dark)
    return svg(W,H,body+wm,f'احسبها صح — {CONCEPTS[k]["name"]}')

for k in CONCEPTS:
    d=f'{OUT}/option-{k}'; os.makedirs(d,exist_ok=True)
    open(f'{d}/icon.svg','w').write(svg(1024,1024,icon(k),'احسبها صح — أيقونة'))
    open(f'{d}/icon-dark.svg','w').write(svg(1024,1024,icon(k,True),'احسبها صح — أيقونة داكنة'))
    open(f'{d}/lockup-light.svg','w').write(lockup(k,False))
    open(f'{d}/lockup-dark.svg','w').write(lockup(k,True))
    for n in ['icon','icon-dark']:
        for s in (512,1024): cairosvg.svg2png(url=f'{d}/{n}.svg',write_to=f'{d}/{n}-{s}.png',output_width=s,output_height=s)
    for n in ['lockup-light','lockup-dark']:
        cairosvg.svg2png(url=f'{d}/{n}.svg',write_to=f'{d}/{n}.png',scale=1.5)
print('done')
