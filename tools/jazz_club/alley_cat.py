#!/usr/bin/env python3
"""Makes the alley's cat, art/models/jazz_alley_cat: one skin over a skeleton, standing, nose toward +Z.

  tools/jazz_club/alley_cat.py            Writes the model
  tools/jazz_club/alley_cat.py look FILE  Draws a few of its poses, to check it without the game

game/props/jazz_club/alley/cat_body.gd poses it. The poses drawn here follow the same rules.
Needs numpy, scipy, trimesh and fast-simplification.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh

OUT = Path(__file__).resolve().parents[2] / "art/models/jazz_alley_cat/jazz_alley_cat.glb"

# Bones: name, parent, joint.
BONES = [
    ("pelvis", -1, (0, 0.215, -0.13)), ("spine", 0, (0, 0.222, -0.03)), ("chest", 1, (0, 0.216, 0.065)), ("neck", 2, (0, 0.236, 0.135)), ("head", 3, (0, 0.288, 0.178)),
    ("tail1", 0, (0, 0.226, -0.185)), ("tail2", 5, (0, 0.222, -0.235)), ("tail3", 6, (0, 0.214, -0.285)), ("tail4", 7, (0, 0.206, -0.335)), ("tail5", 8, (0, 0.2, -0.385)),
]
for side, x in (("l", 0.036), ("r", -0.036)):
    n = len(BONES)
    BONES += [("arm_" + side, 2, (x, 0.185, 0.102)), ("wrist_" + side, n, (x, 0.108, 0.082)), ("paw_" + side, n + 1, (x, 0.024, 0.092))]
    n = len(BONES)
    BONES += [("thigh_" + side, 0, (x, 0.195, -0.13)), ("shin_" + side, n, (x, 0.118, -0.095)), ("hock_" + side, n + 1, (x, 0.072, -0.168)), ("foot_" + side, n + 2, (x, 0.02, -0.15))]
AT = np.array([b[2] for b in BONES], float)
NAMES = [b[0] for b in BONES]
PARENT = [b[1] for b in BONES]

# Flesh: bone, from, to, radius, radius, and how much narrower it is from side to side.
S = []


def flesh(bone, a, c, r, r2, slim=1.0):
    S.append((NAMES.index(bone), np.array(a, float), np.array(c, float), r, r2, slim))


flesh("pelvis", (0, 0.2, -0.155), (0, 0.202, -0.09), 0.05, 0.058, 0.92)
flesh("spine", (0, 0.199, -0.075), (0, 0.197, 0.02), 0.057, 0.06, 0.9)
flesh("chest", (0, 0.193, 0.035), (0, 0.198, 0.1), 0.062, 0.054, 0.84)
flesh("chest", (0, 0.178, 0.095), (0, 0.205, 0.128), 0.043, 0.04, 0.95)
flesh("neck", (0, 0.222, 0.115), (0, 0.268, 0.158), 0.042, 0.036)
H = np.array([0, 0.288, 0.192])


def on_head(x, y, z):
    return tuple(H + np.array([x, y, z]))


flesh("head", on_head(-0.01, 0.002, -0.002), on_head(0.01, 0.002, -0.002), 0.0385, 0.0385)
flesh("head", on_head(0, -0.008, 0.018), on_head(0, -0.012, 0.024), 0.031, 0.029)
for s in (-1, 1):
    flesh("head", on_head(s * 0.0125, -0.015, 0.036), on_head(s * 0.0085, -0.0155, 0.043), 0.0125, 0.0105) # Whisker pads
    flesh("head", on_head(s * 0.022, -0.01, 0.012), on_head(s * 0.026, -0.012, 0.004), 0.0215, 0.019) # Cheeks
    for k in range(7): # Ears: thin blades that lean out.
        t = k / 6
        root = np.array(on_head(s * (0.0115 + 0.029 * t), 0.031 - 0.014 * t, -0.004 - 0.006 * abs(t - 0.5)))
        tip = np.array(on_head(s * 0.0335, 0.069, -0.004))
        flesh("head", root, root + (tip - root) * (1.0 - 0.25 * abs(t - 0.5)), 0.0025, -0.0065)
flesh("head", on_head(0, -0.012, 0.045), on_head(0, -0.0115, 0.0475), 0.0075, 0.006) # Nose
flesh("head", on_head(0, -0.028, 0.03), on_head(0, -0.0265, 0.038), 0.0105, 0.009) # Chin
for i in range(5):
    a = AT[5 + i]
    c = AT[6 + i] if i < 4 else AT[9] + (0, -0.004, -0.05)
    flesh(f"tail{i + 1}", a, c, (0.0165, 0.0145, 0.0138, 0.0134, 0.0128)[i], (0.0145, 0.0138, 0.0134, 0.0128, 0.008)[i])
for side, x in (("l", 0.036), ("r", -0.036)):
    g = 1 if x > 0 else -1
    flesh("arm_" + side, (x * 0.8, 0.19, 0.098), (x, 0.115, 0.082), 0.036, 0.0185, 0.8)
    flesh("wrist_" + side, (x, 0.112, 0.082), (x, 0.03, 0.09), 0.0175, 0.0118)
    flesh("paw_" + side, (x, 0.0145, 0.092), (x + g * 0.001, 0.012, 0.108), 0.0142, 0.0132)
    for t in (-1, 1):
        flesh("paw_" + side, (x + t * 0.0062, 0.0095, 0.112), (x + t * 0.0066, 0.0088, 0.1175), 0.0082, 0.0075)
    flesh("thigh_" + side, (x * 0.85, 0.19, -0.135), (x * 1.05, 0.124, -0.1), 0.05, 0.029, 0.72)
    flesh("shin_" + side, (x, 0.12, -0.097), (x, 0.074, -0.162), 0.026, 0.0125, 0.85)
    flesh("hock_" + side, (x, 0.074, -0.167), (x, 0.024, -0.152), 0.0122, 0.0112)
    flesh("foot_" + side, (x, 0.0135, -0.15), (x, 0.0118, -0.128), 0.0135, 0.0132)
    for t in (-1, 1):
        flesh("foot_" + side, (x + t * 0.006, 0.0092, -0.124), (x + t * 0.0064, 0.0086, -0.1185), 0.008, 0.0073)


def gap(p, s):
    """How far points are outside one piece of flesh."""
    _, a, c, r, r2, slim = s
    q, a, c = p.copy(), a.copy(), c.copy()
    q[:, 0] = a[0] + (q[:, 0] - a[0]) / slim
    ab = c - a
    t = np.clip(((q - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(q - a - t[:, None] * ab, axis=1) - (r + (r2 - r) * t)


def distance(p, k=190.0):
    total = np.zeros(len(p))
    for s in S:
        total += np.exp(-k * np.clip(gap(p, s), -0.1, 0.3))
    d = -np.log(np.maximum(total, 1e-30)) / k
    for s in (-1, 1): # Hollows for the eyes, and the cup of each ear.
        d = np.maximum(d, 0.0118 - np.linalg.norm(p - on_head(s * 0.0178, 0.0045, 0.0425), axis=1))
        cup = (np.array(on_head(s * 0.028, 0.03, 0.007)), np.array(on_head(s * 0.0322, 0.056, 0.0015)))
        ab = cup[1] - cup[0]
        t = np.clip((p - cup[0]) @ ab / (ab @ ab), 0, 1)
        d = np.maximum(d, (0.0088 - 0.0062 * t) - np.linalg.norm(p - cup[0] - t[:, None] * ab, axis=1))
    return d


def skin(cell=0.0026):
    """The surface where the distance is nothing: one point in each cell it passes through."""
    low, count = np.array([-0.08, -0.014, -0.46]), np.ceil(np.array([0.16, 0.4, 0.725]) / cell).astype(int)
    grid = low + np.stack(np.meshgrid(*[np.arange(n) for n in count], indexing="ij"), -1).reshape(-1, 3) * cell
    d = np.concatenate([distance(part) for part in np.array_split(grid, 40)]).reshape(count)
    corners = np.stack([d[i:count[0] - 1 + i, j:count[1] - 1 + j, k:count[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)], -1)
    name = np.full(count - 1, -1)
    crossed = (corners.min(-1) < 0) & (corners.max(-1) >= 0)
    name[crossed] = np.arange(crossed.sum())
    c, places = corners[crossed], np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)], float)
    points, many = np.zeros((len(c), 3)), np.zeros(len(c))
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(places[a] - places[b]).sum() == 1:
                on = (c[:, a] < 0) != (c[:, b] < 0)
                t = c[on, a] / (c[on, a] - c[on, b])
                points[on] += places[a] + (places[b] - places[a]) * t[:, None]
                many[on] += 1
    points = low + (np.argwhere(crossed) + points / many[:, None]) * cell
    faces = []
    for axis in range(3):
        u, v = np.roll(np.arange(3), -axis)[1:]
        inside = np.moveaxis(d, axis, 0) < 0
        for flip in (False, True):
            at = np.argwhere((inside[:-1] & ~inside[1:]) if not flip else (~inside[:-1] & inside[1:]))
            e = np.empty_like(at)
            others = [x for x in range(3) if x != axis]
            e[:, axis], e[:, others[0]], e[:, others[1]] = at[:, 0], at[:, 1], at[:, 2]
            step = np.eye(3, dtype=int)
            q = [name[tuple((e - s).T)] for s in (step[u] * 0, step[u], step[u] + step[v], step[v])]
            q = q[::-1] if flip else q
            faces += [np.stack([q[0], q[1], q[2]], 1), np.stack([q[0], q[2], q[3]], 1)]
    mesh = trimesh.Trimesh(points, np.concatenate(faces))
    if mesh.volume < 0:
        mesh.invert()
    trimesh.smoothing.filter_taubin(mesh, iterations=5)
    mesh = mesh.simplify_quadric_decimation(face_count=9000)
    mesh.fix_normals()
    return mesh


def weights(p):
    """Each point follows its nearest bones, up to four."""
    near = np.full((len(p), len(BONES)), 1.0)
    for s in S:
        near[:, s[0]] = np.minimum(near[:, s[0]], gap(p, s))
    w = np.exp(-near * 110.0)
    top = np.argsort(-w, 1)[:, :4]
    v = np.take_along_axis(w, top, 1)
    v[v < v[:, :1] * 0.03] = 0
    return top, v / v.sum(1, keepdims=True)


def coat(p, n):
    """Black with a white bib, chin and feet."""
    black, white, pink = np.array([0.034, 0.030, 0.032]), np.array([0.80, 0.77, 0.72]), np.array([0.45, 0.24, 0.22])
    h = p - H
    soft = lambda x, w: np.clip(0.5 + x / w, 0, 1)
    ragged = 0.004 * np.sin(p[:, 0] * 420) + 0.004 * np.sin(p[:, 1] * 510 + p[:, 2] * 300)
    head = np.exp(-(np.maximum(np.linalg.norm(h, axis=1) - 0.075, 0) / 0.01) ** 2)
    bib = soft(0.024 + ragged - np.abs(p[:, 0]) - 0.35 * np.abs(p[:, 1] - 0.205), 0.008) * soft(p[:, 2] - 0.118 + (p[:, 1] < 0.17) * 0.02, 0.01) * soft(0.262 - p[:, 1], 0.012) * soft(p[:, 1] - 0.13, 0.01)
    belly = soft(0.153 + ragged - p[:, 1], 0.008) * (np.abs(p[:, 0]) < 0.03) * (np.abs(p[:, 2]) < 0.09) * (p[:, 1] > 0.12)
    front = soft(0.034 + ragged - p[:, 1], 0.006) * (p[:, 2] > 0.02)
    back = soft(0.048 + ragged - p[:, 1], 0.006) * (p[:, 2] < 0) * (p[:, 2] > -0.2)
    muzzle = head * soft(0.021 - np.linalg.norm((h - (0, -0.024, 0.044)) * (1.0, 1.0, 0.7), axis=1), 0.006)
    blaze = head * soft(0.0045 - np.abs(h[:, 0]) - np.maximum(h[:, 1] - 0.012, 0) * 0.4, 0.003) * soft(h[:, 2] - 0.03, 0.01) * soft(0.026 - h[:, 1], 0.006)
    light = np.clip(np.max([bib * (1 - head * (h[:, 1] > -0.02)), belly, front, back, muzzle, blaze], 0), 0, 1)[:, None]
    color = black * (1 + 0.5 * np.clip(n[:, 1:2], 0, 1)) * (1 - light) + white * light
    nose = head * soft(0.0062 - np.linalg.norm((h - (0, -0.0095, 0.0525)) * (0.8, 1.2, 0.7), axis=1), 0.002)
    ear = sum(head * soft(0.012 - np.linalg.norm((h - (s * 0.03, 0.042, 0.0)) * (1.0, 0.55, 1.0), axis=1), 0.004) for s in (-1, 1)) * (n[:, 2] > 0.25)
    mouth = head * np.exp(-((np.abs(h[:, 1] + 0.0225 - 9 * np.abs(h[:, 0]) * np.abs(h[:, 0])) / 0.0011) ** 2)) * (np.abs(h[:, 0]) < 0.011) * (h[:, 2] > 0.03)
    for amount, tint in ((nose, pink * 0.8), (np.clip(ear, 0, 1) * 0.55, pink), (mouth * 0.7, black)):
        color = color + (tint - color) * amount[:, None]
    folds = np.clip(distance(p + n * 0.008) / 0.008, 0.45, 1)[:, None]
    return np.clip(color * folds, 0, 1)


def write(mesh):
    p, n = np.array(mesh.vertices), np.array(mesh.vertex_normals)
    joints, w = weights(p)
    rgb = coat(p, n) # glTF's colors are linear.
    inverse = np.tile(np.eye(4, dtype=np.float32), (len(BONES), 1, 1))
    inverse[:, :3, 3] = -AT
    parts = [("POSITION", p.astype("<f4"), 5126, "VEC3"), ("NORMAL", n.astype("<f4"), 5126, "VEC3"), ("COLOR_0", np.concatenate([rgb, np.ones((len(p), 1))], 1).astype("<f4"), 5126, "VEC4"),
             ("JOINTS_0", joints.astype("u1"), 5121, "VEC4"), ("WEIGHTS_0", w.astype("<f4"), 5126, "VEC4"),
             ("faces", mesh.faces.astype("<u2").reshape(-1), 5123, "SCALAR"), ("inverse", inverse.transpose(0, 2, 1).reshape(-1, 16).astype("<f4"), 5126, "MAT4")]
    blob, reads, views = b"", [], []
    for name, data, kind, shape in parts:
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), **({"target": 34963 if name == "faces" else 34962} if name != "inverse" else {})})
        reads.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(data), "type": shape,
                      **({"min": data.min(0).tolist(), "max": data.max(0).tolist()} if name == "POSITION" else {})})
        blob += raw + b"\0" * (-len(raw) % 4)
    nodes = [{"name": q[0], "translation": (AT[i] - (AT[q[1]] if q[1] >= 0 else 0)).tolist(), **({"children": kids} if (kids := [j for j, c in enumerate(PARENT) if c == i]) else {})} for i, q in enumerate(BONES)]
    nodes += [{"name": "Cat", "mesh": 0, "skin": 0}]
    doc = {"asset": {"version": "2.0", "generator": "tools/jazz_club/alley_cat.py"}, "scene": 0, "scenes": [{"nodes": [0, len(BONES)]}], "nodes": nodes,
           "meshes": [{"name": "Cat", "primitives": [{"attributes": {q[0]: i for i, q in enumerate(parts[:5])}, "indices": 5}]}],
           "skins": [{"joints": list(range(len(BONES))), "inverseBindMatrices": 6, "skeleton": 0}], "accessors": reads, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(len(p), "points", len(mesh.faces), "faces")


# --- Poses. Angles are degrees of pitch; a positive one tips the nose down.

STAND = dict(root=(0, 0), pelvis=0, spine=0, chest=0, neck=0, head=0, tail=(-12, -8, -6, 0, 12), front=((0, 0), (0, 0)), hind=((0, 0), (0, 0)), hock=0)
SIT = dict(root=(-0.125, -0.03), pelvis=-44, spine=2, chest=20, neck=2, head=20, tail=(38, 12, -4, 0, 0), front=((-0.045, 0), (-0.045, 0)), hind=((0.035, 0), (0.035, 0)), hock=66)
EAT = dict(root=(-0.05, 0.0), pelvis=2, spine=2, chest=4, neck=78, head=-26, tail=(20, 10, -10, -20, -20), front=((0.02, 0), (0.012, 0)), hind=((0.04, 0), (0.03, 0)), hock=25)
WALK = dict(root=(-0.006, 0), pelvis=0, spine=0, chest=0, neck=14, head=-6, tail=(-20, -14, -10, 4, 22), front=((0.045, 0), (-0.05, 0.015)), hind=((-0.045, 0.0), (0.05, 0.02)), hock=0)


def rx(a):
    a = np.radians(a)
    return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


def pitch_of(v):
    """The pitch that turns straight down toward v."""
    return np.degrees(np.arctan2(-v[1 + 1], -v[1]))


def bend(hip, ankle, one, two, knee):
    """Where the joint between two bones goes. knee is 1 to bend it toward +Z."""
    way = ankle - hip
    far = np.clip(np.hypot(way[1], way[2]), abs(one - two) + 1e-4, one + two - 1e-4)
    a = np.arccos(np.clip((one * one + far * far - two * two) / (2 * one * far), -1, 1))
    base = np.arctan2(way[2], -way[1]) + knee * a
    return hip + np.array([0, -np.cos(base) * one, np.sin(base) * one])


def posed(q):
    n = len(BONES)
    pos, rot = [None] * n, [None] * n
    for i, name in enumerate(NAMES[:10]):
        local = q["tail"][i - 5] if i >= 5 else q[name]
        if i == 0:
            pos[0], rot[0] = AT[0] + (0, *q["root"]), rx(local)
        else:
            up = PARENT[i]
            pos[i], rot[i] = pos[up] + rot[up] @ (AT[i] - AT[up]), rot[up] @ rx(local)
    aim = lambda a, b, i, j: rx(np.degrees(np.arctan2((b - a)[2], -(b - a)[1]) - np.arctan2((AT[j] - AT[i])[2], -(AT[j] - AT[i])[1])) * -1)
    long = lambda i, j: np.linalg.norm((AT[j] - AT[i])[1:])
    for k, side in enumerate("lr"):
        a, w, f = (NAMES.index(x + side) for x in ("arm_", "wrist_", "paw_"))
        pos[a] = pos[2] + rot[2] @ (AT[a] - AT[2])
        ankle = AT[f] + (0, q["front"][k][1], q["front"][k][0])
        pos[w] = bend(pos[a], ankle, long(a, w), long(w, f), -1)
        pos[f] = ankle
        rot[a], rot[w], rot[f] = aim(pos[a], pos[w], a, w), aim(pos[w], ankle, w, f), np.eye(3)
        t, s, h, f = (NAMES.index(x + side) for x in ("thigh_", "shin_", "hock_", "foot_"))
        pos[t] = pos[0] + rot[0] @ (AT[t] - AT[0])
        ankle = AT[f] + (0, q["hind"][k][1], q["hind"][k][0])
        rot[h] = rx(q["hock"])
        pos[f], pos[h] = ankle, ankle + rot[h] @ (AT[h] - AT[f])
        pos[s] = bend(pos[t], pos[h], long(t, s), long(s, h), 1)
        rot[t], rot[s], rot[f] = aim(pos[t], pos[s], t, s), aim(pos[s], pos[h], s, h), np.eye(3)
    return np.array(pos), np.array(rot)


def look(mesh, path):
    from PIL import Image
    p, n = np.array(mesh.vertices), np.array(mesh.vertex_normals)
    joints, w = weights(p)
    rgb = coat(p, n) ** (1 / 2.2)
    shots = []
    for q in (STAND, WALK, SIT, EAT):
        pos, rot = posed(q)
        print([round(float(x), 3) for x in pos[NAMES.index('arm_l')]])
        for turn in (90, 35):
            v = sum(w[:, i:i + 1] * (np.einsum("nij,nj->ni", rot[joints[:, i]], p - AT[joints[:, i]]) + pos[joints[:, i]]) for i in range(4))
            a = np.radians(turn)
            m = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
            v = v @ m.T
            f = v[mesh.faces]
            fn = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0])
            fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12
            img, z = np.full((400, 480, 3), 0.45), np.full((400, 480), -9.0)
            for i in np.nonzero(fn[:, 2] > 0)[0]:
                t = np.stack([240 + f[i, :, 0] * 860, 370 - f[i, :, 1] * 860], 1)
                x0, y0, x1, y1 = *np.floor(t.min(0)).astype(int), *np.ceil(t.max(0)).astype(int) + 1
                gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, 480)), np.arange(max(y0, 0), min(y1, 400)))
                if not gx.size:
                    continue
                (ax, ay), (bx, by), (cx, cy) = t
                area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
                if abs(area) < 1e-9:
                    continue
                u = ((gx - ax) * (cy - ay) - (cx - ax) * (gy - ay)) / area
                r = ((bx - ax) * (gy - ay) - (gx - ax) * (by - ay)) / area
                deep = f[i, 0, 2] + u * (f[i, 1, 2] - f[i, 0, 2]) + r * (f[i, 2, 2] - f[i, 0, 2])
                on = (u >= -0.01) & (r >= -0.01) & (u + r <= 1.01) & (deep > z[gy, gx])
                shade = 0.35 + 0.65 * max(fn[i] @ np.array([0.45, 0.7, 0.55]), 0) + 0.25 * (1 - fn[i, 2]) ** 2
                img[gy[on], gx[on]] = (rgb[mesh.faces[i]].mean(0) + 0.07) * shade
                z[gy[on], gx[on]] = deep[on]
            shots.append(np.clip(img, 0, 1))
    rows = [np.concatenate(shots[i:i + 4], 1) for i in (0, 4)]
    Image.fromarray((np.concatenate(rows) * 255).astype("u1")).save(path)


made = skin()
if len(sys.argv) > 2 and sys.argv[1] == "look":
    look(made, sys.argv[2])
else:
    write(made)
