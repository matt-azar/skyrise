#!/usr/bin/env python3
"""Draws the metal of the rest stop's coin laundry into art/textures/reststop_laundry.

  python3 tools/reststop/laundry_art.py && tools/assets/compress.py art/textures/reststop_laundry
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/reststop_laundry"
OUT.mkdir(parents=True, exist_ok=True)
dice = np.random.default_rng(72)


def drum():
    """Rows of punched holes, 4 cm of drum."""
    big = 1024
    im = Image.new("L", (big, big), 205)
    d = ImageDraw.Draw(im)
    step = big // 4
    for row in range(-1, 9):
        for column in range(-1, 5):
            x, y, r = column * step + (row % 2) * step / 2 + step / 4, row * step / 2 + step / 4, step * .2
            d.ellipse([x - r * 1.22, y - r * 1.22, x + r * 1.22, y + r * 1.22], fill=170)
            d.ellipse([x - r * 1.1, y - r * .96, x + r * 1.1, y + r * 1.24], fill=245)
            d.ellipse([x - r, y - r, x + r, y + r], fill=22)
    im.resize((256, 256), Image.LANCZOS).save(OUT / "drum.png")


def brushed():
    """Fine lines along the metal."""
    lines = dice.normal(0, 1, (256, 512))
    for by in (1, 2, 4, 8, 16, 32):
        lines = (lines + np.roll(lines, by, 1)) / 2
    lines /= lines.std()
    a = np.clip(226 + lines * 9, 0, 255).astype("uint8")
    Image.fromarray(a).filter(ImageFilter.GaussianBlur(.4)).save(OUT / "brushed.png")


drum()
brushed()
