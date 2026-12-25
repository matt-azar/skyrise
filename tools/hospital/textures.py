#!/usr/bin/env python3
"""Draws the hospital's floor and wall textures: tools/hospital/textures.py

Glazed wall tile, small hexagonal floor tile with cobalt flowers and marbled linoleum,
in art/textures/hospital_*/. All repeat. Needs numpy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
N = 1024
rng = np.random.default_rng(39)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)


def clouds(power, low=1):
    """Noise that repeats, from 0 to 1. A higher power is softer."""
    f = np.hypot(np.fft.fftfreq(N)[:, None] * N, np.fft.rfftfreq(N)[None] * N)
    f[f < low] = np.inf
    made = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) / f ** power, s=(N, N))
    return ((made - made.min()) / (made.max() - made.min())).astype(np.float32)


def save(name, color, height, depth, rough):
    folder = ROOT / "art/textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    dx = (np.roll(height, 1, 1) - np.roll(height, -1, 1)) * depth
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
    normal = np.stack([dx, dy, np.ones_like(dx)], -1)
    normal = normal / np.linalg.norm(normal, axis=-1, keepdims=True) * 0.5 + 0.5
    for file, data in (("color", color), ("normal", normal), ("roughness", np.repeat(rough[..., None], 3, -1))):
        Image.fromarray((np.clip(data, 0, 1) * 255).astype(np.uint8)).save(folder / f"{file}.jpg", quality=86)


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def tiles():
    """Glazed brick, 200 by 100 mm, on a square of 1.6 m."""
    wide, high = N / 8, N / 16
    row = np.floor(Y / high)
    across = (X + (row % 2) * wide / 2) % N
    column = np.floor(across / wide)
    u, v = across % wide, Y % high
    edge = np.minimum(np.minimum(u, wide - u), np.minimum(v, high - v))
    glaze = np.clip((edge - 1.2) / 1.2, 0, 1)
    shade = rng.uniform(-1, 1, (16, 8))[row.astype(int), column.astype(int)]
    color = np.ones((N, N, 3), np.float32) * (0.93 + 0.035 * shade[..., None]) + (clouds(1.4)[..., None] - 0.5) * 0.05
    color = mix(np.array([0.66, 0.63, 0.57]), color, glaze)
    pillow = np.clip(edge / 7, 0, 1) ** 0.5 + clouds(2.2, 5) * 0.25
    save("hospital_tile", color, pillow, 2.6, 0.62 - 0.46 * glaze + 0.06 * clouds(1.2))


def hexes():
    """White hexagons 25 mm across with a cobalt flower every so often, on 0.5 by 0.52 m."""
    across, down = N / 20, N / 24 # Rows of hexagons are nearly regular.
    best = np.full((N, N), 1e9, np.float32)
    second = best.copy()
    who = np.zeros((N, N), int)
    for r in range(-1, 25):
        for c in range(-1, 22):
            cx, cy = (c + (r % 2) * 0.5) * across, (r + 0.5) * down
            x0, x1, y0, y1 = (int(max(0, cx - 80)), int(min(N, cx + 80)), int(max(0, cy - 80)), int(min(N, cy + 80)))
            if x0 >= x1 or y0 >= y1:
                continue
            at = np.s_[y0:y1, x0:x1]
            d = np.hypot(X[at] - cx, (Y[at] - cy) * (across * 0.866 / down))
            near = d < best[at]
            second[at] = np.where(near, best[at], np.minimum(second[at], d))
            who[at] = np.where(near, (r % 24) * 100 + c % 20, who[at])
            best[at] = np.where(near, d, best[at])
    glaze = np.clip(((second - best) / 2 - 1.4) / 1.4, 0, 1)
    shade = rng.uniform(-1, 1, 2500)[who]
    color = np.ones((N, N, 3), np.float32) * np.array([0.92, 0.91, 0.87]) * (1 + 0.035 * shade[..., None])
    blue = np.zeros((N, N), bool)
    for r, c in ((6, 5), (18, 15)):
        side = 0 if r % 2 == 0 else 1
        for rr, cc in ((r, c - 1), (r, c + 1), (r - 1, c - 1 + side), (r - 1, c + side), (r + 1, c - 1 + side), (r + 1, c + side)):
            blue |= who == rr * 100 + cc
    color[blue] = np.array([0.09, 0.19, 0.5]) * (1 + 0.1 * shade[blue][:, None])
    color = mix(np.array([0.5, 0.48, 0.44]), color, glaze) * (0.94 + 0.09 * clouds(1.6))[..., None]
    save("hospital_hex", color, np.clip((second - best) / 14, 0, 1) ** 0.6, 1.6, 0.75 - 0.5 * glaze)


def lino():
    """Oxblood linoleum, swirled with lighter red and a little cream, on 2 m."""
    bend = clouds(2.0), clouds(2.0)
    ix = (X + (bend[0] - 0.5) * 420).astype(int) % N
    iy = (Y * 1 + (bend[1] - 0.5) * 420).astype(int) % N
    streak = np.roll(clouds(1.1, 6), 200, 0)
    streak = sum(np.roll(streak, k * 5, 1) for k in range(-6, 7)) / 13
    streak = streak[iy, ix]
    streak = np.clip((streak - np.percentile(streak, 1)) / (np.percentile(streak, 99) - np.percentile(streak, 1)), 0, 1)
    color = mix(np.array([0.225, 0.075, 0.062]), np.array([0.3, 0.105, 0.085]), streak)
    color = mix(color, np.array([0.37, 0.17, 0.135]), np.clip((streak - 0.86) * 4, 0, 0.4))
    color = color * (0.92 + 0.16 * clouds(0.4))[..., None]
    save("hospital_lino", color, clouds(1.0, 8), 0.5, 0.3 + 0.18 * clouds(1.5) + 0.06 * streak)


tiles()
hexes()
lino()
