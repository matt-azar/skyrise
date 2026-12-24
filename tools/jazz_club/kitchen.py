#!/usr/bin/env python3
"""The pictures in Mrs. Tibbs's kitchen: real posters, the club's crest, the oilcloth and the calendar.

  tools/jazz_club/kitchen.py [--draw]     (--draw leaves the posters alone and needs no network)

The posters are from the Federal Art Project of the WPA, 1936 to 1943, in the Library of Congress,
which knows of no restrictions on them. The rest is ours.
"""
import calendar
import io
import random
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_kitchen"
STORE = "https://tile.loc.gov/storage-services/service/pnp/cph/"
POSTERS = {"poster_every_day": "3f00000/3f05000/3f05500/3f05585v.jpg", "poster_lunch": "3f00000/3f05000/3f05400/3f05427v.jpg",
           "poster_water": "3f00000/3f05000/3f05300/3f05374v.jpg", "poster_milk": "3f00000/3f05000/3f05600/3f05653v.jpg"}
NAVY, CORAL, CREAM, COPPER, INK = "#18203f", "#d9694f", "#f3ead2", "#b8693f", "#2a2622"
dice = random.Random(1947)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def off_its_mount(picture):
    """The posters were photographed on dark board."""
    light = np.asarray(picture.convert("L"), float)
    rows, cols = (np.flatnonzero(np.median(light, axis=side) > 95) for side in (1, 0))
    return picture.crop((int(cols[0]) + 3, int(rows[0]) + 3, int(cols[-1]) - 2, int(rows[-1]) - 2))


def posters():
    for name, path in POSTERS.items():
        ask = urllib.request.Request(STORE + path, headers={"User-Agent": "Mozilla/5.0 (asset fetch)"})
        picture = Image.open(io.BytesIO(urllib.request.urlopen(ask, timeout=60).read())).convert("RGB")
        picture = off_its_mount(picture)
        picture.thumbnail((768, 768), Image.LANCZOS)
        picture.save(OUT / f"{name}.jpg", quality=88)
        print(name, picture.size)


def crest():
    """An L in a ring with a crescent, as it is fired on the club's plates. Clear around it."""
    n = 512
    sheet = Image.new("RGBA", (n, n), (24, 32, 63, 0))
    pen = ImageDraw.Draw(sheet)
    pen.ellipse([20, 20, n - 20, n - 20], outline=NAVY, width=16)
    pen.ellipse([48, 48, n - 48, n - 48], outline=CORAL, width=7)
    pen.text((n / 2, n / 2 - 30), "L", font=font("script", 250), fill=NAVY, anchor="mm")
    pen.text((n / 2, n - 118), "THE LULL", font=font("deco", 40), fill=NAVY, anchor="mm")
    for x in (-1, 1):
        pen.polygon([(n / 2 + x * 172, n / 2 - 22), (n / 2 + x * 186, n / 2), (n / 2 + x * 172, n / 2 + 22), (n / 2 + x * 158, n / 2)], fill=CORAL)
    sheet.resize((256, 256), Image.LANCZOS).save(OUT / "crest.png")


def oilcloth():
    """Coral and cream checks with a woven look, worn pale where elbows go. It repeats."""
    n = 512
    yy, xx = np.mgrid[0:n, 0:n]
    a, b = (xx // 32) % 2, (yy // 32) % 2
    cream, coral = np.array([240, 230, 206.0]), np.array([206, 92, 70.0])
    share = (a + b) / 2.0
    weave = ((xx + yy) % 4 < 2) * 0.10 * (share == 0.5)
    out = cream + (coral - cream) * np.clip(share * 0.92 + weave, 0, 1)[..., None]
    rng = np.random.default_rng(3)
    grime = np.asarray(Image.fromarray(rng.uniform(0, 255, (16, 16)).astype(np.uint8)).resize((n, n), Image.BICUBIC), float) / 255
    out *= (0.95 + 0.07 * grime)[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(OUT / "oilcloth.jpg", quality=88)


def month():
    """October 1947, with Mrs. Tibbs's pencil on it and what the flies have left."""
    w, h = 640, 860
    sheet = Image.new("RGB", (w, h), "#efe4c8")
    pen = ImageDraw.Draw(sheet)
    pen.rectangle([0, 0, w, 250], fill=NAVY)
    pen.ellipse([w / 2 - 78, 24, w / 2 + 78, 180], fill="#f0dca0")
    pen.ellipse([w / 2 - 40, 8, w / 2 + 110, 158], fill=NAVY)
    pen.text((w / 2, 212), "FENWICK & DAUGHTERS   ICE   COAL   PATIENCE", font=font("deco", 23), fill="#f0dca0", anchor="mm")
    pen.text((w / 2, 300), "OCTOBER 1947", font=font("deco", 52), fill=CORAL, anchor="mm")
    left, top, cell, tall = 40, 372, 80, 78
    for i, day in enumerate(("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat")):
        pen.text((left + cell * (i + 0.5), 350), day, font=font("sign", 21), fill=INK, anchor="mm")
    for row, week in enumerate(calendar.Calendar(6).monthdayscalendar(1947, 10)):
        for i, day in enumerate(week):
            box = [left + cell * i, top + tall * row, left + cell * (i + 1), top + tall * (row + 1)]
            pen.rectangle(box, outline="#a89a7c", width=2)
            if day:
                pen.text((box[0] + 9, box[1] + 5), str(day), font=font("serif_bold", 27), fill=CORAL if i == 0 else INK)
    pencil = "#3a4a86"
    for row in range(5):  # Every Tuesday has a ring round it.
        if calendar.Calendar(6).monthdayscalendar(1947, 10)[row][2]:
            x, y = left + cell * 2.5, top + tall * (row + 0.5)
            for k in range(2):
                pen.ellipse([x - 36 + k * 2, y - 32 + k, x + 35 + k, y + 33 - k * 2], outline=pencil, width=2)
    for col, row, words in ((1, 2, "flour"), (4, 1, "ICE"), (5, 2, "Gus pays\n(he says)"), (3, 3, "sharpen\nknives"), (0, 4, "sleep"), (6, 1, "40 covers!")):
        pen.multiline_text((left + cell * col + 7, top + tall * row + 36), words, font=font("hand", 21), fill=pencil, spacing=-2)
    for _ in range(46):
        x, y, r = dice.uniform(0, w), dice.uniform(0, h) ** 0.98, dice.uniform(0.8, 2.2)
        pen.ellipse([x - r, y - r, x + r, y + r], fill="#5a4a34")
    sheet = Image.blend(sheet, sheet.filter(ImageFilter.GaussianBlur(3)), 0.12)
    sheet.save(OUT / "calendar.jpg", quality=88)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    if "--draw" not in sys.argv:
        posters()
    crest()
    oilcloth()
    month()
