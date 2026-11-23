#!/usr/bin/env python3
"""Rush of Power v0.3.2 - the game's logo: the Escalation ladder (draft 2, chosen by Yiddifliddi).

  python3 tools/logo/make_logo.py            (needs fontTools; PNGs need node + Playwright)

Writes:
  docs/logo/logo-dark.svg     cream and red, for dark backgrounds (title screen, Batocera)
  docs/logo/logo-light.svg    ink and red, for light backgrounds (manual cover)
  docs/logo/icon.svg          512 x 512 square icon
  game/assets/logo/logo_dark.png          title screen (1520 x 532)
  batocera/media/RushOfPower-marquee.png  Batocera logo banner (1200 x 420)
  batocera/media/RushOfPower-thumb.png    Batocera thumbnail / icon (512 x 512)
The lettering is glyph outlines from Inter (SIL OFL) and JetBrains Mono (Apache 2.0),
so the SVGs need no fonts.
"""
import math
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from make_logo_drafts import text_path, INTER_BLACK, MONO_XB  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
INK, RED, PAPER = "#1b1814", "#b3261e", "#efe4c8"


def svg(w, h, body):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">%s</svg>\n' % (w, h, w, h, body)


def lockup(dark: bool) -> str:
    """Six rising steps (the escalation ladder, the last one red), RUSH, and OF POWER
    reversed out of a red bar, with the tagline underneath."""
    W, H = 1200, 420
    ink = PAPER if dark else INK
    body = []
    base = 405
    for k in range(6):
        h = 70 + k * 58
        body.append('<rect x="%d" y="%d" width="38" height="%d" fill="%s"/>' % (10 + k * 50, base - h, h, RED if k == 5 else ink))
    body.append('<path d="M260,%d l19,-20 l19,20 z" fill="%s"/>' % (base - 70 - 5 * 58 - 12, RED))
    rush, rw = text_path(INTER_BLACK, "RUSH", 350, 215, 230, tracking=-3, sx=0.82)
    body.append('<path d="%s" fill="%s"/>' % (rush, ink))
    ofp, ow = text_path(INTER_BLACK, "OF POWER", 0, 0, 100, tracking=2, sx=0.86)
    bw = max(ow, rw) + 44
    body.append('<rect x="342" y="240" width="%.0f" height="122" fill="%s"/>' % (bw, RED))
    body.append('<path transform="translate(364 339)" d="%s" fill="%s"/>' % (ofp, PAPER))
    tag, tw = text_path(MONO_XB, "GEOPOLITICS ON THE BRINK", 0, 0, 24, tracking=5)
    body.append('<path transform="translate(346 404) scale(%.3f 1)" d="%s" fill="%s"/>' % (min(1.0, bw / tw), tag, ink))
    return svg(W, H, "\n".join(body))


def icon() -> str:
    body = ['<rect width="512" height="512" rx="96" fill="%s"/>' % PAPER]
    for k in range(14):
        a0, a1 = math.radians(-160 + k * 10), math.radians(-155 + k * 10)
        body.append('<path d="M70,470 L%.0f,%.0f L%.0f,%.0f Z" fill="%s" opacity="0.13"/>' % (
            70 + 900 * math.cos(a0), 470 + 900 * math.sin(a0), 70 + 900 * math.cos(a1), 470 + 900 * math.sin(a1), RED))
    for k in range(6):
        h = 70 + k * 62
        body.append('<rect x="%d" y="%d" width="48" height="%d" fill="%s"/>' % (66 + k * 64, 450 - h, h, RED if k == 5 else INK))
    body.append('<path d="M386,%d l24,-26 l24,26 z" fill="%s"/>' % (450 - 70 - 5 * 62 - 14, RED))
    # clip the rays to the rounded square
    return svg(512, 512, '<clipPath id="r"><rect width="512" height="512" rx="96"/></clipPath><g clip-path="url(#r)">%s</g>' % "\n".join(body))


def render(src, out, w, h, scale=1.0):
    out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["node", str(ROOT / "tools" / "logo" / "render_png.js"), str(src), str(out), str(w), str(h), str(scale)], check=True)
    print("wrote", out)


def main():
    logo = ROOT / "docs" / "logo"
    logo.mkdir(parents=True, exist_ok=True)
    (logo / "logo-dark.svg").write_text(lockup(True))
    (logo / "logo-light.svg").write_text(lockup(False))
    (logo / "icon.svg").write_text(icon())
    print("wrote docs/logo/logo-dark.svg, logo-light.svg, icon.svg")
    if "--no-png" in sys.argv:
        return
    render(logo / "logo-dark.svg", ROOT / "game" / "assets" / "logo" / "logo_dark.png", 1200, 420, 1520 / 1200)
    render(logo / "logo-dark.svg", ROOT / "batocera" / "media" / "RushOfPower-marquee.png", 1200, 420)
    render(logo / "icon.svg", ROOT / "batocera" / "media" / "RushOfPower-thumb.png", 512, 512)


if __name__ == "__main__":
    main()
