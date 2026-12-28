#!/usr/bin/env python3
"""Pours the coins of B13: art/models/inferno_b13/drifts.glb, and data/finale/inferno_b13.json with the loose ones.

  ~/.cache/skyrise-tools/blender/bin/python tools/inferno/b13_drifts.py

b13_shape.py says how deep they lie. `solid` in the file is what the player walks on.
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from parts import *
import numpy as np
import b13_shape as shape

AREAS = {"vault": (-17.9, -4.85, -8.1, 1.7), "north_west": (-18, 1.3, -7, 9), "west": (-18, 9, -7, 18), "south_west": (-18, 18, -7, 29), "south": (-7, 22, 7, 29), "south_east": (7, 19, 18, 29), "east": (7, 9, 18, 19), "north_east": (7, 1.3, 18, 9), "north": (-7, 1.3, 7, 8), "card_room": (8.1, -4.95, 18, 1.3)}
STEP = .16
COIN = "inferno_b13_coins"


def surface(area, step, least, lift=.004):
    x0, z0, x1, z1 = area
    nx, nz = max(2, round((x1 - x0) / step)), max(2, round((z1 - z0) / step))
    xs, zs = np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1)
    gx, gz = np.meshgrid(xs, zs, indexing="ij")
    high = shape.deep(gx, gz)
    if area == AREAS["vault"]: # The wall of the door is between z 1.05 and 1.62.
        high = np.where(gz > 1.0, np.minimum(high, .02), high)
    # Shade in hollows and at the foot of things.
    around = sum(shape.deep(gx + a, gz + c) for a, c in ((.5, 0), (-.5, 0), (0, .5), (0, -.5), (.35, .35), (-.35, .35), (.35, -.35), (-.35, -.35))) / 8
    open_ = np.clip(1 - (around - high) * 2.4, .45, 1.1)
    number = np.full(gx.shape, -1)
    dots, colors, faces = [], [], []
    wet = np.maximum.reduce([high[:-1, :-1], high[1:, :-1], high[:-1, 1:], high[1:, 1:]]) > least
    for i, k in zip(*np.nonzero(wet)):
        ring = []
        for a, c in ((i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)):
            if number[a, c] < 0:
                number[a, c] = len(dots)
                dots.append((gx[a, c], high[a, c] + lift, gz[a, c]))
                colors.append((min(1, high[a, c] / .1), open_[a, c], 0))
            ring.append(int(number[a, c]))
        # Cut the shorter way across, which keeps ridges sharp.
        if abs(high[i, k] - high[i + 1, k + 1]) < abs(high[i + 1, k] - high[i, k + 1]):
            faces += [[ring[0], ring[1], ring[2]], [ring[0], ring[2], ring[3]]]
        else:
            faces += [[ring[0], ring[1], ring[3]], [ring[1], ring[2], ring[3]]]
    return dots, faces, colors


kit.start()
nodes = {}
for name, area in AREAS.items():
    dots, faces, colors = surface(area, STEP, .0015)
    nodes[name] = [mesh(dots, faces, COIN, colors=colors, smooth=True)]
for name, area in AREAS.items():
    dots, faces, colors = surface(area, .36, .10, 0)
    if faces:
        nodes["solid_" + name] = [mesh(dots, faces, COIN)]
kit.export("art/models/inferno_b13/drifts.glb", nodes, baked=False)

# Loose coins: thick where a drift runs out, thin on its back and on the way.
dice = np.random.default_rng(6)
n = 240000
x, z = dice.uniform(-17.9, 17.9, n), dice.uniform(-4.8, 28.9, n)
high = shape.deep(x, z)
off = shape.way_off(x, z)
chance = np.where(high > .06, .035, np.where(high > .002, .26, .006 * np.exp(-np.maximum(-off, 0) * 1.2) + .012 * np.exp(-np.abs(off) * 2)))
shaft = (x > -7.05) & (x < 7.05) & (z > 7.95) & (z < 22.05)
wall = (z > .95) & (z < 1.75) & (x < 8) & (x > -18)
core = (np.abs(x) < 8.05) & (z < 1.3)
taken = (dice.random(n) < chance) & ~shaft & ~wall & ~core
x, z, high = x[taken], z[taken], high[taken]
sx, sz = shape.slope(x, z)
coins = {}
for i in range(len(x)):
    on = high[i] > .012
    lean = abs(dice.normal(0, 11 if on else 1.0)) + (dice.uniform(25, 70) if high[i] > .05 and dice.random() < .22 else 0)
    toward = dice.uniform(0, math.tau)
    r = .0175 * math.sin(math.radians(min(lean, 80)))
    up = Vector((-sx[i], 1, -sz[i])) if on else Vector((0, 1, 0))
    up = (up.normalized() + Vector((math.cos(toward), 0, math.sin(toward))) * math.tan(math.radians(min(lean, 72)))).normalized()
    y = high[i] + .004 + r * .55 if on else .0022 + r
    key = f"{math.floor(x[i] / 4)},{math.floor(z[i] / 4)}"
    metal = dice.choice([0, 1], p=[.93, .07])
    coins.setdefault(key, []).extend([round(x[i] * 1000), round(y * 1000), round(z[i] * 1000), round(up.x * 100), round(up.z * 100), round(dice.random() * 99) + 100 * int(metal)])
(ROOT / "data/finale/inferno_b13.json").write_text(json.dumps({"about": "Loose coins of B13 by patches of 4 m, six numbers each: x, y, z in mm, the way up in hundredths (x, z), and brightness, with 100 more for silver. tools/inferno/b13_drifts.py pours them.", "coins": coins}, separators=(",", ":")) + "\n")
print(sum(len(c) for c in coins.values()) // 6, "loose coins in", len(coins), "patches")
import b13_shape
