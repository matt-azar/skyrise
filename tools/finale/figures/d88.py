"""Mercury: Justinian on his throne, Romeo the pilgrim, those who were active for fame, and the people
of the frieze who meet the eagle on its way. Most stand on foot in a relief, so they are plain at the back."""
import importlib.util
from pathlib import Path

import numpy as np
import trimesh

from plate import crown

DOWN = (0, -1, 0)
STAND = {"leg_l": ((0.1, -1, 0.06), (0.02, -1, -0.04)), "leg_r": ((-0.1, -1, 0.16), (-0.02, -1, -0.14))}
LAP = {"leg_l": ((0.26, -0.06, 1), (0.03, -1, 0.1)), "leg_r": ((-0.26, -0.06, 1), (-0.03, -1, 0.22)), "foot_l": (0.15, -0.1, 1), "foot_r": (-0.15, -0.1, 1)}

_spec = importlib.util.spec_from_file_location("b13_things_of", Path(__file__).with_name("b13.py"))
_b13 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_b13)
_slab = _b13._slab


def _bar(a, b, r, sides=12):
    return trimesh.creation.cylinder(r, segment=np.array([a, b], float), sections=sides).subdivide()


def _hand(body, side):
    return (body.at["wrist." + side] * 0.35 + body.at["finger3-1." + side] * 0.65) if "finger3-1." + side in body.at else body.at["wrist." + side]


def staff(side, low=0.0, high=1.75, lean=(0, 0), r=0.016, top=None):
    def make(body):
        h = _hand(body, side)
        line = lambda y: [h[0] + lean[0] * (y - h[1]), y, h[2] + lean[1] * (y - h[1])]
        parts = [_bar(line(low), line(high), r)]
        if top == "point":
            tip = trimesh.creation.cone(0.035, 0.2, sections=10)
            tip.apply_transform(trimesh.geometry.align_vectors([0, 0, 1], [lean[0], 1, lean[1]]))
            tip.vertices += line(high)
            parts.append(tip)
        if top == "ball":
            ball = trimesh.creation.icosphere(2, 0.045)
            ball.vertices += line(high)
            parts.append(ball)
        return trimesh.util.concatenate(parts)
    return make


def shield(side, r=0.36):
    def make(body):
        h = _hand(body, side)
        out = h - body.at["spine02"]
        out[1] = 0
        out /= np.linalg.norm(out)
        rows, turns = [(0.0, 0.1), (0.07, 0.09), (0.09, 0.065), (0.24, 0.045), (0.31, 0.02), (0.33, 0.03), (0.36, 0.022), (0.36, 0.0), (0.0, -0.01)], 40
        p = np.array([[np.cos(a) * q, np.sin(a) * q, z] for q, z in rows for a in np.linspace(0, 2 * np.pi, turns, endpoint=False)]) * [r / 0.36, r / 0.36, 1]
        f = [[i * turns + k, i * turns + (k + 1) % turns, (i + 1) * turns + (k + 1) % turns] for i in range(len(rows) - 1) for k in range(turns)]
        f += [[i * turns + k, (i + 1) * turns + (k + 1) % turns, (i + 1) * turns + k] for i in range(len(rows) - 1) for k in range(turns)]
        m = trimesh.Trimesh(p, np.array(f)[:, ::-1], process=False)
        m.apply_transform(trimesh.geometry.align_vectors([0, 0, 1], out))
        m.vertices += h + out * 0.05
        return m
    return make


def sword(side, way):
    def make(body):
        h, w = _hand(body, side), np.array(way, float)
        w /= np.linalg.norm(w)
        blade = _bar(h - w * 0.09, h + w * 0.62, 0.02)
        across = np.cross(w, [0, 0, 1])
        return trimesh.util.concatenate([blade, _bar(h + w * 0.06 - across * 0.09, h + w * 0.06 + across * 0.09, 0.016)])
    return make


def orb(side):
    def make(body):
        ball = trimesh.creation.icosphere(3, 0.095)
        ball.vertices += _hand(body, side) + [0, 0.11, 0.03]
        return ball
    return make


def bowl(body):
    h = (_hand(body, "L") + _hand(body, "R")) / 2 + [0, 0.02, 0.03]
    rows = [(0.0, 0.0), (0.05, 0.0), (0.13, 0.06), (0.16, 0.12), (0.145, 0.12), (0.11, 0.06), (0.0, 0.03)]
    return trimesh.util.concatenate([_spin(rows, h)])


def _spin(rows, at, turns=32):
    p = np.array([[np.cos(a) * r, y, -np.sin(a) * r] for r, y in rows for a in np.linspace(0, 2 * np.pi, turns, endpoint=False)]) + at
    f = []
    for i in range(len(rows) - 1):
        for k in range(turns):
            a, b, c, d = i * turns + k, i * turns + (k + 1) % turns, (i + 1) * turns + (k + 1) % turns, (i + 1) * turns + k
            f += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(p, f, process=False)


def helmet(body):
    """A cap of bronze with a high crest."""
    top = body.at["head"] + body.turned["head"] @ (np.array([0, body.height, 0]) - body.head("head"))
    lean = body.turned["head"]
    cap = _spin([(0.098, -0.13), (0.112, -0.12), (0.108, -0.06), (0.085, 0.0), (0.04, 0.03), (0.0, 0.035)], [0, 0, 0])
    cap.vertices *= [0.95, 1, 1.12]
    arc = [(np.cos(a) * 0.15, np.sin(a) * 0.13 - 0.05) for a in np.linspace(np.radians(35), np.radians(215), 26)]
    crest = trimesh.util.concatenate([_bar([0, y0, z0], [0, y1, z1], 0.022, 8) for (z0, y0), (z1, y1) in zip(arc[:-1], arc[1:])])
    crest.vertices *= [0.8, 1, 1]
    both = trimesh.util.concatenate([cap, crest])
    both.vertices = both.vertices @ lean.T + top + lean @ [0, 0, 0.01]
    return both


def book(body):
    """The laws, open on his knee, held at its far edge."""
    h = body.at["wrist.L"]
    parts = []
    for side in (-1, 1):
        x = np.linspace(0, 0.27, 14)
        rows = [(q, 0.05 * np.sin(np.clip(q / 0.27, 0, 1) * np.pi) ** 0.7 + 0.012, 0.0) for q in x]
        top = np.array([[side * q, y, z] for z in np.linspace(-0.19, 0.19, 20) for q, y, _ in rows])
        low = top * [1, 0, 1] - [0, 0.012, 0]
        n = len(x)
        f = [[i * n + k, i * n + k + 1, (i + 1) * n + k + 1] for i in range(19) for k in range(n - 1)] + [[i * n + k, (i + 1) * n + k + 1, (i + 1) * n + k] for i in range(19) for k in range(n - 1)]
        f = np.array(f) if side > 0 else np.array(f)[:, ::-1]
        parts += [trimesh.Trimesh(top, f[:, ::-1], process=False), trimesh.Trimesh(low, f, process=False)]
        parts.append(_slab(np.minimum([side * 0.0, -0.03, -0.205], [side * 0.29, -0.012, 0.205]), np.maximum([side * 0.0, -0.03, -0.205], [side * 0.29, -0.012, 0.205]), 0.006))
    whole = trimesh.util.concatenate(parts)
    lean = np.radians(38)
    whole.vertices = whole.vertices @ np.array([[1, 0, 0], [0, np.cos(lean), np.sin(lean)], [0, -np.sin(lean), np.cos(lean)]]) + [h[0] * 0.5 + 0.06, h[1] + 0.06, h[2] + 0.12]
    return whole


def throne(body):
    y, z = body.at["root"][1] - 0.15, body.at["root"][2]
    parts = [_slab((-0.62, -0.1, z - 0.4), (0.62, 0.1, z + 0.85), 0.02), _slab((-0.5, 0.08, z - 0.38), (0.5, 0.22, z + 0.55), 0.02), _slab((-0.45, 0.2, z - 0.38), (0.45, y, z + 0.24), 0.03),
             _slab((-0.4, y, z - 0.42), (0.4, 1.62, z - 0.34), 0.03)]
    for side in (-1, 1):
        x = side * 0.46
        parts += [_slab((x - 0.055, 0.2, z - 0.46), (x + 0.055, 1.72, z - 0.32), 0.02), _slab((x - 0.05, 0.2, z + 0.16), (x + 0.05, y + 0.3, z + 0.27), 0.02), _slab((x - 0.06, y + 0.26, z - 0.36), (x + 0.06, y + 0.34, z + 0.31), 0.025)]
        for at, r in (((x, 1.8, z - 0.39), 0.085), ((x, y + 0.4, z + 0.24), 0.07)):
            ball = trimesh.creation.icosphere(3, r)
            ball.vertices += at
            parts.append(ball)
    # The round back is a small dome of its own, with a shell in it.
    n = 72
    for r0, r1, front in ((0.0, 0.36, -0.34), (0.36, 0.43, -0.29)):
        a = np.linspace(0, np.pi, n)
        fan = 1 + 0.05 * np.cos(a * 22) if r0 == 0 else np.ones(n)
        inner = np.stack([np.cos(a) * r0, 1.6 + np.sin(a) * r0, np.full(n, z + front)], 1)
        outer = np.stack([np.cos(a) * r1, 1.6 + np.sin(a) * r1, z + front + (0.03 if r0 == 0 else 0.0) * np.cos(a * 22)], 1)
        back = outer * [1, 1, 0] + [0, 0, z - 0.43]
        p = np.concatenate([inner, outer, back])
        f = []
        for k in range(n - 1):
            f += [[k, n + k, n + k + 1], [k, n + k + 1, k + 1], [n + k, 2 * n + k, 2 * n + k + 1], [n + k, 2 * n + k + 1, n + k + 1]]
        parts.append(trimesh.Trimesh(p, f, process=False).subdivide())
    return trimesh.util.concatenate(parts)


def menorah(body):
    h = body.at["neck01"] + [0, 0.24, 0]
    parts = [_bar([-0.7, h[1], h[2]], [0.7, h[1], h[2]], 0.025), _bar([0, h[1], h[2]], [0, h[1] + 0.62, h[2]], 0.024)]
    for r in (0.14, 0.28, 0.42):
        a = np.linspace(-np.pi, 0, 18)
        q = np.stack([np.cos(a) * r, h[1] + 0.6 + np.sin(a) * r, np.full(18, h[2])], 1)
        parts += [_bar(q[i], q[i + 1], 0.02, 8) for i in range(17)]
    return trimesh.util.concatenate(parts)


FIGURES = {
    # He sits frontal, as in Ravenna, with the laws open on his left knee and his right hand raised.
    "d88_justinian": {"body": {"old": 0.35, "height": 1.8}, "hair": True, "pose": {**LAP, "arm_r": ((-0.45, -0.75, 0.35), (-0.12, 0.85, 0.7)), "hand_r": (0.02, 1, 0.3), "curl_r": 0.12,
                      "arm_l": ((0.38, -0.85, 0.35), (-0.15, -0.12, 1)), "hand_l": (-0.4, -0.1, 0.9), "curl_l": 0.2, "head": (5, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.09, "floor": 0.108, "fine": 200}, "add": [crown, book, throne], "faces": 26000},
    # Romeo, a poor man and a pilgrim, stricken in years. One hand is on his staff and the other is open.
    "d88_romeo": {"body": {"old": 1.0, "weight": -0.4, "height": 1.72}, "hair": True, "pose": {"leg_l": ((0.08, -1, 0.35), (0.02, -1, -0.1)), "leg_r": ((-0.08, -1, -0.1), (-0.02, -0.9, -0.45)), "foot_r": (0, -0.6, 1), "bend": (18, 6, 0), "head": (10, -8, 0),
                  "arm_r": ((-0.4, -0.6, 0.6), (-0.05, 0.25, 1)), "curl_r": 0.9, "arm_l": ((0.3, -0.85, 0.45), (0.15, -0.05, 1)), "hand_l": (0.1, 0.05, 1), "curl_l": 0.2}, "cloth": {"kind": "shroud", "length": 1.5, "face": True, "fine": 190},
                  "add": [staff("R", 0.0, 1.72, (0.02, 0.1), 0.02, "ball")], "faces": 14000},
    # Those who stand in the niches.
    "d88_emperor": {"body": {"old": 0.2, "muscle": 0.4, "height": 1.82}, "hair": True, "pose": {**STAND, "arm_l": ((0.35, -0.8, 0.4), (0.1, 0.25, 1)), "hand_l": (0.0, 0.5, 1), "curl_l": 0.3, "arm_r": ((-0.6, -0.55, 0.3), (-0.12, 1, 0.35)), "curl_r": 0.9, "head": (0, 10, 0)},
                    "cloth": {"kind": "cloak", "length": 1.45, "fine": 180}, "add": [crown, orb("L"), staff("R", 0.0, 2.12, (0, 0), 0.016, "ball")], "faces": 6500},
    "d88_soldier": {"body": {"muscle": 0.8, "height": 1.82}, "hair": True, "pose": {**STAND, "arm_r": ((-0.75, -0.25, 0.25), (-0.1, 1, 0.2)), "curl_r": 0.95, "arm_l": ((0.35, -1, 0.15), (0.15, -0.75, 0.75)), "curl_l": 0.8, "head": (2, -14, 0), "bend": (-3, 0, 0)},
                    "cloth": {"kind": "cloak", "length": 0.98, "fine": 170}, "add": [helmet, staff("R", 0.0, 2.05, (0, 0), 0.016, "point"), shield("L", 0.34)], "faces": 7000},
    "d88_lawgiver": {"body": {"old": 0.8, "height": 1.78}, "hair": True, "pose": {**STAND, "arm_r": ((-0.25, -0.85, 0.45), (0.25, 0.75, 0.65)), "hand_r": (0.15, 0.9, 0.4), "curl_r": 0.35, "arm_l": ((0.25, -0.95, 0.3), (-0.45, 0.05, 0.9)), "curl_l": 0.7, "head": (14, 8, 0), "bend": (5, 0, 0)},
                     "cloth": {"kind": "cloak", "length": 1.45, "fine": 180}, "add": [lambda b: _bar(_hand(b, "L") + [-0.02, -0.16, 0.02], _hand(b, "L") + [0.03, 0.2, 0.05], 0.034)], "faces": 6500},
    "d88_lady": {"seed": 17, "face": "calm", "body": {"sex": "female", "old": 0.0, "height": 1.7}, "hair": True, "pose": {**STAND, "arm_r": ((-0.2, -0.85, 0.5), (0.3, 0.12, 1)), "arm_l": ((0.2, -0.85, 0.5), (-0.3, 0.12, 1)), "hand_l": (-0.4, 0.3, 0.8), "hand_r": (0.4, 0.3, 0.8), "head": (16, 0, 6)},
                 "cloth": {"kind": "shroud", "length": 1.66, "face": True, "fine": 180}, "add": [bowl], "faces": 6500},
    # The people of the frieze.
    "d88_bearer": {"body": {"muscle": 0.5}, "hair": True, "pose": {"leg_l": ((0.08, -0.9, 0.5), (0.0, -1, -0.12)), "leg_r": ((-0.08, -1, -0.35), (0, -0.8, -0.6)), "foot_r": (0, -0.7, 0.8), "bend": (12, 0, 0), "arm_r": ((-0.5, 0.35, 0.5), (0.05, 1, 0.1)), "arm_l": ((0.5, 0.35, 0.5), (-0.05, 1, 0.1)), "curl_l": 0.8, "curl_r": 0.8},
                   "cloth": {"kind": "cloak", "length": 0.92, "fine": 120}, "faces": 2200},
    "d88_fighter": {"body": {"muscle": 0.8}, "hair": True, "pose": {"leg_l": ((0.25, -0.7, 0.8), (0.0, -1, 0.02)), "leg_r": ((-0.2, -0.9, -0.55), (-0.05, -0.8, -0.65)), "foot_r": (0, -0.7, 0.7), "bend": (8, 25, 0), "head": (0, -18, 0), "arm_l": ((0.5, 0.0, 0.9), (0.1, 0.35, 1)), "curl_l": 0.9,
                    "arm_r": ((-0.7, 0.55, -0.35), (-0.1, 0.8, 0.5)), "curl_r": 0.95}, "cloth": {"kind": "cloak", "length": 0.8, "wind": (0, 0, -4), "fine": 120}, "add": [helmet, shield("L", 0.34), sword("R", (0.1, 0.8, -0.6))], "faces": 2600},
    "d88_fallen": {"body": {"muscle": 0.5}, "hair": True, "pose": {"tilt": (-78, 0, 0), "leg_l": ((0.12, 0.35, 1), (0.02, -0.75, 0.8)), "leg_r": ((-0.12, 0.0, 1), (0, -0.05, 1)), "bend": (-8, 0, 0), "head": (-14, 30, 0), "arm_l": ((0.9, -0.2, -0.4), (0.7, -0.2, -0.9)), "arm_r": ((-0.5, 0.2, 0.8), (0.4, 0.1, 0.9))},
                   "cloth": {"kind": "cloak", "length": 0.8, "fine": 110}, "faces": 2200},
    "d88_captain": {"body": {"muscle": 0.4, "height": 1.82}, "hair": True, "pose": {**STAND, "arm_r": ((-0.95, 0.12, 0.35), (-1, 0.2, 0.2)), "hand_r": (-1, 0.15, 0.1), "curl_r": 0.15, "arm_l": ((0.4, -0.9, 0.1), (-0.3, -0.7, 0.6)), "head": (-4, -45, 0), "bend": (0, -14, 0)},
                    "cloth": {"kind": "cloak", "length": 1.15, "wind": (2.5, 0, -1), "fine": 130}, "add": [helmet], "faces": 2600},
    "d88_queen": {"seed": 16, "face": "calm", "body": {"sex": "female", "old": 0.0, "height": 1.7}, "hair": "loose", "pose": {**LAP, "bend": (-14, 0, 8), "head": (-22, 24, 0), "arm_r": ((-0.5, -0.5, 0.6), (0.55, 0.4, 0.5)), "arm_l": ((0.8, -0.5, 0.0), (0.7, -0.5, 0.5))},
                  "cloth": {"kind": "cloak", "length": 1.2, "fine": 120}, "add": [crown], "faces": 2600},
}
