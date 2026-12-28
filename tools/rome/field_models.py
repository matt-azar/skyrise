#!/usr/bin/env python3
"""Makes the ground, the dead trees, the raven and the model armies of the field at Philippi.

  tools/rome/field_models.py            All of them, into art/models/rome_field_<name>/
  tools/rome/field_models.py trees      Only ground, trees, raven or pieces

Needs numpy and Pillow. Trees and ground take their look from materials in the game; the rest
have their colors in the points.
"""
import json
import math
import random
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/floors"))
from field_ground import PATHS, STAIRS, bare, ground

# Colors as light, not as paint: about the square of what a painter would write.
CRIMSON, PALE = (0.2, 0.008, 0.01), (0.5, 0.43, 0.28)
BRONZE, WOOD, IRON = (0.2, 0.1, 0.03), (0.1, 0.05, 0.02), (0.05, 0.05, 0.05)


class Mesh:
    """Triangles with a normal and a color at each corner."""

    def __init__(self):
        self.points, self.normals, self.colors, self.faces = [], [], [], []

    def add(self, points, normals, color, faces):
        n = len(self.points)
        self.points += [tuple(p) for p in points]
        self.normals += [tuple(v) for v in normals]
        self.colors += [tuple(color)] * len(points)
        self.faces += [(a + n, b + n, c + n) for a, b, c in faces]
        return self

    def lathe(self, outline, at, color, sides=10, stretch=(1, 1), turn=None):
        """[radius, height] points spun round the upright axis."""
        rows, pts, nor, fac = len(outline), [], [], []
        for i, (r, y) in enumerate(outline):
            a, b = outline[max(i - 1, 0)], outline[min(i + 1, rows - 1)]
            slope = np.array([b[1] - a[1], a[0] - b[0]], float)
            slope /= np.linalg.norm(slope) + 1e-9
            for k in range(sides):
                w = 2 * math.pi * k / sides
                pts.append(np.array([math.sin(w) * r * stretch[0], y, math.cos(w) * r * stretch[1]]))
                nor.append(np.array([math.sin(w) * slope[0], slope[1], math.cos(w) * slope[0]]))
        for i in range(rows - 1):
            for k in range(sides):
                a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
                fac += [(a, b, c), (a, c, d)]
        m = np.eye(3) if turn is None else turn
        return self.add([m @ p + at for p in pts], [m @ v for v in nor], color, fac)

    def ball(self, size, at, color, sides=10, turn=None):
        steps = max(sides // 2, 4)
        return self.lathe([(math.sin(math.pi * i / steps) * 0.5, -math.cos(math.pi * i / steps) * size[1] / 2) for i in range(steps + 1)], at, color, sides, (size[0], size[2]), turn)

    def tube(self, path, radii, color, sides=6):
        path = [np.array(p, float) for p in path]
        pts, nor, fac, across = [], [], [], None
        for i, p in enumerate(path):
            along = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            along /= np.linalg.norm(along) + 1e-9
            if across is None:
                across = np.cross(along, [0, 1, 0] if abs(along[1]) < 0.9 else [1, 0, 0])
            across = across - along * np.dot(across, along)
            across /= np.linalg.norm(across) + 1e-9
            up = np.cross(across, along)
            for k in range(sides):
                w = 2 * math.pi * k / sides
                v = across * math.cos(w) + up * math.sin(w)
                pts.append(p + v * radii[i])
                nor.append(v)
        for i in range(len(path) - 1):
            for k in range(sides):
                a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
                fac += [(a, d, c), (a, c, b)]
        return self.add(pts, nor, color, fac)

    def box(self, size, at, color, turn=None):
        m, half = np.eye(3) if turn is None else turn, np.array(size) / 2
        for axis in range(3):
            for side in (-1, 1):
                n, u, v = np.zeros(3), np.zeros(3), np.zeros(3)
                n[axis], u[(axis + 1) % 3], v[(axis + 2) % 3] = side, 1, side
                pts = [m @ ((n + a * u + b * v) * half) + at for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                self.add(pts, [m @ n] * 4, color, [(0, 1, 2), (0, 2, 3)])
        return self


def turned(x=0.0, y=0.0, z=0.0):
    a, b, c = (math.radians(q) for q in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def outward(mesh):
    """Turns every triangle to face the way its normals point."""
    p, n = np.array(mesh.points), np.array(mesh.normals)
    f = np.array(mesh.faces)
    flat = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    wrong = (flat * n[f].sum(1)).sum(1) < 0
    f[wrong] = f[wrong][:, [0, 2, 1]]
    size = np.linalg.norm(flat, axis=1)
    return p, n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9), np.array(mesh.colors), f[size > 1e-12]


def save(name, meshes, rough=0.7, material=None, baked=False):
    """One .glb with a node for each mesh. `material` names one in art/materials to use instead."""
    blob, views, accessors, nodes, shapes = b"", [], [], [], []
    for id, mesh in meshes.items():
        p, n, c, f = outward(mesh)
        first = len(accessors)
        c = np.concatenate([c, np.ones((len(c), 1))], 1)
        for data, kind, target in ((p.astype("<f4"), "VEC3", 34962), (n.astype("<f4"), "VEC3", 34962), (c.astype("<f4"), "VEC4", 34962), (f.astype("<u4").reshape(-1), "SCALAR", 34963)):
            raw = data.tobytes()
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
            accessors.append({"bufferView": len(views) - 1, "componentType": 5125 if kind == "SCALAR" else 5126, "count": len(data), "type": kind})
            blob += raw
        accessors[first].update(min=p.min(0).tolist(), max=p.max(0).tolist())
        shapes.append({"name": id, "primitives": [{"attributes": {"POSITION": first, "NORMAL": first + 1, "COLOR_0": first + 2}, "indices": first + 3, "material": 0}]})
        nodes.append({"mesh": len(shapes) - 1, "name": id})
        print(name, id, len(f), "triangles", p.min(0).round(2).tolist(), p.max(0).round(2).tolist())
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": shapes,
                       "materials": [{"name": material or name, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": rough}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = ROOT / "art/models" / name
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    settings = folder / f"{name}.glb.import"
    if not settings.exists():
        sub = "{}" if not material else '{\n"materials": {\n"%s": {\n"use_external/enabled": true,\n"use_external/fallback_path": "res://art/materials/%s.tres",\n"use_external/path": "res://art/materials/%s.tres"\n}\n}\n}' % ((material,) * 3)
        settings.write_text('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://art/models/%s/%s.glb"\n\n[params]\n\nmeshes/light_baking=%d\nmeshes/lightmap_texel_size=0.2\n_subresources=%s\n' % (name, name, 2 if baked else 1, sub))


# The ground

STEP = 0.25


def make_ground():
    mesh, index = Mesh(), {}

    def corner(x, z):
        if (x, z) not in index:
            e = 0.08
            slope = np.array([(ground(x - e, z) - ground(x + e, z)) / (2 * e), 1.0, (ground(x, z - e) - ground(x, z + e)) / (2 * e)])
            index[(x, z)] = len(mesh.points)
            mesh.add([(x, ground(x, z), z)], [slope / np.linalg.norm(slope)], (1 - bare(x, z), 1, 1), []) # Red is where grass grows.
        return index[(x, z)]

    west, north, east, south = STAIRS
    for x0, z0, x1, z1 in ((-8, 1.25, 8, 15), (8, -15, 20, 15)):
        for i in range(int((x1 - x0) / STEP)):
            for j in range(int(round((z1 - z0) / STEP))):
                x, z = x0 + i * STEP, z0 + j * STEP
                if x + STEP > west + 0.01 and x < east - 0.01 and z + STEP > north + 0.01 and z < south - 0.01:
                    continue
                a, b, c, d = corner(x, z), corner(x + STEP, z), corner(x + STEP, z + STEP), corner(x, z + STEP)
                mesh.faces += [(a, c, b), (a, d, c)] if (i + j) % 2 else [(a, d, b), (b, d, c)]
    save("rome_field_ground", {"ground": mesh}, material="rome_field_ground", baked=True)
    # What the feet and the wheels did, seen from above: red is bare earth, green a rut, blue wet.
    wide, deep = 28 * 40, 30 * 40
    coarse = np.array([[bare(-8 + (i + 0.5) / 5, -15 + (j + 0.5) / 5) for i in range(28 * 5)] for j in range(30 * 5)])
    dice = np.random.default_rng(5)
    worn = np.asarray(Image.fromarray((coarse * 255).astype("uint8")).resize((wide, deep), Image.BICUBIC), float) / 255
    speck = sum(np.asarray(Image.fromarray((dice.random((deep // s, wide // s)) * 255).astype("uint8")).resize((wide, deep), Image.BICUBIC), float) / 255 * w for s, w in ((40, 0.4), (14, 0.35), (5, 0.25)))
    worn = np.clip((worn * 1.35 + speck * 0.9 - 0.75) * 1.7, 0, 1)
    ruts, wet = Image.new("L", (wide, deep)), Image.new("L", (wide, deep))
    pen, wash = ImageDraw.Draw(ruts), ImageDraw.Draw(wet)
    rng = random.Random(3)
    for half, wheels, path in PATHS:
        if not wheels:
            continue
        line = []
        for k in range(len(path) - 1): # Rounded corners
            p0, p1, p2, p3 = path[max(k - 1, 0)], path[k], path[k + 1], path[min(k + 2, len(path) - 1)]
            for s in range(40):
                t = s / 40
                line.append([0.5 * (2 * p1[i] + (p2[i] - p0[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t * t + (3 * p1[i] - p0[i] - 3 * p2[i] + p3[i]) * t ** 3) for i in (0, 1)])
        for off, strength in ((-0.62, 210), (0.62, 230), (-0.42, 90), (0.86, 80)):
            pts = []
            for k, (x, z) in enumerate(line):
                a, b = line[max(k - 1, 0)], line[min(k + 1, len(line) - 1)]
                dx, dz = b[0] - a[0], b[1] - a[1]
                m = math.hypot(dx, dz) + 1e-9
                o = off + 0.05 * math.sin(k * 0.13 + off)
                pts.append(((x - dz / m * o + 8) * 40, (z + dx / m * o + 15) * 40))
            pen.line(pts, fill=strength, width=5)
            for x, z in pts[::23]:
                if abs(off) == 0.62 and rng.random() < 0.5:
                    r, s = rng.uniform(6, 14), rng.uniform(3, 6)
                    wash.ellipse([x - r, z - s, x + r, z + s], fill=255)
    prints = ImageDraw.Draw(ruts)
    for _ in range(5200): # Sandals and hooves
        x, z = rng.uniform(0, wide), rng.uniform(0, deep)
        if worn[int(z) % deep, int(x) % wide] > 0.45:
            prints.ellipse([x - 2.4, z - 4, x + 2.4, z + 4] if rng.random() < 0.6 else [x - 4, z - 2.4, x + 4, z + 2.4], fill=rng.randint(60, 150))
    picture = Image.merge("RGB", (Image.fromarray((worn * 255).astype("uint8")), ruts.filter(ImageFilter.GaussianBlur(1.6)), wet.filter(ImageFilter.GaussianBlur(3))))
    folder = ROOT / "art/textures/rome_field_ground"
    folder.mkdir(parents=True, exist_ok=True)
    picture.save(folder / "worn.png", optimize=True)


# Dead trees

def tree(seed, height, lean):
    dice, mesh = random.Random(seed), Mesh()

    def grow(at, way, length, thick, depth):
        path, radii = [np.array(at)], [thick * (1.5 if depth == 0 else 1.05)]
        steps = 6 if depth < 2 else 4
        for i in range(steps):
            bend = np.array([dice.uniform(-1, 1), dice.uniform(-0.4, 0.75), dice.uniform(-1, 1)]) * (0.24 + 0.1 * depth)
            way = way + bend
            way = way / np.linalg.norm(way)
            if path[-1][1] > height - 0.3 and way[1] > 0:
                way = way * np.array([1, 0.15, 1])
            path.append(path[-1] + way * length / steps)
            radii.append(thick * (1 - 0.62 * (i + 1) / steps))
            if depth < 3 and i >= (2 if depth == 0 else 1) and dice.random() < (0.95 if depth == 0 else 0.7):
                side = np.cross(way, [dice.uniform(-1, 1), 0.2, dice.uniform(-1, 1)])
                side = side / (np.linalg.norm(side) + 1e-9)
                grow(path[-1], way * 0.45 + side * 0.9 + np.array([0, 0.25, 0]), length * dice.uniform(0.42, 0.66), radii[-1] * 0.72, depth + 1)
        if depth == 3 or dice.random() < 0.6:
            radii[-1] = 0.002
        mesh.tube(path, radii, (1, 1, 1), 9 if depth == 0 else 6 if depth < 2 else 4)

    grow((0, -0.08, 0), np.array([lean, 1.0, lean * 0.4]), height * 0.8, 0.125, 0)
    for k in range(5): # Roots
        a = k * 1.256 + dice.uniform(-0.3, 0.3)
        mesh.tube([(0, 0.24, 0), (math.cos(a) * 0.17, 0.07, math.sin(a) * 0.17), (math.cos(a) * 0.42, -0.05, math.sin(a) * 0.42)], (0.09, 0.065, 0.02), (1, 1, 1), 6)
    return mesh


def make_trees():
    save("rome_field_tree", {"leaning": tree(4, 3.0, 0.32), "broken": tree(11, 2.5, -0.2), "tall": tree(23, 3.25, 0.12)}, material="museum_bark")


# A raven on a perch, 0.4 m long. Its feet are at the origin and it looks along +Z.

def make_raven():
    black, sheen, horn = (0.012, 0.012, 0.016), (0.02, 0.022, 0.032), (0.03, 0.03, 0.03)
    m = Mesh()
    m.ball((0.13, 0.135, 0.27), (0, 0.15, 0.0), black, 14, turned(-28))
    m.ball((0.1, 0.12, 0.13), (0, 0.23, 0.085), black, 12)
    m.ball((0.082, 0.08, 0.1), (0, 0.285, 0.11), sheen, 12)
    m.lathe([(0.021, 0), (0.02, 0.03), (0.013, 0.055), (0, 0.072)], (0, 0.279, 0.148), horn, 8, (0.8, 1.0), turned(97))
    for s in (-1, 1):
        m.ball((0.035, 0.12, 0.27), (0.058 * s, 0.16, -0.035), sheen, 10, turned(-32, 4 * s, 5 * s))
        m.tube([(0.028 * s, 0.09, 0.0), (0.03 * s, 0.045, 0.012), (0.03 * s, 0.006, 0.0)], (0.014, 0.006, 0.005), horn, 6)
        for a in (-0.5, 0, 0.5):
            m.tube([(0.03 * s, 0.006, 0), (0.03 * s + math.sin(a) * 0.035, 0.005, math.cos(a) * 0.035)], (0.005, 0.002), horn, 5)
        m.ball((0.008, 0.008, 0.008), (0.036 * s, 0.293, 0.132), (0.16, 0.15, 0.13), 6)
    m.box((0.07, 0.014, 0.17), (0, 0.075, -0.17), black, turned(-34))
    m.box((0.045, 0.014, 0.2), (0, 0.068, -0.18), sheen, turned(-36))
    save("rome_field_raven", {"raven": m}, rough=0.38)


# The model armies of the field table. A cell is 0.17 m.

def soldier(mesh, x, z, color, rider=False):
    y = 0.0
    if rider:
        y, brown = 0.02, (0.06, 0.028, 0.012)
        mesh.ball((0.015, 0.018, 0.042), (x, 0.027, z), brown, 8)
        mesh.tube([(x, 0.03, z + 0.016), (x, 0.045, z + 0.026), (x, 0.044, z + 0.036)], (0.0065, 0.005, 0.0035), brown, 6)
        for sx in (-1, 1):
            for sz in (-0.013, 0.013):
                mesh.tube([(x + 0.005 * sx, 0.022, z + sz), (x + 0.005 * sx, 0.0, z + sz * 1.2)], (0.0028, 0.002), brown, 5)
        mesh.tube([(x, 0.03, z - 0.02), (x, 0.014, z - 0.028)], (0.003, 0.0015), brown, 5)
    tunic = tuple(0.55 * c + 0.45 * w for c, w in zip(color, WOOD))
    mesh.lathe([(0, 0), (0.0085, 0), (0.0095, 0.004), (0.006, 0.02), (0.0072, 0.027), (0.0035, 0.032), (0.0055, 0.037), (0.0052, 0.041), (0.0, 0.0455)], (x, y, z), tunic, 9)
    mesh.lathe([(0.0062, 0.0365), (0.0064, 0.039), (0.0052, 0.044), (0, 0.0475)], (x, y, z), BRONZE, 9)
    mesh.box((0.0018, 0.006, 0.012), (x, y + 0.049, z), color)
    for k in (-1, 0, 1): # A curved shield
        a = k * 24
        mesh.box((0.0062, 0.021, 0.0016), (x + 0.0125 * math.sin(math.radians(a)), y + 0.0155, z + 0.0125 * math.cos(math.radians(a))), color, turned(0, a))
    mesh.ball((0.0045, 0.0045, 0.003), (x, y + 0.0155, z + 0.0137), BRONZE, 6)
    mesh.tube([(x + 0.0115, y, z), (x + 0.0125, y + 0.058, z - 0.004)], (0.0009, 0.0007), IRON, 4)


def make_pieces():
    made = {}
    for id, color in enumerate((PALE, CRIMSON)):
        made[f"foot_{id}"] = m = Mesh()
        soldier(m, 0, 0, color)
        made[f"horse_{id}"] = m = Mesh()
        soldier(m, 0, 0, color, True)
        made[f"standard_{id}"] = m = Mesh()
        m.tube([(0, 0, 0), (0, 0.105, 0)], (0.0013, 0.0011), WOOD, 5)
        m.tube([(-0.0165, 0.094, 0), (0.0165, 0.094, 0)], (0.001, 0.001), WOOD, 5)
        for k in range(4):
            m.box((0.0078, 0.03 + 0.003 * (k % 2), 0.0012), (-0.0117 + k * 0.0078, 0.078, 0.0012 * (k % 2)), color)
        m.ball((0.006, 0.006, 0.006), (0, 0.108, 0), (0.5, 0.27, 0.05), 8)
        made[f"tents_{id}"] = m = Mesh()
        for x, z, s, a in ((-0.03, -0.018, 1.0, 12), (0.032, -0.022, 0.9, -8), (0.004, 0.03, 1.15, 4)):
            r = turned(0, a)
            w, h, d = 0.021 * s, 0.032 * s, 0.028 * s
            p = lambda *q: r @ np.array(q) + np.array((x, 0, z))
            for side in (-1, 1):
                n = r @ np.array((side * h, w, 0)) / math.hypot(h, w)
                m.add([p(side * w, 0, -d), p(side * w, 0, d), p(0, h, d), p(0, h, -d)], [n] * 4, tuple(c * (0.95 if side > 0 else 0.8) for c in color), [(0, 1, 2), (0, 2, 3)])
                m.add([p(-w, 0, side * d), p(w, 0, side * d), p(0, h, side * d)], [r @ np.array((0, 0, side))] * 3, tuple(c * 0.6 for c in color), [(0, 1, 2)])
                # The ends are tied back, the door is dark, and a band runs along the eaves.
                out = side * (d + 0.0005)
                m.add([p(-w * 0.34, 0, out), p(w * 0.34, 0, out), p(0, h * 0.68, out)], [r @ np.array((0, 0, side))] * 3, (0.07, 0.04, 0.03), [(0, 1, 2)])
                m.add([p(side * w * 0.84, h * 0.17, -d), p(side * w * 0.84, h * 0.17, d), p(side * w * 0.66, h * 0.35, d), p(side * w * 0.66, h * 0.35, -d)] if side < 0 else [p(side * w * 0.66, h * 0.35, -d), p(side * w * 0.66, h * 0.35, d), p(side * w * 0.84, h * 0.17, d), p(side * w * 0.84, h * 0.17, -d)], [n] * 4, (0.86, 0.78, 0.55), [(0, 1, 2), (0, 2, 3)])
                m.tube([tuple(p(0, h, side * d)), tuple(p(0, 0, side * (d + 0.012)))], (0.0006, 0.0006), (0.75, 0.66, 0.45), 3)
            m.tube([tuple(p(0, h, -d * 1.15)), tuple(p(0, h, d * 1.15))], (0.0017, 0.0017), WOOD, 4)
        for k in range(20): # A fence of stakes
            a = 2 * math.pi * (k + 0.5) / 20
            m.tube([(math.sin(a) * 0.07, 0, math.cos(a) * 0.07), (math.sin(a) * 0.073, 0.014, math.cos(a) * 0.073)], (0.0022, 0.0008), WOOD, 4)
    save("rome_field_pieces", made, rough=0.6)


MADE = {"ground": make_ground, "trees": make_trees, "raven": make_raven, "pieces": make_pieces}
for which in sys.argv[1:] or MADE:
    MADE[which]()
