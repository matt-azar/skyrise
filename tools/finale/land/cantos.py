#!/usr/bin/env python3
"""The stones that carry the poem, one form for each set, for game/finale/finale_canto.gd.

A leaning slab of dark stone, a marble stele with a vine and a shell, and a pane of lapis in a
gilded frame. All stand at 0, face +Z, and leave a flat place for the letters: its size and
place are also in FORMS in finale_canto.gd.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

LEAN = np.radians(9)


def slab(p):
    """Inferno. Split from the rock, with one face dressed."""
    q = np.column_stack([p[:, 0], p[:, 1] * np.cos(LEAN) - p[:, 2] * np.sin(LEAN), p[:, 1] * np.sin(LEAN) + p[:, 2] * np.cos(LEAN)])
    x, y, z = q.T
    edge = 0.05 * noise(np.column_stack([y + x * 2, x * 0, z * 0.5]), 0.45, 5, 2)
    body = np.maximum(np.maximum(np.abs(x) - 0.63 - edge - 0.02 * (y < 0.5), np.abs(z + 0.13) - 0.13), np.maximum(-0.3 - y, y - 1.78 + 0.13 * x + 0.05 * noise(q, 0.4, 3, 3)))
    body = np.maximum(body, (x * 0.75 + (y - 1.86) * 0.66)) # A corner is gone.
    body = rough(q, body, 0.1, 0.33, 7, 4)
    # The dressed face, sunk a little, with the strokes of a flat chisel.
    face = np.maximum(np.maximum(np.abs(x) - 0.525 + 0.012 * noise(q, 0.12, 13, 2), np.abs(y - 0.93) - 0.655 + 0.012 * noise(q, 0.12, 14, 2)), -z - 0.004)
    strokes = 0.0016 * np.sin((x + y * 0.35 + 0.02 * noise(q, 0.2, 9, 2)) * 210)
    body = np.minimum(body, np.maximum(np.maximum(np.abs(x) - 0.545, np.abs(y - 0.93) - 0.675), np.abs(z + 0.1) - 0.1))
    body = cut(body, face + strokes)
    for i, (sx, sz, r) in enumerate([(-0.5, 0.1, 0.13), (-0.28, 0.17, 0.08), (0.46, 0.09, 0.16), (0.62, -0.1, 0.12), (0.2, 0.2, 0.06), (-0.66, -0.12, 0.1), (0.05, -0.33, 0.17), (-0.4, -0.3, 0.15)]):
        stone = box(p - np.array([sx, 0, sz]), (-r, -0.1, -r * 0.8), (r, r * 0.9, r * 0.8), r * 0.35)
        body = np.minimum(body, rough(p, stone, 0.05, 0.16, 20 + i, 3))
    return body


def dressed(p, normal):
    """0 where the chisel went, 1 where the stone broke."""
    y, z = p[:, 1] * np.cos(LEAN) - p[:, 2] * np.sin(LEAN), p[:, 1] * np.sin(LEAN) + p[:, 2] * np.cos(LEAN)
    return 1.0 - ((np.abs(z + 0.004) < 0.006) & (np.abs(p[:, 0]) < 0.53) & (np.abs(y - 0.93) < 0.66))


def vine(s, t, long):
    """A stem that winds along s, with a leaf in each bend. Gives how high it stands, 0 to 1."""
    turn = s / long
    swing = 0.021 * np.sin(2 * np.pi * turn)
    stem = 1 - np.abs(t - swing) / 0.0075
    high = np.sqrt(np.clip(stem, 0, 1)) * 0.7
    bend = np.round(turn * 2 - 0.5) # Two bends in each wave.
    side = np.where(bend % 2 == 0, 1.0, -1.0)
    ds = s - (bend + 0.5) * long / 2
    dt = (t + side * 0.012) * -side # From the stem into its hollow.
    a, r = np.arctan2(ds, dt + 0.016), np.hypot(ds, dt + 0.016)
    lobes = 0.034 * (0.72 + 0.28 * np.abs(np.cos(a * 2.5))) * (np.abs(a) < 2.4)
    leaf = np.clip(1 - r / np.maximum(lobes, 1e-4), 0, 1)
    ribs = 0.8 + 0.2 * np.abs(np.cos(a * 2.5)) ** 0.5
    return np.maximum(high, np.sqrt(leaf) * ribs)


def stele(p):
    """Purgatorio. A round head with a pilgrim's shell, and a vine round the words."""
    x, y, z = p.T
    half, spring = 0.55, 1.23
    arch = np.where(y > spring, np.hypot(x, y - spring), np.abs(x)) - half
    d = np.maximum(np.maximum(arch, np.abs(z + 0.07) - 0.07), -y)
    d = np.minimum(d, box(p, (-0.64, -0.1, -0.21), (0.64, 0.13, 0.08), 0.012))
    d = np.minimum(d, box(p, (-0.595, 0.12, -0.17), (0.595, 0.175, 0.04), 0.018))
    # Sunk fields with a rounded edge between them.
    words = np.maximum(np.abs(x) - 0.435, np.abs(y - 0.75) - 0.475)
    head = np.maximum(np.hypot(x, y - 1.275) - 0.44, 1.275 - y)
    d = cut(d, np.maximum(words, -0.012 - z), k=0.004)
    d = cut(d, np.maximum(head, -0.03 - z), k=0.004)
    for at in (words - 0.012, arch + 0.012):
        d = np.minimum(d, np.maximum(np.hypot(at, z) - 0.009, 0.17 - y))
    sides = np.where(y < spring - 0.0, vine(y - 0.2, np.abs(x) - 0.4975, 0.178), 0)
    angle = np.arctan2(y - spring, np.abs(x))
    round_ = np.where(y >= spring, vine(angle * 0.4975 + (spring - 0.2), np.hypot(x, y - spring) - 0.4975, 0.178), 0)
    d = d - 0.017 * np.maximum(sides, round_) * np.clip((z + 0.03) / 0.02, 0, 1) * (np.abs(d) < 0.05) * (y > 0.2)
    # The shell: ribs that open like a fan from its hinge.
    r, a = np.hypot(x, y - 1.3), np.arctan2(x, y - 1.3)
    rib = np.abs(np.cos(a * 6.5))
    shape = 0.35 + 0.024 * rib - 0.05 * np.abs(a) ** 2 * 0.6
    bowl = np.clip(1 - (r / np.maximum(shape, 0.01)) ** 2.4, 0, 1)
    shell = np.maximum(z + 0.03 - (0.045 * bowl ** 0.6 + 0.02 * rib * np.clip(r / 0.2, 0, 1) * bowl ** 0.3), np.maximum(r - shape, np.abs(a) - 1.45))
    d = np.minimum(d, np.maximum(shell * 0.6, -0.04 - z))
    d = np.minimum(d, box(p, (-0.085, 1.28, -0.04), (0.085, 1.32, 0.005), 0.01))
    return rough(p, d, 0.004, 0.09, 3, 3)


def pointed(x, y, half, spring=1.02, c=0.24):
    return np.where(y > spring, np.hypot(np.abs(x) + c, y - spring) - half - c, np.abs(x) - half)


def pane():
    """Paradiso: the lapis, a flat pane. Its frame is a model of its own, which hides its edge."""
    angle = np.linspace(0, np.arccos(0.24 / 0.74), 24)
    side = np.column_stack([np.cos(angle) * 0.74 - 0.24, 1.02 + np.sin(angle) * 0.74])
    outline = np.concatenate([[[-0.5, 0.13], [0.5, 0.13]], side, side[-2::-1] * [-1, 1]])
    n = len(outline)
    v, normals, f = [], [], []
    for z, way in ((0.0, 1), (-0.04, -1)):
        start = len(v) * n
        v.append(np.column_stack([outline, np.full(n, z)]))
        normals.append(np.tile([0, 0, way], (n, 1)))
        f += [[start, start + i + 1, start + i][::way] for i in range(1, n - 1)]
    return np.concatenate(v), np.concatenate(normals), np.array(f)


def frame(p):
    x, y, z = p.T
    edge = pointed(x, y, 0.505)
    along = np.where(y > 1.02, 1.02 + np.arctan2(y - 1.02, np.abs(x) + 0.24) * 0.745, y)
    ground = 0.12 - y
    around_ = np.arctan2(z - 0.005, edge - 0.018)
    d = np.hypot(edge - 0.018, z - 0.005) - 0.026 - 0.004 * np.sin(around_ * 3 + along * 95) # A cord.
    d = np.minimum(d, np.maximum(np.abs(edge - 0.018) - 0.024, np.abs(z + 0.03) - 0.03))
    bead = along / 0.034 - np.round(along / 0.034)
    d = np.minimum(d, np.sqrt((edge + 0.024) ** 2 + (bead * 0.034) ** 2 + (z - 0.003) ** 2) - 0.0095)
    d = np.maximum(d, ground)
    # Flames along the outside, as on a painter's halo, longer toward the point.
    step = 0.082
    n = np.round((along - 0.04) / step - 0.5)
    ds = along - 0.04 - (n + 0.5) * step
    out = edge - 0.03
    tall = 0.03 + 0.05 * np.clip((along - 0.75) / 0.9, 0, 1)
    flame = np.maximum(np.abs(ds - 0.006 * np.sin(out * 90)) - 0.026 * np.clip(1 - out / tall, 0, 1) ** 0.8, np.maximum(np.abs(z + 0.012) - 0.009, -out))
    d = np.minimum(d, np.maximum(flame, 0.55 - y) * 0.7)
    # The foot: three steps, each narrower than the one below.
    for low, high, half, deep in ((0.0, 0.05, 0.62, 0.2), (0.05, 0.09, 0.58, 0.16), (0.09, 0.135, 0.54, 0.11)):
        d = np.minimum(d, box(p, (-half, low - 0.05 * (low == 0), -deep), (half, high, deep), 0.012))
    return d


if __name__ == "__main__":
    asked = sys.argv[1:] or ["inferno", "purgatorio", "paradiso"]
    if "inferno" in asked:
        carve("canto_inferno", slab, ((-0.85, -0.12, -0.75), (0.85, 1.95, 0.45)), cell=0.0135, faces=20000, solid=60, chunk=1000, paint=dressed)
    if "purgatorio" in asked:
        carve("canto_purgatorio", stele, ((-0.68, -0.12, -0.25), (0.68, 1.82, 0.12)), cell=0.0062, faces=34000, solid=60, chunk=1000)
    if "paradiso" in asked:
        v, normals, f = pane()
        write("canto_paradiso", [("part_0_0", v, normals, np.tile([1.0, 1, 1, 1], (len(v), 1)), f)])
        carve("canto_paradiso_frame", frame, ((-0.68, -0.06, -0.24), (0.68, 1.92, 0.24)), cell=0.0068, faces=26000, solid=60, chunk=1000)
