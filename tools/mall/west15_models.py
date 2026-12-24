#!/usr/bin/env python3
"""Makes the mannequins, clothes, shoes and hats of Marlowe's and The Other Shoe.

  tools/mall/west15_models.py            Everything
  tools/mall/west15_models.py shoe       Only files whose names have "shoe" in them

Each thing is a distance field turned into a smooth mesh, written as a small .glb in
art/models/mall_west15/. Needs numpy, scikit-image and fast-simplification.
"""
import json
import struct
import sys
from pathlib import Path

import fast_simplification
import numpy as np
from skimage.measure import marching_cubes

OUT = Path(__file__).resolve().parents[2] / "art/models/mall_west15"
V = lambda *a: np.array(a, float)


# Distance fields. Each takes points as an array of [x, y, z].

def ball(at, size):
    at, size = V(*at), V(*size)
    def f(p):
        q = p - at
        a = np.linalg.norm(q / size, axis=-1)
        b = np.linalg.norm(q / size ** 2, axis=-1)
        return a * (a - 1) / np.maximum(b, 1e-9)
    return f


def limb(a, b, ra, rb, flat=None):
    """A bar from a to b whose thickness changes. `flat` squeezes an axis."""
    a, b = V(*a), V(*b)
    ab = b - a
    def f(p):
        t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
        q = p - a - t[..., None] * ab
        if flat is not None:
            q = q / V(*flat)
        return np.linalg.norm(q, axis=-1) - (ra + (rb - ra) * t)
    return f


def block(at, size, r=0.01):
    at, half = V(*at), V(*size) / 2 - r
    def f(p):
        q = np.abs(p - at) - half
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    return f


def hoop(at, big, small, squash=(1, 1, 1), tilt=0.0):
    at = V(*at)
    def f(p):
        q = (p - at) / V(*squash)
        c, s = np.cos(tilt), np.sin(tilt)
        y, z = q[..., 1] * c - q[..., 2] * s, q[..., 1] * s + q[..., 2] * c
        return np.hypot(np.hypot(q[..., 0], z) - big, y) - small
    return f


def melt(k, *fields):
    """Joins fields with a soft seam k wide."""
    def f(p):
        d = fields[0](p)
        for g in fields[1:]:
            e = g(p)
            h = np.maximum(k - np.abs(d - e), 0) / k
            d = np.minimum(d, e) - h * h * k / 4
        return d
    return f


def join(*fields): return lambda p: np.min([g(p) for g in fields], axis=0)
def cut(a, *fields): return lambda p: np.max([a(p)] + [-g(p) for g in fields], axis=0)
def both(*fields): return lambda p: np.max([g(p) for g in fields], axis=0)
def grow(a, r): return lambda p: a(p) - (r(p) if callable(r) else r)
def above(y): return lambda p: y - p[..., 1]
def below(y): return lambda p: p[..., 1] - y
def shift(a, by): return lambda p: a(p - V(*by))


def turned(a, degrees, axis=1):
    c, s = np.cos(np.radians(degrees)), np.sin(np.radians(degrees))
    i, j = [(1, 2), (2, 0), (0, 1)][axis]
    def f(p):
        q = p.copy()
        q[..., i] = p[..., i] * c + p[..., j] * s
        q[..., j] = -p[..., i] * s + p[..., j] * c
        return a(q)
    return f


# Meshes: (points, normals, triangles, colors, material).

GLOSS, CLOTH, LEATHER, RUBBER, METAL = (0.22, 0), (0.9, 0), (0.42, 0), (0.3, 0), (0.28, 0.9)


def rgb(color):
    c = np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)]) / 255
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def solid(field, low, high, step, color, look=CLOTH, triangles=2000):
    low, high = V(*low) - 2 * step, V(*high) + 2 * step
    count = np.ceil((high - low) / step).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * step for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    values = np.stack([field(slab) for slab in grid]).astype(np.float32)
    points, faces, _, _ = marching_cubes(values, 0.0, spacing=(step,) * 3)
    points = points + low
    if len(faces) > triangles:
        points, faces = fast_simplification.simplify(points.astype(np.float32), faces.astype(np.int32), 1 - triangles / len(faces))
    return dress(field, points, faces, color, look, step)


def dress(field, points, faces, color, look, step=0.01):
    points = np.asarray(points, float)
    e = step * 0.4
    normals = np.stack([field(points + d) - field(points - d) for d in np.eye(3) * e], -1)
    normals /= np.linalg.norm(normals, axis=-1, keepdims=True) + 1e-12
    tri = points[faces]
    face = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    if (face * normals[faces].mean(1)).sum() < 0:
        faces = faces[:, [0, 2, 1]]
    colors = np.array([rgb(c) for c in color(points)]) if callable(color) else np.tile(rgb(color), (len(points), 1))
    return points, normals, np.asarray(faces), colors, look


def moved(mesh, at=(0, 0, 0), yaw=0.0, scale=1.0, roll=0.0, color=None):
    p, n, f, c, look = mesh
    a, b = np.radians(yaw), np.radians(roll)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]) @ np.array([[np.cos(b), -np.sin(b), 0], [np.sin(b), np.cos(b), 0], [0, 0, 1]])
    return p * scale @ turn.T + V(*at), n @ turn.T, f, c if color is None else np.tile(rgb(color), (len(p), 1)), look


def write(name, meshes, baked=False):
    """One .glb, with a surface for each material."""
    OUT.mkdir(parents=True, exist_ok=True)
    looks = {}
    for mesh in meshes:
        looks.setdefault(mesh[4], []).append(mesh)
    data, views, accessors, prims, materials = b"", [], [], [], []
    def add(array, kind, code, target, **more):
        nonlocal data
        data += b"\0" * (-len(data) % 4)
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": array.nbytes, "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": code, "count": len(array), "type": kind, **more})
        data += array.tobytes()
        return len(accessors) - 1
    total = 0
    for (rough, metal), group in looks.items():
        first, points, normals, faces, colors = 0, [], [], [], []
        for p, n, f, c, _ in group:
            points.append(p); normals.append(n); faces.append(f + first); colors.append(c)
            first += len(p)
        p = np.concatenate(points).astype("<f4")
        c = np.concatenate([np.concatenate(colors), np.ones((len(p), 1))], 1)
        f = np.concatenate(faces).ravel()
        total += len(f) // 3
        small = len(p) < 65536
        prims.append({"attributes": {
            "POSITION": add(p, "VEC3", 5126, 34962, min=p.min(0).tolist(), max=p.max(0).tolist()),
            "NORMAL": add(np.concatenate(normals).astype("<f4"), "VEC3", 5126, 34962),
            "COLOR_0": add((c * 65535).round().astype("<u2"), "VEC4", 5123, 34962, normalized=True)},
            "indices": add(f.astype("<u2" if small else "<u4"), "SCALAR", 5123 if small else 5125, 34963), "material": len(materials)})
        materials.append({"name": f"{name}_{len(materials)}", "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "roughnessFactor": rough, "metallicFactor": metal}})
    data += b"\0" * (-len(data) % 4)
    title = "".join(w.title() for w in name.split("_"))
    head = json.dumps({"asset": {"version": "2.0", "generator": "tools/mall/west15_models.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"name": title, "mesh": 0}], "meshes": [{"name": title, "primitives": prims}], "materials": materials,
        "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}]}, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    (OUT / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(data)) + struct.pack("<I4s", len(head), b"JSON") + head
                                      + struct.pack("<I4s", len(data), b"BIN\0") + data)
    settings = OUT / f"{name}.glb.import"
    if not settings.exists(): # Things that never move take a lightmap.
        settings.write_text('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\n'
                            f'meshes/light_baking={2 if baked else 3}\nmeshes/lightmap_texel_size=0.1\nimport_script/path="res://tools/mall/painted_import.gd"\n')
    print(f"{name:28} {total:6} triangles {len(data) // 1024:5} KB")


# Mannequins. They stand on the ground facing +Z.

SKIN = "#e9e2d6"
SOLES = (0.24, 0) # Shoes the game paints another color.
HEADS = {} # Where a hat goes on each, and which way the head is turned.


class Body:
    """`arms` and `legs` are [left, right], each [elbow, wrist] or [knee, ankle] from the shoulder or hip.
    The left hand is on +X."""

    def __init__(self, arms, legs, man=False, look=0.0, lean=0.0, hips=0.95):
        long = hips / 0.95 if hips > 0.8 else 1.0
        s = 1.0 if not man else 1.09
        self.man, self.look, up = man, look, hips
        self.up = up
        wide = 0.158 if not man else 0.195
        self.chest = V(lean * 0.6, up + 0.37 * s, 0.0)
        self.neck = V(lean, up + 0.55 * s, -0.012)
        self.head = V(lean * 1.15, up + 0.715 * s, 0.012)
        self.shoulders = [V(side * wide + lean, up + 0.485 * s, -0.008) for side in (1, -1)]
        self.arms = [[a, a + V(*arm[0]) * s, a + V(*arm[1]) * s] for a, arm in zip(self.shoulders, arms)]
        self.legs = [[V(side * 0.082, up - 0.03, 0), V(side * 0.082, up - 0.03, 0) + V(*leg[0]) * long, V(side * 0.082, up - 0.03, 0) + V(*leg[1]) * long]
                     for side, leg in zip((1, -1), legs)]
        self.waist = V(lean * 0.3, up + 0.17 * s, 0.0)

    def torso(self, more=0.0):
        up, man, c = self.up, self.man, self.chest
        if man:
            parts = [ball((c[0], c[1], c[2]), (0.165, 0.2, 0.108)), ball((c[0] * 0.5, up + 0.19, 0), (0.135, 0.16, 0.095)), ball((0, up + 0.01, -0.006), (0.15, 0.13, 0.108))]
            parts += [limb(self.shoulders[0], self.shoulders[1], 0.058, 0.058)]
            k = 0.09
        else:
            parts = [ball((c[0], c[1] + 0.01, c[2] - 0.004), (0.128, 0.165, 0.088)), ball((c[0] * 0.5, up + 0.18, 0), (0.1, 0.15, 0.078)), ball((0, up + 0.005, -0.012), (0.152, 0.135, 0.108))]
            parts += [ball((c[0] + side * 0.06, c[1] - 0.0, 0.066), (0.052, 0.055, 0.05)) for side in (1, -1)]
            parts += [limb(self.shoulders[0], self.shoulders[1], 0.044, 0.044)]
            k = 0.07
        return grow(melt(k, *parts), more)

    def arm(self, i, more=0.0, to=1.0, wide=1.0):
        a, e, w = self.arms[i]
        r = (0.047, 0.037, 0.026) if not self.man else (0.058, 0.046, 0.031)
        r = [q * wide + more for q in r]
        if to <= 0.5:
            t = to * 2
            return limb(a, a + (e - a) * t, r[0], r[0] + (r[1] - r[0]) * t)
        t = to * 2 - 1
        return melt(0.03, limb(a, e, r[0], r[1]), limb(e, e + (w - e) * t, r[1], r[1] + (r[2] - r[1]) * t))

    def leg(self, i, more=0.0, wide=1.0):
        h, k, a = self.legs[i]
        r = (0.082, 0.052, 0.033) if not self.man else (0.088, 0.058, 0.039)
        r = [q * wide + more for q in r]
        return melt(0.04, limb(h, k, r[0], r[1]), limb(k, a, r[1], r[2]))

    def hand(self, i):
        _, e, w = self.arms[i]
        d = (w - e) / np.linalg.norm(w - e)
        side = V(1, 0, 0) if i == 0 else V(-1, 0, 0)
        palm = w + d * 0.05
        thumb = V(0, 0, 1) if abs(d[2]) < 0.8 else V(0, 1, 0)
        return melt(0.02, limb(w, palm, 0.022, 0.026, (0.72, 1, 1)), limb(palm, palm + d * 0.1 - side * 0.006, 0.025, 0.013, (0.55, 1, 1)),
                    limb(palm - d * 0.02 + thumb * 0.01, palm + d * 0.035 + thumb * 0.04, 0.011, 0.008))

    def foot(self, i, point=0.0):
        a = self.legs[i][2]
        out = V(0.022 if i == 0 else -0.022, 0, 0)
        heel = a + V(0, -0.045, -0.028)
        toe = a + V(0, -0.06, 0.135) + out * 1.4
        return melt(0.035, limb(a + V(0, 0.02, 0), heel, 0.034, 0.03), limb(heel + V(0, -0.004, 0.01), toe, 0.03, 0.023, (1.25, 0.8, 1)))

    def headform(self):
        h, n = self.head, self.neck
        c, s = np.cos(np.radians(self.look)), np.sin(np.radians(self.look))
        face = V(s, 0, c)
        big = 1.0 if not self.man else 1.06
        skull = melt(0.05, ball(h + V(0, 0.022, 0) - face * 0.006, V(0.072, 0.098, 0.088) * big), ball(h + face * 0.022 + V(0, -0.045, 0), V(0.05, 0.062, 0.055) * big))
        nose = limb(h + face * 0.082 + V(0, 0.012, 0), h + face * 0.094 + V(0, -0.02, 0), 0.007, 0.011)
        neck = limb(n + V(0, -0.06, 0), h + V(0, -0.05, -0.008), 0.05 * big, 0.043 * big)
        return melt(0.035, skull, neck, nose)

    def bare(self):
        return melt(0.03, self.torso(), self.headform(), *[self.arm(i) for i in (0, 1)], *[self.hand(i) for i in (0, 1)], *[self.leg(i) for i in (0, 1)], *[self.foot(i) for i in (0, 1)])

    def bounds(self):
        joints = np.array([self.head] + [j for a in self.arms + self.legs for j in a])
        return joints.min(0) - 0.25, joints.max(0) + 0.25


def ripple(size, *waves):
    """Soft folds: (x, y, z) frequencies."""
    def f(p):
        total = 0
        for i, w in enumerate(waves):
            total = total + np.sin(p @ V(*w) + i * 1.7)
        return total * size / len(waves)
    return f


def skirt(body, top, hem, wide_top, wide_hem, pleats=0, deep=0.0, slim=0.75, front=0.0):
    """A cone around both legs, with pleats that deepen toward the hem."""
    knees = (body.legs[0][1] + body.legs[1][1]) / 2
    def f(p):
        t = np.clip((top - p[..., 1]) / (top - hem), -0.2, 1.15)
        cx, cz = knees[0] * t * 0.7, knees[2] * t * 0.7
        x, z = p[..., 0] - cx, (p[..., 2] - cz) / slim
        around = np.arctan2(x, z)
        r = wide_top + (wide_hem - wide_top) * np.clip(t, 0, 1.2) ** 0.85 + deep * np.clip(t, 0, 1) * np.cos(around * pleats)
        d = (np.hypot(x, z) - r) * 0.72
        return np.max([d, p[..., 1] - top, hem - p[..., 1]], axis=0)
    return f


def shoes(body, color, heel=0.0):
    feet = join(*[both(grow(body.foot(i), 0.005), below(body.legs[i][2][1] - 0.012)) for i in (0, 1)])
    return feet


ARMS = {
    "down": [(0.05, -0.275, -0.015), (0.085, -0.525, 0.04)],
    "hip": [(0.17, -0.2, -0.09), (0.055, -0.36, 0.07)],
    "wave": [(0.2, -0.16, 0.08), (0.24, 0.08, 0.16)],
    "point": [(0.12, -0.1, 0.22), (0.13, -0.02, 0.47)],
    "offer": [(0.05, -0.27, 0.06), (0.03, -0.21, 0.31)],
    "chin": [(-0.01, -0.22, 0.16), (-0.12, 0.03, 0.17)],
    "back": [(0.06, -0.26, -0.11), (-0.07, -0.42, -0.14)],
    "swing": [(0.05, -0.26, 0.11), (0.05, -0.44, 0.28)],
    "trail": [(0.06, -0.27, -0.1), (0.1, -0.5, -0.13)],
    "bag": [(0.06, -0.28, 0.02), (0.03, -0.32, 0.26)],
    "lap": [(0.06, -0.26, 0.05), (-0.04, -0.4, 0.25)],
    "up": [(0.17, 0.18, 0.05), (0.08, 0.42, 0.08)],
}
LEGS = {
    "stand": [(0.012, -0.42, 0.012), (0.02, -0.835, -0.01)],
    "ease": [(0.045, -0.41, 0.06), (0.09, -0.825, 0.045)],
    "step": [(0.0, -0.41, 0.13), (0.0, -0.8, 0.17)],
    "push": [(0.0, -0.42, -0.06), (0.0, -0.78, -0.24)],
    "cross": [(-0.05, -0.42, 0.05), (-0.13, -0.83, 0.06)],
    "sit": [(0.03, -0.01, 0.43), (0.04, -0.46, 0.45)],
    "sit_out": [(0.05, 0.01, 0.43), (0.06, -0.38, 0.6)],
}


def pose(left_arm, right_arm, left_leg="stand", right_leg="stand", **k):
    flip = lambda v: tuple((-q[0], q[1], q[2]) for q in v)
    return Body([ARMS[left_arm], flip(ARMS[right_arm])], [LEGS[left_leg], flip(LEGS[right_leg])], **k)


def mannequin(name, body, clothes, skin=SKIN):
    low, high = body.bounds()
    low[1] = 0.0
    meshes = [solid(body.bare(), low, high, 0.0125, skin, GLOSS, 5200)]
    HEADS[name] = [round(float(q), 3) for q in (*(body.head + V(0, 0.058 if not body.man else 0.064, 0)), body.look)]
    for field, color, look, count in clothes(body):
        look = look if look in (CLOTH, SOLES) else GLOSS
        meshes.append(solid(field, low, high, 0.0125 if count > 700 else 0.008, color, look, count))
    if body.up > 0.8: # The stand: a glass foot and a rod to the calf.
        at = body.legs[1][2]
        meshes.append(solid(both(ball((at[0] * 0.3, 0, 0), (0.19, 0.016, 0.19)), above(0.0)), (-0.4, 0, -0.3), (0.4, 0.04, 0.3), 0.007, "#b9b4ac", GLOSS, 500))
    write(name, meshes)


def neckline(body, wide=0.075, low=0.05):
    return ball(body.neck + V(0, 0.055, 0.03), (wide, 0.055 + low, 0.09))


def sweater_skirt(body, top="#d86c9c", bottom="#4a2246", hem=0.52, wide=0.2):
    knit = grow(melt(0.05, body.torso(0.02), body.arm(0, 0.017, 0.92, 1.05), body.arm(1, 0.017, 0.92, 1.05)), ripple(0.0035, (60, 20, 0), (0, 70, 40), (30, -50, 30)))
    yield cut(both(knit, above(body.up + 0.02)), neckline(body, 0.07, 0.02)), top, CLOTH, 3400
    yield skirt(body, body.up + 0.1, hem, 0.128, wide, 14, 0.008), bottom, CLOTH, 2600
    yield grow(hoop(body.neck + V(0, 0.0, 0.012), 0.072, 0.014, (1, 1, 0.95), 0.25), 0), top, CLOTH, 600
    yield shoes(body, "#ffffff"), "#ffffff", SOLES, 900


def dress_long(body, main="#1f8a86", sash="#f0b040", hem=0.42):
    bodice = cut(both(grow(melt(0.05, body.torso(0.013), body.arm(0, 0.013, 0.16), body.arm(1, 0.013, 0.16)), ripple(0.002, (40, 30, 0), (0, 50, 40))), above(body.up + 0.1)), neckline(body, 0.1, 0.06))
    yield melt(0.02, bodice, skirt(body, body.up + 0.17, hem, 0.108, 0.27, 9, 0.02)), main, CLOTH, 5200
    yield both(grow(body.torso(0.026), 0), above(body.up + 0.145), below(body.up + 0.2)), sash, CLOTH, 900
    yield shoes(body, sash), sash, LEATHER, 900


def coat(body, main="#8a3a34", scarf="#e2bda4", trousers="#1d1f24", hem=0.5):
    c = body.chest
    front = c[2] + (0.13 if not body.man else 0.15)
    cloth = grow(melt(0.05, body.torso(0.036), body.arm(0, 0.028, 0.96, 1.1), body.arm(1, 0.028, 0.96, 1.1)), ripple(0.004, (30, 10, 0), (0, 40, 30)))
    tail = skirt(body, body.up + 0.16, hem, 0.155 if not body.man else 0.175, 0.24, 7, 0.01, 0.82)
    opening = lambda p: np.maximum(np.abs(p[..., 0] - c[0] * 0.5 - 0.012) - 0.0045 - np.clip(hem + 0.3 - p[..., 1], 0, 1) * 0.12, 0.06 - p[..., 2])
    yield cut(melt(0.05, both(cloth, above(body.up + 0.06)), tail), opening, neckline(body, 0.07, 0.05)), main, CLOTH, 5600
    collar = [limb(body.neck + V(side * 0.05, -0.005, 0.03), c + V(side * 0.04, -0.02, front - c[2] + 0.012), 0.03, 0.02, (1, 1, 0.42)) for side in (1, -1)]
    yield join(*collar), main, CLOTH, 900
    yield join(*[ball((c[0] * 0.5 + side * 0.05, body.up + 0.02 + i * 0.12, front + 0.02 - 0.008 * abs(i - 1)), (0.013, 0.013, 0.007)) for i in range(3) for side in (1, -1)]), "#1d1f24", LEATHER, 600
    wrap = melt(0.02, hoop(body.neck + V(0, 0.015, 0.006), 0.07, 0.027, (1, 1.15, 1), 0.2), limb(body.neck + V(0.045, 0, 0.07), c + V(0.07, -0.13, front - c[2] + 0.046), 0.034, 0.042, (1, 1, 0.4)))
    yield grow(wrap, ripple(0.003, (0, 120, 0), (90, 0, 40))), scarf, CLOTH, 1600
    yield both(join(*[body.leg(i, 0.014, 1.02) for i in (0, 1)]), above(0.1), below(hem + 0.05)), trousers, CLOTH, 1500
    yield shoes(body, "#1d1f24"), "#2a1a16", LEATHER, 900


def suit(body, main="#3a4460", shirt="#f0e8dc", tie="#d86c9c"):
    c = body.chest
    front = c[2] + 0.105
    cloth = grow(melt(0.05, body.torso(0.027), body.arm(0, 0.02, 0.95, 1.08), body.arm(1, 0.02, 0.95, 1.08)), ripple(0.0028, (30, 10, 0), (0, 40, 30)))
    vee = lambda p: np.maximum(np.abs(p[..., 0] - c[0]) - np.clip((p[..., 1] - (body.up + 0.24)) * 0.27, -0.004, 0.09), 0.03 - p[..., 2])
    yield cut(both(cloth, above(body.up - 0.12)), vee, neckline(body, 0.06, 0.02)), main, CLOTH, 4600
    yield both(body.torso(0.014), above(body.up + 0.1), below(body.neck[1] + 0.03)), shirt, CLOTH, 1400
    yield join(limb(c + V(0, 0.125, front - c[2] - 0.008), c + V(0, -0.1, front - c[2] + 0.02), 0.013, 0.026, (1, 1, 0.45)), ball(c + V(0, 0.14, front - c[2] - 0.012), (0.018, 0.017, 0.012))), tie, CLOTH, 700
    lapels = [limb(body.neck + V(side * 0.055, -0.01, 0.045), V(c[0] + side * 0.012, body.up + 0.25, front + 0.016), 0.022, 0.012, (1, 1, 0.4)) for side in (1, -1)]
    yield join(*lapels), main, CLOTH, 700
    yield both(melt(0.02, *[body.leg(i, 0.016, 1.06) for i in (0, 1)], body.torso(0.018)), above(0.075), below(body.up + 0.08)), main, CLOTH, 2600
    yield shoes(body, "#2a1a16"), "#2a1a16", LEATHER, 900


def summer(body, main="#f0b040", trim="#f4ead8"):
    shirt = cut(both(grow(melt(0.05, body.torso(0.026), body.arm(0, 0.03, 0.4), body.arm(1, 0.03, 0.4)), ripple(0.003, (40, 10, 0), (0, 40, 40))), above(body.up - 0.06)), neckline(body, 0.07, 0.1))
    shirt = melt(0.04, shirt, skirt(body, body.up + 0.2, body.up - 0.07, 0.115, 0.172, 6, 0.004, 0.78))
    def print_(points):
        # Big spots. The mesh is fine enough for soft-edged ones.
        spots = np.sin(points[:, 0] * 48) * np.sin(points[:, 1] * 48 + 0.6) * np.cos(points[:, 2] * 40)
        return [trim if s > 0.42 else main for s in spots]
    yield shirt, print_, CLOTH, 7000
    yield both(melt(0.02, *[body.leg(i, 0.03, 1.08) for i in (0, 1)], body.torso(0.012)), above(0.56), below(body.up + 0.06)), "#1f8a86", CLOTH, 2200


def raincoat(body): yield from coat(body, "#f0b040", "#58e0d8", "#4a2246", 0.56)


FOLK = { # name: (clothes, man, skin, poses)
    "ada": (sweater_skirt, False, SKIN, [("down", "hip", "stand", "ease", 18), ("chin", "back", "ease", "stand", -30), ("offer", "down", "step", "push", 0), ("wave", "hip", "ease", "stand", 30)]),
    "vera": (dress_long, False, "#2a2630", [("hip", "down", "ease", "stand", -20), ("up", "hip", "stand", "ease", 10), ("back", "back", "stand", "stand", 45), ("point", "down", "stand", "ease", 25)]),
    "hugh": (suit, True, SKIN, [("down", "down", "ease", "stand", 0), ("chin", "back", "stand", "ease", 24), ("down", "point", "stand", "ease", -28), ("bag", "down", "step", "push", 0)]),
    "roy": (coat, True, SKIN, [("down", "hip", "ease", "stand", -25), ("back", "back", "stand", "stand", 35), ("down", "wave", "ease", "stand", 0)]),
    "june": (raincoat, False, "#2a2630", [("wave", "down", "ease", "stand", 15), ("offer", "offer", "stand", "ease", 0), ("hip", "chin", "ease", "stand", -30)]),
    "bea": (summer, False, SKIN, [("hip", "wave", "ease", "stand", -10), ("up", "up", "stand", "ease", 0), ("down", "hip", "cross", "stand", 40)]),
}


def make_mannequins(wanted):
    for name, (clothes, man, skin, poses) in FOLK.items():
        for i, (la, ra, ll, rl, look) in enumerate(poses):
            title = f"mannequin_{name}_{i}"
            if wanted in title:
                mannequin(title, pose(la, ra, ll, rl, man=man, look=look, lean=0.012 * (-1) ** i), clothes, skin)
    if wanted in "mannequin_ada_sit": # The one who will not stay put.
        mannequin("mannequin_ada_sit", pose("lap", "lap", "sit", "sit", look=0, hips=0.6), lambda b: sweater_skirt_seated(b))
    if wanted in "mannequin":
        (OUT.parents[2] / "data/mall_west15_heads.json").write_text(json.dumps(HEADS, indent=1) + "\n")


def make_curtain(wanted):
    if wanted in "curtain": # One metre wide, hung from its top edge.
        xs, ys = np.linspace(-0.5, 0.5, 81), np.linspace(0, -1.95, 9)
        x, y = [q.ravel() for q in np.meshgrid(xs, ys, indexing="ij")]
        t = -y / 1.95
        wave = lambda x: (np.sin(x * 40) * 0.026 + np.sin(x * 23 + 1) * 0.012) * (0.75 + 0.35 * t) + np.sin(y * 3 + x * 9) * 0.005 * t
        slope = (wave(x + 1e-3) - wave(x - 1e-3)) / 2e-3
        normals = np.stack([-slope, 0 * x, 0 * x + 1], -1) / np.sqrt(slope ** 2 + 1)[:, None]
        points, colors = np.stack([x, y, wave(x)], -1), np.ones((len(x), 3))
        i = (np.arange(80)[:, None] * 9 + np.arange(8)).ravel()
        faces = np.concatenate([np.stack([i, i + 1, i + 9], 1), np.stack([i + 1, i + 10, i + 9], 1)])
        write("curtain", [(points, normals, faces, colors, CLOTH), (points - normals * 0.004, -normals, faces[:, ::-1], colors, CLOTH)])


def sweater_skirt_seated(body):
    knit, *_ = list(sweater_skirt(body))
    yield knit
    thighs = melt(0.06, body.torso(0.02), *[limb(body.legs[i][0], body.legs[i][1] + V(0, 0, 0.03), 0.1, 0.075) for i in (0, 1)], limb((0, body.up - 0.03, 0.05), (0, body.up - 0.03, 0.42), 0.09, 0.07))
    yield both(thighs, below(body.up + 0.08), lambda p: p[..., 2] - 0.43), "#4a2246", CLOTH, 2200
    yield hoop(body.neck + V(0, 0.0, 0.012), 0.072, 0.014, (1, 1, 0.95), 0.25), "#d86c9c", CLOTH, 600
    yield shoes(body, "#ffffff"), "#ffffff", SOLES, 900


# Clothes on hangers. The shoulders run along X and the hook is at the origin.

def garment(kind, seed):
    dice = np.random.default_rng(seed)
    long, wide, flare, sleeve, thick = {"shirt": (0.72, 0.215, 0.0, 0.58, 0.026), "coat": (1.08, 0.23, 0.05, 0.62, 0.042), "dress": (1.05, 0.17, 0.13, 0.16, 0.026),
                                       "jacket": (0.76, 0.225, 0.005, 0.6, 0.038), "skirt": (0.62, 0.15, 0.1, 0.0, 0.024)}[kind]
    phase = dice.uniform(0, 6, 4)
    top = -0.1
    def cloth(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        t = (top - y) / long
        slope = np.clip(np.abs(x) - 0.05, 0, 1) * 0.42
        half = wide - 0.035 * np.exp(-((t - 0.42) / 0.2) ** 2) * (kind != "skirt") + flare * np.clip(t, 0, 1)
        fold = (np.sin(x * 46 + phase[0]) + np.sin(x * 27 + y * 5 + phase[1])) * 0.007 * np.clip(t * 1.6, 0, 1) + np.sin(y * 9 + phase[2]) * 0.004
        deep = thick * (0.65 + 0.35 * np.clip(t * 4, 0, 1)) * np.sqrt(np.clip(1.02 - (np.abs(x) / np.maximum(half, 0.01)) ** 4, 0.02, 1))
        return np.max([(np.abs(z - fold) - deep) * 0.8, (np.abs(x) - half) * 0.9, y - top + slope, -t * long - 0.0 + (t - 1) * 0 + np.where(t > 1, (t - 1) * long + t * 0, -1)], axis=0)
    parts = [cloth]
    if sleeve:
        for side in (1, -1):
            a = V(side * (wide - 0.03), top - 0.1, 0)
            parts.append(limb(a, a + V(side * (0.05 + 0.02 * dice.random()), -sleeve, 0.025 * dice.uniform(-1, 1)), 0.05, 0.04, (1, 1, thick / 0.052)))
    whole = melt(0.02, *parts)
    if kind != "skirt":
        whole = cut(whole, ball((0, top + 0.02, 0.0), (0.06, 0.06, 0.2)))
    return whole


HANGER = limb((0, -0.005, 0), (0, -0.09, 0), 0.0035, 0.0035)


def hanging(kind, color, seed, triangles=420):
    return solid(garment(kind, seed), (-0.36, -1.24, -0.08), (0.36, -0.08, 0.08), 0.016, color, CLOTH, triangles)


def hooks():
    return solid(join(hoop((0, 0.0, 0), 0.0, 0.0), limb((0, 0.012, 0), (0, -0.1, 0), 0.0045, 0.0045), limb((-0.2, -0.17, 0), (0, -0.095, 0), 0.006, 0.006), limb((0.2, -0.17, 0), (0, -0.095, 0), 0.006, 0.006)),
                 (-0.21, -0.18, -0.01), (0.21, 0.02, 0.01), 0.004, "#c8c4bc", METAL, 160)


RAILS = {
    "coats": (["coat"] * 11, ["#7a3a34", "#7a3a34", "#4a2246", "#4a2246", "#2f3a4a", "#2f3a4a", "#b88a5a", "#b88a5a", "#8a8478", "#2a2630", "#2a2630"], 1.5),
    "shirts": (["shirt"] * 16, ["#f0e8dc", "#f0e8dc", "#eaa888", "#eaa888", "#d86c9c", "#d86c9c", "#6a3a62", "#6a3a62", "#1f8a86", "#1f8a86", "#58b0b0", "#a8d0c8", "#f0b040", "#f0b040", "#e2bda4", "#f0e8dc"], 1.5),
    "jackets": (["jacket"] * 13, ["#3a4460", "#3a4460", "#3a4460", "#5a6070", "#5a6070", "#7a5a48", "#7a5a48", "#8a8478", "#8a8478", "#2a2630", "#2a2630", "#4a2246", "#4a2246"], 1.5),
    "skirts": (["skirt"] * 14, ["#4a2246", "#4a2246", "#d86c9c", "#d86c9c", "#1f8a86", "#1f8a86", "#f0b040", "#eaa888", "#eaa888", "#2f3a4a", "#2f3a4a", "#e2bda4", "#7a3a34", "#7a3a34"], 1.4),
}


def make_rails(wanted):
    """Straight racks: clothes along X, hooks at y = 0."""
    hook = hooks()
    for name, (kinds, colors, long) in RAILS.items():
        if wanted not in "rail_" + name:
            continue
        dice = np.random.default_rng(len(name))
        meshes, count = [], len(kinds)
        for i, (kind, color) in enumerate(zip(kinds, colors)):
            x = (i / (count - 1) - 0.5) * long + dice.uniform(-0.012, 0.012)
            yaw = 90 + dice.uniform(-9, 9)
            meshes += [moved(hanging(kind, color, i + len(name)), (x, 0, 0), yaw), moved(hook, (x, 0, 0), yaw)]
        write("rail_" + name, meshes, True)
    for name, kinds, colors in (("dresses", ["dress"] * 20, ["#d86c9c", "#d86c9c", "#e87aa8", "#eaa888", "#eaa888", "#f0b040", "#f0b040", "#f4d890", "#1f8a86", "#1f8a86", "#58b0b0", "#a8d0c8", "#3a4a78", "#3a4a78", "#6a3a62", "#6a3a62", "#4a2246", "#4a2246", "#8a2a4a", "#c04a7a"]),
                                ("blouses", ["shirt", "jacket"] * 10, ["#f0e8dc", "#e2bda4", "#f0b040", "#eaa888", "#f0e8dc", "#58b0b0", "#a8d0c8", "#1f8a86", "#f0e8dc", "#d86c9c", "#e87aa8", "#6a3a62", "#f0e8dc", "#4a2246", "#f0b040", "#7a3a34", "#f0e8dc", "#3a4a78", "#58b0b0", "#e2bda4"])):
        if wanted not in "round_" + name:
            continue
        meshes = []
        for i, (kind, color) in enumerate(zip(kinds, colors)): # Around a ring, seen side on.
            a = 360 * i / len(kinds)
            at = (np.sin(np.radians(a)) * 0.42, 0, np.cos(np.radians(a)) * 0.42)
            meshes += [moved(hanging(kind, color, i, 380), at, a + 90 + (i % 3 - 1) * 5), moved(hook, at, a + 90)]
        write("round_" + name, meshes)


# Folded things.

def folded(color, seed=0, wide=0.3, deep=0.36, high=0.055, triangles=360):
    dice = np.random.default_rng(seed)
    a, b = dice.uniform(0, 6, 2)
    def f(p):
        q = np.abs(p - V(0, high / 2, 0)) / V(wide / 2, high / 2 * 1.0, deep / 2)
        body = ((q[..., 0] ** 7 + q[..., 2] ** 7) ** (2.6 / 7) + q[..., 1] ** 2.6) ** (1 / 2.6) - 1
        seam = 0.1 * np.exp(-((p[..., 1] - high * 0.52) / 0.006) ** 2) * (p[..., 2] > 0)
        return (body + seam + 0.02 * np.sin(p[..., 0] * 30 + a) * np.sin(p[..., 2] * 24 + b)) * high / 2
    collar = hoop((0, high * 0.93, -deep * 0.3), 0.055, 0.013, (1.1, 0.8, 0.75))
    return solid(melt(0.008, f, collar), (-wide / 2, 0, -deep / 2), (wide / 2, high + 0.02, deep / 2), 0.011, color, CLOTH, triangles)


def make_stacks(wanted):
    sets = {"sweaters": ["#d86c9c", "#eaa888", "#1f8a86", "#f0b040", "#6a3a62", "#e2bda4"], "shirts": ["#f0e8dc", "#a8d0c8", "#e2bda4", "#58b0b0", "#c8b8d0", "#f4d890"]}
    for name, colors in sets.items():
        if wanted in "stack_" + name: # Two rows of three piles, tops at different heights.
            meshes = []
            for i, color in enumerate(colors):
                for j in range([4, 3, 5, 3, 4, 3][i]):
                    meshes.append(moved(folded(color, i * 7 + j, triangles=300), ((i % 3 - 1) * 0.4, j * 0.056, (i // 3 - 0.5) * 0.44), (j * 37 % 5 - 2) * 1.2))
            write("stack_" + name, meshes, True)
    if wanted in "folded":
        write("folded", [folded("#ffffff", 3, triangles=700)])
    if wanted in "crumpled": # Somebody looked at it and did not put it back.
        d = np.random.default_rng(5)
        lumps = [limb(V(*d.uniform(-1, 1, 3)) * V(0.2, 0.02, 0.16) + V(0, 0.04, 0), V(*d.uniform(-1, 1, 3)) * V(0.24, 0.02, 0.2) + V(0, 0.035, 0), 0.05, 0.035, (1, 0.7, 1)) for _ in range(9)]
        sleeve = limb((0.15, 0.03, 0.05), (0.34, 0.02, 0.2), 0.04, 0.035, (1, 0.6, 1))
        heap = both(grow(melt(0.03, *lumps, sleeve), ripple(0.008, (50, 20, 60), (-40, 60, 30), (70, 0, -30))), above(0.0))
        write("crumpled", [solid(heap, (-0.4, 0, -0.35), (0.45, 0.14, 0.35), 0.01, "#ffffff", CLOTH, 1800)])


# Shoes: one left shoe, heel at -Z and toe at +Z, sole on the ground. A pair is two of them.

def last(length, wide, heel, toe_up=0.0, pointed=0.0, high=0.075, instep=0.6, ankle=0.12):
    """The shape of a foot in a shoe: sole height, top height and half width along it."""
    def sole(t): # t runs 0 at the heel to 1 at the toe.
        return heel * (1 - np.clip(t / 0.66, 0, 1)) ** 1.0 * (1 - 0.25 * np.sin(np.clip(t / 0.66, 0, 1) * np.pi)) + toe_up * np.clip((t - 0.75) / 0.25, 0, 1) ** 2
    def half(t):
        base = np.interp(t, [0, 0.08, 0.25, 0.45, 0.68, 0.85, 0.95, 1.0], [0.55, 0.72, 0.74, 0.76, 1.0, 0.9 - pointed * 0.35, 0.62 - pointed * 0.32, 0.28 - pointed * 0.15])
        return wide / 2 * base
    def top(t):
        return sole(t) + np.interp(t, [0, 0.2, 0.42, 0.62, 0.8, 0.93, 1.0], [ankle * 0.9, ankle, ankle * 0.86, high * 1.05, high * 0.78, high * 0.56, high * 0.3])
    return sole, half, top


def upper(shape, length, grow_=0.0, curve=0.008):
    sole, half, top = shape
    def f(p):
        t = np.clip(p[..., 2] / length + 0.5, 0, 1)
        end = np.maximum(np.abs(p[..., 2]) - length / 2, 0)
        low, high, w = sole(t) - grow_, top(t) + grow_, half(t) + grow_
        middle, tall = (low + high) / 2, (high - low) / 2
        x = p[..., 0] + curve * np.sin(t * np.pi)
        up = (p[..., 1] - middle) / tall
        w = w * np.where(up > 0, 1 - 0.38 * np.clip(up, 0, 1) ** 2, 1 - 0.1 * np.clip(-up, 0, 1) ** 4)
        r = (np.abs(x / w) ** 2.8 + np.abs(up) ** 3.4) ** (1 / 3.1)
        return (r - 1) * np.minimum(w, tall) * 0.8 + end * 0.8
    return f


def sole_part(shape, length, thick, grow_=0.004, heel_block=0.0, curve=0.008):
    sole, half, _ = shape
    def f(p):
        t = np.clip(p[..., 2] / length + 0.5, 0, 1)
        end = np.maximum(np.abs(p[..., 2]) - length / 2 - grow_, 0)
        x = p[..., 0] + curve * np.sin(t * np.pi)
        top = sole(t)
        low = np.where(t < heel_block, 0.0, top - thick)
        return np.max([(np.abs(x) - half(t) - grow_) * 0.8, (p[..., 1] - top - 0.002) * 0.8, (low - p[..., 1]) * 0.9], axis=0) + end * 0.8
    return f


def make_shoe(kind, color, second):
    look, step, parts = LEATHER, 0.0036, []
    box = lambda L, H, W=0.075: ((-W, -0.004, -L / 2 - 0.012), (W, H, L / 2 + 0.012))
    if kind == "pump":
        L = 0.235
        s = last(L, 0.078, 0.085, 0.004, 0.8, 0.05, ankle=0.055)
        hollow = cut(upper(s, L), upper(last(L * 0.97, 0.072, 0.089, 0, 0.8, 0.052, ankle=0.09), L * 0.97), )
        mouth = ball((0, 0.115, -0.03), (0.038, 0.09, 0.088))
        parts += [(cut(upper(s, L), mouth), color, 1500), (join(sole_part(s, L, 0.004), both(limb((0, 0.07, -0.096), (0, 0.003, -0.1), 0.021, 0.0065), below(0.075))), "#1d1f24" if color != "#1d1f24" else "#7a2030", 700)]
    elif kind in ("loafer", "tap", "brogue"):
        L = 0.275
        s = last(L, 0.096, 0.022, 0.008, 0.25, 0.062, ankle=0.066)
        mouth = ball((0, 0.12, -0.05), (0.036, 0.085, 0.078))
        parts += [(cut(upper(s, L), mouth), color, 1600), (sole_part(s, L, 0.011, 0.005, 0.28), "#241a16" if kind != "tap" else "#c8c4bc", 1000)]
        if kind == "loafer":
            parts.append((both(grow(upper(s, L), 0.004), lambda p: np.abs(p[..., 2] - 0.045 + 0) - 0.013, above(0.035)), second, 500))
        elif kind == "tap":
            parts.append((both(grow(upper(s, L), 0.012), lambda p: np.abs(p[..., 2] + 0.012) - 0.008, above(0.055)), color, 400))
            parts.append((ball((0.036, 0.075, -0.012), (0.006, 0.008, 0.008)), second, 80))
        else:
            parts.append((both(grow(upper(s, L), 0.0028), lambda p: 0.085 + 0.012 * np.cos(p[..., 0] * 160) - p[..., 2], above(0.012)), second, 600))
            parts += [(limb((-0.019, 0.0735 - i * 0.0035, 0.035 + i * 0.012), (0.019, 0.0735 - i * 0.0035, 0.035 + i * 0.012), 0.0028, 0.0028), "#1a1210", 60) for i in range(3)]
    elif kind == "sneaker":
        L = 0.285
        s = last(L, 0.1, 0.026, 0.014, 0.0, 0.075, ankle=0.095)
        s = (lambda t, o=s[0]: o(t) + 0.012, s[1], lambda t, o=s[2]: o(t) + 0.012)
        mouth = ball((0, 0.155, -0.06), (0.036, 0.09, 0.066))
        parts += [(cut(upper(s, L), mouth), color, 1700), (sole_part(s, L, 0.05, 0.008, 1.1), "#f0e8dc", 700)]
        stripe = lambda p: np.abs(p[..., 2] * 0.8 + p[..., 1] * 0.7 - 0.03) - 0.009
        parts.append((both(grow(upper(s, L), 0.003), stripe, below(0.088), above(0.03)), second, 500))
        parts += [(limb((-0.024, 0.0975 - i * 0.0055, 0.018 + i * 0.016), (0.024, 0.0975 - i * 0.0055, 0.018 + i * 0.016), 0.0036, 0.0036), "#f4f0e8", 70) for i in range(4)]
    elif kind in ("rubber", "boot"):
        L = 0.28
        s = last(L, 0.1, 0.024 if kind == "rubber" else 0.035, 0.008, 0.1 if kind == "rubber" else 0.3, 0.078, ankle=0.13)
        tall = 0.33 if kind == "rubber" else 0.27
        shaft = limb((0, 0.1, -0.07), (0, tall - 0.03, -0.066), 0.047, 0.062, (0.86, 1, 1))
        hole = limb((0, 0.16, -0.07), (0, tall + 0.1, -0.066), 0.036, 0.057, (0.86, 1, 1))
        parts += [(cut(both(melt(0.03, upper(s, L), shaft), below(tall)), hole), color, 2200), (sole_part(s, L, 0.014, 0.006, 0.3), "#1d1f24", 900)]
        if kind == "rubber":
            parts.append((cut(both(grow(shaft, 0.007), above(tall - 0.03), below(tall + 0.002)), hole), second, 500))
            look = RUBBER
        else:
            parts.append((both(grow(melt(0.03, upper(s, L), shaft), 0.003), lambda p: np.abs(p[..., 1] - 0.13) - 0.008), second, 500))
    elif kind == "clog":
        L = 0.27
        s = last(L, 0.105, 0.03, 0.03, 0.55, 0.085, ankle=0.075)
        s = (lambda t, o=s[0]: o(t) + 0.012, s[1], lambda t, o=s[2]: o(t) + 0.014)
        mouth = ball((0, 0.125, -0.05), (0.038, 0.085, 0.085))
        parts += [(cut(join(upper(s, L), sole_part(s, L, 0.04, 0.0, 1.1)), mouth), color, 2200), (both(grow(upper(s, L), 0.003), lambda p: np.abs(p[..., 2] - 0.062) - 0.007, above(0.05)), second, 400)]
    elif kind == "slipper":
        L = 0.27
        s = last(L, 0.108, 0.008, 0.004, 0.0, 0.075, ankle=0.05)
        s = (lambda t, o=s[0]: o(t) + 0.01, s[1], lambda t, o=s[2]: o(t) + 0.012)
        mouth = ball((0, 0.105, -0.055), (0.041, 0.08, 0.09))
        parts += [(grow(cut(upper(s, L), mouth), ripple(0.0025, (150, 90, 60), (-110, 140, 90))), color, 2000), (sole_part(s, L, 0.02, 0.004, 1.1), second, 500), (grow(ball((0, 0.085, 0.07), (0.022, 0.02, 0.022)), ripple(0.003, (300, 200, 0), (0, 260, 300))), second, 400)]
        look = CLOTH
    meshes = []
    for field, tint, count in parts:
        meshes.append(solid(field, *box(0.29, 0.36 if kind in ("rubber", "boot") else 0.16), step if count > 100 else 0.0025, tint, METAL if tint in ("#c8c4bc", "#d8b050") else look, count))
    return meshes


SHOES = {
    "pump_red": ("pump", "#b02a38", ""), "pump_teal": ("pump", "#1f8a86", ""), "pump_black": ("pump", "#1d1f24", ""), "pump_cream": ("pump", "#e8d2b8", ""),
    "loafer_brown": ("loafer", "#6a3a28", "#4a2618"), "loafer_plum": ("loafer", "#5a2a52", "#d8b050"),
    "brogue_tan": ("brogue", "#a8703c", "#8a5628"), "brogue_black": ("brogue", "#24242a", "#141418"),
    "tap": ("tap", "#141418", "#d8b050"), "sneaker_pink": ("sneaker", "#d86c9c", "#58e0d8"), "sneaker_white": ("sneaker", "#ece6da", "#1f8a86"), "sneaker_amber": ("sneaker", "#f0b040", "#4a2246"),
    "rubber": ("rubber", "#f0c030", "#1d1f24"), "boot_brown": ("boot", "#5a3424", "#d8b050"), "boot_plum": ("boot", "#4a2246", "#d8b050"),
    "clog": ("clog", "#c89858", "#b02a38"), "slipper": ("slipper", "#8a5ab0", "#f0e8dc"),
}


def pair(shoe, apart=0.115, turn=5):
    mirror = [(p * V(-1, 1, 1), n * V(-1, 1, 1), f[:, [0, 2, 1]], c, look) for p, n, f, c, look in shoe]
    return [moved(m, (apart / 2, 0, 0), turn) for m in shoe] + [moved(m, (-apart / 2, 0, 0), -turn) for m in mirror]


def make_shoes(wanted):
    made = {}
    get = lambda name: made.setdefault(name, make_shoe(*SHOES[name]))
    for name in SHOES:
        if wanted in "shoe_" + name:
            if name in ("loafer_brown", "pump_red", "sneaker_pink"):
                write("shoe_" + name, get(name))
            write("pair_" + name, pair(get(name)))
    # The wall: two boards of one shoe each, side on, as in every shoe shop.
    rows = [["loafer_brown", "sneaker_white", "pump_cream", "brogue_tan", "boot_plum", "pump_teal", "sneaker_amber", "brogue_black", "loafer_plum", "pump_red", "sneaker_pink"],
            ["boot_brown", "pump_black", "sneaker_pink", "loafer_plum", "brogue_tan", "pump_cream", "slipper", "pump_teal", "sneaker_white", "loafer_brown", "boot_plum"],
            ["sneaker_amber", "brogue_black", "pump_red", "clog", "sneaker_white", "loafer_brown", "pump_black", "rubber", "brogue_tan", "pump_teal", "sneaker_pink"]]
    for i, row in enumerate(rows):
        if wanted in f"wall_shoes_{i}":
            meshes = []
            for j, name in enumerate(row):
                meshes += [moved(m, ((j - (len(row) - 1) / 2) * 0.47, 0, 0), 62 if (i + j) % 2 else -62) for m in lighter(get(name), 0.5)]
            write(f"wall_shoes_{i}", meshes, True)
    if wanted in "giant_shoe":
        write("giant_shoe", [(p * 6.2, n, f, c, look) for p, n, f, c, look in fine_pump()], True)


def fine_pump():
    L = 0.235
    s = last(L, 0.092, 0.075, 0.004, 0.55, 0.062, ankle=0.085)
    mouth = ball((0, 0.12, -0.035), (0.041, 0.058, 0.084))
    a = solid(cut(upper(s, L), mouth), (-0.07, 0, -0.13), (0.07, 0.18, 0.13), 0.0025, "#d02848", (0.12, 0), 7000)
    b = solid(join(sole_part(s, L, 0.004), both(limb((0, 0.062, -0.09), (0, 0.003, -0.096), 0.026, 0.011), below(0.056))), (-0.07, 0, -0.13), (0.07, 0.18, 0.13), 0.0025, "#1d1f24", (0.3, 0), 2200)
    bow = join(limb((0.006, 0.064, 0.052), (0.028, 0.07, 0.052), 0.005, 0.016, (1, 1, 0.45)), limb((-0.006, 0.064, 0.052), (-0.028, 0.07, 0.052), 0.005, 0.016, (1, 1, 0.45)), ball((0, 0.064, 0.054), (0.008, 0.009, 0.007)))
    return [a, b, solid(bow, (-0.05, 0.05, 0.03), (0.05, 0.11, 0.07), 0.0018, "#f0b040", (0.35, 0), 1200)]


def lighter(meshes, share):
    out = []
    for p, n, f, c, look in meshes:
        q, g = fast_simplification.simplify(p.astype(np.float32), f.astype(np.int32), 1 - share)
        near = np.argmin(((q[:, None] - p[None, ::3]) ** 2).sum(-1), 1) * 3
        out.append((q, n[near], g, c[near], look))
    return out


# Hats. The origin is where the rim of the hat meets the forehead line, the wearer facing +Z.

def crown(high, wide=0.088, deep=0.102, taper=0.86, power=3.5, pinch=0.0):
    def f(p):
        t = np.clip(p[..., 1] / high, 0, 1)
        s = 1 + (taper - 1) * t
        top = high - pinch * np.exp(-(p[..., 0] / 0.022) ** 2) * (0.6 + 0.4 * p[..., 2] / deep) - (p[..., 0] / wide) ** 2 * 0.006
        side = (np.hypot(p[..., 0] / (wide * s), p[..., 2] / (deep * s)) - 1) * wide * 0.9
        a, b = side + 0.012, p[..., 1] - top + 0.012
        return np.maximum(np.minimum(np.maximum(a, b), 0) + np.hypot(np.maximum(a, 0), np.maximum(b, 0)) - 0.012, -p[..., 1] - 0.004)
    return f


def brim(out, thick=0.0048, wide=0.088, deep=0.102, curl=0.0, dip=0.0, wave=0.0):
    def f(p):
        x, z = p[..., 0], p[..., 2]
        r = np.hypot(x / wide, z / deep)
        far = np.clip((r - 1) * wide / out, 0, 1)
        y = p[..., 1] - curl * far ** 2 * np.abs(x) / 0.15 + dip * far ** 1.5 * np.clip(z / 0.15, -0.3, 1.2) - wave * np.sin(np.arctan2(x, z) * 5) * far
        return np.maximum(np.abs(y) - thick, (r - 1) * wide * 0.9 - out) * 0.9
    return f


def ribbon(tall, high, **k): return both(grow(crown(high, **k), 0.0035), above(0.002), below(tall))


def make_hats(wanted):
    lim = ((-0.27, -0.09, -0.27), (0.27, 0.25, 0.27))
    fedora = dict(high=0.125, taper=0.83, pinch=0.03)
    boater, bowler, topper = dict(high=0.09, taper=1.0), dict(high=0.12, taper=0.55, power=2), dict(high=0.19, taper=1.04)
    dome = both(ball((0, 0, 0), (0.093, 0.125, 0.107)), above(0.0))
    cloche = both(ball((0, -0.015, 0), (0.096, 0.135, 0.11)), above(-0.03))
    hats = {
        "fedora": [(melt(0.012, crown(**fedora), brim(0.062, curl=0.02, dip=0.022)), "#5a5e68", CLOTH, 3200), (ribbon(0.03, **fedora), "#1d1f24", CLOTH, 700)],
        "boater": [(melt(0.004, crown(**boater), brim(0.075)), "#e8d8a8", CLOTH, 2200), (ribbon(0.038, **boater), "#b02a38", CLOTH, 700)],
        "bowler": [(melt(0.012, dome, brim(0.045, 0.004, curl=0.035)), "#1d1f24", LEATHER, 2600), (both(grow(dome, 0.003), above(0.002), below(0.024)), "#4a2246", CLOTH, 600)],
        "top": [(melt(0.006, crown(**topper), brim(0.05, curl=0.03)), "#22202a", LEATHER, 2800), (ribbon(0.035, **topper), "#d86c9c", CLOTH, 700)],
        "beret": [(melt(0.02, ball((0.03, 0.045, -0.012), (0.148, 0.034, 0.148)), both(crown(0.05), above(0)), limb((0.03, 0.07, -0.012), (0.03, 0.095, -0.012), 0.005, 0.004)), "#7a2a3a", CLOTH, 2600)],
        "cloche": [(melt(0.01, cloche, both(grow(ball((0, -0.045, 0.006), (0.116, 0.05, 0.128)), 0), above(-0.052))), "#d86c9c", CLOTH, 2600), (both(grow(cloche, 0.004), above(-0.012), below(0.022)), "#4a2246", CLOTH, 700),
                   (join(*[ball((0.098 + 0.004 * np.cos(a), 0.012 + 0.02 * np.sin(a), 0.035 + 0.02 * np.cos(a)), (0.008, 0.014, 0.014)) for a in np.arange(5) * 1.2566]), "#f0b040", CLOTH, 700)],
        "sun": [(melt(0.015, dome, brim(0.155, dip=0.03, wave=0.014)), "#f0e0b8", CLOTH, 3600), (both(grow(dome, 0.004), above(0.004), below(0.04)), "#1f8a86", CLOTH, 700)],
        "bobble": [(grow(both(ball((0, 0, 0), (0.096, 0.14, 0.11)), above(-0.03)), lambda p: 0.0035 * np.cos(np.arctan2(p[..., 0], p[..., 2]) * 24)), lambda q: ["#1f8a86" if int((y + 0.03) / 0.034) % 2 else "#f0e8dc" for y in q[:, 1]], CLOTH, 5200),
                   (grow(ball((0, 0.165, 0), (0.036, 0.036, 0.036)), ripple(0.005, (170, 120, 0), (0, 150, 190), (130, -160, 90))), "#d86c9c", CLOTH, 1200), (both(ball((0, -0.022, 0), (0.105, 0.03, 0.119)), above(-0.045)), "#d86c9c", CLOTH, 700)],
        "rain": [(melt(0.012, dome, brim(0.06), both(grow(ball((0, -0.03, -0.07), (0.12, 0.03, 0.14)), 0), above(-0.05))), "#f0c030", RUBBER, 2800)],
        "party": [(lambda p: np.max([(np.hypot(p[..., 0], p[..., 2]) - 0.075 * (1 - (p[..., 1] - 0.055) / 0.2)) * 0.9, 0.055 - p[..., 1]], axis=0), lambda q: [["#d86c9c", "#f0b040", "#58e0d8"][int((y * 26 + np.arctan2(x, z) * 0.95)) % 3] for x, y, z in q], CLOTH, 5200),
                  (grow(ball((0, 0.255, 0), (0.02, 0.02, 0.02)), ripple(0.004, (300, 220, 0), (0, 250, 330))), "#f0e8dc", CLOTH, 500)],
    }
    for name, parts in hats.items():
        if wanted in "hat_" + name:
            write("hat_" + name, [solid(f, lim[0], (0.27, 0.29, 0.27), 0.0052, c, parts[0][2], n) for f, c, _, n in parts])


if __name__ == "__main__":
    wanted = sys.argv[1] if len(sys.argv) > 1 else ""
    for make in (make_mannequins, make_rails, make_stacks, make_shoes, make_hats, make_curtain):
        make(wanted)
