#!/usr/bin/env python3
"""B11, the whirlwind: a shaft with a ledge that winds down round it, and what is left of a hall that stood
along it. See docs/divine_comedy.md.

  tools/finale/land/b11.py            Both models
  tools/finale/land/b11.py --ruins    Only the ruins, which have finer cells
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

KEYS = [Key((0, 46, 0), 80, 0.16), Key((0, 2, 0), 34, 0.3)] # The hole above, and the bright heart of the storm.
TURNS, DROP, START = 1.35, 7.0, np.radians(200) # The ledge: how far round and down it goes, and where it starts.
INNER, OUTER = 13.5, 18.0
MINOS = 53 # Degrees along the ledge, in a hollow of the wall.
# Teeth of rock that reach in over the shaft: degrees round, height, how far in, how thick.
FANGS = [(35, 9.5, 11.6, 1.5), (80, 14, 9.6, 1.7), (125, 8.4, 12.2, 1.1), (150, 18, 8.8, 1.5), (208, 10.5, 11.2, 1.5), (250, 15, 9.8, 1.6), (290, 8.2, 12.0, 1.2), (330, 12.5, 10.4, 1.6), (12, 19, 8.6, 1.4)]


def ledge(angle):
    """How high the ledge is, by how far round it is."""
    return -DROP * np.clip(angle / (TURNS * 2 * np.pi), 0, 1)


def spot(degrees, out):
    a = START + np.radians(degrees)
    return np.array([np.cos(a) * out, ledge(np.radians(degrees)), np.sin(a) * out])


def place(p):
    x, y, z = p.T
    r = np.hypot(x, z)
    # It narrows upward to a hole, through which the light falls.
    open_ = np.maximum(np.minimum(OUTER + 0.6 * np.sin(y * 0.35) - np.maximum(y - 9, 0) * 0.25 - r, 27 - y), 9.5 - r)
    niche = spot(MINOS, 18.2)
    q = (p - niche - [0, 1.6, 0]) / [1, 1.45, 1]
    open_ = np.maximum(open_, 2.75 - np.linalg.norm(q, axis=1))
    # Cliffs that have split downward.
    cleft = noise(p * [1, 0.22, 1], 3.4, 5, 3)
    d = rough(p, open_ + 1.5 * (0.35 - np.abs(cleft)) * np.clip((y + 16) / 4, 0, 1), 1.3, 5.0, 3)
    for i, (degrees, high, in_, thick) in enumerate(FANGS):
        a = np.radians(degrees)
        way = np.array([np.cos(a), 0, np.sin(a)])
        root, tip = way * 20.5 + [0, high + 1.5, 0], way * in_ + [0, high - 1.2 - i % 3, 0]
        near = np.linalg.norm(p - (root + tip) / 2, axis=1) < 9
        if near.any():
            fang = tube(p[near], [root, root * 0.45 + tip * 0.55 + [0, 0.7, 0], tip], [thick * 2.1, thick, 0.12])
            d[near] = join(d[near], rough(p[near], fang, 0.8, 2.6, 50 + i, 4), k=0.7)
    turn = (np.arctan2(z, x) - START) % (2 * np.pi)
    for lap in range(2):
        a = turn + lap * 2 * np.pi
        top = ledge(a)
        on = a <= TURNS * 2 * np.pi
        edge = INNER + 0.5 * np.sin(a * 7) + 0.35 * np.sin(a * 17 + 1)
        thick = 1.6 + 1.2 * np.clip((r - INNER) / 4, 0, 1)
        slab = np.maximum(np.maximum(y - top, top - thick - y), edge - r)
        slab = np.where(on, slab, 9.0)
        solid = rough(p, slab, 0.45, 2.0, 11, 3)
        d = np.minimum(d, np.where(on & (np.abs(y - top) < 0.8) & (r < OUTER - 0.7) & (r > INNER + 0.8), np.maximum(slab, y - top), solid))
    # A broken rim along the drop.
    for lap in range(2):
        a = turn + lap * 2 * np.pi
        top = ledge(a)
        rim = np.maximum(np.abs(r - INNER - 0.75) - 0.28, y - top - 0.65 - 0.4 * noise(p, 1.4, 31, 2))
        rim = np.maximum(np.maximum(rim, top - 0.6 - y), np.where(a <= TURNS * 2 * np.pi, -1.0, 9.0))
        d = np.minimum(d, rough(p, rim, 0.2, 0.8, 41, 3))
    for degrees, back in ((5, 0), (476, 180)):
        a = START + np.radians(degrees)
        d = gate_rock(p, d, (np.cos(a) * 15.25, np.sin(a) * 15.25), -(200 + degrees) + back, ledge(np.radians(degrees)), seed=degrees)
    return d


# The ruins. Each is made where u is the way out from the middle of the shaft, v the way along the ledge and h
# the height over it.

def shaft_(u, v, h, r, high, flutes=12, slant=(0.0, 0.0), seed=0, base=True):
    """A fluted column. It ends in a break, unless it is whole and has a capital."""
    far, around = np.hypot(u, v), np.arctan2(v, u)
    whole = high < 0
    high = abs(high)
    size = r * (1.0 - 0.035 * np.maximum(h, 0)) - r * 0.1 * np.abs(np.cos(around * flutes / 2)) ** 3
    top = h - high - (0 if whole else 1) * (u * slant[0] + v * slant[1] + 0.12 * np.sin(u * 9 + seed) * np.cos(v * 8 + seed))
    d = np.maximum(far - size, top)
    if base:
        d = np.minimum(d, np.maximum(np.maximum(np.abs(u), np.abs(v)) - r * 1.38, h - 0.24))
        d = np.minimum(d, np.hypot(far - r * 1.12, h - 0.38) - 0.15)
    if whole:
        d = np.minimum(d, np.maximum(far - r * (1.0 + 0.9 * np.clip(h - high + 0.42, 0, 0.32)), np.abs(h - high + 0.2) - 0.24))
        d = np.minimum(d, np.maximum(np.maximum(np.abs(u), np.abs(v)) - r * 1.35, np.abs(h - high - 0.13) - 0.12))
    return d


def drum(u, v, h, at, r, long, yaw):
    """A piece of a column, lying down."""
    c, s = np.cos(yaw), np.sin(yaw)
    a, b = (u - at[0]) * c + (v - at[1]) * s, -(u - at[0]) * s + (v - at[1]) * c
    around = np.arctan2(h - r * 0.9, b)
    return np.maximum(np.hypot(b, h - r * 0.9) - r + r * 0.1 * np.abs(np.cos(around * 6)) ** 3, np.abs(a) - long / 2 - 0.07 * np.sin(b * 11))


def arch(u, v, h, until=1.0, seed=0):
    """An arch over the ledge, from a pier on the rim to one at the wall. `until` is where it has broken off."""
    middle, spring, inside = 15.75, 2.75, 1.42
    deep = np.abs(v) - 0.5
    pier_in = np.maximum(np.maximum(np.abs(u - 13.98) - 0.36, deep), h - spring)
    pier_out = np.maximum(np.maximum(np.abs(u - 17.75) - 0.62, deep), h - spring - 2.4)
    around = np.arctan2(h - spring, u - middle) # From 0 at the wall to pi over the rim.
    r = np.hypot(u - middle, h - spring)
    ring = np.maximum(np.maximum(inside - r, r - inside - 0.62), np.maximum(deep, spring - h))
    joints = 0.05 * np.exp(-((np.mod(around / np.pi * 11, 1) - 0.5) / 0.09) ** 2) # Between the stones.
    ring = ring + joints
    mold = np.maximum(np.maximum(inside + 0.5 - r, r - inside - 0.8), np.maximum(np.abs(v) - 0.62, spring - h))
    ring = np.minimum(ring, mold)
    if until < 1:
        ring = np.maximum(ring, (around / np.pi - until + 0.03 * np.sin(v * 9 + seed) + 0.03 * np.sin(r * 11)) * r * 2)
        pier_in = np.maximum(pier_in, h - 1.5 + 0.35 * np.sin(u * 5 + seed) + 0.5 * v)
    lift = np.maximum(np.maximum(np.minimum(np.abs(u - 13.98) - 0.47, np.abs(u - 17.75) - 0.75), np.abs(v) - 0.62), np.abs(h - spring + 0.12) - 0.12)
    if until < 1:
        lift = np.maximum(lift, 16 - u)
    foot = np.maximum(np.maximum(np.minimum(np.abs(u - 13.98) - 0.47, np.abs(u - 17.75) - 0.75), np.abs(v) - 0.62), h - 0.3)
    return np.minimum(np.minimum(np.minimum(pier_in, pier_out), ring), np.minimum(lift, foot))


def _column(at, r, high, slant=(0.3, 0.2), seed=0):
    return lambda u, v, h: shaft_(u - at[0], v - at[1], h, r, high, slant=slant, seed=seed)


RUINS = [
    # At the pillars, which give shelter, stands more: 100, 165, 205, 270, 310 and 375, as in b11_wind.gd.
    (100, lambda u, v, h: arch(u, v, h)),
    (165, lambda u, v, h: np.minimum(arch(u, v, h, 0.62, 2), drum(u, v, h, (14.35, 1.5), 0.34, 0.9, 0.5))),
    (205, lambda u, v, h: np.minimum(shaft_(u - 17.1, v, h, 0.72, 4.9, slant=(0.5, 0.4), seed=3), shaft_(u - 13.98, v - 0.3, h, 0.36, 2.9, 10, (0.6, 0.3), 4))),
    (270, lambda u, v, h: np.minimum(arch(u, v, h, 0.42, 5), drum(u, v, h, (14.3, -1.9), 0.3, 1.1, 1.2))),
    (310, lambda u, v, h: arch(u, v, h, seed=7)),
    (375, lambda u, v, h: np.minimum(np.minimum(shaft_(u - 17.0, v, h, 0.72, 4.4, slant=(-0.4, 0.5), seed=8), shaft_(u - 13.98, v, h, 0.36, 3.6, 10, (0.5, -0.4), 9)), drum(u, v, h, (17.2, 2.3), 0.42, 1.0, 1.4))),
    # Between them, what is left of the row along the drop.
    (77, _column((14.0, 0), 0.34, 2.3, seed=1)), (118, _column((14.0, 0), 0.34, 1.2, seed=2)), (133, _column((14.05, 0), 0.34, 2.7, (-0.3, 0.5), 3)), (149, _column((14.0, 0), 0.34, 0.9, seed=4)),
    (186, _column((14.0, 0), 0.34, 1.5, (0.4, -0.5), 5)), (222, _column((14.0, 0), 0.34, 2.1, seed=6)), (239, _column((14.05, 0), 0.34, 0.85, seed=7)), (255, _column((14.0, 0), 0.34, 3.0, (0.6, 0.2), 8)),
    (330, _column((14.0, 0), 0.34, 1.7, seed=11)), (345, _column((14.05, 0), 0.34, 3.2, (0.4, 0.5), 12)), (360, _column((14.0, 0), 0.34, 1.0, seed=13)),
    (400, _column((14.0, 0), 0.34, 2.0, seed=14)), (424, _column((14.0, 0), 0.34, 2.8, (-0.5, 0.3), 15)), (448, _column((14.0, 0), 0.34, 1.3, seed=16)),
    (126, lambda u, v, h: drum(u, v, h, (17.0, 0), 0.4, 1.3, 1.1)), (247, lambda u, v, h: drum(u, v, h, (17.1, 0), 0.36, 0.9, 0.3)), (352, lambda u, v, h: drum(u, v, h, (17.0, 0), 0.42, 1.2, 1.9)),
    # A low stump at the wall, for the book.
    (290, lambda u, v, h: shaft_(u - 17.0, v, h, 0.42, 0.93, seed=20)),
    # The throne that Minos sits on.
    (MINOS, lambda u, v, h: np.maximum(np.maximum(np.abs(u - 19.4) - 0.95, np.abs(v) - 1.4), h - 1.62 + 0.06 * np.sin(v * 4))),
]


def ruins(p):
    x, y, z = p.T
    d = np.full(len(p), 3.0)
    r = np.hypot(x, z)
    if r.max() < 12.8 or r.min() > 21:
        return d
    turn = np.degrees((np.arctan2(z, x) - START) % (2 * np.pi))
    for degrees, shape in RUINS:
        off = (turn - degrees + 180) % 360 - 180
        top = ledge(np.radians(degrees + off))
        v, h = np.radians(off) * 15.25, y - top
        near = (np.abs(v) < 4.2) & (h > -1.2) & (h < 7) & (r > 12.2) & (r < 21)
        if near.any():
            # Nothing is cut off below: the ledge is not quite level, so all of it goes on down a little.
            d[near] = np.minimum(d[near], shape(r[near], v[near], np.maximum(h[near], 0.02)) + np.maximum(-0.35 - h[near], 0))
    near = np.abs(d) < 0.5
    if near.any():
        worn = noise(p[near], 0.5, 71, 3) * 0.055 + (0.5 - np.abs(noise(p[near], 1.1, 72, 3))) * 0.05
        d[near] += worn
    return d


if __name__ == "__main__":
    if "--ruins" not in sys.argv:
        carve("b11", place, ((-22, -16, -22), (22, 31, 22)), cell=0.33, keys=KEYS, faces=72000, stands=ruins)
    carve("b11_ruins", ruins, ((-20.5, -8.5, -20.5), (20.5, 6.5, 20.5)), cell=0.105, keys=KEYS, faces=62000, solid=16000, stands=place)
