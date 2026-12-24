#!/usr/bin/env python3
"""Paints the paper that the novel in the library is printed on: tools/assets/moby_library_paper.py"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "art/textures/moby_library"
W, H = 1000, 1200
dice = np.random.default_rng(1851)


def cloud(size):
    x = gaussian_filter(dice.normal(size=(H, W)), size, mode="wrap")
    return x / np.abs(x).max()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    tone = 0.5 * cloud(90) + 0.3 * cloud(24) + 0.12 * cloud(1.2)
    grain = cloud((0.6, 3.0)) * 0.10
    paper = np.array([233, 221, 192.0])[None, None] * (1 + 0.045 * (tone + grain))[..., None]
    fox = np.zeros((H, W)) # Brown spots, as damp leaves them
    y, x = np.mgrid[0:H, 0:W]
    for _ in range(46):
        cx, cy, r = dice.uniform(0, W), dice.uniform(0, H), dice.uniform(1.5, 7) ** 1.15
        fox += np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * r * r)) * dice.uniform(0.04, 0.2)
    paper = paper * (1 - fox[..., None] * np.array([0.25, 0.5, 0.9]))
    Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8)).save(OUT / "paper.jpg", quality=82)
