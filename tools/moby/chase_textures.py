#!/usr/bin/env python3
"""Paints the sea's detail, spray and wood grain for the chase, in art/models/moby_chase/.

  tools/moby/chase_textures.py

sea.webp: red is foam lace, green a soft cloud, blue and alpha the slope of ripples. All of it repeats.
spray.webp: four puffs of spray. grain.webp: gray wood grain, along V.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT = Path(__file__).resolve().parents[2] / "art/models/moby_chase"
dice = np.random.default_rng(47)


def cloud(n, power, seed, low=1.0):
    """Noise that repeats, from a spectrum."""
    r = np.random.default_rng(seed)
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n, indexing="ij"))
    spectrum = np.where(f >= low, 1 / np.maximum(f, 1) ** power, 0) * np.exp(2j * np.pi * r.random((n, n)))
    x = np.fft.ifft2(spectrum).real
    return x / x.std()


def lace(n, points, seed):
    """Foam as it lies on the sea: thin walls between round holes."""
    r = np.random.default_rng(seed)
    p = r.random((points, 2))
    tree = cKDTree(np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)]))
    yy, xx = np.meshgrid(np.arange(n) / n, np.arange(n) / n, indexing="ij")
    bend = 0.012
    q = np.stack([yy + bend * cloud(n, 1.6, seed + 1), xx + bend * cloud(n, 1.6, seed + 2)], -1)
    d, _ = tree.query(q.reshape(-1, 2), k=2)
    wall = (d[:, 1] - d[:, 0]).reshape(n, n) * np.sqrt(points)
    return np.exp(-(wall / 0.16) ** 1.2)


def sea(n=512):
    foam = np.maximum(lace(n, 150, 1) * 0.95, lace(n, 520, 5) * 0.75) * np.clip(0.72 + 0.28 * cloud(n, 1.4, 9), 0.15, 1.3)
    foam += 0.10 * cloud(n, 0.6, 12, 20)
    soft = 0.5 + 0.18 * cloud(n, 1.7, 21)
    # Ripples: mostly along one way, with sharp crests
    h = -np.abs(cloud(n, 1.75, 31, 4)) * 0.6 + cloud(n, 1.9, 33, 3) * 0.6
    h = gaussian_filter(h, 0.8, mode="wrap")
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    s = 0.22 / max(gx.std(), gy.std())
    picture = np.stack([foam, soft, 0.5 - 0.5 * np.tanh(gx * s), 0.5 - 0.5 * np.tanh(gy * s)], -1)
    Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype("u1"), "RGBA").save(OUT / "sea.webp", lossless=False, quality=88, method=6, exact=True, alpha_quality=88)


def spray(n=256):
    sheet = np.zeros((2 * n, 2 * n))
    yy, xx = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
    for k in range(4):
        d = np.hypot(yy, xx) + 0.16 * cloud(n, 1.7, 60 + k)
        if k < 2:  # Mist
            a = np.clip(1.05 - d * 1.15, 0, 1) ** 1.5 * np.clip(0.75 + 0.3 * cloud(n, 1.5, 70 + k), 0.1, 1.2)
        else:  # Drops thrown out from the middle
            a = np.clip(0.75 - d, 0, 1) ** 2 * 0.8
            for _ in range(150):  # Streaks, thinning out, so that no puff has an edge
                y0, x0, t = dice.normal(0, 0.36), dice.normal(0, 0.26), dice.normal(0, 0.35)
                r = min(np.hypot(y0, x0), 0.93)
                s = dice.uniform(0.007, 0.024) * (1.25 - r)
                along = ((yy - y0) * np.cos(t) + (xx - x0) * np.sin(t)) / dice.uniform(1.5, 4)
                across = -(yy - y0) * np.sin(t) + (xx - x0) * np.cos(t)
                a = np.maximum(a, dice.uniform(0.3, 1) * (1 - 0.6 * r) * np.clip(1.6 - np.hypot(along, across) / s, 0, 1))
        a *= np.clip((1 - np.maximum(np.abs(yy), np.abs(xx))) * 8, 0, 1)
        sheet[(k // 2) * n:(k // 2 + 1) * n, (k % 2) * n:(k % 2 + 1) * n] = a
    a = (np.clip(sheet, 0, 1) * 255).astype("u1")
    Image.merge("RGBA", [Image.new("L", a.shape, 255)] * 3 + [Image.fromarray(a)]).save(OUT / "spray.webp", quality=80, method=6, exact=True)


def grain(n=512):
    x = np.arange(n) / n
    lines = cloud(n, 0.9, 81, 6)[0] * 0.5 + cloud(n, 1.5, 83, 2)[0] * 0.5
    warp = 14 * cloud(n, 2.1, 85, 1)
    yy, xx = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    f = np.interp((xx + warp) % n, np.arange(n), lines)
    pores = gaussian_filter(np.random.default_rng(4).random((n, n)), (9, 0.6), mode="wrap")
    pores = (pores - pores.mean()) / pores.std()
    g = 0.76 + 0.075 * f + 0.05 * pores + 0.05 * cloud(n, 1.8, 88)
    Image.fromarray((np.clip(g, 0, 1) * 255).astype("u1")).convert("RGB").save(OUT / "grain.webp", quality=82, method=6)


sea()
spray()
grain()
