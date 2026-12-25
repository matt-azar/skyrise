#!/usr/bin/env python3
"""What stands loose on 80: art/models/finale_rock/p80_things.glb, one node for each thing.

The doors of Peter's gate with their reliefs and keys, the three steps, stones to carry, the frame of the empty place
at the end of the terrace, the pilot's boat, driftwood, a bent pine and plants. The points' red is how open they are.
Their alpha is how much the wind moves them, turned round (1 stands still).

  tools/finale/p80_loose.py          everything
  tools/finale/p80_loose.py sparse   only the plants for the setting Low, p80_sparse.glb
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from figures import shade
from p80_relief import Scene, arch, prism, seen_faces, spun
from p80_things import bar, block, boulder, feather, feathers, spin, unit
from rock import noise, write

PARTS = []


def add(name, mesh, faces=None, size=1.0, still=None):
    if faces and len(mesh.faces) > faces:
        mesh = trimesh.Trimesh(mesh.vertices, mesh.faces, process=True).simplify_quadric_decimation(face_count=faces)
    small = trimesh.Trimesh(np.asarray(mesh.vertices) / size, mesh.faces, process=False)
    color = np.ones((len(mesh.vertices), 4))
    color[:, 0] = shade(small, [small])[:, 0]
    if still is not None:
        color[:, 3] = still(np.asarray(mesh.vertices))
    PARTS.append((name, np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals), color, np.asarray(mesh.faces)))
    print(name, len(mesh.faces), mesh.bounds.round(2).tolist())


def leaf(side, people):
    """One wing of the door, 1.12 wide, hinged at x = 0 and reaching to x = side * 1.12, with a round top."""
    q = Scene()
    half, spring = 1.12, 2.75
    a = np.linspace(np.pi / 2, 0, 14)
    ring = [(0.0, 0.0), (half, 0.0)] + [(np.sin(t) * -half + half, spring + np.sqrt(max(half ** 2 - (half - np.sin(t) * half) ** 2, 0)) * 0) for t in ()]
    # Seen from the hinge, the top falls from the middle of the door toward the hinge.
    top = [(half - half * np.sin(t), spring + half * np.cos(t)) for t in np.linspace(0, np.pi / 2, 16)]
    ring = [(0.0, 0.0), (half, 0.0)] + top
    plate = prism([(x * side, y) for x, y in ring], 0, 0.06)
    q.put(plate, (0, 0, 0), deep=1)
    path = np.array([(0.05, 0.05), (half - 0.03, 0.05), *[(half - 0.03 - (half - 0.08) * np.sin(t), spring + (half - 0.06) * np.cos(t)) for t in np.linspace(0, np.pi / 2, 16)], (0.05, spring), (0.05, 0.05)])
    q.put(bar(np.column_stack([path[:, 0] * side, path[:, 1], 0 * path[:, 0] + 0.04]), 0.045, 8), (0, 0, 0.0), deep=1)
    for k, (name, yaw, size, low) in enumerate(people):
        y0 = 0.16 + k * 0.86
        x0, x1 = 0.15, half - 0.13
        if k < 3:
            frame = np.array([(x0, y0), (x1, y0), (x1, y0 + 0.76), (x0, y0 + 0.76), (x0, y0)])
            q.put(bar(np.column_stack([frame[:, 0] * side, frame[:, 1], 0 * frame[:, 0] + 0.02]), 0.026, 6), (0, 0, 0.04), deep=1)
            for x in np.linspace(x0 + 0.06, x1 - 0.06, 9):
                for y in (y0 - 0.0, y0 + 0.76):
                    ball = trimesh.creation.icosphere(1, 0.02)
                    q.put(ball, (x * side, y, 0.085), deep=1)
        middle = side * (x0 + x1) / 2 if k < 3 else side * 0.72
        for n, (who, turn, scale, dx) in enumerate(name):
            q.put(who, (middle + dx, y0 + 0.05 + low, 0.05), turn, scale, 0.32, faces=7000)
    for y in np.arange(0.2, 3.0, 0.43):
        stud = trimesh.creation.icosphere(2, 0.035)
        q.put(stud, (side * 0.05, y, 0.05), deep=0.8)
    # The plate with the keyhole.
    q.put(block((-0.09, 1.02, 0), (0.09, 1.32, 0.05)), (side * (half - 0.13), 0.0, 0.055), deep=1)
    v, n, f, tone, _, _ = q.all()
    keep = seen_faces(v, f) | (np.arange(len(f)) < len(plate.faces))
    made = trimesh.Trimesh(v, f[keep], process=False)
    made.remove_unreferenced_vertices()
    return made


def key(seed):
    """A key 0.2 long that points into the door. Its bow is a rose, or a cross."""
    parts = [bar([[0, 0, -0.03], [0, 0, 0.15]], 0.011, 10), bar([[0, 0, 0.13], [0, 0, 0.15]], [0.018, 0.014], 10)]
    a = np.linspace(0, 2 * np.pi, 25)
    if seed:
        for k in range(4):
            t = k * np.pi / 2
            c = np.array([np.sin(t) * 0.036, np.cos(t) * 0.036, 0.192])
            parts.append(bar(c + np.column_stack([np.sin(a), np.cos(a), 0 * a]) * 0.026, 0.0075, 8))
    else:
        parts.append(bar(np.column_stack([np.sin(a) * 0.052, np.cos(a) * 0.052, 0.195 + 0 * a]), 0.0095, 8))
        parts += [bar([[-0.05, 0, 0.195], [0.05, 0, 0.195]], 0.0075, 7), bar([[0, -0.05, 0.195], [0, 0.05, 0.195]], 0.0075, 7)]
    parts.append(bar([[0, 0, 0.15], [0, 0, 0.165]], 0.013, 10))
    return trimesh.util.concatenate(parts)


def step(k):
    """One of the three before the gate, 3.6 wide. The second is cracked and uneven."""
    made = block((-1.85 + k * 0.12, 0, -1.2), (1.85 - k * 0.12, 0.2167, 0.62 - 0.0), 0.02, 5 if k == 1 else 3)
    if k == 1:
        p = np.asarray(made.vertices)
        top = p[:, 1] > 0.1
        made.vertices = p + np.column_stack([0 * p[:, 0], top * (noise(p, 0.5, 4, 3) * 0.018 - 0.008), noise(p, 0.4, 9, 3) * 0.02])
    return made


def pine(seed):
    """Bent by the sea wind: a leaning trunk and flat clouds of needles."""
    rng = np.random.default_rng(seed)
    t = np.linspace(0, 1, 14)
    trunk = np.column_stack([-1.5 * t ** 1.5 + 0.12 * np.sin(t * 7 + seed), 3.4 * t, 0.2 * np.sin(t * 5)])
    parts, heads = [bar(trunk, 0.15 * (1 - 0.72 * t) + 0.01, 10)], []
    for k in range(7):
        root = trunk[6 + k]
        a = rng.uniform(0, 2 * np.pi)
        end = root + [np.cos(a) * rng.uniform(0.4, 1.0) - 0.7, rng.uniform(0.15, 0.55), np.sin(a) * rng.uniform(0.5, 1.0)]
        parts.append(bar([root, (root + end) / 2 + [0, 0.08, 0], end], [0.045, 0.03, 0.012], 6))
        heads.append(end)
    wood = trimesh.util.concatenate(parts)
    points, faces, n = [], [], 0
    for c in heads + [trunk[-1]]:
        for i in range(620):
            r = np.sqrt(rng.random())
            b = rng.uniform(0, 2 * np.pi)
            at = c + np.array([np.cos(b) * r * 0.72, 0.20 * (1 - r * r) * rng.random() ** 0.4 + rng.normal(0, 0.03), np.sin(b) * r * 0.62])
            w = unit((at - c) * [0.8, 0.6, 0.8] + [0, 0.35, 0] + rng.normal(0, 0.18, 3)) * rng.uniform(0.12, 0.22)
            side = unit(np.cross(w, rng.normal(size=3))) * 0.0075
            points += [at - side, at + side, at + w]
            faces.append([n, n + 1, n + 2])
            n += 3
    return wood, trimesh.Trimesh(np.array(points), faces, process=False), heads


def blades(count, high, spread, wide, bend, seed, tuft=False, rows=5):
    """A tuft of leaves, each a bent strip. Alpha says how far up the leaf a point is."""
    rng = np.random.default_rng(seed)
    points, faces, colors, normals, n = [], [], [], [], 0
    for i in range(count):
        a, r = rng.uniform(0, 2 * np.pi), spread * np.sqrt(rng.random())
        root = np.array([np.cos(a) * r, 0, np.sin(a) * r])
        out = unit(np.array([np.cos(a), 0, np.sin(a)]) + rng.normal(0, 0.5, 3) * [1, 0, 1])
        h = high * rng.uniform(0.6, 1.0)
        b = bend * rng.uniform(0.4, 1.3)
        side = np.cross(out, [0, 1, 0]) * wide * rng.uniform(0.7, 1.1)
        for k in range(rows):
            t = k / (rows - 1)
            c = root + out * b * h * t ** 2.2 + [0, h * t * (1 - 0.22 * b * t), 0]
            w = side * (1 - t ** 1.7) * 0.5
            points += [c - w, c + w]
            normals += [unit(out * 0.5 + [0, 0.8, 0])] * 2
            colors += [[0.35 + 0.65 * t, 1, 1, 1 - t]] * 2
            if k:
                faces += [[n - 2, n - 1, n + 1], [n - 2, n + 1, n]]
            n += 2
    return np.array(points), np.array(normals), np.array(colors), np.array(faces)


def flower(petals, wide, high, seed, rows=5):
    """A small flower on a stalk. Green in the colors is 0 on its petals."""
    p, n, c, f = blades(5, high * 0.7, 0.02, 0.012, 0.7, seed, rows=rows)
    points, faces, colors = list(p), list(f), [[a[0], 1, 1, a[3]] for a in c]
    normals = list(n)
    rng = np.random.default_rng(seed)
    for head in range(4):
        root = np.array([rng.normal(0, 0.035), high * rng.uniform(0.75, 1.0), rng.normal(0, 0.035)])
        k = len(points)
        side = np.array([0.0025, 0, 0])
        points += [np.array([root[0] * 0.3, 0, root[2] * 0.3]) - side, np.array([root[0] * 0.3, 0, root[2] * 0.3]) + side, root]
        colors += [[0.4, 1, 1, 1], [0.4, 1, 1, 1], [1, 1, 1, 0]]
        normals += [np.array([0, 1.0, 0])] * 3
        faces.append([k, k + 1, k + 2])
        for i in range(petals):
            a = 2 * np.pi * i / petals + head
            w = np.array([np.cos(a), 0.45, np.sin(a)]) * wide
            s = np.array([-np.sin(a), 0, np.cos(a)]) * wide * 0.36
            k = len(points)
            points += [root, root + w * 0.6 - s, root + w, root + w * 0.6 + s]
            colors += [[0.7, 0, 1, 0]] + [[1, 0, 1, 0]] * 3
            normals += [np.array([0, 1.0, 0])] * 4
            faces += [[k, k + 1, k + 2], [k, k + 2, k + 3]]
    return np.array(points), np.array(normals), np.array(colors, float), np.array(faces)


def sparse():
    """The same plants for the setting Low, in the grass with a quarter of the triangles: fewer and wider leaves with one bend."""
    parts = [("reeds", *blades(16, 1.25, 0.17, 0.021, 0.45, 1, rows=4)), ("grass", *blades(20, 0.25, 0.13, 0.0135, 0.9, 3, rows=3)),
             ("grass_long", *blades(16, 0.43, 0.12, 0.013, 0.8, 4, rows=3)), ("flowers_a", *flower(5, 0.028, 0.17, 5, 3)), ("flowers_b", *flower(6, 0.024, 0.12, 6, 3))]
    for k, (name, p, n, c, f) in enumerate(parts):
        f = np.array([t for t in f if np.linalg.norm(np.cross(p[t[1]] - p[t[0]], p[t[2]] - p[t[0]])) > 1e-9]) # A tip has no width.
        used, f = np.unique(f, return_inverse=True)
        parts[k] = (name, p[used], n[used], c[used], f.reshape(-1, 3))
        print(name, len(f.reshape(-1, 3)))
    print(write("p80_sparse", parts) // 1024, "KB")


def boat():
    """The small light vessel of the angel, with him on its stern and his wings for a sail."""
    t = np.linspace(-1, 1, 25)
    points, faces, rows = [], [], 9
    for x in t:
        wide = 0.75 * (1 - np.abs(x) ** 2.6)
        for a in np.linspace(-np.pi / 2, np.pi / 2, rows):
            points.append([np.sin(a) * wide, 0.62 + 0.55 * np.abs(x) ** 3 - np.cos(a) * (0.62 + 0.1 * (1 - abs(x))), x * 2.6])
    for i in range(len(t) - 1):
        for k in range(rows - 1):
            faces += [[i * rows + k, i * rows + k + 1, (i + 1) * rows + k + 1], [i * rows + k, (i + 1) * rows + k + 1, (i + 1) * rows + k]]
    hull = trimesh.Trimesh(points, faces, process=False)
    from p80_relief import person
    man = person("standing_robed").copy()
    man.vertices = np.asarray(man.vertices) * 1.25 + [0, 0.5, -1.7]
    parts = [hull, man]
    for side in (-1, 1):
        root = np.array([side * 0.12, 2.2, -1.9])
        parts.append(feathers([root, root + [side * 0.55, 1.1, -0.2], root + [side * 0.95, 2.6, -0.3]], [(side * 0.3, -1, -0.1), (side * 0.9, -0.5, -0.1), (side * 0.7, 0.9, 0)], [1.0, 1.5, 1.6], (0, 0, 1), 0.2))
    return trimesh.util.concatenate(parts)


def socket():
    """The empty place in the wall: a low round niche in a carved frame, 1.3 wide."""
    parts = [arch(0.52, 0.16, 0.2, 9)]
    parts[0].vertices = np.asarray(parts[0].vertices) + [0, 0.5, 0]
    for side in (-1, 1):
        parts.append(block((side * 0.62 - 0.1, 0.0, 0), (side * 0.62 + 0.1, 0.5, 0.16)))
        parts.append(block((side * 0.62 - 0.13, 0.42, 0), (side * 0.62 + 0.13, 0.52, 0.2)))
    parts += [block((-0.8, -0.05, -0.1), (0.8, 0.07, 0.34)), block((-0.72, 0.06, -0.1), (0.72, 0.1, 0.28))]
    for k in range(11):
        a = np.radians(8 + k * 16.4)
        parts.append(trimesh.Trimesh(*feather((np.cos(a) * 0.76, 0.5 + np.sin(a) * 0.76, 0.12), (np.cos(a), np.sin(a), 0.1), 0.2, 0.13, (0, 0, 1), 0.3), process=False))
    # The hollow itself, half a shell.
    a = np.linspace(0, np.pi, 25)
    ring = np.concatenate([[[0.53, 0.05], [0.53, 0.28]], np.column_stack([np.cos(a) * 0.53, 0.5 + np.sin(a) * 0.53]), [[-0.53, 0.28], [-0.53, 0.05]]])
    deep = np.linspace(0, np.pi / 2, 11)
    rows = [np.column_stack([ring[:, 0] * np.cos(t) ** 0.6, 0.08 + (ring[:, 1] - 0.08) * (0.25 + 0.75 * np.cos(t) ** 0.6), np.full(len(ring), 0.1 - 0.62 * np.sin(t))]) for t in deep]
    n = len(ring)
    faces = [[i * n + k, i * n + k + 1, (i + 1) * n + k + 1] for i in range(10) for k in range(n - 1)] + [[i * n + k, (i + 1) * n + k + 1, (i + 1) * n + k] for i in range(10) for k in range(n - 1)]
    shell = trimesh.Trimesh(np.concatenate(rows), faces, process=False)
    if (shell.face_normals * (np.array([0, 0.5, 0]) - shell.triangles_center)).sum(1).mean() < 0:
        shell.invert()
    parts.append(shell)
    parts.append(block((-0.6, -0.02, -0.7), (0.6, 0.08, 0.1)))
    return trimesh.util.concatenate(parts)


def driftwood(seed):
    rng = np.random.default_rng(seed)
    t = np.linspace(0, 1, 26)
    path = np.column_stack([(t - 0.5) * 2.4, 0.12 + 0.12 * np.sin(t * 5 + seed), 0.25 * np.sin(t * 4 + seed)])
    parts = [bar(path, 0.13 * (1 - 0.6 * t) * (1 + 0.12 * np.sin(t * 19 + seed)), 14)]
    for k in range(5):
        r = path[4 + k * 4]
        w = np.array([rng.normal(0.2, 0.4), rng.uniform(0.3, 0.9), rng.normal(0, 0.6)])
        parts.append(bar([r, r + w * 0.25 + [0.03, 0, 0], r + w * 0.55], [0.06, 0.035, 0.006], 8))
    whole = trimesh.util.concatenate(parts)
    p = np.asarray(whole.vertices)
    whole.vertices = p + np.asarray(whole.vertex_normals) * (0.012 * np.sin(p[:, 0] * 3 + noise(p * [0.6, 6, 6], 0.25, seed, 2) * 9))[:, None]
    return whole


if __name__ == "__main__":
    if "sparse" in sys.argv: # Only the plants for Low, which needs nothing else.
        sys.exit(sparse())
    # Who is on the doors: from the bottom, and an angel in each corner of the arch.
    left = [([("p80_bent_a", 60, 0.36, 0.0)], 0, 0, 0), ([("p80_widow", 70, 0.4, 0.0)], 0, 0, 0), ([("p80_mary", 30, 0.4, 0.0)], 0, 0, 0), ([("p80_singer_c", 30, 0.36, 0.0)], 0, 0, -0.02)]
    right = [([("p80_bent_b", -60, 0.36, 0.0)], 0, 0, 0), ([("p80_singer_d", -60, 0.38, 0.0)], 0, 0, 0), ([("p80_gabriel", -62, 0.285, 0.0)], 0, 0, 0), ([("p80_singer_a", -40, 0.33, 0.0)], 0, 0, -0.02)]
    add("door_l", leaf(1, left), 26000)
    add("door_r", leaf(-1, right), 26000)
    add("key_silver", key(0), size=0.12)
    add("key_gold", key(1), size=0.12)
    for k in range(3):
        add(f"step_{k}", step(k))
    for k, seed in enumerate((11, 14, 17, 23)):
        add(f"stone_{k}", boulder(seed, (0, 0, 0), (0.42, 0.33, 0.38)), 5000, 0.6)
    small = trimesh.creation.icosphere(1, 1.0)
    small.vertices = np.asarray(small.vertices) * [0.055, 0.027, 0.042] * (1 + 0.14 * np.sin(np.asarray(small.vertices)[:, :1] * 5 + 1))
    add("pebbles", small, size=0.08)
    add("socket", socket())
    add("boat", boat(), 20000, 2.0)
    add("drift_0", driftwood(1), 4000)
    add("drift_1", driftwood(5), 4000)
    for k in range(2):
        wood, needles, heads = pine(k + 2)
        add(f"pine_{k}", wood)
        v = np.asarray(needles.vertices)
        deep = np.min([np.linalg.norm((v - c) * [1, 2.2, 1.1], axis=1) for c in heads], axis=0)
        color = np.ones((len(v), 4))
        color[:, 0] = np.clip(0.25 + deep * 1.1, 0.2, 1)
        color[:, 3] = 0.55
        up = unit(v - (np.mean(heads, 0) - [0, 1.2, 0]))
        PARTS.append((f"needles_{k}", v, up, color, np.asarray(needles.faces)))
    PARTS.append(("reeds", *blades(22, 1.25, 0.17, 0.016, 0.45, 1)))
    PARTS.append(("reed", *blades(1, 1.2, 0.0, 0.016, 0.3, 2)))
    PARTS.append(("grass", *blades(34, 0.24, 0.13, 0.009, 0.9, 3)))
    PARTS.append(("grass_long", *blades(26, 0.42, 0.12, 0.009, 0.8, 4)))
    PARTS.append(("flowers_a", *flower(5, 0.028, 0.17, 5)))
    PARTS.append(("flowers_b", *flower(8, 0.022, 0.12, 6)))
    print(write("p80_things", PARTS) // 1024, "KB")
    sparse()
