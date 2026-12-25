"""The Empyrean's host: the blessed in their seats, the angels who fly between, and the seraphs of the rings."""
import numpy as np
import trimesh


def _feather(root, way, across, long, wide, bow, steps=7):
    """One feather from its root along `way`, bowed out of its plane. Two halves meet at the shaft."""
    way, across = way / np.linalg.norm(way), across / np.linalg.norm(across)
    out = np.cross(way, across)
    points, faces = [], []
    for i in range(steps + 1):
        t = i / steps
        half = wide * (np.sin(np.pi * min(t * 0.62 + 0.18, 1.0)) ** 0.7) * (1.0 if t < 0.999 else 0.12)
        middle = root + way * long * t + out * bow * np.sin(t * np.pi * 0.7)
        points += [middle - across * half, middle + out * 0.012, middle + across * half]
    for i in range(steps):
        for k in (0, 1):
            a, b, c, d = i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3
            faces += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(points, faces, process=False)


def wings(lift=35.0, sweep=25.0, size=1.0, spread=1.0, pair=0):
    """Two wings from the shoulder blades. `lift` is how high the arm of a wing goes, in degrees, `sweep`
    how far back, `spread` how far the feathers fan out."""
    def add(body):
        parts = []
        back = body.turned["spine01"]
        root = body.at["spine01"] + back @ np.array([0, 0.03 - pair * 0.16, -0.1])
        for side in (-1, 1):
            a, s = np.radians(lift), np.radians(sweep)
            arm = back @ np.array([side * np.cos(a) * np.cos(s), np.sin(a), -np.cos(a) * np.sin(s)])
            down = back @ np.array([side * 0.22, -1.0, -0.18])
            plane = np.cross(arm, down)
            plane /= np.linalg.norm(plane)
            bone = lambda t: root + arm * 0.62 * size * t + back @ np.array([0, 0.1, 0]) * np.sin(t * np.pi) * size
            for row, (count, long, wide, lay) in enumerate(((13, 1.05, 0.062, 0.0), (12, 0.62, 0.055, 0.018), (10, 0.33, 0.05, 0.034))):
                for i in range(count):
                    t = (i + 0.5) / count
                    turn = np.radians(-6 + (92 * spread) * t ** 1.5) # From hanging to nearly in line with the arm.
                    way = down / np.linalg.norm(down) * np.cos(turn) + (arm - down * (arm @ down) / (down @ down)) * np.sin(turn)
                    reach = long * size * (0.55 + 0.6 * np.sin(np.pi * (0.18 + 0.55 * t)))
                    parts.append(_feather(bone(t) + plane * (lay + 0.004 * i) * side, way, np.cross(way, plane), reach, wide * size, 0.05 * size * side))
            rod = trimesh.creation.capsule(0.62 * size, 0.02 * size, count=(8, 8))
            rod.vertices = np.array([bone(np.clip(z / (0.62 * size), 0, 1)) for z in rod.vertices[:, 2]]) + np.outer(rod.vertices[:, 0], plane) + np.outer(rod.vertices[:, 1], np.cross(arm, plane))
            parts.append(rod)
        return trimesh.util.concatenate(parts)
    return add


SIT = {"leg_l": ((0.2, -0.1, 1), (0.03, -1, 0.05)), "leg_r": ((-0.2, -0.1, 1), (-0.03, -1, 0.1)), "foot_l": (0.12, -0.1, 1), "foot_r": (-0.12, -0.1, 1)}
PRAY = {"arm_l": ((0.22, -0.9, 0.5), (-0.78, 0.5, 0.62)), "arm_r": ((-0.22, -0.9, 0.5), (0.78, 0.5, 0.62)), "hand_l": (-0.12, 0.9, 0.4), "hand_r": (0.12, 0.9, 0.4), "curl_l": 0.05, "curl_r": 0.05}
ROBE = {"kind": "cloak", "length": 1.42}

FIGURES = {
    # The blessed, each in a white robe. Seen in thousands, and the first row from close by.
    "d95_seat_pray": {"body": {"old": 0.3}, "hair": True, "pose": {**SIT, **PRAY, "head": (-14, 0, 0)}, "cloth": ROBE, "faces": 5000},
    "d95_seat_breast": {"body": {"sex": "female", "height": 1.66}, "hair": True, "pose": {**SIT, "arm_l": ((0.3, -0.9, 0.35), (-0.85, 0.35, 0.45)), "arm_r": ((-0.3, -0.9, 0.35), (0.85, 0.2, 0.5)), "head": (-16, 10, 6)}, "cloth": ROBE, "faces": 5000},
    "d95_seat_open": {"body": {"old": 0.7}, "hair": True, "pose": {**SIT, "arm_l": ((0.45, -0.85, 0.4), (0.4, 0.15, 0.9)), "arm_r": ((-0.45, -0.85, 0.4), (-0.4, 0.15, 0.9)), "hand_l": (0.4, 0.5, 0.8), "hand_r": (-0.4, 0.5, 0.8), "curl_l": 0.1, "curl_r": 0.1, "bend": (-4, 0, 0), "head": (-24, 0, 0)},
                      "cloth": {**ROBE, "length": 1.36}, "faces": 5000},
    "d95_seat_veil": {"body": {"sex": "female", "height": 1.64}, "pose": {**SIT, **PRAY, "head": (4, -14, 0)}, "cloth": {"kind": "shroud", "length": 1.62, "face": True}, "faces": 5000},
    # A child, for the lowest rows.
    "d95_child": {"body": {"sex": "female", "height": 1.15, "weight": 0.3}, "hair": True, "pose": {**SIT, "arm_l": ((0.5, 0.2, 0.7), (0.1, 0.8, 0.6)), "arm_r": ((-0.4, -0.7, 0.5), (0.2, 0.1, 1)), "head": (-20, 12, 0)}, "cloth": {"kind": "cloak", "length": 0.9}, "faces": 4000},
    # Seraphs, seen from in front, for the nine rings.
    "d95_seraph_pray": {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {**PRAY, "leg_l": ((0.06, -1, 0), (0, -1, -0.1)), "leg_r": ((-0.06, -1, 0.05), (0, -1, -0.2)), "foot_l": (0, -1, 0.2), "foot_r": (0, -1, 0.2)},
                        "cloth": {"kind": "cloak", "length": 1.62, "floor": -9}, "add": [wings(48, 12, 1.05, 1.0), wings(-8, 14, 0.8, 0.45, 1)], "faces": 9000},
    "d95_seraph_arms": {"body": {"height": 1.72}, "hair": True, "pose": {"arm_l": ((0.7, 0.45, 0.4), (0.35, 0.95, 0.3)), "arm_r": ((-0.7, 0.45, 0.4), (-0.35, 0.95, 0.3)), "curl_l": 0.05, "curl_r": 0.05, "head": (-10, 0, 0), "leg_l": ((0.06, -1, 0), (0, -1, -0.1)),
                        "leg_r": ((-0.06, -1, 0.05), (0, -1, -0.2)), "foot_l": (0, -1, 0.2), "foot_r": (0, -1, 0.2)}, "cloth": {"kind": "cloak", "length": 1.62, "floor": -9}, "add": [wings(34, 16, 1.1, 1.05)], "faces": 9000},
    # In flight, from the light down to a petal, seen a little from the side.
    "d95_angel": {"body": {"sex": "female", "height": 1.7}, "hair": True, "stand": False, "pose": {"tilt": (58, 0, 0), "bend": (-16, 0, 0), "head": (-28, 0, 0), "arm_l": ((0.3, 0.25, 1), (-0.1, 0.1, 1)), "arm_r": ((-0.35, -0.1, 1), (0.1, 0.2, 1)), "leg_l": ((0.08, -0.35, -1), (0.02, 0.02, -1)),
                  "leg_r": ((-0.08, -0.5, -1), (0, 0.2, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, "cloth": {"kind": "cloak", "length": 1.6, "wind": (0, 6.5, -8), "floor": -9}, "add": [wings(40, -8, 1.15, 0.95)], "faces": 9000},
    # Bernard, old, who shows where to look.
    "d95_bernard": {"body": {"old": 0.95}, "hair": "tonsure", "pose": {"bend": (4, 12, 0), "head": (-12, 18, 0), "arm_l": ((0.6, 0.35, 0.55), (0.25, 0.75, 0.6)), "hand_l": (0.25, 0.75, 0.6), "curl_l": 0.35, "arm_r": ((-0.3, -0.9, 0.3), (0.8, 0.25, 0.5)), "leg_l": ((0.08, -1, 0.06), (0, -1, -0.06)),
                    "leg_r": ((-0.1, -1, 0), (0, -1, -0.1))}, "cloth": {"kind": "cloak", "length": 1.45, "open": 0.15}, "faces": 14000},
}
