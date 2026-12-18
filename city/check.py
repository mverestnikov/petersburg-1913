"""Audit generated dimensions and packed data, without launching the editor."""

from pathlib import Path
from struct import unpack_from
import numpy as np

data = (Path(__file__).parent / "demo/district.bin").read_bytes()
width, depth = unpack_from("<ff", data)
(count,) = unpack_from("<I", data, 24)
pos = 28
totals = [0] * 7
for _ in range(count):
    x, z, yaw, w, h, levels, style, seed, side = unpack_from("<5f4I", data, pos)
    assert (
        np.isfinite([x, z, yaw, w, h]).all() and w >= 2.99 and levels > 0 and h >= 2.79
    )
    assert side <= 2 and (side != 1) == (style == 5)
    totals[style] += 1
    pos += 36
print("Street modules by style, then yards", totals)
for kind in (
    "lamp",
    "tree",
    "balcony",
    "dormer",
    "bench",
    "awning",
    "chimney",
    "linden",
    "shrub",
    "flowers",
    "poster",
    "kiosk",
    "sign",
    "pot",
    "drain",
):
    (count,) = unpack_from("<I", data, pos)
    pos += 4
    transforms = np.frombuffer(data, "<f4", count * 5, offset=pos).reshape(-1, 5)
    assert np.isfinite(transforms).all()
    assert (abs(transforms[:, 0]) <= width / 2).all() and (
        abs(transforms[:, 2]) <= depth / 2
    ).all()
    pos += count * 20
nx, nz = unpack_from("<II", data, pos)
pos += 8 + nx * nz * 4
mesh = np.frombuffer(data, "<f4", offset=pos).reshape(-1, 3, 9)
assert np.isfinite(mesh[:, :, :8]).all()
assert (abs(mesh[:, :, 0]) <= width / 2 + 0.001).all() and (
    abs(mesh[:, :, 2]) <= depth / 2 + 0.001
).all()
assert np.allclose(np.linalg.norm(mesh[:, :, 3:6], axis=2), 1, atol=0.001)
styles = mesh[:, 0, 8].view("<u4") >> 24
for code, name, ratio in [
    (3, "classic", 0.428),
    (4, "eclectic", 0.428),
    (5, "modern", 0.594),
    (6, "late classic", 0.36),
]:
    panels = mesh[(styles == code) & (mesh[:, 0, 7] == 0) & (mesh[:, 2, 7] > 1)]
    if not len(panels):
        continue
    pitch = (
        np.linalg.norm(panels[:, 1, :3] - panels[:, 0, :3], axis=1) / panels[:, 1, 6]
    )
    storey = panels[:, 2, 1] / panels[:, 2, 7]
    print(
        name,
        len(panels),
        "panels, median floor/window width (m)",
        round(float(np.median(storey)), 2),
        round(float(np.median(pitch)) * ratio, 2),
    )
    print("pitch percentiles", np.percentile(pitch, [5, 50, 95]))

# The scenery uses its own indexed geometry. No triangle should cross into
# the central playable area, even where an OSM building straddles the crop.
shell = (Path(__file__).parent / "demo/horizon.bin").read_bytes()
(total,) = unpack_from("<I", shell)
vertices = np.frombuffer(shell, "<f4", count=total * 6, offset=4).reshape(-1, 6)[:, :5]
faces = np.frombuffer(shell, "<u4", offset=4 + total * 24).reshape(-1, 3)
assert np.isfinite(vertices).all() and len(faces) > 0 and faces.max() < total
centers = vertices[faces, :3].mean(axis=1)
assert (
    (abs(centers[:, 0]) >= width / 2 - 0.002)
    | (abs(centers[:, 2]) >= depth / 2 - 0.002)
).all()
print("Backdrop:", total, "vertices,", len(faces), "triangles")

anchors = np.fromfile(Path(__file__).parent / "demo/landmarks.bin",
                      dtype=[("kind","<u4"),("x","<f4"),("z","<f4")])
assert len(set(anchors["kind"])) == len(anchors)
for kind, x, z in anchors:
    assert kind in (1, 2) and abs(x) < width/2 and abs(z) < depth/2
    print("Landmark", kind, round(float(x), 2), round(float(z), 2))
