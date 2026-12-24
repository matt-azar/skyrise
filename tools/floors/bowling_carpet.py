#!/usr/bin/env python3
"""Draws the Eleventh Frame's two carpets, which repeat without a seam. Needs Pillow.

Boomerangs, atoms and starbursts for the alley, and a quiet diamond trellis for the lounge.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
FINE = 2 # Drawn larger, then shrunk, for smooth edges.
OUT = Path(__file__).resolve().parents[2] / "art" / "textures" / "bowling_carpet"


def around(draw, x, y, shape):
    """Draws a shape again past each edge, so the tile repeats."""
    for dx in (-SIZE, 0, SIZE):
        for dy in (-SIZE, 0, SIZE):
            shape(draw, x + dx, y + dy)


def polygon(points, turn, color):
    def shape(draw, x, y):
        c, s = math.cos(turn), math.sin(turn)
        draw.polygon([((x + px * c - py * s) * FINE, (y + px * s + py * c) * FINE) for px, py in points], fill=color)
    return shape


def boomerang(scale, turn, color):
    outer = [(math.cos(a) * 60, math.sin(a) * 46) for a in [math.pi * i / 24 for i in range(25)]]
    inner = [(math.cos(a) * 34, math.sin(a) * 14 - 8) for a in [math.pi * (24 - i) / 24 for i in range(25)]]
    return polygon([(px * scale, py * scale) for px, py in outer + [(-52, -14)] + inner + [(52, -14)]], turn, color)


def starburst(radius, turn, color):
    points = []
    for i in range(32):
        far = radius if i % 4 == 0 else radius * 0.62 if i % 2 == 0 else radius * 0.1
        points.append((math.cos(math.tau * i / 32) * far, math.sin(math.tau * i / 32) * far))
    return polygon(points, turn, color)


def disc(radius, color):
    def shape(draw, x, y):
        draw.ellipse([(x - radius) * FINE, (y - radius) * FINE, (x + radius) * FINE, (y + radius) * FINE], fill=color)
    return shape


def alley():
    random.seed(1962)
    image = Image.new("RGB", (SIZE * FINE, SIZE * FINE), "#123c42")
    draw = ImageDraw.Draw(image)
    places = []
    for _ in range(9000):
        spot = (random.random() * SIZE, random.random() * SIZE)
        if all(math.hypot(*(min(abs(a - b), SIZE - abs(a - b)) for a, b in zip(spot, other))) > 132 for other in places):
            places.append(spot)
    colors = ["#c9572a", "#d8c49a", "#2f8583", "#c48f2c"]
    for i, (x, y) in enumerate(places):
        color = colors[(i * 3 + i // 4) % 4]
        turn = random.random() * math.tau
        if i % 3 == 0:
            around(draw, x, y, starburst(56, turn, color))
            around(draw, x, y, disc(5, "#123c42"))
        else:
            around(draw, x + 8, y + 8, boomerang(0.95, turn, "#0c2b30"))
            around(draw, x, y, boomerang(0.95, turn, color))
    for _ in range(110):
        around(draw, random.random() * SIZE, random.random() * SIZE, disc(random.choice((3, 4, 5)), random.choice(colors)))
    return image


def lounge():
    image = Image.new("RGB", (SIZE * FINE, SIZE * FINE), "#3a1214")
    draw = ImageDraw.Draw(image)
    step = SIZE // 4
    for row in range(8):
        for column in range(4):
            x = column * step + (step // 2 if row % 2 else 0)
            y = row * step // 2
            half = step / 2
            around(draw, x, y, polygon([(-half * 0.84, 0), (0, -half * 0.42), (half * 0.84, 0), (0, half * 0.42)], 0, "#4c181a"))
            around(draw, x, y, polygon([(-half * 0.6, 0), (0, -half * 0.3), (half * 0.6, 0), (0, half * 0.3)], 0, "#32100f"))
            around(draw, x, y, starburst(30, 0, "#8a6330"))
    return image


def weave(image):
    """Pile: a little noise, darker between the threads."""
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    grain = Image.effect_noise((SIZE, SIZE), 46).filter(ImageFilter.GaussianBlur(0.6))
    return Image.blend(image, Image.composite(image, Image.new("RGB", image.size, "black"), grain), 0.45)


OUT.mkdir(parents=True, exist_ok=True)
weave(alley()).save(OUT / "alley.jpg", quality=86)
weave(lounge()).save(OUT / "lounge.jpg", quality=86)
