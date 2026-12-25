"""The envious on 81: seated on the ground against the cliff, wrapped in cloaks the color of the stone,
each held up by the next. Chins are raised, and the lids are shut. tools/finale/p81_wires.py sews them up."""
RAISED = ((0.13, 0.62, 0.78), (0.02, -1, -0.22)), ((-0.13, 0.62, 0.78), (-0.02, -1, -0.22)) # Knees drawn up.
LONG = (0.12, 0.2, 1), (0.04, -0.32, 1) # A leg stretched out on the ground.
CROSS = ((0.75, 0.22, 0.75), (-0.95, -0.42, 0.35)), ((-0.75, 0.2, 0.75), (0.95, -0.42, 0.2))
REST = ((0.25, -0.85, 0.5), (-0.35, 0.05, 1)), ((-0.25, -0.85, 0.5), (0.35, 0.05, 1)) # Forearms on the thighs.


def seated(body, legs, arms, bend, head, cloth=None, hair=None, faces=15000, **pose):
    """Leans back on the wall a little. A shroud leaves the face open, and a cloak the whole head."""
    made = {"body": body, "pose": {"tilt": (-12, 0, 0), "lids": 1.0, "leg_l": legs[0], "leg_r": legs[1], "foot_l": (0.15, -0.25, 1), "foot_r": (-0.15, -0.25, 1), "arm_l": arms[0], "arm_r": arms[1], "bend": bend, "head": head, **pose},
            "cloth": cloth or {"kind": "shroud", "length": 1.34, "face": (0.185, 0.078, 0.098)}, "faces": faces}
    if hair:
        made["hair"] = hair
    return made


CAPE = {"kind": "cloak", "length": 1.08}

NEAR = {
    # Upright, chin high, hands on the knees: Sapia, who once lifted up a bold face.
    "p81_sapia": seated({"sex": "female", "old": 0.55, "height": 1.62}, RAISED, (((0.3, -0.75, 0.75), (-0.25, 0.25, 1)), ((-0.3, -0.75, 0.75), (0.25, 0.25, 1))), (2, -10, 0), (-46, -14, 0), faces=20000, mouth=0.25, curl_l=0.15, curl_r=0.15),
    # Sinks to the left, with the head on a shoulder.
    "p81_leans_l": seated({"old": 0.9, "weight": -0.3}, RAISED, REST, (6, 8, -16), (-32, 6, -26)),
    "p81_leans_r": seated({"sex": "female", "old": 0.25, "height": 1.64}, (RAISED[0], LONG), REST, (4, -10, 15), (-30, -10, 26), CAPE, True),
    # Straight as a post, for others to lean on. One hand lies on a neighbor's knee.
    "p81_holds_l": seated({"old": 0.5, "muscle": 0.3, "height": 1.8}, CROSS, (((0.65, -0.65, 0.6), (0.55, -0.12, 0.8)), REST[1]), (2, 6, 0), (-36, 8, 0), curl_l=0.1),
    "p81_holds_r": seated({"old": 1.0, "weight": 0.2, "height": 1.72}, RAISED, (REST[0], ((-0.65, -0.65, 0.6), (-0.55, -0.1, 0.8))), (4, -6, 2), (-40, -12, 4), CAPE, "tonsure", curl_r=0.1),
    # Both hands held out, as the blind do at the doors of churches.
    "p81_begs": seated({"old": 0.8, "weight": -0.6}, CROSS, (((0.2, -0.8, 0.65), (-0.12, 0.42, 1)), ((-0.3, -0.75, 0.75), (0.2, 0.3, 1))), (10, 0, 0), (-44, 4, 6), hand_l=(-0.1, 0.05, 1), hand_r=(0.1, 0.1, 1), curl_l=0.2, curl_r=0.15, mouth=0.35, faces=18000),
    # Hands folded before the breast.
    "p81_prays": seated({"sex": "female", "old": 0.8, "weight": -0.2, "height": 1.58}, RAISED, (((0.2, -0.9, 0.5), (-0.62, 0.7, 0.7)), ((-0.2, -0.9, 0.5), (0.62, 0.7, 0.7))), (8, 0, 4), (-42, 0, 10), curl_l=0.08, curl_r=0.08, hand_l=(-0.25, 0.9, 0.35), hand_r=(0.25, 0.9, 0.35)),
    # Bowed over the knees, arms about them. Only the face is lifted.
    "p81_bowed": seated({"weight": -0.4, "old": 0.3}, RAISED, (((0.3, -0.35, 0.95), (-0.65, -0.35, 0.5)), ((-0.3, -0.35, 0.95), (0.65, -0.3, 0.5))), (30, 0, -6), (-64, 10, -8), CAPE, True),
    # Head laid back against the rock.
    "p81_back": seated({"old": 0.7, "height": 1.78}, (LONG, RAISED[1]), (REST[0], ((-0.35, -0.9, 0.2), (0.2, -0.35, 1))), (-6, 0, -5), (-50, 16, 0), mouth=0.4),
    # A young one who turns to where somebody walks by.
    "p81_turns": seated({"sex": "female", "height": 1.66}, (((0.55, 0.3, 0.85), (-0.55, -0.7, -0.1)), ((0.1, 0.55, 0.85), (0.1, -1, -0.15))), (REST[0], ((-0.35, -0.7, 0.7), (0.4, 0.2, 0.9))), (6, -24, 0), (-34, -34, 6), faces=16000),
    # The one whose hand can be taken. Its right hand is made apart, by p81_wires.py.
    "p81_reaches": seated({"old": 0.6, "height": 1.74}, RAISED, (REST[0], ((-0.45, -0.55, 0.75), (-0.12, 0.28, 1))), (8, -12, 4), (-40, -24, 4), hand_r=(-0.05, 0.12, 1), curl_r=0.12, faces=18000),
}

FIGURES = dict(NEAR)
for name in NEAR:
    FIGURES[name + "_far"] = {**NEAR[name], "faces": 1800, "cloth": {**NEAR[name]["cloth"], "fine": 104}}
# For the pool, which shows them with their eyes open.
for name in NEAR:
    FIGURES[name + "_seeing"] = {**NEAR[name], "faces": 7000, "pose": {**NEAR[name]["pose"], "lids": -0.1}}
# Aglaurus, who sat down before her sister's door and became a stone.
FIGURES["p81_aglaurus"] = {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {"tilt": (0, 0, 0), "bend": (-10, 18, 6), "head": (-14, 26, 8), "arm_l": ((0.9, 0.25, 0.5), (0.35, 0.85, 0.7)), "arm_r": ((-0.5, -0.7, 0.4), (0.3, 0.1, 1)),
                  "hand_l": (0.1, 1, -0.2), "curl_l": 0.1, "leg_l": ((0.15, -1, 0.3), (0.02, -1, -0.25)), "leg_r": ((-0.15, -1, -0.12), (0, -1, -0.12)), "mouth": 0.3}, "cloth": {"kind": "cloak", "length": 1.42, "wind": (-1.5, 0, -2.5)}, "faces": 16000}
