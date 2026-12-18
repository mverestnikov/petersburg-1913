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
public = []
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
        if sizes[kind] >= 5:
            public.append(path)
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
# Shared prop transforms: metres, rotation about Y, horizontal scale.
props = {
    k: [] for k in ("lamp", "tree", "balcony", "dormer", "bench", "awning", "chimney")
}


def instance(kind, x, y, z, angle=0, scale=1):
    if abs(x) < width / 2 - 0.65 and abs(z) < depth / 2 - 0.65:
        props[kind].append(struct.pack("<5f", x, y, z, angle, scale))


def bays_for(length, style):
    pitch = (3.25, 3.05, 3.75, 3.45)[style]
    return round(length / pitch) if length >= 2.35 else 0


buf = bytearray()
pack = struct.Struct("<8fI").pack


def tri(a, b, c, color, normal=(0, 1, 0)):
    for x, y, z, u, v in (a, b, c):
        buf.extend(pack(x, y, z, *normal, u, v, color))


def slab(g, y, color, bottom=None, wall=0x897D72, floors=0, spec=None):
    for p in parts(g.intersection(frame)):
        for f in sh.constrained_delaunay_triangles(p).geoms:
            points = sh.orient_polygons(f).exterior.coords[:3]
            tri(*[(x, y, z, x, z) for x, z in points], color)
        if bottom is None:
            continue
        street = frontage(p, y, floors, *spec) if spec else None
        for ring in [p.exterior, *p.interiors]:
            for (x, z), (X, Z) in zip(ring.coords, ring.coords[1:]):
                length = math.hypot(X - x, Z - z)
                if length < 0.001:
                    continue
                normal = ((Z - z) / length, 0, (x - X) / length)
                bays = bays_for(length, (wall >> 24) - 3) if floors else length
                a, b = (x, bottom, z, 0, 0), (X, bottom, Z, bays, 0)
                c, d = (X, y, Z, bays, floors), (x, y, z, 0, floors)
                face = wall if not floors or bays else wall & 0xFFFFFF
                if street is not None and street.contains(
                    sh.Point((x + X) / 2, (z + Z) / 2)
                ):
                    face = wall & 0xFFFFFF
                tri(a, b, c, face, normal)
                tri(c, d, a, face, normal)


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
            instance("chimney", p.x, rings[-1][1] - 0.4, p.y)


# Only simplify for finding contiguous frontage. Keep every OSM vertex in the mesh.
fronts = []
decorated = set()


def frontage(p, h, floors, style, seed):
    coords = list(p.exterior.simplify(0.035).coords)
    runs = []
    yard = []
    for a, b in zip(coords, coords[1:]):
        line = sh.LineString([a, b])
        m = line.centroid
        size = line.length
        if size < 3 or h < 2.8 or frame.boundary.distance(m) < 0.1:
            continue
        nx, nz = (b[1] - a[1]) / size, (a[0] - b[0]) / size
        ray = sh.LineString([(m.x + nx * d, m.y + nz * d) for d in (0.1, 36)])
        street = ray.intersection(avenues)
        obstacle = ray.intersection(built)
        if obstacle.is_empty or m.distance(obstacle) > 2.0:
            yard.append((line, nx, nz))
        if street.is_empty or size < 6 or h < 3.1:
            continue
        if not obstacle.is_empty and m.distance(obstacle) < m.distance(street):
            continue
        runs.append((line, nx, nz))
    if not runs and yard:
        runs = [max(yard, key=lambda r: r[0].length)]
        style = 6
    if not runs:
        # Tiny sheds and clipped slivers cannot fit a doorway. Follow the
        # footprint with a stepped coping, never invent a street entrance.
        slab(p.buffer(0.21), h - 0.36, 0x8C857C, h - 0.48, 0x8C857C)
        slab(p.buffer(0.29), h - 0.19, 0xE7E1D2, h - 0.36, 0xE7E1D2)
        return None
    decorated.add(count)
    crowned = False
    for line, nx, nz in sorted(runs, key=lambda r: -r[0].length):
        corner = 0
        if floors >= 3 and line.length >= 10 and not crowned:
            for other, u, v in runs:
                if abs(nx * u + nz * v) > 0.55:
                    continue
                if line.coords[0] == other.coords[-1] and u * nz - v * nx > 0:
                    corner = 1
                if line.coords[-1] == other.coords[0] and nx * v - nz * u > 0:
                    corner = -1
            crowned = bool(corner)
        n = math.ceil(line.length / 43)
        for i in range(n):
            point = line.interpolate((i + 0.5) / n, normalized=True)
            side = (
                corner if (i == 0 and corner == 1 or i == n - 1 and corner == -1) else 0
            )
            fronts.append(
                struct.pack(
                    "<5f4I",
                    point.x + 0.04 * nx,
                    point.y + 0.04 * nz,
                    math.atan2(nx, nz),
                    line.length / n,
                    h,
                    floors,
                    5 if side else style,
                    seed + i,
                    side + 1,
                )
            )
    return sh.union_all([r[0] for r in runs]).buffer(0.05)


water, deck, road = map(crop, (waters, bridges, roads))
land = frame.difference(water)
avenues = sh.union_all(public)
built = sh.union_all([a for a, t in houses])
slab(land, 0, 0x1BAAA99, -2, 0x9927673)
slab(water, -1.6, 0x22C626F)
slab(deck, 0.035, 0x1B9A797, -0.55, 0x9927673)
parks = crop(green).intersection(land)
slab(parks, 0.04, 0x999858)
walk = crop(walks).intersection(land.union(deck))
slab(walk, 0.07, 0x1CDB9A5, 0.02)
slab(road, 0.085, 0x776737A)
# Stratified sampling of the supplied wall palette by footprint, not facade area.
palette = [
    (35, [0xE3C681, 0xC6A063, 0xD4BC98]),
    (60, [0xE5D9BE, 0xC5B29A]),
    (75, [0xD9AD91, 0xC89B98, 0xB67F68, 0x985B4D]),
    (85, [0xA4B29B, 0x929B79, 0x819F96]),
    (93, [0xA9C3CE, 0x8C9FAB]),
    (100, [0xB8B8B1, 0xA59B8D]),
]
visible = [(a, t) for a, t in houses if a.intersection(frame).area >= 1]
visible.sort(key=lambda pair: (round(pair[0].area * 7919) % 10007, pair[0].length))
painted = []
count = 0
for area, t in visible:
    levels = number(t.get("building:levels"), 1 if area.area < 120 else 4)
    h = max(2, number(t.get("height"), levels * 3.8))
    floors = max(1, round(h / 3.8))
    # Choose by tags and dimensions, not position in the extract.
    seed = round(area.area * 10) + round(area.length)
    style = {
        "classicism": 0,
        "eclecticism": 1,
        "art_nouveau": 2,
        "neoclassicism": 3,
    }.get(t.get("building:architecture"), seed % 4)
    if (
        1895 <= number(t.get("start_date"), 0) <= 1913
        and "building:architecture" not in t
    ):
        style = 2
    if (
        floors >= 3
        and "building:architecture" not in t
        and (t.get("building") in ("retail", "commercial") or seed % 9 == 0)
    ):
        style = 4
    colors = next(
        colors
        for limit, colors in palette
        if (count + 0.5) * 100 / len(visible) < limit
    )
    wall = colors[seed % len(colors)]
    painted.append((area, wall))
    roof = 0x8000000 + [0x656C73, 0x536E65, 0x925B4D, 0x656C73, 0x536E65][seed % 5]
    slab(area, h, roof, 0, ((3 + style % 4) << 24) + wall, floors, (style, seed))
    eaves = area.buffer(0.36, join_style="mitre", mitre_limit=2)
    slab(eaves, h + 0.21, roof, h - 0.19, 0xE7E1D2)
    if floors >= 2:
        roof_shell(eaves, h + 0.23, roof, style in (1, 2))

    count += 1

# Stone coping and iron rail on exposed banks only.
bank = water.boundary.difference(deck.buffer(0.5)).difference(
    frame.boundary.buffer(0.2)
)
slab(bank.buffer(0.38), 0.32, 0x9AC8C80, 0, 0x99A8580)
slab(bank.buffer(0.05), 1.22, 0x303632, 1.15, 0x303632)
for segment in sh.get_parts(bank):
    for a, b in zip(segment.coords, segment.coords[1:]):
        x, z = a
        X, Z = b
        length = math.dist(a, b)
        if length < 0.01:
            continue
        normal = ((Z - z) / length, 0, (x - X) / length)
        repeat = max(1, round(length / 1.82))
        q, r = (x, 0.32, z, 0, 0), (X, 0.32, Z, repeat, 0)
        s, t = (X, 1.16, Z, repeat, 1), (x, 1.16, z, 0, 1)
        tri(q, r, s, 0xA302D39, normal)
        tri(s, t, q, 0xA302D39, normal)

lamps = [
    nodes[n.get("id")]
    for n in root.findall("node")
    if tags(n).get("highway") == "street_lamp"
    and frame.contains(sh.Point(nodes[n.get("id")]))
]


def tree(pt, seed):
    instance("tree", pt.x, 0, pt.y, seed * 2.4, 0.84 + seed % 5 * 0.055)


trees = 0
for node in root.findall("node"):
    if tags(node).get("natural") == "tree":
        pt = sh.Point(nodes[node.get("id")])
        if land.contains(pt) and frame.boundary.distance(pt) > 3.5:
            tree(pt, trees)
            trees += 1

# Populate lawns, keeping the crowns away from paths and walls.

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

        instance("bench", center.x, 0, center.y, math.atan2(-dz, dx))

for x, z in lamps:
    instance("lamp", x, 0, z)
print({k: len(v) for k, v in props.items()})
print(
    f"{len(props['bench'])} benches, {width:.1f} x {depth:.1f} m, {count} buildings, {trees} trees, {len(props['lamp'])} lamps, "
    f"{water.area:.0f} m² water, {deck.area:.0f} m² bridges, {len(buf)//108} triangles"
)
if bounds == default:
    assert set(struct.unpack("<5f4I", record)[6] for record in fronts) == set(range(7))
    assert count == 98 and water.area > 5000 and deck.area > 1000
    assert water.contains(sh.Point(97, 55)) and deck.contains(sh.Point(134, -123))
view = (140, -108, 70, -144)
if bounds != default:
    view = (0, 0, 0, -1)
    if not road.is_empty:
        a = road.representative_point()
        b = sh.Point(a.x, a.y - 5)
        view = (a.x, a.y, b.x, b.y)


def reflection_map():
    """Bake only water texels. RGB is nearest facade, alpha is bank distance."""
    import numpy as np

    # Roughly one sample per metre with a cap for larger areas.
    nx, nz = min(768, math.ceil(width)), min(768, math.ceil(depth))
    image = np.zeros((nz, nx, 4), dtype=np.uint8)
    if water.is_empty or not painted:
        return struct.pack("<II", nx, nz) + image.tobytes()
    x, z = np.meshgrid(
        ((np.arange(nx) + 0.5) / nx - 0.5) * width,
        ((np.arange(nz) + 0.5) / nz - 0.5) * depth,
    )
    mask = sh.contains_xy(water.buffer(1.6), x, z)
    points = sh.points(x[mask], z[mask])
    ids = sh.STRtree([p for p, c in painted]).nearest(points)
    colors = np.array([[(c >> 16) & 255, (c >> 8) & 255, c & 255] for p, c in painted])
    image[mask, :3] = colors[ids]
    image[mask, 3] = np.clip(sh.distance(water.boundary, points) * 22, 0, 255)
    return struct.pack("<II", nx, nz) + image.tobytes()


(base / "demo/district.bin").write_bytes(
    struct.pack("<6f", width, depth, *view)
    + struct.pack("<I", len(fronts))
    + b"".join(fronts)
    + b"".join(
        struct.pack("<I", len(items)) + b"".join(items) for items in props.values()
    )
    + reflection_map()
    + buf
)

print(len(decorated), "buildings with 3D modules", len(fronts), "fronts")
