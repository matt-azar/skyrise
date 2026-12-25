"""The gluttons in the rain: heavy bodies, face down in the mud or turned on one side to shield the other.

Those who move are in tools/finale/b12_movers.py.
"""
PRONE = (90, 0, 0)
HEAVY = {"weight": 1.0, "muscle": 0.5, "fat": 1.0}
STOUT = {"weight": 0.8, "muscle": 0.9, "fat": 0.6}
BACK_LEGS = {"leg_l": ((0.16, -0.03, -1), (0.04, -0.04, -1)), "leg_r": ((-0.18, -0.03, -1), (-0.06, -0.04, -1)), "foot_l": (0.35, -0.3, -1), "foot_r": (-0.35, -0.3, -1)}

FIGURES = {
    # Face down, arms round the head.
    "b12_prone_a": {"body": HEAVY, "hair": True, "pose": {**BACK_LEGS, "tilt": PRONE, "head": (12, 30, 0), "arm_l": ((0.9, -0.05, 0.45), (-0.55, 0.0, 0.9)), "arm_r": ((-0.9, -0.05, 0.5), (0.65, 0.05, 0.75))}, "faces": 4400, "favor": 0.35},
    # One arm stretched out, as if he had crawled, and a knee drawn up.
    "b12_prone_b": {"body": STOUT, "hair": True, "pose": {**BACK_LEGS, "tilt": (92, 0, 0), "bend": (-6, 0, 14), "head": (4, -55, 0), "arm_l": ((0.35, 0.02, 1), (0.1, -0.06, 1)), "arm_r": ((-0.8, -0.05, -0.5), (0.1, -0.08, -1)),
                    "leg_r": ((-0.85, 0.02, -0.25), (0.25, -0.08, -1)), "foot_r": (-0.2, -0.1, -1), "curl_l": 0.55}, "faces": 4400, "favor": 0.35},
    # A woman, arms along her sides, sunk deep.
    "b12_prone_c": {"body": {"sex": "female", "weight": 1.0, "fat": 0.8}, "hair": True, "pose": {**BACK_LEGS, "tilt": (88, 0, 4), "head": (16, 20, 0), "arm_l": ((0.5, -0.12, -1), (-0.1, -0.1, -1)), "arm_r": ((-0.75, -0.05, 0.2), (0.5, 0.0, 0.9))}, "faces": 4400, "favor": 0.35},
    # On the side, back to the rain, knees up and an arm over the face.
    "b12_side_a": {"body": HEAVY, "hair": True, "pose": {"tilt": (8, 0, 84), "bend": (44, 0, 0), "head": (28, 0, 0), "leg_l": ((0.45, 0.1, 0.9), (0.85, -0.12, -0.5)), "leg_r": ((0.7, -0.05, 0.7), (0.9, -0.05, -0.4)),
                   "arm_l": ((-0.5, -0.08, 0.85), (-0.85, -0.15, -0.6)), "arm_r": ((-0.5, -0.15, 0.8), (-0.9, 0.0, -0.3))}, "faces": 4400, "favor": 0.35},
    "b12_side_b": {"body": {"sex": "female", "weight": 1.0, "fat": 0.8}, "hair": True, "pose": {"tilt": (14, 0, -80), "bend": (30, 8, 0), "head": (36, 0, 0), "leg_r": ((-0.5, 0.1, 0.85), (-0.7, -0.2, -0.75)), "leg_l": ((-0.85, -0.05, 0.5), (-0.9, -0.05, -0.3)),
                   "arm_r": ((0.35, -0.05, 0.9), (0.9, -0.12, -0.55)), "arm_l": ((0.7, -0.15, 0.6), (0.8, 0.0, 0.4))}, "faces": 4400, "favor": 0.35},
    # Doré's: folded over his own knees, hips in the air.
    "b12_heap": {"body": HEAVY, "hair": True, "pose": {"tilt": (68, 0, 0), "bend": (48, 0, 0), "head": (20, 25, 0), "leg_l": ((0.32, -0.75, 0.65), (0.05, -0.3, -1)), "leg_r": ((-0.3, -0.75, 0.7), (-0.05, -0.3, -1)), "foot_l": (0, -0.35, -1), "foot_r": (0, -0.35, -1),
                 "arm_l": ((0.55, -0.3, 1), (-0.55, 0.0, 0.7)), "arm_r": ((-0.5, -0.4, 1), (0.6, 0.05, 0.6))}, "faces": 4400, "favor": 0.35},
    # Up on the elbows, the face lifted out of the mud.
    "b12_elbows": {"body": STOUT, "hair": True, "pose": {**BACK_LEGS, "tilt": (74, 0, 0), "bend": (-34, 0, 0), "head": (-14, -18, 0), "mouth": 0.6, "arm_l": ((0.3, -1, 0.45), (-0.2, -0.05, 1)), "arm_r": ((-0.35, -1, 0.35), (0.35, 0.02, 1))}, "faces": 4500},
    # On his back, belly up, a hand against the hail.
    "b12_supine": {"body": {"weight": 1.0, "muscle": 0.4, "fat": 1.3}, "hair": True, "pose": {"tilt": (-88, 0, 0), "head": (14, 24, 0), "arm_l": ((0.4, 0.75, -0.35), (-0.75, 0.45, -0.7)), "arm_r": ((-0.95, -0.12, 0.2), (-0.4, -0.05, 1)),
                   "leg_l": ((0.2, 0.55, 0.9), (0.02, -0.75, 0.55)), "leg_r": ((-0.35, 0.03, 1), (-0.1, -0.05, 1)), "curl_l": 0.05}, "faces": 4800, "favor": 0.4},
    # The Guide, bent toward the hound with both hands full of earth, as in line 25.
    "b12_guide": {"body": {"old": 0.3}, "hair": True, "pose": {"tilt": (6, 0, 0), "bend": (16, -6, 0), "head": (-14, 0, 0), "arm_l": ((0.22, -0.55, 1), (-0.22, 0.35, 1)), "arm_r": ((-0.22, -0.55, 1), (0.22, 0.35, 1)), "curl_l": 0.45, "curl_r": 0.45,
                  "leg_l": ((0.12, -1, 0.42), (0.02, -1, -0.12)), "leg_r": ((-0.12, -1, -0.22), (0, -1, -0.32))}, "cloth": {"kind": "cloak", "length": 1.42, "wind": (0.6, 0, -2.2)}, "faces": 12000},
}
# The same for those far from the way.
FIGURES |= {name + "_far": {**how, "faces": 800} for name, how in FIGURES.items() if name in ("b12_prone_a", "b12_prone_b", "b12_prone_c", "b12_side_a", "b12_side_b", "b12_heap")}
