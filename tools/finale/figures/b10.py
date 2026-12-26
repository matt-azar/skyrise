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
    "b10_ferryman": {"body": {"old": 1.0, "weight": -0.5, "muscle": 0.6, "height": 1.95}, "hair": True, "pose": {**STAND, "arm_r": ((-0.35, -0.3, 0.9), (0.0, 0.35, 1)), "hand_r": (0.35, 0.1, 1), "turn_r": 52, "curl_r": 0.66,
                     "arm_l": ((0.5, -0.75, 0.35), (0.35, -0.4, 0.8)), "hand_l": (0.3, -0.1, 1), "curl_l": 0.15, "bend": (16, -6, 0), "head": (6, -6, 0), "mouth": 0.25}, "cloth": {"kind": "cloak", "length": 1.3, "wind": (-1.6, 0, 0.6), "fine": 180}, "faces": 16000},
    # Those who wait: naked and weary, or in what is left of their shrouds.
    "b10_wait_a": {"body": {"weight": -0.6, "muscle": 0.3}, "hair": True, "pose": {**STAND, "arm_l": ((0.2, -1, 0.05), (0.02, -1, 0.2)), "arm_r": ((-0.25, -0.9, 0.35), (0.75, -0.1, 0.75)), "bend": (18, 8, 0), "head": (30, 10, 0)}, "faces": 1900},
    "b10_wait_b": {"body": {"sex": "female", "weight": -0.3, "height": 1.66}, "hair": True, "pose": {**STAND, "arm_l": ((0.18, -0.85, 0.4), (-0.75, 0.55, 0.45)), "arm_r": ((-0.18, -0.85, 0.4), (0.75, 0.6, 0.45)), "bend": (16, 0, 0), "head": (32, 0, 0)},
                   "cloth": {"kind": "cloak", "length": 1.25, "torn": 0.55, "seed": 1, "fine": 120}, "faces": 1900},
    "b10_wait_c": {"body": {"old": 0.9, "weight": -0.6, "height": 1.7}, "pose": {**STAND, "arm_l": ((0.3, -0.5, 0.8), (0.0, 0.2, 1)), "arm_r": ((-0.3, -0.6, 0.7), (0.05, 0.05, 1)), "curl_l": 0.2, "bend": (22, -8, 0), "head": (-14, 12, 0), "mouth": 0.6},
                   "cloth": {"kind": "cloak", "length": 0.95, "torn": 0.5, "seed": 2, "open": 0.7, "wind": (-1.0, 0, -1.6), "fine": 120}, "faces": 1900},
    # "God they blasphemed and their progenitors": the fists up, the head thrown back.
    "b10_curse": {"body": {"weight": -0.4, "muscle": 0.8}, "hair": True, "pose": {"leg_l": ((0.25, -1, 0.25), (0.05, -1, -0.15)), "leg_r": ((-0.25, -1, -0.2), (-0.04, -1, -0.25)), "arm_l": ((0.55, 0.8, 0.25), (0.05, 1, 0.3)), "arm_r": ((-0.6, 0.55, 0.45), (0.12, 1, 0.1)),
                  "curl_l": 1.0, "curl_r": 1.0, "bend": (-20, 8, 0), "head": (-30, 0, 0), "mouth": 1.0}, "faces": 1900},
    # Both hands over the face.
    "b10_weep": {"body": {"sex": "female", "weight": -0.4, "height": 1.67}, "hair": True, "pose": {**STAND, "arm_l": ((0.3, -0.45, 0.85), (-0.42, 0.95, 0.1)), "arm_r": ((-0.3, -0.45, 0.85), (0.42, 0.95, 0.1)), "hand_l": (-0.4, 1, -0.2), "hand_r": (0.4, 1, -0.2), "curl_l": 0.1, "curl_r": 0.1,
                 "bend": (24, 0, 0), "head": (30, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.4, "torn": 0.45, "seed": 4, "fine": 130}, "faces": 1900},
    # Hooded and stooped, a hand at the throat.
    "b10_hood": {"body": {"old": 0.8, "weight": -0.5}, "pose": {**STAND, "arm_l": ((0.2, -0.9, 0.4), (-0.5, 0.75, 0.5)), "arm_r": ((-0.22, -1, 0.2), (0.35, -0.6, 0.8)), "bend": (26, 6, 0), "head": (16, -10, 0)},
                 "cloth": {"kind": "shroud", "length": 1.78, "face": True, "follows": True, "torn": 0.6, "seed": 5, "fine": 140}, "faces": 1900},
    # On the knees, both arms out toward the boat.
    "b10_beg": {"body": {"weight": -0.7, "muscle": 0.4}, "hair": True, "pose": {"leg_l": ((0.16, -1, 0.3), (0.05, -0.12, -1)), "leg_r": ((-0.18, -1, 0.15), (-0.05, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1), "arm_l": ((0.35, 0.05, 1), (0.05, 0.4, 1)), "arm_r": ((-0.35, -0.2, 1), (0.0, 0.3, 1)),
                "curl_l": 0.1, "curl_r": 0.15, "bend": (10, 0, 0), "head": (-26, 0, 0), "mouth": 0.8}, "cloth": {"kind": "cloak", "length": 1.0, "torn": 0.5, "seed": 6, "open": 0.8, "fine": 110}, "faces": 1900},
    # Sunk down on the ground, the head on the knees.
    "b10_sunk": {"body": {"weight": -0.7}, "hair": True, "pose": {"leg_l": ((0.15, 0.62, 0.8), (0.0, -1, -0.28)), "leg_r": ((-0.15, 0.55, 0.8), (0.0, -1, -0.2)), "bend": (62, 0, 0), "head": (45, 0, 0), "arm_l": ((0.25, -0.8, 0.75), (-0.6, -0.2, 0.8)), "arm_r": ((-0.25, -0.8, 0.75), (0.6, -0.2, 0.8))}, "faces": 1500},
    # One arm stretched far out, the rags blown back from it.
    "b10_reach": {"body": {"old": 0.3, "weight": -0.6, "muscle": 0.4, "height": 1.8}, "hair": True, "pose": {"leg_l": ((0.12, -1, 0.5), (0.02, -1, -0.1)), "leg_r": ((-0.12, -1, -0.35), (0, -1, -0.45)), "arm_l": ((0.2, 0.25, 1), (0.0, 0.22, 1)), "hand_l": (0, 0.1, 1), "curl_l": 0.08, "arm_r": ((-0.35, -0.9, -0.2), (0.5, -0.3, 0.7)),
                  "bend": (16, -22, 0), "head": (-16, 18, 0), "mouth": 0.5}, "cloth": {"kind": "cloak", "length": 1.35, "torn": 0.7, "seed": 8, "open": 0.4, "wind": (-1.5, 0, -4.0), "fine": 140}, "faces": 1900},
    # The hands in the hair, bent back by it.
    "b10_tear": {"body": {"sex": "female", "weight": -0.5, "height": 1.7}, "hair": True, "pose": {"leg_l": ((0.16, -1, 0.12), (0.0, -1, -0.2)), "leg_r": ((-0.16, -1, 0.0), (0, -1, -0.2)), "arm_l": ((0.95, 0.35, 0.25), (-0.72, 0.75, -0.1)), "arm_r": ((-0.95, 0.35, 0.25), (0.72, 0.75, -0.1)), "curl_l": 0.8, "curl_r": 0.8,
                 "bend": (-8, 14, 8), "head": (-18, 20, 0), "mouth": 0.9}, "faces": 1900},
    # And the ones who are to cross, low in the bow.
    "b10_seated_soul": {"body": {"sex": "female", "weight": -0.4, "height": 1.68}, "stand": False, "pose": {"leg_l": ((0.15, 0.45, 0.9), (0.0, -1, 0.05)), "leg_r": ((-0.15, 0.4, 0.9), (0.0, -1, 0.15)), "bend": (48, 0, 0), "head": (28, 0, 0),
                        "arm_l": ((0.2, -0.5, 0.9), (-0.7, -0.2, 0.7)), "arm_r": ((-0.2, -0.5, 0.9), (0.7, -0.2, 0.7))}, "cloth": {"kind": "shroud", "length": 1.15, "floor": -0.95}, "faces": 6000},
    # Those who run after the banner.
    "b10_runner_a": {"body": {"weight": -0.3}, "stand": False, "pose": {"tilt": (14, 0, 0), "leg_l": ((0.1, -0.55, 0.85), (0.0, -1, -0.35)), "leg_r": ((-0.1, -0.85, -0.5), (0, -0.25, -1)), "foot_r": (0, -1, -0.3), "arm_l": ((0.35, -0.8, -0.6), (0.0, -0.2, 1)),
                     "arm_r": ((-0.3, 0.1, 1), (0.0, 0.55, 0.9)), "bend": (8, 10, 0), "head": (-12, 0, 0), "mouth": 0.7}, "faces": 1300},
    "b10_runner_b": {"body": {"sex": "female"}, "hair": True, "stand": False, "pose": {"tilt": (18, 0, 0), "leg_l": ((0.1, -0.8, -0.55), (0, -0.4, -1)), "foot_l": (0, -1, -0.3), "leg_r": ((-0.1, -0.5, 0.9), (0, -1, -0.2)), "arm_l": ((0.4, 0.5, 0.9), (0.05, 0.9, 0.6)),
                     "arm_r": ((-0.5, -0.5, 0.4), (0.3, 0.8, 0.5)), "bend": (6, -12, 0), "head": (-8, 14, 0), "mouth": 0.5}, "cloth": {"kind": "cloak", "length": 0.95, "torn": 0.5, "seed": 3, "open": 0.8, "wind": (0, 0, -9), "floor": -1, "fine": 110}, "faces": 1500},
    "b10_runner_c": {"body": {"old": 0.7, "weight": -0.5}, "stand": False, "pose": {"tilt": (20, 0, 0), "leg_l": ((0.1, -0.45, 0.9), (0.0, -1, -0.5)), "leg_r": ((-0.12, -0.9, -0.5), (0, -0.4, -1)), "foot_r": (0, -1, -0.3), "arm_l": ((0.5, 0.75, 0.6), (0.0, 0.9, 0.7)), "arm_r": ((-0.45, 0.45, 0.8), (0.1, 0.7, 0.8)),
                     "bend": (4, 0, 0), "head": (-22, 0, 0), "mouth": 0.9}, "cloth": {"kind": "cloak", "length": 1.15, "torn": 0.7, "seed": 7, "open": 0.6, "wind": (0.5, 0, -10), "floor": -1, "fine": 120}, "faces": 1500},
    # The one who has the banner, both hands round its pole and his weight thrown forward.
    "b10_bearer": {"body": {"weight": -0.4, "muscle": 0.7, "height": 1.86}, "hair": True, "stand": False, "pose": {"tilt": (20, 0, 0), "leg_l": ((0.12, -0.5, 0.9), (0.0, -1, -0.4)), "leg_r": ((-0.12, -0.85, -0.55), (0, -0.3, -1)), "foot_r": (0, -1, -0.3), "arm_l": ((0.1, -0.1, 1), (-0.4, 0.55, 0.65)), "arm_r": ((-0.1, -0.75, 0.75), (0.35, -0.1, 1)),
                   "curl_l": 0.95, "curl_r": 0.95, "bend": (6, 0, 0), "head": (-14, 8, 0), "mouth": 0.7}, "cloth": {"kind": "cloak", "length": 1.2, "torn": 0.6, "seed": 9, "open": 0.5, "wind": (0, 0, -11), "floor": -1, "fine": 150}, "faces": 7000},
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
# The same, for those who stand far off.
FIGURES |= {name + "_far": {**how, "faces": 860} for name, how in FIGURES.items() if name.split("_")[1] in ("wait", "curse", "weep", "hood", "beg", "sunk", "reach", "tear", "runner")}
