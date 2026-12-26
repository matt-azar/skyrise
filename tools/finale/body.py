"""A human body that takes a pose, for the figures of the finale. See figures.py.

It is the base mesh of MakeHuman, with its skeleton and shapes, all CC0. They are fetched once
into ~/.cache/skyrise-tools/makehuman. Nothing of MakeHuman's own code is used.

The body stands on y = 0 and faces +Z, in meters, so its left hand is at +X. A pose says where limbs point, in the
space of the whole figure, which is easy to imagine and needs no angles:

  {"arm_l": (upper, lower), "leg_r": (thigh, shin)}   directions [x, y, z] of any length
  {"hand_l": direction, "foot_l": direction}          otherwise they follow the limb
  {"turn_l": degrees}                                 rolls the hand about the way it points, with half of it in the forearm
  {"bend": (forward, turn, side)}                     the back, in degrees over its whole length
  {"head": (forward, turn, side)}                     the head and neck, on top of that
  {"curl_l": 0 to 1}                                  the fingers, open to fist (0.25 if left out)
  {"tilt": (forward, turn, side)}                     the whole figure, such as (-90, 0, 0) on its back
  {"mouth": 0 to 1}                                   how far it is open
  {"face": "grief"}                                   one of FACES below, or a dictionary of units with their strength
"""
import functools
import json
import re
import urllib.request
from pathlib import Path

import numpy as np

CACHE = Path.home() / ".cache/skyrise-tools/makehuman"
SITE = "https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data/"
WHERE = {"base.obj": "3dobjs/base.obj", "default.mhskel": "rigs/default.mhskel", "default_weights.mhw": "rigs/default_weights.mhw",
         "face-poseunits.json": "poseunits/face-poseunits.json", "face-poseunits.bvh": "poseunits/face-poseunits.bvh"}

# What muscles of the face do. The names are MakeHuman's, and "Left" and "Right" are both meant where neither is named.
FACES = {
    "calm": {"UpperLidClosed": 0.25, "NasolabialDeepener": 0.2},
    "stern": {"BrowDown": 0.8, "UpperLidClosed": 0.25, "MouthPullDown": 0.5, "NasolabialDeepener": 0.5, "lowerLipUp": 0.3},
    "grief": {"InnerBrowUp": 1.3, "BrowDown": 0.45, "UpperLidClosed": 0.5, "LowerLidUp": 0.4, "MouthPullDown": 1.1, "lowerLipUp": 0.4, "NasolabialDeepener": 0.9},
    "weeping": {"InnerBrowUp": 1.3, "BrowDown": 0.7, "UpperLidClosed": 0.95, "LowerLidUp": 0.6, "MouthPullDown": 0.9, "MouthPullSide": 0.5, "UpperLipUp": 0.4, "NasolabialDeepener": 1.0, "CheekUp": 0.6},
    "anger": {"BrowDown": 1.4, "NoseWrinkler": 1.0, "UpperLidOpen": 0.4, "UpperLipUp": 0.7, "NasolabialDeepener": 1.0, "MouthPullDown": 0.5, "MouthPlatysma": 0.7},
    "fear": {"InnerBrowUp": 1.4, "OuterBrowUp": 0.8, "UpperLidOpen": 1.1, "MouthPullSide": 0.6, "MouthPlatysma": 0.8, "NasolabialDeepener": 0.4},
    "pain": {"BrowDown": 1.1, "InnerBrowUp": 0.8, "UpperLidClosed": 0.75, "LowerLidUp": 0.9, "NoseWrinkler": 0.7, "UpperLipUp": 0.7, "MouthPullSide": 0.7, "NasolabialDeepener": 1.2, "CheekUp": 0.8},
    "sleep": {"UpperLidClosed": 1.0, "MouthPullDown": 0.25, "InnerBrowUp": 0.2},
}


def _file(name):
    path = CACHE / name
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(urllib.request.urlopen(SITE + WHERE.get(name, ("targets/" if "/" in name else "targets/macrodetails/") + name), timeout=60).read())
    return path.read_text()


def _read_base():
    points, faces, group = [], {}, ""
    for line in _file("base.obj").splitlines():
        if line.startswith("v "):
            points.append([float(c) for c in line.split()[1:4]])
        elif line.startswith("g "):
            group = line[2:].strip()
        elif line.startswith("f "):
            faces.setdefault(group, []).append([int(c.split("/")[0]) - 1 for c in line.split()[1:5]])
    return np.array(points), faces


@functools.cache
def _target(name):
    rows = [line.split() for line in _file(name + ".target").splitlines() if line.strip() and not line.startswith("#")]
    return np.array([int(r[0]) for r in rows], int), np.array([[float(c) for c in r[1:4]] for r in rows], float).reshape(-1, 3)


BASE, GROUPS = _read_base()
_SKELETON = json.loads(_file("default.mhskel"))
_WEIGHTS = json.loads(_file("default_weights.mhw"))["weights"]


def turn(forward=0.0, around=0.0, side=0.0):
    """Leans forward (about X), turns to the figure's left (about Y) and leans to its right (about Z)."""
    a, b, c = np.radians([forward, around, side])
    x = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return y @ x @ z


def _onto(a, b):
    """The shortest turn that takes direction a to b."""
    a, b = a / np.linalg.norm(a), np.asarray(b, float) / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    if c < -0.9999:
        side = np.cross(a, [1, 0, 0] if abs(a[0]) < 0.9 else [0, 1, 0])
        side /= np.linalg.norm(side)
        return 2 * np.outer(side, side) - np.eye(3)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


def _about(line, degrees):
    line = line / np.linalg.norm(line)
    a = np.radians(degrees)
    k = np.array([[0, -line[2], line[1]], [line[2], 0, -line[0]], [-line[1], line[0], 0]])
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


def _toward(along, aim, degrees):
    """Turns a direction part of the way to another."""
    a, b = along / np.linalg.norm(along), aim / np.linalg.norm(aim)
    share = min(1.0, np.radians(degrees) / max(np.arccos(np.clip(a @ b, -1, 1)), 1e-6))
    return _onto(a, a * (1 - share) + b * share)


def _read_units():
    """How each bone of the face turns for each unit, as turning vectors in the space of the standing body."""
    from scipy.spatial.transform import Rotation
    names = json.loads(re.sub(r",\s*]", "]", _file("face-poseunits.json")))["framemapping"]
    head, motion = _file("face-poseunits.bvh").split("MOTION")
    bones = re.findall(r"(?:ROOT|JOINT)\s+(\S+)", head)
    rows = np.array([[float(c) for c in line.split()] for line in motion.splitlines()[3:] if line.strip()])
    units = {}
    for name, row in zip(names, rows):
        turns = Rotation.from_euler("XYZ", row[3:].reshape(-1, 3), degrees=True).as_rotvec()
        turns = np.stack([turns[:, 0], turns[:, 2], -turns[:, 1]], 1) # Its up is Z.
        units[name] = {bone: v for bone, v in zip(bones, turns) if np.linalg.norm(v) > 1e-4}
    return units


UNITS = _read_units()


def _expression(face):
    """The turns of the face's bones for a mix of units."""
    from scipy.spatial.transform import Rotation
    total = {}
    for name, strength in (FACES[face] if isinstance(face, str) else face).items():
        for unit in ([name] if name in UNITS else [side + name for side in ("Left", "Right")] if "Left" + name in UNITS else [name.replace("Mouth", "Mouth" + side) for side in ("Left", "Right")]):
            for bone, v in UNITS[unit].items():
                total[bone] = total.get(bone, 0) + v * strength
    return {bone: Rotation.from_rotvec(v).as_matrix() for bone, v in total.items()}


# Pairs of shapes that make one face differ from another: less, more, how much they vary, and where they lean.
_FEATURES = [
    ("nose/nose-hump-", "decr", "incr", 0.5, 0.15), ("nose/nose-volume-", "decr", "incr", 0.35, 0.0), ("nose/nose-scale-vert-", "decr", "incr", 0.35, 0.1),
    ("nose/nose-scale-horiz-", "decr", "incr", 0.3, 0.0), ("nose/nose-scale-depth-", "decr", "incr", 0.35, 0.2), ("nose/nose-curve-", "concave", "convex", 0.4, 0.1),
    ("nose/nose-point-", "down", "up", 0.4, -0.1), ("nose/nose-greek-", "decr", "incr", 0.3, 0.3), ("nose/nose-width3-", "decr", "incr", 0.3, 0.0),
    ("chin/chin-prominent-", "decr", "incr", 0.35, 0.15), ("chin/chin-width-", "decr", "incr", 0.4, 0.0), ("chin/chin-height-", "decr", "incr", 0.35, 0.0), ("chin/chin-bones-", "decr", "incr", 0.35, 0.2),
    ("cheek/*-cheek-bones-", "decr", "incr", 0.4, 0.35), ("cheek/*-cheek-volume-", "decr", "incr", 0.35, -0.2), ("cheek/*-cheek-inner-", "decr", "incr", 0.3, -0.1),
    ("forehead/forehead-scale-vert-", "decr", "incr", 0.35, 0.0), ("forehead/forehead-temple-", "decr", "incr", 0.3, -0.1), ("eyebrows/eyebrows-trans-", "backward", "forward", 0.25, 0.4),
    ("eyebrows/eyebrows-angle-", "down", "up", 0.35, 0.0), ("eyes/*-eye-scale-", "decr", "incr", 0.25, 0.15), ("eyes/*-eye-bag-", "decr", "incr", 0.35, 0.2), ("mouth/mouth-scale-horiz-", "decr", "incr", 0.35, 0.0),
    ("mouth/mouth-lowerlip-volume-", "decr", "incr", 0.35, 0.2), ("mouth/mouth-upperlip-volume-", "decr", "incr", 0.35, 0.1), ("mouth/mouth-laugh-lines-", "out", "in", 0.3, 0.2), ("ears/*-ear-scale-", "decr", "incr", 0.3, 0.0)]
_HEADS = ("oval", "round", "rectangular", "square", "triangular", "invertedtriangular", "diamond")


class Body:
    """One person. `weight` runs from -1 (starved) to 1 (heavy), and `muscle` from 0 to 1.
    `fat` adds a belly, thighs and loose flesh, up to 1 or a little over.
    `gaunt` sinks the eyes, cheeks, temples and belly of the starved, up to 1. `face` has more of MakeHuman's
    shapes and how much of each, such as {"expression/units/caucasian/eye-left-closure": 0.7}.
    With a `seed` the person has a face, an age and a build of their own. What is given is kept, or nearly."""

    def __init__(self, sex="male", old=None, weight=None, muscle=None, height=1.76, fat=0.0, seed=None, face=None, gaunt=0.0):
        points = BASE.copy()
        dice = np.random.default_rng(seed)
        if seed is None:
            old, weight, muscle = old or 0.0, weight or 0.0, muscle or 0.0
        else:
            near = lambda given, wide: given + dice.uniform(-wide, wide)
            old = np.clip(near(old, 0.08), 0, 1) if old is not None else dice.choice([0.05, 0.25, 0.5, 0.85], p=[0.3, 0.35, 0.22, 0.13]) + dice.uniform(-0.05, 0.1)
            weight = np.clip(near(weight, 0.1), -1, 1) if weight is not None else np.clip(dice.normal(-0.2, 0.28), -0.8, 0.6)
            muscle = np.clip(near(muscle, 0.08), 0, 1) if muscle is not None else dice.uniform(0.35, 0.85) * (1 if sex == "male" else 0.55)
        self.sex, self.old, self.weight, self.muscle = sex, old, weight, muscle

        def add(name, amount):
            if amount > 0.01:
                which, move = _target(name)
                points[which] += move * amount

        share = np.array([1.0, 0, 0]) if seed is None else dice.dirichlet((1.5, 0.55, 0.55))
        for age, a in (("young", 1 - old), ("old", old)):
            for people, amount in zip(("caucasian", "african", "asian"), share):
                add(f"{people}-{sex}-{age}", a * amount)
            for muscles, m in (("average", 1 - muscle), ("max", muscle)):
                for name, w in (("min", max(-weight, 0)), ("average", 1 - abs(weight)), ("max", max(weight, 0))):
                    add(f"universal-{sex}-{age}-{muscles}muscle-{name}weight", a * m * w)
        if seed is not None:
            strong = muscle * (1 if sex == "male" else 0.5)
            for name in ("torso/torso-muscle-pectoral-incr", "torso/torso-muscle-dorsi-incr", "stomach/stomach-tone-incr"):
                add(name, strong * 0.7)
            for name in ("upperarm-muscle", "upperarm-shoulder-muscle", "lowerarm-muscle", "upperleg-muscle", "lowerleg-muscle"):
                for side in "lr":
                    add(f"armslegs/{side}-{name}-incr", strong * 0.55)
            for i, amount in zip(dice.choice(len(_HEADS), 2, replace=False, p=np.array([0.2, 0.12, 0.17, 0.12, 0.08, 0.14, 0.17]) if sex == "male" else np.array([0.38, 0.17, 0.05, 0.02, 0.03, 0.2, 0.15])), (dice.uniform(0.3, 0.8), dice.uniform(0, 0.4))):
                add("head/head-" + _HEADS[i], amount)
            add("head/head-fat-decr", max(-weight, 0) * 0.7)
            add("head/head-age-incr", old * 0.6)
            for name, less, more, wide, lean in _FEATURES:
                if sex == "female": # Softer brows, noses and jaws.
                    lean, wide = -abs(lean) * 0.6 if name.split("/")[0] in ("eyebrows", "chin", "nose") else lean, wide * 0.75
                amount = np.clip(dice.normal(lean, wide), -1, 1)
                for one in ([name.replace("*", side) for side in "lr"] if "*" in name else [name]):
                    add(one + (more if amount > 0 else less), abs(amount) * dice.uniform(0.8, 1.0))
        for name, amount in (face or {}).items():
            add(name, amount)
        skin = np.unique(np.concatenate([np.ravel(f) for f in GROUPS["body"]]))
        low, high = points[skin, 1].min(), points[skin, 1].max()
        self.rest = (points - [0, low, 0]) * (height / (high - low))
        self.height = height
        self.joints = {name: self.rest[ids].mean(0) for name, ids in _SKELETON["joints"].items()}
        self.bones = _SKELETON["bones"]
        if fat:
            self._fatten(fat)
        if gaunt:
            self._starve(gaunt)
        self.order = []
        left = dict(self.bones)
        while left:
            for name in [n for n, b in left.items() if b["parent"] not in left]:
                self.order.append(name)
                del left[name]

    def _fatten(self, amount):
        """Flesh around the trunk and limbs, most at the belly and hips."""
        share = {kind: np.zeros(len(self.rest)) for kind in ("trunk", "thigh", "arm", "calf")}
        for bone, rows in _WEIGHTS.items():
            kind = "trunk" if bone.startswith(("spine", "pelvis", "breast", "root")) else "thigh" if bone.startswith("upperleg") else "arm" if bone.startswith(("upperarm", "lowerarm01")) else "calf" if bone.startswith("lowerleg") else ""
            if kind:
                for i, w in rows:
                    share[kind][int(i)] += w
        x, y, z = self.rest.T.copy()
        y = y * 1.76 / self.height
        lump = lambda at, wide: np.exp(-((y - at) / wide) ** 2)
        middle = np.interp(y, [0.8, 1.05, 1.4], [0.0, 0.02, -0.01])
        sides, front, back = 0.36 * lump(1.02, 0.2) + 0.12 * lump(1.32, 0.12), 0.85 * lump(1.03, 0.15) + 0.32 * lump(1.3, 0.09), 0.38 * lump(0.93, 0.13) + 0.15 * lump(1.2, 0.2)
        w = share["trunk"] * amount
        self.rest[:, 0] += w * x * sides
        self.rest[:, 2] += w * (z - middle) * np.where(z > middle, front, back)
        self.rest[:, 1] -= w * 0.05 * lump(1.0, 0.1) * (z > middle) # It hangs.
        for kind, ends, more in (("thigh", ("upperleg01", "lowerleg01"), 0.34), ("arm", ("upperarm01", "wrist"), 0.3), ("calf", ("lowerleg01", "foot"), 0.14)):
            for mark, side in ((".L", 1), (".R", -1)):
                a, b = self.head(ends[0] + mark), self.head(ends[1] + mark)
                q = self.rest - a
                t = np.clip(q @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                off = q - t[:, None] * (b - a)
                self.rest += off * (share[kind] * (x * side > 0) * amount * more * (1 - 0.6 * t))[:, None]

    def _starve(self, amount):
        """Skin that takes its shape from the bones."""
        size = self.height / 1.76
        x, y, z = self.rest.T.copy()
        lids = np.ones(len(self.rest), bool)
        for side in ("l", "r"):
            eye = np.unique(np.ravel(GROUPS[f"helper-{side}-eye"]))
            lids[eye] = False
            at = self.rest[eye].mean(0)
            out = np.sign(at[0])
            near = lambda dx, dy, wide, tall: np.exp(-(((x - at[0]) * out - dx) / wide / size) ** 2 - ((y - at[1] - dy) / tall / size) ** 2) * np.clip((z - at[2] + 0.05 * size) / (0.03 * size), 0, 1)
            socket = near(0.002, 0.001, 0.017, 0.012)
            self.rest[:, 2] -= amount * size * (0.011 * socket + 0.013 * near(0.010, -0.050, 0.017, 0.019)) * np.where(lids, 1.0, 0.75)
            self.rest[:, 2] += amount * size * (0.004 * near(0.0, 0.020, 0.022, 0.006) + 0.005 * near(0.014, -0.022, 0.016, 0.007)) * lids
            self.rest[:, 0] -= amount * size * out * (0.007 * near(0.030, -0.052, 0.02, 0.02) + 0.005 * near(0.034, 0.016, 0.014, 0.018)) * lids
        belly = np.exp(-(x / 0.13 / size) ** 2 - ((y - 1.07 * size) / 0.10 / size) ** 2) * (z > 0.02 * size)
        self.rest[:, 2] -= amount * 0.040 * size * belly
        for bones, less in ((("upperleg01", "lowerleg01"), 0.27), (("upperarm01", "lowerarm01"), 0.28), (("lowerarm01", "wrist"), 0.20), (("lowerleg01", "foot"), 0.24)):
            for mark in (".L", ".R"):
                rows = [row for name in (bones[0], bones[0].replace("01", "02")) for row in _WEIGHTS.get(name + mark, [])]
                share = np.zeros(len(self.rest))
                np.add.at(share, [int(i) for i, _ in rows], [w for _, w in rows])
                a, b = self.head(bones[0] + mark), self.head(bones[1] + mark)
                t = np.clip((self.rest - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
                self.rest -= (self.rest - a - t[:, None] * (b - a)) * (share * amount * less * np.sin(np.pi * np.clip(t, 0.08, 0.92)) ** 0.7)[:, None]

    def head(self, bone):
        return self.joints[self.bones[bone]["head"]]

    def tail(self, bone):
        return self.joints[self.bones[bone]["tail"]]

    def pose(self, how):
        """The posed points of the whole base mesh, and where each joint went."""
        aims, extra = {}, {}
        for side, mark in (("l", ".L"), ("r", ".R")):
            if f"arm_{side}" in how:
                upper, lower = how[f"arm_{side}"]
                aims["upperarm01" + mark] = ("upperarm01" + mark, "lowerarm01" + mark, upper)
                aims["lowerarm01" + mark] = ("lowerarm01" + mark, "wrist" + mark, lower)
                # The shoulder goes along with a raised arm.
                up = max(0.0, np.asarray(upper, float)[1] / np.linalg.norm(upper) + 0.2)
                extra["clavicle" + mark] = turn(0, 0, (24 if side == "l" else -24) * up)
            if f"leg_{side}" in how:
                upper, lower = how[f"leg_{side}"]
                aims["upperleg01" + mark] = ("upperleg01" + mark, "lowerleg01" + mark, upper)
                aims["lowerleg01" + mark] = ("lowerleg01" + mark, "foot" + mark, lower)
            if f"hand_{side}" in how:
                aims["wrist" + mark] = ("wrist" + mark, "finger3-1" + mark, how[f"hand_{side}"])
            if f"foot_{side}" in how:
                aims["foot" + mark] = ("foot" + mark, "toe2-1" + mark, how[f"foot_{side}"])
        back = np.array(how.get("bend", (0, 0, 0)), float)
        for bone in ("spine05", "spine04", "spine03", "spine02", "spine01"):
            extra[bone] = turn(*back / 5)
        neck = np.array(how.get("head", (0, 0, 0)), float)
        for bone, share in (("neck01", 0.2), ("neck02", 0.2), ("neck03", 0.2), ("head", 0.4)):
            extra[bone] = turn(*neck * share)
        if how.get("face"):
            extra.update(_expression(how["face"]))
        if "lids" in how: # 1 is shut.
            for mark in (".L", ".R"):
                extra["orbicularis03" + mark] = turn(how["lids"] * 26)
                extra["orbicularis04" + mark] = turn(how["lids"] * -7)
        if "mouth" in how:
            extra["jaw"] = turn(how["mouth"] * 26) @ extra.get("jaw", np.eye(3))
        turns, places = {}, {}
        for bone in self.order:
            parent = self.bones[bone]["parent"]
            if parent is None:
                turns[bone], places[bone] = turn(*how.get("tilt", (0, 0, 0))), self.head(bone).copy()
                continue
            r = turns[parent]
            places[bone] = places[parent] + r @ (self.head(bone) - self.head(parent))
            if bone in extra:
                r = r @ extra[bone]
            if bone in aims:
                a, b, way = aims[bone]
                r = _onto(r @ (self.head(b) - self.head(a)), way) @ r
            if bone[:-2] in ("lowerarm02", "wrist") and how.get(f"turn_{bone[-1].lower()}"):
                end = self.head(f"finger3-1{bone[-2:]}" if bone.startswith("wrist") else f"wrist{bone[-2:]}")
                r = _about(r @ (end - self.head(bone)), how[f"turn_{bone[-1].lower()}"] / 2) @ r
            if bone.startswith("finger"):
                side = "l" if bone.endswith(".L") else "r"
                curl = how.get(f"curl_{side}", 0.25)
                digit, part = int(bone[6]), int(bone[8])
                if curl < 0.8: # No hand holds its fingers all alike.
                    curl *= 0.7 + 0.12 * digit
                if digit > 1:
                    # About the line across the knuckles.
                    line = r @ (self.head(f"finger5-1{bone[-2:]}") - self.head(f"finger2-1{bone[-2:]}"))
                    r = _about(line, curl * (70 if part == 1 else 85) * (1 if side == "l" else -1)) @ r
                else:
                    across = r @ (self.head(f"finger2-1{bone[-2:]}") - self.head(bone))
                    if part > 1:
                        r = _toward(r @ (self.tail(bone) - self.head(bone)), across, curl * 45) @ r
            turns[bone] = r
        total, moved = np.zeros(len(self.rest)), np.zeros_like(self.rest)
        for bone, rows in _WEIGHTS.items():
            ids = np.array([int(r[0]) for r in rows])
            if len(ids) == 0:
                continue
            w = np.array([r[1] for r in rows], float)
            moved[ids] += w[:, None] * ((self.rest[ids] - self.head(bone)) @ turns[bone].T + places[bone])
            total[ids] += w
        ok = total > 1e-6
        moved[ok] /= total[ok, None]
        moved[~ok] = self.rest[~ok]
        self.at, self.turned = places, turns
        return moved


def triangles(*groups):
    quads = np.array([q for g in groups for q in GROUPS[g] if len(q) == 4])
    return np.concatenate([quads[:, [0, 1, 2]], quads[:, [0, 2, 3]]])
