#!/usr/bin/env python3
"""What stands on the page of 92: the well of ink, the quill in it, and a snail as scribes drew them in margins.

  tools/finale/land/p92_things.py [well] [quill] [snail]
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from rock import *

RADIUS = 4.0 # Of the ink.


def well(p):
    """A low rim: a round molding, a row of beads, and ivy that winds round it."""
    x, y, z = p.T
    r, a = np.hypot(x, z), np.arctan2(z, x)
    o = r - RADIUS - 0.42
    d = np.maximum(np.abs(o) - 0.42, np.abs(y - 0.05) - 0.20) - 0.02
    d = join(d, np.hypot(o, y - 0.30) - 0.215, k=0.06)
    d = cut(d, np.hypot(o - 0.31, y - 0.265) - 0.055, k=0.02)
    d = cut(d, np.hypot(o + 0.31, y - 0.265) - 0.055, k=0.02)
    n = a / (2 * np.pi) * 132
    bead = np.sqrt(((n - np.round(n)) / 132 * 2 * np.pi * r) ** 2 + (o - 0.40) ** 2 + (y - 0.19) ** 2) - 0.075
    d = np.minimum(d, bead)
    # The ivy lies over the round.
    turns = 24
    at = a / (2 * np.pi) * turns
    way = 0.13 * np.sin(at * 2 * np.pi)
    lat = np.arctan2(o, y - 0.30) * 0.215 # Across the round, in meters.
    top = np.hypot(o, y - 0.30) - 0.215
    stem = np.hypot(lat - way, top) - 0.030
    d = np.minimum(d, np.where(y > 0.2, stem, 9))
    k = at * 2 - 0.5
    near = np.round(k)
    side = np.where(near % 2 == 0, -1.0, 1.0)
    u = (k - near) / (turns * 2) * 2 * np.pi * (RADIUS + 0.42)
    v = lat - side * 0.07
    b = np.arctan2(u, v * side)
    leaf = np.hypot(u, v) - 0.145 * (0.60 + 0.40 * np.abs(np.cos(b * 1.5))) * (1 + 0.25 * np.cos(b))
    rib = 0.030 - 0.10 * np.clip(leaf + 0.10, 0, 0.1) - 0.012 * (np.abs(u) < 0.012)
    d = np.minimum(d, np.where(y > 0.22, np.maximum(leaf * 0.6, np.abs(top) - rib), 9))
    return d


def raised(p, _):
    """Gold on the ivy and the beads, lapis between. It goes over from one to the other slowly enough for the points of the mesh."""
    x, y, z = p.T
    r, a = np.hypot(x, z), np.arctan2(z, x)
    o = r - RADIUS - 0.42
    at = a / (2 * np.pi) * 24
    lat = np.arctan2(o, y - 0.30) * 0.215
    stem = np.abs(lat - 0.13 * np.sin(at * 2 * np.pi)) - 0.040
    k = at * 2 - 0.5
    near = np.round(k)
    side = np.where(near % 2 == 0, -1.0, 1.0)
    u, v = (k - near) / 48 * 2 * np.pi * (RADIUS + 0.42), lat - side * 0.07
    b = np.arctan2(u, v * side)
    leaf = np.hypot(u, v) - 0.150 * (0.60 + 0.40 * np.abs(np.cos(b * 1.5))) * (1 + 0.25 * np.cos(b))
    ivy = np.clip(0.5 - np.minimum(stem, leaf) * 9, 0, 1)
    band = np.clip((1.25 - np.abs(np.arctan2(o, y - 0.30))) * 4, 0, 1) * np.clip((y - 0.24) * 25, 0, 1)
    return np.maximum(ivy, 1 - band)


def quill():
    """A swan's feather, 17 m long, standing on its nib at 0. The vane is a thin sheet with splits in it."""
    import p92 as land
    parts = []
    long, bare = 17.0, 4.4
    curve = lambda t: np.stack([1.5 * (t / long) ** 2 * long * 0.16, t, 0.5 * np.sin(t / long * 2.2)], -1)
    # The shaft, cut to a nib below.
    t = np.linspace(0, long * 0.985, 90)
    a = np.linspace(0, 2 * np.pi, 13)
    thick = np.interp(t, [0, 0.25, 1.0, 1.6, 4.4, 10, long], [0.012, 0.05, 0.14, 0.215, 0.20, 0.11, 0.015])
    ring = np.stack([np.cos(a), np.zeros(13), np.sin(a)], -1)
    p = curve(t)[:, None] + ring[None] * thick[:, None, None] * np.where((t < 1.5)[:, None, None] & (ring[None, :, 2:3] > 0.1), 0.25, 1.0)
    n = np.broadcast_to(ring[None], p.shape).reshape(-1, 3)
    c = np.ones((len(n), 4))
    c[:, 3] = np.repeat((t < 1.9).astype(float), 13)
    parts.append(("shaft", p.reshape(-1, 3), n, c, np.column_stack([np.tile(a / 6.283, 90), np.repeat(t / long, 13)]), land.net(90, 13)))
    own = np.random.default_rng(5)
    for side in (-1, 1):
        m, k = 420, 14
        t = np.linspace(bare, long, m)
        v = np.linspace(0, 1, k)
        tt, vv = np.meshgrid(t, v, indexing="ij")
        u = (tt - bare) / (long - bare)
        wide = (1.55 if side > 0 else 1.05) * np.sin(np.pi * np.clip(0.03 + 0.97 * u, 0, 1) ** 0.66) ** 0.62
        # Splits: here and there the barbs part and the edge draws back.
        split = np.zeros(m)
        for at in own.uniform(bare + 0.6, long - 1.5, 9):
            split += np.exp(-np.abs(t - at) / 0.05) * own.uniform(0.35, 0.85) + 0.35 * np.exp(-np.clip(t - at, 0, 9) / 0.5) * (t > at)
        edge = wide * (1 - np.clip(split, 0, 0.9)[:, None] * vv ** 2 * 0.75)
        sweep = 1.25 * vv * wide # Barbs run up and outward.
        q = curve(np.minimum(tt + sweep * 0.55 * (1 - u * 0.6), long + 0.35))
        q[..., 0] += side * vv * edge
        q[..., 2] += -0.42 * vv ** 1.6 * wide * 0.6 + 0.007 * np.sin(tt * 26 + vv * 5) * vv + 0.05 * np.sin(tt * 3.1 + side)
        du, dv = np.gradient(q, axis=0), np.gradient(q, axis=1)
        normal = np.cross(du, dv)
        normal /= np.maximum(np.linalg.norm(normal, axis=-1, keepdims=True), 1e-9)
        shade = 0.72 + 0.28 * vv - 0.10 * (0.5 + 0.5 * np.sin(tt * 26 + vv * 5)) * vv
        color = np.ones((m * k, 4))
        color[:, 0] = shade.ravel()
        color[:, 3] = 0
        parts.append((f"vane_{'a' if side < 0 else 'b'}", q.reshape(-1, 3), normal.reshape(-1, 3), color, np.column_stack([vv.ravel(), u.ravel()]), land.net(m, k)))
    land.write_uv("p92_quill", parts)


def shell(p):
    """The snail's house: a rising spiral of rounds, ribbed."""
    q = p - np.array([0.0, 0.86, -0.12])
    x, y, z = q.T
    r, a = np.hypot(y, z) + 1e-6, np.arctan2(y, z)
    d = np.full(len(p), 9.0)
    for lap in range(-1, 4):
        turn = a + lap * 2 * np.pi
        # A spiral that grows by the same share with each turn.
        grow = np.exp(-0.205 * (turn + 1.2))
        ok = turn > -2.4
        mid = 0.52 * grow
        tube_ = np.hypot(r - mid, np.abs(x) * 0.92) - 0.40 * grow * (1 + 0.035 * np.cos(turn * 16)) 
        d = np.minimum(d, np.where(ok, tube_, 9))
    return d * 0.8


def soft(p):
    """The snail itself: a long foot, a raised neck, four horns, and a cowl."""
    x, y, z = p.T
    d = tube(p, [(0, 0.10, -1.55), (0, 0.17, -0.9), (0, 0.24, 0.1), (0, 0.26, 0.85), (0, 0.62, 1.32), (0, 0.98, 1.52)], [0.04, 0.16, 0.27, 0.27, 0.215, 0.18])
    foot = np.hypot(np.maximum(np.sqrt((x / 0.42) ** 2 + ((z + 0.12) / 1.62) ** 2) * 0.42 - 0.36, 0), np.maximum(np.abs(y - 0.07) - 0.01, 0)) - 0.06 # With a round edge.
    d = join(d, foot, k=0.12)
    d = join(d, sphere(p, (0, 1.05, 1.60), 0.20), k=0.1)
    for side in (-1, 1):
        d = join(d, tube(p, [(side * 0.08, 1.16, 1.62), (side * 0.20, 1.50, 1.78), (side * 0.27, 1.72, 1.80)], [0.045, 0.03, 0.026]), k=0.04)
        d = np.minimum(d, sphere(p, (side * 0.275, 1.76, 1.80), 0.055))
        d = join(d, tube(p, [(side * 0.09, 0.98, 1.74), (side * 0.15, 0.88, 1.98)], [0.035, 0.022]), k=0.03)
    # Wrinkles, but none on the foot, which is too thin for them.
    d = d + 0.009 * np.sin(z * 34 + np.sin(x * 9) * 2) * (y < 1.0) * np.clip((y - 0.15) * 9, 0, 1)
    return d


def horned(p, _):
    return np.where(p[:, 1] > 1.69, 1.0, 0.0)


if __name__ == "__main__":
    asked = sys.argv[1:] or ["well", "quill", "snail"]
    if "quill" in asked:
        quill()
    if "well" in asked:
        carve("p92_well", well, ((-5.1, -0.2, -5.1), (5.1, 0.7, 5.1)), cell=0.036, faces=110000, solid=900, chunk=5.2, paint=raised)
    if "snail" in asked:
        carve("p92_shell", shell, ((-0.6, 0.0, -1.3), (0.6, 1.9, 1.1)), cell=0.024, faces=14000, solid=60, chunk=1000, paint=lambda p, n: (np.abs(p[:, 0]) > 0.0).astype(float))
        carve("p92_snail", soft, ((-0.6, -0.1, -1.8), (0.6, 1.95, 2.15)), cell=0.024, faces=12000, solid=60, chunk=1000, paint=horned)
