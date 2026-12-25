"""The violent: those who boil in the river, and those who lie, sit and run under the fire.

The trees, the centaurs, the harpies and the Minotaur are in tools/finale/b16_beasts.py.
"""
import numpy as np
import trimesh

LEAN = {"weight": -0.4, "muscle": 0.6}
STAND = {"leg_l": ((0.12, -1, 0.1), (0.03, -1, -0.1)), "leg_r": ((-0.12, -1, -0.05), (-0.02, -1, -0.12))}


def purse(body):
    """It hangs from the neck on a cord, down to the breast."""
    ball = trimesh.creation.icosphere(4, 1.0)
    p = ball.vertices.copy()
    around, y = np.arctan2(p[:, 0], p[:, 2]), p[:, 1]
    wide = np.where(y > 0.5, 1 - 0.72 * np.clip((y - 0.5) / 0.36, 0, 1) + 0.35 * np.clip((y - 0.86) / 0.14, 0, 1), 1.0) * (1 + 0.05 * np.sin(around * 9) * np.clip(y + 0.4, 0, 1))
    p = p * np.column_stack([wide, np.ones(len(p)), wide]) * [0.105, 0.125, 0.055]
    neck, breast = body.at["neck01"], body.at["spine02"]
    out = body.turned["spine02"] @ np.array([0, 0.0, 1.0])
    at = breast + out * 0.235 + [0, 0.0, 0]
    parts = [trimesh.Trimesh(p + at, ball.faces, process=False)]
    for side in (-1, 1):
        points = [at + [0, 0.11, 0], breast + out * 0.17 + [side * 0.07, 0.19, 0], neck + body.turned["neck01"] @ np.array([side * 0.075, 0.03, 0.05])]
        for a, b in zip(points, points[1:]):
            parts.append(trimesh.creation.cylinder(0.008, segment=[a, b], sections=6))
    return trimesh.util.concatenate(parts)


FIGURES = {
    # In the river. How deep each stands is up to the land.
    "b16_boil_a": {"body": LEAN, "hair": True, "pose": {**STAND, "bend": (-14, 10, 0), "head": (-34, 0, 0), "mouth": 1.0, "arm_l": ((0.55, 0.75, 0.35), (0.1, 1, 0.1)), "arm_r": ((-0.6, 0.6, 0.5), (0.15, 1, 0.25)), "curl_l": 0.35, "curl_r": 0.5}, "cut": {"above": 0.35}, "faces": 4200},
    "b16_boil_b": {"body": {"muscle": 0.8}, "hair": True, "pose": {**STAND, "bend": (12, -14, 0), "head": (16, -16, 0), "mouth": 0.5, "arm_l": ((0.7, 0.35, 0.45), (-0.75, 0.55, -0.2)), "arm_r": ((-0.7, 0.3, 0.5), (0.75, 0.6, -0.15)), "curl_l": 0.6, "curl_r": 0.6}, "cut": {"above": 0.35}, "faces": 4200},
    "b16_boil_c": {"body": {"sex": "male", "old": 0.6}, "hair": True, "pose": {**STAND, "bend": (-6, 18, 6), "head": (-18, 24, 0), "mouth": 0.8, "arm_l": ((0.9, -0.05, 0.4), (0.3, 0.55, 0.7)), "arm_r": ((-0.8, -0.35, 0.3), (-0.2, 0.2, 0.9)), "curl_l": 0.2}, "cut": {"above": 0.35}, "faces": 4200},
    "b16_boil_d": {"body": {"sex": "female", "weight": -0.3}, "hair": True, "pose": {**STAND, "bend": (-20, -8, 4), "head": (-26, -14, 0), "mouth": 0.9, "arm_l": ((0.35, 1, 0.1), (-0.35, 0.9, 0.2)), "arm_r": ((-0.45, -0.2, 0.8), (0.55, 0.6, 0.2)), "curl_l": 0.15, "curl_r": 0.5}, "cut": {"above": 0.35}, "faces": 4200},
    # On the sand: supine,
    "b16_lie_a": {"body": LEAN, "hair": True, "pose": {"tilt": (-90, 0, 0), "head": (10, 28, 0), "mouth": 0.8, "bend": (-8, 0, 6), "arm_l": ((0.75, 0.45, 0.2), (-0.65, 0.75, 0.3)), "arm_r": ((-1, -0.05, 0.25), (-0.5, 0.02, 1)), "leg_l": ((0.2, 0.7, 0.8), (0.05, -0.95, 0.6)), "leg_r": ((-0.25, 0.02, 1), (-0.12, 0, 1))}, "faces": 4000},
    "b16_lie_b": {"body": {"sex": "female"}, "hair": True, "pose": {"tilt": (-90, 0, 0), "head": (6, -36, 0), "mouth": 0.6, "bend": (-14, 12, 0), "arm_l": ((0.6, 0.02, -0.9), (-0.8, 0.15, -0.5)), "arm_r": ((-0.6, 0.65, -0.1), (0.4, 0.8, 0.3)), "leg_l": ((0.3, 0.02, 1), (0.1, 0, 1)), "leg_r": ((-0.45, 0.45, 0.85), (0.2, -0.55, 0.85))}, "faces": 4000},
    # drawn up,
    "b16_sit_a": {"body": {"weight": -0.6, "muscle": 0.3}, "hair": True, "pose": {"leg_l": ((0.2, 0.9, 0.55), (-0.05, -1, 0.35)), "leg_r": ((-0.18, 0.85, 0.62), (0.02, -1, 0.42)), "bend": (48, 6, 0), "head": (30, 10, 0), "arm_l": ((0.6, 0.35, 0.6), (-0.75, 0.6, 0.1)), "arm_r": ((-0.3, -0.7, 0.75), (0.75, 0.0, 0.65)), "curl_l": 0.05}, "faces": 4000},
    "b16_sit_b": {"body": LEAN, "hair": True, "pose": {"leg_l": ((0.45, 0.85, 0.55), (-0.3, -0.95, 0.3)), "leg_r": ((-0.6, 0.05, 0.85), (0.8, -0.1, 0.35)), "bend": (26, -18, 0), "head": (-10, -20, 0), "mouth": 0.5, "arm_l": ((0.5, -0.4, 0.7), (-0.75, 0.5, 0.45)), "arm_r": ((-0.75, 0.5, 0.35), (0.2, 0.9, 0.35)), "curl_r": 0.0, "curl_l": 0.0}, "faces": 4000},
    # and going round, beating the fire off.
    "b16_run_a": {"body": LEAN, "hair": True, "pose": {"tilt": (16, 0, 0), "bend": (14, 14, 0), "head": (-16, -14, 0), "mouth": 0.6, "leg_l": ((0.08, -0.72, 0.8), (0.0, -0.95, -0.55)), "leg_r": ((-0.06, -0.9, -0.5), (0.0, -0.25, -1)), "foot_r": (0, -0.75, -0.7), "arm_l": ((0.55, 0.2, -0.65), (0.2, 0.75, 0.5)), "arm_r": ((-0.45, 0.35, 0.8), (0.55, 0.85, 0.0)), "curl_l": 0.05, "curl_r": 0.05}, "faces": 4200},
    "b16_run_b": {"body": {"muscle": 0.8}, "hair": True, "pose": {"tilt": (20, 0, 0), "bend": (4, -20, 6), "head": (-10, 26, 0), "mouth": 0.8, "leg_l": ((0.05, -0.95, -0.5), (0.0, -0.4, -1)), "foot_l": (0, -0.8, -0.6), "leg_r": ((-0.08, -0.8, 0.75), (0, -1, -0.3)), "arm_l": ((0.55, 0.75, 0.4), (-0.35, 0.85, 0.2)), "arm_r": ((-0.6, -0.35, -0.75), (-0.2, -0.3, 0.95)), "curl_l": 0.0, "curl_r": 0.2}, "faces": 4200},
    "b16_run_c": {"body": {"sex": "female", "weight": -0.2}, "hair": True, "pose": {"tilt": (12, 0, 0), "bend": (22, 10, -4), "head": (10, 0, 0), "leg_l": ((0.08, -0.85, 0.62), (0.02, -1, -0.42)), "leg_r": ((-0.05, -0.95, -0.4), (0, -0.4, -1)), "foot_r": (0, -0.8, -0.6), "arm_l": ((0.4, 0.45, 0.7), (-0.75, 0.6, -0.15)), "arm_r": ((-0.45, 0.4, 0.7), (0.7, 0.7, -0.1)), "curl_l": 0.1, "curl_r": 0.1}, "faces": 4200},
    # Three who make a wheel of themselves, so as to speak without standing still.
    "b16_wheel_a": {"body": {"muscle": 1.0}, "hair": True, "pose": {"tilt": (6, 0, 10), "bend": (4, 34, 0), "head": (-4, 44, 0), "leg_l": ((0.1, -0.9, 0.45), (0, -1, -0.25)), "leg_r": ((-0.1, -0.95, -0.35), (0, -0.7, -0.75)), "foot_r": (0, -0.8, -0.5), "arm_l": ((1, -0.05, 0.25), (0.9, 0.1, 0.45)), "arm_r": ((-0.9, 0.0, -0.4), (-0.9, 0.15, -0.3))}, "faces": 9000},
    "b16_brunetto": {"body": {"old": 0.75, "weight": -0.3}, "hair": True, "pose": {"tilt": (4, 0, 0), "bend": (-6, 0, 0), "head": (-26, 0, 0), "mouth": 0.4, "leg_l": ((0.1, -0.95, 0.35), (0.02, -1, -0.2)), "leg_r": ((-0.1, -1, -0.2), (0, -0.9, -0.4)), "arm_l": ((0.3, -0.5, 0.75), (-0.25, 0.7, 0.75)), "arm_r": ((-0.2, 0.75, 0.75), (0.02, 0.85, 0.6)), "curl_l": 0.15, "curl_r": 0.1}, "faces": 13000},
    # "Who seems not to heed the fire, and lieth lowering and disdainful"
    "b16_capaneus": {"body": {"muscle": 1.0, "weight": 0.5}, "hair": True, "pose": {"tilt": (-52, 0, 8), "bend": (30, -10, 0), "head": (-12, -22, 0), "arm_r": ((-0.45, -0.75, -0.5), (-0.2, -0.12, 0.95)), "arm_l": ((0.7, 0.1, 0.55), (-0.2, 0.75, 0.6)), "curl_l": 1.0, "leg_l": ((0.25, 0.72, 0.7), (0.05, -0.92, 0.35)), "leg_r": ((-0.2, 0.0, 1), (0.02, -0.02, 1)), "foot_r": (-0.2, 0.75, 0.6)}, "faces": 9000},
    "b16_usurer": {"body": {"old": 0.4, "weight": 0.4}, "hair": True, "add": [purse], "pose": {"leg_l": ((0.62, 0.18, 0.75), (-0.85, -0.42, 0.1)), "leg_r": ((-0.62, 0.18, 0.75), (0.85, -0.42, 0.25)), "bend": (34, 0, 0), "head": (26, 0, 0), "arm_l": ((0.45, -0.75, 0.35), (0.05, 0.25, 0.95)), "arm_r": ((-0.75, 0.05, 0.6), (0.2, 0.9, 0.2)), "curl_r": 0.0, "curl_l": 0.15}, "faces": 11000},
    # Virgil, who holds the cord out over the edge.
    "b16_guide": {"body": {"old": 0.3}, "hair": True, "pose": {"head": (12, -6, 0), "bend": (6, -8, 0), "arm_r": ((-0.25, -0.35, 1), (0.05, 0.05, 1)), "hand_r": (0.0, -0.1, 1), "curl_r": 0.85, "arm_l": ((0.35, -1, 0.15), (-0.5, -0.1, 0.8)), "leg_l": ((0.12, -1, -0.12), (0.02, -1, -0.2)), "leg_r": ((-0.1, -1, 0.25), (0, -1, -0.05))}, "cloth": {"kind": "cloak", "length": 1.4, "wind": (0.5, 0.3, 1.2)}, "faces": 14000},
}
FIGURES["b16_wheel_b"] = {**FIGURES["b16_wheel_a"], "body": {"muscle": 0.8, "old": 0.4}, "pose": {**FIGURES["b16_wheel_a"]["pose"], "leg_l": ((0.1, -0.95, -0.35), (0, -0.6, -0.8)), "foot_l": (0, -0.8, -0.5), "leg_r": ((-0.1, -0.85, 0.5), (0, -1, -0.25)), "head": (-12, 38, 0)}}
FIGURES["b16_wheel_c"] = {**FIGURES["b16_wheel_a"], "body": {"muscle": 0.7, "weight": -0.3}, "pose": {**FIGURES["b16_wheel_a"]["pose"], "bend": (14, 26, 0), "head": (4, 48, 0), "arm_l": ((1, 0.15, 0.1), (0.8, -0.2, 0.5))}}
# The same for those far from the way.
FIGURES |= {name + "_far": {**how, "faces": 620} for name, how in FIGURES.items() if name.split("_")[1] in ("boil", "lie", "sit", "run")}
