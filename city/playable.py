"""Stage the same Godot district under the game's resource root."""
from pathlib import Path
import shutil
from hashlib import md5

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

# The packed alpha channel is data. Keep it intact and generate mipmaps in both projects.
for settings in (base / "demo").glob("*.png.import"):
    atlas = settings.read_text()
    src = f"res://{settings.stem}"
    dest = f"res://district/{settings.stem}"
    # The editor names .ctex files after the resource path, including the folder.
    atlas = atlas.replace(md5(src.encode()).hexdigest(), md5(dest.encode()).hexdigest())
    (out / settings.name).write_text(atlas.replace(src, dest))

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

# Bake one connected district for the long walk. The small areas keep
# their original data and can still be loaded independently on mobile.
with tempfile.TemporaryDirectory() as tmp:
    subprocess.run([sys.executable, base / "generate.py",
                    "30.31952,59.932005,30.32848,59.936495", base / "district.osm.gz",
                    tmp, base / "horizon.json.gz", "--strelka"], check=True)
    for data in Path(tmp).glob("*.bin"):
        shutil.copyfile(data, out / ("route_" + data.name))

from island_walk import bake

with tempfile.TemporaryDirectory() as tmp:
    subprocess.run([sys.executable, base / "generate.py", "--island-link", tmp], check=True)
    for name in ("district", "portals", "barriers"):
        shutil.copyfile(Path(tmp) / (name+".bin"), out / ("link_"+name+".bin"))
bake(base, out)
