#!/usr/bin/env python3
"""Draws what is painted on the basketball court besides lines: the club's badge and its
name. The lines are in game/props/gym/court_floor.gdshader.

  python3 tools/assets/gym_court_paint.py
  python3 tools/assets/compress.py art/textures/gym_court
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

R = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R / "tools/gym"))
import figures as fig  # noqa: E402

OUT = R / "art/textures/gym_court"
SIZE, OVER = 1024, 4

big = SIZE * OVER
badge = Image.new("RGB", (big, big), fig.INK)
draw = ImageDraw.Draw(badge)
for color, shape in fig.badge():
    draw.polygon([((1 + x) * big / 2, (1 - y) * big / 2) for x, y in shape], fill=color)
badge.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / "court_badge.png")

# White is paint. The picture is six times as wide as it is tall.
name = Image.new("L", (1536 * 2, 256 * 2), 0)
face = ImageFont.truetype(str(R / "art/fonts/round.ttf"), 430)
box = face.getbbox("LAPWING")
letters = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
ImageDraw.Draw(letters).text((-box[0], -box[1]), "LAPWING", font=face, fill=255)
tall = 440
letters = letters.resize((2900, tall), Image.LANCZOS) # A little wide, as floor letters are.
name.paste(letters, ((name.width - 2900) // 2, (name.height - tall) // 2))
name.resize((1536, 256), Image.LANCZOS).convert("RGB").save(OUT / "court_name.png")
