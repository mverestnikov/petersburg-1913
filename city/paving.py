"""Pack four 4 m seamless pavement patterns, each in a linear colour channel."""

import numpy as np
from pathlib import Path
from PIL import Image

rng = np.random.default_rng(1913)
v, u = np.indices((512, 512)) / 512


def paving(nx, ny, mortar, wood=False):
    row = (v * ny).astype(int)
    col = u * nx + 0.5 * (row % 2)
    cell = rng.uniform(-1, 1, (ny, nx))[row, col.astype(int) % nx]
    x, y = col % 1, v * ny % 1
    edge = np.minimum(np.minimum(x, 1 - x) * ny / nx, np.minimum(y, 1 - y))
    face = 0.94 + cell * 0.081 + rng.normal(0, 0.026, u.shape)
    if wood:
        face += np.sin(np.hypot(x - 0.4 * cell, y - 0.5) * 23) * 0.043
    else:
        face += 0.1 * (y - 0.5)
    return np.where(
        edge < mortar,
        0.55,
        np.where(edge < mortar * 2, 0.83 + 0.17 * np.sign(y - 0.5), face),
    )


packed = np.stack(
    [
        paving(17, 28, 0.067),
        paving(20, 30, 0.045, True),
        paving(5, 6, 0.015),
        paving(4, 4, 0.02),
    ],
    axis=-1,
)
Image.fromarray(np.uint8(np.clip(packed * 215, 0, 255))).save(
    Path(__file__).parent / "demo/paving.png"
)
