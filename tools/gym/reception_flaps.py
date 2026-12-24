#!/usr/bin/env python3
"""Draws the letters of the record board's flaps: art/textures/gym_reception/flaps.png.

Eight columns and six rows of 64 x 96, in the order of LETTERS in reception_board.gd.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LETTERS = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:-'/&"
W, H, BIG = 64, 96, 4

sheet = Image.new("L", (W * 8, H * 6), 0)
font = ImageFont.truetype(str(ROOT / "art/fonts/bold.ttf"), 92 * BIG)
for i, letter in enumerate(LETTERS):
    cell = Image.new("L", (W * BIG, H * BIG), 0)
    draw = ImageDraw.Draw(cell)
    wide = draw.textlength(letter, font=font)
    draw.text((W * BIG / 2, 80 * BIG), letter, font=font, fill=255, anchor="ms")
    if wide > (W - 8) * BIG: # Squeeze W and M
        slim = cell.crop((int(W * BIG / 2 - wide / 2), 0, int(W * BIG / 2 + wide / 2), H * BIG)) if wide <= W * BIG else None
        if slim is None:
            full = Image.new("L", (int(wide) + 8, H * BIG), 0)
            ImageDraw.Draw(full).text((wide / 2 + 4, 80 * BIG), letter, font=font, fill=255, anchor="ms")
            slim = full
        cell = Image.new("L", (W * BIG, H * BIG), 0)
        cell.paste(slim.resize(((W - 8) * BIG, H * BIG), Image.LANCZOS), (4 * BIG, 0))
    sheet.paste(cell.resize((W, H), Image.LANCZOS), (i % 8 * W, i // 8 * H))
out = ROOT / "art/textures/gym_reception"
out.mkdir(parents=True, exist_ok=True)
sheet.convert("RGB").save(out / "flaps.png")
