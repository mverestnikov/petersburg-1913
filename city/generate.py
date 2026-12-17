"""Generate batched triangles in metres, X east, Z south."""

import gzip
import math
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import shapely as sh
from shapely.ops import polygonize

base = Path(__file__).parent
default = "30.31952,59.932005,30.32848,59.936495"
bounds = sys.argv[1] if len(sys.argv) > 1 else default
west, south, east, north = map(float, bounds.split(","))
lat, lon = (south + north) / 2, (west + east) / 2
dx, dz = 111320 * math.cos(math.radians(lat)), 111412
width, depth = (east - west) * dx, (north - south) * dz
frame = sh.box(-width / 2, -depth / 2, width / 2, depth / 2)
root = ET.parse(
    sys.argv[2] if len(sys.argv) > 2 else gzip.open(base / "district.osm.gz")
)
nodes = {
    n.get("id"): ((float(n.get("lon")) - lon) * dx, (lat - float(n.get("lat"))) * dz)
    for n in root.findall("node")
}
ways = {
    w.get("id"): sh.LineString([nodes[n.get("ref")] for n in w.findall("nd")])
    for w in root.findall("way")
    if len(w.findall("nd")) >= 2
}


def tags(element):
    return {t.get("k"): t.get("v") for t in element.findall("tag")}


def parts(g):
    if g.geom_type == "Polygon" and g.area > 0.001:
        yield sh.orient_polygons(g)
    elif hasattr(g, "geoms"):
        for part in g.geoms:
            yield from parts(part)


def number(value, fallback):
    m = re.match(r"[0-9]+(?:[.][0-9]+)?", value or "")
    return float(m[0]) if m else fallback


roads, walks, green, bridges, waters, axes, houses = [], [], [], [], [], [], []
sizes = dict(
    primary=12,
    secondary=9,
    tertiary=8,
    residential=7,
    service=4,
    unclassified=6,
    pedestrian=5,
    steps=2,
    path=2,
    footway=2.8,
)
for w in root.findall("way"):
    t = tags(w)
    line = ways.get(w.get("id"))
    if line is None or t.get("tunnel") == "yes" or "indoor" in t:
        continue
    kind = t.get("highway")
    if t.get("waterway") in ("canal", "river"):
        axes.append(line)
    if kind in sizes:
        size = number(t.get("width"), number(t.get("lanes"), 0) * 3.25 or sizes[kind])
        path = line.buffer(size / 2, quad_segs=3)
        (walks if kind in ("footway", "steps", "path", "pedestrian") else roads).append(
            path
        )
        if t.get("bridge") == "yes":
            bridges.append(path)
    if line.is_closed:
        area = sh.Polygon(line).buffer(0)
        if t.get("building"):
            houses.append((area, t))
        if t.get("landuse") in ("grass", "flowerbed") or t.get("leisure") in (
            "park",
            "garden",
        ):
            green.append(area)
        if t.get("natural") == "water":
            waters.append(area)
        if t.get("man_made") == "bridge":
            bridges.append(area)

for rel in root.findall("relation"):
    t = tags(rel)
    if t.get("type") != "multipolygon":
        continue
    rings = {"outer": [], "inner": []}
    for m in rel.findall("member"):
        role = m.get("role") or "outer"
        if role in rings and m.get("ref") in ways and m.get("type") == "way":
            rings[role].append(ways[m.get("ref")])
    outer = rings["outer"]
    holes = sh.union_all(list(polygonize(rings["inner"])))
    area = sh.union_all(list(polygonize(outer))).difference(holes)
    if t.get("building"):
        houses.append((area, t))
    if t.get("man_made") == "bridge":
        bridges.append(area)
    if t.get("natural") == "water":
        # Close truncated banks against the crop. Select channel faces by centreline.
        waters.append(area)
        network = sh.union_all([frame.boundary, *outer])
        for face in polygonize(network):
            if face.area < frame.area * 0.45 and any(
                face.intersection(a).length > 5 for a in axes
            ):
                waters.append(face.difference(holes))

# little-endian float32 position, normal, UV, RGB and material code
buf = bytearray()
pack = struct.Struct("<8fI").pack


def tri(a, b, c, color, normal=(0, 1, 0)):
    for x, y, z, u, v in (a, b, c):
        buf.extend(pack(x, y, z, *normal, u, v, color))


def slab(g, y, color, bottom=None, wall=0x897D72, floors=0):
    for p in parts(g.intersection(frame)):
        for f in sh.constrained_delaunay_triangles(p).geoms:
            points = sh.orient_polygons(f).exterior.coords[:3]
            tri(*[(x, y, z, x, z) for x, z in points], color)
        if bottom is None:
            continue
        for ring in [p.exterior, *p.interiors]:
            for (x, z), (X, Z) in zip(ring.coords, ring.coords[1:]):
                length = math.hypot(X - x, Z - z)
                if length < 0.001:
                    continue
                normal = ((Z - z) / length, 0, (x - X) / length)
                bays = round(length / 3.2) if floors else length
                a, b = (x, bottom, z, 0, 0), (X, bottom, Z, bays, 0)
                c, d = (X, y, Z, bays, floors), (x, y, z, 0, floors)
                tri(a, b, c, wall, normal)
                tri(c, d, a, wall, normal)


def crop(items):
    return sh.union_all(items).intersection(frame)


def roof_shell(outline, height, paint, mansard):
    """Triangulate nested eaves, break line and ridge, including courtyard edges."""

    def inset(d):
        return outline.buffer(-d, join_style="mitre", mitre_limit=2)

    lo, hi = 0, 7
    for _ in range(6):
        mid = (lo + hi) / 2
        if inset(mid).is_empty:
            hi = mid
        else:
            lo = mid
    if lo < 0.45:
        slab(outline, height, paint)
        return
    rings = [(0, height)]
    if mansard:
        rings.append((lo * 0.29, height + min(2.6, lo * 0.69)))
    rings.append((lo * 0.94, height + min(4.1, lo * (0.85 if mansard else 0.59))))
    outer = outline
    for (_, low), (d, high) in zip(rings, rings[1:]):
        inner = inset(d)
        edge = inner.boundary
        for patch in parts(outer.difference(inner).intersection(frame)):
            for f in sh.constrained_delaunay_triangles(patch).geoms:
                points = sh.orient_polygons(f).exterior.coords[:3]
                vertices = [
                    (x, high if edge.distance(sh.Point(x, z)) < 1e-5 else low, z, x, z)
                    for x, z in points
                ]
                a, b, c = vertices
                u, v, w = [b[i] - a[i] for i in range(3)]
                r, s, t = [c[i] - a[i] for i in range(3)]
                n = (s * w - t * v, t * u - r * w, r * v - s * u)
                length = math.hypot(*n)
                if length > 1e-7:
                    tri(a, b, c, paint, tuple(k / length for k in n))
        outer = inner
    slab(outer, rings[-1][1], paint)
    # Chimneys stay inside the top contour.
    for ridge in parts(outer):
        if ridge.area > 4:
            p = ridge.representative_point()
            chimney = sh.box(p.x - 0.55, p.y - 0.38, p.x + 0.55, p.y + 0.38)
            top = rings[-1][1] + 1.65
            slab(chimney, top, 0x76504A, height, 0x995E48)
            slab(
                chimney.buffer(0.1, join_style="mitre"),
                top + 0.17,
                0x473D39,
                top,
                0xDFBE95,
            )


def ornaments(area, h, floors, style):
    # Local X along the wall, local Z out into the street.
    for p in parts(area):
        for (x, z), (X, Z) in zip(p.exterior.coords, p.exterior.coords[1:]):
            length = math.hypot(X - x, Z - z)
            if length < 6 or not streets.intersects(sh.LineString([(x, z), (X, Z)])):
                continue
            dx, dz = (X - x) / length, (Z - z) / length

            def bar(u, width, start, end, low, high, color):
                corners = [
                    (x + a * dx + b * dz, z + a * dz - b * dx)
                    for a, b in [
                        (u - width / 2, start),
                        (u + width / 2, start),
                        (u + width / 2, end),
                        (u - width / 2, end),
                    ]
                ]
                slab(sh.Polygon(corners), high, color, low, color)

            bays = round(length / 3.2)
            step = length / bays
            floor = h / floors
            trim = 0xEFD9B6
            iron = 0x253139
            bar(length / 2, length, 0, 0.24, floor - 0.13, floor + 0.12, trim)
            for i in range(bays):
                u = (i + 0.5) * step
                if i % 4 == 0:
                    bar(i * step + 0.12, 0.32, 0, 0.17, 0.22, h - 0.12, trim)
                if i % 4 == style and floors >= 3:
                    bar(u, step * 0.94, 0, 1.14, floor + 0.12, floor + 0.39, trim)
                    for level in (0.48, 1.22):
                        bar(
                            u,
                            step * 0.91,
                            1,
                            1.08,
                            floor + level,
                            floor + level + 0.075,
                            iron,
                        )
                    for side in (-1, 1):
                        bar(
                            u + side * step * 0.44,
                            0.08,
                            0,
                            1.08,
                            floor + 1.22,
                            floor + 1.3,
                            iron,
                        )
                    for j in range(-3, 4):
                        bar(
                            u + j * step * 0.145,
                            0.047,
                            1,
                            1.08,
                            floor + 0.39,
                            floor + 1.24,
                            iron,
                        )
                elif style in (0, 2) and i % 3 == 1:
                    bar(
                        u,
                        step * 0.91,
                        0,
                        0.96,
                        floor * 0.73,
                        floor * 0.8,
                        0x9E4031 if style == 0 else 0x24605A,
                    )
                    for stripe in range(-2, 3):
                        bar(
                            u + stripe * step * 0.18,
                            step * 0.065,
                            0.958,
                            0.98,
                            floor * 0.73,
                            floor * 0.8,
                            0xF5E3BC,
                        )


water, deck, road = map(crop, (waters, bridges, roads))
land = frame.difference(water)
streets = road.buffer(9)
slab(land, 0, 0x1B6A690, -2)
slab(water, -1.6, 0x22C626F)
slab(deck, 0.035, 0x1979081, -0.55)
parks = crop(green).intersection(land)
slab(parks, 0.04, 0x84934D)
walk = crop(walks).intersection(land.union(deck))
slab(walk, 0.07, 0x1CFBCA1, 0.02)
slab(road, 0.085, 0x7777170)
palette = [0xE9BE82, 0xC98973, 0x9DB7AF, 0xE9CB9D, 0xB99280, 0x95AEBA, 0xC6C9A6]
count = 0
for area, t in houses:
    if area.intersection(frame).area < 1:
        continue
    levels = number(t.get("building:levels"), 1 if area.area < 120 else 4)
    h = max(2, number(t.get("height"), levels * 3.8))
    floors = max(1, round(h / 3.8))
    style = count % 4
    wall = palette[count % len(palette)]
    roof = 0x8000000 + [0x485966, 0x496E69, 0x895247, 0x555865, 0x657980][count % 5]
    slab(area, h, roof, 0, ((3 + style) << 24) + wall, floors)
    eaves = area.buffer(0.36, join_style="mitre", mitre_limit=2)
    slab(eaves, h + 0.21, roof, h - 0.19, 0xEFD7AF)
    if floors >= 2:
        roof_shell(eaves, h + 0.23, roof, style in (1, 2))
        ornaments(area, h, floors, style)
    count += 1

# Stone coping and iron rail on exposed banks only.
bank = water.boundary.difference(deck.buffer(0.5)).difference(
    frame.boundary.buffer(0.2)
)
slab(bank.buffer(0.36), 0.43, 0x94897F, 0)
slab(bank.buffer(0.045), 0.76, 0x283336, 0.69, 0x283336)
slab(bank.buffer(0.065), 1.1, 0x293838, 1, 0x293838)
for segment in sh.get_parts(bank):
    for i in range(math.ceil(segment.length / 1.8)):
        slab(
            segment.interpolate(i * 1.8).buffer(0.09, quad_segs=1),
            1.12,
            0x273333,
            0.4,
            0x273333,
        )

lamps = [
    nodes[n.get("id")]
    for n in root.findall("node")
    if tags(n).get("highway") == "street_lamp"
    and frame.contains(sh.Point(nodes[n.get("id")]))
]


def tree(pt, seed):
    slab(pt.buffer(0.19, quad_segs=1), 5, 0x684C3A, 0, 0x604633)
    for k in range(3):
        shade = [0x697D39, 0xA69B41, 0x89954A, 0xB77732, 0x57713F][(seed + k // 2) % 5]
        angle = k * 2.1 + seed
        x, z = pt.x + math.cos(angle) * 1.2, pt.y + math.sin(angle) * 1.2
        y = 5 + seed % 3 + k * 0.8

        def ring(radius, dy):
            return [
                (
                    x + radius * math.cos(i * math.pi / 4),
                    y + dy,
                    z + radius * math.sin(i * math.pi / 4),
                    0,
                    0,
                )
                for i in range(8)
            ]

        low, mid, high = ring(1.56, -1.62), ring(2.18, 0), ring(1.54, 1.98)
        for i in range(8):
            j = (i + 1) % 8
            theta = (i + 0.5) * math.pi / 4

            def normal(slope):
                scale = math.sqrt(1 - slope * slope)
                return (math.cos(theta) * scale, slope, math.sin(theta) * scale)

            tri(low[j], low[i], (x, y - 2.15, z, 0, 0), shade, normal(-0.91))
            for a, b, slope in [(low, mid, -0.34), (mid, high, 0.31)]:
                tri(a[i], a[j], b[i], shade, normal(slope))
                tri(b[i], a[j], b[j], shade, normal(slope))
            tri(high[i], high[j], (x, y + 2.86, z, 0, 0), shade, normal(0.86))


trees = 0
for node in root.findall("node"):
    if tags(node).get("natural") == "tree":
        pt = sh.Point(nodes[node.get("id")])
        if land.contains(pt) and frame.boundary.distance(pt) > 3.5:
            tree(pt, trees)
            trees += 1

# Populate lawns, keeping the crowns away from paths and walls.
built = sh.union_all([a for a, t in houses])
lawn = parks.difference(built.union(road).union(walk)).buffer(-3.5)
for p in parts(lawn):
    for i in range(round(p.area / 130)):
        pt = p.exterior.interpolate(i * 12 + 4)
        tree(pt, trees)
        trees += 1

# Regular lamp spacing on the pavement, avoiding street crossings.
clear = land.union(deck).difference(built.buffer(1.3)).difference(road.buffer(0.42))
pavement = walk.intersection(clear)
for line in sh.get_parts(road.boundary):
    for i in range(int(line.length / 28)):
        pt = line.interpolate(14 + i * 28)
        if pavement.is_empty or pavement.distance(pt) > 3:
            continue
        q = sh.ops.nearest_points(pt, pavement)[1]
        if all(q.distance(sh.Point(a)) > 16 for a in lamps):
            lamps.append((q.x, q.y))

# Follow the bank tangent and face the seat towards the water.
benches = 0
for segment in sh.get_parts(bank):
    for i in range(int(segment.length / 19)):
        d = 9 + i * 19
        a, b = segment.interpolate(d), segment.interpolate(d + 1)
        dx, dz = b.x - a.x, b.y - a.y
        if water.contains(sh.Point(a.x + dz, a.y - dx)):
            dx, dz = -dx, -dz
        center = sh.Point(a.x + dz, a.y - dx)
        if not clear.contains(center) or road.distance(center) < 1.2:
            continue
        if i % 2 == 0:
            if all(center.distance(sh.Point(point)) > 12 for point in lamps):
                lamps.append((center.x, center.y))
            continue

        def slat(left, right, near, far, bottom, top, color):
            outline = sh.Polygon(
                [
                    (center.x + u * dx + v * dz, center.y + u * dz - v * dx)
                    for u, v in [(left, near), (right, near), (right, far), (left, far)]
                ]
            )
            slab(outline, top, color, bottom, color)

        for side in (-0.76, 0.76):
            slat(side - 0.05, side + 0.05, -0.27, 0.28, 0, 0.49, 0x263336)
            slat(side - 0.05, side + 0.05, 0.2, 0.29, 0.49, 1.02, 0x263336)
        for j in range(3):
            slat(-1, 1, -0.28 + j * 0.17, -0.13 + j * 0.17, 0.49, 0.56, 0x985434)
            slat(-1, 1, 0.15, 0.21, 0.65 + j * 0.13, 0.76 + j * 0.13, 0xB16C39)
        benches += 1

print(
    f"{benches} benches, {width:.1f} x {depth:.1f} m, {count} buildings, {trees} trees, {len(lamps)} lamps, "
    f"{water.area:.0f} m² water, {deck.area:.0f} m² bridges, {len(buf)//108} triangles"
)
if bounds == default:
    assert count > 60 and water.area > 5000 and deck.area > 1000
    assert water.contains(sh.Point(97, 55)) and deck.contains(sh.Point(134, -123))
view = (140, -108, 70, -144)
if bounds != default:
    view = (0, 0, 0, -1)
    if not road.is_empty:
        a = road.representative_point()
        b = sh.Point(a.x, a.y - 5)
        view = (a.x, a.y, b.x, b.y)
(base / "demo/district.bin").write_bytes(
    struct.pack("<6fI", width, depth, *view, len(lamps))
    + b"".join(struct.pack("<ff", *point) for point in lamps)
    + buf
)
