"""The traitors in the ice, and the three whom Lucifer chews. b18_titans.py makes the visor of the one in Ptolomea."""
import numpy as np
import trimesh

STILL = {"leg_l": ((0.05, -1, 0.04), (0.0, -1, -0.03)), "leg_r": ((-0.05, -1, 0.0), (0.0, -1, -0.03)), "foot_l": (0, -0.8, 0.6), "foot_r": (0, -0.8, 0.6)}


def _on_head(body, points):
    return body.at["head"] + (np.array(points, float) - body.head("head")) @ body.turned["head"].T


def visor(body):
    """The first tears, frozen: a crystal cup beneath each brow, run together over the nose."""
    ball = trimesh.creation.icosphere(4, 1.0)
    p = ball.vertices.copy()
    lump = 1 + 0.10 * np.sin(p[:, 0] * 9 + 1) * np.sin(p[:, 1] * 11) + 0.07 * np.sin(p[:, 0] * 23) * np.cos(p[:, 1] * 19)
    p = p * lump[:, None] * [0.066, 0.024, 0.026] + [0, 1.650, 0.141]
    down = np.clip(1.648 - p[:, 1], 0, 1) # Icicles.
    p[:, 1] -= down * (1.2 + 1.6 * np.clip(np.sin(p[:, 0] * 260), 0, 1))
    return trimesh.Trimesh(_on_head(body, p), ball.faces, process=False)


FIGURES = {
    # Wholly covered. Some lie, some stand on their heads or on their feet, and one is bent like a bow.
    "b18_prone": {"body": {"weight": -0.5, "muscle": 0.4}, "pose": {"tilt": (88, 0, 0), "bend": (-6, 8, 0), "head": (-22, 50, 0), "arm_l": ((0.7, 0.1, 0.7), (-0.2, 0.05, 1)), "arm_r": ((-0.9, 0.0, 0.1), (-0.3, 0.1, -1)), "leg_l": ((0.2, 0.0, -1), (0.0, 0.05, -1)), "leg_r": ((-0.35, 0.05, -0.9), (0.5, 0.15, -0.85)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.3, -1)}, "faces": 1100},
    "b18_supine": {"body": {"sex": "female", "weight": -0.2}, "hair": True, "pose": {"tilt": (-86, 0, 0), "bend": (-10, 0, 6), "head": (-14, 24, 0), "arm_l": ((0.9, 0.25, 0.2), (0.2, 0.75, 0.6)), "arm_r": ((-0.7, 0.2, -0.6), (0.5, 0.65, -0.4)), "leg_l": ((0.12, 0.25, 1), (0.05, -0.3, 1)), "leg_r": ((-0.2, 0.02, 1), (0.1, -0.05, 1)), "mouth": 0.5}, "faces": 1100},
    "b18_erect": {"body": {"weight": -0.6, "old": 0.4}, "pose": {**STILL, "head": (-38, 6, 0), "bend": (-6, 0, 0), "arm_l": ((0.22, -1, 0.05), (0.02, -1, 0.15)), "arm_r": ((-0.25, -0.95, 0.1), (0.35, 0.3, 0.8)), "mouth": 0.7}, "faces": 1100},
    "b18_headlong": {"body": {"muscle": 0.6, "weight": -0.3}, "pose": {"tilt": (0, 0, 180), "head": (-20, 10, 0), "bend": (-14, 10, 0), "arm_l": ((-0.6, -0.8, 0.3), (0.1, -0.9, 0.5)), "arm_r": ((0.8, -0.2, 0.3), (0.3, -0.9, 0.2)), "leg_l": ((-0.15, 1, 0.12), (0.0, 1, -0.2)), "leg_r": ((0.2, 0.85, 0.5), (0.0, 0.8, -0.6)), "foot_l": (0, 0.9, 0.4), "foot_r": (0, 0.9, 0.2)}, "faces": 1100},
    "b18_bow": {"body": {"muscle": 0.5, "weight": -0.4}, "pose": {"tilt": (96, 0, 0), "bend": (-64, 0, 0), "head": (-34, 0, 0), "arm_l": ((0.3, 0.45, -0.9), (-0.05, 0.5, -0.9)), "arm_r": ((-0.3, 0.45, -0.9), (0.05, 0.5, -0.9)), "leg_l": ((0.12, 0.35, -0.95), (0.0, 1, 0.35)), "leg_r": ((-0.12, 0.35, -0.95), (0.0, 1, 0.35)), "foot_l": (0, 0.7, 0.7), "foot_r": (0, 0.7, 0.7), "mouth": 0.5}, "faces": 1100},
    # Both hands under the ice.
    "b18_under": {"body": {"weight": -0.5, "muscle": 0.6}, "pose": {"tilt": (-24, 0, 0), "bend": (-10, 0, 8), "head": (-34, 12, 0), "arm_l": ((0.5, 0.95, 0.35), (-0.05, 1, 0.2)), "arm_r": ((-0.6, 0.7, 0.5), (0.0, 1, 0.25)), "hand_l": (0.1, 0.15, 1), "hand_r": (-0.2, 0.15, 1), "curl_l": 0.1, "curl_r": 0.3, "mouth": 1.0,
                      "leg_l": ((0.15, -0.8, 0.6), (0.0, -0.9, -0.5)), "leg_r": ((-0.15, -1, 0.0), (0.0, -0.75, -0.7))}, "faces": 3200},
    "b18_curled": {"body": {"sex": "female", "weight": -0.4}, "hair": True, "pose": {"tilt": (20, 0, 75), "leg_l": ((0.45, 0.35, 0.85), (-0.5, -0.4, -0.6)), "leg_r": ((0.3, -0.1, 0.95), (-0.5, -0.4, -0.7)), "bend": (50, 0, 0), "head": (40, 0, 0), "arm_l": ((0.2, 0.1, 1), (-0.8, 0.2, 0.2)), "arm_r": ((0.1, -0.5, 0.9), (0.5, 0.7, 0.2))}, "faces": 1100},
    # Caina: sunk to the breast, the face held down.
    "b18_bent": {"body": {"old": 0.5, "weight": -0.3}, "hair": True, "pose": {**STILL, "bend": (16, 0, 0), "head": (52, 8, 4), "arm_l": ((0.2, -1, 0.0), (0, -1, 0.1)), "arm_r": ((-0.2, -1, 0.0), (0, -1, 0.1)), "mouth": 0.2}, "cut": {"above": 1.12}, "stand": False, "sink": 1.30, "faces": 1500},
    "b18_turned": {"body": {"weight": -0.7, "muscle": 0.3}, "pose": {**STILL, "bend": (8, -10, 12), "head": (24, -46, 16), "arm_l": ((0.2, -1, 0.0), (0, -1, 0.1)), "arm_r": ((-0.2, -1, 0.0), (0, -1, 0.1)), "mouth": 0.55}, "cut": {"above": 1.05}, "stand": False, "sink": 1.24, "faces": 1500},
    # Bocca, who keeps his eyes down.
    "b18_bocca": {"body": {"old": 0.25, "weight": 0.2, "muscle": 0.4}, "hair": True, "pose": {**STILL, "bend": (10, 0, 0), "head": (22, 0, 0), "arm_l": ((0.2, -1, 0.0), (0, -1, 0.1)), "arm_r": ((-0.2, -1, 0.0), (0, -1, 0.1)), "mouth": 0.35}, "cut": {"above": 1.2}, "stand": False, "sink": 1.40, "faces": 11000},
    # Ptolomea: thrown back, and the eyes under a visor of ice.
    "b18_reversed": {"seed": None, "beard": False, "body": {"old": 0.7, "weight": 0.1}, "hair": "tonsure", "pose": {**STILL, "bend": (-40, 0, 0), "head": (-46, 0, 0), "arm_l": ((0.3, -1, -0.3), (0, -1, -0.1)), "arm_r": ((-0.3, -1, -0.3), (0, -1, -0.1)), "mouth": 0.45}, "cut": {"above": 1.16}, "stand": False, "sink": 1.31, "faces": 11000},
    # Two brothers, breast to breast, so close that their hair is mingled. Placed twice, face to face.
    "b18_brother": {"body": {"muscle": 0.6, "weight": -0.2}, "hair": True, "pose": {**STILL, "bend": (14, 0, 0), "head": (30, 26, 0), "arm_l": ((0.55, -0.8, 0.5), (0.1, -0.5, 0.9)), "arm_r": ((-0.55, -0.8, 0.5), (-0.1, -0.5, 0.9))}, "cut": {"above": 1.0}, "stand": False, "sink": 1.16, "faces": 6000},
    # Ugolino and the archbishop, frozen in one hole.
    "b18_ugolino": {"body": {"old": 0.6, "weight": -1.0, "muscle": 0.5}, "hair": True, "pose": {**STILL, "bend": (40, 0, 0), "head": (14, -14, 0), "mouth": 0.9, "arm_l": ((0.45, -0.35, 0.8), (-0.45, -0.25, 0.8)), "arm_r": ((-0.45, -0.35, 0.8), (0.4, -0.1, 0.85)), "curl_l": 0.7, "curl_r": 0.7}, "cut": {"above": 0.85}, "stand": False, "sink": 0.98, "faces": 10000},
    "b18_ruggieri": {"body": {"old": 0.7, "weight": 0.5}, "hair": "tonsure", "pose": {**STILL, "bend": (32, 6, 0), "head": (20, 20, 10), "mouth": 0.6, "arm_l": ((0.3, -1, 0.2), (0, -1, 0.3)), "arm_r": ((-0.3, -1, 0.2), (0, -1, 0.3))}, "cut": {"above": 0.95}, "stand": False, "sink": 1.12, "faces": 6000},
    # In the mouths. Judas, whose head is inside: only the back and the legs, which he plies.
    "b18_judas": {"body": {"muscle": 0.8, "weight": -0.5}, "pose": {"tilt": (-100, 0, 0), "bend": (-6, 0, 0), "arm_l": ((0.2, 0.2, -1), (0.0, 0.1, -1)), "arm_r": ((-0.2, 0.1, -1), (0.0, 0.1, -1)), "leg_l": ((0.45, 0.05, 0.85), (0.15, -0.92, 0.35)), "leg_r": ((-0.32, -0.55, 0.75), (-0.10, -0.95, -0.10)), "foot_l": (0.1, -0.9, 0.4), "foot_r": (0, -0.95, 0.35)}, "stand": False, "faces": 3600},
    # The other two have their legs in the mouths, and the heads hang down.
    "b18_brutus": {"body": {"muscle": 0.6, "weight": -0.6}, "pose": {"tilt": (176, 0, 0), "bend": (-20, 24, 16), "head": (-28, -20, 0), "arm_l": ((0.85, -0.30, 0.45), (0.15, -0.95, 0.25)), "arm_r": ((-0.75, -0.65, 0.10), (0.65, -0.55, 0.50)), "leg_l": ((0.14, 0.62, -0.8), (0, 0.20, -1)), "leg_r": ((-0.14, 0.62, -0.8), (0, 0.20, -1)), "curl_l": 0.7}, "stand": False, "faces": 3600},
    "b18_cassius": {"body": {"muscle": 1.1, "weight": 0.4}, "pose": {"tilt": (176, 0, 0), "bend": (-26, -8, 0), "head": (-30, 10, 0), "mouth": 0.7, "arm_l": ((0.50, -0.85, 0.35), (0.10, -1, 0.15)), "arm_r": ((-0.90, -0.10, 0.40), (-0.20, -0.95, 0.10)), "leg_l": ((0.14, 0.62, -0.8), (0, 0.20, -1)), "leg_r": ((-0.14, 0.62, -0.8), (0, 0.20, -1))}, "stand": False, "faces": 3600},
}
