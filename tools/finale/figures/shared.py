"""Figures that more than one level uses, and some to start from."""
DOWN, UP = (0, -1, 0), (0, 1, 0)

FIGURES = {
    # Someone standing quietly, wrapped from the neck down.
    "standing_robed": {"body": {"old": 0.5}, "hair": True, "pose": {"arm_l": ((0.25, -1, 0.1), (-0.5, -0.45, 1)), "arm_r": ((-0.25, -1, 0.1), (0.5, -0.4, 1)), "leg_l": ((0.08, -1, 0), (0.0, -1, -0.06)),
                       "leg_r": ((-0.1, -1, 0.12), (0, -1, -0.1)), "head": (12, 8, 0)}, "cloth": {"kind": "cloak", "length": 1.36}, "faces": 9000},
    "standing_hooded": {"pose": {"arm_l": ((0.25, -1, 0.15), (-0.6, -0.3, 1)), "arm_r": ((-0.25, -1, 0.15), (0.6, -0.25, 1)), "head": (18, 0, 0)}, "cloth": {"kind": "shroud", "length": 1.72, "face": True}, "faces": 9000},
    # On the knees, bent under what cannot be seen, hands together.
    "kneeling": {"body": {"sex": "female"}, "hair": True, "pose": {"leg_l": ((0.12, -1, 0.25), (0.05, -0.12, -1)), "leg_r": ((-0.12, -1, 0.25), (-0.05, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1),
                 "bend": (22, 0, 0), "head": (24, 0, 0), "arm_l": ((0.12, -0.9, 0.5), (-0.55, 0.35, 0.8)), "arm_r": ((-0.12, -0.9, 0.5), (0.55, 0.35, 0.8)), "curl_l": 0.1, "curl_r": 0.1},
                 "cloth": {"kind": "cloak", "length": 1.2}, "faces": 8000},
    # Curled up on the ground, head on the knees.
    "crouching": {"body": {"weight": -0.6}, "pose": {"tilt": (0, 0, 0), "leg_l": ((0.15, 0.62, 0.8), (0.0, -1, -0.28)), "leg_r": ((-0.15, 0.62, 0.8), (0.0, -1, -0.28)), "bend": (62, 0, 0), "head": (45, 0, 0),
                  "arm_l": ((0.25, -0.8, 0.75), (-0.6, -0.2, 0.8)), "arm_r": ((-0.25, -0.8, 0.75), (0.6, -0.2, 0.8))}, "faces": 5000},
    "reaching": {"body": {"weight": -0.7, "muscle": 0.4}, "pose": {"arm_l": ((0.5, 1, 0.5), (0.1, 1, 0.45)), "arm_r": ((-0.5, 0.6, 0.6), (-0.1, 1, 0.6)), "bend": (-18, 10, 0), "head": (-32, 5, 0), "mouth": 0.7,
                 "leg_l": ((0.15, -1, 0.35), (0.05, -1, -0.25)), "leg_r": ((-0.15, -1, -0.25), (0, -1, -0.2)), "curl_l": 0.15, "curl_r": 0.4}, "faces": 6000},
}
