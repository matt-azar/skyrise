#!/usr/bin/env python3
"""The smoke of 82: a block of noise that repeats in all three ways, as 64 slices in art/textures/p82_smoke/noise.png.

red is billowing smoke, green broad drifts, blue thin veins
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

OUT = Path(__file__).resolve().parents[2] / "art/textures/p82_smoke"
N = 64
RNG = np.random.default_rng(82)
K = np.stack(np.meshgrid(*[np.fft.fftfreq(N) * N] * 3, indexing="ij"))
FAR = np.sqrt((K ** 2).sum(0))
FAR[0, 0, 0] = 1


def band(low, high, power):
    w = FAR ** -power * (FAR >= low) * (FAR < high)
    a = np.fft.ifftn(np.fft.fftn(RNG.standard_normal((N, N, N))) * w).real
    return a / a.std()


def even(a):
    low, high = np.percentile(a, [0.5, 99.5])
    return np.clip((a - low) / (high - low), 0, 1)


def torn(a, much):
    by = [band(1.5, 6, 1.5) for _ in range(3)]
    at = np.stack(np.meshgrid(*[np.arange(N)] * 3, indexing="ij")).astype(float)
    return map_coordinates(a, [at[i] + by[i] * much for i in range(3)], order=1, mode="grid-wrap")


if __name__ == "__main__":
    puffs = sum((1 - np.abs(band(low, high, 1.0)) * 0.9) * strength for low, high, strength in ((1.8, 4, 1.0), (4, 9, 0.55), (9, 20, 0.28)))
    red = even(torn(puffs, 1.6) + band(1.5, 5, 2.0) * 0.5)
    green = even(torn(band(1, 5, 1.8), 2.0))
    blue = even(-np.abs(torn(band(2, 9, 1.4), 3.0))) ** 3
    sheet = np.zeros((512, 512, 3))
    for i in range(N):
        y, x = divmod(i, 8)
        sheet[y * N:y * N + N, x * N:x * N + N] = np.dstack([red[i], green[i], blue[i]])
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((sheet * 255).round().astype(np.uint8)).save(OUT / "noise.png")
