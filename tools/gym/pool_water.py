#!/usr/bin/env python3
"""Works out how sunlight bends through a rippled surface, for the club's pool.

  python3 tools/gym/pool_water.py

Writes art/textures/gym_pool/: `net.png`, the net of light on the bottom, and
`waves.png`, how the surface leans (red, green) and how high it is (blue). Both
repeat without a seam. Two copies of each drift across each other in the shaders.
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/gym_pool"
SIZE = 512
dice = np.random.default_rng(64)


def surface(low, high, fall):
    """Waves with `low` to `high` crests across the tile."""
    f = np.fft.fftfreq(SIZE, 1 / SIZE)
    kx, ky = np.meshgrid(f, f)
    k = np.hypot(kx, ky)
    loud = np.where((k >= low) & (k <= high), 1.0 / np.maximum(k, 1) ** fall, 0)
    spectrum = loud * np.exp(2j * np.pi * dice.random((SIZE, SIZE))) * dice.rayleigh(1, (SIZE, SIZE))
    height = np.fft.ifft2(spectrum).real
    height /= height.std()
    back = np.fft.fft2(height)
    lean_x = np.fft.ifft2(2j * np.pi * kx * back).real
    lean_y = np.fft.ifft2(2j * np.pi * ky * back).real
    return height, lean_x, lean_y # Lean for each whole tile across.


def net():
    height, lean_x, lean_y = surface(5, 12, 1.2)
    # Send a fine grid of rays down, and count where they land.
    fine = 6
    axis = (np.arange(SIZE * fine) + 0.5) / fine
    from scipy.ndimage import map_coordinates
    total = np.zeros((SIZE, SIZE))
    for part in np.array_split(axis, 12):
        x, y = np.meshgrid(axis, part)
        lx = map_coordinates(lean_x, [y, x], order=1, mode="wrap")
        ly = map_coordinates(lean_y, [y, x], order=1, mode="wrap")
        depth = 0.42
        px, py = (x - lx * depth) % SIZE, (y - ly * depth) % SIZE
        total += np.histogram2d(py.ravel(), px.ravel(), bins=SIZE, range=[[0, SIZE], [0, SIZE]])[0]
    light = total / total.mean()
    soft = np.fft.fft2(light)
    f = np.fft.fftfreq(SIZE)
    fx, fy = np.meshgrid(f, f)
    light = np.fft.ifft2(soft * np.exp(-(fx ** 2 + fy ** 2) * 60)).real
    print("net", light.min(), np.percentile(light, 50), light.max())
    # Most of it is darker than even light, the lines are many times brighter.
    return np.clip((light / 3.2), 0, 1) ** 0.6


OUT.mkdir(parents=True, exist_ok=True)
Image.fromarray((net() * 255).astype("uint8")).save(OUT / "net.png", optimize=True)
height, lean_x, lean_y = surface(3, 40, 2.2)
scale = max(np.percentile(np.abs(lean_x), 99.5), np.percentile(np.abs(lean_y), 99.5))
stack = np.stack([lean_x / scale, lean_y / scale, height / 3.5], 2)
Image.fromarray((np.clip(stack * 0.5 + 0.5, 0, 1) * 255).astype("uint8")).save(OUT / "waves.png", optimize=True)
