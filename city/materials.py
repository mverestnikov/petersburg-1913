"""Bake four seamless relief/luminance maps into RGBA. No runtime noise loops."""

from pathlib import Path
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(1913)
v, u = np.indices((N, N)) / N


def field(w, h):
    # Periodic bilinear interpolation, including the last lattice interval.
    a = rng.standard_normal((h, w))
    x, y = u * w, v * h
    i, j = x.astype(int), y.astype(int)
    return sum(
        a[(j + b) % h, (i + c) % w] * abs(1 - c - (x - i)) * abs(1 - b - (y - j))
        for b in (0, 1)
        for c in (0, 1)
    )


def blocks(nx, ny, mortar):
    row = (v * ny).astype(int)
    x = u * nx + 0.5 * (row % 2)
    dx, dy = x % 1, (v * ny) % 1
    edge = np.minimum(np.minimum(dx, 1 - dx) * ny / nx, np.minimum(dy, 1 - dy))
    tone = rng.uniform(-0.08, 0.08, (ny, nx))[row, x.astype(int) % nx]
    bevel = np.where((dy < 0.065) | (dx < 0.023), 0.11, -0.16)
    return np.where(edge < 0.021, mortar, tone + np.where(edge < 0.052, bevel, 0.0))


grain = field(370, 390)
lime = field(5, 6) * 0.035 + field(17, 21) * 0.019 + field(63, 68) * 0.015
# Local lime loss below streaks, with a bright lip on the broken render.
wear = field(28, 4) * 0.48 + field(12, 9) * 0.54 + 0.19 * grain
chips = (wear > 1.41).astype(float)
plaster = (
    0.92
    + lime
    + 0.019 * grain
    - 0.045 * np.maximum(field(80, 7), 0)
    - 0.16 * chips
    + 0.08 * np.roll(chips, 1, axis=0)
)
stone = (
    0.88
    + blocks(4, 8, -0.25)
    + grain * 0.047
    + field(83, 83) * 0.035
    + field(12, 10) * 0.024
)
brick = 0.82 + blocks(6, 16, 0.14) + field(146, 85) * 0.055 + grain * 0.035
# Folded zinc sheets. Each standing seam has a sun edge and a shadow edge.
s = u * 6
joint = (v * 3 + 0.5 * (s.astype(int) % 2)) % 1
metal = (
    0.86 + 0.06 * np.sin(2 * np.pi * s) + field(42, 4) * 0.037 + field(175, 8) * 0.016
)
metal += np.where(s % 1 < 0.035, -0.32, np.where(s % 1 < 0.065, 0.19, 0))
metal += np.where(joint < 0.014, -0.19, np.where(joint < 0.023, 0.085, 0))
data = np.stack([plaster, stone, brick, metal], axis=-1)
Image.fromarray(np.clip(data * 200, 0, 255).astype("uint8")).save(
    Path(__file__).parent / "demo/masonry.png"
)
