#!/usr/bin/env python3
"""Draws the cellar's pictures into art/textures/jazz_cellar: the cuts for the hand press
(pictures.png, white on nothing, 4 by 2) and the labels of the wines in
data/jazz_club/cellar.json (wine_labels.webp, 4 by 2).

  tools/jazz_club/cellar.py

Needs Pillow.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_cellar"
FONTS = ROOT / "art/fonts"
S = 1024 # Each cut is drawn large and made smaller.


def cut():
    im = Image.new("L", (S, S), 0)
    return im, ImageDraw.Draw(im)


def star(d, x, y, r, fill=255, points=5, inner=0.42, turn=-90):
    d.polygon([(x + math.cos(math.radians(turn + i * 180 / points)) * (r if i % 2 == 0 else r * inner),
                y + math.sin(math.radians(turn + i * 180 / points)) * (r if i % 2 == 0 else r * inner)) for i in range(points * 2)], fill=fill)


def moon():
    im, d = cut()
    for i in range(32):
        a = math.radians(i * 11.25)
        r0, r1 = 408, 490 if i % 2 else 460
        d.line([(512 + math.cos(a) * r0, 512 + math.sin(a) * r0), (512 + math.cos(a) * r1, 512 + math.sin(a) * r1)], fill=255, width=11)
    d.ellipse([130, 130, 894, 894], fill=255)
    d.ellipse([330, 90, 1000, 760], fill=0)
    d.ellipse([240, 500, 300, 560], fill=0) # An eye, shut.
    d.ellipse([238, 480, 302, 540], fill=255)
    d.arc([330, 640, 520, 800], 20, 120, fill=0, width=16)
    for x, y, r in ((640, 330, 78), (800, 520, 46), (520, 230, 34), (760, 250, 30), (640, 560, 28)):
        star(d, x, y, r)
    return im


def cat():
    im, d = cut()
    d.ellipse([300, 440, 760, 960], fill=255)
    d.ellipse([330, 200, 700, 520], fill=255)
    d.polygon([(345, 330), (350, 120), (480, 220)], fill=255)
    d.polygon([(560, 215), (685, 118), (690, 330)], fill=255)
    d.polygon([(378, 260), (383, 180), (440, 226)], fill=0)
    d.polygon([(600, 224), (655, 178), (660, 262)], fill=0)
    d.line([(640, 900), (820, 910), (900, 850), (925, 740), (880, 640), (890, 520)], fill=255, width=52, joint="curve")
    d.ellipse([864, 494, 916, 546], fill=255)
    for x in (430, 590):
        d.ellipse([x - 42, 322, x + 42, 392], fill=0)
        d.ellipse([x - 11, 326, x + 11, 388], fill=255)
    d.polygon([(492, 412), (528, 412), (510, 436)], fill=0)
    d.arc([462, 414, 510, 462], 10, 120, fill=0, width=8)
    d.arc([510, 414, 558, 462], 60, 170, fill=0, width=8)
    for y in (420, 444, 468):
        d.line([(270, y - 20 + (y - 444) * 0.8), (450, y)], fill=255, width=6)
        d.line([(570, y), (760, y - 20 + (y - 444) * 0.8)], fill=255, width=6)
        d.line([(362, y - 10), (450, y)], fill=0, width=6)
        d.line([(570, y), (668, y - 10)], fill=0, width=6)
    d.line([(510, 700), (510, 950)], fill=0, width=12)
    d.arc([330, 640, 520, 960], 300, 60, fill=0, width=10)
    d.polygon([(400, 520), (510, 570), (400, 620)], fill=0) # A bow tie.
    d.polygon([(620, 520), (510, 570), (620, 620)], fill=0)
    d.ellipse([484, 544, 536, 596], fill=255)
    return im


def hat():
    im, d = cut()
    d.ellipse([100, 570, 924, 790], fill=255)
    d.ellipse([120, 540, 904, 735], fill=0)
    d.ellipse([130, 560, 894, 740], fill=255)
    d.polygon([(274, 180), (750, 180), (716, 660), (308, 660)], fill=0)
    d.ellipse([308, 590, 716, 716], fill=0)
    d.polygon([(290, 180), (734, 180), (700, 640), (324, 640)], fill=255)
    d.ellipse([324, 580, 700, 700], fill=255)
    d.ellipse([290, 130, 734, 230], fill=255)
    d.ellipse([320, 146, 704, 214], fill=0)
    d.ellipse([334, 154, 690, 206], fill=255)
    d.polygon([(306, 480), (718, 480), (710, 506), (314, 506)], fill=0)
    for i in range(8):
        d.line([(390 + i * 11, 250), (398 + i * 9, 460)], fill=0, width=3 + (i % 3))
    d.line([(150, 880), (874, 880)], fill=255, width=12)
    star(d, 512, 880, 44)
    d.line([(760, 420), (930, 260)], fill=255, width=18)
    star(d, 940, 250, 60)
    return im


def trumpet():
    im, d = cut()
    d.line([(150, 420), (640, 420)], fill=255, width=34)
    d.polygon([(600, 403), (740, 380), (840, 300), (880, 200), (910, 200), (910, 640), (880, 640), (840, 540), (740, 460), (600, 437)], fill=255)
    d.ellipse([862, 196, 950, 644], fill=255)
    d.ellipse([884, 236, 930, 604], fill=0)
    d.rounded_rectangle([270, 420, 690, 620], 100, outline=255, width=32)
    d.polygon([(90, 372), (120, 372), (170, 404), (170, 436), (120, 468), (90, 468)], fill=255)
    for x in (390, 470, 550):
        d.rounded_rectangle([x - 30, 330, x + 30, 690], 14, fill=255)
        d.line([(x - 30, 400), (x + 30, 400)], fill=0, width=8)
        d.line([(x - 30, 620), (x + 30, 620)], fill=0, width=8)
        d.line([(x, 260), (x, 340)], fill=255, width=16)
        d.ellipse([x - 30, 236, x + 30, 268], fill=255)
    for i, (x, y) in enumerate(((180, 780), (360, 860), (560, 800), (760, 870))):
        d.ellipse([x - 40, y - 28, x + 40, y + 28], fill=255)
        d.line([(x + 36, y), (x + 36, y - 130)], fill=255, width=12)
        d.line([(x + 36, y - 130), (x + 84, y - 90)], fill=255, width=16)
    return im


def key():
    im, d = cut()
    d.line([(340, 512), (890, 512)], fill=255, width=60)
    for x, h in ((760, 170), (830, 120), (870, 190)):
        d.rectangle([x - 26, 512, x + 26, 512 + h], fill=255)
    for x, y in ((250, 400), (250, 624), (140, 512)):
        d.ellipse([x - 120, y - 120, x + 120, y + 120], fill=255)
    for x, y in ((250, 400), (250, 624), (140, 512)):
        d.ellipse([x - 62, y - 62, x + 62, y + 62], fill=0)
    d.ellipse([190, 452, 330, 572], fill=255)
    for x in (400, 450):
        d.rounded_rectangle([x - 16, 462, x + 16, 562], 10, fill=255)
    d.line([(480, 500), (720, 500)], fill=0, width=8)
    for x, y, r in ((520, 270, 60), (700, 200, 36), (600, 780, 50), (820, 330, 30), (440, 860, 30)):
        star(d, x, y, r, points=4, inner=0.25)
    return im


def sprig():
    im, d = cut()
    r = random.Random(4)
    stems = [((512, 980), (505, 560), (540, 90)), ((508, 700), (380, 560), (230, 330)), ((515, 610), (650, 480), (800, 300)), ((507, 820), (660, 740), (840, 640)), ((508, 860), (360, 800), (190, 700))]
    for a, b, c in stems:
        pts = [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in (i / 40 for i in range(41))]
        d.line(pts, fill=255, width=16, joint="curve")
        for i in range(3, 40, 2):
            x, y = pts[i]
            dx, dy = pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]
            way = math.atan2(dy, dx)
            for side in (-1, 1):
                a2, long = way + side * 0.85, r.uniform(62, 96)
                tip = (x + math.cos(a2) * long, y + math.sin(a2) * long)
                n = (math.cos(a2 + math.pi / 2) * 8, math.sin(a2 + math.pi / 2) * 8)
                d.polygon([(x + n[0], y + n[1]), tip, (x - n[0], y - n[1])], fill=255)
    for x, y, q in ((430, 470, 62), (600, 560, 66), (455, 690, 58), (690, 690, 50), (330, 620, 48), (570, 330, 46)):
        d.ellipse([x - q - 12, y - q - 12, x + q + 12, y + q + 12], fill=0)
        d.ellipse([x - q, y - q, x + q, y + q], fill=255)
        star(d, x + 8, y + 6, q * 0.36, fill=0, points=3, inner=0.3)
    return im


def telephone():
    im, d = cut()
    d.ellipse([330, 830, 694, 950], fill=255)
    d.rectangle([330, 800, 694, 890], fill=255)
    d.ellipse([330, 750, 694, 850], fill=255)
    d.arc([330, 750, 694, 850], 0, 180, fill=0, width=9)
    d.polygon([(468, 800), (486, 360), (538, 360), (556, 800)], fill=255)
    d.rounded_rectangle([440, 310, 584, 390], 30, fill=255)
    d.polygon([(480, 300), (420, 180), (604, 180), (544, 300)], fill=255)
    d.ellipse([400, 130, 624, 230], fill=255)
    d.ellipse([436, 150, 588, 210], fill=0)
    d.line([(540, 500), (690, 470)], fill=255, width=20)
    d.rounded_rectangle([680, 330, 760, 620], 30, fill=255)
    d.ellipse([650, 300, 790, 370], fill=255)
    d.polygon([(700, 600), (740, 600), (790, 700), (650, 700)], fill=255)
    pts = [(720, 700), (740, 780), (820, 800), (880, 720), (840, 640), (800, 720), (850, 860), (700, 900)]
    d.line(pts, fill=255, width=12, joint="curve")
    for i in range(3):
        d.arc([200 - i * 60, 60 - i * 30, 420, 300 + i * 30], 140, 220, fill=255, width=13)
    return im


def elevator():
    im, d = cut()
    d.rectangle([200, 110, 824, 940], fill=255)
    d.rectangle([232, 142, 792, 908], fill=0)
    d.pieslice([332, 170, 692, 530], 180, 360, fill=255)
    d.pieslice([372, 210, 652, 490], 180, 360, fill=0)
    for i in range(7):
        a = math.radians(180 + i * 30)
        d.line([(512 + math.cos(a) * 112, 350 + math.sin(a) * 112), (512 + math.cos(a) * 136, 350 + math.sin(a) * 136)], fill=255, width=12)
    d.line([(512, 350), (512 + math.cos(math.radians(318)) * 122, 350 + math.sin(math.radians(318)) * 122)], fill=255, width=14)
    d.ellipse([496, 334, 528, 366], fill=255)
    d.rectangle([300, 400, 724, 908], fill=255)
    d.rectangle([330, 430, 694, 908], fill=0)
    for side in (-1, 1):
        x = 512 + side * 98
        d.rectangle([x - 74, 446, x + 74, 908], fill=255)
        for i in range(5):
            y = 470 + i * 86
            d.polygon([(512 + side * 34, y), (512 + side * 158, y + 34), (512 + side * 34, y + 68)], fill=0)
    star(d, 260, 560, 22)
    star(d, 764, 560, 22)
    return im


def rough(im, seed):
    """The nicks and flecks of a cut that has printed a few thousand labels."""
    r = random.Random(seed)
    d = ImageDraw.Draw(im)
    for _ in range(150):
        x, y, q = r.uniform(0, S), r.uniform(0, S), r.uniform(1.5, 5)
        d.ellipse([x - q, y - q, x + q, y + q], fill=0)
    return im.filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 128 else 0).resize((256, 256), Image.LANCZOS)


def pictures():
    sheet = Image.new("L", (1024, 512), 0)
    for i, make in enumerate((moon, cat, hat, trumpet, key, sprig, telephone, elevator)):
        sheet.paste(rough(make(), i), ((i % 4) * 256, (i // 4) * 256))
    out = Image.new("RGBA", sheet.size, (255, 255, 255, 0))
    out.putalpha(sheet)
    out.save(OUT / "pictures.png", optimize=True)


def fit(d, text, font, size, room):
    while size > 6 and d.textlength(text, font=ImageFont.truetype(str(FONTS / f"{font}.ttf"), size)) > room:
        size -= 1
    return ImageFont.truetype(str(FONTS / f"{font}.ttf"), size)


def scene(d, style, x, y, ink, paper):
    """A small engraving, 300 wide and 170 high, with its middle at x, y."""
    line = lambda pts, w=3: d.line([(x + a, y + b) for a, b in pts], fill=ink, width=w, joint="curve")
    if style == "tower":
        for i, w in enumerate((70, 54, 38, 20)):
            d.rectangle([x - w, y + 75 - (i + 1) * 36, x + w, y + 75 - i * 36], outline=ink, width=3)
            for k in range(-w + 10, w - 6, 13):
                d.rectangle([x + k, y + 84 - (i + 1) * 36, x + k + 5, y + 70 - i * 36 - 4], fill=ink)
        line([(0, -69), (0, -92)])
        for k in range(-8, 9): # Vines in rows.
            line([(k * 17, 78), (k * 22, 92)], 2)
    elif style == "umbrella":
        d.pieslice([x - 95, y - 75, x + 95, y + 85], 180, 360, fill=ink)
        for k in range(-2, 3):
            d.pieslice([x + k * 38 - 19, y - 6, x + k * 38 + 19, y + 18], 180, 360, fill=paper)
        line([(0, -84), (0, 72), (12, 84), (24, 72)], 5)
        for k in range(11):
            a, b = -140 + k * 28, -60 + (k * 53) % 130
            if abs(a) > 100 or b > 20:
                line([(a, b), (a - 8, b + 20)], 2)
    elif style == "chateau":
        d.rectangle([x - 80, y, x + 80, y + 66], outline=ink, width=3)
        for side in (-1, 1):
            d.rectangle([x + side * 88 - 18, y - 26, x + side * 88 + 18, y + 66], outline=ink, width=3)
            d.polygon([(x + side * 88 - 24, y - 26), (x + side * 88, y - 74), (x + side * 88 + 24, y - 26)], fill=ink)
        d.polygon([(x - 80, y), (x - 60, y - 34), (x + 60, y - 34), (x + 80, y)], fill=ink)
        for k in range(-2, 3):
            if k: d.rectangle([x + k * 28 - 6, y + 16, x + k * 28 + 6, y + 34], fill=ink)
        d.rectangle([x - 9, y + 30, x + 9, y + 66], fill=ink)
        for k in range(12):
            line([(-140 + k * 25, 74 + (k % 3) * 4), (-120 + k * 25, 74 + (k % 3) * 4)], 2)
    elif style == "moon":
        d.ellipse([x - 44, y - 82, x + 44, y + 6], fill=ink)
        d.ellipse([x - 22, y - 90, x + 58, y - 10], fill=paper)
        for k in range(7):
            w = 130 - k * 12
            line([(-w, 24 + k * 9), (-w / 3, 20 + k * 9), (w / 4, 27 + k * 9), (w, 22 + k * 9)], 2)
        d.polygon([(x - 150, y + 20), (x - 100, y - 30), (x - 46, y + 20)], fill=ink)
        d.polygon([(x + 60, y + 20), (x + 112, y - 46), (x + 150, y + 20)], fill=ink)
    elif style == "lark":
        d.ellipse([x - 46, y - 30, x + 34, y + 24], fill=ink)
        d.ellipse([x + 14, y - 56, x + 56, y - 16], fill=ink)
        d.polygon([(x + 52, y - 42), (x + 80, y - 34), (x + 52, y - 28)], fill=ink)
        d.polygon([(x - 38, y - 4), (x - 112, y + 26), (x - 44, y + 18)], fill=ink)
        d.polygon([(x - 20, y - 18), (x - 66, y - 82), (x + 20, y - 24)], fill=ink)
        d.ellipse([x + 32, y - 46, x + 40, y - 38], fill=paper)
        line([(-6, 22), (-12, 52)]); line([(8, 22), (10, 52)])
        line([(-110, 54), (-40, 48), (60, 56), (120, 44)], 5)
        for k in range(5):
            d.ellipse([x + 62 + k * 15, y - 72 - (k % 2) * 12, x + 70 + k * 15, y - 64 - (k % 2) * 12], fill=ink)
    elif style == "clock":
        d.ellipse([x - 78, y - 82, x + 78, y + 74], outline=ink, width=6)
        d.ellipse([x - 66, y - 70, x + 66, y + 62], outline=ink, width=2)
        for k in range(12):
            a = math.radians(k * 30)
            line([(math.sin(a) * 52, -4 - math.cos(a) * 52), (math.sin(a) * 63, -4 - math.cos(a) * 63)], 5)
        for turn, long, w in ((53.5, 32, 8), (282, 50, 5)): # 1:47
            a = math.radians(turn)
            line([(0, -4), (math.sin(a) * long, -4 - math.cos(a) * long)], w)
        for side in (-1, 1):
            star(d, x + side * 112, y - 4, 15, fill=ink)
    elif style == "fan":
        for k in range(13):
            a = math.radians(-160 + k * 11.7)
            b = math.radians(-160 + (k + 0.62) * 11.7)
            d.polygon([(x + math.cos(a) * 34, y + 64 + math.sin(a) * 34), (x + math.cos(a) * 140, y + 64 + math.sin(a) * 140), (x + math.cos(b) * 140, y + 64 + math.sin(b) * 140), (x + math.cos(b) * 34, y + 64 + math.sin(b) * 34)], fill=ink)
        d.ellipse([x - 9, y + 55, x + 9, y + 73], fill=ink)
    else:
        d.polygon([(x - 26, y - 56), (x + 26, y - 56), (x + 40, y + 20), (x + 66, y + 46), (x - 66, y + 46), (x - 40, y + 20)], fill=ink)
        d.ellipse([x - 26, y - 78, x + 26, y - 34], fill=ink)
        d.ellipse([x - 12, y + 40, x + 12, y + 66], fill=ink)
        for side in (-1, 1):
            for k in range(3):
                d.arc([x + side * 60 - 40 - k * 14, y - 40 - k * 14, x + side * 60 + 40 + k * 14, y + 40 + k * 14], -40 if side > 0 else 140, 40 if side > 0 else 220, fill=ink, width=4)


def wine_labels():
    wines = json.loads((ROOT / "data/jazz_club/cellar.json").read_text())["wines"]
    w, h = 384, 480
    sheet = Image.new("RGB", (w * 4, h * 2))
    for i, wine in enumerate(wines):
        r = random.Random(i)
        im = Image.new("RGB", (w, h), wine["paper"])
        d = ImageDraw.Draw(im)
        ink = wine["ink"]
        d.rectangle([16, 16, w - 16, h - 16], outline=ink, width=4)
        d.rectangle([24, 24, w - 24, h - 24], outline=ink, width=1)
        scene(d, wine["style"], w // 2, 140, ink, wine["paper"])
        words = wine["name"].split(" ")
        lines = [wine["name"]] if len(wine["name"]) < 11 else [" ".join(words[:-1]), words[-1]] if len(words[-1]) > 5 or len(words) < 3 else [" ".join(words[:2]), " ".join(words[2:])]
        y = 262 if len(lines) > 1 else 284
        for text in lines:
            font = fit(d, text, "masthead" if i % 2 else "serif_bold", 50, w - 76)
            d.text((w / 2, y), text, font=font, fill=ink, anchor="mm")
            y += 48
        d.line([(80, y - 14), (w - 80, y - 14)], fill=ink, width=2)
        d.text((w / 2, y + 26), wine["year"], font=fit(d, wine["year"], "deco", 62, 220), fill=ink, anchor="mm")
        d.text((w / 2, h - 50), wine["place"].upper(), font=fit(d, wine["place"].upper(), "serif", 19, w - 78), fill=ink, anchor="mm")
        stain = Image.new("L", (w, h), 0) # Damp, and years.
        s = ImageDraw.Draw(stain)
        for _ in range(9):
            x, y2, q = r.uniform(0, w), r.choice([r.uniform(0, 90), r.uniform(h - 120, h), r.uniform(0, h)]), r.uniform(20, 90)
            s.ellipse([x - q, y2 - q, x + q, y2 + q], fill=r.randint(24, 74))
        stain = stain.filter(ImageFilter.GaussianBlur(16))
        im = Image.composite(Image.new("RGB", (w, h), "#6b5530"), im, stain)
        sheet.paste(im, ((i % 4) * w, (i // 4) * h))
    sheet.save(OUT / "wine_labels.webp", quality=88)


OUT.mkdir(parents=True, exist_ok=True)
pictures()
wine_labels()
