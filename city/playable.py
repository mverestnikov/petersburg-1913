"""Stage the same Godot district under the game's resource root."""
from pathlib import Path
import shutil

base = Path(__file__).parent
out = base.parent / "game/district"
out.mkdir(exist_ok=True)
for path in (base / "demo").iterdir():
    if path.name.startswith("catalogue"):
        continue
    dest = out / path.name
    if path.suffix in (".gd", ".gdshader", ".gdshaderinc", ".tres"):
        text = path.read_text().replace("res://", "res://district/")
        text = text.replace("res://district/kazan_parts/", "res://assets/nevsky/")
        dest.write_text(text)
    elif path.suffix in (".bin", ".png"):
        shutil.copyfile(path, dest)

# Mirror the atlas import settings so a clean build also filters distant leaves.
atlas = (base / "demo/foliage.png.import").read_text()
(out / "foliage.png.import").write_text(atlas.replace("res://foliage.png", "res://district/foliage.png"))

# Ship both crops with one set of meshes, shaders and character animations.
import subprocess
import sys
import tempfile

source = base / "bolshoy.osm.gz"
with tempfile.TemporaryDirectory() as tmp:
    horizon = Path(tmp) / "horizon.json.gz"
    subprocess.run([sys.executable, base / "horizon.py", "--extract", source, horizon], check=True)
    subprocess.run([sys.executable, base / "generate.py",
                    "30.27445,59.93635,30.27925,59.93835", source, tmp, horizon, "--avenue-trees"], check=True)
    for data in Path(tmp).glob("*.bin"):
        shutil.copyfile(data, out / ("vo_" + data.name))
