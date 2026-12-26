#!/usr/bin/env python3
"""Makes plainer copies of B11's people for its crowds, pairs of them as one model, and the open book.

  tools/finale/b11_things.py    art/models/finale_rock/b11_things.glb, one node for each thing

Run it after tools/finale/figures.py has made any of the people. The points' red is how open they are.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from figures import shade
from rock import ROOT, write

ALONE = ["reach", "curled", "thrown", "weeping", "limp", "spread", "leads", "follows"]
# Two people, and where the second is from the first: he holds her, and she is pulled along by the hand.
PAIRS = {"embrace": ("holds", "held", (0.0, -0.34, 0.08)), "parted": ("leads", "follows", (-0.42, -0.28, -1.9))}
NEAR, FAR = 1650, 400 # Triangles for each person.
PARTS = []


def person(name):
    data = (ROOT / f"art/models/finale_figures/b11_{name}.glb").read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    head, blob = json.loads(data[20:20 + size]), data[28 + size:]
    made = head["meshes"][0]["primitives"][0]

    def read(id_, wide):
        entry = head["accessors"][id_]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[entry["componentType"]]
        return np.frombuffer(blob, kind, entry["count"] * wide, head["bufferViews"][entry["bufferView"]]["byteOffset"]).reshape(-1, wide)

    tone = read(made["attributes"]["COLOR_0"], 4)[:, 0]
    return (read(made["attributes"]["POSITION"], 3).astype(float), read(made["indices"], 1).reshape(-1, 3).astype(int),
            tone / (np.iinfo(tone.dtype).max if tone.dtype.kind == "u" else 1.0))


def keep(name, v, f, tone, faces=None, extra=None):
    normals = None
    if faces and len(f) > faces:
        import fast_simplification
        for hard in range(2, 9): # The gentlest that gets there.
            thin, tris = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_reduction=1 - faces / len(f), agg=hard)
            if len(tris) < faces * 1.15:
                break
        was = cKDTree(v).query(thin)[1]
        # The light still falls as on the fine one, so that cloth stays round.
        normals = np.asarray(trimesh.Trimesh(v, f, process=False).vertex_normals)[was]
        tone = tone[was]
        v, f = thin, tris
    mesh = trimesh.Trimesh(v, f, process=False)
    normals = mesh.vertex_normals if normals is None else normals
    color = np.ones((len(v), 4))
    color[:, :3] = tone[:, None]
    v, normals, f = np.asarray(mesh.vertices), np.asarray(normals), np.asarray(mesh.faces)
    for ev, ef in extra or []:
        ribbon = trimesh.Trimesh(ev, ef, process=False)
        f = np.concatenate([f, ef + len(v)])
        v, normals = np.concatenate([v, ev]), np.concatenate([normals, ribbon.vertex_normals])
        color = np.concatenate([color, np.full((len(ev), 4), 0.85)])
        color[:, 3] = 1
    PARTS.append((name, v, normals, color, f))


def undress(v, f, tone):
    """Takes off the drawn-out cloth, which goes to pieces when it is made plainer, and most of the locks of hair.
    Gives what is left, and a plainer cloth for the same place."""
    groups = trimesh.graph.connected_component_labels(trimesh.Trimesh(v, f, process=False).edges, node_count=len(v))
    sizes = {g: np.flatnonzero(groups == g) for g in np.unique(groups)}
    body = max(sizes, key=lambda g: len(sizes[g]))
    area = np.bincount(groups[f[:, 0]], trimesh.Trimesh(v, f, process=False).area_faces, minlength=groups.max() + 1)
    extra, gone, locks = [], np.zeros(len(v), bool), 0
    for g, ids in sizes.items():
        if g == body:
            continue
        if area[g] < 0.004: # Shreds and eyes. They can't be made plainer, and take the triangles of the rest.
            gone[ids] = True
            continue
        low, high = v[ids].min(0), v[ids].max(0)
        long, wide = high[2] - low[2], high[0] - low[0]
        if long > 1.2 and wide > 0.2 and len(ids) < 600: # More points than that are a body, or a cloak.
            gone[ids] = True
            rows = []
            for t in np.linspace(0, 1, 14):
                z = high[2] - 0.02 - t * (long - 0.12)
                near = ids[np.abs(v[ids, 2] - z) < 0.12]
                near = near if len(near) > 2 else ids[np.argsort(np.abs(v[ids, 2] - z))[:3]]
                a, b, y = v[near, 0].min(), v[near, 0].max(), v[near, 1].mean()
                rows.append([(a + b) / 2, min(b - a, 0.42) * (0.35 + 0.65 * min(t * 3, 1)) * (1 - 0.5 * t), y, z])
            rows = np.array(rows)
            for _ in range(3):
                rows[1:-1] = (rows[:-2] + rows[1:-1] * 2 + rows[2:]) / 4
            t = np.linspace(0, 1, len(rows))
            across = [np.column_stack([rows[:, 0] + (s - 0.5) * rows[:, 1], rows[:, 2] + 0.05 * np.sin(s * 6 + t * 5), rows[:, 3] - 0.16 * (i % 2) * t]) for i, s in enumerate(np.linspace(0, 1, 5))]
            ribbon = sheet(np.array(across))
            extra.append((np.asarray(ribbon.vertices), np.asarray(ribbon.faces)))
        elif 0.25 < long and wide < 0.35 and len(ids) < 200:
            locks += 1
            gone[ids] = locks % 3 > 0
    stay = ~gone[f].any(1)
    used, back = np.unique(f[stay], return_inverse=True)
    return v[used], back.reshape(-1, 3), tone[used], extra


def people():
    ready = {}
    for name in ALONE + ["holds", "held"]:
        v, f, tone = person(name)
        v = v - [0, (v[:, 1].min() + v[:, 1].max()) / 2, 0.0]
        ready[name] = v, f, tone
        if name in ALONE:
            bare_v, bare_f, bare_tone, extra = undress(v, f, tone)
            if name in ("curled", "limp"): # Bare, or there is more cloth than people.
                extra = None
            keep(name + "_near", bare_v, bare_f, bare_tone, NEAR, extra)
            keep(name + "_far", bare_v, bare_f, bare_tone, FAR, extra)
    for name, (first, second, off) in PAIRS.items():
        a, b = ready[first], ready[second]
        v = np.concatenate([a[0], b[0] + off])
        f = np.concatenate([a[1], b[1] + len(a[0])])
        tone = np.concatenate([a[2], b[2]])
        keep(name, v, f, tone)
        bare_v, bare_f, bare_tone, extra = undress(v, f, tone)
        keep(name + "_near", bare_v, bare_f, bare_tone, NEAR * 2, extra)
        keep(name + "_far", bare_v, bare_f, bare_tone, FAR * 2, extra)


def sheet(rows):
    m, n = rows.shape[:2]
    ids = np.arange(m * n).reshape(m, n)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    return trimesh.Trimesh(rows.reshape(-1, 3), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]), process=False)


def book():
    """It lies open on its back. The spine is along Z, and the pages rise from it and fall to the edges."""
    long, wide = 0.44, 0.30
    s, z = np.linspace(0, 1, 15), np.linspace(-long / 2, long / 2, 9)
    page = lambda lift, side, w=wide: np.stack([np.stack([side * s * w, 0.018 + lift * np.sin(np.pi * np.clip(s * 0.93 + 0.07, 0, 1)) ** 0.7 * (1 - 0.45 * s), np.full_like(s, k)], -1) for k in z])
    pieces = []
    for side in (-1, 1):
        for i in range(6): # The block, as a few leaves that have come apart at the edge.
            leaf = page(0.018 + 0.0095 * i, side, wide * (1 - 0.006 * i))
            leaf[:, :, 1] += 0.004 * np.sin(s * 5 + i)[None] * s
            pieces.append(sheet(leaf if side > 0 else leaf[:, ::-1]))
        board = trimesh.creation.box((wide + 0.02, 0.014, long + 0.03))
        board.vertices += [side * (wide + 0.02) / 2 + side * 0.012, 0.007, 0]
        pieces.append(board)
    back = trimesh.creation.box((0.04, 0.012, long + 0.03))
    back.vertices += [0, 0.006, 0]
    pieces.append(back)
    mesh = trimesh.util.concatenate(pieces)
    keep("book", np.asarray(mesh.vertices), np.asarray(mesh.faces), np.clip(shade(mesh, [mesh])[:, 0] * 1.1, 0.25, 1))
    leaf = page(0.0, 1, wide * 0.97)
    leaf[:, :, 1] = 0.012 * np.sin(np.pi * s)[None]
    one = sheet(leaf)
    keep("leaf", np.asarray(one.vertices), np.asarray(one.faces), np.ones(len(one.vertices)))


if __name__ == "__main__":
    people()
    book()
    size = write("b11_things", PARTS)
    print([(p[0], len(p[4])) for p in PARTS], size // 1024, "KB")
