#!/usr/bin/env python3
"""Draws the school's own surfaces: waxed tile floors, two-tone block walls, cork and carpet.

Every picture repeats without a seam. A wall picture is 4 m tall, the height of a storey, so
the painted line always lands 1.25 m above the floor. The checkered floor repeats every
2.4 m, which the long hall upstairs counts on. Needs numpy, scipy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2] / "art"
SIZE = 1024
rng = np.random.default_rng(42)
Y, X = np.mgrid[0:SIZE, 0:SIZE].astype(float)


def noise(across, down=None):
    soft = gaussian_filter(rng.standard_normal((SIZE, SIZE)), (down or across, across), mode="wrap")
    return np.clip(soft / (soft.std() * 2.5), -1, 1)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def fill(code):
    return np.ones((SIZE, SIZE, 3)) * rgb(code)


def mix(a, b, amount):
    return a + (b - a) * np.clip(amount, 0, 1)[..., None]


def save(name, kind, picture, quality=86):
    folder = ROOT / "textures" / f"school_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).convert("RGB").save(folder / f"{kind}.jpg", quality=quality, optimize=True)


def save_normal(name, height):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    save(name, "normal", n / np.linalg.norm(n, axis=2, keepdims=True) / 2 + 0.5, 90)


def tiles(name, colors, veins, pick):
    """Vinyl tiles, eight across, each with its own streaks."""
    cell = SIZE // 8
    cx, cy = (X // cell).astype(int), (Y // cell).astype(int)
    kind = pick(cx, cy)
    long, tall = noise(16, 1.6), noise(1.6, 16)
    turned = (cx + cy) % 2 == 0
    streak = np.where(turned, long, tall)
    fleck = noise(1.2)
    tone = rng.uniform(0.95, 1.04, (8, 8))[cy, cx]
    color = np.zeros((SIZE, SIZE, 3))
    for i, code in enumerate(colors):
        body = mix(fill(code), fill(veins[i]), np.clip(streak * 0.9 - 0.12, 0, 0.42) + np.clip(fleck * 1.5 - 0.7, 0, 0.5))
        color = np.where((kind == i)[..., None], body, color)
    u, v = np.minimum(X % cell, cell - 1 - X % cell), np.minimum(Y % cell, cell - 1 - Y % cell)
    seam = np.clip(1.3 - np.minimum(u, v), 0, 1)
    scuff = np.clip(noise(2, 40) * 2.2 - 1.5, 0, 1) * np.clip(noise(70) * 2, 0, 1)
    color = color * tone[..., None] * (1 - 0.34 * seam)[..., None] * (1 - 0.10 * scuff)[..., None]
    save(name, "color", color)
    # Wax goes on in swirls, and wears where people walk.
    rough = 0.17 + 0.05 * noise(40) + 0.035 * noise(5) + 0.10 * scuff + 0.3 * seam
    save(name, "roughness", np.dstack([rough] * 3))
    save_normal(name, -0.35 * gaussian_filter(seam, 0.7, mode="wrap") + 0.10 * noise(9) + 0.25 * noise(60))


def wall(name, low, high, stripe):
    """Painted blocks, 40 by 20 cm, under thick glossy paint."""
    w, h = SIZE / 10, SIZE / 20
    row = (Y // h).astype(int)
    u = (X + (row % 2) * w / 2) % w
    joint = np.minimum(np.minimum(u, w - u), np.minimum(Y % h, h - Y % h))
    groove = np.exp(-(joint / 1.7) ** 2)
    ids = ((X + (row % 2) * w / 2) // w).astype(int) % 10
    tone = rng.uniform(0.975, 1.02, (20, 10))[row, ids]
    up = 4.0 * (1 - Y / SIZE)
    color = np.where((up < 1.25)[..., None], fill(low), fill(high))
    color = np.where(((up >= 1.22) & (up < 1.285))[..., None], fill(stripe), color)
    grime = np.clip(1 - up / 0.35, 0, 1) * (0.55 + 0.45 * noise(30, 12))
    color = color * tone[..., None] * (1 - 0.17 * groove)[..., None] * (1 - 0.16 * grime)[..., None] * (1 + 0.025 * noise(50))[..., None]
    save(name, "color", color)
    if name == "wall":
        old = noise(1.6), noise(5) # Drawn first, so that what follows stays the same.
        relief(name, joint, ids + 10 * row, 0.3 * old[0] + 0.5 * old[1])


def relief(name, joint, block, paint):
    """Cinder block under many coats: rounded joints, pores that the paint never filled, and roller marks."""
    own = np.random.default_rng(7)
    dots = lambda size: gaussian_filter(own.standard_normal((SIZE, SIZE)), size, mode="wrap")
    fine, wide = dots(1.0), dots(2.1)
    pores = np.clip(fine / fine.std() - 1.75, 0, 1.2) + 1.5 * np.clip(wide / wide.std() - 2.2, 0, 1)
    pores = gaussian_filter(pores, 0.55, mode="wrap") * np.clip((joint - 3) / 3, 0, 1)
    sits = own.uniform(-0.5, 0.5, 200)[block] * np.clip(joint / 4, 0, 1) # No block is quite flush.
    joints = -3.4 * np.exp(-(joint / 2.3) ** 2) - 0.9 * np.exp(-(joint / 5.5) ** 2)
    save_normal(name, joints - 1.5 * pores + sits + paint)


def cork():
    color = mix(fill("#b98a56"), fill("#7d5430"), np.clip(noise(3) * 1.3, 0, 0.8))
    color = mix(color, fill("#d8b27c"), np.clip(noise(2) * 1.4 - 0.5, 0, 0.7))
    save("cork", "color", color)


def digits():
    """The numbers for the locker plates, 0 to 9 across."""
    from PIL import ImageDraw, ImageFont
    font = ImageFont.truetype(str(ROOT / "fonts" / "bold.ttf"), 60)
    sheet = Image.new("RGB", (512, 64), "#23211c")
    pen = ImageDraw.Draw(sheet)
    for i in range(10):
        pen.text((51.2 * (i + 0.5), 33), str(i), "#e9dfc2", font, anchor="mm")
    sheet.save(ROOT / "textures" / "school_digits.png")


tiles("floor", ["#ddd6bd", "#5f8272"], ["#b9ad8c", "#3d5b4e"], lambda x, y: (x + y) % 2)
tiles("floor_room", ["#cfc6a8", "#8fa896", "#c0b592"], ["#a3987a", "#6f8a78", "#94886a"], lambda x, y: np.where((x % 4 == 0) & (y % 4 == 0), 1, np.where((x * 3 + y * 5) % 7 == 0, 2, 0)))
wall("wall", "#86ae9c", "#ece4cb", "#3f6555")
wall("wall_room", "#d9c48e", "#efe8d3", "#a5834a")
cork()
digits()
