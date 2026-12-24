#!/usr/bin/env python3
"""Draws the abandoned subway's surfaces: glazed wall tile, vault tile, hexagon floor and rattan.

  tools/subway/textures.py

Everything is made here from numbers, so it belongs to Skyrise.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "art/textures"
N = 1024
dice = np.random.default_rng(1904)
Y, X = np.mgrid[0:N, 0:N].astype(float)


def cloud(size, seed=0):
    x = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), size, mode="wrap")
    return (x - x.mean()) / x.std()


def save(name, color, height, rough, bump):
    """`color` from 0 to 1 with three channels, `height` in pixels."""
    folder = OUT / name
    folder.mkdir(parents=True, exist_ok=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2 * bump
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2 * bump
    long = np.sqrt(dx * dx + dy * dy + 1)
    normal = np.stack([-dx / long, dy / long, 1 / long], -1) * 0.5 + 0.5
    for part, x, quality in (("color", color, 84), ("normal", normal, 82), ("roughness", np.repeat(rough[..., None], 3, -1), 78)):
        Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)).save(folder / f"{part}.jpg", quality=quality, optimize=True)


def glaze(ids, edge, grout, seed, warm=0.03):
    """Tiles numbered by `ids`, each a little different, with `edge` pixels to the nearest joint."""
    pick = np.random.default_rng(seed)
    tone = pick.normal(0, 1, ids.max() + 1)[ids]
    tint = pick.normal(0, 1, ids.max() + 1)[ids]
    old = pick.random(ids.max() + 1)[ids]
    tile = 0.9 + tone * 0.028 + cloud(40, seed) * 0.012
    color = np.stack([tile + tint * warm * 0.3, tile, tile - np.abs(tint) * warm], -1)
    crackle = np.abs(cloud(5, seed + 1)) < 0.035
    color -= (crackle & (old > 0.72))[..., None] * 0.13
    grime = np.clip(1 - edge / 9, 0, 1) * 0.16 + np.clip(cloud(60, seed + 2) - 0.9, 0, 1) * 0.12
    color -= grime[..., None] * np.array([0.8, 1.0, 1.25])
    joint = edge < grout
    dirt = 0.42 + cloud(3, seed + 3) * 0.05
    color[joint] = np.stack([dirt, dirt * 0.95, dirt * 0.86], -1)[joint]
    lean = pick.normal(0, 1, (2, ids.max() + 1))
    height = np.clip(edge / 7, 0, 1) ** 0.5 * 5 + (lean[0][ids] * (X % 64) + lean[1][ids] * (Y % 64)) * 0.006 + cloud(9, seed + 4) * 0.12
    height[joint] = 0
    rough = np.where(joint, 0.95, 0.2 + np.clip(cloud(25, seed + 5), 0, 2) * 0.09 + grime)
    return color, height, rough


def brick_tile():
    rows, wide = 16, 8 # 150 by 75 mm on a sheet of 1.2 m.
    row = (Y // (N / rows)).astype(int)
    along = (X + (row % 2) * N / wide / 2) % N
    column = (along // (N / wide)).astype(int)
    fx, fy = along % (N / wide), Y % (N / rows)
    edge = np.minimum(np.minimum(fx, N / wide - fx), np.minimum(fy, N / rows - fy))
    save("subway_tile", *glaze(row * wide + column, edge, 2.2, 3), 1.0)


def vault_tile():
    """Herringbone, as on the ceilings of 1904."""
    unit = N // 8
    ids, edge = np.zeros((N, N), int), np.zeros((N, N))
    cx, cy = (X // unit).astype(int), (Y // unit).astype(int)
    fx, fy = X % unit, Y % unit
    kind = (cx - cy) % 4
    flat = kind < 2 # Lying: two cells side by side.
    first = np.where(flat, kind == 0, kind == 3)
    lx = np.where(flat, np.where(first, fx, fx + unit), fx)
    ly = np.where(flat, fy, np.where(first, fy, fy + unit))
    w, h = np.where(flat, 2 * unit, unit), np.where(flat, unit, 2 * unit)
    edge = np.minimum(np.minimum(lx, w - lx), np.minimum(ly, h - ly))
    ox = np.where(flat & ~first, cx - 1, cx) % 8
    oy = np.where(~flat & ~first, cy - 1, cy) % 8
    ids = oy * 8 + ox
    save("subway_vault", *glaze(ids, edge, 3.0, 11, 0.05), 1.0)


def hexagons():
    """25 mm hexagons with a dark flower every so often, on a sheet of 0.7 by 0.7 m."""
    across, rows = 28, 32
    wide, high = N / across, N / rows
    best, second = np.full((N, N), 1e9), np.full((N, N), 1e9)
    ids = np.zeros((N, N), int)
    r0 = np.floor(Y / high).astype(int)
    for dr in (-1, 0, 1, 2):
        r = r0 + dr
        shift = (r % 2) * 0.5
        c0 = np.floor(X / wide - shift).astype(int)
        for dc in (-1, 0, 1):
            c = c0 + dc
            d = np.hypot(X - (c + shift + 0.5) * wide, (Y - r * high) * (wide * 0.866 / high))
            nearer = d < best
            second = np.where(nearer, best, np.minimum(second, d))
            ids = np.where(nearer, (r % rows) * across + c % across, ids)
            best = np.where(nearer, d, best)
    edge = (second - best) / 2
    color, height, rough = glaze(ids, edge, 1.3, 23)
    row, column = ids // across, ids % across
    dark = np.zeros((N, N), bool)
    for r, c in ((4, 3), (4, 17), (12, 10), (12, 24), (20, 3), (20, 17), (28, 10), (28, 24)):
        dark |= (row == r) & (column == c)
        ring = [(0, 1), (0, -1), (1, 0), (1, -1), (-1, 0), (-1, -1)] # On even rows.
        for a, q in ring:
            dark |= (row == (r + a) % rows) & (column == (c + q) % across)
    middle = np.zeros((N, N), bool)
    for r, c in ((4, 3), (4, 17), (12, 10), (12, 24), (20, 3), (20, 17), (28, 10), (28, 24)):
        middle |= (row == r) & (column == c)
    tile = edge >= 1.3
    color[dark & ~middle & tile] *= np.array([0.36, 0.13, 0.13])
    rough = np.where(tile, rough + 0.16, rough)
    save("subway_hex", color * 0.93, height * 0.6, rough, 1.0)


def rattan():
    """Cane woven over and under, on a sheet of 0.3 m."""
    strands = 32
    size = N / strands
    cx, cy = (X // size).astype(int), (Y // size).astype(int)
    fx, fy = (X % size) / size - 0.5, (Y % size) / size - 0.5
    over = (cx + cy) % 2 == 0
    across = np.where(over, fy, fx) # From the strand's middle to its edge.
    along = np.where(over, fx, fy)
    height = (1 - (np.abs(across) * 2) ** 2.5) * np.cos(along * 2.6) * 9
    tone = np.random.default_rng(5).normal(0, 0.05, (2, strands))
    shade = 0.74 + np.where(over, tone[0][cy], tone[1][cx]) + cloud(2, 8) * 0.02 - np.clip(1 - height / 5, 0, 1) * 0.42
    color = np.stack([shade * 0.98, shade * 0.77, shade * 0.45], -1)
    save("subway_rattan", color, height, np.full((N, N), 0.42) + np.clip(1 - height / 5, 0, 1) * 0.4, 0.7)


for make in (brick_tile, vault_tile, hexagons, rattan):
    if len(sys.argv) < 2 or make.__name__ in sys.argv:
        make()
