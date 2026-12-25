#!/usr/bin/env python3
"""The old olive trees of level 82: a twisted trunk, limbs and sprays of leaves.

    python3 tools/finale/p82_olive.py

It writes art/models/p82_olive/p82_olive.glb with two parts, `bark` and `leaves`. A spray is a flat piece on
which p82_olive.gdshader draws the leaves. Red in the points' colors is how open a place is, green how much
sun reaches it, blue a number for each spray, and alpha how far it moves in the wind.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale/land"))
sys.path.insert(0, str(ROOT / "tools/finale"))
from p82 import CROWN, SUN
from rock import write

dice = np.random.default_rng(5)
points, faces, colors, uvs = [], [], [], []
twigs = []


def unit(v):
    return v / max(np.linalg.norm(v), 1e-9)


def limb(path, radii, sides, flutes, turn):
    """A bar along a path, with flutes that wind round it as in old wood."""
    path = np.array(path)
    first = sum(len(p) for p in points)
    side = unit(np.cross(path[1] - path[0], [0.3, 0.1, 1.0]))
    rows = []
    for i, at in enumerate(path):
        way = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        side = unit(side - way * side.dot(way))
        up = np.cross(way, side)
        for k in range(sides + 1):
            a = 2 * np.pi * k / sides
            b = a + turn * i
            r = radii[i] * (1 + flutes * (0.22 * np.sin(b * 3) + 0.16 * np.sin(b * 5 + 1.3) + 0.09 * np.sin(b * 8 + i * 0.5)))
            points.append((at + (np.cos(a) * side + np.sin(a) * up) * r)[None])
            deep = 0.5 + 0.5 * np.clip((r / radii[i] - 0.75) / 0.4, 0, 1)
            colors.append([deep, 0, 0, 0])
            uvs.append([k / sides, i])
    n = sides + 1
    for i in range(len(path) - 1):
        for k in range(sides):
            a = first + i * n + k
            faces.extend([[a, a + n, a + 1], [a + 1, a + n, a + n + 1]])


def grow(at, way, long_, thick, depth):
    steps = [10, 8, 6, 5][depth]
    path, radii = [at], [thick]
    for i in range(steps):
        wander = dice.normal(0, [0.20, 0.24, 0.26, 0.25][depth], 3)
        lift = np.array([0, [0.10, 0.10, 0.02, -0.03][depth], 0])
        way = unit(way + wander + lift)
        path.append(path[-1] + way * long_ / steps)
        radii.append(thick * (1 - 0.55 * (i + 1) / steps))
    if depth == 0:
        for i, more in enumerate([1.9, 1.35, 1.1]): # It spreads at the root.
            radii[i] *= more
        path[0] = path[0] - np.array([0, 0.25, 0])
    limb(path, radii, [22, 12, 7, 4][depth], [1.0, 0.7, 0.3, 0.0][depth], [0.34, 0.3, 0.2, 0][depth])
    if depth >= 2:
        for i in range(1, len(path)):
            twigs.append((path[i], unit(path[i] - path[i - 1]), depth))
    if depth == 3:
        return
    for i in range([3, 5, 4][depth]):
        t = [0.62, 0.35, 0.25][depth] + (1 - [0.62, 0.35, 0.25][depth]) * (i + 0.6) / [3, 5, 4][depth]
        k = min(int(t * steps), steps)
        a = 2.4 * i + dice.uniform(0, 1.2) + depth
        out = unit(np.array([np.cos(a), 0.45, np.sin(a)]))
        grow(path[k], unit(way * 0.55 + out), long_ * dice.uniform(0.66, 0.92) * [0.82, 0.72, 0.62][depth], radii[k] * 0.72, depth + 1)


grow(np.zeros(3), unit(np.array([0.16, 1, 0.05])), 2.7, 0.25, 0)
bark = [np.concatenate(points), np.array(faces), np.array(colors, float), np.array(uvs, float)]

middle = np.mean([t[0] for t in twigs], axis=0)
reach = np.array([np.quantile(np.abs([t[0][i] - middle[i] for t in twigs]), 0.93) for i in range(3)])
print("crown", middle.round(2).tolist(), reach.round(2).tolist(), "in the land's script:", CROWN)
points, faces, colors, uvs = [], [], [], []
sun = unit(np.array(SUN, float))
sprays = 3600
for n in range(sprays):
    at, way, depth = twigs[dice.integers(len(twigs))]
    way = unit(way * 0.6 + dice.normal(0, 0.55, 3) + np.array([0, 0.12, 0]) + unit(at - middle) * 0.4)
    flat = unit(np.cross(way, dice.normal(0, 1, 3)))
    size = dice.uniform(0.24, 0.40)
    at = at + dice.normal(0, 0.05, 3)
    first = len(points)
    off = (at - middle) / reach
    deep = np.clip(np.linalg.norm(off), 0, 1.15) / 1.15
    lit = np.clip(0.55 + 0.75 * off.dot(sun), 0.05, 1)
    droop = np.array([0, -0.07, 0])
    for t, s in ((0, -1), (0, 1), (0.55, -1), (0.55, 1), (1, -1), (1, 1)):
        points.append(at + way * size * t + flat * size * 0.30 * s + droop * t * t)
        uvs.append([t, s * 0.5 + 0.5])
        colors.append([0.25 + 0.75 * deep ** 1.5, lit * (0.35 + 0.65 * deep), dice.random() if not (t or s > 0) else colors[-1][2], 0.4 + 0.6 * t])
    faces += [[first, first + 2, first + 1], [first + 1, first + 2, first + 3], [first + 2, first + 4, first + 3], [first + 3, first + 4, first + 5]]
leaves = [np.array(points), np.array(faces), np.array(colors), np.array(uvs)]

parts = []
for name, (v, f, c, uv) in (("bark", bark), ("leaves", leaves)):
    if name == "bark":
        c[:, 0] *= np.clip(0.45 + 0.4 * np.linalg.norm((v - middle) / reach, axis=1), 0.4, 1)
        c[:, 1:] = 1
    normals = trimesh.Trimesh(v, f, process=False).vertex_normals.copy()
    if name == "leaves": # As parts of one round crown, so that the light runs softly over it.
        out = (v - middle) / reach
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        normals = normals * 0.35 + out
        normals /= np.linalg.norm(normals, axis=1, keepdims=True)
    parts.append((name, v, normals, c, f, uv))
    print(name, len(f), "triangles", v.min(0).round(2), v.max(0).round(2))
write("p82_olive", parts, "p82_olive")
