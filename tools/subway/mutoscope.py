#!/usr/bin/env python3
"""Draws the cards of the mutoscope at Harbor End into art/textures/subway_mutoscope.webp."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

R = Path(__file__).resolve().parents[2]
W, H, COUNT = 320, 240, 40
dice = np.random.default_rng(12)


def figure(d, x, foot, tall, face, tone):
    """Someone in a long coat and a hat. With no face, seen from behind or too far off."""
    w = tall * 0.2
    d.polygon([(x - w * 0.6, foot - tall * 0.78), (x + w * 0.6, foot - tall * 0.78), (x + w, foot), (x - w, foot)], fill=tone)
    d.ellipse([x - w * 0.5, foot - tall, x + w * 0.5, foot - tall * 0.8], fill=tone + (30 if face else 6))
    d.ellipse([x - w * 0.95, foot - tall * 0.965, x + w * 0.95, foot - tall * 0.92], fill=tone - 6)
    d.rectangle([x - w * 0.5, foot - tall * 1.07, x + w * 0.5, foot - tall * 0.94], fill=tone - 6)


def frame(i):
    im = Image.new("L", (W, H), 60)
    d = ImageDraw.Draw(im)
    vx, vy = 150, 104 # Where everything runs to.
    if i < COUNT - 1:
        d.rectangle([0, 0, W, vy], fill=84)
        for k in range(9):
            s_ = 1.6 ** k * 7
            d.arc([vx - s_ * 1.5, vy - s_ * 1.1, vx + s_ * 1.5, vy + s_ * 1.1], 180, 360, fill=60 + k * 8, width=max(1, int(s_ / 16)))
        d.polygon([(vx, vy), (W, H * 0.72), (W, H), (vx + 6, H)], fill=128) # Platform.
        d.polygon([(vx, vy), (vx + 6, H), (0, H), (0, H * 0.72)], fill=36)
        for k in (0.24, 0.62):
            d.line([(vx, vy), (W * k * 0.7 - 20, H)], fill=120, width=2)
        t = min(1, i / 24)
        near = 0.05 + 0.95 * t ** 2.4 # The car.
        w, h = 180 * near, 190 * near
        cx = vx - 128 * near
        d.rectangle([cx - w / 2, vy + 34 * near - h * 0.62, cx + w / 2, vy + 34 * near + h * 0.38], fill=26)
        d.rectangle([cx - w * 0.42, vy + 34 * near - h * 0.5, cx + w * 0.42, vy + 34 * near - h * 0.16], fill=170)
        for k in (-1, 1):
            r = 9 * near + 1
            d.ellipse([cx + k * w * 0.4 - r, vy + 34 * near - h * 0.62 - r, cx + k * w * 0.4 + r, vy + 34 * near - h * 0.62 + r], fill=250)
        for x, foot, tall in ((236, 150, 42), (262, 164, 56), (204, 134, 28)):
            figure(d, x, foot, tall, False, 34)
        walk = max(0.0, (i - 12) / 26)
        tall = 46 + 300 * walk ** 2.2
        figure(d, 226 - 40 * walk + 3 * math.sin(i * 1.1), 154 + 210 * walk ** 1.9, tall, False, 20)
    else: # Someone bent over a machine, from behind.
        d.rectangle([0, 0, W, H], fill=74)
        d.rectangle([0, 176, W, H], fill=110)
        d.ellipse([118, 60, 214, 156], fill=112)
        d.rectangle([140, 96, 200, 200], fill=40)
        d.ellipse([136, 70, 204, 122], fill=48)
        figure(d, 160, 214, 150, False, 18)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.9))).astype(float)
    y, x = np.mgrid[0:H, 0:W]
    a *= 1.05 - 0.55 * ((x / W - 0.5) ** 2 + (y / H - 0.5) ** 2) * 2.4
    a = a * (1 + dice.normal(0, 0.03)) + dice.normal(0, 7, (H, W))
    for _ in range(3):
        a[:, int(dice.integers(0, W))] += 26
    a = np.clip(a, 0, 255)[..., None] / 255
    return Image.fromarray(np.clip(255 * a ** 0.85 * np.array([1.0, 0.86, 0.64]), 0, 255).astype(np.uint8))


sheet = Image.new("RGB", (W * 8, H * 5))
for i in range(COUNT):
    sheet.paste(frame(i), (i % 8 * W, i // 8 * H))
sheet.save(R / "art/textures/subway_mutoscope.webp", quality=74, method=6)
sheet.resize((1280, 600)).save("/tmp/t.png")
