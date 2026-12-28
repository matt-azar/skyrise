#!/usr/bin/env python3
"""Builds B15 of the new Inferno, the hall of files, in art/models/inferno_b15/, and data/finale/inferno_b15.json.

  ~/.cache/skyrise-tools/blender/bin/python tools/inferno/b15_models.py [walls things]

drawers.glb  the drawers the player can open, made along with the walls
walls.glb    everything of bronze and iron, floor and ceiling, in the level's own coordinates, in one node for each part of the level
things.glb   tables with their lamps, the card catalog and a cart
The JSON says where fires burn, which drawers can be opened and what is solid.

The light of the fires is worked out here for every point and kept in its color: red is how much falls there, green
which fire most of it comes from, so that it flickers with that one, and blue how light the metal is. Whatever
stands between a point and a fire keeps its light away.
"""
import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from parts import *
import numba
import numpy as np

HIGH = 4.7
OUT = "art/models/inferno_b15/"
METAL, FLOOR = "inferno_b15_metal", "inferno_b15_floor"
STACKS = [4.4, 8.1, 11.8, 15.5, 19.2, 22.9] # The middle of each, in z.
STACK = (11.4, 16.0) # From and to, in x, on both sides.
THICK = 1.2
AISLES = [6.25, 9.95, 13.65, 17.35, 21.05]
FOOT, TOP = .26, 3.86 # Between them are the drawers.
KINDS = { # Heights of the rows and how many stand in each, from below.
    "small": [(.40, 3)] * 9, "doors": [(.60, 2)] * 6, "crypt": [(.90, 1)] * 4, "mixed": [(.90, 1)] + [(.45, 3)] * 6, "cards": [(.60, 2)] * 2 + [(.40, 3)] * 3 + [(.30, 4)] * 4}
LADDERS = ((-1, 0, True), (-1, 2, True), (1, 3, True)) # Side, stack, and whether on its south face. Also in tools/floors/inferno/b15.py.
dice = random.Random(1300)

parts, fires, drawers, solids = {}, [], [], []


class Side:
    """A stretch of wall to fill: x runs to the right as one looks at it, y up and z out toward the eye."""

    def __init__(self, area, at, yaw):
        self.area, self.at, self.yaw = area, at, math.radians(yaw)
        self.c, self.s = math.cos(self.yaw), math.sin(self.yaw)
        self.box = parts.setdefault(area, [])
        self.right = False # On which side its doors hang.

    def place(self, x, y, z):
        return (self.at[0] + x * self.c + z * self.s, y, self.at[1] - x * self.s + z * self.c)

    def put(self, x0, y0, z0, x1, y1, z1, tone, chamfer=0.0, swing=None, fine=9.0):
        """A box. `swing` is (hinge x, hinge z, degrees), `fine` how long its sides may be without a point between."""
        self.box.append((self, x0, y0, z0, x1, y1, z1, tone, chamfer, swing, fine))

    def fire(self, x, y, wide, high, deep, strong, z=.006):
        fires.append({"at": [round(v, 4) for v in self.place(x, y, z)], "yaw": round(math.degrees(self.yaw), 2), "size": [round(wide, 4), round(high, 4), deep], "strong": round(strong, 3), "seed": round(dice.random(), 3)})

    def solid(self, x0, y0, z0, x1, y1, z1, swing=None):
        m = ((x0 + x1) / 2, (z0 + z1) / 2)
        turn = 0
        if swing:
            hx, hz, turn = swing
            a = math.radians(turn)
            dx, dz = m[0] - hx, m[1] - hz
            m = (hx + dx * math.cos(a) + dz * math.sin(a), hz - dx * math.sin(a) + dz * math.cos(a))
        x, y, z = self.place(m[0], y0, m[1])
        solids.append({"at": [round(x, 3), round(y, 3), round(z, 3)], "size": [round(x1 - x0, 3), round(y1 - y0, 3), round(z1 - z0, 3)], "yaw": round(math.degrees(self.yaw) + turn, 1)})


def unit(side, x, y, w, h, state, kind, bare=False):
    """One drawer or door, its left lower corner at x, y. `state`: shut, fire, dark, out (pulled out, with fire behind), kept (for the player). `bare` leaves out what stands off the wall, where a ladder rolls."""
    g = .011
    tone = dice.uniform(.10, .30) if dice.random() < .8 else dice.uniform(.3, .46)
    x0, y0, x1, y1 = x + g, y + g, x + w - g, y + h - g
    large = h > .8
    if bare and state == "out":
        state = "fire"
    if state in ("shut", "out"):
        z = .34 if state == "out" else 0
        front(side, x0, y0, x1, y1, z, tone, large)
        if state == "out": # The box of the drawer, open above.
            side.put(x0 + .02, y0 + .02, .0, x0 + .032, y1 - .05, z, .14)
            side.put(x1 - .032, y0 + .02, .0, x1 - .02, y1 - .05, z, .14)
            side.put(x0 + .02, y0 + .02, .0, x1 - .02, y0 + .034, z, .10)
            side.fire(x + w / 2, y0, x1 - x0, y1 - y0, .7, .55)
    elif state in ("fire", "dark"):
        side.fire(x + w / 2, y0, x1 - x0, y1 - y0, 1.5 if large else .85, (1.0 if large else .6) * dice.uniform(.75, 1.15) if state == "fire" else 0.0)
        if bare: # Its door has gone.
            return
        turn = -dice.uniform(96, 158)
        thick = .06 if large else .035
        leaf = (x1, .055, -turn) if side.right else (x0, .055, turn)
        side.put(x0, y0, .055, x1, y1, .055 + thick, tone, .006, leaf, .3)
        side.put(x0 + .05, y0 + .05, .055 - .012, x1 - .05, y1 - .05, .056, tone * .8, .0, leaf, .3) # Its inner side has a panel too.
        for k in (.18, .74):
            hx = x1 - .022 if side.right else x0 - .008
            side.put(hx, y + h * k, .03, hx + .038, y + h * k + h * .09, .085, .7, .004)
        if large and y < 1.0:
            side.solid(x0, y0, .055, x1, y1, .12, leaf)
    else:
        side.fire(x + w / 2, y0, x1 - x0, y1 - y0, .7, .5)
        fires[-1]["hidden"] = True # Until it is pulled out, so it lights nothing.
        drawers.append({"at": [round(v, 4) for v in side.place(x + w / 2, y0, 0)], "yaw": round(math.degrees(side.yaw), 2), "size": [round(x1 - x0, 4), round(y1 - y0, 4)]})


def front(side, x0, y0, x1, y1, z, tone, large):
    w, h = x1 - x0, y1 - y0
    side.put(x0, y0, z, x1, y1, z + .048, tone, .009)
    m = (x0 + x1) / 2
    if large: # A crypt door: two steps, a plate and four bolts.
        side.put(x0 + .09, y0 + .09, z + .048, x1 - .09, y1 - .09, z + .066, tone * 1.15, .010)
        side.put(x0 + .16, y0 + .16, z + .066, x1 - .16, y1 - .16, z + .078, tone * .9, .006)
        side.put(m - .20, y0 + h * .60, z + .078, m + .20, y0 + h * .60 + .11, z + .090, .78, .006)
        for sx in (x0 + .045, x1 - .045):
            for sy in (y0 + .045, y1 - .045):
                side.put(sx - .022, sy - .022, z + .046, sx + .022, sy + .022, z + .070, .62, .008)
        side.put(m - .055, y0 + h * .30, z + .078, m + .055, y0 + h * .30 + .028, z + .118, .7, .008)
        side.put(m - .012, y0 + h * .30 - .10, z + .098, m + .012, y0 + h * .30, z + .112, .66, .003)
    else:
        side.put(x0 + .022, y0 + .022, z + .048, x1 - .022, y1 - .022, z + .056, tone * 1.12, .005)
        p = min(.062, w * .3)
        side.put(m - p, y0 + h * .62, z + .056, m + p, y0 + h * .62 + .038, z + .064, .82, .003)
        side.put(m - p * .8, y0 + h * .62 + .006, z + .064, m + p * .8, y0 + h * .62 + .032, z + .0655, .45)
        side.put(m - .036, y0 + h * .30, z + .056, m + .036, y0 + h * .30 + .026, z + .086, .74, .008)


def bay(side, x, w, kind, open_=.05, blaze=(), kept=(), bare=False):
    """One stretch of drawers between x and x + w. `blaze` lists units that must burn and `kept` those the player can open, as (row, column)."""
    y = FOOT
    for r, (h, n) in enumerate(KINDS[kind]):
        for c in range(n):
            state = "shut"
            luck = dice.random()
            if (r, c) in blaze:
                state = "fire"
            elif (r, c) in kept:
                state = "kept"
            elif luck < open_:
                state = "out" if h < .5 and dice.random() < .55 else "fire"
            elif luck < open_ + .022:
                state = "dark"
            unit(side, x + c * w / n, y, w / n, h, state, kind, bare)
        y += h


def shelf(side, wide, count, kinds, open_=.05, blaze={}, kept={}, tombs={}, bare=False):
    """A whole side of a stack or a wall: foot, bays between bronze fins, and a stepped cornice. `tombs` leaves a bay to a large opening."""
    w = wide / count
    # What shows between the fronts is dark, and closes the wall.
    side.put(0, 0, -.12, wide, .2, .055, .05, .01, fine=.6)
    side.put(0, .2, -.12, wide, FOOT, .075, .5, .012, fine=.6)
    side.put(0, FOOT, -.12, wide, TOP, 0, .03, fine=.6)
    for i in range(count):
        if i in tombs:
            continue
        bay(side, i * w + .035, w - .07, kinds[i % len(kinds)], open_, blaze.get(i, ()), kept.get(i, ()), bare)
    for i in range(count + 1): # Fins, with a stepped head.
        x = min(max(i * w, .035), wide - .035)
        side.put(x - .035, FOOT, 0, x + .035, TOP, .10, .26, .010, fine=.5)
        side.put(x - .009, FOOT + .1, .10, x + .009, TOP - .3, .112, .85, .002, fine=.5)
        for k, (o, h) in enumerate(((.05, .05), (.065, .05), (.08, .06))):
            side.put(x - o, TOP - .20 + k * .06, 0, x + o, TOP - .20 + k * .06 + h, .115 + k * .02, .8 - .1 * k, .004)
    side.put(0, TOP, -.12, wide, TOP + .08, .16, .62, .012, fine=.6)
    side.put(0, TOP + .08, -.12, wide, TOP + .24, .09, .16, fine=.6)
    n = round(wide / .13)
    for i in range(n):
        side.put((i + .22) * wide / n, TOP + .10, .09, (i + .78) * wide / n, TOP + .22, .125, .55, .008)
    side.put(0, TOP + .24, -.12, wide, TOP + .34, .20, .30, .012, fine=.6)
    side.put(0, TOP + .34, -.12, wide, TOP + .42, .27, .5, .012, fine=.6)


def tomb(side, x, wide, high, strong, turn, deep=2.6, leaves=1, room=1.2):
    """A large opening at the ground with fire in it, in a stepped frame. `x` is its middle and `room` the bay it stands in."""
    h = wide / 2
    side.fire(x, .10, wide, high - .10, deep, strong, .02)
    side.put(x - h - .02, 0, 0, x + h + .02, .10, .16, .20, .02, fine=.4)
    for k, (o, z, t) in enumerate(((.0, .17, .34), (.09, .13, .62), (.18, .10, .22))):
        wide_ = .09
        if h + o + wide_ > room / 2 + .02 and k:
            continue
        for s in (-1, 1):
            a, b_ = sorted((x + s * (h + o), x + s * (h + o + wide_)))
            side.put(a, 0, 0, b_, high + o + wide_, z, t, .012, fine=.4)
        side.put(x - h - o, high + o, 0, x + h + o, high + o + wide_, z, t, .012, fine=.4)
    top = high + .29
    # Above it a panel with bars that rise toward the middle.
    side.put(x - room / 2 + .04, top, 0, x + room / 2 - .04, TOP, .05, .12, .01, fine=.4)
    n = 11
    step, tall = (room - .24) / n, min(TOP - top - .26, .95)
    for i in range(n):
        m = abs(i - n // 2)
        a = x - room / 2 + .12 + step * i
        up = tall * (1 - m / (n / 2 + .8))
        side.put(a + step * .16, top + .03, .05, a + step * .84, top + .03 + up, .10 - .007 * m, .74 - .05 * m, .008)
        side.put(a + step * .16, top + .03 + up + .02, .05, a + step * .84, top + .03 + up + .045, .115 - .007 * m, .85, .004)
    thick = .13
    half = wide / leaves
    for k in range(leaves):
        s = 1 if k == 0 else -1
        hx = x - h * s
        a, b_ = sorted((hx, hx + s * half))
        leaf = (hx, .17, -turn * s)
        side.put(a, .12, .17, b_, high - .01, .17 + thick, .16, .02, leaf, .3)
        side.put(a + .08, .22, .17 - .02, b_ - .08, high - .12, .172, .12, 0, leaf, .3)
        side.put(a + .10, .24, .17 + thick, b_ - .10, high * .55, .17 + thick + .03, .20, .02, leaf, .3)
        side.put(a + .10, high * .55 + .06, .17 + thick, b_ - .10, high - .14, .17 + thick + .03, .20, .02, leaf, .3)
        for y in (.32, high * .5, high - .42):
            side.put(min(hx, hx + s * .12), y, .15, max(hx, hx + s * .12), y + .16, .17 + thick + .02, .5, .012, leaf)
        side.solid(a, 0, .17, b_, high, .17 + thick, leaf)


# --- The plan

def plan():
    for sign, name in ((-1, "west"), (1, "east")):
        order = (("small", "doors", "mixed", "cards"), ("doors", "small", "crypt", "small"), ("mixed", "small", "doors", "cards"))
        for i, z in enumerate(STACKS):
            area = f"{name}_{'a' if i < 2 else 'b' if i < 4 else 'c'}"
            long_ = STACK[1] - STACK[0]
            # From the shaft's side the south face of a western stack runs from left (far) to right.
            x_left = -STACK[1] if sign < 0 else STACK[0]
            far = 0 if sign < 0 else 3
            for south in (True, False):
                kinds = order[(i * 2 + south + (sign > 0)) % 3]
                side = Side(area, (x_left if south else x_left + long_, z + (THICK / 2 if south else -THICK / 2) * 1), 0 if south else 180)
                side.right = south == (sign > 0) # Doors swing away from the gallery, so that one sees into them from there.
                aisle = i if south else i - 1
                deep_end = far if south else 3 - far
                blaze = {}
                if 0 <= aisle < 5: # Deep in each aisle something burns.
                    second = (deep_end + (1 if deep_end == 0 else -1)) if (aisle + south) % 2 == 0 else None
                    rows = KINDS[kinds[deep_end]]
                    blaze[deep_end] = {(1, 0), (len(rows) - 2, rows[-2][1] - 1)} if south == (aisle % 2 == 0) else {(2, 0)}
                    if second is not None:
                        blaze[second] = {(2, 0)}
                near_end = 3 - deep_end
                kept = {}
                if (aisle, south, sign) in ((1, True, -1), (3, False, -1), (0, True, 1), (2, False, 1)):
                    some = [k for k in range(4) if kinds[k] == "small"]
                    kept[min(some, key=lambda k: abs(k - near_end))] = {(1, 1)} # Low enough to look into.
                bare = (sign, i, south) in LADDERS
                if bare:
                    kinds = ("small", "mixed", "small", "small")
                    blaze = {k: {(2 + k, 1)} for k in blaze}
                    kept = {1 if sign > 0 else 2: {(2 if sign > 0 else 4, 1)}} # Within reach from the ladder.
                shelf(side, long_, 4, kinds, .055, blaze, kept, bare=bare)
            # The two ends: one large door each toward the shaft and the wall.
            for out in (1, -1):
                x = -STACK[0] if (sign < 0) == (out > 0) and sign < 0 else -STACK[1] if sign < 0 else STACK[0] if out < 0 else STACK[1]
                toward = 90 if out > 0 else -90
                side = Side(area, (x, z + (THICK / 2 if out > 0 else -THICK / 2)), toward)
                shelf(side, THICK, 1, ("crypt",) if (i + (sign > 0)) % 2 else ("doors",), .0, {0: {(1, 0)}} if (i * 5 + (sign > 0) * 2) % 6 == 1 and out * sign < 0 else {})
            solids.append({"at": [sign * (STACK[0] + STACK[1]) / 2, 0, z], "size": [long_ + .1, 4.3, THICK + .1], "yaw": 0})
            # A lid over each, so that nobody sees into it from above.
            top = Side(area, (-STACK[1] if sign < 0 else STACK[0], z), 0)
            top.put(-.2, TOP + .40, -THICK / 2 - .2, long_ + .2, TOP + .415, THICK / 2 + .2, .08, fine=.6)
    d = .55 # How deep the cabinets on the outer walls are.
    # West and east walls, with large openings at the ends of some aisles.
    n = 28
    step = 34.0 / n
    for sign, name, ends in ((-1, "west_wall", (9.95, 17.35)), (1, "east_wall", (6.25, 13.65, 21.05))):
        for half in (0, 1): # North and south halves, which are not seen together.
            z0, z1 = (-5, 12.0) if half == 0 else (12.0, 29)
            count = 14
            side = Side(f"{name}_{'ns'[half]}", (sign * (18 - d), z1 if sign < 0 else z0), 90 if sign < 0 else -90)
            w = 17 / count
            tombs, blaze, spots = {}, {}, []
            for e in ends:
                if z0 < e < z1:
                    along = z1 - e if sign < 0 else e - z0
                    k = int(along / w)
                    tombs[k] = True
                    spots.append((k + .5) * w)
            for k in range(count):
                if k not in tombs and dice.random() < .20:
                    blaze[k] = {(dice.choice((0, 1, 2, 3)), 0)}
            shelf(side, 17, count, ("doors", "small", "crypt", "cards", "mixed", "small"), .02, blaze, {}, tombs)
            for x in spots:
                tomb(side, x, .92, 2.05, 1.0, dice.uniform(100, 125), room=w)
    # The south wall: four great openings, and drawers between them.
    side = Side("south", (18, 29 - d), 180)
    count, wide = 22, 36.0
    w = wide / count
    large = {5: True, 9: True, 12: True, 16: True}
    shelf(side, wide, count, ("small", "crypt", "doors", "mixed", "cards"), .03, {2: {(1, 0)}, 7: {(4, 1)}, 14: {(3, 0)}, 19: {(2, 0)}}, {10: {(1, 1)}, 15: {(1, 0)}}, large)
    for k in large:
        tomb(side, (k + .5) * w, 1.22, 2.65, 1.5, {5: 128, 9: 112, 12: 140, 16: 104}[k], 3.2, room=w)
    # Beside the elevator.
    for a, b_ in ((-8, -1.35), (1.35, 8)):
        side = Side("front", (a, 1.4 + .30), 0)
        shelf(side, b_ - a, 5, ("doors", "small", "mixed", "small", "doors"), .03, {1: {(2, 0)}} if a < 0 else {3: {(1, 1)}, 4: {(4, 0)}}, {3: {(1, 1)}} if a < 0 else {})
    over = Side("front", (-1.35, 1.4), 0)
    over.put(0, 2.72, 0, 2.7, TOP + .42, .14, .16, .02, fine=.4)
    over.put(0, 2.66, 0, 2.7, 2.74, .30, .6, .012, fine=.4)
    over.put(0, TOP + .30, 0, 2.7, TOP + .42, .5, .4, .012, fine=.4)
    for k in range(17):
        a = math.pi * (k + .5) / 17
        for j in range(4):
            r, u = .30 + .19 * j, .022 + .014 * j
            over.put(1.35 + 1.1 * math.cos(a) * r - u, 2.86 + math.sin(a) * r - .085, .14, 1.35 + 1.1 * math.cos(a) * r + u, 2.86 + math.sin(a) * r + .085, .17, .8, .006)
    # The two rooms beside it are lined with crypt doors around one great opening.
    for sign, name in ((-1, "west_room"), (1, "east_room")):
        side = Side(name, (-18 + d if sign < 0 else 8.1, -4.9 + .40), 0)
        wide = 10 - d - .1
        count = 7
        w = wide / count
        shelf(side, wide, count, ("crypt", "crypt", "doors"), .0, {1: {(1, 0)}, 5: {(2, 0)}} if sign < 0 else {0: {(2, 0)}, 5: {(0, 0)}}, {}, {3: True})
        tomb(side, 3.5 * w, 1.0, 2.5, 1.5, 118 if sign < 0 else 135, 3.0, room=w)
        side = Side(name, (-8.1 - .40, -4.5 + .0) if sign < 0 else (8.1 + .40, 1.3), -90 if sign < 0 else 90)
        shelf(side, 5.8, 5, ("crypt", "doors", "crypt"), .0, {2: {(1, 0)}, 3: {(3, 0)}})
        solids.append({"at": [sign * 8.3, 0, -1.6], "size": [.5, 4.3, 5.9], "yaw": 0})
        solids.append({"at": [sign * 13, 0, -4.7], "size": [10, 4.3, .5], "yaw": 0})
    solids.extend([{"at": [sign * (18 - d / 2), 0, 12], "size": [d + .05, 4.3, 34], "yaw": 0} for sign in (-1, 1)] + [{"at": [0, 0, 29 - d / 2], "size": [36, 4.3, d + .05], "yaw": 0}] + [{"at": [sign * 4.7, 0, 1.52], "size": [6.7, 4.3, .4], "yaw": 0} for sign in (-1, 1)])


# --- Meshes and light

CORNERS = np.array([(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0), (0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)])
SIDES = ((4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (1, 0, 3, 2)) # The last is the back.


def boxes_to_mesh(boxes):
    dots, normals, tris, uvs, tones = [], [], [], [], []
    count = 0
    for side, x0, y0, z0, x1, y1, z1, tone, c, swing, fine in boxes:
        corner = np.array([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0 + c, y0 + c, z1), (x1 - c, y0 + c, z1), (x1 - c, y1 - c, z1), (x0 + c, y1 - c, z1)])
        if swing:
            hx, hz, turn = swing
            a = math.radians(turn)
            dx, dz = corner[:, 0] - hx, corner[:, 2] - hz
            corner[:, 0], corner[:, 2] = hx + dx * math.cos(a) + dz * math.sin(a), hz - dx * math.sin(a) + dz * math.cos(a)
        world = np.stack([side.at[0] + corner[:, 0] * side.c + corner[:, 2] * side.s, corner[:, 1], side.at[1] - corner[:, 0] * side.s + corner[:, 2] * side.c], -1)
        for f in SIDES if swing or z0 > .2 else SIDES[:5]: # A back is only seen on what swings or stands out.
            q = world[list(f)]
            n = np.cross(q[1] - q[0], q[3] - q[0])
            size = np.linalg.norm(n)
            if size < 1e-9:
                continue
            n /= size
            la, lb = np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[3] - q[0])
            na, nb = max(1, math.ceil(la / fine)), max(1, math.ceil(lb / fine))
            if min(la, lb) < .02 and max(la, lb) < .3 and max(na, nb) > 1:
                na = nb = 1
            s, t = np.meshgrid(np.linspace(0, 1, na + 1), np.linspace(0, 1, nb + 1), indexing="ij")
            s, t = s.ravel()[:, None], t.ravel()[:, None]
            p = (q[0] * (1 - s) + q[1] * s) * (1 - t) + (q[3] * (1 - s) + q[2] * s) * t
            i, k = np.meshgrid(np.arange(na), np.arange(nb), indexing="ij")
            a = (count + i * (nb + 1) + k).ravel()
            tris.append(np.stack([np.stack([a, a + nb + 1, a + nb + 2], -1), np.stack([a, a + nb + 2, a + 1], -1)], 1).reshape(-1, 3))
            dots.append(p)
            normals.append(np.repeat(n[None], len(p), 0))
            m = int(np.argmax(np.abs(n)))
            uvs.append(p[:, [2, 1]] if m == 0 else p[:, [0, 2]] if m == 1 else p[:, [0, 1]])
            tones.append(np.full(len(p), tone))
            count += len(p)
    return [np.concatenate(v) for v in (dots, normals, tris, uvs, tones)]


@numba.njit(parallel=True, fastmath=True)
def light(dots, normals, lamps, rects):
    """How much of the fires reaches each point and from which most comes. Lamps: place, way out, how strong, how large."""
    n = len(dots)
    much, who = np.zeros(n), np.zeros(n)
    for i in numba.prange(n):
        best = 0.0
        px, py, pz = dots[i, 0] + normals[i, 0] * .02, dots[i, 1] + normals[i, 1] * .02, dots[i, 2] + normals[i, 2] * .02
        for k in range(len(lamps)):
            lx, ly, lz = lamps[k, 0], lamps[k, 1], lamps[k, 2]
            dx, dy, dz = lx - px, ly - py, lz - pz
            far = dx * dx + dy * dy + dz * dz
            if far > 260.0:
                continue
            d = math.sqrt(far) + 1e-6
            face = (dx * normals[i, 0] + dy * normals[i, 1] + dz * normals[i, 2]) / d
            out = -(dx * lamps[k, 3] + dz * lamps[k, 5]) / d # How far before the opening the point is.
            face = (face + .18) / 1.18
            out = (out + .10) / 1.10
            if face <= 0 or out <= 0:
                continue
            gain = lamps[k, 6] * face * out / (far + lamps[k, 7]) * (1.0 - far / 260.0) ** 2
            if gain < .0006:
                continue
            hidden = False
            for r in range(len(rects)):
                t0, t1 = 0.02, 0.98
                for a, b, lo, hi in ((px, dx, rects[r, 0], rects[r, 2]), (pz, dz, rects[r, 1], rects[r, 3])):
                    if abs(b) < 1e-9:
                        if a < lo or a > hi:
                            t0 = 2.0
                        continue
                    u, v = (lo - a) / b, (hi - a) / b
                    if u > v:
                        u, v = v, u
                    t0, t1 = max(t0, u), min(t1, v)
                if t0 < t1:
                    hidden = True
                    break
            if hidden:
                continue
            much[i] += gain
            if gain > best:
                best = gain
                who[i] = lamps[k, 8]
    return much, who


def plate(x0, z0, x1, z1, y, up, fine):
    nx, nz = max(1, math.ceil((x1 - x0) / fine)), max(1, math.ceil((z1 - z0) / fine))
    x, z = np.meshgrid(np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1), indexing="ij")
    p = np.stack([x.ravel(), np.full(x.size, y), z.ravel()], -1)
    i, k = np.meshgrid(np.arange(nx), np.arange(nz), indexing="ij")
    a = (i * (nz + 1) + k).ravel()
    ways = ((a, a + 1, a + nz + 2), (a, a + nz + 2, a + nz + 1)) if up else ((a, a + nz + 2, a + 1), (a, a + nz + 1, a + nz + 2))
    return p, np.repeat(np.array([[0, 1.0 if up else -1.0, 0]]), len(p), 0), np.stack([np.stack(w, -1) for w in ways], 1).reshape(-1, 3), p[:, [0, 2]], np.full(len(p), .1)


GROUNDS = {"west": (-17.9, 1.3, -7, 28.9), "east": (7, 1.3, 17.9, 28.9), "north": (-7, 1.3, 7, 8), "south": (-7, 22, 7, 28.9), "west_room": (-17.9, -4.9, -8.1, 1.3), "east_room": (8.1, -4.9, 17.9, 1.3)}


def ceiling():
    """Deep beams of riveted iron both ways, and a plain field between them."""
    for name, (x0, z0, x1, z1) in GROUNDS.items():
        side = Side("ceiling_" + name, (0, 0), 0)
        nx, nz = max(2, round((x1 - x0) / 2.75)), max(2, round((z1 - z0) / 3.45))
        w, d = (x1 - x0) / nx, (z1 - z0) / nz
        top = HIGH - .004
        for i in range(nx + 1):
            x = min(max(x0 + i * w, x0 + .13), x1 - .13)
            side.put(x - .13, top - .28, z0, x + .13, top, z1, .14, fine=.5)
            side.put(x - .19, top - .31, z0, x + .19, top - .28, z1, .30, fine=.5)
        for k in range(nz + 1):
            z = min(max(z0 + k * d, z0 + .13), z1 - .13)
            for i in range(nx):
                a, b_ = x0 + i * w + (.26 if i == 0 else .13), x0 + (i + 1) * w - (.26 if i == nx - 1 else .13)
                side.put(a, top - .24, z - .11, b_, top, z + .11, .13, fine=.5)
                side.put(a, top - .27, z - .16, b_, top - .24, z + .16, .26, fine=.5)
        for i in range(nx): # A bronze rose in each field.
            for k in range(nz):
                cx, cz = x0 + (i + .5) * w, z0 + (k + .5) * d
                side.put(cx - .30, top - .05, cz - .30, cx + .30, top, cz + .30, .22, fine=.4)
                side.put(cx - .20, top - .10, cz - .20, cx + .20, top - .05, cz + .20, .45, fine=.4)
                side.put(cx - .09, top - .15, cz - .09, cx + .09, top - .10, cz + .09, .6, fine=.4)


def walls():
    kit.start()
    plan()
    ceiling()
    lamps = []
    for k, fire in enumerate(fires):
        if fire["strong"] <= 0 or fire.get("hidden"):
            continue
        w, h, _ = fire["size"]
        a = math.radians(fire["yaw"])
        x, y, z = fire["at"]
        n = (math.sin(a), 0, math.cos(a))
        # A tall fire is more than one lamp, or the ground before it would be too bright.
        rows = 3 if h > 1.5 else 1
        for r in range(rows):
            lamps.append((x + n[0] * .10, y + h * ((r + .5) / rows) * (.8 if rows > 1 else 1), z + n[2] * .10, *n, fire["strong"] * w * h * 1.55 / rows, .10 + w * h * .22, fire["seed"]))
    lamps = np.array(lamps)
    half = THICK / 2 - .03
    rects = np.array([(sign * 13.7 - 2.27, z - half, sign * 13.7 + 2.27, z + half) for sign in (-1, 1) for z in STACKS] + [(-7.95, -5, 7.95, 1.38)])
    nodes = {}
    for area, boxes in parts.items():
        dots, normals, tris, uvs, tones = boxes_to_mesh(boxes)
        if area.startswith("ceiling"): # Their backs lie on the ceiling. They are seen from below.
            extra = plate(*GROUNDS[area[8:]], HIGH - .006, False, .6)
            tris = np.concatenate([tris, extra[2] + len(dots)])
            dots, normals, uvs, tones = (np.concatenate(v) for v in ((dots, extra[0]), (normals, extra[1]), (uvs, extra[3]), (tones, extra[4] * .8)))
        much, who = light(dots, normals, lamps, rects)
        # The foot of a front lies in the shade of the one below it.
        nodes[area] = [fast(dots, tris, METAL, uvs, np.stack([np.sqrt(np.clip(much / 6, 0, 1)), who, np.clip(tones, 0, 1)], -1))]
    for name, rect in GROUNDS.items():
        dots, normals, tris, uvs, tones = plate(*rect, .003, True, .30)
        much, who = light(dots, normals, lamps, rects)
        nodes["floor_" + name] = [fast(dots, tris, FLOOR, uvs, np.stack([np.sqrt(np.clip(much / 6, 0, 1)), who, tones], -1))]
    kit.export(OUT + "walls.glb", nodes, baked=False)
    # The drawers that open, each in the light of its own place.
    kit.start()
    nodes = {}
    for i, one in enumerate(drawers):
        w, h = one["size"]
        side = Side("drawer", (0, 0), 0)
        side.box = []
        front(side, -w / 2, 0, w / 2, h, 0, .24 + .05 * (i % 3), False)
        low = h * .5 # Its bottom lies high, so that one sees what is in it.
        side.put(-w / 2 + .012, low, -.38, w / 2 - .012, low + .012, 0, .5, fine=.2)
        for a in (-w / 2 + .012, w / 2 - .024):
            side.put(a, .014, -.38, a + .012, low + .07, 0, .4, fine=.2)
        side.put(-w / 2 + .012, .014, -.38, w / 2 - .012, low + .07, -.368, .4, fine=.2)
        side.put(-w / 2 + .012, .014, -.006, w / 2 - .012, h - .02, 0, .4, fine=.2)
        whole = [(sd, x0, y0, z0, x1, y1, z1, tone, c, sw or (0, 0, 0), fine) for sd, x0, y0, z0, x1, y1, z1, tone, c, sw, fine in side.box] # With their backs.
        dots, normals, tris, uvs, tones = boxes_to_mesh(whole)
        a = math.radians(one["yaw"])
        turned = lambda v: np.stack([v[:, 0] * math.cos(a) + v[:, 2] * math.sin(a), v[:, 1], -v[:, 0] * math.sin(a) + v[:, 2] * math.cos(a)], -1)
        much, who = light(turned(dots) + np.array(one["at"]), turned(normals), lamps, rects)
        inside = (dots[:, 2] < -.001)
        much = np.where(inside, .10 + .25 * np.clip(-dots[:, 2] / .38, 0, 1), much) # What burns behind it shines into it.
        nodes[f"drawer_{i}"] = [fast(dots, tris, METAL, uvs, np.stack([np.sqrt(np.clip(much / 6, 0, 1)), who, np.clip(tones, 0, 1)], -1))]
    kit.export(OUT + "drawers.glb", nodes, baked=False)
    print(len(fires), "openings,", sum(f["strong"] > 0 for f in fires), "with fire,", len(drawers), "drawers to open,", len(solids), "solid")
    around = lambda x, z: 0
    (ROOT / "data/finale/inferno_b15.json").write_text(json.dumps({"about": "Where fires burn on B15, which drawers can be opened and what is solid. tools/inferno/b15_models.py writes it.", "fires": fires, "drawers": drawers, "solids": solids}, separators=(",", ":")) + "\n")


def things():
    """Furniture, in ordinary materials: the lamps of the level light it."""
    kit.start()
    box, lathe, tube, cut_out = kit.box, kit.lathe, kit.tube, kit.cut_out
    OAK, IRON, BRONZE, BRASS, LEATHER = "inferno_walnut_dark", "inferno_iron", "vault_bronze", "inferno_b13_brass", "#2a1210 r0.5 m0"
    nodes = {}
    # A reading table for eight, 3.6 x 1.3, with a bronze rail of lamps down its middle.
    parts_ = [cut_out(kit.rounded(3.6, 1.3, .05), .05, OAK, (0, .765, 0), (90, 0, 0), r=.01), box((3.4, .10, 1.1), (0, .64, 0), OAK, .01)]
    for x in (-1.55, 0, 1.55):
        parts_ += [box((.14, .56, .80), (x, .08, 0), OAK, .015), box((.22, .08, 1.0), (x, 0, 0), OAK, .02), soup([(x - .075, .14, .40, x + .075, .60, .412, .008), (x - .075, .14, -.412, x + .075, .60, -.40)], BRONZE)]
    parts_.append(box((3.0, .10, .10), (0, .20, 0), OAK, .012))
    for x in (-1.35, -.45, .45, 1.35):
        for z in (-.36, .36): # Leather let into the top.
            parts_.append(box((.62, .006, .42), (x, .787, z), LEATHER, .002))
    for x in (-1.0, 0.0, 1.0):
        parts_ += [box((.20, .03, .14), (x, .79, 0), BRONZE, .008), tube([(x, .82, 0), (x, 1.14, 0)], .012, BRONZE), move(cut_out([(-.09, 0), (.09, 0), (.055, .085), (-.055, .085)], .42, BRONZE, r=.008), (x, 1.10, 0), 90)[0]]
    nodes["table"] = parts_
    # The card catalog: two sides of small drawers under a sloping top.
    parts_ = [box((2.4, .12, .92), (0, 0, 0), IRON, .01), box((2.3, .98, .80), (0, .12, 0), OAK, .008), box((2.44, .05, .96), (0, 1.10, 0), OAK, .012)]
    fronts, plates, pulls = [], [], []
    for s in (1, -1):
        for i in range(12):
            for k in range(6):
                if (s, i, k) in ((1, 7, 3), (1, 2, 4), (-1, 4, 2)): # Standing open.
                    x, y = -1.14 + .19 * i, .15 + .155 * k
                    a, c_ = sorted((s * .40, s * .68))
                    fronts.append((x + .006, y + .006, s * .68 - .012, x + .184, y + .149, s * .68 + .012))
                    fronts.append((x + .02, y + .012, a, x + .17, y + .022, c_))
                    fronts += [(x + .016, y + .012, a, x + .022, y + .10, c_), (x + .168, y + .012, a, x + .174, y + .10, c_)]
                    plates.append((x + .03, y + .022, a + .02, x + .16, y + .115, c_ - .06))
                    continue
                x, y = -1.14 + .19 * i, .15 + .155 * k
                z = s * .40
                fronts.append((x + .006, y + .006, min(z, z + s * .018), x + .184, y + .149, max(z, z + s * .018)))
                plates.append((x + .045, y + .085, min(z + s * .018, z + s * .022), x + .145, y + .122, max(z + s * .018, z + s * .022)))
                pulls.append((x + .078, y + .038, min(z + s * .018, z + s * .042), x + .112, y + .056, max(z + s * .018, z + s * .042)))
    parts_ += [soup(fronts, OAK), soup(plates, "#b3a27c r0.8 m0"), soup(pulls, BRASS)]
    parts_ += [move(box((2.3, .03, .40), (0, 0, 0), OAK, .006), (0, 1.17, s * .21), turn=(s * 16, 0, 0))[0] for s in (1, -1)]
    nodes["catalog"] = parts_
    # A long bier of iron trays on wheels, for what is brought to the wall.
    parts_ = [box((2.1, .05, .78), (0, .82, 0), IRON, .012), box((2.0, .04, .70), (0, .30, 0), IRON, .01), soup([(-1.05, .87, -.39, 1.05, .93, -.37), (-1.05, .87, .37, 1.05, .93, .39)], BRONZE)]
    for x in (-.92, .92):
        for z in (-.31, .31):
            parts_ += [tube([(x, .14, z), (x, .82, z)], .022, IRON), move(lathe([(0, -.02), (.09, -.02), (.10, -.012), (.10, .012), (.09, .02), (0, .02)], IRON, sides=20), (x, .10, z), turn=(90, 0, 0))[0]]
    parts_ += [tube([(1.02, .84, -.30), (1.20, .98, -.30), (1.20, .98, .30), (1.02, .84, .30)], .016, BRONZE, smooth=5)]
    nodes["bier"] = parts_
    kit.export(OUT + "things.glb", nodes, baked=False)


asked = [a for a in sys.argv[1:] if not a.startswith("-")] or ["walls", "things"]
for name in asked:
    {"walls": walls, "things": things}[name]()
