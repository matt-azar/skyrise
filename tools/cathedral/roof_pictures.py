#!/usr/bin/env python3
"""Paints the church's banners in the attic and the masons' drawings in the lodge.

  python3 tools/cathedral/roof_pictures.py     Writes art/pictures/cathedral_roof/banners.jpg and drawings.jpg

The emblems on the banners are the designs from roof_reliefs.py, in gold thread. All of it is our own.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from roof_reliefs import DESIGNS

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_roof"
WIDE, HIGH = 448, 896
font = lambda name, size: ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
dice = np.random.default_rng(3)
# The cloth's color, the emblem and the words, three across
BANNERS = [((236, 228, 206), "lamb", "ALLELUIA"), ((132, 24, 34), "keys", "SAINT PETER"), ((38, 62, 128), "lily", "AVE MARIA"),
    ((156, 28, 30), "dove", "COME HOLY GHOST"), ((78, 42, 98), "cross", "HOLY CROSS"), ((238, 231, 212), "chirho", "EMMANUEL")]


def damask():
    """A woven pattern of crossed ogees with a small flower in each, from 0 to 1."""
    y, x = np.mgrid[0:HIGH, 0:WIDE].astype(float)
    a, b = x / 74.67 * math.pi, y / 112 * math.pi
    net = np.abs(np.sin(a / 2 + 0.55 * np.sin(b)) * np.sin(a / 2 - 0.55 * np.sin(b)))
    cell = np.cos(a) * np.cos(b)
    flower = np.cos(a) * np.cos(b) + 0.28 * np.cos(3 * a) * np.cos(3 * b)
    return np.clip((0.07 - net) * 26, 0, 1) * 0.9 + np.clip((np.abs(flower) - 0.72) * 9, 0, 1) * (np.abs(cell) > 0.35)


def gold(height):
    """Gold thread laid over a relief: lit from the upper left, with the stitches showing."""
    gy, gx = np.gradient(height * 17)
    n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    light = np.clip(n @ np.array([-0.5, -0.55, 0.67]), 0, 1)
    y, x = np.mgrid[0:height.shape[0], 0:height.shape[1]]
    stitch = 0.93 + 0.07 * np.sin((x + y) * 1.9)
    return np.clip((np.array([84, 52, 14]) + np.array([170, 142, 78]) * light[..., None] ** 1.3) * stitch[..., None], 0, 255)


def banner(color, design, words):
    pattern = damask()[..., None]
    cloth = np.array(color, float) * (1 + (0.10 if sum(color) < 500 else -0.09) * pattern + 0.025 * dice.normal(size=(HIGH, WIDE, 1)))
    image = Image.fromarray(np.clip(cloth, 0, 255).astype("uint8"))
    pen = ImageDraw.Draw(image)
    thread = (196, 152, 70)
    for inset, wide in ((20, 7), (34, 2)):
        pen.rectangle((inset, inset, WIDE - inset - 1, HIGH - inset - 64), outline=thread, width=wide)
    side = 372
    small = np.clip(DESIGNS[design][0]() * 1.6, 0, 1)
    small[[0, -1]] = small[:, [0, -1]] = 0
    if design == "lamb": # The ground is for stone
        small[105:] = 0
    height = np.asarray(Image.fromarray((small * 255).astype("uint8")).resize((side, side), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.4)), float) / 255
    mask = Image.fromarray((np.clip((height - 0.1) * 9, 0, 1) * 255).astype("uint8"))
    at = ((WIDE - side) // 2, 175)
    image.paste(Image.new("RGB", (side, side), tuple(int(c * 0.45) for c in color)), (at[0] + 4, at[1] + 5), mask.filter(ImageFilter.GaussianBlur(3)).point(lambda v: v // 2))
    image.paste(Image.fromarray(gold(height).astype("uint8")), at, mask)
    lines = words.split(" ") if len(words) > 12 else [words]
    for i, line in enumerate(["COME", "HOLY GHOST"] if len(lines) > 2 else lines):
        size = 54
        while pen.textlength(line, font("garamond", size)) > WIDE - 104:
            size -= 2
        pen.text((WIDE / 2, 632 + 62 * i if len(lines) > 2 else 660), line, thread if sum(color) < 500 else (146, 102, 34), font("garamond", size), "mm")
    for x in range(0, WIDE, 7): # The fringe
        shade = 0.72 + 0.28 * math.sin(x * 1.7) ** 2
        pen.line((x + 3, HIGH - 58, x + 3 + dice.integers(-2, 3), HIGH), tuple(int(c * shade) for c in thread), 5)
    pen.rectangle((0, HIGH - 66, WIDE, HIGH - 54), fill=tuple(int(c * 0.86) for c in thread))
    return image


def paper():
    y, x = np.mgrid[0:HIGH * 2, 0:640 * 2]
    edge = np.minimum(np.minimum(x, 1279 - x), np.minimum(y, HIGH * 2 - 1 - y)) / 200
    tone = np.array([226, 213, 182]) * (1 - 0.13 * np.exp(-edge * 2.2))[..., None] + dice.normal(size=(HIGH * 2, 1280, 1)) * 2.5
    return Image.fromarray(np.clip(tone, 0, 255).astype("uint8"))


INK, RED = (52, 40, 32), (142, 44, 36)


class Sheet:
    """A drawing in ink on cream paper, twice as large as it is kept."""
    def __init__(self, title, note):
        self.image = paper()
        self.pen = ImageDraw.Draw(self.image)
        self.pen.rectangle((44, 44, 1235, HIGH * 2 - 45), outline=INK, width=4)
        self.pen.rectangle((56, 56, 1223, HIGH * 2 - 57), outline=INK, width=2)
        self.pen.text((640, 1610), title, INK, font("garamond", 66), "mm")
        self.pen.text((640, 1682), note, INK, font("garamond_italic", 40), "mm")

    def line(self, *points, width=4, color=INK):
        self.pen.line([tuple(p) for p in points], color, width, "curve")

    def round(self, x, y, r, width=4, color=INK, start=0, end=360):
        self.pen.arc((x - r, y - r, x + r, y + r), start, end, color, width)

    def says(self, x, y, words, size=34, color=INK):
        self.pen.text((x, y), words, color, font("garamond_italic", size), "mm")

    def done(self):
        return self.image.resize((640, HIGH), Image.LANCZOS)


def rose():
    s = Sheet("THE ROSE WINDOW", "Setting out, one quarter inch to the foot. 1926")
    x, y, r = 640, 800, 500
    for k, w in ((1.0, 7), (0.965, 3), (0.9, 5)):
        s.round(x, y, r * k, w)
    for i in range(12):
        a = math.tau * i / 12
        c, d = math.cos(a), math.sin(a)
        s.line((x, y), (x + r * c, y + r * d), width=1, color=RED)
        for off in (-0.03, 0.03):
            s.line((x + r * (0.25 * c - off * d), y + r * (0.25 * d + off * c)), (x + r * (0.6 * c - off * d), y + r * (0.6 * d + off * c)), width=3)
        m = a + math.tau / 24
        px, py = x + r * 0.735 * math.cos(m), y + r * 0.735 * math.sin(m)
        s.round(px, py, r * 0.152, 5)
        for k in range(4): # A foil in each
            q = m + math.tau * (k + 0.5) / 4
            s.round(px + r * 0.062 * math.cos(q), py + r * 0.062 * math.sin(q), r * 0.066, 3, INK, math.degrees(q) - 128, math.degrees(q) + 128)
        ax, ay = x + r * 0.55 * math.cos(m), y + r * 0.55 * math.sin(m)
        s.round(x + r * 0.5 * math.cos(m), y + r * 0.5 * math.sin(m), r * 0.105, 3, INK, math.degrees(m) - 95, math.degrees(m) + 95)
    s.round(x, y, r * 0.25, 5)
    s.round(x, y, r * 0.215, 3)
    for k in range(6):
        q = math.tau * k / 6
        s.round(x + r * 0.1 * math.cos(q), y + r * 0.1 * math.sin(q), r * 0.085, 3, INK, math.degrees(q) - 125, math.degrees(q) + 125)
    s.round(x, y, r * 0.735, 1, RED)
    s.line((x - r, 1370), (x + r, 1370), width=2)
    for side in (-1, 1):
        s.line((x + side * r, 1345), (x + side * r, 1395), width=2)
    s.says(x, 1410, "14 feet 9 inches")
    s.says(x, 1490, "Divide the circle in twelve. Every center lies on the red circle.", 38)
    return s.done()


def arches():
    s = Sheet("ARCHES", "How each is set out with a pin and a cord")
    def pointed(cx, base, half, out, name, how):
        r = half + out
        top = math.degrees(math.acos(out / r))
        for k, w in ((0, 6), (26, 3), (50, 5)):
            t = math.degrees(math.acos(min(1, out / (r + k))))
            s.round(cx - out, base, r + k, w, INK, -t, 0)
            s.round(cx + out, base, r + k, w, INK, 180, 180 + t)
        for e in (-1, 1):
            for k, w in ((0, 6), (26, 3), (50, 5)):
                s.line((cx + e * (half + k), base), (cx + e * (half + k), base + 120), width=w)
            s.round(cx + e * out, base, 9, 4, RED)
            a = math.radians(-top * 0.62)
            s.line((cx - out, base), (cx - out + r * math.cos(a), base + r * math.sin(a)), width=2, color=RED)
        s.line((cx - max(out, half) - 40, base), (cx + max(out, half) + 40, base), width=2, color=RED)
        s.says(cx, base + 158, name, 42)
        s.says(cx, base + 206, how, 32)
    pointed(350, 480, 190, 1, "Round", "One pin, in the middle")
    pointed(910, 480, 180, 180, "Pointed", "A pin on each foot")
    pointed(350, 1200, 130, 250, "Lancet", "The pins stand outside")
    cx, base = 910, 1200 # Three foils
    for i in range(3):
        a = math.radians(-90 + 120 * i)
        px, py = cx + 92 * math.cos(a), base - 150 + 92 * math.sin(a)
        for k, w in ((0, 6), (26, 3), (46, 5)):
            s.round(px, py, 104 + k, w, INK, math.degrees(a) - 118 + k * 0.35, math.degrees(a) + 118 - k * 0.35)
        s.round(px, py, 9, 4, RED)
        s.line((cx, base - 150), (px, py), width=2, color=RED)
    s.says(cx, base + 158, "Trefoil", 42)
    s.says(cx, base + 206, "Three pins, a third of a turn apart", 32)
    return s.done()


def pier():
    s = Sheet("PIER OF THE NAVE", "Plan and moldings of the base. 1911")
    x, y, r = 640, 480, 230
    turned = lambda a, d: (x + d * math.cos(a), y + d * math.sin(a))
    for k, w in ((1.42, 5), (1.3, 2)):
        s.line(*[turned(math.tau * (i + 0.5) / 8, r * k * 1.05) for i in range(9)], width=w)
    s.round(x, y, r * 0.78, 5)
    for i in range(8):
        a = math.tau * i / 8
        px, py = turned(a, r * 0.86)
        big = r * (0.27 if i % 2 == 0 else 0.17)
        s.pen.ellipse((px - big, py - big, px + big, py + big), fill=(214, 198, 164), outline=INK, width=5)
        for h in range(-5, 6):
            t = h / 6 * big
            q = math.sqrt(big * big - t * t) * 0.92
            s.line((px + (t - q) * 0.7071, py + (t + q) * 0.7071), (px + (t + q) * 0.7071, py + (t - q) * 0.7071), width=1)
    s.line((x - 400, y), (x + 400, y), width=1, color=RED)
    s.line((x, y - 340), (x, y + 340), width=1, color=RED)
    # The base from the side
    base = 1420
    half = [(400, 0), (400, 70), (372, 92), (372, 190), (352, 204), (358, 226), (340, 250), (306, 262), (300, 288), (316, 306), (306, 332), (270, 344), (250, 360), (250, 460)]
    for e in (-1, 1):
        s.line(*[(x + e * a, base - b) for a, b in half], width=6)
    for a, b in half[1:-1]:
        s.line((x - a, base - b), (x + a, base - b), width=2)
    for k in (-0.62, -0.38, 0.38, 0.62):
        s.line((x + 250 * k, base - 360), (x + 250 * k, base - 460), width=3)
    s.line((x - 470, base), (x + 470, base), width=6)
    s.line((x + 450, base), (x + 450, base - 360), width=2)
    s.says(x + 510, base - 180, "2 ft 1", 34)
    s.says(x, base + 60, "Every bed is laid level and checked with a cord.", 38)
    return s.done()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (WIDE * 3, HIGH * 2))
    for i, one in enumerate(BANNERS):
        sheet.paste(banner(*one), (i % 3 * WIDE, i // 3 * HIGH))
    sheet.save(OUT / "banners.jpg", quality=86, optimize=True)
    drawings = [rose(), arches(), pier()]
    sheet = Image.new("RGB", (1920, HIGH))
    for i, one in enumerate(drawings):
        sheet.paste(one, (640 * i, 0))
    sheet.save(OUT / "drawings.jpg", quality=86, optimize=True)
    for file in OUT.glob("*.jpg"):
        print(file.name, file.stat().st_size // 1024, "KB")
