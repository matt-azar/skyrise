#!/usr/bin/env python3
"""The trees that were people, the beasts of B16, and Geryon.

  tools/finale/b16_beasts.py [PART ...] [--look]     --look also draws each, in out/figures/

They are worked in clay, as B12's hound is (land/b12_hound.py), and bodies from body.py are pressed into it.
Models are art/models/finale_rock/b16_<part>.glb, with a plainer <part>_far for those that stand in crowds.

  tree_0 to 3     thorn trees with a body in the trunk
  harpy_a, b      one with folded wings, one with them raised. Their claws are at the origin
  centaur_bow, centaur_chiron, centaur_stand, minotaur
  geryon_body     straight, looking to +Z: neck, breast, the trunk and the forked tail. A shader bends it
  geryon_head     from the neck, at the origin
  geryon_arm      the left one, from the shoulder. The other is its mirror
  cord            coiled, hanging from the origin

In the points' colors, red is how open a place is and green what kind it is: hair, feathers or claws 1, skin 0.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import b12_hound as hound
from b12_hound import V, _biggest
from body import Body, triangles
from rock import noise, write

HAIR = 1


class Clay(hound.Clay):
    def __init__(self, *how):
        super().__init__(*how)
        self.twigs = [] # Branches too thin for the clay: (path, radii, how far from the trunk).

    def with_twigs(self, v, n, c, f, plain):
        vs, ns, cs, fs, count = [v], [n], [c], [f], len(v)
        for path, radii, depth in self.twigs:
            if plain and depth > 1:
                continue
            sides = 3 if plain or depth > 1 else 5
            a = np.arange(sides) / sides * 2 * np.pi
            path, radii = np.array(path), np.array(radii)
            if plain and len(path) > 2:
                path, radii = path[[0, len(path) // 2, -1]], radii[[0, len(path) // 2, -1]] * 1.25
            way = np.gradient(path, axis=0)
            way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
            side = np.cross(way, [0.31, 0.5, 0.81])
            side /= np.linalg.norm(side, axis=1, keepdims=True)
            up = np.cross(way, side)
            out = side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None]
            vs.append((path[:, None] + out * radii[:, None, None]).reshape(-1, 3))
            ns.append(out.reshape(-1, 3))
            cs.append(np.tile([0.8, 0, 0, 1], (len(path) * sides, 1)))
            i, s = np.meshgrid(np.arange(len(path) - 1), np.arange(sides), indexing="ij")
            p, q = (i * sides + s).ravel() + count, (i * sides + (s + 1) % sides).ravel() + count
            fs.append(np.concatenate([np.column_stack([p, q, q + sides]), np.column_stack([p, q + sides, p + sides])]))
            count += len(path) * sides
        return np.concatenate(vs), np.concatenate(ns), np.concatenate(cs), np.concatenate(fs)

    def press(self, mesh, k=0.06, mark=0):
        """Joins a mesh of a body to the clay. `mesh` is points and triangles."""
        v, f = mesh
        corners = v[f]
        out = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        size = np.linalg.norm(out, axis=1)
        out = out / np.maximum(size, 1e-12)[:, None]
        # Points all over it, closer than the clay is fine.
        dice = np.random.default_rng(1)
        many = np.maximum(1, np.ceil(size / 2 / (self.cell * 0.55) ** 2)).astype(int)
        which = np.repeat(np.arange(len(f)), many)
        a, b = dice.random((2, len(which)))
        over = a + b > 1
        a[over], b[over] = 1 - a[over], 1 - b[over]
        points = corners[which, 0] + a[:, None] * (corners[which, 1] - corners[which, 0]) + b[:, None] * (corners[which, 2] - corners[which, 0])
        tree, normals = cKDTree(points), out[which]
        low, high = v.min(0) - 0.25, v.max(0) + 0.25
        i0 = np.clip(((low - self.low) / self.cell).astype(int), 0, self.count)
        i1 = np.clip(((high - self.low) / self.cell).astype(int) + 1, 0, self.count)
        where = tuple(slice(i, j) for i, j in zip(i0, i1))
        p = self.points(where)
        far, near = tree.query(p.reshape(-1, 3), k=5, distance_upper_bound=0.4, workers=2)
        lost = near[:, 0] == len(points)
        near[near == len(points)] = 0
        way = p.reshape(-1, 1, 3) - points[near]
        side = ((way * normals[near]).sum(2) / np.maximum(far, 1e-6) ** 0.5 * np.isfinite(far)).sum(1)
        d = np.where(lost, 0.4, np.where(side < 0, -1, 1) * np.where(np.isfinite(far[:, 0]), far[:, 0], 0.4))
        self.put(d.reshape(p.shape[:3]).astype(np.float32), where, k, mark)

    def model(self, name, faces, look=False, far=0):
        import fast_simplification
        from skimage.measure import marching_cubes
        self.true()
        for axis in range(3):
            for end in (0, -1):
                edge = [slice(None)] * 3
                edge[axis] = end
                self.d[tuple(edge)] = np.maximum(self.d[tuple(edge)], self.cell)
        all_v, all_f, _, _ = marching_cubes(self.d, 0.0)
        all_v = (all_v * self.cell + self.low).astype(np.float32)
        all_f = _biggest(all_v, all_f[:, ::-1].astype(np.int32))
        mark = gaussian_filter((self.kind == HAIR).astype(np.float32), 0.8)
        for id_, count in ((name, faces), (name + "_far", far)):
            if not count:
                continue
            v, f = fast_simplification.simplify(all_v, all_f, target_reduction=max(0, 1 - count / len(all_f)), agg=5)
            n = self.out(v, self.cell * 0.9)
            a, b, c_ = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
            if (np.cross(b - a, c_ - a) * n[f[:, 0]]).sum(1).mean() < 0:
                f = f[:, ::-1]
            open_ = np.ones(len(v))
            for reach, amount in ((1.5, 0.2), (3.5, 0.24), (9, 0.24), (22, 0.24)):
                open_ -= amount * np.clip(1 - self.at(v + n * reach * self.cell) / (reach * self.cell), 0, 1)
            c = np.ones((len(v), 4))
            c[:, 0] = np.clip(open_, 0.03, 1)
            c[:, 1] = map_coordinates(mark, ((v - n * self.cell * 0.5 - self.low) / self.cell).T, order=1, mode="nearest")
            c[:, 2] = 0
            if self.twigs:
                v, n, c, f = self.with_twigs(v, n, c, f, id_ != name)
            size = write("b16_" + id_, [("part_0", v, n, c, f)])
            print(f"b16_{id_}: {len(f)} triangles, {size // 1024} KB, {v.min(0).round(2)} to {v.max(0).round(2)}", flush=True)
            if look:
                hound.draw("b16_" + id_, v, n, c, f)
                (hound.ROOT / f"out/figures/b12_b16_{id_}.png").rename(hound.ROOT / f"out/figures/b16_{id_}.png")


def person(pose, size=1.0, at=(0, 0, 0), yaw=0.0, **kind):
    """A posed body as a mesh, and where its joints are. `at` is where the hips go."""
    body = Body(**kind)
    v = body.pose(pose)
    f = np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")])
    hips = (body.at["upperleg01.L"] + body.at["upperleg01.R"]) / 2
    a = np.radians(yaw)
    spin = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    move = lambda p: (np.asarray(p) - hips) * size @ spin.T + np.array(at, float)
    used = np.unique(f)
    joints = {name: move(p) for name, p in body.at.items()}
    joints["crown"] = move(v[used][v[used][:, 1].argmax()])
    return (move(v), f), joints


def unit(w):
    return np.asarray(w, float) / max(np.linalg.norm(w), 1e-9)


# --- The wood.

def grow(c, dice, at, way, long, thick, depth=0, up=0.25, ends=None):
    """A branch that turns at every knot, with others on it, and thorns."""
    steps = 5 if depth < 2 else 3
    path, p, w = [np.array(at, float)], np.array(at, float), unit(way)
    for i in range(steps):
        w = unit(w + dice.normal(0, 0.36, 3) + [0, up, 0])
        p = p + w * long / steps * dice.uniform(0.75, 1.25)
        path.append(p)
    radii = np.maximum(thick * np.linspace(1, 0.34, steps + 1) * (1 + 0.16 * dice.uniform(-1, 1, steps + 1)), 0.011)
    radii[-1] = 0.007
    if depth == 0:
        c.bar(path[:3], radii[:3], 0.05)
        c.twigs.append((path[1:], radii[1:] * 1.02, depth))
    else:
        c.twigs.append((path, radii, depth))
    for i in range(1, steps + 1):
        way_ = unit(path[i] - path[i - 1])
        if depth < 3 and long > 0.3 and dice.random() < (1.0, 0.75, 0.4)[depth]:
            for _ in range(1 if dice.random() < 0.85 else 2):
                side = unit(np.cross(way_, dice.normal(0, 1, 3)))
                grow(c, dice, path[i], way_ * 0.75 + side * 0.9, long * dice.uniform(0.45, 0.75), radii[i] * 0.8, depth + 1, up * 0.8)
        for _ in range(2 if depth == 0 else 1 if depth == 1 else 0):
            t = dice.random()
            side = unit(np.cross(way_, dice.normal(0, 1, 3)) + way_ * 0.35)
            root = path[i - 1] * (1 - t) + path[i] * t
            c.twigs.append(([root, root + side * dice.uniform(0.07, 0.17)], (0.012, 0.001), 3)) if depth < 2 else None


TREES = [
    # Bent back, both arms flung up.
    {"body": {"weight": -0.4, "muscle": 0.7}, "pose": {"bend": (-22, 24, 10), "head": (-30, 20, 0), "mouth": 1.0, "arm_l": ((0.7, 0.9, 0.1), (0.35, 1, 0.3)), "arm_r": ((-0.8, 0.55, 0.3), (-0.3, 1, -0.1)), "leg_l": ((0.1, -1, 0.06), (-0.05, -1, 0)), "leg_r": ((-0.06, -1, -0.1), (0.06, -1, -0.05))}, "lean": (0.25, 0, -0.2)},
    # A woman turned aside, one arm over her face.
    {"body": {"sex": "female"}, "pose": {"bend": (8, -34, 14), "head": (26, -20, 0), "arm_l": ((0.5, 0.75, 0.45), (-0.85, 0.35, 0.25)), "arm_r": ((-1, 0.15, -0.35), (-0.75, 0.75, -0.2)), "leg_l": ((0.12, -1, 0.12), (-0.08, -1, -0.12)), "leg_r": ((-0.02, -1, 0.02), (0.04, -1, 0))}, "lean": (-0.3, 0, 0.1)},
    # Bowed down under his own branches.
    {"body": {"old": 0.7, "weight": -0.4}, "pose": {"tilt": (14, 0, 0), "bend": (42, 10, -8), "head": (4, 14, 0), "mouth": 0.6, "arm_l": ((0.9, 0.1, 0.5), (0.55, -0.35, 0.8)), "arm_r": ((-0.8, 0.45, 0.2), (-0.7, 0.8, 0.3)), "leg_l": ((0.1, -1, 0.0), (-0.02, -1, -0.1)), "leg_r": ((-0.12, -1, 0.1), (0.08, -1, -0.1))}, "lean": (0.0, 0, 0.35)},
    # Stretched out thin, the head hanging to one side.
    {"body": {"weight": -0.8, "height": 1.84}, "pose": {"bend": (-4, -10, -16), "head": (20, 0, -34), "arm_l": ((0.95, 0.35, -0.2), (0.9, 0.55, 0.0)), "arm_r": ((-0.45, 1, -0.1), (-0.1, 1, 0.2)), "leg_l": ((0.05, -1, 0.05), (-0.04, -1, 0)), "leg_r": ((-0.05, -1, -0.03), (0.05, -1, 0.02))}, "lean": (-0.1, 0, -0.3)},
]


def tree(i, look):
    how = TREES[i]
    dice = np.random.default_rng(160 + i)
    c = Clay((-2.5, -0.5, -2.5), (2.5, 4.9, 2.5), 0.025)
    size = 1.36
    mesh, at = person(how["pose"], size, (0, 1.5, 0), **how["body"])
    c.press(mesh, 0.05)
    # The legs are one trunk already, twisted, on roots that hold the ground like hands.
    lean = V(*how["lean"])
    foot, hips = V(0, 0, 0) - lean * 0.6, V(0, 1.02, 0)
    for s in range(4):
        path, a0 = [], s * np.pi / 2 + dice.uniform(-0.3, 0.3)
        for t in np.linspace(0, 1, 7):
            a = a0 + t * 2.1
            wide = 0.30 * (1 - t) ** 2 + 0.13
            path.append(foot * (1 - t) + hips * t + [np.cos(a) * wide, 0, np.sin(a) * wide * 0.85])
        c.bar(path, np.linspace(0.2, 0.05, 7) * dice.uniform(0.8, 1.15), 0.09)
    c.bar([foot, hips - [0, 0.3, 0]], (0.3, 0.17), 0.12)
    for s in range(9):
        a = s * 0.7 + dice.uniform(-0.25, 0.25)
        p, path, way = foot + [np.cos(a) * 0.2, 0.32, np.sin(a) * 0.2], [], a
        for t in range(6):
            path.append(p.copy())
            way += dice.normal(0, 0.4)
            p = p + [np.cos(way) * 0.27, [-0.17, -0.1, 0.03, -0.09, -0.12, -0.1][t], np.sin(way) * 0.27]
        c.bar(path, np.array([0.17, 0.12, 0.085, 0.06, 0.04, 0.025]) * dice.uniform(0.7, 1.25), 0.07)
    # The arms go on as branches, and so does the hair.
    for side, much in (("L", 1.0), ("R", 0.9)):
        hand, elbow = at[f"finger3-1.{side}"], at[f"lowerarm01.{side}"]
        way = unit(hand - elbow)
        c.bar([at[f"upperarm01.{side}"], elbow, at[f"wrist.{side}"], hand + way * 0.1], (0.085, 0.066, 0.05, 0.05), 0.05)
        for k in range(2):
            grow(c, dice, hand + way * 0.04, way + dice.normal(0, 0.3, 3), 1.35 * much * (1 - 0.3 * k), 0.05, 0)
        grow(c, dice, elbow, unit(elbow - at[f"upperarm01.{side}"]) + [0, 0.5, 0], 1.0 * much, 0.05, 1)
    skull = at["head"] + (at["crown"] - at["head"]) * 0.6
    back = unit(skull - at["neck01"])
    for k in range(3):
        grow(c, dice, skull + dice.normal(0, 0.05, 3) - [0, 0, 0.05], back + dice.normal(0, 0.45, 3) + [0, 0.35, -0.25], 1.15, 0.05, 0, 0.3)
    for k in range(3):
        root = at["spine02"] * (1 - k * 0.3) + at["spine04"] * k * 0.3
        grow(c, dice, root - [0, 0, 0.08], dice.normal(0, 0.5, 3) + [0, 0.5, -1.0], 1.3, 0.07, 0, 0.35)
    for _ in range(9): # Knots.
        a, y = dice.uniform(0, 6.28), dice.uniform(0.2, 1.0)
        p = foot * (1 - y / 1.02) + [np.cos(a) * 0.24, y, np.sin(a) * 0.22]
        c.egg(p, V(1, 1, 1) * dice.uniform(0.07, 0.13), 0.05)
        c.egg(p + [np.cos(a) * 0.09, 0, np.sin(a) * 0.09], 0.045, 0.03, cut=True)
    # Bark: long furrows that wind round it, deep below and shallow on the breast and face.
    def bark(p):
        a = np.arctan2(p[:, 2] - foot[2] * np.clip(1 - p[:, 1] / 1.6, 0, 1), p[:, 0] - foot[0] * np.clip(1 - p[:, 1] / 1.6, 0, 1))
        wave = np.abs(np.sin(a * 7 + p[:, 1] * 5.0 + 2.6 * noise(p * [1, 0.45, 1], 0.5, 4, 2)))
        face = np.exp(-(np.linalg.norm(p - skull, axis=1) / 0.3) ** 4)
        deep = np.interp(p[:, 1], [0, 1.0, 1.7, 2.4], [1.0, 0.9, 0.42, 0.34]) * (1 - 0.75 * face)
        return deep * (0.034 * (wave ** 0.55 - 0.7) + 0.014 * noise(p * [1, 0.3, 1], 0.12, 9, 2))
    c.push(bark, 0.12)
    c.model(f"tree_{i}", 11000, look, far=700)
    if i == 1: # The twig that breaks off, along +Z.
        dice = np.random.default_rng(5)
        t = Clay((-0.4, -0.4, -0.1), (0.4, 0.4, 0.9), 0.008)
        t.bar([(0, 0, 0), (0.03, 0.02, 0.2), (-0.02, 0.06, 0.42), (0.03, 0.05, 0.62)], (0.021, 0.017, 0.013, 0.007), 0.01)
        for z in (0.12, 0.2, 0.27, 0.36, 0.42, 0.52):
            side = unit(V(*dice.normal(0, 1, 2), 0.5))
            t.bar([V(0, 0.03, z), V(0, 0.03, z) + side * 0.12, V(0, 0.03, z) + side * 0.17 + [0, 0.03, 0.07]], (0.011, 0.009, 0.005), 0.01)
        t.model("twig", 1600, look)


# --- Harpies. "Broad wings have they, and necks and faces human, and feet with claws, and their great bellies fledged."

def wing(c, root, elbow, wrist, tip, drop, side, dice, spread=1.0):
    """Coverts on the arm of the wing and long quills that hang from it."""
    arm = np.array([root, elbow, wrist, tip], float)
    c.bar(arm, (0.075, 0.05, 0.04, 0.02), 0.05, HAIR)
    for row, (count, long, thick) in enumerate(((16, 0.95, 0.056), (17, 0.55, 0.052), (18, 0.32, 0.046), (20, 0.17, 0.04))):
        for i in range(count):
            t = i / (count - 1)
            s = 0.12 + t * 2.88
            k = min(int(s), 2)
            p = arm[k] * (1 - s + k) + arm[k + 1] * (s - k) + ([0, 0.05, 0] if row == 3 else [0, 0, 0])
            way = unit(np.array(drop) * (1 - t * 0.55 * spread) + unit(arm[3] - arm[2]) * t * 1.5 * spread + dice.normal(0, 0.04, 3))
            l = long * (0.8 + 0.5 * np.sin(np.pi * (0.25 + 0.6 * t)))
            out = V(*side) * (0.03 * row)
            c.bar([p + out, p + out + way * l * 0.5 + V(*side) * 0.02, p + out + way * l], (thick * 0.8, thick * 1.15, 0.02), 0.012, HAIR, flat=0.32, side=side)


def harpy(kind, look):
    dice = np.random.default_rng(30)
    c = Clay((-1.75, -0.95, -1.35), (1.75, 1.75, 0.85), 0.018)
    turned = 26 if kind == "a" else -30
    mesh, at = person({"tilt": (16, 0, 0), "bend": (10, 0, 0), "head": (-4 if kind == "a" else -24, turned, 0), "mouth": 0.0 if kind == "a" else 0.9, "arm_l": ((0.35, -0.6, -0.9), (-0.2, -0.6, -1)), "arm_r": ((-0.35, -0.6, -0.9), (0.2, -0.6, -1)), "leg_l": ((0.15, -0.5, 0.6), (0, -0.5, -1)), "leg_r": ((-0.15, -0.5, 0.6), (0, -0.5, -1))},
                      0.86, (0, 0.42, -0.1), sex="female", old=0.25, weight=0.2)
    c.press(mesh, 0.03)
    c.egg(V(0, 0.44, -0.1), V(0.27, 0.38, 0.31), 0.1, (18, 0, 0), mark=HAIR) # The great belly.
    c.bar([(0, 0.42, -0.25), (0, 0.18, -0.6), (0, 0.0, -0.95)], (0.2, 0.13, 0.05), 0.1, HAIR)
    for i in range(7): # Tail.
        a = (i - 3) * 0.13
        c.bar([(np.sin(a) * 0.1, 0.18, -0.6), (np.sin(a) * 0.55, -0.12 - 0.03 * abs(i - 3), -1.2)], (0.06, 0.05), 0.012, HAIR, flat=0.35, side=(0, 1, -0.5))
    for s in (1, -1): # Legs, scaled, and claws round the branch.
        c.bar([(0.13 * s, 0.32, 0.02), (0.15 * s, 0.14, 0.1), (0.13 * s, 0.03, 0.0)], (0.12, 0.055, 0.045), 0.05)
        for a in (-0.35, 0.0, 0.35, 3.14):
            w = V(np.sin(a) * 0.8, 0, np.cos(a))
            p = V(0.13 * s, 0.03, 0.0)
            c.bar([p, p + w * 0.1 + [0, 0.02, 0], p + w * 0.17 + [0, -0.03, 0], p + w * 0.17 + [0, -0.12, 0]], (0.04, 0.036, 0.028, 0.006), 0.02)
    down = lambda p: np.column_stack([p[:, 0] * 0.4, np.full(len(p), -1.0), -0.35 + 0 * p[:, 0]])
    c.fur(down, lambda p: ((p[:, 1] < 0.72) & (p[:, 1] > 0.15) & (np.abs(p[:, 0]) < 0.36) & (p[:, 2] > -0.5)) * 1.0, 0.15, 0.045, 3, curl=0.1, lift=0.45, flat=0.5)
    for s in (1, -1):
        side = V(s, 0, 0.15)
        shoulder = V(0.17 * s, 0.92, -0.24)
        if kind == "a": # Folded, like a cloak.
            wing(c, shoulder, shoulder + [0.24 * s, 0.1, -0.12], shoulder + [0.27 * s, -0.22, 0.14], shoulder + [0.24 * s, -0.62, -0.16], (0.03 * s, -1, -0.42), side, dice, 0.35)
        else:
            wing(c, shoulder, shoulder + [0.5 * s, 0.34, -0.2], shoulder + [0.92 * s, 0.52, -0.1], shoulder + [1.36 * s, 0.3, -0.24], (0.12 * s, -1, -0.3), (0.12 * s, 0.15, 1), dice, 1.0)
    skull = at["head"] + (at["crown"] - at["head"]) * 0.55
    look_ = unit(V(np.sin(np.radians(turned)), 0, np.cos(np.radians(turned))))
    for i in range(46): # Long hair, matted.
        a = dice.uniform(-2.3, 2.3) + np.pi
        w = look_ * np.cos(a) + np.cross(V(0, 1, 0), look_) * np.sin(a)
        p = skull + w * 0.085 + [0, dice.uniform(0.02, 0.1), 0]
        path = [p, p + w * 0.05 + [0, -0.1, 0], p + w * 0.06 + dice.normal(0, 0.03, 3) + [0, -0.24, 0], p + w * 0.09 + dice.normal(0, 0.05, 3) + [0, -0.4, 0]]
        c.bar(path, (0.024, 0.026, 0.02, 0.007), 0.015, HAIR)
    c.model(f"harpy_{kind}", 16000, look)


# --- Centaurs.

def horse(c, lifted):
    c.bar([(0, 1.24, 0.28), (0, 1.17, -0.3), (0, 1.22, -0.95), (0, 1.24, -1.3)], (0.33, 0.345, 0.32, 0.31), 0.18)
    c.egg(V(0, 1.2, 0.42), V(0.27, 0.36, 0.28), 0.14) # Breast.
    c.egg(V(0.15, 1.24, -1.28), V(0.2, 0.33, 0.34), 0.12, both=True) # Croup.
    c.egg(V(0.2, 1.12, 0.3), V(0.14, 0.3, 0.2), 0.1, both=True)
    for s in (1, -1):
        c.egg(V(0.24 * s, 1.36, 0.12), V(0.12, 0.3, 0.14), 0.05, (-28, 0, 0)) # Shoulder blade.
        c.egg(V(0.27 * s, 1.06, -1.2), V(0.12, 0.26, 0.2), 0.06, (16, 0, 0))
        c.groove([(0.36 * s, 1.5, -0.98), (0.4 * s, 1.2, -0.96), (0.32 * s, 0.95, -0.95)], (0.02, 0.045, 0.02), 0.08)
        c.groove([(0.34 * s, 1.45, -0.05), (0.38 * s, 1.15, -0.06), (0.3 * s, 0.93, 0.02)], (0.02, 0.04, 0.02), 0.07)
        for i in range(6):
            q = -0.22 - i * 0.115
            c.groove([(0.31 * s, 1.36, q), (0.375 * s, 1.18, q - 0.03), (0.3 * s, 0.98, q - 0.02)], (0.005, 0.017, 0.005), 0.03)
    legs = [("front", 1), ("front", -1), ("hind", 1), ("hind", -1)]
    for i, (which, s) in enumerate(legs):
        x, up = 0.19 * s, i == lifted
        if which == "front":
            path = [(x, 1.1, 0.34), (x, 0.72, 0.4 if not up else 0.72), (x, 0.63, 0.41 if not up else 0.78), (x, 0.2, 0.4 if not up else 0.5), (x, 0.09, 0.44 if not up else 0.36)]
            radii = (0.15, 0.078, 0.082, 0.045, 0.055)
        else:
            path = [(x, 1.12, -1.3), (x, 0.84, -1.16 if not up else -1.05), (x, 0.62, -1.5 if not up else -1.42), (x, 0.55, -1.52 if not up else -1.42), (x, 0.2, -1.45 if not up else -1.12), (x, 0.09, -1.39 if not up else -1.12)]
            radii = (0.22, 0.13, 0.076, 0.078, 0.047, 0.055)
        c.bar(path, radii, 0.05)
        end = V(*path[-1])
        c.bar([end + [0, 0.06, 0], end + ([0, -0.08, 0.035] if not up else [0, -0.05, -0.09])], (0.056, 0.082), 0.015) # Hoof.
        c.egg(end + [0, 0.1, -0.045], V(0.05, 0.07, 0.05), 0.03, mark=HAIR)
    dice = np.random.default_rng(8)
    for i in range(16): # Tail.
        o = dice.normal(0, 0.035, 3)
        c.bar([V(0, 1.4, -1.55) + o * 0.5, V(0, 1.32, -1.78) + o, V(0.02, 0.9, -1.88) + o * 1.8, V(0.05, 0.42, -1.8) + o * 2.6], (0.045, 0.045, 0.036, 0.008), 0.02, HAIR)


def muscles(c, seed):
    c.push(lambda p: 0.013 * noise(p, 0.28, seed, 3), 0.12)


def mane(c, at, dice, count=60, long=0.3, face=V(0, 0, 1), beard=0.0):
    skull = at["head"] + (at["crown"] - at["head"]) * 0.5
    right = np.cross(V(0, 1, 0), face)
    for i in range(count):
        a = np.pi + dice.uniform(-2.0, 2.0)
        w = face * np.cos(a) + right * np.sin(a)
        p = skull + w * 0.1 + [0, dice.uniform(-0.02, 0.13), 0]
        c.bar([p, p + w * 0.05 + [0, -0.08 * long / 0.3, 0], p + w * 0.05 + dice.normal(0, 0.035, 3) + [0, -long, 0]], (0.02, 0.022, 0.006), 0.012, HAIR)
    if beard:
        chin = at["head"] + face * 0.115 - [0, 0.015, 0]
        for i in range(34):
            p = chin + right * dice.uniform(-0.07, 0.07) + face * dice.uniform(-0.05, 0.02)
            c.bar([p, p + face * 0.025 + dice.normal(0, 0.015, 3) - [0, beard * 0.5, 0], p + dice.normal(0, 0.02, 3) - [0, beard, 0]], (0.022, 0.022, 0.006), 0.012, HAIR)


LEGS_IN = {"leg_l": ((0.05, -0.55, -0.8), (0, 0.3, -1)), "leg_r": ((-0.05, -0.55, -0.8), (0, 0.3, -1))}


def centaur(kind, look):
    dice = np.random.default_rng(12)
    c = Clay((-0.95, -0.1, -2.25), (0.95 if kind != "bow" else 1.2, 2.95, 1.65), 0.02)
    horse(c, {"bow": -1, "chiron": 0, "stand": 3}[kind])
    pose = {"bow": {"bend": (-4, -42, 0), "head": (2, 36, 0), "arm_l": ((0.28, 0.06, 1), (0.02, 0.04, 1)), "arm_r": ((-0.9, 0.12, -0.35), (0.55, 0.12, 0.95)), "curl_l": 0.9, "curl_r": 0.9},
            "chiron": {"bend": (6, 0, 0), "head": (14, 12, 0), "arm_l": ((0.45, -0.95, 0.25), (-0.15, 0.1, 1)), "arm_r": ((-0.45, -0.7, 0.5), (0.62, 0.85, 0.2)), "curl_l": 0.9, "curl_r": 0.85},
            "stand": {"bend": (2, 20, 0), "head": (6, -26, 0), "arm_l": ((0.5, -0.9, 0.15), (0.05, -0.55, 0.85)), "arm_r": ((-0.55, -0.85, -0.2), (0.25, -0.8, 0.5)), "curl_l": 0.95, "curl_r": 0.3}}[kind]
    mesh, at = person({**LEGS_IN, **pose}, 1.12, (0, 1.42, 0.42), muscle=1.0, old=0.65 if kind == "chiron" else 0.1)
    c.press(mesh, 0.05)
    turned = np.radians({"bow": -6, "chiron": 12, "stand": -6}[kind])
    mane(c, at, dice, 60, 0.36 if kind == "chiron" else 0.22, V(np.sin(turned), 0, np.cos(turned)), 0.42 if kind == "chiron" else 0.14)
    grip = at["finger3-1.L"]
    if kind == "bow":
        # The bow stands across the arm, and the string comes back to the cheek.
        nock = at["finger3-1.R"] + [0.02, 0, 0]
        way = unit(grip - nock)
        for s in (1, -1):
            up = V(0, s, 0)
            c.bar([grip, grip + up * 0.3 + way * 0.03, grip + up * 0.62 - way * 0.12, grip + up * 0.82 - way * 0.3, grip + up * 0.9 - way * 0.28], (0.032, 0.034, 0.028, 0.019, 0.016), 0.02)
            c.twigs.append(([grip + up * 0.86 - way * 0.3, nock], (0.006, 0.006), 0))
        c.twigs.append(([nock, grip + way * 0.24], (0.01, 0.01), 0))
        c.bar([grip + way * 0.18, grip + way * 0.24, grip + way * 0.36], (0.016, 0.034, 0.006), 0.0)
    elif kind == "chiron": # "An arrow took, and with the notch backward upon his jaws he put his beard."
        hand = at["finger3-1.R"]
        c.twigs.append(([hand + V(0.12, 0.09, 0.02), hand - V(0.75, 0.42, 0.05)], (0.011, 0.011), 0))
        c.bar([hand - V(0.7, 0.39, 0.05), hand - V(0.86, 0.48, 0.05)], (0.035, 0.006), 0.0)
        for s in (1, -1):
            c.bar([grip, grip + V(0, 0.45 * s, 0.1), grip + V(0, 0.8 * s, -0.1), grip + V(0, 0.92 * s, -0.06)], (0.033, 0.034, 0.024, 0.016), 0.02)
        c.twigs.append(([grip + V(0, 0.88, -0.07), grip + V(0, -0.88, -0.07)], (0.006, 0.006), 0))
    else:
        for s in (1, -1):
            c.bar([grip, grip + V(0, 0.42 * s, 0.12), grip + V(0, 0.76 * s, -0.08), grip + V(0, 0.88 * s, -0.03)], (0.033, 0.034, 0.024, 0.016), 0.02)
        c.twigs.append(([grip + V(0, 0.84, -0.05), grip + V(0, -0.84, -0.05)], (0.006, 0.006), 0))
    # The quiver on the back.
    back = (at["spine02"] + at["spine01"]) / 2 - [0, 0.0, 0.24]
    c.bar([back + [0.16, -0.36, 0], back + [-0.14, 0.24, 0]], (0.075, 0.095), 0.02)
    for i in range(6):
        o = V(*dice.normal(0, 0.035, 3))
        c.bar([back + [-0.14, 0.2, 0] + o, back + [-0.23, 0.42, -0.01] + o * 1.5], (0.013, 0.013), 0)
        c.bar([back + [-0.2, 0.35, -0.01] + o * 1.4, back + [-0.24, 0.45, -0.01] + o * 1.6], (0.03, 0.02), 0, HAIR, flat=0.5, side=(1, 0, 0))
    muscles(c, 21)
    c.model(f"centaur_{kind}", 22000, look, far=3500)


# --- The Minotaur, "stretched along", who bites himself.

def minotaur(look):
    dice = np.random.default_rng(4)
    c = Clay((-2.0, -0.35, -2.0), (2.2, 3.5, 2.2), 0.03)
    # Down on one knee, half risen, and he bites himself for rage.
    pose = {"tilt": (10, 0, 0), "bend": (20, 6, -6), "head": (22, 6, 0), "arm_l": ((0.62, 0.02, 0.85), (-0.95, 0.10, 0.42)), "arm_r": ((-0.62, -0.80, 0.35), (0.10, -1, 0.35)), "curl_l": 0.7, "curl_r": 0.8, "leg_l": ((0.45, -0.12, 0.9), (0.05, -1, -0.12)), "leg_r": ((-0.42, -0.95, 0.25), (-0.05, -0.22, -1)), "foot_l": (0.25, -0.12, 1), "foot_r": (0, -0.9, -0.5)}
    mesh, at = person(pose, 1.95, (0, 0.9, -0.55), muscle=1.6, weight=0.4)
    low = mesh[0][np.unique(mesh[1])][:, 1].min()
    mesh = (mesh[0] - [0, low, 0], mesh[1])
    at = {k: p - [0, low, 0] for k, p in at.items()}
    c.press(mesh, 0.08)
    arm = (at["lowerarm01.L"] * 0.35 + at["wrist.L"] * 0.65) # Where he bites.
    poll = at["head"] + (at["crown"] - at["head"]) * 0.5
    for joint, size in (("spine01", (0.36, 0.30, 0.26)), ("spine02", (0.40, 0.30, 0.28)), ("neck01", (0.34, 0.26, 0.27))): # A bull's hump.
        c.egg(at[joint] + [0, 0.08, -0.08], V(*size), 0.16)
    c.bar([at["spine01"] + [0, 0.10, -0.04], at["neck02"] + [0, 0.05, 0], poll], (0.33, 0.30, 0.27), 0.14)
    way = unit(arm + [0, 0.24, 0.0] - poll)
    right = unit(np.cross(V(0, 1, 0), way))
    up = np.cross(way, right)
    H = lambda x, y, z: poll + right * x + up * y + way * z
    end = np.linalg.norm(arm - poll) + 0.02
    c.bar([H(0, 0.02, 0), H(0, 0.0, 0.3), H(0, -0.05, end * 0.7), H(0, -0.06, end * 1.0)], (0.31, 0.29, 0.20, 0.19), 0.08)
    c.bar([H(-0.13, -0.05, end * 1.05), H(0.13, -0.05, end * 1.05)], 0.15, 0.08) # Muzzle.
    c.bar([H(0, -0.3, 0.15), H(0, -0.34, end * 0.6), H(0, -0.34, end * 0.9)], (0.2, 0.15, 0.13), 0.08) # Jaw.
    c.groove([H(-0.24, -0.2, end * 0.98), H(0, -0.2, end * 1.2), H(0.24, -0.2, end * 0.98)], 0.045, 0.03)
    for s in (1, -1):
        c.egg(H(0.095 * s, 0.0, end * 1.05 + 0.145), 0.05, 0.03, cut=True)
        c.bar([H(0.2 * s, 0.17, 0.12), H(0.3 * s, 0.17, 0.3), H(0.22 * s, 0.1, 0.45)], (0.1, 0.1, 0.05), 0.08) # Brow.
        c.egg(H(0.29 * s, 0.05, 0.34), 0.07, 0.03, cut=True)
        c.egg(H(0.265 * s, 0.05, 0.335), 0.062, 0.0)
        c.bar([H(0.24 * s, 0.24, -0.02), H(0.52 * s, 0.3, 0.02), H(0.78 * s, 0.46, 0.16), H(0.84 * s, 0.72, 0.36), H(0.74 * s, 0.9, 0.54)], (0.14, 0.125, 0.1, 0.065, 0.012), 0.05) # Horns.
        for k in range(5):
            c.bar([H((0.33 + 0.07 * k) * s, 0.36 + 0.01 * k, -0.02), H((0.35 + 0.07 * k) * s, 0.14, 0.05)], 0.017, 0.02)
        c.bar([H(0.32 * s, 0.1, -0.08), H(0.6 * s, 0.05, -0.14), H(0.76 * s, -0.04, -0.12)], (0.1, 0.12, 0.03), 0.04, flat=0.45, side=(0, 1, 0.3)) # Ears.
    from scipy.interpolate import CubicSpline
    tail = at["spine05"] + [0, 0.0, -0.12]
    t = np.linspace(0, 1, 26)
    line = CubicSpline(np.linspace(0, 1, 5), [tail, tail + [0.22, 0.05, -0.42], tail + [0.72, -0.32, -0.52], tail + [0.92, -0.62, -0.12], tail + [0.78, -0.40, 0.22]])(t)
    c.bar(line, np.interp(t, [0, 0.2, 1], [0.11, 0.06, 0.04]), 0.06)
    for i in range(16):
        c.bar([line[-1], line[-1] + [-0.06, 0.02, 0.12] + dice.normal(0, 0.03, 3), line[-1] + [-0.12, -0.10, 0.30] + dice.normal(0, 0.05, 3)], (0.045, 0.04, 0.008), 0.01, HAIR)
    muscles(c, 5)
    flow = lambda p: np.column_stack([np.sign(p[:, 0]) * 0.7, np.full(len(p), -0.5), np.full(len(p), -0.8)])
    ridge = at["neck01"] + [0, 0.35, 0]
    c.fur(flow, lambda p: np.clip(1.05 - np.linalg.norm((p - ridge) * [0.9, 0.9, 0.8], axis=1), 0, 1) * (p[:, 1] > ridge[1] - 0.62) * (np.linalg.norm(p - H(0, 0, 0.55), axis=1) > 0.46), 0.42, 0.075, 7, curl=0.7, lift=0.7)
    c.model("minotaur", 40000, look)


# --- Geryon. "The face was as the face of a just man ... and of a serpent all the trunk beside. Two paws it had, hairy unto the armpits."

LONG = 25.0 # From the breast to the end of the tail, along -Z. Also in b16_geryon.gd.


def wide(z):
    """Half the width of the trunk."""
    return np.interp(z, [-24, -21, -17, -12, -8, -5, -2.6, -0.8, 0.5, 1.3, 1.9, 2.6], [0.13, 0.2, 0.36, 0.6, 0.78, 0.84, 0.86, 1.02, 1.0, 0.72, 0.5, 0.42])


def geryon_body(look):
    c = Clay((-1.75, -2.3, -26.4), (1.75, 2.6, 3.0), 0.05)
    z = np.linspace(-23.5, 2.6, 60)
    c.bar(np.column_stack([np.zeros(60), np.interp(z, [0.6, 1.4, 2.6], [0, 0.03, 0.3]), z]), wide(z) * 0.93, 0.0)
    for s in (1, -1):
        c.egg(V(0.72 * s, -0.12, 0.2), V(0.48, 0.55, 0.72), 0.3) # Shoulders and breast.
        c.egg(V(0.4 * s, -0.55, 0.7), V(0.45, 0.4, 0.6), 0.25)
        c.bar([(0.35 * s, 0.72, -1.2), (0.45 * s, 0.68, -0.2), (0.22 * s, 0.62, 1.1), (0.16 * s, 0.6, 2.3)], (0.2, 0.26, 0.2, 0.13), 0.2)
        # The fork of the tail, turned up, "that in the guise of scorpion armed its point".
        c.bar([(0, 0, -22.8), (0.24 * s, 0.12, -23.6), (0.5 * s, 0.55, -24.4), (0.52 * s, 1.2, -24.75), (0.4 * s, 1.75, -24.35)], (0.2, 0.2, 0.2, 0.13, 0.012), 0.08)
        c.egg(V(0.43 * s, 0.38, -24.15), V(0.25, 0.27, 0.32), 0.08)
    c.bar([(0, 0, -21.2), (0, 0.02, -22.8)], (0.24, 0.3), 0.15)
    for i in range(34): # A low crest, from behind the seat to the tail.
        q = -3.4 - i * 0.56
        w = wide(q) * 0.93
        c.bar([(0, w - 0.05, q + 0.2), (0, w + 0.10 + 0.05 * np.sin(i * 1.7), q - 0.12), (0, w + 0.02, q - 0.3)], (0.05, 0.05, 0.02), 0.05)
    # Plates across the belly.
    def plates(p):
        low = np.clip((-p[:, 1] / np.maximum(wide(p[:, 2]), 0.05) - 0.45) / 0.25, 0, 1)
        saw = (p[:, 2] / 0.34) % 1
        return 0.05 * low * (saw - 0.5) + 0.02 * noise(p, 1.2, 3, 2)
    c.push(plates, 0.2)
    # Wings of skin along the sides of the trunk, by which it lies on the air.
    c.model("geryon_body", 42000, look)


def geryon_head(look):
    dice = np.random.default_rng(9)
    size = 5.0
    body = Body(old=0.55, muscle=0.2)
    v = body.pose({"mouth": 0.0})
    f = np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")])
    root = body.at["neck02"]
    v = (v - root) * size
    f = f[(v[f][:, :, 1] > -0.2).all(1) & (np.abs(v[f][:, :, 0]) < 0.75).all(1)]
    c = Clay((-0.85, -0.75, -1.5), (0.85, 1.42, 1.0), 0.0145)
    c.press((v, f), 0.0)
    c.bar([(0, -0.7, -0.35), (0, 0.0, -0.05), (0, 0.4, 0.0)], (0.42, 0.32, 0.36), 0.12)
    p = v[np.unique(f)]
    top, front = p[:, 1].max(), p[:, 2].max()
    chin = p[(np.abs(p[:, 0]) < 0.05) & (p[:, 2] > front - 0.35)][:, 1].min()
    middle = V(0, top - 0.5, 0.02)
    # Locks from the crown, back over the neck.
    for i in range(330):
        a = dice.uniform(-np.pi, np.pi)
        rise = dice.uniform(0.25 if abs(a) < 1.75 else 0.25 + (abs(a) - 1.75) * 0.42, 1.45)
        w = V(np.sin(a) * np.cos(rise), np.sin(rise), -np.cos(a) * np.cos(rise))
        q = V(0, 0, 0.05) + middle + w * V(0.44, 0.5, 0.52)
        path = [q]
        side = dice.uniform(-1, 1)
        for t in range(5):
            flat = V(w[0] * 0.35, -0.75 - 0.1 * t, -0.42 - 0.12 * t) if w[2] < 0.3 else V(np.sign(w[0]) * 0.5, -0.7, -0.5)
            q = q + unit(flat + V(side * np.sin(t * 1.9 + i) * 0.35, 0, side * np.cos(t * 1.9 + i) * 0.25)) * 0.23
            from_ = q - middle
            far = np.linalg.norm(from_ / V(0.5, 0.56, 0.58))
            if far < 1 and q[1] > middle[1] - 0.35:
                q = middle + from_ / far
            path.append(q)
        c.bar(path, (0.036, 0.046, 0.046, 0.042, 0.03, 0.008), 0.014, HAIR)
    for i in range(420): # A short beard, combed.
        a = dice.uniform(-1.5, 1.5)
        q = V(np.sin(a) * 0.36, chin + 0.1 + 0.17 * abs(a) ** 1.7 + dice.uniform(-0.08, 0.17 if abs(a) > 0.45 else 0.05), front - 0.62 + np.cos(a) * 0.42)
        n = c.out(q[None])[0]
        q = q - n * c.at(q)[0]
        l = dice.uniform(0.7, 1.1) * (1 - 0.3 * abs(a))
        path = [q, q + n * 0.03 + [0, -0.08 * l, 0], q + n * 0.03 + [dice.normal(0, 0.02), -0.19 * l, 0.0], q + n * 0.01 + [dice.normal(0, 0.025) - q[0] * 0.1, -0.32 * l, 0.01]]
        c.bar(path, (0.012, 0.024, 0.021, 0.005), 0.01, HAIR)
    for s in (1, -1):
        for i in range(16):
            q = V(s * (0.03 + i * 0.012), chin + 0.37 - i * 0.008, front - 0.13 - i * 0.012)
            n = c.out(q[None])[0]
            q = q - n * c.at(q)[0]
            c.bar([q, q + V(s * 0.09, -0.05 - 0.004 * i, 0.0) + n * 0.02, q + V(s * 0.15, -0.14, -0.03)], (0.018, 0.018, 0.005), 0.01, HAIR)
    c.model("geryon_head", 30000, look)
    print("head: top", top, "front", front, "chin", chin)


def geryon_arm(look):
    c = Clay((-0.85, -2.0, -0.95), (1.0, 0.75, 2.75), 0.026)
    path = [(0, 0, 0), (0.22, -0.55, 0.35), (0.25, -0.95, 0.85), (0.18, -1.1, 1.5), (0.14, -1.18, 1.95)]
    c.egg(V(0.02, -0.05, 0.0), V(0.42, 0.5, 0.52), 0.1)
    c.bar(path, (0.44, 0.37, 0.27, 0.215, 0.25), 0.12)
    c.egg(V(0.24, -0.8, 0.62), V(0.24, 0.3, 0.32), 0.1)
    c.egg(V(0.13, -1.2, 2.12), V(0.34, 0.2, 0.36), 0.1) # The paw.
    c.fur(lambda p: np.column_stack([np.full(len(p), 0.05), np.full(len(p), -0.55), np.where(p[:, 2] < 0.9, 0.55, 0.9)]), lambda p: np.clip((2.15 - p[:, 2]) / 0.5, 0.0, 1) * (0.7 + 0.5 * np.clip(0.8 - p[:, 2], 0, 1)), 0.5, 0.082, 3, curl=0.5, lift=0.75)
    c.kind[c.d < 0.2] = HAIR
    for i in range(4):
        x = 0.13 + (i - 1.5) * 0.165
        reach = 2.42 - 0.07 * abs(i - 1.5)
        c.bar([(x, -1.17, 2.15), (x * 1.04, -1.14, reach), (x * 1.06, -1.25, reach + 0.13)], (0.12, 0.125, 0.09), 0.04, HAIR)
        c.bar([(x * 1.06, -1.2, reach + 0.12), (x * 1.08, -1.27, reach + 0.26), (x * 1.08, -1.42, reach + 0.33)], (0.05, 0.04, 0.005), 0.0, 0)
    c.model("geryon_arm", 17000, look)


def cord(look):
    c = Clay((-0.2, -0.55, -0.25), (0.2, 0.1, 0.25), 0.0065)
    path = []
    for i in range(260):
        t = i / 260 * 8 * 2 * np.pi
        path.append((np.sin(t / 8 * 3) * 0.035 + 0.01 * np.sin(t), -0.2 + np.cos(t) * (0.2 + 0.012 * np.sin(t * 0.7)), np.sin(t) * (0.1 + 0.012 * np.cos(t * 0.6))))
    c.bar(path + [(0.05, -0.38, 0.06), (0.06, -0.52, 0.07)], 0.0115, 0.0)
    c.model("cord", 6000, look)


PARTS = {**{f"tree_{i}": (lambda look, i=i: tree(i, look)) for i in range(4)}, "harpy_a": lambda look: harpy("a", look), "harpy_b": lambda look: harpy("b", look),
         **{f"centaur_{k}": (lambda look, k=k: centaur(k, look)) for k in ("bow", "chiron", "stand")}, "minotaur": minotaur, "geryon_body": geryon_body, "geryon_head": geryon_head, "geryon_arm": geryon_arm, "cord": cord}

if __name__ == "__main__":
    asked = [a for a in sys.argv[1:] if not a.startswith("--")] or list(PARTS)
    for name in asked:
        PARTS[name]("--look" in sys.argv)
