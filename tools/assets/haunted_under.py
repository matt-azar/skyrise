#!/usr/bin/env python3
"""Sculpts the stone and bone of the Merrow House's cellar, and paints its moth.

  tools/assets/haunted_under.py            Make everything
  tools/assets/haunted_under.py skull moth Only these

Needs fast-simplification and scikit-image. Statues are distance fields: rounded parts melted together, then skinned. They
go to game/props/haunted/under/*.obj for scripts to load. The crypt's vault, the
coal and the boiler's face are art/models/haunted_under_*/, which take baked light.
"""
import json
import math
import struct
import sys
from pathlib import Path

import fast_simplification
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[2]
PARTS = ROOT / "game/props/haunted/under"
MODELS = ROOT / "art/models"
PAINT = ROOT / "art/textures/haunted_under"
dice = np.random.default_rng(65)


# --- Distance fields. P is an array of points, (..., 3).

def melt(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def carve(a, b, k):
    """Takes b out of a."""
    return -melt(-a, b, k)


def egg(P, at, r):
    q = P - np.array(at)
    r = np.array(r, float)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def limb(P, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((P - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(P - (a + t[..., None] * ab), axis=-1) - (ra + (rb - ra) * t)


def slab(P, at, half, r=0.01):
    q = np.abs(P - np.array(at)) - np.array(half) + r
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def turned(P, at, degrees, axis="z"):
    """Points in the space of something turned about a point."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    q = P - np.array(at)
    x, y, z = q[..., 0], q[..., 1], q[..., 2]
    if axis == "z":
        return np.stack([c * x + s * y, -s * x + c * y, z], -1)
    if axis == "x":
        return np.stack([x, c * y + s * z, -s * y + c * z], -1)
    return np.stack([c * x - s * z, y, s * x + c * z], -1)


def skin(field, low, high, step, most):
    """The surface of a field as (points, normals, triangles), with at most so many triangles."""
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    d = field(grid)
    d = np.pad(d[1:-1, 1:-1, 1:-1], 1, constant_values=step)
    points, tris, _n, _v = marching_cubes(d, 0.0)
    if len(tris) > most:
        points, tris = fast_simplification.simplify(points.astype(np.float32), tris.astype(np.int32), target_count=most)
    slope = np.stack([map_coordinates(g, points.T, order=1) for g in np.gradient(gaussian_filter(d, 0.6))], -1)
    normals = slope / np.maximum(np.linalg.norm(slope, axis=1, keepdims=True), 1e-9)
    a, b, c = points[tris[:, 0]], points[tris[:, 1]], points[tris[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    tris = tris[area > 1e-4]
    points = points * step + np.array(low)
    # How deep each point lies in a hollow, for darker folds and eyes.
    lit = np.ones(len(points))
    for far, weight in ((step * 1.6, 0.5), (step * 4, 0.35), (step * 9, 0.25)):
        out = field(points[None, None] + normals[None, None] * far)[0, 0]
        lit -= weight * np.clip(1 - out / far, 0, 1)
    return points, normals, tris, np.clip(lit, 0.12, 1)


def wound(points, normals, tris):
    """Triangles in the order glTF and OBJ want, seen from outside."""
    a, b, c = (points[tris[:, i]] for i in range(3))
    wrong = np.einsum("ij,ij->i", np.cross(b - a, c - a), normals[tris].sum(1)) < 0
    tris = tris.copy()
    tris[wrong] = tris[wrong][:, [0, 2, 1]]
    return tris


def obj(name, points, normals, tris, lit):
    tris = wound(points, normals, tris) + 1
    with open(PARTS / f"{name}.obj", "w") as f:
        f.write(f"# Made by tools/assets/haunted_under.py\no {name}\n")
        f.writelines("v %.4f %.4f %.4f %.2f %.2f %.2f\n" % (*p, c, c ** 1.08, c ** 1.2) for p, c in zip(points, lit))
        f.writelines("vn %.3f %.3f %.3f\n" % tuple(n) for n in normals)
        f.writelines("f %d//%d %d//%d %d//%d\n" % (a, a, b, b, c, c) for a, b, c in tris)
    print(name, len(tris), "triangles", (PARTS / f"{name}.obj").stat().st_size // 1024, "KB")


def gltf(name, parts):
    """parts: {material name: (points, normals, triangles)}."""
    folder = MODELS / name
    folder.mkdir(parents=True, exist_ok=True)
    blob, views, accessors, primitives = b"", [], [], []

    def put(data, target, kind, component, **more):
        nonlocal blob
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(data), target=target))
        blob += data + b"\0" * (-len(data) % 4)
        accessors.append(dict(bufferView=len(views) - 1, componentType=component, type=kind, **more))
        return len(accessors) - 1

    for i, (points, normals, tris) in enumerate(parts.values()):
        tris = wound(points, normals, tris)
        p, n = points.astype("<f4"), normals.astype("<f4")
        at = put(p.tobytes(), 34962, "VEC3", 5126, count=len(p), min=p.min(0).tolist(), max=p.max(0).tolist())
        up = put(n.tobytes(), 34962, "VEC3", 5126, count=len(n))
        order = put(tris.astype("<u4").tobytes(), 34963, "SCALAR", 5125, count=tris.size)
        primitives.append(dict(attributes=dict(POSITION=at, NORMAL=up), indices=order, material=i))
        print(name, len(tris), "triangles")
    (folder / f"{name}.bin").write_bytes(blob)
    (folder / f"{name}.gltf").write_text(json.dumps(dict(
        asset=dict(version="2.0", generator="tools/assets/haunted_under.py"), scene=0, scenes=[dict(nodes=[0])],
        nodes=[dict(name=name, mesh=0)], meshes=[dict(name=name, primitives=primitives)],
        materials=[dict(name=m, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=0.8)) for m in parts],
        buffers=[dict(uri=f"{name}.bin", byteLength=len(blob))], bufferViews=views, accessors=accessors)))
    settings = folder / f"{name}.gltf.import"
    outside = {m: {"use_external/enabled": True, "use_external/path": f"res://art/materials/{m}.tres"} for m in parts}
    if not settings.exists(): # Godot fills in the rest.
        settings.write_text('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[params]\n\n'
                            "meshes/light_baking=2\nmeshes/lightmap_texel_size=0.12\nmeshes/generate_lods=false\n"
                            f'_subresources={json.dumps({"materials": outside}).replace("True", "true")}\n')


def join(*meshes):
    points, normals, tris, first = [], [], [], 0
    for p, n, t in meshes:
        points.append(p)
        normals.append(n)
        tris.append(t + first)
        first += len(p)
    return np.concatenate(points), np.concatenate(normals), np.concatenate(tris)


# --- The mourner: a veiled woman with a moth's wings folded behind her.

def robe(P, folds=11, hem=0.33):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    around = np.arctan2(x, z)
    r = np.interp(y, [0.0, 0.1, 0.5, 0.95, 1.12, 1.35, 1.47, 1.56], [hem, hem - 0.03, 0.235, 0.165, 0.145, 0.185, 0.13, 0.06])
    deep = np.interp(y, [0, 0.5, 1.0, 1.3], [0.032, 0.02, 0.008, 0.0])
    r = r + deep * np.sin(folds * around + 2.2 * np.sin(y * 2.3) + 0.8 * np.sin(3 * around))
    d = (np.sqrt((x / 1.12) ** 2 + (z / 0.88) ** 2) - r) * 0.75
    return np.maximum(np.maximum(d, y - 1.55), -y)


def wing(P, side):
    q = P * np.array([side, 1, 1])
    lift = q[..., 0] * 0.32 # Swept back.
    q = np.stack([q[..., 0], q[..., 1], q[..., 2] + 0.17 + lift], -1)
    fore = turned(q, (0.42, 1.33, 0), 32)
    hind = turned(q, (0.32, 0.82, 0), -48)
    f = (np.sqrt((fore[..., 0] / 0.46) ** 2 + ((fore[..., 1] + 0.05 * np.sin(fore[..., 0] * 5)) / 0.235) ** 2) - 1) * 0.2
    h = (np.sqrt((hind[..., 0] / 0.38) ** 2 + (hind[..., 1] / 0.235) ** 2) - 1) * 0.2
    outline = np.minimum(f, h)
    vein = 0.006 * np.sin(np.arctan2(q[..., 1] - 1.1, q[..., 0] + 0.05) * 26)
    eye = np.hypot(fore[..., 0] - 0.12, fore[..., 1]) # A ring on each forewing, like a moth's eye.
    vein = np.where(eye < 0.1, 0.008 * np.cos(eye * 90), vein)
    return np.maximum(outline, np.abs(q[..., 2]) - 0.02 - vein)


def head(P, at, bow=0.0, veil=True):
    q = turned(P, at, bow, "x")
    skull = egg(q, (0, 0, 0), (0.078, 0.112, 0.095))
    face = melt(skull, egg(q, (0, -0.075, 0.035), (0.045, 0.04, 0.045)), 0.04)
    face = melt(face, limb(q, (0, 0.012, 0.092), (0, -0.022, 0.112), 0.007, 0.012), 0.016)
    for side in (-1, 1):
        face = carve(face, egg(q, (side * 0.034, 0.012, 0.103), (0.022, 0.014, 0.018)), 0.018)
        face = melt(face, egg(q, (side * 0.034, 0.008, 0.084), (0.018, 0.011, 0.012)), 0.006)
    face = melt(face, egg(q, (0, -0.052, 0.088), (0.02, 0.007, 0.012)), 0.01)
    if not veil:
        return face
    hood = egg(q, (0, 0.012, -0.02), (0.118, 0.142, 0.13))
    hood = carve(hood, egg(q, (0, -0.02, 0.13), (0.076, 0.12, 0.13)), 0.02)
    return np.minimum(face, hood)


def hand(P, at, along, spread=0.0):
    """A mitten of four fingers with a thumb, laid from the wrist along a direction."""
    at, along = np.array(at, float), np.array(along, float)
    along /= np.linalg.norm(along)
    side = np.cross(along, [0, 0, 1.0])
    if np.linalg.norm(side) < 0.1:
        side = np.array([1.0, 0, 0])
    side /= np.linalg.norm(side)
    d = limb(P, at, at + along * 0.07, 0.027, 0.03)
    for i in range(4):
        root = at + along * 0.075 + side * (i - 1.5) * 0.0165
        d = melt(d, limb(P, root, root + along * (0.085 - 0.007 * abs(i - 1.4)) + side * (i - 1.5) * spread, 0.0098, 0.0075), 0.006)
    return d


def mourner(pose):
    def field(P):
        d = robe(P)
        d = melt(d, head(P, (0, 1.625, 0.03 if pose != "weep" else 0.05), {"weep": 24, "wait": 10, "give": 0}[pose]), 0.05)
        d = melt(d, egg(P, (0, 1.44, -0.05), (0.2, 0.09, 0.1)), 0.06) # The veil on her shoulders.
        for s in (-1, 1):
            shoulder = (s * 0.17, 1.4, -0.01)
            if pose == "weep":
                elbow, wrist, way = (s * 0.21, 1.2, 0.17), (s * 0.075, 1.47, 0.205), (-s * 0.25, 1, -0.12)
            elif pose == "wait":
                elbow, wrist, way = (s * 0.23, 1.12, 0.04), (s * 0.06, 1.03, 0.2), (-s * 0.6, -0.5, 0.25)
            elif s > 0:
                elbow, wrist, way = (0.24, 1.17, 0.12), (0.17, 1.2, 0.4), (-0.15, 0.12, 1)
            else:
                elbow, wrist, way = (-0.23, 1.12, 0.04), (-0.05, 1.22, 0.2), (0.7, 0.4, 0.1)
            d = melt(d, limb(P, shoulder, elbow, 0.062, 0.055), 0.05)
            sleeve = limb(P, elbow, wrist, 0.056, 0.05)
            hang = limb(P, np.array(elbow) - [0, 0.02, 0], np.array(wrist) - [0, 0.09, 0.02], 0.045, 0.03)
            d = melt(d, melt(sleeve, hang, 0.05), 0.04)
            d = melt(d, hand(P, wrist, way), 0.012)
            d = np.minimum(d, wing(P, s))
        return melt(d, slab(P, (0, 0.03, 0), (0.36, 0.035, 0.32), 0.015), 0.02)
    mesh = skin(field, (-0.95, -0.02, -0.55), (0.95, 1.83, 0.62), 0.0125, 13000)
    obj(f"mourner_{pose}", *mesh)


def mourner_weep(): mourner("weep")
def mourner_wait(): mourner("wait")
def mourner_give(): mourner("give")


# --- The effigies, lying along x with the head to the west. Made standing, then laid down.

def laid(mesh):
    p, n, t, lit = mesh
    flip = lambda v: np.stack([v[:, 1], v[:, 2], v[:, 0]], -1)
    return flip(p) - np.array([0.86, 0, 0]), flip(n), t, lit


def effigy_adelaide():
    def field(P):
        y = P[..., 1]
        x, z = P[..., 0], P[..., 2]
        r = np.interp(y, [0, 0.05, 0.5, 0.95, 1.1, 1.35, 1.47, 1.56], [0.2, 0.26, 0.23, 0.17, 0.15, 0.19, 0.13, 0.06])
        r = r + np.interp(y, [0, 0.8, 1.1], [0.018, 0.012, 0]) * np.sin(x * 60 + 2 * np.sin(y * 3))
        d = (np.sqrt((x / 1.15) ** 2 + (z / 0.72) ** 2) - r) * 0.7
        d = np.maximum(np.maximum(d, y - 1.55), -y)
        d = melt(d, head(P, (0, 1.63, 0.015), 0, False), 0.035)
        d = melt(d, egg(P, (0, 1.66, -0.02), (0.1, 0.12, 0.09)), 0.02) # Hair, pinned up.
        d = np.minimum(d, head(P, (0, 1.63, 0.03), 0, False))
        for s in (-1, 1):
            d = melt(d, limb(P, (s * 0.17, 1.4, 0), (s * 0.235, 1.14, 0.02), 0.058, 0.05), 0.04)
            for k in (0, 1): # Shoes under the hem.
                d = melt(d, limb(P, (s * 0.06, 0.02, 0.0), (s * 0.075, -0.02, 0.13), 0.035, 0.03), 0.015) if k else d
        d = melt(d, limb(P, (-0.06, 1.505, 0.06), (0.06, 1.505, 0.06), 0.022, 0.022), 0.015) # A high collar.
        d = np.maximum(d, -(z + 0.13))
        return np.minimum(d, slab(P, (0, 1.66, -0.13), (0.24, 0.15, 0.055), 0.045))
    obj("effigy_adelaide", *laid(skin(field, (-0.34, -0.1, -0.22), (0.34, 1.86, 0.3), 0.0115, 9000)))


def effigy_josiah():
    def field(P):
        x, y, z = P[..., 0], P[..., 1], P[..., 2]
        d = egg(P, (0, 1.2, 0), (0.21, 0.34, 0.135))
        d = melt(d, egg(P, (0, 0.95, 0.02), (0.19, 0.22, 0.13)), 0.08)
        for s in (-1, 1):
            d = melt(d, limb(P, (s * 0.09, 0.9, 0), (s * 0.08, 0.08, 0), 0.09, 0.055), 0.03)
            d = melt(d, limb(P, (s * 0.08, 0.03, 0.0), (s * 0.1, 0.0, 0.16), 0.045, 0.04), 0.02)
            d = melt(d, limb(P, (s * 0.19, 1.4, 0), (s * 0.25, 1.12, 0.03), 0.065, 0.055), 0.03)
            d = melt(d, limb(P, (s * 0.25, 1.12, 0.03), (s * 0.05, 1.13, 0.17), 0.052, 0.04), 0.02)
            d = melt(d, hand(P, (s * 0.06, 1.13, 0.17), (-s, 0.25, 0)), 0.01)
            d = melt(d, limb(P, (s * 0.02, 1.47, 0.12), (s * 0.1, 1.25, 0.14), 0.02, 0.03), 0.012) # Lapels.
        coat = (np.sqrt((x / 0.24) ** 2 + (z / 0.13) ** 2) - 1) * 0.12
        d = melt(d, np.maximum(np.maximum(coat, y - 1.1), 0.52 - y + 0.12 * np.abs(x) / 0.24), 0.04)
        d = np.minimum(d, head(P, (0, 1.64, 0.03), 0, False))
        for s in (-1, 1): # A beard in two waves.
            d = melt(d, limb(P, (s * 0.045, 1.6, 0.09), (s * 0.012, 1.44, 0.14), 0.035, 0.018), 0.018)
            d = melt(d, limb(P, (0, 1.595, 0.135), (s * 0.05, 1.58, 0.12), 0.012, 0.007), 0.008)
        d = np.maximum(d, -(z + 0.13))
        hat = np.minimum(np.maximum(np.hypot(x, y - 0.76) - 0.085, np.abs(z - 0.25) - 0.085), np.maximum(np.hypot(x, y - 0.76) - 0.14, np.abs(z - 0.17) - 0.012))
        d = np.minimum(d, hat)
        return np.minimum(d, slab(P, (0, 1.66, -0.13), (0.24, 0.15, 0.055), 0.045))
    obj("effigy_josiah", *laid(skin(field, (-0.36, -0.1, -0.22), (0.36, 1.86, 0.37), 0.0115, 9000)))


def effigy_hands():
    """Adelaide's hands, which are not always as they were."""
    def pair(elbow, wrist, way, extra=None):
        def field(P):
            d = np.full(P.shape[:-1], 9.0)
            for s in (-1, 1):
                e, w, a = ([v * (s if i == 0 else 1) for i, v in enumerate(q)] if not callable(q) else q(s) for q in (elbow, wrist, way))
                d = np.minimum(d, melt(limb(P, e, w, 0.047, 0.036), hand(P, w, a), 0.012))
            return d if extra is None else np.minimum(d, extra(P))
        return field

    def lily(P):
        d = limb(P, (0.02, 0.86, 0.2), (-0.02, 1.32, 0.2), 0.009, 0.007)
        for i in range(6):
            a = i * math.pi / 3
            tip = np.array([-0.025 + math.cos(a) * 0.06, 1.44 + 0.02 * math.sin(a), 0.21 + math.sin(a) * 0.045])
            d = melt(d, limb(P, (-0.02, 1.33, 0.2), tip, 0.014, 0.006), 0.012)
        return d

    poses = {
        "pray": pair((0.235, 1.14, 0.03), (0.05, 1.18, 0.15), (-0.32, 0.75, 0.6)),
        "crossed": pair((0.235, 1.14, 0.03), lambda s: (s * 0.03, 1.27 + 0.02 * s, 0.155 + 0.012 * s), lambda s: (-s, 0.5, 0.0)),
        "lily": pair((0.235, 1.14, 0.03), lambda s: (s * 0.07, 1.06 + 0.05 * s, 0.175), lambda s: (-s, 0.1, 0.18), lily),
        "point": lambda P: np.minimum(
            np.minimum(melt(limb(P, (-0.235, 1.14, 0.03), (-0.05, 1.13, 0.16), 0.047, 0.036), hand(P, (-0.05, 1.13, 0.16), (1, 0.2, 0)), 0.012),
                       limb(P, (0.235, 1.14, 0.03), (0.3, 1.1, 0.27), 0.047, 0.034)),
            np.minimum(melt(limb(P, (0.3, 1.1, 0.27), (0.31, 1.08, 0.35), 0.03, 0.03), limb(P, (0.31, 1.085, 0.35), (0.325, 1.06, 0.46), 0.011, 0.008), 0.012),
                       limb(P, (0.3, 1.07, 0.34), (0.285, 1.09, 0.38), 0.018, 0.014))),
    }
    for name, field in poses.items():
        obj(f"hands_{name}", *laid(skin(field, (-0.36, 0.78, -0.06), (0.4, 1.56, 0.52), 0.0065, 1800)))


# --- Bones

def skull_field(P):
    d = egg(P, (0, 0.115, -0.018), (0.071, 0.068, 0.088))
    d = melt(d, egg(P, (0, 0.08, 0.035), (0.055, 0.05, 0.045)), 0.03)
    for s in (-1, 1):
        d = melt(d, limb(P, (s * 0.05, 0.068, 0.045), (s * 0.066, 0.072, -0.01), 0.01, 0.007), 0.012)
        d = melt(d, limb(P, (s * 0.012, 0.104, 0.071), (s * 0.05, 0.1, 0.057), 0.009, 0.007), 0.012)
        d = carve(d, egg(P, (s * 0.028, 0.083, 0.072), (0.019, 0.0165, 0.032)), 0.008)
        d = carve(d, egg(P, (s * 0.075, 0.095, 0.01), (0.016, 0.03, 0.03)), 0.02)
    d = carve(d, egg(P, (0, 0.056, 0.085), (0.0095, 0.015, 0.024)), 0.006)
    teeth = 0.0022 * np.cos(P[..., 0] * 620)
    d = melt(d, (np.sqrt((P[..., 0] / 0.034) ** 2 + ((P[..., 2] - 0.036) / 0.042) ** 2) - 1) * 0.032 + np.maximum(np.abs(P[..., 1] - 0.03) - 0.017, 0) * 2 + teeth, 0.01)
    return d


def skull():
    obj("skull", *skin(skull_field, (-0.09, 0.0, -0.12), (0.09, 0.2, 0.1), 0.0045, 1500))


def skull_front():
    """Only what shows in a niche, for the hundreds of them."""
    obj("skull_front", *skin(lambda P: np.maximum(skull_field(P), -0.022 - P[..., 2]), (-0.096, 0.0, -0.05), (0.096, 0.204, 0.11), 0.0055, 300))


def bone_end():
    """The knuckle of a long bone, laid pointing out of a wall."""
    def field(P):
        d = limb(P, (0, 0, -0.05), (0, 0, 0.0), 0.016, 0.019)
        return melt(melt(d, egg(P, (-0.015, 0, 0.012), (0.018, 0.02, 0.02)), 0.008), egg(P, (0.015, 0, 0.012), (0.018, 0.02, 0.02)), 0.008)
    obj("bone_end", *skin(field, (-0.045, -0.03, -0.04), (0.045, 0.03, 0.04), 0.006, 70))


# --- Stone and coal that take baked light

def vault():
    """One bay and a half of the crypt's ceiling: 4.8 m by 3.64 m, from 1.95 m up to 3.32 m."""
    wide, deep, low, rise, n = 4.8, 3.6375, 1.95, 1.37, 18
    curve = lambda u: np.maximum(1 - np.abs(u) ** 1.55, 0) ** 0.72
    points, normals, tris = [], [], []
    ticks = np.sin(np.linspace(-1, 1, n + 1) * math.pi / 2) # Finer where it is steep.
    for i in range(n):
        for j in range(n):
            for half in (0, 1):
                same = (i < n / 2) == (j < n / 2)
                quad = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                tri = ([quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]])[half] if same else ([quad[0], quad[1], quad[3]], [quad[1], quad[2], quad[3]])[half]
                u = np.array([[ticks[a], ticks[c]] for a, c in tri])
                along_x = abs(u[:, 0].mean()) < abs(u[:, 1].mean()) # Which barrel this piece belongs to.
                k = 0 if along_x else 1
                h = curve(u[:, k])
                first = len(points)
                for m in range(3):
                    x, z = u[m, 0] * wide / 2, u[m, 1] * deep / 2
                    e = 1e-3
                    at = np.clip(u[m, k], -0.985, 0.985)
                    slope = (curve(at + e) - curve(at - e)) / (2 * e) * rise / ((wide if along_x else deep) / 2)
                    normal = np.array([slope, -1, 0.0]) if along_x else np.array([0.0, -1, slope])
                    points.append([x, low + rise * h[m], z])
                    normals.append(normal / np.linalg.norm(normal))
                tris.append([first, first + 1, first + 2])
    gltf("haunted_under_vault", {"haunted_stone": (np.array(points), np.array(normals), np.array(tris))})


def lump(at, size):
    """A broken piece with flat faces."""
    from scipy.spatial import ConvexHull
    p = dice.normal(size=(11, 3))
    p = p / np.linalg.norm(p, axis=1, keepdims=True) * dice.uniform(0.75, 1.1, (11, 1)) * size
    hull = ConvexHull(p)
    points = p[hull.simplices].reshape(-1, 3)
    normals = np.repeat(hull.equations[:, :3], 3, axis=0)
    return points + np.array(at), normals, np.arange(len(points)).reshape(-1, 3)


def heap(name, wide, deep, high, lumps):
    """Coal thrown against a wall at -z, with loose pieces around its foot."""
    n = 26
    xs, zs = np.linspace(-1, 1, n), np.linspace(0, 1, n)
    rough = gaussian_filter(dice.normal(size=(n, n)), 0.7)
    X, Z = np.meshgrid(xs, zs, indexing="ij")
    r = np.sqrt(X ** 2 + (Z * 0.98) ** 2)
    H = high * np.clip(1 - r, 0, 1) ** 0.85 + rough * 0.07 * (r < 0.98)
    H = np.where(r >= 0.99, -0.03, np.maximum(H, -0.02))
    P = np.stack([X * wide / 2, H, Z * deep], -1)
    pieces = []
    points = []
    for i in range(n - 1):
        for j in range(n - 1):
            a, b, c, d = P[i, j], P[i + 1, j], P[i + 1, j + 1], P[i, j + 1]
            if max(a[1], b[1], c[1], d[1]) > -0.015:
                points += [a, b, c, a, c, d]
    points = np.array(points)
    f = points.reshape(-1, 3, 3)
    normal = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0])
    normal *= np.sign(normal[:, 1:2] + 1e-9)
    normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-9
    pieces.append((points, np.repeat(normal, 3, axis=0), np.arange(len(points)).reshape(-1, 3)))
    for _ in range(lumps):
        a, far = dice.uniform(0, math.pi), dice.uniform(0.15, 1.12) ** 0.8
        x, z = math.cos(a) * far, max(math.sin(a) * far, 0.03)
        size = dice.uniform(0.03, 0.085)
        pieces.append(lump((x * wide / 2, high * max(1 - math.hypot(x, z), 0) ** 0.85 + size * 0.3, z * deep), size))
    gltf(name, {"haunted_under_coal": join(*pieces)})


def coal_large(): heap("haunted_under_heap", 3.0, 2.3, 1.45, 190)
def coal_small(): heap("haunted_under_scrap", 1.3, 0.75, 0.42, 70)


def boiler_face():
    """The front of the furnace: heavy brows, cheeks, and a jaw around its door. Faces +z."""
    n, m = 72, 78
    xs, ys = np.linspace(-1.08, 1.08, n), np.linspace(0.12, 2.5, m)
    X, Y = np.meshgrid(xs, ys, indexing="ij")
    bump = lambda x, y, rx, ry, h, p=2: h * np.exp(-(np.abs((X - x) / rx) ** p + np.abs((Y - y) / ry) ** p))
    Z = 0.42 * np.sqrt(np.clip(1 - (X / 1.1) ** 2, 0, 1)) + 0.0
    for s in (-1, 1):
        Z += bump(s * 0.62, 1.32, 0.26, 0.24, 0.2) # Cheeks.
        ridge = 2.02 - 0.2 * np.abs(X) + 0.1 * np.exp(-((np.abs(X) - 0.5) / 0.2) ** 2)
        Z += 0.13 * np.exp(-((Y - ridge) / 0.085) ** 2) * (np.abs(X) < 0.98) / 2
        Z -= bump(s * 0.45, 1.72, 0.27, 0.2, 0.16, 4) # Sockets.
    Z += bump(0, 1.6, 0.13, 0.36, 0.2) + bump(0, 1.36, 0.2, 0.13, 0.13) # A nose.
    Z += bump(0, 0.75, 0.86, 0.55, 0.13, 6) # The jaw the door sits in.
    Z += bump(0, 0.2, 0.7, 0.12, 0.08)
    P = np.stack([X, Y, Z], -1)
    gx, gy = np.gradient(Z, xs, ys)
    N = np.stack([-gx, -gy, np.ones_like(Z)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    index = np.arange(n * m).reshape(n, m)
    a, b, c, d = index[:-1, :-1].ravel(), index[1:, :-1].ravel(), index[1:, 1:].ravel(), index[:-1, 1:].ravel()
    gltf("haunted_under_face", {"haunted_under_castiron": (P.reshape(-1, 3), N.reshape(-1, 3), np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)]))})


# --- Paint

def moth():
    """The house's moth as a stencil, white on nothing. The guide marks and the tombs use it."""
    k = 4
    w = 512 * k
    im = Image.new("L", (w, w), 0)
    d = ImageDraw.Draw(im)
    f = lambda pts: [((0.5 + x / 2) * w, (0.5 - y / 2) * w) for x, y in pts]
    for s in (-1, 1):
        fore = [(0.05, 0.34), (0.3, 0.6), (0.72, 0.74), (0.94, 0.68), (0.9, 0.42), (0.74, 0.16), (0.5, 0.02), (0.2, 0.0), (0.05, 0.1)]
        hind = [(0.06, 0.04), (0.3, -0.04), (0.56, -0.1), (0.66, -0.32), (0.56, -0.58), (0.38, -0.7), (0.2, -0.5), (0.08, -0.2)]
        for shape in (fore, hind):
            p = np.array(shape)
            t = np.linspace(0, len(p), 160, endpoint=False)
            pts = []
            for q in t: # Catmull-Rom, closed.
                i, u = int(q), q - int(q)
                a, b, c, e = (p[(i + o) % len(p)] for o in (-1, 0, 1, 2))
                pts.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - e) * u * u + (3 * b - a - 3 * c + e) * u ** 3))
            d.polygon(f([(x * s, y) for x, y in pts]), fill=255)
        d.ellipse([f([(s * 0.62 - 0.12, 0.54)])[0], f([(s * 0.62 + 0.12, 0.3)])[0]] if False else [*f([(s * 0.62 - 0.11, 0.52)])[0], *f([(s * 0.62 + 0.11, 0.3)])[0]], fill=0)
        d.ellipse([*f([(s * 0.62 - 0.055, 0.465)])[0], *f([(s * 0.62 + 0.055, 0.355)])[0]], fill=255)
        d.line(f([(s * 0.1, 0.22), (s * 0.46, 0.38)]), fill=0, width=9 * k)
        d.line(f([(s * 0.12, 0.12), (s * 0.6, 0.18)]), fill=0, width=7 * k)
        d.line(f([(s * 0.12, -0.08), (s * 0.44, -0.5)]), fill=0, width=8 * k)
        d.line(f([(s * 0.03, 0.44), (s * 0.12, 0.66), (s * 0.24, 0.8)]), fill=255, width=9 * k)
    d.line(f([(0, 0.48), (0, -0.5)]), fill=0, width=46 * k)
    d.ellipse([*f([(-0.07, 0.5)])[0], *f([(0.07, 0.34)])[0]], fill=255)
    d.ellipse([*f([(-0.065, 0.33)])[0], *f([(0.065, -0.46)])[0]], fill=255)
    for y in (0.0, -0.12, -0.24, -0.34):
        d.line(f([(-0.08, y), (0.08, y)]), fill=0, width=6 * k)
    im = im.resize((512, 512), Image.LANCZOS)
    worn = gaussian_filter(dice.normal(size=(512, 512)), 2.2)
    worn = np.clip(1.15 - np.maximum(worn / worn.std() - 1.1, 0) * 1.3, 0, 1)
    a = np.asarray(im) / 255.0 * worn
    out = np.dstack([np.full((512, 512, 3), 255.0), a * 255]).astype(np.uint8)
    PAINT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out, "RGBA").save(PAINT / "moth.png", optimize=True)


def cobweb():
    """A web across an upper corner: threads from the top left, and rounds that sag between them."""
    w = 1024
    im = Image.new("L", (w, w), 0)
    d = ImageDraw.Draw(im)
    turns = [math.radians(a + dice.uniform(-4, 4)) for a in (2, 15, 29, 44, 58, 73, 88)]
    long = [w * dice.uniform(0.75, 0.97) for _ in turns]
    at = lambda a, r: (4 + math.cos(a) * r, 4 + math.sin(a) * r)
    for a, r in zip(turns, long):
        d.line([at(a, 0), at(a, r)], fill=200, width=4)
    r = 60.0
    while r < w * 0.8:
        for i in range(len(turns) - 1):
            if dice.random() < 0.13:
                continue
            a, c = turns[i], turns[i + 1]
            p0, p1 = at(a, r * dice.uniform(0.97, 1.03)), at(c, r * dice.uniform(0.97, 1.03))
            mid = at((a + c) / 2, r * 0.87)
            d.line([((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * mid[0] + t * t * p1[0], (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * mid[1] + t * t * p1[1]) for t in np.linspace(0, 1, 12)], fill=int(dice.uniform(90, 190)), width=3)
        r *= 1.16
        r += 8
    dust = Image.fromarray((np.clip(gaussian_filter(dice.normal(size=(w, w)), 5) * 3.2, 0, 1) * 60).astype(np.uint8))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.8))).astype(float) + np.asarray(im.filter(ImageFilter.GaussianBlur(14))).astype(float) * 1.3 * np.asarray(dust) / 60
    a = np.asarray(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS))
    Image.fromarray(np.dstack([np.full((512, 512, 3), 255, np.uint8), a]), "RGBA").save(PAINT / "cobweb.png", optimize=True)


def handprint():
    """A small hand, pressed in coal dust."""
    w = 512
    im = Image.new("L", (w, w), 0)
    d = ImageDraw.Draw(im)
    d.ellipse([150, 235, 350, 440], fill=255)
    for x0, y0, x1, y1, r in ((180, 300, 128, 118, 25), (225, 280, 208, 58, 27), (275, 280, 288, 62, 26), (320, 300, 362, 122, 23), (335, 370, 452, 268, 28)):
        for t in np.linspace(0, 1, 40):
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    grain = gaussian_filter(dice.normal(size=(w, w)), 1.6)
    rub = gaussian_filter(dice.normal(size=(w, w)), 18)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(4))) / 255.0 * np.clip(0.75 + grain / grain.std() * 0.22 + rub / rub.std() * 0.22, 0, 1)
    out = Image.fromarray(np.dstack([np.full((w, w, 3), 255, np.uint8), (a * 255).astype(np.uint8)]), "RGBA").resize((256, 256), Image.LANCZOS)
    out.save(PAINT / "hand.png", optimize=True)


def washing():
    """A nightgown and a pair of stockings, cut out for the drying line."""
    def cloth(name, wide, high, shapes, hem):
        k = 2
        im = Image.new("L", (wide * k, high * k), 0)
        d = ImageDraw.Draw(im)
        for points in shapes:
            d.polygon([(x * wide * k, y * high * k) for x, y in points], fill=255)
        a = np.asarray(im.resize((wide, high), Image.LANCZOS))
        X, Y = np.meshgrid(np.linspace(0, 1, wide), np.linspace(0, 1, high))
        folds = 0.9 + 0.07 * np.sin(X * 34 + 2 * np.sin(Y * 5)) * np.clip(Y * 1.6, 0, 1) + 0.03 * gaussian_filter(dice.normal(size=(high, wide)), 6) * 20
        for y in hem:
            folds *= 1 - 0.18 * np.exp(-((Y - y) / 0.004) ** 2)
        c = np.clip(folds, 0, 1)[..., None] * np.array([232, 224, 206])
        Image.fromarray(np.dstack([c.astype(np.uint8), a]), "RGBA").save(PAINT / f"{name}.png", optimize=True)

    gown = [(0.36, 0.02), (0.42, 0.05), (0.58, 0.05), (0.64, 0.02), (0.78, 0.07), (0.99, 0.36), (0.9, 0.42), (0.74, 0.24), (0.7, 0.4), (0.86, 0.98), (0.7, 1.0), (0.5, 0.985), (0.3, 1.0), (0.14, 0.98), (0.3, 0.4), (0.26, 0.24), (0.1, 0.42), (0.01, 0.36), (0.22, 0.07)]
    cloth("nightgown", 384, 512, [gown], (0.12, 0.14, 0.92, 0.94))
    leg = lambda x: [(x, 0), (x + 0.24, 0), (x + 0.22, 0.45), (x + 0.21, 0.78), (x + 0.36, 0.93), (x + 0.33, 0.99), (x + 0.16, 0.98), (x + 0.05, 0.86), (x + 0.04, 0.45)]
    cloth("stockings", 160, 320, [leg(0.06), leg(0.56)], (0.05, 0.07))


MAKE = [mourner_weep, mourner_wait, mourner_give, effigy_adelaide, effigy_josiah, effigy_hands, skull, skull_front, bone_end, vault, coal_large, coal_small, boiler_face, moth, cobweb, handprint, washing]

if __name__ == "__main__":
    PARTS.mkdir(parents=True, exist_ok=True)
    for make in MAKE:
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
