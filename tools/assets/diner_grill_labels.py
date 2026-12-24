#!/usr/bin/env python3
"""Draws the eight labels on the tins of the Comet Diner's kitchen, on one sheet.
Four across, two rows of 46% of the height each, and bare steel along the bottom.
See game/props/diner/grill_tins.gd."""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, S = 512, 236, 2 # One label, and how much larger it is drawn
CREAM, RED, TEAL, NIGHT, GOLD = "#f3e8cc", "#b9251f", "#2f8f88", "#1b2a4a", "#e2ab35"


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * S)


def words(d, x, y, text, name, size, fill, wide=None):
    while wide and d.textlength(text, font(name, size)) > wide * S:
        size -= 1
    d.text((x * S, y * S), text, font=font(name, size), fill=fill, anchor="mm")


def dot(d, x, y, r, fill, outline=None): d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=fill, outline=outline, width=2 * S)


def star(d, x, y, r, fill, points=5, inner=.42, turn=-90):
    d.polygon([((x + math.cos(math.radians(turn + 180 * i / points)) * r * (inner if i % 2 else 1)) * S, (y + math.sin(math.radians(turn + 180 * i / points)) * r * (inner if i % 2 else 1)) * S) for i in range(points * 2)], fill=fill)


def poly(d, pts, fill): d.polygon([(x * S, y * S) for x, y in pts], fill=fill)


def base(paper, band):
    im = Image.new("RGB", (W * S, H * S), paper)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W * S, 16 * S], fill=band); d.rectangle([0, (H - 16) * S, W * S, H * S], fill=band)
    d.rectangle([0, 20 * S, W * S, 23 * S], fill=band); d.rectangle([0, (H - 23) * S, W * S, (H - 20) * S], fill=band)
    # The back of the label is in both ends of the picture
    for k in range(7):
        w = (90, 74, 84, 60, 88, 70, 50)[k]
        for x in (8, W - 100): d.rectangle([x * S, (60 + k * 17) * S, (x + w) * S, (63 + k * 17) * S], fill=band)
    return im, d


def peach():
    im, d = base("#f7dfa4", "#d8742a")
    for x, y in ((226, 150), (288, 152), (257, 128)):
        dot(d, x, y, 36, "#ef9a3c"); dot(d, x - 7, y - 8, 22, "#f7b456"); dot(d, x + 2, y + 3, 11, "#a9432a")
    d.ellipse([150 * S, 52 * S, 364 * S, 196 * S], outline="#d8742a", width=3 * S)
    words(d, 256, 58, "ORBIT", "bold", 46, RED); words(d, 256, 200, "CLING PEACHES", "sign", 22, NIGHT)
    return im


def beans():
    im, d = base("#7f2a20", GOLD)
    d.rounded_rectangle([138 * S, 38 * S, 374 * S, 198 * S], 26 * S, fill=CREAM, outline=GOLD, width=4 * S)
    words(d, 256, 72, "Mother Tarrant's", "script", 42, RED, 215); words(d, 256, 122, "BEANS", "bold", 54, NIGHT); words(d, 256, 165, "SLOW BAKED WITH MOLASSES", "sign", 15, "#7f2a20")
    for i in range(9): d.ellipse([(158 + i * 22) * S, 176 * S, (174 + i * 22) * S, 187 * S], fill="#a75a2c")
    return im


def tomatoes():
    im, d = base(NIGHT, RED)
    for x, y, r in ((214, 150, 30), (262, 158, 34), (308, 148, 28)):
        dot(d, x, y, r, "#cf2f22"); dot(d, x - r * .3, y - r * .3, r * .3, "#ec6a50"); star(d, x, y - r * .75, r * .5, "#4d8a35", 6, .35)
    pts = [(172, 52), (206, 44), (234, 58), (262, 70), (270, 98), (322, 94), (332, 62)]
    d.line([(x * S, y * S) for x, y in pts] + [(262 * S, 70 * S)], fill="#8fb0e0", width=2 * S)
    for x, y in pts: star(d, x, y, 9, CREAM, 4, .3)
    words(d, 256, 30 + 4, "BIG DIPPER", "bold", 30, GOLD); words(d, 256, 200, "TOMATOES", "sign", 24, CREAM)
    return im


def pineapple():
    im, d = base("#2f8f88", GOLD)
    dot(d, 256, 122, 70, "#f6e3a0"); dot(d, 235, 108, 6, NIGHT); dot(d, 277, 108, 6, NIGHT)
    d.arc([222 * S, 100 * S, 290 * S, 158 * S], 20, 160, fill=NIGHT, width=5 * S)
    for x, y, r in ((212, 140, 9), (300, 144, 11), (252, 74, 8), (296, 86, 6)): dot(d, x, y, r, "#e6cc7e")
    for x in (160, 352):
        dot(d, x, 160, 24, "#f2c23c"); dot(d, x, 160, 9, "#2f8f88")
    words(d, 256, 44, "Lucky Moon", "script", 44, CREAM); words(d, 256, 201, "SLICED PINEAPPLE", "sign", 20, CREAM)
    return im


def corn():
    im, d = base(CREAM, "#2f5d92")
    poly(d, [(248, 150), (268, 156), (262, 118), (278, 84), (300, 78), (322, 86), (290, 92), (282, 108), (300, 128), (296, 150), (268, 152)], "#2f5d92") # A heron
    poly(d, [(296, 130), (332, 146), (294, 150)], "#2f5d92"); d.line([(262 * S, 150 * S), (262 * S, 196 * S)], fill=NIGHT, width=3 * S); d.line([(276 * S, 150 * S), (278 * S, 196 * S)], fill=NIGHT, width=3 * S)
    for k in range(5):
        for j in range(9): dot(d, 180 + k * 8, 104 + j * 9, 5, "#edc23b" if (k + j) % 2 else "#f4d566")
    poly(d, [(172, 190), (164, 130), (180, 160), (196, 196)], "#5a8a3a"); poly(d, [(224, 190), (230, 126), (214, 160), (196, 196)], "#5a8a3a")
    words(d, 256, 52, "BLUE HERON", "bold", 40, "#2f5d92"); words(d, 338, 176, "CORN", "sign", 30, RED)
    return im


def cherries():
    im, d = base(TEAL, RED)
    for i, y in enumerate((70, 84, 98)): d.line([(120 * S, y * S), ((230 - i * 14) * S, y * S)], fill=CREAM, width=4 * S)
    star(d, 262, 84, 34, CREAM, 8, .38)
    for x, y in ((232, 154), (286, 160)):
        d.line([(x * S, (y - 20) * S), (262 * S, 96 * S)], fill="#5a3a22", width=4 * S); dot(d, x, y, 25, RED); dot(d, x - 8, y - 8, 6, "#f0a090")
    words(d, 256, 44, "Comet", "script", 52, CREAM); words(d, 256, 202, "CHERRIES", "sign", 23, CREAM)
    return im


def shortening():
    im, d = base("#f0f0e6", "#2b4f9a")
    dot(d, 256, 118, 78, "#2b4f9a"); dot(d, 256, 118, 70, "#f0f0e6"); dot(d, 256, 118, 64, RED)
    words(d, 256, 96, "OLD", "bold", 34, CREAM); words(d, 256, 132, "RELIABLE", "bold", 30, CREAM, 118); words(d, 256, 206, "PURE SHORTENING", "sign", 18, "#2b4f9a")
    return im


def coffee():
    im, d = base("#231a18", "#c9792c")
    dot(d, 256, 122, 66, "#c9792c")
    d.ellipse([212 * S, 78 * S, 300 * S, 184 * S], fill="#5a3a26")
    poly(d, [(214, 100), (218, 66), (240, 86)], "#5a3a26"); poly(d, [(298, 100), (294, 66), (272, 86)], "#5a3a26")
    for x in (236, 276): dot(d, x, 108, 18, "#f1e2b8"); dot(d, x, 108, 9, "#231a18"); dot(d, x + 3, 105, 3, "#ffffff")
    poly(d, [(250, 118), (262, 118), (256, 132)], GOLD)
    for k in range(3):
        for j in range(4 - k): d.arc([(228 + j * 14 + k * 7) * S, (140 + k * 10) * S, (242 + j * 14 + k * 7) * S, (154 + k * 10) * S], 0, 180, fill="#a9764a", width=2 * S)
    words(d, 256, 42, "NIGHT OWL", "bold", 40, CREAM); words(d, 256, 203, "COFFEE, REGULAR GRIND", "sign", 17, CREAM)
    return im


sheet = Image.new("RGB", (4 * W, 512), "#b4babd")
for i, make in enumerate((peach, beans, tomatoes, pineapple, corn, cherries, shortening, coffee)):
    sheet.paste(make().resize((W, H), Image.LANCZOS), (i % 4 * W, i // 4 * H - i // 4 * 0))
sheet = sheet.filter(ImageFilter.GaussianBlur(.4))
folder = ROOT / "art/textures/diner"
folder.mkdir(parents=True, exist_ok=True)
sheet.save(folder / "grill_labels.png")
