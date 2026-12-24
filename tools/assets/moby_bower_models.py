#!/usr/bin/env python3
"""Makes the models of the bower, the nursery and the white room, all from our own arithmetic:
game/props/moby/bower_skeleton.glb, bower_green.glb, bower_whales.glb and bower_white.glb.

  tools/assets/moby_bower_models.py [skeleton] [green] [whales] [white]

The skeleton is a sperm whale's, 14 m long: the basin of the skull with its uneven blowholes, 43
vertebrae, ten ribs on a side as the book counts them, shoulder blades and hands, and no hips. It
lies along x with its head to the west, and the origin is on the ground under its breast.
"""
import sys
from pathlib import Path

from moby_bower_kit import *

OUT = Path(__file__).resolve().parents[2] / "game/props/moby"
BONE, OLD_BONE, MOSS = tint("#d9cdb0"), tint("#a8946a"), tint("#4c5a2a")
WOOD, ROPE = tint("#5a4630"), tint("#8f7a55")
rng = np.random.default_rng(1851)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bone_paint(p, n):
    """Ivory where it is worn, brown in the pores, and mossy on top."""
    c = BONE[None] * (0.86 + 0.12 * speckle(p, 5, 2))[:, None]
    old = smooth(0.1, 0.9, speckle(p, 13, 5))[:, None] * 0.55
    c = c * (1 - old) + OLD_BONE * old
    green = (smooth(0.55, 0.95, n[:, 1]) * smooth(-0.2, 0.6, speckle(p, 6, 9)))[:, None] * 0.55
    return c * (1 - green) + MOSS * green


# --- The skeleton ------------------------------------------------------------------------

SPINE = np.array(bend([(-3.2, 2.02, 0), (-2.65, 2.36, 0), (-2.0, 2.62, 0), (-0.6, 2.78, 0), (1.4, 2.74, 0), (3.0, 2.52, 0.02),
                       (4.5, 2.1, 0.12), (5.8, 1.6, 0.36), (6.8, 1.16, 0.7), (7.4, 0.92, 1.0)], 24))
_far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(SPINE, axis=0), axis=1))])
LENGTH = _far[-1]


def on_spine(s):
    at = np.array([np.interp(s, _far, SPINE[:, k]) for k in range(3)])
    ahead = np.array([np.interp(s + 0.05, _far, SPINE[:, k]) for k in range(3)]) - np.array([np.interp(s - 0.05, _far, SPINE[:, k]) for k in range(3)])
    return at, ahead / np.linalg.norm(ahead)


def skull():
    def half_width(x):
        return np.interp(x, [-7.12, -6.9, -6.0, -5.2, -4.7, -4.2, -3.7, -3.3], [0.1, 0.2, 0.5, 0.78, 0.95, 1.0, 0.86, 0.6])

    def field(p):
        x, y, z = p.T
        w = half_width(x)
        top = np.interp(x, [-7.12, -6.0, -5.0, -4.4, -3.4], [1.18, 1.32, 1.5, 1.52, 1.6]) - 0.07 * np.clip(1 - (z / w) ** 2, 0, 1) + 0.03
        low = np.interp(x, [-7.12, -6.0, -5.0, -4.2, -3.4], [1.06, 1.02, 0.98, 0.92, 0.98]) + 0.12 * np.clip(np.abs(z) / w, 0, 1) ** 2
        q = np.stack([np.abs(z) - w, np.abs(y - (top + low) / 2) - (top - low) / 2, np.abs(x + 5.2) - 1.95], -1)
        d = np.linalg.norm(np.maximum(q + 0.05, 0), axis=-1) + np.minimum(q.max(-1) + 0.05, 0) - 0.05
        # The great basin: a wall that stands up behind and runs forward down both sides.
        lean = 1 + 0.10 * np.clip(y - 1.5, 0, 2)
        ex, ez = 1.02 * lean, 0.95 * lean
        qx, qz = (x + 4.52) / ex, z / ez
        r = np.sqrt(qx * qx + qz * qz)
        ring = np.abs((r - 1) * np.minimum(ex, ez)) - np.interp(y, [1.4, 2.0, 3.0], [0.16, 0.075, 0.05])
        crest = 1.42 + 1.62 * smooth(-5.75, -3.75, x) ** 1.25 - 0.12 * np.exp(-(z / 0.2) ** 2) + 0.03 * np.sin(z * 9 + x * 5)
        wall = np.maximum(np.maximum(ring, y - crest), 1.0 - y)
        d = smin(d, np.maximum(wall, -(x + 5.8)), 0.10)
        d = smin(d, ball(p, (-3.62, 1.72, 0), (0.32, 0.6, 0.7)), 0.14) # Where the brain was
        d = smin(d, ball(p, (-3.62, 1.35, 0), (0.3, 0.36, 0.9)), 0.12)
        for s in (-1, 1):
            d = smin(d, ball(p, (-3.31, 1.98, s * 0.14), (0.14, 0.17, 0.115)), 0.04) # Condyles
            d = smin(d, bar(p, (-3.75, 1.08, s * 0.82), (-4.55, 1.12, s * 1.03), 0.17, 0.11, (1, 1, 0.75)), 0.09) # Cheekbone
            d = cut(d, ball(p, (-4.86, 1.06, s * 1.02), (0.2, 0.2, 0.2)), 0.05) # The eye
            d = cut(d, bar(p, (-5.35, 1.0, s * 0.94), (-5.0, 1.45, s * 0.92), 0.05, 0.04), 0.03)
        d = cut(d, ball(p, (-3.26, 2.02, 0), (0.24, 0.1, 0.09)), 0.03) # The way to the brain
        d = cut(d, bar(p, (-7.2, 1.30, 0), (-5.1, 1.52, 0.02), 0.05, 0.07), 0.05)
        # The blowholes are not a pair: his breath went up on the left.
        d = cut(d, bar(p, (-4.55, 1.9, 0.24), (-4.35, 0.9, 0.18), 0.17, 0.12), 0.06)
        d = cut(d, bar(p, (-4.42, 1.9, -0.16), (-4.3, 0.9, -0.12), 0.07, 0.05), 0.04)
        return d + 0.008 * speckle(p, 14, 3) + 0.004 * speckle(p, 45, 4)

    return skin(field, (-7.25, 0.75, -1.3), (-3.05, 3.2, 1.3), 0.034, 11000, bone_paint, 0.12, 0.75)


def jaw():
    """Hung by its middle: the origin is there, the tip points west and the teeth down."""
    def field(p):
        x, y, z = p.T
        d = bar(p, (-1.75, 0.0, 0), (0.1, 0.0, 0), 0.055, 0.10, (1, 1.0, 1.0))
        for s in (-1, 1):
            d = smin(d, chain(p, [(-1.6, 0, s * 0.03), (0.1, 0, s * 0.08), (0.9, 0.03, s * 0.42), (1.6, 0.06, s * 0.8)], [0.05, 0.09, 0.11, 0.1], 0.03), 0.03)
            d = smin(d, ball(p, (1.42, 0.13, s * 0.73), (0.34, 0.27, 0.06)), 0.08) # The pan of the jaw
        return cut(d, bar(p, (-1.6, 0.13, 0), (0.15, 0.17, 0), 0.03, 0.05), 0.04) + 0.004 * speckle(p, 20, 5)

    parts = [skin(field, (-1.95, -0.25, -1.0), (1.8, 0.5, 1.0), 0.03, 4200, bone_paint, 0.06)]
    ivory = tint("#e8dcc0")
    for k in range(22):
        x = -1.66 + k * 0.108
        tall = 0.15 * (0.7 + 0.5 * np.sin(np.pi * (k + 2) / 26))
        z = 0.05 if x < 0.1 else np.interp(x, [0.1, 0.9], [0.08, 0.40])
        for s in (-1, 1):
            path = [(x, -0.03, s * z), (x + 0.004, -0.06 - tall * 0.5, s * (z + 0.02)), (x + 0.03, -0.06 - tall, s * (z + 0.012))]
            c = np.repeat(np.array([ivory * 0.6, ivory * 0.8, ivory, ivory, ivory]), 6, 0)
            parts.append(rod(path, [0.026, 0.022, 0.006], c, 6))
    return join(parts)


def vertebra(kind, faces):
    """One bone of the back, its body 1 across: x runs toward the tail."""
    def field(p):
        x, y, z = p.T
        r = np.sqrt(y * y + z * z)
        length = {"neck": 0.17, "breast": 0.40, "loin": 0.46, "tail": 0.42}[kind]
        d = np.maximum(r - 0.5 + 0.09 * np.clip(1 - (x / length) ** 2, 0, 1), np.abs(x) - length)
        d = smin(d, -(-d), 0.02)
        if kind != "tail":
            tall, back = {"neck": (0.95, 0.05), "breast": (1.75, 0.45), "loin": (1.95, 0.28)}[kind]
            for s in (-1, 1):
                d = smin(d, bar(p, (0, 0.38, s * 0.27), (0.03, 0.92, s * 0.10), 0.10, 0.11, (1.7, 1, 0.75)), 0.05)
            d = smin(d, bar(p, (0.05, 0.92, 0), (back, tall, 0), 0.13, 0.12, (2.1 if kind != "neck" else 1.2, 1, 0.5)), 0.05)
            out = {"neck": 0.95, "breast": 0.95, "loin": 1.55}[kind]
            lift = {"neck": -0.1, "breast": 0.42, "loin": 0.02}[kind]
            for s in (-1, 1):
                d = smin(d, bar(p, (0, lift * 0.7, s * 0.4), (0.06, lift, s * out), 0.10, 0.10, (2.0 if kind == "loin" else 1.3, 0.55, 1)), 0.08)
        else:
            d = smin(d, bar(p, (0.0, 0.4, 0), (0.12, 0.95, 0), 0.14, 0.09, (1.8, 1, 0.6)), 0.06)
            for s in (-1, 1):
                d = smin(d, bar(p, (0, 0, s * 0.4), (0.02, 0.0, s * 0.72), 0.12, 0.08, (1.8, 0.6, 1)), 0.06)
        return d + 0.012 * speckle(p, 9, 6)

    return skin(field, (-0.62, -0.62, -1.75), (0.95, 2.2, 1.75), 0.055, faces, lambda p, n: np.ones((len(p), 3)), 0.18, 0.6)


def rib_path(i, side):
    """Rib i of ten, from its joint at the spine to its free end."""
    long = [1.60, 1.88, 2.06, 2.16, 2.24, 2.18, 2.06, 1.86, 1.64, 1.42][i]
    wide = [0.80, 1.0, 1.13, 1.21, 1.25, 1.25, 1.2, 1.12, 1.02, 0.90][i]
    at, _ = on_spine(RIB_AT[i])
    high = long / 1.78
    a = np.radians(np.linspace(6, 142, 15))
    t = np.linspace(0, 1, 15)
    top = at[1] + 0.02
    return np.stack([at[0] + 0.34 * t ** 1.3 + 0.02 * i * t, top - high * (np.cos(a[0]) - np.cos(a)), side * (0.12 + (wide - 0.12) * np.sin(a) ** 0.9 - 0.10 * t)], -1)


RIB_AT = [0.92 + 0.405 * i for i in range(10)]


def skeleton():
    made = {"skull": skull(), "jaw": jaw()}
    kinds = {k: vertebra(k, f) for k, f in (("neck", 420), ("breast", 620), ("loin", 700), ("tail", 260))}
    bones, annals = [], []
    # Two in the neck, ten that bear ribs, and on until they are billiard balls: 43 in all.
    stops = [0.16, 0.50] + RIB_AT + list(np.cumsum(np.linspace(0.40, 0.155, 31)) + RIB_AT[-1])
    scale = (LENGTH - 0.05) / stops[-1]
    stops = [s if i < 12 else RIB_AT[-1] + (s - RIB_AT[-1]) * (LENGTH - 0.05 - RIB_AT[-1]) / (stops[-1] - RIB_AT[-1]) for i, s in enumerate(stops)]
    assert len(stops) == 43, len(stops)
    for i, s in enumerate(stops):
        at, along = on_spine(s)
        side = np.cross(along, [0, 1, 0]); side /= np.linalg.norm(side)
        m = np.stack([along, np.cross(side, along), side], -1)
        gap = stops[i + 1] - s if i < 42 else 0.1
        big = np.interp(i, [0, 2, 11, 18, 24, 36, 42], [0.36, 0.29, 0.34, 0.38, 0.33, 0.17, 0.06])
        kind = "neck" if i < 2 else "breast" if i < 12 else "loin" if i < 25 else "tail"
        tone = bone_paint(np.array([at]), np.array([[0, 0, 1.0]]))[0] * rng.uniform(0.9, 1.08)
        if i > 38:
            shape = skin(lambda p: ball(p, (0, 0, 0), (0.5, 0.5, 0.5)), (-0.6,) * 3, (0.6,) * 3, 0.13, 90, lambda p, n: np.ones((len(p), 3)))
            bones.append(moved((shape[0], shape[1], shape[2] * tone, shape[3], shape[4]), m, at, big))
            continue
        p, n, c, u, t = kinds[kind]
        length = {"neck": 0.17, "breast": 0.40, "loin": 0.46, "tail": 0.42}[kind] * 2
        squeeze = min(gap * 0.86 / (length * big), 1.6)
        fade = np.interp(i, [12, 24], [1, 0.72]) if kind == "loin" else 1.0
        reach = np.where(np.abs(p) > 0.5, 0.5 + (np.abs(p) - 0.5) * fade, np.abs(p)) * np.sign(p)
        shaped = moved((np.stack([p[:, 0], reach[:, 1], reach[:, 2]], -1), n, c, u, t), m, at, (big * squeeze, big, big))
        green = (smooth(0.5, 0.95, shaped[1][:, 1]) * smooth(-0.3, 0.5, speckle(shaped[0], 5, 9)))[:, None] * 0.6
        bones.append((shaped[0], shaped[1], shaped[2] * (tone * (1 - green) + MOSS * green), shaped[3], shaped[4]))
        if 3 <= i <= 22: # The annals are carved on the undersides, where a visitor can read them.
            a = np.radians(np.linspace(200, 340, 9))
            half = gap * 0.36
            r = 0.5 * big * 0.99
            pts = np.array([[(x, r * np.sin(q) * (1 - 0.10 * (1 - (x / half) ** 2)), r * np.cos(q) * (1 - 0.10 * (1 - (x / half) ** 2))) for q in a] for x in np.linspace(-half, half, 4)])
            cell = i % 8
            uv = np.array([[((cell % 4 + v) / 4, (cell // 4 + 0.02 + 0.96 * w) / 2) for w in np.linspace(0, 1, 9)] for v in np.linspace(0.02, 0.98, 4)])
            annals.append(moved(grid_sheet(pts, tone, uv), m, at + np.array([0, -0.004, 0])))
        if 24 <= i <= 34: # Chevrons under the tail
            for q in (-1, 1):
                foot = at + m @ np.array([gap * 0.45, -big * 0.55, q * big * 0.28])
                bones.append(rod([foot, at + m @ np.array([gap * 0.5, -big * 1.0, 0])], [big * 0.13, big * 0.09], tone, 6))
    for i in range(10):
        for side in (-1, 1):
            path = rib_path(i, side)
            t = np.linspace(0, 1, len(path))
            thick = (0.062 if i else 0.078) * np.interp(t, [0, 0.08, 0.3, 0.75, 1], [0.75, 1.0, 0.95, 0.85, 0.62])
            shape = rod(path, thick, BONE, 9, 0.72, (0, 0, side))
            bones.append((shape[0], shape[1], bone_paint(shape[0], shape[1]), shape[3], shape[4]))
    # Shoulder blades, arms and the five-fingered hands of a land animal.
    for side in (-1, 1):
        def blade(p):
            q = p - np.array([-1.92, 2.02, side * 1.10])
            fan = bar(p, (-1.92, 1.72, side * 1.24), (-2.12, 2.40, side * 0.86), 0.10, 0.30, (1, 1, 0.14))
            fan = smin(fan, bar(p, (-1.92, 1.72, side * 1.24), (-1.62, 2.38, side * 0.90), 0.10, 0.26, (1, 1, 0.14)), 0.06)
            fan = smin(fan, bar(p, (-2.05, 1.85, side * 1.22), (-2.32, 1.78, side * 1.26), 0.05, 0.03), 0.04)
            return fan
        bones.append(skin(blade, (-2.7, 1.5, -1.6), (-1.1, 2.85, 1.6), 0.045, 420, bone_paint, 0.05))
        def arm(p):
            z = side
            d = bar(p, (-1.92, 1.64, z * 1.31), (-1.86, 1.34, z * 1.42), 0.105, 0.09, (1, 1, 0.7))
            d = np.minimum(d, bar(p, (-1.95, 1.22, z * 1.45), (-1.97, 0.98, z * 1.50), 0.075, 0.08, (1, 1, 0.55)))
            d = np.minimum(d, bar(p, (-1.76, 1.22, z * 1.45), (-1.70, 1.0, z * 1.50), 0.055, 0.06, (1, 1, 0.55)))
            for a in range(3):
                for b in range(2):
                    d = np.minimum(d, ball(p, (-1.99 + a * 0.12, 0.88 - b * 0.09, z * (1.515 + b * 0.012)), (0.052, 0.042, 0.03)))
            for f, (n, lean) in enumerate(((2, -0.16), (5, -0.05), (5, 0.06), (4, 0.17), (2, 0.28))):
                x, y = -2.02 + f * 0.075, 0.72
                for k in range(n):
                    long = 0.10 - k * 0.012
                    d = np.minimum(d, bar(p, (x, y, z * (1.53 + k * 0.012)), (x + lean * long, y - long * 0.72, z * (1.535 + k * 0.012)), 0.027 - k * 0.003, 0.025 - k * 0.003, (1, 1, 0.7)))
                    x, y = x + lean * long * 1.25, y - long
            return d
        bones.append(skin(arm, (-2.25, 0.1, min(side * 1.2, side * 1.7)), (-1.45, 1.8, max(side * 1.2, side * 1.7)), 0.0165, 2300, bone_paint, 0.03))
    made["bones"] = join(bones)
    made["annals"] = join(annals)
    # What holds him up: a ridge pole with ropes, forked posts, and two cribs of logs.
    work = [rod([(-3.7, 4.24, 0.05), (-1, 4.16, -0.02), (2, 4.12, 0.02), (4.4, 3.98, 0.03)], [0.07, 0.085, 0.08, 0.06], WOOD, 10)]
    for x in (-2.3, -1.1, 0.1, 1.3, 2.6, 4.0):
        s = np.interp(x, SPINE[:, 0], _far); at, _ = on_spine(s)
        for q in (-1, 1):
            work.append(rod([(x, 4.24, q * 0.07), (x, 3.55, q * 0.06), (x, at[1] + 0.12, q * 0.19), (x, at[1] - 0.19, q * 0.08), (x, at[1] - 0.20, 0)], 0.013, ROPE, 5, cap=False))
        work.append(rod([(x + 0.05, 4.2, 0.02), (x + 0.12, 5.55, 0.1)], 0.014, ROPE, 5, cap=False))
        for k in range(3):
            a = np.linspace(0, 2 * np.pi, 10)
            work.append(rod(np.stack([x - 0.03 + k * 0.03 + 0 * a, 4.16 + 0.1 * np.sin(a), 0.1 * np.cos(a)], -1), 0.013, ROPE, 5, cap=False))
    for x in (3.55, 5.05, 6.2):
        at, _ = on_spine(np.interp(x, SPINE[:, 0], _far)); big = np.interp(x, [3, 6.4], [0.20, 0.11])
        work.append(rod([(x, 0, at[2]), (x + 0.02, (at[1] - big) * 0.5, at[2] + 0.015), (x, at[1] - big - 0.12, at[2])], [0.075, 0.06, 0.065], WOOD, 9))
        for q in (-1, 1):
            work.append(rod([(x, at[1] - big - 0.2, at[2]), (x, at[1] - big - 0.02, at[2] + q * (big * 0.8 + 0.04)), (x, at[1] + 0.05, at[2] + q * (big + 0.05))], [0.055, 0.045, 0.03], WOOD, 7))
    for x, high, wide in ((-6.35, 1.02, 0.62), (-3.95, 0.9, 1.05)):
        thick = high / 6
        for layer in range(3):
            y = thick * (2 * layer + 1)
            for q in (-1, 1):
                ends = ((x - 0.36, y, q * wide * 0.72), (x + 0.36, y, q * wide * 0.72)) if layer % 2 else ((x + q * 0.22, y, -wide), (x + q * 0.22, y, wide))
                work.append(rod(np.linspace(*map(np.array, ends), 4), thick * np.array([0.98, 1, 0.99, 1.0]), WOOD * rng.uniform(0.8, 1.15), 10))
    made["work"] = join(work)
    made["trophies"] = trophies()
    write(OUT / "bower_skeleton.glb", made, {"annals"})


def trophies():
    """The ribs were hung with trophies: paddles, shells, spears and carved woods."""
    parts = []
    red, dark, pearl, cowrie = tint("#7c3a26"), tint("#3a2618"), tint("#b9c6be"), tint("#e3d2b0")

    def hang(i, side, t, drop):
        path = rib_path(i, side)
        at = path[int(t * (len(path) - 1))]
        out = np.array([0, 0, side * 0.075])
        foot = at + out + np.array([0, -drop, 0])
        parts.append(rod([at + np.array([0, 0.05, -side * 0.05]), at + out * 0.9, foot], 0.006, ROPE, 4, cap=False))
        return foot

    def paddle(at, side, tone):
        parts.append(rod([at, at + np.array([0.02, -0.75, 0])], [0.017, 0.016], dark, 7))
        shape = np.array([(0.012, 0), (0.06, 0.06), (0.095, 0.2), (0.085, 0.34), (0.045, 0.44), (0.004, 0.5)])
        rows = np.array([[(q * w, -0.72 - y, z) for q, z in ((-1, 0), (-0.5, 0.012), (0, 0.016), (0.5, 0.012), (1, 0), (0.5, -0.012), (0, -0.016), (-0.5, -0.012))] for w, y in shape])
        c = np.array([[tone if (k + (j in (2, 6))) % 2 else dark for j in range(8)] for k in range(6)])
        parts.append(moved(grid_sheet(rows, c, closed=True), None, at + np.array([0.02, 0, 0])))

    def shells(at, count):
        for k in range(count):
            e = (rng.normal(size=3) * 0.004)
            parts.append(moved(turned([(0.0, -0.022), (0.012, -0.012), (0.015, 0.0), (0.010, 0.013), (0.0, 0.02)], cowrie * rng.uniform(0.85, 1.05), 7), spin(rng.uniform(60, 120), 0, rng.uniform(-30, 30)), at + e - np.array([0, 0.034 * k, 0])))

    def disc(at, side, size):
        """A carved round of wood with a star let into it in shell."""
        turn = spin(90, 0, 0)
        parts.append(moved(turned([(0, -0.012), (size * 0.92, -0.012), (size, 0), (size * 0.92, 0.012), (size * 0.8, 0.006), (size * 0.74, 0.012), (0, 0.012)], red, 20), turn, at - np.array([0, size, 0])))
        for k in range(8):
            a = k * np.pi / 4
            for f in (-1, 1):
                q = np.array([[np.cos(a) * r * size - np.sin(a) * w * size, np.sin(a) * r * size + np.cos(a) * w * size, f * 0.0135] for r, w in ((0.12, 0), (0.4, -0.08), (0.68, 0), (0.4, 0.08))])
                n = np.tile([0, 0, f], (4, 1)).astype(float)
                t = np.array([[0, 1, 2], [0, 2, 3]] if f > 0 else [[0, 2, 1], [0, 3, 2]], np.uint32)
                parts.append((q + at - np.array([0, size, 0]), n, np.tile(pearl, (4, 1)), np.zeros((4, 2)), t))

    for i, side, t, what in ((1, 1, 0.5, "paddle"), (3, 1, 0.52, "disc"), (4, 1, 0.62, "shells"), (6, 1, 0.5, "paddle"), (8, 1, 0.5, "disc"),
                             (1, -1, 0.55, "shells"), (2, -1, 0.5, "disc"), (4, -1, 0.5, "paddle"), (6, -1, 0.6, "shells"), (7, -1, 0.5, "disc"), (9, -1, 0.5, "shells")):
        at = hang(i, side, t, {"paddle": 0.1, "disc": 0.14, "shells": 0.06}[what])
        if what == "paddle":
            paddle(at, side, red if i % 2 else tint("#b08a4a"))
        elif what == "disc":
            disc(at, side, 0.13 + 0.02 * (i % 3))
        else:
            shells(at, 9 + i)
    # Inlaid spears, leaned in a row on the last ribs' north side
    for k in range(5):
        foot = np.array([1.75 + k * 0.16, 0, -2.55 + 0.03 * k])
        top = foot + np.array([0.05 * (k - 2), 2.3 + 0.08 * (k % 2), -0.62])
        parts.append(rod(np.linspace(foot, top, 6), [0.013, 0.015, 0.015, 0.015, 0.014, 0.012], np.repeat(np.array([dark, dark, pearl * 0.8, dark, dark, red, red, red]), 7, 0), 7))
        tip = top + (top - foot) * 0.12
        parts.append(rod([top, top + (tip - top) * 0.3, tip], [0.012, 0.03, 0.002], tint("#cfc3a2"), 6, 0.35))
    parts.append(rod([(1.6, 1.45, -2.98), (2.6, 1.45, -2.98)], 0.03, WOOD, 8))
    for x in (1.62, 2.58):
        parts.append(rod([(x, 0, -3.0), (x, 1.5, -3.0)], 0.035, WOOD, 8))
    return join(parts)


JOBS = {"skeleton": skeleton}
if __name__ == "__main__":
    import moby_bower_green, moby_bower_whales, moby_bower_white
    JOBS |= {"green": moby_bower_green.make, "whales": moby_bower_whales.make, "white": moby_bower_white.make}
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
