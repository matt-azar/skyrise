"""Venus: troubadours and lovers in low relief, for the niches round the rose. They are pressed flat in the game."""
import numpy as np
import trimesh


def _tube(path, radius, sides=8):
    path = np.array(path, float)
    rings = []
    for i, p in enumerate(path):
        t = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        a = np.cross(t, [0.3, 0.2, 1.0]); a /= np.linalg.norm(a)
        b = np.cross(t, a)
        w = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rings.append(p + radius * (np.cos(w)[:, None] * a + np.sin(w)[:, None] * b))
    f = []
    for i in range(len(path) - 1):
        for k in range(sides):
            a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
            f += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(np.concatenate(rings), f, process=False)


def lute(body):
    """A lute across the breast, its neck up to the left hand."""
    hold, neck = body.at["wrist.R"], body.at["wrist.L"]
    way = neck - hold
    way = way / np.linalg.norm(way)
    front = np.array([0, 0, 1.0]) - way * way[2]
    front /= np.linalg.norm(front)
    side = np.cross(front, way)
    turn = np.stack([way, side, front], 1)
    bowl = trimesh.creation.icosphere(4, 1.0)
    p = bowl.vertices.copy()
    p[:, 1] *= 1 - 0.45 * np.clip(p[:, 0], 0, 1) ** 1.2
    p = p * [0.27, 0.175, 0.13]
    p[:, 2] = np.where(p[:, 2] > 0.0, 0.012 * np.sign(p[:, 2]), p[:, 2])
    p[:, 2] += 0.0025 * np.sin(np.arctan2(p[:, 1], -p[:, 2] + 0.01) * 14) * (p[:, 2] < -0.01)
    at = hold + front * 0.08 + way * 0.1 - side * 0.02
    bowl.vertices = p @ turn.T + at
    parts = [bowl]
    grip = np.linspace(0.24, 0.72, 10)
    parts.append(_tube([at + way * s + front * 0.004 for s in grip], 0.02))
    head = at + way * 0.72
    parts.append(_tube([head + (-front * 0.8 + way * 0.25) * s for s in np.linspace(0, 0.17, 6)], 0.022))
    rose = trimesh.creation.torus(0.042, 0.007, major_sections=24, minor_sections=8)
    rose.vertices = rose.vertices @ turn.T + at + way * 0.07 + front * 0.014
    parts.append(rose)
    for s in np.linspace(-0.012, 0.012, 4):
        parts.append(_tube([at + way * q + side * s + front * 0.03 for q in (-0.17, 0.2, 0.7)], 0.0025, 4))
    return trimesh.util.concatenate(parts)


def open_book(body):
    hands = (body.at["wrist.L"] + body.at["wrist.R"]) / 2 + [0, 0.1, 0.1]
    parts = []
    for side in (-1, 1):
        leaf = trimesh.creation.box((0.19, 0.27, 0.03))
        for _ in range(3):
            leaf = leaf.subdivide()
        a = side * 0.35
        turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        leaf.vertices = (leaf.vertices + [side * 0.095, 0, 0]) @ turn.T + hands
        parts.append(leaf)
    return trimesh.util.concatenate(parts)


def mitre(body):
    head = body.at["head"] + body.turned["head"] @ np.array([0, 0.075, 0.012])
    n, rows, made = 40, 12, []
    for k in np.linspace(0, 1, rows):
        a = np.linspace(0, 2 * np.pi, n, endpoint=False)
        high = 0.05 + k * 0.3 * (0.45 + 0.55 * np.abs(np.sin(a)))
        r = 1.03 + 0.22 * np.sin(k * np.pi * 0.8) - 0.35 * k
        made.append(np.column_stack([np.cos(a) * 0.092 * r, high, np.sin(a) * 0.108 * r * (1 - 0.55 * k)]))
    f = []
    for i in range(rows - 1):
        for j in range(n):
            a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j
            f += [[a, d, c], [a, c, b]]
    return trimesh.Trimesh(np.concatenate(made) @ body.turned["head"].T + head, f, process=False)


def cord(body):
    """The scarlet cord of the window in Jericho, let down from her raised hand."""
    top = body.at["wrist.L"] + [0.02, 0.05, 0.03]
    s = np.linspace(0, 1, 60)
    line = np.column_stack([top[0] + 0.05 * np.sin(s * 9) * s, top[1] - s * (top[1] - 0.04), top[2] + 0.02 * np.cos(s * 7)])
    return _tube(line, 0.014 + 0.004 * 1)


def harp(body):
    a, b = body.at["wrist.L"], body.at["wrist.R"]
    at = (a + b) / 2 + [0.0, -0.1, 0.04]
    s = np.linspace(0, 1, 16)
    back = np.column_stack([0.24 - 0.34 * s, -0.24 + 0.62 * s, 0 * s]) + at
    neck = np.column_stack([-0.10 - 0.28 * s, 0.38 + 0.06 * np.sin(s * 6), 0 * s]) + at
    front = np.column_stack([-0.38 + 0.62 * s - 0.12 * np.sin(s * np.pi), 0.42 - 0.66 * s, 0 * s]) + at
    parts = [_tube(back, 0.036), _tube(neck, 0.022), _tube(front, 0.02)]
    for k in np.linspace(0.12, 0.9, 11):
        q = np.array([np.interp(k, s, neck[:, i]) for i in range(3)])
        w = np.array([np.interp(1 - k, s, back[:, i]) for i in range(3)])
        parts.append(_tube([q, (q + w) / 2, w], 0.0035, 4))
    return trimesh.util.concatenate(parts)


STILL = {"leg_l": ((0.08, -1, 0.02), (0, -1, -0.05)), "leg_r": ((-0.12, -1, 0.14), (-0.02, -1, -0.12))}

FIGURES = {
    "d89_lutist": {"seed": 10, "face": "calm", "beard": False, "hair": "curly", "body": {"old": 0.0, "muscle": 0.1}, "pose": {"bend": (4, -14, 5), "head": (12, 32, 8), "arm_l": ((0.75, -0.62, 0.35), (0.35, 0.9, 0.5)), "arm_r": ((-0.6, -0.85, 0.05), (0.95, 0.1, 0.65)), "curl_l": 0.6, "curl_r": 0.45, **STILL},
                   "cloth": {"kind": "cloak", "length": 1.32, "wind": (-3.0, 0, -1.0)}, "add": [lute], "faces": 8000},
    "d89_harper": {"seed": 4, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.68}, "pose": {"bend": (2, 14, -5), "head": (8, -30, -8), "arm_l": ((0.5, -0.75, 0.55), (-0.5, 0.35, 0.8)), "arm_r": ((-0.45, -0.7, 0.55), (0.2, 0.75, 0.6)), "curl_l": 0.35, "curl_r": 0.3, **STILL},
                   "cloth": {"kind": "cloak", "length": 1.42, "wind": (2.5, 0, 0)}, "add": [harp], "faces": 8000},
    # Cunizza, who laughs at her own fault, dancing.
    "d89_cunizza": {"seed": 1, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.7}, "pose": {"tilt": (0, 0, 6), "bend": (-10, 22, 14), "head": (-14, 24, 10), "arm_l": ((0.8, 0.75, 0.2), (-0.35, 0.95, 0.2)), "arm_r": ((-0.95, 0.1, 0.25), (-0.75, 0.65, 0.3)), "curl_l": 0.1, "curl_r": 0.1,
                    "leg_l": ((0.12, -1, -0.1), (0.05, -1, -0.12)), "leg_r": ((-0.3, -0.85, 0.35), (0.35, -0.9, -0.35)), "foot_r": (-0.2, -0.75, 0.6)},
                    "cloth": {"kind": "cloak", "length": 1.38, "wind": (-4.2, 0.8, 1.0)}, "faces": 8000},
    "d89_folco": {"body": {"old": 0.6, "weight": 0.2}, "pose": {"bend": (3, 8, 0), "head": (14, 14, 0), "arm_l": ((0.35, -0.9, 0.4), (-0.4, 0.3, 0.9)), "arm_r": ((-0.35, -0.9, 0.4), (0.4, 0.3, 0.9)), "curl_l": 0.4, "curl_r": 0.4, **STILL},
                  "cloth": {"kind": "cloak", "length": 1.46}, "add": [mitre, open_book], "faces": 8000},
    "d89_rahab": {"seed": 12, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.69}, "pose": {"bend": (6, 12, -6), "head": (16, 30, 0), "arm_l": ((0.75, 0.55, 0.35), (0.25, 0.9, 0.35)), "arm_r": ((-0.3, -0.9, 0.3), (0.65, 0.35, 0.7)), "curl_l": 0.9, "curl_r": 0.15, **STILL},
                  "cloth": {"kind": "cloak", "length": 1.42, "wind": (-3.0, 0, 0)}, "add": [cord], "faces": 8000},
    # Two who hold each other. He faces +X and she -X, a little apart in depth.
    "d89_he": {"seed": 2, "face": "calm", "beard": False, "hair": "curly", "body": {"old": 0.0, "muscle": 0.2}, "pose": {"tilt": (6, 68, 0), "bend": (4, 4, 0), "head": (22, 6, 10), "arm_l": ((0.75, -0.3, -0.35), (0.85, 0.3, -0.35)), "arm_r": ((0.55, -0.55, 0.65), (0.95, 0.35, 0.1)), "curl_l": 0.15, "curl_r": 0.15,
                "leg_l": ((0.02, -1, -0.1), (-0.1, -1, 0.0)), "leg_r": ((0.16, -1, 0.1), (-0.05, -1, 0))}, "cloth": {"kind": "cloak", "length": 1.38, "wind": (-2.6, 0, 0)}, "faces": 8000},
    "d89_she": {"seed": 9, "face": "calm", "hair": "loose", "body": {"sex": "female", "old": 0.0, "height": 1.66}, "pose": {"tilt": (5, -66, 0), "bend": (-4, 0, 0), "head": (-8, 0, -12), "arm_l": ((-0.55, -0.42, 0.62), (-0.96, 0.22, -0.12)), "arm_r": ((-0.75, 0.2, -0.3), (-0.8, 0.55, -0.25)), "curl_l": 0.1, "curl_r": 0.1,
                 "leg_l": ((-0.05, -1, 0.1), (0.05, -1, 0)), "leg_r": ((-0.02, -1, -0.05), (0.12, -1, 0))}, "cloth": {"kind": "cloak", "length": 1.4, "wind": (2.8, 0, 0)}, "faces": 8000},
}
