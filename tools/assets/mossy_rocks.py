#!/usr/bin/env python3
"""Shapes two groups of gray rocks with moss on top, for the greenhouse.

  python3 tools/assets/mossy_rocks.py [--sketch DIR]
"""
import math

import fast_simplification
import numpy as np
from scipy.spatial import ConvexHull

from soft_toys import BIG, Mesh, main, tone

# Where each stone stands, how wide, high and deep it is above the ground, and how it is turned. Meters.
FIVE = [((0, 0), (1.05, 0.38, 0.77), 28), ((0.42, -0.28), (0.8, 0.3, 0.68), 80), ((0.46, 0.3), (0.76, 0.33, 0.6), 113),
    ((0.1, 0.2), (0.7, 0.2, 0.6), 85), ((-0.32, 0.4), (0.74, 0.25, 0.64), 152)]
FOUR = [((0, 0), (1.05, 0.42, 0.85), 156), ((-0.6, 0.02), (0.43, 0.17, 0.4), 139), ((0.24, 0.42), (0.36, 0.13, 0.32), 48),
    ((0.58, 0.36), (0.72, 0.27, 0.52), 88)]


def waves(p, seed, size):
    """Soft noise from -1 to 1."""
    dice = np.random.default_rng(seed)
    out = np.zeros(len(p))
    for i in range(14):
        out += np.sin(p @ (dice.normal(size=3) * size * (1 + i / 7)) + dice.uniform(0, 7)) / (1 + i / 7)
    return out / 5


def ball(rows=70):
    """Points spread evenly over a sphere, and the faces between them."""
    n = rows * rows
    i = np.arange(n) + 0.5
    y, a = 1 - 2 * i / n, i * math.pi * (1 + math.sqrt(5))
    p = np.stack([np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)], 1)
    f = ConvexHull(p).simplices
    out = np.einsum("ij,ij->i", np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), p[f[:, 0]]) > 0
    f[~out] = f[~out][:, ::-1]
    return p, f


def normals(p, f):
    n = np.zeros_like(p)
    for i in range(3):
        np.add.at(n, f[:, i], np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]))
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def stone(out, at, size, turn, seed, faces):
    dice = np.random.default_rng(seed)
    d, f = ball()
    # A stone is a ball cut by flat breaks, their edges a little worn.
    cuts = dice.normal(size=(15, 3))
    cuts /= np.linalg.norm(cuts, axis=1, keepdims=True)
    near = np.maximum(d @ cuts.T, 0.02) / dice.uniform(0.66, 0.92, 15)
    r = 1 / (np.sum(near ** 14, 1) + 1) ** (1 / 14)
    r *= 1 + 0.035 * waves(d, seed + 1, 4) + 0.014 * waves(d, seed + 2, 13)
    p = d * r[:, None]
    p = (p - (p.max(0) + p.min(0)) / 2) / np.ptp(p, axis=0)
    w, h, z = size
    p = p * [w, h * 1.6, z] + [0, h * 0.2, 0]
    n = normals(p, f)
    # Moss grows where rain stays, thickest in the middle of its patch.
    moss = np.clip((n[:, 1] - 0.52 + 0.3 * waves(p, seed + 3, 9) + 0.12 * waves(p, seed + 4, 30)) * 3.2, 0, 1)
    p = p + n * (moss * (0.016 + 0.006 * waves(p, seed + 5, 45)))[:, None]
    n = normals(p, f)
    q, g = fast_simplification.simplify(p.astype(np.float32), f.astype(np.int32), target_count=faces)
    from scipy.spatial import cKDTree
    k = cKDTree(p).query(q)[1]
    keep = q[g][:, :, 1].max(1) > -0.03
    g = g[keep]
    used, g = np.unique(g, return_inverse=True)
    g, q, k = g.reshape(-1, 3), q[used], k[used]
    grain = waves(p, seed + 6, 22)[k]
    gray = tone("858479") * (0.88 + 0.2 * grain + 0.1 * waves(p, seed + 7, 6)[k])[:, None]
    lichen = np.clip(waves(p, seed + 8, 14)[k] * 3 - 1.7, 0, 1)[:, None]
    gray = gray * (1 - lichen * 0.6) + tone("a3a58c") * lichen * 0.6
    green = tone("4d6128") * (0.85 + 0.3 * waves(p, seed + 9, 26)[k])[:, None] + tone("1a1804") * np.clip(waves(p, seed + 10, 7)[k], 0, 1)[:, None]
    m = np.clip(moss[k] * 2.2, 0, 1)[:, None]
    color = np.clip(gray * (1 - m) + green * m, 0, 1)
    shade = np.clip(0.35 + q[:, 1] / h * 1.3, 0.3, 1)
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    spin = np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])
    out.add((q @ spin + [at[0], 0, at[1]]) * BIG, n[k] @ spin, np.hstack([color, 0.9 + 0.1 * m]), np.stack([shade, shade * 0], 1), g)


def group(stones, seed):
    out = Mesh()
    for i, (at, size, turn) in enumerate(stones):
        stone(out, at, size, turn, seed + i * 20, int(1500 * size[0]))
    return out


SETS = {"rocks": ("mossy_rocks", "Two groups of rocks with moss", {"five": lambda: group(FIVE, 3), "four": lambda: group(FOUR, 204)})}

if __name__ == "__main__":
    main(SETS, "tools/assets/mossy_rocks.py")
