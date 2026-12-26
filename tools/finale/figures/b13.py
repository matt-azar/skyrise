"""The hoarders and the wasters, who roll weights with their chests, and the kings on Fortune's wheel."""
import numpy as np
import trimesh

BACK = (0, -0.75, -0.7)


def _placed(body, bone, points):
    """Points given on the standing body, moved along with one of its bones."""
    return body.at[bone] + (points - body.head(bone)) @ body.turned[bone].T


def crown(body):
    """A band with eight leaves, a little too large."""
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    skull = body.rest[(body.rest[:, 1] > top - 0.1) & (body.rest[:, 1] <= top) & (np.abs(body.rest[:, 0]) < 0.1)]
    middle = (skull.min(0) + skull.max(0)) / 2
    points, faces, n = [], [], 48
    for i in range(n):
        a = 2 * np.pi * i / n
        leaf = 0.5 + 0.5 * np.cos(a * 8)
        high = 0.045 + 0.075 * leaf ** 2
        for out, up in ((1.0, -0.012), (1.08, 0.0), (1.03, 0.022), (1.12, high), (1.02, high), (0.97, -0.012)):
            points.append([middle[0] + np.sin(a) * 0.092 * out, top - 0.082 + up, middle[2] + np.cos(a) * 0.112 * out])
    for i in range(n):
        for k in range(6):
            a, b, c, d = i * 6 + k, (i + 1) % n * 6 + k, (i + 1) % n * 6 + (k + 1) % 6, i * 6 + (k + 1) % 6
            faces += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(_placed(body, "head", np.array(points)), faces, process=False)


def _bag(at, size, seed=0):
    """A full purse, tied at the neck, with the coins showing through the leather."""
    ball = trimesh.creation.icosphere(4, 1.0)
    p = ball.vertices.copy()
    y = p[:, 1]
    around = np.arctan2(p[:, 0], p[:, 2])
    neck = np.clip((y - 0.55) / 0.45, 0, 1)
    wide = np.where(y > 0.55, 1 - 0.6 * np.sin(neck * np.pi * 0.62), 1.0) * (1 + 0.05 * np.sin(around * 11 + seed) * np.clip(y + 0.6, 0, 1))
    p[:, 0] *= wide
    p[:, 2] *= wide
    p[:, 1] = np.where(y > 0.55, y + neck * 0.35, np.maximum(y, -0.62))
    lump = np.sin(p[:, 0] * 13 + seed) * np.sin(p[:, 1] * 15 + seed * 2) * np.sin(p[:, 2] * 14)
    p += ball.vertex_normals * (lump * 0.03)[:, None]
    return trimesh.Trimesh(p * size + at, ball.faces, process=False)


def held_bag(body):
    hands = (body.at["wrist.L"] + body.at["wrist.R"]) / 2
    chest = body.at["spine02"]
    return _bag(hands * 0.55 + chest * 0.45 + [0, -0.02, 0.08], 0.24, 2)


def under_bag(body):
    return _bag(np.array([0.0, 0.25, 0.6]), 0.4, 5)


def orb(body):
    ball = trimesh.creation.icosphere(3, 0.075)
    ball.vertices += body.at["wrist.L"] + body.turned["wrist.L"] @ (body.joints["finger3-1.L-head"] - body.head("wrist.L") if "finger3-1.L-head" in body.joints else np.zeros(3)) + [0, 0.09, 0]
    return ball


def _slab(low, high, cut=0.05):
    """A block with its edges cut, fine enough to take shade."""
    low, high = np.array(low, float), np.array(high, float)
    block = trimesh.creation.box((2, 2, 2))
    for _ in range(4):
        block = block.subdivide()
    p, size = block.vertices, (high - low) / 2
    inner = np.clip(p * size, -(size - cut), size - cut)
    way = p * size - inner
    far = np.linalg.norm(way, axis=1, keepdims=True)
    block.vertices = inner + way / np.maximum(far, 1e-9) * np.minimum(far, cut) + (low + high) / 2
    return block


def seat(body):
    """The throne under him, with a pointed back and a knob on each post."""
    y, z = body.at["root"][1] - 0.13, body.at["root"][2]
    parts = [_slab((-0.42, -0.06, z - 0.36), (0.42, 0.1, z + 0.62)), _slab((-0.36, 0.08, z - 0.36), (0.36, y, z + 0.22)), _slab((-0.3, 0.2, z - 0.42), (0.3, 1.75, z - 0.3))]
    for side in (-1, 1):
        parts.append(_slab((side * 0.36 - 0.06, 0.05, z - 0.45), (side * 0.36 + 0.06, 1.7, z - 0.29), 0.03))
        ball = trimesh.creation.icosphere(2, 0.085)
        ball.vertices += [side * 0.36, 1.77, z - 0.37]
        parts.append(ball)
    top = trimesh.creation.cylinder(0.3, 0.1, sections=24)
    top.vertices = top.vertices[:, [0, 1, 2]] + [0, 1.75, z - 0.36]
    return trimesh.util.concatenate(parts + [top])


FIGURES = {
    # Chest first, arms round it, both legs driving.
    "b13_push_chest": {"body": {"muscle": 1.0, "weight": -0.35}, "pose": {"tilt": (38, 0, 0), "bend": (2, 6, 0), "head": (-26, 40, 0), "arm_l": ((0.95, 0.2, 0.4), (0.7, 0.45, 0.55)), "arm_r": ((-0.95, -0.15, 0.35), (-0.75, 0.1, 0.6)), "hand_l": (0.35, 0.6, 0.7), "hand_r": (-0.35, 0.4, 0.8),
                       "leg_l": ((0.12, -0.75, 0.62), (0.05, -0.85, -0.55)), "leg_r": ((-0.12, -0.8, -0.55), (-0.06, -0.72, -0.72)), "foot_l": (0.1, -0.35, 1), "foot_r": (-0.1, -0.75, 0.65), "curl_l": 0.1, "curl_r": 0.1}, "faces": 4200},
    # The shoulder against it, the face turned out.
    "b13_push_shoulder": {"body": {"muscle": 0.8, "old": 0.3}, "hair": "tonsure", "pose": {"tilt": (42, 35, 0), "bend": (10, 14, -8), "head": (-24, 24, 10), "arm_l": ((0.35, -0.55, 0.75), (-0.75, 0.25, 0.6)), "arm_r": ((-0.75, 0.2, 0.4), (0.15, 0.8, 0.4)),
                          "leg_l": ((0.0, -0.62, 0.78), (0.0, -0.92, -0.4)), "leg_r": ((-0.18, -0.72, -0.68), (-0.05, -0.62, -0.8)), "foot_l": (0.2, -0.3, 1), "foot_r": (-0.2, -0.8, 0.6), "curl_r": 0.15}, "faces": 4200},
    # With the back, heels dug in, looking up.
    "b13_push_back": {"body": {"weight": -0.6, "muscle": 0.8}, "pose": {"tilt": (-36, 0, 0), "bend": (-6, -10, 0), "head": (-14, -25, 0), "arm_l": ((0.85, -0.35, -0.25), (0.75, 0.05, -0.45)), "arm_r": ((-0.85, -0.5, -0.2), (-0.65, -0.4, -0.45)),
                      "leg_l": ((0.16, -0.45, 0.85), (0.02, -0.9, 0.3)), "leg_r": ((-0.16, -0.75, 0.62), (-0.03, -0.8, 0.58)), "foot_l": (0.1, 0.25, 1), "foot_r": (-0.1, 0.3, 1), "mouth": 0.6, "curl_l": 0.1, "curl_r": 0.1}, "faces": 4200},
    # A clerk in his cloak, low, with the brow on the stone.
    "b13_push_clerk": {"body": {"weight": 0.5, "old": 0.5}, "hair": "tonsure", "pose": {"tilt": (40, 0, 0), "bend": (6, 0, 0), "head": (-16, 18, 0), "arm_l": ((0.85, 0.3, 0.4), (-0.05, 0.75, 0.5)), "arm_r": ((-0.85, 0.15, 0.4), (0.1, 0.6, 0.6)),
                       "leg_l": ((0.14, -0.62, 0.7), (0.02, -0.75, -0.7)), "leg_r": ((-0.12, -0.85, -0.4), (-0.03, -0.55, -0.85)), "foot_l": (0.1, -0.5, 0.9), "foot_r": (0, -0.85, 0.5), "curl_l": 0.1, "curl_r": 0.1}, "cloth": {"kind": "cloak", "length": 1.25, "wind": (0, 0, -2.0)}, "faces": 5200},
    # A woman with both arms stretched up on it, on her toes.
    "b13_push_high": {"body": {"sex": "female", "muscle": 0.4, "height": 1.68, "weight": -0.3}, "hair": True, "pose": {"tilt": (24, 0, 0), "bend": (-4, -8, 0), "head": (-20, -30, 0), "arm_l": ((0.45, 0.85, 0.7), (-0.1, 0.9, 0.55)), "arm_r": ((-0.5, 0.6, 0.8), (0.05, 0.75, 0.75)),
                      "leg_l": ((0.08, -0.85, 0.42), (0.02, -0.9, -0.45)), "leg_r": ((-0.1, -0.85, -0.5), (-0.03, -0.78, -0.62)), "foot_l": (0, -0.6, 0.8), "foot_r": (0, -0.85, 0.5), "curl_l": 0.1, "curl_r": 0.1}, "faces": 4200},
    # Down on his knees, still leaning on it.
    "b13_push_fallen": {"body": {"weight": -0.7}, "pose": {"tilt": (22, 0, 0), "bend": (12, 12, 10), "head": (30, 25, 10), "arm_l": ((0.35, 0.75, 0.75), (-0.1, 0.55, 0.85)), "arm_r": ((-0.3, -0.85, 0.35), (0.1, -0.85, 0.5)),
                        "leg_l": ((0.14, -0.85, 0.45), (0.04, -0.12, -1)), "leg_r": ((-0.16, -0.95, 0.05), (-0.04, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1), "curl_l": 0.15}, "faces": 4200},
    # Hoarder: folded over a purse as large as himself.
    "b13_keeper": {"body": {"old": 0.7, "weight": 0.2}, "hair": "tonsure", "pose": {"tilt": (30, 0, 0), "bend": (12, 0, 0), "head": (-14, 34, 0), "arm_l": ((0.75, -0.35, 0.75), (-0.5, -0.3, 0.8)), "arm_r": ((-0.75, -0.35, 0.75), (0.5, -0.15, 0.8)),
                   "leg_l": ((0.45, -0.55, 0.65), (0.1, -0.35, -0.95)), "leg_r": ((-0.45, -0.55, 0.65), (-0.1, -0.35, -0.95)), "foot_l": (0, -0.4, -1), "foot_r": (0, -0.4, -1), "curl_l": 0.35, "curl_r": 0.35}, "cloth": {"kind": "cloak", "length": 1.2}, "add": [under_bag], "faces": 7000},
    # A cardinal who holds his own fist and a purse to his breast, and looks askance.
    "b13_clerk": {"body": {"old": 0.8, "weight": 0.6}, "hair": "tonsure", "pose": {"bend": (14, 0, 0), "head": (10, -34, 0), "arm_l": ((0.3, -0.95, 0.35), (-0.75, 0.35, 0.65)), "arm_r": ((-0.3, -0.95, 0.35), (0.75, 0.2, 0.65)), "curl_l": 1.0, "curl_r": 0.9,
                  "leg_l": ((0.08, -1, 0.05), (0, -1, -0.05)), "leg_r": ((-0.1, -1, 0.1), (0, -1, -0.1))}, "cloth": {"kind": "cloak", "length": 1.42}, "add": [held_bag], "faces": 9000},
    # Waster: open hands, nothing in them, the hair shorn.
    "b13_waster": {"body": {"weight": -0.6, "muscle": 0.2}, "pose": {"bend": (-16, 0, 6), "head": (-24, 14, 0), "arm_l": ((0.85, 0.1, 0.35), (0.75, 0.45, 0.55)), "arm_r": ((-0.8, -0.25, 0.4), (-0.6, 0.25, 0.75)), "hand_l": (0.7, 0.1, 0.7), "hand_r": (-0.5, -0.15, 0.85), "curl_l": 0.0, "curl_r": 0.0, "mouth": 0.8,
                   "leg_l": ((0.15, -1, 0.3), (0.03, -1, -0.15)), "leg_r": ((-0.12, -1, -0.2), (-0.02, -1, -0.25))}, "cloth": {"kind": "cloak", "length": 0.9, "open": 0.9, "wind": (0, 0, -3)}, "faces": 7000},
    # Fortune herself, who stands in the middle of the wheel. She is made five times this size.
    "b13_fortune": {"body": {"sex": "female", "height": 1.72, "weight": 0.1}, "hair": True, "pose": {"bend": (-3, 0, 4), "head": (12, 10, 4), "arm_l": ((0.95, 0.25, 0.1), (0.75, 0.75, 0.1)), "arm_r": ((-0.95, -0.15, 0.1), (-0.85, -0.45, 0.2)), "hand_l": (0.3, 1, 0.1), "hand_r": (-0.8, -0.2, 0.4), "curl_l": 0.3, "curl_r": 0.3,
                    "leg_l": ((0.12, -1, 0.22), (0.02, -1, -0.25)), "leg_r": ((-0.07, -1, 0), (0, -1, -0.05))}, "cloth": {"kind": "cloak", "length": 1.46, "collar": 0.1, "wind": (0.5, 0, 0)}, "add": [crown], "faces": 14000},
    # On the wheel. The one on top, enthroned.
    "b13_king": {"body": {"old": 0.5, "weight": 0.2}, "hair": "cropped", "pose": {"bend": (-2, 0, 0), "head": (4, 0, 0), "arm_l": ((0.45, -0.8, 0.4), (0.35, 0.35, 0.85)), "arm_r": ((-0.5, -0.7, 0.4), (-0.25, 0.75, 0.6)), "curl_r": 1.0, "curl_l": 0.4,
                 "leg_l": ((0.3, -0.12, 1), (0.05, -1, 0.05)), "leg_r": ((-0.3, -0.12, 1), (-0.05, -1, 0.1)), "foot_l": (0.2, -0.1, 1), "foot_r": (-0.2, -0.1, 1)}, "cloth": {"kind": "cloak", "length": 1.3, "open": 0.35}, "add": [crown, orb, seat], "faces": 8000},
    # Climbing: he faces the rim, and his head is the way it turns.
    "b13_climber": {"body": {"muscle": 0.5}, "hair": True, "stand": False, "pose": {"bend": (6, 0, 6), "head": (-28, 0, 0), "arm_l": ((0.35, 1, 0.35), (-0.05, 0.9, 0.6)), "arm_r": ((-0.4, 0.45, 0.85), (0.05, 0.75, 0.65)), "curl_l": 0.7, "curl_r": 0.7,
                    "leg_l": ((0.25, -0.25, 0.95), (0.05, -1, -0.3)), "leg_r": ((-0.12, -1, 0.05), (-0.03, -0.95, -0.35))}, "cloth": {"kind": "cloak", "length": 1.1, "open": 0.5, "floor": -9, "wind": (0, 0, -3)}, "add": [crown], "faces": 7000},
    # Hanging on by the hands, with the wheel over him.
    "b13_hanging": {"body": {"weight": -0.6, "muscle": 0.4}, "stand": False, "pose": {"bend": (-8, 14, 0), "head": (16, 20, 0), "arm_l": ((0.22, 1, 0.1), (-0.08, 1, 0.1)), "arm_r": ((-0.22, 1, 0.12), (0.08, 1, 0.1)), "curl_l": 0.85, "curl_r": 0.85,
                    "leg_l": ((0.1, -1, 0.25), (0.02, -0.9, -0.5)), "leg_r": ((-0.12, -1, -0.1), (-0.02, -1, -0.25)), "foot_l": (0, -0.9, 0.4), "foot_r": (0, -0.9, 0.4)}, "faces": 5000},
    # Holding a spoke in both arms and legs.
    "b13_clinging": {"body": {"sex": "female", "height": 1.7}, "hair": True, "stand": False, "pose": {"bend": (26, 10, 0), "head": (20, 35, 0), "arm_l": ((0.5, 0.1, 0.85), (-0.85, 0.2, 0.35)), "arm_r": ((-0.5, 0.3, 0.8), (0.85, 0.3, 0.3)),
                     "leg_l": ((0.45, -0.1, 0.9), (-0.45, -0.8, 0.15)), "leg_r": ((-0.45, -0.4, 0.8), (0.4, -0.85, -0.1))}, "cloth": {"kind": "cloak", "length": 1.3, "floor": -9}, "faces": 6000},
}
