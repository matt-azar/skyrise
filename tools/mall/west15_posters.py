#!/usr/bin/env python3
"""Draws the posters of Marlowe's and The Other Shoe into art/textures/mall_west15/.

  tools/mall/west15_posters.py CUTOUTS

CUTOUTS is a folder of pictures of the shops' own models on clear backgrounds: folk.png,
shoes.png, hats.png and giant.png. Everything else is drawn here. Needs Pillow and scipy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_west15"
CUT = Path(sys.argv[1])
W, H = 1024, 1536 # Drawn double, then halved.
PLUM, MAUVE, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK, PAPER = "#4a2246", "#6a3a62", "#eaa888", "#e2bda4", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24", "#f4ead8"


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def sheet(color, size=(W, H)):
    image = Image.new("RGB", size, color)
    return image, ImageDraw.Draw(image)


def write(draw, at, text, name, size, color, anchor="mm", wide=None, gap=6):
    f = font(name, size)
    while wide and max(draw.textlength(line, f) for line in text.split("\n")) > wide:
        size -= 2
        f = font(name, size)
    if "\n" in text:
        draw.multiline_text(at, text, fill=color, font=f, anchor=anchor, align={"l": "left", "m": "center", "r": "right"}[anchor[0]], spacing=gap)
    else:
        draw.text(at, text, fill=color, font=f, anchor=anchor)


def cutouts(name):
    """The separate things in a picture, from left to right."""
    image = Image.open(CUT / f"{name}.png").convert("RGBA")
    alpha = np.asarray(image)[..., 3]
    labels, count = ndimage.label(ndimage.binary_dilation(alpha > 30, iterations=9))
    found = []
    for spot in ndimage.find_objects(labels):
        piece = image.crop((spot[1].start, spot[0].start, spot[1].stop, spot[0].stop))
        if piece.width > 60:
            found.append((spot[1].start, piece))
    return [piece for _, piece in sorted(found, key=lambda q: q[0])]


def put(image, piece, middle, tall, turn=0.0, flat=None, shadow=None, off=(18, 18)):
    piece = piece.resize((round(piece.width * tall / piece.height), round(tall)), Image.LANCZOS)
    if turn:
        piece = piece.rotate(turn, Image.BICUBIC, expand=True)
    at = (round(middle[0] - piece.width / 2), round(middle[1] - piece.height / 2))
    alpha = piece.getchannel("A")
    if shadow:
        image.paste(Image.new("RGB", piece.size, shadow), (at[0] + off[0], at[1] + off[1]), alpha)
    image.paste(Image.new("RGB", piece.size, flat) if flat else piece, at, alpha)


def zigzag(draw, x, y, step, high, count, color, width):
    draw.line([(x + i * step, y + (high if i % 2 else 0)) for i in range(count)], fill=color, width=width, joint="curve")


def confetti(draw, box, count, colors, seed, big=26):
    dice = np.random.default_rng(seed)
    for i in range(count):
        x, y = dice.uniform(box[0], box[2]), dice.uniform(box[1], box[3])
        color, kind, r = colors[i % len(colors)], i % 4, dice.uniform(0.5, 1) * big
        if kind == 0:
            draw.ellipse((x - r / 2, y - r / 2, x + r / 2, y + r / 2), fill=color)
        elif kind == 1:
            draw.polygon([(x, y - r), (x + r, y + r * 0.7), (x - r, y + r * 0.7)], fill=color)
        elif kind == 2:
            zigzag(draw, x - r * 2, y, r, r * 0.8, 5, color, max(4, round(r / 3.5)))
        else:
            a = dice.uniform(0, 3.14)
            draw.line((x - np.cos(a) * r, y - np.sin(a) * r, x + np.cos(a) * r, y + np.sin(a) * r), fill=color, width=max(5, round(r / 3)))


def finish(image, name, size=None):
    grain = np.random.default_rng(3).normal(0, 2.2, (image.height, image.width, 1))
    image = Image.fromarray(np.clip(np.asarray(image, float) + grain, 0, 255).astype(np.uint8))
    image = image.resize(size or (image.width // 2, image.height // 2), Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True)
    image.save(OUT / f"{name}.webp", quality=84, method=6)
    print(name, (OUT / f"{name}.webp").stat().st_size // 1024, "KB")


def fade(top, bottom, size=(W, H)):
    a, b = (np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float) for c in (top, bottom))
    t = np.linspace(0, 1, size[1])[:, None, None]
    return Image.fromarray(np.broadcast_to(a + (b - a) * t, (size[1], size[0], 3)).astype(np.uint8))


def shoulders(folk): # Shoulders are back.
    image, draw = sheet(CORAL)
    draw.rectangle((0, 980, W, H), fill=PLUM)
    draw.ellipse((150, 210, 874, 934), fill=PINK)
    for i in range(9):
        draw.rectangle((0, 1010 + i * 30, W, 1016 + i * 30), fill=MAUVE)
    put(image, folk[1], (512, 800), 1050, shadow=TEAL, off=(34, 10))
    draw.rectangle((0, 1240, W, H), fill=PLUM)
    write(draw, (512, 110), "SHOULDERS", "bold", 190, PLUM, wide=900)
    write(draw, (512, 1330), "are back.", "script", 190, CREAM)
    write(draw, (512, 1465), "MARLOWE'S  ·  MEN'S  ·  LEVEL 15", "sign", 42, CORAL)
    finish(image, "shoulders")


def spring(folk):
    image = fade("#a8d0c8", CREAM)
    draw = ImageDraw.Draw(image)
    confetti(draw, (30, 330, W - 30, 1180), 46, [PINK, AMBER, TEAL, PAPER], 4, 34)
    put(image, folk[0], (330, 830), 900, shadow=PLUM)
    put(image, folk[2], (700, 850), 880, shadow=PLUM)
    draw.rectangle((0, 1240, W, H), fill=TEAL)
    write(draw, (512, 170), "Spring", "script", 270, PLUM)
    write(draw, (512, 1330), "HAS BEEN DELAYED", "bold", 110, PAPER, wide=920)
    write(draw, (512, 1440), "Coats will continue until further notice.", "sign_light", 46, PAPER)
    finish(image, "spring")


def hats_(hats):
    image, draw = sheet(TEAL)
    for i in range(12):
        for j in range(17):
            x, y = i * 92 + (j % 2) * 46, j * 92
            draw.ellipse((x - 7, y - 7, x + 7, y + 7), fill="#2fa09a")
    for i, (hat, color) in enumerate(zip([hats[2], hats[3], hats[0]], [CORAL, AMBER, PINK])):
        y = 330 + i * 330
        draw.rounded_rectangle((180, y - 130, 844, y + 150), 140, fill=color)
        put(image, hat, (512, y - 10), [320, 270, 220][i], shadow=PLUM, off=(14, 14))
    write(draw, (512, 95), "HATS", "bold", 150, PAPER)
    write(draw, (512, 1310), "Above all.", "script", 190, PAPER)
    write(draw, (512, 1455), "Kindly return them to a head.", "sign_light", 44, CREAM)
    finish(image, "hats")


def bottle(draw, x, y, wide, tall, glass, liquid, cap, shape="square"):
    neck = wide * 0.16
    if shape == "square":
        draw.rounded_rectangle((x - wide / 2, y - tall, x + wide / 2, y), wide * 0.08, fill=glass)
        draw.rounded_rectangle((x - wide * 0.41, y - tall * 0.74, x + wide * 0.41, y - wide * 0.09), wide * 0.05, fill=liquid)
    elif shape == "steps": # A stepped tower, like the building.
        for i in range(4):
            w = wide * (1 - i * 0.2)
            draw.rectangle((x - w / 2, y - tall * (i + 1) / 4, x + w / 2, y - tall * i / 4), fill=glass if i % 2 else liquid)
    else:
        draw.ellipse((x - wide / 2, y - tall, x + wide / 2, y), fill=glass)
        draw.chord((x - wide * 0.41, y - tall * 0.92, x + wide * 0.41, y - tall * 0.08), -10, 190, fill=liquid)
    draw.rectangle((x - neck, y - tall - wide * 0.14, x + neck, y - tall + 2), fill=cap)
    draw.rounded_rectangle((x - wide * 0.24, y - tall - wide * 0.5, x + wide * 0.24, y - tall - wide * 0.12), wide * 0.05, fill=cap)


def mezzanine():
    image = fade(PLUM, "#1a0d1e")
    draw = ImageDraw.Draw(image)
    for i in range(7): # Arches, one inside another.
        r = 470 - i * 58
        color = [PINK, MAUVE, CORAL, MAUVE, AMBER, PLUM, "#2a1530"][i]
        draw.pieslice((512 - r, 760 - r, 512 + r, 760 + r), 180, 360, fill=color)
        draw.rectangle((512 - r, 758, 512 + r, 1100), fill=color)
    bottle(draw, 512, 1100, 210, 330, "#f0c8b0", PINK, AMBER)
    draw.rectangle((0, 1100, W, 1112), fill=AMBER)
    write(draw, (512, 170), "MEZZANINE", "deco", 170, CREAM, wide=900)
    write(draw, (512, 1230), "Neither here nor there.", "script", 110, CORAL, wide=900)
    write(draw, (512, 1440), "A FRAGRANCE BETWEEN FLOORS", "sign", 42, CREAM)
    finish(image, "mezzanine")


def overcoat(folk):
    image, draw = sheet("#2b3038")
    draw.rectangle((512, 0, W, H), fill=CREAM)
    put(image, folk[4], (512, 760), 1420, flat=DARK)
    crop = image.copy()
    half = Image.new("RGB", (W, H), CREAM)
    put(half, folk[4], (512, 760), 1420, flat="#8a3a34")
    image.paste(half.crop((512, 0, W, H)), (512, 0))
    draw = ImageDraw.Draw(image)
    bottle(draw, 820, 1300, 190, 240, "#b88a5a", "#7a4a2a", DARK)
    write(draw, (60, 1330), "OVERCOAT", "bold", 150, CREAM, "lm", 420)
    write(draw, (60, 1420), "No. 4", "script", 110, CORAL, "lm")
    write(draw, (964, 1420), "Somebody else's.", "script", 80, PLUM, "rm", 410)
    write(draw, (60, 90), "pour lui", "serif", 60, CREAM, "lm")
    write(draw, (964, 90), "ou quelqu'un", "serif", 60, PLUM, "rm")
    finish(image, "overcoat")


def lobby():
    image, draw = sheet(PAPER)
    for i in range(6):
        x = 90 + i * 150
        draw.rectangle((x, 260, x + 92, 1120), fill=[TEAL, "#2fa09a"][i % 2])
        draw.rectangle((x - 14, 236, x + 106, 268), fill=PLUM)
        draw.rectangle((x - 14, 1100, x + 106, 1130), fill=PLUM)
    bottle(draw, 512, 1130, 420, 620, AMBER, CORAL, PLUM, "steps")
    write(draw, (512, 130), "LOBBY", "deco", 200, PLUM)
    write(draw, (512, 1240), "eau de building", "script", 130, TEAL)
    write(draw, (512, 1400), "Marble. Floor wax. Somewhere, a revolving door.", "serif", 44, DARK, wide=900)
    finish(image, "lobby")


def wrap():
    image, draw = sheet(PINK)
    for i in range(-20, 40):
        draw.line((i * 80, 0, i * 80 + H, H), fill="#e07eaa", width=30)
    things = [((250, 640, 760, 1010), TEAL), ((330, 420, 660, 640), AMBER), ((420, 270, 580, 420), PLUM)]
    for (x0, y0, x1, y1), color in things:
        draw.rectangle((x0 + 22, y0 + 22, x1 + 22, y1 + 10), fill="#a84a78")
        draw.rectangle((x0, y0, x1, y1), fill=color)
        draw.rectangle(((x0 + x1) / 2 - 18, y0, (x0 + x1) / 2 + 18, y1), fill=PAPER)
    for side in (-1, 1):
        draw.ellipse((500 + side * 52 - 52, 190, 500 + side * 52 + 52, 270), outline=PAPER, width=20)
    draw.rectangle((0, 1090, W, H), fill=PLUM)
    write(draw, (512, 1190), "WE WRAP ANYTHING", "bold", 120, PAPER, wide=920)
    write(draw, (512, 1330), "even that", "script", 140, CORAL)
    write(draw, (512, 1460), "GIFT WRAP  ·  AT THE BACK  ·  NO CHARGE, NO QUESTIONS", "sign", 34, CREAM)
    finish(image, "wrap")


def sale(folk): # A wide banner.
    image, draw = sheet(PLUM, (2048, 640))
    draw.polygon([(0, 0), (720, 0), (560, 640), (0, 640)], fill=PINK)
    draw.polygon([(720, 0), (800, 0), (640, 640), (560, 640)], fill=AMBER)
    for i, k in enumerate((3, 0, 5)):
        put(image, folk[k], (130 + i * 200, 350), 640, shadow="#a84a78")
    write(draw, (1410, 210), "THE QUIET SALE", "bold", 200, PAPER, wide=1180)
    write(draw, (1410, 400), "Everything must stay.", "script", 150, CORAL, wide=1150)
    write(draw, (1410, 560), "UP TO 0% OFF SELECTED SILENCES", "sign", 48, CREAM)
    finish(image, "sale")


def drops(giant):
    image, draw = sheet("#143f42")
    for i, r in enumerate((460, 370, 280, 190)):
        draw.ellipse((512 - r, 1150 - r * 0.32, 512 + r, 1150 + r * 0.32), fill=["#1a5256", TEAL, "#2fa09a", CREAM][i])
    put(image, giant[0], (520, 640), 520, turn=-24, shadow="#0c2a2c", off=(0, 60))
    for x in (270, 420, 640, 770):
        draw.line((x, 175, x, 270 + (x * 7) % 90), fill=CORAL, width=12)
    write(draw, (512, 95), "THE OTHER SHOE", "bold", 120, PAPER, wide=920)
    write(draw, (512, 1360), "We'll let you know", "script", 130, CORAL, wide=900)
    write(draw, (512, 1460), "when it drops.", "script", 100, CORAL)
    finish(image, "drops")


def gallop(shoes):
    image = fade(AMBER, PINK)
    draw = ImageDraw.Draw(image)
    for i in range(14):
        draw.rectangle((0, 380 + i * 52, W - i * 40, 380 + i * 52 + 26 - i), fill=[PLUM, TEAL][i % 2])
    put(image, shoes[1], (560, 760), 470, turn=14, shadow=PLUM, off=(-60, 40))
    write(draw, (512, 200), "GALLOP", "bold", 300, PLUM, wide=940)
    write(draw, (512, 1270), "Leave.", "script", 260, PAPER)
    write(draw, (512, 1450), "THE RUNNING SHOE. RUN WHERE IS UP TO YOU.", "sign", 38, PLUM, wide=940)
    finish(image, "gallop")


def weather(shoes):
    image, draw = sheet(TEAL)
    dice = np.random.default_rng(2)
    for _ in range(150):
        x, y = dice.uniform(0, W), dice.uniform(0, 1150)
        draw.line((x, y, x - 14, y + 60), fill="#58b0b0", width=6)
    draw.ellipse((120, 960, 904, 1160), fill="#176a68")
    draw.ellipse((220, 990, 804, 1120), fill="#58b0b0")
    put(image, shoes[2], (512, 780), 620, shadow="#0f5250", off=(24, 24))
    write(draw, (512, 180), "BOOTS", "bold", 260, CREAM)
    write(draw, (512, 1270), "Weather sold separately.", "script", 120, PAPER, wide=920)
    write(draw, (512, 1440), "PUDDLE & SON  ·  SINCE IT STARTED", "sign", 42, CREAM)
    finish(image, "weather")


def elevation(shoes):
    image, draw = sheet(PAPER)
    for i in range(8):
        draw.rectangle((i * 128, 1160 - i * 95, W, 1160 - i * 95 + 95), fill=[PINK, CORAL][i % 2])
        draw.rectangle((i * 128, 1160 - i * 95, W, 1160 - i * 95 + 12), fill=PLUM)
    put(image, shoes[0], (430, 610), 420, shadow=CREAM, off=(20, 30))
    draw.rectangle((0, 1250, W, H), fill=PLUM)
    write(draw, (70, 150), "ELEVATION", "deco", 150, PLUM, "lm", 880)
    write(draw, (512, 1345), "Three inches nearer the ceiling.", "script", 100, CORAL, wide=920)
    write(draw, (512, 1465), "THE EVENING PUMP, IN ALARM RED", "sign", 42, CREAM)
    finish(image, "elevation")


def anatomy():
    """The bones of the foot, more or less."""
    image, draw = sheet("#efe4cc")
    bone, ink = "#fbf6ea", "#3a2a30"
    def lump(points, name=None, at=None, side="l"):
        draw.polygon(points, fill=bone, outline=ink, width=6)
        if name:
            x, y = np.mean([p[0] for p in points]), np.mean([p[1] for p in points])
            draw.line((x, y, *at), fill="#b02a38", width=4)
            draw.ellipse((x - 8, y - 8, x + 8, y + 8), fill="#b02a38")
            write(draw, (at[0] + (-10 if side == "r" else 10), at[1]), name, "serif", 36, ink, "rm" if side == "r" else "lm")
    def bar(x0, y0, x1, y1, w0, w1):
        d = np.array([x1 - x0, y1 - y0], float); d /= np.hypot(*d); n = np.array([-d[1], d[0]])
        L = np.hypot(x1 - x0, y1 - y0)
        pts = []
        for s, ts in ((1, np.linspace(0, 1, 14)), (-1, np.linspace(1, 0, 14))):
            for t in ts:
                w = (w0 + (w1 - w0) * t) * (0.62 + 0.38 * abs(2 * t - 1) ** 2.5) * (0.55 + 0.45 * min(1, min(t, 1 - t) * 9))
                pts.append(tuple(np.array([x0, y0]) + d * L * t + n * s * w))
        return pts
    write(draw, (512, 110), "KNOW YOUR FOOT", "bold", 130, PLUM, wide=900)
    write(draw, (512, 200), "a chart for the fitting room", "serif", 44, ink)
    toes = [(360, 560, 330, 400, 40, 3), (450, 570, 440, 370, 25, 4), (525, 590, 530, 400, 23, 4), (595, 625, 615, 455, 22, 4), (660, 680, 700, 540, 21, 4)]
    names = [("The Big One", (300, 330), "r"), ("The Ambitious One", (620, 290), "l"), None, None, ("Along for the ride", (712, 640), "l")]
    for i, (x0, y0, x1, y1, w, n) in enumerate(toes):
        base = (430 + i * 38, 860 + i * 18)
        lump(bar(*base, x0, y0 + 12, w * 0.8, w), *(("The Quiet Bones", (735, 800), "l") if i == 4 else ()))
        steps = 2 if i == 0 else 3
        for j in range(steps):
            a, b = j / steps, (j + 0.9) / steps
            part = bar(x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b, w * (0.95 - j * 0.12), w * (0.85 - j * 0.14))
            lump(part, *(names[i] if names[i] and j == steps - 1 else ()))
    lump([(390, 880), (470, 870), (560, 900), (630, 940), (610, 1010), (500, 1000), (400, 970)], "Middle management", (360, 960), "r")
    lump([(420, 1000), (560, 1010), (590, 1090), (480, 1120), (410, 1080)], "The Hinge", (735, 1050), "l")
    lump([(430, 1130), (560, 1110), (610, 1200), (590, 1310), (500, 1350), (420, 1300), (400, 1200)], "Heel (load bearing)", (370, 1260), "r")
    write(draw, (512, 1445), "Twenty-six bones each. Please count yours before leaving.", "serif", 38, ink, wide=920)
    finish(image, "anatomy")


def leaves(): # The backs of the shop windows, wide and plain enough to dress in front of.
    size = (1280, 1024)
    image = fade(AMBER, CORAL, size)
    draw = ImageDraw.Draw(image)
    dice = np.random.default_rng(8)
    draw.ellipse((760, 90, 1160, 490), fill=CREAM)
    for i, x in enumerate((130, 420, 1010, 1190)):
        draw.polygon([(x - 16, 1024), (x - 9, 200), (x + 9, 200), (x + 16, 1024)], fill=PLUM)
        for j in range(6):
            y, s = 330 + j * 95, 1 if j % 2 else -1
            draw.line((x, y, x + s * 110, y - 90), fill=PLUM, width=10)
    for i in range(170):
        x, y, r, a = dice.uniform(0, 1280), dice.uniform(0, 1024) ** 1.0, dice.uniform(14, 34), dice.uniform(0, 6.3)
        pts = [(x + np.cos(a + t) * r * s, y + np.sin(a + t) * r * s) for t, s in zip(np.linspace(0, 6.283, 11)[:-1], [1.3, 0.5] * 5)]
        draw.polygon(pts, fill=["#b84a34", "#d8702c", PINK, "#8a3a34"][i % 4])
    finish(image, "window_autumn")


def night():
    size = (1480, 1024)
    image = fade("#1c1640", "#4a5a9a", size)
    draw = ImageDraw.Draw(image)
    dice = np.random.default_rng(5)
    for i in range(3):
        color = ["#33407c", "#465a96", "#7f94c4"][i]
        y = 640 + i * 110
        pts = [(x, y + 70 * np.sin(x / (170 + i * 60) + i * 2)) for x in range(0, 1500, 20)]
        draw.polygon([(0, 1024)] + pts + [(1480, 1024)], fill=color)
        for _ in range(9 - i * 2):
            x, s = dice.uniform(0, 1480), 60 + i * 45
            base = y + 70 * np.sin(x / (170 + i * 60) + i * 2) + 12
            for j in range(3):
                draw.polygon([(x - s * (0.5 - j * 0.11), base - s * j * 0.62), (x + s * (0.5 - j * 0.11), base - s * j * 0.62), (x, base - s * (1.05 + j * 0.62))], fill=["#26305f", "#33407c", "#e8ecf8"][i])
    for _ in range(260):
        x, y, r = dice.uniform(0, 1480), dice.uniform(0, 1024), dice.uniform(2, 7)
        draw.ellipse((x - r, y - r, x + r, y + r), fill="#eef2ff")
    draw.ellipse((1130, 90, 1290, 250), fill="#f4ead8")
    draw.ellipse((1090, 70, 1240, 220), fill="#231c4a")
    finish(image, "window_winter")


def beach():
    size = (1280, 1024)
    image, draw = sheet("#7fd0cc", size)
    for i in range(18):
        a = i * 20
        draw.pieslice((-260, -560, 1540, 1240), a, a + 10, fill="#93dad4")
    draw.ellipse((430, 130, 850, 550), fill=AMBER)
    draw.ellipse((480, 180, 800, 500), fill="#f8cc6a")
    for i in range(5):
        y = 560 + i * 44
        pts = [(x, y + 15 * np.sin(x / 48 + i * 1.8)) for x in range(0, 1300, 10)]
        draw.polygon([(0, 1024)] + pts + [(1280, 1024)], fill=[TEAL, "#2fa09a", "#58b0b0", "#a8d0c8", "#f0dcb0"][i])
    finish(image, "window_summer")


def papers(): # What the gift wrapping desk wraps in.
    size = (512, 512)
    for name, back, fore, kind in (("paper_stripes", PINK, PAPER, 0), ("paper_dots", TEAL, AMBER, 1), ("paper_zigzag", AMBER, PLUM, 2), ("paper_night", "#2a2450", "#f4ead8", 3)):
        image, draw = sheet(back, size)
        if kind == 0:
            for i in range(8):
                draw.rectangle((i * 64, 0, i * 64 + 26, 512), fill=fore)
        elif kind == 1:
            for i in range(9):
                for j in range(9):
                    x, y = i * 64 + (j % 2) * 32, j * 64
                    draw.ellipse((x - 13, y - 13, x + 13, y + 13), fill=fore)
        elif kind == 2:
            for j in range(-1, 9):
                draw.line([(i * 32, j * 64 + (32 if i % 2 else 0)) for i in range(17)], fill=fore, width=14)
        else:
            dice = np.random.default_rng(1)
            for _ in range(46):
                x, y, r = dice.uniform(12, 500), dice.uniform(12, 500), dice.uniform(4, 13)
                draw.polygon([(x + np.cos(t) * r * s, y + np.sin(t) * r * s) for t, s in zip(np.linspace(0, 6.283, 9)[:-1], [1, 0.3] * 4)], fill=fore)
        finish(image, name, (256, 256))


folk, shoe, hat, giant = (cutouts(name) for name in ("folk", "shoes", "hats", "giant"))
print(len(folk), len(shoe), len(hat), len(giant))
shoulders(folk); spring(folk); hats_(hat); mezzanine(); overcoat(folk); lobby(); wrap(); sale(folk)
drops(giant); gallop(shoe); weather(shoe); elevation(shoe); anatomy(); leaves(); night(); beach(); papers()
