#!/usr/bin/env python3
"""Draws the chalkboards' surface: green slate, hazy with the chalk of many wiped lessons. Repeats every 2 m."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SIZE = 512
rng = np.random.default_rng(12)


def noise(down, across):
    soft = gaussian_filter(rng.standard_normal((SIZE, SIZE)), (down, across), mode="wrap")
    return soft / soft.std()


# An eraser goes from side to side, a little up and down, and leaves its edges.
wipes = 0.5 * noise(2.2, 40) + 0.5 * noise(5, 60)
cloud = noise(45, 60)
grain = noise(0.6, 0.6)
haze = np.clip(0.075 + 0.028 * wipes + 0.035 * cloud + 0.012 * grain, 0, 0.3)
slate, chalk = np.array([0x20, 0x43, 0x38]) / 255, np.array([0xD8, 0xDC, 0xCF]) / 255
picture = slate + (chalk - slate) * haze[..., None]
folder = Path(__file__).resolve().parents[2] / "art/textures/school_slate"
folder.mkdir(parents=True, exist_ok=True)
Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save(folder / "color.jpg", quality=88, optimize=True)
