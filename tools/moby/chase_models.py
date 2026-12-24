#!/usr/bin/env python3
"""Makes art/models/moby_chase/boat.glb: the whaleboat, her gear, the ship far off, birds, sharks and the coffin.

  tools/moby/chase_models.py

Everything is drawn with one material (chase_wood.gdshader): vertex color is paint, its alpha is
roughness, and UV is meters of wood grain, along the plank in V. Boats and beasts face -Z.
"""
from pathlib import Path

import numpy as np

from chase_glb import Mesh, grid, tube, turned, write

OUT = Path(__file__).resolve().parents[2] / "art/models/moby_chase"
dice = np.random.default_rng(1851)


def paint(hex_, rough=0.8):
    c = np.array([int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return (*c, rough)


CEDAR, OAK, ASH, WHITE = paint("#a98a62"), paint("#6b5138"), paint("#b79f78"), paint("#d6d2c4", 0.62)
IRON, STEEL, BRASS = paint("#3a3733", 0.5), paint("#8b8a86", 0.3), paint("#9a7a3e", 0.35)
LINE, TAR, RED = paint("#c09a66", 0.95), paint("#26221d", 0.6), paint("#7a2a20", 0.9)
CANVAS, BLACK = paint("#c9c0a8", 0.95), paint("#1b1a19", 0.5)


def block(mesh, size, at, color, turn=(), along=None):
    """A bar of wood with crisp edges. `turn` is a list of (axis, degrees)."""
    size = np.asarray(size, float)
    along = int(np.argmax(size)) if along is None else along
    points, uv, tris = [], [], []
    shift = dice.uniform(0, 5, 2)
    for axis in range(3):
        u, v = [k for k in range(3) if k != axis]
        if v != along and u == along:
            u, v = v, u
        for side in (-1, 1):
            c = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                q = np.zeros(3)
                q[axis], q[u], q[v] = side, a, b
                c.append(q * size / 2)
            n = np.cross(c[1] - c[0], c[2] - c[0])
            if n[axis] * side < 0:
                c.reverse()
            i = len(points)
            points += c
            uv += [[q[u] + shift[0], q[v] + shift[1]] for q in c]
            tris += [(i, i + 1, i + 2), (i, i + 2, i + 3)]
    p = np.array(points)
    for axis, degrees in turn:
        p = turned(p, axis, degrees)
    mesh.add(p + at, tris, uv, color, weld=False)


def rod(mesh, path, radius, color, sides=8):
    path = np.asarray(path, float)
    p, t = tube(path, radius, sides)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    uv = np.stack([np.tile(np.linspace(0, 0.2, sides), len(path)), np.repeat(far, sides)], -1)
    mesh.add(p, t, np.concatenate([uv, [[0, 0], [0, far[-1]]]]), color)


def spun(mesh, outline, at, color, sides=20, turn=()):
    """Turned on a lathe: (radius, height) from the bottom up."""
    r, y = np.array(outline, float).T
    a = np.linspace(0, 2 * np.pi, sides + 1)
    p = np.stack([r[:, None] * np.cos(a), np.repeat(y[:, None], sides + 1, 1), r[:, None] * np.sin(a)], -1).reshape(-1, 3)
    uv = np.stack([np.tile(a * 0.3, len(r)), np.repeat(y, sides + 1)], -1)
    for axis, degrees in turn:
        p = turned(p, axis, degrees)
    mesh.add(p + at, grid(len(r), sides + 1, flip=False), uv, color)


def coil(mesh, radius, inner, y, at, turns=5, thick=0.011):
    a = np.linspace(0, 2 * np.pi * turns, turns * 20)
    r = np.linspace(radius, inner, len(a))
    rod(mesh, np.stack([r * np.cos(a), np.full(len(a), y) + 0.002 * np.sin(a * 3.3), r * np.sin(a)], -1) + at, thick, LINE, 5)


# The whaleboat: 7.2 m, sharp at both ends, "but one half-inch in thickness"

def sheer(t):
    return 0.45 + 0.42 * np.abs(t) ** 2.2 + 0.05 * np.clip(-t, 0, 1) ** 3


def section(t, q, inset=0.0):
    """A point of the hull at `t` from bow (-1) to stern (1), from keel (q 0) to gunwale (1), to starboard."""
    a = np.abs(t)
    half = 0.94 * np.clip(1 - a ** 2.35, 0, 1) ** 0.72
    keel = -0.20 + np.clip((a - 0.66) / 0.34, 0, 1) ** 2.5 * (sheer(t) + 0.20)
    full = 0.60 + 0.55 * a ** 2
    x = half * np.sin(q * np.pi / 2) ** full * (1 + 0.05 * q)
    y = keel + (sheer(t) - keel) * (1 - np.cos(q * np.pi / 2)) ** 0.95
    return np.stack([np.clip(x - inset, 0.0, None), y + inset * (1 - q) * 0.8, 3.6 * t], -1)


def half_width(z, y):
    q = np.linspace(0, 1, 200)
    p = section(np.full(200, z / 3.6), q, 0.02)
    return float(np.interp(y, p[:, 1], p[:, 0]))


def hull(mesh, first=-1.0, last=1.0, ragged=None):
    n = 56
    t = np.linspace(first, last, n)
    strakes = 7
    for side in (1, -1):
        for i in range(strakes):
            q = np.linspace(i / strakes, (i + 1) / strakes, 4)
            tt, qq = np.meshgrid(t, q, indexing="ij")
            if ragged is not None:  # The broken end, plank by plank
                tt = ragged(tt, i, side)
            lap = 0.013 * (1 - (qq * strakes - i))
            p = section(tt, qq)
            p[..., 0] += lap + 0.004
            p[..., 0] *= side
            uv = np.stack([qq * 1.2 + i * 0.31, p[..., 2] + i * 1.7], -1).reshape(-1, 2)
            color = np.tile(WHITE if i > 0 else paint("#b9b5a6"), (tt.size, 1))
            mesh.add(p.reshape(-1, 3), grid(n, 4, flip=side < 0), uv, color, weld=False)
            p = section(tt, qq, 0.012)
            p[..., 0] *= side
            mesh.add(p.reshape(-1, 3), grid(n, 4, flip=side > 0), uv, np.array(CEDAR) * [0.92 + 0.05 * (i % 3)] * 3 + [CEDAR[3]] if False else CEDAR, weld=False)
        # Gunwale: an oak rail
        edge = section(t if ragged is None else ragged(t[:, None], strakes - 1, side)[:, 0], np.ones(n)) * [side, 1, 1]
        profile = np.array([[-0.028, -0.045], [0.024, -0.045], [0.024, 0.004], [0.012, 0.014], [-0.018, 0.014], [-0.028, 0.004]])
        p = edge[:, None, :] + np.stack([profile[:, 0] * side, profile[:, 1], 0 * profile[:, 0]], -1)[None]
        uv = np.stack([np.tile(np.linspace(0, 0.2, 6), n), np.repeat(edge[:, 2], 6)], -1)
        mesh.add(p.reshape(-1, 3), grid(n, 6, closed=True, flip=side > 0), uv, OAK, weld=False)
    lo, hi = first * 3.6 + 0.1, last * 3.6 - 0.1
    for z in np.arange(-3.0, 3.01, 0.27):  # Ribs, bent hot
        if not lo < z < hi:
            continue
        for side in (1, -1):
            q = np.linspace(0.0, 0.97, 12)
            path = section(np.full(12, z / 3.6), q, 0.018) * [side, 1, 1]
            wide = np.array([0, 0, 0.014])
            deep = np.array([-0.016 * side, 0.010, 0])
            p = np.stack([path - wide, path - wide + deep, path + wide + deep, path + wide], 1)
            t_ = grid(12, 4, flip=side < 0)
            mesh.add(p.reshape(-1, 3), t_, np.stack([np.tile([0, 0.03, 0.06, 0.09], 12), np.repeat(q, 4)], -1), ASH, weld=False)


def boat():
    m = Mesh()
    hull(m)
    # Keel, stem and sternpost
    t = np.linspace(-1, 1, 60)
    rod(m, section(t, np.zeros(60)) - [0, 0.012, 0], 0.028, OAK, 6)
    for z, w in ((-2.05, 0.23), (-1.15, 0.25), (-0.25, 0.26), (0.65, 0.26), (1.52, 0.24)):  # Thwarts
        width = 2 * half_width(z, 0.22) - 0.01
        block(m, (width, 0.03, w), (0, 0.235, z), CEDAR)
        for side in (1, -1):  # Knees
            block(m, (0.03, 0.17, 0.035), (side * (width / 2 - 0.05), 0.33, z), ASH, [("z", side * -28)])
    for side in (1, -1):  # Risers under them
        z = np.linspace(-2.7, 2.6, 24)
        rod(m, [[side * (half_width(q, 0.20) - 0.012), 0.205, q] for q in z], 0.014, ASH, 4)
    for x in (-0.23, -0.08, 0.08, 0.23):  # Bottom boards
        block(m, (0.13, 0.016, 4.9), (x, -0.125, 0.0), CEDAR)
    # Aft: the platform to stand on, the loggerhead, and the stern's little deck
    def deck(z0, z1, y, color, planks):
        edges = np.linspace(z0, z1, planks + 1)
        for a, c in zip(edges[:-1], edges[1:]):
            narrow = min(half_width(a, y), half_width(c, y))
            block(m, (2 * narrow + 0.01, 0.022, abs(c - a) - 0.006), (0, y, (a + c) / 2), color)
    deck(2.12, 3.15, 0.36, CEDAR, 7)
    deck(3.15, 3.42, 0.60, OAK, 2)
    rod(m, [[0.36, 0.0, 2.42], [0.36, 0.62, 2.42]], 0.048, OAK, 12)
    spun(m, [(0.0, 0), (0.05, 0.0), (0.050, 0.10), (0.066, 0.13), (0.07, 0.18), (0.055, 0.215), (0.0, 0.222)], (0.36, 0.62, 2.42), OAK, 16)
    for k in range(3):  # Three turns of the line round it, scorched
        a = np.linspace(0, 2 * np.pi, 21)
        rod(m, np.stack([0.36 + 0.060 * np.cos(a), np.full(21, 0.66 + 0.023 * k) + 0.02 * a / 6.3, 2.42 + 0.060 * np.sin(a)], -1), 0.011, paint("#8a744a", 0.95), 5)
    # Forward: the box, the clumsy cleat, and the chocks in the stem
    deck(-3.36, -2.62, 0.44, CEDAR, 5)
    width = 2 * half_width(-2.5, 0.60)
    for side in (1, -1):
        block(m, (width / 2 - 0.13, 0.045, 0.26), (side * (width / 4 + 0.065), 0.60, -2.5), OAK)
    block(m, (width, 0.045, 0.10), (0, 0.60, -2.62), OAK)
    coil(m, 0.20, 0.09, 0.466, (0, 0, -2.95), 4)
    coil(m, 0.19, 0.10, 0.487, (0.01, 0, -2.95), 3)
    for side in (1, -1):
        block(m, (0.035, 0.13, 0.17), (side * 0.045, 0.93, -3.50), OAK, [("x", 8)])
        block(m, (0.012, 0.11, 0.13), (side * 0.024, 0.93, -3.51), paint("#6f7274", 0.5), [("x", 8)])
    # Pins and rowlocks for five oars and the steering oar's strap
    for z, side in OARS:
        x = side * (half_width(z - 0.30, sheer((z - 0.30) / 3.6) - 0.02) + 0.02)
        y = sheer((z - 0.30) / 3.6)
        block(m, (0.06, 0.045, 0.34), (x, y + 0.02, z - 0.30), OAK, along=2)
        for d in (-0.07, 0.07):
            rod(m, [[x, y + 0.02, z - 0.30 + d], [x, y + 0.17, z - 0.30 + d]], [0.014, 0.010], ASH, 8)
        rod(m, [[x + 0.03 * np.cos(a), y + 0.06 + 0.05 * k, z - 0.30 + 0.085 * np.sin(a)] for k, a in enumerate(np.linspace(0, 6.28, 9)) for k in (0,)], 0.012, paint("#8a7c5a", 0.95), 5)
    # The line tub, full, between the last two thwarts, and a smaller one
    for at, r, h in (((-0.02, -0.11, 1.08), 0.30, 0.40), ((0.05, -0.11, -0.70), 0.20, 0.27)):
        spun(m, [(0.0, 0.0), (r * 0.93, 0.0), (r, h), (r - 0.018, h), (r - 0.03, h - 0.07), (0, h - 0.07)], at, OAK, 28)
        for y in (0.06, h - 0.07):
            a = np.linspace(0, 2 * np.pi, 29)
            rr = (r * (0.93 + 0.07 * y / h)) + 0.004
            rod(m, np.stack([rr * np.cos(a), np.full(29, y), rr * np.sin(a)], -1) + at, 0.010, IRON, 5)
        coil(m, r - 0.045, 0.045, h - 0.055, at, int((r - 0.09) / 0.024))
        coil(m, r - 0.05, 0.06, h - 0.035, at, int((r - 0.11) / 0.024))
    # Kegs: water to starboard, the lantern keg to port
    for x, z, r, color in ((0.33, 1.80, 0.125, OAK), (-0.34, 1.82, 0.115, paint("#5d6a5c", 0.8))):
        n = [("x", 90)]
        spun(m, [(0, -0.23), (r * 0.8, -0.23), (r * 0.94, -0.12), (r, 0), (r * 0.94, 0.12), (r * 0.8, 0.23), (0, 0.23)], (x, 0.0, z), color, 18, n)
        for d in (-0.17, -0.07, 0.07, 0.17):
            a = np.linspace(0, 2 * np.pi, 19)
            rr = r * (1 - 0.8 * abs(d) ** 1.3) + 0.004
            rod(m, np.stack([rr * np.cos(a) + x, rr * np.sin(a), np.full(19, d) + z], -1), 0.006, IRON, 4)
    # Compass in its box, by the steersman's feet
    block(m, (0.17, 0.09, 0.17), (-0.30, 0.418, 2.30), OAK)
    spun(m, [(0.0, 0), (0.066, 0.0), (0.072, 0.02), (0.066, 0.022), (0.062, 0.008), (0, 0.008)], (-0.30, 0.464, 2.30), BRASS, 20)
    # Paddles and the waif poles, lashed along the sides
    for side, x, y in ((1, 0.60, 0.30), (1, 0.56, 0.27), (-1, 0.62, 0.30)):
        rod(m, [[side * x, y, -1.9], [side * x, y, 1.0]], 0.015, ASH, 6)
    block(m, (0.16, 0.014, 0.5), (0.59, 0.27, -2.0), ASH, along=2)
    # Boat-knife and hatchet, ready by the chocks
    block(m, (0.012, 0.004, 0.22), (-0.13, 0.63, -2.63), STEEL, [("y", 14)])
    block(m, (0.022, 0.020, 0.12), (-0.09, 0.632, -2.47), OAK, [("y", 14)])
    rod(m, [[0.16, 0.638, -2.66], [0.30, 0.638, -2.42]], 0.013, ASH, 6)
    block(m, (0.10, 0.020, 0.07), (0.155, 0.640, -2.68), IRON, [("y", 30)])
    # The crotch: "a notched stick of a peculiar form, some two feet in length"
    foot = np.array([half_width(-2.72, 0.62) - 0.0, 0.55, -2.72])
    rod(m, [foot, foot + [0.02, 0.48, 0]], 0.017, OAK, 8)
    for y in (0.34, 0.50):
        rod(m, [foot + [0.015, y - 0.06, 0], foot + [-0.05, y, 0], foot + [-0.065, y + 0.05, 0]], 0.012, OAK, 6)
    return m


OARS = ((-2.05, 1), (-1.15, -1), (-0.25, 1), (0.65, -1), (1.52, 1))  # Seat, and the side her blade is on


def oar(length, inboard):
    """Lies along +X with its pin at the origin and its blade outside."""
    m = Mesh()
    out = length - inboard
    x = np.array([-inboard, -inboard + 0.02, -inboard + 0.30, -inboard + 0.36, 0, out - 1.7, out - 1.5])
    r = np.array([0.016, 0.019, 0.019, 0.029, 0.032, 0.026, 0.024])
    rod(m, np.stack([x, 0 * x, 0 * x], -1), r, ASH, 10)
    spun(m, [(0.032, -0.10), (0.038, -0.09), (0.038, 0.09), (0.032, 0.10)], (0, 0, 0), paint("#5a4632", 0.8), 12, [("z", 90)])
    n = 14
    s = np.linspace(0, 1, n)
    wide = 0.024 + 0.066 * np.clip(s / 0.35, 0, 1) ** 0.8
    wide[-1] *= 0.86
    thick = 0.022 * (1 - s) + 0.006
    a = np.linspace(0, 2 * np.pi, 9)[:-1]
    p = np.stack([np.repeat(out - 1.55 + 1.55 * s, 8), (wide[:, None] * np.sin(a)).reshape(-1), (thick[:, None] * np.cos(a)).reshape(-1)], -1)
    uv = np.stack([p[:, 1], p[:, 0]], -1)
    white = np.where((p[:, 0] > out - 0.42)[:, None], WHITE, ASH)
    m.add(p, grid(n, 8, closed=True, flip=True), uv, white)
    m.add(np.concatenate([p[-8:], [[out + 0.005, 0, 0]]]), [(8, j, (j + 1) % 8) for j in range(8)], None, WHITE)
    return m


def harpoon():
    """Lies along -Z, point first, with its balance at the origin."""
    m = Mesh()
    rod(m, [[0, 0, 1.35], [0, 0, -0.35]], [0.021, 0.025], paint("#7d6a4c", 0.9), 8)  # The pole, bark still on
    for k in range(5):
        a = np.linspace(0, 2 * np.pi, 13)
        rod(m, np.stack([0.029 * np.cos(a), 0.029 * np.sin(a), np.full(13, -0.30 + 0.02 * k)], -1), 0.007, LINE, 4)
    rod(m, [[0, 0, -0.25], [0, 0, -0.42], [0, 0, -0.50], [0, 0, -1.18]], [0.027, 0.024, 0.010, 0.009], IRON, 8)
    p = np.array([[0, 0, -1.36], [0.055, 0, -1.10], [0.013, 0, -1.17], [-0.013, 0, -1.17], [-0.055, 0, -1.10], [0, 0.008, -1.18], [0, -0.008, -1.18]])
    t = [(0, 5, 1), (1, 5, 2), (2, 5, 3), (3, 5, 4), (4, 5, 0), (0, 1, 6), (1, 2, 6), (2, 3, 6), (3, 4, 6), (4, 0, 6)]
    m.add(p, [(a, c, b) for a, b, c in t], None, STEEL, weld=False)
    a = np.linspace(0, 1, 12)  # Short-warp, looped back along the pole
    rod(m, np.stack([0.03 + 0.03 * np.sin(a * 3.1), -0.05 * np.sin(a * 3.1), -0.45 + 1.3 * a], -1), 0.009, LINE, 5)
    return m


def piggin():
    m = Mesh()
    spun(m, [(0, 0), (0.095, 0), (0.115, 0.17), (0.103, 0.17), (0.086, 0.015), (0, 0.015)], (0, 0, 0), OAK, 18)
    rod(m, [[0.108, 0.02, 0], [0.12, 0.17, 0], [0.128, 0.32, 0]], [0.014, 0.016, 0.018], OAK, 7)
    for y, r in ((0.04, 0.102), (0.13, 0.113)):
        a = np.linspace(0, 2 * np.pi, 19)
        rod(m, np.stack([r * np.cos(a), np.full(19, y), r * np.sin(a)], -1), 0.006, IRON, 4)
    return m


def lantern():
    m = Mesh()
    spun(m, [(0, 0), (0.07, 0), (0.075, 0.02), (0.06, 0.03)], (0, 0, 0), IRON, 14)
    spun(m, [(0.062, 0.20), (0.07, 0.21), (0.045, 0.26), (0.02, 0.28), (0, 0.285)], (0, 0, 0), IRON, 14)
    for a in np.linspace(0, 2 * np.pi, 5)[:-1]:
        rod(m, [[0.06 * np.cos(a), 0.02, 0.06 * np.sin(a)], [0.06 * np.cos(a), 0.21, 0.06 * np.sin(a)]], 0.005, IRON, 5)
    a = np.linspace(0, np.pi, 13)
    rod(m, np.stack([0.05 * np.cos(a), 0.27 + 0.07 * np.sin(a), 0 * a], -1), 0.004, IRON, 4)
    spun(m, [(0, 0.03), (0.022, 0.03), (0.022, 0.09), (0, 0.092)], (0, 0, 0), WHITE, 10)
    return m


def coffin():
    """Queequeg's, "life-buoy": caulked, pitched, and hung round with thirty lines of three feet."""
    m = Mesh()
    outline = np.array([(-0.20, -1.02), (0.20, -1.02), (0.36, -0.52), (0.23, 1.02), (-0.23, 1.02), (-0.36, -0.52)])
    wood, lid = paint("#4c3826", 0.6), paint("#5b4630", 0.62)
    n = len(outline)
    for i in range(n):
        a, b = outline[i], outline[(i + 1) % n]
        for k in range(2):  # Two planks high
            y0, y1 = -0.24 + 0.21 * k, -0.035 + 0.21 * k
            p = [[a[0], y0, a[1]], [b[0], y0, b[1]], [b[0], y1, b[1]], [a[0], y1, a[1]]]
            l = np.linalg.norm(b - a)
            m.add(p, [(0, 2, 1), (0, 3, 2)], [[y0, 0], [y0, l], [y1, l], [y1, 0]], wood)
        for y in (-0.03, 0.182):  # Pitch in every seam
            rod(m, [[a[0], y, a[1]], [b[0], y, b[1]]], 0.007, TAR, 5)
    for y, up, s in ((0.182, True, 1.06), (0.22, True, 0.98), (-0.24, False, 1.0)):
        p = np.stack([outline[:, 0] * s, np.full(n, y), outline[:, 1] * (1 + (s - 1) * 0.4)], -1)
        t = [(0, i + 1, i) if up else (0, i, i + 1) for i in range(1, n - 1)]
        m.add(p, [(a, c, b) for a, b, c in t], p[:, [0, 2]], lid if up else wood)
        if up:
            q = np.concatenate([p - [0, 0.036, 0], p])
            m.add(q, [r for i in range(n) for r in ((i, i + n, (i + 1) % n), ((i + 1) % n, i + n, (i + 1) % n + n))], np.stack([q[:, 1], q[:, 2]], -1), lid, weld=False)
    # Strange figures cut in the lid, after his tattooing
    for k in range(9):
        z = -0.78 + 0.19 * k
        w = 0.20 - 0.05 * abs(k - 2) / 3
        a = np.linspace(0, 2 * np.pi, 17)
        if k % 3 == 0:
            for r in (0.03, 0.055):
                rod(m, np.stack([r * np.cos(a), np.full(17, 0.221), z + r * np.sin(a)], -1), 0.0035, BLACK, 4)
        elif k % 3 == 1:
            rod(m, [[-w + 2 * w * j / 10, 0.221, z + 0.028 * (-1) ** j] for j in range(11)], 0.0035, BLACK, 4)
        else:
            for side in (1, -1):
                s = np.linspace(0, 9, 24)
                rod(m, np.stack([side * (0.10 + 0.045 * np.exp(-s * 0.16) * np.cos(s)), np.full(24, 0.221), z + 0.045 * np.exp(-s * 0.16) * np.sin(s)], -1), 0.0035, BLACK, 4)
    # Life-lines with Turk's-head knots
    edge = []
    for i in range(n):
        a, b = outline[i], outline[(i + 1) % n]
        steps = max(1, int(np.linalg.norm(b - a) / 0.17))
        edge += [a + (b - a) * j / steps for j in range(steps)]
    for k, e in enumerate(edge):
        e3 = np.array([e[0], 0.16, e[1]]) * [1.03, 1, 1.01]
        away = np.array([e[0], 0, e[1] * 0.3])
        away /= np.linalg.norm(away)
        s = np.linspace(0, 1, 7)[:, None]
        sway = dice.uniform(-0.12, 0.12)
        path = e3 + away * (0.02 + 0.10 * s ** 2) + np.array([0, -1, 0]) * 0.52 * s + np.array([sway, 0, dice.uniform(-0.1, 0.1)]) * s ** 2
        rod(m, path, 0.008, LINE, 5)
        spun(m, [(0, -0.02), (0.02, -0.01), (0.02, 0.01), (0, 0.02)], path[-1], LINE, 7)
    return m


def broken_boat():
    """Her stern half, as the whale leaves it."""
    m = Mesh()
    r = np.random.default_rng(3)
    jag = r.uniform(-0.12, 0.10, (7, 2))
    hull(m, -0.05, 1.0, lambda t, i, side: np.maximum(t, -0.02 + jag[i, 0 if side > 0 else 1]))
    for z in (0.65, 1.52):
        block(m, (2 * half_width(z, 0.22), 0.03, 0.25), (0, 0.235, z), CEDAR)
    for x in (-0.23, -0.08, 0.08, 0.23):
        block(m, (0.13, 0.016, 2.3 + r.uniform(-0.3, 0.3)), (x, -0.125, 1.45), CEDAR)
    rod(m, [[0.36, 0.0, 2.42], [0.36, 0.80, 2.42]], 0.055, OAK, 12)
    for a, c in ((2.12, 2.6), (2.6, 3.1)):
        block(m, (2 * half_width(c, 0.36), 0.022, c - a - 0.01), (0, 0.36, (a + c) / 2), CEDAR)
    return m


def plank(length, wide, seed):
    m = Mesh()
    r = np.random.default_rng(seed)
    n = 9
    x = np.linspace(-wide / 2, wide / 2, n)
    a, b = -length / 2 + r.uniform(-0.16, 0.16, n), length / 2 + r.uniform(-0.22, 0.22, n)
    for y, up in ((0.008, 1), (-0.008, -1)):
        p = np.concatenate([np.stack([x, np.full(n, y), a], -1), np.stack([x, np.full(n, y), b], -1)])
        m.add(p, grid(2, n, flip=up < 0), p[:, [0, 2]], WHITE if up < 0 else CEDAR)
    return m


# Beasts

def lofted(mesh, z, wide, up, down, color, sides=14, uv_scale=1.0):
    a = np.linspace(0, 2 * np.pi, sides + 1)
    p = np.stack([np.asarray(wide)[:, None] * np.cos(a), np.where(np.sin(a) > 0, np.asarray(up)[:, None] * np.sin(a), np.asarray(down)[:, None] * np.sin(a)), np.repeat(np.asarray(z)[:, None], sides + 1, 1)], -1).reshape(-1, 3)
    c = color(p) if callable(color) else color
    mesh.add(p, grid(len(z), sides + 1, flip=True), p[:, [0, 2]] * uv_scale, c)


def fin(mesh, points, color, thick=0.02, across="x"):
    """A blade from its outline: [(along z, up or out)], in the plane across `across`."""
    p = np.array(points, float)
    middle = p.mean(0)
    axis = {"x": 0, "y": 1}[across]
    for side in (1, -1):
        q = np.zeros((len(p) + 1, 3))
        q[:-1, 2], q[:-1, 1 - axis] = p[:, 0], p[:, 1]
        q[-1, 2], q[-1, 1 - axis] = middle
        q[-1, axis] = side * thick
        t = np.array([(len(p), j, (j + 1) % len(p)) for j in range(len(p))])
        n = np.cross(q[t[0][1]] - q[t[0][0]], q[t[0][2]] - q[t[0][0]])
        mesh.add(q, t if n[axis] * side > 0 else t[:, ::-1], None, color)


def shark():
    """A 3.2 m oceanic shark. chase_beasts bends it."""
    m = Mesh()
    grey, pale = np.array(paint("#54606a", 0.35)), np.array(paint("#b9bdb8", 0.4))
    z = np.array([-1.6, -1.55, -1.42, -1.2, -0.9, -0.5, 0.0, 0.5, 0.95, 1.25, 1.42])
    lofted(m, z, [0.01, 0.07, 0.14, 0.20, 0.25, 0.29, 0.28, 0.20, 0.11, 0.06, 0.04], [0.01, 0.05, 0.11, 0.17, 0.23, 0.28, 0.26, 0.17, 0.09, 0.06, 0.05],
           [0.01, 0.04, 0.09, 0.14, 0.2, 0.25, 0.24, 0.16, 0.08, 0.05, 0.04], lambda p: np.where((p[:, 1] < -0.06)[:, None], pale, grey))
    fin(m, [(-0.38, 0.20), (-0.22, 0.42), (-0.04, 0.62), (0.13, 0.74), (0.23, 0.77), (0.20, 0.70), (0.13, 0.56), (0.10, 0.42), (0.12, 0.30), (0.22, 0.20)], grey)
    fin(m, [(1.3, 0.0), (1.75, 0.62), (1.85, 0.60), (1.55, 0.05), (1.72, -0.34), (1.62, -0.36)], grey)
    fin(m, [(0.85, 0.08), (1.05, 0.20), (1.08, 0.08)], grey)
    for side in (1, -1):
        fin(m, [(-0.75, side * 0.2), (-0.32, side * 0.98), (-0.2, side * 0.98), (-0.35, side * 0.2)], grey, across="y")
        a = np.linspace(0, 2 * np.pi, 9)
        spun(m, [(0, -0.02), (0.022, 0), (0, 0.02)], (side * 0.155, 0.04, -1.32), BLACK, 8)
    return m


def bird(body, under, tip, span=0.62, chord=0.19, tail_long=0.0):
    """Wings lie flat along X. chase_beasts beats them by how far out a point is."""
    m = Mesh()
    b, u = np.array(paint(body, 0.9)), np.array(paint(under, 0.9))
    lofted(m, [-0.27, -0.245, -0.20, -0.14, -0.05, 0.07, 0.17, 0.24], [0.004, 0.018, 0.034, 0.036, 0.058, 0.062, 0.038, 0.016], [0.004, 0.017, 0.034, 0.034, 0.05, 0.05, 0.03, 0.012],
           [0.004, 0.012, 0.03, 0.034, 0.055, 0.06, 0.03, 0.008], lambda p: np.where((p[:, 2] < -0.232)[:, None], np.array(paint("#c08a3a", 0.6)), u), 10)
    n = 9
    s = np.linspace(0, 1, n)
    for side in (1, -1):
        lead = -0.10 - 0.075 * np.sin(np.pi * np.minimum(s * 1.35, 1)) + 0.17 * np.clip(s - 0.42, 0, 1) ** 1.2
        trail = lead + chord * (1 - 0.88 * s ** 2.4)
        x = side * (0.03 + s * span)
        y = 0.02 + 0.03 * np.sin(np.pi * s)
        q = np.linspace(0, 1, 4)
        for up in (1, -1):
            p = np.stack([np.repeat(x, 4), np.repeat(y, 4) + np.tile(up * 0.010 * np.sin(np.pi * q ** 0.6), n) * np.repeat(1 - 0.8 * s, 4), (lead[:, None] + (trail - lead)[:, None] * q).reshape(-1)], -1)
            c = np.where((np.repeat(s, 4) > 0.84)[:, None], np.array(paint(tip, 0.9)), b if up > 0 else u)
            m.add(p, grid(n, 4, flip=(side > 0) != (up > 0)), None, c)
    t = 0.22 + np.array([0, 0.13, 0.15, 0.13, 0]) + tail_long * np.array([0, 0.3, 1, 0.3, 0])
    p = [[-0.018, 0.008, 0.20], [-0.06, 0.004, t[1]], [0, 0.006, t[2]], [0.06, 0.004, t[3]], [0.018, 0.008, 0.20]]
    m.add(p, [(0, 1, 2), (0, 2, 4), (2, 3, 4)], None, u)
    m.add(p, [(0, 2, 1), (0, 4, 2), (2, 4, 3)], None, u)
    return m


# The ship, to be seen from a hundred meters or more

def ship(hull_paint, streak, sails=True):
    m = Mesh()
    black, white, deckwood = np.array(paint(hull_paint, 0.6)), np.array(paint(streak, 0.7)), paint("#8f8168", 0.9)
    L = 16.5
    n = 30
    t = np.linspace(-1, 1, n)
    a = np.abs(t)
    half = 4.1 * np.where(t < 0, (1 - a ** 3.2) ** 0.62, (1 - 0.42 * a ** 3))
    rail = 3.5 + 1.3 * np.where(t < 0, a ** 2, 0.75 * a ** 2.4)
    keel = np.where(t < -0.8, (a - 0.8) / 0.2 * 3.0, 0) - 2.6
    q = np.linspace(0, 1, 9)
    for side in (1, -1):
        tt, qq = np.meshgrid(np.arange(n), q, indexing="ij")
        x = half[tt] * np.sin(np.clip(qq * 1.25, 0, 1) * np.pi / 2) ** (0.55 + 0.7 * a[tt] ** 3) * (1 - 0.07 * np.clip(qq - 0.7, 0, 1))
        y = keel[tt] + (rail[tt] - keel[tt]) * qq
        p = np.stack([side * x, y, L * t[tt]], -1).reshape(-1, 3)
        up = (y - rail[tt]).reshape(-1)
        c = np.where(((up > -2.3) & (up < -1.0))[:, None], white, black)
        m.add(p, grid(n, 9, flip=side < 0), None, c)
        # False gunports in the white streak
        for k in range(-5, 6):
            z = k * 2.5
            w = np.interp(z / L, t, half) * 0.995 + 0.02
            block(m, (0.05, 0.75, 0.95), (side * w, np.interp(z / L, t, rail) - 1.62, z), BLACK)
        if side > 0 or True:
            for z in (-3.5, 3.5, 9.5):  # Boats on their cranes
                w = np.interp(z / L, t, half)
                p, tr = tube(np.array([[0, 0.5, -3.6], [0, 0.1, -2.6], [0, 0, 0], [0, 0.1, 2.6], [0, 0.5, 3.6]]), [0.02, 0.6, 0.85, 0.6, 0.02], 8)
                m.add(p * [1, 0.7, 1] + [side * (w + 1.0), 4.4, z], tr, None, WHITE)
                for d in (-2.4, 2.4):
                    rod(m, [[side * w, 3.0, z + d], [side * (w + 0.4), 6.2, z + d], [side * (w + 1.1), 6.6, z + d]], 0.09, BLACK, 5)
    p = np.stack([np.concatenate([-half, half]) * 0.94, np.tile(rail - 0.9, 2), np.tile(L * t, 2)], -1)
    m.add(p, [r for i in range(n - 1) for r in ((i, i + 1, i + n), (i + n, i + 1, i + n + 1))], None, deckwood)
    block(m, (6.4, 3.0, 0.2), (0, 2.9, L), BLACK)
    block(m, (3.2, 2.2, 2.6), (0, 4.0, -1.4), paint("#7a4a38", 0.9))  # The try-works
    spar = paint("#a08a62", 0.8)
    rod(m, [[0, 4.6, -15.5], [0, 7.4, -24.5]], [0.32, 0.14], spar, 8)  # Bowsprit
    cloth, edge = np.array(paint("#cfc7b2", 0.95)), np.array(paint("#a59d88", 0.95))
    for z, tall in ((-9.0, 27.0), (0.6, 30.0), (9.8, 24.0)):
        rod(m, [[0, 0, z], [0, tall * 0.6, z + 0.5], [0, tall, z + 0.9]], [0.42, 0.28, 0.08], spar, 8)
        spun(m, [(0, 0), (1.3, 0.1), (1.35, 0.3), (0, 0.3)], (0, tall * 0.42, z + 0.3), OAK, 10)
        yards = [(0.24, 7.6), (0.45, 6.8), (0.68, 5.1), (0.85, 3.6)]
        for k, (h, w) in enumerate(yards):
            y, zz = tall * h + 1.0, z - 0.45 + 0.9 * h
            rod(m, [[-w, y, zz], [0, y + 0.05, zz], [w, y, zz]], [0.07, 0.16, 0.07], spar, 6)
            foot = tall * (yards[k - 1][0] if k else 0.0) + (1.3 if k else 5.4)
            low = yards[k - 1][1] * 0.95 if k else 6.6
            if not sails or (k == 0 and z > 5):
                rod(m, [[-w * 0.9, y + 0.25, zz], [0, y + 0.4, zz], [w * 0.9, y + 0.25, zz]], [0.1, 0.3, 0.1], cloth, 6)
                continue
            u, v = np.meshgrid(np.linspace(-1, 1, 7), np.linspace(0, 1, 6), indexing="ij")
            belly = 1.5 * (1 - u ** 2) ** 0.8 * np.sin(np.pi * np.clip(v * 0.93, 0, 1)) ** 0.7
            px = u * (w * 0.93 * (1 - v) + low * v)
            py = y - 0.15 - (y - 0.15 - foot - 0.5 * (1 - u ** 2) * v) * v
            p = np.stack([px, py, zz - 0.1 - belly], -1).reshape(-1, 3)
            c = np.where((np.abs(np.abs(u) - 0.33) < 0.1).reshape(-1)[:, None], edge, cloth)
            for f in (True, False):
                m.add(p, grid(7, 6, flip=f), None, c)
        for side in (1, -1):  # Shrouds and ratlines
            w = np.interp(z / L, t, half)
            feet = [[side * w, 3.6, z + 0.6 + 0.7 * j] for j in range(4)]
            head = np.array([side * 0.7, tall * 0.42, z + 0.4])
            for f in feet:
                rod(m, [f, head], 0.035, TAR, 3)
            for h in np.linspace(0.1, 0.9, 9):
                rod(m, [np.array(feet[0]) * (1 - h) + head * h, np.array(feet[-1]) * (1 - h) + head * h], 0.02, TAR, 3)
            rod(m, [[side * w * 0.95, 3.7, z + 2.6], [0, tall * 0.8, z + 0.7]], 0.03, TAR, 3)
    if sails:  # Jibs and the spanker
        for tri in ([(0, 7.6, -23.5), (0, 20.0, -9.3), (0.8, 7.2, -11.8)], [(0, 7.0, -20.0), (0, 14.5, -9.3), (0.7, 6.0, -11.0)]):
            m.add(tri, [(0, 1, 2)], None, cloth)
            m.add(tri, [(0, 2, 1)], None, cloth)
        q4 = [(0, 6.3, 10.2), (1.2, 6.5, 19.0), (1.0, 14.8, 16.0), (0, 12.5, 10.4)]
        m.add(q4, [(0, 1, 2), (0, 2, 3)], None, cloth)
        m.add(q4, [(0, 2, 1), (0, 3, 2)], None, cloth)
    for a_, b_ in (((0, 7.4, -24.3), (0, 25.5, -8.3)), ((0, 26.5, -8.4), (0, 28.5, 1.2)), ((0, 28.0, 1.4), (0, 22.5, 10.4)), ((0, 22.0, 10.6), (0, 5.0, 16.4))):
        rod(m, [a_, b_], 0.035, TAR, 3)
    return m


def flag():
    m = Mesh()
    n = 12
    x, y = np.meshgrid(np.linspace(0, 1, n), np.linspace(-0.5, 0.5, 4), indexing="ij")
    p = np.stack([0 * x, y * (1 - 0.0 * x), x], -1).reshape(-1, 3)
    for f in (True, False):
        m.add(p, grid(n, 4, flip=f), np.stack([y, x], -1).reshape(-1, 2), RED)
    return m


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    write(OUT / "boat.glb", {
        "Boat": boat(), "Oar": oar(4.7, 1.25), "SteeringOar": oar(6.2, 1.5), "Harpoon": harpoon(), "Piggin": piggin(), "Lantern": lantern(),
        "Coffin": coffin(), "Broken": broken_boat(), "PlankA": plank(2.4, 0.16, 5), "PlankB": plank(1.3, 0.15, 8),
        "Shark": shark(), "Gull": bird("#d9dcdc", "#eef0ee", "#d9dcdc", 0.62, 0.17, 0.3), "Hawk": bird("#33291f", "#6b5a45", "#1a1512", 0.85, 0.27),
        "Pequod": ship("#211d19", "#b9ad92"), "Rachel": ship("#1e2320", "#8d8f86"), "Flag": flag()})
