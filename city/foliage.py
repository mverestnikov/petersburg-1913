"""Original cutout atlas. Two deciduous sprays and two flower borders."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


def shade(color, value):
    return tuple(min(255, round(channel * value)) for channel in color)


def leaf(draw, x, y, angle, length, width, tint, light):
    """Two curved faces meet at the midrib. Leave the tips pointed."""
    dx, dy = length*cos(angle), length*sin(angle)
    lx, ly = width*sin(angle), -width*cos(angle)
    for side in (-1, 1):
        outline = [(x + dx*t + lx*s*side, y + dy*t + ly*s*side)
                   for t, s in [(-1, 0), (-.8, .70), (-.26, 1), (.35, .89), (.81, .38), (1, 0)]]
        draw.polygon(outline, shade(tint, light*(1 + .085*side)))


def flower_head(draw, rng, x, y, size, tint):
    # Outer petals in shadow, a second shorter whorl in the light.
    rotation = rng.random()*tau
    squash = rng.uniform(.56, .96)
    for count, reach, value in [(7, 1., .76), (5, .76, 1.)]:
        for i in range(count):
            angle = i*tau/count + rotation
            r = size*reach*rng.uniform(.51, .68)
            a, b = x + r*cos(angle), y + squash*r*sin(angle)
            w, h = .46*size*reach, .42*size*reach*squash
            draw.ellipse((a-w, b-h, a+w, b+h), shade(tint, value*(1-.13*sin(angle))))
        rotation += .6
    r = size*.21
    draw.ellipse((x-r, y-r, x+r, y+r), (241, 177, 69))


def spray(variant):
    rng = Random(1913 + variant)
    tile = Image.new("RGBA", (512, 512))
    draw = ImageDraw.Draw(tile)
    border = variant >= 2
    tint = (127, 157, 83) if border else (219, 236, 178)
    petals = [(250, 209, 137), (255, 242, 211)] if variant == 2 else [(195, 53, 65), (235, 128, 108)]
    shoots = []
    # Keep an empty gutter around each tile even when cropped 2% in the shader.
    for i in range(44):
        x = rng.uniform(77, 435)
        cap = (1-((x-256)/185)**2)**.5
        y = 256+rng.uniform(-1, 1)*cap*(147 if border else 179)
        root = (256+(x-256)*.55, 460) if border else (256+(x-256)*.28, 428)
        fork = (x*.57+root[0]*.43+rng.uniform(-18, 18), y*.5+root[1]*.5)
        draw.line([root, fork, (x, y)], (72, 94, 54) if border else (102, 91, 67), 4)
        shoots.append((x, y))

    # A few darker, downward-facing leaves below each sunlit rosette.
    for x, y in sorted(shoots, key=lambda p: p[1], reverse=True):
        light = rng.uniform(.87, 1.07)*(1.19-y/920)
        for j in range(25):
            a = rng.random()*tau
            u, v = rng.uniform(8, 34)*cos(a), rng.uniform(11, 34)*sin(a)
            length = rng.uniform(10, 25)
            width = length*(.42 if variant == 1 else .64)
            leaf(draw, x+u, y+v+(31 if border else 0), a+rng.uniform(-.9, .9), length,
                 width, tint, light*rng.uniform(.84, 1.15)*(1-v/238))

    if border:
        for x, y in sorted(shoots, key=lambda p: p[1]):
            flower_head(draw, rng, x, y-24, rng.uniform(16, 36), rng.choice(petals))
    return tile


atlas = Image.new("RGBA", (1024, 1024))
for variant in range(4):
    atlas.paste(spray(variant), (variant%2*512, variant//2*512))
atlas.save(Path(__file__).parent / "demo/foliage.png")
