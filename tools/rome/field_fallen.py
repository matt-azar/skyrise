#!/usr/bin/env python3
"""Carves the wooden people who lie on the field at Philippi, dressed as two Roman armies, and what they dropped.

  tools/rome/field_fallen.py               All of them, into art/models/rome_field_fallen/rome_field_fallen.glb
  tools/rome/field_fallen.py --look        Also pictures of each, in out/fallen/
  tools/rome/field_fallen.py --look NAME   Only pictures, of these

Then run tools/rome/field_fallen_places.py, which lays them out.

Each is a lay figure: carved limbs with a ball at every joint, a smooth head without a face, a socket for its stand in
one sole and calf and a maker's brand on the nape and calf. A name with _far at its end is the same one with fewer triangles. The body under it is the one in tools/finale/body.py, which also
says how a pose is written. Each limb is spun from it, so that it keeps a human outline without any of the skin.
Tunics start as a loose skin round the body and are then let fall. Armor is a stiff one that lies closer.

COLOR.r is how open a point is to the light, COLOR.g what it is made of (KINDS, in tenths), and COLOR.b how dirty it is.
UV is a place on the wood or the cloth in meters. field_fallen.gdshader makes the rest of it.

Needs numpy, scipy, scikit-image, trimesh, fast-simplification and numba.
"""
import json
import struct
import sys
from multiprocessing import Pool
from pathlib import Path

import numba
import numpy as np
import trimesh
from scipy.ndimage import binary_fill_holes, distance_transform_edt, gaussian_filter
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale"))
import sculpt
from body import Body, triangles, _WEIGHTS
from figures import Skin, pull_straight

OUT = ROOT / "art/models/rome_field_fallen/rome_field_fallen.glb"
KINDS = {"plaster": 0, "wood": 1, "cloth": 2, "leather": 3, "bronze": 4, "iron": 5, "linen": 6, "hole": 7, "crest": 8, "mail": 9, "strips": 10}

BACK, PRONE = (-90, 0, 0), (90, 0, 0) # On the back the head points to -Z, face down to +Z. The left hand is at +X.

# "tunic" is always worn. "armor" is mail or leather, "strips" the skirt of leather under it, "helmet" True or "crest".
# "cloak" lies "over" a body or "under" it, moved by "slide" meters sideways, and "wide" and "long" in meters.
FIGURES = {
    "spread": {"pose": {"tilt": BACK, "bend": (0, 6, 8), "head": (-6, 42, 6), "arm_l": ((1, -0.12, -0.55), (0.55, -0.12, -1)), "arm_r": ((-1, -0.22, 0.45), (-0.6, -0.05, 0.9)), "hand_r": (-0.5, 0.05, 1), "turn_l": 60,
                        "leg_l": ((0.25, -0.03, 1), (0.12, -0.05, 1)), "leg_r": ((-0.62, 0.16, 0.8), (0.15, -0.2, 1)), "foot_l": (0.5, 0.7, 0.45), "foot_r": (-0.7, 0.25, 0.5), "curl_l": 0.35, "curl_r": 0.2},
               "armor": "mail", "strips": True, "helmet": "crest"},
    "knee": {"pose": {"tilt": BACK, "bend": (0, -8, -6), "head": (4, -58, -4), "arm_l": ((0.95, -0.2, 0.5), (-0.55, 0.42, 0.62)), "arm_r": ((-0.8, -0.18, -0.9), (0.25, -0.1, -1)), "hand_l": (-0.9, -0.1, 0.3),
                      "leg_l": ((0.2, 0.72, 0.72), (0.12, -0.86, 0.42)), "leg_r": ((-0.3, -0.03, 1), (-0.2, -0.04, 1)), "foot_r": (-0.65, 0.6, 0.4), "foot_l": (0.2, -0.12, 1), "curl_l": 0.4, "curl_r": 0.5},
             "helmet": False, "cloak": {"lies": "under", "wide": 1.25, "long": 1.35, "slide": -0.28}},
    "reach": {"pose": {"tilt": PRONE, "bend": (-4, 0, 7), "head": (-6, 62, 0), "arm_l": ((0.55, -0.1, 1), (-0.1, -0.12, 1)), "arm_r": ((-1, -0.22, -0.25), (-0.35, -0.14, 0.95)), "hand_l": (0.1, -0.05, 1),
                       "leg_l": ((0.2, -0.03, -1), (0.12, 0.02, -1)), "leg_r": ((-0.28, -0.03, -1), (-0.35, 0.03, -1)), "foot_l": (0.35, -0.5, -0.8), "foot_r": (-0.5, -0.45, -0.75), "curl_l": 0.45, "curl_r": 0.3},
              "armor": "leather", "strips": True, "helmet": True},
    "crawl": {"pose": {"tilt": PRONE, "bend": (0, 10, -14), "head": (0, -60, 0), "arm_l": ((0.9, -0.16, 0.6), (0.15, -0.12, 1)), "arm_r": ((-0.75, -0.2, -0.75), (-0.3, -0.06, -1)), "hand_r": (0, 0.0, -1), "turn_r": 90,
                       "leg_l": ((1, -0.1, -0.12), (-0.05, -0.05, -1)), "leg_r": ((-0.12, -0.02, -1), (-0.1, 0.02, -1)), "foot_l": (0.5, -0.2, -0.85), "foot_r": (-0.4, -0.45, -0.8), "curl_l": 0.3, "curl_r": 0.35},
              "helmet": "crest", "cloak": {"lies": "over", "wide": 1.0, "long": 1.15, "slide": 0.12}},
    "curled": {"pose": {"tilt": (0, 0, 90), "bend": (34, 0, 0), "head": (22, 0, 8), "arm_l": ((-0.05, -0.35, 1), (-0.75, -0.25, 0.5)), "arm_r": ((-0.35, -0.12, 1), (-0.9, 0.0, 0.25)),
                        "leg_l": ((0.45, -0.14, 0.9), (0.85, -0.12, -0.6)), "leg_r": ((0.75, -0.03, 0.65), (0.8, -0.02, -0.7)), "foot_l": (0.9, -0.15, 0.2), "foot_r": (0.8, 0, 0.5), "curl_l": 0.5, "curl_r": 0.4},
               "armor": "mail", "strips": True, "helmet": True},
    "twisted": {"pose": {"tilt": (-80, 0, 0), "bend": (0, 30, 0), "head": (2, 34, 10), "arm_l": ((0.6, -0.42, -0.85), (0.75, -0.2, -0.5)), "arm_r": ((-0.35, -0.45, 0.6), (0.35, -0.2, 0.9)),
                         "leg_l": ((0.75, -0.02, 0.8), (-0.1, -0.12, 1)), "leg_r": ((0.42, 0.0, 1), (-0.35, -0.12, 0.9)), "foot_l": (0.6, 0.1, 0.8), "foot_r": (0.6, 0.35, 0.7), "curl_l": 0.2, "curl_r": 0.45},
                "helmet": False, "armor": "leather", "strips": True},
    "slumped": {"pose": {"tilt": (28, 0, 0), "bend": (62, 10, 6), "head": (34, 12, 10), "arm_l": ((0.42, -0.75, 0.55), (0.2, -0.55, 0.75)), "arm_r": ((-0.45, -0.9, 0.3), (-0.3, -0.5, 0.8)),
                         "leg_l": ((0.34, 0.03, 1), (0.1, -0.06, 1)), "leg_r": ((-0.62, 0.2, 0.8), (0.62, -0.28, 0.75)), "foot_l": (0.35, 0.75, 0.5), "foot_r": (0.2, -0.1, 0.9), "curl_l": 0.3, "curl_r": 0.35},
                "helmet": True, "cloak": {"lies": "over", "wide": 1.15, "long": 1.05, "slide": 0.0}},
    "bowed": {"pose": {"tilt": (76, 0, 0), "bend": (42, -6, 6), "head": (-14, -38, 0), "arm_l": ((0.6, -0.5, 0.9), (0.1, -0.12, 1)), "arm_r": ((-0.7, -0.5, 0.1), (-0.1, -0.2, 1)),
                       "leg_l": ((0.28, -0.72, 0.62), (0.05, -0.1, -1)), "leg_r": ((-0.34, -0.72, 0.42), (-0.12, -0.1, -1)), "foot_l": (0.1, -0.3, -1), "foot_r": (-0.2, -0.3, -1), "curl_l": 0.35, "curl_r": 0.5},
              "armor": "mail", "strips": True, "helmet": "crest"},
    # For lying across somebody else, face down and face up.
    "draped": {"pose": {"tilt": (78, 0, 0), "bend": (42, 0, 8), "head": (16, 30, 0), "arm_l": ((0.45, -0.75, 0.75), (0.15, -0.35, 1)), "arm_r": ((-0.75, -0.7, 0.35), (-0.5, -0.4, 0.85)),
                        "leg_l": ((0.24, -0.34, -1), (0.1, -0.2, -1)), "leg_r": ((-0.3, -0.38, -0.9), (-0.45, -0.2, -0.9)), "foot_l": (0.3, -0.5, -0.8), "foot_r": (-0.6, -0.4, -0.6), "curl_l": 0.3, "curl_r": 0.25},
               "armor": "leather", "strips": True, "helmet": True},
    "arched": {"pose": {"tilt": (-84, 0, 0), "bend": (-26, 8, 0), "head": (-24, -28, 0), "arm_l": ((0.75, -0.6, -0.7), (0.4, -0.35, -1)), "arm_r": ((-0.95, -0.55, -0.2), (-0.8, -0.35, 0.4)),
                        "leg_l": ((0.2, -0.22, 1), (0.05, -0.34, 1)), "leg_r": ((-0.5, -0.12, 0.9), (0.05, -0.5, 0.9)), "foot_l": (0.4, 0.55, 0.6), "foot_r": (-0.4, 0.3, 0.8), "curl_l": 0.25, "curl_r": 0.35},
               "armor": "mail", "helmet": "crest", "strips": True},
}


# ---- Shapes

class Piece:
    def __init__(self, points, faces, kind, uv=None, dirt=0.0, sheet=False):
        self.points, self.faces, self.kind = np.asarray(points, float), np.asarray(faces, int), kind
        self.uv = np.zeros((len(self.points), 2)) if uv is None else np.asarray(uv, float)
        self.dirt, self.sheet = dirt, sheet

    def moved(self, turn=np.eye(3), at=(0, 0, 0), size=1.0):
        return Piece(self.points * size @ np.asarray(turn).T + at, self.faces, self.kind, self.uv, self.dirt, self.sheet)


def grid(rows, kind, wrap=True, uv=None, ends=True, dirt=0.0, sheet=False):
    """Rows of points, each a ring round +X-ward if it wraps. Rings must run so that faces look outward: see fix()."""
    rows = np.asarray(rows, float)
    n, m = rows.shape[:2]
    faces, across = [], m if wrap else m - 1
    for i in range(n - 1):
        for k in range(across):
            a, b, c, d = i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k
            faces += [(a, b, c), (a, c, d)]
    if uv is None:
        round_ = np.linspace(0, 1, m)[None, :] * np.linalg.norm(np.diff(rows, axis=1), axis=2).sum(1).mean()
        along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(rows.mean(1), axis=0), axis=1))])[:, None]
        uv = np.stack(np.broadcast_arrays(round_, along), 2).reshape(-1, 2)
    points = rows.reshape(-1, 3)
    if wrap and ends:
        middle = len(points)
        points = np.concatenate([points, [rows[0].mean(0), rows[-1].mean(0)]])
        uv = np.concatenate([uv, [uv[0], uv[-1]]])
        for k in range(m):
            faces += [(middle, (k + 1) % m, k), (middle + 1, (n - 1) * m + k, (n - 1) * m + (k + 1) % m)]
    made = Piece(points, faces, kind, uv, dirt, sheet)
    return outward(made) if wrap else made


def outward(piece):
    if trimesh.Trimesh(piece.points, piece.faces, process=False).volume < 0:
        piece.faces = piece.faces[:, ::-1]
    return piece


def frame(way, like=(0, 1, 0)):
    """A turn that takes +Y to `way`."""
    y = np.asarray(way, float) / np.linalg.norm(way)
    x = np.cross(like if abs(np.dot(like, y)) < 0.95 else (1, 0, 0), y)
    x /= np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


def lathe(outline, kind, sides=12, stretch=(1, 1), dirt=0.0):
    """[radius, height] spun round +Y."""
    a = np.arange(sides) * 2 * np.pi / sides
    return grid([np.stack([np.sin(a) * r * stretch[0], np.full(sides, y), np.cos(a) * r * stretch[1]], 1) for r, y in outline], kind, dirt=dirt)


def ball(r, at, kind="wood", sides=10, rows=6):
    b = np.linspace(-np.pi / 2 * 0.93, np.pi / 2 * 0.93, rows)
    return lathe([(np.cos(t) * r, np.sin(t) * r) for t in b], kind, sides).moved(at=at)


def rod(a, b, r, kind, sides=6, end=None):
    a, b = np.array(a, float), np.array(b, float)
    long = np.linalg.norm(b - a)
    return lathe([(r, 0), (r if end is None else end, long)], kind, sides).moved(frame(b - a), a)


def box(size, at, kind, turn=np.eye(3)):
    w, h, d = np.array(size) / 2
    ring = [(-w, -d), (w, -d), (w, d), (-w, d)]
    points, faces = [], []
    for y in (-h, h):
        points += [(x, y, z) for x, z in ring]
    for quad in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): # Every face with its own corners, for a crisp edge.
        faces.append(quad)
    p = np.array(points)[np.array(faces).ravel()]
    f = np.concatenate([[[4 * i, 4 * i + 1, 4 * i + 2], [4 * i, 4 * i + 2, 4 * i + 3]] for i in range(6)])
    return outward(Piece(p, f, kind, p[:, [0, 1]] + p[:, [2, 2]])).moved(turn, at)


# ---- The figure

def share(body, *starts):
    """How far each point of the body belongs to bones whose names start so."""
    total = np.zeros(len(body.rest))
    for bone, rows in _WEIGHTS.items():
        if bone.startswith(starts):
            np.add.at(total, [int(i) for i, _ in rows], [w for _, w in rows])
    return total


SIDES = 10
SEGMENTS = [ # Its bone, the bone it ends at, whose skin it follows and in how many rows
    ("upperarm01", "lowerarm01", ("upperarm",), 7), ("lowerarm01", "wrist", ("lowerarm",), 7), ("upperleg01", "lowerleg01", ("upperleg",), 8), ("lowerleg01", "foot", ("lowerleg",), 9)]


def outline(body, starts, a, b, rows, reach=0.13):
    """How far the skin is from a line, all round it and along it, with everything small smoothed away."""
    ok = share(body, *starts) > 0.25
    p = body.rest[ok]
    turn = frame(b - a, (0, 0, 1))
    q = (p - a) @ turn
    long = np.linalg.norm(b - a)
    angle, far = np.arctan2(q[:, 0], q[:, 2]), np.hypot(q[:, 0], q[:, 2])
    keep = far < reach
    q, angle, far = q[keep], angle[keep], far[keep]
    ts, angles = np.linspace(0, long, rows), np.arange(SIDES) * 2 * np.pi / SIDES
    out = np.zeros((rows, SIDES))
    for i, t in enumerate(ts):
        near = np.exp(-((q[:, 1] - t) / 0.02) ** 2)
        columns = np.stack([np.ones(len(far)), np.sin(angle), np.cos(angle), np.sin(2 * angle), np.cos(2 * angle)], 1)
        w = near[:, None] * columns
        fit = np.linalg.solve(w.T @ columns + np.eye(5) * 1e-3 * near.sum() + 1e-9 * np.eye(5), w.T @ far)
        out[i] = np.stack([np.ones(SIDES), np.sin(angles), np.cos(angles), np.sin(2 * angles), np.cos(2 * angles)], 1) @ fit
    return ts, angles, np.clip(out, 0.018, reach), turn


def limb(body, bone, end, starts, rows):
    a, b = body.head(bone), body.head(end)
    ts, angles, radius, turn = outline(body, starts, a, b, rows)
    long = ts[-1]
    first, last = radius[0].mean() * 0.86, radius[-1].mean() * 0.86
    if bone.startswith("upperleg"):
        first = 0.066
    if bone.startswith("upperarm"):
        first = 0.05
    # Rounded off short of the joint, where the ball shows.
    ends = [(first * 0.5, 0.45), (first * 0.56, 0.8), (first * 0.8, 0.97)]
    others = [(long - last * 0.8, 0.97), (long - last * 0.56, 0.8), (long - last * 0.5, 0.45)]
    inner = np.linspace(first * 1.1, long - last * 1.1, rows - 2)
    rings, along = [], []
    for t, much in ends + [(t, 1.0) for t in inner] + others:
        r = np.array([np.interp(t, ts, radius[:, k]) for k in range(SIDES)]) * much
        rings.append(np.stack([np.sin(angles) * r, np.full(SIDES, t), np.cos(angles) * r], 1))
    made = grid(rings, "plaster")
    made.uv += len(bone) * 0.37
    there = body.turned[bone]
    place = lambda p: (p @ turn.T) @ there.T + body.at[bone]
    parts = [Piece(place(made.points), made.faces, "plaster", made.uv)]
    if not bone.startswith(("upperarm", "upperleg")): # A pin on both sides of the knee and elbow
        for s in (-1, 1):
            pin = lathe([(0.009, 0), (0.009, 0.004), (0.004, 0.006)], "bronze", 7).moved(frame((s, 0, 0)), (s * first * 0.97, 0, 0))
            parts.append(Piece(place(pin.points), pin.faces, "bronze", pin.uv))
    if bone.startswith("lowerleg") and bone.endswith(".R"): # Where the stand's rod goes in, and the maker's brand
        for r, h, kind in ((0.0125, 0.003, "bronze"), (0.008, 0.0034, "hole")):
            i = np.interp(long * 0.42, ts, radius[:, SIDES // 2])
            pin = lathe([(r, -0.01), (r, h)], kind, 9).moved(frame((0, 0, -1)), (0, long * 0.42, -i))
            parts.append(Piece(place(pin.points), pin.faces, kind, pin.uv))
        parts += [Piece(place(b.points), b.faces, b.kind, b.uv) for b in brand((0, long * 0.62, -np.interp(long * 0.62, ts, radius[:, SIDES // 2]) - 0.001), frame((0, 0, -1), (1, 0, 0)))]
    return parts, first, last


def brand(at, turn, size=0.016):
    """A burnt mark: a ring with a bar through it and three pips."""
    a = np.arange(14) * 2 * np.pi / 14
    ring = grid([np.stack([np.sin(a) * r, np.full(14, 0.0012), np.cos(a) * r * 0.8], 1) for r in (size * 0.82, size)], "hole", ends=False)
    parts = [ring, box((size * 1.3, 0.001, size * 0.16), (0, 0.001, 0), "hole")] + [box((size * 0.16, 0.001, size * 0.2), (x * size * 0.4, 0.001, 0.38 * size), "hole") for x in (-1, 0, 1)]
    return [p.moved(turn, at) for p in parts]


def head(body):
    """A smooth egg with a hint of a brow, on a neck, with a seam between them."""
    base = body.head("head")
    skull = np.array([int(i) for i, w in _WEIGHTS["head"] if w > 0.9])
    top = body.rest[skull][:, 1].max() - base[1]
    middle = body.rest[skull][:, 2].mean() - base[2] - 0.004
    a = np.arange(16) * 2 * np.pi / 16
    rings = []
    for t in np.sin(np.linspace(-np.pi / 2 * 0.94, np.pi / 2 * 0.95, 14)):
        y = top - 0.114 + t * 0.114
        r = np.sqrt(max(1 - t * t, 0.0))
        chin = np.clip(-t, 0, 1)
        wide, deep = 0.077 * r * (1 - 0.2 * chin), 0.098 * r * (1 - 0.1 * chin)
        front = 0.004 * np.exp(-((t - 0.18) / 0.13) ** 2) + 0.007 * np.exp(-((t + 0.22) / 0.2) ** 2) * np.clip(np.cos(a), 0, 1) ** 8 # The brow, and a ridge where a nose would be
        rings.append(np.stack([np.sin(a) * wide, np.full(16, y), middle + 0.018 * chin + np.cos(a) * (deep + front * np.clip(np.cos(a), 0, 1))], 1))
    parts = [grid(rings, "plaster")]
    nape = np.array([0, top - 0.10, middle - 0.0995])
    parts += brand(nape, frame((0, -0.02, -1), (1, 0, 0)), 0.02)
    there = body.turned["head"]
    parts = [p.moved(there, body.at["head"] + there @ -np.array([0, 0, 0])) for p in parts]
    low, high = body.at["neck01"] - body.turned["neck01"] @ [0, 0.02, 0], body.at["head"] + there @ [0, top - 0.205, middle - 0.012]
    parts += [ball(0.047, high, rows=7), rod(low, low + (high - low) * 0.86, 0.056, "plaster", 12, 0.05)]
    return parts, (top, middle)


def helmet(top, middle, crest):
    """A bronze helmet over the head, in the space of its bone."""
    parts = []
    a = np.arange(18) * 2 * np.pi / 18
    ring = lambda y, w, d, tip=0.0: np.stack([np.sin(a) * w, y + tip * np.cos(a), middle + np.cos(a) * d], 1)
    brow = top - 0.095
    rows = [ring(brow - 0.03, 0.094, 0.112, 0.022), ring(brow + 0.0, 0.096, 0.115, 0.012), ring(brow + 0.03, 0.092, 0.111)]
    rows += [ring(brow + 0.03 + np.sin(t) * 0.085, 0.091 * np.cos(t), 0.11 * np.cos(t)) for t in np.linspace(0.3, 1.5, 5)]
    parts.append(grid(rows, "bronze", ends=False, sheet=True))
    parts.append(grid([ring(brow + 0.012, 0.099, 0.119, 0.012), ring(brow + 0.02, 0.103, 0.123, 0.012), ring(brow + 0.028, 0.098, 0.117, 0.012)], "bronze", ends=False))
    # The neck guard behind, and a peak over the brow
    b = np.linspace(np.pi * 0.62, np.pi * 1.38, 9)
    parts.append(grid([np.stack([np.sin(b) * w, y - 0.0 * b, middle + np.cos(b) * d], 1) for y, w, d in ((brow - 0.022, 0.094, 0.112), (brow - 0.05, 0.1, 0.125), (brow - 0.062, 0.122, 0.165))], "bronze", wrap=False, sheet=True))
    b = np.linspace(-1.0, 1.0, 7)
    parts.append(grid([np.stack([np.sin(b) * w, y + 0.012 * np.cos(b), middle + np.cos(b) * d], 1) for y, w, d in ((brow + 0.018, 0.098, 0.118), (brow + 0.012, 0.104, 0.142))], "bronze", wrap=False, sheet=True))
    for s in (-1, 1): # Cheek pieces
        rows = []
        for t, back, front in ((0.0, -0.012, 0.05), (0.3, -0.006, 0.058), (0.55, 0.004, 0.05), (0.8, 0.02, 0.068), (1.0, 0.04, 0.062)):
            z = np.linspace(back, front, 4)
            rows.append(np.stack([s * (0.093 - 0.018 * t - 0.55 * np.clip(z - 0.02, 0, 1) ** 1.1 * (0.6 + t * 0.5)), np.full(4, brow - 0.02 - t * 0.115), middle + z + 0.012], 1))
        parts.append(grid(rows, "bronze", wrap=False, sheet=True))
    parts.append(ball(0.016, (0, brow + 0.118, middle), "bronze", 8, 5))
    if crest:
        rows = []
        for t in np.linspace(-0.5, 2.5, 13): # From the brow over the top to the back
            c, s = np.cos(t), np.sin(t)
            up = np.array([0, s, c])
            foot = np.array([0, brow + 0.03 + s * 0.092, middle + c * 0.112])
            tall = 0.062 * np.clip(1.15 - abs(t - 1.0) / 1.7, 0.2, 1)
            rows.append([foot + [0.009, 0, 0], foot + up * tall + [0.014, 0, 0], foot + up * tall * 1.14, foot + up * tall + [-0.014, 0, 0], foot - [0.009, 0, 0]])
        parts.append(grid(rows, "crest"))
    return parts


def figure(how):
    """The bare wooden person: its pieces, the skin that cloth lies on, and its head's place."""
    body = Body(muscle=0.75, weight=-0.05, height=1.76)
    posed = body.pose({"face": None, **how["pose"]})
    low = posed[np.unique(triangles("body"))][:, 1].min()
    posed[:, 1] -= low
    for joint in body.at.values():
        joint[1] -= low
    parts, sizes = [], {}
    for mark in (".L", ".R"):
        for bone, end, starts, rows in SEGMENTS:
            made, first, last = limb(body, bone + mark, end + mark, starts, rows)
            parts += made
            sizes[bone + mark], sizes[end + mark] = max(first, sizes.get(bone + mark, 0)), last
        for joint in ("upperarm01", "lowerarm01", "wrist", "upperleg01", "lowerleg01", "foot"):
            parts.append(ball(sizes[joint + mark] * (0.93 if joint not in ("wrist", "foot") else 1.0), body.at[joint + mark]))
    faces = triangles("body")
    whole = trimesh.Trimesh(posed, faces, process=False)
    rest = body.rest
    for mark in ("L", "R"):
        hand = share_marked(body, ("wrist", "finger", "metacarpal"), mark)
        foot = share_marked(body, ("foot", "toe"), mark)
        for mine, want, kind in ((hand, 250, "plaster"), (foot, 170, "plaster")):
            part = trimesh.Trimesh(posed, faces[(mine[faces] > 0.6).all(1)], process=False)
            part.remove_unreferenced_vertices()
            trimesh.smoothing.filter_taubin(part, iterations=4)
            part = part.simplify_quadric_decimation(face_count=want)
            parts.append(Piece(part.vertices, part.faces, kind, part.vertices[:, [0, 2]]))
        parts += sandal(body, mark)
    trunk = share(body, "spine", "pelvis", "root", "clavicle", "shoulder", "breast")
    part = trimesh.Trimesh(posed, faces[(trunk[faces] > 0.45).all(1)], process=False)
    part.remove_unreferenced_vertices()
    part = part.simplify_quadric_decimation(face_count=420)
    parts.append(Piece(part.vertices, part.faces, "plaster", part.vertices[:, [0, 2]]))
    made, crown = head(body)
    parts += made
    if how.get("helmet"):
        parts += [p.moved(body.turned["head"], body.at["head"]) for p in helmet(*crown, how["helmet"] == "crest")]
    whole.remove_unreferenced_vertices()
    return body, posed, parts, whole


def share_marked(body, starts, mark):
    total = np.zeros(len(body.rest))
    for bone, rows in _WEIGHTS.items():
        if bone.startswith(starts) and bone.endswith(mark):
            np.add.at(total, [int(i) for i, _ in rows], [w for _, w in rows])
    return total


def sandal(body, mark):
    """A soldier's boot: a thick sole and straps up the shin."""
    foot, shin = body.turned["foot." + mark], body.turned["lowerleg01." + mark]
    ankle, rest = body.at["foot." + mark], body.head("foot." + mark)
    skin = body.rest[share_marked(body, ("foot", "toe"), mark) > 0.6]
    parts = []
    low, high = skin.min(0), skin.max(0)
    zs = np.linspace(low[2] - 0.004, high[2] + 0.006, 9)
    ring = []
    for z in zs: # The outline of the sole
        near = skin[np.abs(skin[:, 2] - z) < 0.02]
        near = near if len(near) > 3 else skin[np.abs(skin[:, 2] - z) < 0.05]
        ring.append((near[:, 0].min() - 0.002, near[:, 0].max() + 0.002, z))
    outline_ = np.array([(x, z) for x, _, z in ring] + [(x, z) for _, x, z in ring[::-1]])
    rows = [np.stack([outline_[:, 0], np.full(len(outline_), y), outline_[:, 1]], 1) for y in (low[1] - 0.012, low[1] + 0.006)]
    sole = grid(rows, "leather", dirt=0.5)
    parts.append(Piece((sole.points - rest) @ foot.T + ankle, sole.faces, "leather", sole.uv, 0.5))
    if mark == "R": # Where the stand goes in
        for r, h, kind in ((0.015, 0.003, "bronze"), (0.0095, 0.0035, "hole")):
            pin = lathe([(r, 0), (r, h)], kind, 9).moved(frame((0, -1, 0)), (rest[0], low[1] - 0.012, (low[2] * 0.62 + high[2] * 0.38)))
            parts.append(Piece((pin.points - rest) @ foot.T + ankle, pin.faces, kind, pin.uv))
    # Straps over the foot
    for f in (0.3, 0.45, 0.6, 0.75):
        z = low[2] + (high[2] - low[2]) * f
        near = skin[np.abs(skin[:, 2] - z) < 0.012]
        if len(near) < 6:
            continue
        x = np.linspace(near[:, 0].min(), near[:, 0].max(), 6)
        y = np.array([near[np.abs(near[:, 0] - v) < 0.016][:, 1].max(initial=low[1] + 0.02) for v in x]) + 0.004
        y[[0, -1]] = low[1] + 0.01
        x[0] -= 0.003; x[-1] += 0.003
        strap = grid([np.stack([x, y, np.full(6, z - 0.007)], 1), np.stack([x, y, np.full(6, z + 0.007)], 1)], "leather", wrap=False, sheet=True)
        parts.append(Piece((strap.points - rest) @ foot.T + ankle, strap.faces, "leather", strap.uv, 0.4, True))
    a, b = body.head("lowerleg01." + mark), body.head("foot." + mark)
    ts, angles, radius, turn = outline(body, ("lowerleg",), a, b, 14)
    for t in (0.96, 0.88, 0.8, 0.72): # And round the ankle
        r = np.array([np.interp(t * ts[-1], ts, radius[:, k]) for k in range(SIDES)]) + 0.0035
        rows = [np.stack([np.sin(angles) * r, np.full(SIDES, t * ts[-1] + d + 0.012 * np.cos(angles)), np.cos(angles) * r], 1) for d in (-0.007, 0.007)]
        strap = grid(rows, "leather", ends=False)
        parts.append(Piece((strap.points @ turn.T) @ shin.T + body.at["lowerleg01." + mark], strap.faces, "leather", strap.uv, 0.4))
    return parts


# ---- Clothes

class Worn:
    """Where a garment ends is said on the standing body, and each place in the air asks the skin nearest to it."""

    def __init__(self, body, posed):
        faces = triangles("body")
        used = np.unique(faces)
        self.rest = np.concatenate([body.rest[used], body.rest[faces].mean(1)])
        self.points = np.concatenate([posed[used], posed[faces].mean(1)])
        arm = share(body, "upperarm", "lowerarm", "wrist", "finger", "metacarpal")
        head_ = share(body, "head", "neck", "jaw", "oculi", "levator", "oris", "orbi", "tempo", "risor", "special", "tongue", "eye")
        self.arm, self.head = (np.concatenate([v[used], v[faces].mean(1)]) for v in (arm, head_))
        self.along = np.zeros(len(self.rest))
        for mark, s in ((".L", 1), (".R", -1)):
            a, b = body.head("upperarm01" + mark), body.head("lowerarm01" + mark)
            t = (self.rest - a) @ (b - a) / ((b - a) @ (b - a))
            self.along = np.where(self.rest[:, 0] * s > 0, t, self.along)
        self.tree = cKDTree(self.points)
        self.neck, self.knee = body.head("neck01"), body.head("lowerleg01.L")[1]
        self.waist = body.head("spine04")[1]

    def field(self, low, sleeve, collar):
        """Above 0 on what is covered: from height `low` up, down the arm by `sleeve` of its length, `collar` from the neck."""
        on_arm = np.where(self.arm > 0.35, (sleeve - self.along) * 0.3, 1.0)
        field = np.minimum(self.rest[:, 1] - low, on_arm)
        field = np.where(self.arm > 0.35, on_arm, field)
        return np.where(self.head > 0.5, -0.1, np.minimum(field, np.linalg.norm(self.rest - self.neck - [0, 0.02, 0.01], axis=1) - collar))

    def shell(self, field, loose, close=0.055, cell=0.0125):
        """A skin `loose` meters off the body wherever the field is above 0, without its narrow gaps."""
        source = field > -0.04
        points, room = self.points[source], (np.full(len(self.points), loose) if np.isscalar(loose) else loose)[source]
        low = points.min(0) - close - 0.12
        count = np.ceil((points.max(0) + close + 0.12 - low) / cell).astype(int)
        free = np.ones(count, bool)
        at = np.round((points - low) / cell).astype(int)
        free[tuple(at.T)] = False
        more = np.zeros(count)
        more[tuple(at.T)] = room
        far, where = distance_transform_edt(free, return_indices=True)
        far = far * cell - gaussian_filter(more[tuple(where)], 2)
        solid = binary_fill_holes(far < close)
        deep = distance_transform_edt(solid) * cell - close - 0.5 * cell
        v, f, _, _ = marching_cubes(gaussian_filter(deep, 1.0), 0.0)
        mesh = trimesh.Trimesh(v * cell + low, f, process=True)
        if mesh.volume < 0:
            mesh.invert()
        mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
        trimesh.smoothing.filter_taubin(mesh, iterations=8)
        return self.clipped(mesh, field)

    def asked(self, points, values):
        far, near = self.tree.query(points, k=6)
        w = 1 / (far + 0.004) ** 2
        w /= w.sum(1, keepdims=True)
        return (values[near] * (w[..., None] if values.ndim > 1 else w)).sum(1)

    def clipped(self, mesh, field):
        """Cuts the skin along the line where the field is 0."""
        value = self.asked(mesh.vertices, field)
        for _ in range(6): # Or the line is as jagged as the skin's points are.
            total, count = np.zeros(len(value)), np.zeros(len(value))
            e = mesh.edges_unique
            np.add.at(total, e[:, 0], value[e[:, 1]]); np.add.at(total, e[:, 1], value[e[:, 0]])
            np.add.at(count, e.ravel(), 1)
            value = value * 0.5 + 0.5 * total / np.maximum(count, 1)
        points, faces, made = list(mesh.vertices), [], {}
        def cut(i, j):
            key = (min(i, j), max(i, j))
            if key not in made:
                t = value[key[0]] / (value[key[0]] - value[key[1]])
                made[key] = len(points)
                points.append(mesh.vertices[key[0]] * (1 - t) + mesh.vertices[key[1]] * t)
            return made[key]
        for f in mesh.faces:
            inside = [value[i] > 0 for i in f]
            if all(inside):
                faces.append(tuple(f))
            elif any(inside):
                loop = []
                for k in range(3):
                    i, j = f[k], f[(k + 1) % 3]
                    if inside[k]:
                        loop.append(i)
                    if inside[k] != inside[(k + 1) % 3]:
                        loop.append(cut(i, j))
                faces += [(loop[0], loop[k], loop[k + 1]) for k in range(1, len(loop) - 1)]
        result = trimesh.Trimesh(np.array(points), np.array(faces), process=False)
        result.merge_vertices(digits_vertex=4)
        result.update_faces(result.nondegenerate_faces())
        result.remove_unreferenced_vertices()
        return max(result.split(only_watertight=False), key=lambda m: len(m.faces))

    def chart(self, mesh, even=12):
        """UV on the standing body: how far round, and how high, evened out along the cloth."""
        rest = self.asked(mesh.vertices, self.rest)
        a, b = mesh.edges_unique.T
        count = np.maximum(np.bincount(np.concatenate([a, b]), minlength=len(rest)), 1)[:, None]
        for _ in range(even):
            total = np.zeros_like(rest)
            np.add.at(total, a, rest[b])
            np.add.at(total, b, rest[a])
            rest = rest * 0.4 + 0.6 * total / count
        angle = np.arctan2(rest[:, 0], rest[:, 2])
        return np.stack([angle * 0.16, rest[:, 1]], 1)


def fall(points, faces, skin, held=None, more=1.05, steps=170, rounds=10, floor=0.005, seed=1, grip=0.8):
    """Lets a cloth of triangles, cut a little too large, settle on the body and the ground."""
    mesh = trimesh.Trimesh(points, faces, process=False)
    first, second = mesh.edges_unique.T
    pairs, edge = mesh.face_adjacency_unshared, np.linalg.norm(points[first] - points[second], axis=1)
    rest = np.concatenate([edge * more, np.linalg.norm(points[pairs[:, 0]] - points[pairs[:, 1]], axis=1) * more])
    first, second = np.concatenate([first, pairs[:, 0]]), np.concatenate([second, pairs[:, 1]])
    stiff = np.concatenate([np.full(len(edge), 1.0), np.full(len(pairs), 0.05)])
    dice = np.random.default_rng(seed)
    order = dice.permutation(len(first))
    first, second, rest, stiff = first[order], second[order], rest[order], stiff[order]
    p = points + dice.normal(0, 0.0012, points.shape)
    p[:, 1] = np.maximum(p[:, 1], floor)
    held = np.zeros(0, int) if held is None else held
    anchor, old = p[held].copy(), p.copy()
    for _ in range(steps):
        move = (p - old) * 0.94
        old = p.copy()
        p = p + move + np.array([0, -9.8 / 160 ** 2, 0])
        near, out = skin.nearest(p)
        touching = pull_straight(p, first, second, rest, stiff, rounds, near, out, held, anchor)
        old[touching] += (p[touching] - old[touching]) * grip
        low = p[:, 1] < floor
        p[low, 1] = floor
        old[low] = p[low]
    return p


def dressed(body, posed, whole, parts, how, seed):
    """The clothes of a figure, from the inside out."""
    worn, pieces = Worn(body, posed), []
    skin = Skin(whole)
    rest = worn.rest
    waist = worn.waist + 0.02
    armored = how.get("armor")
    limbs = [trimesh.Trimesh(q.points, q.faces, process=False) for q in parts if q.kind in ("plaster", "wood") and len(q.points) > 60]
    skin = Skin(trimesh.util.concatenate([whole] + limbs))
    # A tunic to above the knee, belted, with sleeves to the elbow
    hem = worn.knee + 0.10 + 0.025 * np.sin(rest[:, 0] * 23 + seed)
    field = worn.field(hem, 0.72, 0.085)
    for part in parts: # What is worn over goes in a little, or it would come through where the cloth is thinned.
        if part.kind in ("plaster", "wood"):
            deep = np.clip(worn.asked(part.points, field) / 0.03, 0, 1)
            part.points = part.points - trimesh.Trimesh(part.points, part.faces, process=False).vertex_normals * (deep * 0.009)[:, None]
    loose = np.interp(rest[:, 1], [worn.knee, waist - 0.12, waist, waist + 0.10, waist + 0.3], [0.05, 0.03, 0.009, 0.022 if not armored else 0.01, 0.016 if not armored else 0.009])
    loose = np.where(worn.arm > 0.35, np.interp(worn.along, [0, 0.7], [0.012, 0.03]), loose)
    tunic = worn.shell(field, loose)
    height = worn.asked(tunic.vertices, rest[:, 1])
    arm = worn.asked(tunic.vertices, worn.arm)
    held = np.flatnonzero((np.abs(height - waist) < 0.014) & (arm < 0.2)) if not armored else np.flatnonzero((height > waist - 0.03) & (arm < 0.2))
    uv = worn.chart(tunic)
    cloth = trimesh.Trimesh(fall(tunic.vertices, tunic.faces, skin, held, 1.12, 200, seed=seed), tunic.faces, process=False)
    if armored:
        under = np.clip((height - (worn.knee + 0.26 if how.get("strips") else waist)) / 0.04, 0, 1) * (arm < 0.35)
        cloth.vertices = cloth.vertices - cloth.vertex_normals * (under * 0.017)[:, None]
    pieces.append(("cloth", cloth, uv, 1700 if not armored else 1300, True))
    skin = Skin(trimesh.util.concatenate([whole, cloth]))
    if how.get("strips"):
        field = np.where(worn.arm > 0.35, -0.1, np.minimum(rest[:, 1] - (worn.knee + 0.23), waist + 0.0 - rest[:, 1]))
        strips = worn.shell(field, np.interp(rest[:, 1], [worn.knee, waist - 0.1, waist], [0.085, 0.055, 0.02]))
        uv = worn.chart(strips, 90)
        height = worn.asked(strips.vertices, rest[:, 1])
        p = fall(strips.vertices, strips.faces, skin, np.flatnonzero(height > waist - 0.035), 1.02, 110, seed=seed)
        pieces.append(("strips", trimesh.Trimesh(p, strips.faces, process=False), uv, 650, True))
    if armored:
        field = np.minimum(worn.field(waist - 0.075, 0.0 if armored == "leather" else 0.3, 0.075), 1.0)
        vest = worn.shell(field, np.where(worn.arm > 0.35, 0.03, np.interp(rest[:, 1], [waist - 0.08, waist, waist + 0.2], [0.034, 0.018, 0.024])))
        vest.vertices[:, 1] = np.maximum(vest.vertices[:, 1], 0.002)
        pieces.append(("mail" if armored == "mail" else "leather", vest, worn.chart(vest), 700, True))
        if armored == "mail": # Doubled at the shoulders
            field = np.minimum(worn.field(worn.neck[1] - 0.13, 0.12, 0.08), 1.0)
            cape = worn.shell(field, 0.036)
            pieces.append(("mail", cape, worn.chart(cape) + [0.003, 0.004], 420, True))
    # The belt
    field = np.where(worn.arm > 0.35, -0.1, 0.024 - np.abs(rest[:, 1] - waist))
    belt = worn.shell(field, 0.026 if armored else 0.021)
    belt.vertices[:, 1] = np.maximum(belt.vertices[:, 1], 0.001)
    pieces.append(("leather", belt, worn.chart(belt), 260, True))
    front = np.flatnonzero((np.abs(rest[:, 0]) < 0.02) & (rest[:, 2] > 0) & (np.abs(rest[:, 1] - waist) < 0.03))
    at = worn.points[front].mean(0)
    # Brass plates along it
    plates = []
    way = body.turned["spine04"]
    for x in np.linspace(-0.1, 0.1, 5):
        spot = way @ np.array([x, 0, 0.0]) + at
        k = cKDTree(belt.vertices).query(spot)[1]
        out = belt.vertex_normals[k]
        plates.append(box((0.034, 0.006, 0.034), belt.vertices[k] + out * 0.002, "bronze", frame(out, way @ np.array([0, 1, 0]))))
    cloak = how.get("cloak")
    if cloak:
        everything = Skin(trimesh.util.concatenate([whole] + [m for _, m, *_ in pieces]))
        spread, uv = mantle(cloak, body, worn, everything, seed)
        pieces.append(("cloth", spread, uv, 1200, True))
    made = plates
    for kind, mesh, uv, want, sheet in pieces:
        made.append(thinned(kind, mesh, uv, want, sheet, seam=kind != "cloth" or mesh is cloth))
    return made


def mantle(cloak, body, worn, skin, seed):
    """A soldier's cloak, fastened at the neck, flung over the back or under it."""
    wide, long, step = cloak["wide"], cloak["long"], 0.022
    nx, nz = int(wide / step), int(long / step)
    x, z = np.meshgrid(np.linspace(-wide / 2, wide / 2, nx), np.linspace(0, long, nz), indexing="ij")
    corner = 0.3 # Rounded at the bottom
    keep = np.hypot(np.maximum(np.abs(x) - (wide / 2 - corner), 0), np.maximum(z - (long - corner), 0)) < corner
    keep &= np.abs(x) < 0.2 + z * 1.1 # Gathered at the neck
    ids = -np.ones(x.shape, int)
    ids[keep] = np.arange(keep.sum())
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    faces = np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]])
    flat = np.stack([x[keep], z[keep]], 1)
    neck, hips = body.at["neck01"], body.at["root"]
    down = (hips - neck) * [1, 0, 1]
    down /= np.linalg.norm(down)
    side = np.cross([0, 1, 0], down)
    over = cloak["lies"] == "over"
    dice = np.random.default_rng(seed)
    p = neck * [1, 0, 1] + np.outer(flat[:, 0] + cloak["slide"] * np.clip(flat[:, 1] / 0.5, 0, 1), side) + np.outer(flat[:, 1] - 0.03, down)
    waves = sum(np.sin(flat @ dice.normal(0, 11, 2) + dice.uniform(0, 6)) for _ in range(5)) * 0.012
    if over:
        top = skin.points[:, 1].max() + 0.03
        spine = np.interp(flat[:, 1], [0, 0.5], [neck[1] + 0.13, max(hips[1] + 0.16, 0.2)]) if how_tall(skin) > 0.55 else np.full(len(p), top)
        p[:, 1] = np.minimum(spine, top) + waves
        held = np.flatnonzero((flat[:, 1] < 0.03) & (np.abs(flat[:, 0]) < 0.14))
        low = fall(p, faces, skin, held, 1.03, 420, 9, seed=seed, grip=0.85)
        low = fall(low, faces, skin, None, 1.0, 60, 9, seed=seed, grip=0.95)
    else:
        p[:, 1] = 0.02 + np.abs(waves) * 1.8
        low = fall(p, faces, skin, None, 1.06, 60, 9, seed=seed)
    return trimesh.Trimesh(low, faces, process=False), flat + 3.0


def how_tall(skin):
    return skin.points[:, 1].max()


def thinned(kind, mesh, uv, want, sheet, seam=True):
    """Fewer triangles that keep the light of all the folds."""
    mesh = mesh.copy()
    p = sculpt.sharpen(mesh.vertices, mesh.faces, ((3, 0.8), (12, 0.7)), 0.009) if kind == "cloth" else mesh.vertices
    fine = trimesh.Trimesh(p, mesh.faces, process=False)
    thin = fine.simplify_quadric_decimation(face_count=want) if len(fine.faces) > want else fine
    near = cKDTree(fine.vertices).query(thin.vertices, k=3)[1]
    made = Piece(thin.vertices, thin.faces, kind, uv[near[:, 0]], 0.3, sheet)
    made.normals = fine.vertex_normals[near].mean(1)
    if seam: # The chart is torn down the back, where one side meets the other.
        u = made.uv[made.faces][:, :, 0]
        torn = np.flatnonzero(np.ptp(u, axis=1) > 0.4)
        for f in torn:
            for k in range(3):
                i = made.faces[f, k]
                if made.uv[i, 0] < 0:
                    made.faces[f, k] = len(made.points)
                    made.points = np.vstack([made.points, made.points[i]])
                    made.normals = np.vstack([made.normals, made.normals[i]])
                    made.uv = np.vstack([made.uv, made.uv[i] + [2 * np.pi * 0.16, 0]])
    return made


# ---- What they dropped

def shield():
    """A long curved shield, lying face up on its rims."""
    r, half = 0.42, np.radians(40)
    a, z = np.linspace(-half, half, 11), np.linspace(-0.5, 0.5, 5)
    place = lambda a, z, lift=0.0: np.stack([np.sin(a) * (r + lift), np.cos(a) * (r + lift) - r * np.cos(half), z], -1)
    sheet = lambda a0, a1, z0, z1, lift, kind, n=9, m=3: grid(place(*np.meshgrid(np.linspace(a0, a1, n), np.linspace(z0, z1, m), indexing="ij"), lift), kind, wrap=False, sheet=True)
    parts = [sheet(-half, half, -0.5, 0.5, 0.006, "cloth", 11, 5), Piece(*reversed_(sheet(-half, half, -0.5, 0.5, -0.006, "wood", 11, 5)), "wood", sheet=True)]
    for z0 in (-0.5, 0.482):
        parts.append(sheet(-half, half, z0, z0 + 0.018, 0.0095, "bronze", 11, 2))
    for a0 in (-half, half - 0.045):
        parts.append(sheet(a0, a0 + 0.045, -0.5, 0.5, 0.0095, "bronze", 2, 5))
    parts.append(sheet(-0.035, 0.035, -0.46, 0.46, 0.0085, "bronze", 3, 5))
    for s in (-1, 1): # Bolts and wings
        for t in (-1, 1):
            b0 = np.array([0.06, 0.2, 0.34, 0.5])
            z0 = np.array([0.14, 0.2, 0.3, 0.39])
            parts.append(grid([place(s * b0, t * z0, 0.009), place(s * b0, t * (z0 + np.array([0.035, 0.045, 0.04, 0.004])), 0.009)], "bronze", wrap=False, sheet=True))
    boss = lathe([(0.1, 0.0), (0.095, 0.006), (0.066, 0.01), (0.06, 0.035), (0.035, 0.058), (0.006, 0.066)], "bronze", 14).moved(at=(0, r * (1 - np.cos(half)) + 0.006, 0))
    return parts + [boss, rod((0, 0.075, -0.09), (0, 0.075, 0.09), 0.011, "wood")]


def reversed_(piece):
    return piece.points, piece.faces[:, ::-1]


def sword():
    """A short sword, lying along Z."""
    outline_ = [(-0.027, 0.0), (-0.024, 0.2), (-0.028, 0.36), (0.0, 0.5), (0.028, 0.36), (0.024, 0.2), (0.027, 0.0)]
    edge = np.array([(x, 0.012, z) for x, z in outline_])
    middle = np.array([(0, 0.016 if z < 0.5 else 0.012, z) for _, z in outline_])
    parts = [grid([edge, middle], "iron", wrap=False, sheet=True), grid([edge, middle - [0, 0.008, 0]], "iron", wrap=False, sheet=True)]
    parts += [box((0.075, 0.03, 0.028), (0, 0.015, -0.012), "wood"), rod((0, 0.015, -0.02), (0, 0.015, -0.115), 0.0145, "linen", 8, 0.0135), ball(0.024, (0, 0.022, -0.132), "wood", 9, 6)]
    return parts


def javelin():
    """A legion's javelin along +Y: a wooden shaft, a block, and a long iron shank."""
    return [lathe([(0.006, -0.12), (0.014, 0.0), (0.0145, 1.15)], "wood", 7), box((0.042, 0.11, 0.03), (0, 1.17, 0), "wood"), rod((0, 1.2, 0), (0, 1.8, 0), 0.0055, "iron", 5), lathe([(0.002, 1.78), (0.014, 1.81), (0.001, 1.9)], "iron", 4)]


def bent():
    """The same after it struck: its shank bends, so that nobody can throw it back."""
    path = [(0, 1.2, 0), (0, 1.4, 0.01), (0.01, 1.52, 0.05), (0.02, 1.6, 0.14), (0.025, 1.64, 0.24)]
    return [lathe([(0.006, -0.12), (0.014, 0.0), (0.0145, 1.15)], "wood", 7), box((0.042, 0.11, 0.03), (0, 1.17, 0), "wood")] + [rod(a, b, 0.0055, "iron", 5) for a, b in zip(path, path[1:])] + [lathe([(0.002, -0.02), (0.014, 0.01), (0.001, 0.1)], "iron", 4).moved(frame((0.02, 0.35, 1)), path[-1])]


def arrow():
    """Its head at the origin, its feathers up +Y."""
    parts = [rod((0, -0.04, 0), (0, 0.68, 0), 0.0045, "wood", 5)]
    for k in range(3):
        t = frame((0, 1, 0)) @ np.array([[np.cos(k * 2.094), 0, np.sin(k * 2.094)], [0, 1, 0], [-np.sin(k * 2.094), 0, np.cos(k * 2.094)]])
        parts.append(grid(np.array([[(0.004, 0.55, 0), (0.018, 0.565, 0)], [(0.004, 0.65, 0), (0.02, 0.665, 0)]]) @ t.T, "linen", wrap=False, sheet=True))
    return parts


def loose_helmet():
    """On its side, empty."""
    lean = trimesh.transformations.euler_matrix(0.35, 0.5, 1.45)[:3, :3]
    parts = [p.moved(lean) for p in helmet(0.2, 0.0, True)]
    low = min(p.points[:, 1].min() for p in parts)
    middle = np.mean([p.points.mean(0) for p in parts], 0)
    return [p.moved(at=(-middle[0], -low - 0.006, -middle[2])) for p in parts]


def standard():
    """A company's standard, down in the grass along Z, with its cloth crumpled."""
    parts = [rod((0, 0.03, -1.3), (0, 0.045, 1.25), 0.02, "wood", 8), rod((-0.4, 0.04, 0.86), (0.4, 0.055, 0.8), 0.013, "wood", 7), *[ball(0.024, (x, 0.045, 0.83 - x * 0.075), "bronze", 8, 5) for x in (-0.42, 0.42)],
             lathe([(0.012, 0), (0.028, 0.03), (0.036, 0.07), (0.003, 0.22)], "bronze", 6).moved(frame((0, 0.01, 1)), (0, 0.044, 1.24))]
    for y in (0.35, 0.55): # Disks of honor on the pole
        parts.append(lathe([(0.02, 0.03), (0.075, 0.034), (0.08, 0.042), (0.05, 0.05), (0.004, 0.056)], "bronze", 14).moved(at=(0, 0, y - 0.45)))
    step = 0.022
    x, z = np.meshgrid(np.arange(-0.35, 0.351, step), np.arange(0, 0.95, step), indexing="ij")
    n, m = x.shape
    ids = np.arange(n * m).reshape(n, m)
    q = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    faces = np.concatenate([q[:, [0, 2, 1]], q[:, [0, 3, 2]]])
    flat = np.stack([x.ravel(), z.ravel()], 1)
    dice = np.random.default_rng(5)
    waves = np.abs(sum(np.sin(flat @ dice.normal(0, 13, 2) + dice.uniform(0, 6)) for _ in range(5))) * 0.022
    p = np.stack([flat[:, 0] * 0.96 + 0.16 * flat[:, 1], 0.05 + waves + 0.05 * np.exp(-(flat[:, 0] / 0.06) ** 2), 0.83 - flat[:, 1] * 0.86], 1)
    pole = trimesh.creation.cylinder(0.024, segment=[(0, 0.036, -1.3), (0, 0.045, 1.2)], sections=16).subdivide_to_size(0.03)
    top = np.flatnonzero(flat[:, 1] < 0.01)
    p = fall(p, faces, Skin(pole), top, 1.05, 90, 9, seed=5)
    parts.append(thinned("cloth", trimesh.Trimesh(p, faces, process=False), flat + 6.0, 700, True, False))
    return parts


THINGS = {"shield": shield, "sword": sword, "javelin": javelin, "bent": bent, "arrow": arrow, "helmet": loose_helmet, "standard": standard}


# ---- Putting it together

def joined(pieces, ground=True):
    """One mesh of everything, with how open each point is, without what nobody can see."""
    points, normals, uvs, kinds, dirt, sheets, faces, n = [], [], [], [], [], [], [], 0
    for piece in pieces:
        mesh = trimesh.Trimesh(piece.points, piece.faces, process=False)
        normal = getattr(piece, "normals", None)
        if normal is None:
            merged = trimesh.Trimesh(piece.points, piece.faces, process=False)
            normal = merged.vertex_normals
        normal = normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
        points.append(piece.points); normals.append(normal); uvs.append(piece.uv); faces.append(piece.faces + n)
        kinds.append(np.full(len(piece.points), KINDS[piece.kind])); dirt.append(np.full(len(piece.points), piece.dirt)); sheets.append(np.full(len(piece.points), piece.sheet))
        n += len(piece.points)
    points, normals, uvs, kinds, dirt, sheets, faces = (np.concatenate(v) for v in (points, normals, uvs, kinds, dirt, sheets, faces))
    solid, all_faces = points, faces
    if ground:
        s = 1.6
        k = 24
        gx, gz = np.meshgrid(np.linspace(-s, s, k), np.linspace(-s, s, k), indexing="ij")
        ids = np.arange(k * k).reshape(k, k) + len(points)
        q = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
        solid = np.concatenate([points, np.stack([gx.ravel() + points[:, 0].mean(), np.full(k * k, -0.004), gz.ravel() + points[:, 2].mean()], 1)])
        all_faces = np.concatenate([faces, q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    # Among thin things that touch, each looks out from a little way off itself.
    open_, _ = sculpt.daylight(points, normals, solid, all_faces, size=700)
    behind, _ = sculpt.daylight(points[sheets], -normals[sheets], solid, all_faces, size=700)
    open_[sheets] = np.maximum(open_[sheets], behind)
    seen = (open_[faces] > 0.012).any(1)
    faces = faces[seen]
    used, faces = np.unique(faces, return_inverse=True)
    faces = faces.reshape(-1, 3)
    low = np.clip(1 - points[:, 1] / 0.12, 0, 1)
    dirt = np.clip(dirt + 0.5 * low, 0, 1)
    color = np.stack([np.clip(open_, 0.05, 1), kinds / 10.0, dirt, np.ones(len(points))], 1)
    return points[used], normals[used], uvs[used], color[used], faces


def plainer(pieces, share_=0.2):
    """The same with a fifth of the triangles. The game thins a whole mesh badly when it is made of so many small parts."""
    kept = []
    for piece in pieces:
        if piece.kind == "hole" or len(piece.faces) < 70 and (piece.kind in ("bronze", "wood") or piece.sheet and piece.kind == "leather"):
            continue
        want = max(int(len(piece.faces) * (share_ if len(piece.faces) > 300 else 0.42)), 16)
        if len(piece.faces) <= 24 or want >= len(piece.faces):
            kept.append(piece)
            continue
        fine = trimesh.Trimesh(piece.points, piece.faces, process=False)
        whole = trimesh.Trimesh(piece.points, piece.faces, process=True)
        thin = whole.simplify_quadric_decimation(face_count=want)
        near = cKDTree(piece.points).query(thin.vertices)[1]
        made = Piece(thin.vertices, thin.faces, piece.kind, piece.uv[near], piece.dirt, piece.sheet)
        made.normals = getattr(piece, "normals", fine.vertex_normals)[near]
        kept.append(made)
    return kept


def carve(name):
    if name in THINGS:
        return {name: joined(THINGS[name](), name not in ("javelin", "bent", "arrow"))}
    how = FIGURES[name]
    seed = list(FIGURES).index(name) + 3
    body, posed, parts, whole = figure(how)
    pieces = parts + dressed(body, posed, whole, parts, how, seed)
    made = joined(pieces)
    middle = (made[0].min(0) + made[0].max(0)) / 2 * [1, 0, 1] # Its own middle on the ground is the origin.
    far = joined(plainer(pieces))
    made[0][:] -= middle
    far[0][:] -= middle
    return {name: made, name + "_far": far}


def write(path, made):
    blob, views, accessors, meshes = b"", [], [], []
    for name, (p, n, uv, color, faces) in made.items():
        where, small = {}, len(p) < 65536
        for key, data, kind, component, normal in (("POSITION", p.astype("<f4"), "VEC3", 5126, False), ("NORMAL", n.astype("<f4"), "VEC3", 5126, False), ("TEXCOORD_0", uv.astype("<f4"), "VEC2", 5126, False),
                                                    ("COLOR_0", np.round(color * 255).astype("u1"), "VEC4", 5121, True), ("", faces.reshape(-1).astype("<u2" if small else "<u4"), "SCALAR", 5123 if small else 5125, False)):
            raw = data.tobytes()
            raw += b"\0" * (-len(raw) % 4)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34962 if key else 34963})
            accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind, **({"normalized": True} if normal else {})})
            if key == "POSITION":
                accessors[-1].update(min=data.min(0).tolist(), max=data.max(0).tolist())
            blob += raw
            if key:
                where[key] = len(accessors) - 1
        meshes.append({"name": name, "primitives": [{"attributes": where, "indices": len(accessors) - 1, "material": 0}]})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"mesh": i, "name": m["name"]} for i, m in enumerate(meshes)], "meshes": meshes,
                       "materials": [{"name": "fallen", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}}], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


# ---- Looking

PAINT = np.array([[0.72, 0.55, 0.42], [0.42, 0.27, 0.14], [0.5, 0.07, 0.07], [0.27, 0.15, 0.08], [0.6, 0.42, 0.18], [0.5, 0.5, 0.52], [0.66, 0.6, 0.46], [0.04, 0.03, 0.03], [0.6, 0.06, 0.05], [0.36, 0.36, 0.38], [0.32, 0.18, 0.09]])


@numba.njit(cache=True)
def _raster(p, shade, faces, size):
    deep, image = np.full((size, size), -1e9), np.full((size, size, 3), 0.25)
    for f in range(len(faces)):
        a, b, c = faces[f]
        x0, x1 = max(int(min(p[a, 0], p[b, 0], p[c, 0])), 0), min(int(max(p[a, 0], p[b, 0], p[c, 0])) + 1, size - 1)
        y0, y1 = max(int(min(p[a, 1], p[b, 1], p[c, 1])), 0), min(int(max(p[a, 1], p[b, 1], p[c, 1])) + 1, size - 1)
        area = (p[b, 0] - p[a, 0]) * (p[c, 1] - p[a, 1]) - (p[b, 1] - p[a, 1]) * (p[c, 0] - p[a, 0])
        if abs(area) < 1e-9:
            continue
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                u = ((p[b, 0] - x) * (p[c, 1] - y) - (p[b, 1] - y) * (p[c, 0] - x)) / area
                v = ((p[c, 0] - x) * (p[a, 1] - y) - (p[c, 1] - y) * (p[a, 0] - x)) / area
                w = 1 - u - v
                if u < 0 or v < 0 or w < 0:
                    continue
                z = u * p[a, 2] + v * p[b, 2] + w * p[c, 2]
                if z > deep[y, x]:
                    deep[y, x] = z
                    for k in range(3):
                        image[y, x, k] = u * shade[a, k] + v * shade[b, k] + w * shade[c, k]
    return image


def look(name, made, size=620):
    from PIL import Image
    p, n, uv, color, faces = made
    middle = (p.min(0) + p.max(0)) / 2
    shots = []
    for yaw, pitch in ((25, 65), (25, 18), (205, 18)):
        turn = trimesh.transformations.euler_matrix(np.radians(pitch), 0, 0)[:3, :3] @ trimesh.transformations.euler_matrix(0, np.radians(yaw), 0)[:3, :3]
        q, m = (p - middle) @ turn.T, n @ turn.T
        m = np.where(m[:, 2:] < 0, -m, m)
        light = np.clip(m @ (np.array([-0.5, 0.65, 0.55]) / 0.99), 0, 1) * 0.85 + 0.25
        tone = PAINT[np.round(color[:, 1] * 10).astype(int)] * (light * (0.25 + 0.75 * color[:, 0]))[:, None]
        scale = size * 0.95 / np.linalg.norm(p.max(0) - p.min(0))
        s = np.stack([q[:, 0] * scale + size / 2, size / 2 - q[:, 1] * scale, q[:, 2]], 1)
        shots.append(_raster(s, tone, faces, size))
    folder = ROOT / "out/fallen"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(np.concatenate(shots, 1), 0, 1) ** (1 / 1.6) * 255).astype("u1")).save(folder / f"{name}.png")


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    with Pool(3) as pool:
        made = {name: parts for one in pool.map(carve, names or [*FIGURES, *THINGS], chunksize=1) for name, parts in one.items()}
    for name, parts in made.items():
        print(f"{name}: {len(parts[4])} triangles, {np.ptp(parts[0], axis=0).round(2).tolist()} m")
        if "--look" in sys.argv:
            look(name, parts)
    if not names:
        write(OUT, made)


if __name__ == "__main__":
    main()
