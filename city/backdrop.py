"""A separate unlit shell. Only public map geometry outside the playable crop."""

import json, gzip, math, struct
import shapely as sh


def bake(base, frame, lon, lat, dx, dz, output=None, source=None):
    vertices = {}
    indices = bytearray()

    def vertex(x, y, z, c, u=0, v=0):
        record = struct.pack("<5fI", x, y, z, u, v, c)
        indices.extend(struct.pack("<I", vertices.setdefault(record, len(vertices))))

    def pieces(g):
        if g.geom_type == "Polygon" and g.area > 0.05:
            yield g
        elif hasattr(g, "geoms"):
            for q in g.geoms:
                yield from pieces(q)

    def plane(poly, y, c):
        for tri in sh.constrained_delaunay_triangles(poly).geoms:
            for x, z in sh.orient_polygons(tri).exterior.coords[:3]:
                vertex(x, y, z, c)

    margin = frame.buffer(510, quad_segs=5).difference(frame)
    plane(frame.buffer(1700, quad_segs=4).difference(frame), -0.18, 0xB7A69A)
    count = 0
    for kind, levels, pts in json.load(gzip.open(source or base / "horizon.json.gz")):
        p = [((x - lon) * dx, (lat - z) * dz) for x, z in pts]
        if kind != "b":
            line = sh.LineString(p).simplify(1)
            shape = (
                sh.Polygon(p).buffer(0)
                if kind == "w" and line.is_ring
                else line.buffer(
                    12 if kind == "w" else (6 if levels == "primary" else 3.8),
                    quad_segs=1,
                )
            )
            for part in pieces(shape.intersection(margin)):
                plane(
                    part,
                    -0.13 if kind == "w" else -0.07,
                    0x537985 if kind == "w" else 0x756E72,
                )
            continue
        shape = sh.Polygon(p).buffer(0)
        if shape.area < 55 or not shape.intersects(margin):
            continue
        floors = (
            max(1, min(9, round(float(levels))))
            if levels.replace(".", "", 1).isdigit() and levels.count(".") <= 1
            else 4
        )
        height = floors * 3.8
        k = round(shape.area)
        for part in pieces(
            shape.simplify(1.1 if shape.distance(frame) < 95 else 3.6).intersection(
                margin
            )
        ):
            if part.area < 4:
                continue
            count += 1
            plane(part, height, [0x676772, 0x637975, 0x93685A][k % 3])
            coords = sh.orient_polygons(part).exterior.coords
            for a, b in zip(coords, coords[1:]):
                length = math.dist(a, b)
                if length < 0.01:
                    continue
                shade = 0.68 + 0.3 * max(
                    0.0, ((b[1] - a[1]) * 0.63 + (a[0] - b[0]) * 0.77) / length
                )
                wall = [0xE3C681, 0xC5B29A, 0xD4BC98, 0xE5D9BE, 0xC89B98, 0x8C9FAB][
                    k % 6
                ]
                c = sum(
                    round(((wall >> bit) & 255) * shade) << bit for bit in (0, 8, 16)
                )
                for i in [0, 1, 2, 2, 3, 0]:
                    x, z = b if i in (1, 2) else a
                    vertex(
                        x,
                        height if i > 1 else -0.25,
                        z,
                        c,
                        max(1, round(length / 3.3)) if i in (1, 2) else 0,
                        floors if i > 1 else 0,
                    )
    print(count, "background parts", len(indices) // 12, "background triangles")
    ((output or base / "demo") / "horizon.bin").write_bytes(
        struct.pack("<I", len(vertices)) + b"".join(vertices) + indices
    )
