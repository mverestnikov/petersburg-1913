import sys
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

west, south, east, north = map(float, sys.argv[1].split(","))
assert -180 <= west < east <= 180 and -90 <= south < north <= 90
bbox = f"{west-.0008},{south-.0004},{east+.0008},{north+.0004}"
for host in ("api.openstreetmap.org", "www.openstreetmap.org"):
    try:
        req = urllib.request.Request(
            f"https://{host}/api/0.6/map?bbox={bbox}",
            headers={
                "User-Agent": "petersburg-1913/4 (github.com/mverestnikov/petersburg-1913)"
            },
        )
        data = urllib.request.urlopen(req, timeout=100).read()
        assert ET.fromstring(data).find("way") is not None
        Path("district.osm").write_bytes(data)
        break
    except Exception as error:
        print(host, error)
else:
    sys.exit("OSM download failed")
