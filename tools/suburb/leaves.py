#!/usr/bin/env python3
"""Draws the leaves of floor `suburb`'s trees and hedges: one sheet, all cut from the same shape."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "art/textures/suburb_leaves"
OUT.mkdir(parents=True, exist_ok=True)
dice = np.random.default_rng(5)
S = 1024
sheet = Image.new("RGBA", (S, S), (70, 110, 50, 0))
draw = ImageDraw.Draw(sheet)
for i in range(210):
    a, r = dice.uniform(0, math.tau), 0.42 * S * dice.uniform(0, 1) ** 0.6
    x, y = S / 2 + r * math.cos(a), S / 2 + r * math.sin(a)
    turn, long, wide = a + dice.normal(0, 0.8), dice.uniform(48, 74), dice.uniform(17, 24)
    light = 0.62 + 0.5 * i / 210 + dice.uniform(-0.08, 0.08)
    tone = tuple(int(min(255, c * light)) for c in (104, 152, 66)) + (255,)
    def at(u, v): return (x + u * math.cos(turn) - v * math.sin(turn), y + u * math.sin(turn) + v * math.cos(turn))
    draw.polygon([at(long * (t - 0.5), wide * math.sin(math.pi * t) ** 0.8) for t in np.linspace(0, 1, 9)] + [at(long * (t - 0.5), -wide * math.sin(math.pi * t) ** 0.8) for t in np.linspace(1, 0, 9)], fill=tone)
    draw.line([at(-long * 0.45, 0), at(long * 0.45, 0)], fill=tuple(int(c * 1.18) if c < 215 else c for c in tone[:3]) + (255,), width=4)
sheet.resize((512, 512), Image.LANCZOS).save(OUT / "leaves.webp", quality=90, exact=True)
