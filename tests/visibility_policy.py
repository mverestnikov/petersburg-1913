"""Static checks for the shared 1250m visibility and close/far mesh policy."""
from pathlib import Path
import re

source = (Path(__file__).parents[1] / "city/demo/lamps.gd").read_text()
assert "const FAR := 1250.0" in (Path(__file__).parents[1] / "city/demo/visibility.gd").read_text()
assert "camera.far = VISIBILITY.FAR" in (Path(__file__).parents[1] / "game/scripts/district_play.gd").read_text()
assert "camera.far = VISIBILITY.FAR" in (Path(__file__).parents[1] / "game/scripts/main.gd").read_text()

reduced = ["balcony", "awning", "bench", "shrub", "flowers", "pot", "poster", "sign", "kiosk"]
for name in reduced:
    body = re.search(rf"func {name}\(close: bool\) -> void:(.*?)(?=\nfunc |\Z)", source, re.S).group(1)
    assert "if not close" in body, f"{name} has no far simplification"
    assert body.index("if not close") < body.index("return"), f"{name} far branch does not return"

# Drains are already the irreducible two-triangle plane; no lower triangle count exists.
drain = re.search(r"func drain\(_close: bool\) -> void:(.*?)(?=\nfunc |\Z)", source, re.S).group(1)
assert "add_vertex" in drain and "brush" in drain
assert "node.visibility_range_end = VISIBILITY.FAR" in source
print("PASS static visibility policy: 9 reduced classes, drain irreducible, 1250m final limit")
