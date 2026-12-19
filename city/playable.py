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
