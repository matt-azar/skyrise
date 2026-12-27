#!/usr/bin/env python3
"""Sculpts Marina, the clockwork mermaid of the casino's pool, and her clam.

  python3 tools/casino/mermaid.py          writes art/models/casino_mermaid/casino_mermaid.glb
  python3 tools/casino/mermaid.py --look   also draws her to out/look/mermaid.jpg

Her upper half is the body the finale's figures are made of (tools/finale/body.py), with a tail of our own.
She is one mesh on a skeleton. Its bones are in the order of BONES, and game/props/casino/pool_mermaid.gd
moves them, so the places of JOINTS are written there too: this script prints them.
Colors are in the points, as the pool's shader reads them, with glow in alpha. The tail's texture coordinates
count scales: around and along.

Needs numpy, scipy, trimesh, scikit-image, numba and fast-simplification, and bpy for --look.
"""
import csv
import io
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale"))
import sculpt
from body import Body, _WEIGHTS

SIZE = 0.80 # Of a grown woman
HIP = 0.885
STEP = 0.125 # Between the joints of the tail
TAILS = 6
BONES = ["Hips", "Waist", "Head", "ArmA", "ElbowA", "ArmB", "ElbowB"] + [f"Tail{i}" for i in range(TAILS)] # A is at -X.

SKIN, BLUSH, LIPS = "f6ae7c", "ee7a58", "c8261e"
HAIR, HAIR_PALE = "c23c12", "f08a34"
TEAL, BLUE, FIN, FIN_EDGE = "1fa79a", "14506e", "2cc0a8", "f0c86a"
GOLD, SHELL, SHELL_PALE, PEARL = "d6a03a", "6a3fb4", "c3a4f0", "fff2e2"


def paint(hexed, glow=0.0):
    c = np.array([int(hexed[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.append(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), glow)


def mixed(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)[..., None]
    return a * (1 - t) + b * t


def smooth(low, high, x):
    t = np.clip((np.asarray(x, float) - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


class Part:
    """Points with their colors, scales and bones. `bones` is a table with a column for each bone."""

    def __init__(self, points, faces, color, bones=None, scales=None, normals=None):
        self.p, self.f = np.asarray(points, float), np.asarray(faces, int)
        self.c = np.broadcast_to(color, (len(self.p), 4)).astype(float).copy()
        self.b = bones if bones is not None else np.zeros((len(self.p), len(BONES)))
        self.u = scales if scales is not None else np.full((len(self.p), 2), -1.0)
        self.n = normals if normals is not None else sculpt.normals_of(self.p, self.f)

    def on(self, bone, share=1.0):
        self.b[:] = 0
        self.b[:, BONES.index(bone)] = share
        return self


def joined(parts):
    whole = Part(np.concatenate([q.p for q in parts]), np.concatenate([q.f + sum(len(r.p) for r in parts[:i]) for i, q in enumerate(parts)]), 0)
    for key in "cbun":
        setattr(whole, key, np.concatenate([getattr(q, key) for q in parts]))
    return whole


def grid(rows, columns, around=False):
    """The faces of a net of points, row after row."""
    faces = []
    for i in range(rows - 1):
        for j in range(columns if around else columns - 1):
            a, b = i * columns + j, i * columns + (j + 1) % columns
            faces += [(a, b, b + columns), (a, b + columns, a + columns)]
    return np.array(faces)


def tube(path, radius, color, sides=8, closed=False):
    path = np.asarray(path, float)
    ahead = np.roll(path, -1, 0) - np.roll(path, 1, 0)
    if not closed:
        ahead[0], ahead[-1] = path[1] - path[0], path[-1] - path[-2]
    ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
    side = np.cross(ahead, np.where(np.abs(ahead[:, 1:2]) < 0.9, [[0, 1, 0]], [[1, 0, 0]]))
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, ahead)
    a = np.arange(sides) / sides * math.tau
    r = np.broadcast_to(radius, len(path))[:, None, None]
    points = path[:, None] + r * (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None])
    rows = len(path)
    if closed:
        points = np.concatenate([points, points[:1]])
        rows += 1
    return Part(points.reshape(-1, 3), grid(rows, sides, True)[:, ::-1], color)


def ball(at, size, color, sides=12):
    v = trimesh.creation.uv_sphere(1.0, count=[sides // 2 + 2, sides])
    return Part(v.vertices * size + at, v.faces, color)


# ---- Her upper half

def upper():
    body = Body("female", old=0.0, weight=-0.12, muscle=0.35, height=1.7, face={
        "eyes/l-eye-scale-incr": 0.45, "eyes/r-eye-scale-incr": 0.45, "mouth/mouth-lowerlip-volume-incr": 0.5, "mouth/mouth-upperlip-volume-incr": 0.35,
        "nose/nose-scale-horiz-decr": 0.35, "nose/nose-point-up": 0.3, "nose/nose-hump-decr": 0.5, "nose/nose-scale-vert-decr": 0.25, "chin/chin-width-decr": 0.4, "cheek/l-cheek-bones-incr": 0.3, "cheek/r-cheek-bones-incr": 0.3})
    how = {"arm_l": ((0.62, -0.78, 0.0), (0.62, -0.78, 0.02)), "arm_r": ((-0.62, -0.78, 0.0), (-0.62, -0.78, 0.02)), "curl_l": 0.13, "curl_r": 0.13,
           "hand_l": (0.6, -0.8, 0.02), "hand_r": (-0.6, -0.8, 0.02), "face": {"MouthPullUp": 0.45, "MouthPullSide": 0.15, "CheekUp": 0.15, "OuterBrowUp": 0.3}}
    posed = body.pose(how)
    made = sculpt.skin(body, posed, how)
    rest, p = made.rest, np.array(made.vertices)
    # The inside of the mouth is drawn back, or a smile brings it out through the chin.
    eye = body.head("eye.L")
    near = np.flatnonzero((np.abs(rest[:, 0]) < 0.038) & (rest[:, 1] < eye[1] - 0.052) & (rest[:, 1] > eye[1] - 0.096) & (rest[:, 2] > eye[2] - 0.075))
    around = cKDTree(rest[near][:, :2]).query_ball_point(rest[near][:, :2], 0.0022)
    behind = np.array([rest[near][some, 2].max() for some in around]) - rest[near][:, 2]
    p[near, 2] -= 0.018 * smooth(0.003, 0.007, behind)
    used, grow, _ = sculpt.finer("body")
    share = {bone: np.zeros(len(posed)) for bone in ("arm_l", "low_l", "arm_r", "low_r", "head", "neck")}
    for bone, rows in _WEIGHTS.items():
        side = bone[-1].lower()
        kind = f"arm_{side}" if bone.startswith("upperarm") else f"low_{side}" if bone.startswith(("lowerarm", "wrist", "finger", "metacarpal")) else "neck" if bone in ("neck01", "neck02") else None
        if kind is None and rows and body.bones[bone]["parent"] and body.head(bone)[1] > body.head("neck03")[1] - 0.001:
            kind = "head"
        if kind:
            np.add.at(share[kind], [int(r[0]) for r in rows], [r[1] for r in rows])
    share = {k: np.clip(grow @ v[used], 0, 1) for k, v in share.items()}
    bones = np.zeros((len(p), len(BONES)))
    for k, bone in (("arm_r", "ArmA"), ("low_r", "ElbowA"), ("arm_l", "ArmB"), ("low_l", "ElbowB"), ("head", "Head")):
        bones[:, BONES.index(bone)] = share[k]
    high = smooth(body.head("neck01")[1] - 0.01, body.head("neck03")[1], rest[:, 1])
    bones[:, BONES.index("Head")] += share["neck"] * high
    bones[:, BONES.index("Waist")] = np.clip(1 - bones.sum(1), 0, 1)

    # Her colors.
    parts = sculpt._parts()
    lip, ear = grow @ parts["lip"][used], grow @ parts["ear"][used]
    color = np.tile(paint(SKIN), (len(p), 1))
    x, y, z = rest.T
    eye = body.head("eye.L")
    near = lambda dx, dy, wide, tall: np.exp(-((np.abs(x) - eye[0] - dx) / wide) ** 2 - ((y - eye[1] - dy) / tall) ** 2) * (z > eye[2] - 0.03)
    color = mixed(color, paint(BLUSH), 0.75 * near(0.012, -0.040, 0.016, 0.013))
    color = mixed(color, paint(BLUSH), 0.35 * np.clip(share["low_l"] + share["low_r"], 0, 1) * smooth(0.55, 0.66, np.abs(x)))
    color = mixed(color, paint(LIPS), smooth(0.14, 0.32, lip) * (z > eye[2] - 0.03))
    globe = {}
    for side, group in ((1, "helper-l-eye"), (-1, "helper-r-eye")):
        spots = np.unique(np.ravel(sculpt.triangles(group)))
        low, up = body.rest[spots].min(0), body.rest[spots].max(0)
        globe[side] = ((low + up) / 2, (up - low)[1] / 2)
    lid = np.zeros(len(p))
    shadow = np.zeros(len(p))
    for side, (middle, r) in globe.items():
        away = np.linalg.norm(rest - middle, axis=1) / r
        above = smooth(-0.15, 0.25, (y - middle[1]) / r)
        lid = np.maximum(lid, (1 - smooth(1.035, 1.10, away)) * (0.25 + 0.75 * above))
        shadow = np.maximum(shadow, (1 - smooth(1.12, 1.55, away)) * above)
    color = mixed(color, paint("2a8f96"), 0.6 * shadow) # What she wears on her lids
    color = mixed(color, paint("1c1210"), lid)
    brow = np.exp(-((y - eye[1] - 0.0225 - 0.10 * np.minimum(np.abs(x) - 0.030, 0.012) + 0.55 * np.maximum(np.abs(x) - 0.046, 0) ** 1.2) / 0.0034) ** 2) * smooth(0.012, 0.018, np.abs(x)) * (1 - smooth(0.052, 0.060, np.abs(x))) * (z > eye[2] - 0.035)
    color = mixed(color, paint("6a200e"), 1.0 * brow)
    skin = Part(p, made.faces, color, bones)

    balls = sculpt.eyes(body, posed)
    look = np.tile(paint("f4efe6"), (len(balls.vertices), 1))
    half = len(balls.vertices) // 2
    for i, side in ((slice(0, half), 1), (slice(half, None), -1)):
        middle = (balls.vertices[i].min(0) + balls.vertices[i].max(0)) / 2
        r = np.ptp(balls.vertices[i][:, 1]) / 2
        q = balls.vertices[i] - middle
        off = np.hypot(q[:, 0], q[:, 1]) / r
        front = q[:, 2] > 0
        some = look[i]
        some = np.where((front & (off < 0.52))[:, None], paint("11506a"), some)
        some = np.where((front & (off < 0.45))[:, None], paint("2f9db0"), some)
        some = np.where((front & (off < 0.22))[:, None], paint("0a0f14"), some)
        some = np.where((front & (np.hypot(q[:, 0] / r + 0.16, q[:, 1] / r - 0.2) < 0.13))[:, None], paint("ffffff", 0.2), some)
        look[i] = some
    eyes = Part(balls.vertices, balls.faces, look).on("Head")

    sculpt.STYLES["loose"] = {"long": 0.36, "thick": 0.0082, "wave": 0.8, "fall": 0.8, "many": 270}
    mass = sculpt.locks(body, made, "loose", None, 4)
    n = sculpt.normals_of(mass.vertices, mass.faces)
    q = mass.vertices
    streak = 0.5 + 0.5 * np.sin(np.arctan2(q[:, 0], q[:, 2]) * 23 + q[:, 1] * 30 + 2 * sculpt.noise(q * 14, 3))
    hair = Part(q, mass.faces, mixed(np.tile(paint(HAIR), (len(q), 1)), paint(HAIR_PALE), 0.55 * streak), normals=n).on("Head")
    return body, skin, eyes, hair


# ---- Tail

def section(points, y, angles, thick=0.012):
    """How far the body reaches at a height, for each angle around. 0 is ahead."""
    some = points[np.abs(points[:, 1] - y) < thick]
    q = some[:, [0, 2]] - [0, 0]
    return np.array([(q @ [math.sin(a), math.cos(a)]).max() for a in angles])


def hull_radius(reach, angles):
    """The distance to the hull's edge, from how far it reaches each way."""
    turned = np.cos(angles[:, None] - angles[None, :])
    return np.where(turned > 0.05, reach[None, :] / np.maximum(turned, 0.05), 9).min(1)


def tail_bones(y):
    """The share of the waist and of each joint of the tail, by height."""
    b = np.zeros((len(y), len(BONES)))
    left = np.ones(len(y))
    for i in range(TAILS - 1, -1, -1):
        wide = 0.085 if i == 0 else 0.05
        mine = 1 - smooth(-wide, wide, y + i * STEP)
        b[:, BONES.index(f"Tail{i}")] = left * mine
        left = left * (1 - mine)
    b[:, BONES.index("Waist")] = left
    return b


def tail(trunk, top):
    """From the hips down, one skin of scales. `trunk` is her body without arms, and `top(angle)` where it begins."""
    around, rows = 36, 32
    angles = np.arange(around) / around * math.tau
    length = TAILS * STEP + 0.02
    s = np.linspace(0, 1, rows) ** 0.9
    levels = np.linspace(0.12, -0.13, 11)
    table = np.stack([hull_radius(section(trunk, y, angles), angles) for y in levels])
    points = np.zeros((rows, around, 3))
    for i in range(rows):
        for j, a in enumerate(angles):
            y = top(a) + (-length - top(a)) * s[i]
            own = np.interp(-y, -levels, table[:, j])
            t = np.clip(-y / length, 0, 1)
            wide, deep = np.interp(t, [0, 0.12, 0.3, 0.55, 0.8, 1], [0.142, 0.138, 0.110, 0.068, 0.036, 0.026]), np.interp(t, [0, 0.12, 0.3, 0.55, 0.8, 1], [0.108, 0.106, 0.092, 0.060, 0.032, 0.020])
            taper = 1 / math.hypot(math.sin(a) / wide, math.cos(a) / deep)
            r = own + (taper - own) * float(1 - smooth(-0.10, 0.03, y))
            points[i, j] = (math.sin(a) * (r + 0.004), y, math.cos(a) * (r + 0.004) + 0.006 * (1 - t))
    j = np.arange(around + 1) # The seam is behind.
    points = np.roll(points, around // 2, 1)
    points = np.concatenate([points, points[:, :1]], 1)
    run = np.zeros((rows, around + 1))
    run[1:] = np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=2), 0)
    size = np.linalg.norm(points - points.mean(1, keepdims=True), axis=2).mean(1)
    # Scales get smaller toward the fluke, as they are always the same number around.
    along = np.concatenate([[0], np.cumsum(np.diff(run.mean(1)) / (size[1:] * math.tau / 24 * 0.62))])
    u = np.stack([np.broadcast_to(j / around * 24, (rows, around + 1)), np.broadcast_to(along[:, None], (rows, around + 1))], 2)
    flat = points.reshape(-1, 3)
    faces = grid(rows, around + 1)
    n = sculpt.normals_of(flat, faces)
    first, last = np.arange(rows) * (around + 1), np.arange(rows) * (around + 1) + around
    n[first] = n[last] = (n[first] + n[last]) / np.linalg.norm(n[first] + n[last], axis=1, keepdims=True)
    if ((flat - [0, 0, 0]) * [1, 0, 1] * n).sum() < 0:
        faces, n = faces[:, ::-1], -n
    y = flat[:, 1]
    color = mixed(np.tile(paint(TEAL), (len(flat), 1)), paint(BLUE), 1 - smooth(-0.75, 0.0, y))
    belly = np.clip(n[:, 2], 0, 1) ** 2
    color = mixed(color, paint("8fd6b4"), 0.45 * belly)
    return Part(flat, faces, color, tail_bones(y), u.reshape(-1, 2), n)


def fan(at, basis, reach, spread, bone, rays=11, wave=0.012, thick=0.004, across=33, along=9):
    """A fin with rays. `reach(a)` is how long it is at each angle, from -1 to 1 over the spread in degrees. Basis: across, out, face."""
    basis = np.asarray(basis, float)
    front, u = [], np.linspace(-1, 1, across)
    for k in range(along):
        t = k / (along - 1)
        for a in u:
            angle = math.radians(spread) * a
            far = reach(a)
            lift = wave * t * math.sin(a * math.pi * rays / 2) + 0.05 * far * t * t * (1 - abs(a)) - 0.12 * far * t * t * abs(a)
            front.append([math.sin(angle) * far * t, math.cos(angle) * far * t, lift])
    front = np.array(front)
    faces = grid(along, across)
    edge = np.repeat(np.linspace(0, 1, along), across)
    half = thick * (1 - 0.8 * edge)
    ray = 0.5 + 0.5 * np.tile(np.sin(u * math.pi * rays / 2), along)
    back = front - [0, 0, 1] * half[:, None]
    points = np.concatenate([front + [0, 0, 1] * half[:, None], back])
    color = mixed(np.tile(paint(FIN), (len(front), 1)), paint(BLUE), 0.55 * (1 - ray))
    color = mixed(color, paint(FIN_EDGE), 0.8 * smooth(0.72, 1.0, edge))
    n = sculpt.normals_of(front, faces)
    if n[:, 2].sum() < 0:
        faces, n = faces[:, ::-1], -n
    made = Part(points @ basis + at, np.concatenate([faces, faces[:, ::-1] + len(front)]), np.concatenate([color, color]), normals=np.concatenate([n, -n]) @ basis)
    return made.on(bone)


# ---- What she wears

def scallop(chest, tip, side, color, pale, ribs=9, size=0.053):
    """A ribbed shell that fits one breast, fanning up from a hinge below. `chest` is the skin under it."""
    out = np.array([side * 0.34, -0.05, 1.0])
    out /= np.linalg.norm(out)
    across = np.cross([side * -0.16, 1.0, 0.0], out)
    across /= np.linalg.norm(across)
    up = np.cross(out, across)
    flat = (chest - tip) @ np.stack([across, up, out], 1)
    near = (np.hypot(flat[:, 0], flat[:, 1]) < size * 1.8) & (flat[:, 2] > -0.10)
    flat = flat[near]
    tree = cKDTree(flat[:, :2])
    rows, columns = 12, 46
    spots, shade = [], []
    for i in range(rows):
        t = i / (rows - 1)
        for a in np.linspace(-1, 1, columns):
            angle = a * math.radians(112)
            rib = abs(math.cos(a * math.pi * ribs / 2))
            far = size * (0.98 + 0.80 * math.cos(angle * 0.62) ** 2 - 0.30 * abs(a) ** 3) * (1 + 0.05 * rib * t)
            spots.append((math.sin(angle) * far * t, math.cos(angle) * far * t - size * 0.86))
            shade.append((rib ** 1.5 * 0.85, 0.0022 * rib * math.sin(t * math.pi * 0.9) + 0.004))
    away, which = tree.query(spots, k=12)
    share = np.exp(-(away / 0.006) ** 2) + 1e-9
    high = (flat[which, 2] * share).sum(1) / share.sum(1)
    shade = np.array(shade)
    points = tip + np.array(spots) @ np.stack([across, up]) + (high + shade[:, 1])[:, None] * out
    faces = grid(rows, columns)
    n = sculpt.normals_of(points, faces)
    if (n @ out).sum() < 0:
        faces, n = faces[:, ::-1], -n
    sides = [points[i * columns] for i in range(rows)] + list(points[-columns:]) + [points[i * columns + columns - 1] for i in range(rows - 1, -1, -1)]
    rim = tube(sides, 0.0030, paint(pale), 6)
    hinge = ball(points[0] + out * 0.002, np.array([0.013, 0.008, 0.009]), paint(GOLD), 10)
    return joined([Part(points, faces, mixed(np.tile(paint(color), (len(points), 1)), paint(pale), shade[:, 0]), normals=n), rim, hinge]).on("Waist")


def ring(points, at, along, grow, radius, color, sides=6, count=24, near=0.009, gap=0.0):
    """A band round a limb: where a plane cuts it, a little outside. `points` is what it goes round."""
    along = along / np.linalg.norm(along)
    side = np.cross(along, [0, 0, 1.0])
    side /= np.linalg.norm(side)
    front = np.cross(side, along)
    some = points[np.abs((points - at) @ along) < near] - at
    angles = np.arange(count) / count * math.tau
    reach = np.array([(some @ (side * math.cos(a) + front * math.sin(a))).max() for a in angles])
    r = hull_radius(reach, angles) + grow
    path = at + side * (np.cos(angles) * r)[:, None] + front * (np.sin(angles) * r)[:, None]
    if gap: # Open ahead, by this much to either side.
        away = np.abs((angles - math.pi / 2 + math.pi) % math.tau - math.pi)
        turned = (angles - math.pi / 2) % math.tau
        path = path[np.argsort(turned)][np.sort(away)[::-1].size - (away > gap).sum() - ((away <= gap) & (turned > math.pi)).sum():][:(away > gap).sum()]
    return tube(path, radius, color, sides, closed=not gap)


def thinned(part, want, dense=()):
    """Fewer faces, with more of them in the places of `dense`: middle, how wide, how much finer."""
    grown = lambda r, wide, more: r * (1 + (more - 1) * np.exp(-(r / wide) ** 2))
    q = part.p.copy()
    for at, wide, more in dense: # A place swelled about its middle keeps more of its faces.
        d = q - at
        r = np.linalg.norm(d, axis=1, keepdims=True)
        q = at + d * grown(r, wide, more) / np.maximum(r, 1e-9)
    thin = trimesh.Trimesh(q, part.f, process=False).simplify_quadric_decimation(face_count=want)
    near = cKDTree(q).query(thin.vertices, k=3)
    spots = np.array(thin.vertices)
    for at, wide, more in dense[::-1]:
        table = np.linspace(0, wide * 12, 4000)
        d = spots - at
        r = np.linalg.norm(d, axis=1, keepdims=True)
        spots = np.where(r < table[-1], at + d * np.interp(r, grown(table, wide, more), table) / np.maximum(r, 1e-9), spots)
    share = 1 / np.maximum(near[0], 1e-6) ** 2
    share /= share.sum(1, keepdims=True)
    made = Part(spots, thin.faces, 0)
    for key in "cb":
        setattr(made, key, (getattr(part, key)[near[1]] * share[..., None]).sum(1))
    return made


def mermaid():
    body, skin, eyes, hair = upper()
    move = lambda q: (q - [0, HIP, 0.012]) * SIZE
    for part in (skin, eyes, hair):
        part.p = move(part.p)
    at = {k: move(v) for k, v in body.at.items()}
    joints = {"Hips": np.zeros(3), "Waist": np.zeros(3), "Head": at["neck03"], "ArmA": at["upperarm01.R"], "ElbowA": at["lowerarm01.R"], "ArmB": at["upperarm01.L"], "ElbowB": at["lowerarm01.L"],
              **{f"Tail{i}": np.array([0, -i * STEP, 0]) for i in range(TAILS)}}
    arms = skin.b[:, [BONES.index(b) for b in ("ArmA", "ElbowA", "ArmB", "ElbowB")]].sum(1)
    trunk = skin.p[arms < 0.05]
    top = lambda a: 0.085 + 0.035 * math.sin(a) ** 2 - 0.028 * max(0.0, math.cos(a)) ** 6 # Lower ahead than at the sides.
    down = tail(trunk, top)

    # Her skin ends just inside the tail.
    way = np.arctan2(skin.p[:, 0], skin.p[:, 2])
    floor = np.array([top(a) for a in way]) - 0.03
    keep = (skin.p[:, 1] > floor)[skin.f].all(1) | (arms[skin.f] > 0.5).all(1)
    used, faces = np.unique(skin.f[keep], return_inverse=True)
    skin = Part(skin.p[used], faces.reshape(-1, 3), skin.c[used], skin.b[used], normals=skin.n[used])
    hips = tail_bones(skin.p[:, 1])
    waist = skin.b[:, BONES.index("Waist")].copy()
    low = skin.p[:, 1] < 0.1
    skin.b[low] = skin.b[low] * 0 + hips[low] * waist[low, None] + np.where(np.arange(len(BONES))[None] == 1, 0, skin.b[low] * (np.arange(len(BONES)) != 1))

    # How open each place is to the light.
    everything = joined([skin, eyes, hair, down])
    open_, _ = sculpt.daylight(everything.p, everything.n, everything.p, everything.f)
    everything.c[:, :3] *= (0.45 + 0.55 * np.clip(open_ * 1.25, 0, 1))[:, None]
    count = 0
    for part in (skin, eyes, hair, down):
        part.c = everything.c[count:count + len(part.p)]
        count += len(part.p)

    face = at["head"] + np.array([0, 0.030, 0.060])
    hands = [(at["finger3-1.L"], 0.06, 1.9), (at["finger3-1.R"], 0.06, 1.9)]
    full = skin
    skin = thinned(skin, 9000, [(face, 0.075, 2.6), *hands])
    eyes = thinned(eyes, 700)
    hair = thinned(hair, 6000)

    worn = []
    row = down.p[:36] # The belt, along the upper edge of the tail
    row = row[np.argsort(np.arctan2(row[:, 0], row[:, 2]))]
    out = row * [1, 0, 1] / np.linalg.norm(row * [1, 0, 1], axis=1, keepdims=True)
    belt = tube(row + out * 0.002, 0.0065, paint(GOLD), 6, closed=True)
    belt.b = tail_bones(belt.p[:, 1])
    worn.append(belt)
    for i in range(0, 36, 2):
        pearl = ball(row[i] + out[i] * 0.007 - [0, 0.011, 0], 0.0062, paint(PEARL, 0.12), 6)
        pearl.b = tail_bones(pearl.p[:, 1])
        worn.append(pearl)
    chest = full.p[(full.b[:, 1] > 0.9)]
    for side in (-1, 1):
        half = chest[(chest[:, 0] * side > 0.02) & (np.abs(chest[:, 1] - (at["spine01"][1] - 0.035)) < 0.07)]
        tip = half[half[:, 2].argmax()]
        worn.append(scallop(chest, tip + [side * 0.007, 0, 0], side, SHELL, SHELL_PALE))
    trunk_now = full.p[full.b[:, 1] > 0.6]
    low = at["spine01"] - [0, 0.052, 0]
    worn.append(ring(trunk_now, np.array([0, low[1], low[2]]), np.array([0, 1.0, 0.02]), 0.0, 0.0036, paint(SHELL), count=40, gap=1.05).on("Waist"))
    neck = full.p[(np.abs(full.p[:, 0]) < 0.075) & (full.p[:, 1] > at["neck01"][1] - 0.03)]
    necklace = ring(neck, at["neck01"] + [0, 0.004, 0.0], np.array([0, 1.0, 0.42]), 0.001, 0.0030, paint(GOLD)).on("Waist")
    worn.append(necklace)
    middles = necklace.p[:-6].reshape(-1, 6, 3).mean(1)
    for spot in middles[::2]:
        worn.append(ball(spot, 0.0058, paint(PEARL, 0.12), 6).on("Waist"))
    # Brass at her elbows and wrists: she is a machine.
    for mark, bone in ((".R", "A"), (".L", "B")):
        limb = full.p[full.b[:, BONES.index("Elbow" + bone)] + full.b[:, BONES.index("Arm" + bone)] > 0.9]
        way = at["lowerarm01" + mark] - at["upperarm01" + mark]
        for t, owner in ((-0.014, "Arm"), (0.014, "Elbow")):
            worn.append(ring(limb, at["lowerarm01" + mark] + way / np.linalg.norm(way) * t, way, 0.0005, 0.0040, paint(GOLD), 6, 20).on(owner + bone))
        way = at["wrist" + mark] - at["lowerarm01" + mark]
        for t in (-0.022, -0.012):
            worn.append(ring(limb, at["wrist" + mark] + way / np.linalg.norm(way) * t, way, 0.0005, 0.0030, paint(GOLD), 6, 18).on("Elbow" + bone))
    for i in (1, 3, 5): # The joints of the tail
        band = ring(down.p, np.array([0, -i * STEP, 0.004]), np.array([0, 1.0, 0.0]), 0.0008, 0.0048, paint(GOLD), 6, 28, near=0.02)
        band.b = tail_bones(band.p[:, 1])
        worn.append(band)
    # A starfish in her hair.
    crown = hair.p
    star_at = crown[np.argmax(crown @ np.array([0.62, 0.66, 0.42]))]
    out = np.array([0.62, 0.5, 0.60]) / np.linalg.norm([0.62, 0.5, 0.60])
    across = np.cross([0, 1, 0], out)
    across /= np.linalg.norm(across)
    up = np.cross(out, across)
    spots, tones = [star_at + out * 0.014], [paint("ffb648", 0.12)]
    for i in range(40):
        a = i / 40 * math.tau
        r = 0.013 + 0.026 * abs(math.cos(a * 2.5)) ** 2.2
        spots.append(star_at + (across * math.sin(a) + up * math.cos(a)) * r + out * 0.003)
        tones.append(paint("f08a3a", 0.05))
    worn.append(Part(spots, [(0, 1 + (i + 1) % 40, 1 + i) for i in range(40)], np.array(tones)).on("Head"))

    # Fins.
    end = np.array([0, -TAILS * STEP - 0.005, 0.0])
    lobe = lambda a: 0.13 + 0.20 * math.exp(-((abs(a) - 0.72) / 0.30) ** 2) - 0.05 * max(0.0, abs(a) - 0.85) / 0.15
    worn.append(fan(end + [0, 0.03, 0], [[1, 0, 0], [0, -1, 0], [0, 0, 1]], lobe, 74, "Tail5", 13, 0.011, 0.005, 41, 7))
    for side in (-1, 1):
        hip = fan(np.array([side * 0.118, -0.10, 0.012]), [[side * 0.35, 0.25, 0.9], [side * 0.72, -0.70, -0.05], [side * 0.6, 0.7, -0.4]], lambda a: 0.115 * (1 - 0.35 * a * a) + 0.02 * a, 46, "Tail0", 7, 0.005, 0.003, 17, 5)
        hip.b = tail_bones(hip.p[:, 1] * 0 - 0.10)
        worn.append(hip)
    whole = joined([skin, eyes, hair, down, *worn])
    whole.b /= whole.b.sum(1, keepdims=True)
    return whole, joints, at


# ---- Her clam

def shell_half(rows=10, columns=67, ribs=11):
    """A half shell lying with its hollow up, its hinge at z = 0 and its lip toward +Z. Both faces."""
    spots, tones_in, tones_out, rim = [], [], [], []
    for i in range(rows):
        t = i / (rows - 1)
        for a in np.linspace(-1, 1, columns):
            angle = math.radians(94) * a
            rib = math.cos(a * math.pi * ribs)
            far = 0.60 * (0.62 + 0.42 * math.cos(angle * 0.86) ** 0.8) * (1 + 0.035 * rib * t)
            x, z = math.sin(angle) * far * t * 1.12, math.cos(angle) * far * t + 0.10 * t
            bowl = 0.27 * t ** 1.7
            spots.append((x, bowl + 0.020 * rib * t + 0.012 * math.sin(t * 19) * t * 0.35, z))
            ringed = 0.5 + 0.5 * math.sin(t * 34)
            tones_out.append(mixed(mixed(paint("ff5a40"), paint("ffc29a"), 0.55 * (0.5 + 0.5 * rib)), paint("b23c3c"), 0.30 * ringed + 0.2 * (1 - t)))
            tones_in.append(mixed(paint("f7c8b4"), paint("fff0e2"), 0.4 + 0.6 * t * (0.5 + 0.5 * rib)))
    low = np.array(spots)
    faces = grid(rows, columns)
    n = sculpt.normals_of(low, faces)
    if n[:, 1].sum() < 0:
        faces, n = faces[:, ::-1], -n
    high = low + n * 0.022
    count = len(low)
    outer = Part(low, faces[:, ::-1], np.array(tones_out), normals=-n)
    inner = Part(high, faces, np.array(tones_in), normals=n)
    edge = [k for k in range(count - columns, count)] # Along the lip, then back to the hinge on either side.
    left, right = [i * columns for i in range(rows)], [i * columns + columns - 1 for i in range(rows)]
    path = left + edge + right[::-1]
    lip = tube((low[path] + high[path]) / 2, 0.0125, paint("ffd9c0"), 6)
    return joined([outer, inner, lip])


def clam():
    turn = lambda part, x: (setattr(part, "p", part.p @ rotated(x).T), setattr(part, "n", part.n @ rotated(x).T), part)[2]
    def rotated(x):
        a = math.radians(x)
        return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    low = shell_half()
    low.p += [0, 0.03, -0.36]
    high = shell_half()
    high.p *= [1, 1, 1.0]
    high = turn(high, -112)
    high.p = high.p + [0, 0.07, -0.40]
    # The flesh she sits on: a cushion with a frilled edge.
    around, rows = 65, 7
    spots, tones = [(0, 0.325, 0.02)], [paint("f2a894")]
    for i in range(1, rows + 1):
        t = i / rows
        for j in range(around):
            a = j / around * math.tau
            frill = math.sin(a * 13) * smooth(0.6, 1.0, t)
            r = t * (0.36 + 0.018 * frill)
            y = 0.325 - 0.13 * t ** 3.2 + 0.020 * frill * t
            spots.append((math.sin(a) * r * 1.12, y, math.cos(a) * r * 0.92 + 0.02))
            tones.append(mixed(paint("f2a894"), paint("c25a6e"), float(smooth(0.55, 1.0, t))))
    faces = [(0, 1 + (j + 1) % around, 1 + j) for j in range(around)] + [tuple(1 + k for k in f) for f in grid(rows, around, True)]
    cushion = Part(spots, faces, np.array(tones))
    if cushion.n[:, 1].sum() < 0:
        cushion.f, cushion.n = cushion.f[:, ::-1], -cushion.n
    skirt = spots[-around:]
    wall = Part(np.array(skirt + [(x * 0.55, 0.10, z * 0.55) for x, _, z in skirt]), grid(2, around, True)[:, ::-1], paint("a84a60"))
    pearl = ball(np.array([0.36, 0.265, 0.20]), 0.062, paint("fff6e6", 0.25), 20)
    whole = joined([low, high, cushion, wall, pearl])
    open_, _ = sculpt.daylight(whole.p, whole.n, whole.p, whole.f)
    whole.c[:, :3] *= (0.40 + 0.60 * np.clip(open_ * 1.3, 0, 1))[:, None]
    return whole


# ---- The file

def write(path, whole, joints, still):
    blob, views, accessors = bytearray(), [], []

    def put(data, kind, component, target=None, normal=False, span=False):
        raw = data.tobytes()
        while len(blob) % 4:
            blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), **({"target": target} if target else {})})
        blob.extend(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data) if data.ndim > 1 else data.size, "type": kind, **({"normalized": True} if normal else {}),
                          **({"min": data.min(0).tolist(), "max": data.max(0).tolist()} if span else {})})
        return len(accessors) - 1

    def surface(part, skinned):
        out = {"POSITION": put(part.p.astype("<f4"), "VEC3", 5126, 34962, span=True), "NORMAL": put(part.n.astype("<f4"), "VEC3", 5126, 34962),
               "COLOR_0": put(np.round(np.clip(part.c, 0, 1) * 255).astype("u1"), "VEC4", 5121, 34962, True), "TEXCOORD_0": put(part.u.astype("<f4"), "VEC2", 5126, 34962)}
        if skinned:
            most = np.argsort(-part.b, 1)[:, :4]
            share = np.take_along_axis(part.b, most, 1)
            share[share < 0.01] = 0
            share /= share.sum(1, keepdims=True)
            out["JOINTS_0"] = put(np.where(share > 0, most, 0).astype("u1"), "VEC4", 5121, 34962)
            steps = np.round(share * 255).astype(int)
            steps[:, 0] += 255 - steps.sum(1)
            out["WEIGHTS_0"] = put(steps.astype("u1"), "VEC4", 5121, 34962, True)
        return {"attributes": out, "indices": put(part.f.reshape(-1).astype("<u2" if len(part.p) < 65535 else "<u4"), "SCALAR", 5123 if len(part.p) < 65535 else 5125, 34963), "material": 0}

    parent = {"Waist": "Hips", "Head": "Waist", "ArmA": "Waist", "ElbowA": "ArmA", "ArmB": "Waist", "ElbowB": "ArmB", "Tail0": "Hips", **{f"Tail{i}": f"Tail{i - 1}" for i in range(1, TAILS)}}
    meshes = [{"name": "Mermaid", "primitives": [surface(whole, True)]}, {"name": "Clam", "primitives": [surface(still, False)]}]
    # She was sculpted with her arms out. The script's angles count from arms that hang down.
    global_ = {}
    for bone in BONES:
        at = np.eye(4)
        at[:3, 3] = joints[bone]
        if bone[:-1] in ("Arm", "Elbow"):
            a, b = joints["Arm" + bone[-1]], joints["Elbow" + bone[-1]]
            way = (b - a) / np.linalg.norm(b - a)
            v = np.cross([0, -1.0, 0], way)
            c = -way[1]
            k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
            at[:3, :3] = np.eye(3) + k + k @ k / (1 + c)
        global_[bone] = at
    nodes = []
    for bone in BONES:
        local = global_[bone] if bone not in parent else np.linalg.inv(global_[parent[bone]]) @ global_[bone]
        kids = [i for i, other in enumerate(BONES) if parent.get(other) == bone]
        nodes.append({"name": bone, "matrix": local.T.reshape(-1).round(7).tolist(), **({"children": kids} if kids else {})})
    binds = np.stack([np.linalg.inv(global_[b]).T for b in BONES]).astype("<f4").reshape(-1, 16)
    nodes += [{"name": "Mermaid", "mesh": 0, "skin": 0}, {"name": "Clam", "mesh": 1}]
    file = {"asset": {"version": "2.0", "generator": "tools/casino/mermaid.py"}, "scene": 0, "scenes": [{"nodes": [0, len(BONES), len(BONES) + 1]}], "nodes": nodes, "meshes": meshes,
            "skins": [{"joints": list(range(len(BONES))), "skeleton": 0, "inverseBindMatrices": put(binds, "MAT4", 5126)}],
            "materials": [{"name": "wet", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.4}}],
            "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob) + (-len(blob)) % 4}]}
    blob.extend(b"\0" * (-len(blob) % 4))
    text = json.dumps(file, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(blob), len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print(path.name, path.stat().st_size // 1024, "KB,", len(whole.f), "and", len(still.f), "triangles")
    local = lambda b: joints[b] - joints[parent[b]] if not b.startswith("Elbow") else np.array([0, -np.linalg.norm(joints[b] - joints[parent[b]]), 0])
    for bone in ("Head", "ArmA", "ElbowA", "ArmB", "ElbowB"):
        print(bone, local(bone).round(4).tolist())


def look(parts, out, views):
    import bpy
    sys.path.insert(0, str(ROOT / "tools/blender"))
    import kit
    from PIL import Image
    kit.start()
    for part, at in parts:
        data = bpy.data.meshes.new("look")
        data.from_pydata([tuple(kit.game(*q)) for q in part.p + at], [], part.f.tolist())
        thing = kit._add("look", data, "#ffffff r0.45")
        thing.data.shade_smooth()
        layer = thing.data.color_attributes["Color"]
        for corner in thing.data.loops:
            layer.data[corner.index].color = (*part.c[corner.vertex_index, :3], 1)
    shots = []
    for eye, to, zoom in views:
        kit.look("/tmp/mermaid_look.png", eye, to, (520, 640), zoom)
        shots.append(Image.open("/tmp/mermaid_look.png").convert("RGB"))
    sheet = Image.new("RGB", (520 * len(shots), 640))
    for i, shot in enumerate(shots):
        sheet.paste(shot, (520 * i, 0))
    out.parent.mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    sheet.save(out, quality=88)


if __name__ == "__main__":
    whole, joints, at = mermaid()
    still = clam()
    write(ROOT / "art/models/casino_mermaid/casino_mermaid.glb", whole, joints, still)
    back = np.abs(whole.p[:, 0]) < 0.02
    print("back at the key", whole.p[back & (np.abs(whole.p[:, 1] - 0.2) < 0.01)][:, 2].min().round(3), "mouth", (at["jaw"] if "jaw" in at else at["head"]).round(3).tolist())
    if "--look" in sys.argv:
        look([(whole, 0), (still, np.array([1.4, -0.9, 0]))], ROOT / "out/look/mermaid.jpg", [((0.35, 0.35, 1.7), (0, 0.18, 0), 60), ((0.12, 0.52, 0.75), (0, 0.5, 0), 70), ((1.2, 0.3, -2.6), (0, -0.2, 0), 60), ((1.4, 0.2, 1.7), (1.4, -0.6, 0), 50)])
    table = ROOT / "docs/assets.csv"
    line = io.StringIO()
    csv.writer(line, lineterminator="\n").writerow(["art/models/casino_mermaid/", "The clockwork mermaid of the casino's pool and her clam, on the body of MakeHuman (CC0), made by tools/casino/mermaid.py", "Made for Skyrise", "Skyrise", "Own work"])
    lines = [l for l in table.read_text(encoding="utf-8").splitlines(keepends=True) if not l.startswith("art/models/casino_mermaid/,")]
    table.write_text("".join(lines) + line.getvalue(), encoding="utf-8")
