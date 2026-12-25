#!/usr/bin/env python3
"""Types the paper labels of the pharmacy's hundred and five drawers on one sheet.

  tools/hospital/pharmacy_labels.py

The names are in data/hospital/pharmacy.json. The sheet is 7 labels wide and 16 high,
in the order of the list, and game/props/hospital/pharmacy_drawers.gd reads it so.
"""
import json
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
WIDE, HIGH = 1024 / 7, 64
OUT = ROOT / "art/textures/hospital_pharmacy/drawers.png"


def main() -> None:
    dice = random.Random(1951)
    sheet = Image.new("RGB", (1024, 1024), "#e9dfc4")
    draw = ImageDraw.Draw(sheet)
    names = [d["name"].upper() for d in json.loads((ROOT / "data/hospital/pharmacy.json").read_text())["drawers"]]
    for n, name in enumerate(names):
        x, y = n % 7 * WIDE, n // 7 * HIGH
        tone = dice.randint(-7, 5)
        draw.rectangle([x, y, x + WIDE, y + HIGH], fill=(233 + tone, 223 + tone, 196 + tone))
        draw.rectangle([x + 5, y + 5, x + WIDE - 6, y + HIGH - 6], outline="#17307f", width=2)
        lines = [name]
        size = 25
        font = ImageFont.truetype(str(ROOT / "art/fonts/typed.ttf"), size)
        if font.getlength(name) > WIDE - 22 and " " in name:
            words = name.split(" ")
            cut = min(range(1, len(words)), key=lambda i: max(len(" ".join(words[:i])), len(" ".join(words[i:]))))
            lines = [" ".join(words[:cut]), " ".join(words[cut:])]
        while max(font.getlength(line) for line in lines) > WIDE - 20:
            size -= 1
            font = ImageFont.truetype(str(ROOT / "art/fonts/typed.ttf"), size)
        for i, line in enumerate(lines):
            draw.text((x + WIDE / 2 + dice.uniform(-2, 2), y + HIGH / 2 + (i - (len(lines) - 1) / 2) * size * 0.95 + 2), line, font=font, fill="#26241f", anchor="mm")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)


main()
