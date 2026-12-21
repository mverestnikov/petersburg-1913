"""One continuous walking district in the original Kazan metre grid."""
import gzip
import json
import math
import xml.etree.ElementTree as ET

import shapely as sh
from shapely.ops import polygonize

# Centres of the modern carriageways, averaged at their two ends. On the
# downstream side the stone quays meet the timber deck 4.68 m further east
# along this axis. Keep the work site itself on the bridge centreline.
ORIGIN = (-887.4468, -773.41375)
AZIMUTH = math.atan2(0.80431978, 0.59419668)
OFFSET = 4.68
BANK, AXIS = 128.5, 26.0
MONUMENTS = {"3084726", "3084697", "19710429", "69424", "2612859", "2000648"}
RIVERS = {"72500", "1114249", "2599821"}


def bridge(x, z=AXIS):
    x += OFFSET
    c, s = math.cos(AZIMUTH), math.sin(AZIMUTH)
    return (ORIGIN[0]+x*c-z*s, ORIGIN[1]+x*s+z*c)


# Walking line follows the island pavements, the temporary deck, the west
# pavement of Palace Passage and the south side of Nevsky via Police Bridge.
# Keep the last metres aligned with the actual opening between portico columns.
STOPS = {
    "exchange": ("Биржа", (-1031.,-1054.)),
    "spit": ("Стрелка", (-998.,-944.)),
    "deck": ("Настил через Неву", bridge(-BANK)),
    "bank": ("Дворцовая наб.", bridge(BANK)),
    "passage": ("Дворцовый проезд", (-786.8,-612.1)),
    "garden": ("Александровский сад", (-654.,-438.)),
    "avenue": ("Невский проспект", (-626.,-295.)),
    "moika": ("Полицейский мост", (-246.,-200.2)),
    "square": ("Казанская площадь", (42.4,-130.2)),
    "kazan": ("Казанский собор", (42.05,-27.78)),
}
POINTS = [
    "exchange", (-1015.,-1025.), (-1017.,-1012.), (-1026.,-993.), "spit",
    (-1006.,-919.), (-1016.,-891.), bridge(-142), "deck", "bank",
    bridge(139.), (-811.,-634.), (-802.,-621.), "passage",
    (-683.,-477.), (-676.,-468.), "garden", (-649.,-423.),
    (-663.,-361.), (-669.,-350.), (-674.,-308.), "avenue",
    (-510.,-268.), (-486.,-263.), (-367.,-235.), (-344.,-228.),
    (-284.,-213.), (-280.,-208.), (-257.6,-202.8), "moika",
    (-234.,-197.8), (-229.,-196.8), (-185.7,-184.9), (-129.3,-170.9), (-112.,-167.),
    (-49.,-152.), (-9.9,-142.6), (12.3,-137.4), "square",
    # West garden walk (OSM 115318458, 115318449, 115318459) and the stairs.
    (41.67,-126.98), (41.42,-122.82), (42.05,-116.6), (44.62,-111.38),
    (48.73,-106.20), (50.82,-104.5), (44.80,-79.97), (44.39,-74.57),
    (45.74,-69.11), (48.91,-65.57), (52.70,-63.86), (49.06,-49.48),
    (46.53,-40.04), (45.25,-37.4), "kazan",
]
PATH = sh.LineString([STOPS[p][1] if isinstance(p,str) else p for p in POINTS])
# The temporary crossing also needs an exit path through the riverfront lawn.
LANDING = sh.LineString(list(PATH.coords)[POINTS.index("bank"):POINTS.index("passage")+1]).buffer(1.86)
FOOTWAY = sh.LineString([bridge(-BANK-1),bridge(BANK+1)]).buffer(2.26,cap_style="flat")
WORKS = sh.LineString([bridge(-136,0),bridge(136,0)]).buffer(16,cap_style="flat")


def extend(root, source, original, output):
    # Deduplicate nodes, ways and relations separately. Retain the versions
    # already used by the Kazan scene where the two OSM downloads overlap.
    ids = {(e.tag,e.get("id")) for e in root}
    root.extend(e for e in ET.parse(gzip.open(source)).getroot()
                if e.tag in ("node","way","relation") and (e.tag,e.get("id")) not in ids)
    # Exclude modern bridge lanes and piers. Keep the banks in water relations.
    for e in list(root):
        if e.tag not in ("way","relation"):
            continue
        if e.get("id") in {"150189485","150189486","362796524","362796525","3283437"}:
            root.remove(e)

    record = dict(origin=ORIGIN, angle=AZIMUTH, offset=OFFSET,
                  points=list(PATH.coords), stops={key:[i, STOPS[key][0]]
                      for i,key in enumerate(POINTS) if isinstance(key,str)})
    (output/"walk.bin").write_text(json.dumps(record,ensure_ascii=False),encoding="utf-8")
    return route_frame(original)


def route_frame(original):
    return sh.union_all([
        original,
        sh.Polygon([(-1155,-1184),(-875,-1184),(-512,-812),(-411,-546),
                    (-392,-380),(-655,-193),(-856,-399),(-1155,-766)]),
        sh.LineString([(-660,-310),(-245,-211)]).buffer(68,quad_segs=3),
    ])


def neva(outer, frame):
    # The OSM boundary between the Neva and the Bolshaya Neva is itself
    # across the river. Use both faces, without a fence along that seam.
    network = sh.union_all([frame.boundary, *outer])
    probes = [sh.Point(*ORIGIN),sh.Point(-803,-835)]
    faces = [f for f in polygonize(network) if any(f.contains(p) for p in probes)]
    assert len(faces)==2, "Check the Neva banks against the OSM extract"
    return sh.union_all(faces).intersection(frame)
