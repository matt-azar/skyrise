"""The wrathful in the smoke, each with a hand on the shoulder of the one before, the visions of cantos 15 and 17,
and the angel at the stair."""
import numpy as np
import trimesh

STEP_L = {"leg_l": ((0.09, -1, 0.34), (0.02, -1, -0.06)), "leg_r": ((-0.09, -1, -0.14), (-0.02, -1, -0.42)), "foot_r": (-0.1, -0.45, 1)}
STEP_R = {"leg_r": ((-0.09, -1, 0.34), (-0.02, -1, -0.06)), "leg_l": ((0.09, -1, -0.14), (0.02, -1, -0.42)), "foot_l": (0.1, -0.45, 1)}
# The hand lies on the shoulder of whoever goes before, 0.64 m ahead: its knuckles are 1.53 m up, on the crest of
# that shoulder, and the fingers go over it. All four are of a height with their shoulders, so that any can follow any.
ARMS = {
    "a": ((0.043, 0.058, 0.997), (-0.1, 0.364, 0.926)),
    "b": ((0.08, 0.147, 0.986), (-0.068, 0.445, 0.893)),
    "c": ((0.052, 0.11, 0.993), (-0.092, 0.411, 0.907)),
    "d": ((0.065, 0.001, 0.998), (-0.113, 0.384, 0.916)),
}
ON_SHOULDER = {who: {"arm_l": arm, "hand_l": (-0.05, 0.12, 1), "curl_l": 0.34} for who, arm in ARMS.items()}
KNEEL = {"leg_l": ((0.12, -1, 0.25), (0.05, -0.12, -1)), "leg_r": ((-0.12, -1, 0.25), (-0.05, -0.12, -1)), "foot_l": (0, -0.3, -1), "foot_r": (0, -0.3, -1)}


def wing(side, spread=1.0, lift=0.35, rows=((0.95, 13, 0.0), (0.62, 12, 0.03), (0.36, 11, 0.055))):
    """A wing of long feathers in three rows, from the shoulder blade. `lift` is how high its bend goes."""
    def make(body):
        root = (body.at["spine01"] + body.at["neck01"]) / 2 + np.array([side * 0.09, 0.02, -0.11])
        turned = np.array([side * 0.62 * spread, lift, -0.30])
        bend = root + turned
        tip = bend + np.array([side * 0.50 * spread, -0.18 + lift * 0.25, -0.16])
        parts = []
        for long_, count, out in rows:
            for i in range(count):
                t = i / (count - 1)
                at = root + (bend - root) * min(t * 1.8, 1) + (tip - bend) * max((t - 0.55) / 0.45, 0)
                way = np.array([side * (0.05 + 0.75 * t ** 1.6) * spread, -1.0 + 0.42 * t ** 2, -0.16])
                way /= np.linalg.norm(way)
                size = long_ * (0.72 + 0.5 * np.sin(np.pi * (0.2 + 0.72 * t)))
                across = np.cross(way, [0, 0, 1.0])
                across /= np.linalg.norm(across)
                back = np.cross(across, way)
                v, f = [], []
                for k in range(9):
                    s = k / 8
                    half = (0.085 if long_ > 0.5 else 0.066) * (1 - max(s - 0.62, 0) ** 2 * 6.6) * min(1, 0.45 + s * 3)
                    mid = at + way * size * s + back * (-0.035 * np.sin(s * np.pi)) * side + np.array([0, 0, 1]) * (out + 0.004 * (i % 2))
                    for j, (a, h) in enumerate(((-1, 0), (0, 0.016), (1, 0), (0, -0.012))):
                        v.append(mid + across * a * max(half, 0.004) + back * h * (1 - s * 0.6))
                for k in range(8):
                    for j in range(4):
                        a, b = k * 4 + j, k * 4 + (j + 1) % 4
                        f += [[a, b, b + 4], [a, b + 4, a + 4]]
                feather = trimesh.Trimesh(np.array(v), f, process=False)
                feather.fix_normals()
                parts.append(feather)
        # The arm of the wing.
        for a, b, ra, rb in ((root, bend, 0.05, 0.045), (bend, tip, 0.045, 0.02)):
            for s in np.linspace(0, 1, 46):
                ball = trimesh.creation.icosphere(1, ra + (rb - ra) * s)
                ball.apply_translation(a + (b - a) * s + [0, 0, 0.03])
                parts.append(ball)
        return trimesh.util.concatenate(parts)
    return make


def held(shape, bone, off=(0, 0, 0), turn=None):
    def make(body):
        mesh = shape()
        if turn is not None:
            mesh.apply_transform(trimesh.geometry.align_vectors([0, 1, 0], turn))
        mesh.apply_translation(body.at[bone] + np.array(off))
        return mesh
    return make


def stone(size):
    def make():
        mesh = trimesh.creation.icosphere(2, size)
        dice = np.random.default_rng(int(size * 1000))
        for _ in range(5):
            n = dice.normal(size=3)
            n /= np.linalg.norm(n)
            mesh.vertices -= np.maximum(mesh.vertices @ n - size * 0.72, 0)[:, None] * n
        return mesh
    return make


def throne(body):
    """A cube seat with a step, as on Attic reliefs."""
    y = body.at["pelvis.L"][1] if "pelvis.L" in body.at else body.at["root"][1]
    z = body.at["root"][2]
    parts = [trimesh.creation.box((0.78, 0.09, 0.66), trimesh.transformations.translation_matrix((0, y - 0.17, z - 0.02)))]
    for x in (-0.33, 0.33):
        for dz in (-0.27, 0.23):
            leg = trimesh.creation.cylinder(0.035, y - 0.2, sections=10)
            leg.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, (1, 0, 0)))
            leg.apply_translation((x, (y - 0.2) / 2, z + dz))
            parts.append(leg)
    parts.append(trimesh.creation.box((0.8, 0.62, 0.05), trimesh.transformations.translation_matrix((0, y + 0.12, z - 0.33))))
    return trimesh.util.concatenate(parts)


def cross(body):
    y = (body.at["wrist.L"][1] + body.at["wrist.R"][1]) / 2
    z = min(body.at["wrist.L"][2], body.at["spine01"][2]) - 0.13
    top = y + 0.62
    return trimesh.util.concatenate([trimesh.creation.box((0.17, top + 0.9, 0.12), trimesh.transformations.translation_matrix((0, (top - 0.9) / 2, z))),
                                     trimesh.creation.box((1.95, 0.16, 0.11), trimesh.transformations.translation_matrix((0, y + 0.02, z)))])


FIGURES = {
    # The row in the smoke.
    "p82_led_a": {"body": {"old": 0.3}, "hair": True, "pose": {**STEP_L, **ON_SHOULDER["a"], "bend": (7, 0, 0), "head": (17, 6, 0), "arm_r": ((-0.25, -1, 0.1), (0.55, -0.1, 1)), "curl_r": 0.6}, "cloth": {"kind": "cloak", "length": 1.38, "wind": (0, 0, -1.2)}, "faces": 11000},
    "p82_led_b": {"body": {"sex": "female", "height": 1.75}, "hair": True, "pose": {**STEP_R, **ON_SHOULDER["b"], "bend": (9, 0, 0), "head": (20, -8, 4), "arm_r": ((-0.2, -1, 0.35), (0.5, 0.5, 0.75)), "curl_r": 0.3}, "cloth": {"kind": "cloak", "length": 1.36, "wind": (0, 0, -1.3)}, "faces": 11000},
    "p82_led_c": {"body": {"old": 1.0, "weight": -0.5, "height": 1.77}, "hair": "tonsure", "pose": {**STEP_L, **ON_SHOULDER["c"], "bend": (13, 0, 0), "head": (6, 10, 0), "arm_r": ((-0.3, -1, 0.15), (0.2, -0.9, 0.75)), "curl_r": 0.2}, "cloth": {"kind": "cloak", "length": 1.34, "wind": (0, 0, -0.6)}, "faces": 11000},
    "p82_led_d": {"body": {"muscle": 0.6, "height": 1.785}, "hair": True, "pose": {**STEP_R, **ON_SHOULDER["d"], "bend": (4, -4, 0), "head": (24, 0, -6), "arm_r": ((-0.35, -1, -0.05), (0.2, -1, 0.35)), "curl_r": 0.75}, "cloth": {"kind": "cloak", "length": 1.42, "open": 0.35, "wind": (0, 0, -1.2)}, "faces": 11000},
    # He who goes first, with a hand out before him.
    "p82_first": {"body": {"old": 0.6}, "hair": True, "pose": {**STEP_L, "bend": (6, 0, 0), "head": (-6, 0, 0), "arm_l": ((0.12, -0.35, 1), (0.0, 0.25, 1)), "hand_l": (0, 0.8, 0.8), "curl_l": 0.05, "arm_r": ((-0.25, -0.9, 0.5), (0.1, -0.1, 1)), "curl_r": 0.1},
                  "cloth": {"kind": "cloak", "length": 1.4, "wind": (0, 0, -1.6)}, "faces": 10000},
    # Marco the Lombard, turned round to answer.
    "p82_marco": {"seed": 3, "body": {"old": 0.4, "muscle": 0.3, "height": 1.8}, "hair": True, "pose": {"leg_l": ((0.12, -1, 0.05), (0.03, -1, -0.08)), "leg_r": ((-0.12, -1, 0.22), (-0.02, -1, -0.1)), "bend": (3, -10, 0), "head": (-4, -14, 4), "mouth": 0.3,
                  "arm_r": ((-0.3, -0.8, 0.7), (-0.1, 0.25, 1)), "hand_r": (-0.2, 0.1, 1), "curl_r": 0.12, "arm_l": ((0.25, -1, 0.15), (-0.75, 0.25, 0.6)), "curl_l": 0.3}, "cloth": {"kind": "cloak", "length": 1.42}, "faces": 11000},
    # Canto 15: the mother in the door of the temple, and the boy.
    "p82_mother": {"body": {"sex": "female", "height": 1.68}, "hair": False, "pose": {"leg_l": ((0.08, -1, 0.18), (0, -1, -0.12)), "leg_r": ((-0.1, -1, -0.02), (0, -1, -0.12)), "bend": (4, 0, 0), "head": (14, 0, 0), "arm_l": ((0.45, -0.8, 0.75), (0.15, 0.1, 1)), "arm_r": ((-0.45, -0.8, 0.75), (-0.15, 0.0, 1)),
                   "hand_l": (0.2, 0.3, 1), "hand_r": (-0.2, 0.3, 1), "curl_l": 0.08, "curl_r": 0.08}, "cloth": {"kind": "shroud", "length": 1.66, "face": (0.20, 0.082, 0.105), "follows": True}, "faces": 9000},
    "p82_boy": {"body": {"height": 1.28, "weight": -0.2}, "hair": True, "pose": {"leg_l": ((0.08, -1, 0.02), (0, -1, -0.04)), "leg_r": ((-0.08, -1, 0.12), (0, -1, -0.06)), "head": (-20, 0, 0), "arm_l": ((0.2, -1, 0.1), (-0.5, 0.2, 0.8)), "arm_r": ((-0.3, -0.7, 0.6), (-0.1, 0.7, 0.7)), "curl_r": 0.15},
                "cloth": {"kind": "cloak", "length": 0.98, "collar": 0.06, "neck": 0.065}, "faces": 6000},
    # Pisistratus, mild, and his wife who wants revenge.
    "p82_lord": {"body": {"old": 0.7, "muscle": 0.2}, "hair": True, "stand": False, "pose": {"leg_l": ((0.2, -0.12, 1), (0.02, -1, 0.02)), "leg_r": ((-0.2, -0.1, 1), (-0.02, -1, 0.16)), "bend": (2, 6, 0), "head": (4, 10, 0), "arm_l": ((0.35, -0.9, 0.5), (0.05, 0.45, 1)), "hand_l": (0.1, 1, 0.5), "curl_l": 0.1,
                 "arm_r": ((-0.3, -1, 0.35), (0.15, -0.12, 1)), "curl_r": 0.3}, "cloth": {"kind": "cloak", "length": 1.15, "floor": -9}, "add": [throne], "faces": 11000},
    "p82_wife": {"body": {"sex": "female", "height": 1.7}, "hair": True, "pose": {**STEP_L, "bend": (8, 10, 0), "head": (2, 6, 0), "mouth": 0.6, "arm_r": ((-0.25, 0.1, 1), (-0.05, 0.1, 1)), "hand_r": (0, 0, 1), "curl_r": 0.5, "arm_l": ((0.7, -0.8, -0.3), (0.1, -0.6, 0.6)), "curl_l": 0.9},
                 "cloth": {"kind": "cloak", "length": 1.4, "wind": (0, 0, -3.0)}, "faces": 9000},
    # Stephen, and those who stone him.
    "p82_stephen": {"body": {"weight": -0.1}, "hair": True, "pose": {**KNEEL, "bend": (-8, 0, 6), "head": (-38, 0, 6), "arm_l": ((0.75, -0.4, 0.6), (0.4, 0.8, 0.45)), "arm_r": ((-0.75, -0.4, 0.6), (-0.4, 0.8, 0.45)), "hand_l": (0.3, 1, 0.1), "hand_r": (-0.3, 1, 0.1), "curl_l": 0.08, "curl_r": 0.08},
                    "cloth": {"kind": "cloak", "length": 1.2}, "faces": 10000},
    "p82_stoner_a": {"body": {"muscle": 0.8}, "hair": True, "pose": {"leg_l": ((0.2, -1, 0.55), (0.05, -1, -0.25)), "leg_r": ((-0.25, -1, -0.45), (-0.1, -1, -0.55)), "foot_r": (-0.4, -0.5, 1), "bend": (-8, -24, 0), "head": (6, 26, 0), "mouth": 0.7, "arm_r": ((-0.75, 0.5, -0.35), (-0.05, 1, -0.45)), "curl_r": 0.6,
                     "arm_l": ((0.35, 0.05, 1), (0.1, 0.15, 1)), "curl_l": 0.2}, "cloth": {"kind": "cloak", "length": 0.8, "wind": (0, 0, -2)}, "add": [held(stone(0.085), "finger3-2.R", (0.0, 0.07, 0))], "faces": 7000},
    "p82_stoner_b": {"body": {"muscle": 0.6, "weight": 0.3}, "hair": True, "pose": {"leg_l": ((0.25, -1, 0.35), (0.05, -1, -0.2)), "leg_r": ((-0.25, -1, -0.3), (-0.05, -1, -0.35)), "bend": (-14, 6, 0), "head": (14, 0, 0), "mouth": 0.6, "arm_r": ((-0.45, 1, 0.1), (0.35, 1, -0.25)), "arm_l": ((0.45, 1, 0.1), (-0.35, 1, -0.25)),
                     "curl_l": 0.3, "curl_r": 0.3}, "cloth": {"kind": "cloak", "length": 0.85}, "add": [lambda body: held(stone(0.19), "finger3-1.R", tuple((body.at["finger3-1.L"] - body.at["finger3-1.R"]) / 2 + [0, 0.1, 0]))(body)], "faces": 7000},
    # Canto 17: Procne, whose arms are turning into wings.
    "p82_procne": {"body": {"sex": "female", "height": 1.66, "weight": -0.2}, "hair": True, "pose": {"leg_l": ((0.05, -1, 0.1), (0.02, -1, -0.35)), "leg_r": ((-0.06, -1, -0.12), (0, -1, -0.45)), "foot_l": (0, -1, 0.35), "foot_r": (0, -1, 0.25), "bend": (-20, 0, 0), "head": (-26, 0, 0), "mouth": 0.4,
                   "arm_l": ((0.9, 0.35, -0.15), (0.8, 0.65, -0.1)), "arm_r": ((-0.9, 0.35, -0.15), (-0.8, 0.65, -0.1)), "curl_l": 0.0, "curl_r": 0.0}, "cloth": {"kind": "cloak", "length": 1.45, "open": 0.2, "wind": (0, 0, -2)}, "add": [wing(1, 1.15, 0.42), wing(-1, 1.15, 0.42)], "faces": 16000},
    # Haman, disdainful even so.
    "p82_haman": {"body": {"muscle": 0.7, "old": 0.3}, "hair": True, "stand": False, "pose": {"leg_l": ((0.06, -1, 0.3), (0.0, -1, -0.2)), "leg_r": ((-0.06, -1, 0.22), (0.03, -1, -0.14)), "foot_l": (0, -1, 0.5), "foot_r": (0, -1, 0.5), "bend": (4, 0, 8), "head": (12, 26, 6),
                  "arm_l": ((1, 0.32, 0.0), (1, 0.28, -0.1)), "arm_r": ((-1, 0.36, 0.0), (-1, 0.22, -0.1)), "curl_l": 0.55, "curl_r": 0.55}, "cloth": {"kind": "cloak", "length": 1.25, "open": 0.25, "floor": -9, "wind": (0.6, 0, -1.5)}, "add": [cross], "faces": 10000},
    "p82_mordecai": {"seed": 5, "body": {"old": 0.9}, "hair": False, "pose": {"leg_l": ((0.09, -1, 0.02), (0, -1, -0.05)), "leg_r": ((-0.1, -1, 0.14), (0, -1, -0.08)), "head": (-16, 0, 0), "arm_l": ((0.2, -1, 0.1), (-0.6, 0.0, 0.8)), "arm_r": ((-0.2, -1, 0.1), (0.6, 0.1, 0.8))}, "cloth": {"kind": "shroud", "length": 1.7, "face": (0.20, 0.082, 0.105), "follows": True}, "faces": 6000},
    # Lavinia, weeping for her mother.
    "p82_lavinia": {"body": {"sex": "female", "height": 1.66}, "hair": True, "pose": {**KNEEL, "bend": (26, 0, 0), "head": (30, 0, 0), "arm_l": ((0.15, -0.55, 0.85), (-0.5, 0.95, 0.12)), "arm_r": ((-0.15, -0.55, 0.85), (0.5, 0.95, 0.12)), "hand_l": (-0.4, 1, -0.2), "hand_r": (0.4, 1, -0.2), "curl_l": 0.2, "curl_r": 0.2},
                    "cloth": {"kind": "cloak", "length": 1.25}, "faces": 10000},
    # The angel of peace, who shows the way up without being asked.
    "p82_angel": {"body": {"sex": "female", "height": 1.86}, "hair": True, "pose": {"leg_l": ((0.08, -1, 0.16), (0, -1, -0.12)), "leg_r": ((-0.1, -1, 0), (0, -1, -0.1)), "bend": (-4, 0, 0), "head": (8, 0, -5), "arm_r": ((-0.4, 0.75, 0.45), (-0.15, 1, 0.1)), "hand_r": (-0.05, 1, 0), "curl_r": 0.35,
                  "arm_l": ((0.35, -0.8, 0.5), (0.1, 0.05, 1)), "hand_l": (0.15, 0.1, 1), "curl_l": 0.1}, "cloth": {"kind": "cloak", "length": 1.6}, "add": [wing(1, 0.62, 0.62), wing(-1, 0.62, 0.62)], "faces": 22000},
}
