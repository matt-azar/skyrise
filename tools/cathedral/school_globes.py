#!/usr/bin/env python3
"""Draws the two globes of the cathedral's library into art/textures/cathedral_school_sky/.

  tools/cathedral/school_globes.py

earth.jpg is the penthouse's globe (Natural Earth, public domain) with Jerusalem and Rome on it, and Saint Paul's
voyage between them from Acts 27 and 28. sky.png has the bright stars of the Yale catalogue (public domain), as
seen from outside.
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
    way = [(34.9, 32.5), (35.2, 33.6), (34.2, 35.9), (30.0, 36.1), (27.4, 36.5), (26.4, 35.0), (24.8, 34.7), (20.0, 35.4), (14.5, 35.8), (15.4, 37.0), (15.5, 38.2), (14.0, 40.7), (12.5, 41.9)]
    last, inked = spot(35.2, 31.8), True
    for a, c in zip([(35.2, 31.8)] + way, way): # Dashes
        n = max(2, round(math.dist(spot(*a), spot(*c)) / 5))
        for i in range(1, n + 1):
            p = spot(a[0] + (c[0] - a[0]) * i / n, a[1] + (c[1] - a[1]) * i / n)
            if inked:
                d.line([last, p], fill="#f4e6bf", width=3)
            last, inked = p, not inked
    for lon, lat, name, dx, dy, anchor in ((35.2, 31.8, "JERUSALEM", 12, 4, "lm"), (12.5, 41.9, "ROME", -12, -4, "rm")):
        x, y = spot(lon, lat)
        d.ellipse((x - 6, y - 6, x + 6, y + 6), fill="#a92f24", outline="#f4e6bf", width=2)
        d.text((x + dx, y + dy), name, font=face("serif_bold", 24), fill="#fff3d2", stroke_width=2, stroke_fill="#2a2018", anchor=anchor)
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
    im.save(OUT / "sky.png")


OUT.mkdir(parents=True, exist_ok=True)
earth()
sky()
