#!/usr/bin/env python3
"""Draws the top of Brutus' garden table, with where the sun rises through the year, and his peg calendar.

  tools/rome/brutus_boards.py      Writes art/pictures/rome_brutus/table.webp and calendar.webp
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/rome_brutus"
FONT = str(ROOT / "art/fonts/serif_bold.ttf")
dice = np.random.default_rng(4)


def stone(w, h, color, marks=2600):
    small = dice.random((h // 40 + 2, w // 40 + 2))
    cloud = np.asarray(Image.fromarray((small * 255).astype("uint8")).resize((w, h), Image.BICUBIC), float) / 255
    fine = np.asarray(Image.fromarray((dice.random((h // 5, w // 5)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC), float) / 255
    out = np.array(color, float)[None, None] * (0.82 + 0.2 * cloud + 0.13 * fine)[..., None]
    return Image.fromarray(np.clip(out, 0, 255).astype("uint8"))


def cut(page, text, x, y, points, turn=0.0, ink=(74, 52, 38)):
    """Letters cut in the stone: dark, with a lit lower edge."""
    face = ImageFont.truetype(FONT, points)
    box = face.getbbox(text)
    tile = Image.new("L", (box[2] + 24, box[3] + 24), 0)
    ImageDraw.Draw(tile).text((12, 12), text, 255, face)
    tile = tile.rotate(turn, Image.BICUBIC, expand=True)
    at = (round(x - tile.width / 2), round(y - tile.height / 2))
    page.paste((236, 222, 196), (at[0] + 1, at[1] + 2), tile)
    page.paste(ink, at, tile)


def table():
    n, mid = 1024, 512
    page = stone(n, n, (186, 174, 152))
    pen = ImageDraw.Draw(page)
    # `way` is a compass bearing: 0 is north, at the top, and 90 east.
    spot = lambda way, r: (mid + math.sin(math.radians(way)) * r, mid - math.cos(math.radians(way)) * r)
    ring = lambda r, wide, color: pen.ellipse([mid - r, mid - r, mid + r, mid + r], outline=color, width=wide)
    ring(500, 10, (120, 92, 52))
    ring(410, 5, (120, 92, 52))
    ring(398, 2, (110, 92, 70))
    for d in range(0, 360, 5):
        pen.line([spot(d, 398 - (20 if d % 15 else 34)), spot(d, 398)], (96, 76, 56), 3)
    for d, word in ((0, "SEPTENTRIO"), (180, "MERIDIES"), (270, "OCCIDENS"), (90, "ORIENS")):
        face = ImageFont.truetype(FONT, 50)
        wide = [face.getlength(c) + 9 for c in word]
        arc = sum(wide) / 455 * 180 / math.pi
        a = d - arc / 2 if d != 180 else d + arc / 2
        for c, w in zip(word, wide):
            step = w / 455 * 180 / math.pi
            here = a + step / 2 if d != 180 else a - step / 2
            cut(page, c, *spot(here, 455), 50, -here if d != 180 else 180 - here, (134, 42, 30) if d == 90 else (74, 52, 38))
            a += step if d != 180 else -step
    # Along the east, the place of sunrise in the middle of each month.
    for month, way in (("DEC", 123), ("JAN", 118.5), ("FEB", 108), ("MAR", 94), ("APR", 77), ("MAI", 64), ("IVN", 57)):
        pen.line([spot(way, 235), spot(way, 360)], (150, 112, 48), 4)
        if month not in ("JAN", "MAI"): # No room between their neighbors.
            cut(page, month, *spot(way, 200), 27, 90 - way)
    for i in range(16): # A sun, with no face.
        a = i * 22.5
        long = 118 if i % 2 == 0 else 84
        pen.polygon([spot(a, long), spot(a + 8, 56), spot(a - 8, 56)], fill=(160, 118, 48))
    pen.ellipse([mid - 50, mid - 50, mid + 50, mid + 50], fill=(170, 128, 56), outline=(104, 76, 36), width=4)
    page.save(OUT / "table.webp", quality=88, method=6)


def calendar():
    """MARTIVS: a hole for each day, five to a row, with the Ides picked out in red. calendar.gd knows the grid."""
    w, h = 512, 704
    page = stone(w, h, (190, 180, 160))
    pen = ImageDraw.Draw(page)
    pen.rectangle([10, 10, w - 11, h - 11], outline=(120, 92, 52), width=5)
    cut(page, "MARTIVS", w / 2, 62, 62, 0, (134, 42, 30))
    pen.line([(50, 104), (w - 50, 104)], (120, 92, 52), 3)
    ones, tens = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"], ["", "X", "XX", "XXX"]
    for day in range(1, 32):
        x, y = 66 + (day - 1) % 5 * 95, 140 + (day - 1) // 5 * 78
        name = {1: "KAL", 7: "NON", 15: "IDVS"}.get(day, tens[day // 10] + ones[day % 10])
        pen.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(40, 32, 26), outline=(120, 100, 76), width=2)
        cut(page, name, x, y + 30, 24, 0, (134, 42, 30) if day in (1, 7, 15) else (74, 52, 38))
    page.save(OUT / "calendar.webp", quality=88, method=6)


table()
calendar()
