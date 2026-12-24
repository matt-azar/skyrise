#!/usr/bin/env python3
"""Draws the 1980s office's carpet tiles, linoleum and concrete into art/textures. Needs Pillow and numpy."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures"
SIZE = 1024
dice = np.random.default_rng(26)


def grain(spread, blur=0.0):
    """Noise that repeats at the edges."""
    noise = dice.normal(0, 1, (SIZE, SIZE))
    if blur:
        way = np.fft.fftfreq(SIZE)
        fall = np.exp(-(way[:, None] ** 2 + way[None, :] ** 2) * (blur * np.pi) ** 2 * 2)
        noise = np.fft.ifft2(np.fft.fft2(noise) * fall).real
        noise /= noise.std()
    return noise * spread


def store(name, colors, height, strength):
    folder = OUT / name
    folder.mkdir(exist_ok=True)
    Image.fromarray(np.clip(colors, 0, 255).astype(np.uint8)).save(folder / "color.jpg", quality=84)
    across = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    down = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    normal = np.dstack([-across, down, np.ones_like(across)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    Image.fromarray(((normal * 0.5 + 0.5) * 255).astype(np.uint8)).save(folder / "normal.jpg", quality=84)


def carpet():
    """Four interlocked rounded squares to a repeat, in brown, rust and sand."""
    brown, rust, sand, dark = "#4a2f20", "#9a4a24", "#b08a58", "#38231a"
    image = Image.new("RGB", (SIZE, SIZE), brown)
    draw = ImageDraw.Draw(image)
    half = SIZE // 2
    for column in range(2):
        for row in range(2):
            x, y = column * half, row * half
            inner = rust if (column + row) % 2 else sand
            for inset, tone, corner in ((26, dark, 120), (58, inner, 96), (104, brown, 68), (150, rust if inner == sand else sand, 44), (188, dark, 24)):
                draw.rounded_rectangle([x + inset, y + inset, x + half - inset, y + half - inset], corner, fill=tone)
    # Woven loops: the pattern steps from tuft to tuft.
    step = 8
    small = image.resize((SIZE // step, SIZE // step), Image.BOX)
    colors = np.asarray(small.resize((SIZE, SIZE), Image.NEAREST)).astype(float)
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    tuft = np.abs(np.sin(np.pi * rows / step) * np.sin(np.pi * columns / step))
    colors *= (0.62 + 0.45 * tuft + grain(0.09, 1.0) + grain(0.04, 40))[..., None]
    store("office80_carpet", colors, tuft + grain(0.15, 1.0), 1.4)


def linoleum():
    """Speckled squares, 0.5 of a repeat each, in two close greens."""
    colors = np.zeros((SIZE, SIZE, 3))
    half = SIZE // 2
    for column in range(2):
        for row in range(2):
            colors[row * half:(row + 1) * half, column * half:(column + 1) * half] = (146, 148, 122) if (column + row) % 2 else (158, 158, 132)
    speck = grain(1, 3.0)
    colors += np.where(speck > 1.5, -34, 0)[..., None] + np.where(speck < -1.7, 30, 0)[..., None]
    colors *= (1 + grain(0.02) + grain(0.035, 90))[..., None]
    height = np.ones((SIZE, SIZE))
    for seam in (0, half):
        for wide in range(-2, 2):
            colors[(seam + wide) % SIZE] *= 0.62
            colors[:, (seam + wide) % SIZE] *= 0.62
            height[(seam + wide) % SIZE] = 0
            height[:, (seam + wide) % SIZE] = 0
    store("office80_lino", colors, height + grain(0.02, 6), 1.0)


def concrete():
    """A polished slab, worn paler where people walked, with one hairline crack to a repeat."""
    tone = 1 + grain(0.035, 160) + grain(0.02, 30) + grain(0.015, 1.5)
    colors = np.dstack([tone * 150, tone * 148, tone * 138])
    pits = grain(1, 2.0) > 2.6
    colors[pits] *= 0.75
    y = 300.0
    for x in range(SIZE):
        y += dice.normal(0, 0.9) + (300 - y) * 0.01 + (0.08 * (300 - y) if x > SIZE - 60 else 0)
        colors[int(y) % SIZE, x] *= 0.6
    store("office80_concrete", colors, np.where(pits, 0.4, 1.0) + grain(0.03, 5), 0.8)


carpet()
linoleum()
concrete()
