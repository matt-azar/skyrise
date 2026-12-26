#!/usr/bin/env python3
"""B14, wrath: the Styx at night, a tower on its near shore, and the iron walls of Dis across it.

  land/b14.py [shore cliff tower quay slab boat trees dis places ...]

The water is at y = 0. `places` writes who and what stands in it (data/finale/b14.json) and the map of the water.
"""
import json
import sys
from pathlib import Path

import numpy as np
import trimesh

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *
from rock import _march as march

KEYS = [Key((34, 40, 27), 135, 0.1), Key((0, 15, -82), 155, 0.12)]
FIRE = Key((-9, 11.0, 17.4), 46, 0.12) # The two baskets together. Its light is in the points' alpha.
TOWER, CORE, STAIR, TOP, START, SPAN, STEPS = (-9.0, 19.0), 3.6, 5.4, 8.0, 95.0, 330.0, 42 # Also in b14_ferry.gd.
JETTY = (4.0, 6.5)     # Its end, near the boat.
QUAY = -66.0           # The end of the other one.
WALL = -75.0           # Where the city begins.
LOOP = [(4, 5.35), (13, 3.2), (20.5, -6), (22, -20), (17.5, -34), (16, -48), (9, -60.5), (0, -64.6), (-9, -62), (-17, -52), (-19, -36), (-15.5, -22), (-17, -8), (-8, 3.2)] # The way of the boat, also in b14_ferry.gd.
MAP = (-64.0, -80.0, 128.0, 110.0, 5) # Of the water: west, north, how wide and deep, dots to a meter.


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def loop(n=24):
    """Points along the boat's way."""
    p = np.array(LOOP, float)
    out = []
    for i in range(len(p)):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % len(p)], p[(i + 2) % len(p)]
        for t in np.arange(n) / n:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


WAY = loop()


def off_way(x, z):
    x, z = np.atleast_1d(x), np.atleast_1d(z)
    return np.min([np.hypot(x - a, z - b) for a, b in WAY[::3]], axis=0)


def shore_line(x):
    """Where the near shore ends, in z."""
    bay = 11.5 + 1.6 * np.sin(x * 0.19 + 0.6) + 0.9 * np.sin(x * 0.47 + 2) + 0.35 * np.sin(x * 1.3)
    return bay - 0.030 * np.maximum(np.abs(x) - 22, 0) ** 2


def ground(x, z):
    flat = np.column_stack([x, np.zeros_like(x), z])
    inland = z - shore_line(x)
    high = np.where(inland > 0, 1.15 * (1 - np.exp(-inland * 0.17)), inland * 0.32)
    high = high + 0.22 * noise(flat, 4.5, 3, 3) * step(inland, -2, 3) + 0.05 * noise(flat, 0.9, 4, 3)
    # Pools behind the shore, but none on the way.
    way = np.minimum(np.abs(x - 1.5 * np.sin(z * 0.2)), np.hypot(x - TOWER[0], z - TOWER[1]) - 5.6)
    pools = step(noise(flat, 5.0, 8, 2), 0.12, 0.5) * step(way, 1.8, 3.4) * step(inland, 1.0, 3.0) * step(36 - z, 1, 4)
    high = high - pools * 1.5
    path = 1 - step(np.abs(x - 1.5 * np.sin(z * 0.2)), 1.2, 2.6)
    high = high * (1 - path * 0.6) + (0.95 * step(inland, 0, 14)) * path * 0.6
    foot = 1 - step(np.hypot((x - 4.4) * 0.8, z - 16.2), 2.3, 4.6) # Up to the jetty.
    high = high * (1 - foot) + 0.54 * foot
    near = 1 - step(np.hypot(x - 0, z - 35), 2.6, 5)
    return high * (1 - near) + 1.0 * near


def jetty(p, x0, z0, way, wide, long, top, seed):
    """Big worn slabs on piers, running from z0 inland. `way` is the sign of that in z."""
    x, y, z = p[:, 0] - x0, p[:, 1], (p[:, 2] - z0) * way
    row = np.floor(z / 1.45)
    tilt = (np.sin(row * 7.3 + seed) * 0.02) * x + np.sin(row * 3.1 + seed) * 0.02
    joint = 0.045 * (np.abs(z / 1.45 - row - 0.5) > 0.47)
    slab = box(np.column_stack([x, y - tilt, z]), (-wide, top - 0.34, 0.0), (wide, top, long), 0.05) + joint
    pier = np.maximum(np.maximum(np.abs(x) - wide + 0.22, np.abs((z / 2.9) % 1 - 0.5) * 2.9 - 0.42), np.maximum(y - top + 0.3, np.maximum(-z + 0.15, z - long)))
    return np.minimum(slab, pier) - 0.02 * noise(p, 0.5, seed, 3)


def cliffs(p):
    """The malign gray shores: they shut the marsh in on three sides."""
    x, y, z = p.T
    back = 37.6 + 1.6 * np.sin(x * 0.21) + 0.9 * np.sin(x * 0.53 + 1) - 0.012 * x * x
    side = 46 + 2.5 * np.sin(z * 0.13) + 1.2 * np.sin(z * 0.41)
    d = np.minimum(back - z, side - np.abs(x)) # Positive in the open.
    d = d - 0.16 * np.maximum(y - 5, 0) + 0.9 * np.sin(y * 0.55 + np.sin(x * 0.2 + z * 0.17) * 2) * step(y, 2, 6)
    # Upright cracks, as Doré cuts his.
    along = np.where(back - z < side - np.abs(x), x, z)
    crack = np.abs(((along + 0.8 * np.sin(y * 0.4)) / 3.3) % 1 - 0.5)
    return rough(p, d + 0.8 * step(crack, 0.40, 0.5) - 0.4, 1.3, 5.5, 5, 4, beds=2.6)


BOULDERS = [(9.8, 14.2, 1.3), (11.3, 13.0, 0.8), (-3.4, 10.8, 0.7), (-15.6, 13.4, 1.5), (-17.4, 14.6, 0.9), (13.5, 20.5, 1.7), (15.2, 19.2, 1.0), (7.2, 28.5, 1.2), (-7.0, 30.5, 1.5), (-16.8, 25.5, 1.2), (24, 12, 1.6), (-27, 11, 1.4), (20, 27, 2.0), (-24, 27, 2.2)]


def land(p):
    x, y, z = p.T
    d = under(p, ground(x, z)) * 0.8
    for i, (a, b, r) in enumerate(BOULDERS):
        near = np.hypot(x - a, z - b)
        if near.min() < r * 3:
            q = np.column_stack([x - a, (y - r * 0.25) * 1.35, z - b])
            d = join(d, rough(p, np.linalg.norm(q, axis=1) - r, 0.42 * r, 1.3 * r, 60 + i, 4), k=0.15)
    d = np.minimum(d, cliffs(p))
    d = gate_rock(p, d, (0, 36), 180, 1.0, wide=3.4, tall=6.5, deep=5, seed=4)
    return np.minimum(d, jetty(p, *JETTY, 1, 1.55, 7.6, 0.55, 2)) if z.min() < 16 else d


def far_cliffs(p): # Without what the finer model of the shore has.
    return np.where((p[:, 1] < 6.2) & (p[:, 2] > -15.0), 3.0, land(p))


def tower(p):
    x, y, z = p[:, 0] - TOWER[0], p[:, 1], p[:, 2] - TOWER[1]
    r = np.hypot(x, z)
    a = np.degrees(np.arctan2(z, x)) % 360

    def blocks(high, wide, seed): # Rough courses: each block stands out by its own amount.
        course = np.floor(y / high)
        u = np.radians(a) * CORE / wide + 0.5 * (course % 2) + 0.17 * np.sin(course * 5.1)
        block = np.floor(u)
        out = (np.sin(block * 12.9 + course * 78.2 + seed) * 43758.5) % 1.0
        gap = np.minimum(np.minimum(y / high - course, course + 1 - y / high) * high, np.minimum(u - block, block + 1 - u) * wide)
        return 0.13 * out - 0.13 * step(0.085 - gap, 0, 0.06)
    face = blocks(0.56, 1.14, 3)
    body = np.maximum(r - CORE - 0.035 * np.maximum(3.5 - y, 0) - face, y - TOP)
    # A ring on brackets under the top, and slits.
    body = np.minimum(body, np.maximum(r - CORE - 0.14, np.abs(y - TOP + 0.95) - 0.14))
    for turn, low in ((160, 2.6), (300, 5.4), (20, 3.0)):
        across = (((a - turn + 180) % 360) - 180) * np.pi / 180 * r
        body = np.maximum(body, -np.maximum(np.maximum(np.abs(across) - 0.16, np.abs(y - low - 0.7) - 0.75), CORE - 0.9 - r))
    # The stair goes once round it, on arches that grow with it.
    turn = (a - START) % 360
    along = np.clip(turn / SPAN, 0, 1)
    rise = np.clip(along * 1.1, 0, 1) # The last of it is level, beside the way in.
    nth = np.minimum(np.floor(rise * STEPS) + 1, STEPS)
    top = nth * TOP / STEPS + 0.0
    worn = 0.035 * np.exp(-((r - 4.4) / 0.35) ** 2)
    slope = rise * TOP
    on = turn <= SPAN
    bay = 30.0
    u = np.abs((turn / bay) % 1 - 0.5) * 2
    arch = slope - 0.85 - 1.7 * (1 - np.sqrt(np.clip(1 - (u / 0.8) ** 2, 0, 1)))
    low = np.where((u < 0.8) & (slope > 1.9), arch, -2.0)
    outer = STAIR + face * 0.8
    flight = np.maximum(np.maximum(r - outer, CORE - 0.4 - r), np.maximum(y - top + worn, (low - y) * 0.7))
    flight = np.where(on, flight, np.maximum(0.1, (turn - SPAN) * np.pi / 180 * r * 0.7))
    rail = slope + 0.72 + 0.22 * noise(p, 1.1, 31, 3) - 0.5 * step(noise(p, 2.6, 35, 2), 0.25, 0.5)
    rim = np.maximum(np.maximum(np.abs(r - STAIR + 0.13) - 0.16 - face * 0.25, y - rail), slope - 0.6 - y)
    rim = np.where(on & (turn > 9), rim, 0.2)
    closing = np.maximum(np.maximum(np.abs(turn - SPAN - 1.5) * np.pi / 180 * r - 0.18, y - TOP - 0.95), np.maximum(np.maximum(r - STAIR, CORE - 0.3 - r), TOP - 1.2 - y))
    # The wall round the top, with gaps to look through, and the way in from the stair.
    tooth = np.abs(((a + 8) / 24) % 1 - 0.5) * 2
    crown = np.maximum(np.abs(r - CORE + 0.17) - 0.22 - face * 0.3, np.maximum(y - TOP - np.where(tooth < 0.55, 1.35, 0.62) - 0.06 * noise(p, 0.7, 41, 2), TOP - 0.6 - y))
    crown = np.where((turn > SPAN - 17) & (turn < SPAN - 1), np.maximum(crown, y - TOP), crown)
    d = np.minimum(np.minimum(body, flight), np.minimum(np.minimum(rim, closing), crown))
    broken = rough(p, d, 0.05, 0.8, 51, 3)
    return np.maximum(broken, -2.0 - y)


def quay(p):
    """The landing before the gate of the city, and the steps up to it."""
    x, y, z = p.T
    d = jetty(p, 0, QUAY, -1, 5.2, 5.6, 0.55, 5)
    d = np.minimum(d, box(p, (-9.5, -2, WALL - 3), (9.5, 0.62, QUAY - 5.0), 0.08) - 0.03 * noise(p, 0.8, 7, 3))
    for i in range(3):
        d = np.minimum(d, box(p, (-4.4 + i * 0.5, -1, WALL - 3), (4.4 - i * 0.5, 0.72 + 0.14 * i, WALL + 3.4 - i * 0.55), 0.03))
    # Broken stones along the foot of the walls.
    pile = 0.5 * noise(p * [1, 0, 1], 3.0, 21, 3) + 0.35 - 0.33 * np.maximum(z - WALL - 1.5 + 0.0045 * x * x * -1, 0)
    heap = rough(p, (y - np.where(np.abs(x) > 9, pile, -2)) * 0.6, 0.55, 1.5, 22, 4)
    return np.minimum(d, heap)


def slab(p):
    """The stone at the end of the jetty, with two hollows worn by feet that waited."""
    x, y, z = p.T
    d = box(p, (-0.75, -0.1, -0.5), (0.75, 0.07, 0.5), 0.03) - 0.012 * noise(p, 0.3, 3, 3)
    for side in (-1, 1):
        u, w = (x - side * 0.15) - side * 0.12 * (z + 0.1), z + 0.02
        sole = np.minimum(np.hypot(u / 0.055, (w + 0.055) / 0.09), np.hypot(u / 0.043, (w - 0.09) / 0.05)) - 1
        d = d + 0.035 * step(-sole, -0.35, 0.5) * (y > 0)
    return d


def boat(p):
    """Six meters of black wood, narrow, with a high beak. Its bow is +z."""
    x, y, z = p.T
    t = np.clip(z / 3.0, -1, 1)
    half = 0.88 * np.clip(1 - np.abs(t) ** 2.5, 0, 1) ** 0.72 + 0.02 # Sharp at both ends.
    sheer = 0.46 + 0.6 * np.abs(t) ** 3 + 0.22 * np.clip(t, 0, 1) ** 5
    keel = -0.2 + 0.5 * np.abs(t) ** 4
    f = np.clip((y - keel) / (sheer - keel), 0, 1.2)
    wide = half * (0.6 + 0.4 * np.sqrt(np.clip(f, 0, 1)))
    hull = np.maximum(np.maximum(np.maximum(np.abs(x) - wide, keel - y), y - sheer) * 0.7 + 0.024 * ((f * 4.0) % 1) * step(2.6 - np.abs(z), 0, 0.5) - 0.012, np.abs(z) - 3.02)
    inner = np.maximum(np.maximum(np.abs(x) - wide + 0.09, keel + 0.13 - y), np.abs(z) - 2.6) * 0.7
    d = np.maximum(hull, -inner)
    d = np.minimum(d, np.maximum(np.hypot(np.abs(x) - wide + 0.02, y - sheer) - 0.05, np.abs(z) - 3.0))
    # Short decks over both ends, of three boards, with a rounded edge.
    d = np.minimum(d, np.maximum(np.maximum(np.abs(y - sheer + 0.045) - 0.035, np.abs(x) - wide), np.maximum(2.05 + 0.12 * np.abs(x) - np.abs(z), np.abs(z) - 3.0)) + 0.012 * (np.abs((x / 0.17) % 1 - 0.5) > 0.44))
    d = np.minimum(d, np.maximum(np.maximum(np.hypot(y - sheer + 0.03, np.abs(z) - 2.05 - 0.12 * np.abs(x)) - 0.05, np.abs(x) - wide), 0.0 * x - 1))
    for at in np.arange(-2.3, 2.4, 0.52):
        d = np.minimum(d, np.maximum(np.maximum(np.abs(z - at) - 0.035, hull + 0.02), -(inner + 0.06)))
    for at, high in ((0.75, 0.3), (1.7, 0.38)):
        d = np.minimum(d, np.maximum(np.maximum(np.abs(z - at) - 0.13, np.abs(y - high) - 0.028), np.abs(x) - wide + 0.05))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(y + 0.01) - 0.045, np.abs(x) - wide + 0.06), np.abs(z) - 2.5) + 0.03 * (np.abs((x / 0.18) % 1 - 0.5) > 0.45))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(y - 0.2) - 0.04, np.abs(x) - wide + 0.06), np.abs(z + 2.0) - 0.62)) # Where the ferryman stands.
    d = np.minimum(d, tube(p, [(0, -0.12, -2.7), (0, 0.5, -3.0), (0, 1.15, -3.12)], [0.09, 0.08, 0.05]))
    # The beak is a hound's neck and jaw, worn smooth.
    d = np.minimum(d, tube(p, [(0, -0.12, 2.35), (0, 0.18, 2.72), (0, 0.6, 2.95), (0, 1.1, 3.05)], [0.07, 0.085, 0.10, 0.10])) # The stem.
    neck = tube(p, [(0, 0.6, 2.95), (0, 0.95, 3.04), (0, 1.3, 3.14), (0, 1.78, 3.02), (0, 1.98, 3.1)], [0.11, 0.075, 0.06, 0.075, 0.1])
    jaw = np.minimum(tube(p, [(0, 2.0, 3.12), (0, 1.97, 3.45)], [0.1, 0.045]), tube(p, [(0, 1.9, 3.12), (0, 1.8, 3.38)], [0.07, 0.03]))
    d = np.minimum(d, join(neck, jaw, k=0.05))
    fork = np.minimum(tube(p, [(0.84, 0.45, -1.35), (0.94, 0.72, -1.35)], 0.03), tube(p, [(0.8, 0.45, -1.2), (0.86, 0.72, -1.2)], 0.03)) # For the oar.
    return np.minimum(d, fork) - 0.006 * noise(p * [6, 6, 0.7], 0.5, 3, 3)


def basket(p):
    """An iron basket on a post, with split logs in it. The fire burns at 1.35 m."""
    x, y, z = p.T
    r, a = np.hypot(x, z), np.arctan2(z, x)
    d = np.minimum(np.maximum(r - 0.045 - 0.02 * (np.abs(y % 0.45 - 0.2) < 0.03), np.maximum(-y, y - 1.0)), np.maximum(r - 0.26 + 0.9 * np.maximum(y - 0.02, 0), -y))
    bowl = 0.10 + 0.26 * np.sqrt(np.clip((y - 0.95) / 0.42, 0, 1))
    rib = np.maximum(np.maximum(np.abs(r - bowl) - 0.016, np.abs((a / (2 * np.pi) * 10) % 1 - 0.5) * 2 * np.pi / 10 * r - 0.02), np.maximum(0.95 - y, y - 1.48))
    for at in (1.02, 1.18, 1.36):
        rib = np.minimum(rib, np.hypot(r - 0.10 - 0.26 * np.sqrt((at - 0.95) / 0.42), y - at) - 0.018)
    d = np.minimum(d, rib)
    dice = np.random.default_rng(6)
    for i in range(9):
        t = i * 2.4
        lean = np.array([np.cos(t), 0, np.sin(t)])
        c = np.array([0, 1.12 + 0.035 * i, 0]) + 0.08 * dice.normal(0, 1, 3) * [1, 0, 1]
        d = np.minimum(d, tube(p, [c - lean * 0.24 - [0, 0.04, 0], c + lean * 0.24 + [0, 0.07, 0]], [0.05, 0.04]) + 0.01 * noise(p, 0.05, i, 2))
    return d


def lantern(p):
    """The boat's lamp, hung by its ring at y = 0."""
    x, y, z = p.T
    r, a = np.hypot(x, z), np.arctan2(z, x)
    d = np.hypot(np.hypot(x, y + 0.045) - 0.04, z) - 0.008
    d = np.minimum(d, np.maximum(r - 0.02 - 0.42 * np.clip(-y - 0.08, 0, 0.17), np.maximum(y + 0.08, -0.25 - y)))
    d = np.minimum(d, np.maximum(r - 0.1, np.abs(y + 0.52) - 0.018))
    bars_ = np.maximum(np.abs(r - 0.088) - 0.007, np.abs((a / (2 * np.pi) * 6) % 1 - 0.5) * 2 * np.pi / 6 * r - 0.008)
    return np.minimum(d, np.maximum(bars_, np.maximum(y + 0.24, -0.52 - y)))


def oar(p):
    """Along z: the grip at 0, the blade at 3.3."""
    x, y, z = p.T
    shaft = np.maximum(np.hypot(x, y) - 0.026 - 0.006 * np.sin(z * 2.1), np.maximum(-z, z - 2.6))
    t = np.clip((z - 2.3) / 1.0, 0, 1)
    blade = np.maximum(np.maximum(np.abs(x) - 0.03 - 0.10 * np.sin(np.minimum(t * 1.25, 1) * np.pi / 2), np.abs(y) - 0.028 * (1 - 0.6 * t)), np.maximum(2.3 - z, z - 3.3))
    return np.minimum(shaft, blade)


def bell(p):
    """A bell in a frame of two posts, at the head of the jetty."""
    x, y, z = p.T
    d = np.minimum(tube(p, [(-0.42, -0.4, 0), (-0.36, 1.9, 0.02)], [0.085, 0.07]), tube(p, [(0.42, -0.4, 0), (0.38, 1.86, -0.02)], [0.085, 0.07]))
    d = np.minimum(d, tube(p, [(-0.58, 1.86, 0.02), (0.58, 1.80, -0.02)], [0.06, 0.07]))
    return d - 0.012 * noise(p * [5, 0.8, 5], 0.4, 3, 3)


def bell_cup(p):
    """The bell itself, hung at y = 0."""
    x, y, z = p.T
    r = np.hypot(x, z)
    wide = 0.095 + 0.07 * step(-y, 0.05, 0.30) + 0.075 * step(-y, 0.26, 0.42)
    shell = np.maximum(np.maximum(r - wide, y + 0.03), -0.42 - y)
    shell = np.maximum(shell, -np.maximum(r - wide + 0.022, y + 0.09)) - 0.004 * (np.abs(y + 0.12) < 0.012) - 0.005 * (np.abs(y + 0.33) < 0.014)
    top = np.hypot(np.hypot(x, y + 0.0) - 0.03, z) - 0.013
    return np.minimum(np.minimum(shell, top), np.minimum(tube(p, [(0, -0.05, 0), (0, -0.38, 0)], 0.01), sphere(p, (0, -0.4, 0), 0.034)))


def shoe(p):
    """A horseshoe of silver. The knight who had his horse shod with it is in the marsh."""
    x, y, z = p.T
    a = np.arctan2(x, z)
    line = np.hypot(x / 0.052, z / 0.062)
    d = np.maximum(np.abs(line - 1) * 0.055 - 0.0115 * (1 - 0.25 * np.abs(a) / np.pi), np.abs(y) - 0.0045)
    d = np.maximum(d, -np.maximum(np.abs(x) - 0.030 - 0.1 * np.clip(-z - 0.05, 0, 1), z + 0.022))
    for t in (-1.7, -1.15, -0.6, 0.6, 1.15, 1.7):
        d = np.maximum(d, 0.0032 - np.hypot(x - 0.052 * np.sin(t), z - 0.062 * np.cos(t)))
    return d


def reed(name, keep):
    """A clump of dead reeds: blades, bent or broken, and stalks with heads. Green in the points' colors is a head."""
    made = Made()
    dice = np.random.default_rng(77)
    for i in range(9):
        if i >= keep:
            break
        a, r = dice.uniform(0, 2 * np.pi), dice.uniform(0, 0.24)
        foot = np.array([np.cos(a) * r, 0, np.sin(a) * r])
        out = np.array([np.cos(a), 0, np.sin(a)])
        high, lean = dice.uniform(0.9, 1.9), dice.uniform(0.05, 0.5)
        side = np.array([-out[2], 0, out[0]])
        head = i % 4 == 0
        broken = dice.uniform() < 0.4 and not head
        path, p, way = [], foot.copy(), np.array([0, 1.0, 0]) + out * lean * 0.3
        for k in range(5):
            path.append(p.copy())
            p = p + way / np.linalg.norm(way) * high / 4
            way = way + out * lean * 0.45
            if broken and k == 2:
                way = out * 1.0 + side * dice.uniform(-0.6, 0.6) - np.array([0, 0.55, 0])
        wide = 0.006 if head else 0.013
        for k in range(4):
            w0, w1 = wide * (1 - k / 4.6), wide * (1 - (k + 1) / 4.6)
            c0, c1 = 0.35 + 0.65 * k / 4, 0.35 + 0.65 * (k + 1) / 4
            for q in ((side, out),) if not head else ((side, out), (out, side)):
                made.quad(path[k] - q[0] * w0, path[k] + q[0] * w0, path[k + 1] + q[0] * w1, path[k + 1] - q[0] * w1, [(c0, 0, 0, 0), (c0, 0, 0, 0), (c1, 0, 0, 0), (c1, 0, 0, 0)])
        if head:
            up = (path[4] - path[3]) / np.linalg.norm(path[4] - path[3])
            low, top = path[3] + up * 0.08, path[3] + up * 0.27
            for k in range(4):
                t0, t1 = k * np.pi / 2, (k + 1) * np.pi / 2
                e0, e1 = (0.017 * (np.cos(t) * side + np.sin(t) * out) for t in (t0, t1))
                made.quad(low + e0, low + e1, top + e1, top + e0, (0.9, 1, 0, 0))
    made.write(name)


# Things made of plain triangles.

class Made:
    def __init__(self):
        self.v, self.n, self.c, self.f, self.count = [], [], [], [], 0

    def add(self, v, n, c, f):
        self.v.append(np.asarray(v, float))
        self.n.append(np.asarray(n, float))
        self.c.append(np.asarray(c, float))
        self.f.append(np.asarray(f, int) + self.count)
        self.count += len(v)

    def quad(self, a, b, c, d, color):
        a, b, c, d = (np.array(q, float) for q in (a, b, c, d))
        n = np.cross(b - a, d - a)
        self.add([a, b, c, d], [n / max(np.linalg.norm(n), 1e-9)] * 4, [color] * 4 if np.ndim(color) == 1 else color, [[0, 1, 2], [0, 2, 3]])

    def block(self, low, high, turn=0.0, at=(0, 0), color=(1, 0, 0, 0)):
        """A box, turned about the upright through `at`. No underside."""
        (x0, y0, z0), (x1, y1, z1) = low, high
        c, s = np.cos(turn), np.sin(turn)
        q = lambda x, y, z: (at[0] + x * c + z * s, y, at[1] - x * s + z * c)
        self.quad(q(x0, y0, z1), q(x1, y0, z1), q(x1, y1, z1), q(x0, y1, z1), color)
        self.quad(q(x1, y0, z0), q(x0, y0, z0), q(x0, y1, z0), q(x1, y1, z0), color)
        self.quad(q(x1, y0, z1), q(x1, y0, z0), q(x1, y1, z0), q(x1, y1, z1), color)
        self.quad(q(x0, y0, z0), q(x0, y0, z1), q(x0, y1, z1), q(x0, y1, z0), color)
        self.quad(q(x0, y1, z1), q(x1, y1, z1), q(x1, y1, z0), q(x0, y1, z0), color)

    def rings(self, x, z, outline, sides, smooth=False, spin=0.0, dark=0.0):
        """A tower: `outline` is a list of (radius, height) from the foot up."""
        turn = (np.arange(sides + 1) + 0.5) * 2 * np.pi / sides + spin
        for (r0, y0), (r1, y1) in zip(outline[:-1], outline[1:]):
            slope = np.array([y1 - y0, r0 - r1])
            slope = slope / max(np.linalg.norm(slope), 1e-9)
            for i in range(sides):
                a, b = turn[i], turn[i + 1]
                p = lambda t, r, y: (x + np.cos(t) * r, y, z + np.sin(t) * r)
                normal = lambda t: (np.cos(t) * slope[0], slope[1], np.sin(t) * slope[0])
                open_ = 0.45 if slope[1] < -0.3 else 1.0 - dark
                m = (a + b) / 2
                n = [normal(a), normal(b), normal(b), normal(a)] if smooth else [normal(m)] * 4
                self.add([p(a, r0, y0), p(b, r0, y0), p(b, r1, y1), p(a, r1, y1)], n, [(open_, 0, 0, 0)] * 4, [[0, 2, 1], [0, 3, 2]])

    def window(self, at, way, wide, tall, heat=1.0):
        """A pointed opening with fire behind it. `at` is the middle of its sill, `way` where it faces."""
        at, way = np.array(at, float), np.array([way[0], 0, way[1]], float)
        side = np.array([way[2], 0, -way[0]])
        t = np.linspace(0, 1, 5)
        half = [(wide * np.cos(a * np.pi / 2) ** 0.8, tall * 0.68 + tall * 0.32 * np.sin(a * np.pi / 2)) for a in t]
        edge = [(-wide, 0), (wide, 0)] + half + [(-x, y) for x, y in half[::-1][1:]]
        points = [at + side * x + np.array([0, y, 0]) + way * 0.05 for x, y in edge]
        self.add(points, [way] * len(points), [(1, 0, 0, heat)] * len(points), [[0, i + 1, i] for i in range(1, len(points) - 1)])
        frame = [(x * 1.35 + (0.0), y + (0.12 * tall / 3 if i > 1 else -0.12)) for i, (x, y) in enumerate(edge)]
        for i in range(1, len(edge)): # A thick edge round it, which stands out.
            j = (i + 1) % len(edge)
            a, b, c, d = (at + side * q[0] + np.array([0, q[1], 0]) for q in (edge[i], edge[j], frame[j], frame[i]))
            self.quad(a + way * 0.05, b + way * 0.05, b + way * 0.28, a + way * 0.28, (0.8, 0, 0, 0.32 * heat))
            self.quad(a + way * 0.28, b + way * 0.28, c + way * 0.28, d + way * 0.28, (1, 0, 0, 0.0))

    def write(self, name, folder="finale_rock", facing=None):
        v, n, c, f = np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.c), np.concatenate(self.f)
        # Every triangle turns the way of its normals.
        turned = np.einsum("ij,ij->i", np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), n[f].mean(1)) < 0
        f[turned] = f[turned][:, ::-1]
        size = rock.write(name, [("part_0_0", v, n, c, f)], folder)
        print(f"{name}: {len(f)} triangles, {size // 1024} KB")


def crenels(made, x, z, r, y, count, high=1.3, deep=0.5):
    for i in range(count):
        a = 2 * np.pi * i / count
        half = np.pi * r / count * 0.56
        made.block((-half, y, -deep / 2), (half, y + high, deep / 2), np.pi / 2 - a, (x + np.cos(a) * (r - deep / 2), z + np.sin(a) * (r - deep / 2)))


def spire(made, x, z, r, h, sides, cap, seed):
    """One of the towers: batter, bands, a corbelled head, and a cap."""
    dice = np.random.default_rng(seed)
    outline = [(r * 1.28, -0.5), (r * 1.12, h * 0.16), (r, h * 0.2)]
    for share in (0.42, 0.66):
        outline += [(r, h * share), (r + 0.28, h * share + 0.15), (r + 0.28, h * share + 0.6), (r - 0.02, h * share + 0.8)]
    outline += [(r, h - 2.4), (r + 0.75, h - 1.3), (r + 0.75, h)]
    made.rings(x, z, outline, sides)
    crenels(made, x, z, r + 0.75, h, max(8, int(r * 3.4)))
    if cap == "dome": # The mosques that Dante saw.
        k = r * 0.92
        made.rings(x, z, [(k, h - 0.5), (k, h + r * 0.5), (k * 1.13, h + r * 0.75), (k * 1.17, h + r * 1.1), (k * 1.02, h + r * 1.5), (k * 0.66, h + r * 1.95), (k * 0.26, h + r * 2.3), (0.1, h + r * 2.75), (0.04, h + r * 3.4)], 20, True)
        for i in range(8):
            a = 2 * np.pi * i / 8
            made.window((x + np.cos(a) * k, h + 0.1, z + np.sin(a) * k), (np.cos(a), np.sin(a)), 0.22 * r / 2, r * 0.42)
    elif cap == "cone":
        made.rings(x, z, [(r * 1.0, h - 0.5), (r * 0.94, h + 0.8), (0.12, h + r * 3.0), (0.03, h + r * 3.6)], sides)
    else: # Fire in an open head.
        made.rings(x, z, [(r * 0.86, h - 0.2), (0.05, h - 0.1)], sides)
    rows = [h * 0.3, h * 0.53, h * 0.76] if h > 18 else [h * 0.35, h * 0.72]
    for low in rows:
        for i in range(sides):
            a = 2 * np.pi * (i + 1) / sides
            facing = np.sin(a) > -0.35 # Only the sides that can be seen.
            if facing and dice.uniform() < 0.62:
                k = r * np.cos(np.pi / sides)
                made.window((x + np.cos(a) * k, low, z + np.sin(a) * k), (np.cos(a), np.sin(a)), 0.2 + 0.035 * r, 1.9 + 0.14 * r, dice.uniform(0.65, 1.0))


def dis():
    """The city's walls of iron: a curtain with towers, the gatehouse, and what stands higher behind it."""
    made = Made()
    dice = np.random.default_rng(14)
    bend = lambda x: WALL + 0.0042 * x * x # The wall comes round toward the marsh.
    posts = [(-9.4, 0)] + [(-9.4 - 13.5 * i, i) for i in range(1, 6)]
    for side in (-1, 1):
        for (a, _), (b, i) in zip(posts[:-1], posts[1:]):
            a, b = a * -side, b * -side
            p, q = np.array([a, bend(a)]), np.array([b, bend(b)])
            way = (q - p) / np.linalg.norm(q - p)
            turn, long = -np.arctan2(way[1], way[0]), np.linalg.norm(q - p)
            high = 12.0 + 1.4 * np.sin(i * 2.1 + side)
            made.block((0, -0.5, -1.2), (long, high, 1.2), turn, p)
            made.block((0, high - 0.9, -1.45), (long, high, 1.6), turn, p)
            made.block((0, 3.6, 1.0), (long, 4.1, 1.42), turn, p)
            for k in range(int(long // 1.7)): # Teeth along the top.
                made.block((0.4 + k * 1.7, high, 1.0), (1.45 + k * 1.7, high + 1.35, 1.6), turn, p)
            c, s = np.cos(turn), np.sin(turn)
            out = np.array([s, c]) # Which way it faces.
            out = out if out[1] > 0 else -out
            for k in range(1, 4): # Buttresses, and windows between them.
                made.block((long * k / 4 - 0.45, -0.5, 1.0), (long * k / 4 + 0.45, high - 2.0, 2.1), turn, p)
            for k in range(4):
                spot = p + way * long * (k + 0.5) / 4 + out * 1.2
                if dice.uniform() < 0.85:
                    made.window((spot[0], 6.0, spot[1]), out, 0.34, 2.7, dice.uniform(0.55, 1.0))
            spire(made, b, bend(b), 2.7 + dice.uniform(-0.3, 0.6), 17.0 + dice.uniform(-1.5, 5), 8, ["dome", "open", "cone"][(i + (side > 0)) % 3], i * 7 + side)
    # The gatehouse.
    for side in (-1, 1):
        spire(made, side * 7.2, WALL - 0.6, 3.6, 25.0 + side, 10, "open", 40 + side)
    # Its wall has a deep pointed arch, and in it a leaf of iron that nobody has opened from outside.
    z0, z1 = WALL - 2.6, WALL + 0.9
    arc = [(4.0 * np.cos(t) ** 0.9, 6.2 + 4.6 * np.sin(t)) for t in np.linspace(0, np.pi / 2, 9)]
    left = [(x, y) for x, y in arc]
    outline = [(4.0, -0.5)] + left
    for side in (-1, 1):
        for (x0, y0), (x1, y1) in zip(outline[:-1], outline[1:]):
            made.quad((side * x0, y0, z0), (side * x1, y1, z0), (side * x1, y1, z1), (side * x0, y0, z1), (0.6, 0, 0, 0.1))
            n = 1 if side > 0 else -1
            made.add([(side * x0, y0, z1), (side * 5.4, y0, z1), (side * 5.4, y1, z1), (side * x1, y1, z1)], [(0, 0, 1)] * 4, [(1, 0, 0, 0)] * 4, [[0, 1, 2], [0, 2, 3]])
            # Three steps of moulding round it.
            for k, (grow, out) in enumerate(((0.3, 0.32), (0.7, 0.16))):
                made.add([(side * x0 * (1 + grow / 5), y0, z1 + out), (side * (x0 * (1 + grow / 5) + 0.22), y0, z1 + out), (side * (x1 * (1 + grow / 5) + 0.22), y1 + grow * 0.7, z1 + out), (side * x1 * (1 + grow / 5), y1 + grow * 0.7 * (y1 > 6.2), z1 + out)],
                         [(0, 0, 1)] * 4, [(1, 0, 0, 0.12)] * 4, [[0, 1, 2], [0, 2, 3]])
    made.block((-5.4, 10.8, z0), (5.4, 15.5, z1))
    made.block((-5.6, 15.0, z0 - 0.3), (5.6, 16.0, z1 + 0.5))
    for k in range(7):
        made.block((-5.2 + k * 1.55, 16.0, z1 - 0.2), (-4.3 + k * 1.55, 17.3, z1 + 0.5))
    for x in (-3.2, 0, 3.2):
        made.window((x, 12.0, z1), (0, 1), 0.4, 2.3)
    # The leaves: ribs, and rows of studs. Light comes between them. The gate to walk through is in their middle.
    made.add([(-4, 4.4, z0 + 0.55), (4, 4.4, z0 + 0.55), (4, 10.8, z0 + 0.55), (-4, 10.8, z0 + 0.55)], [(0, 0, 1)] * 4, [(0.8, 0, 0, 0.62)] * 4, [[0, 1, 2], [0, 2, 3]])
    for x in np.arange(-3.75, 4, 0.75):
        made.block((x - 0.29, 3.55, z0 + 0.6), (x + 0.29, 10.8, z0 + 0.85), color=(0.8, 0, 0, 0.05))
    for y in (4.6, 6.4, 8.2, 9.6):
        made.block((-4, y - 0.2, z0 + 0.8), (4, y + 0.2, z0 + 1.0), color=(0.9, 0, 0, 0))
        for x in np.arange(-3.75, 4, 0.75):
            made.block((x - 0.1, y - 0.1, z0 + 0.9), (x + 0.1, y + 0.1, z0 + 1.15))
    made.quad((-1.2, 0.9, z0 + 0.12), (1.2, 0.9, z0 + 0.12), (1.2, 3.7, z0 + 0.12), (-1.2, 3.7, z0 + 0.12), (0.03, 0, 0, 0)) # Black behind it.
    for side in (-1, 1): # Beside the way in.
        made.block((side * 2.95 - 1.1, -0.5, z0), (side * 2.95 + 1.1, 4.4, z0 + 1.3), color=(0.8, 0, 0, 0))
    made.block((-4, 3.55, z0), (4, 4.4, z0 + 1.3), color=(0.8, 0, 0, 0))
    # Behind the walls.
    for i, (x, back, r, h, cap) in enumerate([(-16, 18, 4.5, 33, "dome"), (13, 22, 5.2, 38, "dome"), (-1, 34, 5.0, 47, "cone"), (-31, 22, 3.8, 29, "cone"), (30, 18, 4.2, 30, "dome"), (-46, 16, 4.6, 27, "dome"), (47, 20, 3.8, 31, "cone"),
                                          (-24, 40, 4.4, 42, "dome"), (22, 42, 3.6, 45, "cone"), (-60, 24, 4.0, 30, "cone"), (62, 20, 4.4, 28, "dome"), (-9, 26, 2.2, 36, "open"), (6, 16, 2.0, 30, "open")]):
        spire(made, x, bend(x) - back, r, h, 8, cap, 60 + i)
    made.write("b14_dis")


def trees():
    """Four drowned trees: a trunk with a spread foot, crooked boughs, and few twigs left."""
    for kind in range(4):
        dice = np.random.default_rng(140 + kind)
        made = Made()

        def limb(at, way, r, long, deep):
            n = 10 if deep == 0 else 5 if deep == 1 else 3
            steps = max(3, int(long / (0.55 if deep < 2 else 0.4)))
            rings, spots = [], []
            for i in range(steps + 1):
                t = i / steps
                thick = r * (1 - 0.72 * t) * (1 + (1.3 * np.exp(-max(at[1], 0) * 1.6) if deep == 0 else 0))
                u = np.cross(way, [0.31, 0.2, 0.93])
                u /= np.linalg.norm(u)
                w = np.cross(way, u)
                a = np.arange(n) * 2 * np.pi / n + i * 0.18
                knob = 1 + 0.25 * np.sin(a * 2 + kind + deep) + dice.uniform(-0.12, 0.12, n)
                if deep == 0:
                    knob = knob + 0.4 * np.exp(-max(at[1], 0) * 1.3) * (np.sin(a * 3 + kind) > 0.2)
                rings.append(at + thick * knob[:, None] * (np.cos(a)[:, None] * u + np.sin(a)[:, None] * w))
                spots.append((at.copy(), way.copy(), thick))
                way = way + dice.normal(0, 0.16 + 0.07 * deep, 3) + np.array([0, 0.05 if deep < 2 else -0.05, 0])
                way /= np.linalg.norm(way)
                at = at + way * long / steps
            v = np.concatenate(rings + [[spots[-1][0] + spots[-1][1] * r * 0.8]])
            nrm = np.concatenate([(q - s[0]) / np.maximum(np.linalg.norm(q - s[0], axis=1, keepdims=True), 1e-6) for q, s in zip(rings, spots)] + [[spots[-1][1]]])
            f = [g for i in range(steps) for k in range(n) for g in ([i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n], [i * n + k, (i + 1) * n + (k + 1) % n, (i + 1) * n + k])]
            f += [[steps * n + k, steps * n + (k + 1) % n, len(v) - 1] for k in range(n)]
            c = np.ones((len(v), 4))
            c[:, 0] = np.clip(0.55 + 0.08 * v[:, 1], 0.5, 1)
            made.add(v, nrm, c, f)
            if deep < 3:
                count = [6 + kind % 2, 4, 3][deep]
                for k in range(count):
                    i = int(np.clip(dice.uniform(0.42 if deep == 0 else 0.25, 1.0) * steps, 1, steps))
                    s, w, thick = spots[i]
                    out = dice.normal(0, 1, 3)
                    out -= w * (out @ w)
                    out /= np.linalg.norm(out)
                    go = w * 0.55 + out * 0.95 + np.array([0, 0.25 if deep == 0 else 0.0, 0])
                    if deep == 2 and dice.uniform() < 0.35:
                        continue
                    limb(s, go / np.linalg.norm(go), thick * [0.62, 0.6, 0.62][deep], long * dice.uniform([0.36, 0.35, 0.4][deep], [0.62, 0.65, 0.65][deep]), deep + 1)
        lean = np.array([dice.uniform(-0.25, 0.25), 1.0, dice.uniform(-0.2, 0.2)])
        limb(np.array([0.0, -0.7, 0.0]), lean / np.linalg.norm(lean), [0.36, 0.3, 0.42, 0.26][kind], [6.8, 5.6, 8.0, 4.2][kind], 0)
        made.write(f"b14_tree_{kind}")


# Who and what is where.

def lights(points, place):
    p = np.array(points, float)
    result = []
    for key in KEYS + [FIRE]:
        way = np.array(key.at, float) - p
        far = np.linalg.norm(way, axis=1)
        seen = np.ones(len(p))
        for i in range(0, len(p), 20000):
            s = slice(i, i + 20000)
            seen[s] = march(place, p[s], way[s] / far[s, None], far[s] - 1.6, key.size)
        result.append(seen * (far < key.reach))
    return np.column_stack(result)


def whole(p): # The near side, for shadows.
    return np.minimum(land(p), np.where(np.hypot(p[:, 0] - TOWER[0], p[:, 2] - TOWER[1]) < 9, tower(p), 5.0))


GROUPS = [ # What, x, z, which way (0 looks south, 90 east), size. Few and large, beside the boat's way. The city lights them from one side.
    ("fight", 9.6, 8.4, 60, 1.5), ("rise", 16.0, -4.4, 60, 1.6), ("drag", 25.6, -7.5, 250, 1.65), ("fight", 17.6, -14.0, 130, 1.75), ("bite", 26.0, -20.5, 300, 1.7), ("glare", 17.4, -24.0, 60, 1.6),
    ("fight", 23.0, -33.0, 20, 1.8), ("self", 12.4, -40.0, 70, 1.75), ("bite", 20.6, -48.0, 250, 1.7), ("rise", 11.0, -53.0, 80, 1.65),
    ("glare", 7.4, 0.6, 10, 1.5), ("fight", -12.6, 7.6, 120, 1.65), ("drag", -21.4, -6.0, 80, 1.7), ("bite", -12.0, -13.0, 300, 1.7), ("rise", -20.6, -20.0, 40, 1.65),
    ("fight", -10.6, -29.0, 280, 1.75), ("self", -21.6, -41.0, 80, 1.7), ("bite", -12.0, -52.0, 240, 1.7),
    ("fight", 4.0, -15.0, 300, 1.7), ("rise", -4.6, -24.0, 20, 1.6), ("drag", 4.4, -37.0, 30, 1.65)]
PAIRS = {"fight": [("b14_strike", 0, 0.36, 180), ("b14_choke", 0, -0.36, 0)], "bite": [("b14_howl", 0, 0.2, 0), ("b14_bite", 0.05, -0.17, 0)], "drag": [("b14_drag", 0, -0.35, 0), ("b14_under", 0, 0.36, 180)],
         "rise": [("b14_rise", 0, 0, 0)], "glare": [("b14_glare", 0, 0, 0)], "self": [("b14_self", 0, 0, 0)]}
# Those under the water: x, z, which way the head lies, size.
SULLEN = [(2.0, 8.9, 20), (6.2, 9.4, 160), (5.4, 3.0, 100), (1.6, 5.2, 300), (3.6, 2.4, 200), (7.6, 4.6, 40), (-0.8, 7.4, 80), (9.0, 6.0, 330), (0.4, 2.6, 250), (6.6, 0.4, 20), (-3.0, 5.0, 140), (2.6, -0.6, 60), (11.5, 5.4, 210), (-5.6, 6.8, 30),
          (3.0, 11.4, 280), (5.9, 11.8, 100)]


def places():
    dice = np.random.default_rng(1414)
    crowd, stand = {}, []

    def put(kind, x, z, yaw, size):
        crowd.setdefault(kind, []).append([x, 0.0, z, yaw, size])

    def group(kind, x, z, yaw, size, near):
        a = np.radians(yaw)
        for name, dx, dz, more in PAIRS[kind]:
            put(name if near else name + "_far", x + (dx * np.cos(a) + dz * np.sin(a)) * size, z + (-dx * np.sin(a) + dz * np.cos(a)) * size, yaw + more, size)
        stand.append((x, z, (0.38 if len(PAIRS[kind]) == 1 else 0.63) * size))
    for kind, x, z, yaw, size in GROUPS:
        assert off_way(x, z)[0] > 2.4, (kind, x, z, off_way(x, z))
        group(kind, x, z, yaw, size, True)
    while len(stand) < 62:
        x, z = dice.uniform(-46, 46), dice.uniform(-68, 6)
        if off_way(x, z)[0] < 7.5 or z > shore_line(np.array([x]))[0] - 3 or min(np.hypot(x - a, z - b) for a, b, _ in stand) < 4.0 or (abs(x) < 12 and z < -60) or (abs(x) < 3 and dice.uniform() < 0.6):
            continue
        group(dice.choice(["fight", "bite", "rise", "drag", "glare"], p=[0.3, 0.22, 0.2, 0.16, 0.12]), x, z, dice.uniform(0, 360), dice.uniform(1.15, 1.45), False)
    wood = []
    fixed = [(13.6, 9.2, 0, 1.0), (-4.6, 3.6, 1, 0.95), (-14.6, 9.6, 2, 1.0), (19.5, 6.0, 2, 1.1), (27.5, -12.0, 0, 1.15), (12.0, -10.6, 3, 1.1), (11.0, -24.6, 1, 1.1), (-24.0, -10.5, 0, 1.2), (-10.4, -17.6, 3, 1.1), (-24.8, -24.0, 2, 1.1), (23.4, -40.0, 2, 1.0), (-24.0, -52.0, 1, 1.2), (-10.6, -46.6, 3, 1.2)]
    for x, z, kind, size in fixed:
        wood.append([x, 0.0, z, dice.uniform(0, 360), size, kind])
    while len(wood) < 46:
        x, z = dice.choice([-1, 1]) * dice.uniform(14, 48), dice.uniform(-62, 8)
        if off_way(x, z)[0] < 3.4 or z > shore_line(np.array([x]))[0] - 1 or min(np.hypot(x - a[0], z - a[2]) for a in wood) < 4.5 or min(np.hypot(x - a, z - b) for a, b, _ in stand) < 1.6:
            continue
        wood.append([x, 0.0, z, dice.uniform(0, 360), dice.uniform(0.75, 1.3), int(dice.integers(4))])
    for x, z, kind, size in ((12.5, 24.0, 1, 0.9), (-15.5, 29.5, 0, 0.85), (-3.6, 14.6, 3, 0.8), (18.5, 15.5, 0, 1.0), (-21.0, 18.0, 2, 0.8)): # On the shore.
        wood.append([x, float(ground(np.array([x]), np.array([z]))[0]) + 0.35, z, dice.uniform(0, 360), size, kind])
    # None of their boughs may hang into the boat's way.
    shapes = [trimesh.load(ROOT / f"art/models/finale_rock/b14_tree_{k}.glb", force="mesh").vertices[::3] for k in range(4)]
    clear = []
    for row in wood:
        for turn in range(0, 360, 15):
            a = np.radians(row[3] + turn)
            v = shapes[row[5]] * row[4]
            spot = np.column_stack([row[0] + v[:, 0] * np.cos(a) + v[:, 2] * np.sin(a), v[:, 1], row[2] - v[:, 0] * np.sin(a) + v[:, 2] * np.cos(a)])
            low = spot[(spot[:, 1] > 0) & (spot[:, 1] < 2.9)]
            if row[1] > 0 or off_way(low[:, 0], low[:, 2]).min() > 1.5:
                clear.append([*row[:3], (row[3] + turn) % 360, *row[4:]])
                break
    wood = clear
    # Reeds stand in belts along the shore, and in islands.
    reeds = []
    islands = [(dice.uniform(-40, 40), dice.uniform(-60, 4), dice.uniform(1.2, 3.4)) for _ in range(46)] + [(9.6, 10.6, 2.2), (-1.8, 8.6, 2.0), (-7.0, 9.0, 2.6), (14, 10, 2.5)]
    while len(reeds) < 2300:
        if dice.uniform() < 0.55:
            x = dice.uniform(-40, 40)
            z = shore_line(np.array([x]))[0] + dice.normal(-0.6, 1.5)
        else:
            a, b, r = islands[dice.integers(len(islands))]
            x, z = dice.normal(a, r * 0.5), dice.normal(b, r * 0.5)
        thick = noise(np.array([[x, 0, z]]), 3.5, 91, 2)[0]
        if thick < -0.12 or off_way(x, z)[0] < 2.3 or (abs(x - 4) < 2.3 and z > 1) or np.hypot(x - TOWER[0], z - TOWER[1]) < 6.3 or z > 34 or z < -70 or (abs(x) < 2.4 and z > 12):
            continue
        g = float(ground(np.array([x]), np.array([z]))[0])
        if g > 0.7 or min(np.hypot(x - a, z - b) - r for a, b, r in stand) < 0.35:
            continue
        reeds.append([x, max(g, 0.0) - 0.03, z, dice.uniform(0, 360), dice.uniform(0.75, 1.35)])

    def lit(rows, tall):
        at = [(r[0], max(r[1], 0) + tall, r[2]) for r in rows]
        return [[round(float(v), 3) for v in (*r[:5], *s)] + ([int(r[5])] if len(r) > 5 else []) for r, s in zip(rows, lights(at, whole))]
    made = {"crowds": {kind: lit(rows, 0.7) for kind, rows in crowd.items()}, "trees": lit(wood, 2.5), "reeds": lit(reeds, 0.9), "sullen": [[x, z, yaw] for x, z, yaw in SULLEN]}
    # More of the sullen along the way of the boat, on both sides.
    for i in range(6, len(WAY), 9):
        side = 1 if (i // 9) % 2 else -1
        way = WAY[(i + 1) % len(WAY)] - WAY[i]
        way /= np.linalg.norm(way)
        spot = WAY[i] + np.array([-way[1], way[0]]) * side * dice.uniform(1.5, 2.2)
        if np.hypot(*(spot - [4, 5])) > 9 and abs(spot[1] + 66) > 3 and min(np.hypot(spot[0] - a, spot[1] - b) - r for a, b, r in stand) > 0.6:
            made["sullen"].append([round(float(spot[0]), 2), round(float(spot[1]), 2), round(float(dice.uniform(0, 360)), 1)])
    made["way"] = [[round(float(a), 3), round(float(b), 3)] for a, b in WAY]
    path = ROOT / "data/finale/b14.json"
    path.write_text(json.dumps(made, separators=(",", ":")).replace("]],", "]],\n") + "\n")
    print("people", sum(map(len, crowd.values())), "trees", len(wood), "reeds", len(reeds), "sullen", len(made["sullen"]))
    water(stand, wood)


def water(stand, wood):
    """What the water needs to know: red is how far the land is (8 m), green how far whatever stands in it (4 m), blue scum."""
    from PIL import Image
    from scipy.ndimage import distance_transform_edt
    west, north, wide, deep, dots = MAP
    x, z = np.meshgrid(west + (np.arange(int(wide * dots)) + 0.5) / dots, north + (np.arange(int(deep * dots)) + 0.5) / dots)
    flat = np.column_stack([x.ravel(), np.full(x.size, 0.02), z.ravel()])
    dry = np.concatenate([(np.minimum(np.where(q[:, 2] > -30, land(q), 9.0), np.minimum(quay(q), np.where(np.hypot(q[:, 0] - TOWER[0], q[:, 2] - TOWER[1]) < 9, tower(q), 9.0))) < 0) for q in np.array_split(flat, 60)]).reshape(x.shape)
    far = distance_transform_edt(~dry) / dots
    near = np.full(x.shape, 9.0)
    for a, b, r in stand + [(w[0], w[2], 0.45 * w[4]) for w in wood if w[1] == 0]:
        near = np.minimum(near, np.hypot(x - a, z - b) - r)
    scum = noise(flat * [1, 0, 1], 7.0, 5, 4).reshape(x.shape) * 1.5 + 0.35 * np.exp(-far * 0.8) + 0.12
    scum = scum - 0.7 * np.exp(-np.minimum.reduce([np.hypot(x - a, z - b) for a, b in WAY[::3]]) ** 2 / 5) # Where the boat goes it is open.
    picture = np.stack([np.clip(far / 8, 0, 1), np.clip(near / 4, 0, 1), np.clip(scum, 0, 1)], -1)
    folder = ROOT / "art/textures/finale_b14"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray((picture * 255).round().astype(np.uint8)).save(folder / "water.png")


def fire_seen(place):
    def paint(p, n):
        way = np.array(FIRE.at) - p
        far = np.linalg.norm(way, axis=1)
        seen = np.zeros(len(p))
        go = far < FIRE.reach
        seen[go] = march(place, p[go] + n[go] * 0.15, way[go] / far[go, None], far[go] - 1.6, FIRE.size)
        return seen
    return paint


ALL = {
    "shore": lambda: carve("b14_shore", land, ((-50, -0.7, -16), (50, 6.5, 43)), cell=0.24, keys=KEYS, faces=88000, solid=50000, chunk=16, paint=fire_seen(whole), stands=lambda p: np.where(np.hypot(p[:, 0] - TOWER[0], p[:, 2] - TOWER[1]) < 9, tower(p), 5.0)),
    "cliff": lambda: carve("b14_cliff", far_cliffs, ((-60, -0.7, -78), (60, 30, 52)), cell=0.7, keys=KEYS, faces=30000, solid=1500, chunk=40, paint=fire_seen(land)),
    "tower": lambda: carve("b14_tower", tower, ((-15.2, -0.4, 12.8), (-2.8, 10.2, 25.2)), cell=0.085, keys=KEYS, faces=48000, solid=40000, chunk=1000, paint=fire_seen(tower)),
    "quay": lambda: carve("b14_quay", quay, ((-34, -0.6, WALL - 3), (34, 2.6, QUAY + 0.4)), cell=0.16, keys=KEYS, faces=22000, solid=9000, chunk=30, paint=lambda p, n: np.zeros(len(p))),
    "slab": lambda: carve("b14_slab", slab, ((-0.85, -0.12, -0.6), (0.85, 0.15, 0.6)), cell=0.014, faces=9000, solid=60, chunk=1000),
    "boat": lambda: carve("b14_boat", boat, ((-1.05, -0.4, -3.3), (1.05, 2.35, 3.6)), cell=0.02, faces=13000, solid=300, chunk=1000),
    "basket": lambda: carve("b14_basket", basket, ((-0.45, -0.03, -0.45), (0.45, 1.62, 0.45)), cell=0.014, faces=5500, solid=60, chunk=1000),
    "lantern": lambda: carve("b14_lantern", lantern, ((-0.13, -0.56, -0.13), (0.13, 0.02, 0.13)), cell=0.005, faces=3000, solid=60, chunk=1000),
    "oar": lambda: carve("b14_oar", oar, ((-0.16, -0.06, -0.03), (0.16, 0.06, 3.35)), cell=0.012, faces=1800, solid=60, chunk=1000),
    "bell": lambda: carve("b14_bell", bell, ((-0.7, -0.5, -0.2), (0.7, 2.05, 0.2)), cell=0.022, faces=5000, solid=60, chunk=1000),
    "cup": lambda: carve("b14_bell_cup", bell_cup, ((-0.26, -0.46, -0.26), (0.26, 0.06, 0.26)), cell=0.0085, faces=6000, solid=60, chunk=1000),
    "shoe": lambda: carve("b14_shoe", shoe, ((-0.075, -0.012, -0.08), (0.075, 0.012, 0.085)), cell=0.0022, faces=2500, solid=60, chunk=1000),
    "reed": lambda: (reed("b14_reed", 9), reed("b14_reed_far", 4)),
    "trees": trees,
    "dis": dis,
    "places": places,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        ALL[name]()
