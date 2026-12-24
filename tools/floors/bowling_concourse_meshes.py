#!/usr/bin/env python3
"""Shapes the box list cannot make, for level 8's concourse: bowlers' seats, rental shoes, pins and trophy figures.

  tools/floors/bowling_concourse_meshes.py

Writes art/models/bowling/*.glb. Needs numpy. Every model is one mesh with colored
points, so each draws in one go. Meters, +Y up, facing +Z.
"""
import json
import math
import struct
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parents[2] / "art/models/bowling"
TEAL, TANGERINE, CREAM, MUSTARD = "1d6b6e", "d4622a", "efe2c6", "d9a030"
GOLD, SILVER = "c9a24a", "b9bcc0"


def linear(color):
    c = np.array([int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def smooth(points, steps):
    """A curve through points, each a list of any numbers."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for s in range(steps):
            t = s / steps
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


class Model:
    """Parts are smooth inside and sharp against each other."""

    def __init__(self):
        self.points, self.normals, self.colors, self.triangles, self.count = [], [], [], [], 0

    def part(self, points, triangles, color):
        points, triangles = np.asarray(points, float), np.asarray(triangles, int)
        a, b, c = (points[triangles[:, i]] for i in range(3))
        face = np.cross(b - a, c - a)
        normals = np.zeros_like(points)
        for i in range(3):
            np.add.at(normals, triangles[:, i], face)
        normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
        color = np.tile(linear(color), (len(points), 1)) if isinstance(color, str) else np.array([linear(c) for c in color])
        self.points.append(points)
        self.normals.append(normals)
        self.colors.append(color)
        self.triangles.append(triangles + self.count)
        self.count += len(points)

    def patches(self, rows, paint):
        """A smooth skin whose every patch has its own flat color, for crisp seams. `paint` takes row and column."""
        rows = np.asarray(rows, float)
        n, m = rows.shape[:2]
        whole = Model()
        whole.grid(rows, CREAM, flip=True)
        normals = whole.normals[0]
        points, bends, colors, faces = [], [], [], []
        for i in range(n - 1):
            for j in range(m - 1):
                corners = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]
                faces += [(len(points) + a, len(points) + b, len(points) + c) for a, b, c in ((0, 2, 1), (0, 3, 2))]
                points += [rows.reshape(-1, 3)[k] for k in corners]
                bends += [normals[k] for k in corners]
                colors += [linear(paint(i, j))] * 4
        self.points.append(np.array(points))
        self.normals.append(np.array(bends))
        self.colors.append(np.array(colors))
        self.triangles.append(np.array(faces) + self.count)
        self.count += len(points)

    def grid(self, rows, color, ring=False, caps=False, flip=False):
        """A skin over rows of points. `ring` joins each row's end to its start."""
        rows = np.asarray(rows, float)
        n, m = rows.shape[:2]
        points = rows.reshape(-1, 3)
        faces = []
        for i in range(n - 1):
            for j in range(m if ring else m - 1):
                a, b = i * m + j, i * m + (j + 1) % m
                faces += [(a, b, a + m), (b, b + m, a + m)]
        if caps:
            points = np.vstack([points, rows[0].mean(0), rows[-1].mean(0)])
            for j in range(m):
                faces += [(n * m, (j + 1) % m, j), (n * m + 1, (n - 1) * m + j, (n - 1) * m + (j + 1) % m)]
            if not isinstance(color, str):
                color = list(color) + [color[0], color[-1]]
        faces = np.array(faces)
        self.part(points, faces[:, ::-1] if flip else faces, color)

    def limb(self, path, sizes, color, sides=8, flat=1.0, steps=3):
        """A rounded, tapering bar: arms, legs and necks."""
        line = smooth([list(p) + [s] for p, s in zip(path, sizes)], steps)
        path, sizes = line[:, :3], line[:, 3]
        rows, across = [], None
        ends = [(0, 0.35, -0.9), (0, 0.8, -0.55)], [(len(path) - 1, 0.8, 0.55), (len(path) - 1, 0.35, 0.9)]
        stops = ends[0] + [(i, 1.0, 0.0) for i in range(len(path))] + ends[1]
        for i, share, out in stops:
            along = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            along /= np.linalg.norm(along)
            if across is None:
                across = np.cross(along, [0, 0, 1] if abs(along[2]) < 0.9 else [0, 1, 0])
            across = across - along * across.dot(along)
            across /= np.linalg.norm(across)
            up = np.cross(along, across)
            middle = path[i] + along * out * sizes[i]
            rows.append([middle + (across * math.cos(a) + up * math.sin(a) * flat) * sizes[i] * share
                         for a in np.linspace(0, math.tau, sides, endpoint=False)])
        self.grid(rows, color, ring=True, caps=True)

    def turned(self, outline, color, sides=16, at=(0, 0, 0)):
        """Spins [radius, height] points round the upright axis."""
        rows = [[(r * math.sin(a) + at[0], h + at[1], r * math.cos(a) + at[2]) for a in np.linspace(0, math.tau, sides, endpoint=False)]
                for r, h in outline]
        colors = color if isinstance(color, str) else [c for c in color for _ in range(sides)]
        self.grid(rows, colors, ring=True, caps=True)

    def placed(self, other, move=(0, 0, 0), yaw=0.0, scale=1.0):
        s, c = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        turn = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
        for points, normals, colors, triangles in zip(other.points, other.normals, other.colors, other.triangles):
            self.points.append(points @ turn.T * scale + np.array(move))
            self.normals.append(normals @ turn.T)
            self.colors.append(colors)
            self.triangles.append(triangles + self.count)
        self.count += other.count


def pair(right, apart=0.056):
    """Both shoes, side by side."""
    left = Model()
    for points, normals, colors, triangles in zip(right.points, right.normals, right.colors, right.triangles):
        left.points.append(points * (-1, 1, 1))
        left.normals.append(normals * (-1, 1, 1))
        left.colors.append(colors)
        left.triangles.append(triangles[:, ::-1])
    left.count = right.count
    both = Model()
    both.placed(right, (apart, 0, 0))
    both.placed(left, (-apart, 0, 0))
    return both


def write(name, models, rough=0.4, metal=0.0):
    """`models` is {node name: Model}."""
    blob, views, accessors, meshes, nodes = b"", [], [], [], []

    def add(data, kind, code, target, **more):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data.tobytes()), "target": target})
        blob += data.tobytes()
        accessors.append({"bufferView": len(views) - 1, "componentType": code, "count": len(data), "type": kind, **more})
        return len(accessors) - 1

    for label, model in models.items():
        points = np.vstack(model.points).astype("<f4")
        position = add(points, "VEC3", 5126, 34962, min=points.min(0).tolist(), max=points.max(0).tolist())
        normal = add(np.vstack(model.normals).astype("<f4"), "VEC3", 5126, 34962)
        colors = np.vstack(model.colors)
        color = add((np.hstack([colors, np.ones((len(colors), 1))]) * 65535).astype("<u2"), "VEC4", 5123, 34962, normalized=True)
        index = add(np.vstack(model.triangles).astype("<u4").reshape(-1), "SCALAR", 5125, 34963)
        meshes.append({"name": label, "primitives": [{"attributes": {"POSITION": position, "NORMAL": normal, "COLOR_0": color},
                                                      "indices": index, "material": 0}]})
        nodes.append({"name": label, "mesh": len(meshes) - 1})
        print(f"{name}/{label}: {sum(len(t) for t in model.triangles)} triangles")
    document = {"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}],
                "materials": [{"name": name, "pbrMetallicRoughness": {"roughnessFactor": rough, "metallicFactor": metal}}]}
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) +
                                      struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def shell(color, wide=0.47, across=12, along=5):
    """A molded fiberglass seat. The top of the cushion is at about y = 0.42."""
    line = smooth([(0.405, 0.245), (0.437, 0.2), (0.43, 0.08), (0.415, -0.06), (0.43, -0.16), (0.5, -0.215), (0.64, -0.25), (0.78, -0.285), (0.845, -0.312)], along)
    length = np.linspace(0, 1, len(line))
    tangent = np.gradient(line, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    faces = []
    for side in (0.0, 0.009):
        rows = []
        for (y, z), (ty, tz), v in zip(line, tangent, length):
            # Corners rounded at the front lip and the top, and a waist where the back begins.
            end = min(v / 0.13, (1 - v) / 0.2, 1.0)
            half = wide / 2 * (0.74 + 0.26 * math.sqrt(1 - (1 - end) ** 2)) * (1 - 0.07 * math.exp(-((v - 0.52) / 0.13) ** 2))
            curl = 0.07 + 0.075 * math.exp(-((v - 0.42) / 0.17) ** 2)
            row = []
            for u in np.linspace(-1, 1, across + 1):
                lift = curl * abs(u) ** 2.6 * (0.45 + 0.55 * end) - side
                row.append((u * (half - side * 0.6), y - tz * lift, z + ty * lift))
            rows.append(row)
        faces.append(np.array(rows))
    m = Model()
    m.grid(faces[0], color)
    m.grid(faces[1], color, flip=True)
    rim = lambda f: np.vstack([f[0], f[1:, -1], f[-1, -2::-1], f[-2:0:-1, 0]])
    m.grid([rim(faces[0]), rim(faces[1])], color, ring=True, flip=True)
    return m


def shoe(near, far, tab, laces=CREAM):
    """A right shoe with its heel at z = 0 toward +Z and its toe at -Z, 0.28 long."""
    m = Model()
    #        z, half width, height, sideways bend, how open the top is
    sections = [(0.0, 0.020, 0.070, 0.0, 0), (-0.006, 0.029, 0.074, 0, 0), (-0.03, 0.034, 0.071, 0, 1), (-0.075, 0.034, 0.066, 0, 1), (-0.112, 0.035, 0.066, 0.001, 0.4),
                (-0.135, 0.038, 0.062, 0.002, 0), (-0.175, 0.045, 0.052, 0.002, 0), (-0.215, 0.047, 0.043, 0, 0), (-0.25, 0.041, 0.036, -0.004, 0), (-0.272, 0.026, 0.028, -0.008, 0), (-0.28, 0.008, 0.02, -0.01, 0)]
    around = np.linspace(0, math.pi, 11)
    rows = [[(0, 0.012, 0.002)] * 11] # The back of the heel
    for z, half, high, bend, opening in sections:
        row = []
        for k, a in enumerate(around):
            x, y = math.cos(a), math.sin(a)
            px, py = math.copysign(abs(x) ** 0.72, x) * half, y ** 0.62 * high
            if opening and 3 <= k <= 7: # Down inside, where the foot goes.
                py = high - (0.034 if 4 <= k <= 6 else 0.0) * opening
            row.append((px + bend, 0.012 + py, z))
        rows.append(row)
    rows.append([(-0.01, 0.014, -0.281)] * 11)
    m.patches(rows, lambda i, j: tab if i <= 2 else "2b211a" if i in (3, 4, 5) and 3 <= j <= 6 else near if j < 5 else far)
    outline = []
    for z, half, _, bend, _ in sections:
        outline.append((half + 0.004 + bend, z + (0.003 if z == 0 else 0)))
    left = [(bend - half - 0.004, z) for z, half, _, bend, _ in sections]
    loop = outline + left[::-1]
    for low, high, color in ((0.0, 0.014, "c9a878"),):
        m.grid([[(x, low, z) for x, z in loop], [(x, high, z) for x, z in loop]], color, ring=True, caps=True)
    m.grid([[(x * 1.0, -0.004, z) for x, z in loop if z > -0.08], [(x, 0.001, z) for x, z in loop if z > -0.08]], "3a2a1e", ring=True, caps=True)
    for i in range(4): # Laces
        z, y = -0.122 - i * 0.017, 0.0735 - i * 0.0052
        m.limb([(-0.018, y, z), (0, y + 0.0045, z - 0.002), (0.018, y, z)], [0.0022] * 3, laces, sides=4, steps=1)
    return m


def street_shoe():
    """A woman's low heel, worn at the outside edge."""
    m = Model()
    sections = [(0.0, 0.018, 0.058, 0.044, 0), (-0.006, 0.026, 0.06, 0.044, 0), (-0.035, 0.03, 0.05, 0.043, 1), (-0.09, 0.029, 0.038, 0.034, 1), (-0.135, 0.034, 0.03, 0.018, 1), (-0.165, 0.039, 0.029, 0.009, 0.4),
                (-0.185, 0.04, 0.031, 0.006, 0), (-0.215, 0.034, 0.024, 0.005, 0), (-0.24, 0.02, 0.018, 0.005, 0), (-0.25, 0.006, 0.01, 0.006, 0)]
    around = np.linspace(0, math.pi, 11)
    rows = [[(0, 0.043, 0.002)] * 11]
    for z, half, high, lift, opening in sections:
        row = []
        for k, a in enumerate(around):
            x, y = math.cos(a), math.sin(a)
            py = y ** 0.6 * high
            if opening and 2 <= k <= 8:
                py = high - (high - 0.005) * opening * (3 <= k <= 7)
            row.append((math.copysign(abs(x) ** 0.75, x) * half, lift + py, z))
        rows.append(row)
    rows.append([(0, 0.008, -0.251)] * 11)
    m.patches(rows, lambda i, j: "c8a98c" if i in (2, 3, 4, 5, 6) and 2 <= j <= 7 else "5c1a1c")
    loop = [(h, l, z) for z, h, _, l, _ in sections] + [(-h, l, z) for z, h, _, l, _ in sections[::-1]]
    m.grid([[(x, y - 0.005, z) for x, y, z in loop], [(x, y + 0.001, z) for x, y, z in loop]], "2b1a16", ring=True, caps=True)
    m.grid([[(x * s, y, -0.02 + (z + 0.02) * s) for x, z in ((0.02, 0), (0.024, -0.02), (0.018, -0.042), (-0.018, -0.042), (-0.024, -0.02), (-0.02, 0))]
            for y, s in ((0.0, 0.62), (0.006, 0.62), (0.03, 0.75), (0.045, 1.0))], "2b1a16", ring=True, caps=True)
    m.limb([(-0.012, 0.036, -0.186), (0, 0.04, -0.184), (0.012, 0.036, -0.186)], [0.005, 0.003, 0.005], "7a2a2c", sides=5, steps=1)
    return m


# Inches of height and width, from the rule book.
PIN = [(0.0, 2.0), (0.75, 2.828), (2.25, 3.906), (3.375, 4.51), (4.5, 4.766), (5.875, 4.563), (7.25, 3.703), (8.625, 2.472), (9.375, 1.965), (10, 1.797),
       (10.875, 1.87), (11.75, 2.094), (12.625, 2.406), (13.5, 2.547), (14.3, 2.2), (14.8, 1.45), (15, 0.4)]


def pin(stage, sides=18):
    """0 bare maple with chips, 1 sanded, 2 painted white, 3 finished with stripes."""
    m = Model()
    outline = [(w * 0.0127, h * 0.0254) for h, w in smooth(PIN, 2)]
    body, red = ["b98d5a", "dcb782", "f4f0e6", "f4f0e6"][stage], "b02a22"
    if stage < 3:
        m.turned(outline, body, sides=sides)
        return m
    # Each stripe is its own band, so its edges are crisp.
    edges = [0.0, 0.228, 0.241, 0.252, 0.265, 1.0]
    radius = lambda h: float(np.interp(h, [p[1] for p in outline], [p[0] for p in outline]))
    for i in range(5):
        low, high = edges[i], min(edges[i + 1], outline[-1][1])
        band = [(radius(low), low)] + [p for p in outline if low + 0.001 < p[1] < high - 0.001] + [(radius(high), high)]
        m.turned(band, red if i in (1, 3) else body, sides=sides)
    return m


def crate():
    """Ten pins lying two deep, heads toward +Z, in a slatted box 0.62 by 0.3 by 0.42."""
    m, one = Model(), pin(3, 10)
    for i in range(10):
        lying = Model()
        for points, normals, colors, triangles in zip(one.points, one.normals, one.colors, one.triangles):
            lying.points.append(points[:, [0, 2, 1]] * (1, -1, 1))
            lying.normals.append(normals[:, [0, 2, 1]] * (1, -1, 1))
            lying.colors.append(colors)
            lying.triangles.append(triangles)
        lying.count = one.count
        m.placed(lying, ((i % 5 - 2) * 0.118, 0.082 + (i // 5) * 0.122, -0.19))
    return m


def row(stage, count):
    m = Model()
    for i in range(count):
        m.placed(pin(stage, 12), ((i - (count - 1) / 2) * 0.13, 0, 0), yaw=i * 40)
    return m


def bowler(color, skirt=False):
    """Letting go of the ball, 0.12 high. Trophies are this pose or nothing."""
    m = Model()
    hip, chest = (0, 0.056, 0.0), (0.0, 0.086, 0.016)
    m.limb([hip, (0, 0.07, 0.006), chest, (0, 0.095, 0.021)], [0.0105, 0.0095, 0.0135, 0.007], color, sides=10, flat=0.8)
    m.limb([(0, 0.094, 0.02), (0, 0.103, 0.026)], [0.0045, 0.0045], color, sides=8, steps=1)
    m.limb([(0, 0.106, 0.027), (0, 0.114, 0.03)], [0.0085, 0.0078], color, sides=10, steps=2)
    if skirt:
        m.turned([(0.0085, 0.066), (0.012, 0.056), (0.019, 0.042), (0.021, 0.036), (0.0195, 0.036)], color, sides=14)
        m.limb([(0, 0.112, 0.02), (0, 0.105, 0.012), (0, 0.098, 0.008)], [0.005, 0.0055, 0.002], color, sides=7)
    else:
        m.limb([(-0.009, 0.117, 0.024), (0.009, 0.117, 0.024)], [0.003, 0.003], color, sides=6, steps=1)
    # Front leg bent, back leg swept behind and across.
    m.limb([(0.005, 0.054, 0.002), (0.008, 0.036, 0.024), (0.008, 0.004, 0.016)], [0.0078, 0.006, 0.0038], color, steps=4)
    m.limb([(0.008, 0.003, 0.012), (0.008, 0.0025, 0.032)], [0.0035, 0.003], color, sides=7, steps=1, flat=0.8)
    m.limb([(-0.005, 0.054, -0.002), (-0.004, 0.034, -0.017), (0.006, 0.011, -0.045)], [0.0078, 0.0058, 0.0035], color, steps=4)
    m.limb([(0.006, 0.01, -0.044), (0.008, 0.002, -0.036)], [0.0035, 0.0028], color, sides=7, steps=1)
    # Right arm out in front with the ball, left arm back for balance.
    m.limb([(-0.012, 0.09, 0.018), (-0.016, 0.07, 0.03), (-0.013, 0.062, 0.052)], [0.0052, 0.004, 0.003], color, steps=4)
    m.limb([(0.012, 0.09, 0.016), (0.03, 0.083, 0.004), (0.046, 0.088, -0.008)], [0.0052, 0.004, 0.0028], color, steps=4)
    m.turned([(0.0105 * math.sin(a), 0.0105 * (1 - math.cos(a))) for a in np.linspace(0.12, math.pi - 0.12, 9)], color, sides=14, at=(-0.012, 0.05, 0.061))
    return m


def kernel():
    """A piece of popcorn, about 2 cm."""
    m = Model()
    for i, (x, y, z, r) in enumerate([(0, 0, 0, 0.0062), (0.006, 0.003, 0.001, 0.0055), (-0.005, 0.004, 0.003, 0.0052), (0.0, 0.003, -0.006, 0.005), (0.001, 0.007, 0.002, 0.0048)]):
        m.turned([(r * math.sin(a), r * (1 - math.cos(a))) for a in (0.5, 1.5, 2.5)], "f7eecb" if i else "e0b860", sides=5, at=(x, y, z))
    return m


def main():
    write("seats", {"teal": shell(TEAL), "tangerine": shell(TANGERINE), "cream": shell(CREAM)}, rough=0.32)
    pairs = {"teal": (TEAL, CREAM, TANGERINE), "tangerine": (TANGERINE, CREAM, TEAL), "oxblood": ("6a1f20", CREAM, MUSTARD), "own": ("33241a", "33241a", "33241a", "17120e")}
    write("shoes", {**{k: pair(shoe(*v)) for k, v in pairs.items()}, "street": pair(street_shoe(), 0.05)}, rough=0.42)
    write("pins", {k: pin(i) for i, k in enumerate(("bare", "sanded", "primed", "finished"))}, rough=0.25)
    write("pinstock", {"crate": crate(), "finished": row(3, 5), "primed": row(2, 3), "bare": row(0, 3), "sanded": row(1, 2)}, rough=0.25)
    write("figures", {"man": bowler(GOLD), "woman": bowler(GOLD, True), "silver_man": bowler(SILVER), "silver_woman": bowler(SILVER, True)}, rough=0.28, metal=1.0)
    write("popcorn", {"kernel": kernel()}, rough=0.9)


if __name__ == "__main__":
    main()
