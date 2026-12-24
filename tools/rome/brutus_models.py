#!/usr/bin/env python3
"""Grows Brutus' orchard and hangs up the conspirators' cloaks: art/models/rome_brutus/rome_brutus.glb.

  tools/rome/brutus_models.py

Every mesh carries its paint in its points. In the plants, alpha is how far a point moves in
a draft, as Flora's shader (game/props/greenhouse/leaf.gdshader) wants it.
"""
import json
import math
import struct
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
MESHES = {}


class Build:
    def __init__(self, seed=1):
        self.dice = np.random.default_rng(seed)
        self.p, self.n, self.c, self.f, self.count = [], [], [], [], 0

    def add(self, points, normals, colors, faces):
        self.p.append(np.asarray(points, float))
        self.n.append(np.asarray(normals, float))
        self.c.append(np.clip(np.asarray(colors, float), 0, 1))
        self.f.append(np.asarray(faces, int) + self.count)
        self.count += len(points)

    def done(self, name):
        p, n, c, f = np.concatenate(self.p), np.concatenate(self.n), np.concatenate(self.c), np.concatenate(self.f)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        MESHES[name] = (p, n, c, f)
        print(name, len(f), "triangles", p.min(0).round(2), p.max(0).round(2))

    def tube(self, path, radii, colors, sides, sway=None):
        path, radii = np.asarray(path, float), np.asarray(radii, float)
        k = len(path)
        along = np.gradient(path, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
        across = np.cross(along[0], [0, 1, 0] if abs(along[0][1]) < 0.9 else [1, 0, 0])
        points, normals, paint = [], [], []
        for i in range(k):
            across = across - along[i] * across.dot(along[i])
            across /= np.linalg.norm(across) + 1e-9
            up = np.cross(across, along[i])
            a = np.arange(sides) / sides * math.tau
            out = np.cos(a)[:, None] * across + np.sin(a)[:, None] * up
            knots = 1 + (0.13 * np.sin(a * 3 + i * 0.7) + 0.06 * np.sin(a * 5 - i)) * min(1, radii[i] / 0.05)
            points.append(path[i] + out * (radii[i] * knots)[:, None])
            normals.append(out)
            shade = 0.82 + 0.3 * self.dice.random((sides, 1)) * np.where((np.arange(sides) % 2 == 0)[:, None], 1, 0.7)
            paint.append(np.concatenate([np.asarray(colors[i])[None, :] * shade, np.full((sides, 1), 0 if sway is None else sway[i])], 1))
        faces = []
        for i in range(k - 1):
            for s in range(sides):
                a, b, c, d = i * sides + s, i * sides + (s + 1) % sides, (i + 1) * sides + (s + 1) % sides, (i + 1) * sides + s
                faces += [(a, b, c), (a, c, d)]
        self.add(np.concatenate(points), np.concatenate(normals), np.concatenate(paint), faces)

    def leaves(self, at, way, up, long, wide, colors, sway, droop=0.35, fold=0.25):
        """Many pointed leaves at once, each of five points folded along the middle."""
        way = way / (np.linalg.norm(way, axis=1, keepdims=True) + 1e-9)
        up = up - way * (up * way).sum(1, keepdims=True)
        up /= np.linalg.norm(up, axis=1, keepdims=True) + 1e-9
        side = np.cross(way, up)
        L, W = long[:, None], wide[:, None]
        mid = at + way * L * 0.45 - up * W * fold * 0.5
        points = np.stack([at, mid + side * W / 2 + up * W * fold, mid, mid - side * W / 2 + up * W * fold, at + way * L - up * L * droop * 0.5], 1)
        normals = np.stack([up, up - side * 0.35, up, up + side * 0.35, up + way * 0.3], 1)
        c = np.repeat(np.concatenate([colors, sway[:, None]], 1)[:, None], 5, 1)
        c[:, 0, :3] *= 0.75
        c[:, 2, :3] *= 0.86
        c[:, 4, :3] *= 1.12
        c[:, 0, 3] *= 0.5
        faces = (np.arange(len(at))[:, None, None] * 5 + np.array([(0, 1, 2), (1, 4, 2), (0, 2, 3), (2, 4, 3)])[None]).reshape(-1, 3)
        self.add(points.reshape(-1, 3), normals.reshape(-1, 3), c.reshape(-1, 4), faces)

    def ball(self, at, radii, color, rings=5, sides=8, tall=0.0, sway=0.0, top=None):
        """A fruit. `tall` draws its top out into a neck, as a pear's."""
        points, normals, paint = [], [], []
        for i in range(rings + 1):
            v = math.pi * i / rings - math.pi / 2
            for s in range(sides + 1):
                a = s / sides * math.tau
                neck = 1 - tall * max(0, math.sin(v)) ** 1.2 * 0.62
                way = np.array([math.cos(v) * math.cos(a) * neck, math.sin(v) * (1 + tall * 0.5 * (v > 0)), math.cos(v) * math.sin(a) * neck])
                points.append(at + way * radii)
                normals.append(way)
                blush = np.array(color) * (0.72 + 0.28 * (i / rings)) + (np.array(top) - np.array(color)) * max(0, math.cos(a)) * 0.6 if top is not None else np.array(color) * (0.72 + 0.28 * i / rings)
                paint.append([*blush, sway])
        faces = []
        for i in range(rings):
            for s in range(sides):
                a, b = i * (sides + 1) + s, (i + 1) * (sides + 1) + s
                faces += [(a, b, b + 1), (a, b + 1, a + 1)]
        self.add(points, normals, paint, faces)


def noise1(dice, n, step):
    k = n // step + 3
    return np.interp(np.arange(n) / step, np.arange(k), dice.uniform(-1, 1, k))


def tree(name, seed, trunk, crown, leaf, fruit, leaves=3000, pulls=420, step=0.085, thick=0.014, bark=(0.40, 0.34, 0.28), gap=0.0):
    """Grows a skeleton toward scattered points of light, as trees do, then gives it bark, leaves and fruit."""
    made = Build(seed)
    dice = made.dice
    center, radii = np.array(crown[0], float), np.array(crown[1], float)
    light = dice.normal(size=(pulls, 3))
    light /= np.linalg.norm(light, axis=1, keepdims=True)
    light = center + light * (dice.random((pulls, 1)) ** 0.42) * radii
    light = light[light[:, 1] < 3.5]
    if gap: # An old limb came down here.
        light = light[~((light[:, 0] > gap) & (light[:, 2] > 0))]
    nodes, parent = [np.array(p, float) for p in trunk], [i - 1 for i in range(len(trunk))]
    alive = np.ones(len(light), bool)
    for _ in range(160):
        where = np.array(nodes)
        far, near = cKDTree(where).query(light)
        alive &= far > 0.16
        pull = {}
        for i in np.flatnonzero(alive & (far < 1.6)):
            pull.setdefault(near[i], []).append((light[i] - where[near[i]]) / far[i])
        if not pull:
            break
        for at, ways in pull.items():
            way = np.sum(ways, 0) + dice.normal(0, 0.28, 3) + [0, -0.06, 0]
            to = nodes[at] + way / (np.linalg.norm(way) + 1e-9) * step
            if min(np.linalg.norm(nodes[k] - to) for k in range(max(0, len(nodes) - 60), len(nodes))) > step * 0.4:
                nodes.append(to)
                parent.append(at)
    nodes, parent = np.array(nodes), np.array(parent)
    n = len(nodes)
    children = [[] for _ in range(n)]
    for i in range(1, n):
        children[parent[i]].append(i)
    area = np.zeros(n)
    for i in range(n - 1, -1, -1): # Each limb as thick as all it carries.
        area[i] = sum(area[k] for k in children[i]) if children[i] else 0.0045 ** 2.3
    radius = area ** (1 / 2.3)
    radius *= thick / 0.0045 * 0.45
    smooth = nodes.copy()
    for _ in range(2):
        for i in range(len(trunk), n):
            kids = children[i]
            if kids:
                smooth[i] = smooth[i] * 0.5 + nodes[parent[i]] * 0.25 + nodes[kids[0]] * 0.25
    nodes = smooth
    foot = radius[: len(trunk)] * np.interp(np.arange(len(trunk)), [0, 1, 2, 5], [1.75, 1.25, 1.05, 1.0])
    radius[: len(trunk)] = foot
    # Limbs: follow the thickest child on, and start a new tube at each fork.
    starts, bark = [(0, None)], np.array(bark)
    while starts:
        i, before = starts.pop()
        chain = [i] if before is None else [before, i]
        while children[i]:
            kids = sorted(children[i], key=lambda k: -radius[k])
            starts += [(k, i) for k in kids[1:]]
            i = kids[0]
            chain.append(i)
        r = radius[chain].copy()
        if before is not None:
            r[0] = min(r[0], r[1] * 1.25)
        if len(chain) < 2 or (len(chain) < 3 and r.max() < 0.005):
            continue
        keep = list(range(0, len(chain) - 1, 2 if r.max() < 0.03 else 1)) + [len(chain) - 1]
        chain, r = [chain[k] for k in keep], r[keep]
        green = np.clip(nodes[chain][:, 1:2] * -0.35 + 0.35, 0, 0.3) # Moss at the foot
        colors = bark * (1 - green) + np.array([0.33, 0.38, 0.2]) * green
        made.tube(nodes[chain], r, colors, 11 if r.max() > 0.06 else 6 if r.max() > 0.015 else 4, np.clip((0.02 - r) * 12, 0, 0.3))
    # Leaves in rosettes on the thin wood
    thin = np.flatnonzero((radius < thick * 0.95) & (np.arange(n) >= len(trunk)))
    at = dice.choice(thin, leaves)
    base = nodes[at] + dice.normal(0, 0.028, (leaves, 3))
    along = nodes[at] - nodes[parent[at]]
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    way = along * 0.55 + dice.normal(0, 0.55, (leaves, 3)) + [0, 0.05, 0]
    up = dice.normal(0, 0.42, (leaves, 3)) + [0, 1, 0]
    inside = np.clip(np.linalg.norm((base - center) / radii, axis=1), 0, 1)
    sun = 0.5 + 0.38 * inside ** 1.5 + 0.2 * np.clip((base[:, 1] - center[1]) / radii[1], -1, 1)
    color = np.array(leaf[0]) + (np.array(leaf[1]) - np.array(leaf[0])) * dice.random((leaves, 1))
    color[dice.random(leaves) < 0.035] = leaf[2]
    made.leaves(base, way, up, dice.uniform(0.08, 0.13, leaves), dice.uniform(0.045, 0.072, leaves), color * sun[:, None], np.full(leaves, 0.32) + dice.random(leaves) * 0.2)
    if fruit:
        count, size, color, blush, tall = fruit
        hang = [k for k in dice.permutation(thin) if 1.65 < nodes[k][1] < 3.0 and inside.mean() > 0][: count * 3]
        done = []
        for k in hang:
            if len(done) >= count or any(np.linalg.norm(nodes[k] - q) < 0.13 for q in done):
                continue
            done.append(nodes[k])
            q = nodes[k] - [0, size * 1.75, 0]
            made.tube([nodes[k], q + [0, size * 1.3, 0]], [0.0022, 0.003], [bark, bark], 3)
            made.ball(q, np.array([size, size, size]) * dice.uniform(0.85, 1.1), np.array(color) * dice.uniform(0.85, 1.05), 6, 9, tall, 0.1, blush)
    made.done(name)


def grass(name, seed, blades, tall, spread=0.5, flowers=0):
    """A square of long grass, a little less than a metre across, to be repeated."""
    made = Build(seed)
    dice = made.dice
    each = 6
    tufts = dice.uniform(-spread, spread, (blades // each, 2))
    root = np.repeat(tufts, each, 0) + dice.normal(0, 0.034, (len(tufts) * each, 2))
    n = len(root)
    long = np.repeat(dice.uniform(0.45, 1.0, len(tufts)), each) * tall * dice.uniform(0.6, 1.1, n)
    a = dice.uniform(0, math.tau, n)
    out = np.stack([np.cos(a), np.zeros(n), np.sin(a)], 1)
    side = np.stack([-np.sin(a), np.zeros(n), np.cos(a)], 1)
    lean, wide = dice.uniform(0.1, 0.55, (n, 1)), dice.uniform(0.006, 0.0125, (n, 1))
    base = np.stack([root[:, 0], np.zeros(n), root[:, 1]], 1)
    L = long[:, None]
    mid = base + out * L * lean * 0.3 + np.array([0, 1, 0]) * L * 0.55
    tip = base + out * L * lean + np.array([0, 1, 0]) * L * np.sqrt(1 - lean ** 2 * 0.6)
    points = np.stack([base - side * wide, base + side * wide, mid - side * wide * 0.8, mid + side * wide * 0.8, tip], 1)
    normals = np.repeat((out * 0.35 + np.array([0, 1, 0]))[:, None], 5, 1)
    green = np.array([0.33, 0.40, 0.17]) + (np.array([0.62, 0.58, 0.31]) - np.array([0.33, 0.40, 0.17])) * dice.random((n, 1)) ** 1.6
    shade = np.array([0.6, 0.6, 0.9, 0.9, 1.15])[None, :, None]
    c = np.concatenate([green[:, None] * shade, np.broadcast_to(np.array([0, 0, 0.35, 0.35, 1.0])[None, :, None] * np.minimum(1, L[:, None] * 2.4), (n, 5, 1))], 2)
    faces = (np.arange(n)[:, None, None] * 5 + np.array([(0, 1, 3), (0, 3, 2), (2, 3, 4)] if tall > 0.3 else [(0, 1, 4)])[None]).reshape(-1, 3)
    made.add(points.reshape(-1, 3), normals.reshape(-1, 3), c.reshape(-1, 4), faces)
    for _ in range(flowers):
        x, z = dice.uniform(-spread, spread, 2)
        h = tall * dice.uniform(0.35, 0.7)
        made.tube([(x, 0, z), (x + 0.01, h * 0.6, z), (x + 0.015, h, z + 0.01)], [0.0016, 0.0013, 0.001], [(0.3, 0.4, 0.18)] * 3, 3, [0, 0.3, 0.6])
        k = 7
        a = np.arange(k) / k * math.tau
        way = np.stack([np.cos(a), np.full(k, 0.25), np.sin(a)], 1)
        made.leaves(np.tile([x + 0.015, h, z + 0.01], (k, 1)), way, np.tile([0.0, 1, 0], (k, 1)), np.full(k, 0.016), np.full(k, 0.009), np.tile([0.86, 0.87, 0.9], (k, 1)), np.full(k, 0.6), 0, 0.1)
        made.ball(np.array([x + 0.015, h + 0.001, z + 0.01]), np.array([0.005, 0.003, 0.005]), (0.85, 0.65, 0.2), 3, 5, 0, 0.6)
    made.done(name)


def ivy(name, seed, wide, tall, stems, leaves):
    """Ivy on a wall, facing +Z, climbing from the ground."""
    made = Build(seed)
    dice = made.dice
    spots, ways = [], []
    for i in range(stems):
        x, y, a = dice.uniform(-wide / 2, wide / 2) * 0.8, 0.0, dice.normal(0, 0.25)
        path, top = [], tall * dice.uniform(0.45, 1.0)
        while y < top and abs(x) < wide / 2 and len(path) < 90:
            path.append((x, y, 0.012 + 0.01 * dice.random()))
            a = a * 0.86 + dice.normal(0, 0.22)
            x, y = x + math.sin(a) * 0.06, y + math.cos(a) * 0.055
            if dice.random() < 0.8:
                spots.append(path[-1])
                ways.append(a)
        if len(path) > 3:
            made.tube(path[::2], np.linspace(0.011, 0.003, len(path[::2])), [(0.3, 0.24, 0.18)] * len(path[::2]), 4)
    spots, k = np.array(spots), dice.integers(0, len(spots), leaves)
    at = spots[k] + np.stack([dice.normal(0, 0.06, leaves), dice.normal(0, 0.05, leaves), dice.uniform(0.0, 0.06, leaves)], 1)
    at[:, 1] = np.maximum(at[:, 1], 0.03)
    way = np.stack([dice.normal(0, 0.8, leaves), dice.normal(-0.55, 0.5, leaves), dice.uniform(0.0, 0.45, leaves)], 1)
    up = np.stack([dice.normal(0, 0.3, leaves), dice.normal(0.3, 0.3, leaves), np.ones(leaves)], 1)
    color = np.array([0.16, 0.25, 0.13]) + np.array([0.18, 0.18, 0.08]) * dice.random((leaves, 1))
    size = dice.uniform(0.05, 0.095, leaves)
    made.leaves(at, way, up, size, size * 0.95, color * (0.7 + at[:, 2:3] * 6), np.full(leaves, 0.12), 0.2, 0.18)
    made.done(name)


def cloak(name, seed, color, long, wide):
    """A heavy cloak on a peg against a wall, facing +Z, with its peg at the origin."""
    made = Build(seed)
    dice = made.dice
    across, down = 57, 26
    u, v = np.meshgrid(np.linspace(-1, 1, across), np.linspace(0, 1, down))
    widths = np.interp(v, [0, 0.04, 0.12, 0.35, 1], [0.03, 0.075, 0.13, 0.19, 0.235]) * wide
    depth = np.interp(v, [0, 0.05, 0.2, 0.6, 1], [0.10, 0.105, 0.085, 0.075, 0.085])
    a = u * math.pi * 0.5
    deep = np.interp(v, [0, 0.1, 0.5, 1], [0.05, 0.16, 0.3, 0.34])
    phase = dice.uniform(0, math.tau, 3)
    bend = u + 0.05 * np.sin(v * 3 + phase[0])
    folds = (np.sin(bend * 15 + phase[1] + v * 0.7) * 0.6 + np.sin(bend * 23 + phase[2] - v * 1.1) * 0.35 + 0.15 * np.sin(bend * 41)) * deep
    x = np.sin(a) * widths * (1 + folds * 0.12) + 0.015 * np.sin(v * 2.6 + phase[1])
    z = 0.015 + np.cos(a) ** 0.6 * depth * (1 + folds)
    hem = 0.025 * np.sin(u * 4 + phase[2]) + 0.012 * folds
    y = 0.03 - v * (long + hem) - np.abs(np.sin(a)) ** 2 * np.interp(v, [0, 0.15, 1], [0.0, 0.07, 0.03])
    p = np.stack([x, y, z], 2)
    n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
    n = -n / (np.linalg.norm(n, axis=2, keepdims=True) + 1e-9)
    if n[down // 2, across // 2, 2] < 0:
        n = -n
    shade = np.clip(0.75 + folds * 1.3, 0.25, 1.25) * np.interp(v, [0, 0.9, 1], [1, 0.95, 0.72])
    c = np.concatenate([np.array(color) * shade[..., None] * (0.94 + 0.12 * dice.random((down, across, 1))), np.ones((down, across, 1))], 2)
    q = np.arange(down * across).reshape(down, across)
    quads = np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 4)
    made.add(p.reshape(-1, 3), n.reshape(-1, 3), c.reshape(-1, 4), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]))
    made.done(name)


def hat(name, seed, color, brim):
    """A broad hat pulled down over nothing. Its origin is where the head's top would be."""
    made = Build(seed)
    dice = made.dice
    outline = [(0, 0.0), (0.05, -0.004), (0.08, -0.03), (0.092, -0.085), (0.1, -0.1), (0.14, -0.108), (brim, -0.125), (brim + 0.004, -0.13), (0.13, -0.116), (0.09, -0.108)]
    around, points, paint = 28, [], []
    phase = dice.uniform(0, math.tau)
    for r, y in outline:
        for s in range(around):
            a = s / around * math.tau
            edge = max(0, (r - 0.1) / (brim - 0.1))
            sag = -edge * 0.035 * (1 + 0.7 * math.cos(2 * a + phase) + 0.25 * math.sin(3 * a))
            points.append((math.cos(a) * r, y + sag - (0.012 * math.cos(a) ** 2 if r < 0.06 else 0), math.sin(a) * r * 1.06))
            band = np.array([0.32, 0.12, 0.09]) if -0.1 < y < -0.05 and r < 0.095 else np.array(color)
            paint.append([*(band * dice.uniform(0.85, 1.1)), 1])
    points = np.array(points)
    faces = []
    for i in range(len(outline) - 1):
        for s in range(around):
            a, b, c, d = i * around + s, i * around + (s + 1) % around, (i + 1) * around + (s + 1) % around, (i + 1) * around + s
            faces += [(a, b, c), (a, c, d)]
    faces, n = np.array(faces), np.zeros_like(points)
    flat = np.cross(points[faces[:, 1]] - points[faces[:, 0]], points[faces[:, 2]] - points[faces[:, 0]])
    for k in range(3):
        np.add.at(n, faces[:, k], flat)
    if n[: around * 3, 1].sum() < 0:
        n = -n
    made.add(points, n, paint, faces)
    made.done(name)


def save(path):
    """All meshes in one .glb, each a node of its own at the origin."""
    blob, views, accessors, meshes = b"", [], [], []
    for name, (p, n, c, f) in MESHES.items():
        flat = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) # Turn every triangle the way its normals say.
        wrong = (flat * n[f].sum(1)).sum(1) < 0
        f = f.copy()
        f[wrong] = f[wrong][:, [0, 2, 1]]
        first = len(accessors)
        for data, kind, of in ((p.astype("<f4"), "VEC3", 5126), (n.astype("<f4"), "VEC3", 5126), ((c * 255).round().astype("u1"), "VEC4", 5121), (f.reshape(-1).astype("<u4"), "SCALAR", 5125)):
            raw = data.tobytes()
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34963 if kind == "SCALAR" else 34962})
            accessors.append({"bufferView": len(views) - 1, "componentType": of, "count": len(data), "type": kind, **({"normalized": True} if of == 5121 else {})})
            blob += raw + b"\0" * (-len(raw) % 4)
        accessors[first].update(min=p.min(0).astype(float).tolist(), max=p.max(0).astype(float).tolist())
        meshes.append({"name": name, "primitives": [{"attributes": {"POSITION": first, "NORMAL": first + 1, "COLOR_0": first + 2}, "indices": first + 3, "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"mesh": i, "name": m["name"]} for i, m in enumerate(meshes)], "meshes": meshes,
                       "materials": [{"name": "rome_brutus", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.9}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(path.name, path.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    PEAR = ((0.20, 0.31, 0.15), (0.36, 0.46, 0.2), (0.62, 0.5, 0.18))
    APPLE = ((0.17, 0.28, 0.14), (0.33, 0.41, 0.21), (0.58, 0.36, 0.16))
    OLIVE = ((0.30, 0.36, 0.27), (0.50, 0.55, 0.42), (0.55, 0.52, 0.3))
    tree("pear", 5, [(0, 0, 0), (0.02, 0.22, 0.01), (0.06, 0.45, 0), (0.07, 0.68, -0.03), (0.04, 0.9, -0.05), (0.0, 1.12, -0.04), (-0.02, 1.32, 0)], ((0, 2.45, 0), (1.75, 1.05, 1.7)), PEAR, (22, 0.034, (0.62, 0.6, 0.25), (0.72, 0.42, 0.22), 1.0), 3000)
    tree("apple", 8, [(0, 0, 0), (-0.05, 0.2, 0.02), (-0.13, 0.42, 0.05), (-0.2, 0.62, 0.05), (-0.22, 0.85, 0.02), (-0.18, 1.08, 0)], ((0.0, 2.3, 0), (1.7, 1.1, 1.6)), APPLE, (18, 0.036, (0.55, 0.52, 0.2), (0.66, 0.16, 0.12), 0.0), 2800, bark=(0.36, 0.30, 0.27))
    tree("old", 21, [(0, 0, 0), (0.08, 0.2, 0), (0.22, 0.4, 0.03), (0.4, 0.58, 0.04), (0.55, 0.78, 0.02), (0.62, 1.0, 0.0), (0.6, 1.25, -0.03)], ((0.35, 2.3, 0), (1.45, 1.0, 1.35)), OLIVE, None, 2700, 300, bark=(0.42, 0.39, 0.34), thick=0.017)
    grass("grass_long", 2, 280, 0.40, 0.46)
    grass("grass_mid", 3, 640, 0.24, 0.46, 2)
    grass("grass_short", 4, 620, 0.12, 0.46, 1)
    ivy("ivy", 6, 3.0, 2.9, 15, 1500)
    ivy("ivy_low", 9, 2.2, 1.5, 11, 700)
    for i, (color, long, wide) in enumerate((((0.17, 0.19, 0.25), 1.28, 1.0), ((0.26, 0.17, 0.13), 1.2, 1.08), ((0.20, 0.23, 0.18), 1.34, 0.95), ((0.30, 0.27, 0.22), 1.24, 1.05), ((0.15, 0.14, 0.15), 1.3, 1.02), ((0.31, 0.20, 0.13), 1.22, 0.98))):
        cloak(f"cloak_{i}", 30 + i, color, long, wide)
        hat(f"hat_{i}", 50 + i, [q * 0.8 for q in ((0.16, 0.15, 0.17), (0.24, 0.17, 0.12), (0.2, 0.2, 0.16), (0.27, 0.24, 0.2), (0.12, 0.11, 0.12), (0.25, 0.18, 0.13))[i]], (0.19, 0.175, 0.2, 0.185, 0.2, 0.18)[i])
    for name, tall, color, blush in (("fruit_pear", 1.0, (0.66, 0.62, 0.26), (0.74, 0.44, 0.22)), ("fruit_apple", 0.0, (0.6, 0.55, 0.22), (0.68, 0.17, 0.12))):
        one = Build(1)
        one.ball(np.array([0, 0.036, 0]), np.array([0.036, 0.036, 0.036]), color, 10, 16, tall, 0, blush)
        one.tube([(0, 0.082 if tall else 0.066, 0), (0.002, 0.1 if tall else 0.08, 0), (0.007, 0.112 if tall else 0.092, 0.002)], [0.0022, 0.0018, 0.0022], [(0.3, 0.22, 0.14)] * 3, 5)
        one.done(name)
    save(ROOT / "art/models/rome_brutus/rome_brutus.glb")
