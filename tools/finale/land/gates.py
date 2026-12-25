#!/usr/bin/env python3
"""The carved doorways between levels: a round arch in stepped orders, and the slab that shuts it.

One pair for each set, used by game/finale/finale_gate.gd. The opening is 1.4 m wide and 2.4 m tall.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

SPRING = 1.7 # Where the arch begins.


def opening(p, half, spring=SPRING):
    """How far a point is from an arched hole, seen from the front."""
    x, y = p[:, 0], p[:, 1] - spring
    return np.where(y > 0, np.hypot(x, y), np.abs(x)) - half


def portal(p, worn, twist):
    x, y, z = p.T
    d = np.maximum(np.maximum(opening(p, 1.5), z - 0.3), -1.45 - z)
    d = join(d, box(p, (-1.62, -0.3, -1.4), (1.62, 0.32, 0.42), 0.03))
    d = cut(d, opening(p, 0.7))
    for i, (half, front) in enumerate([(0.86, -0.06), (1.06, 0.08), (1.26, 0.2)]):
        d = cut(d, np.maximum(opening(p, half), front - z))
        # A round bar in the corner of each step. Every second one is twisted like rope.
        o = opening(p, half - 0.075)
        along = np.where(y > SPRING, np.arctan2(y - SPRING, np.abs(x)) * half + SPRING, y)
        around_ = np.arctan2(z - front - 0.06, o)
        bar = np.hypot(o, z - front - 0.06) - 0.085 - (0.018 * np.sin(around_ * 3 + along * 16) if i % 2 == twist else 0)
        d = np.minimum(d, np.maximum(bar, 0.3 - y))
        # Capitals and bases.
        for low, high, wide in ((SPRING - 0.16, SPRING, 0.13), (0.3, 0.42, 0.12)):
            d = np.minimum(d, np.maximum(np.hypot(o, z - front - 0.06) - wide + 0.25 * np.abs(y - high) * (low > 1), np.maximum(low - y, y - high)))
    # Beads along the outer edge, and a rim over it.
    o = opening(p, 1.4)
    along = np.where(y > SPRING, np.arctan2(y - SPRING, x) * 1.4, y)
    bead = (along / 0.17) - np.round(along / 0.17)
    d = np.minimum(d, np.maximum(np.sqrt(o ** 2 + (bead * 0.17) ** 2 + (z - 0.3) ** 2) - 0.062, 0.42 - y))
    d = np.minimum(d, np.maximum(np.hypot(opening(p, 1.53), z - 0.24) - 0.075, 0.3 - y))
    return rough(p, d, worn, 0.7, 3, 4) if worn else d


def slab(p, worn, rays):
    x, y, z = p.T
    d = box(p, (-0.72, 0, -0.08), (0.72, 2.42, 0.03), 0.01)
    r, a = np.hypot(x, y - 1.55), np.arctan2(y - 1.55, x)
    front = np.abs(z - 0.03)
    for ring in (0.16, 0.5, 0.56):
        d = np.minimum(d, np.hypot(r - ring, front) - 0.028)
    leaf = np.abs((a / (2 * np.pi) * rays) % 1 - 0.5) * 2 # Petals or flames between the rings.
    wave = 0.2 + 0.24 * leaf ** (0.6 if rays < 12 else 1.4)
    d = np.minimum(d, np.maximum(np.maximum(r - wave - 0.03, 0.2 - r), z - 0.075))
    for side in (-0.33, 0.33):
        panel = np.maximum(np.abs(x - side) - 0.24, np.abs(y - 0.5) - 0.34)
        d = np.minimum(d, np.hypot(panel, front) - 0.03)
        d = np.minimum(d, np.sqrt((x - side) ** 2 + (y - 0.5) ** 2 + ((z - 0.03) * 1.6) ** 2) - 0.12 - 0.03 * np.cos(4 * np.arctan2(y - 0.5, x - side)))
    return rough(p, d, worn, 0.5, 8, 3) if worn else d


def heaven(p):
    """Paradiso: the same doorway, smooth, with a painter's sun round it."""
    x, y, z = p.T
    d = portal(p, 0, 0)
    o = opening(p, 1.5)
    turn = np.arctan2(np.abs(x), y - SPRING) # 0 at the top.
    n = np.round(turn / np.pi * 28)
    off = (turn - n * np.pi / 28) * (1.5 + o)
    tall = np.where(n % 2 == 0, 0.62, 0.4)
    ray = np.maximum(np.abs(off - 0.03 * np.sin(o * 11) * (n % 2)) - 0.075 * np.clip(1 - o / tall, 0, 1), np.maximum(np.abs(z + 0.1) - 0.045, -o))
    return np.minimum(d, np.where(y > SPRING - 0.1, ray * 0.7, 9))


def gilded(p, _):
    x, y, z = p.T
    bars = np.min([np.hypot(opening(p, half - 0.075), z - front - 0.06) for half, front in ((0.86, -0.06), (1.06, 0.08), (1.26, 0.2))], axis=0) < 0.106
    return (bars | (opening(p, 1.33) > 0) | (y < 0.33)).astype(float)


ORBITS = [0.05, 0.12, 0.19, 0.26, 0.33, 0.4, 0.47, 0.54, 0.61]


def spheres(p):
    """The nine heavens as rings, a star on each, over a field of small stars."""
    x, y, z = p.T
    d = box(p, (-0.72, 0, -0.08), (0.72, 2.42, 0.03), 0.01)
    r, a = np.hypot(x, y - 1.55), np.arctan2(y - 1.55, x)
    for i, ring in enumerate(ORBITS):
        d = np.minimum(d, np.hypot(r - ring, z - 0.03) - 0.011)
        at = 2.4 * i + 0.6
        d = np.minimum(d, np.sqrt((x - np.cos(at) * ring) ** 2 + (y - 1.55 - np.sin(at) * ring) ** 2 + (z - 0.03) ** 2) - 0.026)
    d = np.minimum(d, _stars(p))
    return np.minimum(d, np.hypot(np.maximum(np.abs(x) - 0.66, np.abs(y - 1.21) - 1.15), z - 0.03) - 0.02)


def _stars(p):
    x, y, z = p.T
    sx, sy = x / 0.17, y / 0.17 + 0.5 * (np.round(x / 0.17) % 2)
    qx, qy = (sx - np.round(sx)) * 0.17, (sy - np.round(sy)) * 0.17
    star = np.sqrt(qx ** 2 + qy ** 2) - 0.018 - 0.013 * np.cos(5 * np.arctan2(qx, qy))
    low = (np.hypot(x, y - 1.55) > 0.68) & (np.abs(x) < 0.6) & (y > 0.12) & (y < 2.3)
    return np.where(low, np.maximum(star, np.abs(z - 0.03) - 0.014), 9)


def silvered(p, _):
    return (p[:, 2] > 0.0345).astype(float)


if __name__ == "__main__":
    carve("gate_paradiso", heaven, ((-2.2, -0.1, -1.55), (2.2, 4.0, 0.6)), cell=0.02, faces=46000, solid=300, chunk=1000, paint=gilded)
    carve("slab_paradiso", spheres, ((-0.8, -0.1, -0.15), (0.8, 2.5, 0.2)), cell=0.0105, faces=30000, solid=100, chunk=1000, paint=silvered)
    for kind, worn, twist, rays in (("inferno", 0.05, 1, 9), ("purgatorio", 0.012, 0, 16)):
        carve("gate_" + kind, lambda p: portal(p, worn, twist), ((-1.8, -0.1, -1.55), (1.8, 3.5, 0.6)), cell=0.026, faces=26000, solid=300, chunk=1000)
        carve("slab_" + kind, lambda p: slab(p, worn * 0.6, rays), ((-0.8, -0.1, -0.15), (0.8, 2.5, 0.25)), cell=0.016, faces=9000, solid=100, chunk=1000)
