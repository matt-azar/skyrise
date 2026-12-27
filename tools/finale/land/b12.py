#!/usr/bin/env python3
"""B12, the rain: a long low cavern with a field of mud, and the hound across its far end. See docs/divine_comedy.md.

The cavern runs from the gate at z = 24 north to the ledge with the next one at z = -48. The hound (b12_hound.py) lies with
its shoulders at HOUND. The mud is a model of its own, finer than the rock. How high it is goes into
data/finale/b12_ground.json, for the water, the rain and whatever lies on it.
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

KEYS = [Key((0, 13.5, -42), 84, 0.2), Key((3, 8.6, -2), 34, 0.35)]
HOUND = (0, -24) # Also in b12_hound.gd.
WATER = -0.09 # Where the puddles stand. Also in b12_rain.gd.
NORTH, SOUTH, SIDE = -58.0, 28.0, 26.0 # What the heights cover, for b12_field.gd.
STEP = 0.25

# Of the cavern along z: half its width, and how high it is.
ALONG = [28, 24, 18, 9, 0, -8, -14, -20, -26, -34, -40, -47, -57]
WIDE = [3, 5.0, 9, 15, 19, 17.5, 13.0, 9.8, 8.8, 9.4, 14, 19, 19]
HIGH = [4, 4.6, 5.0, 6.0, 7.6, 9.4, 12.5, 14.5, 15.5, 16, 18, 20, 19]
PILLARS = [(-10.5, 9, 1.5), (11.5, 1, 1.9), (-13, -8, 1.7), (14.6, -9.5, 1.4), (6.2, 15, 0.8), (-6.6, 16.5, 0.6)]
GATE = (-47.8, 6.0) # Where the next gate stands, and how high.


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def snow(x, z):
    """How much dirty snow and hail lies here, from 0 to 1. It drifts against the west wall and the pillars."""
    wide = np.interp(-z, [-a for a in ALONG], WIDE)
    p = np.column_stack([x, np.zeros_like(x), z])
    lie = smooth(0.42, 0.95, -x / wide) * smooth(22, 10, z) * smooth(-18, -7, z)
    for px, pz, r in PILLARS[:3]:
        lie = np.maximum(lie, smooth(r + 3.2, r + 0.4, np.hypot(x - px - 0.9, z - pz - 0.7)))
    return np.clip(lie * 1.35 + noise(p, 3.2, 71, 3) * 0.6 - 0.3, 0, 1)


def rills(x, z):
    """Channels that the rain has cut in the way up to the gate."""
    deep = 0
    for at, sway, wide in ((-0.9, 0.8, 0.16), (0.55, 1.3, 0.22), (1.5, 2.1, 0.12)):
        line = at + 0.35 * np.sin(z * sway + at * 5) + 0.16 * np.sin(z * sway * 2.7 + at)
        deep = deep + 0.085 * np.exp(-((x - line) / wide) ** 2)
    return deep


def ground(x, z):
    """How high the mud is."""
    p = np.column_stack([x, np.zeros_like(x), z])
    wide = np.interp(-z, [-a for a in ALONG], WIDE)
    h = 0.24 * noise(p, 7.0, 1, 2) + 0.17 * noise(p, 2.4, 2, 3) + 0.05
    # Trodden and pulled about: ridges round every hollow, as thick mud has.
    h += 0.10 * (0.5 - np.abs(noise(p + 0.35 * np.column_stack([noise(p, 1.5, 8, 2), np.zeros_like(x), noise(p, 1.5, 9, 2)]), 0.9, 3, 3)) * 2.2)
    h += 0.018 * noise(p, 0.25, 4, 2)
    h -= 0.13 * smooth(3.0, 0.5, np.abs(x - way(z))) * smooth(-21, -8, z) * smooth(22, 16, z) # The way through lies low and wet.
    h += 1.1 * smooth(0.8, 1.12, np.abs(x) / wide) + 0.42 * snow(x, z)
    # Mud heaped up round the hound, and furrows its claws have drawn.
    h += 0.4 * np.exp(-((np.hypot(x / 6.4, (z + 16.5) / 3.2) - 1) / 0.22) ** 2) * (z > -16)
    h += 0.12 * np.sin(x * 5.2) * np.exp(-((np.abs(x) - 4.6) / 1.1) ** 2) * smooth(-15, -13, z) * smooth(-7, -11, z)
    # Past the hound the rock rises to the gate.
    h += 3.2 * smooth(-35.5, -40.5, z) + 2.8 * smooth(-40.5, -47.0, z) + 0.5 * noise(p, 2.6, 15, 3) * smooth(-38, -41, z)
    # Broken rock stands out of it on both sides, with hollows between.
    broken = 0.5 - np.abs(noise(p + 0.5, 1.9, 31, 4)) * 1.9
    h += smooth(-35.0, -37.5, z) * smooth(2.0, 3.6, np.abs(x)) * (1.0 * np.maximum(broken, -0.3) + 0.25 * (0.5 - np.abs(noise(p, 0.6, 33, 3)) * 2))
    # A steady ramp leads up to it, less steep than a stair.
    ramp = GATE[1] * np.clip((-34.4 - z) / 11.8, 0, 1)
    level = smooth(3.4, 1.9, np.abs(x)) * smooth(-36.5, -39.5, z)
    h = h * (1 - level) + (ramp + (0.06 * noise(p, 0.7, 21, 3) - rills(x, z)) * (z > -45.5)) * level
    level = smooth(2.6, 1.6, np.abs(x)) * smooth(20.5, 22, z)
    return h * (1 - level) + 0.12 * level


def cave(p):
    x, y, z = p.T
    wide = np.interp(-z, [-a for a in ALONG], WIDE) + 0.9 * np.sin(z * 0.31) * smooth(20, 8, z) * smooth(-20, -10, z)
    high = np.interp(-z, [-a for a in ALONG], HIGH)
    # Wider above than below where the hound lies, so that the light comes round it.
    wide = wide + smooth(-13, -22, z) * smooth(-42, -34, z) * np.clip(y - 2.5, 0, 7) * 0.7
    q = np.abs(x) / wide
    open_ = np.minimum((1 - q) * wide * 0.92, (high * np.sqrt(np.clip(1.06 - q ** 3, 0.02, 1.1)) - y) * 0.95)
    open_ = np.minimum(open_, np.minimum(27.2 - z, z + 56.5))
    d = rough(p, open_, 1.9, 5.5, 3, beds=1.5)
    # The roof hangs down in teeth, where the water comes through.
    cell = 3.4
    gx, gz = np.floor(x / cell), np.floor(z / cell)
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            i = np.column_stack([gx + dx, np.zeros_like(gx), gz + dz]).astype(np.int64)
            a, b, c = rock._hash(i, 5), rock._hash(i, 6), rock._hash(i, 7)
            far = np.hypot(x - (i[:, 0] + 0.15 + 0.7 * a) * cell, z - (i[:, 2] + 0.15 + 0.7 * b) * cell)
            long = np.where(c > 0.35, 0.7 + 3.0 * np.maximum(c - 0.35, 0) ** 1.5, 0.0) * np.where(z < -16, 0.7, 1)
            up = np.clip((y - (high - long)) / np.maximum(long, 0.1), 0, 1.4)
            hang = np.where(long > 0, far - 0.9 * up ** 1.7 * (0.5 + long * 0.3) - 0.03, 9.0)
            hang = np.maximum(hang, high - long - y)
            d = join(d, hang * 0.8, k=0.35)
    for px, pz, r in PILLARS:
        top = np.interp(-pz, [-a for a in ALONG], HIGH)
        waist = r * (0.62 + 1.5 * np.abs(y / top - 0.45) ** 1.7 * 1.6)
        bar = np.hypot(x - px - 0.35 * np.sin(y * 0.8 + pz), z - pz - 0.3 * np.cos(y * 0.6 + px)) - waist
        d = join(d, rough(p, bar * 0.85, 0.5, 2.0, int(pz) + 40, 3), k=0.6)
    # Crags on both sides of the far gate, lower and lower, so that it stands in a broken ridge against the light.
    ridge = 9.0
    for cx, top, r in ((-4.2, 10.6, 2.9), (4.8, 9.6, 2.8), (8.8, 11.8, 3.6), (-9.2, 12.4, 4.0), (0.4, 10.6, 1.9)):
        spire = np.hypot(x - cx - 0.25 * np.sin(y * 0.9 + cx), (z - GATE[0] + 2.6) * 0.8) - r * np.clip((top - y) / 4.5, 0.0, 1.6) ** 0.7
        ridge = np.minimum(ridge, np.maximum(spire * 0.8, y - top))
    # Teeth of rock on both sides of the way up to it.
    for cx, cz, top, r in ((-5.6, -39.6, 9.4, 1.5), (6.4, -41.0, 10.6, 1.7), (-8.6, -37.0, 9.0, 2.0), (8.8, -36.6, 7.8, 1.7), (5.0, -37.4, 5.9, 0.9), (-4.7, -43.2, 8.8, 0.9), (4.3, -44.4, 8.7, 0.8)):
        tooth = np.hypot(x - cx - 0.22 * (y - 3) * np.sign(cx) * 0.6, z - cz) - r * np.clip((top - y) / 5.0, 0.0, 1.5) ** 0.8
        ridge = np.minimum(ridge, np.maximum(tooth * 0.8, y - top))
    d = join(d, rough(p, ridge, 1.1, 2.8, 31, 4), k=0.3)
    d = gate_rock(p, d, (0, 23.5), 180, 0.12, wide=3.4, seed=12)
    d = gate_rock(p, d, (0, GATE[0]), 0, GATE[1], wide=2.3, tall=3.9, deep=2.0, seed=13)
    return d


def place(p):
    """The rock, and coarse ground below the mud, which only shows where the mud ends."""
    return np.minimum(cave(p), (p[:, 1] - ground(p[:, 0], p[:, 2]) + 0.45) * 0.8)


def mud(p):
    return (p[:, 1] - ground(p[:, 0], p[:, 2])) * 0.75


def beast(p):
    """The hound as the light meets it: no more than its bulk."""
    q = p - [HOUND[0], 0, HOUND[1]]
    trunk = tube(q, [(0, 2.5, 0.7), (0, 2.1, -6.7), (0, 2.3, -12.7)], [3.0, 2.7, 2.6])
    return np.minimum(trunk, np.minimum(tube(q, [(-3.9, 1.7, -8.4), (-4.2, 1.7, -11.5)], 1.8), tube(q, [(3.9, 1.7, -8.4), (4.2, 1.7, -11.5)], 1.8)))


# Who lies there. Along the way they are finer, and there are a few more poses.
LYING = ["b12_prone_a", "b12_prone_b", "b12_prone_c", "b12_side_a", "b12_side_b", "b12_heap"]
SINK = {"b12_prone_a": 0.13, "b12_prone_b": 0.1, "b12_prone_c": 0.14, "b12_side_a": 0.21, "b12_side_b": 0.19, "b12_heap": 0.22, "b12_elbows": 0.13, "b12_supine": 0.16}
SPECIAL = [("b12_elbows", -2.4, 12.6, 20), ("b12_supine", 3.4, 9.4, -60), ("b12_heap", 2.7, 16.4, 215), ("b12_prone_b", -1.9, 17.4, -30), ("b12_side_a", -2.8, 8.2, 160), ("b12_elbows", 4.0, -5.4, -120), ("b12_supine", -4.2, -2.4, 100),
           ("b12_heap", -2.5, -7.4, 40), ("b12_side_b", 3.0, 3.8, 10), ("b12_prone_a", 2.6, -6.6, 200), ("b12_elbows", -8.4, -8.4, 60), ("b12_prone_c", 4.2, 13.2, 100),
           ("b12_elbows", -4.6, -14.4, 14), ("b12_supine", 4.4, -14.3, 172), ("b12_side_a", 6.2, -12.4, 70), ("b12_prone_b", -6.8, -12.0, -40), ("b12_heap", 6.0, -7.4, 120)] # The last ones lie under its claws.
# "He rends the spirits, flays, and quarters them." What it has left behind it, on both sides of the way to the gate.
LEFT = [("b12_supine", -3.2, -38.0, 110), ("b12_prone_b", 3.5, -38.6, 165), ("b12_heap", -3.6, -40.2, 200), ("b12_elbows", 2.5, -41.5, 172), ("b12_side_a", 4.3, -39.7, 40), ("b12_prone_c", -4.6, -38.6, 20), ("b12_supine", 5.6, -38.6, -40), ("b12_side_b", -3.1, -42.6, -70),
        ("b12_prone_a", 3.7, -42.9, 100), ("b12_heap", 3.0, -36.2, 30), ("b12_side_b", 4.6, -36.8, 140), ("b12_prone_b", -4.4, -36.4, -20), ("b12_elbows", -3.0, -44.8, 165), ("b12_side_a", -6.6, -39.8, 250), ("b12_prone_c", 6.8, -40.6, 80), ("b12_supine", -6.0, -36.6, 30)]
# On steep or hollow ground these lie lower than the ground around them says, in meters. By where they are.
LOWER = {(3.5, -38.6): 0.3, (2.5, -41.5): 0.17, (-3.0, -44.8): 0.07, (4.3, -39.7): 0.29, (-9.19, -6.8): 0.12, (-9.24, -5.55): 0.12}
# Free of them: Ciacco, the turners, the Guide and the stone with the canto. Also in the scripts.
FREE = [(-2.7, 2.6, 1.9), (3.3, -1.6, 1.7), (-3.6, -5.2, 1.5), (-5.0, -7.6, 1.7), (3.7, 19.3, 1.8), (-6.0, 13.0, 1.6), (4.9, 6.3, 1.9), (-3.2, 6.6, 1.4)]


def way(z):
    """The middle of the way through the field."""
    return 1.8 * np.sin(z * 0.16)


def people(seen):
    """[pose, x, y, z, yaw, lean along x and z, size, how much of each key light], in meters and radians."""
    dice = np.random.default_rng(6)
    made = [[pose, x, z, np.radians(yaw)] for pose, x, z, yaw in SPECIAL]
    remains = [[pose, x, z, np.radians(yaw)] for pose, x, z, yaw in LEFT]
    heaps = [(dice.uniform(-15, 15), dice.uniform(-11, 17)) for _ in range(20)]
    for _ in range(6000):
        if len(made) >= 190:
            break
        a, b = heaps[dice.integers(20)]
        x, z = (a + dice.normal(0, 1.8), b + dice.normal(0, 1.8)) if dice.random() < 0.65 else (dice.uniform(-17, 17), dice.uniform(-11, 19))
        wide = np.interp(-z, [-c for c in ALONG], WIDE)
        if abs(x) > wide - 1.6 or z < -11 or z > 19.5 or abs(x - way(z)) < 1.75 or (z < -5 and abs(x) < 4.6):
            continue
        if any(np.hypot(x - c, z - d) < r for c, d, r in FREE) or any(np.hypot(x - c, z - d) < r + 0.9 for c, d, r in PILLARS):
            continue
        if any(np.hypot(x - m[1], z - m[2]) < 0.95 for m in made):
            continue
        pose = LYING[dice.choice(6, p=[0.23, 0.2, 0.18, 0.16, 0.15, 0.08])]
        made.append([pose + ("" if abs(x - way(z)) < 4.2 else "_far"), x, z, dice.uniform(0, 2 * np.pi)])
    made += remains
    out = []
    for pose, x, z, yaw in made:
        near = np.array([[x, z], [x + 0.6, z], [x - 0.6, z], [x, z + 0.6], [x, z - 0.6]])
        h = ground(near[:, 0], near[:, 1])
        y = h.mean() - SINK[pose.replace("_far", "")] - dice.uniform(-0.02, 0.07)
        y -= next((low for (a, b), low in LOWER.items() if abs(a - x) + abs(b - z) < 0.02), 0.0)
        out.append([pose, x, y, z, yaw, (h[1] - h[2]) / 1.2, (h[3] - h[4]) / 1.2, dice.uniform(0.96, 1.1)])
    at = np.array([[m[1], m[2] + 0.35, m[3]] for m in out])
    light = np.column_stack([seen(at, key) for key in KEYS])
    return [[m[0]] + [round(float(c), 3) for c in m[1:]] + [round(float(c), 2) for c in l] for m, l in zip(out, light)]


if __name__ == "__main__":
    march = rock._march
    whole = lambda p: np.minimum(place(p), np.minimum(mud(p), beast(p)))
    rock._march = lambda _, start, way, far, size: march(whole, start, way, far, size)
    carve("b12", place, ((-26, -1.6, -58), (26, 22, 29)), cell=0.36, keys=KEYS, faces=110000, solid=30000)
    # What stands on the mud closes it in too, so the light around is worked out with all of it.
    white = lambda v, n: 1 - smooth(0.25, 0.6, snow(v[:, 0], v[:, 2]) + 0.25 * noise(v, 0.6, 77, 2)) * smooth(0.5, 0.8, n[:, 1])
    carve("b12_mud", mud, ((-21, -0.9, -49), (21, 8.0, 25.5)), cell=0.15, keys=KEYS, faces=125000, solid=28000, chunk=14.0, paint=white)
    # Heights in millimeters from 1 m below, two bytes each, and then how much snow lies there, a byte each.
    xs, zs = np.arange(-SIDE, SIDE + 0.01, STEP), np.arange(NORTH, SOUTH + 0.01, STEP)
    gx, gz = np.meshgrid(xs, zs)
    high = np.clip((ground(gx.ravel(), gz.ravel()) + 1) * 1000, 0, 65535).astype("<u2")
    lie = (snow(gx.ravel(), gz.ravel()) * 255).astype(np.uint8)
    (ROOT / "data/finale/b12_ground.json").write_text(json.dumps({"west": -SIDE, "north": NORTH, "step": STEP, "wide": len(xs), "deep": len(zs),
                                                                  "heights": base64.b64encode(high.tobytes()).decode(), "snow": base64.b64encode(lie.tobytes()).decode()}))

    def seen(at, key):
        to = np.array(key.at) - at
        far = np.linalg.norm(to, axis=1)
        return march(whole, at, to / far[:, None], far - 0.3, key.size)

    (ROOT / "data/finale/b12_people.json").write_text("[\n" + ",\n".join("\t" + json.dumps(m) for m in people(seen)) + "\n]\n")
