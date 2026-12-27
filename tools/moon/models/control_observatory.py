#!/usr/bin/env python3
"""Sculpts the moon base's telescope, darkroom and study, and the dish, array and floodlights outside.

  python3 tools/moon/models/control_observatory.py [NAME...] [--look]

As control_room.py, whose helpers it uses. The telescope's moving parts are nodes of their own:
fork turns, tube tilts in it. See control_telescope.gd.
"""
from control_room import *

MADE.clear()
sheet.main = "scope"
CREAM_CARD = "moon_canvas #e6dfc9"
BROWN = "#4a2814 r0.12 a0.92"


def model(make):
    MADE[make.__name__] = make
    return make


def gear(r, teeth, thick, color=STEEL, hole=.0, deep=.006, at=(0, 0, 0), turn=(0, 0, 0)):
    """A toothed wheel facing +Z."""
    line = []
    for i in range(teeth):
        for part, k in ((.0, r - deep), (.28, r - deep), (.42, r), (.72, r)):
            a = math.tau * (i + part) / teeth
            line.append((k * math.cos(a), k * math.sin(a)))
    return put([cut_out(line, thick, color, (0, 0, 0), holes=[circle(hole)] if hole else ())], at, turn)


def bolts(r, count, size=.008, at=(0, 0, 0), turn=(0, 0, 0)):
    """Hexagonal heads in a ring, facing +Z."""
    made = []
    for i in range(count):
        a = math.tau * (i + .5) / count
        made.append(lathe([(size, 0), (size, size * .8), (size * .8, size), (0, size)], STEEL, (r * math.cos(a), r * math.sin(a), 0), (90, 0, 0), 6, 20))
    return put(made, at, turn)


@model
def telescope():
    # The pier: cast iron, bolted down, with a door for its clockwork.
    pier = [lathe([(.40, 0), (.44, 0), (.44, .035), (.43, .045), (.30, .06), (.25, .09), (.215, .16), (.20, .30), (.175, 1.06), (.18, 1.09), (.215, 1.11), (.215, 1.15), (.24, 1.16), (.24, 1.22), (.23, 1.23), (.15, 1.23)], SAGE, sides=48, crease=30), *bolts(.375, 12, .014, (0, .045, 0), (-90, 0, 0)), lathe([(.2415, 1.175), (.2445, 1.18), (.2445, 1.2), (.2415, 1.205)], ORANGE, sides=48)]
    pier += put([cut_out(rounded(.17, .40, .02), .012, W, (0, 0, .006), r=.004), *screws(.17, .40, (0, 0, .012), .006, .014, 0), *put(label("CLOCK DRIVE", .013, kind="plate"), (0, .14, .012)), *put(louvers(.10, .10, 6, W), (0, .02, .012)), *put(latch(), (.05, -.13, .012))], (0, .62, .183), (-2, 0, 0))
    pier += [*put([box((.09, .20, .05), (0, -.10, 0), W, .012), *put(label("CONTROL ROOM", .0095), (0, .070, .0506)), *put(label("LIGHTS", .0095), (0, .054, .0506)), *put(toggle(True)[:2], (0, .0, .05)), *screws(.09, .20, (0, 0, .05), .004, .010)], (.27, 1.04, -.12), (0, 180, 0)), box((.12, .03, .03), (.215, 1.02, -.09), STEEL, .004), *cable([(.27, .94, -.10), (.28, .8, -.10), (.24, .5, -.12), (.30, .12, -.16), (.36, .055, -.20), (.50, .010, -.40), (.7, .010, -.9)], .009), *put(plug(), (.27, .945, -.095), (90, 0, 0))]
    # A hand paddle on its hook
    pier += put([box((.055, .15, .032), (0, -.075, 0), CHAR, .012, steps=3), *[t for k, (x, y) in enumerate(((0, .045), (0, -.005), (-.016, .02), (.016, .02))) for t in put([lathe([(.0065, 0), (.0065, .004), (.005, .006), (0, .006)], ORANGE if k > 3 else "moon_enamel #e4e5dc", turn=(90, 0, 0), sides=14)], (x, y, .032))], *put(label("SLOW MOTION", .006), (0, -.04, .0326)), tube([(0, .075, .015), (0, .09, .015), (0, .1, .0)], .004, STEEL, sides=6)], (-.215, 1.0, -.06), (0, 200, 0)) + cable([(-.22, .925, -.065), (-.25, .78, -.10), (-.21, .66, -.06), (-.18, .74, -.03), (-.17, .95, .0)], .005)
    # The azimuth wheel, its worm and motor
    turnable = [lathe([(.15, 1.235), (.285, 1.235), (.285, 1.262), (.15, 1.262)], AL, sides=64), put([quad_ring(sheet.rect("circle", "360:72:6", .30, .30, dots=.6), .17, .283)], (0, 1.2625, 0), (-90, 0, 0))[0]] + gear(.300, 120, .018, STEEL, at=(0, 1.246, 0), turn=(90, 0, 0), deep=.007)
    drive_ = [box((.09, .07, .16), (.33, 1.205, .02), SAGE_D, .010), tube([(.312, 1.246, -.12), (.312, 1.246, .14)], .017, STEEL, sides=14), *[lathe([(.0175, 0), (.020, .003), (.0175, .006)], STEEL, (.312, 1.246, -.045 + i * .010), (90, 0, 0), 14) for i in range(9)], lathe([(.042, 0), (.042, .10), (.036, .11), (0, .11)], CHAR, (.335, 1.235, .10), (90, 0, 0), 24), *put([lathe([(.0, 0), (.036, 0), (.040, .004), (.040, .012), (.036, .016), (0, .016)], AL, turn=(90, 0, 0), sides=32), lathe([(.006, .016), (.006, .034), (.008, .038), (0, .040)], BLACK, (.024, 0, 0), (90, 0, 0), 12)], (.312, 1.246, -.12), (0, 180, 0)), box((.10, .02, .12), (.29, 1.185, .02), STEEL, .004)]
    # The fork turns on it
    line = [(-.15, 1.29), (-.15, 1.38), (-.105, 1.46), (-.085, 1.72), (-.10, 1.80), (-.075, 1.885), (0, 1.91), (.075, 1.885), (.10, 1.80), (.085, 1.72), (.105, 1.46), (.15, 1.38), (.15, 1.29)]
    fork = [lathe([(.0, 1.262), (.22, 1.262), (.23, 1.27), (.23, 1.30), (.21, 1.315), (0, 1.315)], W, sides=48), box((.58, .08, .27), (0, 1.29, 0), W, .02, steps=3)]
    for s in (-1, 1):
        fork += [side(softened(line, [.01, .02, .06, .05, .04, .04, .05, .04, .04, .05, .06, .02, .01]), .055, W, s * .262, .012), side(softened([(-.055, 1.45), (-.045, 1.68), (.045, 1.68), (.055, 1.45)], .02), .004, SAGE, s * .2905, .001), *put([lathe([(.066, 0), (.066, .02), (.055, .032), (.03, .036), (0, .036)], AL, turn=(90, 0, 0), sides=36), *bolts(.047, 6, .006, (0, 0, .028))], (s * .289, 1.80, 0), (0, 90 * s, 0))]
        fork += put(bolts(.0, 1, .009), (s * .2905, 1.36, .09), (0, 90 * s, 0)) + put(bolts(.0, 1, .009), (s * .2905, 1.36, -.09), (0, 90 * s, 0))
    fork += [box((.05, .05, .02), (-.225, 1.63, .19), STEEL, .004)] # The pointer of the altitude circle
    # The tube, along +Z from the mount; it is made in place and hangs in the fork at MOUNT.
    long = lambda outline, color, sides=48, crease=30: lathe(outline, color, turn=(90, 0, 0), sides=sides, crease=crease)
    tube_ = [long([(.0, -.72), (.095, -.72), (.105, -.71), (.112, -.68), (.112, -.60), (.124, -.585), (.124, -.54), (.130, -.53), (.130, -.24), (.165, -.20), (.172, -.19), (.172, -.15), (.1655, -.145), (.1655, 1.60), (.170, 1.605), (.170, 1.63), (.195, 1.65), (.195, 2.02), (.188, 2.02), (.186, 1.70)], W)]
    for z, r, w_, c in ((-.555, .127, .016, AL), (-.38, .1325, .012, ORANGE), (-.10, .1695, .02, AL), (.36, .1695, .02, AL), (.84, .1675, .014, ORANGE), (1.22, .1685, .018, AL), (1.99, .1965, .016, ORANGE)):
        tube_.append(long([(r - .006, z), (r, z + .001), (r, z + w_ - .001), (r - .006, z + w_)], c))
    tube_ += [t for z in (-.09, .37, 1.229) for t in ring_of_screws(.1695, z, 12)]
    # The cradle with its trunnions, altitude circle and gear
    tube_ += [long([(.168, -.055), (.190, -.055), (.194, -.05), (.194, .05), (.190, .055), (.168, .055)], AL), *[lathe([(.05, 0), (.05, .055), (.035, .06)], STEEL, (s * .185, 0, 0), (0, 0, -90 * s), 28) for s in (-1, 1)], *[box((.045, .035, .11), (s * .0, .178 * k - .0175, 0), AL, .006) for s in (0,) for k in (-1, 1)]]
    tube_ += put([lathe([(.155, 0), (.155, .010), (.04, .010)], AL, turn=(90, 0, 0), sides=56), put([quad_ring(sheet.rect("circle", "360:72:6", .30, .30, dots=.6), .085, .153)], (0, 0, .0106))[0]], (-.218, 0, 0), (0, -90, 0)) + gear(.165, 90, .010, STEEL, at=(-.2095, 0, 0), turn=(0, -90, 0))
    # Counterweights on two bars under the tail
    for s in (-1, 1):
        tube_ += [tube([(s * .085, -.185, -.02), (s * .085, -.185, -.50)], .009, STEEL, sides=12), *[lathe([(0, -.028), (.040, -.028), (.044, -.024), (.044, .024), (.040, .028), (0, .028)], CHAR, (s * .085, -.185, z), (90, 0, 0), 32) for z in (-.44, -.375)], lathe([(.012, 0), (.012, .016), (.008, .02), (0, .02)], BRASS, (s * .13, -.185, -.375), (0, 0, -90 * s), 12), box((.022, .045, .02), (s * .085, -.195, -.05), AL, .004, steps=1), box((.022, .055, .02), (s * .085, -.195, -.505), AL, .004, steps=1)]
    # Finder, guide telescope, and rings to hold them
    tube_ += put([long([(0, -.33), (.017, -.33), (.017, -.27), (.021, -.265), (.021, -.22), (.028, -.21), (.028, .22), (.036, .23), (.036, .33), (.033, .33), (.031, .26), (0, .26)], SAGE, 32), long([(.019, -.345), (.022, -.342), (.022, -.325), (.017, -.32)], RUBBER, 24), *[long([(.028, z - .008), (.037, z - .008), (.037, z + .008), (.028, z + .008)], AL, 28) for z in (-.13, .15)], *[box((.022, .055, .02), (0, -.085, z), AL, .004, steps=1) for z in (-.13, .15)], *[lathe([(.005, 0), (.005, .012), (.008, .013), (.008, .02), (0, .021)], BRASS, (k * .034, .015, z), (0, 0, -90 * k), 12) for z in (-.13, .15) for k in (-1, 1)]], (0, .245, -.10))
    # Focus: rack and wheels, then the bend that turns the light up to the eye
    tube_ += [long([(.050, -.86), (.050, -.72)], AL, 36), long([(.056, -.735), (.066, -.73), (.066, -.715), (.056, -.71)], CHAR, 36), box((.014, .010, .13), (0, -.058, -.79), BRASS), tube([(-.105, -.066, -.70), (.105, -.066, -.70)], .006, STEEL, sides=10), *[lathe([(0, 0), (.026, 0), (.028, .003), (.028, .017), (.025, .020), (0, .020)], ORANGE, (s * .095, -.066, -.70), (0, 0, -90 * s), 28) for s in (-1, 1)], box((.05, .04, .05), (0, -.092, -.725), W, .006)]
    tube_ += [box((.105, .105, .115), (0, -.0525, -.92), CHAR, .016, steps=3), *put([lathe([(.030, 0), (.030, .02), (.0265, .022), (.0265, .085), (.030, .088), (.030, .10)], AL, sides=32), *[lathe([(.0265, .03 + i * .010), (.0285, .033 + i * .010), (.0265, .036 + i * .010)], STEEL, sides=32) for i in range(4)], lathe([(.024, .10), (.034, .104), (.036, .112), (.034, .135), (.026, .138), (.022, .128), (0, .126)], BLACK, sides=32)], (0, .052, -.92))]
    # A plate camera on the side of the bend, with its holder and release
    tube_ += put([box((.13, .15, .03), (0, -.075, .0), CHAR, .006), box((.115, .135, .016), (0, -.0675, .03), W, .004), *put(label("PLATE", .012), (0, .04, .0466)), box((.03, .02, .012), (0, .068, .032), ORANGE, .004, steps=1), lathe([(.032, -.03), (.032, 0)], AL, turn=(90, 0, 0), sides=28)], (-.085, 0, -.92), (0, -90, 0)) + cable([(-.09, .06, -.93), (-.12, .09, -.90), (-.13, .02, -.84), (-.115, -.08, -.80)], .003)
    # A rail to push it by, and three spare eyepieces in a bracket
    tube_ += [tube([(.185 * math.cos(a), .185 * math.sin(a), -.46) for a in [math.tau * i / 40 for i in range(42)]], .008, AL, sides=8), *[tube([(.128 * math.cos(a), .128 * math.sin(a), -.46), (.185 * math.cos(a), .185 * math.sin(a), -.46)], .006, AL, sides=6) for a in (.785, 2.356, 3.927, 5.498)]]
    finish("telescope", {"pier": pier + turnable + drive_, "fork": fork, "tube": tube_}, view=((1.6, 1.9, -2.0), (0, 1.3, 0), 30), size=(1200, 1200))


def quad_ring(place, inner, outer, sides=64):
    """A flat ring of a sheet's round picture, facing +Z."""
    dots, uvs, faces = [], [], []
    for i in range(sides):
        a = math.tau * i / sides
        for r in (inner, outer):
            dots.append((r * math.cos(a), 0, r * math.sin(a)))
            uvs.append((.5 + .5 * math.cos(a) * r / outer, .5 + .5 * math.sin(a) * r / outer))
    for i in range(sides):
        j = (i + 1) % sides
        faces.append((2 * i, 2 * i + 1, 2 * j + 1, 2 * j))
    mesh = bpy.data.meshes.new("ring")
    mesh.from_pydata(dots, [], faces)
    l, t, r_, b = place
    layer = mesh.uv_layers.new(name="UVMap")
    for corner, dot in zip(mesh.loops, layer.data):
        u, v = uvs[corner.vertex_index]
        dot.uv = (l + (r_ - l) * u, 1 - b + (b - t) * v)
    return kit._add("ring", mesh, "moon_control_scope")


def ring_of_screws(r, z, count):
    """Small screws around the tube."""
    made = []
    for i in range(count):
        a = math.tau * i / count
        made += aim(screw(.0045), a, r, z)
    return made


def aim(things, a, r, z):
    move = Matrix.Translation(game(0, 0, z)) @ turned(0, 0, -math.degrees(a)) @ turned(-90, 0, 0) @ Matrix.Translation(game(0, 0, r))
    for thing in things:
        thing.matrix_world = move @ thing.matrix_world
    return things


@model
def dome():
    """What turns the dome, under the hole in the ceiling: ring, gear, rollers, motor and the shutter's hand wheel. Origin in the hole."""
    made = [lathe([(1.86, -.075), (1.90, -.085), (2.02, -.085), (2.06, -.06), (2.06, .012), (1.86, .012), (1.86, -.075)], W, sides=72, crease=25), lathe([(1.855, -.052), (1.862, -.056), (1.862, -.020), (1.855, -.016)], ORANGE, sides=72)]
    made += gear(1.90, 220, .022, STEEL, hole=1.86, deep=-.016, at=(0, -.098, 0), turn=(90, 0, 0))
    for i in range(16):
        a = math.tau * (i + .5) / 16
        one = [box((.10, .012, .07), (0, -.098, 0), STEEL, .003, steps=1), *[side(softened([(-.03, -.15), (-.03, -.098), (.03, -.098), (.03, -.15)], .010), .006, SAGE_D, s * .034, .001) for s in (-1, 1)], lathe([(.012, -.030), (.026, -.030), (.028, -.024), (.028, .024), (.026, .030), (.012, .030)], RUBBER if i % 4 else AL, (0, -.132, 0), (0, 0, 90), 24), tube([(-.045, -.132, 0), (.045, -.132, 0)], .006, STEEL, sides=8), *[lathe([(.008, 0), (.008, .006), (0, .007)], STEEL, (s * .042, -.098, .022), (180, 0, 0), 6, 20) for s in (-1, 1)]]
        made += put(put(one, (0, 0, 1.985)), (0, 0, 0), (0, math.degrees(a), 0))
    # The motor and its pinion, east
    motor = [box((.22, .16, .20), (0, -.27, .10), SAGE, .02, steps=3), lathe([(.075, 0), (.08, .01), (.08, .17), (.07, .19), (0, .19)], CHAR, (0, -.19, .20), (90, 0, 0), 32), *put(louvers(.14, .08, 5, SAGE), (0, -.19, .2)), tube([(0, -.12, .02), (0, -.06, .02)], .012, STEEL, sides=12), *gear(.040, 18, .028, BRASS, at=(0, -.098, -.035), turn=(90, 0, 0)), box((.24, .02, .14), (0, -.11, .08), STEEL, .004)]
    made += put(put(motor, (0, 0, 1.94)), (0, 0, 0), (0, 58, 0))
    x, z = 2.12 * math.sin(math.radians(58)), 2.12 * math.cos(math.radians(58))
    # A loop of cord to the hand wheel that works the shutters
    finish("dome", {"ring": made}, .08, .4, view=((0, -1.7, -2.6), (0, -.1, .8), 26), size=(1200, 700))


@model
def observer():
    """The observer's chair: a padded seat that hooks onto a sloping ladder. Faces +Z."""
    made = []
    for s in (-1, 1):
        made += [tube([(s * .20, .02, .30), (s * .20, 1.30, -.16)], .016, W, sides=12), tube([(s * .20, 1.22, -.13), (s * .20, .02, -.42)], .013, W, sides=12), *[lathe([(0, 0), (.022, 0), (.022, .02), (.014, .026)], RUBBER, (s * .20, 0, z), sides=14) for z in (.305, -.425)], tube([(s * .20, .30, .20), (s * .20, .30, -.345)], .007, AL, sides=8)]
    for i in range(11):
        y = .18 + i * .105
        z = .30 - (y - .02) * .46 / 1.28
        made += [tube([(-.20, y, z), (.20, y, z)], .009, AL, sides=10)]
    made += [cushion(.40, .06, .34, VINYL, (0, .592, .24), puff=.012, r=.028, cuts=16, cross=(-.1, .1)), tube(put_path(ring_path(.402, .342, .09, .622), (0, 0, .24)), .004, "moon_vinyl #a8441a", sides=6), cut_out(rounded(.39, .33, .08), .014, W, (0, .587, .24), (-90, 0, 0), r=.004), *[side(softened([(.075, .58), (.38, .58), (.38, .565), (.10, .43), (.075, .43)], .012), .008, STEEL, s * .165, .001) for s in (-1, 1)]]
    made += [box((.40, .016, .15), (0, .235, .29), "moon_vinyl #2b3230", .004), *[side(softened([(.21, .235), (.36, .235), (.36, .22), (.22, .15)], .008), .006, STEEL, s * .17, .001) for s in (-1, 1)]] # For the feet
    pad = [cushion(.36, .05, .20, VINYL, puff=.010, r=.022, cuts=14, cross=(-.09, .09)), cut_out(rounded(.35, .19, .06), .010, W, (0, -.002, 0), (-90, 0, 0), r=.003)]
    made += put(pad, (0, .95, .015), (70, 0, 0))
    made += [*put(label("OBSERVER", .014, kind="plate"), (0, .20, .3665))]
    finish("observer", {"body": made}, view=((1.1, 1.4, 1.5), (0, .6, 0), 40), size=(800, 1000))


def put_path(path, by):
    return [(x + by[0], y + by[1], z + by[2]) for x, y, z in path]


@model
def ladder():
    """Rolling steps for the far end of the telescope. They rise toward -Z."""
    made = []
    for s in (-1, 1):
        made += [tube([(s * .26, .05, .42), (s * .26, .82, -.12), (s * .26, .82, -.42), (s * .26, .05, -.46)], .015, W, sides=12, smooth=3), tube([(s * .26, .40, .175), (s * .26, 1.15, .02), (s * .26, 1.62, -.26), (s * .26, 1.62, -.40), (s * .26, .82, -.42)], .012, AL, sides=10, smooth=5), tube([(s * .26, .12, .36), (s * .26, .12, -.45)], .011, W, sides=10),
                 *[t for z in (.40, -.45) for t in (lathe([(0, -.010), (.030, -.010), (.036, -.006), (.036, .006), (.030, .010), (0, .010)], RUBBER, (s * .26, .036, z), (0, 0, 90), 22), box((.034, .02, .03), (s * .26, .05, z), STEEL, .005, steps=1))]]
    for y, z, d in ((.21, .33, .18), (.415, .19, .18), (.62, .05, .18), (.825, -.27, .32)):
        made += [box((.51, .022, d), (0, y - .022, z), W, .004), box((.48, .004, d - .03), (0, y, z), RUBBER, .001, steps=1), box((.51, .026, .010), (0, y - .024, z + d / 2), ORANGE, .003, steps=1)]
    made += [tube([(-.26, 1.62, -.40), (.26, 1.62, -.40)], .012, AL, sides=10), tube([(-.26, 1.22, -.41), (.26, 1.22, -.41)], .009, AL, sides=10)]
    finish("ladder", {"body": made}, view=((1.6, 1.9, 1.7), (0, .75, 0), 38), size=(800, 1000))


# --- The darkroom

def tray_(x, color, inside):
    """A developing tray with ribs, a lip to pour from and something in it."""
    line = rounded(.42, .32, .03)
    made = [cut_out(line, .008, color, (0, .004, 0), (-90, 0, 0), r=.002)]
    for r in (0,):
        path = ring_path(.42, .32, .03, .056)
        made += [tube(path, .005, color, sides=8)]
    grid = bmesh.new()
    low, high, under, over = [[grid.verts.new((a * k, -b * k, y)) for a, b in line] for k, y in ((.97, .004), (1, .056), (.98, .002), (1.012, .056))]
    for i in range(len(line)):
        j = (i + 1) % len(line)
        grid.faces.new((high[i], high[j], low[j], low[i]))
        grid.faces.new((under[i], under[j], over[j], over[i]))
    mesh = bpy.data.meshes.new("walls")
    grid.to_mesh(mesh)
    grid.free()
    made += [kit._add("walls", mesh, color), *[tube([(-.18 + i * .06, .010, -.14), (-.18 + i * .06, .010, .14)], .004, color, sides=6) for i in range(7)], cut_out(rounded(.405, .305, .025), .001, inside, (0, .034, 0), (-90, 0, 0))]
    return put(made, (x, .902, .02))


@model
def bench():
    """The developing bench. Its line, its red lamp and the plates are the game's."""
    made = [*worktop(2.3, .66, .90, "moon_metal #b9bfc0"), box((2.3, .10, .016), (0, .90, -.322), AL, .004, steps=1)]
    for x in (-1.10, 0, 1.10):
        for z in (-.28, .28):
            made += [box((.04, .85, .04), (x, .022, z), W, .005, steps=1), *foot(.02, .03)][:1] + put(foot(.02, .03), (x, 0, z))
    made += [box((2.2, .018, .56), (0, .28, 0), W, .004), box((2.24, .05, .02), (0, .80, .295), W, .004, steps=1), box((2.24, .05, .02), (0, .80, -.295), W, .004, steps=1)]
    made += tray_(-.72, "moon_enamel #e9ebe5", "#5a4a30 r0.05 a0.55") + tray_(-.24, "moon_enamel #c98f6e", "#7a7f78 r0.05 a0.5") + tray_(.24, SAGE, "#5b6a60 r0.05 a0.5")
    for x, c in ((-.50, BRASS), (-.02, STEEL), (.47, STEEL)): # Tongs
        made += put([tube([(-.012, .004, -.09), (-.005, .010, .04), (0, .012, .11)], .0035, c, sides=6, smooth=3), tube([(.012, .004, -.09), (.005, .010, .04), (0, .012, .11)], .0035, c, sides=6, smooth=3)], (x, .901, .04), (0, 14, 0))
    bottle = lambda x, z, h, r, text: put([lathe([(0, 0), (r * .94, 0), (r, .006), (r, h * .62), (r * .86, h * .72), (r * .36, h * .82), (r * .34, h * .90), (r * .42, h * .905), (r * .42, h * .92)], BROWN, sides=28), lathe([(r * .44, h * .90), (r * .44, h), (r * .40, h * 1.01), (0, h * 1.01)], BLACK, sides=20), *put(upright("typed", text, r * 1.3, h * .28, (0, 0, 0), dots=1.2), (0, h * .36, r * 1.003))], (x, .901, z))
    made += bottle(.62, -.17, .30, .05, "DEVELOPER|68 DEGREES") + bottle(.74, -.20, .30, .05, "FIXER|USE TWICE") + bottle(.68, -.05, .20, .036, "STOP BATH")
    made += [lathe([(0, 0), (.04, 0), (.04, .006), (.026, .010), (.027, .20), (.030, .206), (.025, .204), (.024, .012), (0, .012)], "#dfeae6 r0.05 a0.35", (.84, .901, .03), sides=24), lathe([(0, .012), (.0235, .012), (.0235, .11), (0, .11)], "#8a6a34 r0.1 a0.6", (.84, .901, .03), sides=20)]
    # A clock with a sweep hand, and a thermometer
    made += put([lathe([(0, 0), (.085, 0), (.09, .006), (.09, .05), (.082, .058), (.078, .050)], CHAR, turn=(90, 0, 0), sides=40), disc(sheet.rect("clock", "SECONDS", .14, .14), .079, (0, 0, .050), sides=40), box((.004, .066, .001), (0, 0, .0515), ORANGE, turn=(0, 0, 40)), *[box((.03, .02, .04), (s * .05, -.095, .03), CHAR, .004) for s in (-1, 1)]], (1.0, 1.0, .05), (-8, -20, 0))
    # The posts, a shelf with boxes of plates, and the hood of the red lamp
    for x in (-1.08, 1.08):
        made += [tube([(x, .9, -.29), (x, 1.80, -.29), (x, 1.80, -.09)], .011, AL, sides=10), lathe([(.026, 0), (.026, .006), (.013, .012)], AL, (x, .9, -.29), sides=16)]
    made += [lathe([(.10, 0), (.103, .002), (.085, .06), (.05, .10), (.035, .13), (.035, .15), (0, .152)], CHAR, (.86, 1.355, -.13), sides=36), lathe([(.098, .002), (.082, .058), (.048, .098)], "moon_metal #c98a7a", (.86, 1.355, -.13), sides=36), tube([(.86, 1.50, -.13), (.86, 1.60, -.16), (.95, 1.68, -.24), (1.08, 1.70, -.29)], .007, CHAR, sides=8, smooth=4)]
    for i, (x, w, h, d, t) in enumerate(((-.90, .26, .16, .26, "PLATES|10 X 10"), (-.60, .26, .11, .26, "PLATES|10 X 10"), (-.60, .25, .09, .25, "EXPOSED"), (-.24, .20, .20, .22, "SODA"), (.35, .30, .14, .28, "PAPER"))):
        y = .298 if i != 2 else .408
        color = ("moon_canvas #c98a3c", "moon_canvas #c98a3c", "moon_canvas #2f3634", "moon_canvas #a08a62", "moon_canvas #54483c")[i]
        made += [box((w, h, d), (x, y, .06), color, .003, steps=1), box((w + .004, .02, d + .004), (x, y + h - .02, .06), color), *upright("typed", t, .12, .06, (x, y + h * .42, .06 + d / 2 + .0006), dots=.8)]
    made += [lathe([(0, 0), (.11, 0), (.13, .004), (.15, .26), (.155, .265), (.146, .262), (.124, .010), (0, .008)], W, (.80, .298, .05), sides=36), tube([(.65, .55, .05), (.66, .66, .05), (.80, .70, .05), (.94, .66, .05), (.95, .55, .05)], .004, STEEL, sides=6, smooth=5)]
    finish("bench", {"body": made}, view=((.5, 1.8, 2.3), (0, .9, 0), 36), size=(1400, 900))


@model
def enlarger():
    """The enlarger on its own cabinet."""
    w, d, y = 1.05, .60, .84
    made = [*worktop(w, d, y), *pedestal(w - .02, y - .03, d - .02, [(.16, "FILTERS"), (.22, "PAPER 8 X 10"), (.36, "NEGATIVES 1966-69")], W)]
    made += [box((.44, .03, .52), (-.16, y, .01), OAK, .005), *put([cut_out(rounded(.30, .26, .008), .006, W, (0, 0, .003), r=.001), *[box((.31, .012, .004), (0, s * .115, .006), AL) for s in (-1, .9)], *[box((.012, .25, .004), (s * .14, -.125, .006), AL) for s in (-1, 1)]], (-.16, y + .030, .06), (-90, 0, 0))]
    made += [box((.045, .82, .03), (-.16, y + .03, -.20), AL, .005), *[box((.004, .0012, .001), (-.165 + (.005 if i % 5 else .0), y + .10 + i * .02, -.1845), BLACK) for i in range(34)], box((.13, .02, .09), (-.16, y + .03, -.20), STEEL, .005)]
    at = (-.16, y + .50, .05)
    head = [box((.09, .10, .11), (0, .02, -.24), CHAR, .012), tube([(0, .07, -.20), (0, .07, -.02)], .016, STEEL, sides=12), box((.05, .07, .16), (0, .035, -.14), CHAR, .012), box((.22, .022, .24), (0, .10, 0), CHAR, .006), box((.20, .016, .22), (0, .124, 0), AL, .004), lathe([(.092, .14), (.096, .15), (.092, .26), (.065, .34), (.03, .37), (.02, .40), (0, .40)], SAGE, sides=40), lathe([(.0935, .20), (.0965, .203), (.0965, .212), (.0935, .215)], ORANGE, sides=40), *[lathe([(.0955, .158 + i * .012), (.0985, .161 + i * .012), (.0955, .164 + i * .012)], SAGE, sides=40) for i in range(3)]]
    # Bellows, the lens on its board, and the focusing wheel
    folds = []
    for i in range(8):
        k = .075 - i * .005
        folds += [(k, .10 - i * .012), (k - .010, .094 - i * .012)]
    head += [lathe(folds[::-1], BLACK, sides=4, crease=10, turn=(0, 45, 0)), box((.13, .008, .13), (0, .0, 0), AL, .003, steps=1), lathe([(.012, -.042), (.024, -.044), (.028, -.040), (.028, -.018), (.033, -.016), (.033, 0)], BLACK, sides=32), lathe([(0, -.036), (.018, -.038)], "#9ab0c0 r0.03", sides=20), lathe([(0, 0), (.028, 0), (.030, .003), (.030, .014), (.027, .017), (0, .017)], ORANGE, (.048, .07, -.14), (0, 0, -90), 28)]
    made += put(head, at) + cable([(-.16, y + .90, .05), (-.10, y + .98, -.02), (.02, y + .8, -.22), (.06, y + .3, -.26), (.10, y + .01, -.2)], .005)
    made += put([box((.15, .11, .08), (0, 0, 0), CHAR, .008), *put(dial_face("0.2;EXPOSURE:SECONDS:0,10,20,30", .07), (-.02, .06, .04)), *put(toggle(False), (.055, .075, .04)), *put(jewel("r:1", .006), (.055, .035, .04))], (.24, y, -.10), (0, -14, 0))
    made += [box((.27, .05, .32), (.30, y, .11), "moon_enamel #1b1e1e", .006), box((.274, .016, .324), (.30, y + .042, .11), "moon_enamel #1b1e1e", .004), *put(label("PAPER SAFE", .013), (.30, y + .0586, .16), (-90, 0, 0)), *notebook((-.44, y, .12), 6, "moon_enamel #8a3524", w=.12, d=.18, title="PRINTS")]
    finish("enlarger", {"body": made}, view=((.7, 1.9, 1.7), (0, 1.0, 0), 38), size=(900, 1100))


@model
def curtain():
    """A heavy curtain, 1.1 m wide when drawn, on a rail 2.02 m up. Drawn from x 0 to the right."""
    n, tall = 120, 1.96
    rows = 10
    dots, faces = [], []
    for j in range(rows + 1):
        y = tall * j / rows + .03
        for i in range(n + 1):
            u = i / n
            deep = .034 * math.sin(u * math.tau * 9) * (1 + .25 * (1 - j / rows) * math.sin(u * 40)) + .006 * math.sin(u * 60 + j)
            dots.append((u * 1.1 + .012 * math.sin(u * math.tau * 18), -deep, y))
    for j in range(rows):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append((a, a + 1, a + n + 2, a + n + 1))
    mesh = bpy.data.meshes.new("curtain")
    mesh.from_pydata(dots, [], faces)
    cloth = kit._add("curtain", mesh, "moon_canvas #6a3a26")
    modify(cloth, "SOLIDIFY", thickness=.006)
    cloth.data.shade_smooth()
    rings = [tube([(.015 * math.cos(a) * .2 + (i + .5) * 1.1 / 9, 2.02 + .018 * math.sin(a), .018 * math.cos(a)) for a in [math.tau * k / 12 for k in range(14)]], .0025, BRASS, sides=5) for i in range(9)]
    rail = [tube([(-.06, 2.025, 0), (1.16, 2.025, 0)], .011, AL, sides=12), *[lathe([(.0, 0), (.017, .004), (.017, .02), (0, .026)], AL, (x, 2.025, 0), (0, 0, t), 16) for x, t in ((-.06, 90), (1.16, -90))]]
    rail += put([box((.34, .07, .008), (0, -.035, 0), BLACK, .003, steps=1), *put(label("DARKROOM", .05), (0, 0, .0086))], (.55, 2.24, .055))
    finish("curtain", {"cloth": [cloth, *rings], "rail": rail}, .05, .5, view=((.6, 1.4, 2.6), (.5, 1, 0), 40), size=(700, 900))


# --- The study

@model
def study():
    """The desk, with its books, lamp and papers. The globe is a prop of its own."""
    w, d, y = 1.55, .70, .74
    made = [*worktop(w, d, y, "moon_vinyl #3f5246"), *pedestal(.40, .712, d - .02, [(.12, "PENS"), (.17, "PLATE LISTS"), (.35, "LETTERS")], x=-.56), *pedestal(.40, .712, d - .02, [(.12, "RULES"), (.17, "SPECTRA"), (.35, "PAPERS")], x=.56), box((.74, .10, .02), (0, .61, d / 2 - .04), SAGE, .004, steps=1), *put(handle(.10, .024, .0045), (0, .66, d / 2 - .02)), box((.74, .5, .01), (0, .20, -.30), SAGE_D, .003, steps=1)]
    row, x = books(8, 0, deep=.17, seed=11)
    made += put(row, (-.72, y, -.14)) + [side(softened([(0, 0), (0, .15), (-.03, .15), (-.13, .01), (-.13, 0)], .01), .008, BRASS, x - .715, .001)]
    for thing in made[-1:]:
        put([thing], (0, y, -.15))
    # An open book, papers, a slide rule, a loupe, a cup
    pages = []
    for s in (-1, 1):
        leaf = kit.sheet((.17, .24), "moon_canvas #ebe4d0", parts=(8, 2))
        bend(leaf, lambda p: Vector((p.x + s * .085, .012 + .012 * math.sin(max(0, min(1, (s * p.x + .085) / .17)) * math.pi) - .004 * (s * p.x + .085) / .17, p.z)))
        pages.append(leaf)
    pages += [box((.35, .004, .25), (0, 0, 0), "moon_vinyl #26304a", .002, steps=1), *[box((.164, .010, .234), (s * .085, .003, 0), "moon_enamel #dfd7c0") for s in (-1, 1)], *put(paper("typed", "PLATE 412|The seeing was steady.|Exposure  40 seconds|Aperture  9 inches||The dark side shows|lights along the coast.", .14, .21, (0, .0, 0), (0, .01, 0)), (-.09, .0262, 0)), *put(paper("picture", "art/textures/moon_control/copernicus_1966.jpg", .12, .14, (0, .0, 0), (0, .01, 0)), (.09, .0262, -.02))]
    made += put(pages, (.0, y, .10), (0, 6, 0))
    made += put(paper("form", "OBSERVING LIST|Jupiter  200, 28|Saturn   128, 22|The Pleiades  95, 35|Earth, dark side|New York", .19, .25, (0, .0008, 0), (0, .01, 0)), (.32, y, .12), (0, -12, 0)) + put([box((.26, .006, .034), (0, 0, 0), "moon_enamel #efe9d6", .001, steps=1), box((.28, .0025, .014), (.03, .0055, 0), "moon_enamel #d9d3c0"), box((.022, .010, .040), (.05, 0, 0), "#d8e2e0 r0.05 a0.4", .001, steps=1)], (-.30, y + .001, .17), (0, 74, 0)) + pencil((.20, y, .24), -10) + cup((-.42, y, .20), SAGE, turn=200)
    made += put([lathe([(.020, 0), (.022, .002), (.022, .02), (.026, .022), (.026, .03), (.022, .032), (.022, .012)], BLACK, sides=24)], (.47, y + .001, .20))
    # The lamp: a weighted foot, two arms and an orange shade
    made += put([lathe([(0, 0), (.085, 0), (.088, .008), (.08, .022), (.02, .03), (.012, .04)], SAGE_D, sides=36), *[tube([(x, .035, 0), (x + .08, .33, .0)], .005, AL, sides=8) for x in (-.012, .012)], *[tube([(x + .08, .33, .0), (x - .10, .52, .12)], .005, AL, sides=8) for x in (-.012, .012)], *[lathe([(.014, -.02), (.014, .02)], CHAR, (x, yy, z), (0, 0, 90), 14) for x, yy, z in ((0, .035, 0), (.08, .33, 0), (-.10, .52, .12))], *cable([(-.03, .01, -.08), (-.08, .006, -.12), (-.2, .006, -.10)], .003),
                 *put([lathe([(.022, .10), (.030, .09), (.070, .035), (.088, 0), (.085, 0), (.066, .034), (.026, .086)], ORANGE, sides=36), lathe([(0, .004), (.022, .012), (.026, .034), (0, .06)], "#ffe2ad r0.6 g2", sides=16)], (-.105, .43, .13), (10, 0, 6))], (.28, y, -.20))
    finish("study", {"body": made}, view=((.5, 1.75, 1.7), (0, .75, 0), 34), size=(1200, 900))


@model
def stool():
    """A round seat with a ring for the feet."""
    made = [lathe([(.024, .05), (.024, .34), (.017, .345), (.017, .56)], AL, sides=20), lathe([(.035, .05), (.04, .07), (.026, .10)], AL, sides=24), tube([(.15 * math.cos(math.tau * i / 40), .22, .15 * math.sin(math.tau * i / 40)) for i in range(42)], .009, AL, sides=8)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        c, s = math.cos(a), math.sin(a)
        made += [tube([(c * .02, .075, s * .02), (c * .16, .06, s * .16), (c * .225, .018, s * .225)], .0125, AL, sides=10, smooth=4), lathe([(0, 0), (.018, 0), (.018, .012), (.012, .018)], RUBBER, (c * .225, 0, s * .225), sides=14), tube([(c * .024, .22, s * .024), (c * .15, .22, s * .15)], .006, AL, sides=6)]
    made += [lathe([(0, .555), (.10, .555), (.165, .572), (.172, .58), (.172, .59)], W, sides=40), lathe([(.170, .588), (.178, .60), (.178, .622), (.165, .645), (.13, .655), (.06, .651), (0, .648)], VINYL, sides=40), lathe([(.172, .586), (.178, .589), (.178, .594), (.172, .597)], "moon_vinyl #a8441a", sides=40), lathe([(0, .652), (.010, .652), (.008, .657), (0, .658)], "moon_vinyl #a8441a", sides=14)]
    finish("stool", {"body": made}, view=((.7, 1.0, .9), (0, .35, 0), 45), size=(700, 800))


@model
def cabinet_plates():
    """Steel drawers for glass plates, with boxes on top."""
    made = [box((.96, .06, .46), (0, 0, -.01), BLACK), box((.98, 1.28, .50), (0, .06, -.01), W, .008)]
    n = 0
    for row in range(8):
        for col in range(3):
            n += 1
            made += put(drawer(.306, .148, SAGE, "%d - %d" % (n * 20 - 19, n * 20), "cup"), ((col - 1) * .316, 1.252 - row * .155, .235))
    y = 1.34
    made += [box((.94, .006, .46), (0, y, -.01), "moon_vinyl #2b3230", .001, steps=1)]
    for x, h, z, t, c in ((-.33, .17, 0, "PLATES|401-412", "moon_canvas #c98a3c"), (-.33, .12, 0, "BLANK", "moon_canvas #2f3634"), (-.02, .13, .02, "SPECTRA", "moon_canvas #a08a62")):
        base = y + .006 + (.17 if t == "BLANK" else 0)
        made += [box((.26, h, .27), (x, base, z), c, .003, steps=1), box((.264, .02, .274), (x, base + h - .02, z), c, .002, steps=1), *upright("typed", t, .12, .06, (x, base + h * .45, z + .1358), dots=.8)]
    made += [*put([lathe([(0, 0), (.06, 0), (.062, .004), (.05, .012), (.012, .02), (.012, .10)], CHAR, sides=28), tube([(0, .10, 0), (.0, .16, .0), (0, .19, .05)], .008, CHAR, sides=10, smooth=3), lathe([(.04, -.004), (.045, 0), (.045, .012), (.04, .016)], AL, (0, .19, .08), (60, 0, 0), 32), lathe([(0, 0), (.04, .002), (.04, .008), (0, .012)], "#dce8e6 r0.02 a0.25", (0, .19, .08), (60, 0, 0), 28)], (.30, y + .006, .02), (0, -20, 0))]
    finish("plate_cabinet", {"body": made}, view=((.9, 1.6, 2.0), (0, .7, 0), 40), size=(900, 1000))


@model
def light_table():
    """A lit table for looking over plates, with a blink comparator on it."""
    w, d, y = 1.62, .62, .80
    made = [box((w, .09, d), (0, y - .09, 0), W, .010), cut_out(rounded(w - .03, d - .03, .012), .004, AL, (0, y + .001, 0), (-90, 0, 0), r=.001, holes=[rounded(.72, .44, .010, -.36, 0)]), box((.73, .002, .45), (-.36, y - .004, 0), "#e6efe6 r0.6 g0.7")]
    for x in (-w / 2 + .05, w / 2 - .05):
        for z in (-d / 2 + .05, d / 2 - .05):
            made += [box((.04, y - .11, .04), (x, .022, z), SAGE, .005, steps=1), *put(foot(.02, .03), (x, 0, z))]
    made += [box((w - .12, .018, d - .10), (0, .22, 0), SAGE, .004), box((w - .1, .04, .02), (0, .22, -d / 2 + .05), SAGE_D)]
    for i, (x, z, t) in enumerate(((-.58, -.10, 4), (-.34, -.08, -3), (-.12, .06, 7), (-.50, .13, -8))):
        made += put([box((.20, .003, .20), (0, 0, 0), "#cfd8d2 r0.05 a0.5"), *put([quad(sheet.rect("plates", "No. %d" % (409 + i), .09, .09), .19, .19)], (0, .0036, 0), (-90, 0, 0))], (x, y + .002 + i * .0004, z), (0, t, 0))
    # The comparator: two stages, a bridge, and one eyepiece that looks at both
    made += put([box((.62, .035, .42), (0, 0, 0), SAGE_D, .010), *[t for s in (-1, 1) for t in (box((.23, .02, .24), (s * .165, .035, .05), CHAR, .004), box((.17, .002, .17), (s * .165, .0555, .05), "#e6efe6 r0.6 g0.7"), *put([quad(sheet.rect("plates", "No. %d" % (411 + (s > 0)), .09, .09), .165, .165)], (s * .165, .0586, .05), (-90, 0, 0)), *put(knob(.016), (s * .165, .03, .21)), *put([lathe([(.02, 0), (.028, .01), (.03, .08), (.022, .10), (.022, .14)], AL, sides=28)], (s * .165, .12, .05)))],
                 box((.42, .06, .07), (0, .24, .05), W, .014), box((.09, .26, .09), (0, .035, -.14), W, .012), box((.07, .06, .22), (0, .24, -.04), W, .012), *put([lathe([(.024, 0), (.024, .09), (.030, .094), (.032, .12), (.024, .124), (0, .118)], BLACK, sides=28)], (0, .285, .06), (38, 0, 0)), *put(label("BLINK COMPARATOR", .011), (0, .270, .0856)), *put(toggle(True), (.15, .27, .085))], (.42, y + .003, 0), (0, 0, 0))
    row, x = binders(6, 2, deep=.24, tall=.29)
    made += put(row, (.2, .238, .12)) + [box((.27, .14, .27), (-.45, .238, 0), "moon_canvas #c98a3c", .003, steps=1), box((.274, .02, .274), (-.45, .358, 0), "moon_canvas #c98a3c", .002, steps=1), *upright("typed", "PLATES|401-412", .12, .06, (-.45, .30, .1358), dots=.8), box((.27, .10, .27), (-.12, .238, 0), "moon_canvas #2f3634", .003, steps=1)]
    finish("light_table", {"body": made}, view=((.4, 1.8, 1.6), (0, .8, 0), 34), size=(1200, 900))


@model
def optics():
    """A bench for lenses: an optical rail with its carriers, an open case of eyepieces, a vise and drawers."""
    w, d, y = 1.90, .60, .88
    made = [*worktop(w, d, y, OAK), *pedestal(.44, y - .03, d - .02, [(.12, "SCREWS"), (.14, "SMALL LENSES"), (.16, "FILTERS"), (.36, "MOTORS")], x=-.72), *pedestal(.44, y - .03, d - .02, [(.12, "TOOLS"), (.14, "TISSUE"), (.16, "GRATINGS"), (.36, "SPARE GEARS")], x=.72), box((1.02, .5, .012), (0, .32, -.25), SAGE_D, .003, steps=1), box((1.0, .02, .46), (0, .26, -.02), SAGE, .004)]
    rail = [side(softened([(-.045, 0), (-.05, .012), (-.02, .02), (-.03, .05), (.03, .05), (.02, .02), (.05, .012), (.045, 0)], .002), 1.10, STEEL)]
    def carrier(x, *top):
        return put([box((.05, .025, .08), (0, .045, 0), AL, .004), tube([(0, .06, 0), (0, .16, 0)], .008, STEEL, sides=12), lathe([(.012, .10), (.012, .125)], AL, sides=16), lathe([(0, 0), (.009, .002), (.009, .012), (0, .014)], ORANGE, (0, .058, .045), (90, 0, 0), 12), *put(top, (0, .20, 0))], (x, 0, 0))
    ring = lambda r, glass="#cfe2e0 r0.02 a0.3": [lathe([(r, -.012), (r + .010, -.012), (r + .010, .012), (r, .012), (r, -.012)], BLACK, turn=(0, 0, 90), sides=36), lathe([(0, .008), (r * .7, .004), (r, 0)], glass, turn=(0, 0, 90), sides=28), lathe([(0, -.008), (r * .7, -.004), (r, 0)], glass, turn=(0, 0, 90), sides=28)]
    rail += carrier(-.46, box((.10, .09, .07), (0, -.045, 0), CHAR, .010), lathe([(.02, 0), (.02, .05), (.017, .05)], AL, (.05, 0, 0), (0, 0, -90), 20), *put(jewel("a:1", .006), (0, .02, .035))) + carrier(-.22, *ring(.030)) + carrier(-.02, *ring(.045)) + carrier(.18, *ring(.030, "#d8a060 r0.02 a0.4")) + carrier(.42, box((.012, .13, .13), (0, -.065, 0), W, .003, steps=1), *put(words("circle", "360:72:6", .10, .10, (0, 0, .0006), .6), (-.006, 0, 0), (0, -90, 0)))
    made += put(rail, (-.20, y, -.12))
    # The case of eyepieces, its lid leaning on the wall
    case = [box((.40, .05, .24), (0, 0, 0), WALNUT, .006), box((.37, .004, .21), (0, .0495, 0), "moon_vinyl #8a3524"), *put([box((.40, .03, .24), (0, 0, 0), WALNUT, .006), box((.36, .003, .20), (0, .030, 0), "moon_vinyl #8a3524")], (0, .062, -.135), (100, 0, 0)), *put(latch(BRASS), (0, .03, .12))]
    for i in range(5):
        r = .013 + .0035 * (i % 3)
        case += put([lathe([(r * .8, 0), (r * .8, .03), (r * 1.2, .032), (r * 1.2, .05), (r, .053), (r * .7, .048), (0, .048)], BRASS if i % 2 else BLACK, sides=24)], (-.14 + i * .07, .046, -.03 if i % 2 else .04))
    made += put(case, (.62, y, -.06), (0, -4, 0))
    made += put([box((.10, .03, .14), (0, 0, 0), CHAR, .006), box((.09, .06, .03), (0, .03, -.03), CHAR, .005), box((.09, .055, .028), (0, .03, .035), CHAR, .005), tube([(0, .055, .05), (0, .055, .12)], .009, STEEL, sides=12), tube([(-.05, .055, .12), (.05, .055, .12)], .005, STEEL, sides=8)], (-.80, y, .16), (0, 0, 0))
    made += [*notebook((.28, y, .16), -6, "moon_enamel #8a3524", title="LENSES"), *pencil((.42, y, .20), 40), lathe([(0, 0), (.035, 0), (.04, .01), (.04, .06), (.036, .06), (.034, .012), (0, .010)], "#dfeae6 r0.05 a0.35", (.05, y, .14), sides=24)]
    for i, (x, h) in enumerate(((-.33, .20), (-.02, .16), (.30, .22))):
        made += [box((.27, h, .30), (x, .28, -.04), "moon_canvas #a08a62", .003, steps=1), box((.274, .012, .304), (x, .28 + h - .05, -.04), "moon_canvas #8a7450"), *upright("typed", ("MIRRORS", "BULBS", "PRISMS")[i], .10, .05, (x, .28 + h * .4, .1108), dots=.8)]
    finish("optics", {"body": made}, view=((.4, 1.8, 1.9), (0, .8, 0), 34), size=(1300, 900))


@model
def bookcase():
    """Two shelves of books, under the pictures."""
    w, d, tall = 2.10, .30, .98
    made = [box((w, .06, d - .03), (0, 0, -.015), BLACK), *[box((.022, tall - .06, d), (x, .06, 0), SAGE, .003, steps=1) for x in (-w / 2 + .011, 0, w / 2 - .011)], box((w, .006, d), (0, tall, 0), OAK, .002, steps=1), *[box((w - .02, .02, d - .004), (0, y, 0), SAGE, .003, steps=1) for y in (.06, .50, tall - .02)], box((w - .02, tall - .1, .008), (0, .08, -d / 2 + .006), SAGE_D)]
    for i, (x, y, n, first, seed) in enumerate(((-1.02, .52, 20, 0, 21), (.03, .52, 15, 4, 22), (-1.02, .08, 14, 7, 23), (.03, .08, 21, 2, 24))):
        row, long = books(n, first, deep=.18, seed=seed)
        keep, limit = [], x + .98
        made += put([t for t in row], (x, y, .10)) if long < .98 else put(books(max(1, int(n * .98 / long) - 1), first, deep=.18, seed=seed)[0], (x, y, .10))
    made += [box((.20, .012, .26), (.80, .52, .0), "moon_vinyl #26304a", .003, steps=1), box((.19, .014, .25), (.80, .532, .0), "moon_vinyl #8a3524", .003, steps=1), box((.18, .012, .24), (.80, .546, .0), "moon_vinyl #4f6256", .003, steps=1)]
    finish("bookcase", {"body": made}, view=((.5, 1.4, 2.0), (0, .5, 0), 34), size=(1300, 800))


@model
def lectern():
    """A stand for the star atlas, with flat drawers and a red reading lamp. The atlas lies at 1.012 m."""
    w, d, y = .72, .56, 1.0
    made = [box((w, .024, d), (0, y - .024, 0), WALNUT, .005), box((w - .06, .07, d - .08), (0, 0, 0), BLACK), box((w - .02, y - .09, d - .03), (0, .065, 0), W, .006), *[box((s_[0], .014, s_[1]), (s_[2], y, s_[3]), WALNUT, .003, steps=1) for s_ in ((w, .014, 0, d / 2 - .008), (w, .014, 0, -d / 2 + .008))]]
    for i in range(7):
        made += put(drawer(w - .05, .112, SAGE, ("NORTH", "EQUATOR", "SOUTH", "MOON, NEAR SIDE", "MOON, FAR SIDE", "PLANETS", "EARTH")[i], "cup"), (0, .90 - i * .118, d / 2 - .02))
    made += [tube([(-.30, y, -.22), (-.30, y + .22, -.22), (-.26, y + .30, -.18), (-.16, y + .30, -.12)], .006, AL, sides=8, smooth=4), *put([lathe([(.012, .05), (.018, .045), (.038, .004), (.036, .003), (.014, .04)], CHAR, sides=24), lathe([(0, .008), (.016, .016), (0, .03)], "#ff3a1c r0.6 g1.2", sides=12)], (-.15, y + .262, -.115), (14, 0, -10)), lathe([(.02, 0), (.02, .006), (.008, .012)], AL, (-.30, y, -.22), sides=14)]
    finish("lectern", {"body": made}, view=((.8, 1.7, 1.4), (0, .6, 0), 40), size=(800, 1000))


@model
def charts():
    """Flat chart drawers, with rolled charts on top."""
    w, d = .98, .66
    made = [box((w - .06, .07, d - .08), (0, 0, 0), BLACK), box((w, .80, d), (0, .07, 0), W, .008), box((w - .01, .004, d - .01), (0, .87, 0), "moon_vinyl #55655a", .001, steps=1)]
    for i in range(7):
        made += put(drawer(w - .03, .106, SAGE, ("NEAR SIDE 1", "NEAR SIDE 2", "FAR SIDE", "THE EDGE", "EARTH 1968", "EARTH 1969", "BLANK")[i], ""), (0, .80 - i * .112, d / 2 - .012)) + [t for s in (-1, 1) for t in put(handle(.09, .024, .0045), (s * .30, .80 - i * .112, d / 2 + .006))]
    for i, (x, z, t, r) in enumerate(((0, -.20, 2, .028), (.03, -.13, -3, .024), (-.05, -.16, 1, .026))):
        yy = .874 + r + (.045 if i == 2 else 0)
        made += put([tube([(-.40, 0, 0), (.40, 0, 0)], r, CREAM_CARD, sides=18), tube([(-.02, 0, 0), (.02, 0, 0)], r + .0008, (ORANGE, SAGE_D, CHAR)[i], sides=18), *[lathe([(r * .55, 0), (r * .6, .0006), (0, .0006)], DEEP, (s * .40, 0, 0), (0, 0, -90 * s), 14) for s in (-1, 1)]], (x, yy, z), (0, t, 0))
    made += [*notebook((-.28, .874, .14), 10, "moon_enamel #4f6256", w=.19, d=.25, title="CHART INDEX"), *put(paper("picture", "art/textures/moon_control/lunar_mosaic_1962.jpg:0.35:0.3:0.65:0.65", .36, .36, (0, .0012, 0), (0, .01, 0), .75), (.14, .874, .12), (0, 8, 0))]
    finish("charts", {"body": made}, view=((.9, 1.6, 1.8), (0, .45, 0), 40), size=(900, 800))


@model
def dome_desk():
    """The cabinet under the east port that works the dome and keeps the star time."""
    w, d, y = 1.60, .42, .86
    made = [box((w - .06, .07, d - .08), (0, 0, 0), BLACK), box((w, .62, d), (0, .07, 0), SAGE_D, .006), side(softened([(-d / 2, .69), (-d / 2, y), (-.06, y), (d / 2, .73), (d / 2, .69)], [0, .015, .02, .02, 0]), w, W, r=.006)]
    slope_ = lambda things, x: put(things, (x, .800, .08), (-64, 0, 0))
    made += slope_(put(panel(.72, .21, SAGE_D) + put(window("counter", "17:52:08", .13, .036), (-.265, .035, .005)) + put(window("counter", "22:07:14", .13, .036), (-.265, -.05, .005)) + put(label("STAR TIME", .010), (-.265, .070, .005)) + put(label("HOUSTON", .010), (-.265, -.016, .005))
                        + put(buttons([["w:0:DOME|LEFT", "w:0:DOME|RIGHT", "g:1:FOLLOW"], ["w:0:SHUTTER|OPEN", "w:0:SHUTTER|SHUT", "a:1:OPEN"]], .062, .036, .022), (-.03, 0, .005)) + put(dial_face("0.5;DOME:DEGREES:0,90,180,270,360", .10), (.165, 0, .005)) + put(knob(.018), (.285, .025, .005)) + put(label("SPEED", .010), (.285, -.015, .005)) + put(guard(), (.285, -.055, .005)), (0, .0, 0)), -.40)
    made += slope_(panel(.72, .21, SAGE_D) + put(dial_face("0.62;LAMP:AMPERES:0,1,2,3,4,5", .10), (-.27, 0, .005)) + put(dial_face("0.4;SEEING:SECONDS:0,1,2,3,4", .10), (-.14, 0, .005)) + put([cut_out(rounded(.30, .16, .01), .012, AL, (0, 0, .006), r=.002, holes=[rounded(.27, .13, .004, steps=1)]), *upright("strip", "B", .13, .27, (0, 0, .003), (0, 0, 90)), box((.003, .05, .003), (-.03, -.02, .012), ORANGE, turn=(0, 0, 60))], (.10, 0, .005)) + put(knob(.014), (.305, .04, .005)) + put(knob(.014), (.305, -.03, .005)), .38)
    for i in range(4):
        x = (i - 1.5) * w / 4
        made += put([cut_out(rounded(w / 4 - .010, .58, .010, steps=3), .016, SAGE if i % 3 else W, (0, 0, .008), r=.004), *put(latch(), (.14 if i % 2 == 0 else -.14, .2, .016)), *put(louvers(.22, .12, 7, SAGE if i % 3 else W), (0, -.16, .016)), *put(label(("DOME MOTOR", "SHUTTER", "CLOCK", "BATTERY")[i], .015, kind="plate"), (0, .06, .016))], (x, .385, d / 2 - .012))
    made += cable([(-.6, .3, -.20), (-.62, .5, -.23), (-.62, .84, -.22)], .010)
    finish("dome_desk", {"body": made}, view=((.4, 1.6, 1.5), (0, .55, 0), 32), size=(1300, 800))


# --- Outside

PLAIN_W = "moon_enamel #e4e6e0"


@model
def dish():
    """The big dish: foot, yoke and bowl. The yoke's origin is HUB and the bowl's its axle, as in control_dish.gd."""
    foot_ = [lathe([(0, -.3), (1.12, -.3), (1.12, .10), (1.08, .15), (.95, .18), (0, .18)], "moon_canvas #b9bcb6", sides=40), lathe([(.46, .18), (.46, .21), (.40, .23), (.34, .27), (.31, .45), (.27, 2.25), (.30, 2.36), (.42, 2.44), (.42, 2.60), (.38, 2.62), (0, 2.62)], PLAIN_W, sides=40), *bolts(.425, 12, .018, (0, .21, 0), (-90, 0, 0))]
    for i in range(6):
        a = math.tau * (i + .5) / 6
        c, s = math.cos(a), math.sin(a)
        foot_ += [tube([(s * .96, .17, c * .96), (s * .29, 1.75, c * .29)], .034, AL, sides=12), box((.18, .03, .18), (s * .96, .165, c * .96), STEEL, .006), *[lathe([(.016, 0), (.016, .012), (0, .016)], STEEL, (s * .96 + k * c * .06, .195, c * .96 - k * s * .06), sides=6, crease=20) for k in (-1, 1)]]
    foot_ += [lathe([(.285, 1.50), (.335, 1.51), (.335, 1.58), (.285, 1.59)], ORANGE, sides=40), *[lathe([(.284 - .0 * k, y), (.291, y + .004), (.291, y + .02), (.284, y + .024)], STEEL, sides=40) for k, y in enumerate((.9, 1.95))]]
    # A door for the works, a ladder up the back, a crank box
    foot_ += put([cut_out(rounded(.30, .55, .03), .03, PLAIN_W, (0, 0, .0), r=.008), *put(louvers(.18, .12, 5, PLAIN_W), (0, -.12, .015)), *put(latch(), (.10, .1, .015)), *put(hinge(.08), (-.145, .18, .013)), *put(hinge(.08), (-.145, -.18, .013)), *put(label("DISH DRIVE", .024, kind="plate"), (0, .19, .015))], (.285, .75, 0), (0, 90, 0))
    foot_ += [t for s in (-1, 1) for t in (tube([(s * .19, .2, -.50), (s * .19, 2.45, -.50), (s * .19, 2.50, -.40)], .014, AL, sides=8), *[tube([(s * .19, y, -.50), (s * .14, y, -.26)], .010, AL, sides=6) for y in (.6, 1.5, 2.3)])] + [tube([(-.19, .42 + i * .28, -.50), (.19, .42 + i * .28, -.50)], .010, AL, sides=8) for i in range(8)]
    foot_ += [box((.34, .42, .22), (0, .79, .41), PLAIN_W, .03, steps=3), box((.20, .26, .12), (0, .87, .28), STEEL, .01), *put([cut_out(rounded(.29, .37, .02), .010, SAGE, (0, 0, .004), r=.003), *screws(.29, .37, (0, 0, .009), .007, .02), *put(label("BY HAND", .035), (0, .13, .0096)), lathe([(.045, .009), (.045, .02), (.03, .028), (.02, .03)], AL, turn=(90, 0, 0), sides=28)], (0, .99, .52))]
    foot_ += cable([(.30, .55, .05), (.44, .4, .12), (.56, .20, .3), (.95, .19, .6), (1.13, .1, .8), (1.3, -.28, 1.0)], .022, "moon_vinyl #a8441a") + cable([(.30, .52, -.03), (.46, .36, -.0), (.62, .20, .22), (1.0, .19, .5), (1.18, .08, .72), (1.36, -.28, .9)], .018)
    # The yoke: two arms, a gear for turning and motors
    yoke = [lathe([(0, -.48), (.40, -.48), (.44, -.46), (.44, -.36), (.40, -.34), (.40, -.24), (.36, -.20), (0, -.20)], SAGE, sides=48), *gear(.47, 96, .035, STEEL, at=(0, -.475, 0), turn=(90, 0, 0), deep=.014)]
    arm = softened([(-.26, -.30), (-.26, -.22), (-.13, .10), (-.15, .42), (-.10, .55), (.10, .55), (.15, .42), (.13, .10), (.26, -.22), (.26, -.30)], [.02, .05, .15, .08, .08, .08, .08, .15, .05, .02])
    for s in (-1, 1):
        yoke += [side(arm, .10, PLAIN_W, s * .42, .018), side(softened([(-.07, -.10), (-.05, .24), (.05, .24), (.07, -.10)], .03), .006, SAGE, s * .472, .001), *put([lathe([(.12, 0), (.12, .03), (.10, .05), (.05, .06), (0, .06)], AL, turn=(90, 0, 0), sides=40), *bolts(.085, 8, .010, (0, 0, .045)), lathe([(.13, 0), (.135, .004), (.135, .016), (.13, .02)], ORANGE, turn=(90, 0, 0), sides=40)], (s * .47, .42, 0), (0, 90 * s, 0))]
    yoke += [box((.72, .10, .34), (0, -.24, 0), PLAIN_W, .02), box((.18, .18, .26), (.36, -.44, .36), SAGE_D, .02), lathe([(.075, 0), (.08, .01), (.08, .22), (.07, .24), (0, .24)], CHAR, (.36, -.35, .48), (90, 0, 0), 32), *cable([(.36, -.42, .5), (.5, -.3, .4), (.52, 0, .15), (.50, .3, .05)], .014, "moon_vinyl #a8441a")]
    yoke += [tube([(0, -.24, -.17), (0, -.18, -.50), (0, -.1, -.55), (0, 2.62, -.55)], .024, AL, sides=12), *[lathe([(.024, y), (.032, y + .004), (.032, y + .036), (.024, y + .04)], ORANGE, (0, 0, -.55), sides=16) for y in (.6, 1.6)], lathe([(.05, 2.58), (.07, 2.59), (.07, 2.62), (.10, 2.63), (.10, 2.65)], STEEL, (0, 0, -.55), sides=24), *[tube([(.105 * math.cos(a), 2.63, -.55 + .105 * math.sin(a)), (.125 * math.cos(a), 2.74, -.55 + .125 * math.sin(a)), (.06 * math.cos(a), 2.86, -.55 + .06 * math.sin(a)), (0, 2.88, -.55)], .005, STEEL, sides=6, smooth=3) for a in [math.tau * i / 6 for i in range(6)]]]
    # The bowl faces +Z. Twelve pressed petals on ribs, hub, three legs and the horn.
    R, deep = 2.3, .155
    z0 = .35
    curve = lambda r: r * r * deep
    bowl = []
    for i in range(12):
        a0, a1 = math.tau * i / 12 + .006, math.tau * (i + 1) / 12 - .006
        dots, faces = [], []
        for j in range(9):
            r = .30 + (R - .30) * j / 8
            for k in range(5):
                a = a0 + (a1 - a0) * k / 4
                gap = .008 / max(r, .3) * (1 if k == 0 else -1 if k == 4 else 0)
                dots.append((r * math.cos(a + gap), -(z0 + curve(r) + .006 * math.sin(math.pi * k / 4) * (j / 8)), r * math.sin(a + gap)))
        for j in range(8):
            for k in range(4):
                p = j * 5 + k
                faces.append((p, p + 1, p + 6, p + 5))
        mesh = bpy.data.meshes.new("petal")
        mesh.from_pydata(dots, [], faces)
        petal = kit._add("petal", mesh, PLAIN_W)
        modify(petal, "SOLIDIFY", thickness=.022, offset=0)
        sharpen(tidy(petal), 40)
        bowl.append(petal)
        a = math.tau * i / 12
        rib = [(-.05, .30)] # A deep rib behind each seam
        line = [(.30 + (R - .34) * k / 7, z0 + curve(.30 + (R - .34) * k / 7) - .012) for k in range(8)]
        low = [(r, z - .16 * (1 - (r - .3) / R) ** 1.2 - .02) for r, z in line]
        rib = cut_out([*line, *reversed(low)], .014, AL)
        bowl += spin_rib(rib, a)
    for r in (.95, 1.65):
        bowl.append(tube([(r * math.cos(math.tau * i / 48), r * math.sin(math.tau * i / 48), z0 + curve(r) - .07) for i in range(50)], .016, AL, sides=8))
    bowl.append(tube([(R * math.cos(math.tau * i / 60), R * math.sin(math.tau * i / 60), z0 + curve(R)) for i in range(62)], .024, AL, sides=8))
    bowl += [lathe([(0, .02), (.24, .02), (.28, .05), (.32, .16), (.32, z0 + .015), (.29, z0 + .03), (0, z0 + .03)], SAGE, turn=(90, 0, 0), sides=48), *bolts(.26, 10, .012, (0, 0, z0 + .028)), tube([(-.42, 0, 0), (.42, 0, 0)], .055, STEEL, sides=20), box((.50, .24, .16), (0, -.12, -.06), PLAIN_W, .02), *[tube([(s * .18, 0, .02), (s * .25, 0, .18)], .03, STEEL) for s in (-1, 1)]]
    # An elevation gear behind it, and a counterweight
    bowl += [box((.34, .22, .20), (0, -.11, -.30), CHAR, .02), *[box((.03, .05, .22), (s * .12, -.025, -.20), STEEL) for s in (-1, 1)]]
    focus = z0 + 1.55
    for i in range(3):
        a = math.tau * i / 3 + .5
        bowl += [tube([(1.72 * math.cos(a), 1.72 * math.sin(a), z0 + curve(1.72)), (.10 * math.cos(a), .10 * math.sin(a), focus + .03)], .016, AL, sides=10), box((.08, .05, .04), (1.72 * math.cos(a), 1.72 * math.sin(a) - .025, z0 + curve(1.72)), STEEL, .006)]
    bowl += [lathe([(.17, focus - .10), (.175, focus - .10), (.10, focus + .02), (.10, focus + .16), (.085, focus + .18), (0, focus + .18)], "moon_metal #c99a4a", turn=(90, 0, 0), sides=36), lathe([(0, focus - .02), (.12, focus - .06)], CHAR, turn=(90, 0, 0), sides=28), lathe([(.112, focus + .02), (.118, focus + .025), (.118, focus + .05), (.112, focus + .055)], ORANGE, turn=(90, 0, 0), sides=36), *cable([(0, .05, focus + .18), (.04, .10, focus + .16), (.10 * math.cos(.5), .10 * math.sin(.5) + .03, focus + .02), (1.7 * math.cos(.5), 1.7 * math.sin(.5) + .02, z0 + curve(1.72) + .03)], .008)]
    crank = [lathe([(.022, 0), (.022, .02), (.014, .024), (0, .024)], STEEL, turn=(90, 0, 0), sides=20), side(softened([(.008, -.02), (.024, -.02), (.024, .185), (.008, .185)], .006), .028, AL), lathe([(.012, .02), (.020, .026), (.023, .05), (.021, .10), (.014, .112), (0, .114)], ORANGE, (0, .16, 0), (90, 0, 0), 20)]
    finish("dish", {"foot": foot_, "yoke": yoke, "bowl": bowl, "crank": crank}, .25, .45)
    if "--look" in sys.argv:
        put([bpy.data.objects["yoke"]], (0, 3.1, 0))
        put([bpy.data.objects["bowl"]], (0, 3.52, 0), (-12, 0, 0))
        see("/tmp/control/look_dish.png", (5.2, 2.2, 6.0), (0, 2.6, 0), 34, (1100, 1100))


def spin_rib(rib, a):
    """A rib drawn as (r, z) in the plane of the first angle, turned to angle `a` around +Z."""
    flat = Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0))) # x stays, the outline's height becomes the way forward
    move = turned(0, 0, math.degrees(a)) @ turned(90, 0, 0)
    rib.matrix_world = move @ rib.matrix_world
    return [rib]


@model
def array():
    """Posts and gear box of the solar array, one wing without its cells, and the hand wheel."""
    posts = []
    for x in (-5.72, -.44, .44, 5.72):
        for s in (-1, 1):
            posts += [tube([(x, 1.68, s * .03), (x, -.25, s * .72)], .034, AL, sides=12), lathe([(0, 0), (.20, 0), (.21, .012), (.17, .035), (.05, .06), (.04, .09)], SAGE, (x, -.10, s * .67), sides=28)]
        posts += [tube([(x, .50, -.44), (x, .50, .44)], .022, AL, sides=10), tube([(x, 1.1, -.22), (x, 1.1, .22)], .018, AL, sides=8), *put([lathe([(.10, -.055), (.11, -.05), (.11, .05), (.10, .055), (0, .055)], PLAIN_W, turn=(0, 0, 90), sides=32), lathe([(0, -.055), (.10, -.055)], PLAIN_W, turn=(0, 0, 90), sides=32), lathe([(.111, -.02), (.114, -.016), (.114, .016), (.111, .02)], ORANGE, turn=(0, 0, 90), sides=32)], (x, 1.63, 0)), box((.12, .05, .16), (x, 1.50, 0), STEEL, .008)]
    for s in (-1, 1): # Long braces
        for z in (-.4, .4):
            posts.append(tube([(s * .44, .55, z), (s * 5.72, .55, z)], .014, AL, sides=8))
    posts += [lathe([(.16, -.25), (.16, -.02), (.12, .02), (.095, .05), (.085, .9), (0, .9)], PLAIN_W, (0, 0, .2), sides=32), *bolts(.13, 8, .012, (0, .0, .2), (-90, 0, 0)), box((.40, .52, .28), (0, .80, .19), PLAIN_W, .03, steps=3), *put([cut_out(rounded(.35, .46, .02), .010, SAGE, (0, 0, .004), r=.003), *screws(.35, .46, (0, 0, .009), .007, .02), *put(label("ARRAY", .032), (.0, -.20, .0096))], (0, 1.06, .33)), box((.22, .20, .20), (0, 1.32, .12), SAGE_D, .02), tube([(-.44, 1.63, 0), (.44, 1.63, 0)], .045, STEEL, sides=16), *gear(.12, 36, .03, STEEL, at=(0, 1.63, 0), turn=(0, 90, 0), deep=.012), *gear(.05, 16, .04, BRASS, at=(0, 1.49, .06), turn=(0, 90, 0), deep=.010)]
    posts += cable([(.15, .85, .1), (.3, .6, .1), (.36, .1, .3), (.5, -.12, .7), (.9, -.14, 1.3)], .018, "moon_vinyl #a8441a")
    # A wing, 5.2 by 2.2, its cells on top at y 0
    L, D = 5.2, 2.2
    wing = [*[box((L, .06, .035), (0, -.062, z), AL, .006, steps=1) for z in (-D / 2 + .018, D / 2 - .018)], *[box((.035, .06, D), (x, -.062, 0), AL, .006, steps=1) for x in (-L / 2 + .018, -L / 6, L / 6, L / 2 - .018)], box((L - .04, .006, D - .04), (0, -.012, 0), "moon_canvas #c9a24a"), *[box((L - .05, .03, .03), (0, -.045, z), AL, .004, steps=1) for z in (-.72, -.36, .36, .72)],
            tube([(-L / 2 - .10, -.12, 0), (L / 2 + .10, -.12, 0)], .055, PLAIN_W, sides=24), *[t for x in (-2.2, -.87, .87, 2.2) for t in (side(softened([(-.36, -.045), (-.36, -.06), (-.07, -.17), (.07, -.17), (.36, -.06), (.36, -.045)], .01), .02, SAGE, x, .003), lathe([(.057, -.03), (.066, -.026), (.066, .026), (.057, .03)], ORANGE if abs(x) > 2 else STEEL, (x, -.12, 0), (0, 0, 90), 28))], *cable([(-2.4, -.05, .5), (-1.2, -.055, .53), (0, -.05, .5), (1.2, -.055, .53), (2.4, -.05, .5)], .008, "moon_vinyl #a8441a")]
    wheel = [tube([(.13 * math.cos(math.tau * i / 40), .13 * math.sin(math.tau * i / 40), .03) for i in range(42)], .012, ORANGE, sides=10), *[tube([(0, 0, .018), (.13 * math.cos(a), .13 * math.sin(a), .03)], .008, AL, sides=8) for a in (0, 2.094, 4.189)], lathe([(.03, -.02), (.03, .02), (.02, .032), (0, .034)], AL, turn=(90, 0, 0), sides=24), lathe([(.009, .03), (.014, .036), (.016, .06), (.012, .085), (0, .088)], BLACK, (0, .13, 0), (90, 0, 0), 16)]
    finish("array", {"posts": posts, "wing": wing, "wheel": wheel}, .2, .45)
    if "--look" in sys.argv:
        put([bpy.data.objects["wing"]], (3.1, 1.75, 0), (38, 0, 0))
        put([bpy.data.objects["wheel"]], (0, .92, .36))
        see("/tmp/control/look_array.png", (4.5, 2.4, 5.5), (1.5, 1, 0), 30, (1300, 800))


@model
def flood():
    pole = [tube([(math.sin(a) * .06, 1.32, math.cos(a) * .06), (math.sin(a) * .62, -.10, math.cos(a) * .62)], .020, AL, sides=10) for a in [math.tau * i / 3 for i in range(3)]] + [lathe([(0, 0), (.09, 0), (.10, .01), (.06, .03), (.022, .05)], SAGE, (math.sin(a) * .61, -.12, math.cos(a) * .61), sides=24) for a in [math.tau * i / 3 for i in range(3)]] + [tube([(math.sin(a) * .035, .66, math.cos(a) * .035), (math.sin(a) * .33, .66, math.cos(a) * .33)], .011, AL, sides=8) for a in [math.tau * i / 3 for i in range(3)]]
    pole += [lathe([(.034, .55), (.034, 1.9), (.027, 1.92), (.027, 3.40), (0, 3.40)], PLAIN_W, sides=20), lathe([(.034, 1.24), (.075, 1.26), (.08, 1.36), (.034, 1.40)], SAGE, sides=28), lathe([(.034, 1.86), (.048, 1.87), (.048, 1.94), (.030, 1.95)], ORANGE, sides=24), *put(knob(.022), (.048, 1.90, 0), (0, 90, 0)), *cable([(.03, 3.4, -.02), (.05, 3.1, -.04), (.036, 2.4, -.03), (.05, 1.6, -.05), (.04, .9, -.06), (.2, .1, -.3), (.5, -.12, -.6)], .010, "moon_vinyl #a8441a")]
    # The head hangs in a stirrup and is made facing +Z around its own middle.
    head = [box((.62, .36, .15), (0, -.18, -.045), PLAIN_W, .045, steps=4), cut_out(rounded(.64, .38, .05), .03, AL, (0, 0, .045), r=.006, holes=[circle(.128, -.147, 0, 32), circle(.128, .147, 0, 32)]), *[lathe([(.128, .035), (.134, .062), (.124, .066), (.10, .02), (.03, -.02), (0, -.02)], AL, (s * .147, 0, 0), (90, 0, 0), 36) for s in (-1, 1)], *[box((.50, .012, .05), (0, -.12 + i * .034, -.145), SAGE_D, .002, steps=1) for i in range(8)], *put(screws(.64, .38, (0, 0, .06), .007, .02)),
            side(softened([(-.05, .185), (-.05, .195), (.19, .20), (.19, .19)], .002), .66, ORANGE), *[t for s in (-1, 1) for t in (box((.012, .34, .05), (s * .335, -.30, -.045), STEEL, .004), *put([lathe([(.03, 0), (.03, .012), (.02, .03), (0, .032)], CHAR, turn=(90, 0, 0), sides=20)], (s * .342, 0, -.02), (0, 90 * s, 0)))], box((.68, .02, .05), (0, -.31, -.045), STEEL, .004)]
    finish("flood", {"pole": pole, "head": head}, .12, .45)


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(MADE)
    for name in names:
        begin()
        MADE[name]()
    sheet.write()
