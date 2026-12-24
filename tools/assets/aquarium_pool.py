#!/usr/bin/env python3
"""Makes game/props/aquarium/pool_models.glb: the touch pool, what lives in it,
the visitor's hand, and the model of midtown for the tide table.

  tools/assets/aquarium_pool.py

Everything is our own arithmetic. The model of midtown is cut from
data/city/buildings.json and streets.json (NYC Open Data). Also writes
data/aquarium/pool_city.json, the heights of its roofs, for boats to rest on.
Needs numpy, scipy and scikit-image.
"""
import base64
import json
import math
import struct
from pathlib import Path

import numpy as np
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "game/props/aquarium/pool_models.glb"
dice = np.random.default_rng(11)
meshes = {}


def linear(color):
    c = np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


class Mesh:
    """Points, normals, colors (linear, with alpha) and one UV set."""

    def __init__(self):
        self.p, self.n, self.c, self.t, self.i = [], [], [], [], []
        self.count = 0

    def add(self, p, i, c, n=None, t=None):
        p, i = np.asarray(p, float), np.asarray(i, int).reshape(-1, 3)
        if n is None:
            face = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]])
            n = np.zeros_like(p)
            for k in range(3):
                np.add.at(n, i[:, k], face)
        n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
        # Turn every face the way its normals point.
        face = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]])
        wrong = np.sum(face * (n[i[:, 0]] + n[i[:, 1]] + n[i[:, 2]]), axis=1) < 0
        i[wrong] = i[wrong][:, ::-1]
        c = np.asarray(c, float)
        if c.ndim == 1:
            c = np.tile(c, (len(p), 1))
        if c.shape[1] == 3:
            c = np.hstack([c, np.ones((len(p), 1))])
        self.p.append(p)
        self.n.append(n)
        self.c.append(c)
        self.t.append(np.zeros((len(p), 2)) if t is None else np.asarray(t, float))
        self.i.append(i + self.count)
        self.count += len(p)
        return self

    def flat(self, corners, color, t=None):
        """One flat polygon, already convex, given in order."""
        corners = np.asarray(corners, float)
        way = np.cross(corners[1] - corners[0], corners[2] - corners[0])
        i = [(0, k, k + 1) for k in range(1, len(corners) - 1)]
        return self.add(corners, i, color, np.tile(way, (len(corners), 1)), t)

    def done(self, name):
        meshes[name] = [np.vstack(x) for x in (self.p, self.n, self.c, self.t, self.i)]


def noise(p, scale, seed=0):
    """Smooth lumps between -1 and 1."""
    r = np.random.default_rng(seed)
    out = 0
    for k in range(5):
        way = r.normal(size=3)
        way /= np.linalg.norm(way)
        out = out + np.sin(p @ way * scale * r.uniform(0.7, 1.6) + r.uniform(0, 6))
    return out / 3.2


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def capsule(p, a, b, ra, rb, squash=1.0):
    """A rounded bar, thinner at one end. `squash` flattens it in y."""
    a, b = np.array(a, float), np.array(b, float)
    s = np.array([1, 1 / squash, 1])
    q, d = (p - a) * s, (b - a) * s
    h = np.clip(q @ d / (d @ d), 0, 1)
    return (np.linalg.norm(q - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)) * min(squash, 1.0)


def ball(p, at, size):
    size = np.array(size, float)
    q = (p - np.array(at)) / size
    return (np.linalg.norm(q, axis=-1) - 1) * size.min()


def solid(field, low, high, step):
    """The skin of a distance field."""
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    p, i, _, _ = marching_cubes(field(grid.reshape(-1, 3)).reshape(grid.shape[:3]), 0.0)
    p = p * step + np.array(low)
    e = step * 0.5
    n = np.stack([field(p + e * np.eye(3)[k]) - field(p - e * np.eye(3)[k]) for k in range(3)], -1)
    # Tiny slivers cost triangles and show nothing.
    a = np.linalg.norm(np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]]), axis=1)
    return p, i[a > step * step * 0.02], n


def tube(path, radii, color, sides=6, loose=None, t=None):
    """A tapering bar along a path, as arguments for Mesh.add."""
    path = np.asarray(path, float)
    radii = np.broadcast_to(radii, len(path))
    along = np.gradient(path, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    across = np.cross(along[0], [0, 1, 0] if abs(along[0][1]) < 0.9 else [1, 0, 0])
    p, n, c, uv = [], [], [], []
    color = np.asarray(color, float)
    for k in range(len(path)):
        across = across - along[k] * (across @ along[k])
        across /= np.linalg.norm(across)
        up = np.cross(across, along[k])
        for s in range(sides):
            a = 2 * np.pi * s / sides
            way = across * np.cos(a) + up * np.sin(a)
            p.append(path[k] + way * radii[k])
            n.append(way)
            tint = color[k] if color.ndim == 2 else color
            c.append(np.append(tint[:3], 1.0 if loose is None else loose[k]))
            uv.append((0, 0) if t is None else t[k])
    i = []
    for k in range(len(path) - 1):
        for s in range(sides):
            a, b = k * sides + s, k * sides + (s + 1) % sides
            i += [(a, b, b + sides), (a, b + sides, a + sides)]
    return p, i, c, np.array(n), uv


def sphere(at, size, color, sides=10, t=None):
    rows = max(sides // 2, 4)
    p, i = [], []
    for a in range(rows + 1):
        for s in range(sides):
            up, turn = np.pi * a / rows, 2 * np.pi * s / sides
            p.append((np.sin(up) * np.cos(turn), np.cos(up), np.sin(up) * np.sin(turn)))
    for a in range(rows):
        for s in range(sides):
            j, k = a * sides + s, a * sides + (s + 1) % sides
            i += [(j, k, k + sides), (j, k + sides, j + sides)]
    p = np.array(p)
    size = np.broadcast_to(size, 3)
    return p * size + np.array(at), i, color, p / size, None if t is None else np.tile(t, (len(p), 1))


# --- The pool ---

def outline(grow=0.0, count=96):
    """The water's edge: a rounded bean with a bay in front for whoever kneels there."""
    a = np.linspace(0, 2 * np.pi, count, endpoint=False)
    c, s = np.cos(a), np.sin(a)
    x = 2.08 * np.sign(c) * np.abs(c) ** 0.84
    z = 1.12 * np.sign(s) * np.abs(s) ** 0.84
    z = z - np.where(s > 0, 0.36 * np.exp(-(x / 0.85) ** 2), 0)
    p = np.stack([x, z], 1)
    if grow:
        d = np.roll(p, -1, 0) - np.roll(p, 1, 0)
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        p = p + np.stack([d[:, 1], -d[:, 0]], 1) * grow
    return p


BOTTOM, WATER, RIM = 0.24, 0.56, 0.64
STONES = [(-1.45, -0.62, 0.17), (-1.2, -0.75, 0.11), (-1.62, -0.35, 0.1), (1.5, -0.55, 0.19), (1.2, -0.72, 0.12), (1.72, -0.25, 0.1),
          (0.25, -0.83, 0.16), (0.5, -0.76, 0.1), (-0.35, -0.86, 0.09), (-1.55, 0.6, 0.12), (1.35, 0.68, 0.13), (1.12, 0.76, 0.08),
          (-0.72, -0.2, 0.07), (0.62, 0.12, 0.06), (-1.85, 0.2, 0.08), (0.95, -0.35, 0.05)]


def bed(x, z):
    """How high the sand is."""
    return BOTTOM + 0.022 * np.sin(x * 2.1 + 0.6) * np.cos(z * 2.6) + 0.05 * np.clip(np.hypot(x / 2.08, z / 1.12) - 0.55, 0, 1) ** 1.5


def pool():
    edge, rings = outline(), 22
    n = len(edge)
    p = [(0, 0)]
    for r in range(1, rings + 1):
        p += list(edge * r / rings)
    p = np.array(p)
    y = bed(p[:, 0], p[:, 1])
    shade = np.ones(len(p))
    for x, z, r in STONES: # Soft shadows where things sit in the sand.
        shade *= 1 - 0.6 * np.exp(-np.maximum(np.hypot(p[:, 0] - x, p[:, 1] - z) - r * 0.85, 0) / 0.05)
    around = np.tile(np.arange(n), rings)
    out = np.repeat(np.arange(1, rings + 1) / rings, n)
    shade[1:] *= 1 - 0.45 * np.clip((out - 0.9) / 0.1, 0, 1)
    i = [(0, 1 + s, 1 + (s + 1) % n) for s in range(n)]
    for r in range(rings - 1):
        for s in range(n):
            a, b = 1 + r * n + s, 1 + r * n + (s + 1) % n
            i += [(a, b, b + n), (a, b + n, a + n)]
    full = np.stack([p[:, 0], y, p[:, 1]], 1)
    up = np.tile([0.0, 1, 0], (len(p), 1))
    e = 0.01
    up[:, 0] = -(bed(p[:, 0] + e, p[:, 1]) - y) / e
    up[:, 2] = -(bed(p[:, 0], p[:, 1] + e) - y) / e
    sand = np.stack([shade] * 3, 1)
    Mesh().add(full, i, sand, up).done("sand")
    top = np.stack([p[:, 0], np.zeros(len(p)), p[:, 1]], 1)
    Mesh().add(top, i, [1.0, 1, 1], np.tile([0.0, 1, 0], (len(p), 1)), np.stack([np.append(0, out), np.append(0, around / n)], 1)).done("surface")
    # The tiled inside.
    d = np.roll(edge, -1, 0) - np.roll(edge, 1, 0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    inward = np.stack([-d[:, 1], np.zeros(n), d[:, 0]], 1)
    rows = [BOTTOM - 0.02, BOTTOM + 0.1, WATER, RIM]
    p, c, i = [], [], []
    for k, h in enumerate(rows):
        p += [(x, h, z) for x, z in edge]
        c += [[(0.45, 0.8, 1, 1)[k]] * 3] * n
    for k in range(3):
        for s in range(n):
            a, b = k * n + s, k * n + (s + 1) % n
            i += [(a, b, b + n), (a, b + n, a + n)]
    Mesh().add(p, i, c, np.tile(inward, (4, 1))).done("liner")


def stones():
    m = Mesh()
    colors = ["#6f7a72", "#8a7f6c", "#5b6670", "#94897a", "#4f5a55", "#7b6a62"]
    for k, (x, z, r) in enumerate(STONES):
        size = np.array([1, 0.62, 0.8]) * r * dice.uniform(0.85, 1.15, 3)
        p, i, _, _, _ = sphere((0, 0, 0), 1.0, None, 16 if r > 0.09 else 12)
        lumps = 1 + 0.16 * noise(p, 2.2, k) + 0.05 * noise(p, 6, k + 50)
        q = p * lumps[:, None] * size
        a = dice.uniform(0, 6)
        q = q @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        base = linear(colors[k % 6])
        algae = np.clip(q[:, 1] / size[1] * 0.9 + 0.35 * noise(p, 5, k + 90) - 0.25, 0, 1)[:, None]
        band = (0.9 + 0.22 * noise(p * [0.4, 3, 0.4], 3, k + 9))[:, None]
        c = base * band * (1 - 0.55 * algae) + linear("#5f7a34") * 0.55 * algae
        c *= (0.35 + 0.65 * np.clip(q[:, 1] / size[1] + 0.75, 0, 1))[:, None]
        m.add(q + [x, bed(x, z) + size[1] * 0.42, z], i, c)
    # Broken shell and pebbles.
    for _ in range(110):
        a, r = dice.uniform(0, 2 * np.pi), np.sqrt(dice.uniform(0.02, 0.86))
        x, z = 2.0 * r * np.cos(a), 1.05 * r * np.sin(a) - (0.25 if math.sin(a) > 0 else 0)
        s = dice.uniform(0.005, 0.014)
        c = linear(dice.choice(["#e8ddca", "#c9b8a2", "#7a7f80", "#a86f58", "#3f4a4c", "#d8cfc4", "#7fb0a0"]))
        m.add(*sphere((x, bed(x, z) + s * 0.2, z), (s, s * 0.45, s * dice.uniform(0.6, 1)), c, 6)[:3])
    # Sea lettuce, loose at the top.
    for _ in range(46):
        k = dice.integers(0, 12)
        sx, sz, r = STONES[k]
        a = dice.uniform(0, 2 * np.pi)
        x, z = sx + np.cos(a) * r * 0.75, sz + np.sin(a) * r * 0.6
        if np.hypot(x / 2.0, z / 1.05) > 0.96:
            continue
        tall, wide, lean = dice.uniform(0.07, 0.15), dice.uniform(0.012, 0.026), dice.normal(0, 0.05, 2)
        p, c, i = [], [], []
        green = linear(dice.choice(["#6f9a35", "#4f7f2e", "#8bab45", "#7a4038"]))
        for j in range(6):
            t = j / 5
            w = wide * math.sin(min(t * 2.6 + 0.5, math.pi)) + 0.002
            for side in (-1, 1):
                p.append((x + lean[0] * t * t + side * w * np.cos(a + t), bed(x, z) + tall * t, z + lean[1] * t * t + side * w * np.sin(a + t)))
                c.append(np.append(green * (0.4 + 0.7 * t), t * t))
        for j in range(5):
            i += [(2 * j, 2 * j + 1, 2 * j + 3), (2 * j, 2 * j + 3, 2 * j + 2)]
        m.add(p, i, c, np.tile([0.2, 1, 0.2], (12, 1)))
    m.done("stones")


def skate():
    """A little skate, drawn around its middle and swimming toward -z."""
    m = Mesh()
    turns, rings = 56, 13
    a = np.linspace(0, 2 * np.pi, turns, endpoint=False)

    def reach(a):  # A rounded kite with a short nose.
        s, c = np.sin(a), np.cos(a)
        wing = np.abs(s)
        r = 0.135 + 0.075 * wing ** 2.2 + 0.03 * np.clip(c, 0, 1) ** 5
        return r * (1 - 0.1 * np.exp(-((wing - 0.75) / 0.12) ** 2) * (c < 0))

    edge = reach(a)
    for side in (1, -1):
        p, c, uv = [(0, 0.024 * side, 0.0)], [], [(0, 0)]
        for k in range(1, rings + 1):
            t = k / rings
            x, z = np.sin(a) * edge * t, -np.cos(a) * edge * t
            hump = 0.024 * np.clip(1 - t ** 1.7, 0, 1) + 0.016 * np.exp(-(x / 0.035) ** 2 - ((z + 0.02) / 0.085) ** 2) - 0.0
            y = hump * (1 if side > 0 else 0.35)
            p += list(np.stack([x, y * side, z], 1))
            uv += list(np.stack([np.abs(x) / 0.21, np.clip((z + 0.17) / 0.34, 0, 1)], 1))
        p = np.array(p)
        r = np.hypot(p[:, 0], p[:, 2])
        rim = np.append(0, np.repeat(np.arange(1, rings + 1) / rings, turns))
        if side > 0:
            base = linear("#8d6b42") * (0.78 + 0.2 * noise(p, 38, 3) + 0.12 * noise(p, 95, 4))[:, None]
            c = base * (1 - 0.18 * rim[:, None] ** 3)
            spots = np.zeros(len(p))
            for _ in range(46):
                b, q = dice.uniform(0, 2 * np.pi), np.sqrt(dice.uniform(0.02, 0.8))
                at = np.array([np.sin(b), -np.cos(b)]) * reach(b) * q
                for flip in (-1, 1):
                    spots = np.maximum(spots, np.exp(-(((p[:, 0] - at[0] * flip) ** 2 + (p[:, 2] - at[1]) ** 2) / 0.0065 ** 2)))
            c = c * (1 - 0.72 * spots[:, None])
        else:
            c = np.tile(linear("#e8ddd0"), (len(p), 1)) * (0.9 + 0.08 * noise(p, 40, 5))[:, None]
        i = [(0, 1 + s, 1 + (s + 1) % turns) for s in range(turns)]
        for k in range(rings - 1):
            for s in range(turns):
                q, b = 1 + k * turns + s, 1 + k * turns + (s + 1) % turns
                i += [(q, b, b + turns), (q, b + turns, q + turns)]
        way = np.zeros_like(p)
        m.add(p, i, c, None, uv)
        flat = m.n[-1]
        flat[flat[:, 1] * side < 0] *= -1
    # Pelvic fins, tail and its two small fins.
    brown = linear("#7d5d39")
    for s in (-1, 1):
        q = sphere((s * 0.045, 0.0, 0.148), (0.034, 0.006, 0.04), brown, 10, (0.15, 1.0))
        m.add(*q)
        m.add(*sphere((s * 0.026, 0.036, -0.068), (0.0115, 0.011, 0.0145), linear("#6d5030"), 10))
        m.add(*sphere((s * 0.0325, 0.0395, -0.071), (0.0062, 0.0062, 0.0082), linear("#0a0a0c"), 8))
        m.add(*sphere((s * 0.03, 0.0335, -0.047), (0.0055, 0.004, 0.006), linear("#241a10"), 6))
        m.add(*sphere((s * 0.004, 0.012, 0.335), (0.002, 0.012, 0.018), brown * 0.8, 8, (0, 1.9)))
    z = np.linspace(0.1, 0.38, 12)
    tail = np.stack([0 * z, 0.006 + 0 * z, z], 1)
    m.add(*tube(tail, np.linspace(0.016, 0.0025, 12), np.linspace(1, 0.7, 12)[:, None] * brown, 8, None, [(0, 1 + (v - 0.1) / 0.28) for v in z]))
    for z in np.linspace(-0.01, 0.3, 16): # Thorns down the back.
        m.add(*tube([(0, 0.034 - max(z, 0) * 0.07, z), (0, 0.044 - max(z, 0) * 0.075, z + 0.006)], [0.0022, 0.0003], linear("#d8c8a4"), 4))
    m.done("skate")


def star():
    """A common sea star with its arms along the ground. UV x marks the underside."""
    arms = [np.array([np.sin(a), 0, -np.cos(a)]) for a in np.arange(5) * 2 * np.pi / 5]

    def field(p):
        d = np.full(len(p), 9.0)
        for k, w in enumerate(arms):
            side = np.array([-w[2], 0, w[0]])
            bend = 0.008 * (-1) ** k
            mid = w * 0.055 + side * bend
            tip = w * (0.1 + 0.006 * (k % 3))
            arm = np.minimum(capsule(p, (0, 0, 0), mid, 0.026, 0.0175, 0.8), capsule(p, mid, tip, 0.0175, 0.006, 0.8))
            d = smin(d, arm, 0.014)
        d = np.maximum(d, -p[:, 1] - 0.006) # Flat below.
        for w in arms: # The groove its feet grow in.
            d = np.maximum(d, -capsule(p, w * 0.006 + [0, -0.008, 0], w * 0.09 + [0, -0.008, 0], 0.004, 0.002))
        return d

    p, i, n = solid(field, (-0.115, -0.012, -0.115), (0.115, 0.03, 0.115), 0.0062)
    under = np.clip((-p[:, 1] - 0.002) / 0.003, 0, 1)
    bright = 0.8 + 0.3 * noise(p, 90, 6)
    c = np.ones((len(p), 3)) * bright[:, None]
    c *= (0.72 + 0.28 * np.clip(p[:, 1] / 0.02 + 0.4, 0, 1))[:, None]
    m = Mesh().add(p, i, np.hstack([c, np.ones((len(p), 1))]), n, np.stack([under, 0 * under], 1))
    for w in arms:
        side = np.array([-w[2], 0, w[0]])
        for t in np.linspace(0.0, 0.092, 13): # Pale knobs along the back.
            high = 0.0205 * (1 - t / 0.1) ** 0.6 + 0.0035
            for off in (0, -1, 1):
                if (off and t < 0.012) or (off and t > 0.08):
                    continue
                at = w * (t + (0.0035 if off else 0)) + side * off * 0.0095 * (1 - t / 0.13) + [0, high - (0.0045 if off else 0), 0]
                m.add(*tube([at - [0, 0.0015, 0], at + [0, 0.0022, 0]], [0.0025, 0.0007], np.array([1.9, 1.8, 1.6]), 4))
        for t in np.linspace(0.012, 0.085, 12): # Tube feet.
            for off in (-1, 1):
                at = w * t + side * off * 0.004
                m.add(*tube([at + [0, -0.004, 0], at + side * off * 0.003 + [0, -0.012, 0]], [0.0012, 0.0017], np.array([1.7, 1.45, 1.0]), 4,
                            [0, 1], [(1, 0), (1, 0)]))
    m.done("star")


def urchins():
    m = Mesh()
    places = [(-1.32, -0.32, 0.055), (-1.02, -0.52, 0.042), (1.62, 0.32, 0.05), (0.02, -0.62, 0.046), (1.4, -0.22, 0.038)]
    for k, (x, z, r) in enumerate(places):
        dark = linear(["#4a2358", "#5d2a4a", "#3a2a5c"][k % 3])
        at = np.array([x, bed(x, z) + r * 0.75, z])
        m.add(*sphere(at, (r, r * 0.8, r), dark * 0.5, 12))
        golden = np.pi * (3 - np.sqrt(5))
        for j in range(120):
            y = 1 - 1.55 * (j + 0.5) / 120
            q = np.sqrt(1 - y * y)
            way = np.array([q * np.cos(golden * j), y, q * np.sin(golden * j)]) + dice.normal(0, 0.07, 3)
            way /= np.linalg.norm(way)
            long = r * dice.uniform(0.75, 1.15)
            foot = at + way * [r, r * 0.8, r] * 0.95
            m.add(*tube([foot, foot + way * long], [0.0024, 0.0004], np.array([dark, dark * 2.2 + 0.03]), 3, [0, 0.35]))
    m.done("urchins")


def anemone():
    """UV x runs up each tentacle, so the shader can draw them in."""
    m = Mesh()
    h = np.linspace(0, 1, 7)
    foot = np.stack([0 * h, h * 0.055, 0 * h], 1)
    column = np.linspace(0.75, 1.1, 7)[:, None] * linear("#a8543c")
    m.add(*tube(foot, 0.03 + 0.012 * np.abs(h - 0.4) ** 1.2 * 2, column, 14))
    m.add(*sphere((0, 0.054, 0), (0.037, 0.007, 0.037), linear("#c98a5a"), 14))
    m.add(*sphere((0, 0.06, 0), (0.009, 0.004, 0.009), linear("#f0b8a0"), 8))
    for k in range(54):
        ring = k % 3
        a = 2 * np.pi * k / 54 + dice.normal(0, 0.05)
        r0 = 0.018 + 0.0085 * ring
        out = 0.03 + 0.022 * ring + dice.uniform(-0.006, 0.006)
        up = 0.062 - 0.013 * ring + dice.uniform(-0.008, 0.008)
        t = np.linspace(0, 1, 7)
        r = r0 + out * t ** 1.15
        twist = a + 0.35 * t * t * dice.normal(0, 1)
        path = np.stack([r * np.cos(twist), 0.054 + up * np.sin(t * 2.1) / np.sin(2.1) * (1 - 0.25 * ring * t * t), r * np.sin(twist)], 1)
        c = np.outer(1 - t, linear("#8a6a4c")) + np.outer(t, linear("#d9e6a0"))
        c[-2:] = linear("#e07ad0")
        m.add(*tube(path, np.append(0.0038 * (1 - 0.45 * t[:-1]), 0.0012), c, 5, t * t, [(v, 0) for v in t]))
    m.done("anemone")


def shell(name, turns, growth, rise, size, colors, spikes=0.0):
    """A snail shell, a tube that winds down and out. Its door faces +z at the origin."""
    m = Mesh()
    steps, sides = int(turns * 17), 11
    p, c = [], []
    for k in range(steps + 1):
        a = 2 * np.pi * k / 17
        g = growth ** (a / (2 * np.pi) - turns)
        middle = np.array([np.cos(a) * 0.52 * g, rise * (1 - g), np.sin(a) * 0.52 * g])
        for s in range(sides):
            b = 2 * np.pi * s / sides
            r = 0.56 * g * (1 + spikes * max(math.cos(b - 0.9), 0) ** 6 * (math.sin(a * 4) * 0.5 + 0.5))
            p.append(middle + np.array([np.cos(a) * np.cos(b), np.sin(b) * 1.05, np.sin(a) * np.cos(b)]) * r)
            t = 0.5 + 0.5 * math.sin(b * 3 + math.sin(a * 5) * 0.7)
            c.append((colors[0] * t + colors[1] * (1 - t)) * (0.8 + 0.2 * math.sin(a * 9)))
    i = []
    for k in range(steps):
        for s in range(sides):
            a, b = k * sides + s, k * sides + (s + 1) % sides
            i += [(a, b, b + sides), (a, b + sides, a + sides)]
    p = np.array(p)
    end = p[-sides:]
    a = 2 * np.pi * turns
    # Turn the mouth to face forward, and lay the shell on its side.
    way = math.atan2(-math.sin(a), math.cos(a))
    spin = np.array([[np.cos(way), 0, -np.sin(way)], [0, 1, 0], [np.sin(way), 0, np.cos(way)]])
    p = p @ spin.T
    p = p @ np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]]).T
    tilt = 0.5
    p = p @ np.array([[1, 0, 0], [0, np.cos(tilt), -np.sin(tilt)], [0, np.sin(tilt), np.cos(tilt)]]).T
    mouth = p[-sides:].mean(0)
    p = (p - [mouth[0], p[:, 1].min(), mouth[2]]) * size
    m.add(p, i, c)
    lip = p[-sides:]
    inner = lip.mean(0) + (lip - lip.mean(0)) * 0.86
    q = np.vstack([lip, inner, [lip.mean(0) + [0, 0, -0.35 * size]]])
    i = []
    for s in range(sides):
        b = (s + 1) % sides
        i += [(s, b, sides + b), (s, sides + b, sides + s), (sides + s, sides + b, 2 * sides)]
    cream = [colors[1] * 1.2] * sides + [linear("#e9c4a4")] * sides + [linear("#2a1610")]
    m.add(q, i, cream, np.tile([0, 0.3, 1.0], (len(q), 1)))
    m.done(name)


def helmet():
    """A diver's helmet small enough for a crab."""
    m = Mesh()
    brass, dark = linear("#c08a3e"), linear("#141a1c")
    m.add(*sphere((0, 0.034, 0), (0.027, 0.028, 0.027), brass, 18))
    ring = [(np.cos(a) * 0.026, 0.008, np.sin(a) * 0.026) for a in np.linspace(0, 2 * np.pi, 17)]
    m.add(*tube(ring, 0.0045, brass * 0.8, 6))
    ring = [(np.cos(a) * 0.033, 0.003, np.sin(a) * 0.033) for a in np.linspace(0, 2 * np.pi, 17)]
    m.add(*tube(ring, 0.004, brass * 0.9, 6))
    for k in range(8):
        a = np.pi * (k + 0.5) / 4
        m.add(*sphere((np.cos(a) * 0.034, 0.008, np.sin(a) * 0.034), 0.0025, brass * 1.4, 6))
    for way in ((-1, 0.1, 0), (1, 0.1, 0), (0, 0.7, 0.72)):
        w = np.array(way, float)
        w /= np.linalg.norm(w)
        u = np.cross(w, [0, 0, 1] if abs(w[2]) < 0.9 else [1, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(w, u)
        mid = np.array([0, 0.034, 0]) + w * 0.0262
        m.add(*tube([mid + (u * np.cos(a) + v * np.sin(a)) * 0.0095 for a in np.linspace(0, 2 * np.pi, 13)], 0.0022, brass * 1.2, 5))
        m.add(*sphere(mid - w * 0.001, 0.0088, dark, 8))
        for s in (-1, 0, 1):
            m.add(*tube([mid + u * s * 0.004 - v * 0.009 + w * 0.006, mid + u * s * 0.004 + v * 0.009 + w * 0.006], 0.0007, brass, 4))
    m.add(*tube([(0, 0.058, -0.012), (0, 0.068, -0.02), (0, 0.07, -0.032)], 0.004, brass * 0.9, 7))
    m.done("helmet")


def crab():
    """The soft half of a hermit crab, facing +z from its shell's door. UV: leg number, how far along."""
    m = Mesh()
    red, tip, pale = linear("#b5502e"), linear("#e0a070"), linear("#d9926a")
    m.add(*sphere((0, 0.016, 0.004), (0.011, 0.009, 0.016), red, 12))
    m.add(*sphere((0, 0.014, 0.016), (0.008, 0.006, 0.007), pale, 10))
    number = 0
    for side in (-1, 1):
        for k, (fan, long) in enumerate(((0.35, 1.0), (0.85, 1.05))):
            number += 1
            w = np.array([side * math.sin(fan + 0.35), 0, math.cos(fan + 0.35)])
            foot = np.array([side * 0.008, 0.013, 0.008 - 0.007 * k])
            path = [foot, foot + w * 0.016 * long + [0, 0.012, 0], foot + w * 0.031 * long + [0, 0.001, 0], foot + w * 0.041 * long + [0, -0.013, 0]]
            m.add(*tube(path, [0.0036, 0.0036, 0.0028, 0.0008], np.array([red, red * 0.8, tip, tip * 0.6]), 6, None,
                        [(number, 0), (number, 0.4), (number, 0.8), (number, 1)]))
        big = 1.35 if side > 0 else 0.85 # One claw is always larger.
        elbow = np.array([side * 0.014, 0.014, 0.022])
        hand = np.array([side * 0.0125, 0.0125, 0.034])
        m.add(*tube([(side * 0.006, 0.014, 0.012), elbow, hand], [0.004, 0.0045, 0.004 * big], np.array([red, red, red]), 7))
        m.add(*sphere(hand + [0, 0, 0.007 * big], (0.0068 * big, 0.0055 * big, 0.0095 * big), red * 1.1, 10))
        for s in (-1, 1):
            base = hand + np.array([s * 0.003, 0, 0.013]) * big
            m.add(*tube([base, base + np.array([s * 0.0022, 0, 0.006]) * big, base + np.array([-s * 0.0008, 0, 0.0125]) * big],
                        np.array([0.0028, 0.0024, 0.0005]) * big, np.array([red, tip, [0.05, 0.03, 0.03]]), 6))
        m.add(*tube([(side * 0.0035, 0.02, 0.018), (side * 0.0052, 0.032, 0.023)], [0.0014, 0.0012], tip, 5))
        m.add(*sphere((side * 0.0053, 0.0335, 0.0235), (0.0024, 0.0028, 0.0024), linear("#08080a"), 7))
        t = np.linspace(0, 1, 6)
        whip = np.stack([side * (0.002 + 0.03 * t), 0.017 + 0.018 * np.sin(t * 2), 0.02 + 0.045 * t], 1)
        m.add(*tube(whip, np.linspace(0.0008, 0.0002, 6), tip, 3, t * 0.12))
    m.done("crab")


# --- The visitor's hand ---

def hand():
    """A right hand, palm down, fingers toward -z, wrist at the origin. UV x is
    how far a point is beyond the knuckles, and UV y picks the finger."""
    # Knuckle, two joints and a tip, with their radii.
    fingers = []
    for x, z, long, spread, r in ((-0.031, -0.092, 0.080, -0.10, 0.0086), (-0.0095, -0.097, 0.090, -0.02, 0.0088),
                                  (0.0125, -0.093, 0.083, 0.07, 0.0083), (0.0325, -0.084, 0.066, 0.18, 0.0072)):
        w = np.array([math.sin(spread), 0, -math.cos(spread)])
        a = np.array([x, 0.001, z])
        b = a + w * long * 0.46 + [0, 0.0035, 0]
        c = b + w * long * 0.3 + [0, -0.0035, 0]
        d = c + w * long * 0.24 + [0, -0.006, 0]
        fingers.append((a, b, c, d, r, w))
    thumb = [np.array(v) for v in ((-0.026, -0.006, -0.024), (-0.049, -0.009, -0.052), (-0.061, -0.011, -0.079), (-0.066, -0.0135, -0.101))]

    def field(p):
        # The palm: a flat pad, thicker by the thumb.
        d = capsule(p, (-0.017, 0, -0.03), (-0.02, 0.0005, -0.08), 0.024, 0.021, 0.58)
        d = smin(d, capsule(p, (0.013, -0.001, -0.026), (0.02, -0.001, -0.075), 0.022, 0.0195, 0.58), 0.02)
        d = smin(d, capsule(p, (0, 0, 0.0), (0, 0, -0.03), 0.0215, 0.026, 0.7), 0.016)
        d = smin(d, capsule(p, (0, 0, 0.012), (0.004, 0.0, 0.2), 0.0225, 0.0415, 0.86), 0.02)
        d = smin(d, capsule(p, (-0.014, -0.008, -0.014), thumb[1], 0.0165, 0.0125, 0.9), 0.014)
        d = smin(d, capsule(p, thumb[1], thumb[2], 0.0112, 0.0095), 0.005)
        d = smin(d, capsule(p, thumb[2], thumb[3], 0.0098, 0.0078, 0.9), 0.003)
        every = np.full(len(p), 9.0)
        for a, b, c, e, r, w in fingers:
            f = capsule(p, a - w * 0.012, b, r * 1.09, r)
            f = smin(f, capsule(p, b, c, r * 0.99, r * 0.9), 0.0025)
            f = smin(f, capsule(p, c, e, r * 0.91, r * 0.72, 0.94), 0.0025)
            for joint, big in ((b, 1.0), (c, 0.9)):
                f = smin(f, ball(p, joint + [0, r * 0.18, 0], np.array([r, r * 0.92, r * 0.95]) * big), 0.004)
            every = smin(every, f, 0.0022)
            d = smin(d, ball(p, a + [0, 0.0065, 0.004], (0.0088, 0.0075, 0.011)), 0.009) # Knuckles.
            to = np.array([a[0] * 0.35, 0.0125, -0.01])
            d = smin(d, capsule(p, a + [0, 0.0045, 0.008], to, 0.0022, 0.0016), 0.007) # Tendons.
        d = smin(d, every, 0.0085)
        d = smin(d, ball(p, (0.0165, 0.013, 0.016), (0.0085, 0.0075, 0.01)), 0.011) # The wrist bone.
        for a, b, c, e, r, w in fingers + [(None, None, thumb[2], thumb[3], 0.0098, thumb[3] - thumb[2])]:
            w = w / np.linalg.norm(w)
            nail = e + w * 0.001 + [0, r * 0.62, 0]
            q = p - nail
            side = np.cross(w, [0, 1, 0])
            along, over = q @ w, q @ side
            flat = np.maximum(np.maximum(np.abs(over) - r * 0.52, np.abs(along) - r * 0.68), np.abs(q[:, 1] + 4.5 * over ** 2) - 0.0012)
            d = np.minimum(d, flat)
        return d

    p, i, n = solid(field, (-0.085, -0.045, -0.21), (0.062, 0.045, 0.14), 0.0034)
    skin, warm, nail = linear("#b98566"), linear("#a85f4a"), linear("#dcae9c")
    red = np.zeros(len(p))
    pale = np.zeros(len(p))
    beyond, which = np.zeros(len(p)), np.zeros(len(p))
    nearest = np.full(len(p), 9.0)
    for k, (a, b, c, e, r, w) in enumerate(fingers):
        for joint, much in ((a, 0.45), (b, 0.55), (c, 0.45), (e, 0.5)):
            red = np.maximum(red, much * np.exp(-np.sum((p - joint - [0, 0.004, 0]) ** 2, 1) / 0.0085 ** 2))
        d = capsule(p, a, e, r, r)
        mine = d < nearest
        nearest = np.minimum(nearest, d)
        along = (p - a) @ w
        beyond[mine] = np.clip(along[mine], 0, 1)
        which[mine] = k + 1
    for a, b, c, e, r, w in fingers + [(None, None, thumb[2], thumb[3], 0.0098, thumb[3] - thumb[2])]:
        w = w / np.linalg.norm(w)
        q = p - (e + w * 0.001 + [0, r * 0.62, 0])
        over = q @ np.cross(w, [0, 1, 0])
        on = (np.abs(over) < r * 0.54) & (np.abs(q @ w) < r * 0.72) & (q[:, 1] > -0.0008 - 4.5 * over ** 2) & (n[:, 1] > 0)
        pale[on] = 1
    near_thumb = capsule(p, thumb[0], thumb[3], 0.012, 0.01) < nearest
    beyond[near_thumb] = 0
    red = np.maximum(red, 0.4 * np.exp(-np.sum((p - thumb[2] - [0, 0.005, 0]) ** 2, 1) / 0.009 ** 2))
    under = np.clip(-n[:, 1] / (np.linalg.norm(n, axis=1) + 1e-9), 0, 1)
    red = np.clip(red + 0.35 * under, 0, 1)
    c = skin + (warm - skin) * red[:, None]
    c *= (0.97 + 0.06 * noise(p, 70, 8) + 0.03 * noise(p, 190, 9))[:, None]
    # Darker where the fingers meet.
    e = 0.004
    crease = np.clip(1 - field(p + n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9) * e) / e, 0, 1)
    c *= (1 - 0.65 * crease)[:, None]
    c = c + (nail - c) * pale[:, None] * 0.75
    Mesh().add(p, i, c, n, np.stack([beyond * 10, which / 4], 1)).done("hand")
    # A shirt sleeve, rolled twice.
    m = Mesh()
    cloth = linear("#c9d2d6")
    path, radii, shade = [], [], []
    for z, r, s in ((0.137, 0.034, 0.2), (0.118, 0.0435, 0.35), (0.111, 0.0485, 0.75), (0.115, 0.0515, 1.0), (0.128, 0.052, 1.0), (0.142, 0.0505, 0.92), (0.1475, 0.0485, 0.55),
                    (0.150, 0.0505, 0.75), (0.158, 0.0535, 1), (0.172, 0.0535, 1), (0.185, 0.0515, 0.9), (0.19, 0.0495, 0.5), (0.196, 0.052, 0.85),
                    (0.22, 0.054, 1), (0.27, 0.056, 0.95), (0.33, 0.058, 1), (0.4, 0.06, 0.95), (0.52, 0.064, 1), (0.7, 0.068, 1), (1.5, 0.085, 1)):
        path.append((0.004, 0.0, z))
        radii.append(r)
        shade.append(cloth * s)
    around = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    p, c, i = [], [], []
    for k, (at, r) in enumerate(zip(path, radii)):
        p += [(at[0] + np.cos(v) * r, np.sin(v) * r * 0.93, at[2]) for v in around]
        c += [shade[k]] * 28
        if k:
            for v in range(28):
                q, w = (k - 1) * 28 + v, (k - 1) * 28 + (v + 1) % 28
                i += [(q, w, w + 28), (q, w + 28, q + 28)]
    p, c = np.array(p), np.array(c)
    a = np.arctan2(p[:, 1], p[:, 0])
    p[:, :2] *= (1 + 0.035 * np.sin(a * 3 + p[:, 2] * 38) + 0.02 * np.sin(a * 7 - p[:, 2] * 60))[:, None]
    c[:, :3] *= (0.95 + 0.1 * np.sin(a * 3 + p[:, 2] * 38))[:, None]
    m.add(p, i, c).done("sleeve")


# --- Midtown ---

SCALE = 1 / 330.0
WIDE, DEEP = 1.71, 0.63
TOWER = 0.62


def ears(ring):
    """Cuts a flat outline into triangles."""
    left = list(range(len(ring)))
    if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) < 0:
        left.reverse()
    out = []

    def cross(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    guard = 0
    while len(left) > 3 and guard < 2000:
        guard += 1
        for k in range(len(left)):
            a, b, c = left[k - 1], left[k], left[(k + 1) % len(left)]
            if cross(ring[a], ring[b], ring[c]) <= 1e-12:
                continue
            if any(cross(ring[a], ring[b], ring[q]) >= 0 and cross(ring[b], ring[c], ring[q]) >= 0 and cross(ring[c], ring[a], ring[q]) >= 0
                   for q in left if q not in (a, b, c)):
                continue
            out.append((a, b, c))
            left.pop(k)
            break
        else:
            break
    out += [tuple(left[:1] + left[k:k + 2]) for k in range(1, len(left) - 1)]
    return out


def inside(ring, x, z):
    hit = np.zeros(np.shape(x), bool)
    for (ax, az), (bx, bz) in zip(ring, ring[1:] + ring[:1]):
        if az != bz:
            hit ^= ((az > z) != (bz > z)) & (x < (bx - ax) * (z - az) / (bz - az) + ax)
    return hit


def block(m, ring, low, high, color):
    """A building: walls, and a roof with a parapet's shadow."""
    n = len(ring)
    for k in range(n):
        (ax, az), (bx, bz) = ring[k], ring[(k + 1) % n]
        way = np.array([bz - az, 0, ax - bx], float)
        middle = np.array([(ax + bx) / 2, (az + bz) / 2])
        away = way[[0, 2]] / (np.linalg.norm(way) + 1e-9) * 0.0008
        if inside(ring, *(middle + away)):
            way = -way
        m.add([(ax, low, az), (bx, low, bz), (bx, high, bz), (ax, high, az)], [(0, 1, 2), (0, 2, 3)], color, np.tile(way, (4, 1)))
    m.add([(x, high, z) for x, z in ring], ears(ring), np.array(color) * 0.97, np.tile([0, 1.0, 0], (n, 1)))


def squeeze(ring, much):
    cx, cz = np.mean(ring, 0)
    return [(cx + (x - cx) * much, cz + (z - cz) * much) for x, z in ring]


def city():
    m = Mesh()
    white = np.array([0.8, 0.79, 0.76])
    high = np.zeros((126, 342)) # Roof heights, a cell each centimeter.
    gx, gz = np.meshgrid((np.arange(342) + 0.5) / 100 - WIDE, (np.arange(126) + 0.5) / 100 - DEEP)
    for number, _, tall, flat in json.loads((ROOT / "data/city/buildings.json").read_text())["buildings"]:
        ring = [(x * 0.1 * SCALE, z * 0.1 * SCALE) for x, z in zip(flat[::2], flat[1::2])]
        # Cut at the edge of the table.
        if any(abs(x) > WIDE or abs(z) > DEEP for x, z in ring):
            continue
        if any(abs(x) < 0.073 and abs(z) < 0.058 for x, z in ring + [tuple(np.mean(ring, 0))]):
            continue
        r = np.random.default_rng(number)
        h = 0.43 * min((tall / 472) ** 0.72, 1.0)
        tint = white * r.uniform(0.93, 1.04)
        if h > 0.13 and len(ring) < 9: # Older towers step back as they rise.
            a, b = r.uniform(0.35, 0.6), r.uniform(0.75, 0.92)
            block(m, ring, 0, h * a, tint)
            block(m, squeeze(ring, 0.84), h * a, h * b, tint)
            block(m, squeeze(ring, r.uniform(0.45, 0.68)), h * b, h, tint)
        else:
            block(m, ring, 0, h, tint)
            if h > 0.05 and len(ring) < 12: # A shed for the tank or the elevator.
                cx, cz = np.mean(ring, 0)
                s = r.uniform(0.004, 0.008)
                if inside(ring, cx, cz):
                    block(m, [(cx - s, cz - s), (cx + s, cz - s), (cx + s, cz + s), (cx - s, cz + s)], h, h + 0.007, tint)
        high = np.maximum(high, np.where(inside(ring, gx, gz), h, 0))
    # The tower. It is taller than it should be.
    ivory = np.array([0.93, 0.89, 0.8])
    for hx, hz, low, top in ((0.0705, 0.0555, 0, 0.075), (0.058, 0.045, 0.075, 0.3), (0.047, 0.036, 0.3, 0.43), (0.035, 0.027, 0.43, 0.51),
                             (0.022, 0.018, 0.51, 0.55), (0.012, 0.01, 0.55, 0.57)):
        block(m, [(-hx, -hz), (hx, -hz), (hx, hz), (-hx, hz)], low, top, ivory)
    for x in np.linspace(-0.042, 0.042, 7): # Ribs up its face.
        for z in (-0.0455, 0.0455):
            block(m, [(x - 0.0018, z - 0.0015), (x + 0.0018, z - 0.0015), (x + 0.0018, z + 0.0015), (x - 0.0018, z + 0.0015)], 0.075, 0.31, ivory)
    m.add(*tube([(0, 0.57, 0), (0, TOWER, 0)], [0.003, 0.0006], linear("#c79a52"), 8))
    high = np.maximum(high, np.where((np.abs(gx) < 0.06) & (np.abs(gz) < 0.047), 0.5, 0))
    # Trees in the park, north of 59th Street and west of Fifth Avenue.
    count = 0
    for _ in range(900):
        x, z = dice.uniform(-0.93, WIDE - 0.03), dice.uniform(-DEEP + 0.02, -0.47)
        cell = high[int((z + DEEP) * 100), int((x + WIDE) * 100)]
        if cell > 0 or count > 110 or x > 1.35:
            continue
        s = dice.uniform(0.008, 0.017)
        m.add(*sphere((x, s * 1.1, z), (s, s, s), np.array([0.5, 0.62, 0.5]) * dice.uniform(0.85, 1.1), 7))
        count += 1
    m.done("city")
    # Streets, a little above the plate.
    m = Mesh()
    grey = np.array([0.24, 0.255, 0.26])
    for k, (_, wide, flat) in enumerate(json.loads((ROOT / "data/city/streets.json").read_text())["streets"]):
        q = np.array(flat).reshape(-1, 2) * 0.1 * SCALE
        for a, b in zip(q[:-1], q[1:]):
            a, b = a.copy(), b.copy()
            if min(abs(a[0]), abs(b[0])) > WIDE + 0.3 or min(abs(a[1]), abs(b[1])) > DEEP + 0.4 or np.linalg.norm(b - a) < 1e-6:
                continue
            d = (b - a) / np.linalg.norm(b - a)
            s = np.array([-d[1], d[0]]) * wide * SCALE * 0.4
            a, b = a - d * 0.02, b + d * 0.02
            c = np.clip([a - s, b - s, b + s, a + s], [-WIDE, -DEEP], [WIDE, DEEP])
            if np.ptp(c[:, 0]) < 0.004 or np.ptp(c[:, 1]) < 0.004:
                continue
            y = 0.0012 + 0.00006 * (k % 9)
            m.add([(x, y, z) for x, z in c], [(0, 1, 2), (0, 2, 3)], grey, np.tile([0, 1.0, 0], (4, 1)))
    m.done("streets")
    levels = np.clip(high / 0.5 * 255, 0, 255).astype(np.uint8)
    (ROOT / "data/aquarium/pool_city.json").write_text(json.dumps({
        "about": "Made by tools/assets/aquarium_pool.py. Roof heights of the tide table's model, a byte for each cell, 255 is 0.5 m.",
        "columns": 342, "rows": 126, "cell": 0.01, "roofs": base64.b64encode(levels.tobytes()).decode()}, indent=1) + "\n")


def boats():
    for name, color, kind in (("tug", "#a03428", 0), ("ferry", "#d08a28", 1), ("toy", "#d8c040", 2)):
        m = Mesh()
        long, wide, deep = ((0.036, 0.0125, 0.012), (0.05, 0.016, 0.01), (0.03, 0.0125, 0.012))[kind]
        rows, k = [], 9
        for level, grow in ((-0.006, 0.6), (0.0, 0.92), (deep * 0.55, 1.05)): # The hull, by its waterlines.
            t = np.linspace(-1, 1, k)
            w = wide * grow * np.clip(1 - np.clip(t, 0, 1) ** 2.2, 0, 1) * (1 if kind != 1 else np.clip(1 - np.clip(-t, 0, 1) ** 4, 0, 1))
            z = t * long * (0.9 + 0.1 * grow)
            rows.append(np.vstack([np.stack([w, 0 * t + level, z], 1), np.stack([-w, 0 * t + level, z], 1)[::-1]]))
        ring = 2 * k
        i = []
        for a in range(2):
            for s in range(ring):
                b = (s + 1) % ring
                i += [(a * ring + s, a * ring + b, (a + 1) * ring + b), (a * ring + s, (a + 1) * ring + b, (a + 1) * ring + s)]
        hull = linear(color)
        c = np.vstack([np.tile(linear("#30201c"), (ring, 1)), np.tile(hull, (2 * ring, 1))])
        m.add(np.vstack(rows), i, c, np.vstack(rows) * [1, 0.2, 0.3])
        top = rows[2] - [0, 0.0015, 0]
        m.add(top, [(s, s + 1, ring - 2 - s) for s in range(k - 1)] + [(s, ring - 2 - s, ring - 1 - s) for s in range(k - 1)],
              linear("#b89a70"), np.tile([0, 1.0, 0], (ring, 1)))

        def crate(x, y, z, sx, sy, sz, tint):
            block(m, [(x - sx, z - sz), (x + sx, z - sz), (x + sx, z + sz), (x - sx, z + sz)], y, y + sy, linear(tint))
        d = deep * 0.55 - 0.002
        if kind == 0:
            crate(0, d, 0.004, 0.0065, 0.008, 0.011, "#efe6d2")
            crate(0, d + 0.008, 0.007, 0.0055, 0.006, 0.006, "#efe6d2")
            crate(0, d + 0.0095, 0.0125, 0.0045, 0.003, 0.0008, "#1c2a30")
            m.add(*tube([(0, d + 0.006, -0.008), (0, d + 0.024, -0.009)], 0.0034, linear("#22262a"), 10))
            m.add(*tube([(0, d + 0.018, -0.0088), (0, d + 0.021, -0.0089)], 0.0036, linear("#c8a030"), 10))
        elif kind == 1:
            for level in range(2):
                crate(0, d + 0.007 * level, 0, 0.0125 - 0.002 * level, 0.0065, 0.036 - 0.006 * level, "#e0a040")
                crate(0, d + 0.002 + 0.007 * level, 0, 0.0128 - 0.002 * level, 0.0025, 0.033 - 0.006 * level, "#20282c")
            crate(0, d + 0.014, 0.018, 0.006, 0.005, 0.005, "#efe6d2")
            m.add(*tube([(0, d + 0.013, -0.004), (0, d + 0.024, -0.005)], 0.003, linear("#1a1c20"), 9))
        else:
            m.add(*tube([(0, d, 0.003), (0, 0.05, 0.003)], 0.0009, linear("#8a6a40"), 6))
            sail = np.array([(0, 0.012, 0.0015), (0, 0.047, 0.0015), (0.003, 0.013, -0.021), (0, 0.044, 0.0045), (0.002, 0.012, 0.023), (0, 0.012, 0.0045)])
            for tri in ((0, 1, 2), (3, 4, 5)):
                for way in (1, -1):
                    m.add(sail[list(tri)] + [0.0002 * way, 0, 0], [(0, 1, 2)], linear("#f2ead8"), np.tile([way, 0.1, 0], (3, 1)))
        m.done(name)


def reel():
    """A tape reel facing +z, in the xy plane."""
    m = Mesh()
    steel, dark = linear("#a9adab"), linear("#1c110c")

    def flat(r0, r1, a0, a1, z, tint, steps):
        a = np.linspace(a0, a1, steps + 1)
        p = [(math.sin(v) * r, math.cos(v) * r, z) for v in a for r in (r0, r1)]
        i = []
        for k in range(steps):
            i += [(2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2)]
        m.add(p, i, tint, np.tile([0, 0, 1.0], (len(p), 1)))

    def wall(r, z0, z1, tint):
        a = np.linspace(0, 2 * np.pi, 41)
        p = [(math.sin(v) * r, math.cos(v) * r, z) for v in a for z in (z0, z1)]
        i = []
        for k in range(40):
            i += [(2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2)]
        m.add(p, i, tint, np.array([(math.sin(v), math.cos(v), 0) for v in a for _ in range(2)]))

    full = 2 * np.pi
    flat(0.008, 0.034, 0, full, 0.016, steel, 30)
    flat(0.092, 0.116, 0, full, 0.016, steel, 40)
    for k in range(3): # Three spokes and three windows.
        flat(0.034, 0.092, k * full / 3 - 0.42, k * full / 3 + 0.42, 0.016, steel * 0.95, 8)
    wall(0.116, 0.0135, 0.016, steel * 1.2)
    wall(0.116, 0.0, 0.0025, steel)
    flat(0.03, 0.1158, 0, full, 0.0025, steel * 0.5, 40)
    for r in (0.036, 0.05, 0.064, 0.078): # The wound tape, in rings.
        flat(r, r + 0.0142, 0, full, 0.0105, dark * (1 + (r * 700 % 3) * 0.12), 40)
    wall(0.0915, 0.0025, 0.0105, dark * 1.3)
    m.add(*sphere((0, 0, 0.016), (0.0085, 0.0085, 0.006), linear("#15171a"), 10))
    m.done("reel")


# --- Writing ---

def write():
    blob, views, accessors, nodes, shapes = b"", [], [], [], []

    def put(data, kind, component, normal=False, box=False, target=34962):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob += raw
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind}
        if normal:
            entry["normalized"] = True
        if box:
            entry["min"], entry["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    for name, (p, n, c, t, i) in meshes.items():
        n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
        # Halved so highlights fit, and as roots so dark colors survive eight bits.
        c = np.clip(c * [0.5, 0.5, 0.5, 1], 0, 1)
        c[:, :3] = np.sqrt(c[:, :3])
        parts = {
            "POSITION": put(p.astype("<f4"), "VEC3", 5126, box=True),
            "NORMAL": put(n.astype("<f4"), "VEC3", 5126),
            "COLOR_0": put((c * 65535 + 0.5).astype("<u2"), "VEC4", 5123, True),
        }
        if np.any(t):
            parts["TEXCOORD_0"] = put(t.astype("<f4"), "VEC2", 5126)
        shapes.append({"name": name, "primitives": [{"attributes": parts, "indices": put(i.reshape(-1).astype("<u4"), "SCALAR", 5125, target=34963)}]})
        nodes.append({"name": name, "mesh": len(shapes) - 1})
        print(f"{name:10} {len(p):6} points {len(i):6} triangles")
    blob += b"\0" * (-len(blob) % 4)
    head = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                       "nodes": nodes, "meshes": shapes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head
                    + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(f"{OUT.stat().st_size / 1e6:.2f} MB")


if __name__ == "__main__":
    pool()
    stones()
    skate()
    star()
    urchins()
    anemone()
    shell("shell_a", 3.2, 2.1, 1.35, 0.03, [linear("#8a5a3a"), linear("#d8bd94")])
    shell("shell_b", 4.0, 1.75, 2.6, 0.027, [linear("#4d6470"), linear("#cfc8b4")], 0.35)
    helmet()
    crab()
    hand()
    city()
    boats()
    reel()
    write()
