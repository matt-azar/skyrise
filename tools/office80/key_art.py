#!/usr/bin/env python3
"""Draws art/office80/key_legends.png, the words on the 1980s keys, and
art/office80/type_ball.png, the letters round a typewriter's type ball. Needs Pillow.

The order of KEYS must match LEGENDS in game/props/office80/keys.gd.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
CELL, COLUMNS, ROWS = 80, 10, 8
KEYS = ["1!", "2@", "3#", "4$", "5%", "6¢", "7&", "8*", "9(", "0)", "-_", "=+", "BACK", "TAB",
        *"QWERTYUIOP", "½¼", "¢°", "LOCK", *"ASDFGHJKL", ";:", "'\"", "RETURN", "SHIFT", *"ZXCVBNM", ",", ".", "/?", "CORR",
        *"0123456789", "00", "•", "+", "–", "×", "÷", "%", "=", "C", "T", "FEED", "START", "<", ">"]


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def legends():
    sheet = Image.new("L", (CELL * COLUMNS, CELL * ROWS), 0)
    draw = ImageDraw.Draw(sheet)
    for i, words in enumerate(KEYS):
        x, y = i % COLUMNS * CELL + CELL / 2, i // COLUMNS * CELL + CELL / 2
        if len(words) == 2 and words != "00":
            draw.text((x, y + 17), words[0], 255, font("sign", 40), anchor="mm")
            draw.text((x, y - 19), words[1], 255, font("sign", 36), anchor="mm")
        elif len(words) > 2:
            draw.text((x, y), words, 255, font("sign", 25), anchor="mm")
        else:
            draw.text((x, y), words, 255, font("sign", 50), anchor="mm")
    white = Image.new("L", sheet.size, 255)
    Image.merge("LA", (white, sheet)).save(ROOT / "art/office80/key_legends.png", optimize=True)


def type_ball():
    letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890-=;,./½!@#$%&*()_+:?\"'°¢"
    ball = Image.new("RGB", (704, 352), "#8f9094")
    draw = ImageDraw.Draw(ball)
    for i in range(88):
        one = Image.new("L", (32, 44), 0)
        ImageDraw.Draw(one).text((16, 24), letters[i % len(letters)], 255, font("typed", 30), anchor="mm")
        one = one.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        at = (i % 22 * 32, 78 + i // 22 * 50)
        ball.paste("#3c3d41", (at[0] + 1, at[1] + 1), one)
        ball.paste("#d8d9dc", at, one)
    draw.rectangle((0, 0, 704, 56), "#55565a")
    draw.rectangle((0, 300, 704, 352), "#6b6c70")
    ball.save(ROOT / "art/office80/type_ball.png", optimize=True)


legends()
type_ball()
print(len(KEYS), "keys")
