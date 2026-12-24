#!/usr/bin/env python3
"""Draws the tape archive's two posters.

  python3 tools/security/tapes_art.py    Write art/textures/security/tapes_*.png
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/security"
GREEN, CREAM, DARK, AMBER = "#3d6a5a", "#e6dfc6", "#17211e", "#e0a040"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def center(d, y, words, name, size, color, width):
    f = font(name, size)
    while d.textlength(words, f) > width * 0.9:
        size -= 1
        f = font(name, size)
    d.text((width / 2, y), words, color, f, anchor="mm")


def eye(d, x, y, w, color, pupil):
    h = w * 0.5
    top = [(x - w / 2 + w * i / 40, y - h / 2 * math.sin(math.pi * i / 40)) for i in range(41)]
    low = [(x + w / 2 - w * i / 40, y + h / 2 * math.sin(math.pi * i / 40)) for i in range(41)]
    d.polygon(top + low, color)
    r = h * 0.42
    d.ellipse((x - r, y - r, x + r, y + r), pupil)


def poster_looking():
    w, h = 720, 1000
    im = Image.new("RGB", (w, h), GREEN)
    d = ImageDraw.Draw(im)
    cx, cy = w / 2, 400
    for i in range(24):
        a = math.tau * i / 24
        b = a + math.tau / 48
        d.polygon([(cx, cy), (cx + 900 * math.cos(a), cy + 900 * math.sin(a)), (cx + 900 * math.cos(b), cy + 900 * math.sin(b))], "#47776a")
    d.ellipse((cx - 250, cy - 250, cx + 250, cy + 250), CREAM)
    # The building, with one lit window, inside the eye.
    eye(d, cx, cy, 440, DARK, AMBER)
    d.rectangle((cx - 22, cy - 34, cx + 22, cy + 44), DARK)
    for j in range(5):
        for i in range(3):
            d.rectangle((cx - 16 + i * 12, cy - 28 + j * 13, cx - 9 + i * 12, cy - 21 + j * 13), CREAM if (i, j) == (1, 1) else "#4c4632")
    d.rectangle((0, 730, w, h), DARK)
    center(d, 790, "SOMEBODY IS", "sign", 92, CREAM, w)
    center(d, 878, "LOOKING AFTER YOU.", "sign", 78, AMBER, w)
    center(d, 955, "BUILDING SECURITY", "sign", 30, "#8fa79a", w)
    im.save(OUT / "tapes_poster_looking.png")


def poster_thirty():
    w, h = 590, 800
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.rectangle((18, 18, w - 18, h - 18), outline=GREEN, width=8)
    center(d, 90, "TAPES ARE KEPT", "sign", 58, GREEN, w)
    center(d, 250, "30", "bold", 230, "#7a2a22", w)
    center(d, 390, "NIGHTS", "sign", 84, GREEN, w)
    for i in range(30):
        x, y = 88 + i % 10 * 46, 465 + i // 10 * 46
        d.ellipse((x - 15, y - 15, x + 15, y + 15), DARK, DARK, 3)
        d.ellipse((x - 5, y - 5, x + 5, y + 5), CREAM)
    center(d, 640, "After that they are erased", "serif", 34, DARK, w)
    center(d, 682, "and used again.", "serif", 34, DARK, w)
    center(d, 746, "BUILDING SECURITY", "sign", 26, GREEN, w)
    im.save(OUT / "tapes_poster_thirty.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for draw in (poster_looking, poster_thirty):
        draw()
