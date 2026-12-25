#!/usr/bin/env python3
"""Paradiso 93, Saturn: the cloister round the ladder, the ladder, and the crown above. See docs/divine_comedy.md.

  land/d93.py            All of it, into art/models/finale_rock/d93_*.glb
  land/d93.py rung ...   Only these pieces

Everything is carved once and set many times: the cloister is 36 bays, and each is put
together from an arcade, a vault and one of four walls. Points are (across, up, out), where
`out` is the distance from the middle of the hall. The pieces keep those places, so that they fit when
they are turned round the middle. In the points' colors red is how open a place is.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import noise, write

BAY = np.radians(10.0)
INNER, ARCADE, WALL, OUTER = 21.2, 21.85, 25.35, 26.2 # Also in d93_hall.gd and tools/floors/paradiso_93.py.
SPRING = 2.9
PIECES = {}
FINE = {"arcade": [(0, 3.36, 0.46, 3.2), (-1.05, 3.72, 0.22, 3.0), (1.05, 3.72, 0.22, 3.0)]} # Round carvings that need more triangles: across, up, how wide, how much more.
FAR = {"arcade": 4400, "portal": 4400, "vault": 1700, "niche": 2700, "window": 2900, "cell": 2400, "doorway": 1900} # Triangles of the same piece across the garth.


def piece(name, bounds, cell, faces, solid=0, wedge=False):
    def keep(shape):
        PIECES[name] = (shape, bounds, cell, faces, solid, wedge)
        return shape
    return keep


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def melt(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def slab(x, low, high):
    return np.maximum(low - x, x - high)


def block(u, y, w, low, high, soft=0.02):
    d = np.stack([np.abs(v - (a + b) / 2) - (b - a) / 2 + soft for v, a, b in zip((u, y, w), low, high)], 1)
    return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - soft


def arch(u, y, half, spring, flat=1.0):
    """An opening with a round head. `flat` presses the head down."""
    return np.where(y > spring, np.hypot(u, (y - spring) / flat) - half, np.abs(u) - half)


def turned(far, y, outline):
    """A column spun from [height, radius] points, which may step."""
    heights, radii = np.array(outline, float).T
    return np.maximum((far - np.interp(y, heights, radii)) * 0.8, slab(y, heights[0], heights[-1]))


COLUMN = [(0.55, 0.135), (0.62, 0.135), (0.625, 0.12), (0.66, 0.128), (0.70, 0.118), (0.72, 0.092), (0.75, 0.104), (0.78, 0.084), (0.80, 0.078), (1.85, 0.070), (1.86, 0.090), (1.885, 0.090), (1.89, 0.072)]


def leaves(u, w, y, low, high, small, wide, count=8, seed=0.0):
    """A capital: two rows of leaves that curl out toward the top."""
    t = np.clip((y - low) / (high - low), 0, 1)
    around = np.arctan2(u, w)
    far = np.hypot(u, w)
    bell = small + (wide - small) * t ** 2.2
    rows = 0
    for row, (at, half) in enumerate(((0.33, 0.30), (0.68, 0.36))):
        leaf = np.abs(np.cos((around + seed) * count / 2 + row * np.pi / 2))
        up = np.clip(1 - np.abs(t - at) / half, 0, 1)
        rows = np.maximum(rows, 0.030 * smooth(leaf, 0.30, 0.62) * up ** 0.6 * (0.55 + 0.45 * smooth(np.abs(t - at - 0.16), 0.14, 0.0)) - 0.007 * smooth(leaf, 0.96, 1.0) * up)
    square = np.maximum(np.abs(u), np.abs(w)) - wide * 0.96
    return np.maximum(np.minimum(np.maximum((far - bell - rows) * 0.7, slab(y, low, high - 0.045)), np.maximum(square - 0.012 * (y > high - 0.028), slab(y, high - 0.055, high))), -10)


@piece("arcade", ((-2.05, -0.25, 21.0), (2.05, 4.75, 22.1)), 0.0165, 16000, 260, True)
def arcade(u, y, w):
    """Two arches on a pair of columns between piers, over a low wall with a bench."""
    d = np.maximum(slab(w, INNER, ARCADE), slab(y, -0.3, 4.5))
    edge = w * BAY / 2
    pair = np.abs(u)
    hole = arch(pair - 0.80, y, 0.655, 2.17)
    hole = np.maximum(np.minimum(hole, np.maximum(pair - 1.455, y - 2.17)), 0.55 - y)
    # Round every arch three rolls, each a little farther in.
    ring = np.where(y > 2.17, np.hypot(pair - 0.80, y - 2.17), np.abs(pair - 0.80))
    out = np.minimum(w - INNER, ARCADE - w)
    step = np.where(y > 2.17, np.maximum(0.80 - ring - 0.0, out - 0.05), 9)
    d = np.maximum(d, -hole)
    d = np.maximum(d, -np.maximum(pair - 1.615, slab(y, 0.55, 2.12)))
    d = np.maximum(d, -np.maximum(np.maximum(ring - 0.735, 2.17 - y), out - 0.07))
    for at, r in ((0.765, 0.030), (0.69, 0.028)):
        roll = np.hypot(ring - at, out - (0.0 if at > 0.73 else 0.07)) - r
        d = np.minimum(d, np.maximum(roll, 2.17 - y))
    # Above the pair a flower of six leaves, with its own ring.
    around, far = np.arctan2(u, y - 3.36), np.hypot(u, y - 3.36)
    # It is a hollow in each face, for seen from below a hole through so thick a wall would only show its side.
    petal = np.abs(np.cos(around * 3))
    deep = 0.045 + 0.075 * petal * np.sin(np.pi * np.clip((far - 0.03) / 0.30, 0, 1)) ** 0.7
    d = np.maximum(d, -np.maximum((far - 0.235 - 0.085 * petal) * 0.8, (out - deep) * 0.7))
    d = np.minimum(d, np.sqrt(far ** 2 + ((out - 0.045) * 1.1) ** 2) - 0.062)
    d = np.minimum(d, np.hypot(far - 0.40, out) - 0.028)
    small = np.hypot(pair - 1.05, y - 3.72)
    d = np.minimum(d, np.hypot(small, out) - 0.085)
    d = np.minimum(d, np.hypot(small - 0.15, out) - 0.02)
    # Piers with a slender column at each corner.
    # The pair of columns.
    for at in (INNER + 0.16, ARCADE - 0.16):
        far = np.hypot(u, w - at)
        flute = 0.006 * np.cos(np.arctan2(u, w - at) * 12 + y * 7.0) * (y > 0.86) * (y < 1.8)
        d = np.minimum(d, turned(far - flute, y, COLUMN))
        d = np.minimum(d, leaves(u, w - at, y, 1.87, 2.17, 0.074, 0.155))
    for at in (INNER + 0.10, ARCADE - 0.10):
        for side in (0.80 + 0.655 - 0.01,):
            far = np.hypot(pair - side - 0.045, w - at)
            d = np.minimum(d, turned(far, y, [(h, r * 0.75) for h, r in COLUMN]))
            d = np.minimum(d, leaves(pair - side - 0.045, w - at, y, 1.92, 2.17, 0.056, 0.105, 6))
    # The low wall: a seat inside, a sunk panel outside, and a round edge on top.
    d = np.minimum(d, np.maximum(slab(w, INNER - 0.06, ARCADE + 0.06), slab(y, 0.47, 0.56)) + 0.0)
    d = np.minimum(d, np.maximum(slab(w, INNER - 0.09, ARCADE + 0.10), slab(y, -0.3, 0.10)))
    panel = np.maximum(np.abs(pair - 0.80) - 0.60, np.abs(y - 0.285) - 0.11)
    d = np.maximum(d, -np.maximum(panel, out - 0.03))
    petal = np.hypot((pair - 0.80 + 0.19) % 0.38 - 0.19, y - 0.285)
    d = np.minimum(d, np.hypot(petal - 0.072, out - 0.03) - 0.014)
    d = np.minimum(d, np.hypot(petal, (out - 0.03) * 1.5) - 0.032)
    # Strings over the arches, and small blocks under the eaves.
    for low, high, far in ((2.98, 3.02, 0.03), (4.05, 4.12, 0.05), (4.12, 4.16, 0.08), (4.40, 4.5, 0.12)):
        if low > 4:
            d = np.minimum(d, np.maximum(slab(w, INNER - far, ARCADE + far * 0.5), slab(y, low, high)))
    teeth = np.abs((np.degrees(np.arctan2(u, w)) / 10 * 14) % 1 - 0.5)
    d = np.minimum(d, np.maximum(np.maximum((teeth - 0.27) * 0.26, slab(y, 4.2, 4.4)), slab(w, INNER - 0.09, ARCADE)))
    return d


@piece("portal", ((-2.05, -0.25, 21.0), (2.05, 4.75, 22.1)), 0.0165, 13000, 240, True)
def portal(u, y, w):
    """One wide arch to walk through."""
    d = np.maximum(slab(w, INNER, ARCADE), slab(y, -0.3, 4.5))
    out = np.minimum(w - INNER, ARCADE - w)
    ring = np.where(y > 2.35, np.hypot(u, y - 2.35), np.abs(u))
    d = np.maximum(d, -np.maximum(ring - 1.36, -0.02 - y))
    d = np.maximum(d, -np.maximum(ring - 1.45, np.maximum(out - 0.12, 0.55 - y)))
    d = np.maximum(d, -np.maximum(np.abs(u) - 1.66, slab(y, 0.0, 2.30))) # The columns stand free of the wall.
    for at, r, deep in ((1.52, 0.034, 0.0), (1.405, 0.036, 0.12)):
        d = np.minimum(d, np.maximum(np.hypot(ring - at, out - deep) - r, 2.35 - y))
    # Pearls all along the arch.
    turn = np.arctan2(u, y - 2.35)
    bead = (turn / np.radians(6) + 0.5) % 1 - 0.5
    d = np.minimum(d, np.maximum(np.sqrt((bead * np.radians(6) * 1.46) ** 2 + (ring - 1.46) ** 2 + (out - 0.02) ** 2) - 0.042, 2.35 - y))
    pair = np.abs(u)
    for at in (INNER + 0.10, INNER + 0.33, ARCADE - 0.10):
        far = np.hypot(pair - 1.44, w - at)
        flute = 0.005 * np.cos(np.arctan2(pair - 1.44, w - at) * 10 - y * 6.0) * (y > 0.5) * (y < 1.9)
        d = np.minimum(d, turned(far - flute, y, [(np.interp(h, (0.55, 0.8, 1.89), (0.0, 0.25, 2.09)), r) for h, r in COLUMN]))
        d = np.minimum(d, leaves(pair - 1.44, w - at, y, 2.05, 2.37, 0.074, 0.145))
    for low, high, far in ((4.05, 4.12, 0.05), (4.12, 4.16, 0.08), (4.40, 4.5, 0.12)):
        d = np.minimum(d, np.maximum(slab(w, INNER - far, ARCADE + far * 0.5), slab(y, low, high)))
    d = np.minimum(d, np.maximum(np.maximum(slab(w, INNER - 0.09, ARCADE + 0.10), slab(y, -0.3, 0.10)), 1.36 - pair))
    teeth = np.abs((np.degrees(np.arctan2(u, w)) / 10 * 14) % 1 - 0.5)
    return np.minimum(d, np.maximum(np.maximum((teeth - 0.27) * 0.26, slab(y, 4.2, 4.4)), slab(w, INNER - 0.09, ARCADE)))


def roof(w):
    return 4.52 + (w - 20.95) * 0.26


@piece("vault", ((-2.4, 2.15, 20.85), (2.4, 6.15, 26.5)), 0.029, 5500, 0, True)
def vault(u, y, w):
    """Lapis from below, gold scales from above."""
    middle = (ARCADE + WALL) / 2
    half = (WALL - ARCADE) / 2 + 0.05
    barrel = np.where(y > SPRING, (np.hypot(w - middle, (y - SPRING) * 1.32) - half) * 0.85, np.abs(w - middle) - half)
    wide = 1.62 * w / 23.6
    cross = np.where(y > SPRING, (np.hypot(u, (y - SPRING) * (wide / 1.32)) - wide) * 0.85, np.abs(u) - wide)
    d = np.maximum(np.maximum(SPRING - 0.3 - y, (y - roof(w)) * 0.96), slab(w, 20.95, 26.38))
    d = np.maximum(d, np.minimum(ARCADE - 0.03 - w, 4.47 - y)) # Over the arcade there is only the roof.
    d = np.maximum(d, -np.minimum(barrel, cross))
    # Ribs across, and along the groins.
    edge = w * BAY / 2 - np.abs(u)
    d = np.minimum(d, np.maximum(np.maximum(barrel - 0.0, -barrel - 0.10), np.maximum(edge - 0.11, SPRING - 0.3 - y)))
    groin = np.maximum(np.abs(barrel - cross) * 0.7 - 0.05, np.maximum(np.minimum(barrel, cross), -np.maximum(barrel, cross) - 0.07))
    d = np.minimum(d, np.maximum(groin, SPRING - y))
    # What the ribs stand on.
    for at in (ARCADE, WALL):
        d = np.minimum(d, turned(np.hypot(edge, (w - at) * 2.0), y, [(2.22, 0.02), (2.27, 0.07), (2.32, 0.07), (2.36, 0.045), (2.5, 0.11), (2.7, 0.27), (2.8, 0.36), (2.81, 0.41), (2.87, 0.43), (2.93, 0.41)]))
    boss = np.sqrt(u ** 2 + (w - middle) ** 2 + ((y - 4.24) * 1.6) ** 2) - 0.21
    d = np.minimum(d, boss + 0.02 * np.cos(np.arctan2(u, w - middle) * 8))
    # The eaves, and rolls over the seams of the roof.
    d = np.minimum(d, np.hypot(w - 20.99, y - 4.50) - 0.055)
    d = np.minimum(d, np.hypot(edge, y - roof(w)) - 0.06 + 9 * (w < 21) + 9 * (w > 26.3))
    d = np.minimum(d, np.maximum(slab(w, 26.0, 26.38), slab(y, 5.0, roof(w) + 0.16)))
    return d


def shell(d, u, y, w):
    """The wall all four kinds share: a plinth, a string, and a cornice outside."""
    d = np.minimum(d, np.maximum(slab(w, WALL - 0.07, OUTER + 0.1), slab(y, -0.6, 0.34)))
    d = np.minimum(d, np.hypot(w - WALL + 0.07, y - 0.34) - 0.035)
    edge = w * BAY / 2 - np.abs(u)
    far = np.hypot(edge, w - WALL + 0.03)
    d = np.minimum(d, turned(far, y, [(np.interp(h, (0.55, 0.8, 1.89), (0.34, 0.62, 2.62)), r * 1.25) for h, r in COLUMN]))
    d = np.minimum(d, leaves(edge, w - WALL + 0.03, y, 2.58, 2.92, 0.09, 0.19))
    for low, high, out in ((4.6, 4.8, 0.07), (4.95, 5.2, 0.16)):
        d = np.minimum(d, np.maximum(slab(w, WALL + 0.3, OUTER + out), slab(y, low, high)))
    return d


def bare_wall(y, w):
    return np.maximum(slab(w, WALL, OUTER), slab(y, -0.6, 5.2))


@piece("niche", ((-2.4, -0.5, 24.5), (2.4, 5.4, 26.45)), 0.021, 9500, 120, True)
def niche(u, y, w):
    """A place for one figure, under a shell."""
    d = bare_wall(y, w)
    ring = np.where(y > 2.2, np.hypot(u, y - 2.2), np.abs(u))
    turn = np.arctan2(u, y - 2.12)
    hollow = np.where(y > 2.2, np.sqrt(u ** 2 + (y - 2.2) ** 2 + ((w - WALL) * 1.25) ** 2) - 0.70 - 0.028 * np.cos(turn * 15) * smooth(np.hypot(u, y - 2.12), 0.08, 0.5), np.hypot(u, (w - WALL) * 1.25) - 0.70)
    d = np.maximum(d, -np.maximum(np.maximum(hollow, 0.62 - y), WALL - 0.2 - w))
    d = np.minimum(d, np.hypot(ring - 0.74, w - WALL) - 0.045 + 9 * (y < 0.62))
    d = np.minimum(d, np.hypot(ring - 0.87, w - WALL) - 0.026 + 9 * (y < 0.62))
    bead = (np.where(y > 2.2, np.arctan2(u, y - 2.2) * 0.805, y - 2.2) / 0.11 + 0.5) % 1 - 0.5
    d = np.minimum(d, np.sqrt((bead * 0.11) ** 2 + (ring - 0.805) ** 2 + (w - WALL) ** 2) - 0.034 + 9 * (y < 0.68))
    foot = np.hypot(u, (w - WALL - 0.1) * 1.65)
    d = np.minimum(d, np.maximum((foot - 0.86) * 0.7, slab(y, 0.5, 0.62)))
    d = np.minimum(d, np.hypot(np.maximum(foot - 0.86, 0) * 0.7 + 0.0 * y, y - 0.56) - 0.035 + 9 * (foot < 0.8))
    rays = 0.018 * np.cos(np.arctan2(u, WALL + 0.1 - w) * 26)
    d = np.minimum(d, np.maximum((foot - 0.82 - rays + (0.5 - y) * 1.5) * 0.5, slab(y, 0.12, 0.52)))
    return shell(d, u, y, w)


@piece("window", ((-2.4, -0.5, 25.1), (2.4, 5.4, 26.45)), 0.021, 9000, 160, True)
def window(u, y, w):
    """Two lights and an eye, open to the rings outside."""
    d = bare_wall(y, w)
    pair = np.abs(u)
    middle = (WALL + OUTER) / 2
    out = np.abs(w - middle)
    whole = np.maximum(arch(u, y, 1.32, 2.30), 0.72 - y)
    d = np.maximum(d, -np.maximum(whole, 0.13 - out))
    ring = np.where(y > 2.30, np.hypot(u, y - 2.30), np.abs(u))
    for at in (WALL, OUTER):
        d = np.minimum(d, np.maximum(np.hypot(ring - 1.37, w - at) - 0.05, 0.72 - y))
    light = np.maximum(np.minimum(arch(pair - 0.665, y, 0.555, 1.95), np.maximum(pair - 1.22, y - 1.96)), 0.72 - y)
    d = np.maximum(d, -light)
    far, around = np.hypot(u, y - 2.93), np.arctan2(u, y - 2.93)
    d = np.maximum(d, -(far - 0.255 - 0.10 * np.abs(np.cos(around * 2.5))) * 0.8)
    d = np.minimum(d, np.hypot(far - 0.435, out - 0.13) - 0.032)
    small = np.where(y > 1.95, np.hypot(pair - 0.665, y - 1.95), np.abs(pair - 0.665))
    d = np.minimum(d, np.maximum(np.hypot(small - 0.60, out - 0.13) - 0.03, 1.95 - y))
    d = np.minimum(d, turned(np.hypot(u, w - middle), y, [(np.interp(h, (0.55, 0.8, 1.89), (0.72, 0.95, 1.72)), r * 1.1) for h, r in COLUMN]))
    d = np.minimum(d, leaves(u, w - middle, y, 1.68, 1.97, 0.08, 0.15))
    d = np.minimum(d, np.maximum(np.maximum(slab(w, WALL - 0.08, OUTER + 0.1), slab(y, 0.62, 0.72)), pair - 1.45))
    return shell(d, u, y, w)


@piece("doorway", ((-2.4, -0.5, 25.1), (2.4, 5.4, 26.45)), 0.021, 6000, 120, True)
def doorway(u, y, w):
    """The wall round a gate."""
    d = bare_wall(y, w)
    d = shell(d, u, y, w)
    return np.maximum(d, -np.maximum(arch(u, y, 1.40, 1.70), -0.7 - y))


@piece("cell", ((-2.4, -0.5, 25.1), (2.4, 5.4, 29.0)), 0.026, 9000, 420, True)
def cell(u, y, w):
    """A hermit's cell: a low door, a round vault, a ledge to sleep on and one small round window."""
    d = np.minimum(bare_wall(y, w), np.maximum(np.maximum(np.abs(u) - 2.0, slab(w, WALL + 0.2, 28.7)), slab(y, -0.6, 3.55)))
    d = np.minimum(d, np.maximum(np.maximum(np.hypot(u, (y - 3.5) * 1.6) - 2.0, slab(w, WALL + 0.2, 28.6)), 3.4 - y))
    room = np.maximum(arch(u, y, 1.55, 1.75, 0.72), np.maximum(slab(w, OUTER - 0.25, 28.25), 0.03 - y))
    d = np.maximum(d, -(room + 0.02 * noise(np.stack([u, y, w], 1), 0.7, 5, 2)))
    door = np.maximum(arch(u, y, 0.80, 1.55), np.maximum(slab(w, 25.0, 26.4), 0.022 - y))
    d = shell(d, u, y, w)
    d = np.maximum(d, -door)
    ring = np.where(y > 1.55, np.hypot(u, y - 1.55), np.abs(u))
    for at, r in ((0.86, 0.055), (1.02, 0.028)):
        d = np.minimum(d, np.hypot(ring - at, w - WALL) - r + 9 * (y < 0.02))
    far = np.hypot(u, y - 1.95)
    d = np.maximum(d, -np.maximum(far - 0.30, slab(w, 28.0, 29)))
    d = np.minimum(d, np.hypot(far - 0.34, w - 28.24) - 0.035)
    cross = np.minimum(np.abs(u), np.abs(y - 1.95)) - 0.018
    return np.minimum(d, np.maximum(np.maximum(cross, np.abs(w - 28.48) - 0.03), far - 0.32))


# The ladder. Here points are (across, up, toward the climber).

@piece("rung", ((-0.86, -0.09, -0.09), (0.86, 0.09, 0.09)), 0.0065, 4200)
def rung(u, y, w):
    """1.6 m, turned, twisted, and worn thin in the middle by hands."""
    x = np.abs(u)
    outline = [(0, 0.0275), (0.10, 0.0275), (0.22, 0.031), (0.30, 0.034), (0.305, 0.047), (0.33, 0.050), (0.355, 0.047), (0.36, 0.036), (0.38, 0.033), (0.64, 0.036), (0.65, 0.046), (0.67, 0.046), (0.68, 0.036),
               (0.70, 0.040), (0.735, 0.062), (0.765, 0.062), (0.79, 0.044), (0.86, 0.040)]
    r = np.interp(x, *np.array(outline).T)
    twist = 0.0085 * (np.abs(np.cos(np.arctan2(y, w) * 3 + u * 34)) - 0.5) * smooth(x, 0.385, 0.42) * smooth(x, 0.635, 0.60)
    return (np.hypot(y, w) - r - twist) * 0.8


PIECES["rung_far"] = (rung, ((-0.86, -0.09, -0.09), (0.86, 0.09, 0.09)), 0.009, 340, 0, False)


@piece("halo", ((-4.5, -0.15, -0.35), (4.5, 6.3, 0.30)), 0.026, 26000, 300)
def halo(u, y, w):
    """What the gate above stands in: rings within rings, and flames round them. Its face is +w."""
    cy = 1.7
    far, turn = np.hypot(u, y - cy), np.arctan2(u, y - cy)
    d = np.maximum(far - 3.25, np.abs(w) - 0.09)
    for at, r in ((2.22, 0.055), (2.42, 0.03), (2.98, 0.03), (3.20, 0.08), (3.36, 0.05)):
        d = np.minimum(d, np.hypot(far - at, np.abs(w) - 0.09) - r)
    # Seven large pearls for the seven heavens below, and small ones between.
    one = (turn / np.radians(20) + 0.5) % 1 - 0.5
    d = np.minimum(d, np.sqrt((one * np.radians(20) * 2.70) ** 2 + (far - 2.70) ** 2 + (np.abs(w) - 0.09) ** 2) - 0.17)
    d = np.minimum(d, np.hypot(np.hypot(one * np.radians(20) * 2.70, far - 2.70) - 0.215, np.abs(w) - 0.09) - 0.018)
    small = (turn / np.radians(20)) % 1 - 0.5
    d = np.minimum(d, np.sqrt((small * np.radians(20) * 2.70) ** 2 + (far - 2.70) ** 2 + (np.abs(w) - 0.09) ** 2) - 0.06)
    # Flames, long and short by turns.
    k = turn / np.radians(7.5)
    long = np.where(np.floor(k) % 2 == 0, 0.95, 0.55)
    t = np.clip((far - 3.25) / long, 0, 1)
    sway = 0.055 * np.sin(t * 6.0) * t
    one = np.abs((k % 1 - 0.5) * np.radians(7.5) * far - sway)
    d = np.minimum(d, np.maximum(np.maximum((one - 0.19 * (1 - t) ** 0.75) * 0.8, np.abs(w) - 0.08 * (1 - 0.6 * t) + one * 0.25), slab(far, 3.25, 3.25 + long)))
    d = np.maximum(d, -np.maximum(arch(u, y, 1.40, 1.70), -0.5 - y)) # The gate's own place.
    return np.maximum(d, -0.1 - y)


@piece("bell", ((-0.40, -0.55, -0.40), (0.40, 0.20, 0.40)), 0.009, 5200)
def bell(u, y, w):
    """Hung from its own 0, without a clapper."""
    far = np.hypot(u, w)
    outline = np.array([(-0.50, 0.335), (-0.47, 0.345), (-0.42, 0.300), (-0.33, 0.245), (-0.20, 0.205), (-0.08, 0.185), (-0.03, 0.150), (0.0, 0.06), (0.01, 0.0)]).T
    outer = np.interp(y, *outline)
    d = np.maximum((far - outer) * 0.75, -0.50 - y)
    inner = np.interp(y + 0.028, *outline) - 0.030
    d = np.maximum(d, -np.maximum((far - np.maximum(inner, 0)) * 0.75, y + 0.05))
    for at in (-0.40, -0.375, -0.12, -0.10):
        d = np.minimum(d, np.hypot(far - np.interp(at, *outline), y - at) - 0.009)
    for turn in (0, np.pi / 2):
        a = u * np.cos(turn) + w * np.sin(turn)
        b = -u * np.sin(turn) + w * np.cos(turn)
        d = np.minimum(d, np.hypot(np.hypot(a, (y - 0.05) * 0.8) - 0.055, b) - 0.017)
    return d


@piece("lectern", ((-0.55, -0.02, -0.55), (0.55, 1.35, 0.55)), 0.012, 7000, 60)
def lectern(u, y, w):
    """A desk on a twisted foot. Its slope faces +w."""
    far, turn = np.hypot(u, w), np.arctan2(u, w)
    d = np.maximum(far - 0.30 + 0.03 * np.cos(turn * 8), slab(y, 0, 0.07))
    d = np.minimum(d, np.maximum(far - 0.24, slab(y, 0.05, 0.13)))
    d = np.minimum(d, np.maximum(far - 0.085 - 0.014 * np.cos(turn * 4 + y * 11), slab(y, 0.1, 0.92)))
    for at, r in ((0.17, 0.12), (0.52, 0.115), (0.86, 0.12)):
        d = np.minimum(d, np.hypot(far - r + 0.03, (y - at)) - 0.035)
    d = np.minimum(d, leaves(u, w, y, 0.84, 1.0, 0.085, 0.17))
    c, s = np.cos(0.5), np.sin(0.5)
    b, a = (y - 1.07) * c + w * s, w * c - (y - 1.07) * s
    d = np.minimum(d, block(u, b, a, (-0.40, -0.03, -0.29), (0.40, 0.015, 0.29), 0.012))
    d = np.minimum(d, block(u, b, a, (-0.40, -0.02, 0.26), (0.40, 0.06, 0.30), 0.012))
    # The Rule lies open on it.
    leaf = np.abs(u)
    high = 0.018 + 0.040 * np.exp(-((leaf - 0.07) / 0.09) ** 2) * smooth(leaf, 0.0, 0.03) + 0.016 * (leaf < 0.29)
    return np.minimum(d, np.maximum(np.maximum((b - high) * 0.7, -b), np.maximum(leaf - 0.285, np.abs(a) - 0.20)))


@piece("basin", ((-0.95, -0.02, -0.55), (0.95, 1.75, 0.75)), 0.014, 9000, 160)
def basin(u, y, w):
    """The spring: water comes from a jackdaw's beak in the wall and fills a shell. The wall is at -w."""
    far = np.hypot(u, w - 0.12)
    turn = np.arctan2(u, w - 0.12)
    rib = 0.022 * np.cos(turn * 14)
    bowl = np.maximum(np.sqrt(u ** 2 + (w - 0.12) ** 2 + ((y - 0.86) * 1.45) ** 2) - 0.60 - rib, y - 0.86 - 0.02 * np.cos(turn * 14))
    inner = np.sqrt(u ** 2 + (w - 0.12) ** 2 + ((y - 0.88) * 1.7) ** 2) - 0.53 - rib
    d = np.maximum(bowl, -inner)
    d = np.minimum(d, np.maximum(far - 0.13 - 0.10 * smooth(y, 0.35, 0.0) - 0.012 * np.cos(turn * 6 + y * 8), slab(y, 0, 0.5)))
    back = np.maximum(np.maximum(arch(u, y, 0.52, 1.10), slab(w, -0.6, -0.36)), -y)
    d = np.minimum(d, back)
    ring = np.where(y > 1.10, np.hypot(u, y - 1.10), np.abs(u))
    d = np.minimum(d, np.maximum(np.hypot(ring - 0.47, w + 0.36) - 0.035, -y))
    # The bird: a head, a beak, and wings laid against the wall.
    head = np.sqrt(u ** 2 + (y - 1.30) ** 2 + ((w + 0.24) * 0.8) ** 2) - 0.088
    beak = np.maximum(np.hypot(u, (y - 1.285 + (w + 0.1) * 0.25)) - 0.034 * np.clip((0.03 - w) / 0.2, 0.25, 1), slab(w, -0.22, 0.02))
    side = np.abs(u)
    t = np.clip((side - 0.03) / 0.36, 0, 1)
    wing = np.maximum(np.abs(y - 1.24 + 0.10 * t - 0.10 * np.sin(t * 3)) - 0.13 * (1 - t) ** 0.5 - 0.03, np.abs(w + 0.34) - 0.045 - 0.012 * np.cos((side * 0.8 + y) * 95))
    return np.minimum(d, melt(melt(head, beak, 0.03), np.maximum(wing, side - 0.38), 0.03))


@piece("bowl", ((-0.13, -0.01, -0.13), (0.13, 0.09, 0.13)), 0.0035, 3000)
def bowl(u, y, w):
    """Olive wood, cut with a knife."""
    far = np.hypot(u, w)
    p = np.stack([u, y, w], 1)
    outer = np.sqrt(u ** 2 + w ** 2 + ((y - 0.075) * 1.5) ** 2) - 0.112 + 0.0016 * np.cos(np.arctan2(u, w) * 13 + y * 60) + 0.002 * noise(p, 0.08, 2, 2)
    inner = np.sqrt(u ** 2 + w ** 2 + ((y - 0.078) * 1.6) ** 2) - 0.101
    return np.maximum(np.maximum(np.maximum(outer, -inner), y - 0.074 - 0.003 * np.sin(np.arctan2(u, w) * 3)), -y - 0.0)


# The crown: a ring in the light, where the climb ends.
CROWN_IN, CROWN_OUT = 4.6, 14.0


@piece("coping", ((-1.0, -0.8, 4.0), (1.0, 0.75, 5.35)), 0.017, 3600, 60, True)
def coping(u, y, w):
    """The low edge round the opening, 24 of them. One looks down over it."""
    w = np.hypot(u, w)
    d = np.maximum(slab(w, CROWN_IN, CROWN_IN + 0.34), slab(y, -0.7, 0.36))
    d = np.minimum(d, np.hypot(np.maximum(np.abs(w - CROWN_IN - 0.17) - 0.14, 0), y - 0.38) - 0.055)
    d = np.minimum(d, np.hypot(np.maximum(np.abs(w - CROWN_IN - 0.17) - 0.24, 0), y - 0.03) - 0.05)
    out = np.minimum(w - CROWN_IN, CROWN_IN + 0.34 - w)
    turn = np.degrees(np.arctan2(u, w)) / 15 * 5
    one = (turn + 0.5) % 1 - 0.5
    across = one * np.radians(3) * w
    d = np.maximum(d, -np.maximum(np.maximum(arch(across, y, 0.095, 0.19), 0.08 - y), out - 0.06))
    return np.minimum(d, np.sqrt(across ** 2 + ((y - 0.17) * 0.8) ** 2 + (out - 0.06) ** 2) - 0.045)


@piece("rail", ((-1.7, -0.9, 13.5), (1.7, 1.5, 14.6)), 0.021, 4200, 80, True)
def rail(u, y, w):
    """The outer edge of the crown: 36 bays of five small arches."""
    d = np.maximum(slab(w, CROWN_OUT - 0.12, CROWN_OUT + 0.12), slab(y, -0.3, 0.98))
    out = 0.12 - np.abs(w - CROWN_OUT)
    one = ((np.degrees(np.arctan2(u, w)) / 10 * 5 + 0.5) % 1 - 0.5) * np.radians(2) * w
    hole = np.maximum(arch(one, y, 0.165, 0.60), 0.16 - y)
    d = np.maximum(d, -hole)
    ring = np.where(y > 0.60, np.hypot(one, y - 0.60), np.abs(one))
    d = np.minimum(d, np.maximum(np.hypot(ring - 0.195, out) - 0.02, 0.60 - y))
    half = np.radians(1) * w - np.abs(one)
    d = np.minimum(d, np.maximum(np.maximum(np.hypot(half, w - CROWN_OUT) - 0.062, slab(y, 0.1, 0.62)), -9))
    for at, r in ((0.98, 0.10), (0.12, 0.10), (-0.1, 0.17)):
        d = np.minimum(d, np.hypot(np.maximum(np.abs(w - CROWN_OUT) - 0.10, 0), y - at) - r * 0.6)
    edge = w * BAY / 2 - np.abs(u)
    post = np.hypot(edge, w - CROWN_OUT)
    d = np.minimum(d, turned(post, y, [(-0.7, 0.10), (-0.55, 0.02), (-0.5, 0.05), (-0.3, 0.16), (-0.2, 0.18), (-0.05, 0.17), (0.0, 0.14), (0.9, 0.12), (0.95, 0.16), (1.05, 0.17), (1.08, 0.12), (1.12, 0.07), (1.16, 0.12), (1.21, 0.14), (1.24, 0.12)]))
    return d


def marched(shape, low, high, cell):
    from skimage.measure import marching_cubes
    count = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    field = np.empty(count, np.float32)
    flat = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
    for start in range(0, count[0], 8):
        xs = axes[0][start:start + 8]
        u = np.repeat(xs, len(flat))
        many = np.tile(flat, (len(xs), 1))
        field[start:start + 8] = shape(u, many[:, 0], many[:, 1]).reshape(len(xs), count[1], count[2])
    v, f, _, _ = marching_cubes(field, 0.0)
    return v * cell + low, f


def clip(v, f, way):
    """Keeps what lies on the side of a plane through the middle that `way` points to."""
    d = v @ np.array(way, float)
    d[np.abs(d) < 1e-7] = 1e-7
    inside = d[f] > 0
    count = inside.sum(1)
    kept = f[count == 3]

    def cut(a, b):
        """The points where the edges a to b cross the plane, one for each edge."""
        low, high = np.minimum(a, b), np.maximum(a, b)
        ids, back = np.unique(low.astype(np.int64) * len(v) + high, return_inverse=True)
        i, j = ids // len(v), ids % len(v)
        t = d[i] / (d[i] - d[j])
        return v[i] + (v[j] - v[i]) * t[:, None], back

    rows = []
    for want in (1, 2):
        some = f[count == want]
        first = np.argmax(inside[count == want] == (want == 1), axis=1)
        rows.append(np.stack([some[np.arange(len(some)), (first + k) % 3] for k in range(3)], 1))
    one, two = rows # one[:, 0] is inside alone, two[:, 0] outside alone.
    a = np.concatenate([one[:, 0], one[:, 0], two[:, 0], two[:, 0]])
    b = np.concatenate([one[:, 1], one[:, 2], two[:, 1], two[:, 2]])
    new, back = cut(a, b)
    back = back + len(v)
    n, m = len(one), len(two)
    p, q, r, s = back[:n], back[n:2 * n], back[2 * n:2 * n + m], back[2 * n + m:]
    f = np.concatenate([kept, np.column_stack([one[:, 0], p, q]), np.column_stack([r, two[:, 1], two[:, 2]]), np.column_stack([r, two[:, 2], s])])
    v = np.concatenate([v, new])
    used, back = np.unique(f, return_inverse=True)
    return v[used], back.reshape(-1, 3)


def creased(p, n, q, normals, cell):
    """Gives flat triangles their own points at an edge, or the edge's slanted normal is spread over the whole face beside it."""
    a, b, c = (p[q[:, i]] for i in range(3))
    way = np.cross(b - a, c - a)
    size = np.linalg.norm(way, axis=1, keepdims=True)
    way /= np.maximum(size, 1e-12)
    inside = np.stack([normals((a * i + b * j + c * k) / 6) for i, j, k in ((4, 1, 1), (1, 4, 1), (1, 1, 4))], 1)
    flat = (np.einsum("ijk,ik->ij", inside, way) > 0.97).all(1) & (size[:, 0] > (cell * 2) ** 2)
    # Not where all is round: on columns, and on rolls, which are nowhere level.
    flat &= (p[q][:, :, 1].min(1) > 2.2) & (np.ptp(p[q], axis=1).min(1) < cell * 0.9) & (np.abs(way).max(1) > 0.98)
    corner = q.ravel()
    own, inside = n[corner].copy(), inside.reshape(-1, 3)
    apart = np.repeat(flat, 3) & ((own * inside).sum(1) < 0.96)
    own[apart] = inside[apart]
    _, one, back = np.unique(np.column_stack([corner, np.round(own * 6)]), axis=0, return_index=True, return_inverse=True)
    return p[corner[one]], own[one], back.reshape(-1, 3)


def make(name):
    import fast_simplification
    shape, bounds, cell, faces, solid, wedge = PIECES[name]
    low, high = np.array(bounds[0], float), np.array(bounds[1], float)
    if wedge or name == "halo": # Cut by hand, so nowhere quite flat. It also spreads the points that hold the shade.
        true = shape
        shape = lambda u, y, w: true(u, y, w) + 0.0045 * noise(np.stack([u, y, w], 1), 0.42, 93, 1)
    v, f = marched(shape, low, high, cell)
    turns = {"coping": np.radians(15)}.get(name, BAY) * 1.004 # A hair over, which hides the seam.
    if wedge: # Cut along both sides of the bay, so that the next one fits.
        for side in (1, -1):
            v, f = clip(v, f, (-side * np.cos(turns / 2), 0, np.sin(turns / 2)))

    def magnified(p, back=False):
        """Thinning leaves more triangles where things are larger, so what is finely cut is thinned while blown up."""
        p = p.copy()
        fine = FINE.get(name, [])
        for u, y, reach, much in reversed(fine) if back else fine:
            far = np.hypot(p[:, 0] - u, p[:, 1] - y)
            to = np.where(far < reach * much, far / much, far - reach * (much - 1)) if back else np.where(far < reach, far * much, far + reach * (much - 1))
            k = to / np.maximum(far, 1e-9)
            p[:, 0], p[:, 1] = u + (p[:, 0] - u) * k, y + (p[:, 1] - y) * k
        return p

    def thin(target):
        if len(f) <= target:
            return v, f
        a, b = magnified(v).astype(np.float32), f.astype(np.int32)
        for _ in range(6): # One pass stops far above what is asked for.
            if len(b) > target * 1.05:
                a, b = fast_simplification.simplify(a, b, target_reduction=1 - target / len(b), agg=9 if "far" in name else 3)
        return magnified(a.astype(float), back=True), b

    def normals(p):
        e = cell * 0.7
        rows = [shape(*(p + np.eye(3)[i] * e).T) - shape(*(p - np.eye(3)[i] * e).T) for i in range(3)]
        n = np.column_stack(rows)
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

    def written(p, q, name_):
        # Marching cubes may turn either way. The solid is where the distance is negative.
        n = normals(p)
        a, b, c = (p[q[:, i]] for i in range(3))
        if (np.einsum("ij,ij->i", np.cross(b - a, c - a), n[q[:, 0]]) > 0).mean() < 0.5:
            q = q[:, ::-1]
        if name in FINE and name_ == "part_0":
            p, n, q = creased(p, n, q, normals, cell)
        size = 1.0 if name in ("rung", "rung_far", "bell", "basin", "lectern", "bowl") else 2.5
        open_ = np.ones(len(p))
        for reach, amount in ((0.02, 0.16), (0.06, 0.2), (0.16, 0.24), (0.4, 0.22), (0.9, 0.18)):
            reach *= size
            open_ -= amount * np.clip(1 - shape(*(p + n * reach).T) / reach, 0, 1)
        color = np.ones((len(p), 4))
        color[:, :3] = np.clip(open_, 0.03, 1)[:, None]
        return name_, p, n, color, q

    if name.startswith("rung"): # It is held in both hands, so its rows of points follow the turning.
        x = np.unique(np.concatenate([np.linspace(-0.86, 0.86, 19), *[side * np.concatenate([np.linspace(0.295, 0.385, 11), np.linspace(0.40, 0.62, 12), np.linspace(0.635, 0.80, 15)]) for side in (1, -1)]]))
        many = 36
        if name == "rung_far":
            x, many = np.unique([side * at for side in (1, -1) for at in (0, 0.2, 0.30, 0.31, 0.33, 0.355, 0.365, 0.42, 0.5, 0.6, 0.64, 0.66, 0.68, 0.70, 0.735, 0.765, 0.79, 0.86)]), 10
        turn = np.linspace(0, 2 * np.pi, many + 1)[:-1]
        u, t = (m.ravel() for m in np.meshgrid(x, turn, indexing="ij"))
        far = -shape(u, 1e-6 * np.sin(t), 1e-6 * np.cos(t)) / 0.8
        v = np.column_stack([u, far * np.sin(t), far * np.cos(t)])
        i, j = (m.ravel() for m in np.meshgrid(np.arange(len(x) - 1), np.arange(many), indexing="ij"))
        p, q, r, o = i * many + j, i * many + (j + 1) % many, (i + 1) * many + j, (i + 1) * many + (j + 1) % many
        f = np.concatenate([np.column_stack([p, q, r]), np.column_stack([q, o, r])])
        faces = len(f)
    a, b = thin(faces)
    parts = [written(a, b, "part_0")]
    if name in FAR:
        parts.append(written(*thin(FAR[name]), "far"))
    if solid:
        a, b = thin(solid * 4)
        parts.append(("solid", a, None, None, written(a, b, "")[4]))
    size = write("d93_" + name, parts)
    print(f"d93_{name}: {len(f)} -> {len(parts[0][4])} triangles, {size // 1024} KB", flush=True)


if __name__ == "__main__":
    for name in sys.argv[1:] or PIECES:
        make(name)
