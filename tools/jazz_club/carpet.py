#!/usr/bin/env python3
"""Draws the club's carpet: copper and coral fans on midnight blue, 1.25 m to a repeat.

  python3 tools/jazz_club/carpet.py && tools/assets/compress.py art/textures/jazz_carpet
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIDE, BIG = 1024, 2048
OUT = Path(__file__).resolve().parents[2] / "art/textures/jazz_carpet/color.jpg"
NIGHT, INK, COPPER, CORAL, CREAM = (24, 31, 62), (15, 19, 40), (142, 84, 54), (168, 78, 62), (176, 156, 122)


def fan(draw, x, y, r):
    """One scale of the pattern. Later rows cover the feet of the earlier ones."""
    for size, paint in ((1.0, COPPER), (0.965, NIGHT), (0.80, INK), (0.77, NIGHT), (0.40, CORAL), (0.365, INK), (0.13, CREAM)):
        draw.ellipse([x - r * size, y - r * size, x + r * size, y + r * size], fill=paint)
        if size == 0.965:
            for i in range(-4, 5):
                a = i * 0.32
                draw.line([x + np.sin(a) * r * 0.42, y - np.cos(a) * r * 0.42, x + np.sin(a) * r * 0.94, y - np.cos(a) * r * 0.94], fill=COPPER, width=9)


def main():
    picture = Image.new("RGB", (BIG, BIG), NIGHT)
    draw = ImageDraw.Draw(picture)
    r = BIG / 4
    for row in range(-1, 11):
        for column in range(-1, 6):
            fan(draw, column * 2 * r + (r if row % 2 else 0), row * r / 2 + r / 2, r)
    picture = picture.resize((SIDE, SIDE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7))
    pile = np.random.default_rng(44).normal(0, 1, (SIDE, SIDE, 1)) * 7
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(np.asarray(picture, float) + pile, 0, 255).astype(np.uint8)).save(OUT, quality=88)


main()
