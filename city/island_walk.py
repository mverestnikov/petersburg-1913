"""Bake the V.O. connector separately from the existing Neva shoreline."""

import gzip
import json
import math
import struct
import xml.etree.ElementTree as ET

import shapely as sh
from shapely.affinity import translate

from itinerary import POINTS, STOPS, bridge

VO_BOUNDS = (30.27445, 59.93635, 30.27925, 59.93835)
LAT, LON = 59.93425, 30.324
DX, DZ = 111320 * math.cos(math.radians(LAT)), 111412

# X east, Z south, in the existing Neva scene. Surveyed against the named
# OSM ways in the two checked-in extracts (see city/SOURCE).
APPROACH = [
    "bolshoy", (-2648, -320), (-2520, -395), (-2422, -455),
    (-2350, -495), (-2290, -530), (-2208, -579), (-2070, -660),
    (-1924, -746), (-1864, -781), "kadetskaya",
    (-1817, -741), (-1769, -658), (-1710, -556), (-1660, -470),
    "university", (-1620, -436.8), (-1441, -538), (-1408, -556),
    (-1289, -631), (-1216, -676), (-1170, -706), (-1129, -736),
    (-1087, -773), (-1042, -823), (-1019, -859), (-1019, -881),
    (-1006, -915), "spit",
]


# Separate the carriageways from the promenade. The old walking route
# starts on the boulevard, doubles back at the Spit and follows the pavement
# past the cars. Use the same metre grid for the road, map and turn guide.
MOTOR_STOPS = STOPS | {
    "motor": ("Большой проспект", (-2660.9, -322.56)),
    "lines": ("Направо · 1-я и Кадетская", (-1852, -801)),
    "quay": ("Налево · Университетская наб.", (-1643, -439)),
    "west": ("Стрелка · выйти у моста", (-1026, -864)),
    "east": ("Автомобиль · Дворцовый пр.", (-806.7, -647)),
    "nevsky": ("Налево · Невский проспект", (-645, -307)),
    "police": ("Полицейский мост", (-244, -212)),
    "park": ("Казанская пл. · выйти", (38, -139)),
}
MOTOR = [
    "motor", "lines", *APPROACH[11:15], "quay", *APPROACH[16:24], (-1050, -815), (-1045, -824),
    (-1035, -845), "west",
    bridge(-142), "deck", "bank", bridge(139), "east",
    (-788, -626), (-654, -451), (-642, -430), (-641, -410),
    (-651, -365), (-656, -334), (-654, -322), (-650, -313), "nevsky",
    (-490, -269.5), (-362, -239.5), "police", "park", (37, -132),
    *POINTS[POINTS.index("square"):],
]


def polygons(geometry):
    if geometry.geom_type == "Polygon":
        if not geometry.is_empty:
            yield geometry
    elif hasattr(geometry, "geoms"):
        for part in geometry.geoms:
            yield from polygons(part)


def bake(source, out):
    west, south, east, north = VO_BOUNDS
    vo_lat = (south+north)/2
    offset = ((west+east-2*LON)*DX/2, (LAT-vo_lat)*DZ)
    half_x = (east-west)*111320*math.cos(math.radians(vo_lat))/2
    half_z = (north-south)*DZ/2
    vo = sh.box(offset[0]-half_x, offset[1]-half_z, offset[0]+half_x, offset[1]+half_z)
    stops = STOPS | {
        "bolshoy": ("Большой проспект · 12–13-я линии", (offset[0]-27.6, offset[1]+32)),
        "kadetskaya": ("1-я и Кадетская линии", (-1847, -793)),
        "university": ("Университетская набережная", (-1643, -439)),
    }
    itinerary = APPROACH + POINTS[POINTS.index("spit")+1:]
    points = [stops[p][1] if isinstance(p, str) else p for p in itinerary]
    motor = [MOTOR_STOPS[p][1] if isinstance(p, str) else p for p in MOTOR]
    axis = sh.LineString(motor[:MOTOR.index("west")+1])
    walk = sh.LineString(points[:len(APPROACH)])
    # Keep both lanes and the pre-existing footpath open at the crop.
    strip = axis.buffer(12, quad_segs=2).union(walk.buffer(10, quad_segs=2))
    from itinerary import route_frame
    old = route_frame(sh.box(-.00448*DX,-.002245*DZ,.00448*DX,.002245*DZ))
    clip = vo.union(old)
    # Use the measured boundary segments from each baked scene. Open only
    # those pieces of the artificial crop wall that cross the connector.
    def open_boundary(prefix, shift, destination):
        source_faces = (out / (prefix+"barriers.bin")).read_bytes()
        # Road outlines also include the artificial edge of each tile.
        seam = translate(clip.boundary.intersection(strip), -shift[0], -shift[1]).buffer(.1)
        with destination.open("wb") as f:
            for kind,x,z,u,v in struct.iter_unpack("<I4f", source_faces):
                line = sh.LineString([(x,z),(u,v)])
                if kind == 2:
                    line = translate(translate(line, *shift).difference(strip), -shift[0], -shift[1])
                elif kind == 4:
                    line = line.difference(seam)
                for part in sh.get_parts(line):
                    if not part.is_empty:
                        a,b = part.coords[0], part.coords[-1]
                        f.write(struct.pack("<I4f",kind,*a,*b))

    open_boundary("vo_", offset, out/"walk_vo_barriers.bin")
    open_boundary("route_", (0,0), out/"walk_route_barriers.bin")
    # The connector is a simplified paved carriageway with wider margins
    # at the two joins. A 3 cm overlap seals float-rounding at the seams.
    quay = sh.LineString(points[APPROACH.index("university"):len(APPROACH)])
    # Inland frontage near the quay. The wider shoulder on the other
    # streets gives the simplified building blocks a continuous base.
    mainland_streets = sh.LineString(points[:APPROACH.index("university")+1])
    shoulder = mainland_streets.buffer(34,quad_segs=2).union(
        quay.buffer(-32,single_sided=True))
    pavement = strip.union(shoulder).difference(clip.buffer(-.03))
    road = axis.buffer(5.5, quad_segs=3).intersection(pavement)
    # The second lane at the east edge of the detailed crop merges into
    # the connector. Keep its asphalt continuous through the join.
    merge = sh.LineString([(-2510, -422), (-2495, -431), (-2410, -471)])
    road = road.union(merge.buffer(4).intersection(pavement))
    with (out/"walk_route_barriers.bin").open("ab") as f:
        for part in sh.get_parts(road.boundary.difference(clip.buffer(.1))):
            for a, b in zip(part.coords, part.coords[1:]):
                f.write(struct.pack("<I4f", 4, *a, *b))
    neighbourhood = axis.buffer(55, quad_segs=2).difference(clip)
    buildings = []
    seen = set()
    bank_segments = []
    for name in ("route", "bolshoy"):
        with gzip.open(source / (name+".osm.gz")) as stream:
            root = ET.parse(stream).getroot()
        nodes = {n.get("id"): ((float(n.get("lon"))-LON)*DX, (LAT-float(n.get("lat")))*DZ)
                 for n in root.findall("node")}
        for way in root.findall("way"):
            tags = {t.get("k"): t.get("v") for t in way.findall("tag")}
            refs = [n.get("ref") for n in way.findall("nd")]
            osm_id = way.get("id")
            if name == "route" and osm_id in {"1172768016","1172768015","1172768013"}:
                bank_segments.append(sh.LineString([nodes[ref] for ref in refs]))
            if osm_id in seen or not tags.get("building") or len(refs)<4 or refs[0]!=refs[-1]:
                continue
            seen.add(osm_id)
            footprint = sh.Polygon([nodes[ref] for ref in refs]).buffer(0)
            if footprint.area < 18 or not footprint.intersects(neighbourhood):
                continue
            if footprint.intersects(clip) or footprint.intersects(strip):
                continue
            levels = tags.get("building:levels", "")
            height = 3.6 * max(1, min(6, int(levels))) if levels.isdigit() else 12.
            buildings.append((footprint,height))

    ground, carriageway, fabric, walls = [], [], [], []

    def faces(shape, height, dest):
        for polygon in polygons(shape):
            for face in sh.constrained_delaunay_triangles(polygon).geoms:
                dest.extend((x,height,z) for x,z in sh.orient_polygons(face).exterior.coords[:3])

    # Connect the surveyed stone edge to the quay carriageway where the
    # cached river relation supplies its bank. Keep the existing bank east
    # of the seam and leave the river surface outside the apron.
    for segment in bank_segments:
        coords = list(segment.coords)
        projected = [quay.interpolate(quay.project(sh.Point(p))).coords[0] for p in coords]
        apron = sh.Polygon(coords + projected[::-1]).buffer(0).difference(clip)
        pavement = pavement.union(apron)
    faces(pavement.difference(road), .146, ground)
    faces(road, .035, carriageway)
    for footprint,height in buildings:
        faces(footprint,height,fabric)
        for polygon in polygons(sh.orient_polygons(footprint)):
            for ring in (polygon.exterior,*polygon.interiors):
                for (x,z),(u,v) in zip(ring.coords,ring.coords[1:]):
                    a,b,c,d = (x,0,z),(u,0,v),(x,height,z),(u,height,v)
                    fabric.extend((a,b,c,b,d,c))
                    walls.extend((a,b,c,b,d,c))

    with (out/"island_walk.bin").open("wb") as f:
        for batch in (ground,carriageway,fabric,walls):
            f.write(struct.pack("<I",len(batch)))
            for vertex in batch:
                f.write(struct.pack("<3f",*vertex))
    record = dict(offset=offset, points=points, stops={
        key: [i, stops[key][0]] for i,key in enumerate(itinerary) if isinstance(key,str)
    })
    record["motor"] = motor
    record["motor_stops"] = {
        p: [i, MOTOR_STOPS[p][0]] for i,p in enumerate(MOTOR) if isinstance(p,str)
    }
    (out/"island_walk.json.bin").write_text(json.dumps(record,ensure_ascii=False),encoding="utf-8")
    print(f"Island connection: {axis.length:.0f} m, {len(buildings)} mapped buildings")
