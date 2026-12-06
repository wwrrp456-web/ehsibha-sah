#!/usr/bin/env python3
"""يولّد شخصيتي «احسبها صح»: صفّور ومعيار، بالحالات الأربع.

كل ملف SVG نظيف وجاهز للتحريك بـ Lottie:
- viewBox ثابت 240×240 لكل الحالات (عشان الانتقال بين الحالات ما يتنطط).
- طبقات منفصلة بأسماء ثابتة (id) مذكورة في motion.json.
- بدون تدرّجات ولا فلاتر ولا نصوص (كل شيء مسارات وأشكال).
- نقطة الارتكاز (pivot) لكل طبقة تتحرك مكتوبة في data-pivot.

التشغيل:  python3 design/characters/src/gen_characters.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "svg"

# ألوان الهوية المعتمدة (tokens.json > color.brand)
TEAL = "#25A398"
TEAL_DEEP = "#1B8178"
TEAL_NIGHT = "#5FD3C6"
AMBER = "#FFB020"
INK = "#0F3D3A"
WHITE = "#FFFFFF"
MINT = "#E8F6F3"

SW = 6      # الخط الأساسي (2.5% من 240) — نفس سماكة رسوم الهوية
SW_S = 5    # خط التفاصيل


def svg(name, title, layers):
    body = "\n".join(layers)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 240" width="240" height="240" '
        f'role="img" aria-label="{title}">\n<title>{title}</title>\n'
        f'<g id="{name}" fill="none" stroke-linecap="round" stroke-linejoin="round">\n{body}\n</g>\n</svg>\n'
    )


def g(id_, content, pivot=None, extra=""):
    p = f' data-pivot="{pivot[0]} {pivot[1]}"' if pivot else ""
    return f'<g id="{id_}"{p}{extra}>\n{content}\n</g>'


def shadow(cx=120, cy=214, rx=46):
    return g("shadow", f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="6" fill="{INK}" fill-opacity="0.12" stroke="none"/>', (cx, cy))


def sparkle(x, y, r, color):
    """نجمة رباعية صغيرة (لمعة)."""
    k = r * 0.28
    return (f'<path d="M{x} {y-r} Q{x+k} {y-k} {x+r} {y} Q{x+k} {y+k} {x} {y+r} '
            f'Q{x-k} {y+k} {x-r} {y} Q{x-k} {y-k} {x} {y-r}Z" fill="{color}" stroke="none"/>')


def plus(x, y, s, color, w=5):
    return f'<path d="M{x-s} {y}H{x+s}M{x} {y-s}V{y+s}" stroke="{color}" stroke-width="{w}"/>'


def confetti():
    """كونفيتي من رموز الهوية (+ ✓ ○ =) بالعنبري والفيروزي — للاحتفال فقط."""
    return "\n".join([
        plus(36, 52, 9, AMBER),
        f'<path d="M190 34 l8 8 l16 -18" stroke="{AMBER}" stroke-width="5.5"/>',
        f'<circle cx="208" cy="96" r="7" stroke="{TEAL}" stroke-width="5"/>',
        f'<circle cx="28" cy="118" r="5" stroke="{AMBER}" stroke-width="4.5"/>',
        f'<path d="M196 150H212M196 160H212" stroke="{TEAL}" stroke-width="4.5"/>',
        plus(58, 22, 6, TEAL, 4.5),
        sparkle(160, 20, 8, AMBER),
        sparkle(22, 176, 7, TEAL),
    ])


# ---------------------------------------------------------------- صفّور
# صفر = حلقة فيروزية (نفس حلقة الشعار) والوجه في فتحة الصفر.

def s_hand(x, y):
    return f'<circle cx="{x}" cy="{y}" r="8.5" fill="{TEAL}" stroke="{INK}" stroke-width="{SW_S}"/>'


def s_thumb_hand(x, y):
    return (f'<path d="M{x-5} {y-6}V{y-17}Q{x-5} {y-23} {x} {y-23}Q{x+5} {y-23} {x+5} {y-17}V{y-6}" '
            f'fill="{TEAL}" stroke="{INK}" stroke-width="4.5"/>' + s_hand(x, y))


def s_arm(id_, d, hand, pivot):
    return g(id_, f'<path d="{d}" stroke="{INK}" stroke-width="{SW}"/>\n{hand}', pivot)


def s_feet(lift=0, tuck=False):
    y = 198 - lift
    if tuck:
        a = f'<ellipse cx="102" cy="{y}" rx="13" ry="7" transform="rotate(-18 102 {y})" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>'
        b = f'<ellipse cx="138" cy="{y}" rx="13" ry="7" transform="rotate(18 138 {y})" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>'
    else:
        a = f'<ellipse cx="100" cy="{y}" rx="15" ry="7.5" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>'
        b = f'<ellipse cx="140" cy="{y}" rx="15" ry="7.5" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>'
    return g("feet", g("foot-right", a, (100, y)) + "\n" + g("foot-left", b, (140, y)))


def s_body():
    ring = f'<ellipse cx="120" cy="112" rx="60" ry="78" fill="{TEAL}" stroke="{INK}" stroke-width="{SW}"/>'
    shine = f'<path d="M76 84 Q82 58 102 44" stroke="{WHITE}" stroke-opacity="0.55" stroke-width="5"/>'
    hole = f'<ellipse id="face-plate" cx="120" cy="114" rx="33" ry="47" fill="{WHITE}" stroke="{INK}" stroke-width="{SW}"/>'
    return g("body", f"{ring}\n{shine}\n{hole}", (120, 190))


def s_cheeks():
    return g("cheeks",
             f'<ellipse cx="99" cy="126" rx="6" ry="3.6" fill="{TEAL}" fill-opacity="0.28" stroke="none"/>\n'
             f'<ellipse cx="141" cy="126" rx="6" ry="3.6" fill="{TEAL}" fill-opacity="0.28" stroke="none"/>')


def s_eye(id_, x, y, look=(0, 0)):
    lx, ly = look
    return g(id_,
             f'<ellipse cx="{x+lx}" cy="{y+ly}" rx="5.8" ry="7.8" fill="{INK}" stroke="none"/>\n'
             f'<circle cx="{x+lx+1.9}" cy="{y+ly-2.6}" r="2" fill="{WHITE}" stroke="none"/>', (x, y))


def s_eye_happy(id_, x, y):
    return g(id_, f'<path d="M{x-6.5} {y+3} Q{x} {y-6} {x+6.5} {y+3}" stroke="{INK}" stroke-width="{SW_S}"/>', (x, y))


def s_eyes(kind="open", look=(0, 0)):
    # التسمية من منظور الشخصية: eye-right/arm-right = يمين الشخصية = يسار المشاهد.
    if kind == "open":
        e = s_eye("eye-right", 107, 104, look) + "\n" + s_eye("eye-left", 133, 104, look)
    elif kind == "happy":
        e = s_eye_happy("eye-right", 107, 104) + "\n" + s_eye_happy("eye-left", 133, 104)
    elif kind == "wink":
        e = s_eye("eye-right", 107, 104, look) + "\n" + s_eye_happy("eye-left", 133, 104)
    return g("eyes", e, (120, 104))


def s_mouth(kind):
    if kind == "smile":
        d = f'<path d="M108 124 Q120 136 132 124" stroke="{INK}" stroke-width="{SW_S}"/>'
    elif kind == "open":
        d = (f'<path d="M107 121 Q120 141 133 121Z" fill="{INK}" stroke="{INK}" stroke-width="4"/>\n'
             f'<path d="M113 131 Q120 127 127 131 Q120 136 113 131Z" fill="{TEAL}" stroke="none"/>')
    elif kind == "big":
        d = (f'<path d="M104 119 Q120 148 136 119Z" fill="{INK}" stroke="{INK}" stroke-width="4"/>\n'
             f'<path d="M111 132 Q120 126 129 132 Q120 140 111 132Z" fill="{TEAL}" stroke="none"/>')
    elif kind == "hmm":
        d = f'<path d="M112 129 Q117 125 121 128 T130 127" stroke="{INK}" stroke-width="{SW_S}"/>'
    elif kind == "grin":
        d = f'<path d="M106 122 Q120 138 134 122" stroke="{INK}" stroke-width="{SW_S}"/>\n<path d="M104 120 L108 124M136 120 L132 124" stroke="{INK}" stroke-width="4"/>'
    return g("mouth", d, (120, 126))


def saffour(state):
    L = []
    if state == "welcome":
        L += [shadow(), s_feet(), s_body(),
              g("face", s_cheeks() + "\n" + s_eyes("open") + "\n" + s_mouth("open")),
              s_arm("arm-right", "M62 124 Q46 138 50 156", s_hand(50, 160), (62, 124)),
              s_arm("arm-left", "M178 118 Q200 102 198 78", s_hand(198, 72), (178, 118)),
              g("fx", f'<path d="M214 58 Q222 70 216 84" stroke="{TEAL}" stroke-width="4.5"/>\n'
                      f'<path d="M224 50 Q236 68 228 90" stroke="{TEAL}" stroke-width="4" stroke-opacity="0.6"/>')]
        title = "صفّور — ترحيب"
    elif state == "thinking":
        brow = f'<path d="M126 88 Q133 83 141 87" stroke="{INK}" stroke-width="4.5"/>'
        L += [shadow(), s_feet(),
              g("tilt", "\n".join([
                  s_body(),
                  g("face", s_eyes("open", (3, -4)) + "\n" + g("brow", brow, (133, 86)) + "\n" + s_mouth("hmm")),
                  s_arm("arm-right", "M62 132 Q66 176 100 172", s_hand(104, 170), (62, 132)),
                  s_arm("arm-left", "M178 124 Q194 140 190 158", s_hand(190, 162), (178, 124)),
              ]), (120, 200), ' transform="rotate(-5 120 200)"'),
              g("fx", "\n".join([
                  f'<circle id="bubble-1" cx="176" cy="66" r="4" fill="{WHITE}" stroke="{INK}" stroke-width="4"/>',
                  f'<circle id="bubble-2" cx="188" cy="48" r="6.5" fill="{WHITE}" stroke="{INK}" stroke-width="4"/>',
                  g("bubble-3",
                    f'<circle cx="208" cy="24" r="17" fill="{WHITE}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
                    f'<path d="M202 18 Q202 11 208 11 Q214 11 214 17 Q214 21 208 24 V27" stroke="{TEAL}" stroke-width="4.5"/>\n'
                    f'<circle cx="208" cy="34" r="2.6" fill="{TEAL}" stroke="none"/>', (208, 24)),
              ]))]
        title = "صفّور — تفكير"
    elif state == "celebrate":
        L += [shadow(rx=34), g("fx-back", confetti()),
              g("jump", "\n".join([
                  s_feet(lift=2, tuck=True), s_body(),
                  g("face", s_cheeks() + "\n" + s_eyes("happy") + "\n" + s_mouth("big")),
                  s_arm("arm-right", "M64 108 Q44 90 46 66", s_hand(46, 60), (64, 108)),
                  s_arm("arm-left", "M176 108 Q196 90 194 66", s_hand(194, 60), (176, 108)),
              ]), (120, 200), ' transform="translate(0 -12)"')]
        title = "صفّور — احتفال"
    elif state == "encourage":
        L += [shadow(), s_feet(), s_body(),
              g("face", s_cheeks() + "\n" + s_eyes("wink") + "\n" + s_mouth("grin")),
              s_arm("arm-right", "M62 120 Q38 134 62 150", s_hand(64, 150), (62, 120)),
              s_arm("arm-left", "M178 130 Q202 128 204 108", s_thumb_hand(204, 104), (178, 130)),
              g("fx", sparkle(224, 74, 8, TEAL) + "\n" + sparkle(212, 52, 5, TEAL) + "\n" + sparkle(186, 70, 4, TEAL))]
        title = "صفّور — تشجيع"
    return svg(f"saffour-{state}", title, L)


# ---------------------------------------------------------------- معيار
# روبوت ودود: رأس أبيض بشاشة داكنة، جسم فيروزي عليه «=» (المعيار/المساواة)، وهوائي يضوي.

def m_hand(x, y):
    return f'<circle cx="{x}" cy="{y}" r="8.5" fill="{WHITE}" stroke="{INK}" stroke-width="{SW_S}"/>'


def m_thumb_hand(x, y):
    return (f'<path d="M{x-5} {y-6}V{y-17}Q{x-5} {y-23} {x} {y-23}Q{x+5} {y-23} {x+5} {y-17}V{y-6}" '
            f'fill="{WHITE}" stroke="{INK}" stroke-width="4.5"/>' + m_hand(x, y))


def m_arm(id_, d, hand, pivot):
    return g(id_, f'<path d="{d}" stroke="{INK}" stroke-width="{SW}"/>\n{hand}', pivot)


def m_feet():
    return g("feet",
             g("foot-right", f'<rect x="92" y="198" width="22" height="13" rx="6.5" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>', (103, 204)) + "\n" +
             g("foot-left", f'<rect x="126" y="198" width="22" height="13" rx="6.5" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>', (137, 204)))


def m_torso():
    return g("torso",
             f'<rect x="110" y="132" width="20" height="14" fill="{TEAL_DEEP}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
             f'<rect x="84" y="142" width="72" height="60" rx="20" fill="{TEAL}" stroke="{INK}" stroke-width="{SW}"/>\n'
             f'<path id="chest-equals" d="M108 165H132M108 178H132" stroke="{WHITE}" stroke-width="6"/>', (120, 202))


def m_antenna(state="idle"):
    stem = f'<path d="M120 58V36" stroke="{INK}" stroke-width="{SW}"/>'
    if state == "glow":
        light = g("antenna-light",
                  f'<circle id="glow-outer" cx="120" cy="28" r="24" fill="{TEAL_NIGHT}" fill-opacity="0.18" stroke="none"/>\n'
                  f'<circle id="glow-inner" cx="120" cy="28" r="16" fill="{TEAL_NIGHT}" fill-opacity="0.35" stroke="none"/>\n'
                  f'<circle id="bulb" cx="120" cy="28" r="9" fill="{TEAL_NIGHT}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
                  f'<circle cx="117" cy="25" r="2.6" fill="{WHITE}" stroke="none"/>', (120, 28))
    elif state == "achieve":
        rays = "".join(f'<path d="M{120+14*c} {28+14*s}L{120+22*c} {28+22*s}" stroke="{AMBER}" stroke-width="4.5"/>'
                       for c, s in [(0, -1), (0.71, -0.71), (-0.71, -0.71), (1, 0), (-1, 0)])
        light = g("antenna-light",
                  f'<g id="rays">{rays}</g>\n'
                  f'<circle id="bulb" cx="120" cy="28" r="9" fill="{AMBER}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
                  f'<circle cx="117" cy="25" r="2.6" fill="{WHITE}" stroke="none"/>', (120, 28))
    else:
        light = g("antenna-light",
                  f'<circle id="bulb" cx="120" cy="28" r="9" fill="{TEAL}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
                  f'<circle cx="117" cy="25" r="2.6" fill="{WHITE}" stroke="none"/>', (120, 28))
    return g("antenna", stem + "\n" + light, (120, 58))


def m_head(eyes, mouth, antenna="idle"):
    ears = (f'<rect x="49" y="84" width="15" height="30" rx="7.5" fill="{TEAL}" stroke="{INK}" stroke-width="{SW_S}"/>\n'
            f'<rect x="176" y="84" width="15" height="30" rx="7.5" fill="{TEAL}" stroke="{INK}" stroke-width="{SW_S}"/>')
    shell = f'<rect x="62" y="56" width="116" height="84" rx="28" fill="{WHITE}" stroke="{INK}" stroke-width="{SW}"/>'
    screen = f'<rect id="screen" x="76" y="70" width="88" height="56" rx="18" fill="{INK}" stroke="none"/>'
    face = g("face", eyes + "\n" + mouth)
    return g("head", "\n".join([m_antenna(antenna), g("ears", ears), shell, screen, face]), (120, 140))


def m_eye(id_, x, y, look=(0, 0), h=18):
    lx, ly = look
    return g(id_, f'<rect x="{x-6+lx}" y="{y-h/2+ly}" width="12" height="{h}" rx="6" fill="{TEAL_NIGHT}" stroke="none"/>', (x, y))


def m_eye_happy(id_, x, y):
    return g(id_, f'<path d="M{x-7} {y+4} Q{x} {y-7} {x+7} {y+4}" stroke="{TEAL_NIGHT}" stroke-width="5"/>', (x, y))


def m_eyes(kind="open", look=(0, 0)):
    if kind == "open":
        e = m_eye("eye-right", 100, 93, look) + "\n" + m_eye("eye-left", 140, 93, look)
    elif kind == "up":
        e = m_eye("eye-right", 100, 93, look, 14) + "\n" + m_eye("eye-left", 140, 93, look, 14)
    elif kind == "happy":
        e = m_eye_happy("eye-right", 100, 93) + "\n" + m_eye_happy("eye-left", 140, 93)
    elif kind == "wink":
        e = m_eye("eye-right", 100, 93) + "\n" + m_eye_happy("eye-left", 140, 93)
    return g("eyes", e, (120, 93))


def m_mouth(kind):
    if kind == "smile":
        d = f'<path d="M109 110 Q120 118 131 110" stroke="{TEAL_NIGHT}" stroke-width="4.5"/>'
    elif kind == "open":
        d = f'<path d="M108 108 Q120 122 132 108Z" fill="{TEAL_NIGHT}" stroke="{TEAL_NIGHT}" stroke-width="3"/>'
    elif kind == "big":
        d = f'<path d="M105 106 Q120 125 135 106Z" fill="{TEAL_NIGHT}" stroke="{TEAL_NIGHT}" stroke-width="3"/>'
    elif kind == "dots":
        d = "\n".join(f'<circle id="dot-{i+1}" cx="{110+10*i}" cy="113" r="3.2" fill="{TEAL_NIGHT}" stroke="none"/>' for i in range(3))
    return g("mouth", d, (120, 112))


def meyar(state):
    L = []
    if state == "welcome":
        L += [shadow(), m_feet(), m_torso(),
              m_arm("arm-right", "M84 158 Q66 168 68 186", m_hand(68, 190), (84, 158)),
              m_arm("arm-left", "M156 154 Q188 148 198 120", m_hand(200, 114), (156, 154)),
              m_head(m_eyes("open"), m_mouth("open")),
              g("fx", f'<path d="M216 100 Q226 112 220 128" stroke="{TEAL}" stroke-width="4.5"/>\n'
                      f'<path d="M226 92 Q238 112 230 136" stroke="{TEAL}" stroke-width="4" stroke-opacity="0.6"/>')]
        title = "معيار — ترحيب"
    elif state == "thinking":
        L += [shadow(), m_feet(), m_torso(),
              m_arm("arm-left", "M156 158 Q174 168 172 186", m_hand(172, 190), (156, 158)),
              g("tilt", m_head(m_eyes("up", (4, -4)), m_mouth("dots"), "glow"), (120, 140), ' transform="rotate(4 120 140)"'),
              m_arm("arm-right", "M84 162 Q58 156 74 142", m_hand(78, 140), (84, 162))]
        title = "معيار — تفكير"
    elif state == "celebrate":
        L += [shadow(rx=34), g("fx-back", confetti()),
              g("jump", "\n".join([
                  m_feet(), m_torso(),
                  m_head(m_eyes("happy"), m_mouth("big"), "achieve"),
                  m_arm("arm-right", "M86 152 Q50 146 40 108", m_hand(38, 102), (86, 152)),
                  m_arm("arm-left", "M154 152 Q190 146 200 108", m_hand(202, 102), (154, 152)),
              ]), (120, 210), ' transform="translate(0 -10)"')]
        title = "معيار — احتفال"
    elif state == "encourage":
        L += [shadow(), m_feet(), m_torso(),
              m_arm("arm-right", "M84 158 Q66 168 68 186", m_hand(68, 190), (84, 158)),
              m_arm("arm-left", "M156 162 Q184 162 190 140", m_thumb_hand(190, 136), (156, 162)),
              m_head(m_eyes("wink"), m_mouth("smile")),
              g("fx", sparkle(214, 112, 8, TEAL) + "\n" + sparkle(206, 90, 5, TEAL) + "\n" + sparkle(222, 136, 4, TEAL))]
        title = "معيار — تشجيع"
    return svg(f"meyar-{state}", title, L)


STATES = ["welcome", "thinking", "celebrate", "encourage"]

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for st in STATES:
        (OUT / f"saffour-{st}.svg").write_text(saffour(st), encoding="utf-8")
        (OUT / f"meyar-{st}.svg").write_text(meyar(st), encoding="utf-8")
    print("wrote", len(STATES) * 2, "SVGs to", OUT)
