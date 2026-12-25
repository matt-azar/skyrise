#!/usr/bin/env python3
"""Draws how the paint on the old signs has worn, as a tile: red is bare patches, green is the streaks
that rain leaves under them, and blue is fine speckle. Each is spread evenly from 0 to 255, so that a
shader can ask for the worst fifth of the metal and get a fifth.
"""
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 512
OUT = Path(__file__).resolve().parents[2] / "art/textures/casino_neon/wear.png"
dice = np.random.default_rng(1961)


def cloud(across, up, slope=1.4):
    """Noise that repeats at the edges, with features stretched across and up."""
    fx, fy = np.meshgrid(np.fft.fftfreq(SIZE) * SIZE, np.fft.fftfreq(SIZE) * SIZE)
    far = np.sqrt((fx * across) ** 2 + (fy * up) ** 2) + 1.5
    return np.real(np.fft.ifft2(np.fft.fft2(dice.normal(size=(SIZE, SIZE))) / far ** slope))


def spread(x):
    order = np.empty(x.size)
    order[np.argsort(x, axis=None)] = np.linspace(0, 255, x.size)
    return order.reshape(x.shape)


patches = spread(cloud(1, 1, 1.5))
streaks = spread(cloud(0.28, 3.2, 1.5) + 0.0)
speckle = spread(cloud(0.05, 0.05, 1.0) + 0.0)
OUT.parent.mkdir(parents=True, exist_ok=True)
Image.fromarray(np.dstack([patches, streaks, speckle]).round().astype(np.uint8)).save(OUT)
