"""The heretics who rise in their tombs, Farinata and Cavalcante, and the three Furies on their tower."""
import numpy as np
import trimesh


def _snake(path, thick, sides=7):
    """A snake along a path, thin at the tail and with a head."""
    path = np.array(path, float)
    n = len(path)
    t = np.linspace(0, 1, n)
    way = np.gradient(path, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    across = np.cross(way, [0.31, 0.2, 0.93])
    across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-9)
    third = np.cross(way, across)
    r = thick * (np.minimum(1, 0.25 + 3 * t) * np.where(t > 0.86, 1 + 0.7 * np.sin((t - 0.86) / 0.14 * np.pi), 1) * np.where(t > 0.97, 0.6, 1))
    points = []
    for i in range(n):
        for k in range(sides):
            a = 2 * np.pi * k / sides
            points.append(path[i] + (across[i] * np.cos(a) + third[i] * np.sin(a)) * r[i])
    faces = []
    for i in range(n - 1):
        for k in range(sides):
            a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
            faces += [[a, c, b], [a, d, c]]
    points += [path[0], path[-1]]
    e, f = len(points) - 2, len(points) - 1
    for k in range(sides):
        faces += [[e, k, (k + 1) % sides], [f, (n - 1) * sides + (k + 1) % sides, (n - 1) * sides + k]]
    return trimesh.Trimesh(np.array(points), faces, process=False)


def serpents(seed, count=26, long=0.42):
    """Their hair, which rears and falls."""
    def add(body):
        dice = np.random.default_rng(seed)
        middle, turned = body.at["head"], body.turned["head"]
        made = []
        for i in range(count):
            round_, up = dice.uniform(-2.5, 2.5) + np.pi, dice.uniform(-0.15, 1.0)
            out = np.array([np.sin(round_) * np.cos(up), np.sin(up), np.cos(round_) * np.cos(up)])
            root = np.array([0, 0.10, 0.015]) + out * [0.07, 0.1, 0.085]
            size, bend = long * dice.uniform(0.7, 1.25), dice.uniform(0, 6.28)
            path = []
            for s in np.linspace(0, 1, 13):
                wave = np.array([np.sin(s * 8 + bend), 0.6 * np.cos(s * 7 + bend * 2), np.cos(s * 8.5 + bend)]) * 0.055 * s ** 0.5
                path.append(middle + turned @ (root + out * size * s * (1 - 0.35 * s) + wave) + np.array([0, -0.20 if i % 3 else 0.10, 0]) * s * s)
            made.append(_snake(path, 0.014))
        return trimesh.util.concatenate(made)
    return add


def girdle(body):
    """Two snakes round the waist, whose heads hang loose."""
    middle, turned = body.at["spine04"], body.turned["spine04"]
    made = []
    for k in (0, 1):
        path = []
        for s in np.linspace(0, 1, 40):
            a = s * 2 * np.pi * 1.25 + k * np.pi + 0.4
            loose = max(0.0, s - 0.82) / 0.18
            out = 1 + 0.35 * loose
            path.append(middle + turned @ (np.array([np.sin(a) * 0.175 * out, 0.02 + 0.03 * np.sin(a * 2 + k) + 0.03 * k - 0.26 * loose ** 1.5, np.cos(a) * 0.145 * out + 0.01])))
        made.append(_snake(path, 0.018))
    return trimesh.util.concatenate(made)


UP = ((0.07, -1, 0.0), (0, -1, -0.02)), ((-0.07, -1, 0.0), (0, -1, -0.02))

FIGURES = {
    # "He uprose erect with breast and front, e'en as if Hell he had in great despite."
    "b15_farinata": {"body": {"muscle": 0.9, "old": 0.35, "height": 1.86}, "hair": True, "pose": {"bend": (-13, 0, 0), "head": (-17, 10, 0), "leg_l": UP[0], "leg_r": UP[1],
                     "arm_l": ((0.42, -0.9, 0.3), (-0.93, 0.06, 0.42)), "arm_r": ((-0.42, -0.9, 0.34), (0.93, 0.16, 0.58)), "curl_l": 0.45, "curl_r": 0.35}, "cloth": {"kind": "cloak", "length": 1.15, "open": 1.5, "wind": (0, 0, -3.5)}, "faces": 16000},
    # "Uncovered down to the chin; I think that he had risen on his knees."
    "b15_cavalcante": {"body": {"old": 0.9, "weight": -0.4}, "hair": "tonsure", "pose": {"tilt": (8, 0, 0), "bend": (6, 0, 0), "head": (-26, 12, 8), "leg_l": ((0.12, -1, 0.15), (0.03, -0.12, -1)), "leg_r": ((-0.12, -1, 0.15), (-0.03, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1),
                       "arm_l": ((0.55, 0.05, 0.8), (-0.12, 0.72, 0.7)), "arm_r": ((-0.55, 0.0, 0.8), (0.12, 0.74, 0.66)), "hand_l": (0, -0.35, 1), "hand_r": (0, -0.3, 1), "curl_l": 0.4, "curl_r": 0.4, "mouth": 0.35}, "faces": 9000},
    # Megaera, on the left: both hands clawed over her head.
    "b15_megaera": {"hair": False, "body": {"sex": "female", "height": 1.78, "weight": -0.35, "muscle": 0.5}, "pose": {"bend": (-16, 14, -8), "head": (12, 20, 0), "arm_l": ((0.8, 0.75, 0.15), (0.05, 1, 0.45)), "arm_r": ((-0.75, 0.85, 0.05), (-0.25, 0.9, 0.55)), "hand_l": (-0.2, 0.7, 0.7), "hand_r": (0.1, 0.5, 0.85), "curl_l": 0.45, "curl_r": 0.45, "mouth": 1.0,
                    "leg_l": ((0.25, -1, 0.45), (0.05, -1, -0.35)), "leg_r": ((-0.15, -1, -0.3), (-0.03, -1, -0.35))}, "cloth": {"kind": "cloak", "length": 1.35, "open": 1.0, "wind": (3.5, 1, -5)}, "add": [serpents(1), girdle], "faces": 11000},
    # Tisiphone between them, leaning out and shouting down.
    "b15_tisiphone": {"hair": False, "body": {"sex": "female", "height": 1.84, "weight": -0.3, "muscle": 0.6}, "pose": {"tilt": (14, 0, 0), "bend": (10, 0, 0), "head": (6, 0, 0), "arm_l": ((0.95, 0.35, 0.3), (0.8, 0.1, 0.75)), "arm_r": ((-0.95, 0.3, 0.3), (-0.7, 0.55, 0.65)), "hand_l": (0.6, -0.35, 0.8), "hand_r": (-0.3, 0.3, 0.9), "curl_l": 0.35, "curl_r": 0.3, "mouth": 1.0,
                      "leg_l": ((0.2, -0.75, 0.6), (0.03, -1, -0.4)), "leg_r": ((-0.18, -1, -0.15), (-0.03, -1, -0.4))}, "cloth": {"kind": "cloak", "length": 1.5, "open": 0.9, "wind": (0, 2, -7)}, "add": [serpents(2, 30, 0.5), girdle], "faces": 11000},
    # Alecto on the right, who weeps and tears her breast.
    "b15_alecto": {"hair": False, "body": {"sex": "female", "height": 1.76, "weight": -0.5, "old": 0.3}, "pose": {"bend": (10, -16, 10), "head": (-20, -26, 10), "arm_l": ((0.5, -0.6, 0.55), (-0.75, 0.5, 0.35)), "arm_r": ((-0.7, 0.5, 0.35), (0.7, 0.6, 0.0)), "hand_l": (-0.6, 0.2, 0.1), "curl_l": 0.55, "curl_r": 0.4, "mouth": 0.8,
                   "leg_l": ((0.1, -1, 0.1), (0.02, -1, -0.2)), "leg_r": ((-0.22, -1, 0.3), (-0.02, -1, -0.45))}, "cloth": {"kind": "cloak", "length": 1.4, "open": 0.8, "wind": (-3.5, 0, -4)}, "add": [serpents(3), girdle], "faces": 11000},
    # In the tombs. They stand or kneel on the floor of one, 0.15 up, whose rim is at 0.95 and its long side toward +Z.
    "b15_reaching": {"body": {"weight": -0.6, "muscle": 0.5}, "pose": {"bend": (-10, 16, 8), "head": (-34, 12, 0), "arm_l": ((0.45, 1, 0.35), (0.15, 1, 0.25)), "arm_r": ((-0.6, 0.35, 0.75), (-0.2, 0.85, 0.65)), "curl_l": 0.15, "curl_r": 0.35, "mouth": 0.8, "leg_l": UP[0], "leg_r": UP[1]}, "faces": 4200},
    # Dragging himself out over the edge.
    "b15_hauling": {"body": {"muscle": 0.8, "weight": -0.3}, "stand": False, "sink": 0.12, "pose": {"tilt": (30, 0, 0), "bend": (16, 0, 6), "head": (-40, 20, 0), "arm_l": ((0.75, -0.15, 0.65), (0.1, -0.85, 0.55)), "arm_r": ((-0.8, 0.0, 0.6), (-0.1, -0.8, 0.6)), "hand_l": (0.1, -0.5, 0.8), "hand_r": (-0.1, -0.5, 0.8), "curl_l": 0.4, "curl_r": 0.4, "mouth": 0.5,
                    "leg_l": ((0.15, -0.95, -0.1), (0.03, -0.75, -0.7)), "leg_r": ((-0.15, -1, 0.15), (-0.03, -0.8, -0.6))}, "faces": 4200},
    # Both hands over the face.
    "b15_despair": {"body": {"old": 0.4, "weight": -0.5}, "hair": True, "pose": {"bend": (26, 0, 0), "head": (32, 0, 0), "arm_l": ((0.35, -0.55, 0.75), (-0.45, 0.85, 0.05)), "arm_r": ((-0.35, -0.55, 0.75), (0.45, 0.85, 0.05)), "hand_l": (-0.2, 0.9, -0.2), "hand_r": (0.2, 0.9, -0.2), "curl_l": 0.2, "curl_r": 0.2, "leg_l": UP[0], "leg_r": UP[1]}, "faces": 4200},
    # Hung over the side, with the arms down it.
    "b15_hanging": {"body": {"weight": -0.7}, "stand": False, "sink": 0.02, "pose": {"tilt": (62, 0, 0), "bend": (42, 10, 0), "head": (34, 24, 0), "arm_l": ((0.25, -1, 0.25), (0.05, -1, 0.05)), "arm_r": ((-0.3, -1, 0.15), (-0.1, -1, 0.2)), "curl_l": 0.2, "curl_r": 0.25, "leg_l": ((0.12, -0.75, -0.55), (0.02, -0.9, -0.45)), "leg_r": ((-0.12, -0.8, -0.5), (-0.02, -0.75, -0.65))}, "faces": 4200},
    "b15_praying": {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {"bend": (-4, -10, 0), "head": (-26, -8, 0), "arm_l": ((0.2, -0.45, 0.75), (-0.32, 0.92, 0.25)), "arm_r": ((-0.2, -0.45, 0.75), (0.32, 0.92, 0.25)), "hand_l": (-0.05, 1, 0.05), "hand_r": (0.05, 1, 0.05), "curl_l": 0.03, "curl_r": 0.03, "leg_l": UP[0], "leg_r": UP[1]}, "cloth": {"kind": "cloak", "length": 1.1}, "faces": 5200},
    # Wrapped as he was buried, sitting up.
    "b15_rising": {"body": {"old": 0.6, "weight": -0.7}, "stand": False, "pose": {"bend": (14, -20, 0), "head": (-4, -30, 0), "arm_l": ((0.35, -0.9, -0.1), (-0.3, -0.75, 0.6)), "arm_r": ((-0.35, -0.9, -0.1), (0.3, -0.8, 0.6)), "leg_l": UP[0], "leg_r": UP[1]}, "cloth": {"kind": "shroud", "length": 1.35, "face": True, "floor": -9}, "faces": 5200},
    # On the lid of a tomb, hands together.
    "b15_effigy": {"body": {"old": 0.5}, "hair": True, "stand": False, "pose": {"tilt": (-90, 0, 0), "arm_l": ((0.4, 0.0, 0.92), (-0.62, 0.62, -0.38)), "arm_r": ((-0.4, 0.0, 0.92), (0.62, 0.62, -0.38)), "hand_l": (-0.06, 0.45, -0.9), "hand_r": (0.06, 0.45, -0.9), "curl_l": 0.03, "curl_r": 0.03, "leg_l": ((0.05, 0, 1), (0, 0, 1)), "leg_r": ((-0.05, 0, 1), (0, 0, 1)), "foot_l": (0.1, 1, 0.5), "foot_r": (-0.1, 1, 0.5)}, "faces": 9000},
    # In the walls below, at rest under a sheet. Lies along X, with the head at -X.
    "b15_asleep": {"body": {"old": 0.4, "weight": -0.3, "height": 1.72}, "stand": False, "pose": {"tilt": (-90, 0, 0), "arm_l": ((0.25, -0.05, 1), (-0.8, 0.42, 0.05)), "arm_r": ((-0.25, -0.05, 1), (0.8, 0.5, -0.2)), "curl_l": 0.1, "curl_r": 0.1, "leg_l": ((0.04, 0, 1), (0, 0, 1)), "leg_r": ((-0.04, 0, 1), (0, 0, 1)), "foot_l": (0.1, 1, 0.4), "foot_r": (-0.1, 1, 0.4)},
                   "cloth": {"kind": "shroud", "length": 1.25, "floor": 0.88, "lift": 0.3}, "faces": 9000},
}
