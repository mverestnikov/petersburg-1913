"""Generate original window and shop panels. Optional authoring step, not needed by CI."""

from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import math

size = 512
atlas = Image.new("RGB", (size * 4, size * 4))
ink = "#282533"
gold = "#edcd86"
ivory = "#ded7c8"
wood = "#604a38"


def rect(a, b, c, e, color, stroke=None, w=4):
    d.rectangle((a, b, c, e), color, stroke, w)


def line(points, color, w):
    d.line(points, color, width=w, joint="curve")


def letters(text):
    font = ImageFont.truetype(
        "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", 54
    )
    banner = Image.new("RGB", (512, 74), im.getpixel((256, 238)))
    ImageDraw.Draw(banner).text(
        (256, 35), text, gold, font, anchor="mm", stroke_width=1
    )
    im.paste(banner.crop((21, 0, 491, 74)).resize((470, 228)), (21, 142))


for tile in range(16):
    im = Image.new("RGB", (size, size), ink)
    d = ImageDraw.Draw(im)
    for y in range(size):
        v = max(0, 1 - y / 540)
        line(
            [(0, y), (512, y)],
            (int(41 + 77 * v), int(45 + 96 * v), int(65 + 106 * v)),
            1,
        )
    # Sky reflection and silhouettes behind the glass.
    for i in range(7):
        x = i * 88 - 55
        h = 274 + round(39 * math.sin(5 * i + tile))
        rect(x, h, x + 89, 512, "#3e445b")
        rect(x + 20, h - 18, x + 33, h, "#3e445b")
        for j in (20, 56):
            rect(x + j, h + 12, x + j + 14, h + 40, "#595b6b")
    if tile < 6:
        frame = [ivory, "#dad0ba", "#333243", "#ded4bd", "#343044", "#9e835c"][tile]
        if tile in (0, 1, 3):
            for x in (0, 512):
                s = 1 if x == 0 else -1
                d.polygon(
                    [
                        (x, 0),
                        (x + s * 142, 0),
                        (x + s * 57, 315),
                        (x + s * 81, 512),
                        (x, 512),
                    ],
                    "#afa5a0",
                )
                line(
                    [(x + s * 108, 0), (x + s * 40, 310), (x + s * 67, 512)],
                    "#827a7b",
                    9,
                )
        for x in (
            [256],
            [177, 335],
            [112, 256, 400],
            [256],
            [128, 256, 384],
            [95, 417],
        )[tile]:
            line([(x, 0), (x, 512)], ink, 19)
            line([(x, 0), (x, 512)], frame, 10)
        for y in ([165], [143, 322], [105, 153], [190], [102, 248, 394], [90, 395])[
            tile
        ]:
            rect(0, y - 8, 512, y + 8, ink)
            rect(0, y - 5, 512, y + 3, frame)
        if tile == 2:
            for x in (60, 184, 328, 452):
                d.polygon(
                    [(x, 41), (x - 28, 118), (x, 178), (x + 28, 118)], "#cb9855", ink
                )
        if tile == 5:
            for x in (95, 417):
                line([(x, 90), (256, 256), (x, 395)], gold, 6)
    if tile in (6, 7):
        rect(0, 0, 512, 512, wood if tile == 6 else "#2b4149")
        for x in (23, 266):
            for y, h in [(32, 302), (350, 116)]:
                rect(x, y, x + 220, y + h, ink, gold)
                rect(
                    x + 15,
                    y + 12,
                    x + 205,
                    y + h - 12,
                    "#4d5165" if y == 32 else wood,
                    "#b48352",
                    7,
                )
                if y == 32:
                    for j in range(4):
                        d.ellipse(
                            (x + 30, y + j * 60 + 23, x + 190, y + j * 60 + 92),
                            None,
                            ink,
                            8,
                        )
            d.ellipse((x + 100, 371, x + 124, 393), gold)
        rect(250, 0, 261, 512, ink)
        for x in (216, 290):
            rect(x, 242, x + 10, 320, gold)
    if tile == 8:
        rect(0, 0, 512, 512, "#282433")
        for j in range(7):
            a = 20 + 22 * j
            col = [
                "#37323f",
                "#433a45",
                "#554950",
                "#5f5356",
                "#786766",
                "#ab9281",
                "#b5aa9a",
            ][j]
            rect(a, 212, 512 - a, 518 - a * 0.58, col)
            d.pieslice((a, 30 + j * 18, 512 - a, 400 - j * 18), 180, 360, col)
        d.polygon([(0, 512), (172, 420), (340, 420), (512, 512)], "#968477")
        for i in range(0, 513, 31):
            rect(i, 0, i + 6, 512, ink)
        for y in (190, 376, 413):
            rect(0, y, 512, y + 9, ink)
    if tile in (9, 10, 11):
        for x in (30, 275):
            rect(x, 296, x + 199, 470, "#423747", wood)
            for i in range(6):
                a = x + 10 + i * 30
                rect(
                    a,
                    331 + i % 3 * 14,
                    a + 24,
                    426,
                    ["#977258", "#425d61", "#c0a472"][i % 3],
                    ink,
                )
                rect(a, 384, a + 23, 388, gold)
        for x in (0, 250, 493):
            rect(x, 0, x + 19, 512, ink)
        for y in (108, 439, 498):
            rect(0, y, 512, y + 13, ink)
        for x in range(38, 512, 64):
            d.polygon([(x, 14), (x - 27, 70), (x, 104), (x + 27, 70)], gold, wood)
        if tile == 9:
            for x in (132, 377):
                d.ellipse((x - 77, 164, x + 77, 306), "#c08c4b", gold, 6)
                d.ellipse((x - 65, 176, x + 65, 294), "#384453", gold, 3)
                d.polygon([(x, 194), (x - 34, 272), (x + 34, 272)], gold)
        if tile == 10:
            for x in (126, 382):
                rect(x, 0, x + 9, 512, ink)
        if tile == 11:
            line([(0, 100), (256, 310), (512, 100)], "#b69764", 6)
    if tile >= 12:
        rect(0, 0, 512, 512, ["#243944", "#663333", "#33433f", "#483538"][tile - 12])
        rect(8, 24, 503, 487, None, gold, 9)
        rect(17, 48, 494, 463, None, gold, 3)
        letters(["К Н И Г И", "БУЛОЧНАЯ", "АПТЕКА", "Ч А Й"][tile - 12])
        for y in (105, 375):
            line([(86, y), (426, y)], gold, 6)
            d.polygon([(256, y - 24), (234, y), (256, y + 24), (278, y)], gold)
    else:
        rect(0, 0, 511, 511, None, ink, 15)
        rect(14, 14, 497, 497, None, "#9d876f", 3)
    atlas.paste(im, (tile % 4 * size, tile // 4 * size))
atlas.resize((1536, 1536), Image.Resampling.LANCZOS).save(
    Path(__file__).parent / "demo/openings.png"
)
