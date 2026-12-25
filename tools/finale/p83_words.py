#!/usr/bin/env python3
"""Sets the lines of the poem that are cut into the cornice of 83, white on black, into art/textures/finale_p83/words_*.png."""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent / "land"))
from p83 import WORDS_AT

TALL, DOTS = 0.58, 220 # Of the band in meters, and dots in each meter.

if __name__ == "__main__":
    poem = json.loads((ROOT / "data/finale/poem.json").read_text())["purgatorio"]
    for old in (ROOT / "art/textures/finale_p83").glob("words_*.png"):
        old.unlink()
    for canto, line, _ in WORDS_AT:
        text = poem[canto - 1][line - 1]
        font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), int(TALL * DOTS * 0.80))
        spread = int(font.size * 0.05)
        wide = sum(int(font.getlength(c)) + spread for c in text) + 40
        wide += -wide % 4
        picture = Image.new("L", (wide, int(TALL * DOTS) // 4 * 4), 0)
        draw, x = ImageDraw.Draw(picture), 20
        for i, c in enumerate(text):
            draw.text((x, picture.height * 0.74), c, 255, font, anchor="ls", stroke_width=1, stroke_fill=255)
            x += int(font.getlength(text[i:i + 2]) - font.getlength(text[i + 1:i + 2])) + spread if i + 1 < len(text) else 0
        picture.save(ROOT / f"art/textures/finale_p83/words_{canto}_{line}.png", optimize=True)
        print(canto, line, round(wide / DOTS, 1), "m", round(wide / DOTS / 32.19 * 57.3, 1), "degrees", text)
