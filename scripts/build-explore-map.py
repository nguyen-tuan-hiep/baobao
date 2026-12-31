#!/usr/bin/env python3
"""Builds App/Resources/Data/explore-map.json from Natural Earth's 10m GeoJSON (public domain).

    python3 -I scripts/build-explore-map.py <folder with the ne_10m_*.geojson files>

The folder needs, from https://github.com/nvkelso/natural-earth-vector/tree/master/geojson:
ne_10m_admin_1_states_provinces, ne_10m_admin_0_countries, ne_10m_rivers_lake_centerlines, ne_10m_lakes.

Left out on purpose: the Paracel Islands (which Natural Earth files under China, in both its province and its country
layer), the Spratly Islands, Scarborough Reef and Taiwan. No maritime line layer is read. `check` fails the build if any
of them gets in. Borders are cut into arcs shared by the regions on both sides, so simplifying leaves no gaps.
"""
import json, sys
from math import asin, atan2, cos, degrees, hypot, pi, radians, sin, sqrt
from pathlib import Path

SRC, OUT = Path(sys.argv[1]), Path(__file__).resolve().parent.parent / "App/Resources/Data/explore-map.json"
FINE, COARSE, AROUND = 0.35, 5, 9  # km a simplified line may stray: zoomed in, the whole country, other countries
PARACEL, SPRATLY = (110.9, 15.4, 113.2, 17.5), (109.3, 3.5, 118, 12.2)
LEFT_OUT = {"TWN", "PGA", "SCR"}
NAMES = {"Inner Mongol": "Inner Mongolia", "Xizang": "Tibet"}
VI = {"CN-XZ": "Tây Tạng", "HK": "Hồng Kông", "MO": "Ma Cao"}
SHORT = {"CN-XJ": "新疆", "CN-XZ": "西藏", "CN-NM": "内蒙古", "CN-GX": "广西", "CN-NX": "宁夏", "HK": "香港", "MO": "澳门"}


def load(name):
    return json.loads((SRC / f"{name}.geojson").read_text())["features"]

def polygons(g):
    return [] if not g else [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]

def lines(g):
    return [] if not g else [g["coordinates"]] if g["type"] == "LineString" else g["coordinates"]

def box(ps):
    xs, ys = [p[0] for p in ps], [p[1] for p in ps]
    return min(xs), min(ys), max(xs), max(ys)

def within(p, b):
    return b[0] <= p[0] <= b[2] and b[1] <= p[1] <= b[3]

# The app's projection (ExploreMap.swift, Albers): only distances and areas are measured in it here.
P1, P2, P0 = radians(25), radians(47), radians(36)
N = (sin(P1) + sin(P2)) / 2
C = cos(P1) ** 2 + 2 * N * sin(P1)
def km(p):
    r = 6371.0088 * sqrt(max(0, C - 2 * N * sin(radians(p[1])))) / N
    a = N * radians(p[0] - 105)
    return r * sin(a), r * cos(a)

def area(ring):
    q = [km(p) for p in ring]
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(q, q[1:] + q[:1]))) / 2

def inside(p, ring):
    hit = False
    for a, b in zip(ring, ring[1:] + ring[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]: hit = not hit
    return hit

def simplify(ps, tolerance):
    """Douglas-Peucker. A closed line is halved at its farthest point first."""
    q = [km(p) for p in ps]
    keep = {0, len(ps) - 1}
    todo = [(0, len(ps) - 1)]
    if ps[0] == ps[-1] and len(ps) > 3:
        far = max(range(len(q)), key=lambda i: hypot(q[i][0] - q[0][0], q[i][1] - q[0][1]))
        keep.add(far); todo = [(0, far), (far, len(ps) - 1)]
    while todo:
        a, b = todo.pop()
        if b - a < 2: continue
        (ax, ay), (bx, by) = q[a], q[b]
        dx, dy = bx - ax, by - ay
        long = dx * dx + dy * dy
        def off(i):
            t = 0 if long == 0 else min(1, max(0, ((q[i][0] - ax) * dx + (q[i][1] - ay) * dy) / long))
            return hypot(q[i][0] - ax - t * dx, q[i][1] - ay - t * dy)
        worst = max(range(a + 1, b), key=off)
        if off(worst) > tolerance: keep.add(worst); todo += [(a, worst), (worst, b)]
    return [ps[i] for i in sorted(keep)]

def clip(ring, b):
    """Sutherland-Hodgman, to a box of degrees."""
    for axis, limit, low in ((0, b[0], True), (1, b[1], True), (0, b[2], False), (1, b[3], False)):
        out = []
        for p, q in zip(ring, ring[1:] + ring[:1]):
            pin, qin = (p[axis] >= limit, q[axis] >= limit) if low else (p[axis] <= limit, q[axis] <= limit)
            if pin: out.append(p)
            if pin != qin:
                t = (limit - p[axis]) / (q[axis] - p[axis])
                out.append(tuple(limit if i == axis else p[i] + t * (q[i] - p[i]) for i in (0, 1)))
        ring = out
        if not ring: return []
    return ring

def opened(ring):
    ps = [tuple(p[:2]) for p in ring]
    if ps[0] == ps[-1]: ps.pop()
    return [p for i, p in enumerate(ps) if p != ps[i - 1]]

def dissolve(rings):
    """The outline of several polygons: the edges only one of them has, joined up."""
    count = {}
    for r in rings:
        for a, b in zip(r, r[1:] + r[:1]): count.setdefault(frozenset((a, b)), []).append((a, b))
    after = {}
    for e in count.values():
        if len(e) == 1: after.setdefault(e[0][0], []).append(e[0][1])
    out = []
    while after:
        start = at = next(iter(after)); ring = []
        while at in after:
            ring.append(at); ends = after[at]; nxt = ends.pop()
            if not ends: del after[at]
            at = nxt
            if at == start: break
        if len(ring) > 2: out.append(ring)
    return out


# --- Regions, and the countries around for context
regions, city = [], {"HKG": [], "MAC": []}
for f in load("ne_10m_admin_1_states_provinces"):
    p = f["properties"]
    rings = [opened(r) for poly in polygons(f["geometry"]) for r in poly]
    if p["adm0_a3"] in city: city[p["adm0_a3"]] += rings
    if p["adm0_a3"] != "CHN" or p["iso_3166_2"].startswith("CN-X01"): continue
    code = p["iso_3166_2"]
    zh = SHORT.get(code) or p["name_zh"].rstrip("省市")
    regions.append(({"id": code, "zh": zh, "en": NAMES.get(p["name"], p["name"]), "vi": VI.get(code) or p["name_vi"]}, rings))
for code, iso, en in (("HKG", "HK", "Hong Kong"), ("MAC", "MO", "Macau")):
    regions.append(({"id": iso, "zh": SHORT[iso], "en": en, "vi": VI[iso]}, dissolve(city[code])))
regions = [(m, [r for r in rs if area(r) > 4]) for m, rs in regions]
regions.sort(key=lambda r: r[0]["id"])

around, taiwan = [], []
for f in load("ne_10m_admin_0_countries"):
    code = f["properties"]["ADM0_A3"]
    rings = [opened(r) for poly in polygons(f["geometry"]) for r in poly]
    if code == "TWN": taiwan = rings
    if code in LEFT_OUT | {"CHN", "HKG", "MAC"}: continue
    for r in rings:
        b = box(r)
        if b[0] > 179 or b[2] < 0 or b[3] < -40 or b[1] > 84: continue
        r = clip(r, (0, -40, 179.9, 84))
        if len(r) > 2 and area(r) > 600: around.append(r)

# --- Arcs: every line between two points where three borders meet, once
near = {}
shapes = [(i, r) for i, (_, rs) in enumerate(regions) for r in rs] + [(-1, r) for r in around]
for _, r in shapes:
    for a, b in zip(r, r[1:] + r[:1]): near.setdefault(a, set()).add(b); near.setdefault(b, set()).add(a)
sides = {}
for i, r in shapes:
    for a, b in zip(r, r[1:] + r[:1]): sides.setdefault(frozenset((a, b)), set()).add(i)
def node(r, k):
    here = r[k]
    if len(near[here]) != 2: return True
    return sides[frozenset((r[k - 1], here))] != sides[frozenset((here, r[(k + 1) % len(r)]))]

arcs, index = [], {}
def refs(owner, ring):
    cuts = [k for k in range(len(ring)) if node(ring, k)]
    if not cuts:  # an island: from its lowest corner, so it comes out the same each time
        k = ring.index(min(ring)); parts = [ring[k:] + ring[:k + 1]]
    else:
        parts = []
        for a, b in zip(cuts, cuts[1:] + [cuts[0] + len(ring)]): parts.append([ring[k % len(ring)] for k in range(a, b + 1)])
    out = []
    for part in parts:
        flip = tuple(part[::-1]) < tuple(part)
        key = tuple(part[::-1] if flip else part)
        if key not in index:
            index[key] = len(arcs)
            who = sides[frozenset(part[:2])]
            arcs.append((list(key), who))
        out.append(~index[key] if flip else index[key])
    return out
region_refs = [[refs(i, r) for r in rs] for i, (_, rs) in enumerate(regions)]
around_refs = [refs(-1, r) for r in around]

flat = lambda ps: [round(v * 1000) for p in ps for v in p]
def arc(points, who):
    home = who - {-1}
    coarse = simplify(points, COARSE if home else AROUND)
    # "in" between two regions, "out" the country's edge, "far" another country's.
    out = {"k": "in" if len(home) == 2 else "out" if home else "far", "c": flat(coarse)}
    if home: out["f"] = flat(simplify(points, FINE))
    return out

# --- Water: in the country or along its border, never on Taiwan
home_rings = [r for _, rs in regions for r in rs]
home_boxes = [(box(r), r) for r in home_rings]
at_home = lambda p: any(within(p, b) and inside(p, r) for b, r in home_boxes)
rivers, lakes = [], []
for f in load("ne_10m_rivers_lake_centerlines"):
    p = f["properties"]
    if (p.get("scalerank") or 99) > 6: continue
    for l in lines(f["geometry"]):
        l = [tuple(q[:2]) for q in l]
        if len(l) < 2 or box(l)[2] < 73 or box(l)[0] > 136: continue
        if sum(map(at_home, l[::5])) * 5 < len(l) * 0.3: continue
        rivers.append({"rank": p["scalerank"], "en": p.get("name_en") or p.get("name") or "", "c": flat(simplify(l, COARSE)), "f": flat(simplify(l, FINE))})
for f in load("ne_10m_lakes"):
    p = f["properties"]
    for poly in polygons(f["geometry"]):
        r = opened(poly[0])
        size = area(r)
        if size < 60 or not (at_home(r[0]) or at_home(r[len(r) // 2])): continue
        lakes.append({"area": round(size), "en": p.get("name_en") or p.get("name") or "", "f": flat(simplify(r + r[:1], FINE))})
rivers.sort(key=lambda r: (r["rank"], r["en"])); lakes.sort(key=lambda l: -l["area"])

def heart(rings):
    """Where a region's name goes: the point of it farthest from its edges, to about 5 km."""
    q = [[km(p) for p in simplify(r + r[:1], COARSE)] for r in rings if area(r) > 0.2 * max(map(area, rings))]
    edges = [(a, b) for r in q for a, b in zip(r, r[1:])]
    def depth(x, y):
        hit, near2 = False, 1e18
        for (ax, ay), (bx, by) in edges:
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax: hit = not hit
            dx, dy = bx - ax, by - ay
            t = min(1, max(0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy or 1)))
            near2 = min(near2, (x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2)
        return near2 if hit else -near2
    x0, y0, x1, y1 = box([p for r in q for p in r])
    step, best = max(x1 - x0, y1 - y0) / 24, None
    spots = [(x0 + step * (i + .5), y0 + step * (j + .5)) for i in range(24) for j in range(24)]
    while True:
        best = max(spots, key=lambda s: depth(*s))
        if step < 5: break
        step /= 3
        spots = [(best[0] + step * i, best[1] + step * j) for i in range(-3, 4) for j in range(-3, 4)]
    # Back to degrees.
    a, k = atan2(*best), hypot(*best) * N / 6371.0088
    return [round(1000 * (105 + degrees(a) / N)), round(1000 * degrees(asin((C - k * k) / (2 * N))))]

data = {"arcs": [arc(*a) for a in arcs], "regions": [{**m, "at": heart(rs), "rings": r} for (m, rs), r in zip(regions, region_refs)],
        "around": around_refs, "rivers": rivers, "lakes": lakes}

def check(d):
    every = [a[k] for a in d["arcs"] for k in ("c", "f") if k in a] + [w[k] for w in d["rivers"] + d["lakes"] for k in ("c", "f") if k in w]
    points = [(x / 1000, y / 1000) for l in every for x, y in zip(l[::2], l[1::2])]
    assert taiwan and len(d["regions"]) == 33, "31 provinces, Hong Kong and Macau"
    home = [(x / 1000, y / 1000) for a in d["arcs"] if a["k"] != "far" for x, y in zip(a["f"][::2], a["f"][1::2])]
    assert min(p[1] for p in home) > 18, "nothing of the country south of Hainan"
    assert not any(within(p, PARACEL) for p in points), "Paracel Islands"
    # Brunei and islands off Borneo's coast lie in the box too, each over 100 km²; no Spratly island reaches 1 km².
    for r in around_refs:
        ps = [q for a in r for q in arcs[a if a >= 0 else ~a][0]]
        assert not all(within(q, SPRATLY) for q in ps) or area(ps) > 100, "Spratly Islands"
    boxes = [(box(r), r) for r in taiwan]
    assert not any(within(p, b) and inside(p, r) for p in points for b, r in boxes), "Taiwan"
    total = sum(area(r) for _, rs in regions for r in rs)
    assert 9.2e6 < total < 9.7e6, total
    for (_, rs), r in zip(regions, d["regions"]): assert sum(inside((r["at"][0] / 1000, r["at"][1] / 1000), q) for q in rs) % 2 == 1, r["en"]
    print(f"{len(d['arcs'])} arcs, {sum(len(a.get('f', [])) for a in d['arcs']) // 2} points zoomed in, {sum(len(a['c']) for a in d['arcs']) // 2} whole, "
          f"{len(rivers)} river lines, {len(lakes)} lakes, {total:,.0f} km²")

check(data)
OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
print(OUT, OUT.stat().st_size // 1024, "KB")
print([(r["id"], r["zh"], r["vi"], r["en"]) for r in data["regions"]]); print(sorted({r["en"] for r in rivers})); print([l["en"] for l in lakes][:25])
