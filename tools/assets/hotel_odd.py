#!/usr/bin/env python3
"""Draws the pictures for rooms 2508 and 2513 into art/textures/hotel_odd/.

Needs numpy and Pillow. All of it is our own work.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[2] / "art/textures/hotel_odd"
dice = np.random.default_rng(25)


def save(name, picture, quality=86):
    OUT.mkdir(parents=True, exist_ok=True)
    if picture.mode == "RGBA":
        picture.save(OUT / f"{name}.png", optimize=True)
    else:
        picture.convert("RGB").save(OUT / f"{name}.jpg", quality=quality, optimize=True)


def noise(wide, tall, across, down):
    """Soft noise from 0 to 1 that repeats at the edges."""
    small = dice.random((down, across))
    small = np.vstack([small, small[:1]])
    small = np.hstack([small, small[:, :1]])
    ys, xs = np.linspace(0, down, tall, endpoint=False), np.linspace(0, across, wide, endpoint=False)
    yi, xi = ys.astype(int), xs.astype(int)
    fy, fx = (ys - yi)[:, None], (xs - xi)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a, b = small[yi][:, xi], small[yi][:, xi + 1]
    c, d = small[yi + 1][:, xi], small[yi + 1][:, xi + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def tint(shade, low, high):
    shade = np.clip(shade, 0, 1)[..., None]
    return Image.fromarray((np.array(low) * (1 - shade) + np.array(high) * shade).clip(0, 255).astype("uint8"))


def paneling():
    """One 1.22 m sheet of printed wood grain, with grooves at uneven steps."""
    n = 512
    shade = np.zeros((n, n))
    edges = [0, 58, 150, 196, 300, 352, 455, n]
    for a, b in zip(edges, edges[1:]):
        wide = b - a
        wander = noise(n, n, 2, 3)[:, :wide] * 5
        knot_x, knot_y = dice.uniform(0.2, 0.8) * wide, dice.uniform(0.1, 0.9) * n
        x, y = np.meshgrid(np.arange(wide), np.arange(n))
        far = np.hypot((x - knot_x) * 1.5, (y - knot_y) * 0.16)
        rings = np.sin(np.sqrt(far + 4) * 5.4 + wander) * 0.5 + 0.5
        fine = noise(n, n, 128, 6)[:, :wide]
        shade[:, a:b] = 0.36 + 0.26 * rings + 0.24 * fine + dice.uniform(-0.08, 0.08)
        shade[:, a:a + 3] = 0.02
        shade[:, a + 3:a + 5] += 0.2
    save("paneling", tint(shade, (46, 22, 10), (156, 92, 44)))


def bedspread():
    """Big overlapping daisies and circles in orange, brown and mustard."""
    n, k = 512, 2
    image = Image.new("RGB", (n * k, n * k), (198, 84, 22))
    pen = ImageDraw.Draw(image)
    def rounds(x, y, sizes):
        for dx in (-n, 0, n):
            for dy in (-n, 0, n):
                for r, color in sizes:
                    pen.ellipse([(x + dx - r) * k, (y + dy - r) * k, (x + dx + r) * k, (y + dy + r) * k], fill=color)
    def daisy(x, y, r, petal, heart):
        for dx in (-n, 0, n):
            for dy in (-n, 0, n):
                for i in range(8):
                    a = math.tau * i / 8
                    cx, cy, s = x + dx + math.cos(a) * r * 0.6, y + dy + math.sin(a) * r * 0.6, r * 0.33
                    pen.ellipse([(cx - s) * k, (cy - s) * k, (cx + s) * k, (cy + s) * k], fill=petal)
                s = r * 0.32
                pen.ellipse([(x + dx - s) * k, (y + dy - s) * k, (x + dx + s) * k, (y + dy + s) * k], fill=heart)
    for x, y in ((128, 128), (384, 384)):
        rounds(x, y, [(122, (84, 38, 16)), (106, (226, 142, 40)), (88, (84, 38, 16))])
        daisy(x, y, 80, (236, 206, 150), (206, 88, 22))
    for x, y in ((384, 128), (128, 384)):
        rounds(x, y, [(122, (232, 158, 52)), (102, (148, 62, 20)), (62, (232, 158, 52)), (42, (84, 38, 16))])
    image = image.resize((n, n), Image.LANCZOS)
    quilt = np.asarray(image).astype(float)
    x, y = np.meshgrid(np.arange(n), np.arange(n))
    lines = np.minimum(np.abs((x + y) % 64 - 32), np.abs((x - y) % 64 - 32)) / 32
    quilt *= (0.72 + 0.34 * np.sqrt(lines))[..., None] * (0.92 + 0.16 * noise(n, n, 256, 256))[..., None]
    save("bedspread", Image.fromarray(quilt.clip(0, 255).astype("uint8")))


def shag():
    n = 512
    image = Image.new("RGB", (n, n), (70, 44, 18))
    pen = ImageDraw.Draw(image)
    colors = [(150, 98, 34), (176, 116, 42), (120, 74, 26), (190, 134, 58), (98, 60, 22), (136, 104, 40)]
    for _ in range(16000):
        x, y, a = dice.uniform(0, n), dice.uniform(0, n), dice.uniform(0, math.tau)
        c = tuple(colors[dice.integers(len(colors))])
        for dx in (-n, 0, n):
            if -20 < x + dx < n + 20:
                for dy in (-n, 0, n):
                    if -20 < y + dy < n + 20:
                        pen.line([x + dx, y + dy, x + dx + math.cos(a) * 9, y + dy + math.sin(a) * 9], fill=c, width=2)
    save("shag", image)


def popcorn():
    n = 256
    grain = noise(n, n, 90, 90) * 0.6 + noise(n, n, 40, 40) * 0.4
    lit = np.roll(grain, 1, 0) - grain + np.roll(grain, 1, 1) - grain
    save("popcorn", tint(0.62 + lit * 1.5, (120, 112, 98), (238, 230, 212)))


def bough():
    """A spray of fir seen from above, stem at the bottom, tip at the top."""
    n, k = 512, 2
    image = Image.new("RGBA", (n * k, n * k), (30, 48, 26, 0))
    pen = ImageDraw.Draw(image)
    def twig(x, y, a, long, thick):
        steps = int(long / 5)
        for i in range(steps):
            t = i / steps
            px, py = x + math.cos(a) * long * t, y + math.sin(a) * long * t
            needle = 26 * (1 - 0.5 * t) * (0.5 + 0.5 * min(1, i / 3))
            for side in (-1, 1):
                for _ in range(2):
                    b = a + side * dice.uniform(0.6, 1.15)
                    g = dice.uniform(0.6, 1.25)
                    pen.line([px * k, py * k, (px + math.cos(b) * needle) * k, (py + math.sin(b) * needle) * k],
                             fill=(int(46 * g), int(76 * g), int(40 * g), 255), width=4)
        pen.line([x * k, y * k, (x + math.cos(a) * long) * k, (y + math.sin(a) * long) * k], fill=(66, 46, 30, 255), width=int(thick * k))
    up = -math.pi / 2
    for i in range(9):
        t = 0.1 + i * 0.095
        y = n * (1 - t)
        for side in (-1, 1):
            twig(n / 2, y, up + side * dice.uniform(0.75, 0.95), (1 - t) * 300 * dice.uniform(0.85, 1.05) + 20, 2.5)
    twig(n / 2, n, up, n * 0.95, 5)
    save("bough", image.resize((n, n), Image.LANCZOS))


def print_():
    """The landscape over the bed: a wood at night, and one very small lamp."""
    w, h = 640, 400
    y = np.linspace(0, 1, h)[:, None]
    sky = np.array([22, 34, 58]) * (1 - y[..., None]) + np.array([92, 104, 112]) * y[..., None]
    image = Image.fromarray(np.broadcast_to(sky, (h, w, 3)).clip(0, 255).astype("uint8").copy())
    pen = ImageDraw.Draw(image)
    for _ in range(90):
        x, t = dice.integers(0, w), dice.integers(0, h // 2)
        pen.point((int(x), int(t)), fill=(214, 210, 190))
    for layer in range(4):
        shade = np.array([70, 84, 88]) * (1 - layer / 4.2) + np.array([12, 20, 18]) * (layer / 4.2)
        base = 250 + layer * 38
        for x in np.arange(-20, w + 20, 15 + layer * 13):
            x = x + dice.uniform(-8, 8)
            tall = dice.uniform(70, 120) * (1 + layer * 0.55)
            if layer == 3 and 250 < x < 420:
                continue
            for i in range(9):
                t = i / 9
                half = tall * 0.17 * (1 - t) + 2
                top = base - tall * t
                pen.polygon([(x - half, top + 6), (x + half, top + 6), (x, top - tall * 0.17)], fill=tuple(shade.astype(int)))
        pen.rectangle([0, base, w, h], fill=tuple((shade * 0.9).astype(int)))
    glow = Image.new("RGB", (w, h))
    ImageDraw.Draw(glow).ellipse([318, 322, 362, 362], fill=(120, 84, 34))
    glow = glow.filter(ImageFilter.GaussianBlur(14))
    image = Image.fromarray((np.asarray(image).astype(int) + np.asarray(glow)).clip(0, 255).astype("uint8"))
    pen = ImageDraw.Draw(image)
    pen.rectangle([326, 348, 352, 355], fill=(196, 188, 170))
    pen.rectangle([325, 340, 327, 358], fill=(120, 90, 44))
    pen.rectangle([351, 344, 353, 358], fill=(120, 90, 44))
    pen.polygon([(356, 341), (364, 341), (362, 335), (358, 335)], fill=(255, 214, 130))
    canvas = noise(w, h, 320, 200)
    save("print", Image.fromarray((np.asarray(image) * (0.86 + 0.24 * canvas)[..., None]).clip(0, 255).astype("uint8")))


def sign():
    """The board by the road. The bottom quarter is the neon."""
    w, h, k = 512, 384, 2
    image = Image.new("RGB", (w * k, h * k), (240, 226, 190))
    pen = ImageDraw.Draw(image)
    pen.rectangle([0, 0, w * k, 216 * k], fill=(52, 128, 134))
    for i in range(13):
        a, b_ = math.pi + math.pi * (i - 0.27) / 12, math.pi + math.pi * (i + 0.27) / 12
        c = (w * k / 2, 212 * k)
        pen.polygon([c, (c[0] + math.cos(a) * 230 * k, c[1] + math.sin(a) * 190 * k), (c[0] + math.cos(b_) * 230 * k, c[1] + math.sin(b_) * 190 * k)], fill=(244, 170, 52))
    pen.pieslice([(w / 2 - 88) * k, (212 - 88) * k, (w / 2 + 88) * k, (212 + 88) * k], 180, 360, fill=(236, 92, 34))
    fonts = Path(__file__).resolve().parents[2] / "art/fonts"
    def word(text, font, size, y, color, edge=0):
        pen.text((w * k / 2, y * k), text, font=ImageFont.truetype(str(fonts / (font + ".ttf")), size * k), fill=color, anchor="mm", stroke_width=edge * k, stroke_fill=(120, 30, 20))
    word("Sunup", "script", 98, 136, (255, 246, 222), 4)
    pen.rectangle([0, 212 * k, w * k, 220 * k], fill=(236, 92, 34))
    word("MOTOR COURT", "sign", 52, 247, (150, 40, 26))
    pen.rectangle([0, 277 * k, w * k, h * k], fill=(34, 30, 32))
    word("VACANCY", "sign", 66, 331, (255, 70, 40))
    save("sign", image.resize((w, h), Image.LANCZOS), 90)


for draw in (paneling, bedspread, shag, popcorn, bough, print_, sign):
    draw()
