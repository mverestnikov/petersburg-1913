"""Audit generated dimensions and packed data, without launching the editor."""

from pathlib import Path
from struct import unpack_from
import numpy as np

data = (Path(__file__).parent / "demo/district.bin").read_bytes()
width, depth = unpack_from("<ff", data)
pos = 24
for kind in ("lamp", "tree", "balcony", "dormer", "bench", "awning", "chimney"):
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
