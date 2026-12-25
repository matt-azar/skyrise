"""The wrathful in the marsh, the sullen under it, Phlegyas, and those who look down from the walls of Dis.

Whoever stands in the water is cut off below it, and y = 0 is the water.
"""
import numpy as np
import trimesh

LEGS = {"leg_l": ((0.14, -1, 0.15), (0.02, -1, -0.1)), "leg_r": ((-0.14, -1, -0.12), (-0.02, -1, -0.15))}
WAIST = {"sink": 0.98, "cut": {"above": 0.76}}
LEAN = {"muscle": 0.9, "weight": -0.4}


def _wing(side, spread, high, back):
    """A wing like a bat's: an arm, a wrist with a claw, four fingers and the skin between them, which is torn."""
    s = side
    root = np.array([0.07 * s, 0.0, -0.12])
    elbow = root + np.array([0.3 * spread * s, 0.3 * high, -0.25 * back])
    wrist = elbow + np.array([0.26 * spread * s, 0.5 * high, -0.05])
    tips = [wrist + np.array([dx * spread * s, dy, dz * back]) for dx, dy, dz in ((1.25, 0.35, -0.12), (1.15, -0.55, -0.3), (0.72, -1.2, -0.42), (0.2, -1.7, -0.45))]
    foot = root + np.array([0.02 * s, -0.75, -0.02])
    points, faces = [], []

    def bar(a, b, ra, rb, n=6):
        way = (b - a) / np.linalg.norm(b - a)
        u = np.cross(way, [0.3, 0.2, 1.0])
        u /= np.linalg.norm(u)
        v = np.cross(way, u)
        first = len(points)
        for at, r in ((a, ra), (b, rb)):
            points.extend(at + r * (u * np.cos(t) + v * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n)
        for i in range(n):
            j = (i + 1) % n
            faces.extend([[first + i, first + j, first + n + j], [first + i, first + n + j, first + n + i]])

    def bent(a, b, bow, steps=5): # Fingers bow outward.
        t = np.linspace(0, 1, steps + 1)[:, None]
        return a + (b - a) * t + np.array([0, bow, 0]) * np.sin(t * np.pi)
    ribs = [np.linspace(root, elbow, 4)]
    bar(root, elbow, 0.05, 0.036)
    bar(elbow, wrist, 0.036, 0.026)
    bar(wrist, wrist + np.array([0.02 * s, 0.17, 0.09]), 0.024, 0.003)
    fingers = [bent(wrist, tip, 0.1) for tip in tips]
    for f in fingers:
        for i in range(len(f) - 1):
            bar(f[i], f[i + 1], 0.021 - i * 0.003, 0.018 - i * 0.003, 5)
    inner = np.concatenate([np.linspace(wrist, elbow, 3), np.linspace(elbow, foot, 4)[1:]])
    lines = fingers + [inner]
    for a, b in zip(lines[:-1], lines[1:]): # Skin, hanging in and scalloped at its edge.
        n, m = len(a), 5
        first = len(points)
        for i in range(n):
            for k in range(m):
                t = k / (m - 1)
                sag = np.sin(t * np.pi)
                edge = a[i] * (1 - t) + b[min(i, len(b) - 1)] * t
                pull = wrist - edge
                points.append(edge + pull * 0.2 * sag * (i / (n - 1)) ** 2 + np.array([0, 0, -0.05 * sag]))
        for i in range(n - 1):
            for k in range(m - 1):
                p = first + i * m + k
                faces.extend([[p, p + 1, p + m + 1], [p, p + m + 1, p + m]])
    return trimesh.Trimesh(np.array(points), faces, process=False)


def wings(spread=1.0, high=1.0, back=1.0):
    def made(body):
        at, turned = body.at["spine02"], body.turned["spine02"]
        both = trimesh.util.concatenate([_wing(side, spread, high, back) for side in (-1, 1)])
        both.vertices = at + [0, 0.12, 0] + both.vertices @ turned.T
        return both
    return made


def snakes(body):
    """In place of hair."""
    dice = np.random.default_rng(3)
    head = body.at["head"]
    turned = body.turned["head"]
    parts = []
    for i in range(26):
        a, up = dice.uniform(0.5, 2 * np.pi - 0.5), dice.uniform(0.02, 0.15)
        way = np.array([np.sin(a), 0.5 + dice.uniform(-0.3, 0.5), np.cos(a) * 1.0])
        p = np.array([np.sin(a) * 0.07, 0.07 + up * 0.8, np.cos(a) * 0.08 - 0.01])
        path = []
        for k in range(9):
            path.append(p.copy())
            p = p + way / np.linalg.norm(way) * 0.035
            way = way + np.array([np.sin(k * 1.9 + i) * 0.7, -0.22, np.cos(k * 1.7 + i * 2) * 0.7])
        path = head + np.array(path) @ turned.T
        rings = []
        for k, q in enumerate(path):
            r = 0.013 * (1 - 0.6 * k / 8) * (1.5 if k == 8 else 1)
            rings.append([q + r * np.array([np.cos(t), np.sin(t) * 0.8, np.sin(t) * 0.6]) for t in np.arange(5) * 2 * np.pi / 5])
        n = 5
        faces = [f for k in range(8) for j in range(n) for f in ([k * n + j, k * n + (j + 1) % n, (k + 1) * n + (j + 1) % n], [k * n + j, (k + 1) * n + (j + 1) % n, (k + 1) * n + j])]
        parts.append(trimesh.Trimesh(np.concatenate(rings), faces, process=False))
    return trimesh.util.concatenate(parts)


FIGURES = {
    # Fist drawn back, the other hand at a throat.
    "b14_strike": {"body": LEAN, "hair": True, "pose": {**LEGS, "bend": (10, -28, 6), "head": (-4, 22, 0), "mouth": 0.7, "arm_l": ((0.15, 0.05, 1), (-0.15, 0.12, 1)), "arm_r": ((-0.75, 0.55, -0.45), (0.1, 0.9, 0.35)), "curl_l": 0.6, "curl_r": 1.0}, **WAIST, "faces": 3000},
    # Both hands on the other's neck, the head driven forward into his face.
    "b14_choke": {"body": {"muscle": 1.0, "old": 0.4}, "pose": {**LEGS, "bend": (16, 8, -4), "head": (20, 0, 0), "mouth": 0.4, "arm_l": ((0.35, -0.05, 0.9), (-0.35, 0.35, 0.9)), "arm_r": ((-0.4, 0.15, 0.9), (0.4, 0.2, 0.9)), "curl_l": 0.7, "curl_r": 0.7}, **WAIST, "faces": 3000},
    # From behind, with the teeth in a shoulder.
    "b14_bite": {"body": LEAN, "hair": True, "pose": {**LEGS, "bend": (22, 10, 0), "head": (34, 26, 12), "mouth": 1.0, "arm_l": ((0.55, 0.1, 0.85), (-0.85, 0.05, 0.5)), "arm_r": ((-0.6, -0.35, 0.8), (0.8, -0.1, 0.55)), "curl_l": 0.7, "curl_r": 0.8}, **WAIST, "faces": 3000},
    # Whoever is bitten: the back arched, the arms thrown out.
    "b14_howl": {"body": {"muscle": 0.7, "weight": -0.2}, "pose": {**LEGS, "bend": (-20, -8, 8), "head": (-30, -16, 0), "mouth": 1.0, "arm_l": ((0.75, 0.65, 0.2), (0.25, 0.95, -0.1)), "arm_r": ((-0.85, 0.2, 0.25), (-0.4, 0.75, 0.6)), "curl_l": 0.35, "curl_r": 0.35}, **WAIST, "faces": 3000},
    # Coming up out of the slime, both arms over the head.
    "b14_rise": {"body": {"sex": "female", "height": 1.68, "weight": -0.5, "muscle": 0.4}, "hair": True, "pose": {**LEGS, "bend": (6, 14, -10), "head": (-18, 10, 0), "mouth": 0.8, "arm_l": ((0.35, 1, 0.2), (-0.35, 0.9, 0.35)), "arm_r": ((-0.45, 0.8, 0.45), (0.05, 0.75, 0.75)), "curl_l": 0.5, "curl_r": 0.4}, **WAIST, "faces": 3000},
    # Pulls somebody under by the hair.
    "b14_drag": {"body": {"muscle": 1.0}, "hair": "tonsure", "pose": {**LEGS, "bend": (38, 0, 0), "head": (-8, 8, 0), "mouth": 0.5, "arm_l": ((0.25, -0.6, 0.75), (-0.2, -0.75, 0.55)), "arm_r": ((-0.25, -0.5, 0.8), (0.2, -0.8, 0.5)), "curl_l": 0.9, "curl_r": 0.9}, **WAIST, "faces": 3000},
    # And he who goes under, his face just out of the water.
    "b14_under": {"body": {"weight": -0.6}, "hair": True, "pose": {**LEGS, "bend": (-14, 0, 0), "head": (-44, 0, 0), "mouth": 1.0, "arm_l": ((0.55, 0.95, 0.3), (-0.45, 0.6, 0.7)), "arm_r": ((-0.75, 0.7, 0.2), (0.1, 0.95, 0.4)), "curl_l": 0.5, "curl_r": 0.3}, "sink": 1.48, "cut": {"above": 1.2}, "faces": 2600},
    # Filippo Argenti, who "turned round upon himself with his own teeth".
    "b14_self": {"body": {"muscle": 0.9, "weight": 0.2}, "hair": True, "pose": {**LEGS, "bend": (18, 24, 0), "head": (20, 20, 0), "mouth": 1.0, "arm_l": ((0.45, 0.05, 0.9), (-0.9, 0.42, 0.1)), "arm_r": ((-0.35, -0.55, 0.75), (0.65, 0.55, 0.55)), "curl_l": 0.9, "curl_r": 0.8}, **WAIST, "faces": 6000},
    # Doré's: he holds on to the side of the boat, up to the breast in the water. The boat is at +z.
    "b14_grip": {"body": {"muscle": 0.9, "weight": -0.3}, "hair": True, "pose": {**LEGS, "bend": (12, 0, 0), "head": (-26, 8, 0), "mouth": 0.8, "arm_l": ((0.42, 0.45, 0.85), (-0.15, -0.12, 1)), "arm_r": ((-0.4, 0.5, 0.85), (0.05, -0.1, 1)), "hand_l": (0, -0.75, 0.6), "hand_r": (0, -0.75, 0.6), "curl_l": 0.45, "curl_r": 0.45},
                 "sink": 1.05, "cut": {"above": 0.6}, "faces": 9000},
    # Two who lean on nothing and glare at whoever comes by.
    "b14_glare": {"body": {"old": 0.8, "weight": -0.7}, "pose": {**LEGS, "bend": (20, -10, 0), "head": (-14, -10, 0), "arm_l": ((0.55, -0.75, 0.3), (-0.6, -0.2, 0.75)), "arm_r": ((-0.6, -0.8, 0.2), (0.5, -0.35, 0.8)), "curl_l": 0.8, "curl_r": 0.8}, **WAIST, "faces": 3000},
    # The sullen, on their backs under the water.
    "b14_sullen_a": {"body": {"weight": -0.5}, "hair": True, "pose": {"tilt": (-84, 0, 0), "bend": (-6, 0, 4), "head": (-4, 14, 0), "mouth": 0.6, "arm_l": ((0.35, -0.15, 1), (-0.75, 0.35, -0.35)), "arm_r": ((-0.3, -0.15, 1), (0.8, 0.3, -0.3)), "leg_l": ((0.12, -0.2, 1), (0.02, -0.35, 1)), "leg_r": ((-0.12, -0.12, 1), (-0.1, -0.3, 1))}, "faces": 3600},
    "b14_sullen_b": {"body": {"sex": "female", "height": 1.68, "weight": -0.4}, "hair": True, "pose": {"tilt": (-80, 0, 6), "bend": (4, 8, 0), "head": (6, -20, 0), "mouth": 0.4, "arm_l": ((0.95, 0.1, 0.1), (0.55, 0.65, -0.35)), "arm_r": ((-0.75, -0.2, 0.6), (-0.25, 0.15, 1)), "curl_l": 0.15, "leg_l": ((0.1, -0.3, 1), (0.0, -0.5, 1)), "leg_r": ((-0.2, -0.1, 1), (-0.05, -0.3, 1))}, "faces": 3600},
    "b14_sullen_c": {"body": {"old": 0.9, "weight": -0.7}, "pose": {"tilt": (-88, 0, -8), "head": (-10, 0, 0), "mouth": 1.0, "arm_l": ((0.4, 0.5, 0.4), (-0.35, 0.75, -0.7)), "arm_r": ((-0.8, -0.1, -0.1), (-0.6, 0.35, -0.8)), "curl_r": 0.1, "leg_l": ((0.2, -0.1, 1), (0.05, -0.2, 1)), "leg_r": ((-0.12, -0.2, 1), (0, -0.4, 1))}, "faces": 3600},
    # One arm out of the water. The rest of him is cut off.
    "b14_arm": {"body": {"weight": -0.6, "muscle": 0.4}, "pose": {**LEGS, "bend": (0, 0, 14), "arm_l": ((0.1, 1, 0.05), (0.03, 1, 0.12)), "hand_l": (-0.05, 0.9, 0.5), "arm_r": ((-0.3, -1, 0), (0, -1, 0)), "curl_l": 0.3}, "sink": 1.86, "cut": {"above": 1.8}, "faces": 1600},
    # The ferryman, bent at his oar with all his weight. The oar's grip is before his breast.
    "b14_phlegyas": {"body": {"old": 0.7, "muscle": 1.0}, "hair": True, "pose": {"tilt": (10, 0, 0), "bend": (30, -10, 0), "head": (-22, 16, 0), "mouth": 0.7, "arm_l": ((0.2, -0.45, 1), (-0.25, 0.0, 1)), "arm_r": ((-0.3, -0.6, 0.8), (0.12, -0.1, 1)), "curl_l": 0.95, "curl_r": 0.95,
                     "leg_l": ((0.16, -0.75, 0.6), (0.04, -1, -0.2)), "leg_r": ((-0.16, -0.95, -0.3), (-0.05, -0.8, -0.55)), "foot_l": (0.1, 0, 1), "foot_r": (-0.2, -0.3, 1)}, "cloth": {"kind": "cloak", "length": 1.25, "open": 0.32, "wind": (0.6, 0, -4.0)}, "faces": 14000},
    # On the walls: those "out of the Heavens rained down".
    "b14_fallen_a": {"body": {"muscle": 0.8, "weight": -0.3}, "hair": True, "pose": {"tilt": (18, 0, 0), "bend": (26, 0, 0), "head": (6, 12, 0), "arm_l": ((0.3, -0.9, 0.5), (-0.15, -0.6, 0.75)), "arm_r": ((-0.3, -0.9, 0.5), (0.15, -0.6, 0.75)),
                     "leg_l": ((0.5, 0.05, 0.9), (0.05, -1, -0.45)), "leg_r": ((-0.5, 0.05, 0.9), (-0.05, -1, -0.45))}, "add": [wings(0.8, 1.0, 1.0)], "faces": 2600},
    "b14_fallen_b": {"body": {"muscle": 0.7}, "hair": True, "pose": {**LEGS, "bend": (4, 10, 0), "head": (16, -10, 0), "arm_l": ((0.5, -0.95, 0.1), (-0.5, -0.3, 0.7)), "arm_r": ((-0.75, 0.35, 0.5), (-0.4, 0.45, 0.85))}, "add": [wings(1.15, 1.15, 0.8)], "faces": 2600},
    # The three on the tower, "with the limbs of women", girt with snakes.
    "b14_fury": {"body": {"sex": "female", "height": 1.74, "muscle": 0.4, "weight": -0.4}, "pose": {**LEGS, "bend": (-10, 12, 0), "head": (-10, 0, 0), "mouth": 1.0, "arm_l": ((0.65, 0.7, 0.3), (-0.2, 0.95, 0.3)), "arm_r": ((-0.6, -0.5, 0.55), (0.7, 0.35, 0.5)), "curl_l": 0.4, "curl_r": 0.5}, "cloth": {"kind": "cloak", "length": 1.3, "open": 0.6, "wind": (1.5, 0, -2.5)}, "add": [snakes], "faces": 5000},
}
# The same for those far from the way, and for their likeness in the water.
FIGURES |= {name + "_far": {**FIGURES[name], "faces": 750} for name in ("b14_strike", "b14_choke", "b14_bite", "b14_howl", "b14_rise", "b14_drag", "b14_under", "b14_glare")}
FIGURES |= {name + "_far": {**FIGURES[name], "faces": 1500} for name in ("b14_self", "b14_fallen_a", "b14_fallen_b", "b14_phlegyas")}
