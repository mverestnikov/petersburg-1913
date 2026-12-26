"""Bake the V.O. connector separately from the existing Neva shoreline."""

import json
import math
import struct

import shapely as sh
from shapely.affinity import translate

from itinerary import POINTS, STOPS, bridge, route_frame
from passages import Route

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


# Keep local coordinates small for the contact atlas and relief texture.
CENTER = (-1810, -610)


def geometry():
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
    old = route_frame(sh.box(-.00448*DX,-.002245*DZ,.00448*DX,.002245*DZ))
    clip = vo.union(old)
    return offset, stops, itinerary, points, motor, axis, walk, strip, clip


def district():
    """Feed the same road, house, roof and street furniture baker as V.O.

    Modern OSM extracts cover the ends but omit most of the intervening
    blocks. These are inferred plots along the measured axes, not surveyed
    historical monuments. Clip each plot to the original walking corridor.
    """
    _, _, _, points, motor, axis, walk, strip, clip = geometry()
    avenue = sh.LineString(motor[:2])
    lines = sh.LineString(motor[1:7])
    quay = sh.LineString(motor[6:15])
    mainland = sh.LineString(points[:APPROACH.index("university")+1])
    shoulder = mainland.buffer(41, quad_segs=2).union(quay.buffer(-32, single_sided=True))
    # A narrow non-walkable band outside the granite edge gives the
    # standard quay baker its water boundary, including the two landings.
    edge = quay.offset_curve(11.7, join_style="mitre")
    coast = list(edge.coords)
    coast[0] = (coast[0][0]-55, coast[0][1]-5)
    water = sh.Polygon(coast + [(coast[-1][0]+90, -250), (coast[0][0]-20, -250)]).buffer(0)
    area = shoulder.union(strip).union(quay.buffer(14, single_sided=True))
    frame = area.difference(clip.buffer(-.03))
    roads, routes, lawns, paths, houses = [], [], [], [], []

    def local(shape):
        return translate(shape,-CENTER[0],-CENTER[1])

    def street(line, width):
        routes.append(Route(str(len(routes)), local(line), width, "road", ""))
        roads.append(line.buffer(width/2,quad_segs=3))

    # The baked V.O. lane centres at X=-2495.75 are Z=-420.85 and
    # -430.04. Ease the 53 cm lateral offset out past the tile edge.
    lead = avenue.offset_curve(-.53)
    lanes = sh.LineString([lead.coords[0], lead.interpolate(200),
                           avenue.interpolate(240), motor[1]])
    street(lanes, 6.52)
    street(lanes.offset_curve(-7.92), 6.52)
    street(lines, 12.4)
    street(quay, 13.6)
    # Taper the last 48 m to the measured kerb endpoints on the diagonal
    # cut at the Spit. Extend the two sides beyond the cut for the baker.
    approach = sh.LineString(motor[6:13])
    opening = [(-1136.85, -743.72), (-1126.94, -731.56)]
    end = [(x+3, z-2.2) for x, z in opening]
    apron = sh.Polygon([approach.offset_curve(-6.8).coords[-1],
                        opening[0], *end, opening[1],
                        approach.offset_curve(6.8).coords[-1]])
    roads[-1] = approach.buffer(6.8, quad_segs=3).union(apron)
    street(sh.LineString([avenue.interpolate(245),motor[1]]).offset_curve(-4), 8)
    street(sh.LineString([motor[1], lines.interpolate(15)]), 16)
    # Extend the quay through the junction into the street beyond view.
    street(sh.LineString([(-1680,-442),motor[6]]), 11)
    for line, stations in [(avenue,[296,449,604,759,938]),(lines,[145,290]),(quay,[118,278,441,555])]:
        for d in stations:
            a, b = line.interpolate(d-1), line.interpolate(d+1)
            normal = complex(b.y-a.y,a.x-b.x)
            normal /= abs(normal)
            mid = complex(*line.interpolate(d).coords[0])
            left = mid + normal*50
            right = mid - normal*(1 if line is quay else 50)
            street(sh.LineString([(left.real,left.imag),(right.real,right.imag)]), 7)
    road = sh.union_all(roads)
    # Keep a planted walk on the boulevard, and a broad promenade between
    # the paved carriageway and the river parapet.
    lawns.append(avenue.offset_curve(8.5).buffer(4.4).difference(road.buffer(1.2)))
    paths.append(walk.buffer(1.65))
    paths.extend([road.buffer(1.75).difference(road.buffer(.6)),quay.offset_curve(9).buffer(1.4)])
    reserve = road.buffer(2.9, join_style="mitre").union(walk.buffer(2.3))
    lots = frame.difference(water).difference(reserve).difference(clip.buffer(.3))
    # Break the long frontages into adjoining houses. Leave cross streets
    # and the sightline along the Neva open. The generic facade kit uses
    # the same wall colours, shopfronts, cornices and roof profiles as V.O.
    def row(line, side, setback, depth, start, end):
        nonlocal lots
        d, i = start, 0
        while d < end-5:
            following = min(end,d+(26,32,24,38,28,34,22)[i%7])
            if end-following < 12:
                following=end
            a, b = line.interpolate(d), line.interpolate(following)
            v = complex(b.x-a.x,b.y-a.y)
            v /= abs(v)
            n = v*1j*side
            def vertex(p, offset):
                z = complex(p.x,p.y)+n*offset
                return (z.real,z.imag)
            front = setback+(.0,.45,.2,.0,.8)[i%5]
            plot = sh.Polygon([vertex(a,front),vertex(b,front),vertex(b,depth),vertex(a,depth)])
            for part in polygons(plot.intersection(lots)):
                if part.area<68 or part.buffer(-2).is_empty:
                    continue
                shape = part.simplify(.12)
                levels = (4,5,4,3,4,4,5)[(i+side)%7]
                houses.append((local(shape),{"building":"yes","building:levels":str(levels)}))
                lots=lots.difference(shape.buffer(.04,join_style="mitre"))
            i+=1
            d=following
    row(avenue,-1,16,32,156,avenue.length)
    row(avenue,1,15,34,156,avenue.length-12)
    # Close the vista across the T-junction with a return frontage.
    back = sh.LineString([(-1869,-830), motor[1], motor[2]])
    row(back,-1,13,29,0,back.length)
    row(lines,-1,12.5,31,back.length-34,lines.length-12)
    row(lines,1,12.5,31,12,lines.length-12)
    row(quay,-1,13.2,31,14,quay.length)
    # Clearance for the pedestrian line and turning envelopes, including
    # where the two paths diverge around the old boulevard trees.
    clearance = walk.buffer(1.35).union(axis.buffer(3.6))
    return (local(frame), [local(x) for x in roads], [local(x) for x in paths],
            [local(x) for x in lawns], [local(water)], houses, routes, local(clearance))


def bake(source, out):
    offset, stops, itinerary, points, motor, axis, walk, strip, clip = geometry()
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
    # Compare both ends of each road opening after kerb smoothing. A
    # centreline test misses a step at the divider or the outside gutter.
    def road_ends(prefix, shift):
        edges = []
        for kind, x, z, u, v in struct.iter_unpack("<I4f", (out/(prefix+"_barriers.bin")).read_bytes()):
            if kind != 4:
                continue
            a = sh.Point(x+shift[0], z+shift[1])
            b = sh.Point(u+shift[0], v+shift[1])
            if strip.contains(a) and clip.boundary.distance(a)<.06 and clip.boundary.distance(b)>.12:
                edges.append(a)
            if strip.contains(b) and clip.boundary.distance(b)<.06 and clip.boundary.distance(a)>.12:
                edges.append(b)
        return edges

    original = road_ends("vo", offset) + road_ends("route", (0,0))
    joins = road_ends("link", CENTER)
    assert len(joins) == 6, joins
    for edge in joins:
        assert min(edge.distance(p) for p in original)<.15, f"Kerb out of alignment at {edge}"

    # Remove only the artificial cut faces at the two connections.
    # All building, water and street outlines come from the district bake.
    seam = translate(clip.boundary, -CENTER[0], -CENTER[1]).buffer(.12)
    with (out/"walk_link_barriers.bin").open("wb") as f:
        for kind,x,z,u,v in struct.iter_unpack("<I4f",(out/"link_barriers.bin").read_bytes()):
            line = sh.LineString([(x,z),(u,v)])
            if kind in (2,4):
                line = line.difference(seam)
            for part in sh.get_parts(line):
                if not part.is_empty:
                    f.write(struct.pack("<I4f", kind, *part.coords[0], *part.coords[-1]))
    record = dict(center=CENTER, offset=offset, points=points, stops={
        key: [i, stops[key][0]] for i,key in enumerate(itinerary) if isinstance(key,str)
    })
    record["motor"] = motor
    record["motor_stops"] = {
        p: [i, MOTOR_STOPS[p][0]] for i,p in enumerate(MOTOR) if isinstance(p,str)
    }
    (out/"island_walk.json.bin").write_text(json.dumps(record,ensure_ascii=False),encoding="utf-8")
    print(f"Island connection: {axis.length:.0f} m")
