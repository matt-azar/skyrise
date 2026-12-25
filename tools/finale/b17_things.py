#!/usr/bin/env python3
"""The things of B17: the cloak, on its stone, worn and fallen, serpents, a horn and flakes of gilding.

  tools/finale/b17_things.py

They go into art/models/finale_rock/b17_things.glb, one mesh for each. The points' red is how open a
place is. Their alpha is 0 where the leaf is thickest, along the hem and the edge of the hood.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / "figures"))
from b17 import bar, curve
from body import Body
from figures import Skin, drape, shade
from rock import noise, write


def sheet(p):
    """A grid of points (a, b, 3) as a mesh."""
    a, b = p.shape[:2]
    ids = np.arange(a * b).reshape(a, b)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    return trimesh.Trimesh(p.reshape(-1, 3), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]), process=False)


def done(mesh, trim=None, faces=None):
    tone = shade(mesh, [mesh])
    if faces and len(mesh.faces) > faces:
        from scipy.spatial import cKDTree
        near = cKDTree(mesh.vertices)
        thin = mesh.simplify_quadric_decimation(face_count=faces)
        i = near.query(thin.vertices)[1]
        mesh, tone, trim = thin, tone[i], None if trim is None else trim[i]
    color = np.ones((len(mesh.vertices), 4))
    color[:, :3] = tone[:, None]
    if trim is not None:
        color[:, 3] = 1 - trim
    return np.array(mesh.vertices), np.array(mesh.vertex_normals), color, np.array(mesh.faces)


def over(block, length, folds=9, face=False):
    """A cloak that somebody let fall over something."""
    body = Body()
    cloth = {"kind": "shroud", "length": length, "folds": folds, "face": face}
    skin = Skin(block)
    mesh = drape(cloth, body, skin)
    return mesh


def stone(size, seed):
    ball = trimesh.creation.icosphere(5, 1.0)
    p = np.sign(ball.vertices) * np.abs(ball.vertices) ** 0.55 * size
    p = p * (1 + 0.1 * noise(p, 0.5, seed, 3))[:, None]
    p[:, 1] += -p[:, 1].min()
    return trimesh.Trimesh(p, ball.faces, process=False)


def hem(mesh, wide=0.07):
    edges = mesh.edges_sorted
    only = trimesh.grouping.group_rows(edges, require_count=1)
    rim = np.unique(edges[only])
    from scipy.spatial import cKDTree
    far = cKDTree(mesh.vertices[rim]).query(mesh.vertices)[0]
    return np.clip(1.6 - far / wide * 1.6, 0, 1)


def worn():
    """From inside: shoulders, folds down to the ground, and a gilded hem. Open in front."""
    around, down = np.linspace(-np.pi + 0.10, np.pi - 0.10, 220), np.linspace(0, 1, 46)
    a, t = np.meshgrid(around, down, indexing="ij")
    out = np.interp(t, [0, 0.10, 0.22, 0.5, 1.0], [0.015, 0.20, 0.30, 0.42, 0.64])
    high = np.interp(t, [0, 0.10, 0.22, 0.5, 1.0], [1.33, 1.29, 1.13, 0.72, 0.03])
    fold = np.clip(t * 1.5 - 0.15, 0, 1)
    out = out * (1 + fold * (0.13 * np.sin(a * 11 + np.sin(a * 3) * 1.4) + 0.05 * np.sin(a * 23 + 1)))
    # Over the shoulders and the chest it lies in creases that run toward the clasp.
    crease = np.exp(-((t - 0.16) / 0.12) ** 2) * np.clip(t / 0.05, 0, 1)
    high = high + crease * (0.016 * np.sin(a * 9 + 2 * np.sin(a * 2)) + 0.009 * np.sin(a * 21 + t * 14) + 0.012 * np.sin(t * 60 + 2 * np.cos(a * 2)))
    high = high + (t > 0.98) * 0.025 * np.sin(a * 11 + 0.6)
    # `a` is 0 behind, so that the opening is in front, at -z.
    mesh = sheet(np.stack([np.sin(a) * out * 1.1, high, np.cos(a) * out], -1))
    mesh.invert()
    front = np.clip((np.abs(a) - (np.pi - 0.24)) / 0.07, 0, 1)
    trim = np.maximum(np.clip((t - 0.93) / 0.02, 0, 1), front * (t > 0.08))
    return mesh, trim.reshape(-1)


def hood():
    """Its edge, as the one who wears it sees it: round the top and the sides of the view."""
    around, back = np.linspace(-0.22, np.pi + 0.22, 90), np.linspace(0, 1, 22)
    a, t = np.meshgrid(around, back, indexing="ij")
    sag = 0.004 * np.sin(a * 5 + 0.6) + 0.0025 * np.sin(a * 13 + 2) + 0.0012 * np.sin(a * 31)
    wide, tall = 0.318 + sag - 0.02 * t, 0.150 + sag * 1.2 + 0.05 * t - 0.018 * np.exp(-((a - np.pi / 2) / 0.3) ** 2)
    power = 0.95
    x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** power * wide
    y = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** power * tall
    y = np.where(y < 0, y * 4, y)
    curl = 0.010 * np.sin(np.clip(t * 9, 0, 1) * np.pi)
    z = -0.225 + 0.42 * t + 0.02 * np.cos(a * 2)
    mesh = sheet(np.stack([x + np.cos(a) * curl, y + np.sin(a) * curl, z], -1))
    return mesh, (np.clip((0.055 - t) / 0.015, 0, 1)).reshape(-1)


def serpent(seed):
    d = np.random.default_rng(seed)
    n = 70
    t = np.linspace(0, 1, n)
    if seed % 3 == 0: # In coils, with its head up.
        a = t * 5.2 * np.pi
        r = 0.34 * (1 - 0.55 * t)
        p = np.stack([np.cos(a) * r, 0.05 + 0.26 * t ** 1.5, np.sin(a) * r], 1)
        p[-12:] += np.linspace(0, 1, 12)[:, None] ** 1.3 * [0.12, 0.38, 0.16]
    else: # On its way.
        x = t * 1.7 - 0.85
        p = np.stack([x, 0.045 + 0.10 * np.maximum(0, np.sin(t * 7 + seed)) * (seed % 3 == 2), 0.17 * np.sin(t * (9 + seed % 4) + d.uniform(0, 6))], 1)
        p[-9:, 1] += np.linspace(0, 0.18, 9)
    radii = 0.05 * np.clip(np.linspace(0.08, 5, n), 0, 1) * (1 - 0.25 * t)
    radii[-7:] = (0.035, 0.036, 0.046, 0.056, 0.052, 0.036, 0.01)
    return bar(p, radii, 8)


def horn():
    path = curve((-0.24, 0.03, 0.02), (-0.1, 0.0, 0.0), (0.06, 0.03, -0.02), (0.17, 0.13, -0.02), (0.2, 0.25, 0.0), steps=40)
    radii = np.interp(np.linspace(0, 1, 40), [0, 0.15, 0.6, 1], [0.013, 0.018, 0.034, 0.058]) * (1 + 0.05 * np.sin(np.arange(40) * 1.9))
    return bar(path, radii, 14)


def flake():
    a, b = np.meshgrid(np.linspace(-1, 1, 14), np.linspace(-1, 1, 14), indexing="ij")
    edge = 1 - 0.18 * np.sin(a * 6 + b * 3) - 0.1 * np.sin(b * 9)
    return sheet(np.stack([a * 0.2 * edge, b * 0.26 * edge, 0.05 * a ** 2 + 0.05 * np.maximum(b, 0) ** 2 + 0.008 * np.sin(a * 9 + b * 5)], -1))


if __name__ == "__main__":
    parts = []
    # A stone as tall as a man, with something like shoulders.
    trunk, top = stone(np.array([0.36, 0.60, 0.24]), 3), stone(np.array([0.125, 0.17, 0.135]), 4)
    top.vertices += [0.02, 1.12, 0.05]
    block = trimesh.util.concatenate([trunk, top])
    empty = over(block, 1.56, 11, True)
    parts.append(("cloak_stone", *done(block, None, 1400)))
    parts.append(("cloak_empty", *done(empty, hem(empty), 7000)))
    low = trimesh.util.concatenate([stone(np.array([0.42, 0.11, 0.3]), 5), trimesh.Trimesh(stone(np.array([0.2, 0.16, 0.24]), 6).vertices + [0.25, 0, 0.12], stone(np.array([0.2, 0.16, 0.24]), 6).faces, process=False)])
    fallen = over(low, 1.12, 7)
    parts.append(("cloak_fallen", *done(fallen, hem(fallen), 7000)))
    for name, (mesh, trim) in (("cloak_worn", worn()), ("hood", hood())):
        parts.append((name, *done(mesh, trim)))
    for i in range(3):
        parts.append((f"serpent_{i}", *done(serpent(i), None, 420)))
    parts.append(("horn", *done(horn())))
    parts.append(("flake", *done(flake())))
    print({name: len(f) for name, _, _, _, f in parts}, write("b17_things", parts) // 1024, "KB")
