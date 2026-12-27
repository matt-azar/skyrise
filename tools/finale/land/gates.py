#!/usr/bin/env python3
"""The carved doorways between levels: a round arch in stepped orders, and the slab that shuts it.

One pair for each set, used by game/finale/finale_gate.gd. The opening is 1.4 m wide and 2.4 m tall.
Paradiso's is built in gate_paradiso.py. Name a set to make only its pair: `gates.py paradiso`.
`gates.py foot` makes the footing that finale_footing puts under one on uneven ground.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
import gate_paradiso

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


def foot(p):
    """What the right side of a gate and its guard stand on where the ground falls away. It is let into the ground, and only its edge is seen."""
    d = box(p, (0.74, -1.1, -1.5), (2.5, -0.13, 0.66), 0.03)
    d = np.minimum(d, box(p, (0.72, -0.2, -1.5), (2.42, 0.03, 0.58), 0.03))
    joints = np.minimum(np.abs(p[:, 0] - 1.62), np.abs(p[:, 2] + 0.42)) # Four stones.
    return rough(p, np.maximum(d, 0.028 - np.hypot(joints, d)), 0.03, 0.5, 5, 4)


if __name__ == "__main__":
    asked = sys.argv[1:] or ["paradiso", "inferno", "purgatorio", "foot"]
    if "foot" in asked:
        carve("gate_foot", foot, ((0.6, -1.0, -1.6), (2.65, 0.2, 0.8)), cell=0.035, faces=5000, solid=100, chunk=1000)
    if "paradiso" in asked:
        gate_paradiso.make("gate_paradiso", gate_paradiso.gate(), write)
        gate_paradiso.make("slab_paradiso", gate_paradiso.slab(), write)
    for kind, worn, twist, rays in (("inferno", 0.05, 1, 9), ("purgatorio", 0.012, 0, 16)):
        if kind not in asked:
            continue
        carve("gate_" + kind, lambda p: portal(p, worn, twist), ((-1.8, -0.1, -1.55), (1.8, 3.5, 0.6)), cell=0.026, faces=26000, solid=300, chunk=1000)
        carve("slab_" + kind, lambda p: slab(p, worn * 0.6, rays), ((-0.8, -0.1, -0.15), (0.8, 2.5, 0.25)), cell=0.016, faces=9000, solid=100, chunk=1000)
