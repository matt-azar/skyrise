"""The Sun: who holds the first taper out, and the twenty-four wise as gilded statues."""
import numpy as np
import trimesh

DOWN = (0, -1, 0)
STAND = {"leg_l": ((0.1, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.16), (-0.02, -1, -0.12))}
LAP = {"leg_l": ((0.24, -0.06, 1), (0.05, -1, 0.1)), "leg_r": ((-0.22, -0.1, 1), (-0.02, -1, -0.1)), "foot_l": (0.1, -0.1, 1), "foot_r": (-0.1, -0.1, 1)}


def _placed(body, bone, points):
    return body.at[bone] + (points - body.head(bone)) @ body.turned[bone].T


def _skull(body):
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    p = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    return top, (p.min(0) + p.max(0)) / 2


def _spun(outline, n=48):
    outline = np.array(outline, float)
    k = len(outline)
    a = np.arange(n) * 2 * np.pi / n
    p = np.stack([np.outer(np.sin(a), outline[:, 0]), np.tile(outline[:, 1], (n, 1)), np.outer(np.cos(a), outline[:, 0])], -1).reshape(-1, 3)
    f = []
    for i in range(n):
        j = (i + 1) % n
        for b in range(k - 1):
            f += [[i * k + b, j * k + b, j * k + b + 1], [i * k + b, j * k + b + 1, i * k + b + 1]]
    return trimesh.Trimesh(p, f, process=False)


def _lay(mesh, z=(0, 0, 1), up=(0, 1, 0), at=(0, 0, 0)):
    """Turns a thing so that its +Z looks along z."""
    z = np.asarray(z, float) / np.linalg.norm(z)
    x = np.cross(up, z)
    x /= np.linalg.norm(x)
    mesh.vertices = mesh.vertices @ np.array([x, np.cross(z, x), z]) + np.asarray(at, float)
    return mesh


def halo(body):
    """A disc of gold leaf behind the head, with rings and rays pressed into it."""
    n, rows = 96, [0.0, 0.03, 0.06, 0.09, 0.115, 0.125, 0.135, 0.15, 0.165, 0.175, 0.185, 0.195]
    p, f = [], []
    for i in range(n):
        a = 2 * np.pi * i / n
        for r in rows:
            z = 0.010 * (r > 0.12) * (r < 0.14) + 0.012 * (r > 0.17) + 0.007 * (0.5 + 0.5 * np.cos(a * 24)) * (0.05 < r < 0.12) + 0.006 * (0.5 + 0.5 * np.cos(a * 48)) * (0.14 < r < 0.17)
            p.append([np.sin(a) * r * 1.12, np.cos(a) * r * 1.12, z])
        p.append([np.sin(a) * 0.195 * 1.12, np.cos(a) * 0.195 * 1.12, -0.012])
        p.append([0, 0, -0.012])
    k = len(rows) + 2
    for i in range(n):
        j = (i + 1) % n
        for b in range(k - 1):
            f += [[i * k + b, i * k + b + 1, j * k + b + 1], [i * k + b, j * k + b + 1, j * k + b]]
    top, middle = _skull(body)
    disc = trimesh.Trimesh(p, f, process=False)
    disc.vertices += [middle[0], top - 0.09, middle[2] - 0.135]
    disc.vertices = _placed(body, "head", disc.vertices)
    return disc


def crown(body):
    top, middle = _skull(body)
    points, faces, n = [], [], 48
    for i in range(n):
        a = 2 * np.pi * i / n
        high = 0.04 + 0.08 * (0.5 + 0.5 * np.cos(a * 8)) ** 2
        for out, up in ((1.0, -0.012), (1.08, 0.0), (1.03, 0.022), (1.12, high), (1.02, high), (0.97, -0.012)):
            points.append([middle[0] + np.sin(a) * 0.092 * out, top - 0.078 + up, middle[2] + np.cos(a) * 0.112 * out])
    for i in range(n):
        for k in range(6):
            a, b, c, d = i * 6 + k, (i + 1) % n * 6 + k, (i + 1) % n * 6 + (k + 1) % 6, i * 6 + (k + 1) % 6
            faces += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(_placed(body, "head", np.array(points)), faces, process=False)


def mitre(body):
    """Two pointed leaves on a band."""
    top, middle = _skull(body)
    n, m = 48, 10
    p, f = [], []
    for i in range(n):
        a = 2 * np.pi * i / n
        peak = 0.10 + 0.17 * np.clip(1 - np.abs(np.sin(a)) * 1.05, 0, 1) ** 0.75
        for k in range(m):
            t = k / (m - 1)
            wide = 1.06 + 0.10 * np.sin(t * 2.2) - 0.62 * t ** 3 * np.abs(np.cos(a)) * (peak / 0.27)
            band = 0.05 * (t < 0.2) + 0.05 * (abs(np.sin(a)) < 0.12) * (t < 0.9)
            p.append([middle[0] + np.sin(a) * 0.094 * (wide + band), top - 0.075 + peak * t, middle[2] + np.cos(a) * 0.113 * (wide + band)])
    for i in range(n):
        j = (i + 1) % n
        for k in range(m - 1):
            f += [[i * m + k, j * m + k, j * m + k + 1], [i * m + k, j * m + k + 1, i * m + k + 1]]
    return trimesh.Trimesh(_placed(body, "head", np.array(p)), f, process=False)


def _palm(body, side):
    a, b = body.at["wrist." + side], body.at["finger3-1." + side]
    return a * 0.25 + b * 0.75


def crozier(side="L"):
    def made(body):
        x, _, z = _palm(body, side)
        t = np.linspace(0, 1, 60)
        curl = [(0.115 * (1 - u * 0.78) * np.array([np.cos(np.pi - u * 9.5), np.sin(np.pi - u * 9.5) + 0.0])) for u in t]
        path = [[x, y, z] for y in np.linspace(0.02, 1.86, 12)] + [[x + 0.115 + c[0], 1.86 + c[1], z] for c in curl]
        parts = [_tube(path, [0.0155] * 12 + list(np.linspace(0.0155, 0.007, 60)))]
        for y, r in ((1.80, 0.036), (1.74, 0.026), (1.2, 0.024), (0.4, 0.022)):
            knob = trimesh.creation.icosphere(2, r)
            knob.vertices = knob.vertices * [1, 0.7, 1] + [x, y, z]
            parts.append(knob)
        return trimesh.util.concatenate(parts)
    return made


def _tube(path, r, sides=8):
    path = np.array(path, float)
    r = np.broadcast_to(r, len(path))
    p, f = [], []
    side = np.array([0, 0, 1.0])
    for i, at in enumerate(path):
        way = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        way /= np.linalg.norm(way) + 1e-9
        side = side - way * (side @ way)
        side /= np.linalg.norm(side)
        up = np.cross(way, side)
        p += [at + (side * np.cos(a) + up * np.sin(a)) * r[i] for a in np.arange(sides) * 2 * np.pi / sides]
    for i in range(len(path) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            f += [[a, b, b + sides], [a, b + sides, a + sides]]
    return trimesh.Trimesh(p, f, process=False)


def book(side="L", open_=True, tilt=(0.0, 0.75, 0.55), wide=0.15, high=0.23, lift=(0, 0.05, 0.03)):
    """A codex lying on a palm. Open, its two leaves bow."""
    def made(body):
        n = 21
        u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
        if open_:
            z = 0.045 * np.sqrt(np.clip(np.abs(u), 0, 1)) - 0.03 * np.abs(u) + 0.0035 * (np.sin(v * 38) > 0.2) * (np.abs(np.abs(u) - 0.5) < 0.36) * (np.abs(v) < 0.82)
            x = u * wide * 1.0
        else:
            z = 0.03 + 0.006 * (np.maximum(np.abs(u), np.abs(v)) > 0.82) + 0.008 * (np.hypot(u, v * 1.4) < 0.35)
            x = u * wide * 0.55
        front = np.stack([x, v * high / 2, z], -1).reshape(-1, 3)
        back = np.stack([x * 1.05, v * high / 2 * 1.05, np.full_like(z, -0.02 if open_ else -0.03)], -1).reshape(-1, 3)
        ids = np.arange(n * n).reshape(n, n)
        a, b, c, d = ids[:-1, :-1].ravel(), ids[1:, :-1].ravel(), ids[1:, 1:].ravel(), ids[:-1, 1:].ravel()
        top = np.concatenate([np.stack([a, b, c], -1), np.stack([a, c, d], -1)])
        rim = np.concatenate([ids[:, 0], ids[-1, 1:], ids[::-1, -1][1:], ids[0, ::-1][1:]])
        k = n * n
        walls = []
        for i in range(len(rim) - 1):
            walls += [[rim[i], rim[i] + k, rim[i + 1] + k], [rim[i], rim[i + 1] + k, rim[i + 1]]]
        mesh = trimesh.Trimesh(np.concatenate([front, back]), np.concatenate([top, top[:, ::-1] + k, walls]), process=False)
        return _lay(mesh, tilt, (0, 0.6, -0.8) if tilt[1] > 0.6 else (0, 1, 0), _palm(body, side) + np.array(lift))
    return made


def scroll(body):
    """An unrolled strip that hangs from the right hand to the left."""
    a, b = _palm(body, "R"), _palm(body, "L")
    t = np.linspace(-0.08, 1.25, 40)
    path = a + (b - a) * t[:, None]
    path[:, 2] += 0.05 + 0.05 * np.sin(np.clip(t, 0, 1) * np.pi)
    path[:, 1] += -0.10 * np.sin(np.clip(t, 0, 1) * np.pi) - np.clip(t - 1, 0, 1) * 0.9
    v = np.linspace(-0.09, 0.09, 9)
    p = (path[:, None] + np.array([0, 1, 0]) * v[None, :, None]).reshape(-1, 3)
    f = []
    for i in range(39):
        for k in range(8):
            q = i * 9 + k
            f += [[q, q + 9, q + 10], [q, q + 10, q + 1]]
    f = np.array(f)
    return trimesh.Trimesh(np.concatenate([p, p - [0, 0, 0.02]]), np.concatenate([f, f[:, ::-1] + len(p)]), process=False)


def orb(body):
    ball = trimesh.creation.icosphere(3, 0.075)
    band = _tube([[np.sin(a) * 0.077, 0, np.cos(a) * 0.077] for a in np.linspace(0, 2 * np.pi, 33)], 0.008, 6)
    cross = trimesh.util.concatenate([trimesh.creation.box((0.016, 0.09, 0.016)), trimesh.creation.box((0.06, 0.016, 0.016))])
    cross.vertices += [0, 0.115, 0]
    made = trimesh.util.concatenate([ball, band, cross])
    made.vertices += _palm(body, "L") + [0, 0.09, 0.02]
    return made


def seat(body):
    y, z = body.at["root"][1] - 0.13, body.at["root"][2]
    parts = [trimesh.creation.box((0.62, y, 0.46)), trimesh.creation.box((0.70, 0.06, 0.54)), trimesh.creation.box((0.70, 0.06, 0.54))]
    parts[0].vertices += [0, y / 2, z]
    parts[1].vertices += [0, y - 0.03, z]
    parts[2].vertices += [0, 0.03, z]
    return trimesh.util.concatenate([p.subdivide().subdivide() for p in parts])


CLOAK = {"kind": "cloak", "length": 1.42}

FIGURES = {
    # She stands in the middle of the hall and holds the taper out to whoever comes.
    "d90_giver": {"seed": 18, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.74}, "pose": {**STAND, "arm_r": ((-0.28, -0.42, 0.86), (0.12, 0.42, 1)), "hand_r": (0.12, 0.75, 0.75), "curl_r": 0.9,
                  "arm_l": ((0.32, -0.9, 0.3), (-0.62, 0.12, 0.8)), "hand_l": (-0.8, 0.35, 0.35), "curl_l": 0.12, "bend": (2, -4, 0), "head": (10, -7, 0)}, "cloth": {**CLOAK, "fine": 200}, "faces": 20000},
    "d90_friar": {"body": {"old": 0.4, "weight": 0.5}, "hair": "tonsure", "pose": {**STAND, "arm_l": ((0.2, -0.9, 0.35), (-0.25, 0.05, 1)), "hand_l": (-0.1, 0.05, 1), "curl_l": 0.2, "arm_r": ((-0.4, -0.75, 0.45), (-0.1, 0.9, 0.55)), "hand_r": (0, 1, 0.1), "curl_r": 0.35,
                  "head": (12, 8, 0)}, "cloth": CLOAK, "add": [halo, book()], "faces": 7000},
    "d90_bishop": {"body": {"old": 0.8}, "hair": True, "pose": {**STAND, "arm_l": ((0.45, -0.8, 0.35), (0.12, 0.25, 0.95)), "curl_l": 0.95, "hand_l": (0, 0.1, 1), "arm_r": ((-0.35, -0.75, 0.5), (0.0, 0.95, 0.5)), "hand_r": (0, 1, 0.1), "curl_r": 0.3,
                   "head": (6, -6, 0)}, "cloth": {**CLOAK, "length": 1.46}, "add": [halo, mitre, crozier()], "faces": 8000},
    "d90_king": {"body": {"old": 0.25, "height": 1.8}, "hair": True, "pose": {**LAP, "arm_l": ((0.35, -0.8, 0.45), (0.0, 0.2, 1)), "hand_l": (0, 0.2, 1), "curl_l": 0.35, "arm_r": ((-0.3, -0.8, 0.4), (0.45, 0.45, 0.75)), "hand_r": (0.8, 0.4, 0.2), "curl_r": 0.2,
                 "head": (4, 6, 0)}, "cloth": {**CLOAK, "length": 1.3}, "add": [halo, crown, orb, seat], "faces": 8000},
    "d90_writer": {"body": {"old": 0.6}, "hair": True, "pose": {**LAP, "arm_l": ((0.25, -0.85, 0.4), (-0.35, 0.02, 0.9)), "hand_l": (-0.4, 0.0, 0.9), "curl_l": 0.2, "arm_r": ((-0.4, -0.8, 0.45), (0.45, 0.1, 0.85)), "hand_r": (0.5, -0.2, 0.8), "curl_r": 0.6,
                   "bend": (14, 0, 0), "head": (22, 0, 0)}, "cloth": {**CLOAK, "length": 1.3}, "add": [halo, seat, book(wide=0.19, high=0.28, tilt=(0, 0.85, -0.25), lift=(-0.09, 0.045, 0.03))], "faces": 8000},
    "d90_monk": {"body": {"old": 0.3, "weight": -0.3}, "hair": "tonsure", "pose": {**STAND, "arm_l": ((0.2, -0.95, 0.3), (-0.5, 0.75, 0.62)), "arm_r": ((-0.2, -0.95, 0.3), (0.5, 0.75, 0.62)), "hand_l": (-0.12, 1, 0.3), "hand_r": (0.12, 1, 0.3), "curl_l": 0.05, "curl_r": 0.05,
                 "bend": (-4, 0, 0), "head": (-16, 0, 0)}, "cloth": CLOAK, "add": [halo], "faces": 7000},
    "d90_prophet": {"body": {"old": 0.9, "weight": -0.3}, "pose": {**STAND, "arm_r": ((-0.45, -0.55, 0.6), (-0.05, 0.75, 0.75)), "hand_r": (0.1, 0.8, 0.6), "curl_r": 0.75, "arm_l": ((0.3, -0.95, 0.25), (0.05, -0.1, 1)), "hand_l": (0, 0, 1), "curl_l": 0.75,
                    "head": (4, -14, 0)}, "cloth": {"kind": "shroud", "length": 1.74, "face": True}, "add": [scroll], "faces": 8000},
    "d90_teacher": {"body": {"old": 0.5}, "hair": True, "pose": {**STAND, "arm_l": ((0.55, -0.75, 0.4), (0.45, 0.35, 0.85)), "hand_l": (0.5, 0.45, 0.75), "curl_l": 0.1, "arm_r": ((-0.5, -0.7, 0.45), (-0.25, 0.7, 0.7)), "hand_r": (-0.15, 0.9, 0.4), "curl_r": 0.15,
                    "bend": (2, 10, 0), "head": (8, 14, 0), "mouth": 0.25}, "cloth": CLOAK, "add": [halo], "faces": 7000},
    "d90_heart": {"seed": 11, "face": "calm", "beard": False, "hair": "short", "body": {"old": 0.15}, "pose": {**STAND, "arm_l": ((0.22, -1, 0.15), (-0.2, 0.05, 0.95)), "hand_l": (-0.4, 0.3, 0.8), "curl_l": 0.45, "arm_r": ((-0.35, -0.9, 0.3), (0.72, 0.5, 0.55)), "hand_r": (0.95, 0.3, 0.05), "curl_r": 0.12,
                  "head": (10, -14, 4)}, "cloth": CLOAK, "add": [halo, book(open_=False, tilt=(-0.25, 0.25, 1), lift=(-0.02, 0.09, 0.045))], "faces": 7000},
}
