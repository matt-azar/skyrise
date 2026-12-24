#!/usr/bin/env python3
"""Draws the switch room's wiring chart and its warning sign.

  python3 tools/security/switch_art.py    Write art/textures/security/switch_*.png
"""
import math

from PIL import Image, ImageDraw

from tapes_art import AMBER, CREAM, DARK, GREEN, OUT, center, font


def switch_chart():
    w, h = 1100, 800
    im = Image.new("RGB", (w, h), "#24505a")
    d = ImageDraw.Draw(im)
    for x in range(0, w, 40):
        d.line((x, 0, x, h), "#2b5a65")
    for y in range(0, h, 40):
        d.line((0, y, w, y), "#2b5a65")
    d.rectangle((20, 20, w - 20, h - 20), outline=CREAM, width=3)
    d.text((48, 40), "CAMERA LINES, ALL TIERS", CREAM, font("sign", 46))
    d.text((48, 96), "Building Security  /  Sheet 1 of 1  (see sheet 2)", CREAM, font("typed", 22))
    cx, cy = 560, 450
    for n, r in enumerate((90, 160, 230, 300)):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=CREAM, width=3)
        d.text((cx + 4, cy - r + 4), f"T{n + 1}", CREAM, font("sign", 22))
    for i in range(24):
        a = math.tau * i / 24
        d.line((cx + 90 * math.cos(a), cy + 90 * math.sin(a), cx + 300 * math.cos(a), cy + 300 * math.sin(a)), "#7fa9ae", 2)
    # One circle more than there are tiers, in pencil.
    for i in range(0, 360, 6):
        d.arc((cx - 336, cy - 336, cx + 336, cy + 336), i, i + 3, "#e0a040", 2)
    d.text((cx + 248, cy - 262), "T5 ?", AMBER, font("hand", 40))
    d.ellipse((cx - 40, cy - 40, cx + 40, cy + 40), "#24505a", CREAM, 3)
    d.text((cx, cy), "EYE", CREAM, font("sign", 26), anchor="mm")
    x, y = 960, 700
    d.line((cx + 212, cy + 212, x - 60, y), CREAM, 5)
    d.rectangle((x - 60, y - 34, x + 80, y + 34), "#24505a", AMBER, 4)
    d.text((x + 10, y), "YOU", AMBER, font("sign", 34), anchor="mm")
    for i, words in enumerate(("Line in, above.", "Cell, below.", "Same name,", "green lamp.")):
        d.text((48, 610 + i * 34), words, CREAM, font("typed", 26))
    im.save(OUT / "switch_chart.png")


def switch_warning():
    w, h = 420, 560
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, w, 130), "#8c2f22")
    center(d, 68, "CAUTION", "sign", 86, CREAM, w)
    center(d, 200, "THESE WIRES", "sign", 52, DARK, w)
    center(d, 262, "ARE LISTENING.", "sign", 52, DARK, w)
    d.line((50, 312, w - 50, 312), GREEN, 5)
    center(d, 360, "Speak clearly", "serif", 40, DARK, w)
    center(d, 408, "or not at all.", "serif", 40, DARK, w)
    center(d, 506, "BUILDING SECURITY", "sign", 26, GREEN, w)
    im.save(OUT / "switch_warning.png")


if __name__ == "__main__":
    switch_chart()
    switch_warning()
