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


def sign(index):
    """Paint at the proportions of the signboard before packing a square tile."""
    name, enamel = [
        ("КНИГИ", "#1f3944"), ("БУЛОЧНАЯ", "#642f32"),
        ("АПТЕКА", "#1e4a3f"), ("ЧАЙ", "#622f37"),
        ("ЦВѢТЫ", "#394a37"), ("ЧАСЫ", "#243a53"),
        ("СУКНА", "#572c42"), ("КОФЕ", "#483028"),
    ][index]
    panel = Image.new("RGB", (1024, 240), ink)
    pen = ImageDraw.Draw(panel)
    pen.rectangle((8, 8, 1015, 231), enamel, "#af8150", 8)
    pen.rectangle((18, 19, 1005, 220), None, gold, 3)
    # Brass corner rivets, pinstripes and two gilded palmettes.
    for sign_x in (1, -1):
        cx = 512 - sign_x*410
        for sign_y in (1, -1):
            cy = 120 - sign_y*86
            pen.ellipse((cx-60, cy-5, cx-50, cy+5), gold)
            pen.line((cx, cy, 512, cy), "#bf9157", 3)
            pen.polygon([(512,cy-7),(493,cy),(512,cy+7),(531,cy)], gold)
        if index == 5:
            pen.ellipse((cx-45,75,cx+45,165), ivory, gold, 5)
            for i in range(12):
                a = math.tau*i/12
                pen.line([(cx+r*math.cos(a),120+r*math.sin(a)) for r in (32,40)], ink, 4)
            pen.line((cx-20,106,cx,120,cx+19,99), ink, 5)
            continue
        pen.polygon([(cx-44,120),(cx,64),(cx+44,120),(cx,176)], None, gold, 3)
        for i in range(4):
            a = math.pi*i/2
            pen.polygon([(cx+dx*math.cos(a)-dy*math.sin(a),
                          120+dx*math.sin(a)+dy*math.cos(a))
                         for dx,dy in [(0,0),(13,9),(30,0),(13,-9)]], gold)
        for x in (cx-53,cx+53):
            pen.ellipse((x-5,115,x+5,125), gold)
    # Fit the actual Cyrillic ink bounds, including the breve over Й.
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", 154)
    mask = Image.new("L", (1600, 256))
    glyphs = ImageDraw.Draw(mask)
    x = 0
    for char in name:
        glyphs.text((x,180), char, 255, font, anchor="ls", stroke_width=1)
        x += round(font.getlength(char)) + (16 if len(name) < 6 else 3)
    mask = mask.crop(mask.getbbox())
    width = min(666, round(mask.width * 124/mask.height))
    mask = mask.resize((width, 124), Image.Resampling.LANCZOS)
    for dx,dy,tint in [(5,7,ink),(2,3,"#a17549"),(0,0,"#ffe2a0")]:
        panel.paste(tint, (512-width//2+dx,58+dy,512+width-width//2+dx,182+dy), mask)
    return panel.resize(im.size, Image.Resampling.LANCZOS)


def door(bronze):
    """Double leaf with a glazed fanlight, brass pulls and forged ironwork."""
    dark, face = ("#1b3037","#305454") if bronze else ("#382632","#704332")
    trim = "#b08a54"
    rect(0,0,511,511,dark)
    d.pieslice((24,4,488,196),180,360,"#68788b",ink,8)
    for x in [57,139,256,373,455]:
        line([(256,96),(x,0)],dark,9)
    line([(0,98),(512,98)],trim,5)
    for x in (20,264):
        rect(x,105,x+226,493,face,ink)
        rect(x+10,115,x+216,337,dark,trim,3)
        rect(x+24,123,x+202,327,"#48566b",ink)
        for s in (-1,1):
            a = x+113
            line([(a+s*31,127),(a+s*18,215),(a+s*62,264),(a+s*35,325)],ink,7)
            for k in (141,269):
                b = a+s*44
                d.ellipse((b-35,k,b+35,k+48),None,ink,7)
            line([(a,168),(a+s*39,209),(a,247)],trim,6)
        for y,h in ((348,87),(444,32)):
            rect(x+12,y,x+214,y+h,dark,trim,3)
            rect(x+23,y+7,x+203,y+h-5,face,ink,4)
            line([(x+27,y+h-8),(x+27,y+10),(x+200,y+10)],"#976f4f" if not bronze else "#5c7470",4)
        d.ellipse((x+87,374,x+137,406),dark,trim,3)
        d.polygon([(x+112,377),(x+128,390),(x+112,403),(x+96,390)],gold)
    rect(252,98,259,505,ink)
    for x in (219,293):
        rect(x-12,252,x+12,329,ink)
        rect(x-7,257,x+7,321,trim,gold,3)
        for y in (254,320):
            d.ellipse((x-11,y-7,x+11,y+7),gold)
    rect(17,488,494,495,trim)


def window_drapes(tile):
    for x, s in ((0,1),(512,-1)):
        fabric = ["#998787","#dacbb9","#8e7779","#c2b3a5","#a59187"]
        for j,tint in enumerate(fabric):
            w = s * (158-27*j)
            d.polygon([(x,0),(x+w,0),(x+w*.74,192),(x+w*.39,320),
                       (x+w*.59,469),(x,469)],tint)
        line([(x,319),(x+s*65,315),(x+s*49,337)],"#d2a966",6)
    if tile == 3:
        for i in range(13):
            d.pieslice((i*40-12,52,i*40+52,114),0,180,ivory)
        rect(0,0,512,87,ivory)


def ware(tile, x, y, i):
    # A shelf holds one of six hand-painted assortments.
    palette = ["#9f4d43","#536e6a","#51414f","#b69263","#7b5641"]
    tint = palette[(x+i)%5]
    if tile == 9:
        w, h = 16+(i%3)*3, 43+(i*29)%40
        rect(x-8,y-h,x+8,y,tint,ink)
        rect(x-9,y-h-5,x+9,y-h+5,gold)
        d.rounded_rectangle((x-w,y-h+12,x+w,y),8,tint,ink,3)
        rect(x-w+4,y-h+20,x+w-4,y-8,"#d1b188")
        line([(x-w+5,y-h+21),(x-w+5,y-10)],ivory,3)
    elif tile == 10:
        h = 52+(x*19)%28
        for j in range(3):
            a = x-28+j*19
            top = y-h+5*(j%2)
            rect(a,top,a+20,y,palette[(x+j)%5],ink,2)
            for dy in (6,11,h-15):
                line([(a+4,top+dy),(a+15,top+dy)],gold,2)
            rect(a+6,top+21,a+12,top+29,ivory)
    elif tile == 11:
        rect(x-12,y-49,x+12,y,tint,ink,2)
        d.ellipse((x-13,y-56,x+13,y-43),gold,ink,2)
        d.ellipse((x-8,y-40,x+8,y-14),ivory)
    elif tile == 21:
        d.ellipse((x-29,y-34,x+29,y),"#a25b31",ink,3)
        d.ellipse((x-26,y-33,x+22,y-12),"#da924a")
        for dx in (-13,0,13):
            line([(x+dx,y-30),(x+dx-7,y-18)],"#ffe0a2",4)
    elif tile == 22:
        for j in range(8):
            a = j*2.39
            tx, ty = x+int(37*math.cos(a)), y-92+int((20+i*4)*math.sin(a))
            line([(x,y-30),(tx,ty)],"#89996b",6)
            d.polygon([(tx,ty+24),(tx-16,ty+9),(tx-18,ty-10)],"#749165")
            d.ellipse((tx-13,ty-14,tx+13,ty+13),["#d49583",ivory,"#ab5658"][j%3])
            d.ellipse((tx-5,ty-3,tx+6,ty+6),"#c78658")
        d.polygon([(x-26,y-54),(x+26,y-54),(x+17,y),(x-17,y)],tint,ink,3)
        rect(x-28,y-58,x+28,y-51,gold)
    else:
        for j in range(2+i%3):
            top = y-20*j
            d.rounded_rectangle((x-32,top-23,x+32,top),8,palette[(x+j)%5],ink,3)
            rect(x-18,top-20,x-12,top-4,ivory)


def shop(tile):
    # Lacquered wood, brass shelf edges, hanging milk glass pendants.
    for x in (136,376):
        line([(x,0),(x,157)],ink,4)
        d.ellipse((x-35,135,x+35,201),"#7e6560")
        d.ellipse((x-22,147,x+22,190),"#ffd79a",wood,3)
        d.polygon([(x-8,142),(x+8,142),(x+23,156),(x-23,156)],ink)
        d.ellipse((x-13,154,x+12,179),"#fff0c8")
        rect(x-108,300,x+108,438,"#453540",ink,6)
        for level in ([419] if tile in (8,11,22) else [337,419]):
            if tile == 8:
                # A pair of enamel clock faces with brass pendulums.
                rect(x-70,229,x+70,419,"#694535",ink,6)
                rect(x-54,312,x+54,406,"#312c38",gold,3)
                dx = 13 if x == 136 else -17
                line([(x,315),(x+dx,384)],gold,5)
                d.ellipse((x+dx-15,368,x+dx+15,398),gold,wood,3)
                d.ellipse((x-54,220,x+54,328),ivory,gold,6)
                for k in range(12):
                    a = k*math.pi/6
                    line([(x+r*math.cos(a),274+r*math.sin(a)) for r in (34,44)],ink,4)
                line([(x-26,261),(x,274),(x+26,251)],ink,6)
            elif tile == 11 and x == 136:
                # A brass samovar with two ears and a spigot.
                rect(x-24,235,x+24,415,"#99623e",ink,3)
                for side in (-1,1):
                    a = x+side*64
                    d.ellipse((a-24,288,a+24,329),None,gold,7)
                d.ellipse((x-65,268,x+65,382),"#a86539",ink,5)
                d.ellipse((x-49,275,x+29,369),"#e2a554")
                d.ellipse((x-30,284,x+2,337),"#ffe299")
                for b,w in ((245,32),(272,63),(379,38),(411,56)):
                    rect(x-w,b-6,x+w,b+6,gold,wood,3)
                line([(x+27,353),(x+69,353),(x+69,371)],gold,7)
            else:
                n = 2 if tile == 22 else (3 if tile in (10,23,21) else 4)
                for i in range(n):
                    a = round(x+((i+.5)/n-.5)*201)
                    ware(tile,a,level,i)
                    if tile == 11:
                        ware(tile,a,level-58,i)
            rect(x-108,level,x+108,level+13,ink)
            line([(x-106,level+1),(x+106,level+1)],"#bf975e",4)
        if tile in (9,10,23):
            rect(x-50,232,x+50,279,"#eddcb6",ink)
            for y in (246,254,262):
                line([(x-31,y),(x+31,y)],wood,3)
    # Oblique highlights cross the glass but stop at the dark sashes.
    for x in (-48,235):
        d.polygon([(x,317),(x+32,312),(x+163,115),(x+138,115)],"#737f99")
        line([(x+47,301),(x+170,117)],"#9a9da7",4)
    for x in (0,247,493):
        rect(x,0,x+18,512,ink)
        rect(x+4,9,x+9,494,"#745343")
    for x in range(40,512,72):
        rect(x,0,x+5,108,ink)
        if tile in (9,11,22):
            d.polygon([(x+3,28),(x-18,67),(x+3,110),(x+24,67)],gold,wood,3)
    for y in (108,439,498):
        rect(0,y,512,y+13,ink)
        rect(0,y,512,y+3,"#ae895b")
    for x in (17,265):
        rect(x,454,x+230,493,wood,ink)
        rect(x+13,461,x+217,486,"#432d36","#ad8454",2)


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
            window_drapes(tile)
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
        door(tile == 7)
    if tile in (8, 9, 10, 11, 21, 22, 23):
        shop(tile)
    if 12 <= tile < 20:
        im = sign(tile-12)
    else:
        rect(0, 0, 511, 511, None, ink, 15)
        rect(14, 14, 497, 497, None, "#9d876f", 3)
    if tile <= 11 or tile >= 20:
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
