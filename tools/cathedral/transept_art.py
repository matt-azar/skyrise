#!/usr/bin/env python3
"""Draws the transept's clock and the ring under its pendulum: tools/cathedral/transept_art.py [clock|dais]

clock   the clock's face, its disc of stars, and the painted heaven behind the apostles
dais    the ring under the pendulum
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_transept"
S = 2 # Drawn this much larger, for smooth edges


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


def curve(points, steps=10, closed=False):
    """A smooth line through points."""
    p = [np.array(q, float) for q in points]
    n, made = len(p), []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, steps, endpoint=False):
            made.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return made if closed else made + [tuple(p[-1])]


# --- The clock ---

# Where the sun enters each constellation of the zodiac, in degrees along its path (the boundaries of 1930, for J2000)
PATH = [(28.7, "Aries"), (53.4, "Taurus"), (90.1, "Gemini"), (118.0, "Cancer"), (138.2, "Leo"), (173.9, "Virgo"), (217.8, "Libra"), (241.1, "Scorpius"), (247.7, "Ophiuchus"),
        (266.6, "Sagittarius"), (299.7, "Capricornus"), (327.7, "Aquarius"), (351.6, "Pisces")]
SEASONS = [("ADVENT", (84, 48, 112)), ("CHRISTMAS", (232, 222, 196)), ("EPIPHANY", (58, 104, 66)), ("LENT", (84, 48, 112)), ("EASTER", (232, 222, 196)), ("PENTECOST", (58, 104, 66))]
GOLD, PALE, NIGHT, DEEP = (205, 158, 74), (232, 214, 168), (20, 38, 92), (11, 20, 52)
NUMERALS = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def spin(image, words, f, cx, cy, r, angle, fill):
    """Words with their feet to the middle, `angle` degrees clockwise from the top."""
    box = f.getbbox(words)
    w, h = box[2] - box[0] + 8, box[3] - box[1] + 8
    side = int(math.hypot(w, h)) + 4
    tile = Image.new("L", (side, side), 0)
    ImageDraw.Draw(tile).text((side / 2, side / 2), words, font=f, fill=255, anchor="mm")
    tile = tile.rotate(-angle, Image.BICUBIC)
    a = math.radians(angle)
    x, y = cx + r * math.sin(a), cy - r * math.cos(a)
    image.paste(fill, (round(x - side / 2), round(y - side / 2)), tile)


def upright(image, words, f, c, r, angle):
    """Words that read outward along the radius."""
    tile = Image.new("L", (240, 240), 0)
    ImageDraw.Draw(tile).text((120, 120), words, font=f, fill=255, anchor="mm")
    a = math.radians(angle)
    image.paste(PALE, (round(c + r * math.sin(a) - 120), round(c - r * math.cos(a) - 120)), tile.rotate(90 - angle, Image.BICUBIC))


def tick(d, cx, cy, r1, r2, angle, fill, w):
    a = math.radians(angle)
    d.line([(cx + r1 * math.sin(a), cy - r1 * math.cos(a)), (cx + r2 * math.sin(a), cy - r2 * math.cos(a))], fill=fill, width=w)


def ringed(d, cx, cy, r, fill, w=4):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=fill, width=w)


def disc(d, cx, cy, r, fill):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)


def painted(size, color, seed=3, amount=9):
    """Old paint: a little uneven."""
    rng = np.random.default_rng(seed)
    small = rng.normal(0, 1, (size[1] // 24, size[0] // 24))
    big = np.asarray(Image.fromarray((small * 40 + 128).clip(0, 255).astype("uint8")).resize(size, Image.BICUBIC), float) - 128
    fine = rng.normal(0, 0.35, (size[1], size[0])) * amount
    return Image.fromarray((np.array(color)[None, None] + (big / 40 * amount + fine)[..., None]).clip(0, 255).astype("uint8"))


def draw_clock():
    n = 2048 # Two pixels to a millimeter or so, then halved
    c, unit = n / 2, n / 2.4 # Pixels to a meter: the face is 2.4 m square
    im = painted((n, n), NIGHT, 5, 3)
    d = ImageDraw.Draw(im)
    rng = random.Random(12)
    for _ in range(520):
        x, y, r = rng.uniform(0, n), rng.uniform(0, n), rng.choice([1.5, 1.5, 2, 3])
        if abs(math.hypot(x - c, y - c) / unit - 0.86) > 0.15:
            disc(d, x, y, r, GOLD)
    # The hours: noon at the top, midnight at the bottom
    disc(d, c, c, unit * 0.99, PALE)
    im.paste(painted((n, n), (226, 212, 176), 9, 3), (0, 0), Image.eval(ImageOps.invert(_ring_mask(n, c, unit * 0.99)), lambda v: 255 - v))
    for i in range(96):
        tick(d, c, c, unit * 0.99, unit * (0.94 if i % 4 else 0.915), i * 3.75, (52, 38, 26), 4 if i % 4 else 9)
    ringed(d, c, c, unit * 0.94, (52, 38, 26), 4)
    ringed(d, c, c, unit * 0.755, (52, 38, 26), 7)
    f = font("serif_bold", 92)
    for h in range(24):
        spin(im, NUMERALS[h % 12], f, c, c, unit * 0.835, h * 15 + 180, (118, 28, 34) if h in (0, 12) else (44, 32, 24))
    disc(d, c, c, unit * 0.745, DEEP)
    # Corners: the common clock, the moon's age, the date and the season
    r, off = 0.25 * unit, 0.9 * unit
    for sx, sy, kind in ((-1, -1, "hours"), (1, -1, "moon"), (-1, 1, "date"), (1, 1, "season")):
        x, y = c + sx * off, c + sy * off
        disc(d, x, y, r, (224, 210, 174))
        ink = (44, 32, 24)
        if kind == "hours":
            for i in range(60):
                tick(d, x, y, r * 0.97, r * (0.84 if i % 5 == 0 else 0.91), i * 6, ink, 6 if i % 5 == 0 else 2)
            for i in range(12):
                spin(im, NUMERALS[i], font("serif_bold", 44), x, y, r * 0.68, i * 30, ink)
        elif kind == "moon":
            disc(d, x, y, r * 0.99, NIGHT)
            ringed(d, x, y, r * 0.74, GOLD, 4)
            for i in range(59):
                tick(d, x, y, r * 0.97, r * (0.86 if i % 2 == 0 else 0.92), i * 360 / 59.06, GOLD, 4 if i % 2 == 0 else 2)
            for i, words in ((0, "NEW"), (7.38, "FIRST"), (14.77, "FULL"), (22.15, "LAST")):
                spin(im, words, font("serif_bold", 25), x, y, r * 0.6, i * 360 / 29.53, PALE)
        elif kind == "date":
            days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
            at = 0
            for k, length in enumerate(days):
                tick(d, x, y, r * 0.97, r * 0.5, at / 365 * 360, ink, 4)
                for q in range(5, length, 5):
                    tick(d, x, y, r * 0.97, r * 0.89, (at + q) / 365 * 360, ink, 2)
                spin(im, ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][k], font("serif_bold", 31), x, y, r * 0.71, (at + length / 2) / 365 * 360, ink)
                at += length
            ringed(d, x, y, r * 0.89, ink, 2)
            ringed(d, x, y, r * 0.5, ink, 3)
            for day in (5.5, 179.5, 358.5): # Epiphany, Saint Peter and Saint Paul, and Christmas
                a = math.radians(day / 365 * 360)
                disc(d, x + r * 0.89 * math.sin(a), y - r * 0.89 * math.cos(a), 11, (150, 30, 38))
        else: # The seasons of the church's year, each in its color
            for i, (words, color) in enumerate(SEASONS):
                d.pieslice([x - r * 0.97, y - r * 0.97, x + r * 0.97, y + r * 0.97], i * 60 - 90, i * 60 - 30, fill=color)
                tick(d, x, y, r * 0.97, r * 0.45, i * 60, GOLD, 5)
                spin(im, words, font("serif_bold", 33 if len(words) < 8 else 26), x, y, r * 0.73, i * 60 + 30, (44, 32, 24) if words in ("CHRISTMAS", "EASTER") else PALE)
            disc(d, x, y, r * 0.47, (224, 210, 174)); ringed(d, x, y, r * 0.47, GOLD, 5); ringed(d, x, y, r * 0.97, GOLD, 5)
    im.resize((1536, 1536), Image.LANCZOS).save(OUT / "clock_face.jpg", quality=88)

    draw_stars()
    draw_heaven()


def draw_stars():
    """The real stars on a disc 1.49 m across, with the pole in the middle. Eastward runs counter-clockwise, as on a
    celestial globe. The catalogue is the museum's, from the Yale Bright Star Catalogue (public domain)."""
    n = 2048
    c, r = n / 2, n / 2
    south, edge = -38, 0.775 # The farthest south it shows, and where that is
    im = painted((n, n), NIGHT, 8, 3)
    im.paste(painted((n, n), DEEP, 9, 2), (0, 0), _ring_mask(n, c, r * edge))
    d = ImageDraw.Draw(im)
    def at(ra, dec):
        q, a = (90 - dec) / (90 - south) * edge * r, math.radians(-ra)
        return c + q * math.sin(a), c - q * math.cos(a)
    book = json.loads((ROOT / "game/props/museum/globe/stars.json").read_text())
    for q in (30, 60, 90): # Circles of declination
        ringed(d, c, c, q / (90 - south) * edge * r, (44, 62, 122), 2)
    for a1, d1, a2, d2 in book["lines"]:
        if min(d1, d2) > south:
            d.line([at(a1, d1), at(a2, d2)], fill=(104, 122, 176), width=3)
    for ra, dec, mag, *_ in book["stars"]:
        if dec > south and mag < 4.7:
            disc(d, *at(ra, dec), max(2.0, 11.5 - 2.3 * mag), PALE)
    tilt = math.radians(23.44)
    def path(long): # A place on the sun's path
        l = math.radians(long)
        return math.degrees(math.atan2(math.sin(l) * math.cos(tilt), math.cos(l))) % 360, math.degrees(math.asin(math.sin(tilt) * math.sin(l)))
    d.line([at(*path(q)) for q in range(0, 361, 2)], fill=GOLD, width=5)
    for i in range(24): # Hours of right ascension
        tick(d, c, c, r * 0.985, r * 0.93, -i * 15, GOLD, 5)
    for i in range(0, 360, 3):
        tick(d, c, c, r * 0.985, r * 0.955, -i, GOLD, 2)
    for q, w in ((0.985, 6), (0.93, 4), (edge, 7)):
        ringed(d, c, c, r * q, GOLD, w)
    for i, (start, name) in enumerate(PATH): # The thirteen constellations the sun passes through
        end = PATH[(i + 1) % 13][0]
        first, last = path(start)[0], path(end)[0]
        wide = (last - first) % 360
        tick(d, c, c, r * 0.93, r * edge, -first, GOLD, 5)
        words = name.upper()
        if name == "Scorpius": # The sun is there for a week, so its name stands along the radius.
            upright(im, words, font("serif_bold", 27), c, r * 0.852, -(first + wide / 2))
            continue
        size = 62
        while font("serif_bold", size).getlength(words) > math.radians(wide) * 0.83 * r * 0.86:
            size -= 1
        f = font("serif_bold", size)
        long = f.getlength(words)
        spot = -(first + wide / 2) - math.degrees(long / 2 / (0.852 * r))
        for letter in words: # Set round the curve
            step = f.getlength(letter)
            spin(im, letter, f, c, c, r * 0.852, spot + math.degrees(step / 2 / (0.852 * r)), PALE)
            spot += math.degrees(step / (0.852 * r))
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "clock_stars.jpg", quality=88)


def draw_heaven():
    """What the apostles pass in front of: a blue field set with gilt stars, and rays behind Christ."""
    w, h = 2048, 744
    im = painted((w, h), (24, 48, 122), 11, 5)
    d = ImageDraw.Draw(im)
    cx, cy = w / 2, h * 0.5
    for row in range(7):
        for k in range(-1, 19):
            x, y = 60 + k * 112 + (56 if row % 2 else 0), 60 + row * 108
            if math.hypot(x - cx, y - cy) > 330:
                star = [(x + q * math.sin(a), y - q * math.cos(a)) for i in range(10) for q, a in [(21 if i % 2 == 0 else 8.5, i * math.pi / 5)]]
                d.polygon(star, fill=GOLD)
    for i in range(48):
        a, long, half = i * math.pi / 24, 300 if i % 2 == 0 else 235, 0.030
        d.polygon([(cx + 120 * math.sin(a - half), cy - 120 * math.cos(a - half)), (cx + long * math.sin(a), cy - long * math.cos(a)), (cx + 120 * math.sin(a + half), cy - 120 * math.cos(a + half))], fill=(222, 178, 92) if i % 2 == 0 else GOLD)
    im.resize((1024, 372), Image.LANCZOS).save(OUT / "clock_heaven.jpg", quality=88)


def _ring_mask(n, c, r):
    mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(mask).ellipse([c - r, c - r, c + r, c + r], fill=255)
    return mask


# --- The ring under the pendulum -------------------------------------------------------

def draw_dais():
    n = 2048
    c, unit = n / 2, n / 2 / 1.45
    im = painted((n, n), (172, 164, 146), 21, 4)
    d = ImageDraw.Draw(im)
    disc(d, c, c, unit * 1.34, (24, 40, 88)) # Blue enamel, where the degrees are
    im.paste(painted((n, n), (28, 47, 104), 22, 4), (0, 0), _ring_mask(n, c, unit * 1.34))
    for r, w in ((1.34, 9), (1.30, 4), (1.06, 6)):
        ringed(d, c, c, unit * r, GOLD, w)
    for i in range(360):
        tick(d, c, c, unit * 1.34, unit * (1.27 if i % 5 == 0 else 1.305), i, GOLD, 6 if i % 5 == 0 else 2)
    for i in range(24):
        spin(im, str((i * 15) % 180), font("serif_bold", 50), c, c, unit * 1.12, i * 15, PALE)
    im.paste(painted((n, n), (60, 62, 66), 23, 4), (0, 0), _ring_mask(n, c, unit * 1.05)) # Slate
    d = ImageDraw.Draw(im)
    for k in range(32): # A rose of the winds, cut in the slate
        a = k * 11.25
        long = 0.96 if k % 8 == 0 else 0.8 if k % 4 == 0 else 0.58 if k % 2 == 0 else 0.4
        half = 9 if k % 4 == 0 else 5.5
        pts = []
        for r, e in ((0.12, -half), (long, 0), (0.12, half)):
            t = math.radians(a + e * (1 if r < 0.2 else 0))
            pts.append((c + unit * r * math.sin(t), c - unit * r * math.cos(t)))
        middle = (c + unit * 0.12 * math.sin(math.radians(a)), c - unit * 0.12 * math.cos(math.radians(a)))
        d.polygon([pts[0], pts[1], middle], fill=(150, 142, 122)); d.polygon([pts[2], pts[1], middle], outline=(150, 142, 122), fill=(44, 46, 50))
    for a, words in ((0, "N"), (90, "E"), (180, "S"), (270, "W")):
        spin(im, words, font("serif_bold", 84), c, c, unit * 0.99, a, GOLD)
    disc(d, c, c, unit * 0.12, (150, 142, 122)); ringed(d, c, c, unit * 0.12, GOLD, 5); disc(d, c, c, unit * 0.02, (30, 28, 26))
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "dais.jpg", quality=88)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    what = sys.argv[1:] or ["clock", "dais"]
    if "clock" in what:
        draw_clock()
    if "dais" in what:
        draw_dais()
