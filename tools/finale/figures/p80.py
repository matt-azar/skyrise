"""Pride: the angel at the gate, the old man on the shore, the bent ones under their stones, the people
of the three stories in the wall and the proud under foot. tools/finale/p80_relief.py puts the last two together."""
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from p80_things import beard, boulder, feathers, harp, helmet, lily, more_arms, rod, shield, sword, trumpet, tambourine, veil, web_legs

STAND = {"leg_l": ((0.1, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.14), (-0.02, -1, -0.12))}
STRIDE = {"leg_l": ((0.06, -1, 0.42), (0.02, -1, -0.02)), "leg_r": ((-0.06, -1, -0.2), (-0.02, -1, -0.45)), "foot_r": (0, -0.7, 0.75)}
KNEES = {"leg_l": ((0.12, -1, 0.25), (0.05, -0.12, -1)), "leg_r": ((-0.12, -1, 0.25), (-0.05, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}
ASTRIDE = {"leg_l": ((0.62, -0.62, 0.6), (0.05, -1, -0.12)), "leg_r": ((-0.62, -0.62, 0.6), (-0.05, -1, -0.12)), "foot_l": (0.15, -0.25, 1), "foot_r": (-0.15, -0.25, 1)}
CORBEL = {"tilt": (18, 0, 0), "leg_l": ((0.24, 0.12, 1), (0.02, -1, -0.32)), "leg_r": ((-0.24, 0.12, 1), (-0.02, -1, -0.32)), "bend": (52, 0, 0)}


def wings(high=0.55, out=1.0, back=0.5, long=1.0, sides=(-1, 1)):
    """Two wings behind the shoulders."""
    def make(body):
        parts = []
        for side in sides:
            root = body.at["clavicle.L" if side > 0 else "clavicle.R"] + body.turned["spine01"] @ np.array([side * 0.05, -0.02, -0.12])
            arm = [root, root + np.array([side * 0.42 * out, high * 0.8, -back * 0.5]) * long, root + np.array([side * 1.0 * out, high * 1.05, -back * 0.75]) * long]
            parts.append(feathers(arm, [(side * 0.12, -1, -0.12), (side * 0.32, -1, -0.12), (side * 0.75, -0.75, -0.1)], [0.55 * long, 0.95 * long, 1.15 * long], (0, 0.15, 1), 0.23 * long))
        return trimesh.util.concatenate(parts)
    return make


def load(seed, size, lift=0.0, back=0.0, flat=0.72):
    """A boulder on the neck and shoulders."""
    def make(body):
        at = body.at["neck01"] + body.turned["spine01"] @ np.array([0, 0.02, -0.12])
        return boulder(seed, at + [0, size * flat * 0.72 + lift, back], (size, size * flat, size * 0.92))
    return make


def web(body):
    return web_legs(body.at["root"] + [0, 0.0, -0.1])


FIGURES = {
    # The angel of the gate, seated on the threshold, in ash gray, with the sword across his knees.
    "p80_porter": {"body": {"old": 0.0, "muscle": 0.4, "height": 1.95}, "hair": True, "pose": {"leg_l": ((0.24, -0.05, 1), (0.03, -1, 0.1)), "leg_r": ((-0.22, -0.05, 1), (-0.03, -1, -0.05)), "foot_l": (0.12, -0.12, 1), "foot_r": (-0.1, -0.12, 1),
                   "arm_r": ((-0.4, -0.75, 0.55), (0.0, 0.02, 1)), "hand_r": (0.05, 0.1, 1), "curl_r": 0.95, "arm_l": ((0.42, -0.6, 0.6), (-0.25, 0.42, 0.9)), "hand_l": (-0.2, 0.8, 0.6), "curl_l": 0.1, "bend": (2, 0, 0), "head": (14, 0, 0)},
                   "cloth": {"kind": "cloak", "length": 1.5, "fine": 190}, "add": [wings(0.75, 0.85, 0.35, 1.25), sword(1.35, (0, 0.95, 0.35))], "faces": 26000},
    # The old man on the shore, with his double beard.
    "p80_cato": {"body": {"old": 1.0, "muscle": 0.2, "height": 1.84}, "hair": True, "pose": {**STAND, "arm_r": ((-0.4, -0.45, 0.8), (-0.35, 0.15, 1)), "hand_r": (-0.3, 0.1, 1), "curl_r": 0.12, "arm_l": ((0.22, -1, 0.15), (-0.6, -0.15, 0.85)), "curl_l": 0.7, "bend": (6, -4, 0), "head": (4, -6, 0)},
                 "cloth": {"kind": "cloak", "length": 1.46, "fine": 190}, "add": [beard(0.42)], "faces": 16000},
    # Those who go bent, as corbels are carved: knees to the breast, a stone on the neck.
    "p80_bent_a": {"body": {"weight": -0.4, "muscle": 0.6}, "hair": True, "pose": {**CORBEL, "head": (18, 0, 0), "arm_l": ((0.55, 0.3, 0.75), (-0.2, 0.95, -0.35)), "arm_r": ((-0.55, 0.3, 0.75), (0.2, 0.95, -0.35)), "curl_l": 0.1, "curl_r": 0.1}, "add": [load(1, 0.62)], "faces": 9000},
    "p80_bent_b": {"body": {"old": 0.9, "weight": -0.5}, "hair": True, "pose": {**CORBEL, "tilt": (30, 0, 0), "bend": (44, 6, 0), "head": (-12, 20, 0), "leg_r": ((-0.2, -0.35, 1), (-0.02, -0.7, -0.75)), "arm_l": ((0.3, -0.75, 0.6), (-0.1, -0.7, 0.75)), "arm_r": ((-0.6, 0.35, 0.6), (0.25, 0.9, -0.4)), "mouth": 0.5}, "add": [load(4, 0.72, 0.03)], "faces": 10000},
    "p80_bent_c": {"body": {"muscle": 0.5, "weight": -0.2}, "hair": True, "pose": {**KNEES, "tilt": (26, 0, 0), "bend": (46, -8, 0), "head": (26, 0, 0), "arm_l": ((0.25, -0.95, 0.5), (-0.1, -0.6, 0.85)), "arm_r": ((-0.25, -0.95, 0.5), (0.1, -0.6, 0.85))}, "add": [load(7, 0.66)], "faces": 10000},

    # The Annunciation.
    "p80_gabriel": {"body": {"height": 1.8}, "hair": True, "pose": {"leg_l": ((0.12, -0.1, 1), (0.0, -1, -0.05)), "leg_r": ((-0.12, -1, 0.05), (0, -0.1, -1)), "foot_r": (0, -0.6, -0.7), "arm_r": ((-0.45, 0.05, 0.85), (-0.05, 0.75, 0.75)), "hand_r": (0, 0.9, 0.4), "curl_r": 0.35,
                    "arm_l": ((0.3, -0.75, 0.55), (0.1, 0.3, 0.95)), "curl_l": 0.9, "bend": (8, -8, 0), "head": (-2, -6, 0)}, "cloth": {"kind": "cloak", "length": 1.55, "wind": (0.4, 0, -4.5), "fine": 190}, "add": [wings(0.9, 0.55, 1.0, 1.05), lily("L")], "faces": 22000},
    "p80_mary": {"body": {"sex": "female", "height": 1.72}, "hair": "cropped", "pose": {**STAND, "arm_r": ((-0.2, -0.95, 0.35), (0.7, 0.5, 0.6)), "hand_r": (0.7, 0.4, 0.1), "curl_r": 0.1, "arm_l": ((0.35, -0.85, 0.4), (0.0, 0.1, 1)), "hand_l": (0.0, 0.4, 1), "curl_l": 0.08, "bend": (12, 12, 6), "head": (15, 8, 6)},
                 "add": [veil()], "cloth": {"kind": "cloak", "length": 1.42, "fine": 190}, "faces": 20000},
    # David before the ark, and those in front of him.
    "p80_david": {"body": {"muscle": 0.8, "height": 1.8}, "hair": True, "pose": {"leg_l": ((0.2, 0.05, 1), (0.05, -1, -0.45)), "leg_r": ((-0.1, -1, -0.05), (-0.02, -1, -0.28)), "foot_l": (0.1, -0.75, 0.6), "foot_r": (0, -0.8, 0.6), "arm_l": ((0.75, 0.55, 0.3), (0.2, 1, 0.1)), "arm_r": ((-0.6, -0.2, 0.75), (0.3, 0.35, 0.9)),
                  "bend": (-14, 18, -8), "head": (-24, 0, 0), "mouth": 0.4}, "cloth": {"kind": "cloak", "length": 0.98, "wind": (0, 0.8, -4.6)}, "add": [harp("R")], "faces": 18000},
    "p80_singer_a": {"body": {"sex": "female", "height": 1.68}, "hair": True, "pose": {**STRIDE, "arm_l": ((0.55, 0.65, 0.45), (-0.2, 1, 0.3)), "arm_r": ((-0.4, 0.55, 0.7), (0.35, 0.95, 0.2)), "curl_l": 0.7, "bend": (-8, 10, 0), "head": (-14, 6, 0), "mouth": 0.5}, "cloth": {"kind": "cloak", "length": 1.4, "wind": (0, 0, -2.6)}, "add": [tambourine], "faces": 13000},
    "p80_singer_b": {"body": {"old": 0.2}, "hair": True, "pose": {**STRIDE, "arm_l": ((0.35, 0.1, 0.9), (-0.15, 0.25, 0.9)), "arm_r": ((-0.35, -0.25, 0.85), (0.1, 0.75, 0.55)), "curl_l": 0.9, "curl_r": 0.9, "bend": (-6, 0, 0), "head": (-6, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.3, "wind": (0, 0, -2.2)}, "add": [trumpet], "faces": 13000},
    "p80_singer_c": {"body": {"sex": "female", "height": 1.66}, "hair": True, "pose": {**STAND, "arm_l": ((0.25, -0.75, 0.6), (-0.5, 0.35, 0.7)), "arm_r": ((-0.2, -0.85, 0.45), (0.5, 0.3, 0.75)), "bend": (-2, -10, 0), "head": (-12, -8, 0), "mouth": 0.7}, "add": [veil()], "cloth": {"kind": "cloak", "length": 1.42}, "faces": 12000},
    "p80_singer_d": {"body": {"old": 0.6, "weight": 0.2}, "hair": True, "pose": {**STRIDE, "arm_l": ((0.4, -0.3, 0.8), (0.1, 0.6, 0.8)), "arm_r": ((-0.25, -1, 0.1), (0.1, -0.7, 0.7)), "hand_l": (0, 0.9, 0.4), "curl_l": 0.1, "head": (-10, 16, 0), "mouth": 0.6}, "cloth": {"kind": "cloak", "length": 1.42, "wind": (0, 0, -1.6)}, "faces": 12000},
    "p80_michal": {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {**STAND, "arm_l": ((0.3, -0.85, 0.45), (-0.75, 0.05, 0.6)), "arm_r": ((-0.3, -0.8, 0.5), (0.35, 0.95, 0.3)), "hand_r": (0.5, 0.6, 0.1), "curl_r": 0.5, "bend": (12, 0, -8), "head": (14, 0, -10)}, "cloth": {"kind": "cloak", "length": 1.35}, "faces": 14000},
    # Trajan, his riders, and the widow at his bridle.
    "p80_trajan": {"body": {"old": 0.4, "muscle": 0.8, "height": 1.84}, "hair": True, "stand": False, "pose": {**ASTRIDE, "arm_r": ((-0.55, -0.1, 0.8), (-0.15, 0.3, 1)), "hand_r": (-0.1, 0.3, 1), "curl_r": 0.1, "arm_l": ((0.35, -0.85, 0.45), (-0.2, -0.05, 1)), "curl_l": 0.95, "bend": (6, -14, 0), "head": (16, -16, 0)},
                   "cloth": {"kind": "cloak", "length": 1.15, "wind": (0, 1.2, -6), "floor": -9}, "faces": 16000},
    "p80_rider": {"body": {"muscle": 0.7}, "hair": False, "stand": False, "pose": {**ASTRIDE, "arm_r": ((-0.5, -0.35, 0.65), (-0.05, 0.8, 0.5)), "curl_r": 0.95, "arm_l": ((0.35, -0.85, 0.45), (-0.2, -0.05, 1)), "curl_l": 0.95, "bend": (0, 6, 0), "head": (0, -14, 0)}, "cloth": {"kind": "cloak", "length": 0.95, "wind": (0, 1.0, -6), "floor": -9}, "add": [helmet, rod("R", 2.05)], "faces": 13000},
    "p80_soldier": {"body": {"muscle": 0.8, "height": 1.8}, "hair": False, "pose": {**STRIDE, "arm_r": ((-0.4, -0.35, 0.75), (-0.05, 0.9, 0.35)), "curl_r": 0.95, "arm_l": ((0.45, -0.8, 0.25), (0.1, 0.1, 1)), "curl_l": 0.9, "head": (0, 8, 0)}, "cloth": {"kind": "cloak", "length": 0.95, "wind": (0, 0, -3)}, "add": [helmet, shield, rod("R", 2.55)], "faces": 13000},
    "p80_widow": {"body": {"sex": "female", "old": 0.5, "height": 1.66}, "hair": "cropped", "pose": {"leg_l": ((0.1, -0.35, 1), (0, -1, -0.15)), "leg_r": ((-0.1, -1, -0.05), (0, -0.25, -1)), "foot_r": (0, -0.7, -0.6), "arm_l": ((0.35, 0.55, 0.85), (0.0, 0.85, 0.6)), "arm_r": ((-0.25, -0.1, 0.9), (0.25, 0.55, 0.85)), "hand_r": (0.1, 0.8, 0.5), "curl_l": 0.8, "curl_r": 0.1, "bend": (-6, 0, 0), "head": (-28, 0, 0), "mouth": 0.5},
                  "add": [veil()], "cloth": {"kind": "cloak", "length": 1.42, "wind": (0, 0, -1.0), "fine": 190}, "faces": 18000},

    # The proud, thrown down. They are seen from above, so they lie or stand flat against the ground.
    "p80_lucifer": {"body": {"muscle": 0.9, "height": 1.9}, "hair": True, "stand": False, "pose": {"arm_l": ((0.9, 0.35, 0.2), (0.7, 0.75, 0.15)), "arm_r": ((-0.75, 0.75, 0.2), (0.35, 0.9, 0.2)), "curl_l": 0.1, "curl_r": 0.35, "leg_l": ((0.55, -0.85, 0.15), (-0.35, -1, -0.15)), "leg_r": ((-0.2, -1, 0.1), (-0.15, -1, -0.25)), "foot_l": (0.1, -1, 0.2), "foot_r": (-0.1, -1, 0.3), "bend": (-8, 22, 14), "head": (-8, 30, 12), "mouth": 0.8},
                    "add": [wings(0.15, 1.05, 0.12, 1.35)], "faces": 20000},
    "p80_briareus": {"body": {"muscle": 1.0, "weight": 0.5, "old": 0.4}, "hair": True, "stand": False, "pose": {"arm_l": ((1, 0.05, -0.1), (0.75, -0.6, 0.15)), "arm_r": ((-0.6, 0.8, 0.15), (0.3, 0.95, 0.2)), "leg_l": ((0.4, -0.9, 0.35), (0.1, -0.75, -0.55)), "leg_r": ((-0.3, -1, 0.0), (-0.1, -1, 0.0)), "foot_l": (0.5, -0.8, 0.1), "foot_r": (-0.6, -0.8, 0.2), "bend": (-10, -12, -10), "head": (-20, -40, -12), "mouth": 0.9}, "add": [beard(0.24), rod("chest", 2.4), more_arms({"muscle": 1.0, "weight": 0.5, "old": 0.4}, ((((1, 0.5, 0), (0.7, 0.8, 0.2)), ((-0.9, 0.2, 0), (-0.9, -0.4, 0.2))), (((0.9, -0.5, 0.1), (0.2, -1, 0.1)), ((-0.8, -0.5, 0.1), (-0.7, 0.4, 0.25))), (((0.6, 0.9, 0.0), (-0.1, 1, 0.1)), ((-0.4, -1, 0.1), (-0.5, -0.8, 0.3)))))], "faces": 18000},
    "p80_nimrod": {"body": {"muscle": 0.9, "weight": 0.3, "old": 0.4, "height": 1.95}, "hair": True, "stand": False, "pose": {**STAND, "arm_l": ((0.75, -0.35, 0.35), (0.35, 0.85, 0.3)), "arm_r": ((-0.55, -0.7, 0.35), (-0.5, -0.6, 0.5)), "hand_l": (0.0, 1, 0.1), "curl_l": 0.05, "curl_r": 0.05, "bend": (4, -14, 0), "head": (6, 34, 10), "mouth": 0.4}, "cloth": {"kind": "cloak", "length": 0.95, "open": 0.4}, "add": [beard(0.26)], "faces": 16000},
    "p80_niobe": {"body": {"sex": "female", "height": 1.74, "old": 0.25}, "hair": True, "pose": {**KNEES, "arm_l": ((0.65, 0.55, 0.35), (0.25, 1, 0.1)), "arm_r": ((-0.55, 0.35, 0.55), (0.55, 0.85, 0.05)), "hand_r": (0.8, 0.3, -0.2), "curl_l": 0.05, "bend": (-14, 0, 10), "head": (-30, 0, 14), "mouth": 0.9}, "cloth": {"kind": "cloak", "length": 1.45}, "faces": 16000},
    "p80_child_a": {"body": {"height": 1.3, "weight": -0.3}, "hair": True, "stand": False, "pose": {"arm_l": ((0.9, 0.35, 0.1), (0.2, 0.95, 0.1)), "arm_r": ((-0.85, -0.5, 0.1), (-0.35, -0.95, 0.15)), "leg_l": ((0.45, -0.9, 0.2), (-0.25, -0.95, -0.2)), "leg_r": ((-0.12, -1, 0.05), (-0.1, -1, 0)), "foot_l": (0.3, -0.9, 0.2), "foot_r": (-0.4, -0.9, 0.2), "head": (0, 45, 16)}, "faces": 6000},
    "p80_child_b": {"body": {"sex": "female", "height": 1.35}, "hair": True, "stand": False, "pose": {"arm_l": ((0.35, 0.9, 0.2), (-0.75, 0.55, 0.1)), "arm_r": ((-0.95, 0.1, 0.1), (-0.9, 0.35, 0.05)), "leg_l": ((0.6, -0.75, 0.25), (-0.6, -0.75, -0.2)), "leg_r": ((-0.05, -1, 0.1), (0.1, -1, -0.1)), "foot_l": (0, -1, 0.2), "foot_r": (0.3, -0.9, 0.2), "bend": (0, 0, 16), "head": (0, -50, 0)}, "cloth": {"kind": "cloak", "length": 0.75}, "faces": 7000},
    "p80_saul": {"body": {"muscle": 0.7, "old": 0.6, "height": 1.88}, "hair": True, "pose": {**KNEES, "tilt": (16, 0, 0), "bend": (30, 0, 0), "head": (4, -30, 0), "arm_l": ((0.45, -0.9, 0.3), (-0.35, -0.55, 0.55)), "arm_r": ((-0.5, -0.75, -0.2), (-0.25, -0.95, 0.15)), "curl_l": 0.7, "curl_r": 0.1}, "cloth": {"kind": "cloak", "length": 1.1, "wind": (0, 0, -3)}, "add": [beard(0.2), sword(1.5, (0, 0.62, 0.42), (0, -0.85, -0.55))], "faces": 15000},
    "p80_arachne": {"body": {"sex": "female", "height": 1.7, "weight": -0.4}, "hair": True, "stand": False, "pose": {"arm_l": ((0.85, 0.25, 0.3), (0.65, 0.7, 0.2)), "arm_r": ((-0.8, 0.45, 0.25), (-0.35, 0.95, 0.15)), "curl_l": 0.25, "curl_r": 0.25, "bend": (-6, 0, -10), "head": (4, 26, -14), "mouth": 0.7, "leg_l": ((0.35, -1, 0.3), (0.2, -0.6, -0.9)), "leg_r": ((-0.35, -1, 0.3), (-0.2, -0.6, -0.9))}, "add": [web], "faces": 18000},
    "p80_rehoboam": {"body": {"old": 0.3, "height": 1.8}, "hair": True, "pose": {"leg_l": ((0.15, -0.85, 0.6), (0.02, -1, -0.35)), "leg_r": ((-0.15, -1, -0.15), (-0.02, -0.95, -0.45)), "arm_l": ((0.5, -0.1, 0.8), (0, 0.15, 1)), "arm_r": ((-0.5, 0.5, -0.6), (-0.1, 0.9, 0.4)), "curl_l": 0.9, "curl_r": 0.05, "bend": (14, -30, 0), "head": (-4, -60, 0), "mouth": 0.8}, "cloth": {"kind": "cloak", "length": 1.2, "wind": (0, 1.5, -7)}, "faces": 15000},
}
