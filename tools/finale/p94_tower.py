#!/usr/bin/env python3
"""The building as a model that could be held: art/models/finale_paradiso/tower.glb, for FinaleTower.

  tools/finale/p94_tower.py

About 1:230. y 0 is the street. The shaft is 40 by 30 m as everywhere in the game, and steps in as it
rises. Below the street are the basement's nine levels and the funnel of the Inferno, above 79 the
terraces of Purgatorio and the nine rings of Paradiso. Every level has a row of windows.

A point's color holds: red how open it is, green what it is made of (KINDS * 32 / 255), blue its
level (level + 18) / 255, and alpha a random number for each window. Where each level lies goes to
data/finale/p94_tower.json, which also has the color of each floor's light.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/finale"))
import rock

STONE, GOLD, GLASS, DARK, STREET, ROOT_, STAR = range(7) # KINDS, as in d94_tower.gdshader.
LOW, HIGH = -18, 95
dice = np.random.default_rng(94)

# What the light in each floor's windows is tinted with.
COLORS = {
    "basement_deep": "#7fb0a0", "basement_subway": "#e8c070", "basement_vault": "#ffb45e", "basement_plant": "#ff9a4a", "basement_freight": "#f2d08a",
    "basement_garage": "#d6e27a", "lobby": "#ffd28a", "restaurant": "#ffb868", "aquarium": "#4fc8d8", "museum": "#f0cf96", "bowling": "#ff8f5a",
    "theater": "#ff6a4a", "arcade": "#d06aff", "yellow": "#f2dc5a", "mall": "#ff9ec0", "gym": "#a8dcf0", "white_room": "#f4f6ff", "hotel": "#ffb878",
    "office80": "#ffc65a", "grand_library": "#ffc070", "office": "#cfe4ff", "julius_caesar": "#ffa860", "amusement_park": "#ff86a0", "hospital": "#bdeee0",
    "airport": "#a8ccff", "school": "#ffd670", "jazz_club": "#ff7a50", "tv_studio": "#8fb4ff", "security": "#6fd0ff", "secret_lab": "#8cf0b0", "radio": "#ff7048",
    "moby_dick": "#5fa8c8", "diner": "#ff8088", "greenhouse": "#9ae070", "casino": "#ffb03a", "haunted_house": "#b48cff", "moon_base": "#e2ecff",
    "suburb": "#ffcf90", "reststop": "#70e0d0", "waiting": "#e6e0b0", "cathedral": "#7c9cff", "penthouse": "#ffd080",
    "inferno_1": "#a8c890", "inferno_2": "#a070e0", "inferno_3": "#b08050", "inferno_4": "#d0a040", "inferno_5": "#ff5a30", "inferno_6": "#ff3a20",
    "inferno_7": "#ff7a20", "inferno_8": "#c8b060", "inferno_9": "#80c8ff",
    "purgatorio_1": "#c0d0e8", "purgatorio_2": "#d8d8e0", "purgatorio_3": "#e0c8b8", "purgatorio_4": "#fff0d0", "purgatorio_5": "#e8a0a0", "purgatorio_6": "#ffc860", "purgatorio_7": "#ffa060",
    "paradiso_1": "#e8ecf8", "paradiso_2": "#dcecc0", "paradiso_3": "#ffb8a8", "paradiso_4": "#ffd860", "paradiso_5": "#ff7060", "paradiso_6": "#f4f8ff", "paradiso_7": "#ffe8b0", "paradiso_8": "#a8c0ff", "paradiso_9": "#ffffff",
}


class Mesh:
    def __init__(self):
        self.v, self.n, self.c, self.f, self.count = [], [], [], [], 0

    def add(self, v, n, c, f):
        v = np.asarray(v, float)
        self.v.append(v)
        self.n.append(np.broadcast_to(np.asarray(n, float), v.shape))
        self.c.append(np.broadcast_to(np.asarray(c, float), (len(v), 4)))
        self.f.append(np.asarray(f, int) + self.count)
        self.count += len(v)

    def quad(self, corners, kind, level, open_=1.0, chance=None):
        """Four corners, counterclockwise from outside. `open_` may be one for each."""
        a, b, c, d = np.asarray(corners, float)
        n = np.cross(b - a, c - a)
        n /= max(np.linalg.norm(n), 1e-12)
        color = np.empty((4, 4))
        color[:] = tint(kind, level, 1.0, dice.random() if chance is None else chance)
        color[:, 0] = open_
        self.add([a, b, c, d], n, color, [[0, 1, 2], [0, 2, 3]])

    def box(self, low, high, kind, level, open_=1.0, sides="xXyYzZ"):
        (a, b, c), (x, y, z) = low, high
        faces = {"X": [(x, b, z), (x, b, c), (x, y, c), (x, y, z)], "x": [(a, b, c), (a, b, z), (a, y, z), (a, y, c)], "Y": [(a, y, z), (x, y, z), (x, y, c), (a, y, c)],
                 "y": [(a, b, c), (x, b, c), (x, b, z), (a, b, z)], "Z": [(a, b, z), (x, b, z), (x, y, z), (a, y, z)], "z": [(x, b, c), (a, b, c), (a, y, c), (x, y, c)]}
        for s in sides:
            self.quad(faces[s], kind, level, open_, 0.5)

    def spin(self, outline, sides, kind, level, open_=1.0, flat=True, at=(0, 0)):
        """An outline of (radius, y) going up on the outside, spun round."""
        for (r0, y0), (r1, y1) in zip(outline[:-1], outline[1:]):
            for i in range(sides):
                p, q = math.tau * i / sides, math.tau * (i + 1) / sides
                w = lambda r, y, t: (at[0] + math.sin(t) * r, y, at[1] + math.cos(t) * r)
                if r1 < 1e-6:
                    corners = [w(r0, y0, p), w(r0, y0, q), w(r1, y1, q), w(r1, y1, q)]
                else:
                    corners = [w(r0, y0, p), w(r0, y0, q), w(r1, y1, q), w(r1, y1, p)]
                self.quad(corners, kind, level, open_, 0.5)

    def tube(self, path, radii, kind, level, sides=7, open_=0.8):
        path, rings = np.asarray(path, float), []
        up = np.array([0.31, 0.2, 0.93])
        for i, p in enumerate(path):
            way = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
            way /= np.linalg.norm(way)
            a = np.cross(way, up)
            a /= np.linalg.norm(a)
            b = np.cross(way, a)
            t = np.arange(sides) / sides * math.tau
            rings.append(np.cos(t)[:, None] * a + np.sin(t)[:, None] * b)
        rings = np.array(rings)
        v = path[:, None] + rings * np.asarray(radii)[:, None, None]
        f = []
        for i in range(len(path) - 1):
            for j in range(sides):
                a, b, c, d = i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j
                f += [[a, c, b], [a, d, c]]
        self.add(v.reshape(-1, 3), rings.reshape(-1, 3), tint(kind, level, open_, 0.5), f)


def tint(kind, level, open_, chance):
    return open_, kind * 32 / 255, (level - LOW) / 255, chance


mesh = Mesh()

# The heights of the levels.
floor_of, y = {}, 0.0
for level in range(1, HIGH + 1):
    tall = {1: 0.024, 2: 0.015}.get(level, 0.0128 if level < 80 else 0.0145 if level < 87 else 0.0165)
    floor_of[level] = (y, y + tall)
    y += tall
y = -0.007
for level in range(-1, LOW - 1, -1):
    tall = 0.0128 if level > -10 else 0.0135
    floor_of[level] = (y - tall, y)
    y -= tall


def sides_of(half_x, half_z):
    """The four walls: a function from (along, out) to (x, z), and half its length."""
    return [(lambda a, o, h=half_z: (a, h + o), half_x), (lambda a, o, h=half_x: (h + o, -a), half_z), (lambda a, o, h=half_z: (-a, -h - o), half_x), (lambda a, o, h=half_x: (-h - o, a), half_z)]


def panel(place, a0, a1, o0, o1, y0, y1, kind, level, open_=1.0, chance=None):
    """A piece of wall from (a0, o0) to (a1, o1)."""
    (x0, z0), (x1, z1) = place(a0, o0), place(a1, o1)
    mesh.quad([(x0, y0, z0), (x1, y0, z1), (x1, y1, z1), (x0, y1, z0)], kind, level, open_, chance)


def bar(place, a0, a1, deep, out, y0, y1, kind, level, open_=1.0, caps=True):
    """A pier or a band that stands out of the wall from -deep to out."""
    panel(place, a0, a1, out, out, y0, y1, kind, level, open_)
    panel(place, a1, a1, out, -deep, y0, y1, kind, level, (open_, open_ * 0.45, open_ * 0.45, open_))
    panel(place, a0, a0, -deep, out, y0, y1, kind, level, (open_ * 0.45, open_, open_, open_ * 0.45))
    if caps:
        for h, turn in ((y1, 1), (y0, -1)):
            corners = [place(a0, out), place(a1, out), place(a1, -deep), place(a0, -deep)][::turn]
            mesh.quad([(x, h, z) for x, z in corners], kind, level, open_, 0.5)


def shaft(low, high, wide, deep, bays, fins=0.0):
    """A stage of the tower with its rows of windows. `fins` is how far its piers rise above the roof."""
    foot, top = floor_of[low][0], floor_of[high][1]
    inset = 0.0030
    for side, (place, half) in enumerate(sides_of(wide / 2, deep / 2)):
        count = bays[side % 2]
        corner = 0.0075
        step = (half * 2 - corner * 2) / count
        for level in range(low, high + 1):
            y0, y1 = floor_of[level]
            sill = y0 + (y1 - y0) * (0.24 if level > 2 else 0.12)
            bar(place, -half + corner, half - corner, inset, -0.0012, y0, sill, STONE, level, 0.72)
            for i in range(count):
                a = -half + corner + i * step
                panel(place, a, a + step, -inset, -inset, sill, y1, GLASS, level, (0.62, 0.62, 0.4, 0.4))
        # Piers: the middle ones carry gold.
        for i in range(1, count):
            a = -half + corner + i * step
            strong = i % 3 == 0
            wide_ = 0.0021 if strong else 0.0011
            middle = abs(i - count / 2) < 2.1
            bar(place, a - wide_, a + wide_, inset, 0.0018 if strong else 0.0002, foot, top + (fins * (1.0 if middle else 0.45) if strong else 0.0), GOLD if strong and middle else STONE, high, 0.95)
        for a0, a1 in ((-half, -half + corner), (half - corner, half)):
            panel(place, a0, a1, 0, 0, foot, top + 0.004, STONE, high, 0.95)
            inner = a1 if a0 < 0 else a0
            panel(place, inner, inner, *((0, -inset) if a0 < 0 else (-inset, 0)), foot, top + 0.004, STONE, high, (0.8, 0.45, 0.45, 0.8) if a0 < 0 else (0.45, 0.8, 0.8, 0.45))
    x, z = wide / 2, deep / 2
    mesh.quad([(-x, top + 0.0005, z), (x, top + 0.0005, z), (x, top + 0.0005, -z), (-x, top + 0.0005, -z)], STONE, high, 0.6)
    # A parapet with a thin gold line.
    for place, half in sides_of(x, z):
        bar(place, -half, half, 0.002, 0.0006, top + 0.0005, top + 0.004, STONE, high, 0.95)
        bar(place, -half - 0.0008, half + 0.0008, 0.0016, 0.0014, top + 0.004, top + 0.0052, GOLD, high, 1.0)


shaft(1, 3, 0.232, 0.184, (15, 11))
shaft(4, 21, 0.204, 0.156, (15, 11), 0.010)
shaft(22, 56, 0.176, 0.132, (12, 9), 0.012)
shaft(57, 79, 0.150, 0.110, (12, 9), 0.014)

# The door, on the south side.
front = 0.184 / 2
for i in range(3):
    a = (i - 1) * 0.019
    r = 0.0065
    arch = [(a - r, 0.0), (a + r, 0.0), (a + r, 0.021)] + [(a + math.cos(t) * r, 0.021 + math.sin(t) * r) for t in np.linspace(0, math.pi, 9)[1:]]
    middle = np.array([a, 0.012, front + 0.0028])
    pts = np.array([(x, h, front + 0.0028) for x, h in arch])
    mesh.add(np.vstack([middle, pts]), (0, 0, 1), tint(GLASS, 1, 0.9, 0.98), [[0, j + 1, (j + 1) % len(pts) + 1] for j in range(len(pts))])
    outer = np.array([(a + (x - a) * 1.28, h if h < 0.02 else 0.021 + (h - 0.021) * 1.28, front + 0.0034) for x, h in arch])
    inner = pts + (0, 0, 0.0006)
    f = [[j, j + len(pts), j + 1] for j in range(1, len(pts) - 1)] + [[j + 1, j + len(pts), j + 1 + len(pts)] for j in range(1, len(pts) - 1)]
    mesh.add(np.vstack([inner, outer]), (0, 0, 1), tint(GOLD, 1, 1.0, 0.5), [[a_, b_, c_] for a_, b_, c_ in f] + [[c_, b_, a_] for a_, b_, c_ in f])
mesh.box((-0.034, 0.0305, front), (0.034, 0.0325, front + 0.012), GOLD, 1)

# Purgatorio: seven terraces, each set back a little.
for i, level in enumerate(range(80, 87)):
    y0, y1 = floor_of[level]
    r = 0.056 - i * 0.0042
    oval = 1.16 - i * 0.02
    before = mesh.count, len(mesh.v)
    mesh.spin([(r, y0), (r, y0 + 0.0035), (r - 0.0022, y0 + 0.0042)], 40, STONE, level, 0.95)
    mesh.spin([(r - 0.0022, y0 + 0.0042), (r - 0.0022, y1 - 0.0008)], 40, GLASS, level, 0.7)
    mesh.spin([(r - 0.0022, y1 - 0.0008), (r - 0.0002, y1 - 0.0006), (r - 0.0002, y1), (0.0, y1)], 40, GOLD if i % 2 else STONE, level, 0.9)
    for k in range(20):
        t = math.tau * (k + 0.5) / 20
        c, s_ = math.cos(t), math.sin(t)
        o = r - 0.0014
        mesh.box((s_ * o - 0.0007, y0 + 0.004, c * o - 0.0007), (s_ * o + 0.0007, y1 - 0.0006, c * o + 0.0007), STONE, level, 0.85, "xXzZ")
    for part in mesh.v[before[1]:]:
        part[:, 0] *= oval

# Paradiso: nine rings of glass in gold, each smaller, and the mast with a star.
for i, level in enumerate(range(87, 96)):
    y0, y1 = floor_of[level]
    r = 0.0285 - i * 0.0024
    mesh.spin([(r + 0.0014, y0), (r + 0.0026, y0 + 0.0011), (r + 0.0014, y0 + 0.0022), (r - 0.0006, y0 + 0.0024)], 28, GOLD, level)
    mesh.spin([(r - 0.0006, y0 + 0.0024), (r - 0.0010, y1)], 28, GLASS, level, 0.95)
    for k in range(9):
        t = math.tau * (k + (i % 2) * 0.5) / 9
        x, z = math.sin(t) * r, math.cos(t) * r
        mesh.tube([(x, y0 + 0.001, z), (x, y1 + 0.001, z)], [0.0008, 0.0008], GOLD, level, 5, 1.0)
top = floor_of[95][1]
mesh.spin([(0.0095, top), (0.0105, top + 0.0015), (0.0070, top + 0.006), (0.0035, top + 0.014), (0.0016, top + 0.022), (0.0008, top + 0.120), (0.0, top + 0.121)], 16, GOLD, 95)
for h, r in ((0.030, 0.0042), (0.046, 0.0033), (0.062, 0.0024)):
    mesh.spin([(0.0012, top + h - 0.001), (r, top + h - 0.0003), (r, top + h + 0.0003), (0.0011, top + h + 0.001)], 14, GOLD, 95)
tip = top + 0.127
mesh.spin([(0.0, tip - 0.0042), (0.0042, tip), (0.0, tip + 0.0042)], 6, STAR, 95)

# The street: a round piece of it, cut out.
mesh.spin([(0.0, -0.0068), (0.176, -0.0068), (0.181, -0.0045), (0.181, -0.0014), (0.177, 0.0)], 72, STREET, 1, 0.9)
mesh.spin([(0.177, 0.0), (0.0, 0.0)], 72, STREET, 1, 0.8)
mesh.spin([(0.1805, -0.0042), (0.1826, -0.0036), (0.1826, -0.0026), (0.1805, -0.0018)], 72, GOLD, 1)


def cellar(level, wide, deep, bays):
    """A level under the street: rough walls, with round-headed openings."""
    y0, y1 = floor_of[level]
    for side, (place, half) in enumerate(sides_of(wide / 2, deep / 2)):
        count = bays[side % 2]
        step = half * 2 / count
        bar(place, -half, half, 0.004, 0.0008, y0, y0 + 0.0022, DARK, level, 0.75)
        bar(place, -half, half, 0.004, 0.0016, y1 - 0.0024, y1, DARK, level, 0.8)
        for i in range(count):
            a = -half + i * step
            panel(place, a, a + step, -0.0026, -0.0026, y0, y1, GLASS, level, 0.6)
            bar(place, a - 0.0002, a + step * 0.24, 0.004, 0.0, y0, y1, DARK, level, 0.75, False)
            bar(place, a + step * 0.76, a + step + 0.0002, 0.004, 0.0, y0, y1, DARK, level, 0.75, False)
    x, z = wide / 2, deep / 2
    mesh.quad([(-x, y0, -z), (x, y0, -z), (x, y0, z), (-x, y0, z)], DARK, level, 0.6)
    mesh.quad([(-x, y1, z), (x, y1, z), (x, y1, -z), (-x, y1, -z)], DARK, level, 0.6)


for level, wide, deep, bays in ((-1, 0.252, 0.196, (14, 10)), (-2, 0.252, 0.196, (14, 10)), (-3, 0.232, 0.176, (11, 8)), (-4, 0.238, 0.184, (9, 7)), (-5, 0.238, 0.184, (9, 7)),
                                (-6, 0.196, 0.156, (9, 7)), (-7, 0.216, 0.130, (12, 7)), (-8, 0.170, 0.128, (8, 6)), (-9, 0.170, 0.128, (8, 6))):
    cellar(level, wide, deep, bays)
# The subway goes through.
y0, y1 = floor_of[-7]
for side in (-1, 1):
    mesh.tube([(side * 0.10, (y0 + y1) / 2, 0.028), (side * 0.135, (y0 + y1) / 2, 0.030), (side * 0.158, (y0 + y1) / 2 - 0.001, 0.036)], [0.0062, 0.0062, 0.0062], DARK, -7, 12, 0.9)
    mesh.spin([(0.0052, 0.0), (0.0, 0.0001)], 12, GLASS, -7, 0.9, at=(0, 0))
    for part, normal in ((mesh.v, 0), ):
        for piece in part[-12:]: # The light at its end.
            piece[:] = np.column_stack([np.full(len(piece), side * 0.1586), (y0 + y1) / 2 - 0.001 + piece[:, 2] * side, 0.036 + piece[:, 0]])
    for k in range(12):
        mesh.n[-1 - k] = np.broadcast_to(np.array([side, 0.0, 0.0]), (4, 3))

# The Inferno: nine rings going down to a point.
for i, level in enumerate(range(-10, LOW - 1, -1)):
    y0, y1 = floor_of[level]
    r = 0.076 - i * 0.0076
    mesh.spin([(0.0, y0), (r - 0.008, y0), (r - 0.004, y0 + 0.0014), (r - 0.0035, y0 + 0.004), (r - 0.0055, y0 + 0.0045)], 36, DARK, level, 0.7)
    mesh.spin([(r - 0.0055, y0 + 0.0045), (r - 0.0055, y1 - 0.0030)], 36, GLASS, level, 0.6)
    mesh.spin([(r - 0.0055, y1 - 0.0030), (r, y1 - 0.0026), (r + 0.0012, y1 - 0.0008), (r, y1), (0.0, y1)], 36, DARK, level, 0.85)
    for k in range(18 - i):
        t = math.tau * (k + dice.random() * 0.4) / (18 - i)
        o = r - 0.0040
        mesh.tube([(math.sin(t) * (o - 0.0008), y0 + 0.003, math.cos(t) * (o - 0.0008)), (math.sin(t) * o, y1 - 0.002, math.cos(t) * o)], [0.0009, 0.0017], DARK, level, 5, 0.75)

# Roots, from under the street and round the cellars, down past the funnel.
bottom = floor_of[LOW][0]
for i in range(26):
    t = math.tau * (i + dice.uniform(-0.3, 0.3)) / 26
    start = dice.uniform(0.150, 0.172)
    end = dice.uniform(0.004, 0.075) if i % 3 else dice.uniform(0.09, 0.15)
    down = bottom - dice.uniform(0.02, 0.095) * (1.35 - end * 7) if i % 3 else dice.uniform(-0.2, -0.13)
    turn = dice.uniform(-1.0, 1.0)
    phase = dice.uniform(0, 6)
    path = []
    for k in range(20):
        s = k / 19
        fall = -0.006 + (down + 0.006) * s ** 0.9
        # Out past the cellars, then in under them.
        out = start + (end - start) * (max(s - 0.42, 0) / 0.58) ** 1.25 + 0.012 * math.sin(s * math.pi)
        a = t + turn * s * s * 0.9 + 0.09 * math.sin(s * 9 + phase)
        path.append((math.sin(a) * out, fall + 0.004 * math.sin(s * 14 + phase), math.cos(a) * out * 0.9))
    thick = dice.uniform(0.0024, 0.0044)
    mesh.tube(path, [thick * (1 - 0.9 * (k / 19) ** 0.8) + 0.0002 for k in range(20)], ROOT_, LOW, 6, 0.8)
    for fork in range(3): # Finer ones, off to the side.
        k = int(dice.integers(7, 16))
        p = np.array(path[k])
        way = np.array(path[k + 1]) - p
        way /= np.linalg.norm(way)
        side = dice.normal(size=3) * 0.8 + way * 1.1 + np.array([0, -0.7, 0])
        side /= np.linalg.norm(side)
        long = dice.uniform(0.02, 0.05)
        twig = [p + side * long * s + np.array([0, -0.012, 0]) * s * s + way * 0.004 * math.sin(s * 6) for s in np.linspace(0, 1, 7)]
        mesh.tube(twig, [thick * 0.42 * (1 - s) + 0.00015 for s in np.linspace(0, 1, 7)], ROOT_, LOW, 5, 0.8)

v, n, c, f = np.vstack(mesh.v), np.vstack(mesh.n), np.vstack(mesh.c), np.vstack(mesh.f)
size = rock.write("tower", [("tower", v, n, c, f)], "finale_paradiso")
places = {"about": "Written by tools/finale/p94_tower.py: the lower and upper edge of each level of the model, in meters from the street, and the color of each floor's light",
          "levels": {str(k): [round(a, 5), round(b, 5)] for k, (a, b) in sorted(floor_of.items())}, "colors": COLORS}
(ROOT / "data/finale/p94_tower.json").write_text(json.dumps(places, indent="\t") + "\n")
print(f"tower: {len(f)} triangles, {size // 1024} KB, from {v[:, 1].min():.3f} to {v[:, 1].max():.3f} m, {np.abs(v[:, 0]).max() * 2:.3f} m across")
