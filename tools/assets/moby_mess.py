#!/usr/bin/env python3
"""Makes art/models/moby_mess/, the cutlery and the food of the Pequod's cabin table.

  tools/assets/moby_mess.py

Knives and three-tined forks of the 1840s, with bone or ebony handles, and salt beef, potatoes,
ship's biscuit, cheese and butter. Everything shares one picture. Lengths are meters. Cutlery lies
along z with its handle toward +z. Needs numpy and Pillow.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TO = ROOT / "art/models/moby_mess"
SIDE, CELL = 1024, 256
CELLS = ["steel", "bone", "ebony", "crust", "cut", "fat", "potato", "biscuit", "cheese", "rind", "butter", "pewter"]
dice = np.random.default_rng(1841)
LATTICE = dice.random((32, 32, 32))


# --- Noise

def noise(p, grain):
    """Smooth noise from 0 to 1 at places p, with blotches `grain` meters wide."""
    p = np.asarray(p, float) / grain + 1000.5
    low = np.floor(p).astype(int)
    f = p - low
    f = f * f * (3 - 2 * f)
    out = 0
    for i in range(8):
        step = np.array([i & 1, i >> 1 & 1, i >> 2 & 1])
        weight = np.prod(np.where(step, f, 1 - f), -1)
        at = (low + step) % 32
        out = out + weight * LATTICE[at[..., 0], at[..., 1], at[..., 2]]
    return out


def cloud(grain, seed, stretch=1.0, size=CELL):
    y, x = np.mgrid[0:size, 0:size].astype(float)
    p = np.stack([x, y * stretch, np.full_like(x, seed * 77.7)], -1)
    return 0.6 * noise(p, grain) + 0.28 * noise(p, grain / 2.1) + 0.12 * noise(p, grain / 4.3)


# --- The picture

def tone(code):
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float)


def blend(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def step(low, high, x):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def paint():
    """Each cell's color, roughness and metalness."""
    y, x = np.mgrid[0:CELL, 0:CELL] / (CELL - 1.0)
    out = {}
    scratch = cloud(3, 1, 0.06) # Along the blade
    out["steel"] = blend(tone("#a3a5a4"), tone("#5f6060"), step(0.45, 0.8, cloud(50, 2)) * 0.7) * (0.86 + 0.28 * scratch[..., None]), 0.3 + 0.25 * cloud(40, 3), 0.9
    grain = cloud(5, 4, 0.05)
    out["bone"] = blend(tone("#d9ccaa"), tone("#9c8158"), step(0.5, 0.75, grain) * 0.5 + 0.35 * step(0.55, 0.9, cloud(60, 5))), 0.42 + 0 * x, 0.0
    out["ebony"] = blend(tone("#2b1c14"), tone("#110b08"), cloud(5, 6, 0.05)), 0.4 + 0 * x, 0.0
    # Roasted outside: dark crust, with fat showing through in strings
    crust = blend(tone("#5b2f1c"), tone("#2a130b"), step(0.35, 0.7, cloud(38, 7)))
    crust = blend(crust, tone("#a87b4c"), step(0.60, 0.74, cloud(26, 8, 2.4)) * 0.75)
    crust *= 0.8 + 0.45 * cloud(7, 9)[..., None]
    out["crust"] = crust, 0.38 + 0.4 * cloud(20, 10), 0.0
    # The cut face: fibers in bundles, seams of fat between them, browner at the edge
    away = np.hypot(x - 0.5, (y - 0.5)) * 2
    warp = cloud(60, 11) * 60
    fibers = noise(np.stack([x * CELL * 0.2 + warp * 0.2, y * CELL + warp, 0 * x], -1), 3.2)
    cut = blend(tone("#7d3a30"), tone("#a0594a"), fibers * 0.8)
    cut = blend(cut, tone("#57281e"), step(0.55, 0.95, away) * 0.8)
    seams = np.abs(cloud(56, 12) - 0.5)
    cut = blend(cut, tone("#dcc6a2"), step(0.024, 0.006, seams) * 0.85)
    cut = blend(cut, tone("#d3bd95"), step(0.028, 0.012, np.abs(cloud(27, 13) - 0.52)) * 0.35)
    cut *= 0.9 + 0.2 * cloud(4, 14)[..., None]
    out["cut"] = cut, 0.34 + 0.3 * cloud(16, 15), 0.0
    out["fat"] = blend(tone("#d9c39a"), tone("#a97f4d"), step(0.4, 0.75, cloud(40, 16))), 0.35 + 0 * x, 0.0
    potato = blend(tone("#cdb377"), tone("#a98b51"), step(0.4, 0.8, cloud(46, 17)))
    for _ in range(13): # Eyes
        cx, cy, r = dice.random(), dice.random(), dice.uniform(0.012, 0.024)
        potato = blend(potato, tone("#5e4526"), step(r, r * 0.3, np.hypot(x - cx, (y - cy) * 1.4)) * 0.8)
    out["potato"] = potato * (0.88 + 0.24 * cloud(6, 18)[..., None]), 0.55 + 0 * x, 0.0
    biscuit = blend(tone("#c7a56b"), tone("#93693a"), step(0.35, 0.75, cloud(44, 19)) * 0.6 + 0.4 * step(0.75, 1.0, away))
    for i in range(-4, 5): # Pricked before baking
        for j in range(-4, 5):
            if i * i + j * j < 15:
                biscuit = blend(biscuit, tone("#4a3118"), step(0.013, 0.006, np.hypot(x - 0.5 - i * 0.105, y - 0.5 - j * 0.105)))
    out["biscuit"] = biscuit * (0.85 + 0.3 * cloud(5, 20)[..., None]), 0.92 + 0 * x, 0.0
    cheese = blend(tone("#d8ab54"), tone("#c08a35"), cloud(50, 21))
    cracks = np.abs(cloud(34, 22) - 0.5)
    out["cheese"] = blend(cheese, tone("#8d6226"), step(0.008, 0.001, cracks) * 0.7), 0.5 + 0 * x, 0.0
    out["rind"] = blend(tone("#8b5a2c"), tone("#4b2f18"), cloud(24, 23)), 0.7 + 0 * x, 0.0
    out["butter"] = blend(tone("#e3c56c"), tone("#cfa94c"), cloud(30, 24, 3)), 0.32 + 0 * x, 0.0
    out["pewter"] = blend(tone("#8d8f8f"), tone("#5d5f5f"), step(0.35, 0.8, cloud(44, 25))) * (0.92 + 0.16 * cloud(4, 26)[..., None]), 0.38 + 0.25 * cloud(30, 27), 0.85
    color, surface = np.zeros((SIDE, SIDE, 3)), np.full((SIDE, SIDE, 3), 255.0)
    for name, (paint_, rough, metal) in out.items():
        i = CELLS.index(name)
        where = slice(i // 4 * CELL, i // 4 * CELL + CELL), slice(i % 4 * CELL, i % 4 * CELL + CELL)
        color[where] = paint_
        surface[where + (1,)] = np.clip(rough, 0, 1) * 255
        surface[where + (2,)] = metal * 255
    return [Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)) for a in (color, surface)]


# --- Shapes: each is (points, normals, places in the picture), three to a triangle

def on(cell, uv):
    i = CELLS.index(cell)
    return (np.clip(uv, 0.02, 0.98) + [i % 4, i // 4]) * CELL / SIDE


def smooth(points, crease=0.5):
    """Normals shared by triangles that meet at less than a crease."""
    each = points.reshape(-1, 3, 3)
    face = np.cross(each[:, 1] - each[:, 0], each[:, 2] - each[:, 0])
    flat = face / np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
    at = {}
    for i, key in enumerate(map(tuple, np.round(points * 2e5).astype(int))):
        at.setdefault(key, []).append(i // 3)
    out = np.empty_like(points)
    for i, key in enumerate(map(tuple, np.round(points * 2e5).astype(int))):
        mine = flat[i // 3]
        near = [f for f in at[key] if flat[f] @ mine > crease]
        total = face[near].sum(0)
        out[i] = total / max(np.linalg.norm(total), 1e-12) if len(near) else mine
    return out


def sheet(grid, uv, cell, crease=0.5):
    """A grid of points (rows, columns, 3), seen from the side its rows and columns turn toward."""
    rows, columns = grid.shape[:2]
    i, j = np.mgrid[0:rows - 1, 0:columns - 1]
    corners = [(i, j), (i, j + 1), (i + 1, j + 1), (i, j), (i + 1, j + 1), (i + 1, j)]
    points = np.stack([grid[a, b] for a, b in corners], -2).reshape(-1, 3)
    places = np.stack([uv[a, b] for a, b in corners], -2).reshape(-1, 2)
    each = points.reshape(-1, 3, 3)
    keep = np.repeat(np.linalg.norm(np.cross(each[:, 1] - each[:, 0], each[:, 2] - each[:, 0]), axis=1) > 1e-11, 3)
    points = points[keep]
    return points, smooth(points, crease), on(cell, places[keep])


def loft(rings, cell, sides=12, square=3.0, crease=0.5):
    """Sections (z, x, y, half width, half height) joined along z, with shut ends."""
    rings = np.array(rings, float)
    rings = np.concatenate([rings[:1] * [1, 1, 1, 0, 0], rings, rings[-1:] * [1, 1, 1, 0, 0]])
    a = np.linspace(0, math.tau, sides + 1)
    c, s = np.cos(a), np.sin(a)
    round_ = (np.abs(c) ** square + np.abs(s) ** square) ** (-1 / square)
    grid = np.stack([rings[:, 1:2] + rings[:, 3:4] * c * round_, rings[:, 2:3] + rings[:, 4:5] * s * round_, np.repeat(rings[:, :1], sides + 1, 1)], -1)
    along = (rings[:, 0] - rings[0, 0]) / (rings[-1, 0] - rings[0, 0])
    uv = np.stack([np.repeat(a[None] / math.tau, len(rings), 0), np.repeat(along[:, None], sides + 1, 1)], -1)
    return outward(sheet(grid, uv, cell, crease))


def outward(piece, inside=None):
    """Turns a surface to face away from a point inside it, by default its middle."""
    each = (piece[0] - (piece[0].mean(0) if inside is None else np.array(inside))).reshape(-1, 3, 3)
    if np.einsum("ij,ij->i", each[:, 0], np.cross(each[:, 1], each[:, 2])).sum() > 0:
        return piece
    order = np.arange(len(piece[0])).reshape(-1, 3)[:, [0, 2, 1]].reshape(-1)
    return piece[0][order], -piece[1][order], piece[2][order]


def lump(size, cell, rough=0.12, square=2.6, detail=22, seed=0, cut=None, inside="cut"):
    """An uneven solid. `cut` slices off everything beyond that share of its half length along x."""
    size = np.array(size) / 2
    t, a = np.linspace(0, math.pi, detail), np.linspace(0, math.tau, detail * 2 + 1)
    way = np.stack([np.cos(t)[:, None] * np.ones_like(a), np.sin(t)[:, None] * np.cos(a), np.sin(t)[:, None] * np.sin(a)], -1)
    solid = way / (np.abs(way) ** square).sum(-1, keepdims=True) ** (1 / square)
    bumps = noise(way + seed * 9.1, 0.7) - 0.5 + 0.45 * (noise(way + seed * 5.3, 0.3) - 0.5) + 0.2 * (noise(way + seed * 3.7, 0.13) - 0.5)
    bumps[:, -1] = bumps[:, 0]
    solid = solid * (1 + 2 * rough * bumps[..., None])
    if cut is not None:
        solid[..., 0] = np.minimum(solid[..., 0], cut)
    grid = solid * size
    grid[..., 1] = np.maximum(grid[..., 1], -size[1] * 0.9) # It lies flat.
    uv = np.stack([np.repeat(t[:, None] / math.pi, len(a), 1), np.abs(np.repeat(a[None], detail, 0) / math.pi - 1)], -1)
    found = [outward(sheet(grid, uv, cell))]
    if cut is not None: # The same points again, with the cut's own picture
        flat = np.repeat(np.abs(found[0][0].reshape(-1, 3, 3)[..., 0] - cut * size[0]).max(1) < 1e-6, 3)
        points = found[0][0][flat]
        face = np.stack([0.5 + points[:, 2] / size[2] * 0.42, 0.5 - points[:, 1] / size[1] * 0.42], -1)
        found = [tuple(each[~flat] for each in found[0]), (points, np.tile([1.0, 0, 0], (len(points), 1)), on(inside, face))]
    return put(join(found), [0, size[1] * 0.9, 0])


def slab(outline, thick, face, edge, bend=0.0, seed=0):
    """A slice: a flat outline in x and z, a little thicker and thinner, with its own edge."""
    outline = np.array(outline, float)
    n, rings = len(outline), 6
    top = np.stack([np.concatenate([outline * (k / rings), outline[:1] * (k / rings)]) for k in range(rings + 1)])
    reach = np.abs(outline).max(0)
    lift = bend * (top[..., 0] / reach[0]) ** 2 + 0.25 * thick * (noise(np.stack([top[..., 0], top[..., 1], 0 * top[..., 0] + seed], -1), 0.02) - 0.5)
    lift[:, -1] = lift[:, 0]
    upper = np.stack([top[..., 0], thick + lift - 0.2 * thick * (np.arange(rings + 1)[:, None] / rings) ** 6, top[..., 1]], -1)
    uv = 0.5 + top / reach * 0.46
    rim = np.stack([upper[-1], upper[-1] * [1.02, 1, 1.02] - [0, thick * 0.5, 0], upper[-1] - [0, thick * 0.9, 0]])
    around = np.linspace(0, 1, n + 1)
    side = np.stack([np.repeat(around[None], 3, 0), np.repeat(np.array([[0.3], [0.5], [0.7]]), n + 1, 1)], -1)
    return join([outward(sheet(upper, uv, face, 0.7), (0, -0.01, 0)), outward(sheet(rim, side, edge, 0.7), (0, 0, 0))])


def join(pieces):
    return tuple(np.concatenate(each) for each in zip(*pieces))


def put(piece, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """Turned in degrees about x, then z, then y, and moved."""
    x, y, z = np.radians(turn)
    rx = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    ry = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    rz = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    m = (ry @ rz @ rx).T
    return piece[0] @ m * scale + np.array(at), piece[1] @ m, piece[2]


def egg(wide, deep, points=26, seed=0.0):
    a = np.arange(points) / points * math.tau
    r = 1 + 0.10 * np.sin(2 * a + seed) + 0.05 * np.sin(3 * a + seed * 2.3) + 0.02 * np.sin(7 * a + seed)
    return np.stack([np.cos(a) * r * wide / 2, np.sin(a) * r * deep / 2], -1)


# --- Things

def handle(cell):
    """Two scales on a steel tang, pinned, with a bolster in front."""
    scales = [(0.052, 0, 0.0062, 0.0068, 0.0045), (0.056, 0, 0.0062, 0.0074, 0.0052), (0.09, 0, 0.0062, 0.0078, 0.0056), (0.12, 0, 0.0064, 0.0092, 0.006), (0.128, 0, 0.0064, 0.0086, 0.0055), (0.131, 0, 0.0064, 0.0064, 0.004)]
    pins = [put(loft([(-0.0066, 0, 0, 0.0014, 0.0014), (0.0066, 0, 0, 0.0014, 0.0014)], "steel", 8, 2), (0, 0.0062, z), (90, 0, 0)) for z in (0.072, 0.106)]
    return join([loft(scales, cell, 16, 2.8), loft([(z, x, y, w + 0.0003, 0.0009) for z, x, y, w, h in scales], "steel", 8, 6), *pins,
                 loft([(0.043, 0, 0.0058, 0.003, 0.0028), (0.045, 0, 0.006, 0.0062, 0.0048), (0.049, 0, 0.0062, 0.0066, 0.005), (0.0525, 0, 0.0062, 0.0072, 0.0052)], "steel", 14, 2.4)])


def fork(cell):
    """Three tines, curved, on a square neck."""
    rise = lambda z: 0.0016 + 0.009 * step(0.0, 1.0, (0.043 - z) / 0.06) * (1 - step(0.5, 1.0, (0.043 - z) / 0.115)) + 0.0042 * step(-0.02, 0.043, z)
    neck = [(0.044, 0, rise(0.044), 0.0028, 0.0026), (0.03, 0, rise(0.03), 0.0021, 0.002), (0.014, 0, rise(0.014), 0.0024, 0.002), (0.006, 0, rise(0.006), 0.0055, 0.0017), (0.0, 0, rise(0.0), 0.0094, 0.0014), (-0.004, 0, rise(-0.004), 0.0102, 0.0012), (-0.0068, 0, rise(-0.0068), 0.0102, 0.0011)]
    parts = [handle(cell), loft(neck, "steel", 12, 3)]
    for side in (-1, 0, 1):
        parts.append(loft([(z, side * (0.0086 - 0.0012 * k / 7), rise(z), 0.0016 * (1 - 0.0 * k) if k < 6 else 0.0011 if k == 6 else 0.0004, 0.0012 if k < 6 else 0.0009 if k == 6 else 0.0004) for k, z in enumerate(np.linspace(-0.005, -0.062, 8))], "steel", 8, 3))
    return join(parts)


def knife(cell):
    """A broad blade with a rounded end, made for lifting peas."""
    blade = []
    for z in np.concatenate([np.linspace(0.044, 0.036, 3), np.linspace(0.03, -0.055, 8), -0.055 - 0.0155 * np.sin(np.linspace(0.2, 1.0, 6) * math.pi / 2)]):
        grown = step(0.045, 0.03, z)
        wide = 0.003 + 0.0062 * grown + 0.0022 * step(0.03, -0.055, z)
        if z < -0.055:
            wide *= math.sqrt(max(1 - ((-0.055 - z) / 0.0158) ** 2, 0.02))
        blade.append((z, 0.0012 * grown, 0.0062 - 0.0048 * step(0.045, -0.02, z), wide, 0.0011 - 0.0004 * grown))
    return join([handle(cell), loft(blade, "steel", 12, 1.6, 0.3)])


def carver():
    parts = [put(handle("bone"), scale=1.25)]
    parts.append(loft([(z, 0.004 * step(0.05, -0.2, z), 0.0077 - 0.004 * step(0.05, 0.0, z), w, 0.0011) for z, w in ((0.055, 0.004), (0.045, 0.011), (-0.02, 0.0125), (-0.11, 0.012), (-0.17, 0.009), (-0.2, 0.004), (-0.208, 0.0008))], "steel", 12, 1.6, 0.3))
    return join(parts)


def beef(size, seed, cut):
    """Rolled and tied, with a cap of fat, cut across at one end."""
    meat = lump(size, "crust", 0.10, 2.9, 30, seed, cut)
    fat = put(lump((size[0] * 0.86, size[1] * 0.24, size[2] * 0.72), "fat", 0.16, 2.6, 18, seed + 3, cut * 0.98, "fat"), (-size[0] * 0.02, size[1] * 0.76, 0))
    parts = [meat, fat]
    for x in (-0.28, 0.0, 0.26): # String
        ring = []
        for a in np.linspace(0, math.tau, 33):
            near = meat[0][np.abs(meat[0][:, 0] - x * size[0]) < size[0] * 0.05] - [0, size[1] * 0.45, 0]
            way = np.array([0, math.cos(a), math.sin(a)])
            ahead = near[(near @ way) > np.linalg.norm(near[:, 1:], axis=1) * 0.93]
            ring.append(way * ((ahead @ way).max() * 1.012 if len(ahead) else size[1] * 0.45) + [x * size[0], size[1] * 0.45, 0])
        ring = np.array(ring)
        ring[-1] = ring[0]
        a = np.linspace(0, math.tau, 7)
        out = ring - [0, size[1] * 0.45, 0]
        out[:, 0] = 0
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        grid = ring[:, None] + 0.0018 * (np.cos(a)[None, :, None] * np.array([1.0, 0, 0]) + np.sin(a)[None, :, None] * out[:, None])
        parts.append(sheet(grid[:, ::-1], np.stack(np.meshgrid(a / math.tau, np.linspace(0, 1, 33)), -1), "bone"))
    return join(parts)


def helping():
    """Three slices and two boiled potatoes, to sit on a plate."""
    parts = [put(slab(egg(0.088, 0.062, seed=s), 0.0055, "cut", "crust", b, s), at, turn) for s, b, at, turn in ((1.0, 0.002, (-0.018, 0, 0.012), (0, 20, 0)), (2.3, 0.004, (-0.006, 0.005, 0.0), (0, -12, 4)), (3.9, 0.003, (0.006, 0.0105, -0.012), (3, -38, 5)))]
    parts += [put(lump((0.052, 0.036, 0.04), "potato", 0.10, 2.1, 14, 4), (0.052, -0.001, 0.02), (0, 30, 0)), put(lump((0.045, 0.034, 0.036), "potato", 0.12, 2.1, 14, 7), (0.028, -0.001, 0.052), (0, -50, 0)), put(lump((0.04, 0.03, 0.034), "potato", 0.12, 2.1, 12, 9), (0.062, -0.001, -0.022), (0, 80, 0))]
    return join(parts)


def biscuits():
    a = np.arange(28) / 28 * math.tau
    one = lambda s: slab(np.stack([np.cos(a), np.sin(a)], -1) * 0.039 * (1 + 0.012 * np.sin(5 * a + s)[:, None]), 0.011, "biscuit", "biscuit", 0.0015, s)
    return join([put(one(k), (0.004 * math.sin(k * 2.2), 0.0112 * k, 0.004 * math.cos(k * 3.1)), (0, k * 47, 0)) for k in range(5)] + [put(one(8), (0.046, 0.004, 0.02), (0, 15, 38), 0.98)])


def cheese():
    """A wedge from a wheel, with a bit broken off beside it."""
    a = np.radians(np.linspace(-19, 19, 9))
    arc = np.stack([np.sin(a) * 0.1, np.cos(a) * 0.1], -1) - [0, 0.055]
    tip = np.array([0.0, -0.055])
    high = 0.044
    up = lambda p, y: np.array([p[0], y, p[1]])
    parts = []
    top = np.array([[up(tip, high) for _ in arc], [up(p, high) for p in arc]])
    flat = lambda g: np.stack([0.5 + g[..., 0] * 8, 0.5 + g[..., 2] * 8], -1)
    middle = (0, high / 2, 0)
    parts.append(outward(sheet(top, flat(top), "rind"), middle))
    back = np.array([[up(p, high) for p in arc], [up(p, 0) for p in arc]])
    parts.append(outward(sheet(back, np.stack(np.meshgrid(np.linspace(0, 1, 9), [0, 1]), -1), "rind"), middle))
    for near, far, turn in ((tip, arc[0], 1), (tip, arc[-1], -1)):
        t, h = np.meshgrid(np.linspace(0, 1, 12), np.linspace(0, 1, 6))
        side = near[None, None] * (1 - t[..., None]) + far[None, None] * t[..., None]
        grid = np.stack([side[..., 0], h * high, side[..., 1]], -1)
        grid[..., 0] += turn * 0.0022 * (noise(grid + 3, 0.012) - 0.3) * np.sin(t * math.pi) * np.sin(h * math.pi)
        uv = np.stack([t, h], -1)
        parts.append(outward(sheet(grid, uv, "cheese", 0.8), middle))
    parts.append(put(lump((0.024, 0.016, 0.018), "cheese", 0.2, 3, 9, 6), (0.045, 0, -0.02), (0, 30, 0)))
    return put(join(parts), (0, 0, 0), (0, 25, 0))


def butter():
    """What is left of a pound."""
    return join([lump((0.056, 0.034, 0.042), "butter", 0.05, 6, 16, 2, 0.8, "butter"), put(slab(egg(0.03, 0.036, 14), 0.004, "butter", "butter", 0.006), (0.035, 0, 0.004), (0, 20, 10))])


THINGS = {"fork": lambda: fork("ebony"), "knife": lambda: knife("ebony"), "fork_bone": lambda: fork("bone"), "knife_bone": lambda: knife("bone"), "carver": carver,
          "joint": lambda: beef((0.2, 0.115, 0.135), 1, 0.72), "baron": lambda: beef((0.33, 0.21, 0.23), 5, 0.78), "helping": helping, "potato": lambda: lump((0.074, 0.052, 0.058), "potato", 0.11, 2.1, 16, 4), "biscuits": biscuits, "cheese": cheese, "butter": butter}


def main():
    TO.mkdir(exist_ok=True)
    blob, accessors, views, meshes, nodes = bytearray(), [], [], [], []

    def add(values, kind, form="<f4", code=5126):
        values = values.astype(form)
        blob.extend(b"\0" * (-len(blob) % 4))
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": values.nbytes})
        accessors.append({"bufferView": len(views) - 1, "componentType": code, "count": len(values), "type": kind,
                          **({"min": values.min(0).tolist(), "max": values.max(0).tolist()} if kind == "VEC3" else {})})
        blob.extend(values.tobytes())
        return len(accessors) - 1
    for name, make in THINGS.items():
        every = np.concatenate(make(), 1)
        each, index = np.unique(np.round(every, 6), axis=0, return_inverse=True)
        meshes.append({"name": name, "primitives": [{"attributes": {"POSITION": add(each[:, :3], "VEC3"), "NORMAL": add(each[:, 3:6], "VEC3"), "TEXCOORD_0": add(each[:, 6:], "VEC2")}, "indices": add(index.reshape(-1), "SCALAR", "<u4", 5125), "material": 0}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1, "translation": [len(nodes) * 0.3, 0, 0]})
        print(name, len(every) // 3, "triangles")
    for picture, name in zip(paint(), ("mess_diff", "mess_arm")):
        picture.save(TO / f"{name}.jpg", quality=90)
    (TO / "moby_mess.bin").write_bytes(blob)
    (TO / "moby_mess.gltf").write_text(json.dumps({
        "asset": {"version": "2.0", "generator": "tools/assets/moby_mess.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views,
        "buffers": [{"uri": "moby_mess.bin", "byteLength": len(blob)}], "images": [{"uri": "mess_diff.jpg"}, {"uri": "mess_arm.jpg"}], "textures": [{"source": 0}, {"source": 1}],
        "materials": [{"name": "mess", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1}}}]}, indent=1))


if __name__ == "__main__":
    main()
