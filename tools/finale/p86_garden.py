#!/usr/bin/env python3
"""Plants the garden at the top of the mountain, 86: its trees, grass and flowers, and the light that falls through them.

  tools/finale/p86_garden.py            Everything
  tools/finale/p86_garden.py trees      Only the models of the trees

Writes art/models/finale_rock/p86_trees.glb, data/finale/p86.json, data/finale/p86_plants.gz and
art/textures/p86_leaves/ground.png. That picture is the garden from above, 104 m on 1024 dots:
red is how much of the low sun comes through, green how trodden the grass is, blue how open the sky is.
The plan is in tools/finale/land/p86.py.
"""
import base64
import gzip
import json
import struct
import sys
from pathlib import Path

import numba
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import p86 as land
from rock import ROOT, noise

WEST, NORTH, SIZE, DOTS = 32.0, -52.0, 104.0, 1024
PATCH = 13.0


def tube(path, radii, sides, u=1.0):
    """A bough, with room for bark: points, normals, places on the bark, faces."""
    path, radii = np.array(path, float), np.array(radii, float)
    n = len(path)
    along = np.gradient(path, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    ref = np.array([0.31, 0.2, 0.93]) if abs(along[0] @ [0.31, 0.2, 0.93]) < 0.9 else np.array([1.0, 0, 0])
    points, normals, uv = [], [], []
    went = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    for i in range(n):
        a = np.cross(along[i], ref)
        a /= np.linalg.norm(a)
        b = np.cross(along[i], a)
        turn = np.linspace(0, 2 * np.pi, sides + 1)
        o = np.outer(np.cos(turn), a) + np.outer(np.sin(turn), b)
        points.append(path[i] + o * radii[i])
        normals.append(o)
        uv.append(np.column_stack([np.linspace(0, u, sides + 1), np.full(sides + 1, went[i] / 1.6)]))
    faces = []
    for i in range(n - 1):
        for k in range(sides):
            a, b = i * (sides + 1) + k, (i + 1) * (sides + 1) + k
            faces += [[a, a + 1, b + 1], [a, b + 1, b]]
    return [np.concatenate(points), np.concatenate(normals), np.concatenate(uv), np.array(faces)]


class Tree:
    def __init__(self, seed):
        self.dice = np.random.default_rng(seed)
        self.wood, self.leaves = [], [] # Tubes, and sprays as (place, size, outward, deep in the crown).

    def bough(self, start, way, long, r0, r1, sides, steps=6, rise=0.0, wander=0.12, u=1.0):
        p, w = np.array(start, float), np.array(way, float) / np.linalg.norm(way)
        path = [p.copy()]
        for _ in range(steps):
            w = w + self.dice.normal(0, wander, 3) + [0, rise / steps, 0]
            w /= np.linalg.norm(w)
            p = p + w * long / steps
            path.append(p.copy())
        t = np.linspace(0, 1, steps + 1)
        self.wood.append(tube(path, r0 + (r1 - r0) * t ** 0.8, sides, u))
        return np.array(path), w

    def crown(self, cell, cards, tint=1.0, flat=0.0):
        """The sprays as crossed cards. Each has the shade that its place in the crown gives it."""
        points, normals, uv, color, faces = [], [], [], [], []
        far = np.array([l[3] for l in self.leaves])
        u0, v0 = ((cell or 0) % 2) * 0.5, ((cell or 0) // 2) * 0.5
        for (at, size, out, deep) in self.leaves:
            tone = self.dice.random()
            if cell is None: # The rosier sprays are farther out, and violet ones lie deeper.
                pick = min(3, int(4 * (0.75 * tone + 0.55 * (1 - deep))))
                u0, v0 = (pick % 2) * 0.5, (pick // 2) * 0.5
            for k in range(cards):
                a = self.dice.uniform(0, 2 * np.pi)
                tip = self.dice.uniform(0.15, 0.5) if k == 0 else self.dice.uniform(0.9, 1.35)
                n = np.array([np.cos(a) * np.sin(tip), np.cos(tip), np.sin(a) * np.sin(tip)]) if k == 0 else np.array([np.cos(a), 0.25, np.sin(a)])
                n = n * (1 - flat) + np.array([0, 1, 0]) * flat
                n /= np.linalg.norm(n)
                x = np.cross(n, [0.2, 0.1, 1.0])
                x /= np.linalg.norm(x)
                y = np.cross(x, n)
                y = y if y[1] >= 0 else -y
                x = np.cross(y, n)
                base = sum(len(p) for p in points)
                corner = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                points.append(np.array([at + (x * i + y * j) * size / 2 for i, j in corner]))
                shade = out * 0.75 + np.array([0, 0.45, 0]) + n * 0.15
                normals.append(np.tile(shade / np.linalg.norm(shade), (4, 1)))
                uv.append(np.array([(u0 + 0.004 + (i + 1) / 2 * 0.492, v0 + 0.004 + (1 - j) / 2 * 0.492) for i, j in corner]))
                color.append(np.tile([deep, np.clip(at[1] / 12, 0, 1), tone, 1], (4, 1)))
                faces.append(np.array([[0, 1, 2], [0, 2, 3]]) + base)
        return [np.concatenate(c) for c in (points, normals, uv, color, faces)]

    def timber(self, top):
        points, normals, uv, color, faces, base = [], [], [], [], [], 0
        for p, n, t, f in self.wood:
            points.append(p)
            normals.append(n)
            uv.append(t)
            c = np.ones((len(p), 4))
            c[:, 0] = np.clip(1.0 - 0.5 * np.clip((p[:, 1] - top * 0.6) / top, 0, 1) - 0.35 * np.exp(-p[:, 1] / 0.35), 0.25, 1)
            c[:, 1] = np.clip(p[:, 1] / 12, 0, 1) * 0.5
            color.append(c)
            faces.append(f + base)
            base += len(p)
        return [np.concatenate(c) for c in (points, normals, uv, color, faces)]


def roots(t, r, count=6, long=1.3):
    for i in range(count):
        a = 2 * np.pi * (i + t.dice.uniform(-0.3, 0.3)) / count
        o = np.array([np.cos(a), 0, np.sin(a)])
        t.wood.append(tube([o * r * 0.55 + [0, r * 1.7, 0], o * r * 1.15 + [0, r * 0.6, 0], o * r * 2.0 + [0, 0.05, 0], o * r * (2 + long) + [0, -0.18, 0]], [r * 0.38, r * 0.40, r * 0.30, r * 0.1], 6, 0.6))


def pine(seed, high, wide):
    """An umbrella pine: a bare trunk, and a crown like a cloud with a flat foot."""
    t = Tree(seed)
    lean = t.dice.normal(0, 0.09, 2)
    fork = high * 0.68
    path, way = t.bough([0, -0.2, 0], [lean[0], 1, lean[1]], fork, 0.36, 0.23, 11, 7, 0.1, 0.045, 2.0)
    roots(t, 0.33, 5)
    top = path[-1]
    limbs = 8
    ends = []
    for i in range(limbs):
        a = 2 * np.pi * (i + t.dice.uniform(-0.25, 0.25)) / limbs
        out = wide * t.dice.uniform(0.55, 0.9)
        o = np.array([np.cos(a), 0, np.sin(a)])
        limb, w = t.bough(top - way * t.dice.uniform(0, 1.3), o * out + [0, high * 0.24, 0], np.hypot(out, high * 0.24), 0.13, 0.05, 6, 5, -0.1, 0.10)
        ends.append(limb[-1])
        for k in range(3):
            j = 2 + k
            b = a + t.dice.uniform(-1.0, 1.0)
            twig, _ = t.bough(limb[j], [np.cos(b), 0.55, np.sin(b)], wide * 0.38, 0.05, 0.02, 4, 3, 0.2, 0.12)
            ends.append(twig[-1])
    middle = np.array([top[0], high * 0.93, top[2]])
    for i in range(118):
        r = np.sqrt(t.dice.uniform(0, 1))
        a = t.dice.uniform(0, 2 * np.pi)
        lump = 0.18 * np.sin(a * 3 + seed) + 0.12 * np.sin(a * 5 + seed * 2)
        x, z = np.cos(a) * r * wide * (1 + lump), np.sin(a) * r * wide * (1 + lump)
        dome = high * 0.17 * (1 - r ** 2.2)
        up = t.dice.uniform(0, 1) ** 0.6
        at = middle + [x, -0.35 + dome * up + 0.25 * np.sin(x * 1.7) * np.cos(z * 1.6), z]
        t.leaves.append((at, t.dice.uniform(1.35, 1.95), np.array([x / wide, 0.35 + 0.5 * up, z / wide]), 0.34 + 0.66 * up * (0.65 + 0.35 * r)))
    return t, 2


def oak(seed, high, wide, cell=0, sprays=230, girth=0.5):
    """A broad old tree."""
    t = Tree(seed)
    fork = high * 0.28
    path, way = t.bough([0, -0.2, 0], [t.dice.normal(0, 0.08), 1, t.dice.normal(0, 0.08)], fork, girth, girth * 0.78, 12, 5, 0, 0.07, 2.4)
    roots(t, girth * 0.9, 7)
    centre = np.array([path[-1][0], high * 0.63, path[-1][2]])
    for i in range(6):
        a = 2 * np.pi * (i + t.dice.uniform(-0.25, 0.25)) / 6
        up = t.dice.uniform(0.4, 1.3)
        limb, w = t.bough(path[-1] - [0, 0.2 * girth * i / 3, 0], [np.cos(a), up, np.sin(a)], wide * 0.85, girth * 0.42, girth * 0.12, 7, 6, 0.25, 0.17, 1.4)
        for k in range(4):
            b = a + t.dice.uniform(-1.3, 1.3)
            t.bough(limb[2 + k % 4], [np.cos(b), t.dice.uniform(0.2, 1.0), np.sin(b)], wide * 0.45, girth * 0.15, 0.02, 5, 4, 0.2, 0.18)
    for i in range(sprays):
        w = t.dice.normal(0, 1, 3)
        w /= np.linalg.norm(w)
        w[1] = w[1] if w[1] > -0.45 else -w[1] * 0.6
        a = np.arctan2(w[2], w[0])
        r = t.dice.uniform(0.45, 1.0) ** 0.55 * (1 + 0.14 * np.sin(a * 4 + seed) + 0.12 * np.sin(w[1] * 7 + a * 2))
        at = centre + w * r * [wide, high * 0.37, wide]
        t.leaves.append((at, t.dice.uniform(1.25, 1.85) * (0.75 + wide / 20), w, np.clip(0.18 + 0.82 * r ** 2 * (0.72 + 0.28 * w[1]), 0, 1)))
    return t, cell


def bush(seed, cell):
    t = Tree(seed)
    for i in range(5):
        a = i * 1.26
        t.bough([0, -0.1, 0], [np.cos(a) * 0.6, 1, np.sin(a) * 0.6], 1.0, 0.03, 0.01, 4, 3)
    for i in range(30):
        w = t.dice.normal(0, 1, 3)
        w /= np.linalg.norm(w)
        w[1] = abs(w[1])
        r = t.dice.uniform(0.5, 1)
        t.leaves.append((w * r * [1.15, 1.15, 1.15] + [0, 0.12, 0], t.dice.uniform(0.6, 0.95), w, 0.25 + 0.75 * r * (0.4 + 0.6 * w[1])))
    return t, cell


def bare(seed=32):
    """The tree of the thirty-second canto. Its boughs spread wider the higher they are, and nothing grows on them
    until the car is touched. Its blossom has a picture of its own, with four sprays."""
    t, lot = Tree(seed), np.random.default_rng(seed + 1)
    path, way = t.bough([0, -0.3, 0], [0.03, 1, 0.02], 13.5, 0.62, 0.20, 14, 12, 0, 0.035, 2.6)
    roots(t, 0.62, 9, 1.8)
    for ring in range(6):
        y = 2 + ring * 1.95
        node = path[min(int(y / 13.5 * 12) + 1, 12)]
        reach = 2.2 + ring * 1.12
        count = 5 + ring % 2
        for i in range(count):
            a = 2 * np.pi * (i + ring * 0.37 + t.dice.uniform(-0.15, 0.15)) / count
            limb, w = t.bough(node, [np.cos(a), 0.45, np.sin(a)], reach, 0.21 - ring * 0.016, 0.055, 7, 6, 0.35, 0.10, 1.2)
            for k in range(5):
                j = 2 + k
                b = a + (-1) ** k * t.dice.uniform(0.4, 1.0)
                twig, _ = t.bough(limb[min(j, 6)], [np.cos(b), 0.5, np.sin(b)], reach * 0.45, 0.05, 0.018, 5, 4, 0.3, 0.14)
                for m in range(3):
                    c = b + t.dice.uniform(-1.1, 1.1)
                    end, _ = t.bough(twig[2 + m], [np.cos(c), t.dice.uniform(0.2, 1.0), np.sin(c)], reach * 0.22, 0.016, 0.006, 3, 3, 0.2, 0.2)
                    out = np.array([np.cos(c), 0.5, np.sin(c)])
                    if t.dice.random() < 0.8:
                        t.dice.random(2) # The boughs keep the shape that they had when these were drawn.
                    t.leaves.append((end[-1], lot.uniform(0.62, 1.0), out, 0.78 + 0.22 * lot.random()))
                    t.leaves.append((end[1] + lot.normal(0, 0.06, 3), lot.uniform(0.5, 0.8), out, 0.6 + 0.3 * lot.random()))
                t.dice.random()
                w = np.array([np.cos(b), 0.6, np.sin(b)])
                t.leaves.append((twig[-1], lot.uniform(0.7, 1.05), w, 0.95))
                for m in (1, 2, 3): # Close along the wood, as on a Judas tree, so the boughs show as they run.
                    t.leaves.append((twig[m] + lot.normal(0, 0.05, 3), lot.uniform(0.45, 0.75), w + lot.normal(0, 0.4, 3), 0.45 + 0.13 * m))
            for m in (3, 4, 5, 6):
                t.leaves.append((limb[m] + lot.normal(0, 0.06, 3), lot.uniform(0.45, 0.7), lot.normal(0, 1, 3) + [0, 0.6, 0], 0.35 + 0.08 * m))
    for m in range(4):
        t.leaves.append((path[12] + lot.normal(0, 0.35, 3), 1.0, np.array([0, 1.0, 0]), 0.95))
    return t, None


def write_models(name, parts):
    """Like rock.write, with places on a picture."""
    blob, views, accessors, nodes, meshes = b"", [], [], [], []

    def add(data, kind, component, target, normalized=False):
        nonlocal blob
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind, **({"normalized": True} if normalized else {})})
        blob += raw
        return len(accessors) - 1

    for id_, v, n, t, c, f in parts:
        v = v.astype("<f4")
        attributes = {"POSITION": add(v, "VEC3", 5126, 34962)}
        accessors[-1].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        attributes["NORMAL"] = add(n.astype("<f4"), "VEC3", 5126, 34962)
        attributes["TEXCOORD_0"] = add(t.astype("<f4"), "VEC2", 5126, 34962)
        attributes["COLOR_0"] = add(np.round(np.clip(c, 0, 1) * 65535).astype("<u2"), "VEC4", 5123, 34962, True)
        nodes.append({"mesh": len(meshes), "name": id_})
        meshes.append({"name": id_, "primitives": [{"attributes": attributes, "indices": add(f.astype("<u4").reshape(-1), "SCALAR", 5125, 34963), "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
                       "materials": [{"name": "tree", "doubleSided": True}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path = ROOT / "art/models/finale_rock" / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


KINDS = {"pine_a": lambda: pine(5, 11.5, 4.9), "pine_b": lambda: pine(9, 9.4, 4.2), "oak_a": lambda: oak(3, 10.5, 5.2), "oak_b": lambda: oak(8, 8.6, 4.4),
         "laurel": lambda: oak(12, 5.2, 2.1, 1, 95, 0.15), "bush_a": lambda: bush(21, 1), "bush_b": lambda: bush(22, 0), "bare": bare}


def far_version(t, cell):
    """Fewer and larger sprays, and only the thick wood."""
    f = Tree(1)
    f.wood = t.wood[:1] + sorted(t.wood[1:], key=lambda w: -np.ptp(w[0], axis=0).max())[:5]
    f.leaves = [(at, size * 1.75, out, deep) for at, size, out, deep in t.leaves[::3]]
    return f


def grow():
    parts, made = [], {}
    for name, how in KINDS.items():
        t, cell = how()
        made[name] = t
        top = max(l[0][1] for l in t.leaves)
        parts.append((name + "_wood", *t.timber(top)))
        parts.append((name + "_leaf", *t.crown(cell, 2)))
        if name not in ("bare", "bush_a", "bush_b"):
            f = far_version(t, cell)
            parts.append((name + "_farwood", *f.timber(top)))
            parts.append((name + "_farleaf", *f.crown(cell, 2)))
        print(name, [(p[0].split("_")[-1], len(p[5])) for p in parts if p[0].startswith(name)])
    write_models("p86_trees", parts)
    return made


def way_from(points, x, z):
    return land.along(points, np.column_stack([x, np.zeros(len(x)), z]))[0]


WAY = land.smooth(land.WAY)


def room(x, z):
    """How far a place is from everything that must stay free. Negative is in the way."""
    x, z = np.atleast_1d(x).astype(float), np.atleast_1d(z).astype(float)
    free = way_from(WAY, x, z) - 1.6
    free = np.minimum(free, way_from(land.LETHE_LINE, x, z) - 2.3)
    free = np.minimum(free, way_from(land.EUNOE_LINE, x, z) - 2.3)
    glade = np.maximum(np.maximum(56.5 - x, x - 110), np.maximum(-7.2 - z, z - 12.5))
    free = np.minimum(free, glade)
    # The view east stays open, over the rim and into the sun.
    free = np.minimum(free, np.maximum(np.maximum(104 - x, 0), np.abs(z - 1.5) - 9.5 - 0.10 * np.maximum(x - 104, 0)))
    free = np.minimum(free, np.maximum(np.abs(z - 1.2) - 2.6, np.maximum(33 - x, x - 60)))
    for sx, sz, _, size in land.SPOTS.values():
        free = np.minimum(free, np.hypot(x - sx, z - sz) - size)
    inside = -land.outline(np.column_stack([x, np.zeros(len(x)), z]), True)
    return free, inside


def plant():
    """Which tree stands where: kind, x, z, turn, size."""
    dice = np.random.default_rng(861)
    placed, xs = [], np.zeros((0, 2))
    sizes = {"pine_a": 3.9, "pine_b": 3.5, "oak_a": 4.6, "oak_b": 4.0, "laurel": 1.9, "bush_a": 1.1, "bush_b": 1.1}

    def stand(kind, x, z, size=None):
        nonlocal xs
        placed.append((kind, round(float(x), 2), round(float(z), 2), round(dice.uniform(0, 6.28), 3), round(size or dice.uniform(0.88, 1.15), 3)))
        xs = np.vstack([xs, [x, z]])

    # First those that frame what the player sees from the stair and along the stream.
    for kind, x, z, size in [("pine_a", 41.5, -5.4, 1.15), ("oak_a", 43.0, 8.8, 1.1), ("pine_b", 47.4, -8.5, 1.1), ("pine_a", 55.5, -9.6, 1.2), ("pine_a", 57.5, 24.6, 1.15), ("pine_b", 66.0, 22.8, 1.05), ("oak_a", 63.5, -12.5, 1.15), ("pine_a", 74.5, -10.8, 1.2),
                             ("oak_a", 79.5, 25.2, 1.2), ("pine_a", 86.5, -11.5, 1.1), ("pine_b", 91.0, 23.4, 1.1), ("oak_b", 97.5, -13.0, 1.1), ("pine_a", 104.5, 24.6, 1.15), ("pine_a", 106.0, -14.5, 1.1), ("pine_b", 117.0, 24.0, 1.0), ("pine_b", 117.5, -14.5, 1.0)]:
        stand(kind, x, z, size)
    for kind, count, gap in (("oak", 17, 7.5), ("pine", 52, 5.0), ("laurel", 44, 3.0), ("bush", 120, 1.7)):
        done = 0
        xx, zz = dice.uniform(34, 128, 6000), dice.uniform(-44, 38, 6000)
        for x, z, free, inside in zip(xx, zz, *room(xx, zz)):
            if done == count:
                break
            name = kind + ("_a" if dice.random() < 0.55 else "_b") if kind != "laurel" else kind
            need = {"pine": 2.2, "oak": 3.4, "laurel": 1.4, "bush": 0.5}[kind]
            if free < need or inside < 1.6 or (len(xs) and np.linalg.norm(xs - [x, z], axis=1).min() < gap):
                continue
            stand(name, x, z)
            done += 1
        print(kind, done)
    # What stood where the edge has broken away since is gone.
    left = -land.outline(np.array([[t[1], 0, t[2]] for t in placed]))
    return [t for t, inside in zip(placed, left) if inside > (0.7 if "bush" in t[0] else 1.8)]


@numba.njit(cache=True)
def splat(page, px, pz, ax, az, long, wide, dark):
    n = page.shape[0]
    for i in range(len(px)):
        reach = int(long[i] + 2)
        for y in range(max(0, int(pz[i]) - reach), min(n, int(pz[i]) + reach + 1)):
            for x in range(max(0, int(px[i]) - reach), min(n, int(px[i]) + reach + 1)):
                dx, dy = x - px[i], y - pz[i]
                a, b = (dx * ax + dy * az) / long[i], (dy * ax - dx * az) / wide[i]
                r = a * a + b * b
                if r < 1:
                    page[y, x] *= 1 - dark[i] * (1 - r) ** 0.6


def shades(made, placed):
    """The sun's light on the ground, and the open sky over it."""
    k = DOTS / SIZE
    sun = np.ones((DOTS, DOTS))
    sky = np.zeros((DOTS, DOTS))
    flat = land.SUN[[0, 2]] / np.hypot(*land.SUN[[0, 2]])
    low = np.hypot(*land.SUN[[0, 2]]) / land.SUN[1]
    px, pz, long, wide, dark = [], [], [], [], []
    for kind, x, z, turn, size in placed:
        t = made[kind]
        c, s = np.cos(turn), np.sin(turn)
        # Leaves.
        at = np.array([l[0] for l in t.leaves]) * size
        big = np.array([l[1] for l in t.leaves]) * size
        lx, lz = x + at[:, 0] * c + at[:, 2] * s, z - at[:, 0] * s + at[:, 2] * c
        px.append(lx - flat[0] * low * at[:, 1])
        pz.append(lz - flat[1] * low * at[:, 1])
        long.append(big * 0.42 * 2.1)
        wide.append(big * 0.42 * 0.8)
        dark.append(np.full(len(at), 0.40 if "pine" in kind else 0.55))
        for a, b, r in zip(lx, lz, big * 0.6):
            i, j = int((a - WEST) * k), int((b - NORTH) * k)
            if 0 <= i < DOTS and 0 <= j < DOTS:
                sky[j, i] += r * r
        # The trunk, as a row of dots close together.
        if "bush" not in kind:
            up = np.arange(0, {"pine": 7.4, "oak_": 3.4, "laur": 1.6}[kind[:4]] * size, 0.12)
            r = {"pine": 0.27, "oak_": 0.44, "laur": 0.13}[kind[:4]] * size
            px.append(x - flat[0] * low * up)
            pz.append(z - flat[1] * low * up)
            long.append(np.full(len(up), 0.5 + r))
            wide.append(np.full(len(up), r) * (1 + 0.02 * up))
            dark.append(np.full(len(up), 0.55))
    people = [(x, z, 1.8, 0.27) for x, z, *_ in land.ELDERS] + [(x, z, 1.8, 0.27) for x, z in land.LAST] + [(x, z, 4.6, 0.07) for x, z in land.CANDLES] + [(land.SPOTS["matelda"][0], land.SPOTS["matelda"][1], 1.7, 0.3)]
    people += [(mx + np.cos(a) * r, mz + np.sin(a) * r, 1.7, 0.25) for mx, mz, r, n in land.ROUND for a in np.arange(n) * 2 * np.pi / n]
    people += [(x + dx, z, 1.5, 0.4) for x, z in land.BEASTS.values() for dx in (-0.5, 0, 0.5)] + [(land.SPOTS["griffin"][0] + dx, 3.0, 2.0, 0.5) for dx in (-0.8, 0, 0.8)] + [(95 + dx, 3.0 + dz, 1.7, 0.5) for dx in (-0.6, 0.6) for dz in (-0.6, 0.6)]
    people += [(land.SPOTS["tree"][0], land.SPOTS["tree"][1], 13, 0.45)]
    for x, z, high, r in people:
        up = np.arange(0, high, 0.1)
        px.append(x - flat[0] * low * up)
        pz.append(z - flat[1] * low * up)
        long.append(np.full(len(up), 0.4 + r))
        wide.append(np.full(len(up), r) * np.where(up > high * 0.82, 0.55, 1.0))
        dark.append(np.full(len(up), 0.6))
    px, pz, long, wide, dark = [np.concatenate(c) for c in (px, pz, long, wide, dark)]
    splat(sun, (px - WEST) * k, (pz - NORTH) * k, flat[0], flat[1], long * k, np.maximum(wide * k, 1.2), dark)
    around = np.clip(1 - gaussian_filter(sky, 1.7 * k) * 2 * np.pi * 0.42 * 1.0, 0, 1)
    for x, z, high, r in people:
        a, b, w = int((x - WEST) * k), int((z - NORTH) * k), int((r + 0.6) * k) + 2
        yy, xx = np.mgrid[max(b - w, 0):b + w, max(a - w, 0):a + w]
        around[max(b - w, 0):b + w, max(a - w, 0):a + w] *= 1 - 0.55 * np.exp(-(((xx - a) ** 2 + (yy - b) ** 2) / (r * k * 1.25) ** 2))
    return sun, around


def scatter(sun, around, dice):
    """Tufts and flowers: for each kind, x, y, z, turn, size and tone."""
    k = DOTS / SIZE

    def spots(count, thin):
        x, z = dice.uniform(33.5, 130, count), dice.uniform(-46, 41, count)
        p = np.column_stack([x, np.zeros(count), z])
        inside = -land.outline(p)
        water = np.minimum(way_from(land.LETHE_LINE, x, z), way_from(land.EUNOE_LINE, x, z))
        way = np.minimum(way_from(WAY, x, z), way_from(land.ACROSS_THERE, x, z) + 0.35)
        ok = (inside > np.where(x > 112, 0.12, 0.5)) & ((np.hypot(x - 124, z + 1) > 4.85) | (x > 127.3)) & (water > 1.18) & (np.hypot(x - 35, z - 1.6) > 1.7) & (np.hypot(x - 112.5, z - 11.5) > 1.9)
        ok &= dice.random(count) < thin(x, z, way, water, p)
        x, z = x[ok], z[ok]
        return x, land.ground(p[ok]), z

    lump = lambda p, w, s: noise(p, w, s, 2)
    grass = spots(62000, lambda x, z, way, water, p: np.clip((way - 0.62) / 0.7, 0, 1) * (0.8 + 0.3 * lump(p, 7, 5)) * np.where((x > 57) & (x < 108) & (z > -7) & (z < 12.5), 0.95, 1.0))
    result = {"grass": grass}
    # Flowers grow in drifts, each kind in its own, and thickest by the water and along the way.
    for i, (name, seed, count) in enumerate([("poppy", 1, 5200), ("gentian", 2, 6200), ("daisy", 3, 7600), ("lily", 4, 3000), ("may", 5, 5200), ("dandelion", 6, 2600), ("celandine", 7, 4600), ("gazania", 8, 1900)]):
        # At the brink they stand as thick as they can.
        brink = lambda p: np.exp(-(np.maximum(-land.outline(p) - 1.5, 0) / 3.0) ** 2) * (p[:, 0] > 108)
        result[name] = spots(count * 2, lambda x, z, way, water, p: np.clip((way - 0.55) / 0.5, 0, 1) * np.clip(1.1 * brink(p) * (lump(p, 4.5, 60 + seed) > -0.12) + lump(p, 6.5, 40 + seed) * 2.2 + 0.18 + 0.5 * np.exp(-((way - 1.4) / 1.5) ** 2) + 0.4 * np.exp(-((water - 2.0) / 1.0) ** 2) * (name in ("lily", "gentian", "may")), 0, 1))
    return result


HEADS = ["poppy", "gentian", "daisy", "lily", "may", "dandelion", "celandine", "gazania"] # As on flowers.png.
HEIGHTS = [0.44, 0.24, 0.30, 0.56, 0.34, 0.27, 0.15, 0.30]
HEAD_SIZES = [0.105, 0.085, 0.075, 0.150, 0.10, 0.072, 0.065, 0.100]


def buffers(result, dice):
    """Ready for MultiMesh: patches of the ground, each with its plants round its middle. The last four
    numbers of a flower are its kind, height, size and tone, and of grass only the tone."""
    floats, index, start = [], [], 0
    kinds = [("grass", [("grass", -1)]), ("flowers", [(name, i) for i, name in enumerate(HEADS)])]
    for kind, members in kinds:
        x, y, z, own = [], [], [], []
        for name, i in members:
            mx, my, mz = result[name]
            n = len(mx)
            x.append(mx), y.append(my), z.append(mz)
            own.append(np.column_stack([np.full(n, max(i, 0)), HEIGHTS[i] * dice.uniform(0.75, 1.25, n) if i >= 0 else np.zeros(n), HEAD_SIZES[i] * dice.uniform(0.85, 1.2, n) if i >= 0 else np.zeros(n), dice.random(n)]))
        x, y, z, own = np.concatenate(x), np.concatenate(y), np.concatenate(z), np.concatenate(own)
        patch = np.floor(np.column_stack([x, z]) / PATCH).astype(int)
        for spot in np.unique(patch, axis=0):
            mine = (patch == spot).all(1)
            middle = (spot + 0.5) * PATCH
            n = mine.sum()
            turn, size = dice.uniform(0, 2 * np.pi, n), dice.uniform(0.75, 1.3, n)
            tall = size * dice.uniform(0.85, 1.2, n)
            if kind == "flowers":
                size = tall = np.ones(n)
            c, s = np.cos(turn) * size, np.sin(turn) * size
            rows = np.column_stack([c, np.zeros(n), s, x[mine] - middle[0], np.zeros(n), tall, np.zeros(n), y[mine] - land.TOP - 0.03, -s, np.zeros(n), c, z[mine] - middle[1], own[mine]])
            rows = rows[dice.permutation(n)] # So that any part of them is spread evenly.
            floats.append(rows.astype("<f4"))
            index.append([kind, round(float(middle[0]), 2), round(float(middle[1]), 2), int(n), int(start)])
            start += n
    return np.concatenate(floats).round(4), index


if __name__ == "__main__":
    made = grow()
    if "trees" in sys.argv[1:]:
        sys.exit()
    dice = np.random.default_rng(28)
    placed = plant()
    sun, around = shades(made, placed)
    yy, xx = np.mgrid[0:DOTS, 0:DOTS]
    x, z = WEST + (xx.ravel() + 0.5) * SIZE / DOTS, NORTH + (yy.ravel() + 0.5) * SIZE / DOTS
    worn = np.exp(-(way_from(WAY, x, z) / 0.75) ** 2) + 0.6 * np.exp(-(way_from(land.ACROSS_THERE, x, z) / 0.6) ** 2)
    page = np.stack([sun, np.clip(worn, 0, 1).reshape(DOTS, DOTS), around], -1)
    Image.fromarray((page * 255).astype(np.uint8)).save(ROOT / "art/textures/p86_leaves/ground.png")
    print("in the sun", round(sun[200:800, 100:900].mean(), 2), "open", round(around[200:800, 100:900].mean(), 2))
    floats, index = buffers(scatter(sun, around, dice), dice)
    (ROOT / "data/finale/p86_plants.gz").write_bytes(gzip.compress(floats.tobytes(), 6, mtime=0))
    cx, cz = np.meshgrid(np.arange(33, 134), np.arange(-50, 46))
    grid = land.ground(np.column_stack([cx.ravel(), np.zeros(cx.size), cz.ravel()]).astype(float)).round(2)
    rim = -land.outline(np.column_stack([cx.ravel(), np.zeros(cx.size), cz.ravel()]).astype(float))
    grid = np.where(rim > 0.8, grid, -1)
    high = land.ground(np.array([[t[1], 0, t[2]] for t in placed]))
    stream = lambda line: [[round(float(a), 2), round(float(b), 2)] for a, b in line[::2]]
    made = {"jets": land.JETS, "trees": [[*t, round(float(h), 2)] for t, h in zip(placed, high)], "patches": index, "ground": {"west": 33, "north": -50, "wide": 101, "heights": grid.tolist()},
            "lethe": stream(land.LETHE_LINE), "eunoe": stream(land.EUNOE_LINE), "water": land.WATER, "steps": land.STEPS, "spots": land.SPOTS, "candles": land.CANDLES, "elders": land.ELDERS, "beasts": land.BEASTS, "rounds": land.ROUND, "last": land.LAST}
    (ROOT / "data/finale/p86.json").write_text(json.dumps(made, separators=(",", ":"), default=float).replace('],"', '],\n"') + "\n")
    print(len(floats), "plants in", len(index), "patches,", len(placed), "trees")
