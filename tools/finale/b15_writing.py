#!/usr/bin/env python3
"""Draws the writing on the tomb of B15 in white on black: art/pictures/finale/b15_writing.png."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIZE = (1792, 784) # For 3.1 by 1.4 m.

canto = json.loads((ROOT / "data/finale/poem.json").read_text())["inferno"][10]
first = next(i for i, line in enumerate(canto) if "Anastasius" in line)
text = " ".join(canto[first:first + 2]).split("“")[1].rstrip("”")
words, rows = text.upper().split(), ["", "", "", ""]
for i, count in enumerate((2, 2, 5, 3)):
    rows[i], words = " ".join(words[:count]), words[count:]
image = Image.new("L", SIZE, 0)
draw = ImageDraw.Draw(image)
for row, high, y in zip(rows, (168, 128, 104, 104), (50, 250, 430, 580)):
    font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), high)
    gap = high * 0.06
    wide = sum(draw.textlength(c, font=font) + gap for c in row) - gap
    x = (SIZE[0] - wide) / 2
    for c in row:
        draw.text((x, y), c, font=font, fill=255, stroke_width=2, stroke_fill=255)
        x += draw.textlength(c, font=font) + gap
path = ROOT / "art/pictures/finale/b15_writing.png"
image.quantize(16).convert("L").save(path, optimize=True)
print(rows, path.stat().st_size // 1024, "KB")
