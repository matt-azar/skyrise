#!/usr/bin/env python3
"""Models the machines and instruments of the secret lab's physics rooms into art/models/lab_physics/.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/physics_models.py [NAME ...] [--look DIR]

A NAME may end with *. Dials, lamps, levers and everything else that moves is put on by the scripts in
game/props/secret_lab/physics_*.gd, so the places of panels and openings here follow theirs.
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from machine_parts import *
import machine_parts

physics = model("lab_physics")
SLOPE = -62  # The desks' panels lean back this far, about y 0.88, z -0.02.


# --- The desks at the windows

def desk(w, fittings):
    q = block(w - .05, .08, .31, 0, 0, -.095, BLACK)
    q += block(w - .05, .66, .37, 0, .078, -.0855, SAND, .006)
    n = round(w / .55)
    each = (w - .1) / n
    for i in range(n):
        x = each * (i + .5) - (w - .1) / 2
        side = 1 if i % 2 else -1
        q += door(each - .022, .6, x, .108, .1, SAND) + louvers(each - .2, 6, x, .15, .115, SAND)
        q += latch(x - side * (each / 2 - .05), .5, .115) + hinges(x + side * (each / 2 - .012), (.2, .62), .108)
        q += plate(.09, .028, .003, x, .61, .115, ALUMINUM, 0)
    q.append(ease(profile([(-.272, .738), (.105, .738), (.133, .752), (.137, .778), (.112, .797), (-.1625, .942), (-.185, .95), (-.272, .95)], w - .046, SAND, closed=True), .004))
    for side in (-1, 1):  # The ends come down to the floor in one piece.
        x = side * (w / 2 - .012)
        q.append(ease(profile([(-.272, .0), (.112, .0), (.122, .012), (.122, .71), (.152, .742), (.157, .788), (.132, .815), (-.15, .964), (-.185, .974), (-.272, .974)], .024, DUN, (x, 0, 0), closed=True), .005))
        q += spun([(0, 0), (.016, 0), (.016, .012), (0, .012)], STEEL, side * (w / 2 - .075), .775, .135, "z", 10)
        q += rod((side * (w / 2 - .075), .775, .13), (side * (w / 2 - .075), .775, .172), .007, CHROME)
    q += rod((-w / 2 + .05, .775, .172), (w / 2 - .05, .775, .172), .0115, CHROME, 10)
    top = plate(w - .1, .266, .012, 0, -.133, -.012, IVORY, .003)
    top += plate(w - .06, .012, .009, 0, -.149, -.012, ALUMINUM) + plate(w - .06, .012, .009, 0, .137, -.012, ALUMINUM)
    top += corner_screws(w - .1, .266, 0, -.133, 0) + screws([(x, y) for x in (-w * .17, w * .17) for y in (-.12, .12)], 0)
    return q + place(top + fittings(), (0, .88, -.02), (SLOPE, 0, 0))


def key_switch(x, y):
    return spun([(.019, 0), (.019, .005), (.013, .009), (0, .009)], ALUMINUM, x, y, 0, "z", 16) + block(.003, .014, .02, x, y - .007, .016, BRASS, 0)


@physics
@baked
def spin_desk():
    def fittings():
        q = plate(.72, .232, .004, -.425, -.108, 0, STONE, .002) + corner_screws(.72, .232, -.425, -.108, .004)
        q += [cut_out(rounded(.66, .203, .012, steps=3), .03, BLACK, (.6, 0, .015), r=.004, holes=[rounded(.6, .175, .004, steps=2)])]
        q += plate(.61, .182, .003, .6, -.091, 0, SHADOW, 0)
        q += spun([(0, 0), (.011, 0), (.011, .56), (0, .56)], PAPER, .34, .082, .016, "x", 10)
        # The lever's housing, with a slot
        q += block(.075, .12, .055, .1, -.128, .012, STONE, .008) + block(.012, .1, .002, .1, -.118, .04, SHADOW, 0)
        for side in (-1, 1):
            q += [ease(solid([(.1 + side * .02 + t, y, .038 + z) for t in (-.003, .003) for y, z in ((-.118, 0), (-.028, 0), (-.04, .03), (-.073, .044), (-.106, .03))],
                             [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)], ALUMINUM, smooth=20), .001)]
        q += knob(-.9, .04, 0, .02) + knob(-.96, -.04, 0, .02) + key_switch(-.9, -.075) + knob(.97, .05, 0, .019) + key_switch(1.02, -.02) + knob(.97, -.075, 0, .019)
        return q
    return desk(2.3, fittings)


@physics
@baked
def cell_desk():
    def fittings():
        q = plate(.7, .24, .004, -.03, -.12, 0, STONE, .002) + corner_screws(.7, .24, -.03, -.12, .004)
        q += [cut_out(rounded(.6, .21, .012, steps=3), .012, ALUMINUM, (.672, .003, .006), r=.002, holes=[rounded(.576, .186, .006, steps=2)])] + block(.002, .17, .002, .664, -.082, .001, SHADOW, 0)
        q += spun([(.034, 0), (.034, .012), (.029, .015), (.029, .004), (0, .004)], ALUMINUM, -.46, 0, 0, "z", 20)
        for i in range(2):
            q += meter(-.69 - .15 * i, -.005, 0, .12, .09, .1 + .2 * i) + knob(-.69 - .15 * i, -.075, 0, .02)
        q += key_switch(-.97, .03) + knob(1.01, .05, 0, .017) + knob(1.01, -.05, 0, .017)
        return q
    return desk(2.2, fittings)


# --- Racks

@physics
@baked
def rack():
    q = block(.46, .06, .42, 0, .012, -.01, BLACK) + block(.52, 1.9, .488, 0, .065, -.008, SAND, .014, steps=2)
    q += [t for x in (-.21, .21) for z in (-.2, .19) for t in foot(x, z)]
    q += plate(.484, 1.84, .006, 0, .095, .236, SHADOW, 0)
    for x in (-.249, .249):
        q += block(.016, 1.86, .02, x, .085, .25, STEEL, .002)
    for y, h, finish in ((.1, .505, STONE), (.612, .352, IVORY), (.971, .332, STONE), (1.31, .29, IVORY), (1.607, .3, STONE)):
        q += plate(.476, h - .006, .02, 0, y, .2415, finish, .003) + screws([(x, y + v) for x in (-.226, .226) for v in (.022, h - .028)], .2615)
        if h > .3:
            q += [t for x in (-.196, .196) for t in pull(x, y + h / 2, .2615, .13, True)]
    q += slots(.33, 17, 0, .16, .2615, .0215, .009) + bezel(.33, .37, 0, .34, .2612, STEEL, .012, .006, .006)
    for i, x in enumerate((-.1, .1)):
        q += meter(x, .84, .2615, .13, .1, (.62, .35)[i])
    for x in (-.12, 0, .12):
        q += knob(x, .72, .2615, .022) + plate(.034, .01, .001, x, .757, .2615, SHADOW, 0)
    q += [t for x in (-.12, -.06, 0, .06, .12) for t in spun([(.009, 0), (.009, .008), (.006, .012), (.006, .018), (0, .018)], (RED, BLACK)[int(abs(x * 100)) % 4 == 0], x, .655, .2615, "z", 10)]
    q += plate(.36, .03, .003, 0, 1.248, .2615, IVORY, 0)
    for x in (-.13, 0, .13):
        q += spun([(.016, 0), (.016, .003), (.009, .005), (.009, 0)], CHROME, x, 1.2, .2612, "z", 12)
    q += [t for i in range(6) for t in spun([(.012, 0), (.012, .012), (.009, .015), (0, .015)], BAKELITE, -.125 + .05 * i, 1.045, .2615, "z", 10)] + slots(.3, 2, 0, 1.0, .2615, .012, .004)
    q += bezel(.35, .22, 0, 1.455, .2612, BLACK, .012, .008, .01) + plate(.35, .22, .001, 0, 1.345, .2614, BLACK, 0)
    for side in (-1, 1):  # Vents in the sides, a ridge round the top, eyes to lift it by
        q += place(louvers(.3, 9, 0, .3, 0, SAND) + louvers(.3, 9, 0, 1.55, 0, SAND), (side * .2602, 0, -.01), (0, 90 * side, 0))
        q += [tube([(side * .2, 1.968 + .022 + .018 * math.sin(a), .018 * math.cos(a)) for a in [math.tau * k / 10 for k in range(11)]], .005, STEEL, sides=6)] + spun([(.014, 0), (.01, .006), (0, .006)], STEEL, side * .2, 1.964, 0, "y", 8)
    q += spun([(.03, 0), (.03, .012), (.024, .02), (.02, .05), (0, .05)], ALUMINUM, .06, 1.96, -.17, "y", 14) + rod((.06, 2.0, -.17), (.06, 3.5, -.17), .0165, STEEL, 10)
    return q


# --- The rooms' own furniture

def brick(x, y, z, turn=0, dice=random, end=False):
    """A lead brick, 0.2 by 0.1 by 0.1, scuffed and never quite square."""
    shade_ = dice.uniform(.86, 1.08)
    tone = "#%02x%02x%02x r0.6 m0.3" % tuple(round(min(255, c * shade_)) for c in (0x7c, 0x7f, 0x84))
    return block(.198, .099, .099, x + dice.uniform(-.0015, .0015), y, z + dice.uniform(-.002, .002), tone, .005, (0, turn + dice.uniform(-.7, .7), 0))


@physics
def castle():
    """A lead cave on a welded table: walls of bricks, a window of lead glass and tongs that reach through."""
    dice = random.Random(9)
    q = block(1.19, .03, .54, 0, .845, 0, STEEL, .005)
    for x in (-.55, .55):
        for z in (-.225, .225):
            q += block(.055, .845, .008, x, 0, z * 1.02, STONE, .002) + block(.008, .845, .055, x + (.0235 if x > 0 else -.0235), 0, z - (.022 if z > 0 else -.022), STONE, .002)
            q += block(.11, .01, .11, x, 0, z, STONE, .002)
    for y in (.775, .17):
        q += [t for z in (-.24, .24) for t in block(1.08, .06, .01, 0, y, z, STONE, .002)] + [t for x in (-.56, .56) for t in block(.01, .06, .46, x, y, 0, STONE, .002)]
    q += block(1.09, .012, .47, 0, .23, 0, STEEL, .002)
    def course(runs, at, turn):  # Each run is a brick's middle and its share of a whole one
        for along, part in runs:
            x, y, z = at(along)
            made = brick(0, 0, 0, 0, dice)
            made[0].matrix_world = made[0].matrix_world @ Matrix.Diagonal((part, 1, 1, 1))
            q.extend(place(made, (x, y, z), (0, turn, 0)))
    whole, broken = [(-.3, 1), (-.1, 1), (.1, 1), (.3, 1)], [(-.35, .5), (-.2, 1), (0, 1), (.2, 1), (.35, .5)]
    for row in range(4):  # The front, back and sides, breaking joint
        y = .876 + .1 * row
        front = {1: [(-.35, .5), (-.2, 1), (.2, 1), (.35, .5)], 2: [(-.3, 1), (-.15, .5), (.15, .5), (.3, 1)]}.get(row, whole if row == 0 else broken)
        course(front, lambda x: (x, y, .13), 0)
        if row > 1:
            course(broken if row % 2 else whole, lambda x: (x, y, -.17), 0)
        for side in (-.45, .45):
            course([(-.17, .5), (-.02, 1), (.13, .5)] if row % 2 else [(-.12, 1), (.08, 1)], lambda z: (side, y, z), 90)
    q += block(.8, .2, .1, 0, .876, -.17, LEAD, .004)
    q += plate(.2, .198, .03, .0, .977, .105, SHADOW, .002) + plate(.2, .15, .05, .0, 1.001, .125, "#3d3a1c r0.05", .006) + bezel(.22, .15, 0, 1.076, .168, STEEL, .03, .016, .01)
    q += block(.66, .045, .3, -.12, 1.277, -.02, LEAD, .005) + brick(.36, 1.277, -.02, 90, dice) + brick(-.28, 1.322, -.03, 14, dice) + brick(-.05, 1.322, -.06, 86, dice)
    # Tongs, through a ball in the wall
    q += spun([(.04, 0), (.04, .006), (.032, .012), (.03, .02), (.02, .03), (0, .034)], BRASS, .26, 1.03, .178, "z", 18)
    q += rod((.26, 1.03, .1), (.27, 1.085, .43), .0075, CHROME) + rod((.27, 1.085, .43), (.272, 1.045, .46), .009, BLACK) + rod((.27, 1.09, .42), (.272, 1.15, .455), .011, BLACK)
    # Below: spare bricks, and two lead pots with lids
    for i, (x, row, turn) in enumerate(((-.36, 0, 0), (-.36, 0, 0), (-.15, 0, 0), (-.15, 0, 0), (-.36, 1, 0), (-.27, 2, 8), (-.15, 1, 0), (-.36, 1, 0))):
        q += brick(x, .243 + .1 * row, .06 if i % 2 else -.05, turn, dice)
    for x, r, h in ((.16, .075, .15), (.36, .09, .19)):
        q += spun([(0, 0), (r, 0), (r, h), (r * 1.06, h + .004), (r * 1.06, h + .02), (r * .5, h + .028), (0, h + .028)], LEAD, x, .243, .02, "y", 24)
        q += [tube([(x + r * .5 * math.cos(math.pi * k / 8), .243 + h + .022 + r * .5 * math.sin(math.pi * k / 8), .02) for k in range(9)], .0045, STEEL, sides=6)]
    return q


@physics
def bottles():
    q = block(1.0, .16, .012, 0, .02, -.165, STEEL, .002) + block(1.0, .014, .33, 0, 0, 0, STEEL, .003) + block(1.0, .05, .01, 0, .014, .16, YELLOW, .002)
    for x in (-.485, .485):
        q += block(.03, 1.2, .03, x, .01, -.15, STEEL, .003)
    for y in (.45, 1.02):
        q += block(1.0, .045, .012, 0, y, -.15, STEEL, .002)
    for i, tone in enumerate((GREEN, GRAY, GREEN)):
        x = -.31 + .31 * i
        q += spun([(0, .016), (.1, .016), (.112, .03), (.112, 1.12), (.108, 1.18), (.092, 1.25), (.064, 1.305), (.04, 1.33), (.036, 1.345)], tone, x, 0, -.01, "y", 24)
        q += spun([(.114, 1.09), (.114, 1.13)], ALUMINUM, x, 0, -.01, "y", 24)
        if i == 1:  # One is in use, with its valve and gauges
            q += spun([(.036, 1.34), (.036, 1.36), (.018, 1.365), (.018, 1.43), (.012, 1.44), (0, 1.44)], BRASS, x, 0, -.01, "y", 12)
            q += [tube([(x + .035 * math.cos(a), 1.455, -.01 + .035 * math.sin(a)) for a in [math.tau * k / 14 for k in range(15)]], .006, RED, sides=6)] + block(.07, .006, .01, x, 1.452, -.01, RED, 0) + block(.01, .006, .07, x, 1.452, -.01, RED, 0)
            q += rod((x, 1.4, 0), (x, 1.4, .1), .012, BRASS) + spun([(0, 0), (.026, 0), (.03, .012), (.026, .04), (.012, .05), (0, .05)], BRASS, x, 1.4, .075, "z", 14)
            for s in (-1, 1):
                q += rod((x, 1.4, .09), (x + s * .055, 1.445, .09), .006, BRASS) + spun([(0, 0), (.027, 0), (.029, .004), (.029, .02), (.025, .022), (.024, .018), (0, .018)], ALUMINUM, x + s * .058, 1.455, .082, "z", 16)
            q += cable([(x, 1.37, .1), (x + .01, 1.2, .19), (x + .13, .9, .17), (x + .16, .4, .15), (x + .1, .05, .13)], .008, RED)
        else:
            q += spun([(.046, 1.335), (.05, 1.345), (.05, 1.46), (.04, 1.485), (0, 1.49)], tone, x, 0, -.01, "y", 18)
        q += plate(.09, .13, .002, x, .84, .1, PAPER, 0)
    for y in (.56, 1.1):  # Chains across
        q += [tube([(-.485 + .97 * k / 24, y - .035 * abs(math.sin(k / 24 * math.pi * 3)) ** .7 + .004 * (k % 2), -.13 + .25 * min(1, 1.6 * abs(math.sin(k / 24 * math.pi * 3)) ** .45)) for k in range(25)], .005, STEEL, sides=5)]
    return q


@physics
def log_stand():
    """A steel stand by the centrifuge, for its log and what riders wear."""
    q = block(.62, .022, .44, 0, .878, 0, STEEL, .005) + [t for z in (-.215, .215) for t in block(.62, .03, .008, 0, .885, z, STEEL, .002)] + block(.6, .018, .42, 0, .3, 0, STONE, .004) + block(.6, .05, .01, 0, .318, -.2, STONE, .002)
    for x in (-.29, .29):
        for z in (-.195, .195):
            q += rod((x, .02, z), (x, .88, z), .0135, STONE, 10) + spun([(0, 0), (.02, 0), (.02, .022), (.014, .03), (0, .03)], RUBBER, x, 0, z, "y", 10)
        q += rod((x, .16, -.195), (x, .16, .195), .009, STONE)
    q += block(.56, .1, .38, 0, .775, 0, STONE, .005) + door(.52, .075, 0, .787, .19, STONE, .012) + pull(0, .825, .203, .1)
    # A crash helmet, on its rim
    x, y, z = -.12, .33, .01
    rings = []
    for j in range(9):
        a = math.pi / 2 * j / 8
        rings.append([(x + math.cos(t) * .125 * math.cos(a) ** .8, y + .02 + .165 * math.sin(a) + (.05 * max(0, math.sin(t)) ** 2 if j == 0 else 0) * 1, z + math.sin(t) * .15 * math.cos(a) ** .8) for t in [math.tau * k / 24 for k in range(24)]])
    q += loft(rings, IVORY, 60) + [tube([(px, py, pz) for px, py, pz in rings[0] + rings[0][:1]], .007, BLACK, sides=6)]
    q += block(.03, .05, .012, x, y + .08, z + .145, BLACK, .003) + cable([(x - .12, y + .03, z), (x - .1, y - .0, z + .1), (x + .02, y - .004, z + .2), (x + .13, y + .0, z + .12), (x + .122, y + .03, z)], .006, "lib_model_leather #5a3d2a")
    q += block(.17, .05, .24, .16, .318, .0, BLACK, .008) + block(.172, .012, .242, .16, .35, .0, STEEL, .003) + pull(.16, .34, .12, .07)
    return q


def casework(w, d, y, sides, bays, knees=(), finish=SAND):
    """Benches of steel cabinets. `bays` says what is in each: d a door, w drawers, k knee room."""
    q = []
    each = (w - .04) / len(bays)
    for i, kind in enumerate(bays):
        x = each * (i + .5) - (w - .04) / 2
        if kind == "k":
            q += block(each, .75, .02, x, .105, 0, finish, 0) + block(each, .1, d - .06, x, .77, 0, finish, .003) + block(each - .02, .02, d * .3, x, .12, 0, STEEL, .003)
            continue
        q += block(each - .001, .77, d, x, .1, 0, finish, .004) + block(each, .1, d - .12, x, 0, 0, BLACK, 0)
        for side in sides:
            face = []
            if kind == "w":
                for y0, h in ((.12, .27), (.405, .22), (.64, .2)):
                    face += door(each - .03, h, x * side, y0, d / 2, finish, .016) + pull(x * side, y0 + h - .06, d / 2 + .017, .12) + plate(.06, .026, .003, x * side, y0 + h - .115, d / 2 + .017, PAPER, 0)
            else:
                opens = 1 if i % 2 else -1
                face += door(each - .03, .72, x * side, .12, d / 2, finish, .016) + pull(x * side + opens * (each / 2 - .05), .7, d / 2 + .017, .11, True) + hinges(x * side - opens * (each / 2 - .012), (.24, .72), d / 2 + .009)
            q += place(face, (0, 0, 0), (0, 0 if side > 0 else 180, 0))
    return q


@physics
@baked
def island():
    q = block(3.4, .032, .84, 0, .888, 0, "#2b2d2c r0.35", .006, steps=2) + block(3.36, .014, .8, 0, .875, 0, SHADOW, 0)
    q += casework(3.4, .7, .1, (1, -1), "wkddkw")
    return q


@physics
@baked
def wall_bench():
    q = block(5.4, .032, .66, 0, .888, 0, "#2b2d2c r0.35", .006, steps=2) + block(5.36, .014, .62, 0, .875, 0, SHADOW, 0) + block(5.4, .1, .02, 0, .92, -.32, "#2b2d2c r0.35", .004)
    q += place(casework(5.4, .57, .1, (1,), "dwdkdwddkd"), (0, 0, -.02))
    # The power runs along the wall in a steel duct
    q += block(5.4, .085, .035, 0, 1.03, -.3125, ALUMINUM, .004)
    for i in range(6):
        x = -2.25 + .9 * i
        q += plate(.115, .066, .004, x, 1.04, -.295, IVORY, .002) + screws([(x, 1.0730)], -.291, r=.003)
        for dx in (-.028, .028):
            q += [cut_out(rounded(.034, .028, .012, steps=2), .003, BAKELITE, (x + dx, 1.073, -.2895))]
            q += [t for s in (-.006, .006) for t in plate(.0025, .009, .0012, x + dx + s, 1.0715, -.2879, SHADOW, 0)]
    return q


@physics
def stool():
    q = [lathe([(0, .6), (.13, .6), (.166, .606), (.176, .618), (.176, .63), (.168, .64), (.15, .642), (.06, .634), (0, .632)], OAK, sides=28)]
    q += spun([(0, .57), (.05, .57), (.075, .6), (0, .6)], STEEL, 0, 0, 0, "y", 16)
    for i in range(4):
        a = math.tau * i / 4 + .785
        c, s = math.cos(a), math.sin(a)
        q += [tube([(.05 * c, .585, .05 * s), (.105 * c, .583, .105 * s), (.125 * c, .56, .125 * s), (.19 * c, .02, .19 * s)], .011, STEEL, sides=8)]
        q += spun([(0, 0), (.018, 0), (.018, .025), (.013, .035), (0, .035)], RUBBER, .191 * c, 0, .191 * s, "y", 10)
    return q + hoop(.166, .2, .008, CHROME, n=28, sides=6)


@physics
def clipboard():
    """Lying down, its clip away from the reader."""
    q = [cut_out(rounded(.235, .325, .012, steps=2), .004, "#5b3a22 r0.6", (0, .002, 0), (-90, 0, 0), .001)]
    q += block(.12, .003, .045, 0, .004, -.135, CHROME, .001) + [solid([(x, y, z) for x in (-.05, .05) for y, z in ((.007, -.112), (.012, -.12), (.02, -.142), (.012, -.158), (.007, -.156), (.013, -.141), (.008, -.122))], [(i, i + 1, i + 8, i + 7) for i in range(6)] + [(0, 1, 2, 3, 4, 5, 6), (7, 8, 9, 10, 11, 12, 13)], CHROME, smooth=50)]
    q += spun([(0, 0), (.006, 0), (.006, .09), (0, .09)], STEEL, -.045, .014, -.15, "x", 8)
    return q + [tube([(-.02, .017, -.157), (-.02, .017, -.172), (.02, .017, -.172), (.02, .017, -.157)], .0018, CHROME, sides=5)]


@physics
def holder():
    """The same on a wall, larger, hung from a hook."""
    q = [cut_out(rounded(.33, .43, .014, steps=2), .006, "#5b3a22 r0.6", (0, 0, .006), r=.0015, holes=[circle(.007, 0, .2, 10)])]
    q += plate(.13, .05, .004, 0, .145, .009, CHROME) + spun([(0, 0), (.0065, 0), (.0065, .1), (0, .1)], STEEL, -.05, .183, .017, "x", 8)
    q += [profile([(.013, .142), (.017, .15), (.026, .183), (.018, .197), (.013, .196)], .11, CHROME, smooth=60)]
    return q + spun([(.009, 0), (.009, .003), (.003, .005), (.003, .016), (.008, .019), (0, .021)], BRASS, 0, .2, .004, "z", 10)


@physics
@baked
def vail_desk():
    """A steel desk with rounded corners. The two drawers that open leave a hole at the right."""
    tone, front = STONE, "lab_model_enamel #9f9d94"
    q = [cut_out(rounded(1.62, .78, .035, steps=4), .024, "#5d5f58 r0.55", (0, .744, 0), (-90, 0, 0), .004), cut_out(rounded(1.632, .792, .04, steps=4), .016, ALUMINUM, (0, .742, 0), (-90, 0, 0), .003)]
    for side in (-1, 1):
        x = side * .54
        q += block(.44, .05, .56, x, .012, -.02, BLACK) + [t for dx in (-.17, .17) for dz in (-.26, .22) for t in foot(x + dx, dz)]
        q += [t for s in (-1, 1) for t in block(.018, .67, .66, x + s * .211, .06, 0, tone, .006)] + block(.42, .67, .018, x, .06, -.32, tone, .004) + block(.42, .018, .64, x, .06, 0, tone, .003) + block(.42, .02, .64, x, .71, 0, tone, .003)
    q += block(.42, .02, .64, .54, .355, 0, tone, .003) + block(.41, .3, .01, .54, .07, .31, SHADOW, 0) + block(.41, .64, .01, -.54, .07, .31, SHADOW, 0)
    q += block(.66, .42, .014, 0, .29, -.3, tone, .003) + block(.66, .06, .6, 0, .67, 0, tone, .003)
    for x, y, h in ((.54, .085, .265), (-.54, .085, .265), (-.54, .36, .345), (0, .68, .05)):
        w = .39 if x else .6
        q += plate(w, h, .016, x, y, .32, front, .005) + pull(x, y + h * .5 + (.05 if h > .1 else -.004), .336, .11, finish=ALUMINUM, out=.022, r=.006)
        if h > .1:
            q += [cut_out(rounded(.07, .036, .004, steps=2), .004, ALUMINUM, (x, y + h * .5 + .1 if h > .3 else y + .2, .338), r=.001, holes=[rounded(.056, .022, .002, steps=1)])]
    return q


@physics
def desk_things():
    """What lies on Dr. Vail's desk, from the desk's middle: her lamp, papers and the dictating machine."""
    x, z = -.6, -.2
    shade_ = "lab_model_enamel #4c5a49"
    q = spun([(0, 0), (.088, 0), (.09, .008), (.08, .018), (.03, .026), (.014, .034), (0, .034)], shade_, x, .76, z, "y", 24)
    q += [tube([(x, .78, z), (x, .98, z), (x + .008, 1.07, z + .006), (x + .04, 1.13, z + .034), (x + .085, 1.15, z + .076), (x + .1, 1.135, z + .09)], .0065, BRASS, sides=8, smooth=5)]
    q += spun([(.093, -.004), (.096, 0), (.086, .02), (.055, .062), (.03, .082), (.026, .1), (.012, .108), (0, .108)], shade_, x + .1, 1.056, z + .09, "y", 28)
    q += spun([(.092, -.003), (.083, .017), (.05, .056), (.02, .076)], WHITE, x + .1, 1.056, z + .09, "y", 28)
    q += spun([(.006, 0), (.006, .01), (.003, .013), (0, .013)], BRASS, x + .045, .782, z + .03, "y", 8)
    x, z = .5, -.12  # The dictating machine
    q += [ease(profile([(-.12, 0), (.12, 0), (.125, .012), (.12, .06), (.085, .085), (-.12, .085)], .3, "lab_model_enamel #6d6f69", (x, .764, z), closed=True), .008, 2)]
    q += block(.15, .006, .15, x - .06, .847, z - .012, BLACK, .003)
    q += block(.075, .006, .14, x + .09, .847, z - .02, IVORY, .002) + [t for i in range(3) for t in block(.018, .012, .024, x + .066 + .024 * i, .851, z + .025, (IVORY, IVORY, RED)[i], .003)]
    q += [t for i in range(4) for t in block(.05, .001, .004, x + .09, .853, z - .075 + .014 * i, SHADOW, 0)]
    q += cable([(x + .14, .79, z - .08), (x + .21, .775, z - .02), (x + .2, .766, z + .12), (x + .12, .766, z + .22), (x + .04, .775, z + .26)], .0035, RUBBER)
    q += [ease(solid([(x + .02 + a, .762 + y, z + b_) for y, k in ((0, 1), (.022, .8)) for a, b_ in ((-.024 * k, .2), (.024 * k, .2), (.02 * k, .3), (-.02 * k, .3))], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], BAKELITE), .005)]
    x, z = -.28, -.205  # A tray of papers
    q += block(.25, .004, .32, x, .76, z, BLACK, 0) + [t for s in (-1, 1) for t in block(.004, .05, .32, x + s * .125, .76, z, BLACK, .001)] + block(.25, .05, .004, x, .76, z - .158, BLACK, .001)
    q += [t for i in range(5) for t in block(.21, .006, .28, x + .004 * (i % 3 - 1), .764 + .0062 * i, z + .003 * (i % 2), (PAPER, "#dcd3b6 r0.9")[i % 2], 0, (0, (i * 37 % 7 - 3) * .7, 0))]
    x, z = .16, -.24
    q += spun([(0, 0), (.036, 0), (.038, .09), (.035, .094), (.033, .03), (0, .03)], shade_, x, .76, z, "y", 18)
    for i in range(4):
        a = i * 1.7
        top = (x + .034 * math.cos(a), .93 - .012 * i, z + .034 * math.sin(a))
        foot_ = (x - .018 * math.cos(a), .792, z - .018 * math.sin(a))
        q += [tube([foot_, top], .0036, ("#c9a13a r0.5", "#c9a13a r0.5", "#8a2f22 r0.5", "#2b3f5c r0.5")[i], sides=6)]
    return q


def drawer(things):
    front = "lab_model_enamel #9f9d94"
    q = plate(.39, .172, .016, 0, -.004, .32, front, .005) + pull(0, .12, .336, .11, finish=ALUMINUM, out=.022, r=.006)
    q += [cut_out(rounded(.07, .036, .004, steps=2), .004, ALUMINUM, (0, .06, .338), r=.001, holes=[rounded(.056, .022, .002, steps=1)])]
    q += block(.35, .004, .6, 0, .01, .02, GRAY, 0) + [t for x in (-.175, .175) for t in block(.004, .11, .6, x, .01, .02, GRAY, .001)] + block(.35, .11, .004, 0, .01, -.28, GRAY, 0)
    return q + things


@physics
def drawer_1():
    q = block(.13, .04, .09, .08, .014, .21, "#a8332a r0.8", .002) + block(.1, .001, .05, .08, .054, .21, PAPER, 0) + block(.2, .01, .14, -.03, .014, .05, PAPER, .001, (0, 8, 0))
    return drawer(q + [tube([(-.12 + .02 * i, .019, .11), (-.118 + .021 * i, .019, .28 - .01 * (i % 2))], .0036, "#c9a13a r0.5", sides=6) for i in range(5)])


@physics
def drawer_2():
    q = spun([(0, 0), (.034, 0), (.04, .008), (.04, .088), (.038, .092), (.036, .088), (.035, .02), (0, .014)], "#3f6a8a r0.3", .07, .014, .19, "y", 22)
    q += [tube([(.108, .09, .19), (.128, .088, .19), (.136, .068, .19), (.128, .045, .19), (.107, .036, .19)], .0052, "#3f6a8a r0.3", sides=7, smooth=3)]
    q += block(.13, .012, .1, -.09, .014, .21, "#f2efe6 r0.9", .004) + [tube([(-.05, .029, .12), (-.06, .029, .22)], .002, CHROME, sides=6)]
    return drawer(q + spun([(0, 0), (.012, .002), (.014, .005), (0, .003)], CHROME, -.062, .027, .23, "y", 12))


# --- The test cell

@physics
@whole
def cage():
    """The barrier round the cradle. The window looks through the gap in the south side."""
    west, north, east, south, high = -2.35, -2.95, 2.3, 2.72, 3.5
    q = []
    posts = [(west, z) for z in (-2.92, -1.0, .86, south)] + [(x, south) for x in (-1.32, 1.36, 2.24)]
    for x, z in posts:
        low = 0
        for i, top in enumerate((.3, .4, .7, .8, 1.1, 1.2, high)):  # One tube, painted in bands
            q += [cut_out(rounded(.06, .06, .012, steps=2), top - low, MAGENTA if i % 2 else YELLOW, (x, (top + low) / 2, z), (90, 0, 0))]
            low = top
        for y, up in ((0, 1), (high - .012, -1)):
            q += block(.15, .012, .15, x, y, z, STEEL, .003)
            q += [t for dx in (-.055, .055) for dz in (-.055, .055) for t in spun([(.01, 0), (.01, .008), (0, .008)], STEEL, x + dx, y + (.012 if up > 0 else -.008), z + dz, "y", 6)]
        for a in (0, 90):
            q += [solid([(s * .03, .012, -.002), (s * .068, .012, -.002), (s * .03, .1, -.002), (s * .03, .012, .002), (s * .068, .012, .002), (s * .03, .1, .002)], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], YELLOW, (x, 0, z), (0, a, 0), smooth=10) for s in (-1, 1)]
    runs = [((west, a), (west, b_)) for a, b_ in ((-2.92, -1.0), (-1.0, .86), (.86, south))] + [((a, south), (b_, south)) for a, b_ in ((west, -1.32), (-1.32, 1.36), (1.36, 2.24))]
    for k, ((x0, z0), (x1, z1)) in enumerate(runs):
        long, yaw = math.hypot(x1 - x0, z1 - z0) - .06, 0 if z0 == z1 else 90
        half, open_ = long / 2, k == 4
        p = [t for y in (1.06,) for t in rod((-half, y, 0), (half, y, 0), .021, ALUMINUM, 10)] + block(long, .12, .006, 0, .05, 0, ALUMINUM, 0)
        if open_:  # Wires pulled tight, to see between
            p += [t for y in (.28, .44, .6, .76, .92) for t in rod((-half, y, 0), (half, y, 0), .0025, STEEL, 4)] + rod((-half, 2.62, 0), (half, 2.62, 0), .012, ALUMINUM)
            p += [t for y in (.28, .44, .6, .76, .92) for s in (-1, 1) for t in spun([(.007, 0), (.007, .05), (0, .05)], STEEL, s * half - (.05 if s > 0 else 0), y, 0, "x", 6)]
        else:  # Welded mesh in frames, clamped to the posts
            for y0, y1 in ((.2, 1.0), (1.12, 3.4)):
                y, h = (y0 + y1) / 2, y1 - y0
                p += [cut_out(rounded(long - .03, h, .02, steps=2), .022, ALUMINUM, (0, y, 0), holes=[rounded(long - .08, h - .05, .012, steps=2)])]
                n, m = round((long - .08) / .15), round((h - .05) / .15)
                p += [t for i in range(1, n) for t in rod((-half + .04 + (long - .08) * i / n, y0 + .025, .002), (-half + .04 + (long - .08) * i / n, y1 - .025, .002), .003, STEEL, 4)]
                p += [t for i in range(1, m) for t in rod((-half + .04, y0 + .025 + (h - .05) * i / m, -.002), (half - .04, y0 + .025 + (h - .05) * i / m, -.002), .003, STEEL, 4)]
                p += [t for s in (-1, 1) for v in (y0 + .12, y1 - .12) for t in block(.05, .03, .03, s * (half - .005), v, 0, STEEL, 0)]
        q += place(p, ((x0 + x1) / 2, 0, (z0 + z1) / 2), (0, yaw, 0))
    # Straps behind the two signs, on the west and south posts
    q += [t for y in (1.42, 1.74) for t in block(.006, .025, .32, west - .033, y, .9, STEEL, .001)] + [t for y in (1.42, 1.74) for t in block(.32, .025, .006, -1.32, y, south + .033, STEEL, .001)]
    # Padding, buttoned, on the east wall and overhead, on boards
    q += block(.01, 3.44, 5.64, 2.292, .02, -.03, "lib_model_cloth #8f866c", 0)
    buttons = [(x, y) for x in (-.34, .34) for y in (-.27, .27)]
    for i in range(4):
        z = -2.13 + 1.4 * i
        for j in range(3):
            q += cushion(1.38, 1.12, .1, CANVAS, (2.29, .6 + 1.14 * j, z), (0, -90, 0), buttons, (9, 8))
            q += [t for x, y in buttons for t in spun([(.017, 0), (0, .007)], LEATHER + "#6a4a30", 2.262, .6 + 1.14 * j + y, z + x, "-x", 7)]
            if (i, j) not in ((1, 0), (2, 0)):
                q += cushion(1.44, 1.38, .08, CANVAS, (-1.6 + 1.46 * j, high - .005, z), (90, 0, 0), buttons, (6, 6))
    return q


@physics
def cradle():
    q = [lathe([(0, 0), (.5, 0), (.5, .03), (.47, .045), (.4, .06), (.36, .09), (.315, .16)], STONE, sides=36), lathe([(.31, .45), (.31, .56), (.33, .6), (.36, .64), (.36, .84), (.4, .87), (.41, .885), (.41, .915), (.395, .93), (.2, .93), (.16, .915), (0, .915)], STONE, sides=36)]
    q += spun([(.3, .16), (.3, .46)], SHADOW, 0, 0, 0, "y", 24)
    for i in range(8):
        q += [tube([(x, .178 + .036 * i, z) for x, z in arc(.335, n=24)], .0165, COPPER, sides=5, caps=False)]
    for i in range(12):
        a = math.tau * i / 12
        q += spun([(.014, 0), (.014, .012), (0, .012)], STEEL, .475 * math.cos(a), .04, .475 * math.sin(a), "y", 6)
    for i in range(6):
        a = math.tau * (i + .5) / 6
        c, s = math.cos(a), math.sin(a)
        x, z = .5 * c, .5 * s
        q += spun([(0, .0), (.074, .0), (.074, .012), (.064, .02), (.064, .3), (.07, .306), (.07, .325), (.02, .336)], "#3a2f26 r0.3", x, .03, z, "y", 14)
        q += spun([(.02, .34), (.026, .35), (.02, .36), (.026, .37), (.01, .382), (.01, .4), (0, .4)], WHITE, x, .03, z, "y", 8)
        q += cable([(x, .43, z), (x * .98, .53, z * .98), (.38 * c, .6, .38 * s), (.33 * c, .59, .33 * s)], .008, "#8a2f22 r0.5")
        q += [ease(solid([(r * c - t * s, y, r * s + t * c) for t in (-.012, .012) for r, y in ((.33, .3 + .3), (.36, .65), (.395, .84), (.36, .84), (.32, .7))], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5)], STONE, smooth=15), .002)]
    for side in (-1, 1):  # The yoke that holds the rings
        q += [ease(profile([(-.09, .925), (.09, .925), (.055, 1.12), (.05, 1.33), (.035, 1.385), (.0, 1.4), (-.035, 1.385), (-.05, 1.33), (-.055, 1.12)], .032, ALUMINUM, (side * .375, 0, 0), closed=True), .006)]
        q += spun([(0, 0), (.036, 0), (.036, .012), (.024, .018), (.024, .05), (.016, .056), (0, .056)], BRASS, side * .39, 1.36, 0, "x" if side > 0 else "-x", 16) + spun([(.02, 0), (.02, .035), (0, .035)], BRASS, side * .36, 1.36, 0, "-x" if side > 0 else "x", 12)
        q += [t for z in (-.06, .06) for t in spun([(.01, 0), (.01, .01), (0, .01)], STEEL, side * .4, .93, z, "y", 6)] + block(.06, .012, .2, side * .375, .925, 0, ALUMINUM, .003)
    for i in (-1, 0, 1):  # Cables to the wall, held down by saddles
        q += cable([(i * .07, .1, -.42), (i * .08, .03, -.6), (i * .1, .02, -1.0), (i * .12, .02, -2.0), (i * .12, .02, -2.9)], .02, RUBBER, 3, 8)
    q += [t for z in (-.95, -1.75, -2.55) for t in block(.4, .012, .05, 0, .034, z, STEEL, .003)] + [t for z in (-.95, -1.75, -2.55) for x in (-.2, .2) for t in block(.03, .035, .05, x, 0, z, STEEL, .003)]
    for a in (20, -20, 58, -58, 94, -94, 136, -136):
        x, z = 1.55 * math.sin(math.radians(a)), 1.55 * math.cos(math.radians(a))
        q += spun([(.302, 0), (.302, .036), (.288, .046), (.28, .058), (0, .059)], IVORY, x, 0, z, "y", 26) + spun([(.303, .012), (.303, .028)], MAGENTA, x, 0, z, "y", 26)
    return q


def gimbal(r, tone):
    q = [lathe([(r - .011, -.011), (r + .011, -.011), (r + .011, .011), (r - .011, .011), (r - .011, -.011)], tone, turn=(90, 0, 0), sides=44)]
    for k in range(2):
        a = math.pi * k + (0 if tone == BRASS else math.pi / 2)
        q += [lathe([(0, -.03), (.016, -.03), (.019, -.02), (.019, .02), (.016, .03), (0, .03)], STEEL, (r * math.cos(a), r * math.sin(a), 0), (0, 0, 90 if tone == BRASS else 0), 12)]
    for k in range(12):
        if k % 3:
            q += [lathe([(0, 0), (.0065, 0), (.0065, .006), (0, .006)], COPPER, (r * math.cos(math.tau * k / 12), r * math.sin(math.tau * k / 12), .011), (90, 0, 0), 8)]
    return q


@physics
def ring_1(): return gimbal(.31, ALUMINUM)


@physics
def ring_2(): return gimbal(.26, BRASS)


@physics
def ring_3(): return gimbal(.21, ALUMINUM)


@physics
def anvil():
    """A bench anvil, 0.44 long with its horn toward -X."""
    iron = "#3a3b3d r0.45 m0.7"
    def slab(y, w, d, x=0.): return [(x + sx * w / 2 - (sx * .012 if abs(sz) == 2 else 0), y, (sz / abs(sz)) * (d / 2 - (.012 if abs(sz) == 1 else 0))) for sx, sz in ((1, 1), (1, -1), (1, -2), (-1, -2), (-1, -1), (-1, 1), (-1, 2), (1, 2))]
    order = [0, 7, 6, 5, 4, 3, 2, 1]
    rows = [[slab(*r)[i] for i in order] for r in ((0, .23, .155), (.03, .23, .155), (.045, .2, .135), (.075, .12, .085), (.11, .1, .072), (.14, .13, .08), (.165, .2, .1), (.17, .25, .1), (.236, .25, .1), (.24, .244, .094))]
    q = loft(rows, iron, 40, True)
    q += [lathe([(.041, 0), (.04, .02), (.034, .055), (.022, .09), (.008, .112), (0, .114)], iron, (-.122, .197, 0), (0, 0, 97), 18)]
    return q + block(.012, .001, .012, .1, .24, 0, SHADOW, 0) + block(.09, .045, .08, .155, .194, 0, iron, .005)


@physics
def hammer():
    """Lying on its side, its head toward +X."""
    q = [lathe([(0, 0), (.011, .001), (.0155, .02), (.0165, .06), (.0135, .13), (.0105, .2), (.0115, .27), (.0115, .305), (0, .306)], OAK, (-.17, .025, 0), (0, 0, -90), 14)]
    q += [ease(solid([(.125 + sx * w, .025 + sy * h, z) for z, w, h in ((-.062, .004, .014), (-.02, .013, .0135), (.014, .0135, .0135), (.022, .010, .010), (.03, .010, .010), (.034, .014, .014), (.05, .014, .014)) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))],
                    [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for i in range(6) for k in range(4)] + [(0, 1, 2, 3), (24, 25, 26, 27)], STEEL, smooth=25), .0015)]
    return q


# --- The spark generator

@physics
def generator():
    q = [cut_out(rounded(.8, .7, .05, steps=4), .03, STONE, (0, .015, 0), (-90, 0, 0), .004), cut_out(rounded(.72, .6, .06, steps=5), .27, SAND, (0, .165, 0), (-90, 0, 0), .012)]
    q += [cut_out(rounded(.6, .5, .05, steps=4), .03, ALUMINUM, (0, .312, 0), (-90, 0, 0), .006)]
    q += [t for x in (-.36, .36) for z in (-.31, .31) for t in spun([(.016, 0), (.016, .014), (0, .014)], STEEL, x, .03, z, "y", 6)]
    q += place(louvers(.3, 6, 0, .09, 0, SAND), (.36, 0, 0), (0, 90, 0)) + place(louvers(.3, 6, 0, .09, 0, SAND), (-.36, 0, 0), (0, -90, 0))
    q += spun([(.2, .32), (.2, .335), (.175, .345), (.165, .37)], ALUMINUM, 0, 0, 0, "y", 30)
    # The column: varnished paper tube, with rings that share the voltage out
    q += spun([(.138, .33), (.138, 1.52)], "#5e3620 r0.2", 0, 0, 0, "y", 28)
    for i in range(9):
        y = .46 + .115 * i
        q += [tube([(x, y, z) for x, z in arc(.155, n=18)], .0085, ALUMINUM, sides=5, caps=False)]
        q += [t for k in range(3) for a in (math.tau * (k + .5) / 3,) for t in spun([(.007, 0), (.007, .115), (0, .115)], "#c9b98f r0.4", .152 * math.cos(a), y, .152 * math.sin(a), "y", 6)]
    dome = [(.1, .028), (.13, .012), (.16, .004), (.2, .012), (.27, .068), (.325, .16), (.358, .26), (.37, .368)]
    top = [(.37, .372), (.36, .47), (.33, .55), (.28, .622), (.2, .69), (.1, .73), (0, .742)]
    q += spun(dome, "#c6c9ca r0.15 m1", 0, 1.49, 0, "y", 40) + spun(top, "#c6c9ca r0.15 m1", 0, 1.49, 0, "y", 40) + spun([(.369, .366), (.3715, .368), (.3715, .372), (.369, .374)], STEEL, 0, 1.49, 0, "y", 40)
    q += spun([(.1, .03), (.137, .03)], SHADOW, 0, 1.49, 0, "y", 20)
    # The motor on the front of the base, and its belt under a guard
    q += block(.2, .04, .2, .14, .03, .4, STONE, .004) + spun([(0, 0), (.07, 0), (.078, .01), (.078, .16), (.07, .17), (.03, .18), (0, .18)], GRAY, .05, .155, .4, "x", 20)
    q += [cut_out(rounded(.01, .17, .002, steps=1), .12, GRAY, (.14, .155, .4), (0, 90, 36 * i)) for i in range(5)]
    q += [cut_out(rounded(.13, .3, .06, steps=5), .05, YELLOW, (.27, .2, .37), (0, 90, 0), .006)] + block(.06, .05, .05, .14, .225, .4, BLACK, .005)
    q += cable([(.14, .27, .4), (.16, .3, .47), (.13, .1, .6), (.1, .03, .8), (.08, .03, .93)], .009, RUBBER)
    # The grounded ball's stand
    x = .84
    q += spun([(0, 0), (.13, 0), (.13, .016), (.11, .026), (.03, .04), (.024, .06), (.024, .3)], GRAY, x, 0, 0, "y", 22)
    q += spun([(.024, .3)] + [(r, .3 + .028 * (i + k)) for i in range(20) for r, k in ((.036, .35), (.024, .8))] + [(.024, .88), (.03, .885)], "#6b4226 r0.3", x, 0, 0, "y", 9)
    q += spun([(.024, .87), (.024, 1.8), (.034, 1.805), (.034, 1.9), (.024, 1.912), (0, 1.912)], STEEL, x, 0, 0, "y", 14) + spun([(.008, 0), (.012, .02), (0, .024)], BAKELITE, x, 1.86, .03, "z", 10)
    q += cable([(x, 1.8, -.02), (x - .02, 1.2, -.05), (x + .02, .5, -.04), (x - .06, .05, -.1), (.5, .02, -.3), (.3, .06, -.34)], .008, COPPER)
    # The guard. Two plates in it carry the signs.
    for y, bar, tone in ((.98, .02, YELLOW), (.54, .012, ALUMINUM)):
        q += hoop(1.0, y, bar, tone, n=36)
    q += [lathe([(.997, .03), (1.003, .03), (1.003, .13), (.997, .13), (.997, .03)], MAGENTA, sides=48)]
    for i in range(8):
        a = math.tau * (i + .5) / 8
        q += spun([(.019, 0), (.019, .985)], YELLOW, math.cos(a), 0, math.sin(a), "y", 10) + flange(math.cos(a), 0, math.sin(a), .052, STEEL, 3)
        q += spun([(.024, .955), (.029, .967), (.029, .993), (.02, 1.003), (0, 1.006)], YELLOW, math.cos(a), 0, math.sin(a), "y", 10)
    for a in (-45, 45):
        q += place(plate(.27, .37, .004, 0, .57, .012, ALUMINUM, .002) + [t for x in (-.1, .1) for y in (.54, .935) for t in block(.02, .03, .03, x, y, .01, STEEL, .002)], (math.sin(math.radians(a)), 0, math.cos(math.radians(a))), (0, a, 0))
    # The desk with the controls. Its panel leans about y 1, z 1.
    q += [ease(profile([(.93, .06), (1.05, .06), (1.05, .8), (1.105, .845), (1.115, .865), (1.103, .887), (.917, 1.086), (.9, 1.093), (.888, 1.08), (.905, .9), (.93, .87)], .44, SAND, closed=True), .006, 2)]
    q += block(.42, .06, .14, 0, 0, .99, BLACK) + place(louvers(.24, 5, 0, .16, 0, SAND), (0, 0, 1.05)) + place(door(.36, .42, 0, .32, 1.05, SAND)) + latch(.14, .54, 1.065)
    face = plate(.4, .22, .012, 0, -.105, .012, IVORY, .003) + corner_screws(.4, .22, 0, -.105, .024) + plate(.05, .1, .003, .17, -.05, .024, BLACK, .001)
    q += place(face, (0, 1.0, 1.0), (-43, 0, 0))
    return q


# --- The wind tunnel

def squircle(x, h, d, r, n=6, y0=0., z0=0.):
    return [(x, y0 + b_, z0 + a) for a, b_ in rounded(d * 2, h * 2, r, steps=n)]


@physics
@baked
def tunnel():
    y, tone = 1.32, SAND
    blend = lambda t: t * t * (3 - 2 * t)
    mouth = [squircle(-.68 - .72 * i / 7, .27 + .17 * blend(i / 7), .225 + .17 * blend(i / 7), .03 + .03 * i / 7, 4, y) for i in range(8)]
    q = loft(mouth[::-1], tone)
    away = [squircle(.68 + .56 * i / 6, .27 + .11 * i / 6, .225 + .155 * i / 6, .03 + .345 * (i / 6) ** .8, 4, y) for i in range(7)]
    q += loft(away, tone)
    def collar(x, h, d, r, t=.024, bar=.035, tone_=tone):
        return [cut_out(rounded((d + bar) * 2, (h + bar) * 2, r + bar * .7, steps=4), t, tone_, (x, y, 0), (0, 90, 0), .003, [rounded(d * 2 - .006, h * 2 - .006, r, steps=4)])]
    q += collar(-.692, .27, .225, .03) + collar(.692, .27, .225, .03) + collar(-1.41, .44, .395, .06) + collar(1.25, .38, .38, .37, bar=.04)
    for x, h, d in ((-.692, .29, .245), (.692, .29, .245), (-1.41, .46, .415)):  # Bolts along the flanges' fronts
        for s in (1, -1):
            q += [t for i in range(7) for t in spun([(.0085, 0), (.0085, .008), (0, .008)], STEEL, x + (.012 if x < 0 else -.012) * (-1 if x > 0 else 1) * 1, y - h * .9 + h * 1.8 * i / 6, s * (d - .003), "x" if x < 0 else "-x", 6)]
    # Where the air comes in: a deep frame with a honeycomb behind a rounded lip
    q += loft([squircle(x, .44 + o, .395 + o, .06 + o, 4, y) for x, o in ((-1.422, .002), (-1.56, .002), (-1.59, .012), (-1.6, .028), (-1.592, .042), (-1.575, .048))], tone, 60)
    q += loft([squircle(x, .44 + o, .395 + o, .06, 4, y) for x, o in ((-1.592, 0), (-1.5, -.004))], tone, 60)
    q += place(plate(.8, .88, .003, 0, -.44, 0, SHADOW, 0), (-1.5, y, 0), (0, -90, 0))
    q += [t for i in range(1, 10) for t in block(.03, .87, .003, -1.52, y - .435, -.39 + .078 * i, ALUMINUM, 0)] + [t for i in range(1, 11) for t in block(.03, .003, .78, -1.52, y - .44 + .08 * i, 0, ALUMINUM, 0)]
    # The fan's drum
    q += spun([(.38, 0), (.38, .3), (.4, .305), (.41, .32), (.4, .335), (.375, .335), (.372, .3), (.372, .02)], tone, 1.26, y, 0, "x", 36)
    q += spun([(.383, .1), (.39, .105), (.39, .12), (.383, .125)], STEEL, 1.26, y, 0, "x", 36) + spun([(0, .115), (.372, .115)], SHADOW, 1.26, y, 0, "x", 28)
    q += spun([(0, 0), (.06, 0), (.07, .02), (.07, .12), (.05, .15), (0, .155)], GRAY, 1.43, y, 0, "x", 20)
    for r in (.1, .17, .24, .31):
        q += [tube([(1.59, y + r * math.sin(t), r * math.cos(t)) for t in [math.tau * k / 28 for k in range(29)]], .0035, STEEL, sides=4, caps=False)]
    q += [t for a in range(0, 180, 45) for t in rod((1.587, y + .385 * math.sin(math.radians(a)), .385 * math.cos(math.radians(a))), (1.587, y - .385 * math.sin(math.radians(a)), -.385 * math.cos(math.radians(a))), .005, STEEL, 6)]
    q += block(.16, .13, .08, 1.4, y - .5, .3, GRAY, .006) + cable([(1.4, y - .5, .3), (1.38, .7, .33), (1.2, .4, .28), (.72, .3, .15)], .011, RUBBER)
    # The part with the window
    q += block(1.35, .05, .46, 0, y + .25, 0, IVORY, .008) + block(1.35, .05, .46, 0, y - .3, 0, IVORY, .008) + block(1.35, .5, .03, 0, y - .25, -.2, BLACK, 0)
    q += [t for x in (-.65, .65) for t in block(.055, .5, .46, x, y - .25, 0, IVORY, .004)]
    q += [cut_out(rounded(1.31, .56, .03, steps=3), .018, ALUMINUM, (0, y, .238), r=.004, holes=[rounded(1.23, .49, .02, steps=3)]), cut_out(rounded(1.25, .51, .024, steps=3), .012, RUBBER, (0, y, .23), holes=[rounded(1.22, .48, .018, steps=3)])]
    q += hinges(-.42, (), 0) + [t for x in (-.42, .42) for t in spun([(0, 0), (.008, 0), (.008, .09), (0, .09)], STEEL, x - .045, y + .282, .243, "x", 8)]
    for x in (-.5, 0, .5):  # Clamps that shut the window
        q += block(.026, .05, .012, x, y - .3, .25, STEEL, .003) + spun([(.012, 0), (.012, .02), (.007, .026), (0, .026)], BAKELITE, x, y - .275, .256, "z", 10)
    q += block(1.12, .014, .07, 0, y + .236, .1, ALUMINUM, .003) + block(1.08, .003, .045, 0, y + .234, .1, "#fff3d8 r0.9 g1.8", 0)
    # The smoke rake
    q += block(.014, .47, .022, -.6, y - .235, 0, BRASS, .003) + [t for i in range(15) for t in rod((-.597, y + .25 * .86 * (2 * i / 14 - 1), 0), (-.555, y + .25 * .86 * (2 * i / 14 - 1), 0), .0036, BRASS, 6)]
    # The cabinet below, with its instruments
    q += block(1.32, .08, .4, 0, 0, -.02, BLACK) + block(1.4, .74, .48, 0, .08, -.01, tone, .012, steps=2) + block(1.3, .2, .34, 0, .82, -.03, STONE, .006)
    q += [ease(profile([(.2, .71), (.355, .71), (.372, .728), (.372, .935), (.345, .955), (.2, .965)], .82, tone, closed=True), .007, 2)]
    q += plate(.74, .2, .005, 0, .73, .3725, IVORY, .002) + corner_screws(.74, .2, 0, .73, .3775)
    for i in (-1, 0, 1):
        q += door(.42, .54, .452 * i, .12, .23, tone) + latch(.452 * i + .16, .5, .246) + (louvers(.26, 7, .452 * i, .16, .245, tone) if i else plate(.11, .05, .003, 0, .56, .245, ALUMINUM, 0))
    # Tubes of red water that show the pressure
    q += place(plate(.2, .24, .008, 0, 0, 0, IVORY, .002) + [t for i in range(8) for t in rod((-.077 + .022 * i, .02, .013), (-.077 + .022 * i, .225, .013), .0035, CHROME, 6)]
               + [t for i in range(8) for t in rod((-.077 + .022 * i, .02, .0145), (-.077 + .022 * i, .08 + .1 * math.sin(i * .4), .0145), .0036, RED, 6)] + block(.19, .014, .02, 0, .012, .012, BLACK, .002), (.56, .715, .245))
    for x in (-1.34, 1.22):  # Trestles
        for z in (-.24, .24):
            top = y - (.475 if x < 0 else .425)
            q += [tube([(x, .012, z * 1.12), (x, top, z * .8)], .022, STEEL, sides=8)] + block(.1, .012, .1, x, 0, z * 1.12, STEEL, .003)
        q += block(.07, .03, .56, x, top - .01, 0, STEEL, .004) + rod((x, .28, -.262), (x, .28, .262), .014, STEEL) + rod((x, .3, -.25), (x, top - .04, .195), .008, STEEL)
    # The magazine with the four models, on the mouth
    q += block(.3, .32, .1, -.98, 1.24, .335, STONE, .012, steps=2) + spun([(.125, 0), (.125, .012), (.118, .018), (.03, .02), (.026, .034), (0, .036)], IVORY, -.98, 1.41, .385, "z", 30)
    for i in range(4):
        a = math.tau * i / 4 + .78
        q += spun([(.03, 0), (.03, .006), (.026, .008), (.024, .003), (0, .003)], ALUMINUM, -.98 + .078 * math.cos(a), 1.41 + .078 * math.sin(a), .403, "z", 16)
        q += [spun([(.018, 0), (.016, .01), (.009, .016), (0, .018)], RED, -.98 + .078 * math.cos(a), 1.41 + .078 * math.sin(a), .405, "z", 12), block(.03, .018, .01, -.98 + .078 * math.cos(a), 1.401 + .078 * math.sin(a), .411, "#9c4a34 r0.9", .002),
              block(.034, .008, .01, -.98 + .078 * math.cos(a), 1.406 + .078 * math.sin(a), .411, WHITE, .003), spun([(.022, .002), (.012, .006), (.007, .012), (0, .013)], CHROME, -.98 + .078 * math.cos(a), 1.41 + .078 * math.sin(a), .405, "z", 14)][i]
    q += block(.06, .08, .1, -.98, 1.15, .32, STONE, .004)
    q += plate(.5, .075, .008, -.98, 1.682, .352, IVORY, .003) + corner_screws(.5, .075, -.98, 1.682, .36, .012, r=.004) + [t for x in (-1.16, -.8) for t in block(.02, .1, .012, x, 1.6, .346, STEEL, .002)]
    return q


# --- On the benches and the walls

@physics
def chamber():
    q = [cut_out(rounded(.46, .42, .035, steps=4), .115, SAND, (0, .0745, 0), (-90, 0, 0), .008), cut_out(rounded(.44, .4, .03, steps=4), .01, BLACK, (0, .014, 0), (-90, 0, 0))]
    q += [t for x in (-.18, .18) for z in (-.16, .16) for t in spun([(0, 0), (.018, 0), (.014, .012), (0, .012)], RUBBER, x, 0, z, "y", 10)]
    q += spun([(.205, .13), (.205, .14), (.196, .146), (.188, .15), (.188, .188), (.182, .194), (.168, .194), (.166, .186)], ALUMINUM, 0, 0, 0, "y", 40)
    q += spun([(.16, .262), (.176, .262), (.18, .266), (.18, .272), (.174, .277), (.164, .277), (.158, .272), (.16, .262)], ALUMINUM, 0, 0, 0, "y", 40)
    for i in range(6):  # Rods that clamp the glass
        a = math.tau * (i + .5) / 6
        x, z = .19 * math.cos(a), .19 * math.sin(a)
        q += spun([(.0035, .14), (.0035, .285), (0, .285)], STEEL, x, 0, z, "y", 6) + spun([(.009, 0), (.009, .008), (0, .009)], BRASS, x, .272, z, "y", 8)
        q += block(.026, .004, .012, x * .95, .268, z * .95, STEEL, 0, (0, -math.degrees(a), 0))
    # The lamp in its finned house
    q += [cut_out(rounded(.09, .1, .02, steps=3), .15, BLACK, (.275, .19, -.06), r=.004)] + [t for i in range(6) for t in [cut_out(rounded(.106, .116, .024, steps=2), .004, BLACK, (.275, .19, -.115 + .022 * i))]]
    q += block(.012, .05, .12, .226, .165, -.06, ALUMINUM, .002) + block(.004, .034, .1, .219, .173, -.06, "#fff3d8 r0.9 g1.4", 0) + spun([(0, .1), (.016, .1), (.016, .14), (0, .14)], STEEL, .275, 0, -.06, "y", 8)
    q += cable([(.275, .19, -.135), (.29, .1, -.2), (.2, .06, -.24), (.16, .05, -.215)], .004)
    q += spun([(.021, .13), (.021, .134), (.016, .138), (.015, .15), (0, .151)], BAKELITE, .2, 0, .18, "y", 14)
    q += plate(.13, .034, .003, -.05, .058, .2095, IVORY, 0) + corner_screws(.42, .1, 0, .03, .2095, .01, r=.004) + slots(.07, 4, .15, .05, .2095, .012, .004)
    return q + block(.16, .008, .024, -.255, .092, 0, STEEL, .002) + spun([(.014, 0), (.014, .012), (0, .012)], BRASS, .1, .08, .2095, "z", 12)


@physics
def pendulums():
    q = block(1.12, .024, .3, 0, .006, 0, OAK, .006, steps=2) + block(1.06, .026, .034, 0, .652, 0, OAK, .006, steps=2)
    q += [t for x in (-.5, .5) for z in (-.12, .12) for t in spun([(0, 0), (.014, 0), (.012, .007), (0, .007)], RUBBER, x, 0, z, "y", 8)]
    for x in (-.515, .515):
        q += [ease(profile([(-.09, .03), (.09, .03), (.075, .05), (.03, .12), (.018, .24), (.017, .655), (-.017, .655), (-.018, .24), (-.03, .12), (-.075, .05)], .026, OAK, (x, 0, 0), closed=True), .004)]
        q += spun([(.009, 0), (.009, .004), (0, .005)], BRASS, x + (.013 if x > 0 else -.013), .66 - .002, 0, "x" if x > 0 else "-x", 10)
    for i in range(12):
        x = (i / 11 - .5) * .92
        q += spun([(.007, .678), (.005, .682), (.003, .684), (.006, .692), (0, .698)], BRASS, x, 0, 0, "y", 8) + spun([(.004, 0), (.002, .012)], BRASS, x, .643, 0, "y", 6)
    return q + plate(.16, .012, .002, 0, .012, .15, BRASS, 0)


@physics
def newton():
    q = [cut_out(rounded(.27, .17, .012, steps=3), .02, "#1c1512 r0.25", (0, .014, 0), (-90, 0, 0), .004)] + [t for x in (-.11, .11) for z in (-.065, .065) for t in spun([(0, 0), (.008, 0), (.008, .005), (0, .005)], RUBBER, x, 0, z, "y", 8)]
    for z in (-.055, .055):
        q += [tube([(-.12, .02, z), (-.12, .2, z), (-.113, .219, z), (-.095, .225, z), (.095, .225, z), (.113, .219, z), (.12, .2, z), (.12, .02, z)], .0042, CHROME, sides=8)]
        q += [t for x in (-.12, .12) for t in spun([(.009, .024), (.007, .03), (0, .03)], CHROME, x, 0, z, "y", 10)]
    return q


def clamp(x, y, z=0.):
    """A cast boss that holds one rod to another."""
    return block(.036, .034, .036, x, y - .017, z, BLACK, .006) + spun([(.004, 0), (.004, .02), (0, .02)], BRASS, x, y, z + .018, "z", 6) + block(.028, .008, .004, x, y - .004, z + .04, BRASS, .001)


@physics
def gyro():
    q = [cut_out(rounded(.56, .3, .02, steps=3), .024, OAK, (-.09, .02, 0), (-90, 0, 0), .005)] + [t for x in (-.33, .15) for z in (-.11, .11) for t in spun([(0, 0), (.014, 0), (.012, .009), (0, .009)], RUBBER, x, 0, z, "y", 8)]
    q += spun([(0, .032), (.055, .032), (.055, .04), (.045, .048), (.018, .056), (.015, .085), (0, .085)], BLACK, -.33, 0, 0, "y", 18)
    q += rod((-.33, .05, 0), (-.33, .8, 0), .0085, CHROME) + rod((-.38, .76, 0), (.02, .76, 0), .007, CHROME) + clamp(-.33, .76)
    return q + [tube([(0, .754, 0), (0, .735, .006), (.006, .727, 0), (0, .72, -.006), (-.004, .727, 0)], .002, BRASS, sides=5)] + rod((0, .5, 0), (0, .73, 0), .0011, "#d8d2c0 r0.9", 4)


@physics
def wheel():
    """Its axle lies along x."""
    turned_ = lambda outline, finish, n=36: [lathe(outline, finish, (0, 0, 0), (0, 0, -90), n)]
    q = turned_([(.163, -.011), (.174, -.012), (.183, -.006), (.185, 0), (.183, .006), (.174, .012), (.163, .011)], RUBBER) + turned_([(.166, -.011), (.158, -.012), (.151, -.007), (.151, .007), (.158, .012), (.166, .011)], CHROME)
    q += turned_([(0, -.034), (.008, -.034), (.008, -.027), (.022, -.026), (.022, -.021), (.011, -.017), (.011, .017), (.022, .021), (.022, .026), (.008, .027), (.008, .034), (0, .034)], ALUMINUM, 16)
    for i in range(16):
        a, side = math.tau * i / 16, 1 if i % 2 else -1
        b_ = a + (.32 if i % 4 < 2 else -.32) * 1.6
        q += rod((side * .023, .019 * math.cos(b_), .019 * math.sin(b_)), (side * .002, .153 * math.cos(a), .153 * math.sin(a)), .0011, CHROME, 4)
    return q


@physics
def fall():
    q = [cut_out(rounded(.74, .25, .012, steps=2), .022, OAK, (.14, .017, 0), (-90, 0, 0), .005)] + [t for x in (-.19, .47) for z in (-.09, .09) for t in spun([(0, 0), (.014, 0), (.012, .007), (0, .007)], RUBBER, x, 0, z, "y", 8)]
    q += spun([(0, .028), (.042, .028), (.042, .036), (.03, .046), (.014, .052), (0, .052)], BLACK, 0, 0, -.085, "y", 16) + rod((0, .04, -.085), (0, .76, -.085), .009, CHROME)
    q += clamp(0, .66, -.085) + rod((0, .66, -.09), (0, .66, -.05), .012, BRASS) + hoop(.048, .66, .006, BRASS, n=20, sides=6)
    x, tone = .42, GRAY  # A rotary pump: oil case, pump head and motor
    q += block(.2, .02, .17, x, .028, 0, tone, .004) + block(.115, .13, .13, x + .035, .045, -.012, tone, .014, steps=2) + spun([(0, 0), (.05, 0), (.055, .008), (.055, .1), (.045, .112), (0, .112)], tone, x - .012, .1, -.012, "-x", 18)
    q += [t for i in range(5) for t in spun([(.054, 0), (.061, .001), (.061, .004), (.054, .005)], tone, x - .035 - .016 * i, .1, -.012, "-x", 18)]
    q += spun([(.012, 0), (.012, .02), (.018, .022), (.018, .034), (0, .036)], BRASS, x + .07, .173, -.03, "y", 10) + spun([(.02, 0), (.02, .004), (.015, .006), (.014, .002), (0, .002)], ALUMINUM, x + .075, .09, .053, "z", 14)
    q += rod((x, .12, .03), (x, .2, .06), .01, BRASS) + spun([(0, -.03), (.03, -.03), (.056, -.01), (.058, .0), (0, 0)], BLACK, x, .2, .085, "z", 20)
    q += cable([(x - .02, .17, -.03), (.32, .23, -.06), (.22, .12, -.07), (.12, .06, -.1), (.03, .1, -.12), (.03, .5, -.115), (.01, .62, -.1), (0, .66, -.08)], .008, "#7a3a2a r0.6")
    return q


@physics
def magnet():
    def pipe(x, mat):  # Open toward +Z
        out = [(.03 * math.cos(math.radians(a)), .03 * math.sin(math.radians(a))) for a in range(118, 423, 20)]
        inner = [(.0245 * math.cos(math.radians(a)), .0245 * math.sin(math.radians(a))) for a in range(418, 117, -20)]
        return [cut_out([(a, -b_) for a, b_ in out + inner], .98, mat, (x, .61, 0), (-90, 0, 0))]
    q = [cut_out(rounded(.38, .16, .01, steps=2), .086, OAK, (0, .047, 0), (-90, 0, 0), .006)] + block(.3, .008, .1, 0, .09, 0, "#5c6b52 r0.9", .002)
    q += rod((0, .09, -.045), (0, 1.06, -.045), .0085, CHROME) + pipe(-.09, "#cfc8b2 r0.35") + pipe(.09, "#b0713c r0.3 m0.95")
    for y in (.3, .9):
        q += rod((-.13, y, -.045), (.13, y, -.045), .006, CHROME) + clamp(0, y, -.045) + [tube([(x + a, y, z - .0) for a, z in arc(.034, 150, 390, 12)], .003, STEEL, sides=5) for x in (-.09, .09)]
    return q


@physics
def double():
    """A dished board on the wall with a scale of degrees round it."""
    q = spun([(0, .008), (.47, .008), (.485, .012), (.492, .02), (.503, .024), (.515, .021), (.52, .012), (.52, 0)], ALUMINUM, 0, 0, 0, "z", 56) + spun([(0, .0105), (.478, .0105)], BLACK, 0, 0, 0, "z", 56)
    for i in range(36):
        a = math.tau * i / 36
        long = .03 if i % 3 == 0 else .016
        c, s = math.cos(a), math.sin(a)
        q += [solid([(c * r - s * t, s * r + c * t, .0112) for r, t in ((.466, -.0015), (.466, .0015), (.466 - long, .0015), (.466 - long, -.0015))], [(0, 1, 2, 3)], WHITE, close=False, smooth=10)]
    q += [t for a in (45, 135, 225, 315) for t in spun([(.011, 0), (.011, .005), (0, .007)], STEEL, .503 * math.cos(math.radians(a)), .503 * math.sin(math.radians(a)), .023, "z", 6)]
    return q + spun([(.034, .01), (.034, .016), (.02, .02), (.016, .026), (0, .026)], BRASS, 0, 0, 0, "z", 18)


@physics
def rule():
    q = [cut_out(rounded(.92, .18, .012, steps=2), .02, OAK, (0, .012, 0), (-90, 0, 0), .005)]
    return q + [ease(profile([(.075, .02), (.075, .034), (.052, .066), (-.04, .168), (-.056, .165), (-.066, .02)], .022, OAK, (x, 0, 0), closed=True), .003) for x in (-.36, .36)] + [t for x in (-.4, .4) for z in (-.06, .06) for t in spun([(.006, 0), (.005, .003), (0, .003)], BRASS, x, .022, z, "y", 8)]


@physics
def spectra():
    x, y = .12, .25
    q = [cut_out(rounded(.86, .24, .012, steps=2), .026, BAKELITE, (0, .015, 0), (-90, 0, 0), .005)]
    q += block(.12, .095, .11, -.27, .028, .02, BLACK, .008, steps=2) + slots(.07, 3, -.27, .05, .075, .012, .004) + spun([(.016, 0), (.012, .012), (.01, .014)], WHITE, -.27, .123, .02, "y", 12)
    q += spun([(.01, 0), (.012, .003), (.016, .016), (.016, .026), (0, .03)], BAKELITE, -.27, .315, .02, "y", 12) + rod((-.33, .1, -.02), (-.33, .36, -.02), .006, CHROME) + rod((-.33, .335, -.02), (-.275, .335, .015), .004, CHROME) + clamp(-.33, .335, -.02)[:1]
    q += cable([(-.27, .345, .02), (-.29, .38, .01), (-.35, .34, -.05), (-.34, .15, -.06), (-.3, .1, -.04)], .003, RED)
    q += spun([(0, .028), (.035, .028), (.035, .034), (.012, .042), (.012, .17), (.034, .178), (.036, .19), (0, .19)], ALUMINUM, -.17, 0, .02, "y", 18)
    q += [solid([(-.17 + a, .191 + h, .02 + b_) for h in (0, .06) for a, b_ in ((-.03, -.018), (.03, -.018), (0, .034))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], "#cfe0e4 r0.05 a0.3", smooth=10)]
    q += [cut_out(rounded(.54, .25, .012, steps=2), .035, BLACK, (x, y - .012, .008), r=.004, holes=[rounded(.48, .175, .006, 0, .012, steps=2)])] + plate(.5, .19, .004, x, y - .095, .002, "#060606 r0.9", 0)
    q += block(.56, .012, .06, x, y + .114, .026, BLACK, .003) + [t for dx in (-.22, .22) for t in block(.024, .11, .02, x + dx, .028, .005, STEEL, .002)]
    return q + [ease(profile([(.05, .028), (.1, .028), (.085, .115), (.065, .115)], .25, IVORY, (x, 0, 0), closed=True), .002)]


@physics
def counter():
    """A Geiger counter to carry, its probe clipped to the side."""
    q = [cut_out(rounded(.112, .212, .018, steps=3), .082, SAND, (0, .046, 0), (-90, 0, 0), .005), cut_out(rounded(.117, .217, .02, steps=3), .02, "lab_model_enamel #a08c66", (0, .098, 0), (-90, 0, 0), .005), cut_out(rounded(.114, .214, .018, steps=3), .004, SHADOW, (0, .087, 0), (-90, 0, 0))]
    q += [tube([(0, .1, -.09), (0, .135, -.088), (0, .152, -.074), (0, .156, -.05), (0, .152, -.018), (0, .135, -.006), (0, .1, -.004)], .007, BLACK, sides=8, smooth=4)]
    q += [t for z in (-.09, -.004) for t in spun([(.012, 0), (.01, .004), (0, .004)], CHROME, 0, .107, z, "y", 10)]
    q += [t for z in (-.05, .05) for t in block(.006, .035, .012, .059, .052, z, CHROME, .001)] + [tube([(.077 + a, .07 + b_, z) for a, b_ in arc(.0165, 110, 430, 10)], .002, CHROME, sides=5) for z in (-.05, .05)]
    q += spun([(0, 0), (.011, 0), (.0135, .004), (.0135, .1), (.0145, .102), (.0145, .15), (.01, .156), (0, .156)], CHROME, .077, .07, -.085, "z", 14)
    q += cable([(.077, .07, .07), (.078, .062, .1), (.055, .035, .125), (.015, .03, .122), (0, .034, .106)], .0036, RUBBER) + spun([(.009, 0), (.009, .008), (.006, .012), (0, .012)], BRASS, 0, .034, .104, "z", 10)
    q += plate(.05, .02, .0015, -.02, .055, .106, IVORY, 0) + spun([(.012, 0), (.012, .006), (.009, .012), (0, .012)], BAKELITE, .036, .066, .106, "z", 12)
    return q + [t for s in (-1, 1) for t in block(.004, .03, .012, s * .0585, .08, .07 if s < 0 else -.08, CHROME, .001)]


# --- The centrifuge

@physics
def centrifuge():
    q = spun([(2.86, 0), (2.85, .01), (0, .01)], "lab_model_enamel #5c5d57", 0, 0, 0, "y", 64) + [lathe([(2.7, .0105), (2.75, .0105)], YELLOW, sides=64)]
    q += [lathe([(.9, .0), (.9, .035), (.86, .05), (.8, .05), (.74, .06), (.66, .09), (.56, .2), (.5, .42), (.46, .7), (.45, .88), (.47, .93), (.53, .95), (.53, .99), (.5, 1.0), (.5, 1.06), (.52, 1.065), (.52, 1.1), (.49, 1.13), (.3, 1.15), (0, 1.15)], SAND, sides=36)]
    q += [lathe([(.523, 1.066), (.528, 1.07), (.528, 1.095), (.523, 1.099)], ALUMINUM, sides=36)]
    for i in range(12):
        a = math.tau * i / 12
        q += spun([(.026, 0), (.026, .008), (.02, .008), (.02, .03), (.01, .032), (.01, .045), (0, .045)], STEEL, .845 * math.cos(a), .048, .845 * math.sin(a), "y", 6)
        if i % 2:  # Webs up the pedestal
            q += place([ease(cut_out([(.45, .05), (.79, .05), (.79, .075), (.6, .24), (.535, .5), (.49, .86), (.42, .86)], .022, SAND, r=0), .003)], turn=(0, -math.degrees(a), 0))
    # The motor and its gears, on the side away from the gate
    q += block(.36, .05, .56, -.5, .045, .74, STONE, .006) + spun([(0, 0), (.13, 0), (.155, .02), (.155, .1), (.165, .1), (.165, .12), (.155, .12), (.155, .36), (.14, .39), (.05, .4), (0, .4)], GRAY, -.5, .27, .62, "z", 28)
    q += place([t for i in range(8) for t in place(block(.01, .345, .22, 0, -.1725, 0, GRAY, .002), turn=(0, 0, 22.5 * i))], (-.5, .27, .86))
    q += block(.3, .3, .16, -.45, .1, .56, SAND, .02, steps=2) + block(.12, .1, .12, -.5, .42, .86, BLACK, .008) + cable([(-.5, .5, .86), (-.56, .56, .95), (-.66, .3, 1.15), (-.74, .03, 1.3), (-1.2, .03, 2.1), (-1.5, .03, 2.45)], .018, RUBBER, 5, 8)
    # The rail, open at the gate
    for y, bar, tone in ((1.06, .022, YELLOW), (.6, .014, ALUMINUM), (.33, .014, ALUMINUM)):
        q += hoop(2.9, y, bar, tone, 11.5, 348.5, 48, 8 if y > 1 else 5)
    q += [solid([(r * x, y, r * z) for x, z in arc(1, 11.5, 348.5, 64) for r, y in ((2.898, .02), (2.898, .14), (2.904, .14), (2.904, .02))], [(i * 4 + k, (i + 1) * 4 + k, (i + 1) * 4 + (k + 1) % 4, i * 4 + (k + 1) % 4) for i in range(64) for k in range(3)], STEEL, smooth=30)]
    for i in range(1, 14):
        a = math.radians(11.5 + 337 * i / 14)
        x, z = 2.9 * math.cos(a), 2.9 * math.sin(a)
        q += spun([(.0225, 0), (.0225, 1.04)], ALUMINUM, x, 0, z, "y", 10) + flange(x, 0, z, .06, STEEL, 3) + spun([(.026, 1.03), (.03, 1.045), (.03, 1.075), (.02, 1.086), (0, 1.088)], YELLOW, x, 0, z, "y", 10)
    # The gate: two posts, and a bar with stripes
    for z in (-.72, .72):
        low = .012
        for i, top in enumerate((.22, .34, .5, .62, .78, .9, 1.27)):
            q += spun([(.047, low), (.047, top)], MAGENTA if i % 2 else YELLOW, 2.95, 0, z, "y", 20)
            low = top
        q += spun([(.047, 1.27), (.042, 1.285), (0, 1.287)], YELLOW, 2.95, 0, z, "y", 20) + flange(2.95, 0, z, .09, STEEL, 6) + rod((2.9, 1.06, z * .8), (2.95, 1.06, z), .022, YELLOW)
    for y, r, tone in ((.445, .024, YELLOW), (.175, .015, ALUMINUM)):
        q += rod((2.945, y, -.68), (2.945, y, .68), r, tone, 12)
    q += [t for i in range(5) for t in rod((2.945, .445, -.55 + .25 * i), (2.945, .445, -.45 + .25 * i), .0245, MAGENTA, 12)]
    q += [t for z in (-.64, .64) for t in spun([(.03, -.03), (.03, .03), (0, .03)], STEEL, 2.945, .445, z, "y", 12)]
    q += [t for z in (-.09, .09) for t in block(.01, .44, .022, 2.952, .445, z, STEEL, 0)]  # What the sign on the gate hangs from
    q += block(.1, .17, .13, 3.03, 1.045, -.72, IVORY, .012, steps=2) + [cut_out(rounded(.1, .1, .02, steps=3), .006, YELLOW, (3.082, 1.13, -.72), (0, 90, 0), .001)] + spun([(.018, 0), (.018, .012), (.034, .014), (.036, .02), (.03, .03), (.012, .036), (0, .037)], RED, 3.084, 1.13, -.72, "x", 22)
    q += rod((3.02, 1.05, -.72), (3.02, .03, -.72), .01, STEEL) + spun([(.05, 0), (.05, .01), (.034, .02), (.034, .04), (0, .04)], STEEL, 2.95, 1.28, .72, "y", 18)
    # The step, with a ribbed tread
    q += block(.3, .16, .7, 2.56, .01, 0, STONE, .012, steps=2) + block(.285, .008, .68, 2.56, .168, 0, RUBBER, .003) + [t for i in range(8) for t in block(.008, .004, .66, 2.45 + .031 * i, .175, 0, RUBBER, 0)] + block(.01, .03, .7, 2.7125, .14, 0, YELLOW, .002)
    # The cables come down from the ceiling to the slip rings on the mast
    return q + spun([(0, 2.31), (.05, 2.31), (.06, 2.33), (.06, 2.4), (.03, 2.42), (.022, 2.44), (.022, 3.4), (.05, 3.41), (.13, 3.46), (.15, 3.49), (.15, 3.5)], BLACK, 0, 0, 0, "y", 20)


@physics
def arm():
    """Turns about 0. The cab hangs at x 1.72 between the prongs."""
    y = 1.35
    q = [lathe([(0, 1.17), (.44, 1.17), (.44, 1.2), (.4, 1.22), (.3, 1.23), (.27, 1.26), (.27, 1.44), (.29, 1.46), (.29, 1.49), (.24, 1.52), (.12, 1.56), (.085, 1.62), (.07, 1.9), (.07, 2.02), (.1, 2.05), (.1, 2.1), (.09, 2.12), (.09, 2.25), (.075, 2.27), (0, 2.27)], IVORY, sides=32)]
    q += [t for i in range(4) for t in [lathe([(.09, 2.135 + .03 * i), (.097, 2.138 + .03 * i), (.097, 2.15 + .03 * i), (.09, 2.153 + .03 * i)], COPPER, sides=24)]]
    q += [t for i in range(12) for a in (math.tau * (i + .5) / 12,) for t in spun([(.014, 0), (.014, .012), (0, .012)], STEEL, .37 * math.cos(a), 1.222, .37 * math.sin(a), "y", 6)]
    outline = [(-1.72, y - .075), (-.45, y - .13), (.35, y - .13), (.86, y - .1), (.86, y + .1), (.35, y + .13), (-.45, y + .13), (-1.72, y + .075)]
    holes = [circle(r, x, y, 18) for x, r in ((-1.1, .05), (-.88, .06), (-.65, .07), (-.42, .075), (.42, .075), (.64, .065))]
    for z in (-.115, .115):  # The beam: two plates with holes to lighten them, under flanges
        q += [cut_out(outline, .012, IVORY, (0, 0, z), holes=holes)]
        q += [cut_out(circle(r + .012, x, y, 18), .02, IVORY, (0, 0, z), holes=[circle(r, x, y, 18)]) for x, r in ((-1.1, .05), (-.88, .06), (-.65, .07), (-.42, .075), (.42, .075), (.64, .065))]
    for flip in (1, -1):
        edge = [(-1.72, .075), (-.45, .13), (.35, .13), (.86, .1)]
        q += [ease(solid([(x, y + flip * (h + t), z) for z in (-.15, .15) for t in (0, .012) for x, h in edge], [(i, i + 1, i + 9, i + 8) for i in range(3)] + [(i + 4, i + 5, i + 13, i + 12) for i in range(3)] + [(i + k, i + k + 1, i + k + 5, i + k + 4) for k in (0, 8) for i in range(3)] + [(0, 4, 12, 8), (3, 7, 15, 11)], IVORY, smooth=20), .002)]
    q += block(.13, .22, 1.66, .92, y - .11, 0, IVORY, .014, steps=2) + [t for z in (-.42, .42) for t in block(.134, .12, .2, .92, y - .06, z, STONE, .003)]
    for z in (-.795, .795):  # Prongs, bearings and stays
        s = 1 if z > 0 else -1
        q += [cut_out([(.86, y - .11), (1.0, y - .11), (1.5, y - .085), (1.68, y - .125), (1.79, y - .115), (1.845, y - .05), (1.845, y + .05), (1.79, y + .115), (1.68, y + .125), (1.5, y + .085), (1.0, y + .11), (.86, y + .11)], .05, IVORY, (0, 0, z), r=.006)]
        way = "z"
        cap = spun([(.105, 0), (.105, .02), (.095, .028), (.05, .032), (.045, .045), (0, .046)], ALUMINUM, 0, 0, 0, "z", 26) + [t for i in range(6) for t in spun([(.009, 0), (.009, .01), (0, .01)], STEEL, .078 * math.cos(math.tau * i / 6), .078 * math.sin(math.tau * i / 6), .024, "z", 6)]
        q += place(cap, (1.72, y, z + s * .024), (0, 0 if s > 0 else 180, 0)) + spun([(.05, -.045), (.05, .045)], STEEL, 1.72, y, z - s * .05, "z", 16)
        for i in range(4):
            q += [cut_out([(1.06 + .09 * i, y - .1), (1.105 + .09 * i, y - .098), (1.155 + .09 * i, y + .094), (1.11 + .09 * i, y + .096)], .0525, MAGENTA if i % 2 else YELLOW, (0, 0, z))]
        q += rod((.05, 2.06, s * .03), (1.58, y + .09, z * .985), .009, STEEL, 6) + spun([(.012, -.06), (.012, .06), (0, .06)], STEEL, 0, 0, 0, "y", 8)
        q[-1].matrix_world = Matrix.Translation(game(1.5, y + .127, z * .935)) @ turned(0, -s * 26, 66)
        q += rod((-.05, 2.06, s * .03), (-1.45, y + .1, s * .11), .009, STEEL, 6)
    for i in range(6):  # The weights
        q += [cut_out(rounded(.52, .52, .05, steps=3), .056, (STEEL, GRAY)[i % 2], (-1.4 - .06 * i, y, 0), (0, 90, 0), .005)]
    q += [t for a in (-.17, .17) for b_ in (-.17, .17) for t in spun([(0, 0), (.022, 0), (.022, .02), (.012, .022), (.012, .4), (.022, .402), (.022, .42), (0, .42)], CHROME, -1.35, y + a, b_, "-x", 6)] + spun([(.05, 0), (.05, .03), (.03, .05), (0, .05)], ALUMINUM, -1.72, y, 0, "-x", 16)
    q += block(.05, .04, .2, -1.02, y - .02, .22, IVORY, .005)
    return q


@physics
def cab():
    """Its floor is y 0. It faces -Z, and +X is outward, where the door is."""
    skin, lining, inside = SAND, "lib_model_cloth #c3b795", "#33383a r0.5"
    X, Z, R, H = .5, .69, .1, 1.5
    q = [cut_out(rounded(X * 2, Z * 2, R, steps=5), .06, skin, (0, .03, 0), (-90, 0, 0), .012), cut_out(rounded(X * 2, Z * 2, R, steps=5), .05, skin, (0, H - .025, 0), (-90, 0, 0), .018)]
    q += [cut_out(rounded(X * 2 - .08, Z * 2 - .08, R * .7, steps=4), .006, RUBBER, (0, .062, 0), (-90, 0, 0)), cut_out(rounded(X * 2 - .09, Z * 2 - .09, R * .7, steps=4), .004, lining, (0, 1.448, 0), (-90, 0, 0))]
    for sx in (-1, 1):  # Round corners
        for sz in (-1, 1):
            out = [(sx * (X - R + R * math.cos(a)), sz * (Z - R + R * math.sin(a))) for a in [math.pi / 2 * i / 6 for i in range(7)]]
            in_ = [(sx * (X - R + (R - .03) * math.cos(a)), sz * (Z - R + (R - .03) * math.sin(a))) for a in [math.pi / 2 * i / 6 for i in range(7)]][::-1]
            n = 14
            ring_ = out + in_
            q += [solid([(x, y, z) for y in (.05, 1.455) for x, z in ring_], [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], skin, smooth=35)]
    for sz in (-1, 1):
        q += [cut_out([(-X + R, .05), (X - R, .05), (X - R, 1.455), (-X + R, 1.455)], .03, skin, (0, 0, sz * (Z - .015)))]
        side = [t for y in (.24, 1.2) for t in block(.86, .035, .014, 0, y, .005, DUN, .005)]  # Ribs, and the plate that the trunnion turns in
        side += [cut_out([(-.15, .8), (.15, .8), (.19, .95), (.15, 1.1), (-.15, 1.1), (-.19, .95)], .016, DUN, (0, 0, .008), r=.003)] + spun([(.115, .014), (.115, .024), (.105, .03), (0, .03)], ALUMINUM, 0, .95, 0, "z", 26)
        side += [t for i in range(8) for t in spun([(.0085, .026), (.0085, .036), (0, .036)], STEEL, .09 * math.cos(math.tau * i / 8), .95 + .09 * math.sin(math.tau * i / 8), 0, "z", 6)]
        side += [t for x in (-.36, .36) for y in (.12, .46, .68, 1.34) for t in spun([(.006, 0), (.004, .0025), (0, .003)], STEEL, x, y, 0, "z", 6)]
        side += louvers(.26, 6, 0, .42, 0, skin)
        q += place(side, (0, 0, sz * Z), (0, 0 if sz > 0 else 180, 0))
    # The inner side has a window beside the head, the outer side the door's opening
    w0, w1, y0, y1 = -.4, .3, .98, 1.27
    q += [cut_out([(-Z + R, .05), (Z - R, .05), (Z - R, 1.455), (-Z + R, 1.455)], .03, skin, (-X + .015, 0, 0), (0, 90, 0), holes=[rounded(w1 - w0, y1 - y0, .05, -(w0 + w1) / 2, (y0 + y1) / 2, 4)])]
    q += [cut_out(rounded(w1 - w0 + .05, y1 - y0 + .05, .07, -(w0 + w1) / 2, (y0 + y1) / 2, 4), .046, RUBBER, (-X + .015, 0, 0), (0, 90, 0), .006, [rounded(w1 - w0 - .01, y1 - y0 - .01, .045, -(w0 + w1) / 2, (y0 + y1) / 2, 4)])]
    q += [cut_out([(-Z + R, .05), (Z - R, .05), (Z - R, 1.455), (-Z + R, 1.455)], .03, skin, (X - .015, 0, 0), (0, 90, 0), holes=[rounded(.85, 1.26, .06, 0, .735, 4)])]
    q += [cut_out(rounded(.86, 1.27, .065, 0, .735, 4), .012, RUBBER, (X - .03, 0, 0), (0, 90, 0), .003, [rounded(.82, 1.23, .05, 0, .735, 4)])]
    for x, z in ((-.3, -.45), (.3, -.45), (-.3, .45), (.3, .45)):  # Eyes to lift it by
        q += [tube([(x + .022 * math.cos(a), H + .02 + .022 * math.sin(a), z) for a in [math.pi * k / 8 - .1 for k in range(9)]], .006, STEEL, sides=6)] + block(.07, .008, .03, x, H - .002, z, STEEL, .002)
    q += block(.3, .07, .36, 0, H - .004, 0, skin, .02, steps=2) + place(slots(.24, 4, 0, .016, .181, .011, .005), (0, H - .004, 0))
    # Inside: the board, its hood, the lamp bar, and a box for the feet
    q += place([cut_out(rounded(.82, .5, .03, steps=3), .04, inside, (0, .25, 0), r=.006)] + corner_screws(.82, .5, 0, 0, .02, .02), (0, .8, -.632), (-6, 0, 0))
    q += [ease(profile([(-.655, 1.33), (-.54, 1.315), (-.53, 1.3), (-.56, 1.295), (-.655, 1.3)], .84, inside, closed=True), .004)]
    q += [cut_out(rounded(.84, .32, .02, steps=2), .09, inside, (0, .62, -.615), r=.008)] + block(.4, .02, .2, 0, .12, -.5, ALUMINUM, .004, (25, 0, 0))
    q += block(.02, .5, .05, -.43, .76, -.4, inside, .004)
    # The seat, buttoned, with a harness
    q += block(.44, .28, .36, 0, .06, .28, inside, .02, steps=2) + block(.47, .06, .45, 0, .34, .255, LEATHER + "#4a3120", .02, steps=2) + cushion(.46, .44, .06, LEATHER + "#5a3d2a", (0, .4, .255), (-90, 0, 0), [(x, y) for x in (-.1, .1) for y in (-.1, .1)], (12, 12), .35)
    q += place(block(.45, .7, .06, 0, 0, -.04, LEATHER + "#4a3120", .02, steps=2) + cushion(.44, .68, .06, LEATHER + "#5a3d2a", (0, .35, -.012), buttons=[(x, y) for x in (-.1, .1) for y in (-.2, 0, .2)], parts=(12, 14), dip=.35), (0, .44, .55), (-8, 0, 0))
    q += place(cushion(.26, .16, .05, LEATHER + "#5a3d2a", buttons=[], parts=(8, 6)), (0, 1.19, .59), (-8, 0, 0)) + block(.26, .16, .05, 0, 1.11, .62, LEATHER + "#4a3120", .02, (-8, 0, 0))
    for s in (-1, 1):
        q += [solid([(s * .12 + a, y, z) for y, z in ((1.1, .575), (1.0, .53), (.8, .5), (.6, .475), (.5, .455), (.47, .4), (.462, .3)) for a in (-.024, .024)], [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(6)], "lib_model_cloth #8d8465", close=False, smooth=60)]
        q += block(.056, .03, .008, s * .12, .69, .49, CHROME, .002, (-12, 0, 0))
        q[-3 + 1].data.materials[0].use_backface_culling = False
    q += block(.1, .02, .07, 0, .463, .3, CHROME, .004)
    q += block(.09, .44, .24, .3, .06, -.26, inside, .012, steps=2) + block(.02, .003, .16, .3, .5, -.26, SHADOW, 0)
    q += [cut_out(rounded(.3, .12, .02, steps=3), .012, ALUMINUM, (0, 1.442, 0), (-90, 0, 0), .003)] + block(.26, .003, .08, 0, 1.433, 0, "#fff3d8 r0.9 g1.6", 0)
    q += [t for x, y in ((-.36, 1.15), (.35, 1.23)) for t in block(.02, .02, .22, x, y, -.51, ALUMINUM, .003)]
    for i in range(4):  # Padding on the inner side
        q += cushion(.29, .32, .03, lining, (-.468, .3 + .36 * (i // 2), -.12 + .31 * (i % 2)), (0, 90, 0), [(0, 0)], (8, 8))
    q += [cut_out(rounded(.12, .1, .012, steps=2), .02, STONE, (-.28, .645, -.565), r=.003)] + slots(.085, 6, -.28, .61, -.555, .012, .005)
    return q


@physics
def cab_door():
    """Hinged on z 0, reaching to z 0.84."""
    outer = rounded(.83, 1.24, .055, -.42, .735, 4)
    hole = rounded(.46, .2, .045, -.42, 1.16, 4)
    q = [cut_out(outer, .03, SAND, (0, 0, 0), (0, 90, 0), .005, [hole])]
    q += [cut_out(rounded(.51, .25, .065, -.42, 1.16, 4), .044, RUBBER, (0, 0, 0), (0, 90, 0), .006, [rounded(.45, .19, .042, -.42, 1.16, 4)])]
    q += [t for y in (.32, .9) for t in block(.012, .035, .74, .017, y, .42, DUN, .004)]
    for i in range(8):  # Slanted stripes along the foot
        z = .06 + .09 * i
        q += [cut_out([(-z, .16), (-z - .045, .16), (-z - .095, .25), (-z - .05, .25)], .0315, MAGENTA if i % 2 else YELLOW, (0, 0, 0), (0, 90, 0))]
    q += [t for y in (.25, .95) for t in spun([(0, 0), (.015, 0), (.015, .12), (0, .12)], STEEL, .004, y, -.002, "y", 12)] + [t for y in (.27, .97) for t in block(.008, .08, .13, .018, y, .07, STEEL, .002)]
    q += [cut_out(rounded(.06, .12, .012, steps=2), .012, ALUMINUM, (.02, .76, .745), (0, 90, 0), .002)] + spun([(.014, 0), (.014, .03), (0, .03)], CHROME, .02, .76, .745, "x", 12) + [tube([(.045, .76, .745), (.05, .76, .7), (.046, .757, .62)], .009, CHROME, sides=8, smooth=3)]
    return q + spun([(.012, 0), (.012, .03), (0, .03)], CHROME, -.012, .76, .745, "-x", 10) + [tube([(-.04, .76, .745), (-.044, .76, .66)], .007, CHROME, sides=6)]


@physics
def bucket():
    """Hangs from y 0.42."""
    q = spun([(0, .004), (.084, .004), (.086, 0), (.09, .006), (.114, .196), (.119, .2), (.119, .206), (.114, .208), (.111, .2), (.106, .17)], STEEL, 0, 0, 0, "y", 26) + spun([(0, .17), (.108, .17)], "#3f5a60 r0.05 m0.2", 0, 0, 0, "y", 24)
    q += [lathe([(.097, .07), (.1, .072), (.1015, .08), (.099, .083)], STEEL, sides=26)] + [tube([(.117 * math.cos(math.pi * i / 12), .19 + .205 * math.sin(math.pi * i / 12), 0) for i in range(13)], .0038, ALUMINUM, sides=6)]
    return q + [t for x in (-.118, .118) for t in block(.008, .035, .024, x, .17, 0, STEEL, .002)] + block(.026, .03, .026, 0, .392, 0, BLACK, .004)


if __name__ == "__main__":
    run(sys.argv[1:])
