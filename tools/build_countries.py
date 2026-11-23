#!/usr/bin/env python3
"""Rush of Power v0.2.8 - build the 1 January 2026 starting data.

Merges, per country:
  * game/data/world.json          ids, names, regions, Natural Earth 2019 figures (fallback)
  * data_src/worldbank.json       latest World Bank GDP (current US$) and population
  * data_src/politics_2026.json   regime, alliances, trade shares, conflicts, resources,
                                  foreign backing, starting attitudes to US/China/Russia
  * data_src/leaders_2026.json    heads of state/government and their parody names
  * data_src/cyber_2026.json      state-linked cyber-theft capability (e.g. North Korea)
  * data_src/capabilities_2026.json  regional powers' drone and cyber levels (v0.2.8)
into game/data/countries_2026.json, which the game loads at "New game".

Real leader names stay in data_src/ (for upkeep); only titles and parody names
are shipped in the game file.

    python3 tools/build_countries.py                 # use data_src/ as it is
    python3 tools/build_countries.py --refresh-wb    # re-download World Bank figures first
"""
import argparse
import csv
import io
import json
import os
import sys
import urllib.request

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "data_src")
WB_URLS = {
    "gdp": "https://raw.githubusercontent.com/datasets/gdp/main/data/gdp.csv",
    "pop": "https://raw.githubusercontent.com/datasets/population/main/data/population.csv",
}
# Natural Earth code -> World Bank code where they differ
WB_CODE = {"KOS": "XKX", "PSX": "PSE", "SDS": "SSD"}
POWERS = ["USA", "CHN", "RUS"]

DEFAULTS = {
    "regime": "hybrid", "orientation": "none", "memberships": [],
    "treaty_us": 0, "treaty_cn": 0, "treaty_ru": 0,
    "trade_us": 10, "trade_cn": 15, "trade_ru": 2,
    "foreign_backing": [], "foreign_forces": [], "conflict": 0, "nuclear": False,
    "milex_bn": None, "resources": [], "chokepoint": None, "next_election": None,
    "align_us": 0, "align_cn": 0, "align_ru": 0, "note": "",
}


def load_json(path, default):
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)
    return default


def refresh_worldbank():
    out = {"source": "World Bank WDI via github.com/datasets (gdp, population); CC BY 4.0",
           "gdp": {}, "pop": {}}
    for key, url in WB_URLS.items():
        print(f"Downloading {url}")
        req = urllib.request.Request(url, headers={"User-Agent": "rush-of-power-build"})
        with urllib.request.urlopen(req, timeout=120) as resp:
            text = resp.read().decode("utf-8")
        for row in csv.DictReader(io.StringIO(text)):
            if not row["Value"]:
                continue
            code, year = row["Country Code"], int(row["Year"])
            prev = out[key].get(code)
            if prev is None or year > prev[0]:
                out[key][code] = [year, float(row["Value"])]
    os.makedirs(SRC, exist_ok=True)
    with open(os.path.join(SRC, "worldbank.json"), "w", encoding="utf-8") as fh:
        json.dump(out, fh, separators=(",", ":"))
    return out


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def build(args):
    world = load_json(os.path.join(ROOT, "game", "data", "world.json"), None)
    if world is None:
        sys.exit("game/data/world.json is missing - run tools/build_map.py first")
    wb = refresh_worldbank() if args.refresh_wb else load_json(os.path.join(SRC, "worldbank.json"), None)
    if wb is None:
        wb = refresh_worldbank()
    politics = load_json(os.path.join(SRC, "politics_2026.json"), {"countries": {}})["countries"]
    leaders = load_json(os.path.join(SRC, "leaders_2026.json"), {"leaders": {}})["leaders"]
    cyber = load_json(os.path.join(SRC, "cyber_2026.json"), {"countries": {}})["countries"]
    caps = load_json(os.path.join(SRC, "capabilities_2026.json"), {"countries": {}})["countries"]

    out, missing_pol, missing_lead = {}, [], []
    for c in world["countries"]:
        cid = c["id"]
        code = WB_CODE.get(cid, cid)
        gdp = wb["gdp"].get(code)
        pop = wb["pop"].get(code)
        rec = {
            "gdp_usd": gdp[1] if gdp else max(0, c["gdp_musd"]) * 1e6,
            "gdp_year": gdp[0] if gdp else c["gdp_year"],
            "pop": int(pop[1]) if pop else max(0, c["pop"]),
            "pop_year": pop[0] if pop else c["pop_year"],
        }
        p = dict(DEFAULTS)
        if cid in politics:
            p.update({k: v for k, v in politics[cid].items() if v is not None or k in ("chokepoint", "next_election")})
        else:
            missing_pol.append(cid)
        if not p.get("milex_bn"):
            p["milex_bn"] = round(rec["gdp_usd"] * 0.015 / 1e9, 2)
        for k in ("align_us", "align_cn", "align_ru"):
            p[k] = clamp(int(p[k]), -100, 100)
        for k in ("treaty_us", "treaty_cn", "treaty_ru"):
            p[k] = clamp(int(p[k]), 0, 3)
        for k in ("trade_us", "trade_cn", "trade_ru"):
            p[k] = clamp(float(p[k]), 0, 100)
        p["conflict"] = clamp(int(p["conflict"]), 0, 4)
        p["foreign_backing"] = [fb for fb in p["foreign_backing"]
                                if isinstance(fb, dict) and fb.get("patron") and 1 <= int(fb.get("level", 0)) <= 3]
        rec.update({k: p[k] for k in DEFAULTS if k != "note"})
        rec["cyber_theft"] = int(cyber.get(cid, {}).get("level", 0))
        cap = caps.get(cid, {})
        for k in ("drones", "drones_max", "cyber", "cyber_max"):
            rec[k] = clamp(int(cap.get(k, 0)), 0, 3)
        lead = leaders.get(cid)
        if lead:
            def strip(person):
                if not person:
                    return None
                return {"title": person.get("title", ""), "name": person.get("parody", "")}
            rec["leaders"] = {"head_of_state": strip(lead.get("head_of_state")),
                              "head_of_government": strip(lead.get("head_of_government"))}
        else:
            rec["leaders"] = None
            missing_lead.append(cid)
        out[cid] = rec

    data = {
        "format": 1,
        "start": "2026-01-01",
        "data_version": "0.2.0",
        "sources": [
            "Borders, names: Natural Earth v5.1.2 (public domain)",
            wb.get("source", "World Bank"),
            "Politics, alliances, attitudes: Rush of Power research compilation, 1 Jan 2026 (data_src/politics_2026.json)",
            "Leaders: parody names based on office-holders on 1 Jan 2026 (data_src/leaders_2026.json)",
        ],
        "powers": POWERS,
        "countries": out,
    }
    path = os.path.join(ROOT, "game", "data", "countries_2026.json")
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, separators=(",", ":"))
    print(f"Wrote {path} ({os.path.getsize(path) / 1024:.0f} KB) for {len(out)} countries")
    print(f"  political data: {len(out) - len(missing_pol)} filled, {len(missing_pol)} on defaults")
    print(f"  leaders: {len(out) - len(missing_lead)} filled, {len(missing_lead)} missing")
    if missing_pol and len(missing_pol) < 30:
        print("  defaults used for: " + ", ".join(missing_pol))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--refresh-wb", action="store_true", help="re-download the World Bank figures")
    build(ap.parse_args())


if __name__ == "__main__":
    main()
