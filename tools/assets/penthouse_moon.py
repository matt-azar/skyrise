#!/usr/bin/env python3
"""Draws the moon for the observatory's globe: seas, craters and rays. Needs numpy, scipy and Pillow."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parent.parent.parent / "art" / "textures" / "penthouse_moon"
W, H = 1024, 512
dice = np.random.default_rng(1931)
lon, lat = np.meshgrid((np.arange(W) + 0.5) / W * 2 * np.pi, np.pi / 2 - (np.arange(H) + 0.5) / H * np.pi)
P = np.stack([np.cos(lat) * np.cos(lon), np.sin(lat), np.cos(lat) * np.sin(lon)], -1)


def away(toward):
    return np.arccos(np.clip(P @ (toward / np.linalg.norm(toward)), -1, 1))


def rough(scale):
    x = np.concatenate([dice.standard_normal((H, W))] * 1, 1)
    x = gaussian_filter(x, scale, mode=("nearest", "wrap"))
    return x / x.std()


shade = np.full((H, W), 0.68) + rough(24) * 0.03 + rough(5) * 0.025 + rough(1.3) * 0.02
height = rough(6) * 0.25 + rough(1.5) * 0.12
seas = np.zeros((H, W))
for _ in range(15):
    toward = np.array([dice.uniform(-0.2, 1), dice.uniform(-0.35, 0.75), dice.uniform(-0.8, 0.8)])
    seas = np.maximum(seas, 1 / (1 + np.exp((away(toward) + rough(14) * 0.05 - dice.uniform(0.12, 0.34)) * 28)))
shade -= seas * 0.27
height *= 1 - seas * 0.7
for i in range(900):
    toward = dice.standard_normal(3)
    size = 0.007 * (1 - dice.random()) ** -0.55
    if size > 0.13:
        continue
    d = away(toward) / size
    bowl = np.where(d < 1, d ** 2 - 1, 0) + np.exp(-((d - 1) / 0.18) ** 2) * 0.7
    height += bowl * size * 28
    shade += np.where(d < 1, -0.035, 0) + np.exp(-((d - 1) / 0.16) ** 2) * 0.06
    if size > 0.028 and i % 6 == 0:  # A few young ones throw rays.
        side = np.cross(toward, [0.3, 1, 0.2])
        turn = np.arctan2(P @ np.cross(toward, side), P @ side)
        rays = np.clip(np.sin(turn * dice.integers(5, 9) + rough(9) * 0.6), 0, 1) ** 3
        shade += rays * np.exp(-d / 5) * (d > 1) * 0.14
OUT.mkdir(parents=True, exist_ok=True)
tone = np.clip(shade, 0.12, 0.95)[..., None] * np.array([1.0, 0.94, 0.82])
Image.fromarray((tone * 255).astype("uint8")).save(OUT / "color.jpg", quality=84, optimize=True)
dy, dx = np.gradient(gaussian_filter(height, 0.7, mode=("nearest", "wrap")))
normal = np.stack([-dx, dy, np.ones_like(dx) * 1.6], -1)
normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
Image.fromarray(((normal * 0.5 + 0.5) * 255).astype("uint8")).save(OUT / "normal.jpg", quality=84, optimize=True)
