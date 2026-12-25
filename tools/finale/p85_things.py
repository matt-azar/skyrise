#!/usr/bin/env python3
"""Carves the marble things of 85, its hollow tree, and the small shapes that are drawn many times.

  tools/finale/p85_things.py [NAME ...]     into art/models/finale_p85/

The carved things stand on y = 0 round their own middle. The pool belongs at Dante's tree and the ring at the open earth.
"""
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import p85 as land
import rock
from rock import *
from p85_trees import unit, write


def polar(p):
    return np.hypot(p[:, 0], p[:, 2]), p[:, 1], np.arctan2(p[:, 2], p[:, 0])


def block(r, y, r0, r1, y0, y1, soft=0.02):
    """A ring with a rectangle for its section."""
    dr, dy = np.abs(r - (r0 + r1) / 2) - (r1 - r0) / 2 + soft, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + soft
    return np.hypot(np.maximum(dr, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dr, dy), 0) - soft


def torus(r, y, at_r, at_y, thick, flat=1.0):
    return np.hypot(r - at_r, (y - at_y) / flat) - thick


def wear(p, d, amount=0.006):
    near = np.abs(d) < 0.08
    d = d.copy()
    d[near] += amount * noise(p[near], 0.35, 5, 3) + np.maximum(noise(p[near], 0.8, 8, 2) - 0.45, 0) * amount * 9
    return d


def pool(p):
    r, y, a = polar(p)
    R = land.POOL_R
    body = block(r, y, R, R + 0.34, -0.7, 0.40)
    gadroon = 0.030 * np.abs(np.cos(a * 30)) * np.clip((y - 0.08) / 0.05, 0, 1) * np.clip((0.33 - y) / 0.05, 0, 1)
    body = np.where(r > R + 0.17, body - gadroon, body)
    lip = torus(r, y, R + 0.17, 0.43, 0.075, 0.8) - 0.0
    lip = np.minimum(lip, block(r, y, R - 0.03, R + 0.40, 0.36, 0.46, 0.03))
    beads = 0.012 * np.cos(a * 96) * np.exp(-((y - 0.345) / 0.03) ** 2)
    base = torus(r, y, R + 0.36, 0.055, 0.075)
    step = block(r, y, R + 0.2, R + 0.86, -0.4, 0.045, 0.02)
    d = join(body - beads, lip, base, k=0.02)
    d = np.minimum(d, step)
    # Where it runs over into the rills.
    for line in land.RILLS:
        (s0, o0) = np.array(line[0])
        x0, z0 = land.on(s0, o0)
        tx, tz = land.on(*land.TREE)
        b = np.arctan2(z0 - tz, x0 - tx)
        off = np.abs((a - b + np.pi) % (2 * np.pi) - np.pi) * r
        d = cut(d, np.maximum(np.hypot(off, y - 0.40) - 0.15, r - R - 0.7), k=0.03)
        d = cut(d, np.maximum(np.hypot(off, (y - 0.04) * 1.3) - 0.17, np.maximum(R + 0.25 - r, r - R - 1.2)), k=0.02)
    floor_ = np.maximum(y + 0.62 + 0.05 * noise(p, 0.8, 3, 2), r - R - 0.2)
    return np.minimum(wear(p, d), floor_)


def ring(p):
    """The curb of the open earth: a wreath, open where one steps in."""
    r, y, a = polar(p)
    R = land.RING_R + 0.17
    core = torus(r, y, R, 0.10, 0.135, 0.95)
    along, round_ = a * R / 0.17, np.arctan2(y - 0.10, r - R)
    # Leaves that lie over one another, with a berry here and there.
    k = along + 0.55 * np.abs(np.sin(round_ * 1.5 + 0.7))
    leaf = np.abs(k - np.floor(k) - 0.5) * 2
    core = core - 0.034 * (1 - leaf ** 2) * np.abs(np.cos(round_ * 1.5 + 0.7)) ** 0.5
    base = block(r, y, R - 0.17, R + 0.17, -0.4, 0.035, 0.015)
    d = join(core, base, k=0.02)
    gap = ring_gap()
    off = np.abs((a - gap + np.pi) % (2 * np.pi) - np.pi) * r
    d = cut(d, np.maximum(0.62 - 1.24 + off, -0.02 - y + 0.0 * y), k=0.03)
    for side in (-1, 1): # Knobs where it ends.
        b = gap + side * 0.70 / R
        d = join(d, sphere(p, (np.cos(b) * R, 0.13, np.sin(b) * R), 0.17), k=0.02)
    return wear(p, d, 0.004)


def ring_gap():
    """Which way the ring is open: to where people come from."""
    x, z = land.on(*land.RING)
    fx, fz = land.on(land.RING[0] - 3.4, land.RING[1] + 2.6)
    return np.arctan2(fz - z, fx - x)


def basin(p):
    r, y, a = polar(p)
    flute = np.abs(np.cos(a * 9))
    stem = r - (0.13 + 0.05 * np.cos((y - 0.35) * 7) + 0.016 * flute)
    stem = np.maximum(stem, np.maximum(-y - 0.2, y - 0.66))
    foot = np.minimum(np.minimum(block(r, y, -0.3, 0.30, -0.3, 0.08), torus(r, y, 0.21, 0.12, 0.05)), torus(r, y, 0.15, 0.56, 0.035))
    out = 0.60 * (1 + 0.05 * flute)
    bowl = np.linalg.norm(np.column_stack([r / out, (y - 0.98) / 0.36]), axis=1)
    bowl = np.maximum((bowl - 1) * 0.36, y - 0.94)
    lip = torus(r, y, out, 0.935, 0.032)
    hollow = (np.linalg.norm(np.column_stack([r / (out - 0.05), (y - 0.98) / 0.28]), axis=1) - 1) * 0.28
    d = join(np.minimum(stem, foot), bowl, lip, k=0.03)
    return wear(p, cut(d, hollow, k=0.02), 0.004)


def dial(p):
    r, y, a = polar(p)
    sides = 8
    b = (a + np.pi / sides) % (2 * np.pi / sides) - np.pi / sides
    flat = r * np.cos(b)
    wide = np.interp(y, [0, 0.10, 0.14, 0.22, 0.42, 0.62, 0.78, 0.86, 0.92], [0.27, 0.27, 0.20, 0.14, 0.205, 0.13, 0.12, 0.17, 0.25])
    post = np.maximum((flat - wide) * 0.75, np.maximum(-0.3 - y, y - 0.93))
    plate = block(flat, y, -0.5, 0.44, 0.90, 0.985, 0.012)
    groove = np.maximum(np.abs(r - 0.36) - 0.006, 0.975 - y)
    # Its hand points to the south pole, as it must on the other side of the world.
    fin = np.maximum(np.abs(p[:, 0]) - 0.011, np.maximum(0.98 - y, (y - 0.985) - (p[:, 2] + 0.16) * 0.62))
    fin = np.maximum(fin, p[:, 2] - 0.17 - 0.03 * np.sin(y * 30))
    lines = np.full(len(p), 9.0)
    for hour in range(-6, 7):
        way = np.arctan(np.sin(np.radians(32)) * np.tan(np.radians(hour * 15 * 0.999)))
        dx, dz = np.sin(way), -np.cos(way)
        if abs(hour) == 6:
            dx, dz = np.sign(hour), 0
        q = p[:, 0] * dx + (p[:, 2] + 0.16) * dz
        off = np.abs(p[:, 0] * dz - (p[:, 2] + 0.16) * dx)
        lines = np.minimum(lines, np.where((q > 0.12) & (r < 0.35), np.maximum(off - 0.0045, 0.978 - y), 9.0))
    return np.minimum(wear(p, cut(cut(np.minimum(post, plate), groove), lines), 0.002), fin)


def bench(p):
    x, y, z = p.T
    seat = box(p, (-0.95, 0.36, -0.27), (0.95, 0.46, 0.27), 0.03)
    seat = np.minimum(seat, box(p, (-0.90, 0.31, -0.23), (0.90, 0.37, 0.23), 0.02))
    legs = np.full(len(p), 9.0)
    for side in (-1, 1):
        q = np.column_stack([x - side * 0.68, y, z])
        scroll = np.minimum(np.hypot(np.abs(q[:, 2]) - 0.15, q[:, 1] - 0.24) - 0.085, np.hypot(np.abs(q[:, 2]) - 0.17, q[:, 1] - 0.06) - 0.075)
        slab = np.maximum(np.abs(q[:, 2]) - 0.13 - 0.03 * np.cos(q[:, 1] * 16), np.maximum(-0.2 - y, y - 0.34))
        legs = np.minimum(legs, np.maximum(join(scroll, slab, k=0.05), np.abs(q[:, 0]) - 0.075))
    return wear(p, np.minimum(seat, legs), 0.006)


def hollow(p):
    """The foot of the old tree, open in front, with room in it for bees."""
    x, y, z = p.T
    lean = 0.08 * np.clip(y, 0, 3) ** 1.3 * 0.35
    q = np.column_stack([x - lean, y, z])
    r, _, a = polar(q)
    folds = 0.055 * np.cos(a * 5 + 1.1 + y * 0.7) + 0.03 * np.cos(a * 9 - y * 1.6) + 0.014 * np.abs(np.sin(a * 19 + y * 2.3))
    wide = 0.40 - 0.055 * np.clip(y, 0, 2) + 0.42 * np.exp(-np.clip(y, -0.4, 9) / 0.26) * (0.6 + 0.5 * np.cos(a * 5 + 1.1)) + folds
    d = (r - wide) * 0.72
    d = np.maximum(d, np.maximum(-0.4 - y, y - 2.05 - 0.05 * np.sin(a * 3)))
    d += 0.018 * noise(q * [1, 0.25, 1], 0.09, 7, 3) + 0.03 * noise(q, 0.4, 9, 2)
    room = np.linalg.norm((q - [0, 1.12, 0]) / [0.62, 1.55, 0.62], axis=1) * 0.40 - 0.185 - 0.02 * noise(q, 0.15, 11, 2)
    door = np.linalg.norm((q - [0.0, 1.13, 0.36]) / [0.60, 1.55, 1.3], axis=1) * 0.35 - 0.145 - 0.02 * noise(q, 0.2, 12, 2)
    lip = np.linalg.norm((q - [0.0, 1.13, 0.31]) / [0.60, 1.5, 0.75], axis=1) * 0.35 - 0.185
    d = join(d, np.maximum(lip, r - wide - 0.035), k=0.06)
    knot = sphere(q, (-0.33, 1.55, 0.12), 0.11)
    d = join(d, knot, k=0.09)
    d = cut(cut(d, room), door, k=0.03)
    # Combs that hang inside.
    comb = np.full(len(p), 9.0)
    for i, (cx, low, turn_) in enumerate([(-0.12, 0.98, 0.15), (-0.045, 0.86, 0.05), (0.035, 0.93, -0.06), (0.115, 1.06, -0.12)]):
        u, w = (q[:, 0] - cx) * np.cos(turn_) + q[:, 2] * np.sin(turn_), q[:, 2] * np.cos(turn_) - (q[:, 0] - cx) * np.sin(turn_)
        edge = low + 0.16 * (w / 0.2) ** 2 + 0.02 * np.sin(w * 30 + i)
        comb = np.minimum(comb, np.maximum(np.abs(u) - 0.017, np.maximum(edge - y, np.maximum(y - 1.52, np.abs(w) - 0.19))))
    return np.minimum(d, comb)


def comb_paint(v, n):
    r = np.hypot(v[:, 0] - 0.05, v[:, 2])
    inside = (r < 0.215) & (v[:, 1] > 0.84) & (v[:, 1] < 1.56) & (np.abs(n[:, 0]) + np.clip(-n[:, 1], 0, 1) > 0.55) & (np.abs(v[:, 0]) < 0.17)
    return 1 - inside * 1.0


def shell(p):
    """A scallop to pour water with, its hinge toward +Z."""
    x, y, z = p.T
    r, a = np.hypot(x, z - 0.10), np.arctan2(x, -(z - 0.10))
    ribs = 0.007 * np.cos(a * 13)
    edge = 0.155 * (1 + 0.035 * np.cos(a * 13)) * np.clip(1.15 - np.abs(a) / 2.4, 0.15, 1)
    high = 0.075 * (r / 0.155) ** 2 - 0.045 + ribs * (r / 0.155)
    return np.maximum(np.abs(y - high) * 0.7 - 0.005, r - edge)


def carved(name, place, low, high, cell, faces, paint=None, solid=1500):
    rock.write, was = (lambda n, parts, folder="": was(n, parts, "finale_p85")), rock.write
    try:
        rock.carve(name, place, (low, high), cell=cell, faces=faces, solid=solid, chunk=1000, paint=paint)
    finally:
        rock.write = was


def small_shapes():
    """Fruit, near and far, a spray of leaves, a step of the stair, a drop, and the earth in the ring."""
    def spun(outline, sides, squash=None):
        o = np.array(outline, float)
        a = np.linspace(0, 2 * np.pi, sides + 1)
        p = np.stack([o[:, None, 0] * np.cos(a), np.broadcast_to(o[:, None, 1], (len(o), sides + 1)), o[:, None, 0] * np.sin(a)], -1)
        if squash is not None:
            p = squash(p, a)
        grid = np.arange(len(o) * (sides + 1)).reshape(len(o), -1)
        f = np.concatenate([np.stack([grid[:-1, :-1], grid[1:, :-1], grid[1:, 1:]], -1).reshape(-1, 3), np.stack([grid[:-1, :-1], grid[1:, 1:], grid[:-1, 1:]], -1).reshape(-1, 3)])
        q = p.reshape(-1, 3)
        cross = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
        n = np.zeros_like(q)
        for i in range(3):
            np.add.at(n, f[:, i], cross)
        n = n.reshape(p.shape)
        n[:, 0] = n[:, -1] = n[:, 0] + n[:, -1]
        for row in (0, -1):
            if o[row, 0] < 1e-3:
                n[row] = n[row].sum(0)
        n = unit(n.reshape(-1, 3))
        uv = np.stack([np.broadcast_to(a / (2 * np.pi), (len(o), sides + 1)).reshape(-1), np.repeat(np.linspace(0, 1, len(o)), sides + 1)], -1)
        middle = q.mean(0)
        if ((q - middle) * n).sum() < 0:
            n = -n
        if (cross * n[f[:, 0]]).sum() < 0:
            f = f[:, ::-1]
        return [q, n, uv, None, np.ones((len(q), 4)), f]

    def merged(*parts):
        done, count = [], 0
        for part in parts:
            done.append(part[:5] + [part[5] + count])
            count += len(part[0])
        return [None if done[0][i] is None else np.concatenate([d[i] for d in done]) for i in range(6)]

    def tinted(part, value):
        part[4][:, 1] = value # Green 0 is a stem or a crown rather than skin.
        return part

    R = 0.046
    t = lambda n: np.linspace(0.02, 0.98, n) * np.pi
    def apple(n, sides):
        k = t(n)
        r = R * np.sin(k) ** 0.85 * (1 + 0.10 * np.cos(k))
        y = R * 0.92 * np.cos(k) - 0.022 * np.exp(-(r / 0.013) ** 2) * np.sign(np.cos(k)) * np.array([1.0 if c > 0 else 0.6 for c in np.cos(k)])
        return spun(np.stack([r, y], 1), sides, lambda p, a: p * (1 + 0.035 * np.cos(a * 5) * (p[..., 1:2] < 0)[..., 0] * 1.0)[..., None])
    stem = lambda y0, y1, w: tinted(spun([[w, y0], [w * 0.8, (y0 + y1) / 2], [w * 1.3, y1], [0, y1]], 5), 0)
    def orange(n, sides):
        k = t(n)
        return spun(np.stack([0.043 * np.sin(k), 0.041 * np.cos(k)], 1), sides)
    def pome(n, sides):
        k = t(n)
        return spun(np.stack([0.052 * np.sin(k) ** 0.9, 0.050 * np.cos(k)], 1), sides, lambda p, a: p * (1 + 0.03 * np.cos(a * 6))[None, :, None])
    crown = tinted(spun([[0.013, -0.045], [0.012, -0.056], [0.021, -0.072], [0.016, -0.066], [0.008, -0.055]], 12, lambda p, a: p * np.stack([np.ones((5, 13)), 1 + 0.10 * np.cos(a * 6)[None] * np.array([0, 0, 1, 1, 0])[:, None], np.ones((5, 13))], -1)), 0.25)
    def fig(n, sides):
        k = t(n)
        y = np.cos(k)
        return spun(np.stack([0.030 * np.sin(k) ** 0.8 * (1 - 0.62 * np.clip(y, 0, 1) ** 0.8), 0.036 * y + 0.010 * np.clip(y, 0, 1)], 1), sides, lambda p, a: p * (1 + 0.02 * np.cos(a * 8))[None, :, None])
    things = {
        "apple": merged(tinted(apple(12, 14), 1), stem(0.030, 0.066, 0.0016)), "apple_far": apple(5, 6), "apple_fine": merged(tinted(apple(30, 40), 1), stem(0.030, 0.066, 0.0016)),
        "orange": merged(orange(10, 14), stem(0.038, 0.050, 0.002)), "orange_far": orange(5, 6),
        "pomegranate": merged(pome(10, 14), crown, stem(0.045, 0.064, 0.002)), "pomegranate_far": pome(5, 6),
        "fig": merged(fig(9, 12), stem(0.042, 0.058, 0.0025)), "fig_far": fig(4, 5),
    }
    write("fruit", things)
    # A spray: a card folded along the twig and hanging a little at its end. The shader picks its picture.
    x, y = np.meshgrid([-0.5, 0, 0.5], [0, 0.55, 1.0])
    p = np.stack([x, y, -0.16 * np.abs(x) * 2 * 0.7 - 0.13 * y * y], -1).reshape(-1, 3)
    f = np.array([[i, i + 1, i + 4] for i in (0, 1, 3, 4)] + [[i, i + 4, i + 3] for i in (0, 1, 3, 4)])
    n = np.broadcast_to([0.0, 0, 1], p.shape).copy()
    n = unit(n + np.stack([np.sign(x) * 0.25, 0.25 * y, 0 * x], -1).reshape(-1, 3))
    near = [p, n, np.stack([x + 0.5, 1 - y], -1).reshape(-1, 2), None, np.ones((9, 4)), f]
    q = np.array([[-0.5, 0, -0.05], [0.5, 0, -0.05], [0.5, 1, -0.16], [-0.5, 1, -0.16]])
    plain = [q, np.broadcast_to(unit([0, 0.1, 1]), q.shape).copy(), np.array([[0, 1], [1, 1], [1, 0], [0, 0.0]]), None, np.ones((4, 4)), np.array([[0, 1, 2], [0, 2, 3]])]
    # Trees of the far mountain, one meter high: a pine, whose crown is a few clumps, and a cypress.
    def clump(at, wide, tall, seed):
        k = np.array([0.03, 0.9, 1.75, 2.6])
        made = spun(np.stack([np.sin(k), np.cos(k)], 1), 5, lambda p, a: p * (1 + 0.34 * noise(p.reshape(-1, 3) + seed, 0.8, seed, 2)).reshape(p.shape[:2])[..., None])
        made[0] = made[0] * [wide, tall, wide] + at
        made[4][:, 0] = np.clip(0.62 + 0.38 * (made[0][:, 1] - at[1]) / tall, 0.3, 1)
        return made
    trunk = lambda high: tinted(spun([[0.030, -0.1], [0.022, high]], 4), 0)
    k = np.array([0.0, 0.16, 0.5, 0.8, 1.0])
    cypress = spun(np.stack([0.135 * np.sin(np.pi * np.clip(k * 0.93 + 0.07, 0, 1)) ** 0.75, k], 1), 5, lambda p, a: p * (1 + 0.20 * noise(p.reshape(-1, 3) * [5, 5, 5], 1.0, 9, 2)).reshape(p.shape[:2])[..., None] ** np.array([1, 0, 1]))
    pine = merged(clump([0.06, 0.80, 0], 0.32, 0.19, 1), clump([-0.15, 0.64, 0.08], 0.29, 0.16, 2))
    write("spray", {"near": near, "far": plain, "pine": pine, "cypress": cypress})
    write("grass", {"near": tuft(9, 3, 0.15, 0.055), "far": tuft(5, 1, 0.19, 0.08), "flower": bloom()})
    # A step: a burl flattened by growing under a foot.
    k = np.linspace(0, np.pi, 8)
    step = spun(np.stack([np.sin(k) ** 0.6, np.cos(k)], 1), 18, lambda p, a: p * np.stack([0.74 * (1 + 0.05 * np.cos(a * 3 + 1) + 0.03 * np.cos(a * 7))[None].repeat(8, 0), np.full((8, 19), 0.075), 0.235 * (1 + 0.08 * np.cos(a * 4))[None].repeat(8, 0)], -1) + np.stack([np.zeros((8, 19)), np.full((8, 19), -0.07), np.zeros((8, 19))], -1))
    write("step", {"step": step})
    # The earth in the ring, finer toward the middle.
    rings, sides = 34, 72
    r = np.concatenate([[0], (np.linspace(0.04, 1, rings) ** 1.35) * (land.RING_R + 0.05)])
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    p = np.concatenate([[[0, 0, 0]], np.stack([r[1:, None] * np.cos(a), np.zeros((rings, sides)), r[1:, None] * np.sin(a)], -1).reshape(-1, 3)])
    lump = 0.035 * noise(p + [3, 0, 5], 0.42, 3, 3) + 0.05 * (0.5 - np.abs(noise(p + [9, 0, 2], 0.3, 4, 3)))
    furrow = 0.020 * np.sin(np.hypot(p[:, 0], p[:, 2]) * 17)
    p[:, 1] = 0.05 + (lump + furrow) * np.clip(np.hypot(p[:, 0], p[:, 2]) / 0.4, 0.25, 1)
    i = 1 + np.arange(rings - 1)[:, None] * sides + np.arange(sides)
    j = 1 + np.arange(rings - 1)[:, None] * sides + (np.arange(sides) + 1) % sides
    f = np.concatenate([np.stack([i, i + sides, j + sides], -1).reshape(-1, 3), np.stack([i, j + sides, j], -1).reshape(-1, 3), np.stack([np.zeros(sides, int), 1 + np.arange(sides), 1 + (np.arange(sides) + 1) % sides], 1)])
    cross = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    f = np.where(cross[:, 1:2] < 0, f[:, ::-1], f)
    cross = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    n = np.zeros_like(p)
    for c in range(3):
        np.add.at(n, f[:, c], cross)
    write("earth", {"earth": [p, unit(n), None, None, np.ones((len(p), 4)), f]})


def sleeve():
    """A linen sleeve on the player's forearm, which lies along +Z from the wrist, and hangs below it in folds."""
    rows_, sides = 84, 48
    t = np.linspace(0, 1, rows_)[:, None]
    a = np.linspace(0, 2 * np.pi, sides + 1)[None]
    z = 0.115 + 0.50 * t
    under = np.clip(-np.sin(a), 0, 1) # 1 beneath the arm.
    # The cloth is pushed back a little: rings of it lie over one another, slanting, and run together above.
    slant = z + 0.030 * np.sin(a + 0.7) + 0.012 * np.sin(2 * a + 2.0)
    ring_ = lambda at, wide: np.exp(-(np.abs(slant - at) / wide) ** 1.35)
    folds = np.zeros((rows_, sides + 1))
    for at, wide, high, turn in ((0.150, 0.010, 0.0075, 0.4), (0.183, 0.012, 0.0100, 2.4), (0.222, 0.014, 0.0110, 4.4), (0.270, 0.016, 0.0120, 1.2), (0.330, 0.020, 0.0125, 3.3), (0.405, 0.024, 0.0130, 5.4), (0.50, 0.03, 0.014, 2.0)):
        folds += high * ring_(at, wide) * (0.62 + 0.38 * np.sin(a * 1.0 + turn)) + 0.35 * high * ring_(at + wide * 1.5, wide * 0.6) * np.clip(np.sin(a * 2 + turn), 0, 1)
    long_ = 0.0035 * np.sin(a * 7 + 6 * t) * t + 0.0025 * np.sin(a * 11 - 9 * t + 1)
    wide = 0.067 + 0.016 * t + 0.006 * np.exp(-t / 0.05) + folds * 1.55 + long_
    hem = 0.004 * np.exp(-((z - 0.121) / 0.004) ** 2)
    wide = wide + hem
    x = np.cos(a) * wide * 0.94
    y = np.sin(a) * wide - under ** 1.4 * (0.016 + 0.040 * np.exp(-((t - 0.16) / 0.20) ** 2) + 0.03 * t)
    y = y + 0.013 + 0.012 * np.clip(t / 0.14, 0, 1) - 0.11 * t ** 2
    x = x - 0.010
    # The first rows turn in, so that the opening has a thickness.
    p = np.stack([x, y, np.broadcast_to(z, x.shape)], -1)
    lip = p[:1] * [0.95, 0.95, 1] + [0, 0, 0.005]
    deep = p[:1] * [0.93, 0.93, 1] + [0, 0, 0.05]
    p = np.concatenate([deep, lip, p])
    n_ = len(p)
    grid = np.arange(n_ * (sides + 1)).reshape(n_, -1)
    f = np.concatenate([np.stack([grid[:-1, :-1], grid[1:, :-1], grid[1:, 1:]], -1).reshape(-1, 3), np.stack([grid[:-1, :-1], grid[1:, 1:], grid[:-1, 1:]], -1).reshape(-1, 3)])
    q = p.reshape(-1, 3)
    cross = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
    n = np.zeros_like(q)
    for i in range(3):
        np.add.at(n, f[:, i], cross)
    n = n.reshape(p.shape)
    n[:, 0] = n[:, -1] = n[:, 0] + n[:, -1]
    n = unit(n)
    if (n[20] * np.stack([np.cos(a[0]), np.sin(a[0]), 0 * a[0]], -1)).sum() < 0:
        n, f = -n, f[:, ::-1]
    f = f if (np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]]) * n.reshape(-1, 3)[f[:, 0]]).sum() > 0 else f[:, ::-1]
    # Darker between the folds and beneath.
    from scipy.ndimage import gaussian_filter
    shade = np.clip(0.92 + 110 * (wide - gaussian_filter(wide, (5, 4), mode=("nearest", "wrap"))), 0.28, 1) * (1 - 0.35 * under)
    c = np.ones((n_, sides + 1, 4))
    c[2:, :, 0] = shade
    c[:2, :, 0] = [[0.12], [0.6]]
    write("sleeve", {"sleeve": [q, n.reshape(-1, 3), None, None, c.reshape(-1, 4), f]})


def small_beasts():
    """A bird of the evening and a bee. Green in the colors is how far out on a wing, blue the breast."""
    def body(rows_, sides):
        """Rings round a line along Z: z, y, half width, half height, darkness, breast."""
        p, c = [], []
        for z, y, w, h, dark, breast in rows_:
            for k in range(sides):
                a = 2 * np.pi * k / sides
                p.append([np.cos(a) * w, y + np.sin(a) * h, z])
                c.append([dark, 0, breast * np.clip(0.4 - np.sin(a), 0, 1), 1])
        i = np.arange(len(rows_) - 1)[:, None] * sides + np.arange(sides)
        j = np.arange(len(rows_) - 1)[:, None] * sides + (np.arange(sides) + 1) % sides
        return np.array(p, float), np.array(c, float), np.concatenate([np.stack([i, j, j + sides], -1).reshape(-1, 3), np.stack([i, j + sides, i + sides], -1).reshape(-1, 3)])

    def finish(parts):
        p, c, f, count = [], [], [], 0
        for a, b, g in parts:
            p.append(a), c.append(b), f.append(g + count)
            count += len(a)
        p, c, f = np.concatenate(p), np.concatenate(c), np.concatenate(f)
        cross = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        n = np.zeros_like(p)
        for k in range(3):
            np.add.at(n, f[:, k], cross)
        return [p, unit(n + [0, 1e-9, 0]), None, None, c, f]

    bird = [(-0.150, 0.010, 0.010, 0.002, 0.8, 0), (-0.085, 0.004, 0.014, 0.006, 0.9, 0), (-0.060, 0.000, 0.021, 0.017, 1, 0.3), (-0.025, -0.004, 0.032, 0.031, 1, 0.7), (0.012, 0.000, 0.034, 0.034, 1, 1), (0.040, 0.012, 0.027, 0.029, 1, 1),
            (0.055, 0.024, 0.021, 0.022, 1, 1), (0.072, 0.032, 0.021, 0.021, 1, 0.8), (0.088, 0.031, 0.014, 0.014, 1, 0.3), (0.096, 0.029, 0.005, 0.005, 0.35, 0), (0.114, 0.026, 0.001, 0.001, 0.3, 0)]
    wings = []
    for side in (-1, 1):
        p = [[0.022, 0.016, 0.030], [0.024, 0.014, -0.045], [0.085, 0.020, 0.040], [0.090, 0.014, -0.055], [0.150, 0.018, 0.018], [0.145, 0.012, -0.050], [0.200, 0.014, -0.030]]
        reach = [0, 0, 0.45, 0.45, 0.8, 0.8, 1]
        f = np.array([[0, 2, 1], [1, 2, 3], [2, 4, 3], [3, 4, 5], [4, 6, 5]])
        wings.append((np.array(p) * [side, 1, 1], np.array([[1 - 0.35 * r, max(r, 0.02), 0, 1] for r in reach]), f if side > 0 else f[:, ::-1]))
    bee = [(-0.0075, 0, 0.0006, 0.0006, 0.3, 0), (-0.004, 0, 0.0030, 0.0030, 0.35, 1), (0.001, 0, 0.0030, 0.0030, 1, 1), (0.0045, 0, 0.0026, 0.0026, 0.5, 1), (0.007, 0, 0.0004, 0.0004, 0.3, 0)]
    small = [(np.array([[0, 0.002, 0.002], [side * 0.0105, 0.005, 0.0015], [side * 0.009, 0.004, -0.005]]), np.array([[1, 0, 0, 1], [1, 1, 0, 1], [1, 1, 0, 1]], float), np.array([[0, 1, 2]])) for side in (-1, 1)]
    write("beasts", {"bird": finish([body(bird, 9)] + wings), "bee": finish([body(bee, 5)] + small)})


def tuft(blades, bends, wide, thick):
    """Blades of grass that lean apart. Red in the colors is how far up."""
    dice = np.random.default_rng(3)
    p, n, c, f = [], [], [], []
    for i in range(blades):
        a, far = dice.uniform(0, 6.3), wide * np.sqrt(dice.random())
        foot, high, lean = np.array([np.cos(a) * far, 0, np.sin(a) * far]), dice.uniform(0.16, 0.34), dice.uniform(0.25, 0.9)
        b = dice.uniform(0, 6.3)
        over, side = np.array([np.cos(b), 0, np.sin(b)]), np.array([-np.sin(b), 0, np.cos(b)]) * thick * 0.16
        first = len(p)
        for k in range(bends):
            t = k / bends
            q = foot + [0, high * t, 0] + over * lean * high * t * t
            for e in (-1, 1):
                p.append(q + side * e * (1 - 0.35 * t))
                n.append([0, 1, 0])
                c.append([t, 0, 0, 1])
        p.append(foot + [0, high * (1 - 0.18 * lean), 0] + over * lean * high)
        n.append([0, 1, 0])
        c.append([1, 0, 0, 1])
        for k in range(bends - 1):
            j = first + k * 2
            f += [[j, j + 1, j + 3], [j, j + 3, j + 2]]
        f.append([first + bends * 2 - 2, first + bends * 2 - 1, first + bends * 2])
    return [np.array(p), np.array(n, float), None, None, np.array(c, float), np.array(f)]


def bloom():
    """Three small flowers on stems."""
    dice = np.random.default_rng(9)
    p, c, f = [], [], []
    for x, z, high, size in ((0.0, 0.0, 0.24, 0.030), (0.09, 0.05, 0.17, 0.025), (-0.06, 0.08, 0.20, 0.027)):
        lean = dice.normal(0, 0.03, 2)
        first = len(p)
        top = np.array([x + lean[0], high, z + lean[1]])
        p += [[x - 0.003, 0, z], [x + 0.003, 0, z], top]
        c += [[0, 0, 0, 1], [0, 0, 0, 1], [0.9, 0, 0, 1]]
        f.append([first, first + 1, first + 2])
        up = unit([lean[0] * 4 - 0.35, 1, lean[1] * 4 + 0.3])
        u = unit(np.cross(up, [0, 0, 1]))
        w = np.cross(up, u)
        for k in range(6):
            a = k * np.pi / 3 + x * 9
            way, side = u * np.cos(a) + w * np.sin(a), w * np.cos(a) - u * np.sin(a)
            first = len(p)
            p += [top, top + way * size * 0.6 + side * size * 0.34 + up * size * 0.18, top + way * size + up * size * 0.10, top + way * size * 0.6 - side * size * 0.34 + up * size * 0.18]
            c += [[0.9, 1, 0, 1]] * 4
            f += [[first, first + 1, first + 2], [first, first + 2, first + 3]]
        first = len(p)
        for k in range(5):
            a = k * 2 * np.pi / 5
            p.append(top + (u * np.cos(a) + w * np.sin(a)) * size * 0.24 + up * size * 0.16)
            c.append([0.9, 0.5, 0, 1])
        f += [[first, first + 1, first + 2], [first, first + 2, first + 3], [first, first + 3, first + 4]]
    p = np.array(p)
    return [p, np.broadcast_to([0.0, 1, 0], p.shape).copy(), None, None, np.array(c, float), np.array(f)]


def waters():
    """The rills, as bands that lie on the land, and round them nothing."""
    parts = {}
    for i, line in enumerate(land.RILLS):
        q = land.smooth(line, 8)
        x, z = land.on(q[:, 0], q[:, 1])
        far = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))])
        way = unit(np.stack([np.gradient(x), np.gradient(z)], 1))
        side = np.stack([-way[:, 1], way[:, 0]], 1)
        h = land.ground(q[:, 0], q[:, 1])
        from scipy.ndimage import gaussian_filter1d
        h = np.minimum.accumulate(gaussian_filter1d(h, 2.0) + 0.115)
        h = np.minimum(h, land.ground(q[:, 0], q[:, 1]) + 0.16)
        rows_, across = len(q), np.array([-1.0, -0.4, 0.4, 1.0])
        p = np.stack([x[:, None] + side[:, 0:1] * across * 0.33, np.repeat(h[:, None], 4, 1), z[:, None] + side[:, 1:2] * across * 0.33], -1).reshape(-1, 3)
        grid = np.arange(rows_ * 4).reshape(rows_, 4)
        f = np.concatenate([np.stack([grid[:-1, :-1], grid[:-1, 1:], grid[1:, 1:]], -1).reshape(-1, 3), np.stack([grid[:-1, :-1], grid[1:, 1:], grid[1:, :-1]], -1).reshape(-1, 3)])
        cross = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        f = np.where(cross[:, 1:2] < 0, f[:, ::-1], f)
        uv = np.stack([np.broadcast_to(across * 0.5 + 0.5, (rows_, 4)).reshape(-1), np.repeat(far, 4)], 1)
        # What the feet stand on, level with both banks, so that nobody is caught in a rill.
        banks = [np.stack([x + side[:, 0] * w, np.zeros(len(q)), z + side[:, 1] * w], 1) for w in (-0.46, 0.46)]
        for bank in banks:
            bank[:, 1] = land.ground(*land.back(bank[:, 0], bank[:, 2])) + 0.004
        n_ = len(q)
        k = np.arange(n_ - 1)
        over = np.concatenate([np.stack([k, k + 1, k + n_ + 1], 1), np.stack([k, k + n_ + 1, k + n_], 1)])
        parts[f"over_{i}"] = [np.concatenate(banks), np.broadcast_to([0.0, 1, 0], (n_ * 2, 3)).copy(), None, None, np.ones((n_ * 2, 4)), np.concatenate([over, over[:, ::-1]])]
        parts[f"rill_{i}"] = [p, np.broadcast_to([0.0, 1, 0], p.shape).copy(), uv, None, np.ones((len(p), 4)), f]
    write("rills", parts)


R = land.POOL_R + 1.0
THINGS = {
    "pool": lambda: carved("pool", pool, (-R, -0.75, -R), (R, 0.56, R), 0.032, 30000, solid=5000),
    "ring": lambda: carved("ring", ring, (-2.75, -0.2, -2.75), (2.75, 0.36, 2.75), 0.024, 16000, solid=1500),
    "basin": lambda: carved("basin", basin, (-0.72, -0.12, -0.72), (0.72, 1.02, 0.72), 0.014, 9000),
    "dial": lambda: carved("dial", dial, (-0.55, -0.1, -0.55), (0.55, 1.25, 0.55), 0.0085, 14000, solid=300),
    "bench": lambda: carved("bench", bench, (-1.02, -0.1, -0.34), (1.02, 0.52, 0.34), 0.013, 6000, solid=300),
    "hollow": lambda: carved("hollow", hollow, (-1.0, -0.35, -1.0), (1.0, 2.2, 1.0), 0.018, 20000, comb_paint, solid=1500),
    "shell": lambda: carved("shell", shell, (-0.2, -0.08, -0.12), (0.2, 0.08, 0.14), 0.0035, 3500, solid=50),
    "small": small_shapes, "sleeve": sleeve, "beasts": small_beasts, "waters": waters,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or THINGS:
        THINGS[name]()
