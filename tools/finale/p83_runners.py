#!/usr/bin/env python3
"""The runners in the wall of 83, in motion: one whole stride of a run for each person, and how they stop.

  tools/finale/p83_runners.py [NAME...] [--look]     Into art/textures/finale_p83 and data/finale/p83_runners.json

The feet hold on to the ground: a runner who is moved on by `stride` meters in one round of the frames does
not slide. The body is posed for each moment and the cloth falls and blows through all of them, so nothing jumps.

Each person has a picture whose rows hold the places of the points, 512 points in a row, `rows` rows for each frame:
red, green and blue are x, y and z between `low` and `high`, first the high bytes of 256 points and then the low
bytes. A second one holds normals, and in its alpha how open a point is. P83Runners makes meshes of them.
"""
import base64
import json
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from body import Body, triangles, turn
from figures import comb, pull_straight

ROOT = Path(__file__).resolve().parents[2]
FRAMES, STOP = 16, 12 # Of the run, and of coming to rest.
SECONDS, STOPPING = 0.74, 1.7
RATE = 170
CLEAR = 0.014 # How far a piece of cloth stays off what is under it.
FINE = 3 # Times as many columns in the folds of a cloak as in the cloth that falls.
UP = np.array([0.0, 1.0, 0.0])

PEOPLE = {
    "man": {"body": {"muscle": 1.0, "weight": 0.15, "height": 1.8}, "hair": True, "lean": 9, "stride": 2.75, "knee": 1.0,
            "skirt": {"waist": 1.045, "long": 0.42, "flare": 0.55}, "arms": 1.0,
            "rest": {"head": (-14, -36, 0), "arm_l": ((0.32, -1, -0.02), (0.08, -1, 0.2)), "arm_r": ((-0.3, -1, 0.05), (-0.05, -1, 0.25)), "bend": (-6, -10, 0)}},
    "woman": {"body": {"sex": "female", "height": 1.7}, "hair": True, "lean": 7, "stride": 2.6, "knee": 0.85,
              "skirt": {"waist": 1.02, "long": 0.68, "flare": 0.62}, "tunic": {"long": 0.52, "flare": 0.75}, "cloak": {"long": 1.35, "flare": 0.8, "open": 200}, "long_hair": 0.42, "arms": 0.85,
              "rest": {"head": (-14, -34, 6), "arm_l": ((0.3, -1, 0.1), (0.05, -0.8, 0.5)), "arm_r": ((-0.2, -0.75, 0.6), (0.75, 0.62, 0.35)), "bend": (-5, -12, 0)}},
    "old": {"body": {"old": 1.0, "weight": -0.35, "height": 1.72}, "hair": "tonsure", "lean": 16, "stride": 2.35, "knee": 0.6,
            "skirt": {"waist": 1.0, "long": 0.5, "flare": 0.6}, "cloak": {"long": 1.05, "flare": 0.75, "open": 180}, "arms": 0.7, "beard": True,
            "rest": {"head": (-18, -30, 0), "arm_l": ((0.25, -0.9, 0.35), (-0.5, 0.35, 0.8)), "arm_r": ((-0.25, -0.9, 0.35), (0.5, 0.35, 0.8)), "bend": (2, -8, 0)}},
    "youth": {"body": {"weight": -0.3, "muscle": 0.35, "height": 1.66}, "hair": True, "lean": 10, "stride": 2.7, "knee": 1.15,
              "skirt": {"waist": 0.965, "long": 0.36, "flare": 0.6}, "scarf": True, "arms": 1.15,
              "rest": {"head": (-20, -38, 0), "arm_l": ((0.3, -1, 0.0), (0.05, -1, 0.15)), "arm_r": ((-0.75, 0.25, 0.6), (-0.5, 0.75, 0.55)), "bend": (-10, -14, 0)}},
    # One of the two who run ahead of all and cry.
    "crier": {"body": {"sex": "female", "muscle": 0.4, "height": 1.72}, "hair": True, "lean": 8, "stride": 2.85, "knee": 1.05,
              "skirt": {"waist": 1.03, "long": 0.6, "flare": 0.7}, "tunic": {"long": 0.5, "flare": 0.7}, "cloak": {"long": 1.15, "flare": 0.8, "open": 215}, "long_hair": 0.34, "arms": 0.9, "cries": True,
              "rest": {"head": (-20, -36, 0), "arm_l": ((0.35, -0.95, 0.1), (0.2, -0.6, 0.7)), "arm_r": ((-0.6, 0.5, 0.75), (-0.42, 0.75, 0.6)), "bend": (-10, -12, 0)}},
}


class Gait:
    """Where everything is at a moment of the stride, from 0 to 1. The left foot comes down at 0, the right at 0.5."""
    HOLD = 0.31 # How much of the stride a foot stays on the ground.

    def __init__(self, how, body):
        self.how, self.body = how, body
        self.rests = {}
        size = body.height / 1.76
        self.size = size
        stride = how["stride"]
        t = np.linspace(0, self.HOLD, 9)
        along = 0.33 * size - stride * t # The ball of the foot.
        tip = np.interp(t / self.HOLD, [0, 0.16, 0.45, 0.75, 1.0], [-14, 0, 4, 30, 66])
        foot = body.head("toe2-1.L") - body.head("foot.L")
        self.foot = foot * [0, 1, 1]
        self.sole = foot[1] + body.head("foot.L")[1] # The ball's height when flat.
        ankle = np.array([self._ankle(z, a) for z, a in zip(along, tip)])
        knee = how["knee"]
        swing = np.array([0.40, 0.52, 0.66, 0.80, 0.91])
        path = np.array([[0.50 + 0.10 * knee, -0.62], [0.50 + 0.17 * knee, -0.36], [0.36 + 0.17 * knee, 0.12], [0.30 + 0.10 * knee, 0.46], [0.20, 0.50]]) * size
        angles = np.array([82, 62, 28, 2, -10])
        every = np.concatenate([t, swing, [1.0]])
        self.path = CubicSpline(every, np.concatenate([ankle, path, ankle[:1]]), bc_type="periodic")
        self.tip = PchipInterpolator(np.concatenate([every, every[1:4] + 1]), np.concatenate([tip, angles, tip[:1], tip[1:4]]))
        self.high = 0.895 * size

    def _ankle(self, z, tip):
        back = turn(tip) @ -self.foot
        return np.array([self.sole + back[1] * 1.0, z + back[2]])

    def pose(self, t, stopped=0.0):
        """`stopped` from 0 to 1 is coming to rest, which starts at the moment 0."""
        how = self.how
        ease = stopped * stopped * (3 - 2 * stopped)
        a = 2 * np.pi * t
        swing = np.cos(a) # 1 with the left leg ahead.
        live = 1 - ease
        pose = {"tilt": (how["lean"] * 0.45 * live, -8 * swing * live, 2.5 * np.sin(a) * live),
                "bend": np.array([how["lean"] * 0.75, 20 * swing, -4 * np.sin(a)]) * live + np.array(how["rest"]["bend"], float) * ease,
                "head": np.array([-how["lean"] * 0.9 + 1.5 * np.sin(2 * a), -9 * swing, 0]) * live + np.array(how["rest"]["head"], float) * ease}
        if how.get("cries"):
            pose["mouth"] = 0.8 * live + 0.15 * ease
            pose["head"] = pose["head"] + np.array([-8, 0, 0]) * live
        elif how.get("old") or how["lean"] > 12:
            pose["mouth"] = 0.35
        else:
            pose["mouth"] = 0.18
        for side, sign, ahead in (("l", 1, -1), ("r", -1, 1)): # The arm goes with the other leg.
            s = ahead * np.cos(a - 0.25)
            up = np.radians(-14 + 47 * s * how["arms"])
            upper = np.array([sign * (0.24 + 0.08 * -s), -np.cos(up), np.sin(up)])
            fold = up + np.radians(82 + 14 * s) # The elbow keeps about a right angle.
            lower = np.array([-sign * (0.10 + 0.34 * max(s, 0)), -np.cos(fold), np.sin(fold)])
            if how.get("cries") and side == "r": # She holds the arm up toward what lies ahead.
                sway = 0.10 * np.cos(a)
                upper, lower = np.array([-0.45, 0.42 + sway, 0.95]), np.array([-0.05, 0.62 + sway, 0.85])
            rest = [np.array(v, float) / np.linalg.norm(v) for v in how["rest"]["arm_" + side]]
            pose["arm_" + side] = (upper / np.linalg.norm(upper) * live + rest[0] * ease + [sign * 0.12 * np.sin(np.pi * ease), 0, 0], lower / np.linalg.norm(lower) * live + rest[1] * ease)
            pose["curl_" + side] = 0.5 * live + 0.2 * ease
        if how.get("cries"):
            pose["curl_r"] = 0.08
        # The hips dip while a foot carries them, and are highest in the air.
        high = self.high + 0.036 * self.size * np.cos(4 * np.pi * (t - 0.41))
        high = high * live + (self.leg() + self.ankle_rest()) * 0.985 * ease
        bare = self.body.pose(pose)
        hips = {s: self.body.at["upperleg01." + s].copy() for s in "LR"}
        move = high - (hips["L"][1] + hips["R"][1]) / 2
        for side, start in (("L", 0.0), ("R", 0.5)):
            u = (t + start) % 1
            y, z = self.path(u)
            tip = float(self.tip(u))
            if stopped > 0:
                # The left foot is down and stays. The right one takes a last step.
                y0, z0 = (self.path(0.0), self.path(0.5))[side == "R"]
                tip0 = float(self.tip(0.0 if side == "L" else 0.5))
                k = np.clip(stopped * (3.2 if side == "L" else 1.9), 0, 1)
                k = k * k * (3 - 2 * k)
                goal = np.array([self.ankle_rest(), 0.13 if side == "L" else -0.06])
                y, z = np.array([y0, z0]) * (1 - k) + goal * k + np.array([0.08 * np.sin(np.pi * k) * (side == "R"), 0])
                tip = tip0 * (1 - k)
            hip = hips[side] + [0, move, 0]
            wide = np.sign(hip[0]) * (0.045 * live + 0.11 * ease)
            ankle = np.array([wide, y, z])
            knee = self._knee(hip, ankle)
            pose["leg_" + side.lower()] = (knee - hip, ankle - knee)
            pose["foot_" + side.lower()] = turn(tip) @ (self.foot + [np.sign(hip[0]) * 0.03, 0, 0])
        points = self.body.pose(pose)
        move = high - (self.body.at["upperleg01.L"][1] + self.body.at["upperleg01.R"][1]) / 2
        for joint in self.body.at.values():
            joint[1] += move
        return points + [0, move, 0]

    def leg(self):
        b = self.body
        return np.linalg.norm(b.head("lowerleg01.L") - b.head("upperleg01.L")) + np.linalg.norm(b.head("foot.L") - b.head("lowerleg01.L"))

    def ankle_rest(self):
        return self.body.head("foot.L")[1]

    def _knee(self, hip, ankle):
        b = self.body
        one, two = np.linalg.norm(b.head("lowerleg01.L") - b.head("upperleg01.L")), np.linalg.norm(b.head("foot.L") - b.head("lowerleg01.L"))
        way = ankle - hip
        far = np.linalg.norm(way)
        self.stretch = max(getattr(self, "stretch", 0), far / (one + two))
        far = min(far, (one + two) * 0.998)
        way = way / np.linalg.norm(way)
        along = (one ** 2 - two ** 2 + far ** 2) / (2 * far)
        out = np.sqrt(max(one ** 2 - along ** 2, 0))
        ahead = np.array([np.sign(hip[0]) * 0.12, 0, 1.0])
        ahead -= way * (ahead @ way)
        return hip + way * along + ahead / np.linalg.norm(ahead) * out


class Moving:
    """The body at every moment: `RATE` steps a second of a few strides and of coming to rest."""

    def __init__(self, gait, steps=48):
        self.steps = steps
        self.run = [self._keep(gait, gait.pose(i / steps)) for i in range(steps)]
        self.stop = [self._keep(gait, gait.pose(0.0, i / 24)) for i in range(25)]

    def _keep(self, gait, points):
        return points, {k: v.copy() for k, v in gait.body.at.items()}, {k: v.copy() for k, v in gait.body.turned.items()}

    def at(self, strides, stopped=None):
        if stopped is None:
            x = strides % 1 * self.steps
            i = int(x)
            a, b, k = self.run[i % self.steps], self.run[(i + 1) % self.steps], x - i
        else:
            x = min(stopped, 1) * 24
            i = min(int(x), 23)
            a, b, k = self.stop[i], self.stop[i + 1], x - i
        return a[0] * (1 - k) + b[0] * k, lambda name: (a[1][name] * (1 - k) + b[1][name] * k, a[2][name] * (1 - k) + b[2][name] * k)


class Cloth:
    """A round of rings hanging from a collar or a waist. `open` is the angle that a cape covers at the back."""

    def __init__(self, how, collar, spokes, rings):
        self.shut = "open" not in how
        self.collar, self.spokes, self.rings = collar, spokes, rings
        n = spokes if self.shut else spokes + 1
        whole = 2 * np.pi if self.shut else np.radians(how["open"])
        self.angles = np.arange(n) / spokes * whole - (0 if self.shut else whole / 2) + (0 if self.shut else np.pi)
        ids = np.arange(n * (rings + 1)).reshape(rings + 1, n)
        self.ids = self.fine = ids # `fine` has more columns, which only the finished folds have.
        first, second, rests, stiff = [], [], [], []
        ring = np.linalg.norm(np.diff(np.vstack([collar(self.angles), collar(self.angles[:1])]), axis=0), axis=1).sum() / (2 * np.pi) if self.shut else np.linalg.norm(np.diff(collar(self.angles), axis=0), axis=1).sum() / whole
        down = how["long"] / rings
        around = lambda r: (ring + how["flare"] * r * down) * whole / spokes

        def tie(i, j, rest, k):
            first.append(i.ravel()), second.append(j.ravel()), rests.append(np.broadcast_to(rest, i.shape).ravel()), stiff.append(np.full(i.size, float(k)))
        r = np.arange(rings + 1)[:, None]
        step = lambda m: (np.roll(ids, -m, 1) if self.shut else ids[:, m:])
        crop = lambda m: ids if self.shut else ids[:, :-m]
        tie(ids[:-1], ids[1:], down, 1), tie(crop(1), step(1), around(r), 1)
        slant = np.hypot(down, around(r[:-1] + 0.5))
        tie(crop(1)[:-1], step(1)[1:], slant, 0.10), tie(step(1)[:-1], crop(1)[1:], slant, 0.10)
        tie(ids[:-2], ids[2:], down * 2, 0.03), tie(crop(2), step(2), around(r) * 2, 0.02)
        # From the collar no point can get farther than the cloth is long.
        self.links = [np.concatenate(x) for x in (first, second, rests, stiff)]
        self.order = np.random.default_rng(3).permutation(len(self.links[0]))
        self.links = [x[self.order] for x in self.links]
        self.held = np.arange(n)
        self.down, self.how = down, how
        self.faces = self.fine_faces = self.between(ids)
        if not self.shut and how["long"] > 0.9 and spokes > 20:
            self.fine = np.arange((spokes * FINE + 1) * (rings + 1)).reshape(rings + 1, -1)
            self.fine_faces = self.between(self.fine)

    def between(self, ids):
        a, b = ids[:-1], ids[1:]
        nxt = (lambda m: np.roll(m, -1, 1)) if self.shut else (lambda m: m[:, 1:])
        cut = (lambda m: m) if self.shut else (lambda m: m[:, :-1])
        q = np.stack([cut(a), nxt(a), nxt(b), cut(b)], -1).reshape(-1, 4)
        return np.concatenate([q[:, [0, 2, 1]], q[:, [0, 3, 2]]]) # Their normals point away from the body, as its own do.

    def start(self, place):
        top = self.collar(self.angles)
        middle = top.mean(0)
        out = (top - middle) * [1, 0, 1]
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        r = np.arange(self.rings + 1)[:, None, None] * self.down
        p = top[None] + out[None] * r * 0.45 - UP * r * 0.85
        self.p = place(p.reshape(-1, 3))
        self.old = self.p.copy()

    def beneath(self, p, reach=0.14):
        """The nearest place of this cloth to each of the points, its way out, and whether it lies between them and the body."""
        far, near = cKDTree(self.p).query(p, distance_upper_bound=reach)
        close = near < len(self.p)
        near[~close] = 0
        out = trimesh.Trimesh(self.p, self.faces, process=False).vertex_normals[near]
        off = p - self.p[near]
        aside = np.linalg.norm(off - out * (off * out).sum(1, keepdims=True), axis=1)
        edge = near >= self.ids[-1, 0] # Past the hem there is nothing that pushes.
        return self.p[near], out, close & ~(edge & (aside > 0.03))

    def step(self, place, tree, skin, normals, wind, own, others=()):
        p = self.p
        a, b, c = (p[self.faces[:, i]] for i in range(3))
        face = np.cross(b - a, c - a)
        n = np.zeros_like(p)
        for i in range(3):
            np.add.at(n, self.faces[:, i], face)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        going = (p - self.old) * RATE
        rush = wind - going
        push = n * (n * rush).sum(1, keepdims=True) * self.how.get("sail", 5.0) + rush * 0.35
        move = (p - self.old) * 0.992
        self.old = p.copy()
        p = p + move + (push + [0, -9.8, 0]) / RATE ** 2
        far, near = tree.query(p, distance_upper_bound=0.2)
        lost = near >= len(skin)
        near[lost] = 0
        there = skin[near].copy()
        there[lost] = 1e3
        out = normals[near].copy()
        for cloth in others: # The clothes under this one push it away too, or they would come through it.
            place_, out_, close = cloth.beneath(p)
            close &= ((p - place_) ** 2).sum(1) < ((p - there) ** 2).sum(1)
            there[close], out[close] = place_[close], out_[close]
        inside = pull_straight(p, *self.links, 14, there, out, self.held, place(self.collar(self.angles)))
        self.old[inside] += (p[inside] - self.old[inside]) * 0.35
        low = p[:, 1] < 0.02
        p[low, 1] = 0.02
        self.p = p


def ring_of(mesh, y, grow=1.03, keep=lambda p: True):
    """The outline of the body at a height, as seen from its middle."""
    part = mesh.section(plane_origin=[0, y, 0], plane_normal=[0, 1, 0])
    points = np.concatenate([part.vertices[e.points] for e in part.entities])
    points = points[np.abs(points[:, 0]) < 0.24]
    middle = points.mean(0)
    at = np.arctan2(points[:, 0] - middle[0], points[:, 2] - middle[2])
    far = np.hypot(points[:, 0] - middle[0], points[:, 2] - middle[2])

    def collar(angles):
        result = []
        for a in angles:
            off = np.abs((at - a + np.pi) % (2 * np.pi) - np.pi)
            r = far[off < 0.2].max() if (off < 0.2).any() else far[off.argmin()]
            result.append([middle[0] + np.sin(a) * (r * grow + 0.008), y, middle[2] + np.cos(a) * (r * grow + 0.008)])
        return np.array(result)
    return collar


def pleated(cloth, p):
    """Lays folds into the cloth, from nothing at the collar to deep ones at the hem, more for a cape in the wind."""
    if cloth.how["long"] < 0.5 and cloth.how.get("open") == 190: # Hair.
        deep, many = 0.010, 7
    elif "open" in cloth.how:
        deep, many = 0.050, max(2, cloth.spokes // 4)
    else:
        deep, many = 0.017, cloth.spokes // 6
    cloth.pleats = many
    grid = p.reshape(*cloth.ids.shape, 3).copy() # Without the crumples of the falling cloth.
    for _ in range(16 if cloth.fine is not cloth.ids else 6 if "open" in cloth.how else 2):
        q = np.pad(grid, ((0, 1), (1, 1), (0, 0)), "wrap" if cloth.shut else "edge")
        q[-1] = q[-2] * 2 - q[-3]
        if not cloth.shut:
            q[:, 0], q[:, -1] = q[:, 1] * 2 - q[:, 2], q[:, -2] * 2 - q[:, -3]
        grid[1:] = grid[1:] * 0.4 + 0.15 * (q[1:-1, :-2] + q[1:-1, 2:] + q[:-2, 1:-1] + q[2:, 1:-1])
    if cloth.fine is not cloth.ids:
        wide = np.arange(cloth.spokes + 1)
        grid = CubicSpline(wide, grid, axis=1)(np.linspace(0, cloth.spokes, cloth.fine.shape[1]))
    p = grid.reshape(-1, 3)
    n = trimesh.Trimesh(p, cloth.fine_faces, process=False).vertex_normals
    rows, columns = cloth.fine.shape
    down = np.arange(rows)[:, None] / (rows - 1)
    u = np.arange(columns)[None] / (columns if cloth.shut else columns - 1) * many
    wave = np.sqrt(np.abs(np.sin(np.pi * (u + 0.12 * np.sin(down * 4 + np.floor(u) * 1.7))))) - 0.6
    size = 0.7 + 0.6 * np.modf(np.abs(np.sin(np.floor(u) * 91.7) * 437.5))[0]
    q = p.reshape(rows, columns, 3)
    fold = np.linalg.norm(np.diff(q, axis=1), axis=2).mean(1, keepdims=True) * (columns if cloth.shut else columns - 1) / many # No deeper than it is wide.
    return p + n * (wave * size * np.minimum(deep * down, fold * (0.24 if cloth.fine is not cloth.ids else 0.17))).reshape(-1, 1)


def dressed(cloths, places, skin, skin_normals):
    """The pieces with their folds, each clear of what is under it: the skin, and the clothes that come before it."""
    under, away, hems = [skin], [skin_normals], [np.zeros(len(skin), bool)]
    done = []
    for cloth, place in zip(cloths, places):
        p = pleated(cloth, place)
        points, out, hem = np.concatenate(under), np.concatenate(away), np.concatenate(hems)
        tree = cKDTree(points)
        rows, columns = cloth.fine.shape
        for _ in range(8):
            far, near = tree.query(p, 6)
            push = np.zeros_like(p)
            for k in range(6):
                off, way = p - points[near[:, k]], out[near[:, k]]
                level = (off * way).sum(1)
                aside = np.linalg.norm(off - way * level[:, None], axis=1)
                deep = np.where((far[:, k] < 0.10) & (aside < np.where(hem[near[:, k]], 0.02, 0.05)), np.clip(CLEAR - level, 0, 0.06), 0)
                more = way * deep[:, None]
                push = np.where((np.abs(more) > np.abs(push)), more, push)
            push = push.reshape(rows, columns, 3)
            push[0] = 0
            q = np.pad(push, ((0, 1), (1, 1), (0, 0)), "wrap" if cloth.shut else "edge")
            q[-1] = q[-2]
            soft = push * 0.4 # What gives way takes the cloth beside it along, so that no dent shows.
            soft[1:] += 0.15 * (q[1:-1, :-2] + q[1:-1, 2:] + q[:-2, 1:-1] + q[2:, 1:-1])
            soft[0] = 0
            p = p + np.maximum(np.abs(soft), np.abs(push * 0.7)).reshape(-1, 3) * np.sign(soft + push * 1e-6).reshape(-1, 3)
        done.append(p)
        under.append(p), away.append(trimesh.Trimesh(p, cloth.fine_faces, process=False).vertex_normals)
        edge = np.zeros(len(p), bool)
        edge[-columns:] = True
        hems.append(edge)
    return done


def make(name):
    how = PEOPLE[name]
    body = Body(**how["body"])
    gait = Gait(how, body)
    moving = Moving(gait)
    faces = np.concatenate([triangles("body"), triangles("helper-l-eye", "helper-r-eye")])
    used = np.unique(faces)
    skin_faces = np.searchsorted(used, faces)
    rest = trimesh.Trimesh(body.rest[used], skin_faces, process=False)
    size = body.height / 1.76
    # The pieces of cloth, and what each hangs from.
    cloths = []
    if "skirt" in how:
        y = how["skirt"]["waist"]
        cloths.append((Cloth({**how["skirt"], "sail": 3.2}, ring_of(rest, y, 1.02), 46, 15), "spine05"))
    collar = lambda y, r, z=0.0: lambda angles: np.stack([np.sin(angles) * r * 1.12, np.full(len(angles), y) - 0.03 * np.cos(angles), z + np.cos(angles) * r], 1)
    neck = body.head("neck01")
    if "tunic" in how:
        cloths.append((Cloth({**how["tunic"], "sail": 3.0}, collar(neck[1] + 0.035, 0.105, neck[2] + 0.012), 46, 13), "spine01"))
    if "cloak" in how:
        cloths.append((Cloth({**how["cloak"], "sail": 6.0}, collar(neck[1] + 0.045, 0.118, neck[2] + 0.012), 52, 24), "spine01"))
    if "long_hair" in how: # Below the cap of hair, from ear to ear. It lies over the cloak.
        head = body.head("head")
        cloths.append((Cloth({"long": how["long_hair"], "flare": 0.5, "open": 190, "sail": 3.5}, collar(head[1] + 0.055, 0.082, head[2] + 0.0), 22, 9), "head"))
    if "scarf" in how:
        cloths.append((Cloth({"long": 0.95, "flare": 0.1, "open": 150, "sail": 6.5}, collar(neck[1] + 0.03, 0.095, neck[2] + 0.012), 9, 20), "spine01"))

    def places(joints):
        result = []
        for _, bone in cloths:
            at, turned = joints(bone)
            home = body.head(bone)
            result.append(lambda p, at=at, turned=turned, home=home: at + (p - home) @ turned.T)
        return result

    cycle = int(SECONDS * RATE)
    # Vertex normals of the posed body, without building a mesh each time.
    def normals_of(points):
        t = points[skin_faces]
        face = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        n = np.zeros_like(points)
        for i in range(3):
            np.add.at(n, skin_faces[:, i], face)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    kept, own = {}, np.random.default_rng(5)
    speed = how["stride"] / SECONDS

    def step(points, joints, i, wind):
        skin = points[used]
        n = normals_of(skin)
        tree = cKDTree(skin)
        under = []
        for (cloth, _), place in zip(cloths, places(joints)):
            if i == 0:
                cloth.start(place)
            cloth.step(place, tree, skin, n, wind, own, under)
            under.append(cloth)

    rounds = 5
    for i in range(cycle * rounds + 1):
        t = i / cycle
        blow = min(1.0, t / 1.2)
        gust = np.array([0.5 * np.sin(2 * np.pi * t), 0.9 + 0.5 * np.sin(2 * np.pi * t + 1), -speed * (0.92 + 0.10 * np.sin(4 * np.pi * t))])
        step(*moving.at(t), i, gust * blow)
        if t >= rounds - 2:
            kept[i] = [c.p.copy() for c, _ in cloths]
        if i == cycle * (rounds - 1):
            state = [(c.p.copy(), c.old.copy()) for c, _ in cloths]
    begin = cycle * (rounds - 2)
    frames = []
    for f in range(FRAMES):
        k = f / FRAMES
        def seen(x):
            i = int(x)
            return [a * (1 - x + i) + b * (x - i) for a, b in zip(kept[i], kept[min(i + 1, cycle * rounds)])]
        cloth = [a * (1 - k) + b * k for a, b in zip(seen(begin + cycle * (1 + k)), seen(begin + cycle * k))]
        points = moving.at(k)[0]
        frames.append((points, dressed([c for c, _ in cloths], cloth, points[used], normals_of(points[used]))))
    for (c, _), (p, old) in zip(cloths, state):
        c.p, c.old = p, old
    many = int(STOPPING * RATE)
    for i in range(1, many + int(0.5 * RATE) + 1):
        s = i / many
        wind = np.array([0.4, 0.5, -speed * max(0.16, max(1 - s, 0) ** 1.5)])
        points, joints = moving.at(0, min(s, 1.0))
        step(points, joints, 1, wind)
        for f in range(1, STOP + 1):
            if i == int(round(many * f / STOP)) + (int(0.5 * RATE) if f == STOP else 0):
                frames.append((points, dressed([c for c, _ in cloths], [c.p for c, _ in cloths], points[used], normals_of(points[used]))))
    assert len(frames) == FRAMES + STOP, len(frames)

    # One set of triangles for all frames, thinned out in the middle of a step, with its points tied to the full ones.
    def full(frame):
        points, cloth = frame
        parts = [trimesh.Trimesh(points[used], skin_faces, process=False)]
        if how.get("hair"):
            parts.append(comb(parts[0], body, points, how["hair"] == "tonsure"))
        return parts, [trimesh.Trimesh(p, c.fine_faces, process=False) for p, (c, _) in zip(cloth, cloths)]

    parts, _ = full(frames[3])
    count = [4600, 900]
    ties = []
    for mesh, want in zip(parts, count):
        thin = mesh.simplify_quadric_decimation(face_count=want)
        thin = trimesh.Trimesh(thin.vertices, thin.faces, process=False)
        close = cKDTree(mesh.triangles_center).query(thin.vertices, 10)[1]
        there = [trimesh.triangles.closest_point(mesh.triangles[close[:, k]], thin.vertices) for k in range(10)]
        where = close[np.arange(len(close)), np.argmin([np.linalg.norm(q - thin.vertices, axis=1) for q in there], 0)]
        weight = trimesh.triangles.points_to_barycentric(mesh.triangles[where], trimesh.triangles.closest_point(mesh.triangles[where], thin.vertices))
        ties.append((mesh.faces[where], np.clip(weight, 0, 1), thin.faces))
    every, tones = [], []
    index = None
    for frame in frames:
        parts, drapes = full(frame)
        everything = parts + drapes
        points = np.concatenate([m.vertices for m in everything])
        tree = cKDTree(points)
        v, n, faces_, base = [], [], [], 0
        for mesh, (corner, weight, thin) in zip(parts, ties):
            v.append((mesh.vertices[corner] * weight[..., None]).sum(1))
            normal = (mesh.vertex_normals[corner] * weight[..., None]).sum(1)
            n.append(normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9))
            faces_.append(thin + base)
            base += len(v[-1])
        cuts = []
        for mesh, (cloth, _) in zip(drapes, cloths):
            cuts.append([base, cloth.fine.shape[1], cloth.fine.shape[0], cloth.pleats * 2.0])
            v.append(mesh.vertices), n.append(mesh.vertex_normals), faces_.append(mesh.faces + base)
            base += len(mesh.vertices)
        v, n, index = np.concatenate(v), np.concatenate(n), np.concatenate(faces_)
        open_ = np.ones(len(v))
        for reach, amount in ((0.02, 0.22), (0.045, 0.3), (0.1, 0.3), (0.2, 0.28)):
            open_ -= amount * np.clip(1 - tree.query(v + n * reach)[0] / reach, 0, 1) * 1.2
        every.append((v, n))
        tones.append(np.clip(open_, 0.1, 1))
    tones = np.array(tones)
    # For far away: some of the same points, with fewer triangles between them. The clothes leave out whole columns and
    # rings, so that every fold keeps its crest and its hollow in all frames. Only the body is thinned out where it is flat.
    v = every[3][0]
    bare = trimesh.Trimesh(v[:cuts[0][0]], index[(index < cuts[0][0]).all(1)], process=False)
    near = []
    for level, want in enumerate((5200, 2700, 800)):
        parts = []
        for (first, columns, rows, _), (cloth, _) in zip(cuts, cloths):
            fine = cloth.fine is not cloth.ids
            across = ((3, 6, 12) if fine else (1, 2, 4))[level]
            around = np.arange(0, columns, across) if cloth.shut else np.unique(np.append(np.arange(0, columns, across), columns - 1))
            down = np.unique(np.linspace(0, rows - 1, ((13, 8, 4) if fine else (7, 5, 3))[level]).round().astype(int))
            parts.append(cloth.between(first + down[:, None] * columns + around[None]))
        left = max(want - sum(len(x) for x in parts), (1900, 1100, 420)[level])
        lean = bare.simplify_quadric_decimation(face_count=left)
        ids = cKDTree(bare.vertices).query(lean.vertices)[1][lean.faces]
        parts.append(ids[(ids[:, 0] != ids[:, 1]) & (ids[:, 1] != ids[:, 2]) & (ids[:, 0] != ids[:, 2])])
        near.append(np.concatenate(parts))
    keep(name, np.array([e[0] for e in every]), np.array([e[1] for e in every]), tones, index, near, how, gait, cuts)
    return name, len(v), len(index), [len(x) for x in near], round(gait.stretch, 3)


def keep(name, v, n, tone, index, far, how, gait, cuts):
    count = v.shape[1]
    rows = -(-count // 256)
    low, high = v.reshape(-1, 3).min(0) - 0.001, v.reshape(-1, 3).max(0) + 0.001
    value = np.round((v - low) / (high - low) * 65535).astype(np.uint32)
    grid = np.zeros((len(v), rows * 256, 3), np.uint32)
    grid[:, :count] = value
    grid = grid.reshape(len(v) * rows, 256, 3)
    folder = ROOT / "art/textures/finale_p83"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.concatenate([grid >> 8, grid & 255], 1).astype(np.uint8)).save(folder / f"{name}_places.png", optimize=True)
    turned = np.zeros((len(v), rows * 256, 4), np.uint8)
    turned[:, :count, :3] = np.round((n * 0.5 + 0.5) * 255)
    turned[:, :count, 3] = np.round(tone * 255)
    turned[:, count:, 3] = 255
    Image.fromarray(turned.reshape(len(v) * rows, 256, 4)).save(folder / f"{name}_normals.png", optimize=True)
    text = lambda f: base64.b64encode(f[:, ::-1].astype("<i4").tobytes()).decode() # Godot takes the front to be where they run clockwise.
    part = ROOT / "out" / f"p83_{name}.json"
    part.parent.mkdir(exist_ok=True)
    part.write_text(json.dumps({"points": count, "rows": rows, "low": low.round(5).tolist(), "high": high.round(5).tolist(), "stride": how["stride"], "cloth": cuts, "near": text(index), "mid": text(far[0]), "far": text(far[1]), "tiny": text(far[2])}))
    np.savez(ROOT / "out" / f"p83_{name}.npz", v=v, n=n, tone=tone, index=index)


def look(name, frames=range(0, FRAMES + STOP, 2), size=420):
    from PIL import Image
    data = np.load(ROOT / "out" / f"p83_{name}.npz")
    sheet = []
    for degrees in (90, 30):
        a = np.radians(degrees)
        spin = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
        row = []
        for f in frames:
            v, n, tone, index = data["v"][f], data["n"][f], data["tone"][f], data["index"]
            mesh = trimesh.Trimesh(v, index, process=False)
            p, faces = trimesh.sample.sample_surface(mesh, 500000, seed=1)
            w = trimesh.triangles.points_to_barycentric(mesh.triangles[faces], p)
            gray, normal = (tone[index[faces]] * w).sum(1), (n[index[faces]] * w[..., None]).sum(1)
            q, normal = (p - [0, 0.95, -0.3]) @ spin.T, normal @ spin.T
            normal = np.where(normal[:, 2:] < 0, -normal, normal)
            lit = np.clip(normal @ (np.array([0.55, 0.65, 0.5]) / 0.99), 0, 1) * 0.85 + 0.15
            cell = np.full((size, size), 40, np.uint8)
            x, y = (size / 2 + q[:, 0] * size / 2.4).astype(int), (size / 2 - q[:, 1] * size / 2.15).astype(int)
            ok = (x >= 0) & (x < size) & (y >= 0) & (y < size)
            order = np.argsort(q[:, 2])
            order = order[ok[order]]
            cell[y[order], x[order]] = (np.clip(lit * gray, 0, 1)[order] ** 0.8 * 235).astype(np.uint8)
            row.append(cell)
        half = (len(row) + 1) // 2
        row += [np.full((size, size), 40, np.uint8)] * (half * 2 - len(row))
        sheet += [np.concatenate(row[:half], 1), np.concatenate(row[half:], 1)]
    (ROOT / "out/figures").mkdir(parents=True, exist_ok=True)
    (ROOT / "out/.gdignore").touch()
    Image.fromarray(np.concatenate(sheet)).save(ROOT / "out/figures" / f"p83_{name}.png")


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(PEOPLE)
    with Pool(min(3, len(names))) as pool:
        for said in pool.imap_unordered(make, names):
            print(*said, flush=True)
        if "--look" in sys.argv:
            pool.map(look, names)
    path = ROOT / "data/finale/p83_runners.json"
    made = json.loads(path.read_text()) if path.exists() else {}
    made.update({n: json.loads((ROOT / "out" / f"p83_{n}.json").read_text()) for n in names})
    path.write_text(json.dumps({"frames": FRAMES, "stop": STOP, **{n: made[n] for n in PEOPLE if n in made}}, indent="\t") + "\n")
