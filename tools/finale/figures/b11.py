"""The whirlwind's souls: lovers who hold on to each other, people blown along alone, and Minos who sent them.

Whoever flies heads for +Z and streams out behind, toward -Z."""
import numpy as np
import trimesh

FLAT = (78, 0, 0) # Lying on the wind, face down.


def _sheet(rows):
    """A thin sheet through rows of points, seen from both sides."""
    rows = np.asarray(rows)
    m, n = rows.shape[:2]
    ids = np.arange(m * n).reshape(m, n)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    return trimesh.Trimesh(rows.reshape(-1, 3), np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]]), process=False)


def _rope(path, wide, sides=7):
    path = np.asarray(path)
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    side = np.cross(way, [0.13, 1, 0.09])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, way)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    return _sheet(path[:, None] + (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None]) * np.asarray(wide)[:, None, None])


def tresses(length=0.55, seed=1, rise=0.12, wide=0.03):
    """Long hair in the wind: locks that start on the back of the head."""
    def add_tresses(body):
        dice = np.random.default_rng(seed)
        turned = body.turned["head"]
        crown = body.at["head"] + turned @ np.array([0, 0.1, -0.01])
        locks = []
        for i in range(22):
            a, b = dice.uniform(-1.5, 1.5), dice.uniform(-0.3, 1.25)
            start = crown + turned @ (np.array([np.sin(a) * np.cos(b) * 0.082, np.sin(b) * 0.098, -np.cos(a) * np.cos(b) * 0.09]))
            t = np.linspace(0, 1, 11)
            long = length * dice.uniform(0.65, 1.15)
            sway = dice.uniform(0, 6.28)
            path = start + np.column_stack([(start[0] - crown[0]) * 1.1 * t + 0.05 * np.sin(t * 7 + sway) * t, rise * t * dice.uniform(0.4, 1.7) + 0.045 * np.sin(t * 8 + i) * t + 0.02 * np.sin(t * 3), -long * t])
            locks.append(_rope(path, wide * np.sin(np.pi * np.clip(t * 0.8 + 0.2, 0, 1)) ** 0.7 + 0.002, 5))
        return trimesh.util.concatenate(locks)
    return add_tresses


def veil(joint="pelvis", length=1.7, wide=0.55, seed=0, rise=0.35, off=(0, 0.08, 0)):
    """A torn length of cloth that the wind has drawn out behind."""
    def add(body):
        dice = np.random.default_rng(seed)
        start = np.array(body.at[joint] if joint in body.at else np.mean(list(body.at.values()), 0)) + off
        rows = []
        t = np.linspace(0, 1, 34)
        a, b = dice.uniform(0, 6, 2)
        for s in np.linspace(-1, 1, 17):
            long = length * (1.15 - 0.5 * abs(np.sin(s * 4.2 + a)) ** 2)
            half = wide * 0.36 * (0.3 + 0.7 * np.sin(np.clip(t * 2.2, 0, 1) * np.pi / 2)) * (1 - 0.45 * t)
            fold = 0.06 * np.sin(s * 8 + a + t * 3) * (0.4 + 0.6 * t) + 0.13 * np.sin(t * 8.5 + b + s * 0.9) * t ** 0.7
            rows.append(start + np.column_stack([s * half + 0.12 * np.sin(t * 5 + a) * t, rise * t + fold, -long * t]))
        return _sheet(rows)
    return add


def tail(body):
    """Minos has a tail, and winds it round himself as often as there are circles to go down."""
    hip, chest = body.at["pelvis"] if "pelvis" in body.at else body.at["spine05"], body.at["spine01"]
    t = np.linspace(0, 1, 120)
    turns = 2.5 * 2 * np.pi
    round_ = np.clip((t - 0.12) / 0.7, 0, 1)
    a = np.pi + round_ * turns
    out = 0.25 - 0.03 * round_ + 0.03 * np.cos(a * 2)
    path = np.column_stack([hip[0] + np.sin(a) * (out + 0.05), hip[1] + 0.04 + (chest[1] - hip[1] - 0.02) * round_ + 0.05 * np.sin(a + 0.6), hip[2] + 0.02 + np.cos(a) * out])
    low = t < 0.12
    path[low] = path[~low][0] + np.column_stack([np.zeros(low.sum()), -0.5 * (0.12 - t[low]) / 0.12 * 0.4, -0.9 * (0.12 - t[low])])
    end = t > 0.82
    s = (t[end] - 0.82) / 0.18
    path[end] = path[~end][-1] + np.column_stack([0.42 * np.sin(s * 1.6), 0.1 * s + 0.07 * np.sin(s * 5), 0.24 * np.sin(s * 2.5)]) # Past his shoulder, clear of the head.
    return _rope(path, 0.052 * (1 - 0.75 * np.clip((t - 0.5) * 2, 0, 1)), 12)


def crown(body):
    a = np.linspace(0, 2 * np.pi, 41)
    turned = body.turned["head"]
    ring = lambda r, y: np.array([body.at["head"] + turned @ np.array([np.sin(b) * r * 0.9, y + (0.045 * (1 if i % 5 == 0 else 0.15) if y > 0.15 else 0), np.cos(b) * r + 0.015]) for i, b in enumerate(a)])
    return _sheet([ring(0.102, 0.115), ring(0.108, 0.12), ring(0.115, 0.17), ring(0.107, 0.17), ring(0.1, 0.12)])


def flying(pose, wind=(0, 5.5, -7), length=1.4, **more):
    result = {"hair": "cropped" if more.get("add") and more["add"][0].__name__ == "add_tresses" else True, "stand": False, "pose": pose, "cloth": {"kind": "cloak", "length": length, "wind": wind, "floor": -9}, "faces": 7000, **more}
    if length == 0:
        del result["cloth"]
    return result


WOMAN = {"sex": "female", "height": 1.66, "old": 0.0, "weight": 0.0}

FIGURES = {
    # One of two who hold each other. The other is the woman below, a little behind and under his arm.
    "b11_lover": {"face": "calm", "body": {"muscle": 0.4, "old": 0.0, "weight": 0.0}, "beard": False, "hair": "curly", "stand": False, "pose": {"tilt": (62, 0, 8), "bend": (-20, 12, 0), "head": (-22, 30, 0), "arm_l": ((0.85, -0.3, 0.5), (0.35, -0.55, 0.6)), "arm_r": ((-0.5, -0.4, 0.8), (0.6, -0.5, 0.5)),
                  "leg_l": ((0.1, -0.35, -1), (0.05, 0.1, -1)), "leg_r": ((-0.12, -0.6, -1), (0, 0.25, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, "cloth": {"kind": "cloak", "length": 1.5, "wind": (0, 5.5, -7), "floor": -9}, "faces": 12000},
    "b11_beloved": {"face": "calm", "body": WOMAN, "hair": "short", "stand": False, "pose": {"tilt": (50, 0, -10), "bend": (-14, -16, 0), "head": (-10, -38, 12), "arm_l": ((0.3, 0.3, 0.9), (-0.8, 0.5, 0.3)), "arm_r": ((-0.6, -0.5, 0.5), (0.2, -0.2, 0.9)),
                    "leg_l": ((0.08, -0.5, -1), (0.0, -0.05, -1)), "leg_r": ((-0.1, -0.7, -0.9), (0.02, 0.3, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, "cloth": {"kind": "cloak", "length": 1.5, "wind": (0, 5.0, -8), "floor": -9}, "add": [tresses(0.75, 3), veil(length=2.4, wide=0.7, seed=4)], "faces": 14000},
    "b11_blown_a": {"body": {"weight": -0.3}, "stand": False, "pose": {"tilt": FLAT, "bend": (-30, 20, 0), "head": (-25, 20, 0), "arm_l": ((0.6, 0.2, 1), (0.1, 0.3, 1)), "arm_r": ((-0.9, 0.3, 0.2), (-0.8, 0.5, -0.4)),
                    "leg_l": ((0.15, -0.2, -1), (0.1, 0.4, -1)), "leg_r": ((-0.1, -0.6, -0.8), (0, 0.5, -1)), "foot_l": (0, 0.2, -1), "foot_r": (0, 0.4, -1)}, "faces": 1400},
    "b11_blown_b": {"body": {"sex": "female"}, "hair": True, "stand": False, "pose": {"tilt": (110, 0, 25), "bend": (25, -20, 0), "head": (20, 0, 0), "arm_l": ((0.7, 0.5, 0.5), (0.3, 1, 0.1)), "arm_r": ((-0.7, 0.3, 0.6), (0.1, 0.8, 0.5)),
                    "leg_l": ((0.15, 0.1, -1), (0.1, -0.5, -1)), "leg_r": ((-0.1, 0.3, -1), (0, 0.6, -0.7)), "foot_l": (0, 0, -1), "foot_r": (0, 0.4, -1)}, "faces": 1400},
    # Reaching ahead for somebody.
    "b11_reach": flying({"tilt": (70, 0, 0), "bend": (-34, 0, 6), "head": (-30, 0, 0), "arm_l": ((0.35, 0.35, 1), (0.05, 0.3, 1)), "arm_r": ((-0.4, 0.05, 1), (-0.1, -0.1, 1)), "curl_l": 0.05, "curl_r": 0.1,
                         "leg_l": ((0.1, -0.15, -1), (0.05, 0.2, -1)), "leg_r": ((-0.1, -0.45, -1), (0, 0.35, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.2, -1)}, face="grief", length=0, body=WOMAN, add=[tresses(0.6, 1), veil(length=2.0, wide=0.8, seed=1)]),
    # Curled up small, with the arms over the head.
    "b11_curled": flying({"tilt": (60, 0, 25), "bend": (62, 10, 0), "head": (42, 0, 0), "arm_l": ((0.5, 0.5, 0.75), (-0.75, 0.55, 0.05)), "arm_r": ((-0.4, 0.5, 0.8), (0.8, 0.35, 0.1)),
                          "leg_l": ((0.25, -0.85, 0.55), (0, 0.1, -1)), "leg_r": ((-0.12, -0.6, 0.75), (0, -0.35, -1)), "foot_l": (0, -0.4, -1), "foot_r": (0, -0.5, -1)}, face="fear", length=0, body={"muscle": 0.3}, add=[veil(length=1.6, wide=0.7, seed=2, rise=0.5)]),
    # On the back, thrown backward, with the head hanging and the arms trailing.
    "b11_thrown": flying({"tilt": (-105, 0, 12), "bend": (-38, 14, 0), "head": (-34, 18, 0), "arm_l": ((0.85, 0.35, 0.6), (0.4, -0.2, 1)), "arm_r": ((-0.9, -0.3, 0.3), (-0.5, -0.8, 0.5)), "curl_l": 0.1, "curl_r": 0.1,
                          "leg_l": ((0.2, -0.2, -1), (0.1, -0.8, -0.7)), "leg_r": ((-0.12, 0.25, -1), (0, -0.4, -1)), "foot_l": (0, -0.4, -1), "foot_r": (0, -0.1, -1)}, face="pain", length=0, body=WOMAN, add=[tresses(0.7, 5, rise=-0.25), veil(length=2.2, wide=0.8, seed=5, rise=0.1)]),
    # The face hidden in the hands.
    "b11_weeping": flying({"tilt": (48, 20, 0), "bend": (26, 0, 0), "head": (30, 0, 0), "arm_l": ((0.45, -0.45, 0.8), (-0.62, 0.62, 0.42)), "arm_r": ((-0.45, -0.45, 0.8), (0.62, 0.62, 0.42)), "curl_l": 0.15, "curl_r": 0.15,
                           "leg_l": ((0.1, -0.7, -0.75), (0, -0.05, -1)), "leg_r": ((-0.1, -0.85, -0.45), (0, 0.1, -1)), "foot_l": (0, -0.1, -1), "foot_r": (0, 0.1, -1)}, face="weeping", wind=(0, 5.2, -8), length=1.55, body=WOMAN, add=[tresses(0.6, 7)]),
    # Limp, carried by the back.
    "b11_limp": flying({"tilt": (92, 0, -14), "bend": (34, -12, 0), "head": (36, 10, 0), "arm_l": ((0.3, -1, 0.25), (0.1, -1, -0.3)), "arm_r": ((-0.25, -1, 0.4), (-0.1, -0.9, -0.4)), "curl_l": 0.3, "curl_r": 0.3,
                        "leg_l": ((0.12, -0.55, -0.85), (0.05, -0.7, -0.7)), "leg_r": ((-0.1, -0.3, -1), (0, -0.8, -0.6)), "foot_l": (0, -0.8, -0.6), "foot_r": (0, -0.9, -0.4)}, face="sleep", length=0, body={"weight": -0.3}, add=[veil(length=1.9, wide=0.75, seed=8, rise=0.6)]),
    # Two who hold each other face to face: his arms are round her, and hers round his neck.
    "b11_holds": flying({"tilt": (66, 0, 0), "bend": (10, 0, 0), "head": (14, 26, 0), "arm_l": ((0.55, -0.65, 0.5), (-0.75, -0.6, 0.1)), "arm_r": ((-0.55, -0.6, 0.55), (0.75, -0.62, 0.0)), "curl_l": 0.35, "curl_r": 0.35,
                         "leg_l": ((0.16, -0.35, -1), (0.05, 0.05, -1)), "leg_r": ((-0.1, -0.5, -0.9), (0.02, 0.3, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.3, -1)}, face="grief", wind=(0, 6.5, -7), length=0.95, body={"muscle": 0.4}),
    "b11_held": flying({"tilt": (-112, 0, 0), "bend": (12, 0, 0), "head": (-12, 24, 0), "arm_l": ((-0.5, 0.75, 0.55), (0.55, 0.65, 0.4)), "arm_r": ((0.5, 0.75, 0.5), (-0.6, 0.6, 0.45)), "curl_l": 0.35, "curl_r": 0.35,
                        "leg_l": ((-0.12, -0.25, -1), (-0.05, -0.2, -1)), "leg_r": ((0.14, 0.12, -1), (0.1, -0.55, -0.9)), "foot_l": (0, -0.1, -1), "foot_r": (0, -0.3, -1)}, face="calm", length=0, body=WOMAN, add=[tresses(0.8, 11, rise=-0.3), veil(length=2.3, wide=0.75, seed=12, rise=-0.15, off=(0, -0.05, -0.1))]),
    # Two who are being torn apart: one flies ahead and reaches back, the other hangs by the hand. See PAIRS in b11_wind.gd.
    "b11_leads": flying({"tilt": (74, -14, 0), "bend": (-22, -30, 0), "head": (-10, -58, 0), "arm_l": ((0.7, 0.25, 0.75), (0.5, 0.6, 0.7)), "arm_r": ((-0.75, 0.1, -0.7), (-0.35, -0.05, -1)), "curl_r": 0.6,
                         "leg_l": ((0.2, -0.2, -1), (0.1, 0.25, -1)), "leg_r": ((0.0, -0.7, -0.75), (0.1, 0.3, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.4, -1)}, face="fear", length=0.9, body={"muscle": 0.5}),
    "b11_follows": flying({"tilt": (58, 0, 10), "bend": (-26, 0, 0), "head": (-26, 0, 0), "arm_l": ((0.25, 0.4, 1), (0.05, 0.15, 1)), "arm_r": ((-0.8, -0.2, 0.25), (-0.6, -0.4, -0.6)), "curl_l": 0.6,
                           "leg_l": ((0.12, -0.5, -1), (0.05, 0.1, -1)), "leg_r": ((-0.12, -0.25, -1), (0, 0.45, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.4, -1)}, face="grief", length=0, body=WOMAN, add=[tresses(0.65, 14), veil(length=2.2, wide=0.8, seed=15)]),
    # An old king with his cloak full of wind and his arms spread.
    "b11_spread": flying({"tilt": (56, 0, -8), "bend": (-26, 0, 0), "head": (-28, -12, 0), "arm_l": ((1, 0.25, 0.1), (0.9, 0.5, -0.3)), "arm_r": ((-1, 0.1, 0.0), (-0.9, 0.4, -0.35)), "curl_l": 0.05, "curl_r": 0.05,
                          "leg_l": ((0.2, -0.5, -0.9), (0.1, 0.0, -1)), "leg_r": ((-0.14, -0.35, -1), (-0.1, 0.3, -1)), "foot_l": (0, 0.1, -1), "foot_r": (0, 0.3, -1)}, face="pain", wind=(0, 7.5, -7), length=1.7, body={"old": 0.8, "weight": 0.2}),
    # Minos sits at the entrance and sends each one down.
    "b11_minos": {"face": "stern", "beard": 0.16, "body": {"old": 0.6, "muscle": 0.9, "weight": 0.35, "height": 1.95}, "hair": "curly", "pose": {"bend": (16, 0, -4), "head": (18, 16, 0), "arm_l": ((0.55, -0.75, 0.35), (-0.15, -0.35, 1)), "arm_r": ((-0.6, -0.6, 0.55), (-0.25, 0.75, 0.75)), "curl_l": 0.75, "curl_r": 0.35,
                  "leg_l": ((0.42, -0.18, 1), (0.05, -1, 0.0)), "leg_r": ((-0.45, -0.12, 1), (-0.08, -1, -0.25)), "foot_l": (0.2, -0.1, 1), "foot_r": (-0.25, -0.15, 1)}, "cloth": {"kind": "cloak", "length": 0.74, "open": 0.8, "wind": (0, 0, -3)}, "add": [tail, crown], "faces": 16000},
}

# In a crowd nobody needs so many: tools/finale/b11_things.py makes plainer ones of these.
