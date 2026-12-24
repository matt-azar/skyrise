#!/usr/bin/env python3
"""Shapes the box list cannot make, for the Whaleman's Chapel: tools/assets/moby_chapel_models.py

Writes art/models/moby_chapel/*.glb: the pulpit like a ship's bows, the model ship that hangs in
the nave, and the preacher's wet clothes. Needs numpy. A part's material is a name from
art/materials or plain paint such as "#6e2a22 r0.8 m0.2". Meters, +Y up.
"""
import json
import math
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/models/moby_chapel"
TIMBER, DARK, MAHOGANY, GILT = "moby_timber_loose", "moby_beam_loose", "#4e2517 r0.42", "#a8874a r0.45 m0.55"
WHITE, ROPE, RED, IRON = "moby_white_loose", "#9a8560 r0.95", "#7c2620 r0.95", "#26282a r0.6 m0.6"


class Model:
    """Parts are smooth inside and sharp against each other."""

    def __init__(self):
        self.parts = {}

    def add(self, mat, points, faces, normals=None):
        points, faces = np.asarray(points, float), np.asarray(faces, int)
        a, b, c = (points[faces[:, i]] for i in range(3))
        face = np.cross(b - a, c - a)
        keep = np.linalg.norm(face, axis=1) > 1e-11
        faces, face = faces[keep], face[keep]
        if normals is None:
            normals = np.zeros_like(points)
            for i in range(3):
                np.add.at(normals, faces[:, i], face)
            normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
        group = self.parts.setdefault(mat, [[], [], [], 0])
        group[0].append(points); group[1].append(normals); group[2].append(faces + group[3]); group[3] += len(points)

    def grid(self, rows, mat, ring=False, flip=False, both=False):
        rows = np.asarray(rows, float)
        n, m = rows.shape[:2]
        faces = []
        for i in range(n - 1):
            for j in range(m if ring else m - 1):
                a, b = i * m + j, i * m + (j + 1) % m
                faces += [(a, b, a + m), (b, b + m, a + m)]
        faces = np.array(faces)
        self.add(mat, rows.reshape(-1, 3), faces[:, ::-1] if flip else faces)
        if both:
            self.add(mat, rows.reshape(-1, 3), faces if flip else faces[:, ::-1])

    def flat(self, corners, mat, flip=False):
        """A flat convex outline."""
        faces = [(0, i, i + 1) for i in range(1, len(corners) - 1)]
        self.add(mat, corners, [f[::-1] for f in faces] if flip else faces)

    def box(self, size, at, mat, turn=np.eye(3)):
        """`at` is the middle."""
        w, h, d = (s / 2 for s in size)
        for axis in range(3):
            for side in (-1, 1):
                corners = []
                for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    v = [0, 0, 0]
                    v[axis], v[(axis + 1) % 3], v[(axis + 2) % 3] = side, p, q
                    corners.append(np.array(v) * (w, h, d) @ turn.T + np.array(at))
                self.flat(corners, mat, flip=side < 0)

    def tube(self, path, sizes, mat, sides=8, flat=1.0, caps=True):
        path = np.asarray(path, float)
        sizes = np.full(len(path), sizes) if np.isscalar(sizes) else np.asarray(sizes, float)
        rows, across = [], None
        for i in range(len(path)):
            along = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            along = along / (np.linalg.norm(along) + 1e-12)
            if across is None:
                across = np.cross(along, [0, 1, 0] if abs(along[1]) < 0.9 else [1, 0, 0])
            across = across - along * across.dot(along)
            across /= np.linalg.norm(across)
            up = np.cross(along, across)
            rows.append([path[i] + (across * math.cos(a) * flat + up * math.sin(a)) * sizes[i] for a in np.linspace(0, math.tau, sides, endpoint=False)])
        self.grid(rows, mat, ring=True)
        if caps:
            self.flat(rows[0], mat, flip=True)
            self.flat(rows[-1], mat)

    def lathe(self, outline, at, mat, sides=16):
        rows = [[(r * math.sin(a) + at[0], h + at[1], r * math.cos(a) + at[2]) for a in np.linspace(0, math.tau, sides, endpoint=False)] for r, h in outline]
        self.grid(rows, mat, ring=True)

    def prism(self, outline, low, high, place, mat):
        """A flat outline of any shape, given thickness. `place(p, q, depth)` puts it in the room."""
        if sum(outline[i - 1][0] * outline[i][1] - outline[i][0] * outline[i - 1][1] for i in range(len(outline))) < 0:
            outline = outline[::-1]
        from_ear = ears(outline)
        for depth, flip in ((high, False), (low, True)):
            self.add(mat, [place(p, q, depth) for p, q in outline], [f[::-1] for f in from_ear] if flip else from_ear)
        around = list(outline) + [outline[0]]
        self.grid([[place(p, q, high) for p, q in around], [place(p, q, low) for p, q in around]], mat, flip=True)


def ears(points):
    area = sum(points[i - 1][0] * points[i][1] - points[i][0] * points[i - 1][1] for i in range(len(points)))
    left = list(range(len(points))) if area > 0 else list(range(len(points)))[::-1]
    cross = lambda o, a, b: (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    out = []
    while len(left) > 3:
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            A, B, C = points[a], points[b], points[c]
            if cross(A, B, C) > 1e-12 and not any(cross(A, B, points[k]) >= 0 and cross(B, C, points[k]) >= 0 and cross(C, A, points[k]) >= 0 for k in left if k not in (a, b, c)):
                out.append((a, b, c)); left.pop(i); break
        else:
            break
    return out + [tuple(left[:3])]


def curve(points, steps=6):
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for s in range(steps):
            t = s / steps
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


# --- The pulpit ----------------------------------------------------------------
# It stands against a wall at z = 0 with its bows toward +Z. The ladder hangs on the -X side.
DECK, RAIL = 2.3, 3.24 # Heights
STRAIGHT = 1.1 # How far the sides run before the bow begins to turn


def hull(u, h, off=0.0):
    """A point on the skin. `u` runs from -1 at the wall on the left, round the stem at 0, to 1."""
    share = max(h, 0) / 3.3
    wide, long = 0.80 + 0.32 * share ** 0.7, 1.72 + 0.72 * share ** 1.15
    def at(v):
        side, a = math.copysign(1, v), abs(v)
        if a > 0.55:
            return np.array([side * wide, STRAIGHT * (1 - a) / 0.45])
        turn = a / 0.55 * math.pi / 2
        return np.array([side * wide * math.sin(turn) ** 0.86, STRAIGHT + (long - STRAIGHT) * math.cos(turn) ** 0.86])
    p = at(u)
    if off:
        way = at(min(u + 0.004, 1)) - at(max(u - 0.004, -1))
        way /= np.linalg.norm(way)
        p = p + np.array([-way[1], way[0]]) * off
    return np.array([p[0], h, max(p[1], 0.0)])


def band(m, u0, u1, h0, h1, inner, outer, mat, steps=None):
    """A strip of thickness laid along the skin. `outer` may be (low, high) for a plank that leans."""
    low, high = outer if isinstance(outer, tuple) else (outer, outer)
    us = np.linspace(u0, u1, steps or max(3, round(abs(u1 - u0) * 40)))
    # The skin's left-to-right order seen from outside runs from +u to -u.
    a, b = [hull(u, h0, low) for u in us], [hull(u, h1, high) for u in us]
    c, d = [hull(u, h1, inner) for u in us], [hull(u, h0, inner) for u in us]
    for p, q in ((a, b), (b, c), (c, d), (d, a)):
        m.grid([p, q], mat)
    m.flat([a[0], b[0], c[0], d[0]], mat)
    m.flat([a[-1], b[-1], c[-1], d[-1]], mat, flip=True)


PORT = (-0.885, -0.60) # The gap in the bulwark over the ladder


def pulpit():
    m = Model()
    strakes = 10
    for i in range(strakes): # Lapped planks
        h0, h1 = 0.16 + i * (2.06 - 0.16) / strakes, 0.16 + (i + 1) * (2.06 - 0.16) / strakes
        band(m, -1, 1, h0, h1 + 0.012, -0.02, (0.034, 0.004), TIMBER, 57)
    band(m, -1, 1, 0.0, 0.16, -0.02, 0.055, DARK, 57)
    band(m, -1, 1, 2.05, 2.30, -0.05, 0.062, DARK, 57) # The wale
    band(m, -1, 1, 2.13, 2.165, 0.05, 0.075, MAHOGANY, 57)
    for a, b in ((-1, PORT[0]), (PORT[1], 1)): # The bulwark: a skin, frames round the panels, and a cap to lean on
        n = 57 if b > 0 else 5
        band(m, a, b, 2.30, RAIL, -0.045, 0.006, TIMBER, n)
        band(m, a, b, 2.30, 2.40, 0.0, 0.034, DARK, n)
        band(m, a, b, 3.09, 3.20, 0.0, 0.034, DARK, n)
        band(m, a, b, RAIL, RAIL + 0.055, -0.10, 0.085, MAHOGANY, n)
        band(m, a, b, RAIL - 0.035, RAIL, -0.02, 0.055, MAHOGANY, n)
    stiles = [-0.98, -0.905, -0.58, -0.425, -0.28, -0.14, 0.14, 0.28, 0.425, 0.58, 0.72, 0.86, 0.98]
    for u in stiles:
        band(m, u - 0.018, u + 0.018, 2.39, 3.10, 0.0, 0.032, DARK, 4)
    for a, b in list(zip(stiles[2:], stiles[3:])): # A raised field in every panel
        if a == -0.14:
            for a, b in ((-0.122, -0.04), (0.04, 0.122)):
                band(m, a + 0.012, b - 0.012, 2.47, 3.02, 0.0, 0.020, MAHOGANY, 5)
            continue
        band(m, a + 0.034, b - 0.034, 2.47, 3.02, 0.0, 0.020, MAHOGANY, 6)
    deck = [hull(u, 2.29, -0.03) for u in np.linspace(-1, 1, 40)]
    m.flat([[p[0], DECK, p[2]] for p in deck], DARK)
    m.flat([[p[0], DECK - 0.24, p[2]] for p in deck], DARK, flip=True)
    # The stem, from the floor to the rail, and the knee that carries the book.
    stem = [(hull(0, h)[2], h) for h in np.linspace(0, 3.2, 14)]
    side = lambda p, q, d: np.array([d, q, p])
    m.prism([(z - 0.03, h) for z, h in stem] + [(z + 0.085, h) for z, h in stem[::-1]], -0.055, 0.055, lambda p, q, d: side(p, q, -d), DARK)
    z0 = 2.42
    knee = curve([(z0 - 0.02, 2.2), (z0 + 0.16, 2.44), (z0 + 0.40, 2.72), (z0 + 0.58, 2.98), (z0 + 0.62, 3.14)], 5)
    top = curve([(z0 + 0.50, 3.27), (z0 + 0.30, 3.22), (z0 + 0.10, 3.21), (z0 - 0.04, 3.21)], 4)
    m.prism([tuple(p) for p in np.vstack([knee, top])], -0.05, 0.05, lambda p, q, d: side(p, q, -d), DARK)
    # The fiddlehead: a scroll that rolls over forward, on both faces and its own rim.
    center = np.array([z0 + 0.565, 3.215])
    scroll, sizes = [], []
    for i in range(54):
        t = i / 53
        angle = -1.9 + t * math.tau * 2.05
        r = 0.125 * (1 - t) ** 0.85 + 0.012
        scroll.append([0, center[1] + r * math.sin(angle), center[0] + r * math.cos(angle)])
        sizes.append(0.034 * (1 - t) + 0.012)
    m.tube(scroll, sizes, GILT, 8, flat=1.9)
    for x in (-1, 1): # The eye, and carved leaves along the trailboards
        m.lathe([(0.0, 0.07), (0.018, 0.064), (0.024, 0.05), (0.02, 0.0)], (0, 0, 0), GILT, 10) if False else None
        m.tube([[x * 0.03, center[1], center[0]], [x * 0.075, center[1], center[0]]], [0.026, 0.016], GILT, 10)
        for k in range(4):
            start = knee[3 + k * 4]
            leaf = curve([(start[0] - 0.05, start[1] + 0.03), (start[0] - 0.10, start[1] + 0.13), (start[0] - 0.02, start[1] + 0.20), (start[0] + 0.035, start[1] + 0.15), (start[0] - 0.005, start[1] + 0.12)], 5)
            m.tube([[x * 0.055, q, p] for p, q in leaf], np.linspace(0.024, 0.008, len(leaf)), GILT, 6)
    # The desk on top of the beak, sloping to the reader, with a lip for the book.
    slope = math.radians(17)
    turn = np.array([[1, 0, 0], [0, math.cos(slope), math.sin(slope)], [0, -math.sin(slope), math.cos(slope)]])
    m.box((0.60, 0.032, 0.42), (0, 3.385, z0 - 0.005), MAHOGANY, turn)
    m.box((0.60, 0.030, 0.022), (0, 3.352, z0 - 0.205), MAHOGANY, turn)
    m.box((0.36, 0.09, 0.26), (0, 3.31, z0 - 0.01), DARK)
    for x in (-1, 1):
        bracket = curve([(0.05, 3.10), (0.13, 3.16), (0.20, 3.27), (0.27, 3.34)], 4)
        m.tube([[x * p, q, z0 + 0.03] for p, q in bracket], np.linspace(0.028, 0.02, len(bracket)), GILT, 7)
    # The posts beside the port, that the man-ropes hang from.
    for u in PORT:
        p = hull(u, 3.2, 0.0)
        m.lathe([(0.0, 0.62), (0.02, 0.615), (0.036, 0.59), (0.038, 0.565), (0.028, 0.54), (0.018, 0.52), (0.026, 0.50), (0.03, 0.47), (0.03, 0.0), (0, 0)][::-1], (p[0] + 0.02, 2.95, p[2]), MAHOGANY, 12)
    # Inside: a box to sit or kneel on, and the shelf for the water.
    m.box((0.56, 0.40, 0.40), (0.66, DECK + 0.20, 0.32), TIMBER)
    m.box((0.62, 0.03, 0.44), (0.66, DECK + 0.415, 0.32), MAHOGANY)
    m.box((0.30, 0.025, 0.66), (0.90, DECK + 0.70, 1.16), MAHOGANY)
    return m


# --- The model ship ------------------------------------------------------------

def ship():
    """A whaler a yard and a half long, made by somebody who sailed in her. Her bow is toward +Z."""
    m = Model()
    BLACK, STRIPE, COPPER, SPAR, SAIL, LINE = "#1b1a19 r0.5", "#c9c2ae r0.6", "#6b4630 r0.6", "#7a5c3a r0.6", "#cfc6ae r0.95", "#1f1b17 r0.9"
    stations = [(-0.62, 0.085, 0.10, 0.19), (-0.56, 0.115, 0.02, 0.18), (-0.42, 0.14, -0.05, 0.165), (-0.2, 0.152, -0.065, 0.15), (0.05, 0.155, -0.068, 0.15), (0.28, 0.146, -0.062, 0.16), (0.44, 0.115, -0.05, 0.178), (0.55, 0.062, -0.02, 0.196), (0.60, 0.012, 0.03, 0.205)]
    dense = curve(stations, 4)
    def loop(z, wide, keel, top, t0, t1, n):
        out = []
        for t in np.linspace(t0, t1, n):
            x = wide * (math.sin(t * math.pi / 2) ** 0.62) * (1 - 0.10 * max(0, t - 0.75) * 4)
            out.append((x, keel + (top - keel) * t ** 1.5, z))
        return out
    for a, b, mat in ((0.0, 0.62, COPPER), (0.62, 0.84, BLACK), (0.84, 0.90, STRIPE), (0.90, 1.0, BLACK)):
        for side in (-1, 1):
            rows = [[(x * side, y, z) for x, y, z in loop(*s, a, b, 7 if mat == COPPER else 3)] for s in dense]
            m.grid(rows, mat, flip=side < 0)
    stern = dense[0]
    left = loop(*stern, 0, 1, 10)
    m.flat([(-x, y, z) for x, y, z in left] + [(x, y, z) for x, y, z in left[::-1]], BLACK)
    deck = [loop(*s, 0.93, 0.93001, 2)[0] for s in dense]
    m.grid([[(-x, y - 0.004, z) for x, y, z in deck], [(x, y - 0.004, z) for x, y, z in deck]], SPAR)
    m.tube([(0, k - 0.006, z) for z, w, k, t in dense], 0.013, BLACK, 6, flat=0.5)
    m.tube([(0, 0.17, 0.55), (0, 0.235, 0.74), (0, 0.29, 0.90)], [0.012, 0.009, 0.005], SPAR, 6)
    for z, w, h in ((0.12, 0.09, 0.045), (-0.12, 0.07, 0.02), (-0.46, 0.12, 0.05)): # Try-works, hatch, cabin
        m.box((w, h, 0.10), (0, 0.145 + h / 2, z), "#5a4030 r0.8" if z != 0.12 else "#6c3b2c r0.9")
    masts = [(0.33, 0.80), (0.0, 0.90), (-0.36, 0.72)]
    for k, (z, high) in enumerate(masts):
        m.tube([(0, 0.10, z), (0, 0.5 * high + 0.1, z - 0.004), (0, high + 0.12, z - 0.012)], [0.012, 0.009, 0.003], SPAR, 7)
        m.lathe([(0, 0.0), (0.035, 0.0), (0.035, 0.006), (0, 0.006)], (0, 0.42 * high + 0.1, z), SPAR, 10)
        levels = [(0.30, 0.29), (0.55, 0.235), (0.76, 0.175), (0.92, 0.12)]
        for i, (share, half) in enumerate(levels):
            if k == 2 and i == 0:
                continue # A spanker instead
            y = 0.12 + high * share
            half *= high / 0.9
            m.tube([(-half, y, z + 0.018), (0, y, z + 0.020), (half, y, z + 0.018)], [0.003, 0.006, 0.003], SPAR, 5)
            foot = 0.17 if i == 0 else 0.12 + high * levels[i - 1][0] + 0.008
            wide = half * 1.18 if i else half * 0.98
            rows = []
            for a in np.linspace(0, 1, 6):
                belly = math.sin(a * math.pi * 0.9) * 0.055 * (1 - 0.15 * i)
                rows.append([((half * 0.94 * (1 - a) + min(wide, 0.30) * a) * b, y + (foot - y) * a + 0.02 * a * a * (1 - b * b), z + 0.026 + belly * (1 - 0.55 * b * b)) for b in np.linspace(-1, 1, 8)])
            m.grid(rows, SAIL, both=True)
        for side in (-1, 1): # Shrouds with their ratlines, and a backstay
            tops = (side * 0.018, 0.42 * high + 0.1, z)
            feet = [(side * 0.15, 0.155, z - 0.025 - j * 0.035) for j in range(4)]
            for foot in feet:
                m.tube([foot, tops], 0.0013, LINE, 3, caps=False)
            for r in np.linspace(0.08, 0.86, 9):
                p, q = (np.array(feet[0]) * (1 - r) + np.array(tops) * r), (np.array(feet[-1]) * (1 - r) + np.array(tops) * r)
                m.tube([p, q], 0.0009, LINE, 3, caps=False)
            m.tube([(side * 0.145, 0.16, z - 0.17), (0, high * 0.95 + 0.1, z)], 0.0012, LINE, 3, caps=False)
    m.grid([[(0, 0.22, -0.375), (0.0, 0.52, -0.375)], [(0.02, 0.215, -0.52), (0.03, 0.55, -0.5)], [(0.02, 0.225, -0.68), (0.02, 0.60, -0.62)]], SAIL, both=True)
    m.tube([(0, 0.21, -0.37), (0, 0.22, -0.70)], 0.004, SPAR, 5); m.tube([(0, 0.52, -0.37), (0, 0.61, -0.63)], 0.004, SPAR, 5)
    for a, b in (((0, 0.29, 0.89), (0, 0.72, 0.32)), ((0, 0.25, 0.76), (0, 0.46, 0.33)), ((0, 0.20, 0.36), (0, 0.80, 0.0)), ((0, 0.18, 0.02), (0, 0.66, -0.36))):
        m.tube([a, b], 0.0014, LINE, 3, caps=False)
    for (z0, y0), (z1, y1), (z2, y2) in (((0.86, 0.285), (0.40, 0.62), (0.44, 0.30)), ((0.74, 0.245), (0.38, 0.44), (0.42, 0.22))): # Jibs
        m.grid([[(0, y0, z0), (0.0, y0, z0)], [(0.03, (y0 + y1) / 2, (z0 + z1) / 2), (0.05, (y0 + y2) / 2, (z0 + z2) / 2)], [(0, y1, z1), (0.03, y2, z2)]], SAIL, both=True)
    for side in (-1, 1): # Whaleboats on their davits
        for z in (-0.22, 0.02) if side > 0 else (-0.22, 0.02, 0.22):
            rows = []
            for t in np.linspace(-1, 1, 9):
                w = 0.021 * (1 - abs(t) ** 2.4)
                rows.append([(side * 0.186 + w * math.cos(a), 0.165 + 0.012 * t * t - 0.017 * math.sin(a) * (1 - 0.5 * t * t), z + t * 0.085) for a in np.linspace(0, math.pi, 6)])
            m.grid(rows, "#d4ccb8 r0.7", both=True)
            for e in (-0.05, 0.05):
                m.tube([(side * 0.14, 0.15, z + e), (side * 0.15, 0.21, z + e), (side * 0.186, 0.215, z + e), (side * 0.186, 0.17, z + e)], 0.002, SPAR, 4)
    return m


# --- What Father Mapple took off ---------------------------------------------------

def coat():
    """A pilot cloth jacket, heavy with water, on a peg at y = 0."""
    m = Model()
    CLOTH, LINING = "#20262e r0.7", "#15191e r0.9"
    rows = []
    profile = [(-0.05, 0.075, 0.05), (-0.09, 0.15, 0.075), (-0.15, 0.215, 0.10), (-0.30, 0.225, 0.115), (-0.50, 0.215, 0.12), (-0.72, 0.235, 0.135), (-0.92, 0.265, 0.155), (-0.98, 0.268, 0.157)]
    for k, (y, wide, deep) in enumerate(curve(profile, 3)):
        row = []
        for a in np.linspace(0, math.tau, 36, endpoint=False):
            fold = 1 + 0.10 * max(0, -y - 0.2) * math.cos(a * 7 + 1.3) + 0.05 * max(0, -y - 0.2) * math.cos(a * 11 + y * 3)
            row.append((wide * math.sin(a) * fold, y + 0.012 * math.sin(a * 3), 0.10 + deep * math.cos(a) * fold * (1 if math.cos(a) > 0 else 0.6)))
        rows.append(row)
    m.grid(rows, CLOTH, ring=True, flip=True)
    m.grid(rows[-4:], LINING, ring=True)
    m.grid([rows[-1], [(x * 0.2, y, 0.1 + (z - 0.1) * 0.2) for x, y, z in rows[-1]]], LINING, ring=True, flip=True)
    for x in (-1, 1):
        arm = curve([(x * 0.13, -0.115, 0.10), (x * 0.215, -0.155, 0.11), (x * 0.27, -0.28, 0.125), (x * 0.285, -0.48, 0.15), (x * 0.275, -0.70, 0.17)], 5)
        m.tube(arm, np.interp(np.linspace(0, 1, len(arm)), [0, .25, .4, 1], [0.05, 0.078, 0.078, 0.062]) * (1 + 0.05 * np.sin(np.arange(len(arm)) * 2.2)), CLOTH, 12)
        collar = curve([(x * 0.005, -0.03, 0.155), (x * 0.06, -0.03, 0.16), (x * 0.10, -0.05, 0.10), (x * 0.07, -0.035, 0.05)], 4)
        m.tube(collar, 0.028, CLOTH, 8, flat=0.6)
        lapel = [(x * 0.005, -0.06, 0.192), (x * 0.10, -0.085, 0.176), (x * 0.105, -0.17, 0.200), (x * 0.02, -0.33, 0.226)]
        m.flat(lapel, CLOTH, flip=x > 0)
        for y in (-0.36, -0.48, -0.60):
            m.tube([(x * 0.055, y, 0.205), (x * 0.055, y, 0.240)], [0.017, 0.013], "#0d0c0b r0.4", 10)
    m.tube([(0, 0.0, 0.0), (0, 0.0, 0.10), (0, 0.03, 0.125)], 0.012, IRON, 8)
    return m


def hat():
    """A tarpaulin hat on a peg at y = 0, its brim still turned down behind."""
    m = Model()
    rows = []
    for r, h in [(0.0, 0.135), (0.05, 0.13), (0.085, 0.105), (0.10, 0.06), (0.105, 0.0), (0.125, -0.012), (0.17, -0.03), (0.205, -0.045), (0.203, -0.052), (0.12, -0.022), (0.098, -0.005), (0.09, 0.055), (0.05, 0.115), (0, 0.12)]:
        rows.append([(r * math.sin(a), h - (0.10 * max(0, -math.cos(a)) * max(0, r - 0.105) / 0.1), r * math.cos(a) * 1.12) for a in np.linspace(0, math.tau, 28, endpoint=False)])
    c, s = math.cos(1.15), math.sin(1.15) # Hung by the crown, open side to the wall
    rows = [[(x, y * c - z * s * 0 - z * 0.92, 0.13 + y * 0.92 * 1.0 + z * 0.35) for x, y, z in row] for row in rows]
    m.grid(rows, "#1a1917 r0.28", ring=True)
    m.grid(rows, "#1a1917 r0.28", ring=True, flip=True)
    m.tube([(0, -0.02, 0.0), (0, -0.02, 0.09)], 0.012, IRON, 8)
    return m


def overshoes():
    m = Model()
    for side, yaw in ((-0.075, 0.12), (0.085, -0.22)):
        rows = []
        for z, half, high, lift in [(-0.15, 0.02, 0.05, 0), (-0.14, 0.042, 0.085, 0), (-0.09, 0.047, 0.09, 0), (-0.03, 0.045, 0.082, 0), (0.03, 0.049, 0.068, 0), (0.09, 0.054, 0.056, 0), (0.14, 0.048, 0.047, 0.002), (0.165, 0.025, 0.036, 0.006), (0.17, 0.004, 0.02, 0.01)]:
            row = []
            for k, a in enumerate(np.linspace(0, math.pi, 13)):
                y = math.sin(a) ** 0.6 * high
                if -0.13 < z < 0.02 and 4 <= k <= 8:
                    y = 0.02 # Where the shoe goes
                row.append((math.cos(a) * half, y + lift, z))
            rows.append(row)
        c, s = math.cos(yaw), math.sin(yaw)
        rows = [[(side + x * c + z * s, y, z * c - x * s) for x, y, z in row] for row in rows]
        m.grid(rows, "#161412 r0.3", both=True)
    return m


def mitten():
    """A gray wool mitten, lying palm down with its fingers toward +Z."""
    m = Model()
    WOOL, CUFF = "#77777a r1", "#4c5058 r1"
    hand = curve([(0, 0.018, -0.02), (0, 0.022, 0.05), (0, 0.022, 0.12), (0, 0.016, 0.17)], 5)
    size = np.interp(np.linspace(0, 1, len(hand)), [0, .3, .7, .92, 1], [0.034, 0.05, 0.05, 0.034, 0.001])
    rows = [[(math.cos(a) * r, 0.02 + math.sin(a) * r * 0.42, p[2]) for a in np.linspace(0, math.tau, 14, endpoint=False)] for p, r in zip(hand, size)]
    m.grid(rows, WOOL, ring=True)
    m.tube([(0.03, 0.02, 0.03), (0.062, 0.02, 0.06), (0.072, 0.018, 0.10)], [0.019, 0.017, 0.008], WOOL, 9)
    rows = []
    for i in range(9):
        r = 0.036 + (0.004 if i % 2 else 0)
        rows.append([(math.cos(a) * r * (1 + 0.05 * math.cos(a * 9)), 0.02 + math.sin(a) * r * 0.45, -0.02 - i * 0.011) for a in np.linspace(0, math.tau, 18, endpoint=False)])
    m.grid(rows, CUFF, ring=True, both=True)
    return m


def write(name, models):
    blob, views, accessors, meshes, nodes, materials = b"", [], [], [], [], []

    def add(data, kind, code, target, **more):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data.tobytes()), "target": target})
        blob += data.tobytes()
        accessors.append({"bufferView": len(views) - 1, "componentType": code, "count": len(data) if kind != "SCALAR" else data.size, "type": kind, **more})
        return len(accessors) - 1

    def linear(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    names = []
    for label, model in models.items():
        primitives, count = [], 0
        for mat, (points, normals, faces, _) in model.parts.items():
            if mat not in names:
                names.append(mat)
                if mat[0] == "#":
                    words = mat.split()
                    look = {w[0]: float(w[1:]) for w in words[1:]}
                    rgb = [round(linear(int(words[0][i:i + 2], 16) / 255), 5) for i in (1, 3, 5)]
                    materials.append({"name": f"paint_{words[0][1:]}", "pbrMetallicRoughness": {"baseColorFactor": rgb + [1], "roughnessFactor": look.get("r", 0.6), "metallicFactor": look.get("m", 0.0)}})
                else:
                    materials.append({"name": mat})
            points = np.vstack(points).astype("<f4")
            faces = np.vstack(faces).astype("<u4")
            count += len(faces)
            primitives.append({"attributes": {"POSITION": add(points, "VEC3", 5126, 34962, min=points.min(0).tolist(), max=points.max(0).tolist()),
                                              "NORMAL": add(np.vstack(normals).astype("<f4"), "VEC3", 5126, 34962)},
                               "indices": add(faces.reshape(-1), "SCALAR", 5125, 34963), "material": names.index(mat)})
        meshes.append({"name": label, "primitives": primitives})
        nodes.append({"name": label, "mesh": len(meshes) - 1})
        print(f"{name}/{label}: {count} triangles, {len(primitives)} materials")
    document = {"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}], "materials": materials}
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    path = OUT / f"{name}.glb.import" # Textured parts use the game's own materials.
    if not path.exists():
        outside = {n: {"use_external/enabled": True, "use_external/fallback_path": f"res://art/materials/{n}.tres", "use_external/path": f"res://art/materials/{n}.tres"} for n in names if n[0] != "#"}
        path.write_text('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://art/models/moby_chapel/%s.glb"\n\n[params]\n\nmeshes/generate_lods=true\nmeshes/light_baking=2\nmeshes/lightmap_texel_size=0.05\n_subresources=%s\n' % (name, json.dumps({"materials": outside} if outside else {}, indent=1)))


if __name__ == "__main__":
    write("pulpit", {"pulpit": pulpit()})
    write("ship", {"ship": ship()})
    write("things", {"coat": coat(), "hat": hat(), "overshoes": overshoes(), "mitten": mitten()})
