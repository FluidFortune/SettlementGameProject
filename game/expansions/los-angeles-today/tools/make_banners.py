"""Draws the Mayor Zora banners (the owner, 8 Dec: "authoritarian banners throughout the city that say 'Hail Mayor
Zora' depicting a female figure with dirty blonde hair and a strong but also feminine cheekbone structure", and at City
Hall "ALL FOR ONE AND ONE FOR ZORA"). A poster in the style of the old propaganda posters: a heroic profile against
sunburst rays. The figure is drawn here from shapes; it is nobody's photograph.

    python3 make_banners.py        (writes ../data/banner_zora.png and ../data/banner_city_hall.png)
"""
import math, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
ANTON = "/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf"
RED, RED2, DEEP = (178, 22, 30), (150, 14, 22), (110, 8, 14)
GOLD, CREAM, INK = (226, 178, 64), (246, 232, 200), (22, 18, 18)
SKIN, SKIN_SH, SKIN_DEEP, SKIN_HI = (240, 200, 166), (222, 170, 138), (190, 128, 100), (252, 226, 200)
HAIR, HAIR_HI, HAIR_SH = (186, 154, 98), (220, 194, 138), (132, 104, 62)
LIP = (176, 70, 64)
COAT, COAT_HI = (30, 30, 38), (58, 58, 70)

def font(size): return ImageFont.truetype(ANTON, size)

def portrait(scale=2.0):
    """The figure, facing right and looking up toward the light, on a transparent ground (1000 x 1000 units)."""
    S = int(1000 * scale)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    P = lambda pts: [(x * scale, y * scale) for x, y in pts]
    # The coat: shoulders squared, a high collar, gold trim and a star on the breast.
    d.polygon(P([(170, 1000), (210, 800), (330, 735), (470, 712), (600, 708), (720, 730), (800, 790), (850, 1000)]), COAT)
    d.polygon(P([(600, 708), (720, 730), (800, 790), (840, 900), (700, 800)]), COAT_HI)
    d.polygon(P([(462, 706), (600, 698), (640, 740), (560, 760), (480, 752)]), INK)  # the collar's shadow
    d.line(P([(470, 712), (600, 708), (690, 760)]), fill=GOLD, width=int(10 * scale))
    d.line(P([(330, 735), (300, 1000)]), fill=GOLD, width=int(7 * scale))
    star(d, 660 * scale, 880 * scale, 34 * scale, GOLD)
    # Hair behind: long, dirty blonde, swept back by the wind.
    d.polygon(P([(560, 245), (520, 200), (440, 185), (360, 215), (300, 280), (265, 370), (245, 470), (225, 560), (180, 640),
                 (205, 690), (260, 700), (320, 690), (380, 700), (440, 690), (470, 640), (450, 560)]), HAIR)
    for strand in ([(470, 230), (380, 250), (310, 330), (280, 450), (240, 600), (200, 660)],
                   [(500, 260), (420, 300), (350, 400), (320, 520), (290, 640), (270, 695)],
                   [(520, 300), (460, 360), (400, 470), (380, 600), (360, 690)]):
        d.line(P(strand), fill=HAIR_SH, width=int(7 * scale), joint="curve")
    for strand in ([(530, 225), (430, 215), (350, 270), (300, 380), (280, 470)], [(480, 270), (400, 330), (360, 430)]):
        d.line(P(strand), fill=HAIR_HI, width=int(9 * scale), joint="curve")
    # The neck, its shadow under the jaw.
    d.polygon(P([(505, 560), (600, 600), (612, 700), (590, 720), (470, 715), (470, 620)]), SKIN)
    d.polygon(P([(470, 590), (560, 605), (520, 660), (470, 680)]), SKIN_SH)
    # The face in profile, chin raised: forehead, brow, nose, lips, a firm chin and a long clean jaw.
    face = [(560, 248), (598, 290), (616, 340), (622, 382), (616, 400), (634, 432), (652, 458), (664, 474), (652, 484), (638, 488),
            (642, 500), (652, 509), (640, 518), (633, 523), (644, 532), (640, 546), (636, 566), (628, 586), (610, 600),
            (585, 604), (540, 596), (500, 576), (472, 548), (462, 500), (466, 440), (480, 380), (510, 300)]
    d.polygon(P(face), SKIN)
    # Light from the upper right: the far side of the face in shade...
    d.polygon(P([(510, 300), (480, 380), (466, 440), (462, 500), (472, 548), (500, 576), (520, 560), (500, 480), (505, 380), (535, 300)]), SKIN_SH)
    # ...the hollow under the cheekbone, running from in front of the ear to the corner of the mouth (the strong bone)...
    d.polygon(P([(500, 474), (552, 468), (598, 476), (612, 500), (598, 516), (560, 528), (522, 532), (500, 512)]), SKIN_SH)
    d.polygon(P([(512, 480), (556, 472), (596, 480), (590, 488), (556, 484), (516, 492)]), SKIN_DEEP)
    # ...and the light along the cheekbone itself, high and sharp.
    d.polygon(P([(512, 452), (560, 438), (612, 440), (628, 452), (606, 462), (558, 460), (516, 470)]), SKIN_HI)
    d.polygon(P([(600, 300), (612, 340), (604, 380), (590, 340)]), SKIN_HI)  # the forehead's light
    d.polygon(P([(640, 440), (656, 462), (648, 466)]), SKIN_HI)  # the bridge of the nose
    # Jaw line: a clean edge of shadow.
    d.line(P([(472, 548), (520, 584), (585, 604), (612, 600)]), fill=SKIN_DEEP, width=int(5 * scale))
    # The ear, mostly under the hair.
    d.ellipse(P([(470, 430), (505, 492)]), fill=SKIN_SH)
    d.arc(P([(476, 438), (500, 486)]), 200, 40, fill=SKIN_DEEP, width=int(4 * scale))
    # Eye: almond, lashes, the iris turned up toward the light; the brow arched and strong.
    d.polygon(P([(582, 412), (598, 404), (614, 410), (604, 416), (590, 418)]), (250, 246, 240))
    d.ellipse(P([(597, 404), (609, 416)]), fill=(62, 88, 96))
    d.ellipse(P([(601, 407), (606, 412)]), fill=INK)
    d.line(P([(578, 411), (598, 402), (617, 408)]), fill=INK, width=int(5 * scale))
    d.line(P([(612, 406), (622, 398)]), fill=INK, width=int(3 * scale))
    d.line(P([(564, 388), (590, 376), (614, 378), (624, 386)]), fill=HAIR_SH, width=int(7 * scale))
    d.line(P([(586, 420), (606, 422)]), fill=SKIN_SH, width=int(3 * scale))
    # Nostril, and the lips: full, the mouth set.
    d.line(P([(644, 480), (652, 484)]), fill=SKIN_DEEP, width=int(4 * scale))
    d.polygon(P([(640, 500), (652, 509), (640, 516), (626, 514)]), LIP)
    d.polygon(P([(633, 523), (644, 530), (641, 540), (628, 534)]), LIP)
    d.line(P([(626, 516), (640, 518), (633, 523)]), fill=(120, 40, 40), width=int(3 * scale))
    # A lock of hair swept back from the forehead, over the top of the head.
    d.polygon(P([(560, 245), (590, 270), (570, 268), (520, 300), (470, 330), (440, 300), (480, 240), (520, 220)]), HAIR)
    d.line(P([(575, 262), (520, 270), (470, 310)]), fill=HAIR_HI, width=int(7 * scale), joint="curve")
    d.line(P([(560, 275), (510, 300), (480, 330)]), fill=HAIR_SH, width=int(5 * scale), joint="curve")
    return im

def star(d, cx, cy, r, col):
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        rr = r if k % 2 == 0 else r * 0.42
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, col)

def rays(d, cx, cy, w, h, n=28):
    for k in range(n):
        a0 = 2 * math.pi * k / n; a1 = 2 * math.pi * (k + 0.5) / n
        R = 4 * max(w, h)
        d.polygon([(cx, cy), (cx + math.cos(a0) * R, cy + math.sin(a0) * R), (cx + math.cos(a1) * R, cy + math.sin(a1) * R)], RED2)

def centred(d, text, y, size, col, W, x0=0):
    f = font(size)
    box = d.textbbox((0, 0), text, font=f)
    d.text((x0 + (W - (box[2] - box[0])) / 2 - box[0], y - box[1]), text, font=f, fill=col)

def poster():
    W, H = 2048, 4096  # drawn at twice the size, then halved
    im = Image.new("RGB", (W, H), RED)
    d = ImageDraw.Draw(im)
    rays(d, W * 0.6, H * 0.33, W, H)
    fig = portrait(2.0).resize((int(W * 1.04), int(W * 1.04)), Image.LANCZOS)
    im.paste(fig, (int(-W * 0.04), int(H * 0.08)), fig)
    # The lower panel: HAIL, and her name.
    d.rectangle([0, int(H * 0.63), W, H], fill=INK)
    d.rectangle([0, int(H * 0.63), W, int(H * 0.63) + 24], fill=GOLD)
    centred(d, "HAIL", int(H * 0.655), 720, GOLD, W)
    centred(d, "MAYOR ZORA", int(H * 0.835), 330, CREAM, W)
    for k in range(5):
        star(d, W / 2 + (k - 2) * 170, H * 0.955, 46, GOLD)
    # The top: the city, between stars.
    d.rectangle([0, 0, W, int(H * 0.07)], fill=INK)
    centred(d, "CITY OF LOS ANGELES", int(H * 0.013), 170, GOLD, W)
    # The frame.
    d.rectangle([0, 0, W - 1, H - 1], outline=GOLD, width=48)
    d.rectangle([48, 48, W - 49, H - 49], outline=INK, width=14)
    return im.resize((W // 2, H // 2), Image.LANCZOS)

def city_hall():
    W, H = 6144, 1024
    im = Image.new("RGB", (W, H), RED)
    d = ImageDraw.Draw(im)
    for side in (0, 1):
        cx = H * 0.62 if side == 0 else W - H * 0.62
        d.ellipse([cx - H * 0.44, H * 0.06, cx + H * 0.44, H * 0.94], fill=GOLD)
        d.ellipse([cx - H * 0.40, H * 0.10, cx + H * 0.40, H * 0.90], fill=DEEP)
        fig = portrait(1.0).resize((int(H * 0.9), int(H * 0.9)), Image.LANCZOS)
        if side == 1:
            fig = fig.transpose(Image.FLIP_LEFT_RIGHT)
        mask = Image.new("L", fig.size, 0)
        ImageDraw.Draw(mask).ellipse([fig.size[0] * 0.06, fig.size[1] * 0.06, fig.size[0] * 0.94, fig.size[1] * 0.94], fill=255)
        alpha = Image.composite(fig.split()[3], Image.new("L", fig.size, 0), mask)
        fig.putalpha(alpha)
        im.paste(fig, (int(cx - fig.size[0] / 2), int(H * 0.05)), fig)
    room = W - int(H * 2.6)
    size = 560
    while d.textbbox((0, 0), "ALL FOR ONE AND ONE FOR ZORA", font=font(size))[2] > room * 0.94:
        size -= 10
    box = d.textbbox((0, 0), "ALL FOR ONE AND ONE FOR ZORA", font=font(size))
    centred(d, "ALL FOR ONE AND ONE FOR ZORA", int((H - (box[3] - box[1])) / 2), size, CREAM, room, int(H * 1.3))
    d.rectangle([0, 0, W - 1, H - 1], outline=GOLD, width=40)
    d.rectangle([40, 40, W - 41, H - 41], outline=INK, width=12)
    return im.resize((W // 2, H // 2), Image.LANCZOS)

os.makedirs(OUT, exist_ok=True)
poster().save(os.path.join(OUT, "banner_zora.png"), optimize=True)
city_hall().save(os.path.join(OUT, "banner_city_hall.png"), optimize=True)
print("ok")
