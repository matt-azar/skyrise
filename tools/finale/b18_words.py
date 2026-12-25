#!/usr/bin/env python3
"""Draws the last line of the Inferno, white on black, for the rock over the elevator of B18.
art/pictures/finale/b18_stars.png, shown by game/props/finale/inferno/b18_line.gd."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIZE = (2100, 312) # For 3.5 by 0.52 m.

line = json.loads((ROOT / "data/finale/poem.json").read_text())["inferno"][33][-1].rstrip(".")
words = line.split()
font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), 118)
image = Image.new("L", SIZE, 0)
draw = ImageDraw.Draw(image)
half = len(words) // 2
for i, row in enumerate((" ".join(words[:half]), " ".join(words[half:]) + ".")):
    text, gap = row.upper(), 9
    wide = sum(draw.textlength(c, font=font) + gap for c in text) - gap
    x = (SIZE[0] - wide) / 2
    for c in text:
        draw.text((x, 12 + i * 142), c, font=font, fill=255, stroke_width=2, stroke_fill=255)
        x += draw.textlength(c, font=font) + gap
image.save(ROOT / "art/pictures/finale/b18_stars.png", optimize=True)
