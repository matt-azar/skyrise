#!/usr/bin/env python3
"""Draws the words over the gate of B10 as depth: white is the face of the stone, black the bottom of a letter.
art/pictures/finale/b10_words.png, shown by game/props/finale/inferno/b10_words.gdshader."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SIZE = (2816, 1280) # For 9.9 by 4.5 m.

lines = [line.strip("“”") for line in json.loads((ROOT / "data/finale/poem.json").read_text())["inferno"][2][:9]]
font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), 98)
image = Image.new("L", SIZE, 0)
draw = ImageDraw.Draw(image)
for i, line in enumerate(lines):
    text, gap = line.upper(), 3.5
    wide = sum(draw.textlength(c, font=font) + gap for c in text) - gap
    x, y = (SIZE[0] - wide) / 2, 62 + i * 133
    for c in text:
        draw.text((x, y), c, font=font, fill=255, stroke_width=1, stroke_fill=255)
        x += draw.textlength(c, font=font) + gap
letters = np.asarray(image) > 110
# Cut with a chisel: the middle of a stroke is the deepest.
deep = np.clip(distance_transform_edt(letters) / 11, 0, 1) ** 0.8
worn = gaussian_filter(np.random.default_rng(3).normal(0, 1, letters.shape), 14)
worn = np.clip(worn / worn.std() * 0.5 - 0.7, 0, 1)
depth = gaussian_filter(1 - deep * (1 - 0.45 * worn), 0.9)
path = ROOT / "art/pictures/finale/b10_words.png"
path.parent.mkdir(parents=True, exist_ok=True)
Image.fromarray((depth * 255).astype(np.uint8)).quantize(32).convert("L").save(path, optimize=True)
print(path, path.stat().st_size // 1024, "KB")
