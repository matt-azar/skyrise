#!/usr/bin/env python3
"""A low pine on the rim of 81 that the wind from the sea has bent toward the mountain (its -X).
Into art/models/finale_rock/p81_pine.glb: `part_trunk` and `part_needles`, whose red is how open, green and blue the way to a needle's side, and alpha how far out."""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

TRUNK = [((0.05, -0.3, 0), 0.17), ((0.0, 0.1, 0), 0.14), ((0.16, 0.5, 0.05), 0.115), ((0.05, 0.95, 0.12), 0.10), ((-0.28, 1.35, 0.02), 0.085), ((-0.75, 1.62, -0.10), 0.066), ((-1.25, 1.78, -0.02), 0.045), ((-1.75, 1.98, 0.08), 0.022)]
LIMBS = [[(-0.05, 1.12, 0.1), (0.05, 1.5, 0.42), (-0.4, 1.78, 0.75), (-0.95, 1.92, 0.9)], [(-0.3, 1.36, 0.02), (-0.45, 1.78, -0.35), (-0.95, 2.08, -0.62), (-1.5, 2.2, -0.7)], [(-0.7, 1.6, -0.1), (-0.85, 1.98, 0.1), (-1.3, 2.32, 0.25), (-1.8, 2.45, 0.3)],
         [(-0.9, 1.67, -0.08), (-1.3, 1.55, -0.45), (-1.8, 1.62, -0.7), (-2.2, 1.7, -0.75)], [(0.12, 0.7, 0.08), (0.5, 0.86, 0.1), (0.72, 1.08, 0.02)]] # The last is dead.


def wood(p):
    path, r = zip(*TRUNK)
    d = tube(p, path, r)
    for i, limb in enumerate(LIMBS):
        d = join(d, tube(p, limb, np.linspace(0.055 if i < 4 else 0.04, 0.014, len(limb))), k=0.05)
    turn = np.arctan2(p[:, 2] - 0.05, p[:, 0]) * 5 + p[:, 1] * 7 # Twisted grain.
    return d + 0.010 * np.sin(turn) + 0.012 * noise(p, 0.10, 5, 3)


def _way(v):
    """A direction as two numbers from 0 to 1. p81_pine.gdshader reads it."""
    v = v / np.abs(v).sum()
    if v[2] < 0:
        v[:2] = (1 - np.abs(v[1::-1])) * np.where(v[:2] < 0, -1, 1)
    return v[:2] * 0.5 + 0.5


def needles(own):
    """Tufts of short blades along the outer half of every limb, flattened by the wind."""
    centers = []
    for limb in LIMBS[:4] + [[t[0] for t in TRUNK[5:]]]:
        limb = np.array(limb)
        far = np.linspace(0.35, 1.0, 11) * (len(limb) - 1)
        for t in far:
            i = min(int(t), len(limb) - 2)
            at = limb[i] + (limb[i + 1] - limb[i]) * (t - i)
            for _ in range(9):
                centers.append(at + own.normal(0, 1, 3) * [0.17, 0.05, 0.17] + [-0.06, 0.05, 0])
    centers = np.array(centers)
    middle = centers.mean(0)
    v, n, c, f = [], [], [], []
    for at in centers:
        for _ in range(26):
            way = own.normal(0, 1, 3) + [-0.7, 0.55, 0]
            way /= np.linalg.norm(way)
            long = own.uniform(0.06, 0.13)
            root = at + own.normal(0, 1, 3) * [0.055, 0.03, 0.055]
            side = np.cross(way, own.normal(0, 1, 3))
            side = side / np.linalg.norm(side) * 0.0036
            k = len(v) * 3
            v.append([root - side, root + side, root + way * long])
            up = (at - middle) * [0.6, 2.4, 0.6] + way * 0.4 + [0, 0.35, 0]
            n.append(np.tile(up / np.linalg.norm(up), (3, 1)))
            open_ = np.clip(0.55 + (at[1] - middle[1]) * 1.1 + own.uniform(-0.12, 0.12), 0.25, 1)
            c.append([[open_ * 0.7, *_way(-side), 0], [open_ * 0.7, *_way(side), 0], [open_, 0.5, 0.5, 1]])
            f.append([k, k + 1, k + 2])
    return np.concatenate(v), np.concatenate(n), np.concatenate(c).astype(float), np.array(f)


if __name__ == "__main__":
    import fast_simplification
    from skimage.measure import marching_cubes
    low, cell = np.array([-2.35, -0.3, -1.0]), 0.022
    count = np.ceil((np.array([1.0, 2.6, 1.1]) - low) / cell).astype(int)
    field = np.empty(count, np.float32)
    yz = np.stack(np.meshgrid(low[1] + np.arange(count[1]) * cell, low[2] + np.arange(count[2]) * cell, indexing="ij"), -1).reshape(-1, 2)
    for i in range(count[0]):
        field[i] = wood(np.column_stack([np.full(len(yz), low[0] + i * cell), yz])).reshape(count[1:])
    v, f, _, _ = marching_cubes(field, 0.0)
    v, f = fast_simplification.simplify((v * cell + low).astype(np.float32), f[:, ::-1].astype(np.int32), target_reduction=1 - 5200 / len(f), agg=3)
    n = np.column_stack([wood(v + np.eye(3)[k] * 0.012) - wood(v - np.eye(3)[k] * 0.012) for k in range(3)])
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    a, b, c = (v[f[:, k]] for k in range(3))
    if (np.cross(b - a, c - a) * n[f[:, 0]]).sum() < 0:
        f = f[:, ::-1]
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(0.75 - 0.35 * (v[:, 1] > 1.5) + 0.2 * n[:, 1], 0.2, 1)
    print(len(f), write("p81_pine", [("part_trunk", v, n, color, f), ("part_needles", *needles(np.random.default_rng(6)))]) // 1024, "KB")
