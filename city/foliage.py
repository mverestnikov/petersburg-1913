"""Original cutout atlas. Two deciduous sprays and two flower borders."""
from math import cos, sin, tau
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

rng = Random(1913)
atlas = Image.new("RGBA", (1024, 1024))
for variant in range(4):
    tile = Image.new("RGBA", (512, 512))
    draw = ImageDraw.Draw(tile)
    flower = variant >= 2
    blossoms = []
    for i in range(43 if flower else 36):
        x = rng.uniform(55, 457)
        y = rng.uniform(120, 420) if flower else 260 + rng.uniform(-1, 1) * (210**2 - (x-256)**2)**.5
        root = (x*.87+32, 500) if flower else (256+(x-256)*.32, 427)
        draw.line([root, (x, y)], (73, 92, 48) if flower else (88, 75, 58), 4)
        for j in range(22):
            a = rng.random()*tau
            u, v = x+rng.uniform(-36,36), y+rng.uniform(-39,38)
            if flower:
                v += 49
            size = rng.uniform(12, 31)
            w = size*(.37 if variant==1 else .63)
            dx, dy = size*cos(a), size*sin(a)
            lx, ly = w*sin(a), -w*cos(a)
            light = rng.uniform(.72, 1.17)*(1.2-v/940)
            color = (144,168,75) if flower else (221,238,172)
            draw.polygon([(u+dx,v+dy),(u+lx,v+ly),(u-dx,v-dy),(u-lx,v-ly)],
                         tuple(int(min(255,c*light)) for c in color))
        if flower:
            petals = rng.choice([(255,219,148),(255,241,207)] if variant==2 else [(221,82,86),(248,158,135)])
            blossoms.append((x, y-43, petals))
    # Group petals above the leaf mass to survive mip filtering.
    for x, y, petals in blossoms:
        for k in range(5):
            u,v = x+21*cos(k*tau/5),y+21*sin(k*tau/5)
            draw.ellipse((u-19,v-19,u+19,v+19),petals)
        draw.ellipse((x-10,y-10,x+10,y+10),(230,153,49))
    atlas.paste(tile,(variant%2*512,variant//2*512))
atlas.save(Path(__file__).parent / "demo/foliage.png")
