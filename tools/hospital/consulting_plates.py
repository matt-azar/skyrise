#!/usr/bin/env python3
"""Paints the consulting room's color plates: tools/hospital/consulting_plates.py

Four round plates of dots on one sheet, art/textures/hospital_consulting/plates.webp:
an 8, a 39, an eye, and the same eye shut. The layout of the dots is our own.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
N, BIG = 512, 1024
FIGURE = ["#d9713c", "#e59a4a", "#c9502f", "#e8b06a", "#cf8245"]
GROUND = ["#7d8f86", "#a3ab8c", "#5f7f8c", "#c0bd9b", "#8aa0a4"]


def number(text, size):
    im = Image.new("L", (BIG, BIG))
    font = ImageFont.truetype(str(ROOT / "art/fonts/round.ttf"), size)
    ImageDraw.Draw(im).text((BIG / 2, BIG / 2), text, font=font, fill=255, anchor="mm", stroke_width=20, stroke_fill=255)
    return np.array(im) > 128


def eye(is_open):
    Y, X = np.mgrid[0:BIG, 0:BIG] / BIG - 0.5
    lid = 0.24 * (1 - (X / 0.36) ** 2)
    if is_open:
        rim = (np.abs(X) < 0.36) & (np.abs(np.abs(Y) - lid) < 0.044)
        iris = np.abs(np.hypot(X, Y) - 0.12) < 0.036
        return rim | iris | (np.hypot(X, Y) < 0.045)
    out = (np.abs(X) < 0.36) & (np.abs(Y - lid * 0.55) < 0.044)
    for x in (-0.26, -0.13, 0, 0.13, 0.26):  # Lashes
        y = 0.11 * (1 - (x / 0.36) ** 2)
        along = np.clip(((X - x) * x * 0.9 + (Y - y) * 0.12) / (x * x * 0.81 + 0.0144), 0, 1)
        out |= np.hypot(X - x - along * x * 0.45, Y - y - along * 0.13) < 0.03
    return out


def plate(shape, seed):
    rng = np.random.default_rng(seed)
    im = Image.new("RGB", (BIG, BIG), "#ece6d6")
    draw = ImageDraw.Draw(im)
    placed = np.zeros((0, 3))
    for r in [19] * 700 + [15] * 2500 + [11] * 8000 + [7] * 14000:
        a, d = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform()) * (BIG * 0.47 - r)
        x, y = BIG / 2 + d * np.cos(a), BIG / 2 + d * np.sin(a)
        if len(placed) and (np.hypot(placed[:, 0] - x, placed[:, 1] - y) < placed[:, 2] + r + 2).any():
            continue
        placed = np.vstack([placed, [x, y, r]])
        color = (FIGURE if shape[int(y), int(x)] else GROUND)[rng.integers(5)]
        r *= rng.uniform(0.88, 1)
        draw.ellipse([x - r, y - r, x + r, y + r], fill=color)
    return im.resize((N, N), Image.LANCZOS)


sheet = Image.new("RGB", (2 * N, 2 * N))
for i, (shape, seed) in enumerate(((number("8", 760), 3), (number("39", 640), 39), (eye(True), 5), (eye(False), 5))):
    sheet.paste(plate(shape, seed), (i % 2 * N, i // 2 * N))
out = ROOT / "art/textures/hospital_consulting"
out.mkdir(parents=True, exist_ok=True)
sheet.save(out / "plates.webp", quality=88)
