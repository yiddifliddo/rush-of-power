#!/usr/bin/env python3
"""Rush of Power v0.3.2 - build the printable manual (docs/manual/RushOfPower-Manual.pdf).

  GODOT=/path/to/godot python3 tools/build_manual.py

Steps:
  1. the game dumps its action list and research tree to JSON (tests/dump_rules.gd);
  2. the tables are written into docs/manual/MANUAL.md at the <!-- ACTIONS -->,
     <!-- RESEARCH --> and <!-- PARS --> markers;
  3. pandoc turns the Markdown into HTML (docs/manual/template.html, manual.css);
  4. Chromium (Playwright, tools/manual_pdf.js) prints the cover and the body to A5 PDF;
  5. pypdf joins them.

Needs: Godot 4.7.1, pandoc, node with playwright, python3 with pypdf.
"""
import html
import json
import os
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAN = ROOT / "docs" / "manual"
OUT = MAN / "RushOfPower-Manual.pdf"
LOGO_LIGHT = ROOT / "docs" / "logo" / "logo-light.svg"   # v0.3.2: the Escalation ladder logo
GROUP_NAMES = {"economic": "Economic", "security": "Security", "diplomatic": "Diplomatic", "shadow": "Shadow"}


def cell(text):
    return str(text).replace("|", "/").replace("\n", " ")


def cost_text(a):
    costs = a["cost"]
    unit = "fund" if a.get("currency", "ip") == "funds" else "IP"
    if a.get("one_off"):
        return "%d %s once" % (costs[0], unit)
    if len(set(costs)) == 1:
        return "%d %s" % (costs[0], unit) + (" (%d levels)" % len(costs) if len(costs) > 1 else "")
    return " / ".join(str(c) for c in costs) + " " + unit


def actions_md(d):
    out = []
    owners = d["power_names"]
    for g in d["groups"]:
        out.append('<div class="group">%s</div>\n' % GROUP_NAMES[g])
        out.append("| Action | Cost a quarter | What it does |")
        out.append("|------------|--------|---------------------------------|")
        for aid, a in d["actions"].items():
            if a["group"] != g or "owner" in a:
                continue          # signature moves are listed in chapter 8
            notes = []
            if "owner" in a:
                notes.append("%s only" % owners[int(a["owner"])])
            elif a.get("requires"):
                notes.append("needs research: %s" % d["research"][a["requires"]]["name"])
            if aid in d["provocative"]:
                notes.append("can start a standoff")
            desc = a["desc"] + (" *(%s)*" % "; ".join(notes) if notes else "")
            out.append("| %s | %s | %s |" % (cell(a["name"]), cell(cost_text(a)), cell(desc)))
        out.append("")
    out.append('<p class="gen-note">Costs are per level. Strengths cost 25% less. "fund" = paid from the covert fund. Signature moves are listed in chapter 8.</p>')
    return "\n".join(out)


def research_md(d):
    out = []
    for b in ["economic", "security", "diplomatic", "shadow"]:
        out.append('<div class="group">%s branch</div>\n' % d["branch_names"][b])
        out.append("| Node | Tier | Points | Effect |")
        out.append("|------------|---|----|------------------------------------|")
        for nid in d["research_layout"][b]:
            n = d["research"][nid]
            out.append("| %s | %d | %d | %s |" % (cell(n["name"]), n["tier"], n["cost"], cell(n["desc"])))
        out.append("")
    for p, layout in enumerate(d["signature_layout"]):
        out.append('<div class="group">%s: %s</div>\n' % (d["power_names"][p], d["signature_names"][p]))
        out.append("| Signature move | Points | Cost | Recharge | What it does |")
        out.append("|----------|----|------|-------|------------------------------|")
        for nid in layout:
            n = d["research"][nid]
            a = d["actions"][nid]
            desc = a["desc"].replace("Signature move. ", "")
            out.append("| %s | %d | %s | %d quarters | %s |" % (cell(a["name"]), n["cost"], cell(cost_text(a)), a.get("cooldown", 0), cell(desc)))
        out.append("")
    out.append('<p class="gen-note">Research costs shown before discounts: nodes linked to your strengths, and your own signature branch, cost 25% less.</p>')
    return "\n".join(out)


def pars_md(d):
    rows = ["| Power | Par |", "|---|---|"]
    for p, name in enumerate(d["power_names"]):
        rows.append("| %s | %+d |" % (name, round(d["par"][p])))
    return "\n".join(rows)


PAPER_HTML = """<!doctype html><html><head><meta charset="utf-8"><style>
@page { size: A5; margin: 0; } html, body { margin: 0; }
body { width: 148mm; height: 209mm; background: #f2ead6; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
</style></head><body></body></html>"""


def cover_html(version):
    return """<!doctype html><html><head><meta charset="utf-8"><style>
@page { size: A5; margin: 0; }
html, body { margin: 0; height: 100%%; }
body { width: 148mm; height: 210mm; position: relative; overflow: hidden; background: #f2ead6;
  -webkit-print-color-adjust: exact; print-color-adjust: exact; font-family: "JetBrains Mono", monospace; color: #1a1712; }
.grid { position: absolute; inset: 0; background:
  repeating-linear-gradient(0deg, rgba(60,50,30,0.06) 0 1px, transparent 1px 6mm),
  repeating-linear-gradient(90deg, rgba(60,50,30,0.06) 0 1px, transparent 1px 6mm); }
.radar { position: absolute; left: 50%%; top: 47%%; width: 150mm; height: 150mm; transform: translate(-50%%, -50%%);
  border-radius: 50%%; background: repeating-radial-gradient(circle, rgba(179,38,30,0.16) 0 0.5mm, transparent 0.5mm 12mm); }
.logo { position: absolute; left: 10mm; right: 10mm; top: 48mm; }
.logo svg { width: 100%%; height: auto; display: block; }
.top { position: absolute; top: 12mm; left: 12mm; right: 12mm; font-size: 7pt; letter-spacing: 0.25em; display: flex; justify-content: space-between; }
.sub { position: absolute; left: 12mm; right: 12mm; top: 108mm; font-size: 13pt; font-weight: 800; letter-spacing: 0.18em; }
.sub small { display: block; font-size: 7.5pt; font-weight: 700; letter-spacing: 0.22em; color: #6b5f48; margin-top: 3mm; }
.stamp { position: absolute; right: 12mm; bottom: 34mm; border: 1.2mm double #b3261e; color: #b3261e; padding: 2.5mm 4mm;
  font-size: 9pt; font-weight: 800; letter-spacing: 0.2em; transform: rotate(-11deg); text-align: center; opacity: 0.88; }
.foot { position: absolute; left: 12mm; right: 12mm; bottom: 12mm; font-size: 6.5pt; letter-spacing: 0.18em; color: #6b5f48;
  display: flex; justify-content: space-between; border-top: 0.4mm solid #1a1712; padding-top: 2mm; }
</style></head><body>
<div class="grid"></div><div class="radar"></div>
<div class="top"><span>BRIEFING BOOK</span><span>2026 &#8211; 2035</span></div>
<div class="logo">%s</div>
<div class="sub">BRIEFING MANUAL<small>VERSION %s</small></div>
<div class="stamp">EYES ONLY<br>HEAD OF GOVERNMENT</div>
<div class="foot"><span>US &#183; CHINA &#183; RUSSIA</span><span>FOR LINUX AND BATOCERA</span></div>
</body></html>""" % (LOGO_LIGHT.read_text(), html.escape(version))


def main():
    godot = os.environ.get("GODOT", "godot")
    version = (ROOT / "VERSION").read_text().strip()
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        rules = tmp / "rules.json"
        subprocess.run([godot, "--headless", "--path", str(ROOT / "game"), "--script", "res://tests/dump_rules.gd", "--", str(rules)],
                       check=True, capture_output=True)
        d = json.loads(rules.read_text())
        md = (MAN / "MANUAL.md").read_text()
        for marker, text in (("<!-- ACTIONS -->", actions_md(d)), ("<!-- RESEARCH -->", research_md(d)), ("<!-- PARS -->", pars_md(d))):
            if marker not in md:
                sys.exit("missing marker " + marker)
            md = md.replace(marker, text)
        md = md.replace("v0.3.1", "v" + version)
        src = tmp / "manual.md"
        src.write_text(md)
        body = tmp / "body.html"
        subprocess.run(["pandoc", str(src), "-f", "markdown", "-t", "html5", "-s", "--toc", "--toc-depth=1",
                        "--template", str(MAN / "template.html"), "-V", "css=" + str(MAN / "manual.css"), "-o", str(body)], check=True)
        cover = tmp / "cover.html"
        cover.write_text(cover_html(version))
        (tmp / "paper.html").write_text(PAPER_HTML)
        subprocess.run(["node", str(ROOT / "tools" / "manual_pdf.js"), str(cover), str(tmp / "cover.pdf"), str(body), str(tmp / "body.pdf"),
                        str(tmp / "paper.html"), str(tmp / "paper.pdf")], check=True)
        from pypdf import PdfReader, PdfWriter
        w = PdfWriter()
        w.append(str(tmp / "cover.pdf"), pages=(0, 1))
        # the body is printed without a page colour; lay each page on cream paper
        paper = PdfReader(str(tmp / "paper.pdf")).pages[0]
        for page in PdfReader(str(tmp / "body.pdf")).pages:
            sheet = w.add_blank_page(width=page.mediabox.width, height=page.mediabox.height)
            sheet.merge_page(paper)
            sheet.merge_page(page)
        w.add_metadata({"/Title": "Rush of Power - Briefing Manual (v%s)" % version})
        with open(OUT, "wb") as f:
            w.write(f)
    print("Done:", OUT)


if __name__ == "__main__":
    main()
