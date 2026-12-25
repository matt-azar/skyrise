#!/usr/bin/env python3
"""Draws the numbers on the keno board and on its balls. Needs Pillow.

  tools/casino/keno.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino_keno"


def numbers(name, cell, size, font, frame):
    """Eighty numbers in ten columns: the digits in red, the frames in green."""
    image = Image.new("RGB", (cell[0] * 10, cell[1] * 8))
    pen = ImageDraw.Draw(image)
    face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), size)
    for i in range(80):
        x, y = i % 10 * cell[0], i // 10 * cell[1]
        if frame:
            pen.rounded_rectangle([x + 5, y + 5, x + cell[0] - 6, y + cell[1] - 6], 12, outline=(0, 255, 0), width=frame)
        pen.text((x + cell[0] / 2, y + cell[1] / 2), str(i + 1), fill=(255, 0, 0), font=face, anchor="mm")
    OUT.mkdir(parents=True, exist_ok=True)
    image.save(OUT / f"{name}.png", optimize=True)


numbers("board", (192, 92), 76, "sign", 5)
numbers("balls", (128, 128), 84, "sign", 0)
