"""The avaricious, who lie face down in the dust, bound by the feet and hands, with Pope Adrian among them,
Statius, and the people of the three reliefs in the cliff."""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from b13 import _bag, _placed, _slab, crown

PRONE = (90, 0, 0)
FLAT_LEGS = {"leg_l": ((0.1, -0.03, -1), (0.0, -0.03, -1)), "leg_r": ((-0.1, -0.03, -1), (0.0, -0.03, -1)), "foot_l": (0.12, -0.35, -1), "foot_r": (-0.12, -0.35, -1)}
BOUND_LEGS = {"leg_l": ((0.0, -0.03, -1), (-0.05, -0.03, -1)), "leg_r": ((0.0, -0.03, -1), (0.05, -0.03, -1)), "foot_l": (0.05, -0.3, -1), "foot_r": (-0.05, -0.3, -1)}


def rope(points, radius=0.011, twists=26):
    """A laid cord along a closed path: two strands turned round each other."""
    points = np.array(points, float)
    points = np.concatenate([points, points[:1]])
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    t = np.linspace(0, far[-1], 90, endpoint=False)
    path = np.stack([np.interp(t, far, points[:, i]) for i in range(3)], 1)
    strands = []
    for k in range(2):
        v, f, m = [], [], 6
        for i in range(len(path)):
            way = path[(i + 1) % len(path)] - path[i - 1]
            way /= np.linalg.norm(way)
            side = np.cross(way, [0.1, 0.2, 0.97])
            side /= np.linalg.norm(side)
            up = np.cross(way, side)
            a = 2 * np.pi * (i / len(path) * twists + k / 2)
            at = path[i] + (np.cos(a) * side + np.sin(a) * up) * radius * 0.8
            for j in range(m):
                b = 2 * np.pi * j / m
                v.append(at + (np.cos(b) * side + np.sin(b) * up) * radius)
        n = len(path)
        for i in range(n):
            for j in range(m):
                a_, b_ = i * m + j, i * m + (j + 1) % m
                c_, d_ = (i + 1) % n * m + j, (i + 1) % n * m + (j + 1) % m
                f += [[a_, b_, d_], [a_, d_, c_]]
        strands.append(trimesh.Trimesh(v, f, process=False))
    return trimesh.util.concatenate(strands)


def bond(one, other, wide, turns=3, spread=0.018):
    """Cord wound round two limbs lying beside each other. `wide` is how far it stands off."""
    def made(body):
        a, b = body.at[one], body.at[other]
        elbow = {"wrist": "lowerarm01", "foot": "lowerleg01"}[one.split(".")[0]]
        along = (a - body.at[elbow + ".L"]) + (b - body.at[elbow + ".R"]) * 1.0
        if np.linalg.norm(along) < 0.12:
            along = np.cross(b - a, [0, 1, 0])
        along /= np.linalg.norm(along)
        across = b - a
        across -= along * (across @ along)
        half = np.linalg.norm(across) / 2
        across = across / max(half * 2, 1e-6) if half > 0.01 else np.cross(along, [0, 1, 0])
        up = np.cross(along, across)
        middle, parts = (a + b) / 2, []
        back = along * (-0.05 if one.startswith("foot") else -0.03)
        for i in range(turns):
            c = np.linspace(0, 2 * np.pi, 28, endpoint=False)
            shift = (i - (turns - 1) / 2) * spread
            ring = middle + back + along * shift + np.outer(np.cos(c), across) * (half + wide) + np.outer(np.sin(c), up) * wide * 1.12 + np.outer(np.sin(c * 2 + i), along) * 0.006
            parts.append(rope(ring, 0.0085))
        return trimesh.util.concatenate(parts)
    return made


WRISTS, ANKLES = bond("wrist.L", "wrist.R", 0.046, 4), bond("foot.L", "foot.R", 0.062, 4)


def wreath(body):
    """Leaves of myrtle round the brow, as Statius says he deserved."""
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    skull = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    middle = (skull.min(0) + skull.max(0)) / 2
    parts = []
    for i in range(44):
        a = 2 * np.pi * (i // 2) / 22 + (i % 2) * 0.1
        leaf = trimesh.creation.icosphere(1, 1.0)
        leaf.vertices = leaf.vertices * [0.0045, 0.012, 0.03]
        leaf.apply_transform(trimesh.transformations.euler_matrix(0.5 if i % 2 else -0.45, a + np.pi / 2 - 0.35, 0.3))
        leaf.vertices = _placed(body, "head", leaf.vertices + [middle[0] + np.sin(a) * 0.094, top - 0.075 + (0.012 if i % 2 else -0.004), middle[2] + np.cos(a) * 0.114])
        parts.append(leaf)
    return trimesh.util.concatenate(parts)


def _bowl(at, r, deep):
    """A shallow dish."""
    c = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    v, f = [], []
    line = [(0.0, 0.0), (0.45, 0.02), (0.85, 0.5), (1.0, 1.0), (1.08, 1.02), (0.95, 0.4), (0.5, -0.12), (0.0, -0.14)]
    for out, up in line:
        v += [[np.cos(a) * r * out, up * deep, np.sin(a) * r * out] for a in c]
    for i in range(len(line) - 1):
        for j in range(28):
            a, b = i * 28 + j, i * 28 + (j + 1) % 28
            f += [[a, b, b + 28], [a, b + 28, a + 28]]
    return trimesh.Trimesh(np.array(v) + at, f, process=False)


def ladle(body):
    """The long spoon from which the gold is poured."""
    hand = (body.at["wrist.L"] + body.at["wrist.R"]) / 2 + [0, 0.02, 0.1]
    far = hand + [0.0, 0.1, 0.6]
    bar = trimesh.creation.cylinder(0.014, segment=[hand - [0, 0.08, 0.35], far], sections=10)
    return trimesh.util.concatenate([bar, _bowl(far + [0, -0.03, 0.1], 0.12, 0.09)])


def _facing_out(make):
    def made(body):
        mesh = make(body)
        mesh.invert()
        return mesh
    return made


def apple(body):
    ball = trimesh.creation.icosphere(3, 0.042)
    ball.vertices += body.at["wrist.R"] + body.turned["wrist.R"] @ (body.joints["finger3-1.R-head"] - body.head("wrist.R") if "finger3-1.R-head" in body.joints else np.array([0, -0.08, 0])) + [0, 0.05, 0]
    return ball


def stool(body):
    y, z = body.at["root"][1] - 0.13, body.at["root"][2]
    return trimesh.util.concatenate([_slab((-0.32, 0.0, z - 0.3), (0.32, 0.1, z + 0.3), 0.02), _slab((-0.26, 0.08, z - 0.24), (0.26, y - 0.07, z + 0.24), 0.02), _slab((-0.34, y - 0.09, z - 0.32), (0.34, y, z + 0.32), 0.025)])


def thrown(body):
    """Saint Nicholas's purse, held over the sill."""
    return _bag(body.at["wrist.R"] + [0.0, -0.04, 0.09], 0.085, 3)


HANDS_BEHIND = {"arm_l": ((0.42, 0.13, -1), (-0.72, 0.2, -0.5)), "arm_r": ((-0.42, 0.13, -1), (0.72, 0.26, -0.44)), "hand_l": (-0.75, 0.1, -0.7), "hand_r": (0.75, 0.16, -0.7), "curl_l": 0.3, "curl_r": 0.35}
OLD, THIN, STRONG = {"old": 0.8, "weight": -0.3}, {"weight": -0.65, "muscle": 0.3}, {"muscle": 0.8, "weight": 0.1}

FIGURES = {
    # Hands bound behind the back, the brow in the dust.
    "p84_bound": {"body": STRONG, "hair": True, "pose": {**BOUND_LEGS, **HANDS_BEHIND, "tilt": PRONE, "head": (6, 0, 0)}, "add": [WRISTS, ANKLES], "faces": 9000},
    # The same, an old man, with the face turned aside.
    "p84_bound_old": {"body": OLD, "hair": "tonsure", "pose": {**BOUND_LEGS, **HANDS_BEHIND, "tilt": (91, 0, 0), "bend": (-2, 0, 6), "head": (2, 62, 0)}, "add": [WRISTS, ANKLES], "faces": 9000},
    # Both arms stretched out ahead.
    "p84_stretched": {"body": THIN, "hair": True, "pose": {**BOUND_LEGS, "tilt": (91, 0, 0), "head": (4, 0, 0), "arm_l": ((0.32, 0.02, 1), (0.02, -0.07, 1)), "arm_r": ((-0.36, 0.02, 1), (0.05, -0.07, 1)), "hand_l": (0.0, -0.05, 1), "hand_r": (0.05, -0.05, 1), "curl_l": 0.12, "curl_r": 0.4}, "add": [ANKLES], "faces": 9000},
    # A woman under a cloak, the forehead on her folded arms.
    "p84_veiled": {"body": {"sex": "female", "height": 1.66}, "hair": True, "pose": {**FLAT_LEGS, "tilt": (88, 0, 0), "head": (8, 12, 0), "arm_l": ((0.85, -0.12, 0.6), (-0.9, -0.05, 0.45)), "arm_r": ((-0.85, -0.12, 0.65), (0.9, 0.02, 0.35)), "curl_l": 0.2, "curl_r": 0.2},
                   "cloth": {"kind": "cloak", "length": 1.35, "open": 1.3, "wide": 0.56}, "faces": 9000},
    # Arms out like a cross.
    "p84_cross": {"body": {"weight": 0.1, "muscle": 0.4}, "hair": True, "pose": {**FLAT_LEGS, "tilt": (90, 0, 0), "head": (3, -48, 0), "arm_l": ((1, 0.0, 0.12), (1, -0.08, 0.2)), "arm_r": ((-1, 0.0, 0.05), (-1, -0.08, -0.12)), "hand_l": (1, -0.04, 0.25), "hand_r": (-1, -0.04, 0.0), "curl_l": 0.1, "curl_r": 0.55}, "faces": 9000},
    # Folded over the knees, the hands laid flat before the head.
    "p84_folded": {"body": {"sex": "female", "weight": -0.4, "height": 1.68}, "hair": True, "pose": {"tilt": (72, 0, 0), "bend": (46, 0, 0), "head": (8, 0, 0), "leg_l": ((0.14, -0.62, 0.8), (0.0, -0.18, -1)), "leg_r": ((-0.14, -0.62, 0.8), (0.0, -0.18, -1)), "foot_l": (0, -0.2, -1), "foot_r": (0, -0.2, -1),
                   "arm_l": ((0.35, -0.12, 1), (-0.15, -0.16, 1)), "arm_r": ((-0.35, -0.12, 1), (0.15, -0.16, 1)), "hand_l": (-0.1, 0, 1), "hand_r": (0.1, 0, 1), "curl_l": 0.05, "curl_r": 0.05}, "cloth": {"kind": "cloak", "length": 1.1, "open": 1.1, "wide": 0.62}, "faces": 9000},
    # Hands clasped over the back of the head.
    "p84_covered": {"body": {"weight": 0.55, "old": 0.4, "fat": 0.4}, "hair": True, "pose": {**BOUND_LEGS, "tilt": (91, 0, 0), "head": (-2, 0, 0), "arm_l": ((0.95, 0.1, 0.3), (-0.72, 0.4, 0.42)), "arm_r": ((-0.95, 0.1, 0.3), (0.72, 0.34, 0.42)), "hand_l": (-0.9, -0.05, 0.3), "hand_r": (0.9, 0.05, 0.25), "curl_l": 0.35, "curl_r": 0.35}, "add": [ANKLES], "faces": 9000},
    # Pope Adrian: on his face in the great cloak, one hand open toward the keys. The head is lifted a little to the side to speak.
    "p84_adrian": {"body": {"old": 0.9, "weight": 0.2}, "hair": "tonsure", "pose": {**BOUND_LEGS, "tilt": (86, 0, 0), "bend": (-8, 0, 0), "head": (-10, 38, 0), "arm_l": ((0.85, -0.12, 0.6), (-0.9, -0.05, 0.45)), "arm_r": ((-0.8, -0.16, 0.62), (0.75, 0.02, 0.6)), "curl_l": 0.2, "curl_r": 0.25},
                   "cloth": {"kind": "cloak", "length": 1.62, "open": 1.3, "wide": 0.74, "folds": 13, "fine": 190}, "faces": 15000},
    # Statius, risen, with a hand to his breast, who looks down on those who still lie there.
    "p84_statius": {"body": {"old": 0.3}, "hair": True, "pose": {"bend": (6, 0, 0), "head": (20, 16, 0), "arm_l": ((0.22, -1, 0.15), (0.35, -0.55, 0.85)), "arm_r": ((-0.28, -1, 0.2), (0.62, 0.45, 0.72)), "hand_l": (0.3, -0.3, 1), "hand_r": (0.8, 0.35, 0.1), "curl_l": 0.1, "curl_r": 0.15,
                    "leg_l": ((0.1, -1, 0.2), (0.02, -1, -0.12)), "leg_r": ((-0.1, -1, -0.05), (0, -1, -0.12))}, "cloth": {"kind": "cloak", "length": 1.42, "folds": 11}, "add": [wreath], "faces": 14000},
}
LYING = ("p84_bound", "p84_bound_old", "p84_stretched", "p84_veiled", "p84_cross", "p84_folded", "p84_covered")
# The same for those far from the way.
FIGURES |= {name + "_far": {**FIGURES[name], "faces": 1500} for name in LYING}

# Not made on their own: tools/finale/p84_things.py presses them into the reliefs.
RELIEF = {
    # Midas at his table lifts an apple that has turned to gold.
    "p84_midas": {"body": {"old": 0.6, "weight": -0.3}, "hair": True, "pose": {"bend": (6, 0, 0), "head": (4, 0, 0), "mouth": 0.5, "arm_l": ((0.4, -0.85, 0.35), (0.25, 0.05, 1)), "arm_r": ((-0.35, -0.6, 0.75), (0.1, 0.65, 0.7)), "hand_r": (0, 0.8, 0.5), "curl_r": 0.6, "curl_l": 0.1,
                  "leg_l": ((0.16, -0.12, 1), (0.02, -1, 0.05)), "leg_r": ((-0.16, -0.12, 1), (-0.02, -1, -0.25)), "foot_l": (0, -0.1, 1), "foot_r": (0, -0.3, 1)}, "cloth": {"kind": "cloak", "length": 1.3, "open": 0.4}, "add": [_facing_out(crown), apple, stool], "faces": 12000},
    # Midas's daughter, who ran to him.
    "p84_daughter": {"body": {"sex": "female", "height": 1.5, "weight": -0.2}, "hair": True, "pose": {"tilt": (12, 0, 0), "head": (-12, 0, 0), "arm_l": ((0.2, -0.1, 1), (0.05, 0.4, 1)), "arm_r": ((-0.2, -0.3, 1), (-0.05, 0.35, 1)), "curl_l": 0.1, "curl_r": 0.1,
                     "leg_l": ((0.08, -0.85, 0.6), (0.0, -0.95, -0.35)), "leg_r": ((-0.08, -0.9, -0.4), (0, -0.7, -0.75)), "foot_r": (0, -0.85, 0.4)}, "cloth": {"kind": "cloak", "length": 1.15, "wind": (0, 0.5, -4)}, "faces": 8000},
    # Crassus, held on his knees with his head back and his mouth open.
    "p84_crassus": {"body": {"weight": 0.5, "old": 0.4, "fat": 0.5}, "hair": True, "pose": {"bend": (-24, 0, 0), "head": (-46, 0, 0), "mouth": 1.0, "arm_l": ((0.35, -0.8, -0.5), (-0.3, -0.35, -0.8)), "arm_r": ((-0.35, -0.8, -0.5), (0.3, -0.35, -0.8)),
                    "leg_l": ((0.14, -1, 0.15), (0.03, -0.12, -1)), "leg_r": ((-0.14, -1, 0.15), (-0.03, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}, "cloth": {"kind": "cloak", "length": 0.95, "open": 0.7}, "faces": 9000},
    # The Parthian who pours.
    "p84_pourer": {"body": {"muscle": 0.8}, "hair": True, "pose": {"tilt": (6, 0, 0), "bend": (10, 0, 0), "head": (16, 0, 0), "arm_l": ((0.15, -0.3, 1), (0.02, 0.3, 1)), "arm_r": ((-0.2, -0.75, 0.6), (-0.02, 0.1, 1)), "curl_l": 0.9, "curl_r": 0.9,
                   "leg_l": ((0.08, -0.9, 0.5), (0.02, -1, -0.05)), "leg_r": ((-0.08, -1, -0.25), (0, -0.95, -0.35))}, "cloth": {"kind": "cloak", "length": 0.98}, "add": [ladle], "faces": 9000},
    # Saint Nicholas at the window, on his toes.
    "p84_nicholas": {"body": {"old": 0.4}, "hair": "tonsure", "pose": {"tilt": (8, 0, 0), "head": (-8, 0, 0), "arm_l": ((0.2, -0.5, 0.8), (0.0, 0.5, 0.9)), "arm_r": ((-0.12, 0.35, 1), (0.0, 0.3, 1)), "curl_r": 0.8, "curl_l": 0.2,
                     "leg_l": ((0.08, -0.95, 0.35), (0.02, -1, -0.1)), "leg_r": ((-0.08, -1, -0.2), (0, -0.92, -0.4)), "foot_r": (0, -0.8, 0.6), "foot_l": (0, -0.5, 0.9)}, "cloth": {"kind": "cloak", "length": 1.4}, "add": [thrown], "faces": 9000},
    # One of the three maidens, asleep sitting up.
    "p84_maiden": {"body": {"sex": "female", "height": 1.62}, "hair": True, "pose": {"bend": (26, 0, 0), "head": (34, 0, 10), "arm_l": ((0.2, -0.75, 0.6), (-0.4, -0.05, 0.8)), "arm_r": ((-0.2, -0.75, 0.6), (0.4, -0.15, 0.8)),
                   "leg_l": ((0.1, -0.1, 1), (0.02, -1, 0.1)), "leg_r": ((-0.1, -0.1, 1), (-0.02, -1, -0.1))}, "cloth": {"kind": "cloak", "length": 1.25}, "add": [stool], "faces": 7000},
}
