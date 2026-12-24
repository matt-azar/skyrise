#!/usr/bin/env python3
"""Draws the camp's painted things into art/textures/rome_camp/: the shields and the map.

  tools/rome/camp_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures" / "rome_camp"
OUT.mkdir(parents=True, exist_ok=True)
dice = np.random.default_rng(42)
font = lambda size, name="serif_bold": ImageFont.truetype(str(ROOT / "art/fonts" / f"{name}.ttf"), size)


def cloudy(w, h, size):
    x = gaussian_filter(dice.normal(0, 1, (h, w)), size, mode="wrap")
    return x / np.abs(x).max()


def shield():
    w, h, k = 512, 816, 2
    im = Image.new("RGB", (w * k, h * k), (92, 16, 18))
    d = ImageDraw.Draw(im)
    gold, dark = (176, 128, 52), (38, 12, 12)
    cx, cy = w * k // 2, h * k // 2
    # Wings and thunderbolts, all from one quarter turned over.
    for sx in (-1, 1):
        for sy in (-1, 1):
            p = lambda x, y: (cx + sx * x * k, cy + sy * y * k)
            for i in range(7): # Feathers
                a0, a1 = 62 + i * 21, 62 + i * 21 + 17
                far = 215 - i * 13
                d.polygon([p(26 + i * 6, a0), p(far, a0 + 28), p(far - 10, a1 + 30), p(26 + i * 6, a1)], fill=gold)
            d.polygon([p(4, 78), p(17, 82), p(17, 250), p(4, 250)], fill=gold)
            d.polygon([p(0, 250), p(30, 250), p(8, 305), p(26, 305), p(0, 372)], fill=gold)
            d.polygon([p(92, 4), p(92, 12), p(150, 12), p(142, 26), p(214, 4)], fill=gold)
    d.ellipse([cx - 78 * k, cy - 78 * k, cx + 78 * k, cy + 78 * k], fill=(58, 46, 34), outline=gold, width=5 * k)
    for inset, color, width in ((0, (70, 56, 38), 16), (16, dark, 4), (30, gold, 4)):
        d.rectangle([inset * k, inset * k, w * k - inset * k - 1, h * k - inset * k - 1], outline=color, width=width * k)
    x = np.asarray(im.resize((w, h), Image.LANCZOS), float)
    worn = np.clip((cloudy(w, h, 9) + cloudy(w, h, 2.0) * 0.8 - 0.42) * 5, 0, 1)[..., None]
    x = x * (1 - worn * 0.75) + np.array((64, 44, 30)) * worn * 0.75
    x *= 0.86 + 0.2 * cloudy(w, h, 40)[..., None]
    scratched = Image.new("L", (w, h))
    d = ImageDraw.Draw(scratched)
    for _ in range(46):
        a, b = dice.uniform(0, w), dice.uniform(0, h)
        t, l = dice.uniform(0.3, 1.2), dice.uniform(20, 120)
        d.line([a, b, a + np.cos(t) * l, b + np.sin(t) * l], fill=int(dice.uniform(60, 170)), width=1)
    x += np.asarray(scratched, float)[..., None] * 0.22
    x *= (1 - 0.45 * np.clip((np.arange(h) / h - 0.8) * 5, 0, 1))[:, None, None] # Mud
    Image.fromarray(np.clip(x, 0, 255).astype("uint8")).save(OUT / "shield.webp", quality=88)


# Longitude and latitude, roughly, as whoever drew this had it from a sailor.
EUROPE = [(21, 36), (22.9, 36.6), (23.1, 37.4), (23.0, 37.9), (23.7, 37.9), (24.05, 37.65), (24.0, 38.2), (23.3, 38.65), (22.7, 38.85), (23.05, 38.95), (23.3, 39.15), (23.0, 39.35), (22.85, 39.65), (22.6, 40.05), (22.65, 40.45), (22.92, 40.62), (22.95, 40.35), (23.35, 40.22), (23.38, 39.95), (23.75, 39.93),
          (23.48, 40.2), (23.72, 40.22), (24.0, 39.95), (23.86, 40.28), (24.35, 40.14), (23.95, 40.4), (23.75, 40.62), (23.9, 40.78), (24.4, 40.93), (24.8, 40.85), (25.2, 40.95), (25.9, 40.85), (26.05, 40.72), (26.75, 40.62), (26.2, 40.06), (26.72, 40.42), (27.3, 40.66), (27.5, 40.96), (28.9, 41.03), (31, 41.2), (31, 43), (21, 43)]
ASIA = [(31, 40.8), (29.0, 40.72), (28.9, 40.42), (27.9, 40.42), (27.3, 40.34), (26.75, 40.32), (26.42, 40.12), (26.15, 39.98), (26.12, 39.5), (26.9, 39.55), (26.65, 39.2), (26.9, 38.95), (26.75, 38.66), (27.14, 38.45), (26.7, 38.42), (26.4, 38.66), (26.25, 38.25), (26.8, 38.13), (27.25, 37.95), (27.0, 37.66), (27.3, 37.35), (27.3, 36), (31, 36)]
ISLES = [((24.7, 40.7), 0.2, 0.15), ((25.25, 39.9), 0.27, 0.17), ((26.25, 39.2), 0.36, 0.2), ((26.05, 38.4), 0.14, 0.27), ((25.6, 40.46), 0.13, 0.08), ((24.55, 38.85), 0.12, 0.09), ((24.95, 37.8), 0.12, 0.09), ((25.5, 37.1), 0.13, 0.12), ((26.8, 37.75), 0.2, 0.08), ((23.75, 38.65), 0.0, 0.0)]
EUBOEA = [(23.0, 38.95), (23.35, 39.0), (24.0, 38.65), (24.6, 38.1), (24.4, 38.05), (23.7, 38.45), (23.2, 38.8)]
W, H, K = 1024, 704, 2
WEST, EAST, SOUTH, NORTH = 22.0, 29.6, 37.45, 41.6


def spot(lon, lat):
    return (lon - WEST) / (EAST - WEST) * W * K, (NORTH - lat) / (NORTH - SOUTH) * H * K


def ragged(points):
    """A coast with bays that nobody measured."""
    out = []
    for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
        long = np.hypot(bx - ax, by - ay)
        for t in np.arange(0, 1, 0.045 / max(long, 0.05)):
            j = 0.022 if 0 < t else 0
            out.append(spot(ax + (bx - ax) * t + dice.normal(0, j), ay + (by - ay) * t + dice.normal(0, j * 0.7)))
    return out


def chart():
    land = Image.new("L", (W * K, H * K))
    d = ImageDraw.Draw(land)
    for shape in (EUROPE, ASIA, EUBOEA):
        d.polygon(ragged(shape), fill=255)
    for (lon, lat), a, b in ISLES:
        if a:
            d.polygon([spot(lon + a * np.cos(t) * dice.uniform(0.85, 1.1), lat + b * np.sin(t) * dice.uniform(0.8, 1.1)) for t in np.linspace(0, 6.28, 26)], fill=255)
    land = land.filter(ImageFilter.GaussianBlur(3)).point(lambda q: 255 if q > 127 else 0)
    mask = np.asarray(land, float) / 255
    skin = np.array((196, 168, 120))[None, None] * (0.93 + 0.1 * cloudy(W, H, 50) + 0.05 * cloudy(W, H, 3))[..., None]
    page = Image.fromarray(np.clip(skin, 0, 255).astype("uint8")).resize((W * K, H * K), Image.BICUBIC)
    d = ImageDraw.Draw(page)
    ink, red = (52, 34, 22), (132, 36, 24)
    edge = np.asarray(land.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(5)))
    page.paste(ink, mask=Image.fromarray(edge))
    away = distance_transform_edt(1 - mask) / K # Coast lines, thinner farther out.
    for far, strong in ((7, 90), (14, 60), (22, 35)):
        page.paste(ink, mask=Image.fromarray(((np.abs(away - far) < 0.55) * strong).astype("uint8")))
    # Hills, where there is land and no word.
    towns = {"PHILIPPI": (24.28, 41.02, "up"), "NEAPOLIS": (24.42, 40.92, "right"), "AMPHIPOLIS": (23.86, 40.84, "left"), "THESSALONICA": (22.95, 40.66, "low"), "ABYDOS": (26.55, 40.17, "right"), "SARDIS": (28.04, 38.49, "right"), "SMYRNA": (27.17, 38.4, "low"), "ATHENAE": (23.73, 37.97, "left"), "PERGAMVM": (27.18, 39.13, "right")}
    words = [spot(a, b) for a, b, _ in towns.values()] + [spot(23.2, 41.32), spot(28.6, 39.4), spot(26.4, 41.3)]
    for _ in range(900):
        x, y = dice.uniform(20, W * K - 20), dice.uniform(30, H * K - 20)
        block = mask[int(max(y - 34, 0)):int(y + 10), int(max(x - 34, 0)):int(x + 34)]
        if block.min() < 1 or min(np.hypot((x - a) * 0.42, y - b) for a, b in words) < 58 or dice.random() < 0.35:
            continue
        s = dice.uniform(13, 24)
        d.line([x - s, y, x - s * 0.3, y - s * 1.1, x, y - s * 1.3, x + s * 0.4, y - s * 0.8, x + s, y], fill=ink, width=3)
        for i in range(4):
            d.line([x + s * (0.1 + i * 0.2), y - s * (1.0 - i * 0.24), x + s * (0.05 + i * 0.2), y - 2], fill=ink, width=2)
        words.append((x, y - 0.0)) if dice.random() < 0.5 else None
    # The road that Brutus wants to take.
    road = [(28.04, 38.49), (27.7, 38.8), (27.25, 39.13), (27.05, 39.5), (26.6, 39.75), (26.45, 40.1)]
    over = [(26.45, 40.3), (26.75, 40.55), (26.75, 40.85), (26.0, 41.02), (25.3, 41.12), (24.75, 41.05), (24.28, 41.02)]
    for way in (road, over):
        for (a, b), (c, e) in zip(way, way[1:]):
            n = max(int(np.hypot(c - a, e - b) / 0.055), 1)
            for i in range(n):
                p, q = spot(a + (c - a) * i / n, b + (e - b) * i / n), spot(a + (c - a) * (i + 0.55) / n, b + (e - b) * (i + 0.55) / n)
                d.line([*p, *q], fill=red, width=5)
    for name, (lon, lat, side) in towns.items():
        x, y = spot(lon, lat)
        big = name in ("PHILIPPI", "SARDIS")
        r = 15 if big else 9
        d.rectangle([x - r, y - r, x + r, y + r], fill=red if big else ink, outline=ink, width=3)
        f = font(56 if big else 34)
        wide = d.textlength(name, f)
        at = {"up": (x - wide / 2, y - 86), "right": (x + 26, y - (32 if big else 22)), "left": (x - wide - 20, y - 24), "low": (x - wide / 2, y + 14)}[side]
        d.text(at, name, red if big else ink, f)
    for name, lon, lat, size in (("MACEDONIA", 23.2, 41.42, 44), ("THRACIA", 26.4, 41.4, 44), ("ASIA", 28.7, 39.45, 74)):
        d.text(spot(lon, lat), name, ink, font(size), anchor="mm")
    x, y = spot(24.9, 39.3)
    d.text((x, y), "Mare Aegaeum", ink, font(46, "serif"), anchor="mm")
    d.rectangle([14, 14, W * K - 15, H * K - 15], outline=ink, width=4)
    d.rectangle([26, 26, W * K - 27, H * K - 27], outline=red, width=2)
    x = np.asarray(page.resize((W, H), Image.LANCZOS), float)
    y_, x_ = np.mgrid[0:H, 0:W]
    rim = np.minimum(np.minimum(x_, W - x_), np.minimum(y_, H - y_))
    x *= np.clip(0.55 + rim / 90 + 0.12 * cloudy(W, H, 14), 0.5, 1)[..., None]
    for a, b, r in ((760, 560, 46), (300, 330, 38)): # Somebody's cup.
        ring = np.abs(np.hypot(x_ - a, y_ - b) - r) < 3 + 1.6 * cloudy(W, H, 10)
        x[ring] *= 0.8
    Image.fromarray(np.clip(x, 0, 255).astype("uint8")).save(OUT / "map.webp", quality=90)
    # How deep the sea is: 0 on land and at the shore, 1 well out.
    deep = np.clip(away / 46 + 0.12 * cloudy(W * K, H * K, 24) * np.clip(away / 10, 0, 1), 0, 1) * (1 - mask)
    Image.fromarray((np.asarray(Image.fromarray(deep.astype("float32")).resize((W // 2, H // 2), Image.BILINEAR)) * 255).clip(0, 255).astype("uint8")).save(OUT / "sea.png")


shield()
chart()
