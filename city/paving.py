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


def cobbles():
    # Periodic jittered stone centres, rounded shoulders and recessed joints.
    x, y = u*19, v*23
    centres = rng.uniform(-.35, .35, (23,19,3))
    first = second = np.full_like(u, 10.)
    light = np.zeros_like(u)
    for i in (-1,0,1):
        for j in (-1,0,1):
            a, b = x.astype(int)+i, y.astype(int)+j
            dx, dy, shade = centres[b%23,a%19].transpose(2,0,1)
            rx, ry = x-a-.5-dx, y-b-.5-dy
            radius = np.hypot(rx,ry)
            light = np.where(radius<first, .99+.38*shade-.19*radius+.16*ry, light)
            second = np.minimum(second,np.maximum(first,radius))
            first = np.minimum(first,radius)
    grit = rng.normal(0,.044,u.shape)
    bevel = np.clip((second-first+grit*.6)*4.8,0,1)
    return .57 + bevel*(light-.57) + grit


packed = np.stack(
    [
        cobbles(),
        paving(20, 30, 0.045, True),
        paving(3, 5, 0.009),
        paving(4, 4, 0.02),
    ],
    axis=-1,
)
Image.fromarray(np.uint8(np.clip(packed * 215, 0, 255))).save(
    Path(__file__).parent / "demo/paving.png"
)
