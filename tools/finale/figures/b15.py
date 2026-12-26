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


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def coat(body):
    """Farinata's dress, worked in clay on his body: a belted coat over long sleeves, a mantle with a collar of fur, and his sword."""
    import sys
    from pathlib import Path
    from scipy.ndimage import gaussian_filter
    from skimage.measure import marching_cubes
    here = Path(__file__).resolve().parents[1]
    sys.path[:0] = [str(here), str(here / "land")]
    from b16_beasts import Clay
    from body import triangles
    from rock import noise
    at, dice = body.at, np.random.default_rng(4)
    posed, faces = body.posed, triangles("body")
    neck = at["neck01"]
    palms = [at["finger3-1" + k] * 0.8 + at["wrist" + k] * 0.2 for k in (".L", ".R")]
    c = Clay((-0.62, 0.22, -0.52), (0.62, neck[1] + 0.16, 0.56), 0.0085)
    c.press((posed, faces), 0.0)
    p = c.points()
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    slope = (y - neck[1] - 0.03 + 0.45 * np.maximum(np.hypot(x, z - neck[2]) - 0.08, 0)) * 0.9
    skin = np.maximum(c.d, slope)
    soft, softer = gaussian_filter(skin, 3.0), gaussian_filter(skin, 6.0)
    waist = at["spine05"][1] + 0.05
    q = p.reshape(-1, 3)
    lump = lambda size, seed: noise(q, size, seed, 2).reshape(x.shape)
    # Near an arm rather than the trunk.
    arm = np.full(x.shape, 9.0)
    along = np.zeros(x.shape)
    for k in (".L", ".R"):
        for i, (a, b) in enumerate((("upperarm01", "lowerarm01"), ("lowerarm01", "wrist"))):
            a, b = at[a + k], at[b + k]
            t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            far = np.linalg.norm(p - a - t[..., None] * (b - a), axis=-1)
            along = np.where(far < arm, (i + t) * 0.29, along)
            arm = np.minimum(arm, far)
    sleeve = smooth(arm, 0.13, 0.08) * smooth(np.abs(x), 0.15, 0.22)
    # Sleeves, gathered in rings that run into each other.
    rings = np.abs(np.sin(along * 62 + 3.2 * lump(0.12, 3)))
    sleeves = soft - 0.020 - 0.022 * rings * np.clip(0.55 + 1.2 * lump(0.2, 8), 0.1, 1.2) - 0.012 * smooth(along, 0.40, 0.56)
    for palm in palms:
        sleeves = np.maximum(sleeves, 0.112 - np.linalg.norm(p - palm, axis=-1))
    # The coat: close on the breast, drawn in at the belt, wide below it.
    round_ = np.arctan2(x, z + 0.02)
    down = np.maximum(waist - y, 0)
    pleat = np.abs(np.sin(round_ * 7 + 2.0 * lump(0.45, 5) + 0.6 * np.sin(y * 5))) ** 0.8
    rise = np.clip((y - waist) / 0.40, 0, 1)
    breast = np.abs(np.sin(round_ * 6.5 + 4.0 * lump(0.4, 6))) ** 0.8
    trunk = np.maximum(softer - 0.026 - 0.028 * breast * (1 - 0.75 * rise) * smooth(y, waist, waist + 0.05), np.where(sleeve > 0.5, 0.05, -1))
    wide = 0.200 + 0.17 * down + (0.012 + 0.050 * smooth(down, 0.02, 0.35)) * pleat * np.clip(0.8 + 1.1 * lump(0.5, 12), 0.25, 1.4)
    skirt = np.maximum((np.hypot(x / 1.10, (z + 0.015) / 0.86) - wide) * 0.86, y - waist)
    c.d = np.minimum(np.where(y > waist - 0.02, trunk, 9), skirt)
    h = np.maximum(0.03 - np.abs(c.d - sleeves), 0) / 0.03
    c.d = np.where(sleeve > 0.02, np.minimum(c.d, sleeves) - h * h * 0.0075, c.d)
    # Belt.
    belt = np.maximum(np.minimum(soft - 0.036, (np.hypot(x / 1.10, (z + 0.015) / 0.86) - 0.212) * 0.86), np.abs(y - waist) - 0.021)
    c.d = np.minimum(c.d, np.where(arm > 0.07, belt, 9))
    front = z[tuple(np.argwhere((np.abs(x) < 0.008) & (np.abs(y - waist) < 0.008) & (c.d < 0))[-1])]
    c.bar([(0.0, waist, front + 0.008), (0.012, waist - 0.12, front + 0.045), (0.02, waist - 0.33, front + 0.125)], 0.021, 0.004, flat=0.4, side=(0, 0.3, 1))
    c.egg((0, waist, front + 0.004), (0.036, 0.034, 0.014), 0.004)
    # The mantle lies on the shoulders and falls behind the arms.
    folds = np.abs(np.sin(round_ * 6.5 + 1.8 * lump(0.5, 9) + 0.8 * np.sin(y * 3.1))) ** 0.75
    top = at["upperarm01.L"][1]
    fall = np.clip((top - y) / 1.2, 0, 1)
    shell = np.hypot(x / 1.35, (z + 0.02) / 0.95) - (0.185 + 0.13 * fall ** 0.7 + (0.018 + 0.055 * fall) * folds)
    behind = z + 0.035 + 0.10 * fall + 0.02 * np.sin(y * 9) - 0.05 * smooth(y, top - 0.10, top + 0.02)
    hanging = np.maximum(np.maximum(np.abs(shell) - 0.013, behind), y - top - 0.03)
    cape = np.maximum(np.maximum(soft - 0.040 - 0.010 * folds, z - 0.035 - 0.05 * smooth(y, top - 0.05, top + 0.06) + 0.35 * np.maximum(np.abs(x) - 0.16, 0)), np.maximum(top - 0.16 - y + 0.4 * np.maximum(np.abs(x) - 0.2, 0), slope - 0.02))
    mantle = np.minimum(hanging, cape)
    h = np.maximum(0.05 - np.abs(hanging - cape), 0) / 0.05
    mantle -= h * h * 0.0125
    c.d = np.minimum(c.d, mantle).astype(np.float32)
    # Fur round the neck and down both edges, in locks.
    collar = []
    for a in np.linspace(-2.55, 2.55, 90) + np.pi:
        out = np.array([np.sin(a), 0, np.cos(a)])
        lies = neck + out * [0.128, 0, 0.115] + [0, 0, 0.050 * max(np.cos(a), 0)]
        i, k = (int(round((lies[n] - c.low[n]) / c.cell)) for n in (0, 2))
        lies[1] = c.low[1] + np.flatnonzero(c.d[i, :, k] < 0).max() * c.cell + 0.010
        collar.append((lies, out))
    c.bar([one[0] for one in collar], 0.036, 0.02)
    for lies, out in collar:
        for _ in range(5):
            up = dice.uniform(-0.6, 1.4)
            way = out * np.cos(up) + [0, np.sin(up), 0]
            root = lies + way * 0.030
            hang = way * 0.018 + np.array([dice.normal(0, 0.008), -0.036, dice.normal(0, 0.008)])
            c.bar([root, root + hang * 0.6, root + hang * 1.15 - way * 0.006], (0.011, 0.010, 0.003), 0.004)
    # A brooch, and the cord between the edges.
    ends = [collar[0][0] + [0, -0.012, 0.030], collar[-1][0] + [0, -0.012, 0.030]]
    for end in ends:
        c.egg(end, (0.028, 0.028, 0.014), 0.002)
    t = np.linspace(0, 1, 12)
    c.bar(ends[0] + (ends[1] - ends[0]) * t[:, None] + np.column_stack([0 * t, -0.05 * np.sin(np.pi * t), 0.012 * np.sin(np.pi * t)]), 0.009, 0.002)
    print({k: at[k].round(2) for k in ("neck01", "wrist.L", "wrist.R", "finger3-1.L", "finger3-1.R", "finger3-3.L", "finger3-3.R", "spine05")})
    # The sword, point down, under his hands.
    grip = (at["finger3-1.L"] + at["finger3-1.R"] + at["finger3-3.L"] + at["finger3-3.R"]) / 4 + [0, -0.03, 0]
    c.egg(grip + [0, 0.012, 0], (0.034, 0.034, 0.020), 0.0)
    c.bar([grip, grip + [0, -0.17, 0]], 0.0155, 0.0)
    c.bar([grip + [-0.135, -0.180, 0], grip + [0, -0.168, 0], grip + [0.135, -0.180, 0]], (0.015, 0.013, 0.015), 0.0)
    c.bar([grip + [0, -0.17, 0], (grip[0], 0.24, grip[2])], (0.032, 0.022), 0.0, flat=0.36, side=(0, 0, 1))
    c.true()
    for axis in range(3):
        for end in (0, -1):
            edge = [slice(None)] * 3
            edge[axis] = end
            c.d[tuple(edge)] = c.cell
    v, f, _, _ = marching_cubes(c.d, 0.0)
    made = trimesh.Trimesh(v * c.cell + c.low, f[:, ::-1], process=False)
    pieces = made.split(only_watertight=False)
    made = trimesh.util.concatenate([one for one in pieces if len(one.faces) > 1500])
    made = made.simplify_quadric_decimation(face_count=90000)
    # Below the rim of his tomb all of it is gathered in, or it comes out through the side.
    v = np.asarray(made.vertices).copy()
    r = np.hypot(v[:, 0], v[:, 2])
    inside = np.minimum(r, 0.25 + np.maximum(r - 0.25, 0) * 0.4)
    v[:, [0, 2]] *= (1 + (inside / np.maximum(r, 1e-6) - 1) * smooth(v[:, 1], 0.95, 0.76))[:, None]
    made.vertices = v
    return made


UP = ((0.07, -1, 0.0), (0, -1, -0.02)), ((-0.07, -1, 0.0), (0, -1, -0.02))

FIGURES = {
    # "He uprose erect with breast and front, e'en as if Hell he had in great despite."
    # In the coat and mantle of a Ghibelline captain, with his hands on his sword.
    "b15_farinata": {"body": {"muscle": 0.9, "old": 0.45, "weight": 0.25, "height": 1.88}, "hair": "long", "beard": 0.075, "face": "stern", "favor": 1.3, "pose": {"bend": (-9, 0, 0), "head": (-9, 0, 0), "leg_l": UP[0], "leg_r": UP[1],
                     "arm_l": ((0.48, -0.85, 0.42), (-0.86, -0.12, 0.58)), "arm_r": ((-0.48, -0.85, 0.42), (0.86, 0.02, 0.60)), "hand_l": (-0.75, -0.55, 0.45), "hand_r": (0.75, -0.5, 0.5), "curl_l": 0.55, "curl_r": 0.55}, "add": [coat], "cut": {"above": 0.5}, "faces": 26000},
    # "Uncovered down to the chin; I think that he had risen on his knees."
    "b15_cavalcante": {"body": {"old": 0.9, "weight": -0.4}, "hair": "tonsure", "pose": {"tilt": (8, 0, 0), "bend": (6, 0, 0), "head": (-26, 12, 8), "leg_l": ((0.12, -1, 0.15), (0.03, -0.12, -1)), "leg_r": ((-0.12, -1, 0.15), (-0.03, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1),
                       "arm_l": ((0.55, 0.05, 0.8), (-0.12, 0.72, 0.7)), "arm_r": ((-0.55, 0.0, 0.8), (0.12, 0.74, 0.66)), "hand_l": (0, -0.35, 1), "hand_r": (0, -0.3, 1), "curl_l": 0.4, "curl_r": 0.4, "mouth": 0.35}, "faces": 9000},
    # Megaera, on the left: both hands clawed over her head.
    "b15_megaera": {"hair": False, "body": {"sex": "female", "height": 1.78, "weight": -0.35, "muscle": 0.5}, "pose": {"bend": (-16, 14, -8), "head": (12, 20, 0), "arm_l": ((0.8, 0.75, 0.15), (0.05, 1, 0.45)), "arm_r": ((-0.75, 0.85, 0.05), (-0.25, 0.9, 0.55)), "hand_l": (-0.2, 0.7, 0.7), "hand_r": (0.1, 0.5, 0.85), "curl_l": 0.45, "curl_r": 0.45, "mouth": 1.0,
                    "leg_l": ((0.25, -1, 0.45), (0.05, -1, -0.35)), "leg_r": ((-0.15, -1, -0.3), (-0.03, -1, -0.35))}, "cloth": {"kind": "cloak", "length": 1.35, "open": 0.28, "wind": (3.5, 1, -5)}, "add": [serpents(1), girdle], "faces": 11000},
    # Tisiphone between them, leaning out and shouting down.
    "b15_tisiphone": {"hair": False, "body": {"sex": "female", "height": 1.84, "weight": -0.3, "muscle": 0.6}, "pose": {"tilt": (14, 0, 0), "bend": (10, 0, 0), "head": (6, 0, 0), "arm_l": ((0.95, 0.35, 0.3), (0.8, 0.1, 0.75)), "arm_r": ((-0.95, 0.3, 0.3), (-0.7, 0.55, 0.65)), "hand_l": (0.6, -0.35, 0.8), "hand_r": (-0.3, 0.3, 0.9), "curl_l": 0.35, "curl_r": 0.3, "mouth": 1.0,
                      "leg_l": ((0.2, -0.75, 0.6), (0.03, -1, -0.4)), "leg_r": ((-0.18, -1, -0.15), (-0.03, -1, -0.4))}, "cloth": {"kind": "cloak", "length": 1.5, "open": 0.24, "wind": (0, 2, -7)}, "add": [serpents(2, 30, 0.5), girdle], "faces": 11000},
    # Alecto on the right, who weeps and tears her breast.
    "b15_alecto": {"hair": False, "body": {"sex": "female", "height": 1.76, "weight": -0.5, "old": 0.3}, "pose": {"bend": (10, -16, 10), "head": (-20, -26, 10), "arm_l": ((0.5, -0.6, 0.55), (-0.75, 0.5, 0.35)), "arm_r": ((-0.7, 0.5, 0.35), (0.7, 0.6, 0.0)), "hand_l": (-0.6, 0.2, 0.1), "curl_l": 0.55, "curl_r": 0.4, "mouth": 0.8,
                   "leg_l": ((0.1, -1, 0.1), (0.02, -1, -0.2)), "leg_r": ((-0.22, -1, 0.3), (-0.02, -1, -0.45))}, "cloth": {"kind": "cloak", "length": 1.4, "open": 0.22, "wind": (-3.5, 0, -4)}, "add": [serpents(3), girdle], "faces": 11000},
    # In the tombs. They stand or kneel on the floor of one, 0.15 up, whose rim is at 0.95 and its long side toward +Z.
    "b15_reaching": {"body": {"weight": -0.6, "muscle": 0.5}, "pose": {"bend": (-10, 16, 8), "head": (-34, 12, 0), "arm_l": ((0.45, 1, 0.35), (0.15, 1, 0.25)), "arm_r": ((-0.6, 0.35, 0.75), (-0.2, 0.85, 0.65)), "curl_l": 0.15, "curl_r": 0.35, "mouth": 0.8, "leg_l": UP[0], "leg_r": UP[1]}, "faces": 2600},
    # Dragging himself out over the edge.
    "b15_hauling": {"body": {"muscle": 0.8, "weight": -0.3}, "stand": False, "sink": 0.12, "pose": {"tilt": (30, 0, 0), "bend": (16, 0, 6), "head": (-40, 20, 0), "arm_l": ((0.75, -0.15, 0.65), (0.1, -0.85, 0.55)), "arm_r": ((-0.8, 0.0, 0.6), (-0.1, -0.8, 0.6)), "hand_l": (0.1, -0.5, 0.8), "hand_r": (-0.1, -0.5, 0.8), "curl_l": 0.4, "curl_r": 0.4, "mouth": 0.5,
                    "leg_l": ((0.15, -0.95, -0.1), (0.03, -0.75, -0.7)), "leg_r": ((-0.15, -1, 0.15), (-0.03, -0.8, -0.6))}, "faces": 2600},
    # Both hands over the face.
    "b15_despair": {"body": {"old": 0.4, "weight": -0.5}, "hair": True, "pose": {"bend": (26, 0, 0), "head": (32, 0, 0), "arm_l": ((0.35, -0.55, 0.75), (-0.45, 0.85, 0.05)), "arm_r": ((-0.35, -0.55, 0.75), (0.45, 0.85, 0.05)), "hand_l": (-0.2, 0.9, -0.2), "hand_r": (0.2, 0.9, -0.2), "curl_l": 0.2, "curl_r": 0.2, "leg_l": UP[0], "leg_r": UP[1]}, "faces": 2600},
    # Hung over the side, with the arms down it.
    "b15_hanging": {"body": {"weight": -0.7}, "stand": False, "sink": 0.02, "pose": {"tilt": (62, 0, 0), "bend": (42, 10, 0), "head": (34, 24, 0), "arm_l": ((0.25, -1, 0.25), (0.05, -1, 0.05)), "arm_r": ((-0.3, -1, 0.15), (-0.1, -1, 0.2)), "curl_l": 0.2, "curl_r": 0.25, "leg_l": ((0.12, -0.75, -0.55), (0.02, -0.9, -0.45)), "leg_r": ((-0.12, -0.8, -0.5), (-0.02, -0.75, -0.65))}, "faces": 2600},
    "b15_praying": {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {"bend": (-4, -10, 0), "head": (-26, -8, 0), "arm_l": ((0.2, -0.45, 0.75), (-0.32, 0.92, 0.25)), "arm_r": ((-0.2, -0.45, 0.75), (0.32, 0.92, 0.25)), "hand_l": (-0.05, 1, 0.05), "hand_r": (0.05, 1, 0.05), "curl_l": 0.03, "curl_r": 0.03, "leg_l": UP[0], "leg_r": UP[1]}, "cloth": {"kind": "cloak", "length": 1.1}, "faces": 3200},
    # Wrapped as he was buried, sitting up.
    "b15_rising": {"body": {"old": 0.6, "weight": -0.7}, "stand": False, "pose": {"bend": (14, -20, 0), "head": (-4, -30, 0), "arm_l": ((0.35, -0.9, -0.1), (-0.3, -0.75, 0.6)), "arm_r": ((-0.35, -0.9, -0.1), (0.3, -0.8, 0.6)), "leg_l": UP[0], "leg_r": UP[1]}, "cloth": {"kind": "shroud", "length": 1.35, "face": True, "floor": -9}, "faces": 3200},
    # On the lid of a tomb, hands together.
    "b15_effigy": {"body": {"old": 0.5}, "hair": "short", "stand": False, "pose": {"tilt": (-90, 0, 0), "arm_l": ((0.4, 0.0, 0.92), (-0.62, 0.62, -0.38)), "arm_r": ((-0.4, 0.0, 0.92), (0.62, 0.62, -0.38)), "hand_l": (-0.06, 0.45, -0.9), "hand_r": (0.06, 0.45, -0.9), "curl_l": 0.03, "curl_r": 0.03, "leg_l": ((0.05, 0, 1), (0, 0, 1)), "leg_r": ((-0.05, 0, 1), (0, 0, 1)), "foot_l": (0.1, 1, 0.5), "foot_r": (-0.1, 1, 0.5)}, "faces": 4000},
    # In the walls below, at rest under a sheet. Lies along X, with the head at -X.
    "b15_asleep": {"hair": "cropped", "body": {"old": 0.4, "weight": -0.3, "height": 1.72}, "stand": False, "pose": {"tilt": (-90, 0, 0), "arm_l": ((0.25, -0.05, 1), (-0.8, 0.42, 0.05)), "arm_r": ((-0.25, -0.05, 1), (0.8, 0.5, -0.2)), "curl_l": 0.1, "curl_r": 0.1, "leg_l": ((0.04, 0, 1), (0, 0, 1)), "leg_r": ((-0.04, 0, 1), (0, 0, 1)), "foot_l": (0.1, 1, 0.4), "foot_r": (-0.1, 1, 0.4)}, "face": "sleep", "faces": 4000},
}
