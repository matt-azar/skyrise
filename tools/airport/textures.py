#!/usr/bin/env python3
"""Draws the grains of Concourse D's models into art/textures/airport. Needs Pillow and numpy.

  tools/airport/textures.py && tools/assets/compress.py art/textures/airport

They are pale, because each model carries its own color in its points.
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/airport"
SIZE = 512
dice = np.random.default_rng(40)


def soft(across, down=None, count=1):
    """Noise that repeats at the edges, blurred by these many pixels, from about -1 to 1."""
    noise = dice.normal(0, 1, (SIZE, SIZE))
    way = np.fft.fftfreq(SIZE)
    fall = np.exp(-((way[None, :] * across) ** 2 + (way[:, None] * (across if down is None else down)) ** 2) * np.pi ** 2 * 2)
    noise = np.fft.ifft2(np.fft.fft2(noise) * fall).real
    return noise / noise.std()


def pebbles(count):
    """The hide's cells: how far each point is from the border between its two nearest dots."""
    dots = dice.random((count, 2)) * SIZE
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    near = np.full((SIZE, SIZE), 1e9)
    next_ = near.copy()
    for dx, dy in dots:
        ax, ay = np.abs(x - dx), np.abs(y - dy)
        away = np.hypot(np.minimum(ax, SIZE - ax), np.minimum(ay, SIZE - ay))
        next_ = np.where(away < near, near, np.minimum(next_, away))
        near = np.minimum(near, away)
    return next_ - near


def color(name, shade):
    pixels = np.clip(shade * 255, 0, 255).astype(np.uint8)
    Image.fromarray(pixels).save(OUT / name, quality=84)


def normal(name, height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    long = np.sqrt(dx * dx + dy * dy + 1)
    Image.fromarray(np.dstack([(-dx / long + 1) * 127.5, (dy / long + 1) * 127.5, 255 / long]).clip(0, 255).astype(np.uint8)).save(OUT / name, optimize=True)


# Vinyl and leather: small cells with soft valleys, 0.16 m to a side.
cells = np.clip(pebbles(1500) / 5.0, 0, 1) ** 0.6
hide = cells + soft(3) * 0.06
normal("grain_normal.png", hide, 1.6)
color("grain.jpg", np.repeat((0.86 + 0.14 * cells + soft(40) * 0.02)[..., None], 3, 2))

# Laminate: a fine fleck, 0.5 m to a side.
fleck = soft(1.1)
shade = 0.95 + 0.03 * soft(60) * 0.5 - 0.10 * (fleck > 1.9) + 0.05 * (fleck < -1.9)
color("laminate.jpg", shade[..., None] * np.array([1.0, 0.995, 0.98]))

# Cardboard: flutes that show through, and flecks of fiber. 0.5 m to a side.
flute = np.sin(np.arange(SIZE) / SIZE * np.pi * 2 * 72)
board = 0.90 + 0.018 * flute[None, :] + 0.025 * soft(1.2, 9) * 0.6 + 0.03 * soft(50)
color("cardboard.jpg", board[..., None] * np.array([1.0, 0.985, 0.96]))
normal("cardboard_normal.png", flute[None, :] * 0.5 + soft(1.5) * 0.15, 0.5)

# Brushed metal: long scratches one way, 0.5 m to a side.
lines = soft(60, 0.8) * 0.7 + soft(200, 1.6) * 0.5
color("brushed.jpg", np.repeat((0.90 + 0.05 * lines)[..., None], 3, 2))
color("brushed_rough.jpg", np.repeat((0.42 + 0.07 * lines + 0.04 * soft(50))[..., None], 3, 2))

# Studded rubber: round studs 25 mm apart, 0.2 m to a side. For treads and the bridge's floor.
SIZE = 256
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE * 8
stud = np.hypot((x + (np.floor(y) % 2) * 0.5) % 1 - 0.5, y % 1 - 0.5)
normal("studs_normal.png", np.clip((0.36 - stud) / 0.07, 0, 1) * 3.0, 0.7)
color("studs.jpg", np.repeat((0.80 + 0.20 * np.clip((0.36 - stud) / 0.07, 0, 1) - 0.25 * np.exp(-((stud - 0.38) / 0.04) ** 2) + 0.02 * soft(1))[..., None], 3, 2))

# Pale oak: the game's veneer (Poly Haven's oak_veneer_01, CC0) with most of its color taken out, so paint can give it any.
veneer = np.asarray(Image.open(OUT.parent / "wood/color.jpg").convert("RGB").resize((512, 512), Image.LANCZOS), dtype=float) / 255
grey = veneer.mean(2, keepdims=True)
color("oak.jpg", np.clip(0.88 + ((veneer * 0.25 + grey * 0.75) / veneer.mean((0, 1)) * [1, .985, .95] - 1) * 0.8, 0, 1))
