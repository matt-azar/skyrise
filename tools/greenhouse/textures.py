#!/usr/bin/env python3
"""Draws the greenhouse's own textures: floor tile, wall tile, glass roof, painted iron and terracotta.

Every picture repeats without a seam. Needs numpy, scipy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2] / "art" / "textures"
SIZE = 1024
rng = np.random.default_rng(58)
Y, X = np.mgrid[0:SIZE, 0:SIZE].astype(float)


def noise(scale, seed=None):
    """Soft blotches about `scale` pixels across, from -1 to 1."""
    grain = (np.random.default_rng(seed) if seed is not None else rng).standard_normal((SIZE, SIZE))
    soft = gaussian_filter(grain, scale, mode="wrap")
    return np.clip(soft / (soft.std() * 2.5), -1, 1)


def clouds(*scales):
    return sum(noise(s) / (i + 1) for i, s in enumerate(scales)) / sum(1 / (i + 1) for i in range(len(scales)))


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def fill(code):
    return np.ones((SIZE, SIZE, 3)) * rgb(code)


def mix(a, b, amount):
    return a + (b - a) * np.clip(amount, 0, 1)[..., None]


def save(name, kind, picture, quality=85):
    folder = ROOT / f"greenhouse_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    data = (np.clip(picture, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(data).convert("RGB").save(folder / f"{kind}.jpg", quality=quality, optimize=True)


def save_normal(name, height):
    """`height` in pixels, so slopes come out right."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    save(name, "normal", n / np.linalg.norm(n, axis=2, keepdims=True) / 2 + 0.5, 90)


def edge_distance(inside):
    """Distance to the nearest edge, across the seam too."""
    return distance_transform_edt(np.tile(inside, (3, 3)))[SIZE:2 * SIZE, SIZE:2 * SIZE]


def per_cell(ids, low, high):
    table = rng.uniform(low, high, int(ids.max()) + 1)
    return table[ids.astype(int)]


def floor_tile():
    cell = 128  # Eight cream octagons across, with green squares between.
    cx, cy = X // cell, Y // cell
    u, v = np.abs(X % cell - cell / 2), np.abs(Y % cell - cell / 2)
    octagon = (np.maximum(u, v) < cell / 2 - 2.5) & (u + v < cell * 0.72)
    sx, sy = (X + cell / 2) % SIZE, (Y + cell / 2) % SIZE
    square = np.abs(sx % cell - cell / 2) + np.abs(sy % cell - cell / 2) < cell * 0.28 - 5
    ids = np.where(square, 64 + sy // cell * 8 + sx // cell, cy * 8 + cx)
    border = (cx % 4 == 0) & (cy % 4 == 0) & octagon  # A green one now and then.
    tone = per_cell(ids, 0.88, 1.05) + 0.05 * clouds(30, 8, 2)
    color = mix(fill("#d9d0b6"), fill("#24443a"), np.where(square | border, 1.0, 0.0)) * tone[..., None]
    distance = edge_distance(octagon | square)
    grout = distance <= 0
    color = np.where(grout[..., None], fill("#6d6a5c") * (1 + 0.15 * noise(2))[..., None], color)
    stain = np.clip(clouds(60, 20) * 1.4 - 0.35, 0, 1)
    color = mix(color, color * rgb("#a99b78"), stain + 0.35 * (distance < 5))
    save("tile", "color", color)
    save("tile", "roughness", np.where(grout, 0.9, 0.38 + 0.12 * clouds(40, 6) + 0.25 * stain))
    save_normal("tile", np.minimum(distance, 5) * 0.8 + noise(10) * 0.5)


def wall_tile():
    wide, tall = 128, 64
    row = Y // tall
    x = (X + (row % 2) * wide / 2) % SIZE
    u, v = np.abs(x % wide - wide / 2), np.abs(Y % tall - tall / 2)
    inside = (u < wide / 2 - 2) & (v < tall / 2 - 2)
    ids = row * 8 + x // wide
    distance = edge_distance(inside)
    pool = np.clip(1 - distance / 14, 0, 1)  # Glaze runs thicker and darker near the edges.
    tone = per_cell(ids, 0.86, 1.04) + 0.04 * clouds(24, 6)
    color = mix(fill("#c3cfb2"), fill("#8fab8f"), per_cell(ids, 0, 0.5) + pool * 0.5) * tone[..., None]
    crackle = np.abs(noise(9)) < 0.012
    color = np.where(crackle[..., None], color * 0.88, color)
    color = np.where(inside[..., None], color, fill("#8b8a78"))
    save("wall", "color", color)
    save("wall", "roughness", np.where(inside, 0.14 + 0.05 * clouds(30, 8), 0.85))
    lean = (per_cell(ids, -1, 1) * (x % wide - wide / 2) + per_cell(ids, -1, 1) * (Y % tall - tall / 2)) * 0.02
    save_normal("wall", np.where(inside, np.sqrt(np.minimum(distance, 8)) * 2 + lean, 0) + noise(14) * 0.8)


def glass_roof():
    # 2.4 m: heavy bars every 1.2 m, thin ones every 0.4 m the other way.
    main, thin = SIZE / 2, SIZE / 6
    bar = lambda p, step, half: np.abs((p + step / 2) % step - step / 2) < half
    iron = bar(X, main, 13) | bar(Y, main, 9) | bar(X, thin, 5)
    distance = edge_distance(~iron)
    ids = Y // main * 6 + X // thin
    glow = 0.8 + per_cell(ids, -0.07, 0.07) + 0.1 * clouds(70, 20) + 0.03 * noise(2)
    grime = np.clip(1 - distance / 34, 0, 1) ** 2 * (0.65 + 0.35 * noise(16))
    glass = mix(fill("#8fa9cf"), fill("#b7a9c4"), 0.4 + 0.4 * noise(120)) * glow[..., None]
    glass = mix(glass, fill("#3c5347"), grime * 0.75)
    drops = np.clip(noise(2.2) - 0.62, 0, 1) * 2
    glass = mix(glass, fill("#dfe8f4"), drops * 0.35)
    color = np.where(iron[..., None], fill("#345a4d") * (1 + 0.1 * noise(4))[..., None], glass)
    save("ceiling", "color", color)
    save("ceiling", "glow", np.where(iron[..., None], 0, glass))
    save("ceiling", "roughness", np.where(iron, 0.5, 0.35 + 0.1 * noise(6)))
    save_normal("ceiling", np.where(iron, 7.0, 0) + np.where(iron, 0, noise(3) * 0.8))


def iron():
    pits = clouds(14, 4, 1.5)
    streak = gaussian_filter(rng.standard_normal((SIZE, SIZE)), (60, 3), mode="wrap")
    streak /= streak.std() * 2.5
    color = mix(fill("#3f6b5c"), fill("#5d8d7b"), 0.35 * np.clip(clouds(50, 12), 0, 1) + 0.25 * np.clip(streak, 0, 1))
    color = mix(color, fill("#2b4a40"), 0.7 * np.clip(-pits, 0, 1))
    chips = np.clip((clouds(22, 5) - 0.52) * 14, 0, 1)
    color = mix(color, fill("#4a3a30"), chips * 0.8)
    save("iron", "color", color * (1 + 0.03 * noise(1.5))[..., None])
    save("iron", "roughness", 0.45 + 0.1 * pits + 0.35 * chips)
    save_normal("iron", gaussian_filter(pits, 1.5, mode="wrap") * 3 - chips * 1.2)


def terracotta():
    body = clouds(60, 16, 3)
    color = fill("#a9583a") * (1 + 0.14 * body + 0.05 * noise(1))[..., None]
    bloom = np.clip(clouds(45, 9, 3) * 1.6 - 0.45, 0, 1)  # The white salts old pots sweat.
    color = mix(color, fill("#d3b8a0"), bloom * 0.7)
    color = mix(color, fill("#5d6a42"), np.clip(clouds(80, 20) - 0.42, 0, 1) * 1.2)
    specks = noise(1.3) > 0.85
    color = np.where(specks[..., None], color * 0.75, color)
    save("terracotta", "color", color)
    save("terracotta", "roughness", 0.86 + 0.08 * bloom)
    rings = np.sin(Y / SIZE * 2 * np.pi * 24) * 0.7  # Marks of the wheel.
    save_normal("terracotta", rings + noise(5) * 1.2 + noise(1.2) * 0.25)


for draw in (floor_tile, wall_tile, glass_roof, iron, terracotta):
    draw()
