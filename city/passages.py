"""OSM through-routes. One footprint feeds the vault, facade exclusions and physics."""
from dataclasses import dataclass
import math

import shapely as sh


@dataclass
class Route:
    osm: str
    line: object
    width: float
    mode: str
    tag: str


def lines(shape):
    if shape.geom_type == "LineString" and shape.length > 1e-5:
        yield shape
    elif hasattr(shape, "geoms"):
        for member in shape.geoms:
            yield from lines(member)


def extend(line, extra):
    coords = list(line.coords)
    for i, j in [(0, 1), (-1, -2)]:
        a, b = coords[i], coords[j]
        scale = extra / math.dist(a, b)
        coords[i] = tuple(x + (x-y)*scale for x, y in zip(a, b))
    return sh.LineString(coords)


def crossings(area, routes):
    found = []
    for route in routes:
        if not route.line.intersects(area):
            continue
        for line in lines(area.intersection(route.line)):
            if not line.intersects(area.buffer(-.04)):
                continue
            # Untagged paths need two real, separate exits. A single entrance
            # or a route to an indoor staircase is not a through-passage.
            if route.tag != "building_passage":
                a,b = (sh.Point(line.coords[i]) for i in [0,-1])
                if max(area.boundary.distance(a),area.boundary.distance(b)) > .02 or a.distance(b)<2:
                    continue
            found.append(Route(route.osm,line,route.width,route.mode,route.tag))
    return found


class Vault:
    """Nested buffers follow bends and T-junctions without partition walls."""

    def __init__(self, area, routes, height, style, paint, frame):
        self.frame=frame
        self.area = area
        self.paint = paint
        self.trim = (0xE7DCC6,0xEDDBC0,0xAF9380,0xD4C9B6,0xA99882,0xE4D7BA)[style]
        self.rise = (.76,.94,.71,.86,.61,.8)[style]
        self.top = min(height-.18,4.14 if any(r.mode=="road" for r in routes) else 3.38)
        self.rise = min(self.rise,self.top*.25)
        self.paths = []
        for route in routes:
            # Extend just the cutting tool beyond the two faces, never the road axis.
            radius = route.width*.5+.12
            self.paths.append((extend(route.line,radius*.7),radius))
        self.sections = []
        for i in range(9):
            ratio = math.cos(i*math.pi/18)
            self.sections.append(sh.union_all([
                line.buffer(radius*ratio,cap_style="flat",join_style="mitre",mitre_limit=2)
                for line,radius in self.paths]))
        self.cut = self.sections[0]
        self.reserve = self.cut.buffer(.43)
        self.sections.append(sh.Polygon())

    def level(self, xy):
        pt = sh.Point(xy)
        u = min(1.,min(pt.distance(line)/r for line,r in self.paths))
        return self.top-self.rise+self.rise*math.sqrt(max(0.,1-u*u))

    def build(self, tri, parts):
        # Reveal walls only where solid masonry touches the route.
        remaining = self.area.difference(self.cut)
        for p in parts(remaining):
            for ring in [p.exterior,*p.interiors]:
                for a,b in zip(ring.coords,ring.coords[1:]):
                    span=sh.LineString([a,b])
                    if span.length<.001 or self.cut.boundary.distance(span.centroid)>.0001:
                        continue
                    normal=((b[1]-a[1])/span.length,0,(a[0]-b[0])/span.length)
                    for lo,hi,c in [(0,.58,0x9867066),(.58,self.top-self.rise,0x9B4A087)]:
                        self.strip(tri,a,b,lo,lo,hi,hi,c,normal)
        # Reversed winding is essential: the soffit is seen from below.
        for outer,inner in zip(self.sections,self.sections[1:]):
            for p in parts(outer.difference(inner).intersection(self.area)):
                for f in sh.constrained_delaunay_triangles(p).geoms:
                    points=sh.orient_polygons(f,exterior_cw=True).exterior.coords[:3]
                    tri(*[(x,self.level((x,z)),z,x,z) for x,z in points],0x9B5A490,(0,-1,0))


    def strip(self,tri,a,b,l,r,u,v,color,normal,offset=0):
        if offset and self.frame.boundary.distance(sh.LineString([a,b]))<offset:
            offset=0
        def vertex(p,y,x):
            return (p[0]+offset*normal[0],y,p[1]+offset*normal[2],x,y)
        d=math.dist(a,b)
        w,x,y,z=vertex(a,l,0),vertex(b,r,d),vertex(b,v,d),vertex(a,u,0)
        tri(w,x,y,color,normal)
        tri(y,z,w,color,normal)

    def wall(self, tri, a, b, height, normal):
        """Keep upper masonry over every cut, with a styled arch on either side."""
        line=sh.LineString([a,b])
        if not line.intersects(self.reserve):
            return False
        for part in lines(line.difference(self.cut)):
            for p,q in zip(part.coords,part.coords[1:]):
                self.strip(tri,p,q,0,0,height,height,self.paint,normal)
        for part in lines(line.intersection(self.reserve).difference(self.cut)):
            for p,q in zip(part.coords,part.coords[1:]):
                self.strip(tri,p,q,.1,.1,self.top-self.rise+.18,self.top-self.rise+.18,self.trim,normal,.045)
                # Horizontal rustication stops at the springing line.
                for j in range(1,6):
                    y=.56+(self.top-self.rise-.65)*j/6
                    self.strip(tri,p,q,y,y,y+.027,y+.027,0x806B60,normal,.056)
                for y in [.2,.52,self.top-self.rise-.09]:
                    self.strip(tri,p,q,y,y,y+.09,y+.09,0x978573,normal,.075)
        for outer,inner in zip(self.sections,self.sections[1:]):
            for part in lines(line.intersection(outer).difference(inner)):
                for p,q in zip(part.coords,part.coords[1:]):
                    l,r=self.level(p),self.level(q)
                    self.strip(tri,p,q,l,r,height,height,self.paint,normal)
                    self.strip(tri,p,q,l,r,l+.29,r+.29,self.trim,normal,.045)
                    self.strip(tri,p,q,l+.29,r+.29,l+.35,r+.35,0x897765,normal,.06)
                    self.strip(tri,p,q,l+.025,r+.025,l+.072,r+.072,0xDDC9AB,normal,.064)
                    # Wedge joints follow the same sampled curve as the vault.
                    if math.dist(p,q)>.105:
                        edge=sh.LineString([p,q]).interpolate(.027).coords[0]
                        y=l+(r-l)*.027/math.dist(p,q)
                        self.strip(tri,p,edge,l+.07,y+.07,l+.29,y+.29,0x826D60,normal,.061)
                    if min(l,r)>self.top-.025:
                        self.strip(tri,p,q,l-.035,r-.035,l+.45,r+.45,0xE2CCAA,normal,.09)
        return True


def courtyard_links(built, routes, services, frame):
    """Infer a short gate only from a dangling service axis into an enclosed yard."""
    yards = sh.union_all([sh.Polygon(hole) for block in sh.get_parts(built)
                          for hole in block.interiors if sh.Polygon(hole).area > 30])
    for route in services:
        for i, j in [(0, 1), (-1, -2)]:
            p, q = route.line.coords[i], route.line.coords[j]
            start = sh.Point(p)
            if not frame.contains(start) or built.boundary.distance(start) > .005:
                continue
            if any(r is not route and r.line.distance(start) < .02 for r in routes):
                continue
            if math.dist(p, q) < .4 or built.distance(sh.Point(q)) < .3:
                continue
            ray = sh.LineString([p, extend(sh.LineString([p, q]), 25).coords[0]])
            for span in lines(ray.intersection(built)):
                if span.distance(start) > .005 or not 4 < span.length < 21:
                    continue
                end = ray.interpolate(span.length + route.width*.65)
                if not frame.contains(end) or not yards.contains(end):
                    continue
                if built.distance(end) < route.width*.5:
                    continue
                yield Route(route.osm, sh.LineString([p, end]), route.width, "road", "inferred")
