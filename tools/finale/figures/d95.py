"""The Empyrean's host: the blessed in their seats, the angels who fly between, and the seraphs of the rings."""
import numpy as np
import trimesh


def _feather(root, way, across, long, wide, bow, steps=6):
    """One feather from its root along `way`, bowed out of its plane, broad with a round tip. Its halves slope from the shaft."""
    way, across = way / np.linalg.norm(way), across / np.linalg.norm(across)
    out = np.cross(way, across)
    points, faces = [], []
    for i in range(steps + 1):
        t = i / steps
        half = wide * min(1.0, 0.45 + 1.6 * t) * np.sqrt(max(1.0 - (max(t - 0.72, 0.0) / 0.285) ** 2, 0.0))
        middle = root + way * long * t + out * bow * np.sin(t * np.pi * 0.75)
        points += [middle - across * half - out * half * 0.22, middle, middle + across * half - out * half * 0.22]
    for i in range(steps):
        for k in (0, 1):
            a, b, c, d = i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3
            faces += [[a, b, c], [a, c, d]]
    return trimesh.Trimesh(points, faces, process=False)


def wings(lift=35.0, sweep=25.0, size=1.0, spread=1.0, pair=0, back_by=0.1, hang=0.22):
    """Two wings from the shoulder blades. `lift` is how high the arm of a wing goes, in degrees, `sweep`
    how far back, `spread` how far the feathers fan out. Four rows of feathers lie over one another like tiles."""
    def add(body):
        parts = []
        back = body.turned["spine01"]
        root = body.at["spine01"] + back @ np.array([0, 0.03 - pair * 0.13, -back_by])
        for side in (-1, 1):
            a, s = np.radians(lift), np.radians(sweep)
            arm = back @ np.array([side * np.cos(a) * np.cos(s), np.sin(a), -np.cos(a) * np.sin(s)])
            down = back @ np.array([side * hang, -1.0, -0.12])
            down = down - arm * (arm @ down) * (0.8 if lift > 60 else 0.0)
            down /= np.linalg.norm(down)
            plane = np.cross(arm, down) * side
            plane /= np.linalg.norm(plane)
            if (back.T @ plane)[2] < 0: # Always the side that is seen from in front.
                plane = -plane
            bone = lambda t: root + arm * 0.64 * size * t + back @ np.array([0, 0.09, 0]) * np.sin(t * np.pi) * size
            for row, (count, long, wide, lay) in enumerate(((13, 1.05, 0.074, 0.0), (13, 0.68, 0.064, 0.022), (12, 0.42, 0.054, 0.042), (11, 0.22, 0.045, 0.058))):
                for i in range(count):
                    t = (i + 0.5) / count
                    turn = np.radians(-8 + (86 * spread) * t ** 1.4) # From hanging to nearly in line with the arm.
                    sideways = arm - down * (arm @ down)
                    way = down * np.cos(turn) + sideways / np.linalg.norm(sideways) * np.sin(turn)
                    reach = long * size * (0.6 + 0.5 * np.sin(np.pi * (0.16 + 0.6 * t)))
                    # Each lies a little over the next one, farther out.
                    parts.append(_feather(bone(t) + plane * (lay - 0.0035 * i) * size, way, np.cross(plane, way), reach, wide * size, 0.045 * size))
            rod = trimesh.creation.capsule(0.64 * size, 0.03 * size, count=(8, 8))
            rod.vertices = np.array([bone(np.clip(z / (0.64 * size), 0, 1)) for z in rod.vertices[:, 2]]) + np.outer(rod.vertices[:, 0] + 0.045 * size, plane) + np.outer(rod.vertices[:, 1], np.cross(arm, plane))
            parts.append(rod)
        return trimesh.util.concatenate(parts)
    return add


def halo(size=0.2):
    """A thin ring behind the head."""
    def add(body):
        ring = trimesh.creation.torus(size, 0.009, major_sections=40, minor_sections=6)
        ring.vertices = ring.vertices @ body.turned["head"].T + body.at["head"] + body.turned["head"] @ np.array([0, 0.09, -0.09])
        return ring
    return add


SIT = {"leg_l": ((0.2, -0.1, 1), (0.03, -1, 0.05)), "leg_r": ((-0.2, -0.1, 1), (-0.03, -1, 0.1)), "foot_l": (0.12, -0.1, 1), "foot_r": (-0.12, -0.1, 1)}
PRAY = {"arm_l": ((0.22, -0.9, 0.5), (-0.78, 0.5, 0.62)), "arm_r": ((-0.22, -0.9, 0.5), (0.78, 0.5, 0.62)), "hand_l": (-0.12, 0.9, 0.4), "hand_r": (0.12, 0.9, 0.4), "curl_l": 0.05, "curl_r": 0.05}
STAND = {"leg_l": ((0.06, -1, 0), (0, -1, -0.1)), "leg_r": ((-0.06, -1, 0.05), (0, -1, -0.2)), "foot_l": (0, -1, 0.2), "foot_r": (0, -1, 0.2)}
ROBE = {"kind": "cloak", "length": 1.42}

FIGURES = {
    # The blessed, each in a white robe. Seen in thousands, and the first row from close by.
    "d95_seat_pray": {"body": {"old": 0.3}, "hair": "short", "face": "calm", "pose": {**SIT, **PRAY, "head": (-14, 0, 0)}, "cloth": ROBE, "faces": 5000},
    "d95_seat_breast": {"body": {"sex": "female", "height": 1.66}, "hair": "long", "face": "calm", "pose": {**SIT, "arm_l": ((0.3, -0.9, 0.35), (-0.85, 0.35, 0.45)), "arm_r": ((-0.3, -0.9, 0.35), (0.85, 0.2, 0.5)), "head": (-16, 10, 6)}, "cloth": ROBE, "faces": 5000},
    "d95_seat_open": {"body": {"old": 0.7}, "hair": "curly", "face": "calm", "pose": {**SIT, "arm_l": ((0.45, -0.85, 0.4), (0.4, 0.15, 0.9)), "arm_r": ((-0.45, -0.85, 0.4), (-0.4, 0.15, 0.9)), "hand_l": (0.4, 0.5, 0.8), "hand_r": (-0.4, 0.5, 0.8), "curl_l": 0.1, "curl_r": 0.1, "bend": (-4, 0, 0), "head": (-24, 0, 0)},
                      "cloth": {**ROBE, "length": 1.36}, "faces": 5000},
    "d95_seat_veil": {"body": {"sex": "female", "height": 1.64}, "pose": {**SIT, **PRAY, "head": (4, -14, 0)}, "cloth": {"kind": "shroud", "length": 1.62, "face": True}, "faces": 5000},
    # A child, for the lowest rows.
    "d95_child": {"body": {"sex": "female", "height": 1.15, "weight": 0.3}, "hair": "curly", "face": "calm", "pose": {**SIT, "arm_l": ((0.5, 0.2, 0.7), (0.1, 0.8, 0.6)), "arm_r": ((-0.4, -0.7, 0.5), (0.2, 0.1, 1)), "head": (-20, 12, 0)}, "cloth": {"kind": "cloak", "length": 0.9}, "faces": 4000},
    # Seraphs for the nine rings. With two wings they fly, with two they cover themselves, and two are raised over the head.
    "d95_seraph_pray": {"body": {"sex": "female", "height": 1.7}, "hair": "long", "face": "calm", "pose": {**PRAY, **STAND, "head": (-6, 0, 0)}, "cloth": {"kind": "cloak", "length": 1.62, "floor": -9},
                        "add": [wings(72, 10, 0.95, 0.42, 0, 0.16), wings(16, 12, 1.0, 0.95, 0, 0.1), wings(-52, 6, 0.86, 0.3, 1, 0.06, 0.1), halo()], "faces": 12000},
    "d95_seraph_arms": {"body": {"height": 1.72}, "hair": "curly", "face": "calm", "pose": {"arm_l": ((0.75, 0.1, 0.65), (0.2, 0.9, 0.45)), "arm_r": ((-0.75, 0.1, 0.65), (-0.2, 0.9, 0.45)), "hand_l": (0.15, 0.95, 0.3), "hand_r": (-0.15, 0.95, 0.3), "curl_l": 0.05, "curl_r": 0.05, "head": (-12, 0, 0), **STAND},
                        "cloth": {"kind": "cloak", "length": 1.62, "floor": -9}, "add": [wings(78, 10, 1.0, 0.36, 0, 0.17), wings(28, 14, 1.02, 0.9, 0, 0.1), wings(-46, 6, 0.86, 0.34, 1, 0.06, 0.1), halo()], "faces": 12000},
    # An angel who flies between the light and the petals, with two wings.
    "d95_angel": {"body": {"sex": "female", "height": 1.7}, "hair": "long", "face": "calm", "pose": {"arm_l": ((0.55, -0.6, 0.6), (0.1, 0.35, 1)), "arm_r": ((-0.5, -0.65, 0.6), (-0.15, 0.2, 1)), "curl_l": 0.15, "curl_r": 0.15, "head": (8, 14, 0), **STAND},
                  "cloth": {"kind": "cloak", "length": 1.62, "floor": -9, "wind": (0.6, 0, -1.6)}, "add": [wings(40, 10, 1.22, 1.0), halo()], "faces": 12000},
    # Our own likeness, in the last vision: somebody stands and looks out.
    "d95_witness": {"body": {"height": 1.74, "weight": -0.1}, "hair": "cropped", "beard": False, "pose": {"arm_l": ((0.16, -1, 0.05), (-0.35, -0.5, 0.8)), "arm_r": ((-0.16, -1, 0.05), (0.35, -0.5, 0.8)), "head": (-4, -12, 0), "bend": (3, 0, 0), **STAND},
                    "cloth": {"kind": "shroud", "length": 1.78, "face": True}, "faces": 14000},
    # Bernard, old, who shows where to look.
    "d95_bernard": {"body": {"old": 0.95}, "hair": "tonsure", "beard": 0.07, "face": "calm", "pose": {"bend": (4, 12, 0), "head": (-12, 18, 0), "arm_l": ((0.6, 0.35, 0.55), (0.25, 0.75, 0.6)), "hand_l": (0.25, 0.75, 0.6), "curl_l": 0.35, "arm_r": ((-0.3, -0.9, 0.3), (0.8, 0.25, 0.5)), "leg_l": ((0.08, -1, 0.06), (0, -1, -0.06)),
                    "leg_r": ((-0.1, -1, 0), (0, -1, -0.1))}, "cloth": {"kind": "cloak", "length": 1.45, "open": 0.15}, "faces": 18000},
}
