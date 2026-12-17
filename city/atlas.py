"""Generate original window and shop panels. Optional authoring step, not needed by CI."""

from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import math

size = 512
atlas = Image.new("RGB", (size * 4, size * 6))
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


for tile in range(24):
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
    if tile == 20:
        # Pleated drapes behind the bay windows.
        for x, sign in [(0, 1), (512, -1)]:
            for k, tint in enumerate(["#938481", "#756870", "#b0a097", "#776d70"]):
                w = sign * (151 - 27 * k)
                d.polygon(
                    [
                        (x, 0),
                        (x + w, 0),
                        (x + w * 0.31, 345),
                        (x + w * 0.63, 512),
                        (x, 512),
                    ],
                    tint,
                )
        for x in (100, 256, 412):
            rect(x - 7, 0, x + 7, 512, ink)
        for y in (126, 149):
            rect(0, y, 512, y + 9, ink)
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
    if tile in (9, 10, 11, 21, 22, 23):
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
        # Small wares and shelving sit behind the main sash.
        if tile in (11, 21, 22, 23):
            rect(18, 325, 494, 445, "#3d3741")
            for x in (70, 180, 323, 440):
                if tile == 11:
                    d.ellipse((x + 15, 351, x + 47, 389), None, ivory, 7)
                    d.pieslice((x - 30, 325, x + 30, 391), 0, 180, ivory)
                    d.ellipse((x - 43, 391, x + 43, 399), gold)
                elif tile == 21:
                    d.ellipse((x - 42, 354, x + 42, 409), "#b8763b", gold, 4)
                    for dx in (-20, 0, 20):
                        line([(x + dx, 366), (x + dx - 10, 383)], "#f5d399", 5)
                elif tile == 22:
                    rect(x - 20, 344, x + 20, 414, "#52675d", gold)
                    for j in range(7):
                        a = j * 2.39
                        tx, ty = x + int(37 * math.cos(a)), 296 + int(23 * math.sin(a))
                        line([(x, 345), (tx, ty)], "#89996b", 6)
                        d.ellipse(
                            (tx - 15, ty - 14, tx + 15, ty + 14),
                            ["#d49583", ivory, "#ab5658"][j % 3],
                        )
                else:
                    for j, col in enumerate(["#916567", "#a18760", "#53706a"]):
                        y = 321 + j * 35
                        rect(x - 42, y, x + 42, y + 32, col, ink)
                        line([(x + 24, y), (x + 24, y + 31)], ivory, 6)
            rect(15, 417, 497, 425, wood)
        for x in (0, 250, 493):
            rect(x, 0, x + 19, 512, ink)
        for y in (108, 439, 498):
            rect(0, y, 512, y + 13, ink)
        for x in range(40, 512, 72):
            rect(x, 0, x + 5, 108, ink)
        for x in ([74, 196, 321, 438] if tile == 9 else []):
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
            for x in (133, 380):
                d.arc((x - 68, 155, x + 68, 287), 0, 360, gold, 5)
                d.arc((x - 37, 187, x + 37, 253), 10, 170, ivory, 7)
                line([(x - 34, 220), (x + 34, 220)], ivory, 6)
    if 12 <= tile < 20:
        rect(
            0,
            0,
            512,
            512,
            [
                "#243944",
                "#663333",
                "#33433f",
                "#483538",
                "#455443",
                "#30435b",
                "#663842",
                "#523927",
            ][tile - 12],
        )
        rect(8, 24, 503, 487, None, gold, 9)
        rect(17, 48, 494, 463, None, gold, 3)
        letters(
            [
                "К Н И Г И",
                "БУЛОЧНАЯ",
                "АПТЕКА",
                "Ч А Й",
                "ЦВѢТЫ",
                "Ч А С Ы",
                "СУКНА",
                "КОФЕ",
            ][tile - 12]
        )
        for y in (105, 375):
            line([(86, y), (426, y)], gold, 6)
            d.polygon([(256, y - 24), (234, y), (256, y + 24), (278, y)], gold)
    else:
        rect(0, 0, 511, 511, None, ink, 15)
        rect(14, 14, 497, 497, None, "#9d876f", 3)
    if tile < 8 or 9 <= tile <= 11 or tile >= 20:
        # Projected shadow of the lintel and recessed jambs. Keep it inside the frame.
        shade = Image.new("RGBA", im.size)
        pen = ImageDraw.Draw(shade)
        for k in range(48):
            pen.line(
                (17, 17 + k, 495, 17 + k), fill=(19, 15, 32, round(155 * (1 - k / 48)))
            )
            pen.line(
                (17 + k, 17, 17 + k, 495), fill=(18, 21, 36, round(126 * (1 - k / 48)))
            )
        pen.line((492, 22, 492, 492, 23, 492), fill=(255, 226, 169, 160), width=5)
        im.paste(shade, mask=shade.getchannel("A"))
    atlas.paste(im, (tile % 4 * size, tile // 4 * size))
atlas.resize((1536, 2304), Image.Resampling.LANCZOS).save(
    Path(__file__).parent / "demo/openings.png"
)
