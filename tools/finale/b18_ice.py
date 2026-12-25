#!/usr/bin/env python3
"""Draws the ice of B18: art/textures/finale_ice/, tiles of 10 m by 10 m.

  cracks.png   red: the long cracks. green: the fine ones. blue: white planes that lean away below a crack
  frost.png    red: ferns and grains of frost. green: bubbles, in stacks. blue: where drifting snow lies
  normal.png   how uneven the surface is
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

N, SIZE = 1024, 10.0
OUT = Path(__file__).resolve().parents[2] / "art/textures/finale_ice"
dice = np.random.default_rng(1818)
Y, X = np.meshgrid(np.arange(N) * SIZE / N, np.arange(N) * SIZE / N, indexing="ij")


def cloud(wide, octaves=4):
    """Lumps from about -1 to 1 that repeat."""
    total = 0
    for o in range(octaves):
        g = gaussian_filter(dice.normal(size=(N, N)), wide / 2 ** o * N / SIZE, mode="wrap")
        total = total + g / g.std() / 2 ** o
    return total / 2.2


def cells(count, warp, shake):
    """How far each dot is from the edge between two cells, which cell it is in, and the way to its middle."""
    seeds = dice.uniform(0, SIZE, (count, 2))
    every = np.concatenate([seeds + [a, b] for a in (-SIZE, 0, SIZE) for b in (-SIZE, 0, SIZE)])
    p = np.stack([X + cloud(shake) * warp, Y + cloud(shake) * warp], -1)
    far, near = cKDTree(every).query(p.reshape(-1, 2), k=2)
    a, b = every[near[:, 0]], every[near[:, 1]]
    way = (b - a) / np.linalg.norm(b - a, axis=1, keepdims=True)
    edge = (((a + b) / 2 - p.reshape(-1, 2)) * way).sum(1)
    return edge.reshape(N, N), (near[:, 0] % count).reshape(N, N), way.reshape(N, N, 2)


def cracks():
    edge, which, _ = cells(17, 0.28, 0.9)
    wide = 0.012 + 0.022 * np.clip(cloud(1.6, 2) + 0.4, 0, 1.5)
    red = np.exp(-(edge / wide) ** 1.3) * np.clip(0.75 + 0.5 * cloud(1.2, 2), 0.1, 1)
    plane = np.exp(-edge / (0.10 + 0.55 * dice.uniform(0, 1, 17)[which] ** 2)) * dice.uniform(0.0, 1, 17)[which]
    plane *= np.clip(0.55 + 0.45 * cloud(0.35, 4), 0, 1) # Feathered, as it breaks.
    small, _, _ = cells(210, 0.13, 0.35)
    tiny, _, _ = cells(1500, 0.05, 0.12)
    green = np.exp(-small / 0.007) * np.clip(cloud(1.1, 3) * 0.8 + 0.25, 0, 1) + 0.5 * np.exp(-tiny / 0.005) * np.clip(cloud(0.9, 3) - 0.35, 0, 1)
    # Stars, where something struck.
    for _ in range(5):
        cx, cy = dice.uniform(0, SIZE, 2)
        dx, dy = (X - cx + SIZE / 2) % SIZE - SIZE / 2, (Y - cy + SIZE / 2) % SIZE - SIZE / 2
        r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
        rays = np.abs(np.sin(a * dice.integers(4, 7) + 1.5 * np.sin(r * 3) + dice.uniform(0, 6)))
        green += np.exp(-rays * r / 0.012) * np.exp(-r / 0.38) * 0.9
        red += np.exp(-r / 0.05) * 0.5
    return np.stack([red, green, plane], -1)


def frost():
    warp = cloud(0.5, 4)
    fern = np.clip(1 - 2.6 * np.abs(cloud(0.22, 5)), 0, 1) ** 2 * 0.55 + np.clip(cloud(0.09, 4) * 0.5 + 0.4, 0, 1) * 0.65
    red = np.clip(fern * np.clip(cloud(0.7, 4) * 0.9 + 0.35, 0, 1) * 1.4, 0, 1)
    bubbles = np.zeros((N, N))
    for _ in range(46): # They rise in clusters.
        cx, cy = dice.uniform(0, SIZE, 2)
        for _ in range(dice.integers(4, 26)):
            x, y = cx + dice.normal(0, 0.16), cy + dice.normal(0, 0.16)
            r = 0.012 + 0.05 * dice.random() ** 3
            i0, j0, w = int(y * N / SIZE), int(x * N / SIZE), int(r * N / SIZE) + 3
            for i in range(i0 - w, i0 + w + 1):
                for j in range(j0 - w, j0 + w + 1):
                    d = np.hypot(i * SIZE / N - y, j * SIZE / N - x) / r
                    if d < 1.15:
                        bubbles[i % N, j % N] = max(bubbles[i % N, j % N], np.clip((1.15 - d) / 0.15, 0, 1) * (0.35 + 0.65 * d ** 4))
    drift = np.clip(cloud(1.5, 5) * 0.42 + 0.5 + 0.10 * np.sin((Y * 1.2 + warp * 0.6) * 2 * np.pi), 0, 1)
    drift = np.clip((drift - drift.mean()) / drift.std() * 0.251 + 0.459, 0, 1) # The shaders count on how much there is.
    return np.stack([red, bubbles, drift], -1)


def save(name, a):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)


if __name__ == "__main__":
    c, f = cracks(), frost()
    save("cracks", c)
    save("frost", f)
    high = cloud(0.8, 4) * 0.016 + cloud(0.12, 3) * 0.0022 - np.clip(c[..., 0], 0, 1) * 0.006 + f[..., 0] * 0.004
    e = SIZE / N
    dx, dy = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) / (2 * e), (np.roll(high, -1, 0) - np.roll(high, 1, 0)) / (2 * e)
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    save("normal", n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5)
