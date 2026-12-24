#!/usr/bin/env python3
"""Draws art/textures/aq_sea/detail.png, four height maps that repeat:
red is pitted rock, green is coral polyps, blue is a brain coral's maze and
alpha is rippled sand. Scenery's shader turns them into bumps."""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

SIZE = 512
OUT = Path(__file__).resolve().parents[2] / "art/textures/aq_sea/detail.png"
random = np.random.default_rng(5)


def level(a: np.ndarray) -> np.ndarray:
    low, high = np.percentile(a, [0.5, 99.5])
    return np.clip((a - low) / (high - low), 0, 1)


def fractal(power: float, stretch: float = 1.0) -> np.ndarray:
    """Noise that repeats, made of waves. A higher power is smoother."""
    fx, fy = np.meshgrid(np.fft.fftfreq(SIZE) * SIZE, np.fft.fftfreq(SIZE) * SIZE)
    size = np.hypot(fx, fy * stretch)
    size[0, 0] = 1
    wave = np.fft.fft2(random.normal(size=(SIZE, SIZE))) / size**power
    wave[0, 0] = 0
    return level(np.fft.ifft2(wave).real)


def cells(count: int) -> tuple[np.ndarray, np.ndarray]:
    """Distance to the nearest and second nearest of some scattered points."""
    side = int(np.sqrt(count))
    grid = np.stack(np.meshgrid(np.arange(side), np.arange(side)), -1).reshape(-1, 2)
    points = (grid + 0.5 + random.uniform(-0.38, 0.38, grid.shape)) / side * SIZE
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    first = np.full((SIZE, SIZE), 1e9)
    second = first.copy()
    for px, py in points:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        away = np.hypot(np.minimum(dx, SIZE - dx), np.minimum(dy, SIZE - dy))
        second = np.where(away < first, first, np.minimum(second, away))
        first = np.minimum(first, away)
    return first / (SIZE / side), second / (SIZE / side)


def maze() -> np.ndarray:
    """Gray and Scott's reaction, which grows the same folds as brain coral."""
    n = 192
    u, v = np.ones((n, n)), np.zeros((n, n))
    v[random.random((n, n)) < 0.06] = 1
    v = np.clip(gaussian_filter(v, 1.5, mode="wrap") * 3, 0, 1) * 0.5
    around = lambda a: sum(np.roll(a, s, x) for s in (1, -1) for x in (0, 1)) - 4 * a
    for _ in range(9000):
        eat = u * v * v
        u += 0.2 * around(u) - eat + 0.037 * (1 - u)
        v += 0.1 * around(v) + eat - (0.037 + 0.06) * v
    big = zoom(np.tile(v, (3, 3)), SIZE / n, order=3)
    return level(big[SIZE:SIZE * 2, SIZE:SIZE * 2])


ridges = 1 - np.abs(fractal(1.5) - 0.5) * 2
pits, _ = cells(484)
rock = level(0.6 * fractal(1.5) + 0.35 * ridges + 0.3 * fractal(0.9) - 0.2 * np.clip(1 - pits * 2.2, 0, 1) * fractal(1.8))
dots, _ = cells(1024)
polyps = level(np.clip(1 - dots * 1.9, 0, 1) ** 0.8 - 0.65 * np.clip(1 - dots * 5, 0, 1) + 0.12 * fractal(1.2))
y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
bend = (fractal(2.4) - 0.5) * 0.9
sand = level(0.5 + 0.34 * np.sin(2 * np.pi * (y * 7 + bend * 2.2)) + 0.3 * fractal(0.5) + 0.4 * fractal(1.6))
sheet = np.stack([rock, polyps, maze(), sand], -1)
OUT.parent.mkdir(parents=True, exist_ok=True)
Image.fromarray((sheet * 255).astype(np.uint8), "RGBA").save(OUT, optimize=True)
