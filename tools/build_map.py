#!/usr/bin/env python3
"""Rush of Power v0.1.0 - world map builder.

Converts Natural Earth 1:50m Admin-0 countries (public domain, naturalearthdata.com)
into the compact, pre-projected map file the game loads: game/data/world.json.

What it does:
  * projects every border with the Equal Earth projection (equal-area, modern look);
  * simplifies outlines (Ramer-Douglas-Peucker) so the map stays light;
  * folds overseas territories and dependencies into the country they belong to
    (e.g. Greenland -> Denmark, Hong Kong -> China, Puerto Rico -> United States);
  * groups countries into nine geopolitical regions used by the game;
  * keeps 2019 population/GDP estimates that ship with Natural Earth so the
    country panel has real numbers until the World Bank data arrives.

Usage:
    python3 tools/build_map.py                    # downloads the pinned source
    python3 tools/build_map.py --source FILE.geojson --out game/data/world.json
"""
import argparse
import json
import math
import os
import sys
import urllib.request

MAP_VERSION = "0.1.0"
NE_VERSION = "v5.1.2"
NE_URL = ("https://raw.githubusercontent.com/nvkelso/natural-earth-vector/"
          f"{NE_VERSION}/geojson/ne_50m_admin_0_countries.geojson")

MAP_WIDTH = 4096.0          # map units across the whole projection
NORTH_LIMIT = 90.0
SOUTH_LIMIT = -62.0         # Antarctica is not part of the game
SIMPLIFY = 0.55             # RDP tolerance in map units
MIN_ISLAND_AREA = 2.0       # islands smaller than this (map units^2) are dropped
TINY_SIZE = 14.0            # countries smaller than this get a clickable marker

DROP = {"ATA"}              # Antarctica
DECORATION = {"KAS"}        # Siachen Glacier: disputed zone, drawn but not selectable
KEEP_SEPARATE = {"PSX"}     # Palestine is listed under Israel's sovereignty in Natural Earth
LIMITED_RECOGNITION = {"TWN", "KOS", "PSX", "SAH", "CYN", "SOL"}
SHORT_NAMES = {"USA": "United States"}   # map label overrides

REGIONS = [
    ("north_america", "North America"),
    ("latin_america", "Latin America & Caribbean"),
    ("europe", "Europe"),
    ("eurasia", "Russia & Central Asia"),
    ("mena", "Middle East & North Africa"),
    ("subsaharan", "Sub-Saharan Africa"),
    ("south_asia", "South Asia"),
    ("east_asia", "East & Southeast Asia"),
    ("oceania", "Oceania"),
]

REGION_BY_SUBREGION = {
    "Northern America": "north_america",
    "Central America": "latin_america",
    "Caribbean": "latin_america",
    "South America": "latin_america",
    "Northern Europe": "europe",
    "Western Europe": "europe",
    "Southern Europe": "europe",
    "Eastern Europe": "europe",
    "Central Asia": "eurasia",
    "Western Asia": "mena",
    "Northern Africa": "mena",
    "Eastern Africa": "subsaharan",
    "Middle Africa": "subsaharan",
    "Southern Africa": "subsaharan",
    "Western Africa": "subsaharan",
    "Southern Asia": "south_asia",
    "Eastern Asia": "east_asia",
    "South-Eastern Asia": "east_asia",
    "Australia and New Zealand": "oceania",
    "Melanesia": "oceania",
    "Micronesia": "oceania",
    "Polynesia": "oceania",
}
REGION_BY_UN = {"Asia": "south_asia", "Africa": "subsaharan", "Oceania": "oceania",
                "Americas": "latin_america", "Europe": "europe"}
REGION_OVERRIDES = {
    "RUS": "eurasia", "GEO": "eurasia", "ARM": "eurasia", "AZE": "eurasia",
    "IRN": "mena", "CYP": "europe", "CYN": "europe",
}

# --- Equal Earth projection (Savric, Patterson & Jenny, 2018) -------------------
A1, A2, A3, A4 = 1.340264, -0.081106, 0.000893, 0.003796
M = math.sqrt(3.0) / 2.0


def equal_earth(lon, lat):
    lam = math.radians(lon)
    th = math.asin(M * math.sin(math.radians(lat)))
    t2 = th * th
    t6 = t2 * t2 * t2
    x = lam * math.cos(th) / (M * (A1 + 3 * A2 * t2 + t6 * (7 * A3 + 9 * A4 * t2)))
    y = th * (A1 + A2 * t2 + t6 * (A3 + A4 * t2))
    return x, y


X_MAX = equal_earth(180.0, 0.0)[0]
Y_TOP = equal_earth(0.0, NORTH_LIMIT)[1]
Y_BOTTOM = equal_earth(0.0, SOUTH_LIMIT)[1]
SCALE = MAP_WIDTH / (2.0 * X_MAX)
MAP_HEIGHT = (Y_TOP - Y_BOTTOM) * SCALE


def project(lon, lat):
    lat = max(SOUTH_LIMIT, min(NORTH_LIMIT, lat))
    x, y = equal_earth(lon, lat)
    return ((x + X_MAX) * SCALE, (Y_TOP - y) * SCALE)


# --- geometry helpers ----------------------------------------------------------
def rdp(points, eps):
    if len(points) < 3:
        return list(points)
    keep = [False] * len(points)
    keep[0] = keep[-1] = True
    stack = [(0, len(points) - 1)]
    while stack:
        s, e = stack.pop()
        ax, ay = points[s]
        bx, by = points[e]
        dx, dy = bx - ax, by - ay
        length = math.hypot(dx, dy)
        best, idx = -1.0, -1
        for i in range(s + 1, e):
            px, py = points[i]
            if length == 0.0:
                d = math.hypot(px - ax, py - ay)
            else:
                d = abs(dy * px - dx * py + bx * ay - by * ax) / length
            if d > best:
                best, idx = d, i
        if idx > 0 and best > eps:
            keep[idx] = True
            stack.append((s, idx))
            stack.append((idx, e))
    return [p for p, k in zip(points, keep) if k]


def simplify_ring(ring, eps):
    pts = ring[:-1] if len(ring) > 1 and ring[0] == ring[-1] else list(ring)
    if len(pts) < 5:
        return pts
    x0, y0 = pts[0]
    far = max(range(len(pts)), key=lambda i: (pts[i][0] - x0) ** 2 + (pts[i][1] - y0) ** 2)
    a = rdp(pts[:far + 1], eps)
    b = rdp(pts[far:] + [pts[0]], eps)
    return a[:-1] + b[:-1]


def tidy(points):
    """Round to 0.1 units and remove repeated points."""
    out = []
    for x, y in points:
        p = (round(x, 1), round(y, 1))
        if not out or out[-1] != p:
            out.append(p)
    if len(out) > 1 and out[0] == out[-1]:
        out.pop()
    return out


def area(points):
    s = 0.0
    n = len(points)
    for i in range(n):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % n]
        s += x1 * y2 - x2 * y1
    return abs(s) * 0.5


def _cross(o, a, b):
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def _segments_cross(p1, p2, p3, p4):
    d1 = _cross(p3, p4, p1)
    d2 = _cross(p3, p4, p2)
    d3 = _cross(p1, p2, p3)
    d4 = _cross(p1, p2, p4)
    if ((d1 > 0 > d2) or (d1 < 0 < d2)) and ((d3 > 0 > d4) or (d3 < 0 < d4)):
        return True
    # touching / overlapping collinear segments also break triangulation
    def on_seg(p, q, r):
        return min(p[0], r[0]) <= q[0] <= max(p[0], r[0]) and min(p[1], r[1]) <= q[1] <= max(p[1], r[1])
    if d1 == 0 and on_seg(p3, p1, p4): return True
    if d2 == 0 and on_seg(p3, p2, p4): return True
    if d3 == 0 and on_seg(p1, p3, p2): return True
    if d4 == 0 and on_seg(p1, p4, p2): return True
    return False


def self_intersects(pts):
    """Sweep over x to find any two non-adjacent edges that cross or touch."""
    n = len(pts)
    segs = []
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        segs.append((min(a[0], b[0]), max(a[0], b[0]), i, a, b))
    segs.sort()
    active = []
    for x0, x1, i, a, b in segs:
        active = [s for s in active if s[1] >= x0]
        for _, _, j, c, d in active:
            if abs(i - j) == 1 or abs(i - j) == n - 1:
                continue
            if _segments_cross(a, b, c, d):
                return True
        active.append((x0, x1, i, a, b))
    return False


def ring_ok(pts):
    return (len(pts) >= 3 and len(set(pts)) == len(pts)
            and area(pts) > 0.3 and not self_intersects(pts))


def bbox(points_list):
    xs = [p[0] for pts in points_list for p in pts]
    ys = [p[1] for pts in points_list for p in pts]
    return [round(min(xs), 1), round(min(ys), 1), round(max(xs), 1), round(max(ys), 1)]


def outer_rings(geometry):
    if geometry["type"] == "Polygon":
        return [geometry["coordinates"][0]]
    return [poly[0] for poly in geometry["coordinates"]]


def project_feature(feature):
    """Return a list of simplified, projected outer rings (largest first)."""
    rings = []
    for ring in outer_rings(feature["geometry"]):
        projected = [project(lon, lat) for lon, lat in ring]
        chosen = None
        # Try the normal simplification first, then finer ones, then full detail,
        # keeping the first outline that is a clean (non-self-crossing) polygon.
        for tol in (SIMPLIFY, SIMPLIFY / 2, SIMPLIFY / 4, 0.0):
            candidate = tidy(simplify_ring(projected, tol) if tol > 0 else projected)
            if ring_ok(candidate):
                chosen = candidate
                break
        if chosen is None:
            continue
        rings.append((area(chosen), chosen))
    rings.sort(key=lambda r: -r[0])
    if not rings:
        return []
    kept = [rings[0][1]] + [pts for a, pts in rings[1:] if a >= MIN_ISLAND_AREA]
    return kept


def strip_rank(value):
    """Natural Earth prefixes classes with '1. ' etc.; drop that."""
    if not value or value == "-99":
        return ""
    parts = value.split(". ", 1)
    return parts[1] if len(parts) == 2 and parts[0].isdigit() else value


def region_for(props):
    code = props["ADM0_A3"]
    if code in REGION_OVERRIDES:
        return REGION_OVERRIDES[code]
    sub = props.get("SUBREGION", "")
    if sub in REGION_BY_SUBREGION:
        return REGION_BY_SUBREGION[sub]
    return REGION_BY_UN.get(props.get("REGION_UN", ""), "oceania")


def flat(points):
    out = []
    for x, y in points:
        out.extend((x, y))
    return out


# --- graticule -----------------------------------------------------------------
def graticule():
    lines = []
    for lon in range(-180, 181, 30):
        lines.append(flat(tidy([project(lon, lat) for lat in range(int(SOUTH_LIMIT), 91, 2)])))
    for lat in (-60, -30, 0, 30, 60):
        lines.append(flat(tidy([project(lon, lat) for lon in range(-180, 181, 2)])))
    return lines


def outline():
    pts = [project(-180, lat) for lat in range(int(SOUTH_LIMIT), 91, 2)]
    pts += [project(lon, 90) for lon in range(-180, 181, 6)]
    pts += [project(180, lat) for lat in range(90, int(SOUTH_LIMIT) - 1, -2)]
    pts += [project(lon, SOUTH_LIMIT) for lon in range(180, -181, -6)]
    return flat(tidy(pts))


# --- main ----------------------------------------------------------------------
def load_source(path):
    if path:
        with open(path, encoding="utf-8") as fh:
            return json.load(fh)
    print(f"Downloading Natural Earth {NE_VERSION} (1:50m countries)...")
    req = urllib.request.Request(NE_URL, headers={"User-Agent": "rush-of-power-build"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        return json.loads(resp.read().decode("utf-8"))


def build(source):
    features = source["features"]
    main = {}          # SOV_A3 -> feature that represents the sovereign state
    for f in features:
        p = f["properties"]
        if p["ADMIN"] == p["SOVEREIGNT"] and p["ADM0_A3"] not in DROP | DECORATION:
            main[p["SOV_A3"]] = f

    countries = {}
    decorations = []
    merged = 0
    for f in features:
        p = f["properties"]
        code = p["ADM0_A3"]
        if code in DROP:
            continue
        rings = project_feature(f)
        if not rings:
            # Specks too small to outline (e.g. Vatican City) still get a marker.
            lx, ly = project(p["LABEL_X"], p["LABEL_Y"])
            r = 0.6
            rings = [[(round(lx + r * math.cos(a * math.pi / 4), 1), round(ly + r * math.sin(a * math.pi / 4), 1))
                      for a in range(8)]]
        if code in DECORATION:
            decorations.append({"name": p["NAME"], "polys": [flat(r) for r in rings]})
            continue
        is_main = p["ADMIN"] == p["SOVEREIGNT"] or code in KEEP_SEPARATE
        if is_main:
            owner = code
        else:
            sovereign = main.get(p["SOV_A3"])
            if sovereign is None:
                owner = code
                is_main = True
            else:
                owner = sovereign["properties"]["ADM0_A3"]
        entry = countries.setdefault(owner, {"rings": [], "home": [], "territories": []})
        entry["rings"].extend(rings)
        if is_main:
            entry["props"] = p
            entry["home"] = rings
        else:
            entry["territories"].append(p["NAME"])
            merged += 1

    out_countries = []
    for code, entry in countries.items():
        p = entry["props"]
        lx, ly = project(p["LABEL_X"], p["LABEL_Y"])
        box = bbox(entry["rings"])
        home_box = bbox(entry["home"][:1])
        size = max(home_box[2] - home_box[0], home_box[3] - home_box[1])
        pop = int(p.get("POP_EST") or 0)
        gdp = int(p.get("GDP_MD") or 0)
        rec = {
            "id": code,
            "name": SHORT_NAMES.get(code, p["NAME"]),
            "name_long": p.get("NAME_LONG") or p["NAME"],
            "formal": p.get("FORMAL_EN") or "",
            "iso2": p.get("ISO_A2_EH") if p.get("ISO_A2_EH") not in (None, "-99") else "",
            "region": region_for(p),
            "subregion": p.get("SUBREGION", ""),
            "pop": pop,
            "pop_year": int(p.get("POP_YEAR") or 0),
            "gdp_musd": gdp,
            "gdp_year": int(p.get("GDP_YEAR") or 0),
            "economy": strip_rank(p.get("ECONOMY", "")),
            "income": strip_rank(p.get("INCOME_GRP", "")),
            "limited_recognition": code in LIMITED_RECOGNITION,
            "territories": sorted(entry["territories"]),
            "label": [round(lx, 1), round(ly, 1)],
            "bbox": box,
            "home_bbox": home_box,
            "tiny": size < TINY_SIZE,
            "area": round(sum(area(r) for r in entry["rings"]), 1),
            "polys": [flat(r) for r in entry["rings"]],
        }
        out_countries.append(rec)
    out_countries.sort(key=lambda c: c["name"])

    return {
        "format": 1,
        "map_version": MAP_VERSION,
        "source": f"Natural Earth {NE_VERSION} 1:50m Admin 0 - Countries (public domain)",
        "projection": "Equal Earth",
        "size": [MAP_WIDTH, round(MAP_HEIGHT, 1)],
        "regions": [{"id": rid, "name": name} for rid, name in REGIONS],
        "outline": outline(),
        "graticule": graticule(),
        "decorations": decorations,
        "countries": out_countries,
    }, merged


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    ap.add_argument("--source", help="Natural Earth GeoJSON file (downloaded if omitted)")
    ap.add_argument("--out", default=os.path.join(root, "game", "data", "world.json"))
    args = ap.parse_args()

    data, merged = build(load_source(args.source))
    with open(args.out, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, separators=(",", ":"))
    points = sum(len(poly) // 2 for c in data["countries"] for poly in c["polys"])
    polys = sum(len(c["polys"]) for c in data["countries"])
    tiny = sum(1 for c in data["countries"] if c["tiny"])
    print(f"Wrote {args.out}")
    print(f"  countries: {len(data['countries'])} ({tiny} shown as markers), "
          f"territories merged: {merged}, polygons: {polys}, points: {points}")
    print(f"  map size: {data['size'][0]:.0f} x {data['size'][1]:.0f}, "
          f"file size: {os.path.getsize(args.out) / 1024:.0f} KB")
    regions = {}
    for c in data["countries"]:
        regions[c["region"]] = regions.get(c["region"], 0) + 1
    print("  regions: " + ", ".join(f"{k}={v}" for k, v in sorted(regions.items())))


if __name__ == "__main__":
    sys.exit(main())
