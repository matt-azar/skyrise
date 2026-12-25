"""Limbo: the guide in the wood, the ferryman, those who wait at the river, those who run after
the banner, and the poets and thinkers on the lawn."""
DOWN = (0, -1, 0)
LAP = {"leg_l": ((0.22, -0.08, 1), (0.05, -1, 0.12)), "leg_r": ((-0.2, -0.1, 1), (-0.02, -1, -0.12)), "foot_l": (0.1, -0.1, 1), "foot_r": (-0.1, -0.1, 1)}
STAND = {"leg_l": ((0.1, -1, 0.02), (0.02, -1, -0.05)), "leg_r": ((-0.1, -1, 0.14), (-0.02, -1, -0.12))}

FIGURES = {
    # The guide holds the lamp out in his right hand and points the way with the other.
    "b10_guide": {"body": {"old": 0.45, "height": 1.84}, "hair": True, "pose": {**STAND, "arm_r": ((-0.45, -0.5, 0.75), (-0.1, 0.12, 1)), "hand_r": (-0.05, 0.0, 1), "curl_r": 0.85,
                  "arm_l": ((0.95, -0.25, 0.1), (1, 0.12, -0.12)), "hand_l": (1, 0.1, -0.1), "curl_l": 0.12, "bend": (3, 6, 0), "head": (8, -8, 0)}, "cloth": {"kind": "cloak", "length": 1.42, "fine": 190}, "faces": 16000},
    # The ferryman holds his pole out to whoever comes. His right hand is round it.
    "b10_ferryman": {"body": {"old": 1.0, "weight": -0.5, "muscle": 0.6, "height": 1.95}, "hair": True, "pose": {**STAND, "arm_r": ((-0.35, -0.3, 0.9), (0.0, 0.35, 1)), "hand_r": (0.35, 0.1, 1), "curl_r": 0.9,
                     "arm_l": ((0.5, -0.75, 0.35), (0.35, -0.4, 0.8)), "hand_l": (0.3, -0.1, 1), "curl_l": 0.15, "bend": (16, -6, 0), "head": (6, -6, 0), "mouth": 0.25}, "cloth": {"kind": "cloak", "length": 1.3, "wind": (-1.6, 0, 0.6), "fine": 180}, "faces": 16000},
    # Those who wait: naked and weary.
    "b10_wait_a": {"body": {"weight": -0.6}, "pose": {**STAND, "arm_l": ((0.2, -1, 0.05), (0.02, -1, 0.2)), "arm_r": ((-0.25, -0.9, 0.35), (0.75, -0.1, 0.75)), "bend": (14, 4, 0), "head": (24, 6, 0)}, "faces": 2000},
    "b10_wait_b": {"body": {"sex": "female", "weight": -0.3, "height": 1.66}, "hair": True, "pose": {**STAND, "arm_l": ((0.18, -0.85, 0.4), (-0.75, 0.55, 0.45)), "arm_r": ((-0.18, -0.85, 0.4), (0.75, 0.6, 0.45)), "bend": (16, 0, 0), "head": (32, 0, 0)}, "faces": 2000},
    "b10_wait_c": {"body": {"old": 0.9, "weight": -0.4, "height": 1.7}, "pose": {**STAND, "arm_l": ((0.3, -0.5, 0.8), (0.0, 0.2, 1)), "arm_r": ((-0.3, -0.6, 0.7), (0.05, 0.05, 1)), "curl_l": 0.2, "bend": (12, -8, 0), "head": (-4, 12, 0), "mouth": 0.4}, "faces": 2000},
    # And the ones who are to cross, low in the bow.
    "b10_seated_soul": {"body": {"sex": "female", "weight": -0.4, "height": 1.68}, "stand": False, "pose": {"leg_l": ((0.15, 0.45, 0.9), (0.0, -1, 0.05)), "leg_r": ((-0.15, 0.4, 0.9), (0.0, -1, 0.15)), "bend": (48, 0, 0), "head": (28, 0, 0),
                        "arm_l": ((0.2, -0.5, 0.9), (-0.7, -0.2, 0.7)), "arm_r": ((-0.2, -0.5, 0.9), (0.7, -0.2, 0.7))}, "cloth": {"kind": "shroud", "length": 1.15, "floor": -0.95}, "faces": 6000},
    # Those who run after the banner.
    "b10_runner_a": {"body": {"weight": -0.3}, "stand": False, "pose": {"tilt": (14, 0, 0), "leg_l": ((0.1, -0.55, 0.85), (0.0, -1, -0.35)), "leg_r": ((-0.1, -0.85, -0.5), (0, -0.25, -1)), "foot_r": (0, -1, -0.3), "arm_l": ((0.35, -0.8, -0.6), (0.0, -0.2, 1)),
                     "arm_r": ((-0.3, 0.1, 1), (0.0, 0.55, 0.9)), "bend": (8, 10, 0), "head": (-12, 0, 0), "mouth": 0.7}, "faces": 1600},
    "b10_runner_b": {"body": {"sex": "female"}, "hair": True, "stand": False, "pose": {"tilt": (18, 0, 0), "leg_l": ((0.1, -0.8, -0.55), (0, -0.4, -1)), "foot_l": (0, -1, -0.3), "leg_r": ((-0.1, -0.5, 0.9), (0, -1, -0.2)), "arm_l": ((0.4, 0.5, 0.9), (0.05, 0.9, 0.6)),
                     "arm_r": ((-0.5, -0.5, 0.4), (0.3, 0.8, 0.5)), "bend": (6, -12, 0), "head": (-8, 14, 0), "mouth": 0.5}, "faces": 1600},
    # The company on the lawn.
    "b10_homer": {"body": {"old": 0.9, "muscle": 0.4, "height": 1.86}, "hair": True, "pose": {**STAND, "arm_r": ((-0.3, -1, 0.15), (0.12, -0.75, 0.75)), "curl_r": 0.95, "hand_r": (0.0, -0.4, 1), "arm_l": ((0.45, -0.7, 0.5), (0.1, 0.35, 1)), "hand_l": (0.0, 0.5, 1), "curl_l": 0.1,
                  "bend": (-3, 0, 0), "head": (-10, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.44, "fine": 190}, "faces": 16000},
    "b10_poet_a": {"body": {"old": 0.35}, "hair": True, "pose": {**STAND, "arm_r": ((-0.5, -0.55, 0.65), (-0.45, 0.5, 0.85)), "hand_r": (-0.4, 0.8, 0.6), "curl_r": 0.1, "arm_l": ((0.2, -1, 0.1), (-0.55, -0.15, 0.9)), "curl_l": 0.7, "bend": (2, -10, 0), "head": (2, -14, 0), "mouth": 0.2}, "cloth": {"kind": "cloak", "length": 1.4}, "faces": 10000},
    "b10_poet_b": {"body": {"old": 0.6, "weight": 0.4}, "hair": True, "pose": {**STAND, "arm_l": ((0.15, -1, 0.35), (-0.75, 0.2, 0.75)), "arm_r": ((-0.18, -0.9, 0.5), (0.3, 1, 0.42)), "hand_r": (0.35, 0.7, -0.1), "curl_r": 0.6, "bend": (8, 6, 0), "head": (14, 4, 0)}, "cloth": {"kind": "cloak", "length": 1.4}, "faces": 10000},
    # The master of those who know, sitting, and one who listens on the ground.
    "b10_master": {"body": {"old": 0.7}, "hair": True, "pose": {**LAP, "arm_r": ((-0.3, -0.7, 0.7), (-0.1, 0.4, 1)), "hand_r": (0.0, 0.7, 0.7), "curl_r": 0.3, "arm_l": ((0.2, -0.9, 0.45), (-0.1, -0.15, 1)), "bend": (6, 0, 0), "head": (6, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.3, "fine": 190}, "faces": 16000},
    "b10_listener": {"body": {"sex": "female", "height": 1.68}, "hair": True, "pose": {"leg_l": ((0.5, 0.1, 0.85), (-0.8, -0.5, -0.1)), "leg_r": ((-0.35, 0.25, 0.9), (0.2, -0.55, -0.9)), "arm_l": ((0.55, -0.9, -0.3), (0.2, -1, 0.1)), "hand_l": (0.8, -0.2, 0.3), "arm_r": ((-0.2, -0.7, 0.7), (0.3, 0.1, 1)),
                     "bend": (4, 10, 4), "head": (-10, 16, 0)}, "cloth": {"kind": "cloak", "length": 1.25}, "faces": 10000},
    # The one who stands alone and apart, his arms folded.
    "b10_alone": {"body": {"old": 0.35, "muscle": 0.4, "height": 1.84}, "hair": True, "pose": {**STAND, "arm_l": ((0.25, -1, 0.4), (-0.95, 0.12, 0.45)), "arm_r": ((-0.25, -1, 0.35), (0.95, 0.05, 0.55)), "curl_l": 0.5, "curl_r": 0.5, "head": (4, -22, 0)}, "cloth": {"kind": "cloak", "length": 1.46, "open": 0.3}, "faces": 12000},
}
