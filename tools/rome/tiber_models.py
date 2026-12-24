#!/usr/bin/env python3
"""Makes the cloth, carving, leaves and boat of the Tiber and the triumphal way.

  tools/rome/tiber_models.py            All of them, into art/models/rome_tiber_<name>/
  tools/rome/tiber_models.py boat       Only one

Needs numpy, scipy, Pillow and trimesh. The scarfs are wrapped round the statues made by statues.py.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, maximum_filter

ROOT = Path(__file__).resolve().parents[2]
MODELS = ROOT / "art" / "models"
dice = np.random.default_rng(15)


def save(name, parts):
    """A plain .glb. Each part is (points, faces, color, metal, roughness, uv or None, shade or None)."""
    blob, views, accessors, prims, materials = b"", [], [], [], []

    def add(data, kind, component, target):
        nonlocal blob
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": component, "count": len(data), "type": kind})
        blob += raw + b"\0" * (-len(raw) % 4)
        return len(accessors) - 1

    for points, faces, color, metal, rough, uv, shade in parts:
        mesh = trimesh.Trimesh(points, faces, process=False)
        v, n = np.asarray(points, "<f4"), np.asarray(mesh.vertex_normals, "<f4")
        shape = {"POSITION": add(v, "VEC3", 5126, 34962), "NORMAL": add(n, "VEC3", 5126, 34962)}
        accessors[shape["POSITION"]].update(min=v.min(0).tolist(), max=v.max(0).tolist())
        if uv is not None:
            shape["TEXCOORD_0"] = add(np.asarray(uv, "<f4"), "VEC2", 5126, 34962)
        if shade is not None:
            shape["COLOR_0"] = add(np.concatenate([np.repeat(np.asarray(shade)[:, None], 3, 1), np.ones((len(v), 1))], 1).astype("<f4"), "VEC4", 5126, 34962)
        prims.append({"attributes": shape, "indices": add(np.asarray(faces, "<u4").reshape(-1), "SCALAR", 5125, 34963), "material": len(materials)})
        materials.append({"name": f"{name}_{len(materials)}", "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [*color, 1], "metallicFactor": metal, "roughnessFactor": rough}})
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}], "meshes": [{"name": name, "primitives": prims}],
                       "materials": materials, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = MODELS / f"rome_tiber_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"rome_tiber_{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(name, sum(len(p[1]) for p in parts), "triangles")


def grid(u, v, wrap=False):
    """Triangles of a sheet of u by v points."""
    out = []
    for i in range(u if wrap else u - 1):
        for j in range(v - 1):
            a, b_ = i * v + j, ((i + 1) % u) * v + j
            out += [[a, b_, a + 1], [b_, b_ + 1, a + 1]]
    return np.array(out)


# --- Scarfs

AROUND, UP = 120, 0.02


def girth(path, scale=1.0):
    """How far a statue reaches from its middle, for each angle and height."""
    scene = trimesh.load(path, force="mesh")
    points = np.concatenate([scene.vertices, trimesh.sample.sample_surface(scene, 60000, seed=1)[0]]) * scale
    top = points[:, 1].max()
    rows = int(top / UP) + 2
    middle = points[points[:, 1] > top * 0.55][:, [0, 2]].mean(0)
    at = points[:, [0, 2]] - middle
    turn = (np.arctan2(at[:, 0], at[:, 1]) / math.tau * AROUND).astype(int) % AROUND
    out = np.zeros((AROUND, rows))
    np.maximum.at(out, (turn, (points[:, 1] / UP).astype(int)), np.hypot(at[:, 0], at[:, 1]))
    out = maximum_filter(out, (5, 3), mode=("wrap", "nearest"))
    return gaussian_filter(out, (2.0, 1.2), mode=("wrap", "nearest")), middle


def scarf(name, path, high, low, side, wide, tail, scale=1.0):
    """A sash from the shoulder on `side` to the other hip, with an end hanging from the knot. UV.y is 1 on the hanging end."""
    reach, middle = girth(path, scale)

    def out(a, y):
        u, v = (a / math.tau * AROUND) % AROUND, np.clip(y / UP, 0, reach.shape[1] - 2)
        i, j = int(u), int(v)
        f, g = u - i, v - j
        k = (i + 1) % AROUND
        return (reach[i, j] * (1 - f) + reach[k, j] * f) * (1 - g) + (reach[i, j + 1] * (1 - f) + reach[k, j + 1] * f) * g

    across, along = 11, 96
    points, uv = [], []
    for i in range(along):
        a = i / along * math.tau
        y0 = (high + low) / 2 + (high - low) / 2 * math.cos(a - side)
        for j in range(across):
            t = j / (across - 1) - 0.5
            pleat = 0.010 * math.cos(t * 5.2 * math.pi + 0.7 * math.sin(a * 3)) + 0.004 * math.sin(a * 9 + j)
            y = y0 + t * wide * (0.85 + 0.15 * math.sin(a * 2 + 1))
            r = out(a, y) + 0.022 + pleat
            points.append([middle[0] + math.sin(a) * r, y, middle[1] + math.cos(a) * r])
            uv.append([a / math.tau, 0.0])
    faces = [grid(along, across, wrap=True)]
    knot = side + math.pi - 0.25 # A little to the front of the hip
    for which, (lean, long) in enumerate(((-0.10, tail), (0.13, tail * 0.78))):
        start = len(points)
        rows = 26
        for i in range(rows):
            down = i / (rows - 1)
            y = low + 0.02 - down * long
            for j in range(9):
                t = j / 8 - 0.5
                spread = wide * (0.35 + 0.65 * min(down * 3, 1)) * 0.8
                a = knot + lean * down + t * spread / 0.33
                r = max(out(a, max(y, 0.1)), out(knot, low) * 0.72) + 0.035 + 0.014 * math.cos(t * 4.2 * math.pi + which) + 0.02 * which
                points.append([middle[0] + math.sin(a) * r, y - 0.02 * math.cos(t * math.pi), middle[1] + math.cos(a) * r])
                uv.append([0.5, 1.0])
        faces.append(grid(rows, 9) + start)
    points, faces = np.array(points), np.concatenate(faces)
    r = out(knot, low) + 0.05
    ball = trimesh.creation.icosphere(subdivisions=2, radius=0.045)
    ball.vertices *= [1.2, 1.0, 0.8]
    ball.vertices += [middle[0] + math.sin(knot) * r, low, middle[1] + math.cos(knot) * r]
    faces = np.concatenate([faces, ball.faces + len(points)])
    uv += [[0.5, 0.0]] * len(ball.vertices)
    points = np.concatenate([points, ball.vertices])
    save("scarf_" + name, [(points, faces, (0.34, 0.035, 0.04), 0, 0.9, np.array(uv), None)])
    chest = side * 0.35
    y = (high + low) / 2 + (high - low) / 2 * math.cos(chest - side)
    r = out(chest, y) + 0.04
    print("   medal at", [round(middle[0] + math.sin(chest) * r, 3), round(y, 3), round(middle[1] + math.cos(chest) * r, 3)], "turn", round(math.degrees(chest)))


# --- Carved panels, all of things and none of people

WIDE, TALL = 96, 72


def relief(name, draw, size=(1.12, 0.84), deep=0.05):
    big = 6
    levels = np.zeros((TALL * big, WIDE * big))
    for shapes, height in draw(lambda: Image.new("L", (WIDE * big, TALL * big), 0)):
        on = np.asarray(shapes) > 127
        inside = distance_transform_edt(on) / (3.2 * big)
        levels = np.maximum(levels, np.where(on, height * (0.45 + 0.55 * np.sqrt(np.clip(inside, 0, 1))), 0))
    levels = gaussian_filter(levels, big * 0.42)[big // 2::big, big // 2::big]
    levels += gaussian_filter(dice.normal(0, 1, levels.shape), 1.2) * 0.03
    y, x = np.mgrid[0:TALL, 0:WIDE]
    points = np.stack([(x / (WIDE - 1) - 0.5) * size[0], (1 - y / (TALL - 1)) * size[1], levels * deep], -1).reshape(-1, 3)
    faces = grid(TALL, WIDE)
    shade = np.clip(0.55 + 0.75 * (levels - gaussian_filter(levels, 3)) * 2.2 + 0.25 * levels, 0.35, 1.0).reshape(-1)
    save("relief_" + name, [(points, faces[:, ::-1] if np.cross(points[faces[0][1]] - points[faces[0][0]], points[faces[0][2]] - points[faces[0][0]])[2] < 0 else faces, (0.36, 0.335, 0.29), 0, 0.75, None, shade)])


def scaled(points):
    return [(x * 6, y * 6) for x, y in points]


def elephant(new):
    body = new(); d = ImageDraw.Draw(body)
    d.ellipse([*scaled([(27, 18)])[0], *scaled([(68, 50)])[0]], fill=255)
    for x in (30, 38, 54, 61):
        d.polygon(scaled([(x, 40), (x + 8, 40), (x + 7, 61), (x + 0.5, 61)]), fill=255)
    d.line(scaled([(28, 28), (24, 36), (25, 45)]), fill=255, width=9)
    head = new(); d = ImageDraw.Draw(head)
    d.ellipse([*scaled([(60, 12)])[0], *scaled([(80, 36)])[0]], fill=255)
    d.line(scaled([(77, 26), (81, 36), (82, 47), (86, 53), (90, 50)]), fill=255, width=26, joint="curve")
    ear = new(); d = ImageDraw.Draw(ear)
    d.polygon(scaled([(60, 13), (69, 16), (70, 30), (64, 37), (58, 30)]), fill=255)
    tusk = new(); d = ImageDraw.Draw(tusk)
    d.line(scaled([(76, 33), (82, 39), (90, 39)]), fill=255, width=11, joint="curve")
    snake = new(); d = ImageDraw.Draw(snake)
    d.line(scaled([(70 + i * 0.5, 62 + 2.2 * math.sin(i * 0.45)) for i in range(0, 42)]), fill=255, width=14, joint="curve")
    d.line(scaled([(90, 62), (90, 56), (87, 54)]), fill=255, width=12, joint="curve")
    ground = new(); ImageDraw.Draw(ground).rectangle([*scaled([(6, 65)])[0], *scaled([(90, 68)])[0]], fill=255)
    return [(ground, 0.4), (body, 0.75), (snake, 0.6), (head, 0.95), (ear, 1.15), (tusk, 1.2)]


def galley(new):
    hull = new(); d = ImageDraw.Draw(hull)
    d.polygon(scaled([(10, 36), (16, 38), (74, 38), (84, 30), (86, 22), (90, 22), (89, 34), (80, 49), (22, 50), (12, 45), (4, 45), (8, 41)]), fill=255)
    oars = new(); d = ImageDraw.Draw(oars)
    for i in range(11):
        d.line(scaled([(22 + i * 5, 44), (15 + i * 5, 59)]), fill=255, width=8)
    sail = new(); d = ImageDraw.Draw(sail)
    d.polygon(scaled([(30, 10), (62, 10), (66, 22), (60, 33), (32, 33), (36, 22)]), fill=255)
    mast = new(); d = ImageDraw.Draw(mast)
    d.line(scaled([(47, 5), (47, 39)]), fill=255, width=10)
    d.line(scaled([(27, 9), (65, 9)]), fill=255, width=9)
    sea = new(); d = ImageDraw.Draw(sea)
    for k in range(2):
        d.line(scaled([(4 + i, 57 + k * 7 + 1.8 * math.sin(i * 0.55 + k * 2)) for i in range(88)]), fill=255, width=11, joint="curve")
    return [(sea, 0.5), (oars, 0.7), (hull, 1.0), (sail, 0.8), (mast, 1.1)]


def trophy(new):
    """Captured arms on a pole."""
    spears = new(); d = ImageDraw.Draw(spears)
    for s_ in (-1, 1):
        for k in (18, 28, 38):
            d.line(scaled([(48 - s_ * k * 0.7, 66), (48 + s_ * k, 9)]), fill=255, width=8)
            d.polygon(scaled([(48 + s_ * k - 2.4, 11), (48 + s_ * (k + 2.6), 1), (48 + s_ * k + 2.6, 11)]), fill=255)
    shields = new(); d = ImageDraw.Draw(shields)
    for x, y in ((25, 42), (71, 42)):
        d.ellipse([*scaled([(x - 12, y - 14)])[0], *scaled([(x + 12, y + 14)])[0]], fill=255)
    boss = new(); d = ImageDraw.Draw(boss)
    for x, y in ((25, 42), (71, 42)):
        d.ellipse([*scaled([(x - 4, y - 4)])[0], *scaled([(x + 4, y + 4)])[0]], fill=255)
    plate = new(); d = ImageDraw.Draw(plate)
    d.polygon(scaled([(36, 24), (43, 21), (48, 26), (53, 21), (60, 24), (58, 42), (61, 50), (35, 50), (38, 42)]), fill=255)
    for i in range(6):
        d.polygon(scaled([(35.5 + i * 4.3, 50), (39 + i * 4.3, 50), (38.6 + i * 4.3, 60), (36 + i * 4.3, 60)]), fill=255)
    helm = new(); d = ImageDraw.Draw(helm)
    d.pieslice([*scaled([(41, 6)])[0], *scaled([(55, 26)])[0]], 180, 360, fill=255)
    d.arc([*scaled([(37, 1)])[0], *scaled([(59, 23)])[0]], 195, 345, fill=255, width=18)
    return [(spears, 0.5), (shields, 0.75), (plate, 0.95), (boss, 1.1), (helm, 1.1)]


def wreath(new):
    leaves = new(); d = ImageDraw.Draw(leaves)
    for s_ in (-1, 1):
        for i in range(15):
            a = math.radians(-78 + i * 11.2)
            x, y = 48 + s_ * 29 * math.cos(a), 36 + 27 * math.sin(a)
            for lean in (-0.55, 0.55):
                b_ = a - math.pi / 2 + lean
                dx, dy = s_ * math.cos(b_) * 8.5, math.sin(b_) * 8.5
                nx, ny = -dy * 0.24, dx * 0.24
                d.polygon(scaled([(x, y), (x + dx * 0.5 + nx, y + dy * 0.5 + ny), (x + dx, y + dy), (x + dx * 0.5 - nx, y + dy * 0.5 - ny)]), fill=255)
    ribbon = new(); d = ImageDraw.Draw(ribbon)
    d.line(scaled([(48, 62), (36, 69), (28, 66)]), fill=255, width=14, joint="curve")
    d.line(scaled([(48, 62), (60, 69), (68, 66)]), fill=255, width=14, joint="curve")
    chair = new(); d = ImageDraw.Draw(chair) # The chair, empty
    d.rectangle([*scaled([(37, 34)])[0], *scaled([(59, 38)])[0]], fill=255)
    d.line(scaled([(39, 38), (57, 53)]), fill=255, width=15)
    d.line(scaled([(57, 38), (39, 53)]), fill=255, width=15)
    d.rectangle([*scaled([(37, 20)])[0], *scaled([(40, 35)])[0]], fill=255)
    d.rectangle([*scaled([(56, 20)])[0], *scaled([(59, 35)])[0]], fill=255)
    d.rectangle([*scaled([(35, 18)])[0], *scaled([(61, 23)])[0]], fill=255)
    return [(leaves, 0.9), (ribbon, 0.7), (chair, 1.05)]


# --- Leaves

def leaf(at, way, up, long, wide):
    way, up = way / np.linalg.norm(way), up / np.linalg.norm(up)
    side = np.cross(way, up)
    side /= np.linalg.norm(side) + 1e-9
    lift = np.cross(side, way)
    return np.array([at, at + way * long * 0.45 + side * wide - lift * wide * 0.4, at + way * long * 0.5 + lift * wide * 0.5, at + way * long * 0.45 - side * wide - lift * wide * 0.4, at + way * long]), \
        np.array([[0, 1, 2], [0, 2, 3], [1, 4, 2], [2, 4, 3]])


def many(leaves):
    points, faces, n = [], [], 0
    for p, f in leaves:
        points.append(p); faces.append(f + n); n += len(p)
    return np.concatenate(points), np.concatenate(faces)


def garland(name, wide, sag, count, thick):
    """A swag of laurel. It hangs from [-wide / 2, 0] and [wide / 2, 0]."""
    at = lambda t: np.array([(t - 0.5) * wide, -sag * 4 * t * (1 - t), 0])
    leaves, gilt = [], []
    for i in range(count):
        t = dice.uniform(0, 1)
        body = thick * (0.55 + 0.45 * math.sin(math.pi * t))
        a = dice.uniform(0, math.tau)
        around = np.array([0.0, math.cos(a), math.sin(a)])
        along = (at(min(t + 0.01, 1)) - at(max(t - 0.01, 0))) * (1 if t < 0.5 else -1)
        along /= np.linalg.norm(along)
        (gilt if dice.random() < 0.12 else leaves).append(leaf(at(t) + around * body * 0.5, along * 0.9 + around * dice.uniform(0.35, 0.9), around, dice.uniform(0.09, 0.13), dice.uniform(0.016, 0.022)))
    for end in (0.0, 1.0): # A bunch hangs at each end
        for i in range(26):
            a = dice.uniform(0, math.tau)
            y = -dice.uniform(0, 0.24)
            out = np.array([math.cos(a), 0, math.sin(a)])
            leaves.append(leaf(at(end) + out * 0.02 + [0, y, 0], out * 0.55 + [0, -0.9, 0], out, 0.11, 0.019))
    rope = trimesh.util.concatenate([trimesh.creation.cylinder(radius=thick * 0.3, sections=6, segment=[at(i / 12), at((i + 1) / 12)]) for i in range(12)])
    p, f = many(leaves); q, g = many(gilt)
    shade = np.repeat(dice.uniform(0.6, 1.15, len(leaves)), 5)
    save(name, [(p, f, (0.115, 0.185, 0.06), 0, 0.75, None, np.clip(shade, 0, 1)), (q, g, (0.60, 0.42, 0.16), 0.85, 0.38, None, None), (rope.vertices, rope.faces, (0.09, 0.12, 0.05), 0, 1, None, None)])


def crown():
    """The coronet: two sprays of gilded laurel on a thin band, open at the front."""
    leaves = []
    for s_ in (-1, 1):
        for i in range(17):
            a = math.pi - i / 16 * (math.pi - 0.16)
            here = lambda b_: np.array([s_ * math.sin(b_) * 0.088, 0.018 + 0.012 * math.cos(b_ * 0.5), math.cos(b_) * 0.104])
            along = here(a - 0.05) - here(a)
            along /= np.linalg.norm(along)
            out = here(a) * [1, 0, 1]
            out /= np.linalg.norm(out)
            for lift in (0.75, 0.1, -0.55):
                leaves.append(leaf(here(a), along + [0, lift, 0] + out * 0.22, out, 0.047 - 0.008 * abs(lift), 0.0085))
    p, f = many(leaves)
    band = trimesh.util.concatenate([trimesh.creation.cylinder(radius=0.0035, sections=6, segment=[[math.sin(a) * 0.088, 0.018, math.cos(a) * 0.104], [math.sin(a + 0.21) * 0.088, 0.018, math.cos(a + 0.21) * 0.104]]) for a in np.arange(0.16, math.tau - 0.2, 0.2)])
    save("crown", [(p, f, (0.86, 0.60, 0.20), 0.92, 0.28, None, None), (band.vertices, band.faces, (0.70, 0.47, 0.15), 0.92, 0.35, None, None)])


def reeds():
    leaves = []
    for i in range(46):
        x, z = dice.normal(0, 0.26), dice.normal(0, 0.10)
        tall = dice.uniform(0.5, 1.15)
        lean = np.array([dice.normal(0, 0.12), 1, dice.normal(0, 0.10)])
        leaves.append(leaf(np.array([x, 0, z]), lean, np.array([dice.normal(), 0.0, dice.normal()]), tall, 0.012))
    p, f = many(leaves)
    heads = trimesh.util.concatenate([trimesh.creation.cylinder(radius=0.013, sections=6, segment=[[x, h, z], [x + 0.004, h + 0.12, z]]) for x, z, h in zip(dice.normal(0, 0.24, 9), dice.normal(0, 0.09, 9), dice.uniform(0.75, 1.1, 9))])
    stems = trimesh.util.concatenate([trimesh.creation.cylinder(radius=0.004, sections=4, segment=[[c[0], 0, c[2]], [c[0], c[1], c[2]]]) for c in (part.centroid for part in heads.split())])
    save("reeds", [(p, f, (0.16, 0.19, 0.085), 0, 0.9, None, np.tile([0.45, 0.8, 0.9, 0.8, 1.0], len(leaves))), (heads.vertices, heads.faces, (0.13, 0.07, 0.035), 0, 1, None, None), (stems.vertices, stems.faces, (0.15, 0.17, 0.08), 0, 1, None, None)])


# --- The boat: 3 m of lapped planks. The bow is at -Z and the waterline at y = 0.

def boat():
    stations, strakes = 25, 6
    length = 3.0
    wood, dark = [], []

    def half(t, k):
        """A point on the hull: t from stern 0 to bow 1, k from keel 0 to rail 1."""
        full = max(0.0, math.sin(math.pi * min(0.985, 0.13 + 0.87 * t)) ** 0.62) if t > 0.42 else 0.90 + 0.10 * math.sin(t / 0.42 * math.pi / 2)
        beam = 0.60 * full * (0.42 + 0.58 * min(k * 1.25, 1) ** 0.6) * (0 if t >= 0.999 else 1)
        rail = 0.30 + 0.20 * max(0, t - 0.55) ** 1.5 * 3.2 + 0.05 * (1 - t) ** 3
        keel = -0.14 + 0.30 * max(0, (t - 0.72) / 0.28) ** 2.2
        z = length / 2 - t * length
        return beam * math.sin(min(k + 0.10, 1.0) * math.pi / 2) ** 0.8, keel + (rail - keel) * k ** 1.25, z

    for s_ in (-1, 1):
        for n in range(strakes):
            lo, hi = n / strakes, min(1, (n + 1.18) / strakes)
            for shell, inset in ((wood, 0.0), (dark, 0.022)):
                pts = []
                for i in range(stations):
                    t = i / (stations - 1)
                    for k, out in ((lo, 0.014 * (1 - inset * 45)), (hi, 0.0)):
                        x, y, z = half(t, k)
                        pts.append([s_ * max(x + out - inset, 0.004), y + inset * 0.3, z])
                shell.append((np.array(pts), grid(stations, 2)))
        rail = [np.array(half(i / (stations - 1), 1.0)) * [s_, 1, 1] for i in range(stations)]
        for a, c in zip(rail, rail[1:]):
            m = trimesh.creation.box(extents=[0.05, 0.035, np.linalg.norm(c - a) + 0.01])
            way = (c - a) / np.linalg.norm(c - a)
            side = np.cross([0, 1, 0], way); side /= np.linalg.norm(side)
            turn = np.eye(4); turn[:3, 0], turn[:3, 1], turn[:3, 2], turn[:3, 3] = side, np.cross(way, side), way, (a + c) / 2
            m.apply_transform(turn)
            dark.append((m.vertices, m.faces))

    def slab(w, h, d, x, y, z):
        m = trimesh.creation.box(extents=[w, h, d]); m.apply_translation([x, y + h / 2, z])
        return m.vertices, m.faces

    stern = [half(0, k / 8) for k in range(9)] # The flat stern
    pts = [[x, y, z] for x, y, z in stern] + [[-x, y, z] for x, y, z in stern]
    wood.append((np.array(pts), np.array([[i, i + 1, i + 9] for i in range(8)] + [[i + 1, i + 10, i + 9] for i in range(8)])))
    for z, w in ((0.85, 1.06), (-0.05, 1.10), (-0.80, 0.80)): # Thwarts
        dark.append(slab(w, 0.035, 0.24, 0, 0.13, z))
    for i in range(6):
        w = 0.62 if i < 4 else 0.46
        wood.append(slab(w, 0.02, 0.36, 0, -0.085, 1.15 - i * 0.40))
    for z in (0.4, -0.45): # Ribs
        for s_ in (-1, 1):
            t = (length / 2 - z) / length
            line = [np.array(half(t, k)) * [s_ * 0.95, 1, 1] for k in np.linspace(0, 1, 7)]
            m = trimesh.util.concatenate([trimesh.creation.cylinder(radius=0.016, sections=6, segment=[a, c]) for a, c in zip(line, line[1:])])
            dark.append((m.vertices, m.faces))
    m = trimesh.creation.cylinder(radius=0.035, sections=8, segment=[[0, 0.1, -1.44], [0, 0.72, -1.56]]) # Stem post
    dark.append((m.vertices, m.faces))

    def flat(parts):
        p, f = many(parts)
        return p[f].reshape(-1, 3), np.arange(len(f) * 3).reshape(-1, 3)
    p, f = flat(wood); q, g = flat(dark)
    grain = lambda v: np.clip(0.8 + 0.25 * np.sin(v[:, 1] * 60 + np.sin(v[:, 2] * 7) * 1.5), 0.5, 1)
    save("boat", [(p, f, (0.205, 0.120, 0.062), 0, 0.72, None, grain(p)), (q, g, (0.115, 0.064, 0.034), 0, 0.78, None, grain(q))])


MADE = {
    "scarf_standing": lambda: scarf("standing", MODELS / "rome_standing/rome_standing.glb", 1.46, 0.86, 1.25, 0.20, 0.50),
    "scarf_orator": lambda: scarf("orator", MODELS / "rome_orator/rome_orator.glb", 1.44, 0.88, -1.25, 0.20, 0.48),
    "scarf_seated": lambda: scarf("seated", MODELS / "rome_seated/rome_seated.glb", 1.10, 0.62, 1.25, 0.18, 0.42),
    "scarf_bust": lambda: scarf("bust", MODELS / "marble_bust_01/marble_bust_01.gltf", 0.20, 0.09, 1.25, 0.10, 0.20),
    "relief_elephant": lambda: relief("elephant", elephant), "relief_galley": lambda: relief("galley", galley),
    "relief_trophy": lambda: relief("trophy", trophy), "relief_wreath": lambda: relief("wreath", wreath),
    "garland": lambda: garland("garland", 2.6, 0.42, 330, 0.07), "garland_long": lambda: garland("garland_long", 5.6, 0.42, 560, 0.07),
    "crown": crown, "reeds": reeds, "boat": boat,
}
for made in sys.argv[1:] or MADE:
    MADE[made]()
