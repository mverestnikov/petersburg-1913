"""Generate batched triangles in metres, X east, Z south."""

import gzip
import shutil
import math
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

import shapely as sh
from shapely.ops import polygonize
from backdrop import bake
from streets import Border, street_grid
from passages import Route, Vault, courtyard_links, crossings, lines

base = Path(__file__).parent
default = "30.31952,59.932005,30.32848,59.936495"
connector = sys.argv[1:2] == ["--island-link"]
bounds = sys.argv[1] if len(sys.argv) > 1 and not connector else default
west, south, east, north = map(float, bounds.split(","))
lat, lon = (south + north) / 2, (west + east) / 2
dx, dz = 111320 * math.cos(math.radians(lat)), 111412
width, depth = (east - west) * dx, (north - south) * dz
frame = sh.box(-width / 2, -depth / 2, width / 2, depth / 2)
source = Path(sys.argv[2]) if len(sys.argv)>2 else base / "district.osm.gz"
root = ET.ElementTree(ET.Element("osm")) if connector else ET.parse(gzip.open(source) if source.suffix == ".gz" else source)
output = Path(sys.argv[3]) if len(sys.argv)>3 else base / "demo"
if connector:
    output = Path(sys.argv[2])
output.mkdir(parents=True, exist_ok=True)
journey = "--strelka" in sys.argv
if journey:
    import itinerary
    frame = itinerary.extend(root.getroot(), base/"route.osm.gz", frame, output)
    # Retain the Kazan coordinate origin for the contact and water maps.
    width, depth = 2340., 2400.
    river_edges, route_solids = [], []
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
routes = []
services = []
public = []
boulevards = []
wood = []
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
        if (t.get("layer","0")=="0" and t.get("level","0")=="0"
                and kind!="steps" and t.get("bridge")!="yes"):
            mode="walk" if kind in ("footway","path","pedestrian") else "road"
            routes.append(Route(w.get("id"),line,size,mode,t.get("tunnel",t.get("covered",""))))
            if kind == "service" and not routes[-1].tag and 3 <= size <= 5:
                services.append(routes[-1])
        path = line.buffer(size / 2, quad_segs=3)
        (walks if kind in ("footway", "steps", "path", "pedestrian") else roads).append(
            path
        )
        if kind in ("primary", "secondary"):
            boulevards.append(path)
        if kind == "primary":
            wood.append(path)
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
    if journey and (t.get("landuse") in ("grass","flowerbed") or t.get("leisure") in ("park","garden")):
        green.append(area)
    if journey and rel.get("id") in itinerary.MONUMENTS:
        route_solids.append(area)
        continue
    if journey and rel.get("id") in itinerary.RIVERS:
        river_edges.extend(outer)
        continue
    if t.get("building"):
        houses.append((area, t))
    if t.get("man_made") == "bridge":
        bridges.append(area)
    if t.get("natural") == "water":
        # Close truncated banks against the crop. Select channel faces by centreline.
        waters.append(area)
        network = sh.union_all([frame.boundary, *outer])
        for face in polygonize(network):
            if face.area < (112500 if journey else frame.area * 0.45) and any(
                face.intersection(a).length > 5 for a in axes
            ):
                waters.append(face.difference(holes))

if connector:
    from island_walk import district
    frame, roads, walks, green, waters, houses, routes, reserved_walk = district()
    width, depth = 1600., 700.
    public = roads.copy()
    boulevards = roads[:2]

# little-endian float32 position, normal, UV, RGB and material code
# Shared prop transforms: metres, rotation about Y, horizontal scale.
props = {
    k: []
    for k in (
        "lamp",
        "tree",
        "balcony",
        "dormer",
        "bench",
        "awning",
        "chimney",
        "linden",
        "shrub",
        "flowers",
        "poster",
        "kiosk",
        "sign",
        "pot",
        "drain",
    )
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


def slab(g, y, color, bottom=None, wall=0x897D72, floors=0, spec=None, vault=None, project=None):
    for p in parts(g.intersection(frame)):
        for f in (
            sh.constrained_delaunay_triangles(p).geoms if color is not None else []
        ):
            points = sh.orient_polygons(f).exterior.coords[:3]
            uv = project(points) if project else points
            tri(*[(x, y, z, u, v) for (x,z), (u,v) in zip(points, uv)], color)
        if bottom is None:
            continue
        street = frontage(p, y, floors, *spec, vault) if spec else None
        for ring in [p.exterior, *p.interiors]:
            for (x, z), (X, Z) in zip(ring.coords, ring.coords[1:]):
                length = math.hypot(X - x, Z - z)
                if length < 0.001:
                    continue
                normal = ((Z - z) / length, 0, (x - X) / length)
                if vault and vault.wall(tri,(x,z),(X,Z),y,normal):
                    continue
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


def untrimmed(points):
    """Constant UV setback for turf away from paths, including tree pits."""
    return [(.24, 0.)] * len(points)


def clipped_lawn(patch):
    # The 16 mm exposed earth face belongs to the visual mesh. Keep the
    # original levels and footprints of the walking surfaces on both sides.
    slab(patch, .162, None, .146, 0x96E593F)
    # Only the verge needs a distance ramp. Measuring on the original
    # triangulation would give zero even in the middle of a broad lawn.
    inner = patch.buffer(-.24, quad_segs=1)
    edge = patch.boundary

    def setback(points):
        return [(edge.distance(sh.Point(p)), 0.) for p in points]

    slab(patch.difference(inner), .162, 0xB929752, project=setback)
    slab(inner, .162, 0xB929752, project=untrimmed)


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


exclusions = bytearray()


def frontage(p, h, floors, style, seed, vault):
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
            if vault:
                # Godot Basis(UP, atan2(nx,nz)).x runs opposite the ring tangent.
                half=line.length/(2*n)
                edge=sh.LineString([(point.x+nz*t,point.y-nx*t) for t in [-half,half]])
                for section in lines(edge.intersection(vault.reserve.buffer(.19))):
                    values=[edge.project(sh.Point(q))-half for q in section.coords]
                    exclusions.extend(struct.pack("<Iff",len(fronts),min(values),max(values)))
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


if journey:
    river = itinerary.neva(river_edges, frame)
    waters.append(river)
    houses = [(a,t) for a,t in houses if a.intersects(frame) and not a.is_empty]
    # The paved area and barriers should stop exactly at the wooden deck.
    bridges = [a for a in bridges if not a.intersects(itinerary.WORKS)]
    built = sh.union_all([a for a,t in houses]+route_solids)
else:
    built = sh.union_all([a for a, t in houses])
for link in courtyard_links(built, routes, services, frame):
    print("Inferred courtyard gate", link.osm)
    routes.append(link)
    roads.append(link.line.buffer(link.width / 2, quad_segs=3))
water, deck = map(crop, (waters, bridges))
if water.is_empty: water = sh.Polygon()
land = frame.difference(water)
avenues = sh.union_all(public)
# Join the carriageways before offsetting. No kerbs across junctions.
raw_road = sh.union_all(roads)
axes_road = raw_road.intersection(frame)
# On the joined maps, closing and simplifying an already clipped road
# rounds the cut by centimetres. That tiny inset creates a full-height
# kerb across the street. Clip last, with the smoothing outside the crop.
unsmoothed = raw_road.intersection(frame.buffer(1))
road = (
    unsmoothed.buffer(0.42, quad_segs=2)
    .buffer(-0.42, quad_segs=2)
    .simplify(0.09)
    .intersection(frame)
)
dry = land.union(deck)
if journey:
    walks.append(itinerary.LANDING)
walk = crop(walks).intersection(dry).difference(road)
parks = crop(green).intersection(land).difference(road.union(walk))
if journey:
    assert parks.intersection(itinerary.PATH).length < .05, "Walking guide crosses a lawn"
slab(land, 0, None, -3.55 if journey else -2, 0x9927673)
slab(water.difference(river) if journey else water, -1.6, 0x22C626F)
slab(deck, 0.023, None, -0.55, 0x9927673)
# One shared edge for the flags, cap, granite face, gutter and carriageway.
# Adjacent pieces meet flush instead of overlapping the road at corners.
grid = street_grid(routes, frame)
kerb = road.boundary.difference(frame.boundary.buffer(.001))
border = Border(kerb)
cap = kerb.buffer(.215, quad_segs=2).intersection(dry).difference(road)
gutter = kerb.buffer(.285, quad_segs=2).intersection(road)
pavement = dry.difference(road).difference(parks).difference(cap)
for patch in parts(parks.difference(cap)):
    clipped_lawn(patch)
# Keep gravel between lawns and end it before stone street approaches.
gravel = walk.intersection(parks.buffer(2.2)).difference(built.buffer(3)).intersection(pavement)
gravel = gravel.difference(road.buffer(1.65))
slab(gravel, .146, 0xFBFA582, project=grid)
slab(pavement.difference(gravel), .146, 0x1B2A38E, project=grid)
slab(cap, .146, 0xDA1988A, project=border)
border.faces(tri, .146, .03, road)
slab(gutter, .03, 0xE837A70, project=border)
# Keep crossings on the same stone courses. Reserve round fieldstone for
# service yards and wood blocks for primary boulevards (e.g. Nevsky).
carriageway = road.difference(gutter)
timber = sh.union_all(wood).intersection(carriageway)
setts = avenues.intersection(carriageway).difference(timber)
slab(carriageway.difference(timber).difference(setts), .03, 0x10998871, project=grid)
slab(setts, .03, 0x78F847A, project=grid)
slab(timber, .03, 0xC897B72, project=grid)
for line in sh.get_parts(kerb):
    for i in range(int(line.length / 32)):
        d = 16 + i * 32
        a, b = line.interpolate(d), line.interpolate(d + 0.5)
        for side in (-1, 1):
            q = sh.Point(
                a.x + side * (b.y - a.y) * .285, a.y - side * (b.x - a.x) * .285
            )
            if gutter.contains(q.buffer(.12)):
                instance("drain", q.x, 0.03, q.y, math.atan2(a.y - b.y, b.x - a.x))
                break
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
# Local origins at the dome axis and west end of the Nevsky shop front.
# Use the same projection as the OSM nodes on shifted crops.
landmarks = {
    "Казанский собор": (1, 30.324608, 59.934259, 81),
    "Дом Зингера": (2, 30.325535, 59.9356595, 65),
}
anchors = bytearray()
obstacles = route_solids.copy() if journey else []
monuments = []
passages = []
probes = bytearray()
cutouts = []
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
    hits = crossings(area, routes)
    hits = [r for r in hits if r.line.intersection(frame).length>.01]
    for r in hits:
        passages.append((r.osm,r.mode,r.width,r.line))
        for seg in lines(r.line.intersection(frame)):
            probes.extend(struct.pack("<IIf",int(r.osm),len(seg.coords),r.width if r.mode=="road" else 0))
            for x,z in seg.coords:
                probes.extend(struct.pack("<ff",x,z))
    name = t.get("name")
    if name in landmarks:
        kind, lng, latitude, reach = landmarks[name]
        x, z = (lng - lon) * dx, (lat - latitude) * dz
        if area.distance(sh.Point(x, z)) < 1 and frame.contains(area) and frame.boundary.distance(sh.Point(x,z)) > reach:
            monuments.append(area)
            anchors.extend(struct.pack("<Iff", kind, x, z))
            count += 1
            continue
    vault = Vault(area.intersection(frame),hits,h,style,wall,frame) if hits else None
    if vault:
        vault.build(tri,parts)
        cutouts.append(vault.cut)
    obstacles.append(area.difference(vault.cut) if vault else area)
    roof = 0x8000000 + [0x656C73, 0x536E65, 0x925B4D, 0x656C73, 0x536E65][seed % 5]
    slab(area, h, roof, 0, ((3 + style % 4) << 24) + wall, floors, (style, seed), vault)
    eaves = area.buffer(0.36, join_style="mitre", mitre_limit=2)
    slab(eaves, h + 0.21, roof, h - 0.19, 0xE7E1D2)
    if floors >= 2:
        roof_shell(eaves, h + 0.23, roof, style in (1, 2))

    count += 1

if bounds == default and not connector:
    assert {row[0] for row in struct.iter_unpack("<Iff", anchors)} == {1, 2}
(output / "landmarks.bin").write_bytes(anchors)
# Reuse Blender exports without tracking a second copy in the Web project.
assets = base / "demo/kazan_parts"
assets.mkdir(exist_ok=True)
for part in ("dome", "pediment", "capital", "pavilion"):
    shutil.copyfile(base.parent / f"game/assets/nevsky/{part}.glb", assets / f"{part}.glb")

(output / "portals.bin").write_bytes(exclusions)
(output / "probes.bin").write_bytes(probes)
clearance = sh.union_all(cutouts)
if connector:
    clearance = clearance.union(reserved_walk)
print("Passage segments",len(passages),"service",sum(r[1]=="road" for r in passages),
      "buildings with vaults",len(cutouts))
# Stone coping and iron rail on exposed banks only.
bank = water.boundary.difference(deck.buffer(0.5)).difference(
    frame.boundary.buffer(0.2)
)
if journey:
    bank = bank.difference(itinerary.FOOTWAY.buffer(.10)).difference(itinerary.WORKS)
slab(bank.buffer(0.38), 0.37, 0x9AC8C80, 0, 0x99A8580)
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


# Keep the approach to the north portico open through the centre of the garden.
axis = next((sh.LineString([(x + 11, z - 38), (x + 35, z - 121)])
             for kind, x, z in struct.iter_unpack("<Iff", anchors) if kind == 1), None)


def tree(pt, seed):
    instance(
        "linden" if seed % 3 == 0 else "tree",
        pt.x,
        0.14,
        pt.y,
        seed * 2.4,
        0.78 + seed % 7 * 0.067,
    )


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
        pt = p.exterior.interpolate((i + 0.35) / round(p.area / 130), normalized=True)
        if axis is not None and pt.distance(axis) < 10:
            continue
        tree(pt, trees)
        trees += 1

# Regular lamp spacing on the pavement, avoiding street crossings.
clear = land.union(deck).difference(built.buffer(1.3)).difference(road.buffer(0.42))
pavement = (
    crop(walks)
    .intersection(dry)
    .intersection(
        land.union(deck)
        .difference(built.buffer(1.3))
        .difference(axes_road.buffer(0.42))
    )
)
for line in sh.get_parts(axes_road.boundary):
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

        instance("bench", center.x, 0.146, center.y, math.atan2(-dz, dx))

for x, z in lamps:
    instance("lamp", x, 0.14, z)
# Street furnishings follow walking routes, shopfronts and corners.
occupied = [sh.Point(*pos).buffer(0.48) for pos in lamps]
for k in ("bench", "tree", "linden"):
    for tr in props[k]:
        x, _, z, _, _ = struct.unpack("<5f", tr)
        occupied.append(sh.Point(x, z).buffer(1.05))


def place(k, pt, angle, r, ground=0.146):
    if not clearance.is_empty and clearance.distance(pt)<r:
        return False
    if any(p.distance(pt) < r for p in occupied):
        return False
    if frame.boundary.distance(pt) < r or not frame.contains(pt):
        return False
    instance(k, pt.x, ground, pt.y, angle)
    occupied.append(pt.buffer(r))
    return True


# A second row on the road side of boulevard paths. Follow the outside
# verge of the mapped carriageway, leaving junctions and crossings open.
if "--avenue-trees" in sys.argv or connector:
    verges = parks.buffer(-.38).difference(
        built.buffer(3.4).union(walk.buffer(.65)).union(road.buffer(1.75))
    )
    existing = [sh.Point(x, z) for kind in ("tree", "linden")
                for x, _, z, _, _ in (struct.unpack("<5f", tr) for tr in props[kind])]
    boulevard = sh.union_all(boulevards).intersection(road)
    offsets = (2.75, 4.65, 9.) if connector else (2.35, 4.65)
    edges = sh.union_all([boulevard.buffer(d).boundary for d in offsets])
    for line in lines(edges.intersection(verges)):
        if line.length < 6:
            continue
        count_in_row = 1 + int((line.length - 6) / 8.5)
        for i in range(count_in_row):
            pt = line.interpolate((line.length - (count_in_row - 1)*8.5)/2 + i*8.5)
            if any(pt.distance(other)<5.5 for other in existing):
                continue
            if place("linden" if trees%3 else "tree", pt, trees*2.4, 1.65, .15):
                existing.append(pt)
                trees += 1

# Centre circular parterres on open grass. Low hedges follow path tangents.
for lawn_piece in parts(parks.difference(built).buffer(-1.3, quad_segs=2)):
    if lawn_piece.area < 5:
        continue
    if lawn_piece.area > 30:
        centre = sh.maximum_inscribed_circle(lawn_piece, tolerance=.35)
        place("flowers", sh.Point(centre.coords[0]), 0, 1.2, .162)
    border = lawn_piece.exterior
    for i in range(int(border.length / 2.6)):
        at = i * 2.6 + 1.3
        q = border.interpolate(at)
        if walk.distance(q) < 2.4 and built.distance(q) > 2:
            a, b = border.interpolate(at - .8), border.interpolate(at + .8)
            place("shrub", q, math.atan2(a.y - b.y, b.x - a.x), 1.1, .162)

space = dry.difference(road.union(parks).union(built))
# Retain a clear riverside promenade. Plant only in broad paved margins.
for segment in sh.get_parts(bank):
    for i in range(int(segment.length / 11)):
        a, b = [segment.interpolate(5 + i * 11 + d) for d in (0, 1)]
        for side in (-1, 1):
            q = sh.Point(
                a.x + (b.y - a.y) * 6.45 * side, a.y - (b.x - a.x) * 6.45 * side
            )
            if (
                space.contains(q.buffer(2.3))
                and walk.distance(q) > 0.5
                and water.distance(q) > 5
            ):
                if place("linden", q, i * 2.7, 2.4):
                    slab(q.buffer(1.2, quad_segs=3), 0.158, 0xB726342, project=untrimmed)
                    trees += 1
for tr in fronts:
    x, z, a, w, h, f, style, seed, side = struct.unpack("<5f4I", tr)
    if style == 6:
        continue

    def along(u, d):
        return sh.Point(
            x + u * math.cos(a) + d * math.sin(a), z - u * math.sin(a) + d * math.cos(a)
        )

    if style in (1, 2, 4, 5) and w > 10:
        for u in (-w * 0.5 + 1, w * 0.5 - 1):
            q = along(u, 1.18)
            if space.contains(q.buffer(0.72)):
                place("pot", q, a, 0.56)
    if w < 11:
        continue
    # Reserve the centre of the footway. A kiosk needs a wide forecourt.
    for k, r, d in [("kiosk", 2.3, 6.6), ("poster", 0.95, 3.8), ("sign", 0.68, 2.7)]:
        q = along((w * 0.5 - 1.6) * (1 if seed % 2 else -1), d)
        if not space.contains(q.buffer(r)) or walk.distance(q) > 4:
            continue
        if k == "sign" and side == 1:
            continue
        if k == "kiosk" and (walk.contains(q) or style not in (1, 2, 4, 5)):
            continue
        if k == "poster" and road.distance(q) > 4:
            continue
        if any(
            math.hypot(X - q.x, Z - q.y) < (68 if k == "kiosk" else 36)
            for X, _, Z, _, _ in map(lambda t: struct.unpack("<5f", t), props[k])
        ):
            continue
        if place(k, q, a, r):
            break
# Street objects placed from OSM or from regular intervals must also clear the mouth.
if journey:
    # Also keep the established promenade by the canal clear of new lamp posts.
    canal = sh.LineString([(112,-142),(105,-144)])
    clearance = sh.union_all([clearance, itinerary.PATH.buffer(1.18), canal.buffer(.35)])
for kind in ("lamp","tree","linden","bench","poster","kiosk","pot","shrub","sign"):
    def clear(record):
        x,_,z,_,_=struct.unpack("<5f",record)
        return clearance.is_empty or clearance.distance(sh.Point(x,z)) > (1.45 if kind in ("bench","kiosk") else .52)
    props[kind]=[r for r in props[kind] if clear(r)]
print({k: len(v) for k, v in props.items()})
print(
    f"{len(props['bench'])} benches, {width:.1f} x {depth:.1f} m, {count} buildings, {trees} trees, {len(props['lamp'])} lamps, "
    f"{water.area:.0f} m² water, {deck.area:.0f} m² bridges, {len(buf)//108} triangles"
)
if bounds == default and not journey and not connector:
    assert set(struct.unpack("<5f4I", record)[6] for record in fronts) == set(range(7))
    assert count == 98 and water.area > 5000 and deck.area > 1000
    assert water.contains(sh.Point(97, 55)) and deck.contains(sh.Point(134, -123))
view = (140, -108, 70, -144)
if bounds != default or connector:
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


(output / "district.bin").write_bytes(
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

if not connector:
    bake(base, frame, lon, lat, 111320 * math.cos(math.radians(lat)), 111412, output, Path(sys.argv[4]) if len(sys.argv)>4 else base / "horizon.json.gz")

# Vertical collision curtains retain courtyard rings and bridge openings.
def outline(shape):
    for polygon in parts(shape.intersection(frame)):
        for ring in [polygon.exterior, *polygon.interiors]:
            yield from zip(ring.coords, ring.coords[1:])


edges = bytearray()
open_water = water.difference(deck)
if journey:
    open_water = open_water.difference(itinerary.FOOTWAY)
for edge_type, shape in enumerate((sh.union_all(obstacles), open_water, frame, sh.union_all(monuments), road)):
    for (x,z), (u,v) in outline(shape.simplify(.06)):
        if math.hypot(u-x,v-z) > .001:
            edges.extend(struct.pack("<I4f", edge_type, x,z,u,v))
(output / "barriers.bin").write_bytes(edges)
