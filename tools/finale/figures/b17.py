"""Malebolge: those who are driven, buried, turned about, boiled and weighed down, and those who watch them."""
import numpy as np
import trimesh

from body import Body, triangles


def _placed(body, bone, points):
    """Points given on the standing body, moved along with one of its bones."""
    return body.at[bone] + (np.array(points, float) - body.head(bone)) @ body.turned[bone].T


def bar(path, radii, sides=8):
    """A bar along a path, round and closed at both ends."""
    path = np.array(path, float)
    radii = np.broadcast_to(np.array(radii, float), len(path))
    along = np.gradient(path, axis=0)
    along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
    side = np.cross(along[0], [0.31, 0.9, 0.17])
    points, faces = [], []
    for p, way, r in zip(path, along, radii):
        side = side - way * (side @ way)
        side /= np.linalg.norm(side)
        other = np.cross(way, side)
        for k in range(sides):
            a = 2 * np.pi * k / sides
            points.append(p + (side * np.cos(a) + other * np.sin(a)) * r)
    for i in range(len(path) - 1):
        for k in range(sides):
            a, b, c, d = i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k
            faces += [[a, b, c], [a, c, d]]
    for i, middle in ((0, path[0]), (len(path) - 1, path[-1])):
        points.append(middle)
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append([len(points) - 1, b, a] if i == 0 else [len(points) - 1, a, b])
    return trimesh.Trimesh(points, faces, process=False)


def curve(*points, steps=24):
    """A smooth path through some points."""
    from scipy.interpolate import CubicSpline
    points = np.array(points, float)
    t = np.linspace(0, 1, len(points))
    return CubicSpline(t, points)(np.linspace(0, 1, steps))


def horns(body):
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    parts = []
    for side in (-1, 1):
        path = curve((side * 0.055, top - 0.055, 0.035), (side * 0.115, top + 0.03, 0.06), (side * 0.15, top + 0.13, 0.02), (side * 0.115, top + 0.24, -0.02), steps=16)
        radii = np.linspace(0.03, 0.003, 16) * (1 + 0.12 * np.sin(np.arange(16) * 2.2))
        parts.append(bar(_placed(body, "head", path), radii))
    return trimesh.util.concatenate(parts)


def tail(body):
    root = body.at["root"]
    back = body.turned["root"] @ np.array([0, 0, -1.0])
    path = curve(root + back * 0.08 - [0, 0.03, 0], root + back * 0.32 - [0, 0.2, 0], root + back * 0.5 - [0.12, 0.55, 0], root + back * 0.75 - [0.05, 0.62, 0], root + back * 0.95 + [0.1, -0.35, 0], steps=26)
    radii = np.linspace(0.04, 0.012, 26)
    radii[-5:] = (0.02, 0.04, 0.03, 0.015, 0.002)
    return bar(path, radii)


def _wing(shoulder, wrist, tips, foot, sag):
    """A bat's wing: skin between long fingers, hollow between them and torn at the edge."""
    parts = [bar(curve(shoulder, (shoulder + wrist) / 2 + [0, 0.12, 0], wrist, steps=10), np.linspace(0.045, 0.03, 10))]
    for tip in tips:
        parts.append(bar(curve(wrist, (wrist + tip) / 2 + (wrist - foot) * 0.06, tip, steps=12), np.linspace(0.024, 0.006, 12), 6))
    parts.append(bar([wrist, wrist + (wrist - foot) * 0.09, wrist + (wrist - foot) * 0.16], [0.022, 0.014, 0.002], 6))
    rays = [(wrist, t) for t in tips] + [(shoulder, foot)]
    for (a0, a1), (b0, b1) in zip(rays[:-1], rays[1:]):
        across, along = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, 1, 11), indexing="ij")
        bow = np.sin(np.pi * across)
        reach = along * (1 - 0.24 * bow - 0.05 * np.sin(across * 25 + a1[0] * 9) * bow)
        def ray(p0, p1):
            middle = (p0 + p1) / 2 + ((wrist - foot) * 0.06 if p0 is wrist else 0)
            t = reach[..., None]
            return p0 * (1 - t) ** 2 + (2 * middle - (p0 + p1) / 2) * 2 * t * (1 - t) + p1 * t ** 2
        p = ray(a0, a1) * (1 - across[..., None]) + ray(b0, b1) * across[..., None]
        p = p + np.array(sag) * (bow * np.sqrt(along))[..., None]
        ids = np.arange(99).reshape(9, 11)
        quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
        parts.append(trimesh.Trimesh(p.reshape(-1, 3), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]), process=False))
    return trimesh.util.concatenate(parts)


def _wings(spread, lift, back):
    def made(body):
        parts = []
        turned = body.turned["spine02"]
        for side in (-1, 1):
            at = lambda x, y, z: body.at["spine02"] + turned @ np.array([side * x, y, z], float)
            tips = [at(0.7 + 1.5 * spread, 0.9 * lift + 0.55, -0.35 - back), at(0.75 + 1.55 * spread, 0.1 * lift, -0.45 - back), at(0.55 + 1.15 * spread, -0.65, -0.5 - back * 0.8), at(0.35 + 0.6 * spread, -0.95, -0.42 - back * 0.4)]
            parts.append(_wing(at(0.1, 0.12, -0.1), at(0.3 + 0.55 * spread, 0.45 + 0.55 * lift, -0.3 - back * 0.5), tips, at(0.1, -0.4, -0.14), turned @ np.array([0, 0, -0.16])))
        return trimesh.util.concatenate(parts)
    return made


def _grip(body, side="R"):
    wrist = body.at["wrist." + side]
    return wrist + body.turned["wrist." + side] @ np.array([0.0, -0.085, 0.02]) if False else (wrist * 0.35 + body.at["finger3-1." + side] * 0.65)


def scourge(body):
    """A short handle with three thongs, swung back."""
    hand = _grip(body)
    parts = [bar([hand + [0.0, -0.1, 0.08], hand, hand + [-0.02, 0.14, -0.14]], 0.02)]
    start = hand + [-0.02, 0.14, -0.14]
    for k, off in enumerate((-0.14, 0.02, 0.17)):
        parts.append(bar(curve(start, start + [off * 0.5, 0.26, -0.25], start + [off * 1.3, 0.2, -0.62], start + [off * 2.1, -0.18 - 0.07 * k, -0.92], start + [off * 2.6, -0.42 + 0.1 * k, -0.86], steps=20), np.linspace(0.013, 0.006, 20), 5))
    return trimesh.util.concatenate(parts)


def _gaff(way, up=0.95, down=1.15):
    def made(body):
        """A long pole with an iron hook."""
        hand = _grip(body)
        w = np.array(way, float) / np.linalg.norm(way)
        side = np.cross(w, [0.2, 0.3, 1])
        side /= np.linalg.norm(side)
        end = hand + w * down
        pole = bar([hand - w * up, hand, end], [0.017, 0.02, 0.018], 7)
        hook = bar(curve(end - w * 0.04, end + w * 0.16, end + w * 0.24 + side * 0.09, end + w * 0.14 + side * 0.17, end + w * 0.03 + side * 0.15, steps=16), np.linspace(0.018, 0.004, 16), 6)
        spike = bar([end, end + w * 0.3], [0.016, 0.002], 6)
        return trimesh.util.concatenate([pole, hook, spike])
    return made


def _coils(center, up, r, turns, thick, seed):
    t = np.linspace(0, 1, int(26 * turns))
    a = t * turns * 2 * np.pi + seed
    side = np.cross(up, [0.1, 0.2, 1.0])
    side /= np.linalg.norm(side)
    other = np.cross(up, side)
    return center + side[None] * (np.cos(a) * r[0])[:, None] + other[None] * (np.sin(a) * r[1])[:, None] + up[None] * ((t - 0.5) * thick)[:, None]


def bound(body):
    """A serpent that ties the hands behind and lies round the loins, its head in front."""
    hands = (body.at["wrist.L"] + body.at["wrist.R"]) / 2
    root, chest = body.at["root"], body.at["spine02"]
    up = (chest - root) / np.linalg.norm(chest - root)
    first = _coils(hands, up, (0.1, 0.075), 2.3, 0.14, 0.5)
    around = _coils(root + up * 0.1 + body.turned["spine02"] @ np.array([0, 0, 0.0]), up, (0.215, 0.175), 1.7, 0.2, 2.4)
    head = around[-1] + body.turned["spine02"] @ np.array([0.05, 0.18, 0.16])
    path = curve(*np.concatenate([first[::9], around[::7], [around[-1] + [0, 0.05, 0.05], head, head + [0.03, 0.05, 0.12]]]), steps=130)
    radii = 0.034 * np.clip(np.linspace(0.15, 6, 130), 0, 1)
    radii[-9:] = np.array([0.026, 0.024, 0.024, 0.03, 0.042, 0.045, 0.036, 0.022, 0.008])
    return bar(path, radii, 7)


def swallowed(body):
    """A serpent with feet clasps one from in front and holds his face."""
    root, chest, neck = body.at["root"], body.at["spine02"], body.at["neck01"]
    up = (neck - root) / np.linalg.norm(neck - root)
    path = curve(root + [0.45, -0.5, -0.7], root + [0.3, -0.3, -0.35], *_coils((root + chest) / 2, up, (0.26, 0.21), 2.2, 0.55, 1.0)[::6], neck + [0.16, 0.02, 0.14], neck + [0.1, 0.16, 0.2], neck + [0.0, 0.17, 0.15], steps=110)
    radii = 0.055 * np.clip(np.linspace(0.05, 5, 110), 0, 1)
    radii[-7:] = (0.05, 0.055, 0.07, 0.072, 0.06, 0.04, 0.012)
    return bar(path, radii, 8)


def lantern(body):
    """His own head, held by the hair."""
    other = Body(sex="male", old=0.4, weight=-0.2)
    skin = trimesh.Trimesh(other.pose({"head": (0, 0, 0)}), np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")]), process=False)
    neck = other.at["neck01"][1] + 0.055
    skin.update_faces(skin.vertices[skin.faces][:, :, 1].min(1) > neck)
    skin.remove_unreferenced_vertices()
    top = skin.vertices[skin.vertices[:, 1].argmax()].copy()
    hand = _grip(body, "L")
    a = np.radians(-12)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    skin.vertices = (skin.vertices - top) @ turn.T + hand - [0, 0.15, 0]
    locks = [bar(curve(hand + [0, -0.02, 0], hand + [x * 0.6, -0.09, z], hand + [x, -0.17, z * 1.6], hand + [x * 1.25, -0.24, z * 1.9], steps=9), np.linspace(0.02, 0.014, 9), 6)
             for x, z in ((0.0, 0.03), (0.045, 0.0), (-0.045, 0.0), (0.03, -0.04), (-0.03, -0.04), (0.06, -0.03), (-0.06, -0.03), (0, -0.05))]
    return trimesh.util.concatenate([skin] + locks)


def stakes(body):
    """Three stakes, through the hands and the feet."""
    parts = []
    for at in (_grip(body, "L"), _grip(body, "R"), (body.at["foot.L"] + body.at["foot.R"]) / 2 + [0, 0.02, 0.06]):
        parts.append(bar([at - [0.02, 0.34, 0], at + [0.02, 0.26, 0.03]], [0.026, 0.034], 5))
    return trimesh.util.concatenate(parts)


def cowl(body):
    """A hood that comes down low before the eyes."""
    top = body.rest[:, 1][body.rest[:, 1] < body.height + 0.001].max()
    a, t = np.meshgrid(np.linspace(-0.62, np.pi + 0.62, 40), np.linspace(-0.5, 1, 24), indexing="ij")
    shut, t = np.sqrt(np.clip(1 - (np.minimum(t, 0) / 0.5) ** 2, 0, 1)), np.where(t < 0, t * 0.55, t) # Closed behind.
    wide, tall = 0.108 + 0.022 * t + 0.006 * np.sin(a * 9), 0.150 - 0.012 * t + 0.006 * np.sin(a * 7 + 1)
    x, y = np.cos(a) * wide * shut, np.sin(a) * tall * shut
    y = np.where(y < 0, y * 1.9, y) - 0.055 * np.maximum(t, 0) ** 2 * np.clip(np.sin(a), 0, 1)
    z = -0.10 + 0.335 * t - 0.10 * np.maximum(t, 0) * np.clip(-np.sin(a) + 0.2, 0, 1)
    p = np.stack([x, top - 0.128 + y, z + 0.02], -1)
    ids = np.arange(p.shape[0] * p.shape[1]).reshape(p.shape[:2])
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    return trimesh.Trimesh(_placed(body, "head", p.reshape(-1, 3)), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]), process=False)


def tresses(body):
    """Long hair that falls from a head turned back."""
    parts = []
    dice = np.random.default_rng(5)
    head = body.at["head"]
    turned = body.turned["head"]
    for i in range(26):
        a = dice.uniform(-2.5, 2.5)
        root = head + turned @ np.array([0.085 * np.sin(a), 0.10 + 0.05 * np.cos(a), -0.02 - 0.07 * np.cos(a * 0.5)])
        out = (root - head) * [1, 0, 1]
        out = out / max(np.linalg.norm(out), 1e-6)
        way = out * 0.10 + [dice.uniform(-0.03, 0.03), 0, dice.uniform(-0.03, 0.03)]
        long = dice.uniform(0.45, 0.75)
        parts.append(bar(curve(root, root + way * 0.8 + [0, -0.10, 0], root + way * 1.3 + [0, -long * 0.55, 0], root + way * 1.1 + [dice.uniform(-0.05, 0.05), -long, 0], steps=12), np.linspace(0.022, 0.005, 12), 5))
    return trimesh.util.concatenate(parts)


def staff(body):
    hand = _grip(body)
    return bar(curve(hand + [0.02, 0.55, 0.05], hand + [0, 0.2, 0.0], hand, hand + [0.0, -1.0, 0.1], steps=14), np.linspace(0.024, 0.016, 14), 7)


STEP = {"leg_l": ((0.08, -0.75, 0.65), (0.02, -0.95, -0.25)), "leg_r": ((-0.1, -0.95, -0.3), (-0.03, -0.75, -0.65)), "foot_l": (0.1, -0.15, 1), "foot_r": (-0.1, -0.75, 0.65)}

FIGURES = {
    # Under the whip. They run with their knees high, and guard their backs.
    "b17_driven_a": {"body": {"weight": -0.3, "muscle": 0.4}, "pose": {"tilt": (16, 0, 0), "bend": (-16, 14, 0), "head": (-26, 20, 0), "arm_l": ((0.7, 0.1, -0.6), (0.2, 0.75, -0.6)), "arm_r": ((-0.5, 0.8, 0.3), (0.35, 0.75, -0.5)), "mouth": 0.9,
                     "leg_l": ((0.12, -0.25, 1), (0.02, -0.95, -0.35)), "leg_r": ((-0.1, -1, -0.35), (-0.03, -0.7, -0.75)), "foot_l": (0.1, -0.5, 0.9), "foot_r": (-0.1, -0.85, 0.5)}, "faces": 1800},
    "b17_driven_b": {"body": {"sex": "female", "weight": 0.1}, "hair": True, "pose": {"tilt": (20, 0, 0), "bend": (14, -10, 0), "head": (6, 45, 0), "arm_l": ((0.5, 0.65, 0.6), (-0.6, 0.6, 0.1)), "arm_r": ((-0.6, 0.4, 0.6), (0.55, 0.7, -0.1)),
                     "leg_l": ((0.1, -0.9, -0.5), (0.02, -0.55, -0.9)), "leg_r": ((-0.1, -0.6, 0.8), (-0.03, -0.95, -0.15)), "foot_l": (0.1, -0.85, 0.5), "foot_r": (-0.1, -0.2, 1)}, "faces": 2000},
    "b17_driven_c": {"body": {"old": 0.6, "weight": 0.5}, "pose": {"tilt": (26, 0, 6), "bend": (6, 0, 0), "head": (-18, -35, 0), "arm_l": ((0.45, -0.7, 0.6), (0.1, -0.1, 1)), "arm_r": ((-0.6, -0.4, -0.7), (0.4, 0.4, -0.7)), "mouth": 0.6, **STEP}, "faces": 1800},
    # The horned one with the scourge.
    "b17_demon_whip": {"body": {"muscle": 1.0, "height": 1.98, "weight": 0.1}, "pose": {"tilt": (8, 18, 0), "bend": (-8, 24, 0), "head": (14, 20, 0), "arm_l": ((0.75, -0.2, 0.75), (0.2, 0.15, 1)), "arm_r": ((-0.75, 0.6, -0.35), (-0.1, 1, -0.2)), "curl_r": 1.0, "curl_l": 0.45, "mouth": 0.7,
                       "leg_l": ((0.25, -0.8, 0.6), (0.05, -0.95, -0.3)), "leg_r": ((-0.25, -0.9, -0.4), (-0.08, -0.85, -0.5)), "foot_l": (0.2, -0.1, 1), "foot_r": (-0.3, -0.5, 0.8)}, "add": [horns, tail, scourge], "faces": 7000},
    # Sunk in filth. One beats his own head.
    "b17_mired_a": {"body": {"weight": 0.6, "old": 0.4}, "pose": {"bend": (18, 10, 0), "head": (12, -10, 0), "arm_l": ((0.6, 0.35, 0.7), (-0.55, 0.75, -0.15)), "arm_r": ((-0.6, 0.5, 0.6), (0.6, 0.65, -0.2)), "curl_l": 0.8, "curl_r": 0.1, "mouth": 0.8}, "cut": {"above": 0.86}, "sink": 0.9, "faces": 1400},
    "b17_mired_b": {"body": {"sex": "female", "old": 0.2}, "hair": True, "pose": {"bend": (34, -20, 8), "head": (-30, 25, 0), "arm_l": ((0.7, -0.6, 0.6), (0.1, -0.45, 0.9)), "arm_r": ((-0.6, 0.1, 0.8), (0.75, 0.3, 0.3)), "mouth": 0.5}, "cut": {"above": 0.86}, "sink": 0.9, "faces": 1400},
    # Head down in the rock. Only the legs are out, up to the calf and a little more.
    "b17_buried_a": {"body": {"muscle": 0.5}, "pose": {"tilt": (180, 0, 0), "leg_l": ((0.12, 1, 0.1), (0.1, 0.8, -0.5)), "leg_r": ((-0.12, 1, -0.1), (-0.05, 0.95, 0.3)), "foot_l": (0.1, 0.45, 0.9), "foot_r": (-0.2, 0.8, 0.6), "arm_l": ((0.1, -1, 0), (0, -1, 0)), "arm_r": ((-0.1, -1, 0), (0, -1, 0))}, "cut": {"above": 1.32}, "sink": 1.36, "faces": 1100},
    "b17_buried_b": {"body": {"old": 0.5, "weight": -0.4}, "pose": {"tilt": (180, 0, 0), "leg_l": ((0.2, 0.9, 0.3), (0.35, 0.9, -0.1)), "leg_r": ((-0.12, 1, 0.1), (-0.3, 0.55, 0.75)), "foot_l": (0.35, 0.9, 0.3), "foot_r": (-0.3, 0.1, 1), "arm_l": ((0.1, -1, 0), (0, -1, 0)), "arm_r": ((-0.1, -1, 0), (0, -1, 0))}, "cut": {"above": 1.32}, "sink": 1.36, "faces": 1100},
    # The face is over the back. They walk one way and weep toward the other.
    "b17_turned_a": {"body": {"old": 0.8, "weight": -0.2}, "hair": True, "pose": {"bend": (10, 0, 0), "head": (-24, 165, 0), "arm_l": ((0.45, -0.85, 0.35), (-0.4, -0.3, 0.85)), "arm_r": ((-0.4, -0.9, 0.2), (0.35, -0.5, 0.8)), **STEP}, "cloth": {"kind": "cloak", "length": 1.32}, "faces": 6000},
    "b17_turned_b": {"body": {"sex": "female", "old": 0.4}, "hair": True, "pose": {"bend": (4, 0, 0), "head": (-20, -160, 0), "arm_l": ((0.35, -0.9, -0.3), (0.05, -0.75, -0.65)), "arm_r": ((-0.4, -0.85, -0.3), (-0.05, -0.8, -0.55)), "leg_l": ((0.08, -0.95, 0.3), (0.02, -1, -0.1)), "leg_r": ((-0.08, -1, -0.2), (-0.02, -0.9, -0.4)), "foot_r": (0, -0.6, 0.8)}, "faces": 2600},
    "b17_turned_c": {"body": {"old": 1.0, "weight": -0.7}, "pose": {"tilt": (6, 0, 0), "bend": (16, 0, 0), "head": (-28, 170, 0), "arm_l": ((0.6, -0.7, 0.4), (0.5, -0.3, 0.8)), "arm_r": ((-0.55, -0.7, 0.45), (-0.4, -0.35, 0.85)), **STEP}, "faces": 2600},
    # Manto with her tresses loosened over her, an augur who asks the sky, and one who leans and weeps.
    "b17_turned_d": {"body": {"sex": "female", "old": 0.5, "weight": 0.2}, "hair": True, "pose": {"tilt": (4, 0, 0), "bend": (8, 6, 0), "head": (-26, 168, 0), "arm_l": ((0.35, -0.7, -0.55), (-0.5, 0.1, -0.75)), "arm_r": ((-0.4, -0.65, -0.6), (0.5, 0.35, -0.7)), **STEP}, "add": [tresses], "cloth": {"kind": "cloak", "length": 1.2}, "faces": 6500},
    "b17_turned_e": {"body": {"old": 0.7, "muscle": 0.3}, "hair": True, "pose": {"bend": (-10, 0, 0), "head": (-38, 172, 0), "arm_l": ((0.55, 0.75, -0.3), (0.1, 0.95, -0.3)), "arm_r": ((-0.5, 0.6, -0.55), (-0.2, 0.9, -0.35)), "mouth": 0.8, "leg_l": ((0.1, -0.95, 0.3), (0.02, -1, -0.15)), "leg_r": ((-0.1, -0.95, -0.35), (-0.03, -0.9, -0.45)), "foot_r": (0, -0.6, 0.8)}, "faces": 3200},
    "b17_turned_f": {"body": {"old": 0.9, "weight": -0.4}, "hair": True, "pose": {"tilt": (14, 0, 0), "bend": (30, 0, 0), "head": (-34, 160, 0), "arm_l": ((0.4, -0.35, -0.85), (-0.55, 0.65, -0.35)), "arm_r": ((-0.3, -0.9, 0.35), (0.1, -0.7, 0.7)), "curl_r": 0.9, **STEP}, "add": [staff], "faces": 3400},
    # Over the pitch: one comes down on his wings, one waits on a rock, one hauls.
    "b17_wing_dive": {"body": {"muscle": 1.0, "height": 1.95, "weight": -0.2}, "stand": False, "pose": {"tilt": (68, 0, 0), "bend": (-20, 0, 0), "head": (-34, 12, 0), "arm_l": ((0.55, -0.45, 0.8), (-0.25, -0.75, 0.75)), "arm_r": ((-0.45, -0.6, 0.6), (0.05, -0.8, 0.6)), "curl_l": 0.9, "curl_r": 1.0, "mouth": 1.0,
                      "leg_l": ((0.2, 0.05, -1), (0.05, 0.45, -1)), "leg_r": ((-0.15, -0.4, -1), (-0.03, 0.2, -1)), "foot_l": (0, 0.2, -1), "foot_r": (0, 0, -1)}, "add": [horns, tail, _wings(1.0, 0.9, 0.1), _gaff((0.12, -0.75, 0.75))], "faces": 8000},
    "b17_wing_wait": {"body": {"muscle": 0.9, "height": 1.9, "weight": -0.4}, "pose": {"tilt": (30, 0, 0), "bend": (16, 0, 0), "head": (-30, 25, 0), "arm_l": ((0.55, -0.65, 0.65), (-0.1, -0.7, 0.5)), "arm_r": ((-0.55, -0.35, 0.8), (-0.05, 0.35, 0.8)), "curl_r": 1.0, "mouth": 0.6,
                      "leg_l": ((0.5, 0.1, 0.9), (0.05, -1, -0.35)), "leg_r": ((-0.5, 0.05, 0.9), (-0.05, -1, -0.35))}, "add": [horns, tail, _wings(0.45, 1.1, 0.25), _gaff((0.1, 0.9, 0.3), 1.2, 1.0)], "faces": 8000},
    "b17_wing_haul": {"body": {"muscle": 1.0, "height": 2.0, "weight": 0.2}, "pose": {"tilt": (14, 0, 0), "bend": (12, 16, 0), "head": (16, -14, 0), "arm_l": ((0.45, -0.75, 0.6), (-0.45, -0.35, 0.9)), "arm_r": ((-0.55, -0.6, 0.5), (0.1, -0.45, 0.9)), "curl_l": 1.0, "curl_r": 1.0, "mouth": 0.9,
                      "leg_l": ((0.25, -0.7, 0.75), (0.05, -0.95, -0.25)), "leg_r": ((-0.25, -0.85, -0.45), (-0.08, -0.85, -0.5)), "foot_r": (-0.3, -0.4, 0.9)}, "add": [horns, tail, _wings(0.75, 1.0, 0.2), _gaff((0.12, -0.75, 0.75), 0.7, 1.5)], "faces": 8000},
    # In the pitch. A muzzle and hands, an arched back, one drawn out by the hair.
    "b17_boiled_a": {"body": {"weight": -0.3}, "pose": {"bend": (10, 0, 0), "head": (-34, 20, 0), "arm_l": ((0.55, 0.75, 0.5), (0.1, 0.9, 0.5)), "arm_r": ((-0.7, 0.1, 0.8), (-0.2, -0.1, 1)), "mouth": 1.0, "curl_l": 0.5}, "cut": {"above": 1.22}, "sink": 1.26, "faces": 1300},
    "b17_boiled_b": {"body": {"muscle": 0.4}, "pose": {"tilt": (88, 0, 0), "bend": (62, 0, 0), "head": (30, 0, 0), "arm_l": ((0.5, -0.8, 0.3), (0.1, -1, 0)), "arm_r": ((-0.5, -0.8, 0.3), (-0.1, -1, 0)), "leg_l": ((0.1, -0.8, -0.6), (0, -1, -0.2)), "leg_r": ((-0.1, -0.8, -0.6), (0, -1, -0.2))}, "cut": {"above": 0.74}, "sink": 0.77, "faces": 1100},
    "b17_boiled_c": {"body": {"sex": "female", "weight": -0.2}, "hair": True, "pose": {"bend": (-14, 16, 0), "head": (-40, 0, 14), "arm_l": ((0.6, 0.85, 0.1), (-0.3, 1, 0.1)), "arm_r": ((-0.5, 0.9, 0.3), (0.2, 1, 0.2)), "mouth": 1.0}, "cut": {"above": 0.98}, "sink": 1.02, "faces": 1500},
    # Monks of Cologne, with the hoods low before their eyes.
    "b17_monk_a": {"hair": False, "body": {"weight": 0.9, "old": 0.7, "height": 1.8}, "pose": {"tilt": (6, 0, 0), "bend": (18, 0, 0), "head": (12, 0, 0), "arm_l": ((0.3, -0.95, 0.35), (-0.65, -0.2, 0.8)), "arm_r": ((-0.3, -0.95, 0.35), (0.65, -0.15, 0.8)),
                   "leg_l": ((0.1, -0.95, 0.35), (0.02, -1, -0.1)), "leg_r": ((-0.12, -1, -0.15), (-0.03, -0.9, -0.4))}, "cloth": {"kind": "shroud", "length": 1.7, "face": True, "folds": 13}, "add": [cowl], "faces": 7000},
    "b17_monk_b": {"hair": False, "body": {"weight": 1.0, "old": 0.9, "height": 1.74}, "pose": {"tilt": (8, 0, 3), "bend": (14, 10, 5), "head": (10, 24, 0), "arm_l": ((0.5, -0.8, 0.5), (-0.3, 0.1, 0.95)), "arm_r": ((-0.35, -0.9, 0.3), (0.55, -0.3, 0.8)),
                   "leg_l": ((0.1, -1, -0.1), (0.02, -0.9, -0.4)), "leg_r": ((-0.12, -0.95, 0.35), (-0.03, -1, -0.1))}, "cloth": {"kind": "shroud", "length": 1.66, "face": True, "folds": 11}, "add": [cowl], "faces": 7000},
    # Caiaphas, on his back across the way.
    "b17_staked": {"body": {"old": 0.8, "muscle": 0.3, "weight": 0.1}, "hair": True, "pose": {"tilt": (-90, 0, 0), "bend": (-2, 6, 0), "head": (10, 38, 0), "arm_l": ((1, -0.09, 0.35), (1, -0.10, 0.45)), "arm_r": ((-1, -0.08, 0.4), (-1, -0.12, 0.35)), "hand_l": (1, 0.02, 0.3), "hand_r": (-1, 0.02, 0.3), "curl_l": 0.6, "curl_r": 0.6, "mouth": 0.7,
                   "leg_l": ((0.14, 0.14, 1), (-0.1, -0.28, 1)), "leg_r": ((-0.1, -0.05, 1), (0.05, -0.07, 1)), "foot_l": (0, 0.8, 0.6), "foot_r": (0, 0.8, 0.6)}, "add": [stakes], "faces": 12000},
    # Among the serpents.
    "b17_thief_a": {"body": {"muscle": 0.4, "weight": -0.2}, "pose": {"tilt": (14, 0, 0), "bend": (-12, 12, 0), "head": (-14, 40, 0), "arm_l": ((0.35, -0.7, -0.6), (-0.65, -0.35, -0.45)), "arm_r": ((-0.35, -0.7, -0.6), (0.65, -0.35, -0.45)), "mouth": 0.9, "curl_l": 0.7, "curl_r": 0.7,
                    "leg_l": ((0.12, -0.3, 1), (0.02, -0.95, -0.3)), "leg_r": ((-0.1, -0.95, -0.4), (-0.03, -0.7, -0.75)), "foot_l": (0.1, -0.4, 0.9), "foot_r": (-0.1, -0.85, 0.5)}, "add": [bound], "faces": 3200},
    "b17_thief_b": {"body": {"weight": -0.4, "old": 0.3}, "pose": {"tilt": (-24, 0, 14), "bend": (-14, 20, 0), "head": (-30, -30, 0), "arm_l": ((0.7, -0.2, 0.6), (-0.4, 0.5, 0.75)), "arm_r": ((-0.75, 0.45, 0.3), (-0.5, 0.85, 0.2)), "mouth": 1.0,
                    "leg_l": ((0.3, -0.35, 0.9), (0.05, -0.9, -0.4)), "leg_r": ((-0.3, -0.75, 0.55), (-0.1, -0.5, -0.85)), "foot_r": (0, -0.6, -0.8)}, "add": [swallowed], "faces": 3600},
    # Bertran, who carries his head like a lantern.
    "b17_lantern": {"hair": False, "beard": False, "body": {"muscle": 0.5}, "pose": {"bend": (-4, 0, 0), "head": (0, 0, 0), "arm_l": ((0.3, -0.32, 1), (-0.05, 0.02, 1)), "arm_r": ((-0.5, -0.9, 0.1), (-0.25, -0.9, 0.35)), "curl_l": 1.0, **STEP}, "cut": {"below": 1.49}, "add": [lantern], "faces": 11000},
    # "Two sitting leaned against each other, as leans in heating platter against platter."
    "b17_leaning": {"body": {"weight": -0.5, "old": 0.4}, "hair": True, "pose": {"tilt": (-20, 0, 0), "bend": (12, 8, 0), "head": (-14, 20, 0), "arm_l": ((0.35, -0.6, 0.75), (-0.75, 0.35, 0.45)), "arm_r": ((-0.4, -0.65, 0.65), (0.55, -0.2, 0.8)), "curl_l": 0.7, "curl_r": 0.7,
                    "leg_l": ((0.22, 0.45, 0.9), (0.05, -0.8, 0.45)), "leg_r": ((-0.25, 0.1, 1), (-0.05, -0.35, 0.9)), "mouth": 0.4}, "faces": 6000},
    # The giants in the well, seen to the navel. They are made nine times this size.
    "b17_giant_a": {"body": {"muscle": 1.0, "weight": 0.4, "old": 0.4}, "hair": True, "pose": {"bend": (14, 0, 0), "head": (18, 12, 0), "arm_l": ((0.55, -0.8, -0.3), (-0.55, -0.4, -0.7)), "arm_r": ((-0.45, -0.85, 0.15), (0.3, -0.7, 0.55))}, "cut": {"above": 0.92}, "sink": 1.0, "faces": 14000},
    "b17_giant_b": {"body": {"muscle": 1.0, "weight": 0.2, "old": 0.8}, "hair": True, "pose": {"bend": (8, 16, 0), "head": (10, -34, 6), "arm_l": ((0.6, -0.75, 0.2), (-0.6, -0.1, 0.8)), "arm_r": ((-0.6, -0.8, -0.2), (0.4, -0.6, -0.6)), "mouth": 0.5}, "cut": {"above": 0.92}, "sink": 1.0, "faces": 14000},
}

# Plainer ones, for the far side of the pit.
FAR = {"driven_a": 260, "driven_b": 280, "driven_c": 260, "demon_whip": 700, "mired_a": 160, "mired_b": 160, "buried_a": 150, "buried_b": 150, "turned_a": 380, "turned_b": 280, "turned_c": 280, "turned_d": 420, "turned_e": 300, "turned_f": 320, "boiled_a": 160, "boiled_b": 130, "boiled_c": 180,
       "monk_a": 420, "monk_b": 420, "thief_a": 380, "thief_b": 420}
FIGURES.update({f"b17_{name}_far": {**FIGURES[f"b17_{name}"], "faces": faces, **({"shell": True} if "cloth" in FIGURES[f"b17_{name}"] else {})} for name, faces in FAR.items()})
