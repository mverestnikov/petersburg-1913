"""Pack only public OSM footprints, water edges and road axes for scenery."""

import sys, gzip, json, subprocess, tempfile, math
from pathlib import Path
from shapely import LineString
from shapely.ops import polygonize
import xml.etree.ElementTree as ET

base = Path(__file__).resolve().parent
if sys.argv[1] == "--extract":
    root = ET.parse(gzip.open(sys.argv[2]))
else:
    w, s, e, n = map(float, sys.argv[1].split(","))
    z = 0.0048
    x = z / math.cos(math.radians((s + n) / 2))
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(
            [sys.executable, str(base / "download.py"), f"{w-x},{s-z},{e+x},{n+z}"],
            cwd=tmp,
            check=True,
        )
        root = ET.parse(Path(tmp) / "district.osm")
coords = {
    node.get("id"): [float(node.get("lon")), float(node.get("lat"))]
    for node in root.findall("node")
}
features = []
lines = {}
for way in root.findall("way"):
    tags = {t.get("k"): t.get("v") for t in way.findall("tag")}
    pts = [coords[i.get("ref")] for i in way.findall("nd")]
    if len(pts) < 2:
        continue
    lines[way.get("id")] = pts
    if "building" in tags and pts[0] == pts[-1]:
        features.append(["b", tags.get("building:levels", "4"), pts])
    elif tags.get("natural") == "water" or tags.get("waterway") in ("river", "canal"):
        features.append(["w", 0, pts])
    elif tags.get("highway") in (
        "primary",
        "secondary",
        "tertiary",
        "residential",
        "pedestrian",
        "unclassified",
    ):
        features.append(["r", tags["highway"], pts])
# OSM often records a whole block with its courtyard as one relation.
# Only outer walls matter at this distance. Join fragmented outer ways.

for rel in root.findall("relation"):
    tags = {t.get("k"): t.get("v") for t in rel.findall("tag")}
    if "building" not in tags or tags.get("type") != "multipolygon":
        continue
    rings = [
        LineString(lines[m.get("ref")])
        for m in rel.findall("member")
        if m.get("type") == "way" and m.get("role") != "inner" and m.get("ref") in lines
    ]
    for poly in polygonize(rings):
        features.append(
            ["b", tags.get("building:levels", "4"), list(poly.exterior.coords)]
        )
print(len(features), "background features")
assert features
(Path(sys.argv[3]) if sys.argv[1] == "--extract" else base / "horizon.json.gz").write_bytes(
    gzip.compress(json.dumps(features, separators=(",", ":")).encode(), mtime=0)
)
