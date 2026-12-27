#!/usr/bin/env python3
"""Draws the colonel's rug, 2.5 by 1.9 m: stepped medallions in brick, sand and black, a little worn in the middle.

  python3 tools/secret_lab/colonel_rug.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "art/textures/lab_files"
W, H, KNOTS = 1024, 778, 250
rng = np.random.default_rng(47)
BRICK, SAND, DARK, OLIVE, CREAM = (np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) for c in ("6e3227", "a98a5a", "28211d", "54543c", "cdbb95"))

rows = round(KNOTS * H / W)
rug = np.zeros((rows, KNOTS, 3)) + BRICK
y, x = np.mgrid[0:rows, 0:KNOTS]
edge = np.minimum(np.minimum(x, KNOTS - 1 - x), np.minimum(y, rows - 1 - y))
along = np.where(np.minimum(x, KNOTS - 1 - x) < np.minimum(y, rows - 1 - y), np.abs(y - (rows - 1) / 2), np.abs(x - (KNOTS - 1) / 2))


def lay(where, color): rug[where] = color


u, v = np.abs(x - (KNOTS - 1) / 2), np.abs(y - (rows - 1) / 2)
# The field: small eight-sided flowers in rows
p, q = np.abs((u + 8) % 16 - 8), np.abs((v + 8) % 16 - 8)
flower = (p + q < 5) & (np.maximum(p, q) < 4)
lay(flower, DARK), lay(p + q < 3, SAND)
# Three stepped medallions
for middle, wide in ((0, 40), (62, 30)):
    a = np.abs(u - middle)
    step = (a // 3) * 3 + (v // 3) * 3 * .8
    for size, color in ((wide, DARK), (wide - 3, SAND), (wide - 6, OLIVE), (wide - 15, CREAM), (wide - 18, BRICK), (wide - 24, DARK), (wide - 27, SAND)):
        lay(step < size, color)
    hook = (np.abs(step - (wide - 10.5)) < 1.6) & ((a + v) % 6 < 3)
    lay(hook, CREAM)
# Corners
corner = ((KNOTS / 2 - 24 - u) // 3) * 3 + ((rows / 2 - 24 - v) // 3) * 3
inside = edge >= 24
for size, color in ((30, DARK), (27, SAND), (24, OLIVE), (12, DARK), (9, BRICK)):
    lay(inside & (corner < size), color)
# Borders, from the inside out
lay(edge < 24, SAND), lay(edge < 23, DARK), lay(edge < 21, CREAM)
wave = np.abs((along % 12) - 6)
lay((edge < 21) & (edge >= 17) & (edge - 17 < wave * .7), BRICK)
lay(edge < 17, DARK)
a, c = np.abs((along + 9) % 18 - 9), np.abs(edge - 11.5)
band = (edge < 17) & (edge >= 6)
lay(band & (a + c < 6), SAND), lay(band & (a + c < 4), BRICK), lay(band & (a + c < 2), CREAM)
lay(band & (np.abs(a - 9) + c < 2.5), OLIVE)
lay(edge < 6, CREAM), lay((edge < 5) & (edge >= 2) & (along % 6 < 3), BRICK), lay(edge < 2, DARK)

# Dye that took unevenly from row to row, then wool
rug *= 1 + .05 * gaussian_filter(rng.standard_normal(rows), 1.2)[:, None, None] + .05 * rng.standard_normal((rows, KNOTS, 1))
big = np.asarray(Image.fromarray(np.clip(rug, 0, 255).astype(np.uint8)).resize((W, H), Image.NEAREST), float)
big = gaussian_filter(big, (.9, .9, 0))
yy, xx = np.mgrid[0:H, 0:W]
knot = .5 + .5 * np.cos(yy * 2 * np.pi * rows / H) * .6 + .2 * np.cos(xx * 2 * np.pi * KNOTS / W)
big *= (.86 + .16 * knot)[..., None] * (1 + .05 * gaussian_filter(rng.standard_normal((H, W)), .7) / .3)[..., None]
worn = np.exp(-(((xx - W * .5) / (W * .3)) ** 2 + ((yy - H * .55) / (H * .25)) ** 2)) * np.clip(.5 + gaussian_filter(rng.standard_normal((H, W)), 30) * 40, 0, 1)
gray = big.mean(2, keepdims=True) * np.array([1.08, 1.0, .86])
big = big * (1 - .4 * worn[..., None]) + (gray * .8 + 25) * .4 * worn[..., None]
Image.fromarray(np.clip(big, 0, 255).astype(np.uint8)).save(OUT / "rug.jpg", quality=90)
