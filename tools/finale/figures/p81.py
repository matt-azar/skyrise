"""The envious on 81: seated on the ground against the cliff, wrapped in cloaks the color of the stone,
each held up by the next. Chins are raised, and the lids are shut. tools/finale/p81_wires.py sews them up."""
import zlib

import numpy as np

RAISED = ((0.13, 0.62, 0.78), (0.02, -1, -0.22)), ((-0.13, 0.62, 0.78), (-0.02, -1, -0.22)) # Knees drawn up.
LONG = (0.12, 0.2, 1), (0.04, -0.32, 1) # A leg stretched out on the ground.
CROSS = ((0.75, 0.22, 0.75), (-0.95, -0.42, 0.35)), ((-0.75, 0.2, 0.75), (0.95, -0.42, 0.2))
REST = ((0.25, -0.85, 0.5), (-0.35, 0.05, 1)), ((-0.25, -0.85, 0.5), (0.35, 0.05, 1)) # Forearms on the thighs.


def seated(body, legs, arms, bend, head, cloth=None, hair=False, faces=15000, **pose):
    """Leans back on the wall a little. A shroud leaves the face open and has no room for hair, and a cloak the whole head."""
    made = {"body": body, "pose": {"tilt": (-12, 0, 0), "lids": 1.0, "leg_l": legs[0], "leg_r": legs[1], "foot_l": (0.15, -0.25, 1), "foot_r": (-0.15, -0.25, 1), "arm_l": arms[0], "arm_r": arms[1], "bend": bend, "head": head, **pose},
            "cloth": cloth or {"kind": "shroud", "length": 1.34, "face": (0.185, 0.078, 0.098), "follows": True}, "faces": faces, "hair": hair}
    old = body.get("old", 0.0)
    made["beard"] = 0.015 + 0.05 * old if body.get("sex") != "female" and old > 0.45 else False # The same for all three of a person.
    return made


CAPE = {"kind": "cloak", "length": 1.08}

NEAR = {
    # Upright, chin high, hands on the knees: Sapia, who once lifted up a bold face.
    "p81_sapia": seated({"sex": "female", "old": 0.55, "height": 1.62}, RAISED, (((0.3, -0.75, 0.75), (-0.25, 0.25, 1)), ((-0.3, -0.75, 0.75), (0.25, 0.25, 1))), (2, -10, 0), (-46, -14, 0), faces=20000, mouth=0.25, curl_l=0.15, curl_r=0.15),
    # Sinks to the left, with the head on a shoulder.
    "p81_leans_l": seated({"old": 0.9, "weight": -0.3}, RAISED, REST, (6, 8, -16), (-32, 6, -26)),
    "p81_leans_r": seated({"sex": "female", "old": 0.25, "height": 1.64}, (RAISED[0], LONG), REST, (4, -10, 15), (-30, -10, 26), CAPE, "bun"),
    # Straight as a post, for others to lean on. One hand lies on a neighbor's knee.
    "p81_holds_l": seated({"old": 0.5, "muscle": 0.3, "height": 1.8}, CROSS, (((0.65, -0.65, 0.6), (0.55, -0.12, 0.8)), REST[1]), (2, 6, 0), (-36, 8, 0), curl_l=0.1),
    "p81_holds_r": seated({"old": 1.0, "weight": 0.2, "height": 1.72}, RAISED, (REST[0], ((-0.65, -0.65, 0.6), (-0.55, -0.1, 0.8))), (4, -6, 2), (-40, -12, 4), CAPE, "tonsure", curl_r=0.1),
    # Both hands held out, as the blind do at the doors of churches.
    "p81_begs": seated({"old": 0.8, "weight": -0.6}, CROSS, (((0.2, -0.8, 0.65), (-0.12, 0.42, 1)), ((-0.3, -0.75, 0.75), (0.2, 0.3, 1))), (10, 0, 0), (-44, 4, 6), hand_l=(-0.1, 0.05, 1), hand_r=(0.1, 0.1, 1), curl_l=0.2, curl_r=0.15, mouth=0.35, faces=18000),
    # Hands folded before the breast.
    "p81_prays": seated({"sex": "female", "old": 0.8, "weight": -0.2, "height": 1.58}, RAISED, (((0.2, -0.9, 0.5), (-0.62, 0.7, 0.7)), ((-0.2, -0.9, 0.5), (0.62, 0.7, 0.7))), (8, 0, 4), (-42, 0, 10), curl_l=0.08, curl_r=0.08, hand_l=(-0.25, 0.9, 0.35), hand_r=(0.25, 0.9, 0.35)),
    # Bowed over the knees, arms about them. Only the face is lifted.
    "p81_bowed": seated({"weight": -0.4, "old": 0.3}, RAISED, (((0.3, -0.35, 0.95), (-0.65, -0.35, 0.5)), ((-0.3, -0.35, 0.95), (0.65, -0.3, 0.5))), (30, 0, -6), (-64, 10, -8), CAPE, "short"),
    # Head laid back against the rock.
    "p81_back": seated({"old": 0.7, "height": 1.78}, (LONG, RAISED[1]), (REST[0], ((-0.35, -0.9, 0.2), (0.2, -0.35, 1))), (-6, 0, -5), (-50, 16, 0), mouth=0.4),
    # A young one who turns to where somebody walks by.
    "p81_turns": seated({"sex": "female", "height": 1.66}, (((0.55, 0.3, 0.85), (-0.55, -0.7, -0.1)), ((0.1, 0.55, 0.85), (0.1, -1, -0.15))), (REST[0], ((-0.35, -0.7, 0.7), (0.4, 0.2, 0.9))), (6, -20, 0), (-34, -10, 6), faces=16000),
    # The one whose hand can be taken. Its right hand is made apart, by p81_wires.py.
    "p81_reaches": seated({"old": 0.6, "height": 1.74}, RAISED, (REST[0], ((-0.45, -0.55, 0.75), (-0.12, 0.28, 1))), (8, -12, 4), (-40, -24, 4), hand_r=(-0.05, 0.12, 1), curl_r=0.12, faces=18000),
}

FIGURES = dict(NEAR)
for name in NEAR:
    FIGURES[name + "_far"] = {**NEAR[name], "faces": 1250, "cloth": {**NEAR[name]["cloth"], "fine": 104}}
# For the pool, which shows them with their eyes open.
for name in NEAR:
    FIGURES[name + "_seeing"] = {**NEAR[name], "seed": zlib.crc32(name.encode()) % 100000, "faces": 3200, "pose": {**NEAR[name]["pose"], "lids": -0.1}}
# Aglaurus, who sat down before her sister's door and became a stone.
FIGURES["p81_aglaurus"] = {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {"tilt": (0, 0, 0), "bend": (-10, 18, 6), "head": (-14, 26, 8), "arm_l": ((0.9, 0.25, 0.5), (0.35, 0.85, 0.7)), "arm_r": ((-0.5, -0.7, 0.4), (0.3, 0.1, 1)),
                  "hand_l": (0.1, 1, -0.2), "curl_l": 0.1, "leg_l": ((0.15, -1, 0.3), (0.02, -1, -0.25)), "leg_r": ((-0.15, -1, -0.12), (0, -1, -0.12)), "mouth": 0.3}, "cloth": {"kind": "cloak", "length": 1.42, "wind": (-1.5, 0, -2.5)}, "faces": 16000}


def _feather(root, tip, wide, up):
    """A long leaf from root to tip, a little hollow, bent back at its end."""
    import trimesh
    t = np.linspace(0, 1, 9)
    side = np.cross(tip - root, up)
    side /= np.linalg.norm(side)
    out = np.cross(side, tip - root)
    out /= np.linalg.norm(out)
    size = wide * np.sin(np.pi * np.clip(t * 0.86 + 0.10, 0, 1)) ** 0.6 * (1 - 0.25 * t)
    middle = root + (tip - root) * t[:, None] + out * (0.05 * np.linalg.norm(tip - root) * np.sin(np.pi * t))[:, None]
    rows = [middle - side * size[:, None] - out * 0.004, middle + out * (0.10 * size)[:, None], middle + side * size[:, None] - out * 0.004]
    points = np.stack(rows, 1).reshape(-1, 3)
    faces = [f for i in range(8) for k in range(2) for f in ([3 * i + k, 3 * i + k + 1, 3 * i + k + 4], [3 * i + k, 3 * i + k + 4, 3 * i + k + 3])]
    return trimesh.Trimesh(points, faces, process=False)


def wings(body):
    """A pair, raised and half open: three rows of feathers on an arm that goes up, out and over."""
    import trimesh
    made = []
    back = body.at["spine02"] + np.array([0, 0.10, -0.12])
    for s in (-1, 1):
        arm = back + np.array([[0.06 * s, 0, 0], [0.42 * s, 0.42, -0.20], [0.80 * s, 0.95, -0.22], [1.18 * s, 1.18, -0.10], [1.42 * s, 1.10, 0.02]])
        at = np.array([0, 0.25, 0.52, 0.8, 1.0])
        on = lambda t: np.array([np.interp(t, at, arm[:, k]) for k in range(3)])
        for row, (count, long0, long1, wide, lift) in enumerate(((19, 0.85, 1.5, 0.12, 0.0), (17, 0.5, 0.85, 0.105, 0.03), (15, 0.26, 0.42, 0.085, 0.06))):
            for i in range(count):
                t = (i + 0.5 * (row % 2)) / (count - 0.5)
                root = on(0.06 + 0.94 * t) + np.array([0, 0, lift])
                a = np.radians(-100 + 112 * t ** 1.5) # From straight down at the body to out and up at the tip.
                way = np.array([np.cos(a) * s, np.sin(a), -0.10 + 0.12 * t])
                long = (long0 + (long1 - long0) * np.sin(np.pi * min(t * 0.62 + 0.12, 1))) * (1 + 0.04 * np.sin(i * 5.0))
                made.append(_feather(root, root + way * long, wide * (1 + 0.3 * t), np.array([0, 0, 1.0])))
    return trimesh.util.concatenate(made)


# The angel at the stair: light, with the shape of somebody who shows the way in.
FIGURES["p81_angel"] = {"body": {"sex": "female", "height": 1.85}, "hair": True, "pose": {"bend": (-4, -8, 0), "head": (6, -12, 4), "arm_r": ((-0.62, -0.62, 0.45), (-0.75, 0.10, 0.55)), "hand_r": (-0.9, 0.1, 0.4), "arm_l": ((0.35, -0.85, 0.35), (-0.45, 0.55, 0.65)), "hand_l": (-0.5, 0.6, 0.4), "curl_l": 0.1, "curl_r": 0.08,
                 "leg_l": ((0.05, -1, 0.14), (0.0, -1, -0.10)), "leg_r": ((-0.08, -1, -0.04), (0, -1, -0.22)), "foot_l": (0.05, -0.9, 0.5), "foot_r": (-0.05, -0.9, 0.5)}, "cloth": {"kind": "cloak", "length": 1.75, "wind": (0.5, 0, -3.2), "floor": -9}, "add": [wings], "stand": False, "faces": 22000}
