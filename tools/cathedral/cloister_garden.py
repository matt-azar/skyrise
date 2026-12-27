#!/usr/bin/env python3
"""Grows the cloister's garden: art/models/cathedral_cloister_garden/garden.glb.

  python3 tools/cathedral/cloister_garden.py

Every mesh carries its paint in its points, and alpha is how far a point moves in a draft, as
game/props/cathedral/cloister_leaf.gdshader wants it. The growing is shared with Brutus' orchard.
"""
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/rome"))
from brutus_models import Build, grass, save, tree

UP = np.array([0.0, 1, 0])
GREEN = np.array([0.24, 0.36, 0.16])


def whorl(made, at, n, long, wide, color, lift=0.25, sway=0.6, turn=0.0, droop=0.2, fold=0.15):
    a = turn + np.arange(n) / n * math.tau
    way = np.stack([np.cos(a), np.full(n, lift), np.sin(a)], 1)
    made.leaves(np.tile(np.asarray(at, float), (n, 1)), way, np.tile(UP, (n, 1)), np.full(n, long), np.full(n, wide), np.tile(np.asarray(color, float), (n, 1)), np.full(n, sway), droop, fold)


def stem(made, foot, tip, color=GREEN, r=0.0022, bend=0.03):
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    middle = (foot + tip) / 2 + np.array([made.dice.normal(0, bend), 0, made.dice.normal(0, bend)])
    made.tube([foot, middle, tip], [r, r * 0.9, r * 0.6], [color] * 3, 3, [0, 0.35, 0.8])
    return middle


def tufts(name, seed, count, tall, body, half=0.44):
    """A bed about 1.1 m square with plants on a loose grid. `body` draws one plant at a foot."""
    made = Build(seed)
    dice = made.dice
    n = math.ceil(math.sqrt(count))
    for i in range(count):
        x = (i % n + 0.5) / n * 2 * half - half + dice.normal(0, 0.03)
        z = (i // n + 0.5) / math.ceil(count / n) * 2 * half - half + dice.normal(0, 0.03)
        body(made, np.array([x, 0, z]), tall * dice.uniform(0.8, 1.12))
    made.done(name)


def rosemary(made, foot, tall):
    dice = made.dice
    for _ in range(7):
        a, lean = dice.uniform(0, math.tau), dice.uniform(0.05, 0.45)
        tip = foot + np.array([math.cos(a) * lean * tall, tall * dice.uniform(0.7, 1), math.sin(a) * lean * tall])
        middle = stem(made, foot, tip, (0.36, 0.30, 0.22), 0.004)
        n = 20
        t = dice.uniform(0.12, 1, n)[:, None]
        at = np.where(t < 0.5, foot + (middle - foot) * t * 2, middle + (tip - middle) * (t * 2 - 1))
        way = dice.normal(0, 1, (n, 3)) * [1, 0.4, 1] + [0, 0.8, 0]
        made.leaves(at, way, dice.normal(0, 0.3, (n, 3)) + UP, dice.uniform(0.035, 0.055, n), np.full(n, 0.008), np.array([0.27, 0.36, 0.25]) * dice.uniform(0.75, 1.15, (n, 1)), t[:, 0] * 0.6, 0.1, 0.1)
        whorl(made, tip - [0, 0.03, 0], 4, 0.012, 0.008, (0.52, 0.55, 0.83), 0.4)


def lavender(made, foot, tall):
    dice = made.dice
    n = 16
    whorl(made, foot, n, 0.16, 0.012, (0.42, 0.48, 0.40), 1.3, 0.3)
    for _ in range(9):
        a, lean = dice.uniform(0, math.tau), dice.uniform(0.05, 0.4)
        tip = foot + np.array([math.cos(a) * lean * tall, tall * dice.uniform(0.75, 1), math.sin(a) * lean * tall])
        stem(made, foot, tip, (0.40, 0.47, 0.36), 0.0018)
        for k in range(4):
            whorl(made, tip + [0, k * 0.014 - 0.03, 0], 4, 0.013, 0.010, np.array([0.45, 0.36, 0.70]) * (0.85 + 0.1 * k), 0.8, 0.8, k)


def lily(made, foot, tall):
    """A Madonna lily: one straight stem clothed in narrow leaves, with white trumpets at the top."""
    dice = made.dice
    tip = foot + np.array([dice.normal(0, 0.03), tall, dice.normal(0, 0.03)])
    stem(made, foot, tip, (0.33, 0.47, 0.22), 0.0042, 0.008)
    whorl(made, foot, 9, 0.17, 0.030, (0.27, 0.42, 0.20), 0.7, 0.2, dice.uniform(0, 6), 0.7)
    for t in np.linspace(0.12, 0.8, 11):
        whorl(made, foot + (tip - foot) * t, 5, 0.085 - 0.045 * t, 0.013, np.array([0.29, 0.45, 0.21]) * dice.uniform(0.85, 1.12), 0.55, 0.3 + 0.4 * t, t * 40, 0.35)
    count = int(dice.integers(4, 6))
    for k in range(count):
        a = k * 2.4 + dice.uniform(-0.3, 0.3)
        out = np.array([math.cos(a), 0.25 + 0.2 * k, math.sin(a)])
        out /= np.linalg.norm(out)
        neck = tip + [0, 0.018 * k - 0.05, 0]
        throat = neck + out * 0.045
        made.tube([neck, throat], [0.0016, 0.004], [(0.55, 0.68, 0.40)] * 2, 4, [0.7, 0.8])
        across = np.cross(out, UP); across /= np.linalg.norm(across)
        other = np.cross(out, across)
        b = np.arange(6) / 6 * math.tau + k
        way = np.cos(b)[:, None] * across + np.sin(b)[:, None] * other + out * 1.9
        made.leaves(np.tile(throat - out * 0.012, (6, 1)), way, np.tile(-out, (6, 1)) + way * 0.1, np.full(6, 0.068), np.where(np.arange(6) % 2, 0.044, 0.036), np.tile([0.95, 0.95, 0.90], (6, 1)), np.full(6, 0.8), -0.5, 0.2)
        for q in range(3):
            c = q * 2.1
            end = throat + out * 0.048 + (across * math.cos(c) + other * math.sin(c)) * 0.013
            made.tube([throat, end], [0.0009, 0.0009], [(0.80, 0.84, 0.55)] * 2, 3, [0.8, 0.8])
            made.ball(end, np.array([0.0026, 0.004, 0.0026]), (0.84, 0.58, 0.12), 3, 5, 0, 0.8)
    for k in range(2): # Buds that have not opened
        a = dice.uniform(0, 6)
        made.tube([tip, tip + [math.cos(a) * 0.022, 0.03, math.sin(a) * 0.022], tip + [math.cos(a) * 0.036, 0.075, math.sin(a) * 0.036]], [0.002, 0.008, 0.001], [(0.5, 0.63, 0.36), (0.75, 0.83, 0.62), (0.80, 0.86, 0.68)], 5, [0.8, 0.8, 0.8])


def bedstraw(made, foot, tall):
    """Our Lady's bedstraw: thin lax stems with needle leaves in rings, and a froth of small yellow flowers."""
    dice = made.dice
    for _ in range(7):
        a, lean = dice.uniform(0, math.tau), dice.uniform(0.2, 0.75)
        tip = foot + np.array([math.cos(a) * lean * tall, tall * dice.uniform(0.6, 1), math.sin(a) * lean * tall])
        middle = stem(made, foot, tip, (0.36, 0.44, 0.22), 0.0016)
        for t in np.linspace(0.15, 0.62, 3):
            at = foot + (middle - foot) * t * 2 if t < 0.5 else middle + (tip - middle) * (t * 2 - 1)
            whorl(made, at, 7, 0.026, 0.0035, (0.27, 0.40, 0.18), 0.1, 0.4, t * 30, 0.3)
        n = 24
        t = dice.uniform(0.62, 1.06, n)[:, None]
        spread = (1.12 - t) * 0.11 * tall / 0.34
        at = middle + (tip - middle) * (t * 2 - 1) + dice.normal(0, 1, (n, 3)) * spread * [1, 0.45, 1]
        made.leaves(at, dice.normal(0, 1, (n, 3)) + [0, 0.7, 0], np.tile(UP, (n, 1)), dice.uniform(0.013, 0.020, n), dice.uniform(0.012, 0.017, n), np.array([0.92, 0.80, 0.16]) * dice.uniform(0.82, 1.06, (n, 1)), np.full(n, 0.8), 0.1, 0.2)


def mantle(made, foot, tall):
    """Our Lady's mantle: round pleated leaves like a spread cloak, under sprays of green-gold flowers."""
    dice = made.dice
    for k in range(11):
        a, reach = k * 2.4 + dice.uniform(-0.2, 0.2), 0.03 + 0.012 * k
        high = tall * (0.75 - 0.035 * k) * dice.uniform(0.85, 1.1)
        at = foot + np.array([math.cos(a) * reach, high, math.sin(a) * reach])
        made.tube([foot, at], [0.0016, 0.0013], [(0.42, 0.52, 0.28)] * 2, 3, [0, 0.4])
        out = np.array([math.cos(a) * 0.45, 1.0, math.sin(a) * 0.45]); out /= np.linalg.norm(out)
        across = np.cross(out, [math.sin(a), 0, -math.cos(a)]); across /= np.linalg.norm(across)
        other = np.cross(out, across)
        size, n = dice.uniform(0.045, 0.062), 9
        b = np.linspace(0.35, math.tau - 0.35, n) + (0 if across[0] * math.cos(a) + across[2] * math.sin(a) < 0 else math.pi) # The notch is at the stalk
        way = np.cos(b)[:, None] * across + np.sin(b)[:, None] * other + out * 0.22
        made.leaves(np.tile(at, (n, 1)), way, np.tile(out, (n, 1)), np.full(n, size), np.full(n, size * 0.80), np.array([0.36, 0.50, 0.27]) * dice.uniform(0.85, 1.12) * (1 + 0.07 * (np.arange(n) % 2))[:, None], np.full(n, 0.35), 0.05, 0.16)
    for _ in range(4):
        a, lean = dice.uniform(0, math.tau), dice.uniform(0.1, 0.5)
        tip = foot + np.array([math.cos(a) * lean * tall, tall * dice.uniform(0.95, 1.25), math.sin(a) * lean * tall])
        stem(made, foot, tip, (0.44, 0.53, 0.26), 0.0014)
        n = 26
        at = tip + dice.normal(0, 1, (n, 3)) * [0.026, 0.018, 0.026]
        made.leaves(at, dice.normal(0, 1, (n, 3)) + [0, 0.8, 0], np.tile(UP, (n, 1)), np.full(n, 0.010), np.full(n, 0.009), np.array([0.74, 0.78, 0.26]) * dice.uniform(0.85, 1.1, (n, 1)), np.full(n, 0.7), 0.1, 0.2)


def marigold(made, foot, tall):
    dice = made.dice
    for _ in range(3):
        a, lean = dice.uniform(0, math.tau), dice.uniform(0.05, 0.4)
        tip = foot + np.array([math.cos(a) * lean * tall, tall * dice.uniform(0.7, 1), math.sin(a) * lean * tall])
        middle = stem(made, foot, tip, (0.32, 0.44, 0.18), 0.003)
        whorl(made, middle, 5, 0.09, 0.024, (0.30, 0.43, 0.17), 0.5, 0.4, dice.uniform(0, 6), 0.5)
        whorl(made, foot + [0, 0.02, 0], 4, 0.11, 0.030, (0.27, 0.40, 0.16), 0.6, 0.2, dice.uniform(0, 6), 0.6)
        color = np.array([(0.90, 0.50, 0.08), (0.92, 0.62, 0.12)][dice.integers(2)])
        whorl(made, tip, 13, 0.030, 0.011, color, 0.1, 0.8)
        whorl(made, tip + [0, 0.003, 0], 9, 0.019, 0.010, color * 0.9, 0.6, 0.8, 0.4)
        made.ball(tip + [0, 0.004, 0], np.array([0.007, 0.004, 0.007]), (0.42, 0.22, 0.07), 3, 6, 0, 0.8)


BOX = np.array([0.19, 0.29, 0.13])


def coat(made, at, out, size=0.022):
    """Small leaves over a clipped surface, tight against it."""
    dice, n = made.dice, len(at)
    way = np.cross(out, dice.normal(0, 1, (n, 3))) + out * 0.45
    shade = dice.uniform(0.75, 1.35, (n, 1)) * (0.8 + 0.3 * np.clip(out[:, 1:2], 0, 1))
    made.leaves(at, way, out, dice.uniform(0.8, 1.3, n) * size, np.full(n, size * 0.62), BOX * shade + dice.uniform(0, 0.03, (n, 1)), np.full(n, 0.05), 0.2, 0.2)


def hedge(name, seed, wide=1.12, high=0.24, thick=0.14, leaves=2000):
    """Clipped box round a bed, with its corners a little proud."""
    made = Build(seed)
    dice, h = made.dice, wide / 2
    clipped(made, h, high, thick)
    for ax, az, bx, bz in ((-h, -h, h, -h), (h, -h, h, h), (h, h, -h, h), (-h, h, -h, -h)):
        n = leaves // 4
        t, face = dice.random((n, 1)), dice.integers(0, 5, n)
        base = np.array([[ax, 0, az]]) + (np.array([[bx, 0, bz]]) - [[ax, 0, az]]) * t
        side = np.array([bz - az, 0, ax - bx]) / wide
        v = dice.random((n, 1))
        out = np.where((face < 2)[:, None], side, np.where((face < 4)[:, None], -side, UP))
        at = base + np.where((face < 4)[:, None], out * thick / 2 + UP * v * high, UP * high + side * (v - 0.5) * thick)
        coat(made, at + out * 0.013, out, 0.032)
    made.done(name)


def clipped(made, h, high, thick, along=22):
    """The body of a square hedge: one skin with soft shoulders, lumpy where the shears left it, and darker in its hollows."""
    around = [(-1.0, 0.0), (-1.06, 0.35), (-1.0, 0.78), (-0.72, 0.99), (0.0, 1.03), (0.72, 0.99), (1.0, 0.78), (1.06, 0.35), (1.0, 0.0)]
    lump = lambda p: np.sin(p[0] * 31 + 1.3) * np.sin(p[1] * 37 + 0.4) * np.sin(p[2] * 29 + 2.1) + 0.6 * np.sin(p[0] * 67 + p[1] * 40) * np.sin(p[2] * 71 + 0.8)
    for side in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][side]
        points, colors, normals, faces = [], [], [], []
        for i in range(along + 1):
            t = i / along * 2 - 1
            corner = (t > 0.999) - (t < -0.999) # Both sides end alike, so that no gap is left
            for u, v in around:
                r = h + u * thick / 2
                x, z = r * t, -r
                p = np.array([c * x - s * z, v * high, s * x + c * z])
                out = np.array([c * corner * u + s * u, max(0.0, v * 2 - 1) * (1 - abs(u) * 0.5) + 0.12, s * corner * u - c * u])
                out /= np.linalg.norm(out)
                k = lump(p)
                points.append(p + out * k * 0.007)
                normals.append(out)
                colors.append([*(BOX * (0.42 + 0.20 * k + 0.16 * v)), 0])
        n = len(around)
        for i in range(along):
            for q in range(n - 1):
                a = i * n + q
                faces += [(a, a + 1, a + n), (a + 1, a + n + 1, a + n)]
        made.add(points, normals, colors, faces)


def topiary(name, seed, parts, leaves):
    """Clipped box in balls and cones on a stem: parts are (height of the middle, radius, how tall for its width)."""
    made = Build(seed)
    dice = made.dice
    made.tube([(0, 0, 0), (0, parts[-1][0], 0)], [0.02, 0.012], [(0.36, 0.30, 0.24)] * 2, 6)
    total = sum(q[1] ** 2 * q[2] for q in parts)
    for y, r, tall in parts:
        made.ball(np.array([0, y, 0]), np.array([r, r * tall, r]) * 0.96, BOX * 0.55, 7, 12)
        n = int(leaves * r * r * tall / total)
        out = dice.normal(0, 1, (n, 3))
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        coat(made, np.array([0, y, 0]) + out * [r, r * tall, r], out)
    made.done(name)


def bloom(made, at, out, size, color):
    """A rose: three rings of petals, closing toward the middle."""
    out = np.asarray(out, float) / np.linalg.norm(out)
    across = np.cross(out, [0.3, 1, 0.2])
    across /= np.linalg.norm(across)
    other = np.cross(out, across)
    for ring, (n, rise, long) in enumerate(((6, 0.25, 1.0), (5, 0.9, 0.8), (4, 2.2, 0.62))):
        a = ring * 0.5 + np.arange(n) / n * math.tau
        way = np.cos(a)[:, None] * across + np.sin(a)[:, None] * other + out * rise
        made.leaves(np.tile(at, (n, 1)), way, np.tile(out, (n, 1)) - way * 0.2, np.full(n, size * long), np.full(n, size * long * 1.05), np.tile(np.asarray(color) * (1 - ring * 0.08), (n, 1)), np.full(n, 0.25), -0.25, 0.3)


def climber(name, seed, tall=2.7, wide=0.5, stems=4, leaves=360, blooms=17, color=(0.86, 0.72, 0.70)):
    """A rose climbing a column, whose face is at z = 0, toward +z."""
    made = Build(seed)
    dice = made.dice
    spots, ways = [], []
    for i in range(stems):
        turns, start = dice.uniform(0.8, 1.6) * dice.choice([-1, 1]), dice.uniform(-0.5, 0.5)
        top = tall * dice.uniform(0.7, 1.0)
        path = []
        for t in np.linspace(0, 1, 16):
            a = start + turns * t * 2.6
            spread = 0.10 + wide * max(0, t - 0.55) * 1.1
            path.append((math.sin(a) * spread + dice.normal(0, 0.012), t * top, 0.10 + 0.05 * math.cos(a * 1.7) + dice.normal(0, 0.008)))
        made.tube(path, np.linspace(0.011, 0.003, 16), [(0.33, 0.30, 0.20)] * 16, 5, np.linspace(0, 0.3, 16))
        spots += path[2:]
        ways += [np.array(path[k]) - np.array(path[k - 1]) for k in range(2, 16)]
    spots, ways = np.array(spots), np.array(ways)
    k = dice.choice(len(spots), leaves, p=(q := spots[:, 1] + 0.6) / q.sum())
    at = spots[k] + dice.normal(0, 0.05, (leaves, 3)) * [1.3, 1, 0.5]
    way = dice.normal(0, 0.8, (leaves, 3)) + [0, -0.1, 0.5]
    made.leaves(at, way, dice.normal(0, 0.3, (leaves, 3)) + [0, 0.7, 0.7], dice.uniform(0.045, 0.075, leaves), dice.uniform(0.028, 0.042, leaves), np.array([0.21, 0.32, 0.16]) * dice.uniform(0.75, 1.3, (leaves, 1)), np.full(leaves, 0.35))
    for i in dice.choice(len(spots), blooms, replace=False, p=(q := spots[:, 1] ** 2) / q.sum()):
        out = np.array([dice.normal(0, 0.5), dice.uniform(-0.1, 0.5), 1])
        bloom(made, spots[i] + out / np.linalg.norm(out) * 0.075, out, dice.uniform(0.034, 0.05), np.array(color) * dice.uniform(0.88, 1.08))
    made.done(name)


# Cut flowers for a vase. Each stands on the bottom of the vase and leans out along +x.

def cut_flower(name, seed, tall, head):
    made = Build(seed)
    tip = np.array([0.16, tall, 0.0])
    made.tube([(0, 0, 0), (0.03, tall * 0.4, 0.004), (0.09, tall * 0.75, 0), tip], [0.0028, 0.0026, 0.0022, 0.002], [(0.28, 0.42, 0.18)] * 4, 5, [0, 0, 0.1, 0.2])
    head(made, tip, np.array([0.45, 0.9, 0]))
    made.done(name)


def rose_head(made, tip, way):
    bloom(made, tip, way, 0.048, (0.90, 0.80, 0.76))
    for t in (0.55, 0.75):
        whorl(made, tip * [t * 0.8, t, 1], 3, 0.06, 0.034, (0.22, 0.34, 0.17), 0.3, 0.15, t * 9)


def lily_head(made, tip, way):
    across, other = np.array([0.9, -0.45, 0]), np.array([0, 0, 1.0])
    for ring, n in ((0, 3), (1, 3)):
        a = ring * math.pi / 3 + np.arange(3) / 3 * math.tau
        out = np.cos(a)[:, None] * across + np.sin(a)[:, None] * other + way * 0.9
        made.leaves(np.tile(tip, (3, 1)), out, np.tile(way, (3, 1)), np.full(3, 0.1), np.full(3, 0.050), np.tile([0.95, 0.94, 0.88], (3, 1)), np.full(3, 0.15), 0.7, 0.2)
    for k in range(5):
        a = k * 1.257
        end = tip + way * 0.065 + (across * math.cos(a) + other * math.sin(a)) * 0.018
        made.tube([tip, end], [0.001, 0.001], [(0.75, 0.8, 0.5)] * 2, 3)
        made.ball(end, np.array([0.003, 0.005, 0.003]), (0.72, 0.38, 0.10), 3, 5)
    for t in (0.4, 0.6, 0.8):
        whorl(made, tip * [t * 0.8, t, 1], 4, 0.07, 0.013, (0.26, 0.40, 0.18), 0.5, 0.1, t * 11)


def holly_head(made, tip, way):
    for k, (dx, dy, dz) in enumerate(((0, 0, 0), (-0.05, -0.05, 0.05), (0.04, -0.07, -0.05))):
        at = tip + [dx, dy, dz]
        made.tube([tip - [0.04, 0.12, 0], at], [0.0018, 0.0015], [(0.42, 0.50, 0.58)] * 2, 4)
        made.ball(at + [0, 0.012, 0], np.array([0.014, 0.021, 0.014]), (0.36, 0.43, 0.68), 5, 8)
        whorl(made, at, 9, 0.052, 0.011, (0.42, 0.52, 0.66), 0.15, 0.1, k, 0.1, 0.4)


def lavender_head(made, tip, way):
    for dx, dz in ((0, 0), (-0.05, 0.03), (-0.03, -0.04)):
        for k in range(7):
            whorl(made, tip + [dx + k * 0.004, k * 0.013 - 0.05, dz], 5, 0.013, 0.010, np.array([0.45, 0.36, 0.72]) * (0.85 + 0.05 * k), 0.8, 0.1, k)
        made.tube([tip - [0.08, 0.22, 0], tip + [dx, -0.05, dz]], [0.0015, 0.0012], [(0.40, 0.47, 0.36)] * 2, 3)


def fern_head(made, tip, way):
    n = 26
    t = np.repeat(np.linspace(0.3, 1.0, n // 2), 2)[:, None]
    at = np.concatenate([tip[0] * t ** 1.8, tip[1] * t, 0 * t], 1)
    side = np.where(np.arange(n) % 2 == 0, 1, -1)
    long = 0.085 * np.sin(np.linspace(0.45, math.pi, n) ** 1) + 0.012
    made.leaves(at, np.stack([np.full(n, 0.25), np.full(n, 0.35), side], 1), np.tile([-0.5, 0.8, 0.0], (n, 1)), long, long * 0.28, np.array([0.27, 0.43, 0.18]) * made.dice.uniform(0.9, 1.15, (n, 1)), np.full(n, 0.2), 0.3)


def marigold_head(made, tip, way):
    for ring, (n, long, lift) in enumerate(((14, 0.036, 0.1), (11, 0.028, 0.5), (7, 0.018, 1.1))):
        whorl(made, tip + [0, ring * 0.003, 0], n, long, 0.013, np.array([0.92, 0.55, 0.10]) * (1 - 0.07 * ring), lift, 0.1, ring * 0.3)
    whorl(made, tip * [0.5, 0.6, 1], 4, 0.07, 0.020, (0.30, 0.43, 0.17), 0.5, 0.1)


def bird(name, flying):
    """A small brown bird, facing +z. Feet at the origin."""
    made = Build(3)
    back, belly, face = (0.38, 0.29, 0.20), (0.70, 0.62, 0.50), (0.68, 0.36, 0.17)
    made.ball(np.array([0, 0.052, 0]), np.array([0.026, 0.026, 0.042]), back, 6, 10, 0, 0, None)
    made.ball(np.array([0, 0.046, 0.007]), np.array([0.0245, 0.025, 0.036]), belly, 6, 10)
    made.ball(np.array([0, 0.086, 0.030]), np.array([0.018, 0.018, 0.020]), back, 6, 10)
    made.ball(np.array([0, 0.074, 0.033]), np.array([0.0185, 0.019, 0.0185]), face, 6, 10)
    made.tube([(0, 0.085, 0.047), (0, 0.083, 0.061)], [0.0035, 0.0006], [(0.2, 0.17, 0.14)] * 2, 5)
    for s in (-1, 1):
        made.ball(np.array([s * 0.0155, 0.090, 0.038]), np.array([0.003, 0.003, 0.003]), (0.03, 0.03, 0.03), 3, 6)
        made.tube([(s * 0.009, 0.03, 0.0), (s * 0.010, 0.0, 0.008 if not flying else -0.02)], [0.0015, 0.0013], [(0.42, 0.30, 0.22)] * 2, 3)
        n = 5
        k = np.arange(n)
        if flying:
            at = np.stack([np.full(n, s * 0.018), np.full(n, 0.066), 0.02 - k * 0.012], 1)
            made.leaves(at, np.stack([np.full(n, s * 1.0), np.full(n, 0.35), -0.15 * k], 1), np.tile(UP, (n, 1)), 0.115 - k * 0.009, np.full(n, 0.03), np.tile(np.array(back) * 0.9, (n, 1)), np.zeros(n), 0.2)
        else:
            at = np.stack([np.full(n, s * 0.024), 0.070 - k * 0.006, np.full(n, 0.024)], 1)
            made.leaves(at, np.stack([np.full(n, s * 0.05), np.full(n, -0.12), np.full(n, -1.0)], 1), np.tile([s * 1.0, 0.4, 0], (n, 1)), 0.075 - k * 0.006, np.full(n, 0.016), np.tile(np.array(back) * 0.8, (n, 1)) * (1 + 0.12 * (k % 2))[:, None], np.zeros(n), 0.1)
    n = 4
    k = np.arange(n) - 1.5
    made.leaves(np.tile([0, 0.056, -0.034], (n, 1)), np.stack([k * 0.12, np.full(n, 0.05), np.full(n, -1.0)], 1), np.tile(UP, (n, 1)), np.full(n, 0.056), np.full(n, 0.013), np.tile(np.array(back) * 0.7, (n, 1)), np.zeros(n), 0.1)
    made.done(name)


def moth():
    made = Build(4)
    for s in (-1, 1):
        made.leaves(np.array([[0, 0, 0.004], [0, 0, -0.002]]), np.array([[s, 0.1, 0.35], [s, 0.1, -0.55]]), np.tile(UP, (2, 1)), np.array([0.024, 0.018]), np.array([0.017, 0.015]), np.array([[0.75, 0.68, 0.55], [0.82, 0.76, 0.64]]), np.array([1.0, 1.0]), 0.1, 0.1)
    made.ball(np.array([0, 0, 0.0]), np.array([0.0025, 0.0025, 0.009]), (0.5, 0.42, 0.32), 3, 5)
    made.done("moth")


if __name__ == "__main__":
    tufts("rosemary", 1, 12, 0.44, rosemary)
    tufts("lavender", 2, 12, 0.46, lavender)
    tufts("lily", 3, 9, 0.78, lily)
    tufts("mantle", 4, 9, 0.24, mantle)
    tufts("bedstraw", 5, 9, 0.34, bedstraw)
    tufts("marigold", 6, 16, 0.36, marigold)
    tufts("lilies", 21, 4, 0.82, lily, 0.17)
    hedge("hedge", 7)
    topiary("box_ball", 8, [(0.30, 0.27, 1.0)], 420)
    topiary("box_tiers", 9, [(0.24, 0.24, 0.9), (0.66, 0.19, 0.9), (1.0, 0.14, 0.95)], 620)
    tree("medlar", 12, [(0, 0, 0), (0.05, 0.2, 0.02), (0.14, 0.4, 0.05), (0.24, 0.58, 0.06), (0.27, 0.8, 0.03), (0.2, 1.05, 0.0), (0.12, 1.3, -0.02)], ((0.05, 2.2, 0), (1.25, 0.8, 1.2)), ((0.19, 0.28, 0.13), (0.35, 0.42, 0.18), (0.66, 0.44, 0.14)), (16, 0.022, (0.50, 0.34, 0.18), (0.60, 0.40, 0.22), 0.0), 1500, 300, bark=(0.36, 0.33, 0.29), thick=0.014)
    grass("grass_mid", 13, 400, 0.17, 0.46, 3)
    grass("grass_short", 14, 380, 0.09, 0.46, 1)
    climber("rose", 15)
    climber("rose_b", 16, 2.3, 0.6, 4, 300, 13)
    for name, tall, head in (("rose", 0.40, rose_head), ("lily", 0.52, lily_head), ("holly", 0.46, holly_head), ("lavender", 0.42, lavender_head), ("fern", 0.44, fern_head), ("marigold", 0.34, marigold_head)):
        cut_flower("cut_" + name, 20, tall, head)
    bird("bird", False)
    bird("bird_flying", True)
    moth()
    save(ROOT / "art/models/cathedral_cloister_garden/garden.glb")
