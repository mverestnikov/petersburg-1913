"""Bake the four tiling street surfaces. Run with NumPy and Pillow.
Poly Haven CC0 scans, credited in docs/bolshoy/README.md. No on-device baking.
"""
from pathlib import Path

import numpy as np
from PIL import Image

base = Path(__file__).parent
library = base.parent / "game/assets/library/materials"
rng = np.random.default_rng(1913)
size = 768
v, u = (np.indices((size, size)) + .5) / size


def scan(name, layer):
    path = library / name / f"{name}_{layer}_1k.jpg"
    with Image.open(path) as src:
        return np.asarray(src.resize((size, size), Image.Resampling.LANCZOS), dtype=float)


def stone(name, depth):
    # Preserve the wear and joints, suppress photographic colour casts.
    diffuse = scan(name, "diff").mean(axis=2)
    occlusion = scan(name, "arm")[:, :, 0]
    normal = scan(name, "nor_gl") / 127.5 - 1
    relief = .5 * normal[:, :, 0] + .7 * normal[:, :, 1] + normal[:, :, 2]
    lit = diffuse + .5 * occlusion + depth * relief
    return .86 + (lit - lit.mean()) * .005


def joint(distance, width):
    return np.clip(.5 - distance / width, 0, 1)


def setts():
    # The source contains only eight courses. Stretch each differently over a
    # larger periodic field so the worn stones don't repeat in straight lines.
    scan_tile = stone("cobblestone_05", 44)
    def drift(n):
        grid = rng.normal(size=(n, n))
        x, y = u*n, v*n
        i, j = x.astype(int), y.astype(int)
        fx, fy = (1-np.cos((x-i)*np.pi))*.5, (1-np.cos((y-j)*np.pi))*.5
        a = grid[j,i]*(1-fx) + grid[j,(i+1)%n]*fx
        b = grid[(j+1)%n,i]*(1-fx) + grid[(j+1)%n,(i+1)%n]*fx
        return a*(1-fy) + b*fy

    # Warp by a fraction of a stone. Sample the scan at its filtered size.
    source = np.asarray(Image.fromarray(scan_tile.astype("f")).resize((256,256)))
    x = (u*3 + drift(6)*.035)*256
    y = (v*3 + drift(5)*.021)*256
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    tile = sum(source[(j+b)%256, (i+a)%256] *
               abs(1-a-(x-i))*abs(1-b-(y-j)) for a in (0,1) for b in (0,1))
    # Mineral and wear variation at the scale of one stone and one repair.
    return np.maximum(.44,tile) + .061*drift(27) + .038*drift(7)


def flags():
    # 6 x 4 m. Stagger the joints of differently sized limestone flags.
    row = (v * 6).astype(int)
    course = rng.uniform(.72, 1.33, (6, 6)).cumsum(axis=1)
    course /= course[:, -1:]
    x = (u + rng.uniform(0, .8, 6)[row]) % 1
    col = sum(x >= edge[row] for edge in course.T[:-1])
    left = np.where(col == 0, 0., course[row, col-1])
    right = course[row, col]
    a, b = 6 * (x-left), 6 * (right-x)
    c = (v * 6 - row) * (4/6)
    d = 4/6 - c
    edge = np.minimum.reduce([a,b,c,d])
    grain = scan("granite_tile", "diff").mean(axis=2)
    patina = (grain - grain.mean()) * .0045
    # Weathering chips at the sides in addition to the bevel.
    edge += .085 * patina - .009 * joint(np.minimum(a,b)+np.minimum(c,d), .09)
    light = np.where(np.minimum(a,c) < np.minimum(b,d), .105, -.15)
    face = rng.uniform(.79, .93, (6,6))[row,col] + patina
    face += light * joint(edge-.017, .024)
    return face - .35 * joint(edge-.006, .008)


def end_grain():
    x, y = u * 20, v * 30
    row = y.astype(int)
    x += .5 * (row % 2)
    block = rng.uniform(-1, 1, (30,20))[row, x.astype(int) % 20]
    a, b = x % 1, y % 1
    edge = np.minimum(1.5 * np.minimum(a,1-a), np.minimum(b,1-b))
    rings = np.sin(np.hypot(a-.45*block, b-.5)*24)
    return .86 + block*.09 + rings*.035 - .21*joint(edge-.048, .08)


packed = np.stack([setts(), end_grain(), flags(),
                   stone("cobblestone_02", 25)], axis=-1)
Image.fromarray(np.uint8(np.clip(packed * 225, 0, 255))).save(base / "demo/paving.png")
