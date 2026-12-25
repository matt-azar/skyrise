"""86: those who walk in the fire, the angel before it, and the procession in the garden."""
import numpy as np
import trimesh

DOWN = (0, -1, 0)


def _placed(body, bone, points):
    return body.at[bone] + (points - body.head(bone)) @ body.turned[bone].T


def feather(root, way, across, up, long, wide, bow=0.12):
    """One feather with a rib: a narrow leaf, bent a little."""
    t = np.array([0, 0.12, 0.35, 0.6, 0.8, 0.93, 1.0])
    w = np.array([0.35, 0.75, 1.0, 1.0, 0.85, 0.5, 0.08]) * wide / 2
    points, faces = [], []
    for a, b in zip(t, w):
        middle = root + way * a * long + up * (bow * long * a * (1 - a) * 2 - 0.10 * long * a * a)
        points += [middle - across * b, middle + up * b * 0.35, middle + across * b]
    for i in range(len(t) - 1):
        a = i * 3
        faces += [[a, a + 1, a + 4], [a, a + 4, a + 3], [a + 1, a + 2, a + 5], [a + 1, a + 5, a + 4]]
    return np.array(points), np.array(faces)


def wing(root, out, up, long, spread=1.0, rows=((15, 0.80), (17, 0.46), (19, 0.25), (21, 0.13)), front=None, side=1.0):
    """A wing from its shoulder. `out` is away from the body and `up` toward its height. `spread` from 0 (folded) to 1."""
    out, up = np.asarray(out, float) / np.linalg.norm(out), np.asarray(up, float)
    up = up - out * (up @ out)
    up /= np.linalg.norm(up)
    front = np.cross(out, up) * side if front is None else np.asarray(front, float)
    bone = np.array([(0, 0), (0.14, 0.20), (0.30, 0.42), (0.46, 0.56), (0.62, 0.58), (0.74, 0.50)]) * [0.55 + 0.45 * spread, 1.25 - 0.25 * spread] * long
    s = np.linspace(0, 1, len(bone))
    at = lambda t: np.array([np.interp(t, s, bone[:, 0]), np.interp(t, s, bone[:, 1])])
    points, faces, base = [], [], 0
    for r, (count, size) in enumerate(rows):
        for i in range(count):
            t = (i + 0.5) / count
            a = np.radians(-104 + (18 + 118 * spread) * t ** 1.5 + (6 - 12 * spread) * np.sin(t * 9))
            flat = at(t) + [0, -0.012 * long * r]
            w = out * np.cos(a) + up * np.sin(a)
            length = long * size * (0.66 + 0.5 * np.sin(np.pi * (0.18 + 0.72 * t)) - 0.12 * (1 - t))
            root_ = root + out * flat[0] + up * flat[1] + front * (0.012 + 0.016 * r) * long + front * 0.004 * long * (i % 2)
            p, f = feather(root_, w, np.cross(w, front), front, length, long * size * (2.6 / count + 0.045), 0.05)
            points.append(p)
            faces.append(f + base)
            base += len(p)
    # The arm, a thick bar under the small feathers.
    ring = 8
    for i, t in enumerate(np.linspace(0, 1, 9)):
        flat = at(t)
        r = long * (0.055 - 0.035 * t)
        turn = np.linspace(0, 2 * np.pi, ring, endpoint=False)
        points.append(root + out * flat[0] + up * flat[1] + front * 0.02 * long + np.outer(np.cos(turn) * r, up) + np.outer(np.sin(turn) * r * 0.8, front))
        if i:
            for k in range(ring):
                a, b = base + (i - 1) * ring + k, base + (i - 1) * ring + (k + 1) % ring
                faces.append(np.array([[a, b, b + ring], [a, b + ring, a + ring]]))
    return trimesh.Trimesh(np.concatenate(points), np.concatenate(faces), process=False)


def pair(long, spread, out=0.75, back=0.7, height=0.9):
    def add(body):
        chest = body.at["spine02"] if "spine02" in body.at else body.at["spine01"]
        turn = body.turned["spine02"]
        both = []
        for side in (1.0, -1.0):
            root = chest + turn @ np.array([side * 0.07, 0.10, -0.13])
            both.append(wing(root, turn @ np.array([side * out, 0.05, -back]), turn @ np.array([0, 1, -0.18]), long, spread, front=turn @ np.array([-side * back * 0.8, 0, -out]) * -1))
        return trimesh.util.concatenate(both)
    return add


def _skull(body):
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    skull = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    return top, (skull.min(0) + skull.max(0)) / 2


def lilies(count=9, size=0.085, spread=0.45):
    """A crown of flower-de-luce."""
    def add(body):
        top, middle = _skull(body)
        parts = []
        band = trimesh.creation.torus(0.104, 0.009, 24, 6)
        band.vertices = band.vertices[:, [0, 2, 1]] * [0.93, 1, 1.08] + [middle[0], top - 0.066, middle[2]]
        parts.append(band)
        for i in range(count):
            a = 2 * np.pi * i / count
            o = np.array([np.sin(a), 0, np.cos(a)])
            root = np.array([middle[0], top - 0.062, middle[2]]) + o * [0.10, 0, 0.115]
            side = np.cross([0, 1, 0], o)
            for lean, s in ((0, 1.25), (-spread, 1.0), (spread, 1.0)):
                way = np.array([0, 1, 0]) * np.cos(lean) + side * np.sin(lean) + o * 0.35
                p, f = feather(root, way / np.linalg.norm(way), np.cross(way, o), o, size * s, size * 0.42, 0.5)
                parts.append(trimesh.Trimesh(p, f, process=False))
        whole = trimesh.util.concatenate(parts)
        return trimesh.Trimesh(_placed(body, "head", whole.vertices), whole.faces, process=False)
    return add


def roses(count=16):
    """A garland of round flowers."""
    def add(body):
        top, middle = _skull(body)
        parts = []
        for i in range(count):
            a = 2 * np.pi * i / count
            ball = trimesh.creation.icosphere(2, 0.026 + 0.006 * (i % 3))
            way = ball.vertices / np.linalg.norm(ball.vertices, axis=1, keepdims=True)
            ball.vertices *= (1 + 0.22 * np.sin(np.arctan2(way[:, 0], way[:, 2]) * 5 + way[:, 1] * 7))[:, None]
            ball.vertices += np.array([middle[0], top - 0.062 + 0.008 * (i % 2), middle[2]]) + [np.sin(a) * 0.1, 0, np.cos(a) * 0.118]
            parts.append(ball)
        whole = trimesh.util.concatenate(parts)
        return trimesh.Trimesh(_placed(body, "head", whole.vertices), whole.faces, process=False)
    return add


def book(side="L", open_=False):
    def add(body):
        hand = body.at["wrist." + side] + body.turned["wrist." + side] @ (body.head("finger3-1." + side) - body.head("wrist." + side)) * 0.8
        b = trimesh.creation.box((0.2, 0.27, 0.05))
        b = b.subdivide().subdivide()
        turn = trimesh.transformations.euler_matrix(0.25, -0.35 if side == "L" else 0.35, 0.12)
        b.apply_transform(turn)
        b.apply_translation(hand + [0, 0.10, 0.03])
        return b
    return add


def bouquet(side="L", count=17, size=1.0, seed=1):
    """An armful of flowers."""
    def add(body):
        dice = np.random.default_rng(seed)
        hand = body.at["wrist." + side] + body.turned["wrist." + side] @ (body.head("finger3-1." + side) - body.head("wrist." + side)) * 0.8
        parts = []
        for i in range(count):
            way = np.array([dice.normal(0, 0.45), 1.0, dice.normal(0.15, 0.45)])
            way /= np.linalg.norm(way)
            long = dice.uniform(0.16, 0.34) * size
            stalk = trimesh.creation.cylinder(0.004, segment=[hand - way * 0.1, hand + way * long], sections=5)
            parts.append(stalk)
            side_ = np.cross(way, [0.3, 0.1, 1])
            side_ /= np.linalg.norm(side_)
            other = np.cross(way, side_)
            petals = 5 + i % 3
            for k in range(petals):
                a = 2 * np.pi * k / petals
                o = (side_ * np.cos(a) + other * np.sin(a)) * 0.8 + way * 0.55
                o /= np.linalg.norm(o)
                p, f = feather(hand + way * long, o, np.cross(o, way), way, 0.05 * size, 0.034 * size, 0.4)
                parts.append(trimesh.Trimesh(p, f, process=False))
        return trimesh.util.concatenate(parts)
    return add


def sword(body):
    hand = body.at["wrist.R"] + body.turned["wrist.R"] @ (body.head("finger3-1.R") - body.head("wrist.R")) * 0.7
    blade = trimesh.creation.box((0.05, 0.95, 0.012)).subdivide().subdivide()
    y = blade.vertices[:, 1]
    blade.vertices[:, 0] *= np.clip((0.475 - y) / 0.12, 0.02, 1)
    blade.apply_translation([0, 0.62, 0])
    cross = trimesh.creation.box((0.24, 0.035, 0.035)).subdivide()
    cross.apply_translation([0, 0.13, 0])
    grip = trimesh.creation.cylinder(0.016, height=0.2, sections=10)
    grip.vertices = grip.vertices[:, [0, 2, 1]]
    ball = trimesh.creation.icosphere(2, 0.032)
    ball.apply_translation([0, -0.12, 0])
    whole = trimesh.util.concatenate([blade, cross, grip, ball])
    whole.apply_transform(trimesh.transformations.euler_matrix(0.25, 0, -0.12))
    whole.apply_translation(hand)
    return whole


WALK = {"leg_l": ((0.06, -1, 0.42), (0.03, -1, -0.02)), "leg_r": ((-0.07, -1, -0.28), (-0.02, -1, -0.62)), "foot_r": (0, -0.75, 0.6)}
CLASPED = {"arm_l": ((0.2, -1, 0.35), (-0.62, 0.15, 0.85)), "arm_r": ((-0.2, -1, 0.35), (0.62, 0.12, 0.85)), "curl_l": 0.75, "curl_r": 0.7}
LONG = {"kind": "cloak", "length": 1.42}
SHORTER = {"kind": "cloak", "length": 1.14} # The legs show, so that a row of them does not look like cones.


def _hidden(**more):
    return {"kind": "cloak", "length": 1.4, **more}


FIGURES = {
    # Before the fire. The angel sends them in, and one stands with his hands clasped.
    "p86_angel": {"seed": 2, "face": "calm", "beard": False, "hair": "curly", "body": {"height": 2.05, "old": 0.0}, "pose": {"arm_r": ((-0.75, 0.05, 0.75), (-0.35, 0.12, 1)), "hand_r": (-0.3, 0.1, 1), "curl_r": 0.08, "arm_l": ((0.45, -0.75, 0.2), (0.25, 0.85, 0.5)), "hand_l": (0.05, 1, 0.1), "curl_l": 0.15,
                  "bend": (4, -8, 0), "head": (8, -18, 0), "leg_l": ((0.08, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.2), (-0.02, -1, -0.16))}, "cloth": {"kind": "cloak", "length": 1.72, "wind": (0, 0, -1.4)}, "add": [pair(1.75, 0.55)], "faces": 17000},
    "p86_dante": {"seed": 4, "face": "stern", "beard": False, "body": {"old": 0.25, "weight": -0.3, "height": 1.7, "face": {"nose/nose-hump-incr": 0.8}}, "pose": {**CLASPED, "bend": (17, 0, 0), "head": (-10, 0, 0), "leg_l": ((0.1, -1, 0.12), (0.03, -1, -0.12)), "leg_r": ((-0.1, -1, -0.1), (-0.03, -1, -0.22))},
                  "cloth": {"kind": "shroud", "length": 1.62, "face": True}, "faces": 12000},
    "p86_virgil": {"seed": 10, "face": "calm", "beard": False, "hair": "short", "body": {"old": 0.45}, "pose": {"arm_l": ((0.6, -0.55, 0.45), (0.55, 0.15, 0.8)), "hand_l": (0.7, 0.1, 0.7), "curl_l": 0.1, "arm_r": ((-0.25, -1, 0.1), (0.4, -0.2, 1)), "bend": (3, 14, 0), "head": (6, -30, 0),
                   "leg_l": ((0.1, -1, 0.15), (0.02, -1, -0.12)), "leg_r": ((-0.09, -1, 0), (0, -1, -0.08))}, "cloth": LONG, "add": [roses(18)], "faces": 12000},
    # In the fire.
    "p86_walk_a": {"body": {"muscle": 0.5}, "hair": True, "pose": {**WALK, "bend": (8, 6, 0), "head": (-6, 0, 0), "arm_l": ((0.2, -1, -0.35), (0.05, -0.8, 0.35)), "arm_r": ((-0.22, -1, 0.35), (0.05, -0.35, 1))}, "faces": 3600},
    "p86_walk_b": {"body": {"sex": "female", "height": 1.66}, "hair": True, "pose": {**WALK, "bend": (4, -6, 0), "head": (-14, 14, 0), "arm_l": ((0.3, -0.9, 0.5), (-0.5, 0.7, 0.6)), "arm_r": ((-0.3, -0.9, 0.5), (0.5, 0.65, 0.6))}, "cloth": _hidden(wind=(0, 0.6, -4.5)), "faces": 4200},
    "p86_walk_c": {"body": {"old": 0.7, "weight": -0.4}, "pose": {**WALK, "bend": (14, 0, 0), "head": (-26, 0, 0), "arm_l": ((0.45, 0.35, 0.8), (0.1, 1, 0.45)), "arm_r": ((-0.45, 0.25, 0.8), (-0.05, 1, 0.5)), "curl_l": 0.1, "curl_r": 0.1, "mouth": 0.5}, "faces": 3600},
    "p86_embrace_a": {"body": {"muscle": 0.4}, "hair": True, "pose": {"bend": (13, 8, 0), "head": (10, -24, 10), "arm_l": ((0.55, -0.25, 0.9), (-0.55, 0.05, 0.9)), "arm_r": ((-0.5, -0.45, 0.85), (0.6, 0.0, 0.8)), "leg_l": ((0.08, -1, 0.3), (0.02, -1, -0.12)), "leg_r": ((-0.1, -1, -0.12), (0, -1, -0.4)), "foot_r": (0, -0.6, 0.7)}, "faces": 3800},
    "p86_embrace_b": {"body": {"sex": "female", "height": 1.67}, "hair": True, "pose": {"bend": (10, -8, 0), "head": (-4, 26, -8), "arm_l": ((0.45, 0.1, 0.9), (-0.45, 0.45, 0.8)), "arm_r": ((-0.45, -0.1, 0.9), (0.5, 0.3, 0.85)), "leg_l": ((0.08, -1, 0.05), (0.02, -1, -0.3)), "foot_l": (0, -0.6, 0.7), "leg_r": ((-0.09, -1, 0.22), (0, -1, -0.05))},
                      "cloth": _hidden(wind=(0, 0.4, -3.2)), "faces": 4200},
    "p86_look_out": {"body": {"weight": -0.2}, "hair": True, "pose": {"bend": (9, 0, 0), "head": (2, 0, 0), "arm_l": ((0.3, -0.8, 0.5), (0.1, 0.0, 1)), "arm_r": ((-0.25, -1, 0.2), (0.7, 0.35, 0.75)), "curl_l": 0.1, "leg_l": ((0.09, -1, 0.18), (0.02, -1, -0.12)), "leg_r": ((-0.09, -1, 0), (0, -1, -0.12))}, "faces": 3800},
    # The garden.
    "p86_matelda": {"seed": 1, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.7}, "pose": {"tilt": (0, 0, 0), "bend": (9, 14, 4), "head": (13, 16, 0), "arm_l": ((0.35, -0.85, 0.35), (-0.45, 0.1, 0.9)), "curl_l": 0.6, "arm_r": ((-0.55, -0.7, 0.45), (-0.3, 0.05, 1)), "hand_r": (-0.2, 0.25, 1), "curl_r": 0.45,
                    "leg_l": ((0.07, -1, 0.12), (0.02, -1, -0.12)), "leg_r": ((-0.06, -1, -0.12), (-0.02, -1, -0.38)), "foot_r": (0, -0.7, 0.65)}, "cloth": {"kind": "cloak", "length": 1.44, "wind": (-1.2, 0, -1.2), "fine": 200}, "faces": 11000},
    "p86_matelda_flowers": {"seed": 1, "face": "calm", "body": {"sex": "female", "old": 0.0, "height": 1.7}, "pose": {"bend": (9, 14, 4), "head": (13, 16, 0), "arm_l": ((0.35, -0.85, 0.35), (-0.45, 0.1, 0.9)), "curl_l": 0.6, "arm_r": ((-0.55, -0.7, 0.45), (-0.3, 0.05, 1)), "hand_r": (-0.2, 0.25, 1), "curl_r": 0.45,
                    "leg_l": ((0.07, -1, 0.12), (0.02, -1, -0.12)), "leg_r": ((-0.06, -1, -0.12), (-0.02, -1, -0.38)), "foot_r": (0, -0.7, 0.65)}, "add": [bouquet("L", 26, 1.1), bouquet("R", 1, 0.9, 5), roses(18)], "only": "add", "faces": 5000},
    "p86_elder_a": {"seed": 21, "beard": 0.09, "hair": "long", "body": {"old": 1.0}, "pose": {**WALK, "leg_l": ((0.06, -1, 0.22), (0.02, -1, -0.08)), "leg_r": ((-0.07, -1, -0.14), (-0.02, -1, -0.36)), "foot_r": (0, -0.5, 0.8), "bend": (7, 0, 0), "head": (0, 10, 0), "arm_l": ((0.2, -1, 0.3), (-0.5, 0.05, 0.9)), "arm_r": ((-0.75, -0.15, 0.6), (-0.15, 1, 0.35)), "curl_r": 0.15},
                    "cloth": SHORTER, "add": [book("L")], "faces": 4600},
    "p86_elder_b": {"seed": 22, "beard": 0.06, "hair": "tonsure", "body": {"old": 0.9, "weight": -0.3}, "pose": {"leg_l": ((0.06, -1, -0.1), (0.02, -1, -0.34)), "foot_l": (0, -0.5, 0.8), "leg_r": ((-0.07, -1, 0.24), (-0.02, -1, -0.06)), "bend": (3, 0, 0), "head": (-16, -8, 0), "mouth": 0.35, "arm_l": ((0.8, 0.15, 0.5), (0.35, 1, 0.3)), "arm_r": ((-0.8, 0.05, 0.55), (-0.3, 1, 0.35)), "curl_l": 0.1, "curl_r": 0.1},
                    "cloth": SHORTER, "faces": 4600},
    "p86_elder_c": {"body": {"old": 0.8, "weight": 0.2}, "pose": {"leg_l": ((0.06, -1, 0.18), (0.02, -1, -0.08)), "leg_r": ((-0.07, -1, -0.1), (-0.02, -1, -0.28)), "bend": (9, 4, 0), "head": (14, 6, 0), "arm_l": ((0.2, -1, 0.35), (-0.62, 0.15, 0.85)), "arm_r": ((-0.2, -1, 0.35), (0.62, 0.12, 0.85))},
                    "cloth": {"kind": "shroud", "length": 1.68, "face": True}, "faces": 4600},
    "p86_lady": {"seed": 17, "face": "calm", "body": {"sex": "female", "old": 0.0, "height": 1.72}, "pose": {"arm_l": ((0.35, -0.7, 0.5), (0.05, 0.75, 0.75)), "hand_l": (0, 1, 0.3), "curl_l": 0.1, "arm_r": ((-0.25, -1, 0.15), (0.35, -0.2, 0.95)), "bend": (2, 0, 0), "head": (6, 0, 0), "leg_l": ((0.07, -1, 0.02), (0.01, -1, -0.05)), "leg_r": ((-0.09, -1, 0.1), (0, -1, -0.1))},
                 "cloth": [{"kind": "cloak", "length": 1.5}, {"kind": "shroud", "length": 1.15, "face": True}], "faces": 13000},
    "p86_dance_a": {"seed": 6, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.68}, "pose": {"arm_l": ((0.95, 0.15, 0.25), (0.8, 0.35, 0.35)), "arm_r": ((-0.95, 0.15, 0.25), (-0.8, 0.35, 0.35)), "bend": (-6, 14, 5), "head": (-8, 22, 8), "leg_l": ((0.12, -1, 0.35), (0.06, -1, -0.3)), "foot_l": (0.1, -0.85, 0.5), "leg_r": ((-0.05, -1, -0.08), (0, -1, -0.14)), "foot_r": (0, -0.7, 0.6)},
                    "cloth": {"kind": "cloak", "length": 1.34, "wind": (3.2, 0.8, -2.0)}, "faces": 6200},
    "p86_dance_b": {"seed": 16, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.68}, "pose": {"arm_l": ((0.85, 0.35, 0.3), (0.8, 0.2, 0.45)), "arm_r": ((-0.9, 0.0, 0.35), (-0.75, 0.5, 0.3)), "bend": (4, -12, -6), "head": (6, -20, -8), "leg_l": ((0.05, -1, 0.05), (0.02, -1, -0.1)), "foot_l": (0, -0.7, 0.6), "leg_r": ((-0.2, -0.95, 0.45), (-0.08, -0.8, -0.65)), "foot_r": (-0.1, -0.95, 0.1)},
                    "cloth": {"kind": "cloak", "length": 1.34, "wind": (3.0, 1.0, -2.4)}, "faces": 6200},
    "p86_dance_c": {"seed": 9, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.68}, "pose": {"arm_l": ((0.9, 0.05, 0.35), (0.75, 0.55, 0.3)), "arm_r": ((-0.85, 0.4, 0.2), (-0.8, 0.15, 0.5)), "bend": (-10, 0, -8), "head": (-20, 6, -10), "leg_l": ((0.2, -1, -0.25), (0.05, -0.8, -0.7)), "foot_l": (0, -0.95, -0.2), "leg_r": ((-0.05, -1, 0.1), (0, -1, -0.08)), "foot_r": (0, -0.7, 0.6)},
                    "cloth": {"kind": "cloak", "length": 1.34, "wind": (3.4, 1.2, -1.6)}, "faces": 6200},
    # The last of all, who walks asleep.
    "p86_john": {"seed": 23, "face": "sleep", "beard": 0.1, "hair": "long", "body": {"old": 1.0, "weight": -0.4}, "pose": {**WALK, "leg_l": ((0.06, -1, 0.2), (0.02, -1, -0.08)), "leg_r": ((-0.07, -1, -0.12), (-0.02, -1, -0.32)), "bend": (6, 0, 0), "head": (24, 0, 0), "arm_l": ((0.25, -1, 0.1), (0.1, -0.7, 0.8)), "arm_r": ((-0.25, -1, 0.1), (-0.1, -0.8, 0.7))}, "cloth": LONG, "add": [roses(16)], "faces": 7000},
    "p86_paul": {"body": {"old": 0.8}, "hair": "tonsure", "pose": {"leg_l": ((0.06, -1, 0.2), (0.02, -1, -0.08)), "leg_r": ((-0.07, -1, -0.12), (-0.02, -1, -0.32)), "bend": (2, 0, 0), "head": (4, 0, 0), "arm_l": ((0.2, -1, 0.3), (-0.5, 0.05, 0.9)), "arm_r": ((-0.3, -0.9, 0.35), (-0.05, 0.15, 1)), "curl_r": 0.9}, "cloth": LONG, "add": [sword, book("L"), roses(16)], "faces": 9000},
    "p86_winged_man": {"seed": 11, "face": "calm", "beard": False, "hair": "long", "body": {"height": 1.9, "old": 0.0}, "pose": {"leg_l": ((0.06, -1, 0.2), (0.02, -1, -0.08)), "leg_r": ((-0.07, -1, -0.1), (-0.02, -1, -0.3)), "bend": (0, 0, 0), "head": (2, 0, 0), "arm_l": ((0.2, -1, 0.35), (-0.5, 0.2, 0.85)), "arm_r": ((-0.25, -0.9, 0.4), (0.1, 0.5, 0.9)), "curl_r": 0.1}, "cloth": {"kind": "cloak", "length": 1.55}, "add": [book("L")], "faces": 9000},
    # The player's own hand, palm up, as if held out.
    "p86_hand": {"stand": False, "pose": {"arm_r": ((0, 0, 1), (0, 0, 1)), "hand_r": (0, 0.02, 1), "curl_r": 0.16}, "cut": {"ahead": 0.36}, "faces": 5200},
    # Crowns are gilded, so they are apart from those who wear them.
    "p86_crown_a": {"like": "p86_elder_a", "add": [lilies()], "only": "add", "faces": 2600},
    "p86_crown_b": {"like": "p86_elder_b", "add": [lilies()], "only": "add", "faces": 2600},
}
for name in ("p86_crown_a", "p86_crown_b"):
    like = FIGURES[FIGURES[name].pop("like")]
    FIGURES[name].update(body=like["body"], pose=like["pose"], seed=like["seed"]) # The same head.
