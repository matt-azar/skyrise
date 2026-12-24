#!/usr/bin/env python3
"""Draws the pictures for the hold and forecastle of the Pequod. Needs Pillow and numpy.

  tools/assets/moby_hold.py

art/textures/moby_hold/
  lid.png     the carving on Queequeg's coffin: a chart of stars, swells and islands, our own
              design. It copies no tattoo and no Polynesian pattern. White is cut deep.
  chests.jpg  the painted lids of the crew's sea chests, 8 across and 4 down
data/moby_dick/
  hold_patterns.json   the pictures to prick on a whale's tooth, as lines around and along it
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_hold"
FONTS = ROOT / "art/fonts"


def lid():
    """Night above, sea below, and one canoe between them that is also a whale's eye."""
    k, w, h = 2, 2048, 640
    im = Image.new("L", (w * k, h * k), 0)
    d = ImageDraw.Draw(im)
    dice = random.Random(41)

    def line(points, width, tone=255):
        d.line([(x * k, y * k) for x, y in points], fill=tone, width=round(width * k), joint="curve")

    def ring(x, y, r, width, a=0, b=360, tone=255):
        d.arc([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], a, b, fill=tone, width=round(width * k))

    def dot(x, y, r, tone=255):
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=tone)

    def star(x, y, r, points=8, turn=0.0):
        for i in range(points):
            a = turn + math.tau * i / points
            long = r if i % 2 == 0 else r * 0.55
            d.polygon([((x + math.cos(a + s) * q) * k, (y + math.sin(a + s) * q) * k) for s, q in ((-0.22, r * 0.2), (0, long), (0.22, r * 0.2))], fill=255)
        dot(x, y, r * 0.12, 0)

    # The head end: the eye that widens like circles on the water.
    ex, ey = 330, 320
    for i, r in enumerate((34, 58, 88, 124, 166, 214, 268)):
        ring(ex, ey, r, 7 - i * 0.6)
        if i in (2, 4):
            n = 24 + i * 6
            for j in range(n):
                a = math.tau * j / n
                dot(ex + math.cos(a) * (r + 17), ey + math.sin(a) * (r + 17), 4.2 if j % 3 else 7)
        if i == 5:
            for j in range(36):
                a = math.tau * j / 36
                line([(ex + math.cos(a) * (r + 8), ey + math.sin(a) * (r + 8)), (ex + math.cos(a + 0.05) * (r + 44), ey + math.sin(a + 0.05) * (r + 44))], 3.4)
    star(ex, ey, 30, 16)
    # The horizon runs the length of the lid. It bends for the eye.
    def horizon(x): return 330 + 26 * math.sin((x - 600) / 1450 * math.pi * 1.6)
    line([(x, horizon(x)) for x in range(612, 2020, 6)], 7)
    # Swells below: three trains of them, crossing.
    for j in range(1, 9):
        pts = []
        for x in range(620 + j * 10, 2020, 5):
            y = horizon(x) + 14 + j * 29 + 9 * math.sin(x / (34 + j * 5) + j * 1.7)
            pts.append((x, y))
        cut = []
        for x, y in pts:
            if y < 628 and dice.random() > 0.006:
                cut.append((x, y))
            else:
                if len(cut) > 3:
                    line(cut, 5.2 - j * 0.35)
                cut = []
        if len(cut) > 3:
            line(cut, 5.2 - j * 0.35)
    # Islands are stars that lie down: a rayed dome with its light in the water.
    for x, r in ((860, 44), (1290, 30), (1790, 52)):
        y = horizon(x)
        ring(x, y, r, 6, 180, 360)
        ring(x, y, r * 0.6, 4, 180, 360)
        for j in range(9):
            a = math.pi + math.pi * (j + 0.5) / 9
            line([(x + math.cos(a) * (r + 8), y + math.sin(a) * (r + 8)), (x + math.cos(a) * (r + 26), y + math.sin(a) * (r + 26))], 3.6)
        for j in range(3):
            line([(x - r * (0.8 - j * 0.2), y + 16 + j * 12), (x + r * (0.8 - j * 0.2), y + 16 + j * 12)], 3)
    # The heavens. A whale of stars, and a small boat of stars after it.
    whale = [(1090, 120), (1160, 78), (1260, 62), (1370, 76), (1460, 112), (1530, 128), (1588, 96), (1640, 60), (1600, 120), (1650, 168), (1560, 148), (1470, 158), (1360, 178), (1240, 184), (1140, 168)]
    line(whale + whale[:1], 2.6)
    for i, (x, y) in enumerate(whale):
        star(x, y, 16 if i % 3 == 0 else 11, 8, i * 0.3)
    star(1168, 128, 9, 8)
    boat = [(770, 170), (812, 192), (880, 196), (940, 172)]
    line(boat, 2.6)
    line([(940, 172), (1080, 126)], 1.6)
    for x, y in boat:
        star(x, y, 9)
    for _ in range(170):
        x, y = dice.uniform(640, 2020), dice.uniform(18, 300)
        if all(math.hypot(x - p, y - q) > 26 for p, q in whale + boat):
            dot(x, y, dice.choice((1.8, 2.2, 3.2)))
    # Moons, from new to full and back, along the upper edge.
    for i in range(13):
        x, y, r = 1720 + (i % 7) * 44, 36 + (i // 7) * 44, 14
        ring(x, y, r, 3)
        for s in range(int(28 * (1 - abs(i - 6) / 6))):
            line([(x - r + s, y - math.sqrt(max(r * r - (s - r) ** 2, 0))), (x - r + s, y + math.sqrt(max(r * r - (s - r) ** 2, 0)))], 1.2)
    # The canoe at the foot, with its road back to the eye.
    x, y = 1940, 470
    d.chord([(x - 58) * k, (y - 44) * k, (x + 58) * k, (y + 26) * k], 0, 180, fill=255)
    d.chord([(x - 44) * k, (y - 40) * k, (x + 44) * k, (y + 10) * k], 0, 180, fill=0)
    for i in range(46):
        t = i / 45
        dot(1880 - t * 1240, 500 + 78 * math.sin(t * math.pi) - 60 * t, 3.4)
    # A border like the lashing of a boat: slanted cuts.
    for i in range(0, w, 22):
        for y0 in (4, h - 16):
            line([(i, y0), (i + 11, y0 + 12)], 4)
    im = im.resize((w, h), Image.LANCZOS)
    # A knife is not a pen: let the depth wander.
    dice2 = np.random.default_rng(3)
    wander = Image.fromarray((dice2.uniform(150, 255, (h // 16, w // 16))).astype("uint8")).resize((w, h), Image.BICUBIC)
    cut = np.asarray(im, float) * np.asarray(wander, float) / 255
    Image.fromarray(cut.astype("uint8")).filter(ImageFilter.GaussianBlur(0.8)).save(OUT / "lid.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    lid()
