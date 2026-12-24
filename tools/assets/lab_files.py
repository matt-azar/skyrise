#!/usr/bin/env python3
"""Draws the secret lab's crate stencils, its map of sightings and its other globe.

  tools/assets/lab_files.py STATES.geojson

STATES.geojson is Natural Earth's ne_110m_admin_1_states_provinces (public domain), from
https://github.com/nvkelso/natural-earth-vector. It writes art/textures/lab_files/ and puts
each pin's place on the map in data/secret_lab/files_map.json. Then run
tools/assets/compress.py art/textures/lab_files.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_files"
dice = np.random.default_rng(1947)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


# Stencils: 8 across and 16 down, 256 by 64 dots each. files_stencils.gd picks them by number.
NUMBERS = [f"{47 + i // 4}-{(i * 137 + 23) % 400:03}" for i in range(64)]
WORDS = ["THIS SIDE UP", "ALSO THIS SIDE UP", "FRAGILE", "FRAGILE, PROBABLY", "DO NOT STACK", "STACKED ANYWAY", "KEEP DRY", "KEEP WARM", "KEEP TALKING TO", "NO HOOKS", "FORMS", "MORE FORMS", "FORMS, BLANK", "1 OF 1", "2 OF 1",
         "WAS HUMMING", "NOT HUMMING", "CONTENTS KNOWN", "CONTENTS GUESSED", "DO NOT OPEN YET", "OPENED. SORRY.", "HEAVY ON TUESDAYS", "LIGHTER THAN 1951", "RETURN TO FIELD", "SPARE LIGHT BULBS", "CHAIRS (4)", "CHAIRS (6)", "TAPE MEASURES",
         "WHEAT", "WHEAT, STANDING", "SAME AS CRATE 9", "CRATE 9", "GLASS", "GLASS?", "LISTEN FIRST", "FACE NORTH", "FACES NORTH", "SEE DR. VAIL", "SEE DR. OKAFOR", "DELL: NOT FOOD", "FOOD", "UP", "ANNEX", "PROPERTY OF U.S. ANNEX", "W & M", "NEVER MIND", "TWO MEN TO LIFT", "ONE MAN TO LIFT",
         "HANDLE WITH INTEREST", "ASLEEP", "EMPTY", "FULL OF EMPTY", "MAGNETIC", "PRE-MAGNETIC", "LEFT SHOES", "GUEST TOWELS", "HAT, LARGE", "HOLD LEVEL", "DO NOT PUT DOWN", "REPLACED 1955", "SLOW", "KEEP SHUT", "SMELLS OF RAIN", "WEIGHED TWICE"]


def stencils():
    sheet = Image.new("L", (2048, 1024), 0)
    for i, words in enumerate(NUMBERS + WORDS[:64]):
        cell = Image.new("L", (1024, 256), 0)
        pen = ImageDraw.Draw(cell)
        size = 200
        while pen.textlength(words, font("sign", size)) > 960:
            size -= 4
        pen.text((512, 128), words, 255, font("sign", size), anchor="mm")
        wide = pen.textlength(words, font("sign", size))
        x = 512 - wide / 2
        for letter in words: # The bridges that hold a stencil together
            step = pen.textlength(letter, font("sign", size))
            if letter in "ABDOPQR0469856":
                pen.rectangle([x + step / 2 - size * 0.025, 0, x + step / 2 + size * 0.025, 256], fill=0)
            x += step
        worn = gaussian_filter(dice.random((256, 1024)), 3)
        worn = np.clip((worn - worn.mean()) / worn.std() * 0.35 + 1.05, 0.0, 1)
        cell = Image.fromarray((np.asarray(cell) * worn).astype("uint8")).resize((256, 64), Image.LANCZOS)
        sheet.paste(cell, (i % 8 * 256, i // 8 * 64))
    ink = Image.new("RGBA", sheet.size, (38, 32, 28, 255))
    ink.putalpha(sheet)
    ink.save(OUT / "stencils.png")


def albers(lon, lat):
    a, b, o, m = (math.radians(v) for v in (29.5, 45.5, 37.5, -96))
    n = (math.sin(a) + math.sin(b)) / 2
    c = math.cos(a) ** 2 + 2 * n * math.sin(a)
    r, r0 = (math.sqrt(c - 2 * n * math.sin(v)) / n for v in (math.radians(lat), o))
    return r * math.sin(n * (math.radians(lon) - m)), r0 - r * math.cos(n * (math.radians(lon) - m))


def cloth(w, h, base, grain):
    low = zoom(dice.random((9, 13)), (h / 9, w / 13), order=3)[:h, :w]
    fine = gaussian_filter(dice.random((h, w)), 0.7)
    tone = 1 + (low - 0.5) * 0.1 + (fine - 0.5) * grain
    return Image.fromarray(np.clip(np.array(base)[None, None] * tone[..., None], 0, 255).astype("uint8"))


W, H = 2048, 1024 # 3.9 by 1.95 m. The country has the left 2.8 m and the tower the rest.
SPLIT = 1470


def board(states):
    img = cloth(W, H, (222, 211, 182), 0.1)
    pen = ImageDraw.Draw(img)
    pen.rectangle([24, 24, SPLIT - 14, H - 24], outline=(90, 74, 52), width=3)
    pen.rectangle([34, 34, SPLIT - 24, H - 34], outline=(90, 74, 52), width=1)
    scale, ox, oy = 1700, SPLIT / 2 - 4, H / 2 + 34

    def at(lon, lat):
        x, y = albers(lon, lat)
        return ox + x * scale, oy - y * scale
    for lon in range(-130, -60, 5):
        pen.line([at(lon, lat) for lat in range(20, 53)], fill=(200, 188, 158), width=1)
    for lat in range(20, 55, 5):
        pen.line([at(lon, lat) for lon in range(-132, -60)], fill=(200, 188, 158), width=1)
    pen.rectangle([24, 24, SPLIT - 14, H - 24], outline=(90, 74, 52), width=3)
    tints = [(206, 188, 142), (214, 199, 158), (197, 181, 139), (208, 196, 164)]
    shapes = [f for f in states["features"] if f["properties"]["name"] not in ("Alaska", "Hawaii")]
    for pass_ in range(2):
        for k, f in enumerate(shapes):
            geometry = f["geometry"]
            for poly in geometry["coordinates"] if geometry["type"] == "MultiPolygon" else [geometry["coordinates"]]:
                points = [at(*q[:2]) for q in poly[0]]
                if pass_ == 0:
                    pen.polygon(points, fill=tints[k % 4])
                else:
                    pen.line(points + points[:1], fill=(122, 100, 70), width=2, joint="curve")
    pen.text((SPLIT / 2, 66), "SIGHTINGS, 1947 TO DATE", (70, 54, 38), font("sign", 44), anchor="mm")
    pen.text((60, H - 62), "Weights and Measures, Annex.  One pin for one report.  Do not straighten the string.", (90, 74, 52), font("typed", 22), anchor="lm")
    # Folds
    fold = Image.new("L", (W, H), 0)
    lines = ImageDraw.Draw(fold)
    for x in (SPLIT // 3, SPLIT * 2 // 3):
        lines.line([(x, 24), (x, H - 24)], fill=70, width=2)
    lines.line([(24, H // 2), (SPLIT - 14, H // 2)], fill=70, width=2)
    img = Image.composite(Image.new("RGB", (W, H), (150, 132, 100)), img, fold.filter(ImageFilter.GaussianBlur(1.6)))
    # The tower: a sheet of its own, drawn as an elevation from nine below to eighty-one above.
    sheet = cloth(W - SPLIT - 24, H - 48, (228, 226, 214), 0.06)
    pen = ImageDraw.Draw(sheet)
    w, h = sheet.size
    pen.rectangle([8, 8, w - 9, h - 9], outline=(70, 80, 96), width=2)
    pen.text((w / 2, 40), "THIS BUILDING", (52, 62, 80), font("sign", 32), anchor="mm")
    pen.text((w / 2, 70), "Most floors are not in use yet. Reports came in anyway.", (52, 62, 80), font("typed", 17), anchor="mm")
    y = lambda level: (0.9 - (level + 9) / 90 * 0.79) * h
    left, right = w * 0.3, w * 0.7
    ink = (70, 84, 108)
    for level in range(-9, 82):
        inset = 0 if level < 40 else 12 if level < 66 else 30 if level < 78 else 60
        inset = -26 if level < 0 else inset
        pen.line([(left + inset, y(level)), (right - inset, y(level))], fill=ink, width=1)
        pen.line([(left + inset, y(level)), (left + inset, y(level + 1))], fill=ink, width=2)
        pen.line([(right - inset, y(level)), (right - inset, y(level + 1))], fill=ink, width=2)
        if level > 0 and level % 10 == 0:
            pen.text((left - 42, y(level)), str(level), ink, font("typed", 20), anchor="mm")
    pen.line([(w / 2, y(82)), (w / 2, y(84.5))], fill=ink, width=3)
    pen.line([(20, y(1)), (w - 20, y(1))], fill=ink, width=3)
    for x in np.arange(24, w - 30, 13):
        pen.line([(x, y(1) + 12), (x + 10, y(1) + 2)], fill=(140, 148, 160), width=1)
    img.paste(sheet, (SPLIT, 24))
    img.save(OUT / "map.webp", quality=88)
    path = ROOT / "data/secret_lab/files_map.json"
    data = json.loads(path.read_text())
    for pin in data["country"]:
        px, py = at(pin["lon"], pin["lat"])
        pin["at"] = [round(px / W, 4), round(1 - py / H, 4)]
    # Where the levels are, as shares of the board
    data["shaft"] = {"x": round((SPLIT + w / 2) / W, 4), "wide": round(w * 0.4 / W, 4), "low": round(1 - (24 + y(-9)) / H, 4), "high": round(1 - (24 + y(81)) / H, 4)}
    path.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n")


def globe():
    """Land and sea of nowhere, round both ways."""
    w, h = 1024, 512
    lon, lat = np.meshgrid(np.linspace(-math.pi, math.pi, w, endpoint=False), np.linspace(math.pi / 2, -math.pi / 2, h))
    p = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)])
    land = np.zeros((h, w))
    for octave in range(1, 7):
        for _ in range(9):
            way = dice.normal(size=3)
            way /= np.linalg.norm(way)
            land += np.sin(np.tensordot(way, p, 1) * 2.1 * 1.75 ** octave + dice.random() * 7) / 1.75 ** octave
    land = (land - land.mean()) / land.std()
    out = np.zeros((h, w, 3)) + np.array([142, 158, 160])
    steps = [(0.42, (196, 178, 132)), (0.8, (184, 160, 112)), (1.25, (164, 132, 92)), (1.75, (138, 104, 76))]
    for level, color in steps:
        out[land > level] = color
    edge = np.abs(land - 0.42) < 0.035
    out[edge] = (92, 76, 58)
    img = Image.fromarray((out * (0.95 + 0.1 * gaussian_filter(dice.random((h, w)), 1))[..., None]).clip(0, 255).astype("uint8"))
    pen = ImageDraw.Draw(img)
    for k in range(24):
        pen.line([(k * w / 24, 0), (k * w / 24, h)], fill=(120, 128, 124), width=1)
    for k in range(1, 12):
        pen.line([(0, k * h / 12), (w, k * h / 12)], fill=(120, 128, 124), width=1)
    for words, x, y, size in (("HERE?", 210, 180, 30), ("SEA, WE THINK", 620, 330, 24), ("DR. HALASZ HEARD SURF", 330, 300, 17), ("LIGHTS", 800, 150, 24), ("NOT TO SCALE. NOT TO ANYTHING.", 512, 440, 17)):
        pen.text((x, y), words, (58, 46, 36), font("typed", size), anchor="mm")
    img.save(OUT / "globe.webp", quality=88)


OUT.mkdir(parents=True, exist_ok=True)
stencils()
board(json.loads(Path(sys.argv[1]).read_text()))
globe()
