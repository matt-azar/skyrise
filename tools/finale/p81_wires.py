#!/usr/bin/env python3
"""Sews the lids of the people on 81 (tools/finale/figures/p81.py) with wire, and makes the hand that closes.

  tools/finale/p81_wires.py    into art/models/finale_figures/<name>_wire.glb, p81_palm_open.glb and p81_palm_shut.glb

The wires fit the figures of the same name. The two palms have the same points in the same order, so that
the game can bend one into the other. p81_reaches loses its own right hand. Run it after figures.py.
"""
import sys
import zlib
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
import figure_file
import figures
from body import Body, _WEIGHTS, triangles

FIGURES = figures.figures()


def posed(name, **more):
    """The same body as figures.carve() makes, with the same face."""
    how = FIGURES[name]
    who = how.get("seed", zlib.crc32(name.encode()) % 100000)
    body = Body(seed=who, **how["body"])
    face = how.get("face", str(figures.suits(how, np.random.default_rng(who + 1))))
    points = body.pose({"face": face, **how["pose"], **more})
    ids = np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")])
    low = points[np.unique(ids), 1].min()
    points[:, 1] -= low
    for joint in body.at.values():
        joint[1] -= low
    return body, points


def rod(path, r, sides=5):
    """A thin bar along a path."""
    path = np.array(path, float)
    ways = np.gradient(path, axis=0)
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    points, faces = [], []
    up = np.array([0.3, 0.2, 1.0])
    for p, w in zip(path, ways):
        a = np.cross(w, up)
        a /= np.linalg.norm(a)
        b = np.cross(w, a)
        turns = np.arange(sides) * 2 * np.pi / sides
        points.append(p + r * (np.cos(turns)[:, None] * a + np.sin(turns)[:, None] * b))
    for i in range(len(path) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            faces += [[i * sides + k, i * sides + n, (i + 1) * sides + n], [i * sides + k, (i + 1) * sides + n, (i + 1) * sides + k]]
    return trimesh.Trimesh(np.concatenate(points), faces, process=False)


def through(corners, x, y):
    """The depths at which a line along z passes through triangles."""
    a, b, c = corners[:, 0], corners[:, 1], corners[:, 2]
    whole = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])
    whole[np.abs(whole) < 1e-12] = np.inf
    u = ((x - a[:, 0]) * (c[:, 1] - a[:, 1]) - (y - a[:, 1]) * (c[:, 0] - a[:, 0])) / whole
    w = ((b[:, 0] - a[:, 0]) * (y - a[:, 1]) - (b[:, 1] - a[:, 1]) * (x - a[:, 0])) / whole
    on = (u >= 0) & (w >= 0) & (u + w <= 1) & np.isfinite(whole)
    return (a[:, 2] + u * (b[:, 2] - a[:, 2]) + w * (c[:, 2] - a[:, 2]))[on]


def sew(name):
    body, points = posed(name)
    turn = body.turned["head"]
    skin = trimesh.Trimesh(points, triangles("body"), process=False)
    skin.remove_unreferenced_vertices()
    middle = body.at["eye.L"] / 2 + body.at["eye.R"] / 2
    local = (skin.vertices - middle) @ turn
    face = trimesh.Trimesh(local, skin.faces, process=False)
    keep = (np.abs(local[skin.faces]).max(1) < [0.07, 0.04, 0.06]).all(1)
    face.update_faces(keep)
    face.remove_unreferenced_vertices()
    for _ in range(2):
        face = face.subdivide()
    v = face.vertices
    # The figure itself, whose lids are thicker and more finely cut than the body's.
    points, _, faces, _ = figure_file.read(name)
    points = (points - middle) @ turn
    lids = points[faces[(np.abs(points[faces]).max(1) < [0.07, 0.05, 0.08]).all(1)]]
    pieces = []
    for mark in ("eye.L", "eye.R"):
        eye = (body.at[mark] - middle) @ turn
        # Where the closed lids meet: the line of the lower lid's edge, a little below the middle of the eye.
        def on_face(x, y):
            d = np.hypot(v[:, 0] - x, v[:, 1] - y)
            z = v[d < 0.0032][:, 2].max() if (d < 0.0032).any() else v[d.argmin(), 2]
            # Rays from in front, which meet neither the hood nor the back of the head that near to the skin.
            hit = np.concatenate([through(lids, x + a, y + b) for a, b in ((0, 0), (0.0015, 0), (-0.0015, 0), (0, 0.0015), (0, -0.0015))])
            hit = hit[np.abs(hit - z) < 0.011]
            return np.array([x, y, hit.max() if len(hit) else z])
        own = np.random.default_rng(abs(hash_(name + mark)) % 1000)
        along = np.linspace(-0.0125, 0.0125, 7)
        seam = [on_face(eye[0] + x, eye[1] - 0.0052 + 0.0022 * (x / 0.0125) ** 2) for x in along]
        for i, s in enumerate(seam):
            tall = 0.0062 + own.uniform(-0.001, 0.0014)
            lean = own.uniform(-0.0015, 0.0015)
            top, low = on_face(s[0] + lean, s[1] + tall), on_face(s[0] - lean, s[1] - tall * 0.8)
            out = np.array([0, 0, 1.0])
            pieces.append(rod([top - out * 0.002, top + out * 0.0010, s + out * 0.0022, low + out * 0.0010, low - out * 0.002], 0.00085))
            if i + 1 < len(seam): # The wire runs on to the next stitch.
                after = on_face(seam[i + 1][0], seam[i + 1][1] + 0.006)
                pieces.append(rod([low + out * 0.0008, (low + after) / 2 + out * 0.0026, after + out * 0.0008], 0.0006))
        end = seam[-1] if mark == "eye.L" else seam[0]
        side = 1 if mark == "eye.L" else -1
        pieces.append(rod([end + [0, 0.002, 0.001], end + [side * 0.004, 0.001, 0.004], end + [side * 0.007, -0.004, 0.003], end + [side * 0.006, -0.008, 0.005]], 0.0008)) # A loose end.
    wire = trimesh.util.concatenate(pieces)
    wire.vertices = wire.vertices @ turn.T + middle
    figures.write(name + "_wire", wire, np.ones(len(wire.vertices)))
    return middle, turn


def hash_(text):
    return sum((i + 1) * ord(c) for i, c in enumerate(text))


def palms():
    hand = np.zeros(len(Body().rest))
    for bone, rows in _WEIGHTS.items():
        if bone.endswith(".R") and bone.startswith(("wrist", "finger", "metacarpal", "lowerarm02")):
            for i, w in rows:
                hand[int(i)] += w
    ids = triangles("body")
    ids = ids[(hand[ids] > 0.55).all(1)]
    used = np.unique(ids)
    shapes = {}
    for word, curl in (("open", 0.12), ("shut", 0.85)):
        body, points = posed("p81_reaches", curl_r=curl)
        mesh = trimesh.Trimesh(points[used], np.searchsorted(used, ids), process=False)
        mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=False)
        around = mesh.copy()
        trimesh.smoothing.filter_taubin(mesh, iterations=6)
        mesh = trimesh.Trimesh(mesh.vertices, mesh.faces, process=False)
        figures.write("p81_palm_" + word, mesh, figures.shade(mesh, [around]))
        shapes[word] = mesh, body
    # The figure itself, without that hand.
    v, _, f, tone = figure_file.read("p81_reaches")
    body = shapes["open"][1]
    wrist, way = body.at["wrist.R"], body.at["finger3-1.R"] - body.at["wrist.R"]
    way /= np.linalg.norm(way)
    off = v - wrist
    gone = ((off @ way) > -0.035) & (np.linalg.norm(off, axis=1) < 0.26) & (cKDTree(shapes["open"][0].vertices).query(v)[0] < 0.012)
    f = f[~gone[f].any(1)]
    mesh = trimesh.Trimesh(v, f, process=False)
    figures.write("p81_reaches", mesh, tone)
    middle = shapes["open"][0].vertices.mean(0)
    print("hand at", middle.round(3).tolist())


def bearer():
    """The great hand: palm up, the fingers toward +Z and a little closed, with the middle of the palm at 0."""
    hand = np.zeros(len(Body().rest))
    for bone, rows in _WEIGHTS.items():
        if bone.endswith(".R") and bone.startswith(("wrist", "finger", "metacarpal", "lowerarm")):
            for i, w in rows:
                hand[int(i)] += w
    body = Body(muscle=0.3)
    points = body.pose({"arm_r": ((-0.3, -0.5, 1), (0, -0.05, 1)), "hand_r": (0, 0.12, 1), "curl_r": 0.27})
    ids = triangles("body")
    ids = ids[(hand[ids] > 0.6).all(1)]
    mesh = trimesh.Trimesh(points, ids, process=False)
    mesh.remove_unreferenced_vertices()
    for _ in range(1):
        mesh = trimesh.Trimesh(*trimesh.remesh.subdivide(mesh.vertices, mesh.faces), process=False)
    trimesh.smoothing.filter_taubin(mesh, iterations=8)
    long = body.at["finger3-1.R"] - body.at["wrist.R"]
    side = body.at["finger2-1.R"] - body.at["finger5-1.R"]
    z = long / np.linalg.norm(long)
    y = np.cross(z, side)
    y /= np.linalg.norm(y)
    curled = body.at["finger3-3.R"] - body.at["finger3-1.R"]
    if curled @ y < 0: # Fingers bend toward the palm.
        y = -y
    x = np.cross(y, z)
    middle = body.at["wrist.R"] * 0.35 + body.at["finger3-1.R"] * 0.65
    v = (mesh.vertices - middle) @ np.column_stack([x, y, z])
    near = np.hypot(v[:, 0], v[:, 2]) < 0.012
    v[:, 1] -= v[near, 1].max()
    mesh = trimesh.Trimesh(v, mesh.faces, process=False)
    figures.write("p81_hand", mesh, figures.shade(mesh, [mesh]))
    figures.look("p81_hand", mesh, np.ones(len(v)))
    print("great hand", len(mesh.faces), mesh.bounds.round(2).tolist())


if __name__ == "__main__":
    heads = {}
    for name in FIGURES:
        if name.startswith("p81_") and not name.endswith(("_far", "_seeing", "_hand", "_aglaurus")):
            middle, turn = sew(name)
            heads[name] = middle.round(3).tolist()
    print(heads)
    palms()
    bearer()
