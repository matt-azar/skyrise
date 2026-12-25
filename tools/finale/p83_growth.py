#!/usr/bin/env python3
"""What grows on 83: pines bent by the wind, grass, thyme and small flowers. Run it after land/p83.py.

Writes art/models/finale_rock/p83_pine_*.glb, their needles and all places into data/finale/p83_growth.json.
"""
import json
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import p83
from rock import noise, write

ROOT = HERE.parents[1]
own = np.random.default_rng(83)


def limb(path, radii, sides=9, seed=0):
    """A branch: rings along a smooth path, with knotted bark."""
    path = np.array(path, float)
    t = np.linspace(0, 1, len(path))
    fine = np.linspace(0, 1, max(4, len(path) * 5))
    from scipy.interpolate import CubicSpline
    q = CubicSpline(t, path)(fine)
    r = np.interp(fine, t, radii)
    way = np.gradient(q, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way, [0.31, 0.2, 0.93])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, way)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    lump = 1 + 0.16 * np.sin(a * 3 + seed)[None] + 0.12 * np.sin(fine[:, None] * 23 + a[None] * 2 + seed)
    v = q[:, None] + (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None]) * (r[:, None] * lump)[..., None]
    n = len(q)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(sides), indexing="ij")
    k = (j + 1) % sides
    f = np.concatenate([np.stack([i * sides + j, i * sides + k, (i + 1) * sides + k], -1).reshape(-1, 3), np.stack([i * sides + j, (i + 1) * sides + k, (i + 1) * sides + j], -1).reshape(-1, 3)])
    return trimesh.Trimesh(v.reshape(-1, 3), f, process=False), q


def pine(name, seed, tall, lean):
    """Bent along +Z, where the wind goes. Its crown lies in flat pads."""
    dice = np.random.default_rng(seed)
    trunk = [(0, -0.5, 0), (0.05, 0.4, 0.05 * lean), (-0.10, tall * 0.35, 0.28 * lean), (0.12, tall * 0.62, 0.95 * lean), (0.02, tall * 0.84, 1.9 * lean), (0.15, tall * 0.95, 2.8 * lean)]
    body, spine = limb(trunk, [0.24, 0.17, 0.135, 0.105, 0.07, 0.03], 12, seed)
    pieces, tufts = [body], []
    for i in range(11):
        at = spine[int(len(spine) * (0.42 + 0.55 * i / 11))]
        around = i * 2.4 + dice.uniform(-0.4, 0.4)
        long = (1.7 - 0.09 * i) * dice.uniform(0.8, 1.15)
        out = np.array([np.cos(around) * long, 0.25 + 0.3 * dice.random(), np.sin(around) * long * 0.7 + 0.75 * lean * long])
        end = at + out
        branch, line = limb([at, at + out * 0.4 + [0, -0.10, 0], at + out * 0.75 + [0, 0.02, 0], end], [0.075, 0.055, 0.035, 0.012], 6, i)
        pieces.append(branch)
        for _ in range(3):
            start = line[int(len(line) * dice.uniform(0.35, 0.8))]
            twig = start + [dice.uniform(-0.5, 0.5), dice.uniform(0.1, 0.35), dice.uniform(-0.2, 0.6)]
            pieces.append(limb([start, (start + twig) / 2 + [0, -0.04, 0], twig], [0.028, 0.018, 0.007], 5, i)[0])
            for _ in range(22):
                p = twig + np.clip(dice.normal(0, 1, 3), -1.7, 1.7) * [0.24, 0.07, 0.28]
                tufts.append([*p, dice.uniform(0.7, 1.1), 0])
        for _ in range(85):
            p = end + np.clip(dice.normal(0, 1, 3), -1.8, 1.8) * [0.34, 0.0, 0.42] + [0, 0.05, -0.1]
            p[1] += 0.20 * np.exp(-2.2 * ((p[0] - end[0]) ** 2 + (p[2] - end[2]) ** 2)) + dice.normal(0, 0.05) # A pad, higher in the middle.
            tufts.append([*p, dice.uniform(0.7, 1.15), 0])
    tufts = np.array(tufts)
    middle = tufts[:, :3].mean(0)
    # The underside and the inside of each pad are dark.
    from scipy.spatial import cKDTree
    tree = cKDTree(tufts[:, :3])
    above = np.array([(tufts[near, 1] > p[1] + 0.03).sum() for p, near in zip(tufts, tree.query_ball_point(tufts[:, :3], 0.33))])
    tufts[:, 4] = np.clip(1 - above / 34, 0.12, 1)
    mesh = trimesh.util.concatenate(pieces)
    color = np.ones((len(mesh.vertices), 4))
    far = tree.query(mesh.vertices)[0]
    color[:, 0] = np.clip(0.35 + far * 0.9, 0.35, 1)
    color[:, 1] = color[:, 2] = np.clip(0.25 + far * 1.3, 0.25, 1)
    write(name, [("part_0_0", mesh.vertices, mesh.vertex_normals, color, mesh.faces)])
    print(name, len(mesh.faces), "triangles", len(tufts), "tufts", middle.round(1))
    return tufts.round(3).tolist()


def grass():
    """Tufts where the land is painted green, along the edges of the track and thick in the verge."""
    places = []
    scene = trimesh.load(ROOT / "art/models/finale_rock/p83.glb")
    for name, mesh in scene.geometry.items():
        if name == "solid" or len(mesh.faces) < 200:
            continue
        p, f = trimesh.sample.sample_surface(mesh, int(mesh.area * 5), seed=1)
        ok = mesh.face_normals[f][:, 1] > 0.72
        p, n = p[ok], mesh.face_normals[f][ok]
        r = np.hypot(p[:, 0], p[:, 2])
        lush = p83.paint(p, n) < 0.45
        ok = lush & (p[:, 1] > -7) & (p[:, 1] < 13) & (r > 30.0)
        places.append(p[ok])
    green = np.concatenate(places)
    green = green[own.permutation(len(green))[:4200]]
    a = own.uniform(0, 360, 2600)
    rim = p83.outer(a) - own.exponential(0.12, len(a)) - 0.42
    foot = p83.FRONT + own.exponential(0.10, len(a))
    r = np.where(own.random(len(a)) < 0.6, rim, foot)
    keep = noise(np.stack([a * 0.6, r * 0, a * 0], 1), 2.2, 4, 2) > 0.05
    a, r = a[keep], r[keep]
    edge = np.stack([np.cos(np.radians(a)) * r, p83.height(a, True), -np.sin(np.radians(a)) * r], 1)
    a = own.uniform(77, 111, 6500)
    r = own.uniform(38.9, 42.0, len(a))
    keep = (r < p83.outer(a) + 0.3) & (r > 39.3 + 0.6 * noise(np.stack([a, a * 0, a * 0], 1), 3, 8, 2)) & (own.random(len(a)) < 0.35 + 0.65 * p83.smooth(39.3, 40.4, r))
    a, r = a[keep], r[keep]
    verge = np.stack([np.cos(np.radians(a)) * r, p83.height(a), -np.sin(np.radians(a)) * r], 1)
    p = np.concatenate([green, edge, verge])
    light = p83.lit(p + [0, 0.08, 0], np.tile([0, 1.0, 0], (len(p), 1)))
    size = np.concatenate([own.uniform(0.7, 1.5, len(green)), own.uniform(0.45, 0.95, len(edge)), own.uniform(0.8, 1.6, len(verge))])
    spot = noise(p, 4.0, 21, 2)
    # 0 is grass, 1 thyme, 2 white daisies, 3 blue flax.
    kind = np.where(own.random(len(p)) < 0.70, 0, np.where(spot > 0.15, 1, np.where(spot < -0.12, 2, 3)))
    print(len(green), "on rock", len(edge), "at edges", len(verge), "in the verge", np.bincount(kind))
    return [[*np.round(q, 3).tolist(), round(float(s), 2), int(k), round(float(c[0]), 2), round(float(c[1]), 2), round(float(c[2]), 2)] for q, s, k, c in zip(p, size, kind, light)]


if __name__ == "__main__":
    needles = {"p83_pine_a": pine("p83_pine_a", 1, 4.6, 1.0), "p83_pine_b": pine("p83_pine_b", 5, 3.7, 1.25), "p83_pine_c": pine("p83_pine_c", 9, 5.4, 0.8)}
    # Model, angle, how far out, how much it is turned from the way of the wind, and size.
    pines = [["p83_pine_c", 79.5, 40.6, 8, 1.0], ["p83_pine_a", 84.5, 41.0, -14, 1.05], ["p83_pine_b", 88.5, 40.3, 12, 1.0], ["p83_pine_a", 93.5, 41.1, 24, 0.95], ["p83_pine_c", 98, 40.5, -6, 1.05], ["p83_pine_b", 103.5, 41.0, 6, 1.1],
             ["p83_pine_a", 108.0, 40.3, -10, 0.85]]
    path = ROOT / "data/finale/p83_growth.json"
    path.write_text(json.dumps({"pines": pines, "needles": needles, "grass": grass()}, separators=(",", ":")) + "\n")
    print(path.stat().st_size // 1024, "KB")
