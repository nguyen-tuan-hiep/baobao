#!/usr/bin/env python3
"""Builds App/Resources/Data/explore-map.json from Natural Earth's 10m GeoJSON (public domain), and the areas inside
provinces from OCHA's boundaries (CC BY-IGO) and the Huangpu from OpenStreetMap (ODbL).

    python3 -I scripts/build-explore-map.py <folder with the ne_10m_*.geojson files>

The folder needs, from https://github.com/nvkelso/natural-earth-vector/tree/master/geojson:
ne_10m_admin_1_states_provinces, ne_10m_admin_0_countries, ne_10m_rivers_lake_centerlines, ne_10m_lakes; and
chn_admin2, from https://data.humdata.org/dataset/cod-ab-chn; and huangpu.json, from https://overpass-api.de/api/interpreter:
[out:json];way(id:47088277,262965848);out geom;
The areas' names are in explore-areas.tsv.

Left out on purpose: the Paracel Islands (which Natural Earth files under China, in both its province and its country
layer), the Spratly Islands, Scarborough Reef and Taiwan. No maritime line layer is read. `check` fails the build if any
of them gets in. OCHA's file calls Wenchang, on Hainan, "Sansha": it is given its own name here. Borders are cut into arcs shared by the regions on both sides, so simplifying leaves no gaps.
"""
import json, sys, unicodedata
from math import asin, atan2, cos, degrees, floor, hypot, pi, radians, sin, sqrt
from pathlib import Path

SRC, OUT = Path(sys.argv[1]), Path(__file__).resolve().parent.parent / "App/Resources/Data/explore-map.json"
FINE, INNER, COARSE, AROUND = 0.35, 0.6, 5, 9  # km a simplified line may stray: zoomed in, between areas, the whole country, other countries
PARACEL, SPRATLY = (110.9, 15.4, 113.2, 17.5), (109.3, 3.5, 118, 12.2)
LEFT_OUT = {"TWN", "PGA", "SCR"}
NAMES = {"Inner Mongol": "Inner Mongolia", "Xizang": "Tibet"}
VI = {"CN-XZ": "Tây Tạng", "HK": "Hồng Kông", "MO": "Ma Cao"}
SHORT = {"CN-XJ": "新疆", "CN-XZ": "西藏", "CN-NM": "内蒙古", "CN-GX": "广西", "CN-NX": "宁夏", "HK": "香港", "MO": "澳门"}


BORDER_RIVERS = {"Ergun", "Ussuri", "Yalu", "Tumen"}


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

# --- The areas inside provinces: OCHA's borders between two of them, cut off at Natural Earth's province or led on to it
def plain(s):
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if c.isalpha())

areas = []  # ({id, region, zh, pinyin, en, vi, type}, OCHA's km²)
inner, joints = {}, {}  # region: [(line, area on its left, on its right)]; an edge of a region: the points to add to it

def meet(region, rings, chains):
    """`chains` as they run inside `rings`, each end on a ring, on another chain's end, or where it was."""
    size, grid = 0.1, {}
    cells = lambda a, b: ((i, j) for i in range(floor(min(a[0], b[0]) / size), floor(max(a[0], b[0]) / size) + 1)
                          for j in range(floor(min(a[1], b[1]) / size), floor(max(a[1], b[1]) / size) + 1))
    for r in rings:
        for a, b in zip(r, r[1:] + r[:1]):
            for c in cells(a, b): grid.setdefault(c, []).append((a, b))
    boxes = [(box(r), r) for r in rings]
    within_region = lambda p: sum(within(p, b) and inside(p, r) for b, r in boxes) % 2 == 1
    def crossings(a, b):
        found = {}
        for c, d in {e for cell in cells(a, b) for e in grid.get(cell, ())}:
            ux, uy, vx, vy = b[0] - a[0], b[1] - a[1], d[0] - c[0], d[1] - c[1]
            k = ux * vy - uy * vx
            if not k: continue
            t, s = ((c[0] - a[0]) * vy - (c[1] - a[1]) * vx) / k, ((c[0] - a[0]) * uy - (c[1] - a[1]) * ux) / k
            if 0 <= t <= 1 and 0 <= s < 1: found[t] = (c, d, (a[0] + t * ux, a[1] + t * uy))
        return [found[t] for t in sorted(found)]
    def joint(a, b, p):
        if p != a and p != b: joints.setdefault(frozenset((a, b)), set()).add(p)
        return p
    def nearest(p):
        x, y = km(p); best = None
        for r in rings:
            for a, b in zip(r, r[1:] + r[:1]):
                if abs(a[1] - p[1]) > 1 or abs(a[0] - p[0]) > 1.5: continue
                (ax, ay), (bx, by) = km(a), km(b)
                dx, dy = bx - ax, by - ay
                t = min(1, max(0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy or 1)))
                far = hypot(ax + t * dx - x, ay + t * dy - y)
                if best is None or far < best[0]: best = far, a, b, a if t == 0 else b if t == 1 else (a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1]))
        return best
    for line, left, right, loose in chains:
        part, parts, here = [], [], within_region(line[0])
        if here:
            part = [line[0]]
            if loose[0]: far, a, b, p = nearest(line[0]); part.insert(0, joint(a, b, p))
        for a, b in zip(line, line[1:]):
            for c, d, p in crossings(a, b):
                joint(c, d, p)
                if part: parts.append(part + [p]); part = []
                else: part = [p]
            if part: part.append(b)
        if part:
            if loose[1]: far, a, b, p = nearest(line[-1]); part.append(joint(a, b, p))
            parts.append(part)
        for p in parts:
            p = [q for i, q in enumerate(p) if not i or q != p[i - 1]]
            if len(p) > 1: inner.setdefault(region, []).append((p, left, right))

shapes2 = {}
for f in json.loads((SRC / "chn_admin2.geojson").read_text())["features"]:
    shapes2.setdefault(f["properties"]["adm1_name"], []).append((f["properties"]["adm2_name"], [[tuple(p[:2]) for p in r] for poly in polygons(f["geometry"]) for r in poly]))
named = [l.split("\t") for l in (Path(__file__).parent / "explore-areas.tsv").read_text().splitlines() if l[0] != "#"]
SAME = {"Laiwu": "Jinan", "Sansha": "Wenchang"}  # a part of Jinan since 2019; the source's mistake
for meta, rings in regions:
    mine = [n for n in named if n[0] == meta["id"]]
    if not mine: continue
    _, source = next((k, v) for k, v in shapes2.items() if k.startswith(meta["en"]))
    first, owner = len(areas), {}
    for _, en, zh, pinyin, vi, sort in mine:
        areas.append([{"id": f"{meta['id']} {en}", "region": meta["id"], "zh": zh, "pinyin": pinyin, "en": en, "vi": vi, "type": sort}, 0])
    for name, rs in source:
        name = SAME.get(name, name)
        fits = [i for i, n in enumerate(mine) if plain(name).startswith(plain(n[1]))]
        i = first + max(fits, key=lambda i: len(mine[i][1]))
        sizes = [area(r) for r in rs]
        areas[i][1] += sum(a if not any(inside(r[0], q) for q in rs if q is not r) else -a for a, r in zip(sizes, rs))
        # The area on the left of each edge, whichever way the ring was written.
        for r in rs:
            hole = any(inside(r[0], q) for q in rs if q is not r)
            ccw = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(r, r[1:])) > 0
            if ccw == hole: r = r[::-1]
            for a, b in zip(r, r[1:]):
                if a != b: owner[a, b] = i
    assert all(a[1] for a in areas[first:]), meta["en"]
    between = {(a, b) for (a, b), i in owner.items() if owner.get((b, a), i) != i}
    edge = {p for (a, b) in owner if (b, a) not in owner for p in (a, b)}
    after = {}
    for a, b in between: after.setdefault(a, []).append(b)
    stop = {p for p, n in after.items() if len(n) != 2 or p in edge or len({frozenset((owner[p, q], owner[q, p])) for q in n}) > 1}
    chains, done = [], set()
    for start in sorted(stop) + sorted(set(after) - stop):
        for nxt in sorted(after[start]):
            if (start, nxt) in done: continue
            line = [start, nxt]
            while line[-1] not in stop and line[-1] != start: line.append(next(q for q in after[line[-1]] if q != line[-2]))
            done |= set(zip(line, line[1:])) | set(zip(line[1:], line))
            chains.append((line, owner[start, nxt], owner[nxt, start], (start in edge, line[-1] in edge)))
    meet(meta["id"], rings, chains)

def jointed(ring):
    out = []
    for a, b in zip(ring, ring[1:] + ring[:1]):
        out.append(a); out += sorted(joints.get(frozenset((a, b)), ()), key=lambda p: (p[0] - a[0]) ** 2 + (p[1] - a[1]) ** 2)
    return out
regions = [(m, [jointed(r) for r in rs]) for m, rs in regions]
around = [jointed(r) for r in around]
met = {p for ps in inner.values() for l, _, _ in ps for p in (l[0], l[-1])}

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
    if here in met: return True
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

# --- The areas' outlines: round each face of a region's outline and the lines inside it, keeping it on the left
area_rings, lines_at = [[] for _ in areas], len(arcs)
for (meta, rings), rs in zip(regions, region_refs):
    if meta["id"] not in inner: continue
    sides2 = {}  # a way along an arc: the area on its left, None along the region's outline
    for ring, r in zip(rings, rs):
        depth = sum(inside(ring[0], q) for q in rings if q is not ring)
        ccw = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) > 0
        for i in (r if ccw == (depth % 2 == 0) else [~i for i in r]): sides2[i] = None
    for line, left, right in inner[meta["id"]]:
        arcs.append((line, None)); sides2[len(arcs) - 1], sides2[~(len(arcs) - 1)] = left, right
    along = lambda i: arcs[i][0] if i >= 0 else arcs[~i][0][::-1]
    leave = {}
    for i in sides2:
        a, b = along(i)[:2]
        leave.setdefault(a, []).append((atan2(b[1] - a[1], b[0] - a[0]), i))
    left = set(sides2)
    def share(ring):
        votes = {}
        for i in ring:
            if sides2[i] is not None: votes[sides2[i]] = votes.get(sides2[i], 0) + sum(hypot(a[0] - b[0], a[1] - b[1]) for a, b in zip(along(i), along(i)[1:]))
        return max(votes, key=votes.get) if votes else None
    while left:
        i = min(left); ring = []
        while i in left:
            left.discard(i); ring.append(i)
            end = along(i); a, b = end[-1], end[-2]
            back = atan2(b[1] - a[1], b[0] - a[0])
            # The first way off clockwise from the one come by.
            i = max(leave[a], key=lambda w: ((w[0] - back) % (2 * pi) or 0, 0))[1] if len(leave[a]) > 1 else leave[a][0][1]
        who = share(ring)
        if who is None:  # an island, or a province's own edge with no line to it: whose land is nearest
            p = along(ring[0])[0]
            best = None
            for name, outlines in next(v for k, v in shapes2.items() if k.startswith(meta["en"])):
                far = min(hypot((q[0] - p[0]) * .8, q[1] - p[1]) for o in outlines for q in o[::4])
                if best is None or far < best[0]: best = far, name
            name = SAME.get(best[1], best[1])
            fits = [k for k, (m, _) in enumerate(areas) if m["region"] == meta["id"] and plain(name).startswith(plain(m["en"]))]
            who = max(fits, key=lambda k: len(areas[k][0]["en"]))
        area_rings[who].append(ring)

flat = lambda ps: [round(v * 1000) for p in ps for v in p]
def arc(points, who):
    if who is None: return {"k": "area", "c": [], "f": flat(simplify(points, INNER))}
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
    name = p.get("name_en") or p.get("name") or ""
    if (p.get("scalerank") or 99) > (9 if name else 6): continue
    for l in lines(f["geometry"]):
        l = [tuple(q[:2]) for q in l]
        if len(l) < 2 or box(l)[2] < 73 or box(l)[0] > 136: continue
        if name not in BORDER_RIVERS and sum(map(at_home, l[::5])) * 5 < len(l) * 0.3: continue
        rivers.append({"rank": p["scalerank"], "en": name, "c": flat(simplify(l, COARSE)) if p["scalerank"] <= 6 else [], "f": flat(simplify(l, FINE))})
for f in load("ne_10m_lakes"):
    p = f["properties"]
    for poly in polygons(f["geometry"]):
        r = opened(poly[0])
        size = area(r)
        if size < 60 or not (at_home(r[0]) or at_home(r[len(r) // 2])): continue
        lakes.append({"area": round(size), "en": p.get("name_en") or p.get("name") or "", "f": flat(simplify(r + r[:1], FINE))})
# Natural Earth leaves out the Huangpu, which Shanghai's sights stand on either side of. Seen from close by, so drawn finer.
huangpu = {w["id"]: [(p["lon"], p["lat"]) for p in w["geometry"]] for w in json.loads((SRC / "huangpu.json").read_text())["elements"] if w["type"] == "way"}
huangpu = huangpu[47088277] + huangpu[262965848][1:]
# To the coast of this map, which is coarser.
end = max(i for i, p in enumerate(huangpu) if at_home(p))
huangpu = huangpu[:end + 1]
rivers.append({"rank": 7, "en": "Huangpu", "c": [], "f": flat(simplify(huangpu, 0.05))})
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

loop = lambda ring: [p for i in ring for p in (arcs[i][0] if i >= 0 else arcs[~i][0][::-1])[:-1]]
loops = [[loop(r) for r in rs] for rs in area_rings]
data = {"arcs": [arc(*a) for a in arcs], "regions": [{**m, "at": heart(rs), "rings": r} for (m, rs), r in zip(regions, region_refs)],
        "areas": [{**m, "at": heart(ls), "rings": rs} for (m, _), rs, ls in zip(areas, area_rings, loops)], "around": around_refs, "rivers": rivers, "lakes": lakes}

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
    assert not any("三沙" in a["zh"] or "Sansha" in a["en"] for a in d["areas"]) and len(d["areas"]) == len(named), "areas"
    signed = lambda r: sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(r, r[1:] + r[:1]))
    for (m, theirs), ls, a in zip(areas, loops, d["areas"]):
        # Rings round land run one way, round holes the other.
        ours = sum(area(l) if signed(l) > 0 else -area(l) for l in ls)
        if abs(ours / theirs - 1) > 0.05: print(f"  {m['id']}: {ours:,.0f} km², OCHA {theirs:,.0f}")
        assert sum(inside((a["at"][0] / 1000, a["at"][1] / 1000), l) for l in ls) % 2 == 1, m["id"]
    for (m, _), rs in zip(regions, [r for _, r in regions]):
        if m["id"] not in inner: continue
        whole, parts = (sum(area(l) if signed(l) > 0 else -area(l) for l in x) for x in (
            [r if (signed(r) > 0) == (sum(inside(r[0], q) for q in rs if q is not r) % 2 == 0) else r[::-1] for r in rs], [l for (a, _), ls in zip(areas, loops) if a["region"] == m["id"] for l in ls]))
        assert abs(parts / whole - 1) < 1e-3, f"{m['en']}: its areas make up {parts / whole:.4f} of it"
    print(f"{len(d['arcs'])} arcs, {sum(len(a.get('f', [])) for a in d['arcs']) // 2} points zoomed in, {sum(len(a['c']) for a in d['arcs']) // 2} whole, "
          f"{len(rivers)} river lines, {len(lakes)} lakes, {total:,.0f} km²")

check(data)
OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
print(OUT, OUT.stat().st_size // 1024, "KB")
print([(r["id"], r["zh"], r["vi"], r["en"]) for r in data["regions"]]); print(sorted({r["en"] for r in rivers})); print([l["en"] for l in lakes][:25])
