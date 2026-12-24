#!/usr/bin/env python3
"""Draws the watch room's calendar and poster.

  python3 tools/security/watch_art.py    Write art/textures/security/watch_*.png
"""
import math
import random

from PIL import Image, ImageDraw

from tapes_art import AMBER, CREAM, DARK, GREEN, OUT, center, font


def watch_calendar():
    w, h = 420, 560
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w, 190), DARK)
    for i in range(16):
        d.rectangle((i * 28 + 2, 190 - 30 - (i * 53 % 90), i * 28 + 26, 190), GREEN)
    d.ellipse((300, 26, 350, 76), AMBER)
    d.ellipse((316, 20, 362, 66), DARK)
    d.rectangle((122, 128, 130, 138), AMBER)
    center(d, 218, "NOVEMBER 1974", "sign", 34, "#7a2a22", w)
    dice = random.Random(3)
    for n in range(32):  # One more than anybody ordered.
        x, y = 34 + n % 7 * 54, 250 + n // 7 * 56
        d.rectangle((x, y, x + 50, y + 52), outline="#8a7a6a", width=1)
        d.text((x + 6, y + 3), str(n + 1), "#7a2a22" if n == 31 else DARK, font("sign", 22))
        if n < 14:
            d.line((x + 8, y + 10 + dice.random() * 6, x + 42, y + 44), "#33506b", 3)
        if n == 31:
            d.text((x + 8, y + 26), "off", "#33506b", font("hand", 26))
    im.save(OUT / "watch_calendar.png")


def watch_poster():
    w, h = 600, 840
    im = Image.new("RGB", (w, h), DARK)
    d = ImageDraw.Draw(im)
    cx, cy = 300, 330
    for r, c in ((230, "#22403a"), (205, CREAM), (30, DARK)):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), c)
    for n in range(1, 13):
        a = math.tau * n / 12 - math.pi / 2
        d.text((cx + 172 * math.cos(a), cy + 172 * math.sin(a)), str(n), DARK, font("sign", 42), anchor="mm")
    for turn in range(16):
        for key in range(6):
            minutes = 22 * 60 + turn * 30 + 2 + key * 4
            if 189 <= minutes % 1440 < 226:
                continue
            a = math.tau * minutes / 720 - math.pi / 2
            r = 60 + key * 15
            d.ellipse((cx + r * math.cos(a) - 3, cy + r * math.sin(a) - 3, cx + r * math.cos(a) + 3, cy + r * math.sin(a) + 3), "#33506b")
    center(d, 640, "SIX KEYS.", "sign", 84, AMBER, w)
    center(d, 712, "ONE ROUND.", "sign", 84, AMBER, w)
    center(d, 782, "THE BUILDING SLEEPS BETTER.", "sign", 32, CREAM, w)
    im.save(OUT / "watch_poster.png")


if __name__ == "__main__":
    watch_calendar()
    watch_poster()
