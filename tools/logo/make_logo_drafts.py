#!/usr/bin/env python3
"""Rush of Power v0.3.1 - three Cold War retro logo drafts, drawn as SVG.

  python3 tools/logo/make_logo_drafts.py        (needs fontTools)

Writes docs/logo/drafts/1-radar.svg, 2-ladder.svg and 3-gauge.svg (1600 x 900 cards).
Lettering is either a hand-built vector stroke alphabet (draft 1) or glyph outlines
converted to paths from open-licence fonts (Inter, SIL OFL; JetBrains Mono,
Apache 2.0), so the SVGs need no fonts to display.
"""
import math
import pathlib

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "logo" / "drafts"
INTER_BLACK = "/usr/share/fonts/opentype/inter/InterDisplay-Black.otf"
MONO_XB = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-ExtraBold.ttf"
MONO_B = "/usr/share/fonts/truetype/jetbrains-mono/JetBrainsMono-Bold.ttf"

_fonts = {}


def text_path(font_file, text, x, y, size, tracking=0.0, sx=1.0):
    """Outline path of `text` with its baseline at (x, y). Returns (d, width)."""
    if font_file not in _fonts:
        f = TTFont(font_file)
        _fonts[font_file] = (f, f.getGlyphSet(), f.getBestCmap(), f["head"].unitsPerEm)
    f, gs, cmap, upm = _fonts[font_file]
    s = size / upm
    pen_x = 0.0
    parts = []
    for ch in text:
        g = cmap.get(ord(ch))
        if g is None:
            continue
        sp = SVGPathPen(gs)
        tp = TransformPen(sp, (s * sx, 0, 0, -s, x + pen_x, y))
        gs[g].draw(tp)
        parts.append(sp.getCommands())
        pen_x += gs[g].width * s * sx + tracking
    return " ".join(p for p in parts if p), pen_x - tracking


# --- draft 1: a vector stroke alphabet, as on a radar console ----------------------
STROKES = {   # cap height 100, y down; (path, advance)
    "R": ("M0,100 L0,0 L38,0 A25,25 0 0 1 38,50 L0,50 M28,50 L60,100", 62),
    "U": ("M0,0 L0,68 A30,32 0 0 0 60,68 L60,0", 60),
    "S": ("M58,16 C52,5 42,0 30,0 C14,0 3,9 3,25 C3,42 17,46 30,49 C46,53 60,58 60,75 C60,91 47,100 30,100 C16,100 5,94 0,83", 61),
    "H": ("M0,0 L0,100 M60,0 L60,100 M0,50 L60,50", 60),
    "O": ("M33,0 A33,50 0 0 1 33,100 A33,50 0 0 1 33,0 Z", 66),
    "F": ("M0,100 L0,0 L56,0 M0,48 L42,48", 56),
    "P": ("M0,100 L0,0 L38,0 A26,26 0 0 1 38,52 L0,52", 64),
    "W": ("M0,0 L18,100 L41,28 L64,100 L82,0", 82),
    "E": ("M56,0 L0,0 L0,100 L56,100 M0,48 L44,48", 56),
    " ": ("", 34),
}


def stroke_word(text, x, y_top, scale, gap=26, width=10):
    """Stroke paths for text (stroke width in pixels); returns (svg, width)."""
    out = []
    pen = 0.0
    for ch in text:
        d, adv = STROKES[ch]
        if d:
            out.append('<path transform="translate(%.1f %.1f) scale(%.3f)" d="%s" vector-effect="non-scaling-stroke" stroke-width="%.1f"/>' % (
                x + pen, y_top, scale, d, width))
        pen += (adv + gap) * scale
    return "\n".join(out), pen - gap * scale


def radar() -> str:
    W, H = 1600, 900
    cx, cy, r = 430, 450, 330
    g = []
    g.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">' % (W, H, W, H))
    g.append("""<defs>
<radialGradient id="bg" cx="40%%" cy="50%%" r="75%%"><stop offset="0" stop-color="#0b2416"/><stop offset="0.6" stop-color="#05130b"/><stop offset="1" stop-color="#010604"/></radialGradient>
<pattern id="scan" width="4" height="4" patternUnits="userSpaceOnUse"><rect width="4" height="1.4" fill="#000" opacity="0.35"/></pattern>
<filter id="glow" x="-20%%" y="-20%%" width="140%%" height="140%%"><feGaussianBlur stdDeviation="5" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="soft"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<clipPath id="scope"><circle cx="%d" cy="%d" r="%d"/></clipPath>
</defs>""" % (cx, cy, r))
    g.append('<rect width="%d" height="%d" fill="url(#bg)"/>' % (W, H))
    green = "#62ff95"
    # the scope: range rings, cross hairs, a wireframe globe
    sc = ['<g fill="none" stroke="%s" filter="url(#soft)">' % green]
    sc.append('<circle cx="%d" cy="%d" r="%d" stroke-width="5"/>' % (cx, cy, r))
    for k in (1, 2):
        sc.append('<circle cx="%d" cy="%d" r="%d" stroke-width="1.6" opacity="0.45"/>' % (cx, cy, r * k / 3))
    for a in range(0, 360, 10):
        rad = math.radians(a)
        l = 18 if a % 30 == 0 else 9
        sc.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke-width="2" opacity="0.8"/>' % (
            cx + (r - l) * math.cos(rad), cy + (r - l) * math.sin(rad), cx + r * math.cos(rad), cy + r * math.sin(rad)))
    sc.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke-width="1.4" opacity="0.4"/>' % (cx - r, cy, cx + r, cy))
    sc.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke-width="1.4" opacity="0.4"/>' % (cx, cy - r, cx, cy + r))
    gr = 250
    sc.append('<circle cx="%d" cy="%d" r="%d" stroke-width="3.2"/>' % (cx, cy, gr))
    for k in range(1, 6):
        rx = gr * math.cos(math.radians(k * 30))
        sc.append('<ellipse cx="%d" cy="%d" rx="%.1f" ry="%d" stroke-width="2" opacity="0.75"/>' % (cx, cy, rx, gr))
    for lat in (-60, -30, 0, 30, 60):
        yy = cy - gr * math.sin(math.radians(lat))
        hw = gr * math.cos(math.radians(lat))
        sc.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke-width="2" opacity="0.75"/>' % (cx - hw, yy, cx + hw, yy))
    sc.append("</g>")
    g.extend(sc)
    # the sweep: a fading wedge
    sw = ['<g clip-path="url(#scope)">']
    start = -38
    for k in range(26):
        a0 = math.radians(start - k * 2.4)
        a1 = math.radians(start - (k + 1) * 2.4)
        sw.append('<path d="M%d,%d L%.1f,%.1f A%d,%d 0 0 0 %.1f,%.1f Z" fill="%s" opacity="%.3f"/>' % (
            cx, cy, cx + r * math.cos(a0), cy + r * math.sin(a0), r, r, cx + r * math.cos(a1), cy + r * math.sin(a1), green, 0.30 * (1 - k / 26) ** 1.6))
    a0 = math.radians(start)
    sw.append('<line x1="%d" y1="%d" x2="%.1f" y2="%.1f" stroke="#c9ffd9" stroke-width="3.5" filter="url(#glow)"/>' % (cx, cy, cx + r * math.cos(a0), cy + r * math.sin(a0)))
    sw.append("</g>")
    g.extend(sw)
    # three blips: the powers
    for (bx, by, col) in ((cx - 150, cy - 70, "#7fb2ff"), (cx + 160, cy - 40, "#ff6a5c"), (cx + 60, cy - 175, "#d39bff")):
        g.append('<circle cx="%d" cy="%d" r="11" fill="%s" filter="url(#glow)"/>' % (bx, by, col))
        g.append('<circle cx="%d" cy="%d" r="24" fill="none" stroke="%s" stroke-width="2" opacity="0.6"/>' % (bx, by, col))
    # the wordmark in the stroke alphabet
    w1, rw = stroke_word("RUSH", 850, 190, 2.0, width=17)
    w2, ow = stroke_word("OF POWER", 850, 445, 0.96, gap=26 + (2.0 * 321 - 0.96 * 642) / 0.96 / 7, width=10)
    g.append('<g fill="none" stroke="%s" stroke-linecap="round" stroke-linejoin="round" filter="url(#glow)">%s\n%s</g>' % (green, w1, w2))
    tag, tw = text_path(MONO_B, "GEOPOLITICS ON THE BRINK / 2026", 0, 0, 26, tracking=2)
    g.append('<path transform="translate(850 640) scale(%.3f 1)" d="%s" fill="%s" opacity="0.8" filter="url(#soft)"/>' % (rw / tw, tag, green))
    g.append('<rect x="850" y="585" width="%.0f" height="4" fill="%s" opacity="0.6"/>' % (rw, green))
    g.append('<rect width="%d" height="%d" fill="url(#scan)"/>' % (W, H))
    g.append("</svg>")
    return "\n".join(g)


def ladder() -> str:
    W, H = 1600, 900
    ink, red, paper = "#1b1814", "#b3261e", "#efe4c8"
    g = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">' % (W, H, W, H)]
    g.append("""<defs>
<pattern id="dots" width="9" height="9" patternUnits="userSpaceOnUse"><circle cx="4.5" cy="4.5" r="1.3" fill="%s" opacity="0.10"/></pattern>
<radialGradient id="fade" cx="20%%" cy="95%%" r="90%%"><stop offset="0" stop-color="%s" stop-opacity="0.22"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>
</defs>""" % (ink, red, red))
    g.append('<rect width="%d" height="%d" fill="%s"/>' % (W, H, paper))
    # sunburst rays from the foot of the ladder
    ox, oy = 150, 860
    for k in range(14):
        a0 = math.radians(-90 - 70 + k * 10)
        a1 = math.radians(-90 - 70 + k * 10 + 5)
        R = 1900
        g.append('<path d="M%d,%d L%.0f,%.0f L%.0f,%.0f Z" fill="url(#fade)"/>' % (ox, oy, ox + R * math.cos(a0), oy + R * math.sin(a0), ox + R * math.cos(a1), oy + R * math.sin(a1)))
    g.append('<rect width="%d" height="%d" fill="url(#dots)"/>' % (W, H))
    # the escalation ladder: six rising steps, the last one red
    base = 760
    for k in range(6):
        h = 90 + k * 82
        x = 110 + k * 66
        col = red if k == 5 else ink
        g.append('<rect x="%d" y="%d" width="50" height="%d" fill="%s"/>' % (x, base - h, h, col))
        num, nw = text_path(MONO_XB, str(k + 1), 0, 0, 30)
        g.append('<path transform="translate(%.1f %d)" d="%s" fill="%s"/>' % (x + 25 - nw / 2, base + 42, num, ink))
    # warning chevrons on the top step
    g.append('<path d="M440,%d l25,-26 l25,26 z" fill="%s"/>' % (base - 90 - 5 * 82 - 18, red))
    # the wordmark: heavy condensed, with a stencil cut
    rush, rw = text_path(INTER_BLACK, "RUSH", 600, 430, 300, tracking=-4, sx=0.82)
    g.append('<path d="%s" fill="%s"/>' % (rush, ink))
    # "OF POWER" reversed out of a red bar
    bar_y = 470
    ofp, ow = text_path(INTER_BLACK, "OF POWER", 0, 0, 132, tracking=2, sx=0.86)
    bw = max(ow, rw) + 60
    g.append('<rect x="590" y="%d" width="%.0f" height="160" fill="%s"/>' % (bar_y, bw, red))
    g.append('<path transform="translate(620 %d)" d="%s" fill="%s"/>' % (bar_y + 128, ofp, paper))
    tag, tw = text_path(MONO_XB, "GEOPOLITICS ON THE BRINK", 0, 0, 34, tracking=6)
    g.append('<path transform="translate(600 712)" d="%s" fill="%s"/>' % (tag, ink))
    g.append('<rect x="600" y="736" width="%.0f" height="6" fill="%s"/>' % (tw, ink))
    g.append("</svg>")
    return "\n".join(g)


def gauge() -> str:
    W, H = 1600, 900
    olive, plate, cream, red, amber = "#2c3222", "#3b4330", "#ece5cf", "#d8392b", "#e2a13a"
    g = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">' % (W, H, W, H)]
    g.append("""<defs>
<linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a5340"/><stop offset="1" stop-color="#2e3525"/></linearGradient>
<radialGradient id="face" cx="45%" cy="35%" r="70%"><stop offset="0" stop-color="#26271f"/><stop offset="1" stop-color="#0d0e0a"/></radialGradient>
<filter id="engrave"><feOffset dx="0" dy="3" in="SourceAlpha" result="o"/><feFlood flood-color="#000" flood-opacity="0.55"/><feComposite in2="o" operator="in" result="s"/><feMerge><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<pattern id="brush" width="6" height="900" patternUnits="userSpaceOnUse"><rect width="1" height="900" fill="#fff" opacity="0.025"/></pattern>
</defs>""")
    g.append('<rect width="%d" height="%d" fill="%s"/>' % (W, H, olive))
    g.append('<rect x="70" y="80" width="1460" height="740" rx="28" fill="url(#plate)" stroke="#1a1e14" stroke-width="6"/>')
    g.append('<rect x="70" y="80" width="1460" height="740" rx="28" fill="url(#brush)"/>')
    for (sx, sy) in ((115, 125), (1485, 125), (115, 775), (1485, 775)):
        g.append('<circle cx="%d" cy="%d" r="15" fill="#20251a" stroke="#5b6550" stroke-width="3"/>' % (sx, sy))
        g.append('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="#5b6550" stroke-width="3"/>' % (sx - 9, sy - 5, sx + 9, sy + 5))
    # top line
    top, tw = text_path(MONO_XB, "RUSH OF", 0, 0, 120, tracking=18)
    g.append('<path transform="translate(%.0f 300)" d="%s" fill="%s" filter="url(#engrave)"/>' % (800 - tw / 2, top, cream))
    # P [dial] W E R
    size = 300
    p_d, pw = text_path(MONO_XB, "P", 0, 0, size)
    wer_d, ww = text_path(MONO_XB, "WER", 0, 0, size, tracking=6)
    dial_r = 118
    total = pw + 36 + dial_r * 2 + 30 + ww
    x0 = 800 - total / 2
    base = 640
    g.append('<path transform="translate(%.0f %d)" d="%s" fill="%s" filter="url(#engrave)"/>' % (x0, base, p_d, cream))
    dcx = x0 + pw + 36 + dial_r
    dcy = base - 105
    g.append('<circle cx="%.0f" cy="%d" r="%d" fill="#15170f" stroke="%s" stroke-width="12"/>' % (dcx, dcy, dial_r + 6, cream))
    g.append('<circle cx="%.0f" cy="%d" r="%d" fill="url(#face)"/>' % (dcx, dcy, dial_r - 2))
    # gauge arc from 150 deg to 390 deg (240 deg sweep), red zone at the top end
    def pt(rr, deg):
        a = math.radians(deg)
        return dcx + rr * math.cos(a), dcy + rr * math.sin(a)
    a_start, a_end = 150, 390
    zone = 330
    x1, y1 = pt(dial_r - 20, zone)
    x2, y2 = pt(dial_r - 20, a_end)
    g.append('<path d="M%.1f,%.1f A%d,%d 0 0 1 %.1f,%.1f" fill="none" stroke="%s" stroke-width="16"/>' % (x1, y1, dial_r - 20, dial_r - 20, x2, y2, red))
    x1, y1 = pt(dial_r - 20, 285)
    x2, y2 = pt(dial_r - 20, zone)
    g.append('<path d="M%.1f,%.1f A%d,%d 0 0 1 %.1f,%.1f" fill="none" stroke="%s" stroke-width="16"/>' % (x1, y1, dial_r - 20, dial_r - 20, x2, y2, amber))
    for k in range(25):
        deg = a_start + k * (a_end - a_start) / 24
        long = k % 4 == 0
        xa, ya = pt(dial_r - (34 if long else 26), deg)
        xb, yb = pt(dial_r - 12, deg)
        g.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%d"/>' % (xa, ya, xb, yb, cream, 5 if long else 2.5))
    lab, lw = text_path(MONO_B, "TENSION", 0, 0, 17, tracking=3)
    g.append('<path transform="translate(%.1f %d)" d="%s" fill="%s" opacity="0.85"/>' % (dcx - lw / 2, dcy + 62, lab, cream))
    nx, ny = pt(dial_r - 30, 362)
    g.append('<line x1="%.1f" y1="%d" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="8" stroke-linecap="round"/>' % (dcx, dcy, nx, ny, red))
    g.append('<circle cx="%.0f" cy="%d" r="15" fill="%s" stroke="#15170f" stroke-width="4"/>' % (dcx, dcy, cream))
    g.append('<path transform="translate(%.0f %d)" d="%s" fill="%s" filter="url(#engrave)"/>' % (dcx + dial_r + 30, base, wer_d, cream))
    tag, tagw = text_path(MONO_B, "GEOPOLITICS ON THE BRINK  -  2026", 0, 0, 30, tracking=5)
    g.append('<rect x="%.0f" y="696" width="%.0f" height="50" rx="6" fill="#1d2116" stroke="#59634c" stroke-width="2"/>' % (800 - tagw / 2 - 26, tagw + 52))
    g.append('<path transform="translate(%.0f 732)" d="%s" fill="%s"/>' % (800 - tagw / 2, tag, amber))
    g.append("</svg>")
    return "\n".join(g)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in (("1-radar", radar), ("2-ladder", ladder), ("3-gauge", gauge)):
        (OUT / (name + ".svg")).write_text(fn())
        print("wrote", OUT / (name + ".svg"))


if __name__ == "__main__":
    main()
