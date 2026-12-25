#!/usr/bin/env python3
"""95, the Empyrean: the empty seat of the rose, and the lapis leaf that the elevator stands in.

Everything else there is light and is made by shaders in game/props/finale/paradiso/d95_*.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

HEART = (0, 34, 50) # The same as in d95.gdshaderinc.
SEAT = 7.0 # How far south of the elevator the seat stands.


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def shell(p, middle, wide, low, high, grow, reach, flutes, thick):
    """A petal that stands round an axis, open in front. Its top falls from `high` behind to `low` at the arms."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2] - middle
    a, r = np.arctan2(x, -z), np.hypot(x, z)
    top = low + (high - low) * smooth(1.25, 0.12, np.abs(a)) ** 1.15 - 0.07 * np.exp(-(a / 0.09) ** 2)
    near_top = np.clip(1 - (top - y) / 0.34, 0, 1)
    out = wide + grow * y + 0.17 * near_top ** 2
    ribs = 0.020 * np.abs(np.sin(a * flutes)) * smooth(0.1, 0.5, top - y)
    wall = np.abs(r - out + ribs) - thick * (0.75 + 0.5 * near_top)
    edge = np.maximum(y - top, (np.abs(a) - reach) * r)
    k = 0.04
    return np.maximum(wall, edge) + k * 0.25 * np.exp(-np.abs(wall - edge) / k), top


def seat(p):
    x, y, z = p.T
    a, r = np.arctan2(x, -z), np.hypot(x, z)
    foot = np.maximum(r - 1.12 - 0.09 * np.cos(a * 9), np.abs(y - 0.05) - 0.07)
    foot = join(foot, np.maximum(r - 0.95 - 0.07 * np.cos(a * 9 + np.pi), np.abs(y - 0.15) - 0.06), k=0.03)
    base = np.maximum(r - 0.60 - 0.05 * np.cos(a * 18) * (y < 0.36) - 0.06 * smooth(0.3, 0.42, y), np.abs(y - 0.24) - 0.21)
    inner, _ = shell(p, -0.02, 0.60, 0.74, 2.05, 0.05, 1.95, 7, 0.038)
    outer, _ = shell(p, -0.10, 0.70, 0.50, 2.55, 0.09, 1.45, 5, 0.045)
    return join(foot, base, inner, outer, k=0.035) * 0.8


def seat_gilt(p, n):
    x, y, z = p.T
    gilt = np.zeros(len(p))
    for middle, low, high in ((-0.02, 0.74, 2.05), (-0.10, 0.50, 2.55)):
        a = np.arctan2(x, -(z - middle))
        top = low + (high - low) * smooth(1.25, 0.12, np.abs(a)) ** 1.15 - 0.07 * np.exp(-(a / 0.09) ** 2)
        gilt = np.maximum(gilt, np.exp(-((y - top) / 0.035) ** 2))
    return np.maximum(gilt, np.exp(-((y - 0.2) / 0.02) ** 2) * (np.hypot(x, z) > 0.8))


LEAVES = [(0.0, 5.9, 2.5), (-2.3, 4.9, 1.95), (2.3, 4.9, 1.95), (-4.3, 3.7, 1.6), (4.3, 3.7, 1.6)]


def front(x):
    """Flat round the doors, then bending forward to the shore."""
    return 1.34 + 0.055 * np.maximum(np.abs(x) - 1.35, 0) ** 2


def leaf(p):
    x, y, z = p.T
    depth = z - front(x)
    whole = np.full(len(p), 1e3)
    for i, (at, high, wide) in enumerate(LEAVES):
        t = np.clip(y / high, 0, 1.2)
        half = wide * np.sqrt(np.clip(1 - t ** 2.6, 0, 1)) * (0.86 + 0.14 * np.sin(np.pi * np.clip(t, 0, 1)))
        off = np.abs(x - at)
        inside = np.maximum((off - half) * 0.7, y - high)
        rib = 0.10 * np.exp(-(off / 0.07) ** 2) * (y > 3.0 if i == 0 else y > 0.1) + 0.018 * np.abs(np.sin((off * 5 + y * 1.3)))
        lip = 0.14 * smooth(-0.35, 0.0, inside)
        back = 0.0 if i == 0 else -0.10 - 0.12 * (i > 2)
        thick = np.maximum(depth - back - rib - lip, -(z + 1.75) + 0.02 * at * at)
        whole = np.minimum(whole, np.maximum(inside, thick))
    # Nine rings over the doors.
    r = np.hypot(x, y - 1.15)
    for k in range(9):
        ring = np.hypot(r - 1.72 - 0.17 * k, depth - 0.02) - 0.034
        whole = np.minimum(whole, np.maximum(ring, 1.0 - y))
    flat = box(p, (-1.32, -1, 1.33), (1.32, 2.86, 2.4))
    shaft = box(p, (-1.23, -1, -1.4), (1.23, 2.9, 1.17))
    door = box(p, (-0.66, -1, 1.0), (0.66, 2.26, 2.4))
    return -np.minimum(np.minimum(np.minimum(-whole, flat), shaft), door) * 0.8


def leaf_gilt(p, n):
    x, y, z = p.T
    r = np.hypot(x, y - 1.15)
    depth = z - front(x)
    k = (r - 1.72) / 0.17
    gilt = ((np.abs(k - np.round(k)) * 0.17 < 0.04) & (k > -0.4) & (k < 8.4) & (y > 0.95) & (depth > 0.0)).astype(float)
    for at, high, wide in LEAVES:
        t = np.clip(y / high, 0, 1.2)
        half = wide * np.sqrt(np.clip(1 - t ** 2.6, 0, 1)) * (0.86 + 0.14 * np.sin(np.pi * np.clip(t, 0, 1)))
        inside = np.maximum((np.abs(x - at) - half) * 0.7, y - high)
        gilt = np.maximum(gilt, np.exp(-((inside + 0.03) / 0.045) ** 2) * (z > 0))
    return gilt


if __name__ == "__main__":
    which = sys.argv[1:] or ["seat", "leaf"]
    if "seat" in which: # Its own middle is 0.
        carve("p95_seat", seat, ((-1.35, -0.06, -1.35), (1.35, 2.75, 1.35)), cell=0.022, keys=[Key((0, 34, 43), 200, 0.3)], faces=42000, solid=1500, chunk=1000, paint=seat_gilt)
    if "leaf" in which:
        carve("p95_leaf", leaf, ((-6.1, -0.1, -2.0), (6.1, 6.2, 3.6)), cell=0.055, keys=[Key(HEART, 200, 0.3)], faces=60000, solid=3000, chunk=1000, paint=leaf_gilt)
