"""The whirlwind's souls: lovers who hold on to each other, and people blown along alone."""
FLAT = (78, 0, 0) # Lying on the wind, face down.

FIGURES = {
    # One of two who hold each other. The other is the woman below, a little behind and under his arm.
    "b11_lover": {"body": {"muscle": 0.4}, "hair": True, "stand": False, "pose": {"tilt": (62, 0, 8), "bend": (-20, 12, 0), "head": (-22, 30, 0), "arm_l": ((0.85, -0.3, 0.5), (0.35, -0.55, 0.6)), "arm_r": ((-0.5, -0.4, 0.8), (0.6, -0.5, 0.5)),
                  "leg_l": ((0.1, -0.35, -1), (0.05, 0.1, -1)), "leg_r": ((-0.12, -0.6, -1), (0, 0.25, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, "cloth": {"kind": "cloak", "length": 1.25, "wind": (0, 9.5, -14), "floor": -9}, "faces": 7000},
    "b11_beloved": {"body": {"sex": "female", "height": 1.66}, "hair": True, "stand": False, "pose": {"tilt": (50, 0, -10), "bend": (-14, -16, 0), "head": (-10, -38, 12), "arm_l": ((0.3, 0.3, 0.9), (-0.8, 0.5, 0.3)), "arm_r": ((-0.6, -0.5, 0.5), (0.2, -0.2, 0.9)),
                    "leg_l": ((0.08, -0.5, -1), (0.0, -0.05, -1)), "leg_r": ((-0.1, -0.7, -0.9), (0.02, 0.3, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, "cloth": {"kind": "cloak", "length": 1.3, "wind": (0, 9.0, -15), "floor": -9}, "faces": 7000},
    "b11_blown_a": {"body": {"weight": -0.3}, "stand": False, "pose": {"tilt": FLAT, "bend": (-30, 20, 0), "head": (-25, 20, 0), "arm_l": ((0.6, 0.2, 1), (0.1, 0.3, 1)), "arm_r": ((-0.9, 0.3, 0.2), (-0.8, 0.5, -0.4)),
                    "leg_l": ((0.15, -0.2, -1), (0.1, 0.4, -1)), "leg_r": ((-0.1, -0.6, -0.8), (0, 0.5, -1)), "foot_l": (0, 0.2, -1), "foot_r": (0, 0.4, -1)}, "faces": 1400},
    "b11_blown_b": {"body": {"sex": "female"}, "hair": True, "stand": False, "pose": {"tilt": (110, 0, 25), "bend": (25, -20, 0), "head": (20, 0, 0), "arm_l": ((0.7, 0.5, 0.5), (0.3, 1, 0.1)), "arm_r": ((-0.7, 0.3, 0.6), (0.1, 0.8, 0.5)),
                    "leg_l": ((0.15, 0.1, -1), (0.1, -0.5, -1)), "leg_r": ((-0.1, 0.3, -1), (0, 0.6, -0.7)), "foot_l": (0, 0, -1), "foot_r": (0, 0.4, -1)}, "faces": 1400},
}
