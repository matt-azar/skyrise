#!/usr/bin/env python3
"""Draws the map of France's wine regions for the restaurant's blind tasting.

  tools/restaurant/cellar_map.py    Writes art/textures/rest_cellar/map.jpg

The regions' places are in data/restaurant/cellar.json, as shares of the picture.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIZE, BIG = 1024, 2048
# Longitude and latitude round the coast and borders, from Dunkirk clockwise.
FRANCE = [(2.4, 51.05), (3.1, 50.75), (3.6, 50.5), (4.2, 50.0), (4.85, 50.15), (5.0, 49.8), (5.8, 49.55), (6.4, 49.45), (7.0, 49.15), (8.2, 48.97), (7.8, 48.55), (7.58, 47.6), (7.0, 47.4), (6.95, 47.1), (6.1, 46.55), (6.1, 46.2), (6.8, 46.4), (7.0, 45.95), (6.85, 45.65), (7.15, 45.2), (6.65, 45.0), (7.0, 44.7), (6.9, 44.3), (7.65, 44.15), (7.5, 43.78),
          (7.0, 43.5), (6.6, 43.2), (6.1, 43.05), (5.4, 43.25), (4.8, 43.4), (4.1, 43.55), (3.5, 43.28), (3.1, 43.05), (3.1, 42.45), (2.0, 42.4), (1.4, 42.6), (0.7, 42.8), (-0.3, 42.8), (-0.8, 43.0), (-1.75, 43.35), (-1.45, 43.65), (-1.25, 44.6), (-1.15, 45.45), (-0.8, 45.65), (-1.15, 46.1), (-1.8, 46.5), (-2.15, 47.0), (-2.5, 47.3), (-3.0, 47.6),
          (-4.3, 47.8), (-4.7, 48.05), (-4.3, 48.3), (-4.75, 48.45), (-3.9, 48.7), (-3.1, 48.85), (-2.6, 48.55), (-1.6, 48.65), (-1.55, 49.2), (-1.9, 49.7), (-1.3, 49.7), (-1.1, 49.35), (0.1, 49.3), (0.2, 49.7), (1.2, 50.0), (1.6, 50.35), (1.6, 50.85)]
RIVERS = [[(4.2, 44.9), (3.9, 45.6), (4.05, 46.4), (3.1, 47.0), (2.7, 47.7), (1.9, 47.9), (0.7, 47.4), (-0.5, 47.35), (-1.5, 47.2), (-2.1, 47.27)], [(4.6, 47.5), (4.1, 48.3), (3.0, 48.4), (2.35, 48.86), (1.1, 49.4), (0.1, 49.45)],
          [(6.1, 46.2), (5.7, 45.7), (4.84, 45.76), (4.8, 44.9), (4.75, 44.0), (4.6, 43.4)], [(0.8, 42.8), (1.44, 43.6), (0.6, 44.2), (-0.5, 44.85), (-1.0, 45.5)], [(5.2, 47.4), (4.85, 46.8), (4.84, 45.76)]]
INK, SEA, LAND, GILT, PEACOCK = (58, 38, 28), (176, 194, 182), (233, 220, 188), (156, 116, 52), (24, 88, 92)


def place(lon, lat):
    return (0.09 + (lon + 5) / 13.6 * 0.86) * BIG, (0.06 + (51.4 - lat) / 9.4 * 0.86) * BIG


def curve(points, closed):
    n, out = len(points), []
    for i in range(n if closed else n - 1):
        a, b, c, d = (points[(i + k) % n] if closed else points[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for s in range(8):
            t = s / 8
            out.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - e) * t * t + (3 * q - p - 3 * r + e) * t ** 3) for p, q, r, e in zip(a, b, c, d)))
    return out if closed else out + [points[-1]]


def main():
    random.seed(1900)
    picture = Image.new("RGB", (BIG, BIG), SEA)
    draw = ImageDraw.Draw(picture)
    shore = curve([place(*p) for p in FRANCE], True)
    for wide, tone in ((70, (188, 203, 190)), (40, (200, 212, 197)), (18, (212, 220, 203))): # Water lines.
        draw.line(shore + shore[:2], tone, wide, joint="curve")
    draw.polygon(shore, LAND)
    regions = json.loads((ROOT / "data/restaurant/cellar.json").read_text(encoding="utf-8"))["regions"]
    tints = Image.new("RGBA", (BIG, BIG))
    wash = ImageDraw.Draw(tints)
    colors = [(150, 160, 70), (190, 160, 60), (150, 40, 50), (200, 140, 40), (110, 30, 50), (120, 40, 90), (220, 130, 110), (170, 60, 40)]
    for region, color in zip(regions, colors):
        x, y = region["at"][0] * BIG, region["at"][1] * BIG
        blob = [(x + math.cos(a) * r * 1.25, y + math.sin(a) * r) for a, r in ((k * math.pi / 5, random.uniform(80, 112)) for k in range(10))]
        blob = curve(blob, True)
        wash.polygon(blob, (*color, 150))
        wash.line(blob + blob[:2], (*color, 255), 6)
    land = Image.new("L", (BIG, BIG))
    ImageDraw.Draw(land).polygon(shore, 255)
    alpha = ImageChops.multiply(tints.getchannel("A"), land) # Vines stop at the sea.
    picture.paste(tints.convert("RGB"), mask=alpha)
    for river in RIVERS:
        draw.line(curve([place(*p) for p in river], False), PEACOCK, 7, joint="curve")
    draw.line(shore + shore[:2], INK, 8, joint="curve")
    fonts = ROOT / "art/fonts"
    name = ImageFont.truetype(str(fonts / "serif_bold.ttf"), 62)
    for region in regions:
        x, y = region["at"][0] * BIG, region["at"][1] * BIG
        draw.text((x, y + 74), region["name"], INK, name, anchor="mm", stroke_width=7, stroke_fill=LAND)
        draw.ellipse((x - 13, y - 13, x + 13, y + 13), INK)
    x, y = place(2.35, 48.86)
    draw.regular_polygon((x, y, 20), 5, fill=GILT, outline=INK)
    draw.text((x, y - 46), "Paris", INK, ImageFont.truetype(str(fonts / "serif_italic.ttf"), 50), anchor="mm")
    draw.text((330, 1800), "France", INK, ImageFont.truetype(str(fonts / "script.ttf"), 190), anchor="mm")
    draw.text((330, 1920), "and where they were born", INK, ImageFont.truetype(str(fonts / "serif_italic.ttf"), 46), anchor="mm")
    for gap, wide in ((34, 12), (58, 4)):
        draw.rectangle((gap, gap, BIG - gap, BIG - gap), outline=GILT, width=wide)
    grain = Image.effect_noise((BIG, BIG), 26).filter(ImageFilter.GaussianBlur(2)).convert("RGB")
    picture = Image.blend(picture, grain, 0.09).resize((SIZE, SIZE), Image.LANCZOS)
    out = ROOT / "art/textures/rest_cellar"
    out.mkdir(parents=True, exist_ok=True)
    picture.save(out / "map.jpg", quality=88)


if __name__ == "__main__":
    main()
