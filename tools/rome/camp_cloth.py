#!/usr/bin/env python3
"""Makes the cloth of the Roman camp: tents, awnings, screens, a standard, a gown, tunics and shields.

  tools/rome/camp_cloth.py              All of them, into art/models/rome_camp/
  tools/rome/camp_cloth.py great_tent   Only one
  tools/rome/camp_cloth.py ghost        Caesar's ghost, which is simulated and takes a minute or two

Every sheet is a grid bent by a formula. The points' colors hold the cloth's tint, and their alpha how
much lamplight comes through from inside (game/props/rome/camp_canvas.gdshader). Needs numpy, and the
ghost needs what statues.py needs.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "models" / "rome_camp"
LINEN, OLD, CRIMSON, WOOL = (0.56, 0.47, 0.34), (0.40, 0.33, 0.24), (0.30, 0.022, 0.028), (0.50, 0.47, 0.42)
dice = np.random.default_rng(33)


def lumps(a, b, seed=0.0):
    """Smooth unevenness between -1 and 1."""
    return (np.sin(a * 1.7 + seed) * np.cos(b * 2.1 + seed * 1.3) + 0.6 * np.sin(a * 4.1 + b * 2.7 + seed * 2.1) + 0.35 * np.sin(b * 7.3 - a * 5.2 + seed)) / 1.95


class Cloth:
    def __init__(self, lamps=(), middle=(0, 0.8, 0)):
        self.middle = np.array(middle, float) # The front of every sheet faces away from here.
        self.v, self.n, self.uv, self.c, self.f, self.lamps, self.count = [], [], [], [], [], lamps, 0

    def sheet(self, nu, nv, at, tint=LINEN, mud=0.0, glow=1.0, shade=1.0, seed=0.0):
        """`at(u, v)` gives x, y, z for arrays from 0 to 1."""
        u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing="ij")
        p = np.stack([np.broadcast_to(np.asarray(q, float), u.shape) for q in at(u, v)], -1)
        du, dv = np.gradient(p, axis=0), np.gradient(p, axis=1)
        n = np.cross(du, dv)
        n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
        flip = ((p - self.middle) * n).sum(-1).mean() < 0
        if flip:
            n = -n
        # Length along the cloth, so that the weave is as wide everywhere.
        su = np.concatenate([np.zeros((1, nv + 1)), np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=-1), 0)])
        sv = np.concatenate([np.zeros((nu + 1, 1)), np.cumsum(np.linalg.norm(np.diff(p, axis=1), axis=-1), 1)], 1)
        su = np.broadcast_to(su.mean(1, keepdims=True), su.shape)
        # Folds are darker inside: how far each point lies behind its neighbors.
        bend = np.zeros(u.shape)
        q = np.pad(p, ((2, 2), (2, 2), (0, 0)), mode="edge")
        mean = (q[:-4, 2:-2] + q[4:, 2:-2] + q[2:-2, :-4] + q[2:-2, 4:]) / 4
        bend[2:-2, 2:-2] = ((mean - p) * n).sum(-1)[2:-2, 2:-2]
        dark = np.clip(1 - bend * 14, 0.6, 1.15) * shade * (0.93 + 0.09 * lumps(p[..., 0] * 1.3 + p[..., 2], p[..., 1] * 1.9, seed))
        color = np.array(tint)[None, None] * dark[..., None]
        if mud:
            wet = np.clip(1 - p[..., 1] / (0.42 + 0.12 * lumps(p[..., 0] * 3 + p[..., 2] * 3, 0 * u, seed)), 0, 1)[..., None] * mud
            color = color * (1 - wet) + np.array((0.075, 0.052, 0.034)) * wet
        light = np.zeros(u.shape)
        for lamp in self.lamps:
            way = np.array(lamp[:3]) - p
            far = np.linalg.norm(way, axis=-1)
            light += lamp[3] * (0.35 + 0.65 * np.abs((way * n).sum(-1)) / (far + 1e-6)) / (far * far + 0.55)
        alpha = np.clip(light * glow, 0, 1)
        ids = np.arange((nu + 1) * (nv + 1)).reshape(nu + 1, nv + 1) + self.count
        a, b, c, d = ids[:-1, :-1].ravel(), ids[1:, :-1].ravel(), ids[1:, 1:].ravel(), ids[:-1, 1:].ravel()
        tri = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
        self.f.append(tri[:, ::-1] if flip else tri)
        self.v.append(p.reshape(-1, 3))
        self.n.append(n.reshape(-1, 3))
        self.uv.append(np.stack([su, sv], -1).reshape(-1, 2))
        self.c.append(np.concatenate([np.clip(color, 0, 1), alpha[..., None]], -1).reshape(-1, 4))
        self.count += u.size
        return self


def write(name, cloth, material="canvas", light=2, texel=0.1):
    v, n, uv, c, f = (np.concatenate(q) for q in (cloth.v, cloth.n, cloth.uv, cloth.c, cloth.f))
    blob, views, accessors = b"", [], []
    for data, kind in ((v.astype("<f4"), "VEC3"), (n.astype("<f4"), "VEC3"), (uv.astype("<f4"), "VEC2"), (c.astype("<f4"), "VEC4"), (f.astype("<u4").reshape(-1), "SCALAR")):
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34963 if kind == "SCALAR" else 34962})
        accessors.append({"bufferView": len(views) - 1, "componentType": 5125 if kind == "SCALAR" else 5126, "count": len(data), "type": kind})
        blob += raw
    accessors[0].update(min=v.min(0).tolist(), max=v.max(0).tolist())
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
                       "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2, "COLOR_0": 3}, "indices": 4, "material": 0}]}],
                       "materials": [{"name": material, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    settings = path.with_suffix(".glb.import")
    if not settings.exists(): # Godot fills in the rest.
        outside = f"res://art/materials/rome_camp_{material}.tres"
        settings.write_text(f"""[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://art/models/rome_camp/{name}.glb"

[params]

nodes/apply_root_scale=true
nodes/root_scale=1.0
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking={light}
meshes/lightmap_texel_size={texel}
materials/extract=0
_subresources={{
"materials": {{
"{material}": {{
"use_external/enabled": true,
"use_external/fallback_path": "{outside}",
"use_external/path": "{outside}"
}}
}}
}}
""")
    print(name, len(f), "triangles", v.min(0).round(2).tolist(), v.max(0).round(2).tolist())


# --- Brutus's tent. 7.8 m wide and 8 m deep, its ridge along z and its door toward +z.

HALF, DEEP, RIDGE, EAVE, DOOR, DOOR_HIGH = 3.9, 4.0, 3.56, 2.12, 0.95, 2.3
LAMPS = ((-1.9, 1.0, 1.3, 0.55), (2.3, 1.5, 0.2, 0.45), (1.0, 1.0, -2.3, 0.4), (-2.6, 1.0, 2.9, 0.35))


def ridge_at(z):
    """The ridge hangs between its three poles."""
    t = (np.asarray(z) / DEEP + 1) % 1.0
    return RIDGE - 0.13 * 4 * t * (1 - t)


def eave_at(z):
    t = (np.asarray(z) + DEEP) / 2.0 % 1.0
    return EAVE - 0.09 * 4 * t * (1 - t)


def roof_at(x, z):
    """The height of the roof."""
    s = np.clip(np.abs(x) / HALF, 0, 1)
    seams = 0.016 * np.sin(np.asarray(z) * 2 * math.pi / 0.5) * np.sin(s * math.pi)
    return ridge_at(z) * (1 - s) + eave_at(z) * s - 0.19 * np.sin(math.pi * s ** 0.85) - seams


def hang(along, down, seed, deep=0.035, wide=0.42):
    """Vertical folds in a hanging cloth, deeper toward the ground."""
    a = along * 2 * math.pi / wide + 1.3 * np.sin(along * 1.9 + seed) + seed
    return deep * (0.25 + 0.75 * down) * (np.sin(a) + 0.35 * np.sin(a * 2.3 + seed)) + 0.05 * np.sin(along * 1.1 + seed) * np.sin(down * math.pi)


def great_tent():
    c = Cloth(LAMPS)
    over = 0.22 # The roof reaches past the walls.
    for side in (-1, 1):
        def roof(u, v, side=side):
            z = (u * 2 - 1) * (DEEP + over)
            return side * v * (HALF + 0.06), roof_at(v * HALF, np.clip(z, -DEEP, DEEP)) - 0.05 * np.clip(np.abs(z) - DEEP, 0, 1), z
        c.sheet(84, 18, roof, seed=side, shade=0.92)
        def skirt(u, v, side=side): # A valance with a scalloped, crimson edge.
            z = (u * 2 - 1) * (DEEP + over)
            t = (z + DEEP + over) / 0.5 % 1.0
            return side * (HALF + 0.07 + 0.03 * v + 0.018 * np.sin(z * 9)), eave_at(np.clip(z, -DEEP, DEEP)) - v * (0.2 + 0.09 * np.sin(math.pi * t)), z
        c.sheet(132, 3, skirt, CRIMSON, glow=0.5)
        def wall(u, v, side=side):
            z = (u * 2 - 1) * DEEP
            return side * (HALF + hang(z, v, side * 2.1)), eave_at(z) * (1 - v) + 0.01, z
        c.sheet(150, 10, wall, mud=0.85, seed=side * 3)
        def front(u, v, side=side): # Beside the door.
            x = DOOR + u * (HALF - DOOR)
            return side * x, (roof_at(x, DEEP) - 0.01) * (1 - v) + 0.01, DEEP + hang(x, v, side)
        c.sheet(60, 14, front, mud=0.9, seed=side * 5)
    c.sheet(16, 6, lambda u, v: ((u * 2 - 1) * DOOR, roof_at((u * 2 - 1) * DOOR, DEEP) * (1 - v) + (DOOR_HIGH - 0.05 * np.sin(math.pi * u)) * v, DEEP + 0.03 * v * np.sin(u * 14)), seed=9)
    c.sheet(130, 14, lambda u, v: ((u * 2 - 1) * HALF, (roof_at((u * 2 - 1) * HALF, -DEEP) - 0.01) * (1 - v) + 0.01, -DEEP + hang((u * 2 - 1) * HALF, v, 4.4)), mud=0.85, seed=7)
    # The porch: a square of cloth on two poles.
    c.sheet(26, 16, lambda u, v: ((u * 2 - 1) * 1.6, 2.72 - 0.34 * v - 0.13 * np.sin(math.pi * u) * np.sin(math.pi * v * 0.9 + 0.2) + 0.012 * np.sin(u * 40), DEEP + 0.06 + v * 1.5), OLD, glow=0.7, seed=2)
    c.sheet(52, 3, lambda u, v: ((u * 2 - 1) * 1.6, 2.38 - 0.13 * np.sin(math.pi * u) * 0.32 - v * (0.16 + 0.07 * np.sin(math.pi * (u * 8 % 1))), DEEP + 1.56 + 0.02 * v), CRIMSON, glow=0.4)
    return c


def flap(side, shut):
    """Half of the door's curtain, hung from the lintel: tied back to its post, or let down."""
    def at(u, v):
        if shut:
            x = -0.05 + u * (DOOR + 0.12)
            return side * x, DOOR_HIGH + 0.05 - v * (DOOR_HIGH + 0.03), 0.05 * side + hang(x, v, side + 2.0, 0.045, 0.3)
        tie = 0.5 # Where the cord is, from the top.
        close = np.where(v < tie, v / tie, 1 - 0.62 * (v - tie) / (1 - tie))
        close = np.sin(close * math.pi / 2) ** 1.4
        wide = 0.62 * (1 - close) + 0.13 * close
        x = DOOR + 0.04 - u * wide
        return side * x, DOOR_HIGH + 0.05 - v * (DOOR_HIGH + 0.02), 0.05 + (0.055 * np.sin(u * 2 * math.pi * 5 + v * 1.5)) * (0.6 + 0.4 * close) + 0.03 * close
    c = Cloth(middle=(0, 1, -9))
    c.sheet(44, 22, at, mud=0.9, seed=side)
    return c


# --- A soldiers' tent: 3.4 m wide, 3 m deep, low walls, its door toward +z.

def small_roof(x):
    s = np.clip(np.abs(x) / 1.7, 0, 1)
    return 2.42 * (1 - s) + 0.98 * s - 0.1 * np.sin(math.pi * s)


def small_tent(door):
    lamps = ((0.95, 0.75, -0.7, 0.42),) if door else ((-0.7, 0.5, -0.5, 0.12),)
    c = Cloth(lamps)
    for side in (-1, 1):
        c.sheet(34, 14, lambda u, v, side=side: (side * v * 1.76, small_roof(v * 1.7) - 0.05 * np.sin(math.pi * u) * (1 - 0.4 * v) - 0.012 * np.sin(u * 38), (u * 2 - 1) * 1.62), OLD, seed=side)
        c.sheet(56, 5, lambda u, v, side=side: (side * (1.7 + hang((u * 2 - 1) * 1.5, v, side, 0.025)), (0.98 - 0.04 * np.sin(math.pi * u)) * (1 - v) + 0.01, (u * 2 - 1) * 1.5), OLD, mud=0.95, seed=side * 2)
        if door:
            c.sheet(26, 12, lambda u, v, side=side: (side * (0.72 + u * 0.98), (small_roof(0.72 + u * 0.98) - 0.01) * (1 - v) + 0.01, 1.5 + hang(u * 1.0, v, side, 0.03)), OLD, mud=0.95, seed=side * 4)
            c.sheet(20, 12, lambda u, v, side=side: (side * (0.74 - 0.62 * (1 - v ** 0.8) * u * 0.55 + 0.05 * u), (small_roof(0.74 - 0.62 * (1 - v ** 0.8) * u * 0.55) - 0.01) * (1 - v) + 0.01, 1.54 + 0.045 * np.sin(u * 26 + v * 2) + 0.05 * v), OLD, mud=0.95, seed=side * 6)
        else:
            c.sheet(46, 14, lambda u, v, side=side: (side * (u * 1.72 - 0.05), (small_roof(u * 1.7) - 0.01) * (1 - v) + 0.01, 1.5 + 0.02 * side + hang(u * 1.7, v, side + 1, 0.035)), OLD, mud=0.95, seed=side * 4)
    c.sheet(60, 12, lambda u, v: ((u * 2 - 1) * 1.7, (small_roof((u * 2 - 1) * 1.7) - 0.01) * (1 - v) + 0.01, -1.5 + hang((u * 2 - 1) * 1.7, v, 3)), OLD, mud=0.95, seed=8)
    return c


def awning():
    """2.6 m wide, from y 2.75 at the wall (z 0) down to y 2.3 at z 1.75."""
    c = Cloth(middle=(0, -9, 0))
    c.sheet(30, 20, lambda u, v: ((u * 2 - 1) * 1.3, 2.75 - 0.45 * v - 0.16 * np.sin(math.pi * u) * np.sin(math.pi * v) + 0.012 * np.sin(u * 33), v * 1.75), OLD)
    c.sheet(42, 2, lambda u, v: ((u * 2 - 1) * 1.3, 2.3 - v * (0.14 + 0.06 * np.sin(math.pi * (u * 6.5 % 1))), 1.75 + 0.015 * v), OLD, shade=0.9)
    return c


def screen():
    """A cloth on a line, 2.7 m wide and 1.75 m high, to hide what is behind it."""
    c = Cloth(middle=(0, 1, -9))
    c.sheet(80, 14, lambda u, v: ((u * 2 - 1) * 1.38, (1.78 - 0.17 * 4 * u * (1 - u)) * (1 - v) + 0.04, hang((u * 2 - 1) * 1.4, v, 1.0, 0.045, 0.34)), OLD, mud=0.95)
    return c


def heap(boxes, wide, deep, tint, seed):
    """A cloth thrown over baggage: boxes are x, z, width, depth, height."""
    from scipy.ndimage import gaussian_filter
    nx, nz = int(wide / 0.045), int(deep / 0.045)
    gx, gz = np.meshgrid(np.linspace(-wide / 2, wide / 2, nx + 1), np.linspace(-deep / 2, deep / 2, nz + 1), indexing="ij")
    high = np.zeros(gx.shape)
    for x, z, w, d, h in boxes:
        # Cloth falls steeply from an edge, but not straight.
        out = np.maximum(np.maximum(np.abs(gx - x) - w / 2, np.abs(gz - z) - d / 2), 0)
        high = np.maximum(high, h - out * 3.4)
    high = gaussian_filter(high, 1.6)
    folds = np.clip((np.hypot(*np.gradient(high)) / 0.045 - 0.6) / 2, 0, 1)
    angle = np.arctan2(gz, gx)
    high = np.maximum(high + folds * 0.05 * np.sin(angle * 17 + seed) + 0.012 * lumps(gx * 5, gz * 5, seed), 0.004)
    c = Cloth(middle=(0, -9, 0))
    c.sheet(nx, nz, lambda u, v: (gx, high, gz), tint, mud=0.9, seed=seed, shade=1.0)
    return c


def vexillum():
    """A square standard, 0.8 by 0.75 m, hanging from y 0."""
    c = Cloth(middle=(0, 1, -9))
    c.sheet(26, 14, lambda u, v: ((u - 0.5) * 0.8, -v * 0.75 - 0.012 * np.sin(math.pi * u), 0.012 * np.sin(u * 15 + 1) * (0.4 + v)), CRIMSON)
    c.sheet(60, 2, lambda u, v: ((u - 0.5) * 0.8, -0.75 - v * (0.05 + 0.035 * (np.arange(61)[:, None] % 2)), 0.012 * np.sin(u * 15 + 1) * 1.4), (0.42, 0.27, 0.07))
    return c


def garment(top, hem, wide_top, wide_hem, folds, tint, band=None, deep=0.62, open_front=0.0):
    """Cloth hanging round something, y from `top` to `hem`."""
    c = Cloth(middle=(0, (top + hem) / 2, 0))
    def at(u, v):
        a = u * (2 * math.pi - open_front) + open_front / 2
        grow = v ** 0.8
        r = (wide_top * (1 - grow) + wide_hem * grow) * (1 + (0.05 + 0.13 * v) * np.sin(a * folds + 0.8 * np.sin(a * 2)))
        r = r * np.clip(v * 9 + 0.35, 0, 1) ** 0.5
        return r * np.sin(a), top + (hem - top) * v - 0.05 * wide_top * (1 - np.cos(a)) * (1 - v), r * np.cos(a) * deep
    c.sheet(64, 22, at, tint)
    if band is not None:
        colors = c.c[-1].reshape(65, 23, 4)
        colors[:, -2:, :3] = band
    return c


def gown():
    c = garment(0.0, -1.32, 0.13, 0.27, 11, WOOL, CRIMSON)
    for side in (-1, 1): # Empty sleeves.
        c.sheet(16, 12, lambda u, v, side=side: (side * (0.1 + 0.13 * v ** 0.6) + (0.05 + 0.025 * v) * np.cos(u * 2 * math.pi) * (1 + 0.15 * np.sin(v * 21)), -0.05 - 0.62 * v + 0.02 * np.sin(u * 6.28), 0.03 + (0.045 + 0.03 * v) * np.sin(u * 2 * math.pi)), WOOL)
    return c


def scutum():
    """A legionary's shield, 0.64 by 1.02 m, bent round. Its picture is art/textures/rome_camp/shield.webp."""
    c = Cloth(middle=(0, 1, -9))
    bow = 0.62
    c.sheet(10, 2, lambda u, v: (0.5 * np.sin((u - 0.5) * 2 * bow) * 1.1, 1.02 * (1 - v), 0.5 * (np.cos((u - 0.5) * 2 * bow) - 1)), (1, 1, 1))
    u, v = np.meshgrid(np.linspace(0, 1, 11), np.linspace(0, 1, 3), indexing="ij")
    c.uv[-1] = np.stack([u, v], -1).reshape(-1, 2)
    c.c[-1][:] = 1.0
    return c


def ghost():
    """The statues' cloth, once more. What lies on the head and shoulders is Caesar's mantle, crimson, and the
    rest is marble. There is no face under it."""
    import statues
    from scipy.spatial import cKDTree
    import trimesh
    parts = statues.TRUNK + statues.LEGS + [statues.HEAD(0, 1.63, 0.035)] + statues.ARM(-1, (-0.25, 1.1, 0.02), (-0.2, 0.86, 0.1)) + statues.ARM(1, (0.25, 1.1, 0.02), (0.2, 0.86, 0.1))
    statues.FIGURES["camp_ghost"] = (parts, ("disc", 1.74), (0, 0.02), statues.MARBLE, 11000)
    coarse = statues.settle("camp_ghost", 50, 520, 12)
    finer = statues.settle("camp_ghost", 100, 120, 12, coarse)
    flat, p, ids = statues.settle("camp_ghost", 170, 80, 10, finer)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    mesh = trimesh.Trimesh(p, np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]]), process=False)
    trimesh.smoothing.filter_taubin(mesh, iterations=6)
    # Drawn in to a person's height and shoulders, or the cloth stands off like a bell.
    high, wide = mesh.vertices[:, 1], np.hypot(mesh.vertices[:, 0], mesh.vertices[:, 2])
    bands = np.linspace(high.min(), high.max(), 40)
    mean = np.array([np.average(wide, weights=np.exp(-((high - at) / 0.05) ** 2) + 1e-9) for at in bands])
    figure = np.interp(bands, [0, 0.5, 0.95, 1.2, 1.4, 1.5, 1.57, 1.68, 1.8], [0.33, 0.27, 0.225, 0.215, 0.21, 0.155, 0.095, 0.1, 0.05])
    draw = 1 + 0.88 * (np.minimum(figure / np.maximum(mean, 1e-3), 1) - 1)
    pull = np.interp(high, bands, draw)[:, None]
    mesh.vertices[:, [0, 2]] = mesh.vertices[:, [0, 2]] * pull * np.stack([1 + 0.16 * np.exp(-((high - 1.36) / 0.16) ** 2), 0 * high + 0.92], 1)
    print("height", high.min(), high.max(), "radii", mean[::6].round(2))
    smooth = mesh.copy()
    trimesh.smoothing.filter_laplacian(smooth, iterations=14)
    depth = ((smooth.vertices - mesh.vertices) * mesh.vertex_normals).sum(1)
    shade = np.clip(1 - depth * 55, 0.4, 1.1)
    reach = np.hypot(flat[:, 0], flat[:, 1] * 0.92) + 0.03 * np.sin(np.arctan2(flat[:, 1], flat[:, 0]) * 5)
    around = np.abs(np.arctan2(mesh.vertices[:, 0], mesh.vertices[:, 2])) + 0.05 * np.sin(high * 9) # 0 in front, where it falls open.
    open_ = 0.16 + 0.75 * np.clip((1.3 - high) / 1.3, 0, 1)
    mantle = np.clip((1.42 - reach) / 0.02, 0, 1) * np.where(high < 1.3, np.clip((around - open_) / 0.05, 0, 1), 1)
    v = mesh.vertices + mesh.vertex_normals * (mantle * 0.012)[:, None]
    color = np.array(statues.MARBLE) * (1 - mantle)[:, None] + np.array((0.085, 0.005, 0.008)) * mantle[:, None]
    for x, z in ((0.3, 0.42), (-0.22, 0.52), (0.46, 0.2), (0.05, 0.66), (-0.42, 0.33), (0.2, 0.75), (-0.1, 0.36)): # "See what a rent the envious Casca made."
        gap = np.hypot((flat[:, 0] - x) * 1.0, (flat[:, 1] - z) * 0.36)
        color *= np.clip((gap - 0.007) / 0.012, 0.05, 1)[:, None]
    thin = trimesh.Trimesh(v, mesh.faces, process=False).simplify_quadric_decimation(face_count=16000)
    near = cKDTree(v).query(thin.vertices)[1]
    c = Cloth()
    c.v, c.n, c.f = [thin.vertices], [thin.vertex_normals], [thin.faces]
    c.uv = [thin.vertices[:, [0, 1]]]
    c.c = [np.concatenate([np.clip(color[near] * shade[near][:, None], 0, 1), np.zeros((len(near), 1))], 1)]
    return c


MADE = {
    "great_tent": lambda: write("great_tent", great_tent()),
    "flap_left": lambda: write("flap_left", flap(-1, False), light=3), "flap_right": lambda: write("flap_right", flap(1, False), light=3),
    "flap_left_shut": lambda: write("flap_left_shut", flap(-1, True), light=3), "flap_right_shut": lambda: write("flap_right_shut", flap(1, True), light=3),
    "tent_open": lambda: write("tent_open", small_tent(True)), "tent_shut": lambda: write("tent_shut", small_tent(False)),
    "awning": lambda: write("awning", awning()), "screen": lambda: write("screen", screen()),
    "heap_long": lambda: write("heap_long", heap([(-0.6, 0, 0.7, 0.5, 0.85), (0.15, -0.05, 0.6, 0.55, 1.15), (0.8, 0.05, 0.5, 0.45, 0.6)], 2.7, 1.25, OLD, 1)),
    "heap_square": lambda: write("heap_square", heap([(-0.15, -0.1, 0.6, 0.55, 0.95), (0.25, 0.15, 0.5, 0.4, 0.55)], 1.6, 1.35, LINEN, 4)),
    "vexillum": lambda: write("vexillum", vexillum(), light=3), "gown": lambda: write("gown", gown(), light=3),
    "tunic": lambda: write("tunic", garment(0.0, -0.78, 0.2, 0.3, 9, (0.15, 0.028, 0.024), (0.05, 0.03, 0.02), 0.7), light=3),
    "scutum": lambda: write("scutum", scutum(), "shield", light=3),
    "ghost": lambda: write("ghost", ghost(), "ghost", light=3),
}
for made in sys.argv[1:] or [name for name in MADE if name != "ghost"]:
    MADE[made]()
