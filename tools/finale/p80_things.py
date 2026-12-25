"""What the people of 80 wear, hold and ride: wings, beards, helmets, instruments, stones, a horse and an ox.

Functions that take a body are for "add" in tools/finale/figures/p80.py. The rest give a mesh.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rock import ROOT, noise


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def bar(path, r, sides=10, flat=1.0, up=(0, 0, 1)):
    """A round or flat bar along a path. `r` is one radius or one for each point."""
    path = np.asarray(path, float)
    r = np.broadcast_to(np.asarray(r, float), len(path))
    way = unit(np.gradient(path, axis=0))
    side = np.cross(way, np.asarray(up, float))
    small = np.linalg.norm(side, axis=1) < 1e-3
    side[small] = np.cross(way[small], (1.0, 0.13, 0.2))
    side = unit(side)
    top = np.cross(side, way)
    a = np.arange(sides) * 2 * np.pi / sides
    points = path[:, None] + r[:, None, None] * (side[:, None] * np.cos(a)[None, :, None] + top[:, None] * np.sin(a)[None, :, None] * flat)
    n = len(path)
    faces = []
    for i in range(n - 1):
        for k in range(sides):
            p, q = i * sides + k, i * sides + (k + 1) % sides
            faces += [[p, q, q + sides], [p, q + sides, p + sides]]
    points = np.concatenate([points.reshape(-1, 3), path[[0, -1]]])
    for k in range(sides):
        faces += [[n * sides, (k + 1) % sides, k], [n * sides + 1, (n - 1) * sides + k, (n - 1) * sides + (k + 1) % sides]]
    mesh = trimesh.Trimesh(points, faces, process=False)
    if mesh.volume < 0:
        mesh.invert()
    return mesh


def block(low, high, cut=0.012, fine=2):
    low, high = np.array(low, float), np.array(high, float)
    size = (high - low) / 2
    cut = min(cut, size.min() * 0.9)
    made = trimesh.creation.box((2, 2, 2))
    for _ in range(fine):
        made = made.subdivide()
    p = made.vertices * size
    inner = np.clip(p, -(size - cut), size - cut)
    way = p - inner
    far = np.linalg.norm(way, axis=1, keepdims=True)
    made.vertices = inner + way / np.maximum(far, 1e-9) * np.minimum(far, cut) + (low + high) / 2
    return made


def spin(outline, sides=32):
    """A turned shape: (radius, height) from the bottom up."""
    made = trimesh.creation.revolve(np.array(outline, float), sections=sides)
    made.vertices = made.vertices[:, [1, 2, 0]]
    if made.volume < 0:
        made.invert()
    return made


def feather(root, way, long, wide, normal, bow=0.12, sweep=0.0):
    """One feather: a ridge down the middle and a rounded end."""
    way, normal = unit(way), unit(np.asarray(normal, float) - np.dot(normal, unit(way)) * unit(way))
    side = np.cross(way, normal)
    t = np.linspace(0, 1, 9)
    half = wide * 0.5 * np.sqrt(np.clip(1 - np.clip((t - 0.7) / 0.3, 0, 1) ** 2.4, 0.004, 1)) * (0.6 + 0.4 * np.minimum(t * 2.5, 1))
    ridge = np.asarray(root) + way * (t * long)[:, None] - normal * (bow * long * t ** 2)[:, None] + side * (sweep * long * t ** 2)[:, None]
    thick = 0.012 * wide / 0.09
    rows = [ridge + side * -half[:, None] - normal * thick * 0.3, ridge + side * (-half * 0.5)[:, None] + normal * thick * 0.35, ridge + normal * thick, ridge + side * (half * 0.5)[:, None] + normal * thick * 0.35, ridge + side * half[:, None] - normal * thick * 0.3, ridge - normal * thick]
    points = np.stack(rows, 1).reshape(-1, 3)
    faces = []
    for i in range(8):
        for k in range(6):
            a, b = i * 6 + k, i * 6 + (k + 1) % 6
            faces += [[a, b, b + 6], [a, b + 6, a + 6]]
    return points, np.array(faces)


def feathers(arm, ways, longs, normal, wide=0.15):
    """A wing: four rows of feathers along an arm of three points, and the arm itself. `ways` and `longs` are
    how the feathers point and how long they are at each of the three."""
    arm, ways = np.array(arm, float), unit(np.array(ways, float))
    lengths = np.linalg.norm(np.diff(arm, axis=0), axis=1)
    whole = lengths.sum()
    at = np.array([0, lengths[0] / whole, 1.0])
    corner = arm[1] * 2 - (arm[0] + arm[2]) / 2 # A bend through the wrist, not a corner.

    def along(t):
        u = np.interp(t, at, [0, 0.5, 1])
        return ((1 - u) ** 2 * arm[0] + 2 * u * (1 - u) * corner + u * u * arm[2]) * 0.65 + 0.35 * np.array([np.interp(t, at, arm[:, i]) for i in range(3)])

    normal = unit(normal)
    points, faces, count = [], [], 0
    for row, (share, off, gap) in enumerate(((1.0, 0.0, 0.56), (0.6, 0.022, 0.55), (0.36, 0.042, 0.52), (0.2, 0.06, 0.5), (0.11, 0.072, 0.5))):
        n = int(whole / (wide * gap * (1 - 0.15 * row)))
        for i in range(n + 1):
            t = i / n
            way = unit(np.array([np.interp(t, at, ways[:, k]) for k in range(3)]))
            long = np.interp(t, at, longs) * share * (1 + 0.05 * np.sin(i * 2.7 + row))
            turned = np.sign(np.dot(np.cross(way, normal), arm[0] - arm[2]))
            p, f = feather(along(t) + normal * (off + 0.006 * (i % 2)) + way * 0.015 * row, way, long, wide * (1.08 - 0.15 * row), normal, 0.10, turned * 0.10 * t)
            points.append(p)
            faces.append(f + count)
            count += len(p)
    blades = trimesh.Trimesh(np.concatenate(points), np.concatenate(faces), process=False)
    t = np.linspace(0, 1, 26)
    bone = bar(np.array([along(x) for x in t]) + normal * 0.03, np.interp(t, [0, 0.2, 0.5, 1], [0.05, 0.062, 0.05, 0.016]) * wide / 0.15, 12)
    return trimesh.util.concatenate([blades, bone])


def placed(body, bone, points):
    return body.at[bone] + (np.asarray(points) - body.head(bone)) @ body.turned[bone].T


def hand(body, mark):
    """The middle of a closed hand, and which way it points."""
    wrist = body.at["wrist." + mark]
    knuckle = body.at["finger3-1." + mark]
    tip = body.at["finger3-2." + mark]
    return (knuckle * 0.6 + tip * 0.4) + (wrist - knuckle) * 0.1, unit(knuckle - wrist)


def beard(long):
    def make(body):
        chin = body.head("head") + [0, 0.008, 0.1]
        pieces = []
        rng = np.random.default_rng(3)
        for i in range(64):
            a = (i % 16) / 15 * 2 - 1
            depth = i // 16
            root = chin + np.array([a * 0.056, 0.045 * abs(a) ** 1.5 + 0.012 * depth, -0.055 * abs(a) ** 1.6 - 0.012 * depth + 0.005])
            part = np.sign(a) if a else 1
            t = np.linspace(0, 1, 8)
            l = long * (1 - 0.35 * abs(a)) * rng.uniform(0.75, 1.05)
            path = root + np.stack([a * 0.02 * t + part * 0.022 * t ** 1.4 * long / 0.3 + 0.007 * np.sin(t * 9 + i), -l * t, 0.02 * np.sin(t * 2.4) - 0.02 * t], 1)
            pieces.append(bar(path, 0.0105 * (1 - 0.75 * t) + 0.002, 6))
        whole = trimesh.util.concatenate(pieces)
        whole.vertices = placed(body, "head", whole.vertices)
        # The rest hangs down by itself, whichever way the head bends.
        return whole
    return make


def more_arms(person, poses):
    """More pairs of arms on the same shoulders, for Briareus, who had a hundred."""
    from body import Body, _WEIGHTS, triangles

    def make(body):
        parts = []
        share = None
        for i, (left, right) in enumerate(poses):
            other = Body(**person)
            p = other.pose({"arm_l": left, "arm_r": right, "curl_l": 0.2 + 0.2 * i, "curl_r": 0.6 - 0.2 * i})
            if share is None:
                share = np.zeros(len(p))
                for bone, rows in _WEIGHTS.items():
                    if bone.startswith(("upperarm", "lowerarm", "wrist", "metacarpal", "finger", "shoulder")):
                        for k, w in rows:
                            share[int(k)] += w
            faces = triangles("body")
            faces = faces[(share[faces] > 0.35).all(1)]
            for mark, side in ((".L", 1), (".R", -1)):
                mine = faces[(other.rest[faces][:, :, 0] * side > 0).all(1)]
                arm = trimesh.Trimesh((p - other.at["upperarm01" + mark]) * 0.94 + body.at["upperarm01" + mark] + body.turned["spine02"] @ np.array([-side * 0.03, -0.07 * i, -0.05]), mine, process=False)
                arm.remove_unreferenced_vertices()
                parts.append(arm)
        return trimesh.util.concatenate(parts)
    return make


def veil(long=0.46, open_=62):
    """A cloth over the head that leaves the face free and falls on the shoulders in folds."""
    def make(body):
        middle = body.at["head"] + body.turned["head"] @ np.array([0, 0.10, 0.02])
        turned = body.turned["head"]
        na, nt = 64, 26
        a = np.radians(np.linspace(open_ - 180, 180 - open_, na)) + np.pi # From one side of the face round the back.
        points = []
        for i, x in enumerate(a):
            for t in np.linspace(0, 1, nt):
                if t < 0.45: # Round the skull.
                    b = t / 0.45 * np.pi / 2
                    q = np.array([np.sin(x) * 0.098 * np.sin(b), 0.128 * np.cos(b), np.cos(x) * 0.122 * np.sin(b) - 0.004])
                    # Toward the face the cloth comes forward to the hairline.
                    q[2] += 0.05 * np.sin(b) * np.clip(np.cos(x) + 0.7, 0, 1)
                    p = middle + turned @ q
                else:
                    u = (t - 0.45) / 0.55
                    fold = np.sin(x * 11 + 0.7) * 0.02 * u + np.sin(x * 23) * 0.008 * u
                    r = 0.102 + (0.17 - 0.02 * np.cos(x)) * u ** 1.25 + fold
                    q = np.array([np.sin(x) * r, 0, np.cos(x) * (r * 1.02 + 0.018) + 0.045 * np.clip(np.cos(x) + 0.7, 0, 1) * (1 - u)])
                    p = middle + turned @ (q * (1 - u)) + q * u + [0, -long * u ** 0.9, -0.03 * u]
                points.append(p)
        f = [[i * nt + j, i * nt + j + 1, (i + 1) * nt + j + 1] for i in range(na - 1) for j in range(nt - 1)] + [[i * nt + j, (i + 1) * nt + j + 1, (i + 1) * nt + j] for i in range(na - 1) for j in range(nt - 1)]
        made = trimesh.Trimesh(np.array(points), f, process=False)
        out = ((made.triangles_center - middle) * made.face_normals).sum(1).mean()
        if out < 0:
            made.invert()
        return made
    return make


def helmet(body):
    head = body.head("head") + [0, 0.105, 0.02]
    cap = trimesh.creation.icosphere(4, 1.0)
    p = cap.vertices * [0.103, 0.118, 0.128]
    keep = ~((p[:, 1] < -0.02) & (p[:, 2] > 0.02)) & (p[:, 1] > -0.085)
    cap.vertices = p
    cap.update_faces(keep[cap.faces].all(1))
    brim = bar([[-0.105, -0.02, 0.0], [-0.09, 0.0, 0.085], [0, 0.02, 0.145], [0.09, 0.0, 0.085], [0.105, -0.02, 0.0]], 0.012, 8, up=(0, 1, 0))
    a = np.linspace(-0.4, 2.6, 26)
    crest = []
    for i, x in enumerate(a):
        root = np.array([0, np.sin(x + 0.5) * 0.12, np.cos(x + 0.5) * 0.13])
        crest.append(bar([root, root * 1.35, root * 1.62 + [0, 0, -0.02]], [0.013, 0.012, 0.006], 6))
    whole = trimesh.util.concatenate([cap, brim, *crest])
    whole.vertices = placed(body, "head", whole.vertices + head)
    return whole


def shield(body):
    at, _ = hand(body, "L")
    disc = trimesh.creation.icosphere(4, 1.0)
    p = disc.vertices * [0.07, 0.42, 0.42]
    ring = np.hypot(p[:, 1], p[:, 2])
    p[:, 0] += 0.02 * np.exp(-((ring - 0.36) / 0.02) ** 2) * np.sign(p[:, 0]) + 0.05 * np.exp(-(ring / 0.06) ** 2) * np.sign(p[:, 0])
    a = np.arctan2(p[:, 1], p[:, 2])
    p[:, 0] += 0.012 * np.cos(a * 8) * np.exp(-((ring - 0.2) / 0.09) ** 2) * np.sign(p[:, 0])
    disc.vertices = p + at + [0.08, 0.0, -0.1]
    return disc


def rod(where, long):
    """A spear or a pole in the hand, or the bolt that struck the breast."""
    def make(body):
        if where == "chest":
            at = body.at["spine01"] + body.turned["spine01"] @ np.array([0.03, 0, 0.1])
            way = unit((0.55, 0.75, 0.35))
            return trimesh.util.concatenate([bar([at, at + way * long], 0.022, 8), *[feather(at + way * long * (0.8 + 0.03 * i), way * 0.6 + np.array(s) * 0.5, 0.25, 0.07, (0, 0, 1))[0:0] or trimesh.Trimesh(*feather(at + way * long * (0.75 + 0.04 * i), way * 0.9 + np.array(s) * 0.5, 0.3, 0.08, (0, 0, 1)), process=False) for i in range(5) for s in ((0.5, -0.4, 0), (-0.5, 0.4, 0))]])
        at, _ = hand(body, where)
        lean = unit((-0.02, 1, 0.05))
        low = at - lean * min(long * 0.42, at[1] if body.at["root"][1] > 0.6 and at[1] > 1 else 0.7)
        return bar([low, low + lean * long], 0.019, 8)
    return make


def sword(long, at, way=(0, -0.03, 1)):
    def make(body):
        w = unit(way)
        a = np.array(at, float)
        side = np.array([1.0, 0, 0])
        blade = bar([a + w * long * t for t in (0, 0.1, 0.5, 0.88, 1.0)], [0.034, 0.036, 0.033, 0.026, 0.002], 4, 0.3, up=np.cross(side, w))
        guard = bar([a - side * 0.13, a, a + side * 0.13], [0.013, 0.02, 0.013], 8)
        grip = bar([a, a - w * 0.17], 0.017, 8)
        knob = trimesh.creation.icosphere(2, 0.032)
        knob.vertices += a - w * 0.19
        return trimesh.util.concatenate([blade, guard, grip, knob])
    return make


def lily(mark):
    def make(body):
        at, _ = hand(body, mark)
        t = np.linspace(-0.25, 0.8, 9)
        stem = np.stack([at[0] + 0.05 * t ** 2, at[1] + t, at[2] + 0.03 * np.sin(t * 3)], 1)
        parts = [bar(stem, 0.009, 7)]
        for i, (u, side) in enumerate(((0.8, 0.0), (0.62, 1.0), (0.5, -1.0), (0.36, 1.0))):
            root = np.array([np.interp(u, t, stem[:, k]) for k in range(3)])
            way = unit((side * 0.9, 0.8, 0.35))
            for k in range(6):
                a = k * np.pi / 3
                x = unit(np.cross(way, (0.3, 0.2, 1)))
                y = np.cross(way, x)
                out = x * np.cos(a) + y * np.sin(a)
                parts.append(trimesh.Trimesh(*feather(root, way + out * 0.5, 0.15, 0.05, way * 0.6 - out, -0.35), process=False))
        for u in np.linspace(-0.15, 0.4, 8):
            root = np.array([np.interp(u, t, stem[:, k]) for k in range(3)])
            parts.append(trimesh.Trimesh(*feather(root, (np.cos(u * 40), 0.7, np.sin(u * 40)), 0.17, 0.03, (0, 1, 0.2), 0.3), process=False))
        return trimesh.util.concatenate(parts)
    return make


def harp(mark):
    def make(body):
        at, _ = hand(body, mark)
        c = at + np.array([0.02, 0.12, 0.1])
        t = np.linspace(-1, 1, 13)
        frame = np.stack([t * 0, 0.3 * t ** 2 - 0.16 + 0.12 * np.abs(t) ** 6, 0.2 * np.sin(t * 1.45)], 1)
        top = [[0, 0.24, -0.2], [0, 0.27, 0], [0, 0.24, 0.2]]
        parts = [bar(c + frame, 0.022 + 0.012 * (1 - np.abs(t)), 8), bar(c + np.array(top), 0.018, 8)]
        parts += [bar([c + [0, -0.13, z * 0.4], c + [0, 0.25, z]], 0.004, 5) for z in np.linspace(-0.14, 0.14, 8)]
        return trimesh.util.concatenate(parts)
    return make


def trumpet(body):
    a, _ = hand(body, "R")
    b, _ = hand(body, "L")
    mouth = body.at["head"] + body.turned["head"] @ np.array([0, 0.035, 0.13])
    way = unit(b * 0.8 + a * 0.2 - mouth + [0, 0.08, 0])
    return bar([mouth + way * x for x in (0, 0.03, 0.06, 0.6, 1.0, 1.15, 1.24)], [0.016, 0.01, 0.011, 0.015, 0.03, 0.055, 0.1], 14)


def tambourine(body):
    at, _ = hand(body, "L")
    a = np.linspace(0, 2 * np.pi, 29)
    ring = np.stack([np.sin(a) * 0.05, np.cos(a) * 0.17, np.sin(a) * 0.17], 1) + at + [0, 0.12, 0]
    skin = trimesh.creation.icosphere(3, 1.0)
    skin.vertices = skin.vertices * [0.012, 0.16, 0.16] + at + [0, 0.12, 0]
    return trimesh.util.concatenate([bar(ring, 0.017, 7), skin])


def boulder(seed, at, size):
    """A stone broken out of the cliff: flat faces with worn edges, and a crack or two."""
    ball = trimesh.creation.icosphere(6, 1.0)
    p = ball.vertices.copy()
    ways = unit(np.random.default_rng(seed).normal(size=(17, 3)))
    faces = np.stack([(0.62 + 0.30 * ((i * 7) % 5) / 5) / np.maximum(p @ w, 0.05) for i, w in enumerate(ways)] + [np.full(len(p), 1.08)])
    r = -np.log(np.exp(-faces * 38).sum(0)) / 38 # The nearest of them, with the edges between worn round.
    p = p * r[:, None]
    chips = np.maximum(noise(p + seed * 5, 0.30, seed + 4, 3) - 0.25, 0) * 0.16
    cracks = np.minimum(np.abs(noise(p * [0.6, 1.5, 0.8] + seed, 0.9, seed + 2, 2)) / 0.035, 1)
    p *= (1 + 0.035 * noise(p + seed * 3, 0.5, seed, 4) - chips - 0.045 * (1 - cracks) ** 2)[:, None]
    return trimesh.Trimesh(p * size + np.asarray(at), ball.faces, process=False)


def web_legs(root):
    """Eight jointed legs and a spider's belly, spread flat behind her."""
    parts = []
    belly = trimesh.creation.icosphere(4, 1.0)
    belly.vertices = belly.vertices * [0.3, 0.42, 0.22] + root + [0, -0.42, 0.0]
    parts.append(belly)
    for side in (-1, 1):
        for i, a in enumerate((62, 28, -8, -46)):
            w = np.array([side * np.cos(np.radians(a)), np.sin(np.radians(a)), 0])
            up = np.array([0, 0, 1.0])
            s = root + [side * 0.12, -0.08 - 0.1 * i, 0.02]
            knee = s + w * 0.62 + up * 0.3 + [0, 0.16, 0]
            ankle = s + w * 1.05 + up * 0.12 - [0, 0.08, 0]
            foot = s + w * 1.35 - [0, 0.25, 0]
            parts.append(bar([s, (s + knee) / 2 + up * 0.03, knee, (knee + ankle) / 2, ankle, foot], [0.05, 0.055, 0.045, 0.036, 0.028, 0.008], 8))
    return trimesh.util.concatenate(parts)


# Beasts, melted together from simple shapes, with heads scanned or sculpted by others (Poly Haven, CC0).

def _model(name):
    import importlib
    scene = trimesh.load(ROOT / f"art/models/{name}/{name}.gltf")
    mesh = scene.to_geometry()
    return trimesh.Trimesh(mesh.vertices, mesh.faces, process=True)


def _melt(balls, k=0.05, cell=0.022, legs=(), folds=None):
    """Tapered bars melted into one skin. Each is (a, b, radius a, radius b). The legs melt less, so they stay lean."""
    from skimage.measure import marching_cubes
    ends = np.array([[*a, *b] for a, b, *_ in list(balls) + list(legs)])
    low, high = np.minimum(ends[:, :3], ends[:, 3:]).min(0) - 0.45, np.maximum(ends[:, :3], ends[:, 3:]).max(0) + 0.45
    axes = [np.arange(low[i], high[i], cell) for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)

    def blend(bars, k):
        total = np.zeros(len(grid))
        for a, b, ra, rb in bars:
            a, b = np.array(a, float), np.array(b, float)
            ab = b - a
            t = np.clip((grid - a) @ ab / max(ab @ ab, 1e-9), 0, 1)
            d = np.linalg.norm(grid - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)
            total += np.exp(-np.clip(d / k, -40, 40))
        return -k * np.log(np.maximum(total, 1e-17))

    d = blend(balls, k)
    if legs:
        e = blend(legs, 0.011)
        h = np.clip(0.5 + 0.5 * (e - d) / 0.05, 0, 1)
        d = e + (d - e) * h - 0.05 * h * (1 - h)
    if folds is not None:
        d = d + folds(grid)
    points, faces, _, _ = marching_cubes(d.reshape([len(a) for a in axes]), 0.0)
    mesh = trimesh.Trimesh(points * cell + low, faces[:, ::-1], process=True)
    mesh = max(mesh.split(only_watertight=False), key=lambda m: len(m.faces))
    if mesh.volume < 0:
        mesh.invert()
    trimesh.smoothing.filter_taubin(mesh, iterations=5)
    return mesh


def _legs(front, back, thin=1.0):
    """Four legs, each a list of points from the shoulder or hip down to the hoof."""
    parts = []
    for path, sizes in [(p, (0.15, 0.085, 0.05, 0.032, 0.041, 0.03)) for p in front] + [(p, (0.21, 0.125, 0.056, 0.034, 0.043, 0.031)) for p in back]:
        for i, (a, b, ra, rb) in enumerate(zip(path[:-1], path[1:], sizes[:-1], sizes[1:])):
            parts.append((a, b, ra * thin, rb * thin))
        # The knee or hock, and the sinew behind the shin.
        parts.append((path[2], path[2], sizes[2] * 1.12 * thin, sizes[2] * 1.12 * thin))
        back_of = np.array([0, 0, -0.03])
        parts.append((np.array(path[2]) + back_of, np.array(path[4]) + back_of * 0.7, 0.018 * thin, 0.016 * thin))
        end = np.array(path[-1])
        way = unit(end - np.array(path[-2])) * 0.5 + [0, -0.5, 0.12]
        parts.append((end, end + way * 0.075, 0.042 * thin, 0.062 * thin))
    return parts


def _dents(marks):
    """Lines pressed into the skin, where one muscle ends and the next begins: (from, to, deep, wide), on both sides."""
    def make(p):
        d = np.zeros(len(p))
        q = np.column_stack([np.abs(p[:, 0]), p[:, 1:]])
        for a, b, deep, wide in marks:
            a, b = np.array(a, float), np.array(b, float)
            ab = (b - a)[1:]
            t = np.clip((q[:, 1:] - a[1:]) @ ab / (ab @ ab), 0, 1)
            far = np.linalg.norm(q[:, 1:] - a[1:] - t[:, None] * ab, axis=1)
            d += deep * np.exp(-(far / wide) ** 2) * (q[:, 0] > 0.05)
        return d
    return make


def horse(step=0):
    """A stepping horse, 1.6 m at the withers, that faces +Z. The mane and head are those of a carved one."""
    x = 0.16
    f1 = [(x, 1.14, 0.5), (x + 0.03, 0.86, 0.66), (x, 0.66, 1.0), (x, 0.42, 0.9), (x, 0.35, 0.86), (x, 0.27, 0.93)]     # Lifted.
    f2 = [(-x, 1.14, 0.48), (-x - 0.03, 0.88, 0.48), (-x, 0.52, 0.47), (-x, 0.25, 0.42), (-x, 0.17, 0.41), (-x, 0.09, 0.47)]
    b1 = [(x, 1.16, -0.6), (x + 0.04, 0.86, -0.46), (x, 0.6, -0.84), (x, 0.28, -0.83), (x, 0.18, -0.82), (x, 0.09, -0.75)]
    b2 = [(-x, 1.16, -0.6), (-x - 0.04, 0.86, -0.38), (-x, 0.6, -0.6), (-x, 0.3, -0.42), (-x, 0.2, -0.36), (-x, 0.1, -0.29)]
    if step:
        f1, f2, b1, b2 = ([(-a, b, c) for a, b, c in path] for path in (f1, f2, b1, b2))
    trunk = [((0, 1.2, 0.4), (0, 1.12, 0.0), 0.25, 0.27), ((0, 1.12, 0.0), (0, 1.2, -0.46), 0.27, 0.23), ((0, 1.36, 0.34), (0, 1.34, -0.45), 0.13, 0.17),
             ((0.09, 1.12, 0.56), (-0.09, 1.12, 0.56), 0.16, 0.16), ((0, 1.24, 0.46), (0, 1.62, 0.76), 0.2, 0.125), ((0, 1.62, 0.76), (0, 1.74, 0.86), 0.125, 0.09), ((0.11, 1.2, -0.6), (-0.11, 1.2, -0.6), 0.17, 0.17)]
    dents = _dents([((0, 1.42, 0.2), (0, 0.98, 0.42), 0.022, 0.05), ((0, 1.35, -0.3), (0, 0.95, -0.26), 0.022, 0.05), ((0, 1.5, 0.52), (0, 1.12, 0.62), 0.016, 0.04), ((0, 1.24, -0.62), (0, 0.82, -0.62), 0.014, 0.035),
                    *[((0, 1.3, z), (0, 1.0, z - 0.06), 0.006, 0.02) for z in (0.1, 0.02, -0.06, -0.14)]])
    body = _melt(trunk, 0.03, 0.019, _legs([f1, f2], [b1, b2]), dents)
    tail = []
    for i in range(22):
        a = i / 21 * 2 - 1
        t = np.linspace(0, 1, 11)
        tail.append(bar(np.stack([a * 0.05 + a * 0.09 * t + 0.03 * np.sin(t * 7 + i), 1.34 + 0.1 * np.sin(t * 3) - (0.85 + 0.1 * np.sin(i * 2.2)) * t ** 1.5, -0.8 - 0.4 * np.sin(t * 2.3) - 0.04 * np.cos(i * 2 + t * 5)], 1), 0.03 * np.sin(np.pi * np.minimum(t * 0.95 + 0.15, 1)) + 0.005, 6))
    head = _model("horse_head")
    keep = head.vertices[:, 1] > 0.15
    head.update_faces(keep[head.faces].all(1))
    head.remove_unreferenced_vertices()
    p = (head.vertices - [0, 0.06, 0]) * 2.5
    a = np.radians(20)
    p = p @ np.array([[1, 0, 0], [0, np.cos(a), np.sin(a)], [0, -np.sin(a), np.cos(a)]])
    head.vertices = p + [0, 1.26, 0.62]
    cloth = trimesh.creation.icosphere(5, 1.0)
    q = cloth.vertices * [0.315, 0.36, 0.38] + [0, 1.17, -0.06]
    q[:, 0] *= 1 + 0.02 * np.sin(q[:, 2] * 34)
    cloth.vertices = q
    cloth.update_faces((q[:, 1] > 0.93 + 0.03 * np.cos(q[:, 2] * 40))[cloth.faces].all(1))
    rein = [bar([[side * 0.1, 1.78, 1.12], [side * 0.17, 1.66, 0.8], [side * 0.1, 1.55, 0.25]], 0.011, 6) for side in (-1, 1)]
    return trimesh.util.concatenate([body, head, cloth, *rein, *tail])


def rearing():
    """The rearing horse, off its plinth, 2.6 m tall. It faces +Z."""
    mesh = _model("horse_statue_01")
    keep = mesh.vertices[:, 1] > 0.0245
    mesh.update_faces(keep[mesh.faces].all(1))
    mesh.remove_unreferenced_vertices()
    p = (mesh.vertices - [0, 0.0245, 0]) * 13.0
    mesh.vertices = np.stack([p[:, 2], p[:, 1], -p[:, 0]], 1)
    return mesh


def ox(step=0):
    x = 0.2
    f1 = [(x, 0.95, 0.5), (x + 0.02, 0.74, 0.56), (x, 0.48, 0.68), (x, 0.26, 0.62), (x, 0.18, 0.61), (x, 0.09, 0.66)]
    f2 = [(-x, 0.95, 0.5), (-x - 0.02, 0.74, 0.46), (-x, 0.46, 0.4), (-x, 0.24, 0.3), (-x, 0.16, 0.29), (-x, 0.08, 0.34)]
    b1 = [(x, 1.0, -0.6), (x + 0.04, 0.76, -0.48), (x, 0.5, -0.76), (x, 0.24, -0.76), (x, 0.16, -0.75), (x, 0.08, -0.7)]
    b2 = [(-x, 1.0, -0.6), (-x - 0.04, 0.76, -0.42), (-x, 0.5, -0.56), (-x, 0.26, -0.42), (-x, 0.18, -0.38), (-x, 0.09, -0.32)]
    if step:
        f1, f2, b1, b2 = ([(-a, b, c) for a, b, c in path] for path in (f1, f2, b1, b2))
    trunk = [((0, 1.0, 0.4), (0, 0.9, -0.05), 0.31, 0.33), ((0, 0.9, -0.05), (0, 1.02, -0.5), 0.33, 0.27), ((0, 1.26, 0.44), (0, 1.22, -0.5), 0.12, 0.12), ((0, 1.12, 0.5), (0, 1.12, 0.8), 0.24, 0.19), ((0, 0.98, 0.62), (0, 0.72, 0.72), 0.15, 0.06),
             ((0.12, 1.12, -0.62), (-0.12, 1.12, -0.62), 0.14, 0.14), ((0, 1.24, -0.76), (0, 0.9, -0.92), 0.034, 0.026), ((0, 0.9, -0.92), (0, 0.6, -0.94), 0.026, 0.02), ((0, 0.6, -0.94), (0, 0.4, -0.93), 0.05, 0.02)]
    dents = _dents([((0, 1.3, 0.2), (0, 0.85, 0.36), 0.024, 0.05), ((0, 1.25, -0.32), (0, 0.8, -0.26), 0.026, 0.06), *[((0, 1.2, z), (0, 0.8, z - 0.07), 0.01, 0.024) for z in (0.12, 0.03, -0.06, -0.15)],
                    ((0, 1.2, 0.62), (0, 0.85, 0.74), 0.012, 0.025), ((0, 1.2, 0.72), (0, 0.85, 0.82), 0.012, 0.025)])
    body = _melt(trunk, 0.035, 0.019, _legs([f1, f2], [b1, b2], 1.15), dents)
    head = _model("bull_head")
    keep = head.vertices[:, 1] > 0.1
    head.update_faces(keep[head.faces].all(1))
    head.remove_unreferenced_vertices()
    p = (head.vertices - [0, 0.25, -0.02]) * 1.75
    a = np.radians(14)
    p = p @ np.array([[1, 0, 0], [0, np.cos(a), np.sin(a)], [0, -np.sin(a), np.cos(a)]])
    head.vertices = p + [0, 1.12, 1.0]
    yoke = bar([[-0.5, 1.33, 0.62], [-0.2, 1.34, 0.62], [0, 1.36, 0.62], [0.2, 1.34, 0.62], [0.5, 1.33, 0.62]], 0.045, 10)
    return trimesh.util.concatenate([body, head, yoke])


def eagle(wide=1.3):
    """An eagle on a standard, its wings raised, on a ball. Its feet are at 0, and it faces +Z."""
    s = wide / 1.3
    body = _melt([((0, 0.32, 0), (0, 0.62, 0.05), 0.12, 0.13), ((0, 0.62, 0.05), (0, 0.8, 0.08), 0.11, 0.065), ((0, 0.86, 0.1), (0, 0.85, 0.16), 0.068, 0.045), ((0, 0.85, 0.18), (0, 0.79, 0.245), 0.028, 0.006),
                  ((0.06, 0.3, 0.02), (0.07, 0.08, 0.05), 0.06, 0.025), ((-0.06, 0.3, 0.02), (-0.07, 0.08, 0.05), 0.06, 0.025), ((0, 0.3, -0.04), (0, 0.05, -0.16), 0.08, 0.04)], 0.02, 0.014)
    parts = [body]
    for side in (-1, 1):
        root = np.array([side * 0.08, 0.66, -0.04])
        parts.append(feathers([root, root + [side * 0.26, 0.26, -0.06], root + [side * 0.52, 0.5, -0.08]], [(side * 0.2, -1, 0), (side * 0.55, -0.85, 0), (side * 0.95, -0.1, 0)], [0.42, 0.52, 0.5], (0, 0, 1), 0.095))
    ball = trimesh.creation.icosphere(3, 0.1)
    ball.vertices += [0, -0.02, 0.03]
    parts.append(ball)
    whole = trimesh.util.concatenate(parts)
    whole.vertices *= s
    return whole
