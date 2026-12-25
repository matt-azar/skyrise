"""The contemplatives of Saturn, as carved in the walls of its cloister: they pray, read, wait and keep silent."""
import numpy as np
import trimesh

STAND = {"leg_l": ((0.08, -1, 0.02), (0.0, -1, -0.06)), "leg_r": ((-0.1, -1, 0.12), (0, -1, -0.1))}
SEAT = {"leg_l": ((0.22, -0.12, 1), (0.02, -1, 0.02)), "leg_r": ((-0.22, -0.12, 1), (-0.02, -1, 0.1))}
KNEES = {"leg_l": ((0.12, -1, 0.12), (0.04, -0.12, -1)), "leg_r": ((-0.12, -1, 0.12), (-0.04, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}


def _palm(body, side):
    return body.at["wrist." + side] + body.turned["wrist." + side] @ (body.joints[f"finger3-1.{side}-head"] - body.head("wrist." + side) if f"finger3-1.{side}-head" in body.joints else np.array([0, -0.08, 0]))


def book(body):
    """Open on both hands."""
    middle = (_palm(body, "L") + _palm(body, "R")) / 2 + [0, 0.03, 0.0]
    parts = []
    for side in (-1, 1):
        leaf = trimesh.creation.box((0.17, 0.026, 0.25))
        for _ in range(3):
            leaf = leaf.subdivide()
        p = leaf.vertices
        p[:, 0] += side * 0.087
        p[:, 1] += 0.022 * np.sin(np.clip(np.abs(p[:, 0]) / 0.17, 0, 1) * np.pi) + 0.10 * np.abs(p[:, 0])
        a = 0.75
        y, z = p[:, 1] * np.cos(a) - p[:, 2] * -np.sin(a), p[:, 2] * np.cos(a) + p[:, 1] * np.sin(a)
        leaf.vertices = np.column_stack([p[:, 0], y * 1.0, z]) + middle
        parts.append(leaf)
    return trimesh.util.concatenate(parts)


def bench(body):
    z = body.at["root"][2]
    block = trimesh.creation.box((0.72, 0.42, 0.44))
    for _ in range(4):
        block = block.subdivide()
    block.vertices += [0, 0.21, z - 0.04]
    return block


def staff(body):
    """A hermit's crook, held in the right hand."""
    hand = _palm(body, "R")
    foot = np.array([hand[0] - 0.02, 0.0, hand[2] + 0.02])
    path = [foot + (hand - foot) * t for t in np.linspace(0, 1.25, 12)]
    top = path[-1]
    path += [top + np.array([0.10 * (1 - np.cos(a)), 0.10 * np.sin(a) + 0.02 * a, 0.0]) for a in np.linspace(0.3, 4.6, 14)]
    path = np.array(path)
    points, faces, n = [], [], 9
    for i, p in enumerate(path):
        way = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        way /= np.linalg.norm(way)
        a = np.cross(way, [0, 0, 1.0])
        a /= np.linalg.norm(a)
        b = np.cross(way, a)
        r = 0.018 * (1 + 0.12 * np.sin(i * 2.3))
        points += [p + (a * np.cos(q) + b * np.sin(q)) * r for q in np.linspace(0, 2 * np.pi, n, endpoint=False)]
    for i in range(len(path) - 1):
        for k in range(n):
            a, b, c, d = i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k
            faces += [[a, b, c], [a, c, d]]
    made = trimesh.Trimesh(np.array(points), faces, process=False)
    made.fix_normals()
    return made


FIGURES = {
    # A finger on the lips.
    "d93_silent": {"face": "stern", "body": {"old": 0.6, "weight": -0.3, "height": 1.8}, "pose": {**STAND, "arm_r": ((-0.35, -0.85, 0.5), (0.62, 0.78, 0.08)), "hand_r": (0.42, 1, 0.05), "curl_r": 0.55, "arm_l": ((0.24, -1, 0.15), (-0.8, 0.0, 0.7)), "curl_l": 0.5, "head": (6, 0, 0)},
                   "cloth": {"kind": "cloak", "length": 1.44, "fine": 200}, "faces": 11000},
    # On the knees, hands together, and the face turned up to the light.
    "d93_prayer": {"face": "calm", "body": {"old": 0.4, "height": 1.78}, "hair": "tonsure", "pose": {**KNEES, "arm_l": ((0.06, -0.8, 0.6), (-0.8, 0.62, 0.35)), "arm_r": ((-0.06, -0.8, 0.6), (0.8, 0.62, 0.35)), "hand_l": (-0.12, 1, 0.25), "hand_r": (0.12, 1, 0.25), "curl_l": 0.02, "curl_r": 0.02, "bend": (-6, 0, 0), "head": (-30, 0, 0)},
                   "cloth": {"kind": "cloak", "length": 1.3, "fine": 200}, "faces": 11000},
    # With the Rule on his knees.
    "d93_reader": {"face": "calm", "body": {"old": 0.75, "height": 1.78}, "hair": "tonsure", "pose": {**SEAT, "arm_l": ((0.32, -0.85, 0.4), (-0.38, 0.12, 0.9)), "arm_r": ((-0.32, -0.85, 0.4), (0.38, 0.12, 0.9)), "hand_l": (-0.3, 0.2, 0.9), "hand_r": (0.3, 0.2, 0.9), "curl_l": 0.2, "curl_r": 0.2, "bend": (12, 0, 0), "head": (24, 4, 0)},
                   "cloth": {"kind": "cloak", "length": 1.3, "fine": 200}, "add": [bench, book], "faces": 13000},
    # Arms open, looking up: "Lifts me above myself so far, I see".
    "d93_lifted": {"face": "calm", "body": {"old": 0.3, "weight": -0.4, "height": 1.84}, "hair": "tonsure", "pose": {**STAND, "arm_l": ((0.62, -0.62, 0.42), (0.35, 0.62, 0.7)), "arm_r": ((-0.62, -0.62, 0.42), (-0.35, 0.62, 0.7)), "hand_l": (0.3, 0.75, 0.6), "hand_r": (-0.3, 0.75, 0.6), "curl_l": 0.08, "curl_r": 0.08, "bend": (-10, 0, 0), "head": (-34, 0, 0), "mouth": 0.12},
                   "cloth": {"kind": "cloak", "length": 1.5, "fine": 200}, "faces": 12000},
    # Hands crossed on the breast, the eyes cast down.
    "d93_crossed": {"face": "calm", "body": {"sex": "female", "height": 1.7}, "pose": {**STAND, "arm_l": ((0.3, -0.95, 0.25), (-0.85, 0.72, 0.42)), "arm_r": ((-0.3, -0.95, 0.25), (0.85, 0.66, 0.55)), "hand_l": (-0.7, 0.7, 0.1), "hand_r": (0.7, 0.7, 0.1), "curl_l": 0.05, "curl_r": 0.05, "bend": (6, 0, 0), "head": (24, 0, 4)},
                    "cloth": {"kind": "cloak", "length": 1.4, "fine": 200}, "faces": 11000},
    # Down on the ground, the brow on the backs of the hands.
    "d93_bowed": {"face": "sleep", "body": {"old": 0.5, "height": 1.78}, "hair": "tonsure", "pose": {"tilt": (30, 0, 0), "leg_l": ((0.14, -0.72, 0.7), (0.03, -0.1, -1)), "leg_r": ((-0.14, -0.72, 0.7), (-0.03, -0.1, -1)), "foot_l": (0, -0.2, -1), "foot_r": (0, -0.2, -1), "bend": (62, 0, 0), "head": (14, 0, 0),
                  "arm_l": ((0.45, -0.55, 0.75), (-0.62, -0.42, 0.75)), "arm_r": ((-0.45, -0.55, 0.75), (0.62, -0.42, 0.75)), "curl_l": 0.05, "curl_r": 0.05}, "cloth": {"kind": "cloak", "length": 1.25, "fine": 200}, "faces": 10000},
    # An old hermit on his staff, barefoot.
    "d93_hermit": {"face": "calm", "body": {"old": 1.0, "weight": -0.8, "height": 1.8}, "hair": "long", "beard": 0.16, "pose": {**STAND, "arm_r": ((-0.42, -0.75, 0.55), (0.05, 0.35, 0.95)), "hand_r": (0.35, 0.1, 0.9), "curl_r": 0.9, "arm_l": ((0.24, -0.95, 0.3), (-0.8, 0.3, 0.75)), "hand_l": (-0.8, 0.2, 0.6), "curl_l": 0.35, "bend": (20, 0, -4), "head": (-2, -10, 0)},
                   "cloth": {"kind": "cloak", "length": 1.32, "fine": 200}, "add": [staff], "faces": 13000},
    # Seated under a deep hood, hands in the lap. Nothing else.
    "d93_still": {"face": "sleep", "hair": "shorn", "beard": False, "body": {"old": 0.6, "height": 1.78}, "pose": {**SEAT, "arm_l": ((0.26, -0.95, 0.25), (-0.45, -0.32, 0.85)), "arm_r": ((-0.26, -0.95, 0.25), (0.45, -0.28, 0.85)), "curl_l": 0.2, "curl_r": 0.2, "bend": (8, 0, 0), "head": (20, 0, 0)},
                  "cloth": {"kind": "shroud", "length": 1.45, "face": True, "fine": 200}, "add": [bench], "faces": 11000},
}
