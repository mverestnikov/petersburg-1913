"""Small lithographic designs for the district, rendered with DejaVu Serif."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

im = Image.new("RGB", (1024, 1024))
d = ImageDraw.Draw(im)


def type_at(x, y, s, size, col):
    font = ImageFont.truetype(
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", size
    )
    d.text((x, y), s, col, font, anchor="mm")


ink = "#223844"
gold = "#eab863"
paper = "#edd8ae"
red = "#a83c31"
for i, (title, sub, bg, fg) in enumerate(
    [
        ("ОПЕРА", "СЕГОДНЯ", paper, red),
        ("БАЛЕТЪ", "ВЪ 8 ЧАС.", ink, paper),
        ("ЦИРКЪ", "ГАСТРОЛИ", red, paper),
        ("ТЕАТРЪ", "ПРЕМЬЕРА", gold, ink),
    ]
):
    x = 128 + i * 256
    d.rectangle((x - 128, 0, x + 127, 511), bg)
    d.rectangle((x - 120, 8, x + 119, 503), None, fg, 5)
    type_at(x, 58, title, 40, fg)
    type_at(x, 439, sub, 29, fg)
    d.ellipse((x - 97, 109, x + 97, 370), fg)
    for j in range(7):
        d.arc(
            (x - 86 + j * 4, 120 + j * 5, x + 86 - j * 4, 358 - j * 4), 180, 352, bg, 3
        )
    d.polygon(
        [
            (x - 65, 313),
            (x - 34, 239),
            (x + 18, 222),
            (x + 6, 194),
            (x + 38, 180),
            (x + 53, 226),
            (x + 19, 248),
            (x + 66, 313),
        ],
        bg,
    )
    d.ellipse((x - 14, 169, x + 36, 223), bg)
    d.polygon([(x - 7, 234), (x - 78, 191), (x - 24, 247)], bg)
    for y in (90, 389, 477):
        d.line((x - 93, y, x + 93, y), fg, 4)
for i, title in enumerate(["Г А З Е Т Ы", "ПЕРЕХОДЪ"]):
    y = 512 + i * 256
    d.rectangle((0, y, 1024, y + 255), ink)
    d.rectangle((17, y + 14, 1007, y + 242), None, gold, 9)
    type_at(512, y + 124, title, 132, paper)
im.save(Path(__file__).parent / "demo/posters.png")

# Irregular beds of marigolds, poppies and ivory daisies over a leafy base.
import random
import math

rng = random.Random(1913)
im = Image.new("RGB", (256, 256), "#56683a")
d = ImageDraw.Draw(im)
for i in range(650):
    x, y = rng.randrange(256), rng.randrange(256)
    d.ellipse(
        (x - 8, y - 4, x + 8, y + 5),
        rng.choice(["#7e873e", "#788349", "#465836", "#91934b"]),
    )
for i in range(110):
    x, y = rng.randrange(252), rng.randrange(252)
    color = rng.choice(["#e59747", "#f4d492", "#cb5844", "#b43c3f", "#f3dfb2"])
    d.ellipse((x - 9, y - 7, x + 9, y + 10), "#4c5136")
    for j in range(5):
        a = j * 1.257 + i
        X, Y = x + 5 * math.sin(a), y + 5 * math.cos(a)
        d.ellipse((X - 4, Y - 4, X + 4, Y + 4), color)
    d.ellipse((x - 3, y - 3, x + 3, y + 3), gold)
# Alpha stores an independent, tileable leaf mask, not transparency.
leaf = Image.new("L", (256, 256), 129)
brush = ImageDraw.Draw(leaf)
for radius, count in [(15, 300), (6, 920), (3, 2300)]:
    for _ in range(count):
        x, y = rng.randrange(256), rng.randrange(256)
        tone = rng.choice([55, 94, 152, 196, 225])
        for a in (x - 256, x, x + 256):
            for b in (y - 256, y, y + 256):
                brush.ellipse(
                    (a - radius, b - radius * 0.6, a + radius, b + radius * 0.6), tone
                )
im.putalpha(leaf)
im.save(Path(__file__).parent / "demo/bed.png")
