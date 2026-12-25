#!/usr/bin/env python3
"""Draws the laboratory's cultures: a sheet of four by four dishes, white where something
grows and soft at the edges, for lab_culture.gdshader. Six are used.

  tools/hospital/lab_cultures.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
CELL = 256
BIG = CELL * 4
dice = np.random.default_rng(39)


def blank():
    image = Image.new("L", (BIG, BIG), 0)
    return image, ImageDraw.Draw(image)


def dot(pen, x, y, r, fill=255):
    if math.hypot(x - .5, y - .5) + r < .46:
        pen.ellipse([(x - r) * BIG, (y - r) * BIG, (x + r) * BIG, (y + r) * BIG], fill=fill)


def streaks(size, spread):
    """A zigzag with a wire loop, drawn out from thick growth into single colonies."""
    image, pen = blank()
    for part, (way, turns, high, deep, many) in enumerate(((.3, 9, .17, .1, 700), (1.5, 7, .2, .13, 260), (2.7, 6, .22, .17, 90), (4.1, 5, .2, .26, 30))):
        for _ in range(many):
            along = dice.uniform(0, 1)
            x = (abs((along * turns) % 2 - 1) - .5) * 2 * high * (1 - .25 * along) + dice.normal(0, .002)
            y = -.37 + along * deep + (x / high) ** 2 * .05 + dice.normal(0, .002)
            dot(pen, .5 + x * math.cos(way) - y * math.sin(way), .5 + x * math.sin(way) + y * math.cos(way), size * dice.uniform(.6, 1) * (1 + spread * part))
    return image


def scattered(many, low, high):
    image, pen = blank()
    placed = []
    for _ in range(4000):
        x, y, r = dice.uniform(.08, .92), dice.uniform(.08, .92), dice.uniform(low, high)
        if len(placed) < many and all(math.hypot(x - a, y - b) > r + c + .006 for a, b, c in placed) and math.hypot(x - .5, y - .5) + r < .44:
            placed.append((x, y, r))
            dot(pen, x, y, r)
    return image


def branching():
    """Threads that curl the same way from one middle."""
    image, pen = blank()

    def grow(x, y, way, left, wide):
        while left > 0:
            nx, ny = x + .01 * math.cos(way), y + .01 * math.sin(way)
            if math.hypot(nx - .5, ny - .5) > .42:
                return
            pen.line([x * BIG, y * BIG, nx * BIG, ny * BIG], fill=255, width=int(wide * BIG))
            x, y, way, left = nx, ny, way + .055 + dice.normal(0, .09), left - .01
            if dice.random() < .1 and wide > .006:
                grow(x, y, way + dice.uniform(-.8, .5), left * .7, wide * .78)
    for i in range(13):
        grow(.5, .5, i * math.tau / 13, .5, .013)
    dot(pen, .5, .5, .05)
    return image


def lawn():
    """Growth everywhere but round a disc of penicillin. Two other discs have no such zone."""
    image, pen = blank()
    dot(pen, .5, .5, .44)
    dot(pen, .36, .38, .15, 0)
    for x, y in ((.36, .38), (.69, .46), (.46, .72)):
        dot(pen, x, y, .045, 0)
        dot(pen, x, y, .034)
    return image


def soft(image, reach):
    """1 well inside, 0.55 at the edge, falling to 0 a little way out."""
    on = np.asarray(image.resize((CELL * 2, CELL * 2), Image.LANCZOS)) > 127
    away = distance_transform_edt(on) - distance_transform_edt(~on)
    value = gaussian_filter(np.where(away > 0, .62 + .38 * np.clip(away / reach, 0, 1), .62 * np.clip(1 + away / 7, 0, 1)), 1)
    return Image.fromarray((value * 255).astype(np.uint8)).resize((CELL, CELL), Image.LANCZOS)


out = Image.new("L", (BIG, BIG), 0)
for i, (image, reach) in enumerate(((streaks(.009, .3), 5), (scattered(38, .012, .03), 8), (scattered(5, .07, .13), 40), (branching(), 4), (streaks(.0055, .1), 3), (lawn(), 6))):
    out.paste(soft(image, reach), (i % 4 * CELL, i // 4 * CELL))
out.convert("RGB").save(ROOT / "art/textures/hospital_lab_cultures/shapes.png", optimize=True)
