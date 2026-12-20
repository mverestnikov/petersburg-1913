"""Street grid and linear referencing in metres for the shared pavement mesh."""
import cmath
import math

import shapely as sh

from passages import lines


def street_grid(routes, frame):
    # Average the grid, not the bearings: opposite lanes and perpendicular
    # cross streets all vote for the same axis. Short driveways do not.
    vote = 0j
    for route in routes:
        if route.mode != "road" or route.width < 5:
            continue
        for line in lines(route.line.intersection(frame)):
            for a, b in zip(line.coords, line.coords[1:]):
                delta = complex(*b) - complex(*a)
                if abs(delta) > .01:
                    vote += abs(delta) * cmath.exp(4j * cmath.phase(delta))
    rotation = cmath.exp(-.25j * cmath.phase(vote))

    def project(points):
        rotated = (complex(x,z)*rotation for x,z in points)
        return [(p.real, p.imag) for p in rotated]

    return project


class Border:
    """Follow a kerb, including rounded corners. U = chainage, V = setback."""
    def __init__(self, edge):
        self.lines = list(lines(sh.line_merge(edge)))
        self.index = sh.STRtree(self.lines)

    def __call__(self, points):
        mid = sh.MultiPoint(points).centroid
        line = self.lines[self.index.nearest(mid)]
        uv = []
        for point in points:
            p = sh.Point(point)
            u = line.project(p)
            uv.append((u, line.distance(p)))
        # Unwrap triangles that straddle the zero station on a closed island.
        if line.is_closed and max(u for u,v in uv)-min(u for u,v in uv)>line.length/2:
            uv = [(u+line.length if u<line.length/2 else u, v) for u,v in uv]
        return uv

    def faces(self, tri, height, bottom, road):
        for line in self.lines:
            u = 0.
            for (x,z),(X,Z) in zip(line.coords,line.coords[1:]):
                length = math.hypot(X-x,Z-z)
                if length < .0001:
                    continue
                nx, nz = (Z-z)/length, (x-X)/length
                a,b = (x,bottom,z,u,0.), (X,bottom,Z,u+length,0.)
                c,d = (X,height,Z,u+length,height-bottom), (x,height,z,u,height-bottom)
                # Front must face into the carriageway, also on traffic islands.
                if not road.contains(sh.Point((x+X)/2+nx*.003,(z+Z)/2+nz*.003)):
                    a,b,c,d = b,a,d,c
                    nx,nz = -nx,-nz
                tri(a,b,c,0xD94867A,(nx,0,nz))
                tri(c,d,a,0xD94867A,(nx,0,nz))
                u += length
