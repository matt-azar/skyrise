#!/usr/bin/env python3
"""Draws the two globes of the cathedral's library into art/textures/cathedral_school_sky/.

  tools/cathedral/school_globes.py

earth.jpg is the penthouse's globe (Natural Earth, public domain) with the island of Sund on it, and the way
the cathedral's crates came. sky.png has the bright stars of the Yale catalogue (public domain), as seen from
outside, and one constellation that no other globe has: the Twelve Boats.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/cathedral_school_sky"
face = lambda id, size: ImageFont.truetype(str(ROOT / f"art/fonts/{id}.ttf"), size)


def earth():
    im = Image.open(ROOT / "art/textures/penthouse_globe/color.jpg").convert("RGB").resize((2048, 1024), Image.LANCZOS)
    a = np.asarray(im, float)
    sea = (a[..., 0] < 110)[..., None] # Its deep green sea becomes the cathedral's blue
    a = np.where(sea, a * [0.75, 0.85, 0.0] + np.array([0, 0, 1.0]) * a[..., 1:2] * 1.65, a * [1.02, 0.97, 0.88])
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    spot = lambda lon, lat: ((lon + 180) / 360 * 2048, (90 - lat) / 180 * 1024)
    x, y = spot(-2.5, 65.6)
    d.polygon([(x - 14, y + 2), (x - 6, y - 8), (x + 6, y - 6), (x + 13, y + 1), (x + 5, y + 9), (x - 5, y + 7)], fill="#d8b877", outline="#7a5426")
    d.ellipse((x - 2, y - 3, x + 3, y + 2), fill="#a92f24")
    d.text((x + 18, y - 20), "SUND", font=face("serif_bold", 24), fill="#f0e3c2")
    nx, ny = spot(-74, 40.7)
    last = None
    for i in range(41): # The way the crates came
        t = i / 40
        p = (x + (nx - x) * t, y + (ny - y) * t + math.sin(t * math.pi) * 34)
        if last and i % 2:
            d.line([last, p], fill="#e9d9ae", width=3)
        last = p
    d.text((x - 175, y + 120), "11,214 crates", font=face("serif_italic", 20), fill="#e9d9ae")
    im.save(OUT / "earth.jpg", quality=90)


def sky():
    stars = json.loads((ROOT / "game/props/museum/globe/stars.json").read_text())
    w, h = 2048, 1024
    im = Image.new("RGB", (w, h), "#1b2f63")
    n = np.random.default_rng(5).normal(size=(32, 64))
    cloud = Image.fromarray(np.clip(128 + n * 34, 0, 255).astype("uint8")).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(20))
    im = Image.blend(im, Image.merge("RGB", [cloud.point(lambda v: v // 4), cloud.point(lambda v: v // 3), cloud.point(lambda v: v * 3 // 4)]), 0.35)
    d = ImageDraw.Draw(im)
    gold, pale = "#c9a55a", "#efe2bb"
    at = lambda ra, dec: (ra / 360 * w, (90 - dec) / 180 * h)
    for k in range(0, 24, 2):
        d.line([(k * w / 24, 0), (k * w / 24, h)], fill="#3f568f", width=1)
    for k in range(1, 6):
        d.line([(0, k * h / 6), (w, k * h / 6)], fill="#3f568f" if k != 3 else gold, width=1 if k != 3 else 3)
    ecliptic = [at(ra, math.degrees(math.atan(math.tan(math.radians(23.44)) * math.sin(math.radians(ra))))) for ra in range(0, 361, 3)]
    d.line(ecliptic, fill=gold, width=3)
    for line in stars.get("lines", []):
        pts = [at(*q[:2]) for q in line] if isinstance(line[0], list) else [at(*line[i:i + 2]) for i in range(0, len(line), 2)]
        for p, q in zip(pts, pts[1:]):
            if abs(p[0] - q[0]) < w / 2:
                d.line([p, q], fill="#8f9cc4", width=2)
    for ra, dec, mag, *_ in stars["stars"]:
        if mag < 4.7:
            r = max(1.0, 5.6 - mag)
            x, y = at(ra, dec)
            k = min(1 / max(math.cos(math.radians(dec)), 0.15), 4)
            if mag < 2.2:
                pts = [(x + math.cos(i * math.pi / 5) * k * (r * 2.0 if i % 2 == 0 else r * .8), y + math.sin(i * math.pi / 5) * (r * 2.0 if i % 2 == 0 else r * .8)) for i in range(10)]
                d.polygon(pts, fill=gold)
            else:
                d.ellipse((x - r * k, y - r, x + r * k, y + r), fill=pale)
    # The Twelve Boats, in the south, where the catalogue has nothing. The last has no star in it.
    for i in range(12):
        x, y = at(196 + i * 8, -63 + 3.5 * math.sin(i * .8) - i * .3)
        d.polygon([(x - 13, y), (x + 13, y), (x + 8, y + 7), (x - 8, y + 7)], outline=gold, width=2)
        d.line([(x, y), (x, y - 17)], fill=gold, width=2)
        d.polygon([(x, y - 17), (x + 9, y - 3), (x, y - 3)], outline=gold, width=2)
        if i < 11:
            d.ellipse((x - 3, y - 22, x + 3, y - 16), fill="#fff3cf")
    x, y = at(240, -76)
    d.text((x, y), "DVODECIM  NAVES", font=face("serif_bold", 24), fill=gold, anchor="mm")
    im.save(OUT / "sky.png")


OUT.mkdir(parents=True, exist_ok=True)
earth()
sky()
