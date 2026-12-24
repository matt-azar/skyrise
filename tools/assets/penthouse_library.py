#!/usr/bin/env python3
"""Draws the library's globe and the painting that hides the study's safe. Needs Pillow.

  tools/assets/penthouse_library.py ne_110m_land.geojson    From naturalearthdata.com (public domain)
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent.parent / "art" / "textures"


def globe(land, width=2048):
    height = width // 2
    picture = Image.new("RGB", (width, height), (38, 66, 62))
    draw = ImageDraw.Draw(picture)
    where = lambda p: ((p[0] + 180) / 360 * width, (90 - p[1]) / 180 * height)
    shapes = []
    for feature in land["features"]:
        shape = feature["geometry"]
        shapes += [shape["coordinates"]] if shape["type"] == "Polygon" else shape["coordinates"]
    for wide, tint in ((22, (45, 77, 71)), (11, (54, 89, 80))):  # Soundings around the coasts.
        for rings in shapes:
            draw.line([where(p) for p in rings[0]], fill=tint, width=wide, joint="curve")
    for rings in shapes:
        draw.polygon([where(p) for p in rings[0]], fill=(196, 170, 118), outline=(92, 66, 38))
    for line in range(-165, 180, 15):
        x = where((line, 0))[0]
        draw.line((x, 0, x, height), fill=(150, 124, 78), width=1)
    for line in range(-75, 90, 15):
        y = where((0, line))[1]
        draw.line((0, y, width, y), fill=(150, 124, 78), width=3 if line == 0 else 1)
    x, y = where((-74, 40.7))
    draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(140, 40, 26))
    return picture.resize((1024, 512), Image.LANCZOS)


def painting(size=512):
    """The tower at night with every window lit."""
    big = size * 2
    picture = Image.new("RGB", (big, big * 9 // 8), (17, 34, 36))
    draw = ImageDraw.Draw(picture)
    width, height = picture.size
    middle = width // 2
    for ray in range(24):
        a, b = math.pi * ray / 24, math.pi * (ray + 0.5) / 24
        far = width * 1.4
        draw.polygon([(middle, height * 0.62), (middle - math.cos(a) * far, height * 0.62 - math.sin(a) * far),
                      (middle - math.cos(b) * far, height * 0.62 - math.sin(b) * far)], fill=(30, 56, 53))
    for step, (half, top) in enumerate(((300, 860), (240, 640), (170, 420), (100, 250), (46, 150), (10, 40))):
        draw.rectangle((middle - half, top, middle + half, height), fill=(120 + step * 12, 88 + step * 10, 48 + step * 6))
        draw.rectangle((middle - half + 6, top + 6, middle + half - 6, height), fill=(30 + step * 5, 30 + step * 4, 32 + step * 3))
        for x in range(middle - half + 22, middle + half - 22, 24):
            for y in range(top + 24, height - 150, 34):
                draw.rectangle((x, y, x + 9, y + 18), fill=(246, 204, 122))
    for x, top in ((40, 900), (140, 820), (width - 130, 850), (width - 240, 930)):
        draw.rectangle((x, top, x + 90, height), fill=(12, 20, 23))
        for wx in range(x + 12, x + 80, 20):
            for wy in range(top + 18, height, 30):
                draw.rectangle((wx, wy, wx + 7, wy + 13), fill=(186, 140, 74))
    grain = Image.effect_noise(picture.size, 46).filter(ImageFilter.GaussianBlur(1.6)).convert("RGB")
    picture = Image.blend(picture.filter(ImageFilter.GaussianBlur(1.2)), grain, 0.08)
    return picture.resize((size, size * 9 // 8), Image.LANCZOS)


for name, picture in (("penthouse_globe", globe(json.loads(Path(sys.argv[1]).read_text()))), ("penthouse_tower_painting", painting())):
    folder = ROOT / name
    folder.mkdir(parents=True, exist_ok=True)
    picture.save(folder / "color.jpg", quality=84, optimize=True)
