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


water, deck, road = map(crop, (waters, bridges, roads))
land = frame.difference(water)
slab(land, 0, 0x1B7A999, -2)
slab(water, -1.6, 0x235717B)
slab(deck, 0.035, 0x1979081, -0.55)
slab(crop(green).intersection(land), 0.04, 0x839257)
slab(crop(walks).intersection(land.union(deck)), 0.07, 0x1D7C6A9, 0.02)
slab(road, 0.085, 0x17A7670)
palette = [0xEDD2A1, 0xE5B78F, 0xB9C6AE, 0xE5C79A, 0xD19C87, 0xACC4C8]
count = 0
for area, t in houses:
    if area.intersection(frame).area < 1:
        continue
    levels = number(t.get("building:levels"), 1 if area.area < 120 else 4)
    h = max(2, number(t.get("height"), levels * 3.8))
    wall = palette[count % len(palette)]
    roof = [0x566268, 0x637576, 0x785952][count % 3]
    slab(area, h, roof, 0, 0x3000000 + wall, max(1, round(h / 3.8)))
    slab(area.buffer(0.32, join_style="mitre"), h + 0.42, roof, h - 0.14, 0xF5DFBA)
    count += 1

# Stone coping and iron rail on exposed banks only.
bank = water.boundary.difference(deck.buffer(0.5)).difference(
    frame.boundary.buffer(0.2)
)
slab(bank.buffer(0.36), 0.43, 0x94897F, 0)
slab(bank.buffer(0.065), 1.1, 0x293838, 1)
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
trees = 0
for node in root.findall("node"):
    if tags(node).get("natural") != "tree":
        continue
    pt = sh.Point(nodes[node.get("id")])
    if land.contains(pt):
        slab(pt.buffer(0.17, quad_segs=1), 4, 0x634936, 0, 0x634936)
        shade = [0x688146, 0x87964E, 0x53704A][trees % 3]
        slab(pt.buffer(2, quad_segs=2), 7 + trees % 3, shade, 3, shade)
        trees += 1

print(
    f"{width:.1f} x {depth:.1f} m, {count} buildings, {trees} trees, "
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
