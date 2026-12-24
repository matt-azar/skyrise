#!/usr/bin/env python3
"""Draws the pictures for the hold and forecastle of the Pequod. Needs Pillow and numpy.

  tools/assets/moby_hold.py

art/textures/moby_hold/
  lid.png     the carving on Queequeg's coffin: a chart of stars, swells and islands, our own
              design. It copies no tattoo and no Polynesian pattern. White is cut deep.
  brands.png  marks for the heads of casks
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


def font(name, size): return ImageFont.truetype(str(FONTS / f"{name}.ttf"), size)


def brands():
    """Marks burned into the heads of the casks, white on clear, 3 across and 2 down."""
    s, k = 256, 2
    im = Image.new("L", (s * 3 * k, s * 2 * k), 0)
    d = ImageDraw.Draw(im)
    for i, (top, big, low) in enumerate((("PEQUOD", "SPERM", "NANTUCKET"), ("SWEET", "WATER", "PEQUOD"), ("PRIME", "BEEF", "3 YEARS OLD"),
                                         ("SHIP", "BREAD", "KEEP DRY"), ("PEQUOD", "WHALE", "OIL"), ("SHOOKS", "STAVES", "PEQUOD"))):
        x, y = (i % 3 + 0.5) * s * k, (i // 3 + 0.5) * s * k
        for text, at, size in ((top, -62, 34), (big, 0, 62), (low, 62, 26)):
            f = font("serif_bold", size * k)
            while d.textlength(text, font=f) > 214 * k:
                size -= 2
                f = font("serif_bold", size * k)
            d.text((x, y + at * k), text, font=f, fill=255, anchor="mm")
        d.arc([x - 122 * k, y - 122 * k, x + 122 * k, y + 122 * k], 0, 360, fill=255, width=5 * k)
        d.line([x - 60 * k, y - 38 * k, x + 60 * k, y - 38 * k], fill=255, width=3 * k)
        d.line([x - 60 * k, y + 38 * k, x + 60 * k, y + 38 * k], fill=255, width=3 * k)
    dice = np.random.default_rng(5)
    worn = Image.fromarray(dice.uniform(0, 255, (96, 144)).astype("uint8")).resize(im.size, Image.BICUBIC)
    a = np.where(np.asarray(worn) > 62, np.asarray(im), 0).astype("uint8")
    alpha = Image.fromarray(a).filter(ImageFilter.GaussianBlur(k * 0.7)).resize((s * 3, s * 2), Image.LANCZOS)
    out = Image.new("RGBA", alpha.size, "white")
    out.putalpha(alpha)
    out.save(OUT / "brands.png", optimize=True)


def motif(d, kind, x, y, r, c, bg):
    """A small painted device, about 2r across."""
    def p(points, close=True, w=5): d.line([(x + a * r, y - b * r) for a, b in points] + ([(x + points[0][0] * r, y - points[0][1] * r)] if close else []), fill=c, width=w, joint="curve")
    def poly(points, fill=c): d.polygon([(x + a * r, y - b * r) for a, b in points], fill=fill)
    def disc(a, b, q, fill=c): d.ellipse([x + (a - q) * r, y - (b + q) * r, x + (a + q) * r, y - (b - q) * r], fill=fill)
    star = [(math.sin(i * math.pi / 5) * (1 if i % 2 == 0 else 0.42), math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else 0.42)) for i in range(10)]
    whale = [(-1.2, -0.25), (-1.22, 0.3), (-0.8, 0.45), (0.1, 0.4), (0.7, 0.1), (1.0, 0.6), (1.3, 0.6), (1.1, 0.1), (1.3, -0.25), (0.95, -0.2), (0.5, -0.35), (-0.4, -0.45)]
    if kind == "star": poly(star)
    elif kind == "whale":
        poly(whale); disc(-0.65, 0.0, 0.07, bg); p([(-0.95, 0.5), (-1.05, 0.95)], False); p([(-0.95, 0.5), (-0.75, 0.95)], False)
    elif kind == "anchor":
        p([(0, 0.75), (0, -0.8)], False, 9); p([(-0.45, 0.45), (0.45, 0.45)], False, 8); d.arc([x - r * 0.8, y - r * 0.5, x + r * 0.8, y + r * 0.85], 10, 170, fill=c, width=9); disc(0, 0.85, 0.2); disc(0, 0.85, 0.1, bg)
    elif kind == "heart": poly([(math.sin(a) ** 3 * 0.95, (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 17) for a in [i * math.tau / 40 for i in range(40)]])
    elif kind == "tulip": poly([(-0.5, 0.95), (-0.25, 0.55), (0, 1.0), (0.25, 0.55), (0.5, 0.95), (0.45, 0.2), (0, 0.0), (-0.45, 0.2)]); p([(0, 0), (0, -0.95)], False, 7); poly([(0, -0.8), (-0.6, 0.0), (-0.12, -0.4)]); poly([(0, -0.8), (0.6, 0.0), (0.12, -0.4)])
    elif kind == "sun":
        disc(0, 0, 0.5)
        for i in range(12): p([(0.65 * math.cos(i * math.tau / 12), 0.65 * math.sin(i * math.tau / 12)), (math.cos(i * math.tau / 12), math.sin(i * math.tau / 12))], False, 6)
    elif kind == "moon": disc(0, 0, 0.9); disc(0.38, 0.16, 0.78, bg)
    elif kind == "house": poly([(-0.7, -0.7), (-0.7, 0.1), (0, 0.75), (0.7, 0.1), (0.7, -0.7)]); poly([(-0.15, -0.7), (-0.15, -0.1), (0.15, -0.1), (0.15, -0.7)], bg)
    elif kind == "rose":
        for i in range(8):
            a = i * math.tau / 8; q = 1.0 if i % 2 == 0 else 0.62
            poly([(math.cos(a) * q, math.sin(a) * q), (math.cos(a + 0.4) * 0.25, math.sin(a + 0.4) * 0.25), (math.cos(a - 0.4) * 0.25, math.sin(a - 0.4) * 0.25)])
        d.ellipse([x - r * 1.1, y - r * 1.1, x + r * 1.1, y + r * 1.1], outline=c, width=4)
    elif kind == "ship": poly([(-1.1, -0.35), (-0.85, -0.75), (0.85, -0.75), (1.15, -0.3)]); poly([(-0.75, -0.2), (-0.65, 0.85), (-0.12, 0.85), (-0.05, -0.2)]); poly([(0.12, -0.2), (0.2, 0.75), (0.65, 0.75), (0.75, -0.2)])
    elif kind == "corn":
        for i in range(5):
            for j in (-1, 0, 1): disc(j * 0.22, 0.7 - i * 0.26, 0.14)
        poly([(0, -0.95), (-0.75, 0.2), (-0.2, -0.55)]); poly([(0, -0.95), (0.75, 0.2), (0.2, -0.55)])
    elif kind == "cat": disc(0, -0.35, 0.55); disc(0, 0.4, 0.36); poly([(-0.34, 0.5), (-0.28, 0.98), (-0.05, 0.7)]); poly([(0.34, 0.5), (0.28, 0.98), (0.05, 0.7)])
    elif kind == "shell":
        for i in range(-3, 4): p([(0, -0.8), (math.sin(i * 0.32) * 1.0, math.cos(i * 0.32) * 0.9 - 0.1)], False, 7)
        d.arc([x - r, y - r * 0.85, x + r, y + r * 1.0], 205, 335, fill=c, width=7)
    elif kind == "waves":
        for j in (0.5, 0, -0.5): d.line([(x + (i / 20 - 1) * r * 1.2, y - (j + 0.16 * math.sin(i * 0.95)) * r) for i in range(41)], fill=c, width=7)
    elif kind == "knot":
        d.line([(x + (math.sin(i / 60 * math.tau) + 2 * math.sin(2 * i / 60 * math.tau)) * r * 0.32, y + (math.cos(i / 60 * math.tau) - 2 * math.cos(2 * i / 60 * math.tau)) * r * 0.32) for i in range(61)], fill=c, width=9, joint="curve")
    elif kind == "drum": d.ellipse([x - r, y - r, x + r, y + r], outline=c, width=9); [disc(math.cos(i * math.tau / 6) * 0.82, math.sin(i * math.tau / 6) * 0.82, 0.13) for i in range(6)]
    elif kind == "fan":
        for i in range(-4, 5): p([(0, -0.7), (math.sin(i * 0.28) * 1.15, math.cos(i * 0.28) * 1.15 - 0.45)], False, 5)
        for q in (1.15, 0.8): d.line([(x + math.sin(i * 0.112) * q * r, y - (math.cos(i * 0.112) * q - 0.45) * r) for i in range(-10, 11)], fill=c, width=6)


LIDS = { # Device, its color, lettering
    "tashtego": ("whale", "#c9b48a"), "daggoo": ("sun", "#c9973c"), "queequeg": ("moon", "#c9b48a"), "ishmael": ("", "#b9ad90"), "pip": ("drum", "#c9b48a"), "ivy": ("", "#3b4644"),
    "manx": ("cat", "#c4b896"), "nantucket": ("rose", "#c9b48a"), "dutch": ("tulip", "#c96a3c"), "french": ("star", "#c9b48a"), "iceland": ("star", "#dcd8c8"), "maltese": ("heart", "#d0b27a"),
    "sicilian": ("sun", "#6e2a22"), "long_island": ("corn", "#c9a03c"), "azore": ("waves", "#c9c0a0"), "china": ("fan", "#c9973c"), "lascar": ("moon", "#d8b060"), "tahitian": ("shell", "#cfc4a0"),
    "portuguese": ("ship", "#d5d0bc"), "danish": ("anchor", "#cdb78c"), "english": ("anchor", "#b9ad90"), "spanish": ("fan", "#cf9f45"), "st_jago": ("waves", "#d5d0bc"), "belfast": ("knot", "#c9b48a"),
    "bulkington": ("", "#6d7275"), "steelkilt": ("star", "#cfa648"),
}


def chests():
    w, h, k = 256, 128, 2
    crew = json.loads((ROOT / "data/moby_dick/hold_chests.json").read_text())
    sheet = Image.new("RGB", (w * 8, h * 4), "#4a3a28")
    dice = np.random.default_rng(12)
    grain = Image.open(ROOT / "art/textures/moby_timber/color.jpg").convert("L")
    for i, (who, about) in enumerate(crew.items()):
        kind, ink = LIDS[who]
        im = Image.new("RGB", (w * k, h * k), about["paint"])
        d = ImageDraw.Draw(im)
        d.rectangle([9 * k, 9 * k, (w - 9) * k, (h - 9) * k], outline=ink, width=2 * k)
        name = about["name"].upper()
        for word in (" SAILOR", "THE OLD ", "1ST "):
            name = name.replace(word, "")
        if kind:
            motif(d, kind, w * k / 2, 47 * k, 25 * k, ink, about["paint"])
        size = 24 if len(name) < 11 else 19
        f = font("hand" if who == "ivy" else "serif_bold", (34 if who == "ivy" else size) * k)
        d.text((w * k / 2, (97 if kind else 64) * k), "Ivy" if who == "ivy" else name, font=f, fill=ink, anchor="mm")
        a = np.asarray(im, float)
        # Paint wears off the edges and along the grain first.
        x0, y0 = dice.integers(0, 400), dice.integers(0, 700)
        wood = np.asarray(grain.crop((x0, y0, x0 + w * k, y0 + h * k)), float) / 74
        spots = np.asarray(Image.fromarray(dice.uniform(0, 255, (12, 24)).astype("uint8")).resize((w * k, h * k), Image.BICUBIC), float) / 255
        yy, xx = np.mgrid[0:h * k, 0:w * k]
        edge = np.minimum(np.minimum(xx, w * k - xx), np.minimum(yy, h * k - yy)) / k
        bare = np.clip((spots * 0.9 + (1 - wood) * 0.8 + np.clip(1 - edge / 7, 0, 1) * 0.8 - 0.95) * 4, 0, 1)[..., None]
        timber = np.array([104, 78, 52]) * wood[..., None]
        a = (a * 0.72 + np.array([84, 68, 50]) * 0.2) # Old paint, grayed with lamp smoke
        a = (a * (0.7 + 0.3 * wood[..., None])) * (1 - bare) + timber * bare
        sheet.paste(Image.fromarray(np.clip(a, 0, 255).astype("uint8")).resize((w, h), Image.LANCZOS), ((i % 8) * w, (i // 8) * h))
    sheet.save(OUT / "chests.jpg", quality=90)


def arc(cx, cy, r, a, b, n=16, squash=1.0):
    return [(cx + r * math.cos(math.radians(a + (b - a) * i / n)), cy + r * squash * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


def curve(points, n=8):
    """A smooth line through the points."""
    out = []
    p = [points[0]] + list(points) + [points[-1]]
    for i in range(1, len(p) - 2):
        for j in range(n):
            t = j / n
            out.append(tuple(0.5 * (2 * p[i][k] + (p[i + 1][k] - p[i - 1][k]) * t + (2 * p[i - 1][k] - 5 * p[i][k] + 4 * p[i + 1][k] - p[i + 2][k]) * t * t
                                    + (3 * p[i][k] - p[i - 1][k] - 3 * p[i + 1][k] + p[i + 2][k]) * t ** 3) for k in (0, 1)))
    return out + [points[-1]]


def waves(y, x0, x1, n, high=0.014):
    return [(x0 + (x1 - x0) * i / (n * 8), y + high * abs(math.sin(i * math.pi / 8))) for i in range(n * 8 + 1)]


def patterns():
    """Pictures 1.6 wide and 1 high, y up. They end up along and around the tooth."""
    ship = [[(0.24, 0.24), (0.3, 0.13), (1.22, 0.13), (1.36, 0.27), (1.2, 0.235), (0.4, 0.225), (0.24, 0.24)], [(1.33, 0.26), (1.55, 0.36)], [(0.3, 0.185), (1.28, 0.19)]]
    for i in range(6):
        x = 0.42 + i * 0.13
        ship.append([(x, 0.165), (x + 0.03, 0.165)])
    for x, top in ((0.46, 0.8), (0.78, 0.9), (1.08, 0.82)):
        ship.append([(x, 0.23), (x, top)])
        y = 0.31
        for j, (wide, high) in enumerate(((0.145, 0.17), (0.12, 0.15), (0.09, 0.11))):
            if y + high > top:
                break
            ship.append([(x - wide, y), (x - wide * 0.86, y + high), (x + wide * 0.86, y + high), (x + wide, y)] + [(x + wide - 2 * wide * i / 8, y + 0.028 * math.sin(math.pi * i / 8)) for i in range(1, 9)])
            y += high + 0.025
        ship.append([(x, top), (x - 0.1, top - 0.012), (x - 0.07, top - 0.03), (x, top - 0.04)])
    ship += [[(1.09, 0.76), (1.52, 0.35)], [(1.12, 0.5), (1.36, 0.3)], [(1.12, 0.5), (1.17, 0.27), (1.36, 0.3)], [(0.46, 0.7), (0.26, 0.24)], [(0.24, 0.24), (0.2, 0.4), (0.44, 0.47)]]
    ship += [waves(0.1, 0.06, 1.56, 13), waves(0.06, 0.16, 1.48, 9), waves(0.02, 0.4, 1.3, 6)]

    whale = [curve([(0.2, 0.36), (0.19, 0.52), (0.27, 0.6), (0.5, 0.62), (0.72, 0.58), (0.84, 0.62), (0.9, 0.56), (1.08, 0.5), (1.24, 0.46), (1.33, 0.52), (1.42, 0.68), (1.53, 0.72)]),
             curve([(1.53, 0.72), (1.47, 0.6), (1.43, 0.5), (1.5, 0.4), (1.56, 0.3)]), curve([(1.56, 0.3), (1.44, 0.32), (1.34, 0.4), (1.1, 0.34), (0.86, 0.28), (0.6, 0.26), (0.46, 0.285)]),
             curve([(0.2, 0.36), (0.32, 0.345), (0.46, 0.31), (0.52, 0.33)]), curve([(0.3, 0.32), (0.4, 0.27), (0.5, 0.27)]), arc(0.56, 0.41, 0.018, 0, 360, 10), curve([(0.52, 0.45), (0.56, 0.455), (0.6, 0.44)], 4),
             curve([(0.66, 0.33), (0.72, 0.2), (0.82, 0.18), (0.8, 0.31)])]
    for i, (dx, dy) in enumerate(((-0.13, 0.2), (-0.06, 0.28), (0.02, 0.29), (0.1, 0.22))):
        whale.append(curve([(0.24, 0.62), (0.24 + dx * 0.4, 0.62 + dy * 0.75), (0.24 + dx, 0.62 + dy), (0.24 + dx * 1.5, 0.62 + dy * 0.86)], 6))
    for i in range(7):
        x = 0.76 + i * 0.07
        whale.append([(x, 0.5 - i * 0.008), (x + 0.045, 0.49 - i * 0.008)])
    whale += [curve([(0.98, 0.84), (1.04, 0.79), (1.24, 0.785), (1.32, 0.86)]), [(0.98, 0.84), (1.32, 0.86)], [(1.0, 0.86), (0.94, 0.97)], [(1.02, 0.9), (0.72, 0.72)]]
    for x in (1.08, 1.16, 1.24):
        whale += [arc(x, 0.91, 0.017, 0, 360, 8), [(x, 0.89), (x, 0.855)], [(x, 0.87), (x + 0.06, 0.76)]]
    whale += [waves(0.13, 0.05, 1.56, 13), waves(0.08, 0.2, 1.4, 9)]

    cx, cy = 0.8, 0.5
    rose = [arc(cx, cy, 0.4, 0, 360, 48), arc(cx, cy, 0.37, 0, 360, 48), arc(cx, cy, 0.12, 0, 360, 24)]
    for i in range(16):
        a, long = math.radians(i * 22.5), 0.345 if i % 4 == 0 else 0.27 if i % 2 == 0 else 0.19
        side = 0.12 if i % 2 == 0 else 0.121
        turn = math.radians(22.5 if i % 2 == 0 else 11.25) * (1 if i % 4 else 1)
        tip = (cx + long * math.cos(a), cy + long * math.sin(a))
        rose.append([(cx + side * math.cos(a - turn), cy + side * math.sin(a - turn)), tip, (cx + side * math.cos(a + turn), cy + side * math.sin(a + turn))])
        if i % 4 == 0:
            rose.append([(cx, cy), tip])
            for j in range(1, 6):
                q = j / 6
                w = 0.05 * (1 - q)
                b = 0.12 + (long - 0.12) * q
                rose.append([(cx + b * math.cos(a), cy + b * math.sin(a)), (cx + b * math.cos(a) - w * math.sin(a), cy + b * math.sin(a) + w * math.cos(a))])
    for i in range(32):
        a = math.radians(i * 11.25)
        rose.append([(cx + 0.37 * math.cos(a), cy + 0.37 * math.sin(a)), (cx + 0.4 * math.cos(a), cy + 0.4 * math.sin(a))])
    rose += [[(0.77, 0.93), (0.77, 0.99), (0.83, 0.93), (0.83, 0.99)]]
    for s in (-1, 1):
        rose.append(curve([(cx + s * 0.48, 0.2), (cx + s * 0.6, 0.35), (cx + s * 0.55, 0.5), (cx + s * 0.62, 0.65), (cx + s * 0.5, 0.8)]))
        for y in (0.3, 0.42, 0.55, 0.68):
            rose.append(curve([(cx + s * 0.57, y), (cx + s * 0.67, y + 0.05), (cx + s * 0.7, y + 0.12), (cx + s * 0.6, y + 0.09), (cx + s * 0.57, y)], 5))

    home = [[(0.42, 0.2), (0.42, 0.52), (0.98, 0.52), (0.98, 0.2), (0.42, 0.2)], [(0.38, 0.51), (0.5, 0.72), (0.9, 0.72), (1.02, 0.51)], [(0.66, 0.72), (0.66, 0.82), (0.74, 0.82), (0.74, 0.72)],
            [(0.66, 0.2), (0.66, 0.4), (0.74, 0.4), (0.74, 0.2)], arc(0.725, 0.3, 0.006, 0, 360, 6)]
    for x in (0.48, 0.84):
        home += [[(x, 0.29), (x, 0.42), (x + 0.09, 0.42), (x + 0.09, 0.29), (x, 0.29)], [(x + 0.045, 0.29), (x + 0.045, 0.42)], [(x, 0.355), (x + 0.09, 0.355)]]
    for a in (200, 225, 250, 290, 315, 340): # A light in the right-hand window
        home.append([(0.885 + 0.075 * math.cos(math.radians(a)), 0.355 + 0.08 * math.sin(math.radians(a))), (0.885 + 0.11 * math.cos(math.radians(a)), 0.355 + 0.115 * math.sin(math.radians(a)))])
    home += [curve([(0.7, 0.82), (0.72, 0.88), (0.68, 0.92), (0.74, 0.98)], 6), [(0.1, 0.2), (1.5, 0.2)], curve([(1.24, 0.2), (1.25, 0.4), (1.22, 0.6), (1.26, 0.8)])]
    for i in range(9): # A willow
        x = 1.02 + i * 0.055
        home.append(curve([(1.25, 0.78 - abs(i - 4) * 0.01), ((x + 1.25) / 2, 0.88 - abs(i - 4) * 0.02), (x, 0.72), (x + (i - 4) * 0.006, 0.36 + 0.05 * (i % 3))], 6))
    for i in range(6):
        x = 0.12 + i * 0.05
        home += [[(x, 0.2), (x, 0.29), (x + 0.014, 0.305), (x + 0.028, 0.29), (x + 0.028, 0.2)]]
    home += [[(0.1, 0.25), (0.42, 0.25)], curve([(0.68, 0.2), (0.62, 0.12), (0.74, 0.06), (0.66, 0.0)]), curve([(0.74, 0.2), (0.74, 0.12), (0.86, 0.06), (0.82, 0.0)])]

    made = [{"name": "The ship", "lines": ship}, {"name": "The whale", "lines": whale}, {"name": "A compass rose", "lines": rose}, {"name": "Home, with a light on", "lines": home}]
    text = "[\n" + ",\n".join('  {"name": %s, "lines": [\n%s\n  ]}' % (json.dumps(p["name"]), ",\n".join("    " + json.dumps([[round(x, 3), round(y, 3)] for x, y in line], separators=(",", ":")) for line in p["lines"])) for p in made) + "\n]\n"
    (ROOT / "data/moby_dick/hold_patterns.json").write_text(text)
    return made


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    lid()
    brands()
    chests()
    patterns()
