#!/usr/bin/env python3
"""Carves what stands on B15: tombs and their lids, the dark tomb, its stair and the sleepers below.

  tools/finale/b15_things.py [--look]    art/models/finale_rock/b15_things.glb, one node for each thing

A tomb lies along Z with its foot at -Z, 2.36 m long, 1.12 wide and 0.95 high. A lid lies on y = 0. Everything is a
distance function, as the land is. The points' red is how open they are, green how hot the fire keeps them, and
alpha is 0 where letters or leaf may show.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.ndimage import gaussian_filter, map_coordinates

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import b15 as land
from rock import ROOT, box, cut, noise, write

PARTS = []
X, Z, TALL = 0.56, 1.18, 0.95
WALL, BASE = 0.155, 0.15


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def add(name, place, low, high, cell, faces, hot=None, others=None):
    """Turns a distance function into a mesh. `others` gives shade but isn't carved."""
    import fast_simplification
    from skimage.measure import marching_cubes
    low, high = np.array(low, float), np.array(high, float)
    count = np.ceil((high - low) / cell).astype(int) + 1
    grid = np.stack(np.meshgrid(*[low[i] + np.arange(count[i]) * cell for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
    field = np.concatenate([place(part) for part in np.array_split(grid, 12)]).reshape(count)
    points, tris, _, _ = marching_cubes(field, 0.0)
    points = (points * cell + low).astype(np.float32)
    v, f = fast_simplification.simplify(points, tris[:, ::-1].astype(np.int32), target_reduction=1 - min(1, faces / len(tris)), agg=5) if len(tris) > faces else (points, tris[:, ::-1])
    e = cell * 0.7
    n = np.column_stack([place(v + np.eye(3)[i] * e) - place(v - np.eye(3)[i] * e) for i in range(3)])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    a, b, c = (v[f[:, i]] for i in range(3))
    if ((np.cross(b - a, c - a) * n[f].sum(1)).sum(1) > 0).mean() < 0.5:
        f = f[:, ::-1]
    every = place if others is None else lambda p: np.minimum(place(p), others(p))
    open_ = np.ones(len(v))
    for reach, amount in ((0.03, 0.25), (0.08, 0.25), (0.22, 0.25), (0.5, 0.2)):
        open_ -= amount * np.clip(1 - every(v + n * reach) / reach, 0, 1)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(open_, 0.05, 1)
    color[:, 1] = 0 if hot is None else np.clip(hot(v, n), 0, 1)
    color[:, 2] = 0
    PARTS.append((name, v, n, color, f))
    print(name, len(f), flush=True)


# Reliefs: how far the stone stands out, by place on the side (u along it, v up).

def figure_relief(name, high, dots=200, deep=0.34, lowest=0.0):
    """A sculpted figure pressed flat against the ground of a relief."""
    scene = trimesh.load(ROOT / f"art/models/finale_figures/{name}.glb", process=False)
    mesh = trimesh.util.concatenate([g for g in scene.geometry.values()]) if hasattr(scene, "geometry") else scene
    p, _ = trimesh.sample.sample_surface(mesh, 700000, seed=1)
    p = p[p[:, 1] >= lowest]
    scale = high / (p[:, 1].max() - lowest)
    x, y, z = p[:, 0] * scale, (p[:, 1] - lowest) * scale, p[:, 2] * scale
    wide = 0.42
    picture = np.full((int(high * dots) + 1, int(wide * dots) + 1), -9.0)
    i, j = np.clip((y * dots).astype(int), 0, picture.shape[0] - 1), ((x + wide / 2) * dots).astype(int)
    ok = (j >= 0) & (j < picture.shape[1])
    order = np.argsort(z[ok])
    picture[i[ok][order], j[ok][order]] = z[ok][order]
    some = picture > -8
    back = np.percentile(picture[some], 15)
    picture = np.where(some, np.clip((picture - back) * deep + 0.028, 0.012, 0.085), 0)

    def at(u, v):
        return map_coordinates(picture, [v * dots, (u + wide / 2) * dots], order=1, cval=0.0)

    return at


def sculpt():
    names = ["standing_robed", "standing_hooded", "b10_poet_a", "b13_clerk", "b15_praying", "b13_waster", "b10_listener", "b15_despair"]
    return [figure_relief(n, 0.56) for n in names if (ROOT / f"art/models/finale_figures/{n}.glb").exists()]


FIGURES = []


def arcade(u, v, side):
    """Seven arches on columns, with one of the dead in each."""
    every = 0.32
    k = np.floor(u / every + 0.5)
    w = u - k * every
    out = np.zeros_like(u)
    inside = (np.abs(u) < every * 3.5) & (v > 0.15) & (v < 0.86)
    arch = np.where(v > 0.68, np.hypot(w, (v - 0.68)), np.abs(w))
    hollow = smooth(0.128 - arch, 0, 0.012) * inside
    out -= 0.055 * hollow
    out += 0.016 * smooth(0.012 - np.abs(arch - 0.139), 0, 0.006) * inside # The moulding of the arch.
    column = np.abs(np.abs(w) - every / 2)
    out += 0.030 * np.sqrt(np.clip(1 - (column / 0.024) ** 2, 0, 1)) * (v > 0.17) * (v < 0.67) * (np.abs(u) < every * 3.62)
    out += 0.036 * (column < 0.036) * (((v > 0.635) & (v < 0.69)) | ((v > 0.15) & (v < 0.19))) * (np.abs(u) < every * 3.65)
    for i in range(7): # Nobody reaches past the edge of their arch, or they and its columns together stand out too far to be carved.
        mine = (k == i - 3) & inside
        if mine.any():
            out[mine] += smooth(0.128 - arch[mine], 0, 0.012) * FIGURES[(i * 3 + (5 if side > 0 else 0)) % len(FIGURES)](w[mine], v[mine] - 0.175)
    return out


def strigils(u, v, side):
    """The waving flutes of late Roman tombs, with a wreath in the middle and a pillar at each end."""
    field = (np.abs(u) < 0.98) & (v > 0.18) & (v < 0.84)
    t = (v - 0.51) / 0.33
    wave = u * np.sign(u + 1e-9) + 0.075 * np.sin(t * np.pi / 2 * 1.9)
    out = -0.036 * np.clip(np.abs(np.sin(np.pi * wave / 0.088)), 0.12, 1) * field + 0.02 * field
    r = np.hypot(u, v - 0.51)
    ring = smooth(0.315 - r, 0, 0.012)
    out = out * (1 - ring)
    a = np.arctan2(v - 0.51, u)
    leaves = 0.5 + 0.5 * np.sin(a * 22 + np.sign(np.sin(a * 11)) * (r - 0.275) * 40)
    out += np.where((r > 0.235) & (r < 0.315), 0.022 + 0.022 * leaves * np.sqrt(np.clip(1 - ((r - 0.275) / 0.04) ** 2, 0, 1)), 0)
    disc = r < 0.235
    out = np.where(disc, -0.03, out)
    if disc.any():
        out[disc] += BUST(u[disc], v[disc] - 0.285) * 1.15
    end = np.abs(np.abs(u) - 1.06)
    out += 0.03 * (end < 0.055) * (v > 0.15) * (v < 0.87) * (0.7 + 0.3 * np.abs(np.cos(np.pi * end / 0.022)))
    return out


BUST = None


def garlands(u, v, side):
    """Swags of leaves and fruit between rosettes, and a plate for a name."""
    out = np.zeros_like(u)
    for middle in (-0.74, 0.74):
        w = u - middle
        hang = 0.62 - 0.2 * np.clip(1 - (w / 0.33) ** 2, 0, 1)
        thick = 0.03 + 0.04 * np.clip(1 - (w / 0.33) ** 2, 0, 1)
        lump = 0.7 + 0.3 * np.sin(w * 95) * np.sin((v - hang) * 80 + 1)
        out = np.maximum(out, 0.062 * np.sqrt(np.clip(1 - ((v - hang) / thick) ** 2, 0, 1)) * lump * (np.abs(w) < 0.33))
        r, a = np.hypot(w, v - 0.68), np.arctan2(v - 0.68, w)
        petal = (0.6 + 0.4 * np.abs(np.cos(a * 3))) * 0.095
        out = np.maximum(out, 0.045 * smooth(petal - r, 0, 0.02) * (0.6 + 0.4 * np.cos(a * 6) ** 2) + 0.02 * (r < 0.026))
        for end in (-0.33, 0.33): # Ribbons.
            q = w - end + 0.02 * np.sin(v * 40)
            out = np.maximum(out, 0.028 * smooth(0.028 - np.abs(q), 0, 0.012) * (v > 0.3) * (v < 0.66))
    plate = np.maximum(np.abs(u) - 0.30, np.abs(v - 0.52) - 0.21)
    ears = np.maximum(np.abs(v - 0.52) - np.clip((np.abs(u) - 0.28) * 1.1, 0, 0.2), np.abs(u) - 0.40)
    plate = np.minimum(plate, ears)
    out = np.where(plate < 0, 0.03 + 0.016 * smooth(plate, -0.03, -0.018), out)
    rows = np.abs(((v - 0.36) / 0.075) % 1 - 0.5) < 0.24 # Letters that nobody can read any more.
    marks = (np.sin(u * 173) * np.sin(u * 91 + np.floor((v - 0.36) / 0.075) * 2.1) > 0.12) & rows & (np.abs(u) < 0.24) & (np.abs(v - 0.52) < 0.15)
    return out - 0.012 * marks


def roundels(u, v, side):
    """Three rings knotted together, each with a cross in it, cut in the northern way."""
    out = np.zeros_like(u)
    for i, middle in enumerate((-0.66, 0.0, 0.66)):
        w, h = u - middle, v - 0.51
        r, a = np.hypot(w, h), np.arctan2(h, w)
        band = np.sqrt(np.clip(1 - ((r - 0.27) / 0.038) ** 2, 0, 1))
        out = np.maximum(out, 0.045 * band * (0.72 + 0.28 * np.cos(a * 16 + (r - 0.27) * 60)))
        lobe = np.minimum(np.hypot(np.abs(w) - 0.10, h), np.hypot(w, np.abs(h) - 0.10)) - 0.088
        out = np.where((lobe < 0) & (r < 0.24), -0.035, out)
        cross = np.minimum(np.maximum(np.abs(w) - 0.017 - 0.13 * np.abs(h) ** 1.2, np.abs(h) - 0.165), np.maximum(np.abs(h) - 0.017 - 0.13 * np.abs(w) ** 1.2, np.abs(w) - 0.165))
        out = np.where(cross < 0, 0.02, out)
    link = np.abs(np.abs(u) - 0.33)
    out = np.maximum(out, 0.042 * np.sqrt(np.clip(1 - (np.maximum(link * 1.2, 0) / 0.06) ** 2, 0, 1)) * (np.abs(v - 0.51) < 0.07 - 0.0 * u))
    border = np.minimum(np.abs(v - 0.19), np.abs(v - 0.83))
    return np.maximum(out, 0.022 * (border < 0.022) * (0.5 + 0.5 * np.sign(np.sin(u * 60 + np.where(v > 0.5, 0, 1.5)))) * (np.abs(u) < 1.02))


def end_relief(u, v):
    """The short sides: a cross in a ring."""
    r = np.hypot(u, v - 0.5)
    ring = 0.03 * np.sqrt(np.clip(1 - ((r - 0.24) / 0.03) ** 2, 0, 1))
    cross = np.minimum(np.maximum(np.abs(u) - 0.03 - 0.12 * np.abs(v - 0.5), np.abs(v - 0.5) - 0.2), np.maximum(np.abs(v - 0.5) - 0.03 - 0.12 * np.abs(u), np.abs(u) - 0.2))
    return np.maximum(ring, 0.026 * (cross < 0))


def worn(p, seed, chips=1.0):
    """Edges knocked off and faces eaten."""
    a = noise(p, 0.55, seed, 3)
    b = noise(p, 0.16, seed + 3, 3)
    return 0.012 * a + 0.007 * b + 0.035 * chips * smooth(a + 0.35 * b, 0.32, 0.75)


def trough(relief, seed, broken=False, half=(X, Z), tall=TALL, wall=WALL, base=BASE):
    hx, hz = half

    def place(p):
        x, y, z = p.T
        out = np.zeros(len(p))
        near = np.abs(np.abs(x) - hx) < 0.16
        for side in (-1, 1):
            mine = near & (np.sign(x) == side)
            if mine.any():
                out[mine] = relief(z[mine] * side * Z / hz, np.clip(y[mine] / tall * TALL, 0, 1), side)
        out_end = np.zeros(len(p))
        mine = np.abs(np.abs(z) - hz) < 0.16
        if mine.any():
            out_end[mine] = end_relief(x[mine], y[mine] / tall * TALL)
        foot = 0.05 * smooth(0.13 - y, 0, 0.02) + 0.03 * smooth(0.16 - y, 0, 0.03)
        rim = 0.045 * smooth(y - tall + 0.09, 0, 0.015) + 0.02 * smooth(y - tall + 0.115, 0, 0.01)
        edge = foot + rim
        body = np.maximum(np.maximum(np.abs(x) - hx - edge - out, np.abs(z) - hz - edge - out_end), np.maximum(y - tall, -0.35 - y))
        hollow = np.maximum(np.maximum(np.abs(x) - hx + wall, np.abs(z) - hz + wall), base - y)
        d = np.maximum(body, -hollow)
        if broken: # A corner is gone, and a crack runs from it.
            q = p - [hx * 0.9, tall + 0.05, hz * 0.62]
            away = np.linalg.norm(q * [1, 1.0, 0.75], axis=1) - 0.52 + 0.16 * noise(p, 0.3, seed + 8, 3)
            d = np.maximum(d, -away)
            crack = np.abs(z + 0.28 + 0.09 * np.sin(y * 9) + 0.12 * noise(p, 0.35, seed + 9, 2)) - 0.012 - 0.02 * smooth(y, 0.2, 0.95)
            d = np.maximum(d, -crack)
        return d + worn(p, seed)

    def hot(p, n):
        x, y, z = p.T
        inside = np.maximum(np.abs(x) - hx + wall, np.abs(z) - hz + wall)
        result = smooth(0.03 - inside, 0, 0.05) + 0.75 * smooth(y, tall - 0.13, tall) * (n[:, 1] > -0.5)
        if broken:
            result += smooth(0.1 - np.abs(z + 0.28 + 0.09 * np.sin(y * 9)), 0, 0.09)
        return result

    return place, hot


LX, LZ = 0.63, 1.26


def lid(kind, seed):
    def place(p):
        x, y, z = p.T
        ax, az = np.abs(x), np.abs(z)
        side = np.maximum(ax - LX, az - LZ)
        if kind == "gable": # A roof with ears at its corners.
            top = 0.13 + 0.30 * (1 - ax / LX)
            tiles = 0.018 * smooth(0.03 - np.abs((z / 0.21) % 1 - 0.5) * 0.21, 0, 0.012) * (az < LZ - 0.12)
            step = 0.014 * (((ax / 0.16) % 1) - 0.5)
            d = np.maximum(side, y - np.where(y > 0.13, top + tiles + step, 0.13))
            q = np.column_stack([ax - LX + 0.02, y - 0.1, az - LZ + 0.02])
            ear = np.maximum(np.linalg.norm(q * [1, 0.8, 1], axis=1) - 0.27, np.maximum(ax - LX - 0.015, az - LZ - 0.015))
            d = np.minimum(d, ear)
            for end in (-1, 1): # A wreath in each gable.
                r = np.hypot(x, (y - 0.24))
                d = np.minimum(d, np.maximum(np.abs(r - 0.07) - 0.018, np.abs(z * end - LZ) - 0.018))
        elif kind == "coped": # Falls away to all four sides, with a long cross on the ridge.
            top = 0.10 + 0.27 * np.clip(np.minimum((LX - ax) / 0.44, (LZ - az) / 0.44), 0, 1)
            cross = np.minimum(np.maximum(ax - 0.045, np.abs(z + 0.05) - 0.98), np.minimum(np.maximum(np.abs(z + 0.42) - 0.045, ax - 0.34), np.hypot(x, z - 0.86) - 0.12))
            d = np.maximum(side, y - top - 0.03 * smooth(-cross, 0, 0.012))
            d = np.maximum(d, -np.maximum(np.abs(np.maximum(ax - LX, az - LZ) + 0.0) - 0.012, np.abs(y - 0.055) - 0.012))
        elif kind == "slab": # For one who lies on it.
            d = np.maximum(side + 0.05 * smooth(y, 0.05, 0.12), y - 0.14)
            pillow = np.linalg.norm(np.maximum(np.abs(p - [0, 0.17, 0.86]) - [0.20, 0.03, 0.12], 0), axis=1) - 0.045
            d = np.minimum(d, pillow)
        elif kind == "scales": # Half round, laid with scales.
            r = np.hypot(x / LX, (y - 0.06) / 0.40)
            row = np.arctan2(y - 0.06, x) / np.pi * 11
            k = np.floor(row)
            u = ((z / 0.18 + 0.5 * (k % 2)) % 1 - 0.5) * 2
            t = row - k
            t = np.where(x > 0, t, 1 - t)
            scale = 0.026 * (1 - t) * smooth(np.sqrt(np.clip(1 - u * u, 0, 1)) - t * 0.9, -0.25, 0.1)
            d = np.maximum(np.where(y > 0.09, (r - 1) * 0.40 - scale, ax - LX), np.maximum(az - LZ, -y))
            band = np.minimum(np.abs(az - LZ + 0.07), az) - 0.07
            d = np.minimum(d, np.maximum(np.maximum((r - 1) * 0.40 - 0.035, band), np.maximum(-y, az - LZ)))
        elif kind == "writing": # A plain face, for words.
            top = 0.17 + 0.05 * smooth(LX - 0.06 - ax, 0, 0.012) * smooth(LZ - 0.06 - az, 0, 0.012) - 0.05 * smooth(LX - 0.11 - ax, 0, 0.012) * smooth(LZ - 0.11 - az, 0, 0.012)
            d = np.maximum(side, y - top)
        elif kind == "pushed": # Heavy and flat, with a ring at each end.
            top = 0.15 + 0.06 * smooth(LX - 0.05 - ax, 0, 0.09) * smooth(LZ - 0.05 - az, 0, 0.09)
            r = np.hypot(x, az - 0.72)
            d = np.maximum(side, y - top - 0.02 * smooth(0.035 - np.abs(r - 0.24), 0, 0.012) - 0.02 * smooth(0.04 - np.minimum(ax, np.abs(az - 0.72)), 0, 0.01) * (r < 0.24))
        d = np.maximum(d, -y)
        if kind == "broken":
            pass
        return d * 1.0 + worn(p, seed, 0.8)

    hot = lambda p, n: smooth(-n[:, 1], 0.2, 0.8) * smooth(LX - 0.05 - np.abs(p[:, 0]), 0, 0.1) * 0.8
    return place, hot


def half_lid(seed):
    whole, hot = lid("coped", seed)

    def place(p):
        line = p[:, 2] - 0.12 + 0.35 * p[:, 0] + 0.16 * noise(p, 0.3, seed + 4, 3)
        return np.maximum(whole(p), line)

    return place, hot


# The dark one. It is larger, and nobody has written on it.

DX, DZ, DTALL = land.HALF + 0.17, land.HEAD + 0.17, 0.46


def dark_tomb(p):
    """From its middle, on the ground. The stair is under it."""
    x, y, z = p.T
    ax, az = np.abs(x), np.abs(z)
    out = 0.07 * smooth(0.10 - y, 0, 0.03) + 0.06 * smooth(y - DTALL + 0.12, 0, 0.02) + 0.03 * smooth(y - DTALL + 0.16, 0, 0.012)
    body = np.maximum(np.maximum(ax - DX - out, az - DZ - out), np.maximum(y - DTALL, -0.75 - y))
    hollow = np.maximum(ax - land.HALF, az - land.HEAD)
    d = np.maximum(body, -hollow)
    d = np.maximum(d, -np.maximum(np.maximum(z + land.HEAD - 0.03, y + 0.2), ax - land.HALF)) # The way under its foot.
    # Three worn steps at its head.
    for i in range(3):
        step = np.maximum(np.maximum(ax - 0.62 + 0.03 * i, np.abs(z - DZ - 0.02 - (3 - i) * 0.13) - (3 - i) * 0.13), np.maximum(y - 0.155 * (i + 1) + 0.02 * np.clip(1 - (x / 0.4) ** 2, 0, 1), -0.4 - y))
        d = np.minimum(d, step)
    # And the rim over them is worn down to the same height.
    return d + 0.6 * worn(p, 77, 0.35)


def dark_lid(p):
    x, y, z = p.T
    ax, az = np.abs(x), np.abs(z)
    hx, hz = DX + 0.05, DZ + 0.05
    side = np.maximum(ax - hx, az - hz)
    top = 0.17 + 0.16 * np.clip(np.minimum((hx - ax) / 0.6, (hz - az) / 0.6), 0, 1)
    d = np.maximum(side, np.maximum(y - top, -y))
    lip = np.maximum(np.maximum(ax - land.HALF + 0.03, az - land.HEAD + 0.03), np.maximum(-0.05 - y, y - 0.1)) # It fits into the tomb.
    d = np.minimum(d, lip)
    cross = np.minimum(np.maximum(ax - 0.035, np.abs(z) - 1.02), np.maximum(np.abs(z + 0.45) - 0.035, ax - 0.33))
    d = np.maximum(d, -np.maximum(cross, top - 0.022 - y))
    return d + 0.6 * worn(p, 78, 0.5)


STEPS = 15


def beam(seed):
    """One of the beams that its floor is made of, a stair's width across, with its top at y = 0."""
    run = (land.HEAD - land.FOOT) / STEPS

    def place(p):
        x, y, z = p.T
        d = np.maximum(np.maximum(np.abs(x) - land.HALF + 0.012, np.abs(z) - run / 2 + 0.003), np.maximum(y, -0.62 - y))
        return d + 0.010 * noise(p, 0.4, seed, 3) + 0.03 * smooth(noise(p, 0.3, seed + 2, 3), 0.35, 0.8)

    return place


def step(seed):
    def place(p):
        x, y, z = p.T
        d = np.maximum(np.maximum(np.abs(x) - 1.0, np.abs(z) - 0.17), np.maximum(y, -0.4 - y))
        hollow = 0.022 * np.clip(1 - (x / 0.45) ** 2, 0, 1) * smooth(z, -0.2, 0.17) # Walked down in the middle.
        return np.maximum(d, y + hollow) + 0.008 * noise(p, 0.4, seed, 3) + 0.03 * smooth(noise(p, 0.3, seed + 2, 3), 0.4, 0.8)

    return place


def rock_piece(seed):
    way = np.random.default_rng(seed).normal(size=(9, 3))
    way /= np.linalg.norm(way, axis=1, keepdims=True)

    def place(p):
        q = p * [1, 1.5, 1.1]
        return np.maximum((q @ way.T - np.linspace(0.16, 0.27, 9)).max(1), np.linalg.norm(q, axis=1) - 0.3) * 0.8 + 0.02 * noise(p, 0.2, seed, 3)

    return place


def read(name):
    scene = trimesh.load(ROOT / f"art/models/finale_figures/{name}.glb", process=False)
    mesh = list(scene.geometry.values())[0]
    tone = np.asarray(mesh.visual.vertex_attributes["color"], float)[:, 0]
    tone = tone / 255.0 if tone.max() > 1.5 else tone
    return np.asarray(mesh.vertices, float).copy(), np.asarray(mesh.faces), tone


def drape(v, f, tone, hem, wide, sag, folds, seed, highest=9.0, spill=0.0, faces=6000):
    """Lays a sheet over somebody on their back, whose head is toward -Z and who lies on y = 0, from `hem` down to past the feet.
    `sag` is how soon it falls between the high places. Gives everything that is still seen, as one mesh."""
    import fast_simplification
    from scipy.ndimage import gaussian_filter, map_coordinates
    from figures import shade
    cell = 0.0125
    end = v[:, 2].max() + 0.13
    x, z = np.arange(-wide - spill, wide + spill + cell, cell), np.arange(hem, end, cell)
    points = np.concatenate([v[f].mean(1), v])
    i, j = np.round((points[:, 0] - x[0]) / cell).astype(int), np.round((points[:, 2] - z[0]) / cell).astype(int)
    ok = (i >= 0) & (i < len(x)) & (j >= 0) & (j < len(z))
    under = np.zeros((len(x), len(z)))
    np.maximum.at(under, (i[ok], j[ok]), np.minimum(points[ok, 1], highest))
    from scipy.ndimage import grey_closing
    under = grey_closing(under, 5)
    h = under + 0.0
    for _ in range(1500): # As a cloth that is pulled tight, and is held up by what lies under it.
        q = np.pad(h, 1, mode="edge")
        h = np.maximum(under + 0.010, (q[2:, 1:-1] + q[:-2, 1:-1] + q[1:-1, 2:] + q[1:-1, :-2]) / 4 - sag * cell ** 2)
        h = np.maximum(h, 0.004)
        h[:, -2:] = 0.004 # Tucked in at the feet.
    h = gaussian_filter(h, 1.0)
    gx, gz = np.meshgrid(x, z, indexing="ij")
    free = np.clip((h - under) / 0.05, 0.28, 1) * np.clip(h / 0.05, 0.35, 1)
    flat = np.column_stack([gx.ravel() * 1.0, 0 * gx.ravel(), gz.ravel() * 0.22])
    turn = noise(flat, 0.30, seed, 2).reshape(gx.shape) * 5
    ridge = lambda a: (1 - np.abs(np.sin(a))) ** 1.6
    long_ = ridge(gx * folds + turn) * 0.7 + ridge(gx * folds * 1.9 + turn * 1.7 + 1) * 0.4
    across = ridge(gz * 13 + 9 * np.abs(gx) + turn * 1.4) * np.clip(1 - np.abs(gx) / wide, 0, 1)
    h = h + (0.040 * long_ + 0.011 * across) * free
    h += 0.016 * np.exp(-((gz - hem - 0.012) / 0.018) ** 2) # The hem is turned back.
    if not spill: # A robe ends below the top of the slab, so that it has an even edge.
        h -= 0.04 * (1 - smooth(h, 0.005, 0.06))
    px, py = gx.copy(), h
    over = np.maximum(np.abs(gx) - wide, 0)
    if spill:
        px = np.sign(gx) * np.minimum(np.abs(gx), wide + (0.012 + 0.03 * long_) * np.clip(over * 12, 0, 1))
        py = np.where(over > 0, h * np.clip(1 - over * 18, 0, 1) - over * (0.8 + 0.10 * np.sin(gz * 9 + seed) + 0.5 * noise(flat, 0.5, seed + 3, 2).reshape(gx.shape)), h)
    ids = np.arange(gx.size).reshape(gx.shape)
    quads = np.stack([ids[:-1, :-1], ids[:-1, 1:], ids[1:, 1:], ids[1:, :-1]], -1).reshape(-1, 4)
    cv, cf = np.column_stack([px.ravel(), py.ravel(), gz.ravel()]), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
    if not spill:
        cf = cf[(cv[cf][:, :, 1] > -0.02).any(1)]
    cv, cf = fast_simplification.simplify(cv.astype(np.float32), cf.astype(np.int32), target_reduction=max(0, 1 - faces / len(cf)), agg=4)
    cloth = trimesh.Trimesh(cv, cf, process=False)
    cloth = trimesh.util.concatenate([one for one in cloth.split(only_watertight=False) if len(one.faces) > 60])
    body = trimesh.Trimesh(v, f, process=False)
    cover = map_coordinates(h, [(v[:, 0] - x[0]) / cell, (v[:, 2] - z[0]) / cell], order=1, mode="constant", cval=-9)
    body.update_faces(~(v[:, 1] < cover + 0.004)[f].all(1))
    shown = np.unique(body.faces)
    body = trimesh.Trimesh(v[shown], np.searchsorted(shown, body.faces), process=False)
    whole = trimesh.util.concatenate([body, cloth])
    gray = np.asarray(shade(whole, [whole], np.arange(len(whole.vertices)) >= len(shown)))[:, 0]
    gray[:len(shown)] = np.minimum(gray[:len(shown)], tone[shown] * 1.1)
    return np.asarray(whole.vertices), np.asarray(whole.faces), gray


def lying():
    """The one on a lid, in a long robe on the slab, and the sleepers, whose sheet falls over the edge of a shelf."""
    v, f, tone = read("b15_effigy")
    v[:, 1] -= np.percentile(v[:, 1], 2)
    v, f, tone = drape(v, f, tone, v[:, 2].min() + 0.30, 0.40, 3.2, 20, 3, highest=0.25, faces=7000)
    v = v * [-1, 1, -1] # Head to the south, as in the tomb.
    v[:, 1] += 0.12
    v[:, 2] *= 1.12
    keep("effigy", v, f, tone, 0.0)
    v, f, tone = read("b15_asleep")
    v[:, 1] -= np.percentile(v[:, 1], 1)
    v[:, 2] -= (v[:, 2].min() + v[:, 2].max()) / 2 + 0.03
    v, f, tone = drape(v, f, tone, v[:, 2].min() + 0.36, 0.40, 1.3, 15, 5, spill=0.20, faces=7000)
    keep("asleep", v[:, [2, 1, 0]] * [1, 1, -1], f, tone, 0.0)


def keep(name, v, f, tone, heat):
    mesh = trimesh.Trimesh(v, f, process=False)
    color = np.ones((len(v), 4))
    color[:, 0], color[:, 1], color[:, 2] = tone, heat, 0
    PARTS.append((name, v, np.asarray(mesh.vertex_normals), color, f))


if __name__ == "__main__":
    if "--lying" in sys.argv: # Only these two, to look at.
        from figures import look
        lying()
        for name, v, n, color, f in PARTS:
            turn = v @ np.array([[1, 0, 0], [0, 0.5, 0.866], [0, -0.866, 0.5]]) if name == "effigy" else v
            print(name, len(f), v.min(0).round(2), v.max(0).round(2))
            look("thing_" + name, trimesh.Trimesh(turn, f, process=False), color[:, 0])
        sys.exit()
    FIGURES = sculpt()
    BUST = figure_relief("b10_homer" if (ROOT / "art/models/finale_figures/b10_homer.glb").exists() else "standing_robed", 0.44, lowest=1.18, deep=0.4)
    low, high = (-0.72, -0.36, -1.34), (0.72, 1.02, 1.34)
    for i, relief in enumerate((arcade, strigils, garlands, roundels)):
        add(f"tomb_{i}", *trough(relief, 20 + i)[:1], low, high, 0.0155, 6400, trough(relief, 20 + i)[1])
    place, hot = trough(garlands, 24, True)
    add("tomb_4", place, low, high, 0.0155, 6000, hot)
    low, high = (-0.72, -0.04, -1.34), (0.72, 0.56, 1.34)
    for i, kind in enumerate(("gable", "coped", "slab", "scales")):
        place, hot = lid(kind, 40 + i)
        add(f"lid_{i}", place, low, high, 0.016, 3600, hot)
    place, hot = half_lid(45)
    add("lid_4", place, low, high, 0.018, 2600, hot)
    for i, kind in ((6, "writing"), (7, "pushed")):
        place, hot = lid(kind, 40 + i)
        add(f"lid_{i}", place, low, high, 0.016, 3600, hot)
    add("dark", dark_tomb, (-1.0, -0.8, -2.02), (1.0, 0.56, 2.76), 0.022, 9000)
    add("dark_lid", dark_lid, (-0.95, -0.12, -2.0), (0.95, 0.42, 2.0), 0.02, 5000)
    for i in range(3):
        add(f"beam_{i}", beam(60 + i), (-0.7, -0.7, -0.2), (0.7, 0.06, 0.2), 0.014, 700)
        add(f"step_{i}", step(70 + i), (-1.06, -0.46, -0.24), (1.06, 0.05, 0.24), 0.02, 700)
        add(f"piece_{i}", rock_piece(80 + i), (-0.36, -0.3, -0.36), (0.36, 0.3, 0.36), 0.025, 260)
    lying()
    size = write("b15_things", PARTS)
    print(size // 1024, "KB")
    if "--look" in sys.argv:
        from figures import look
        (ROOT / "out/figures").mkdir(parents=True, exist_ok=True)
        for name, v, n, color, f in PARTS:
            if name.startswith(("tomb", "lid", "dark", "effigy", "asleep")):
                look("thing_" + name, trimesh.Trimesh(v, f, vertex_normals=n, process=False), color[:, 0])
