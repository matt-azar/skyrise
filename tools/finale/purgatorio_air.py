#!/usr/bin/env python3
"""Two tiles for the sky and the sea of Purgatorio, into art/textures/purgatorio_air/.

waves.png    red and green are the slope of the water, blue its height
clouds.png   red is torn cloud, green heaped cloud, blue fine grain
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/purgatorio_air"
SIZE = 512
RNG = np.random.default_rng(80)


def spectrum(weigh):
    """Noise that repeats, by how strong each wave length is."""
    k = np.fft.fftfreq(SIZE) * SIZE
    kx, ky = np.meshgrid(k, k)
    far = np.hypot(kx, ky)
    far[0, 0] = 1
    waves = np.fft.fft2(RNG.standard_normal((SIZE, SIZE))) * weigh(kx, ky, far)
    waves[0, 0] = 0
    return waves, kx, ky


def even(a, low=0.2, high=99.8):
    a = (a - np.percentile(a, low)) / (np.percentile(a, high) - np.percentile(a, low))
    return np.clip(a, 0, 1)


def waves():
    way = lambda kx, ky, far: 0.25 + np.maximum((kx * 0.45 + ky * 0.9) / far, 0) ** 2
    s, kx, ky = spectrum(lambda kx, ky, far: far ** -1.9 * np.exp(-(3.0 / far) ** 2) * np.exp(-(far / 120) ** 2) * way(kx, ky, far))
    height = np.fft.ifft2(s).real
    across, along = np.fft.ifft2(s * 1j * kx).real, np.fft.ifft2(s * 1j * ky).real
    steep = 3.2 * max(across.std(), along.std())
    return np.dstack([np.clip(across / steep * 0.5 + 0.5, 0, 1), np.clip(along / steep * 0.5 + 0.5, 0, 1), even(height)])


def fbm(power, first=2.0):
    s, _, _ = spectrum(lambda kx, ky, far: far ** -power * (far >= first))
    return np.fft.ifft2(s).real


def bend(a, by, much):
    """Moves each dot of a tile along another tile, which tears soft noise into threads."""
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    dx, dy = np.roll(by, 1, 1) - np.roll(by, -1, 1), np.roll(by, 1, 0) - np.roll(by, -1, 0)
    scale = much / max(np.abs(dx).std(), np.abs(dy).std())
    return a[(y + dx * scale).round().astype(int) % SIZE, (x - dy * scale).round().astype(int) % SIZE]


def clouds():
    torn = bend(fbm(1.75), fbm(2.6), 13)
    heaps = np.zeros((SIZE, SIZE))
    y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    for count, strength in ((7, 1.0), (15, 0.5), (31, 0.26), (63, 0.13)):
        dots = (np.stack(np.meshgrid(range(count), range(count)), -1).reshape(-1, 2) + RNG.random((count * count, 2))) / count
        near = np.full((SIZE, SIZE), 9.0)
        for px, py in dots:
            dx, dy = np.abs(x - px), np.abs(y - py)
            near = np.minimum(near, np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)))
        heaps += (1 - np.clip(near * count, 0, 1)) * strength
    return np.dstack([even(torn), even(heaps + even(fbm(2.2)) * 0.5), even(fbm(1.0, 20))])


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, made in (("waves", waves()), ("clouds", clouds())):
        Image.fromarray((made * 255).round().astype(np.uint8)).save(OUT / f"{name}.png")
