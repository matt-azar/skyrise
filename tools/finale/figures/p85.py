"""The gluttons of the sixth terrace: starved, eyes like rings without their gems, hands lifted toward the boughs."""
THIN = {"weight": -1.0, "gaunt": 1.0, "old": 0.25}
WOMAN = {"sex": "female", "weight": -1.0, "gaunt": 1.0, "old": 0.2, "height": 1.66}
OLD = {"weight": -1.0, "gaunt": 1.0, "old": 0.8, "height": 1.70}
STAND = {"leg_l": ((0.10, -1, 0.10), (0.02, -1, -0.08)), "leg_r": ((-0.10, -1, -0.10), (0.0, -1, -0.16))}
KNEEL = {"leg_l": ((0.14, -1, 0.10), (0.05, -0.08, -1)), "leg_r": ((-0.14, -1, 0.12), (-0.05, -0.08, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}

FIGURES = {
    # On the toes, one hand all but at a bough, the other already closing.
    "p85_stretch": {"body": THIN, "hair": True, "pose": {**STAND, "leg_l": ((0.06, -1, 0.04), (0.0, -1, -0.03)), "leg_r": ((-0.10, -1, -0.32), (-0.02, -1, -0.45)), "foot_l": (0.05, -0.72, 0.7), "foot_r": (0, -0.8, 0.45), "bend": (-14, -8, 6), "head": (-34, -6, 0),
                    "arm_l": ((0.18, 1, 0.22), (0.02, 1, 0.12)), "hand_l": (0, 1, 0.35), "arm_r": ((-0.45, 0.55, 0.75), (-0.05, 0.9, 0.6)), "curl_l": 0.12, "curl_r": 0.5, "mouth": 0.35}, "faces": 9000},
    # Both arms up like a child who wants to be lifted.
    "p85_child": {"body": WOMAN, "hair": True, "pose": {**STAND, "bend": (-16, 5, 0), "head": (-30, 8, 0), "arm_l": ((0.42, 0.85, 0.55), (0.10, 0.95, 0.45)), "arm_r": ((-0.42, 0.80, 0.60), (-0.12, 0.95, 0.50)), "hand_l": (0.1, 0.7, 0.7), "hand_r": (-0.1, 0.7, 0.7), "curl_l": 0.08, "curl_r": 0.1, "mouth": 0.4},
                  "cloth": {"kind": "cloak", "length": 1.28, "open": 0.32, "wind": (0.6, 0, -1.6)}, "faces": 11000},
    # On the knees, palms open under what does not fall.
    "p85_kneels": {"body": OLD, "hair": "tonsure", "pose": {**KNEEL, "bend": (-6, 0, 0), "head": (-32, 0, 6), "arm_l": ((0.28, -0.30, 1), (-0.12, 0.62, 1)), "arm_r": ((-0.28, -0.30, 1), (0.12, 0.62, 1)), "hand_l": (-0.15, 0.15, 1), "hand_r": (0.15, 0.15, 1), "curl_l": 0.25, "curl_r": 0.25, "mouth": 0.25},
                   "cloth": {"kind": "cloak", "length": 1.18, "open": 0.4}, "faces": 11000},
    # On one knee, an arm up, the other hand on the empty belly.
    "p85_one_knee": {"body": THIN, "hair": True, "pose": {"leg_l": ((0.18, -0.12, 1), (0.05, -1, 0.02)), "leg_r": ((-0.12, -1, 0.02), (-0.03, -0.10, -1)), "foot_r": (0, -0.4, -1), "bend": (4, 10, 0), "head": (-34, 10, 0), "arm_r": ((-0.25, 0.95, 0.5), (0.05, 1, 0.35)), "hand_r": (0.05, 0.8, 0.6),
                     "arm_l": ((0.35, -1, 0.18), (-0.85, 0.05, 0.55)), "curl_l": 0.2, "curl_r": 0.15}, "faces": 9000},
    # He has given up for now, and holds on to the rim with a hand.
    "p85_leans": {"body": OLD, "hair": True, "pose": {**KNEEL, "bend": (34, -10, 0), "head": (18, 22, 0), "arm_l": ((0.45, -0.55, 0.9), (0.05, -0.30, 1)), "arm_r": ((-0.20, -0.75, 0.7), (0.65, 0.30, 0.7)), "hand_l": (0, -0.5, 1), "curl_l": 0.4, "curl_r": 0.3},
                  "cloth": {"kind": "cloak", "length": 1.15, "open": 0.3}, "faces": 10000},
    # Forese, who knows the one that comes: he turns from the tree and holds out an open hand.
    "p85_forese": {"body": {**THIN, "old": 0.45}, "hair": True, "pose": {**STAND, "leg_r": ((-0.12, -1, 0.18), (-0.02, -1, -0.12)), "bend": (8, 12, 0), "head": (2, 10, 4), "arm_r": ((-0.18, -0.72, 0.72), (0.10, 0.10, 1)), "hand_r": (0.06, 0.02, 1), "curl_r": 0.22,
                   "arm_l": ((0.22, -1, 0.10), (-0.70, 0.42, 0.62)), "curl_l": 0.2, "mouth": 0.2}, "cloth": {"kind": "cloak", "length": 1.34, "open": 0.18, "wind": (0.4, 0, -1.2)}, "faces": 13000},
    # The two who hold each other up: she leans on him and points.
    "p85_points": {"body": WOMAN, "hair": True, "pose": {**STAND, "bend": (-6, -6, 10), "head": (-20, -14, 6), "arm_r": ((-0.12, 0.62, 0.9), (0.02, 0.62, 1)), "hand_r": (0, 0.5, 1), "arm_l": ((0.75, 0.05, 0.25), (0.8, -0.25, 0.45)), "curl_l": 0.3, "curl_r": 0.3},
                   "cloth": {"kind": "cloak", "length": 1.30, "open": 0.2}, "faces": 11000},
    # Those who go round, silent and devout, and look as they pass. What they wear is short and torn, so that their
    # starved legs show: in long cloaks a row of them looks like cones from the tree.
    "p85_walk_a": {"body": THIN, "hair": True, "pose": {"leg_l": ((0.08, -1, 0.42), (0.02, -1, 0.02)), "leg_r": ((-0.08, -1, -0.28), (0, -0.85, -0.55)), "foot_r": (0, -0.75, 0.6), "bend": (10, 0, 0), "head": (6, -36, 0), "arm_l": ((0.16, -1, -0.12), (0.0, -0.9, 0.35)), "arm_r": ((-0.16, -1, 0.22), (0.1, -0.75, 0.6))},
                   "cloth": {"kind": "cloak", "length": 0.66, "open": 0.25, "torn": 0.3, "wind": (0, 0, -2.4)}, "faces": 4200},
    "p85_walk_b": {"body": OLD, "pose": {"leg_l": ((0.08, -1, -0.24), (0.0, -0.9, -0.45)), "leg_r": ((-0.08, -1, 0.36), (-0.02, -1, 0.02)), "foot_l": (0, -0.75, 0.6), "bend": (20, 0, 0), "head": (14, -22, 0), "arm_l": ((0.20, -0.8, 0.5), (-0.65, 0.45, 0.5)), "arm_r": ((-0.30, -0.6, 0.8), (0.1, -0.2, 1))},
                   "cloth": {"kind": "shroud", "length": 0.95, "face": True, "torn": 0.35, "wind": (0, 0, -2.0)}, "faces": 4200},
    "p85_walk_c": {"body": WOMAN, "hair": True, "pose": {"leg_l": ((0.07, -1, 0.34), (0.02, -1, 0.0)), "leg_r": ((-0.07, -1, -0.22), (0, -0.88, -0.45)), "foot_r": (0, -0.75, 0.6), "bend": (6, -12, 0), "head": (8, -28, -5), "arm_l": ((0.45, -0.62, 0.55), (0.35, -0.05, 1)), "arm_r": ((-0.14, -1, 0.05), (0.12, -0.9, 0.4))},
                   "cloth": {"kind": "cloak", "length": 0.98, "torn": 0.2, "wind": (0, 0, -2.2)}, "faces": 4200},
    # Too tired to walk, against the rock.
    "p85_sits": {"body": THIN, "hair": True, "pose": {"leg_l": ((0.25, 0.42, 0.9), (0.02, -1, 0.10)), "leg_r": ((-0.30, 0.06, 1), (0.25, -0.12, 1)), "bend": (30, 0, 0), "head": (20, 24, 0), "arm_l": ((0.22, -0.55, 0.85), (-0.60, 0.05, 0.75)), "arm_r": ((-0.35, -0.9, 0.35), (0.1, -0.6, 0.8)), "curl_l": 0.3}, "faces": 4200},
}
FIGURES |= {name + "_far": {**FIGURES[name], "faces": 2600} for name in ("p85_stretch", "p85_child", "p85_kneels", "p85_one_knee", "p85_leans", "p85_points")}
FIGURES |= {name + "_far": {**FIGURES[name], "faces": 1000} for name in ("p85_walk_a", "p85_walk_b", "p85_walk_c", "p85_sits")}
