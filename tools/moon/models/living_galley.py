#!/usr/bin/env python3
"""The moon base's galley: counters, pantry, water, coffee, oven, the hatch to the table, the lettuce cabinet.

  python3 tools/moon/models/living_galley.py [folder for pictures | -] [only this group]

The counter's places are those of game/props/moon/living_galley.gd, which moves the doors and taps.
"""
from living_kit import *

TOP, FRONT = .92, .32
SPLASH = "moon_living_splash"


def door_front(w, h, handle_right=True):
    """A veneered door with a routed edge and a chrome pull. Its hinge is at the origin, its middle at y 0."""
    made = [board((w, h, .02), (w / 2, -h / 2, 0), TEAK, .003, along="y")]
    made.append(wood(frame_round(w - .06, h - .06, 0, .01, [(0, .0004), (.002, .003), (.006, .003), (.008, .0004)], "#ffffff", w / 2), (.27, .14, .075)))
    side = w - .045 if handle_right else .045
    made += held(bow(.12, (0, 0, 0), CHROME, .026, .005), (side, h * .27, .01))
    for y in (-h * .36, h * .36):
        made.append(lathe([(.006, 0), (.006, .045), (.004, .048), (0, .048)], CHROME, (.002, y - .024, .006), sides=10))
    return shade(made, .03, .4)


@group
def counter():
    made = []
    x0, x1 = -3.14, 2.1
    mid, w = (x0 + x1) / 2, x1 - x0
    # A dark recess for the feet, the bottom shelf, the back and the partitions, all seen when a door opens.
    made += [box((w, .1, .02), (mid, 0, .25), CHAR), box((w, .006, .01), (mid, .088, .262), CHROME), board((w, .02, .62), (mid, .1, -.02), (.55, .4, .27), .001, along="x"), box((w, .74, .01), (mid, .12, -.33), "#d9d2bd r0.5")]
    for i in range(9):
        x = -2.78 + i * .694 if i < 8 else x0 + .01
        made.append(board((.018, .63 if abs(x) < .32 else .765, .615), (x, .105, -.02), (.5, .34, .22), .001, along="y"))
    made.append(board((w, .035, .022), (mid, .845, .296), TEAK, .002, along="x")) # The rail over the doors.
    blank = board((.34, .74, .02), (-2.968, .115, FRONT - .005), TEAK, .003, along="y") # Toward the corner nothing opens.
    made += [blank, *grip(.24, (-2.968, .7, FRONT + .006), out=.035)]
    # Worktop: pale laminate on a dark core, with a rolled steel edge and an upstand at the wall.
    top = flat([(x0, -.35), (2.1, -.35), (2.1, .345), (x0, .345)], .038, TOP, "#ffffff", .002, [[(px, pz) for px, pz in rounded(.6, .42, .05, 0, .012, 5)][::-1]])
    made += [laminate(top), brushed(box((w, .042, .009), (mid, TOP - .042, .3475), "#ffffff", r=.004)), laminate(box((w, .05, .014), (mid, TOP, -.342), "#ffffff", r=.005))]
    # The sink is pressed from one sheet, its rim laid over the edge.
    def r_(a, c, r, y): return ring(a, c, r, y, 0, .012, 5)
    sink = loft([r_(.63, .45, .06, TOP), r_(.628, .448, .06, TOP + .003), r_(.6, .42, .05, TOP + .003), r_(.585, .405, .045, TOP - .004), r_(.575, .395, .05, TOP - .14), r_(.53, .35, .05, TOP - .163), r_(.06, .05, .024, TOP - .168)], "#ffffff", high=True, crease=50)
    made += [brushed(sink), lathe([(.034, 0), (.034, .003), (.026, .004), (.02, .001), (0, .001)], CHROME, (0, TOP - .167, .012), sides=24)]
    made += [lathe([(.004, 0), (.003, .001), (0, .001)], HOLE, (.011 * math.cos(a), TOP - .1655, .012 + .011 * math.sin(a)), sides=6) for a in (0, 1.57, 3.14, 4.71)]
    # Tiles behind, round the port.
    for x, ww, h in ((1.4, 1.38, .68), (-1.86, 2.66, .68), (0.08, 1.24, .235)):
        made.append(box((ww, h, .008), (x, TOP + .05, -.346), SPLASH, r=.001, steps=1))
        made.append(brushed(box((ww, .008, .012), (x, TOP + .05 + h, -.345), "#ffffff", r=.002, steps=1)))
    # Sockets on the tiles.
    for x in (-1.12, -2.02, .86):
        made += [cut_out(rounded(.075, .12, .008), .006, "#efe9da r0.3", (x, TOP + .22, -.339), r=.002)] + [box((.003, .012, .001), (x + s * .009, TOP + .22 + k - .006, -.3355), HOLE) for s in (-1, 1) for k in (-.028, .028)] + bolts([(x, TOP + .22, -.336)], r=.003)
    # Shelves over the counter, each with ends, a lip so that nothing floats off, and a lamp under it.
    for x, ww in ((1.42, 1.28), (-1.86, 2.62)):
        for y in (1.62, 1.98):
            made += [board((ww, .026, .3), (x, y, -.2), TEAK, .005, along="x"), brushed(tube([(x - ww / 2 + .02, y + .075, -.062), (x + ww / 2 - .02, y + .075, -.062)], .005, "#ffffff", sides=8))]
            n = max(2, round(ww / .6))
            made += [tube([(x - ww / 2 + .03 + (ww - .06) * i / n, y + .024, -.062), (x - ww / 2 + .03 + (ww - .06) * i / n, y + .075, -.062)], .0035, CHROME, sides=6) for i in range(n + 1)]
        made += [board((.02, .4, .3), (x + s * (ww / 2 - .01), 1.622, -.2), TEAK, .005, along="y") for s in (-1, 1)]
        made += [box((ww - .16, .022, .07), (x, 1.598, -.13), ENAMEL, r=.006), box((ww - .2, .003, .045), (x, 1.5955, -.13), "#fff0d2 r0.5 g1.4")]
        made += [board((.02, .34, .26), (x + (k - .5) * ww * .36, 1.646, -.21), TEAK, .003, along="y") for k in (() if ww > 2 else (.5,))]
    # Drawer stack marks, a worn edge by the sink: only color.
    shade([m for m in made if m.data.materials[0].name != SPLASH], .09, .45)
    # Pantry: a tall case, eight cold drawers in a dark frame, a vent and hinged foot panel.
    case = []
    def c_(y, inset=0.0): return ring(.71 - inset, .63 - inset, .045, y, 2.46, 0, 5)
    case.append(loft([c_(.06, .02), c_(.075), c_(2.1), c_(2.125, .012), c_(2.135, .05)], ENAMEL, low=True, high=True, crease=40))
    case += [box((.64, .06, .54), (2.46, 0, 0), CHAR), box((.62, 1.18, .004), (2.45, .7, .3135), "#1b1d1d r0.5"), frame_round(.65, 1.21, 1.29, .314, [(0, 0), (0, .012), (.004, .015), (.012, .015), (.015, .006)], CHROME, 2.45)]
    case += grille(.5, .13, (2.45, .2, .316), 7) + [cut_out(rounded(.6, .22, .02), .006, SAGE, (2.45, .5, .317), r=.002), *bolts([(2.45 + sx * .28, .5 + sy * .09, .32) for sx in (-1, 1) for sy in (-1, 1)])]
    case += [cut_out(rounded(.6, .075, .01), .005, ORANGE, (2.45, 1.985, .3165), r=.002), *grip(.3, (2.45, .5, .32))]
    made += shade(case, .05, .45)
    # The narrow cupboard for trays, up to the wall.
    slim = [loft([ring(.36, .6, .03, y, 3.7, 0, 4) for y in (.07, 2.12)] + [ring(.33, .57, .02, 2.13, 3.7, 0, 4)], ENAMEL, low=True, high=True, crease=40), box((.32, .07, .52), (3.7, 0, 0), CHAR)]
    slim += [cut_out(rounded(.32, 1.96, .012), .014, SAGE, (3.7, 1.1, .304), r=.004), *held(bow(.2, (0, 0, 0)), (3.58, 1.1, .31)), *grille(.2, .1, (3.7, 1.94, .3115), 5, frame=SAGE), *label(.2, .036, (3.7, 1.72, .311))]
    made += shade(slim, .05, .4)
    return {"counter": ({"body": made}, True)}, (1.6, 1.9, 4.6), (-.2, .95, 0)


@group
def galley_parts():
    out = {"door": door_front(.68, .74)}
    # One of the pantry's drawers, .295 by .265, with a cup pull, a window for its card and a gasket.
    d = [cut_out(rounded(.293, .263, .014), .02, ENAMEL, (0, 0, 0), r=.005), cut_out(rounded(.283, .253, .012), .006, RUBBER, (0, 0, -.012)), box((.25, .012, .2), (0, -.11, -.12), PANEL), box((.25, .2, .01), (0, -.11, -.22), PANEL)]
    d += [box((.01, .19, .2), (s * .125, -.11, -.12), PANEL) for s in (-1, 1)]
    d += [loft([[(px * k, -.075 + py * k * q, z) for px, py in rounded(.15, .04, .018, 0, 0, 4)] for z, k, q in ((.01, 1.0, 1), (.022, .97, .9), (.032, .86, .7), (.036, .7, .45))], ORANGE, high=True), box((.12, .012, .012), (0, -.097, .0095), HOLE)]
    d += [frame_round(.24, .09, .035, .0095, [(0, 0), (0, .003), (.003, .004), (.006, .001)], CHROME)]
    d += held(folded(.2, .08, .15, "#d9d2bd"), (0, -.09, -.13))
    out["drawer"] = shade(d, .03, .5)
    # The tap: a high spout on a round foot, with a paddle.
    t = [lathe([(.034, 0), (.034, .006), (.022, .012), (.017, .02), (.017, .07), (.0145, .075)], CHROME, (0, TOP, -.24), sides=24), tube([(0, TOP + .06, -.24), (0, 1.17, -.24), (0, 1.27, -.225), (0, 1.3, -.13), (0, 1.27, -.045), (0, 1.215, -.03)], .0115, CHROME, sides=14, smooth=5)]
    t += [lathe([(.0125, 0), (.0145, .003), (.0145, .022), (.0125, .026)], CHROME, (0, 1.208, -.03), sides=18)]
    for s in (-1, 1):
        t += [lathe([(.022, 0), (.022, .005), (.014, .01), (.012, .035), (.018, .04), (.019, .052), (.012, .058), (0, .059)], CHROME, (s * .11, TOP, -.24), sides=18), tube([(s * .11, TOP + .047, -.24), (s * .15, TOP + .056, -.225)], .0045, CHROME, sides=8), lathe([(0, -.008), (.006, -.006), (.008, 0), (.006, .006), (0, .008)], ORANGE if s > 0 else PANEL, (s * .154, TOP + .057, -.2235), sides=10)]
    out["tap"] = shade(t, .03, .4)
    # The rack beside the sink, and what stays by it.
    k = [brushed(loft([ring(.34, .36, .03, TOP + .001, -.6, -.1), ring(.35, .37, .03, TOP + .012, -.6, -.1), ring(.335, .355, .028, TOP + .012, -.6, -.1), ring(.32, .34, .025, TOP + .005, -.6, -.1)], "#ffffff", high=True))]
    k += [tube([(x, TOP + .012, -.22), (x, TOP + .09, -.235), (x, TOP + .09, -.225), (x, TOP + .02, -.12), (x, TOP + .09, .0), (x, TOP + .012, .02)], .0022, CHROME, sides=5, smooth=2) for x in (-.46 - .036 * i for i in range(8))]
    k += [tube([(-.45, TOP + y, z), (-.72, TOP + y, z)], .003, CHROME, sides=6) for y, z in ((.088, -.234), (.088, .0), (.02, -.12))]
    k += [lathe([(0, 0), (.026, 0), (.028, .004), (.028, .1), (.02, .12), (.009, .13), (.009, .142)], "#6f8f3c r0.3", (.37, TOP, -.23), sides=18), lathe([(.011, 0), (.011, .018), (.005, .022), (.005, .035), (0, .035)], ENAMEL, (.37, TOP + .14, -.23), sides=12), tube([(.37, TOP + .172, -.23), (.37, TOP + .175, -.2)], .003, ENAMEL, sides=6)]
    k += seat_cushion(.1, .03, .07, (.47, TOP + .017, -.24), "#d6b34e", (0, 12, 0), corded=False)
    out["rack"] = shade(k, .03, .4)
    # Water: a panel with two guns on coiled hoses, a gauge and a drip tray.
    x = 1.45
    g = [loft([[(x + px, 1.24 + py, z) for px, py in rounded(.64 - i, .48 - i, .035, 0, 0, 5)] for z, i in ((-.338, 0), (-.235, 0), (-.222, .012), (-.219, .03))], SAGE, high=True)]
    g += [cut_out(rounded(.58, .1, .012), .004, PANEL, (x, 1.41, -.217), r=.0015), *bolts([(x + sx * .295, 1.24 + sy * .215, -.219) for sx in (-1, 1) for sy in (-1, 1)])]
    for s in (-1, 1):
        gx = x + s * .15
        g += [lathe([(.04, 0), (.04, .006), (.03, .01), (.03, .03), (.024, .036)], CHROME, (gx, 1.3, -.22), (90, 0, 0), sides=22), tube([(gx, 1.3, -.19), (gx, 1.318, -.12), (gx, 1.31, -.065), (gx, 1.255, -.05)], .013, CHROME, sides=12, smooth=5), lathe([(.009, 0), (.015, .012), (.015, .03), (.012, .034)], RUBBER, (gx, 1.236, -.05), sides=14)]
        g += [loft([ring(.046 * q, .085 * q, .012, y, gx, -.13, 3) for y, q in ((1.334, .9), (1.338, 1), (1.352, 1), (1.358, .85))], ORANGE if s > 0 else ENAMEL, low=True, high=True), lathe([(.006, 0), (.006, .03)], CHROME, (gx, 1.31, -.15), sides=8)]
        # Each has its own valve and hose below.
        g += [tube([(gx + s * .09, 1.02, -.25), (gx + s * .09, .98, -.25), (gx + s * .09, .95, -.29), (gx + s * .09, TOP, -.3)], .009, CHROME, sides=10, smooth=3), lathe([(.014, 0), (.014, .012), (.01, .014)], CHROME, (gx + s * .09, 1.0, -.25), sides=6)]
    g += [lathe([(.042, 0), (.044, .012), (.041, .018), (.037, .018), (.036, .012)], CHROME, (x, 1.33, -.22), (90, 0, 0), sides=28), lathe([(.037, 0), (0, .0005)], "#f4f0e2 r0.5", (x, 1.33, -.208), (90, 0, 0), sides=24), box((.0022, .03, .001), (x + .004, 1.326, -.2065), ORANGE, turn=(0, 0, -35))]
    g += [box((.0015, .005, .0008), (x + .03 * math.sin(a), 1.33 + .03 * math.cos(a) - .0025, -.2068), CHAR, turn=(0, 0, -math.degrees(a))) for a in (math.radians(-120 + 30 * i) for i in range(9))]
    g += [brushed(loft([ring(.56, .25, .02, y, x, -.02) for y in (TOP, TOP + .014)] + [ring(.545, .235, .016, TOP + .014, x, -.02), ring(.53, .22, .014, TOP + .006, x, -.02)], "#ffffff", high=True))]
    g += [tube([(x - .25, TOP + .013, -.11 + i * .026), (x + .25, TOP + .013, -.11 + i * .026)], .0025, CHROME, sides=6) for i in range(8)]
    out["water"] = shade(g, .04, .45)
    # Coffee: a polished urn with a glass gauge, on a warm base, under an orange hood.
    x = -1.5
    c = [brushed(loft([[(x + px, y, -.2 + pz) for px, pz in rounded(.35 - i, .22 - i, .06, 0, 0, 6)] for y, i in ((TOP + .06, 0), (TOP + .42, 0), (TOP + .44, .02))], "#ffffff")), loft([ring(.38 - i, .36 - i, .05, y, x, -.11, 6) for y, i in ((TOP + .43, .02), (TOP + .44, 0), (TOP + .5, 0), (TOP + .515, .015), (TOP + .52, .06))], ORANGE, low=True, high=True), loft([ring(.38 - i, .38 - i, .05, y, x, -.08, 6) for y, i in ((TOP, .01), (TOP + .008, 0), (TOP + .05, 0), (TOP + .06, .014))], CHAR, high=True)]
    c += [lathe([(.075, 0), (.075, .003), (.07, .004), (0, .004)], CHROME, (x, TOP + .06, .02), sides=28), lathe([(.012, 0), (.018, .008), (.02, .03), (.03, .04), (.03, .09)], CHAR, (x, 1.285, .02), sides=18), tube([(x, TOP + .4, -.08), (x, TOP + .42, -.03), (x, TOP + .42, .01)], .016, CHROME, sides=12, smooth=3)]
    c += [tube([(x + .12, TOP + .1, -.075), (x + .12, TOP + .38, -.075)], .007, "#6a3c1c r0.3", sides=10), *[lathe([(.012, 0), (.012, .016), (.009, .018)], CHROME, (x + .12, y, -.075), sides=12) for y in (TOP + .09, TOP + .375)]]
    c += [lathe([(.02, 0), (.02, .008), (.016, .014), (0, .014)], CHAR, (x - .12, TOP + .3, -.09), (90, 0, 0), sides=16), lathe([(.012, 0), (.012, .006), (0, .008)], "#ffb060 r0.3 g1.5", (x - .12, TOP + .38, -.09), (90, 0, 0), sides=12), *label(.08, .024, (x - .12, TOP + .22, -.0895))]
    c += [tube([(x - .17, TOP + .03, -.24), (x - .3, TOP + .01, -.27), (x - .42, TOP + .12, -.3), (x - .52, TOP + .22, -.33)], .0045, RUBBER, sides=6, smooth=4)] # To the socket.
    out["coffee"] = shade(c, .05, .45)
    out["cup"] = mug((0, 0, 0), CREAM, 0, 1.12)
    out["mugs"] = sum((mug((x_, y, z), CREAM if (i % 3) else "#c4922c r0.3", a, 1.12) for i, (x_, y, z, a) in enumerate(((-1.8, TOP, -.15, 40), (-1.91, TOP, -.21, 120), (-1.8, TOP + .088, -.15, 75), (-1.92, TOP, -.09, 20)))), [])
    # Sunup: a glass jar of orange powder with a spoon in front.
    x = -.86
    s_ = [lathe([(0, 0), (.058, 0), (.064, .008), (.064, .115), (.056, .132), (.054, .14)], "#e8862a r0.3", (x, TOP, -.1), sides=28), lathe([(.057, .136), (.06, .138), (.06, .166), (.056, .17), (0, .17)], ENAMEL, (x, TOP, -.1), sides=28), lathe([(.0648, .025), (.0648, .1)], "#f2ead2 r0.5", (x, TOP, -.1), sides=28)]
    s_ += [tube([(x + .085, TOP + .006, .02), (x + .14, TOP + .004, .07)], .0028, CHROME, sides=6), loft([oval(.026, .04, TOP + .002, x + .07, .006, 12), oval(.03, .044, TOP + .008, x + .07, .006, 12), oval(.024, .036, TOP + .005, x + .07, .006, 12)], CHROME, low=True, high=True)]
    out["sunup"] = shade(s_, .02, .4)
    # The oven: a rounded case with a glazed door that folds down.
    x, y0, y1 = -2.42, TOP, 1.44
    o = [box((.05, y1 - y0 - .02, .41), (x + s * .25, y0 + .01, -.1), ENAMEL, r=.014, steps=3) for s in (-1, 1)] + [box((.55, .05, .41), (x, y1 - .05, -.1), ENAMEL, r=.014, steps=3), box((.55, .155, .41), (x, y0 + .012, -.1), ENAMEL, r=.014, steps=3)]
    o += [box((.46, .32, .01), (x, y0 + .15, -.29), "#3a3d3e r0.5"), box((.46, .006, .36), (x, y0 + .168, -.11), "#4a4d4e r0.5"), box((.46, .006, .36), (x, y1 - .055, -.11), "#4a4d4e r0.5"), *[box((.006, .31, .36), (x + s * .223, y0 + .16, -.11), "#4a4d4e r0.5") for s in (-1, 1)]]
    o += [tube([(x - .21 + i * .0525, 1.13, -.27), (x - .21 + i * .0525, 1.13, .07)], .0022, CHROME, sides=6) for i in range(9)] + [tube([(x - .22, 1.128, z), (x + .22, 1.128, z)], .003, CHROME, sides=6) for z in (-.27, -.1, .07)]
    o += [cut_out(rounded(.5, .11, .01), .004, "#c9cdc6 r0.3", (x, y0 + .078, .1065), r=.0015), *[lathe([(.014, 0), (.012, .012), (0, .012)], RUBBER, (x + sx * .22, y0, -.1 + sz * .16), sides=12) for sx in (-1, 1) for sz in (-1, 1)]]
    o += held(grille(.3, .05, (0, 0, 0), 4, frame=ENAMEL), (x, y1 - .01, -.2), (-90, 0, 0))
    out["oven"] = shade(o, .06, .45)
    e = [cut_out(rounded(.445, .285, .02), .024, SAGE, (0, .14, 0), r=.006, holes=[rounded(.3, .15, .025, 0, -.012)[::-1]]), cut_out(rounded(.312, .162, .028, 0, 0), .006, "#0f0c0a r0.3", (0, .128, .001)), frame_round(.32, .17, .128, .0105, [(0, 0), (0, .004), (.004, .005), (.01, .004), (.012, 0)], CHROME), *grip(.3, (0, .247, .012), out=.03)]
    out["oven_door"] = shade(e, .03, .4)
    out["knob"] = shade([lathe([(.024, 0), (.024, .004), (.018, .008), (.0165, .026), (.013, .03), (0, .03)], CHAR, (0, 0, -.014), (90, 0, 0), sides=24), box((.004, .018, .003), (0, 0, .0145), ORANGE)], .02, .4)
    # A stool for the hatch: a round padded seat with a chrome band, a post and a ring for the feet.
    # The kettle for the cooker, its spout toward +x.
    q = [lathe([(0, 0), (.088, 0), (.096, .006), (.1, .03), (.092, .07), (.07, .104), (.046, .12)], ORANGE, sides=40), lathe([(.046, .119), (.049, .121), (.046, .126), (.03, .134), (.012, .138), (.008, .142), (.013, .15), (.011, .16), (0, .163)], CHROME, sides=30), lathe([(.0965, .006), (.099, .008), (.0975, .011)], CHROME, sides=40)]
    q += [loft([[(x + px * math.sin(a), y + px * math.cos(a), pz) for px, pz in ((r * math.cos(t), r * math.sin(t)) for t in (math.tau * i / 12 for i in range(12)))] for x, y, r, a in ((.075, .055, .024, 2.2), (.105, .078, .019, 2.35), (.125, .105, .014, 2.6), (.137, .128, .0125, 2.7))], ORANGE, high=True), lathe([(.0135, -.004), (.0145, 0), (.0135, .006), (.006, .009), (0, .009)], CHROME, (.138, .13, 0), (0, 0, -28), sides=16)]
    q += [tube([(-.055, .115, 0), (-.062, .19, 0), (-.03, .222, 0), (.03, .222, 0), (.056, .19, 0), (.05, .118, 0)], .0045, CHROME, sides=10, smooth=4), tube([(-.032, .221, 0), (.032, .221, 0)], .0095, "#3a271a r0.5", sides=14)]
    out["kettle"] = shade(q, .03, .35)
    out["plate_a"], out["plate_b"] = plate((0, 0, 0), .098, CREAM, MUSTARD + " r0.3"), plate((0, 0, 0), .098, "#e0c98e r0.3")
    return {"parts_galley": (out, False)}, (1.6, 1.9, 2.4), (-.4, 1.1, -.1)


@group
def hatch():
    """The counter between the kitchen and the table, along x, 4.2 long. The table's side is +z."""
    made, L = [], 4.2
    made += [box((L - .06, .1, .4), (0, 0, -.06), CHAR), board((L, .78, .022), (0, .1, .13), TEAK, .002, along="y"), box((L, .78, .012), (0, .1, -.285), PANEL)]
    # The table's side is ribbed walnut, with a steel rail to put a foot on.
    made += [board((.032, .74, .016), (-L / 2 + .05 + i * (L - .1) / 60, .12, .148), TEAK, .005, along="y") for i in range(61)]
    made += [brushed(tube([(-L / 2 + .12, .2, .27), (L / 2 - .5, .2, .27)], .019, "#ffffff", sides=14))] + [tube([(x, .2, .27), (x, .2, .14)], .012, CHROME, sides=10) for x in (-1.9, -.75, .4, 1.5)]
    made += [board((.026, .88, .44), (s * (L / 2 - .013), 0, -.07), TEAK, .005, along="y") for s in (-1, 1)]
    top = flat([(-L / 2 - .01, -.31), (L / 2 + .01, -.31)] + arc_(L / 2 - .22, .05, .23) + [(-L / 2 - .01, .28)], .04, TOP, "#ffffff", .003)
    made += [laminate(top), brushed(box((L, .038, .01), (0, TOP - .04, -.312), "#ffffff", r=.004))]
    # The kitchen's side: six doors and a row of drawers, closed.
    n, w = 6, (L - .06) / 6
    for i in range(n):
        x = -L / 2 + .03 + w * (i + .5)
        made += [board((w - .012, .56, .02), (x, .115, -.3), TEAK, .003, along="y"), board((w - .012, .165, .02), (x, .69, -.3), TEAK, .003, along="x"), *grip(.12, (x, .775, -.31), turn=(0, 180, 0)), *held(bow(.12, (0, 0, 0)), (x + (w / 2 - .06) * (1 if i % 2 else -1), .55, -.31), (0, 180, 0))]
    shade(made, .08, .45)
    # Over it, open on both sides, hang the crockery shelves on steel posts from the ceiling.
    up, x0, x1 = [], -1.95, .75
    m, w = (x0 + x1) / 2, x1 - x0
    for y in (1.56, 1.9, 2.24):
        up += [board((w, .024, .34), (m, y, -.04), TEAK, .005, along="x")]
        if y < 2.2:
            up += [brushed(tube([(x0 + .02, y + .06, z), (x1 - .02, y + .06, z)], .0045, "#ffffff", sides=8)) for z in (-.2, .12)]
    up += [board((.022, .7, .34), (x, 1.562, -.04), TEAK, .005, along="y") for x in (x0, m - .4, m + .45, x1)]
    up += [brushed(tube([(x, 2.26, z), (x, 2.9, z)], .011, "#ffffff", sides=12)) for x in (x0 + .06, m, x1 - .06) for z in (-.16, .08)] + [lathe([(.03, 0), (.028, -.008), (.013, -.012)][::-1], CHROME, (x, 2.9, z), sides=18) for x in (x0 + .06, m, x1 - .06) for z in (-.16, .08)]
    up += [box((w - .3, .02, .07), (m, 1.54, -.04), ENAMEL, r=.006), box((w - .36, .003, .045), (m, 1.5385, -.04), "#fff0d2 r0.5 g1.4")]
    shade(up, .08, .45)
    ware = []
    for i in range(3): # Stacks of plates and bowls, glasses, the coffee things.
        for k in range(5 - i):
            ware += plate((x0 + .16 + i * .24, 1.585 + k * .011, -.04), .1 - .008 * i, CREAM if (k + i) % 3 else "#d8b15a r0.3")
    for i in range(3):
        for k in range(3):
            ware.append(lathe([(0, 0), (.03, 0), (.034, .006), (.062, .042), (.0605, .044), (.032, .01), (0, .008)], ("#e2cf98 r0.3", CREAM, "#7f8b46 r0.3")[(i + k) % 3], (m - .27 + i * .16, 1.585 + k * .014, -.04), sides=20))
    for i in range(8):
        ware += tumbler((m + .53 + (i % 4) * .1, 1.585, -.12 + .13 * (i // 4)), finish=("#c8862a r0.3", "#7f8b46 r0.3")[(i // 4)])
    ware += tin((x0 + .14, 1.925, -.04), .05, .15, "#a0482a r0.3") + tin((x0 + .27, 1.925, -.05), .045, .12, "#c4922c r0.3") + tin((x0 + .385, 1.925, -.04), .04, .095, "#6f7a3a r0.3")
    ware += [lathe([(0, 0), (.06, 0), (.075, .02), (.07, .12), (.045, .17), (.043, .2), (.047, .205), (.04, .2)], "#d2571e r0.3", (x0 + .56, 1.925, -.04), sides=24), tube([(x0 + .625, 2.09, -.04), (x0 + .69, 2.08, -.04), (x0 + .69, 1.99, -.04), (x0 + .635, 1.96, -.04)], .007, "#d2571e r0.3", sides=8, smooth=3)]
    for i in range(5):
        ware += mug((m - .3 + i * .14, 1.925, -.04), (CREAM, "#c4922c r0.3", "#6f7a3a r0.3")[i % 3], 60 + 25 * i, 1.12)
    ware += plant_pot(.055, .1, (m + .62, 1.925, -.04)) + held(folded(.3, .09, .22, "#d6b34e"), (x1 - .24, 1.925, -.04))
    # And on the counter: a napkin block, salt and pepper, a fruit bowl.
    ware += [box((.13, .012, .1), (1.2, TOP, .02), "#5c3d28 r0.5", r=.004)] + [box((.004, .09, .1), (1.2 + s * .05, TOP + .01, .02), CHROME, r=.0015, steps=1) for s in (-1, 1)] + [box((.085, .075, .09), (1.2, TOP + .012, .02), "#f0ead8 r0.9", r=.004)]
    ware += sum(([lathe([(0, 0), (.017, 0), (.019, .01), (.013, .05), (.015, .058)], c, (1.34 + i * .05, TOP, .03), sides=14), lathe([(.0155, .057), (.014, .07), (0, .074)], CHROME, (1.34 + i * .05, TOP, .03), sides=14)] for i, c in enumerate((CREAM, "#6a4a30 r0.5"))), [])
    ware += held(folded(.34, .02, .22, "#a0482a"), (-1.35, TOP, -.05), (0, 8, 0)) + [brushed(loft([ring(.4, .28, .03, y, -1.35, -.05) for y in (TOP + .021, TOP + .035)] + [ring(.385, .265, .026, TOP + .035, -1.35, -.05), ring(.37, .25, .024, TOP + .027, -1.35, -.05)], "#ffffff", high=True))]
    shade(ware, .04, .4)
    return {"hatch": ({"body": made + up, "ware": ware}, True)}, (2.4, 2.1, 4.6), (-.2, 1.1, 0)


def arc_(cx, cz, r, n=6):
    """A quarter turn from the right end round to the front edge."""
    return [(cx + r * math.cos(math.pi / 2 * i / n), cz + r * math.sin(math.pi / 2 * i / n)) for i in range(n + 1)]


@group
def corner():
    """The counter in the corner, either side of the cooker, under the port. Faces +z. The cooker is at x -.55."""
    made = []
    for x0, x1 in ((-.24, 1.0), (-1.0, -.88)):
        w, m = x1 - x0, (x0 + x1) / 2
        made += [box((w, .1, .5), (m, 0, -.06), CHAR), board((w, .78, .6), (m, .1, -.02), TEAK, .003, along="y"), laminate(box((w, .04, .68), (m, TOP - .04, 0), "#ffffff", r=.004)), brushed(box((w, .04, .01), (m, TOP - .04, .342), "#ffffff", r=.004))]
    made += [board((.40, .2, .02), (-.02, .66, .288), TEAK, .003, along="x"), board((.40, .54, .02), (-.02, .11, .288), TEAK, .003, along="y"), *grip(.12, (-.02, .76, .298)), *held(bow(.12, (0, 0, 0)), (.13, .5, .298))]
    # A bread bin, a jar of spoons, a scale of tins.
    made += [loft([[(.62 + px, TOP + py, z) for px, py in [(-.2, 0), (.2, 0), (.2, .1), (.192, .135), (.17, .166), (.137, .19), (.1, .203), (.05, .207), (-.05, .207), (-.1, .203), (-.137, .19), (-.17, .166), (-.192, .135), (-.2, .1)]] for z in (-.27, -.265, -.02, -.015)], "#d8b15a r0.3", low=True, high=True), *grip(.12, (.62, TOP + .13, -.014)), *label(.12, .03, (.62, TOP + .07, -.0145))]
    made += [lathe([(0, 0), (.05, 0), (.056, .01), (.052, .13), (.055, .14), (.05, .138), (.048, .02), (0, .015)], CREAM, (.02, TOP, -.2), sides=24)]
    for i in range(6):
        a = i * 1.05
        tip = (.02 + .05 * math.cos(a), TOP + .25 + .015 * (i % 3), -.2 + .05 * math.sin(a))
        made += [wood(tube([(.02 + .02 * math.cos(a), TOP + .02, -.2 + .02 * math.sin(a)), tip], .005, "#ffffff", sides=6), PINE) if i % 2 else tube([(.02 + .02 * math.cos(a), TOP + .02, -.2 + .02 * math.sin(a)), tip], .003, CHROME, sides=6)]
        made.append(lathe([(0, -.03), (.014, -.018), (.018, 0), (.012, .02), (0, .026)], "#c89a63 r0.5" if i % 2 else CHROME, tip, (15, 40 * i, 10), sides=10))
        made[-1].scale = (1, 1, 1)
    made += tin((.2, TOP, -.24), .05, .16, "#a0482a r0.3") + tin((.31, TOP, -.25), .044, .13, "#6f7a3a r0.3")
    made += [wood(box((.3, .4, .018), (-.06, TOP + .002, -.3), "#ffffff", r=.007, turn=(-7, 0, 0)), (.7, .5, .3), "y")]
    return {"corner": ({"body": shade(made, .08, .45)}, True)}, (1.2, 1.9, 2.4), (0, .7, 0)


@group
def stool():
    made = [brushed(lathe([(0, 0), (.2, 0), (.205, .006), (.19, .016), (.08, .032), (.03, .06), (.024, .1), (.024, .56)], "#ffffff", sides=36, crease=60)), tube([(.155 * math.cos(math.tau * i / 28), .24, .155 * math.sin(math.tau * i / 28)) for i in range(29)], .009, CHROME, sides=10)]
    made += [tube([(.02 * math.cos(a), .235, .02 * math.sin(a)), (.15 * math.cos(a), .24, .15 * math.sin(a))], .006, CHROME, sides=8) for a in (.5, 2.6, 4.7)]
    made += [lathe([(.03, .54), (.05, .55), (.15, .575), (.176, .58), (.182, .588), (.182, .606), (.176, .612)], CHROME, sides=36)]
    seat = lathe([(0, .6), (.17, .6), (.183, .615), (.188, .635), (.18, .656), (.15, .669), (.06, .672), (0, .664)], "#ffffff", sides=36, crease=70)
    made.append(vinyl(seat, "#c4922c"))
    made += [vinyl(tube([(.186 * math.cos(math.tau * i / 36), .637, .186 * math.sin(math.tau * i / 36)) for i in range(37)], .0035, "#ffffff", sides=6), "#9a7020"), vinyl(lathe([(.012, 0), (.009, .004), (0, .005)], "#ffffff", (0, .664, 0), sides=12), "#9a7020")]
    return {"stool": ({"body": shade(made, .05, .45)}, True)}, (.6, .9, 1.0), (0, .35, 0)


@group
def lettuce():
    """The growing cabinet, 1.56 wide. Trays at .4 and 1.0, lamps over each, tank and pump below."""
    made, w = [], 1.58
    for s in (-1, 1):
        made.append(cut_out([(px, py) for px, py in rounded(.36, 1.98, .06, .02, 1.05)], .026, ENAMEL, (s * (w / 2 - .013), 0, .03), (0, 90, 0), r=.006, holes=[rounded(.2, .36, .05, .02, y)[::-1] for y in (.7, 1.3)]))
    made += [box((w - .05, 1.9, .014), (0, .08, -.125), ENAMEL, r=.002, steps=1), box((w - .05, .02, .34), (0, .07, .03), ENAMEL, r=.004), loft([[(x, y, z) for z, y in ((-.13, 1.93), (-.13, 1.66), (.17, 1.66), (.205, 1.69), (.205, 1.86), (.17, 1.93))] for x in (-w / 2 + .026, w / 2 - .026)], SAGE, low=True, high=True)]
    made += grille(.5, .1, (-.36, 1.78, .206), 6, frame=SAGE) + [cut_out(rounded(.16, .12, .01), .004, PANEL, (.62, 1.78, .207), r=.0015), *bolts([(.62 + sx * .07, 1.78 + sy * .05, .209) for sx in (-1, 1) for sy in (-1, 1)], r=.003)]
    # A thermometer and a clockwork dial on the hood.
    for x in (.12, .3):
        made += [lathe([(.045, 0), (.047, .008), (.043, .014), (.039, .013), (.038, .008)], CHROME, (x, 1.78, .205), (90, 0, 0), sides=28), lathe([(.039, .0), (0, .0004)], "#f4f0e2 r0.5", (x, 1.78, .2135), (90, 0, 0), sides=24), box((.002, .03, .001), (x + .004, 1.775, .2142), ORANGE, turn=(0, 0, 40 - 200 * x))]
        made += [box((.0015, .005, .0006), (x + .033 * math.sin(a), 1.78 + .033 * math.cos(a) - .0025, .2139), CHAR, turn=(0, 0, -math.degrees(a))) for a in (math.tau * i / 12 for i in range(12))]
    for y in (.4, 1.0):
        # A pressed tray with a black lid, holes with collars, and a pipe along the back.
        made += [loft([ring(1.46, .3, .03, y, 0, .04, 4), ring(1.5, .335, .035, y + .09, 0, .04, 4), ring(1.52, .35, .035, y + .1, 0, .04, 4), ring(1.5, .33, .03, y + .102, 0, .04, 4)], ENAMEL, low=True), box((1.49, .008, .32), (0, y + .094, .04), "#26282a r0.5", r=.002, steps=1)]
        for i in range(4):
            made.append(lathe([(.04, 0), (.043, .004), (.04, .008), (.031, .007), (.03, .001), (0, .001)], PANEL, ((i - 1.5) * .34, y + .102, .07 if (i + (0 if y < .5 else 4)) % 2 == 0 else 0), sides=22))
        made += [tube([(-.7, y + .13, -.1), (.7, y + .13, -.1)], .008, PANEL, sides=8)] + [tube([((i - 1.5) * .34, y + .13, -.1), ((i - 1.5) * .34, y + .125, -.05), ((i - 1.5) * .34, y + .108, -.02)], .004, PANEL, sides=6, smooth=2) for i in range(4)]
        made += [loft([[(x, y + .56 + dy, .06 + dz) for dz, dy in ((-.16, 0), (-.13, .035), (.13, .035), (.16, 0), (.15, 0), (.125, .026), (-.125, .026), (-.15, 0))] for x in (-.75, .75)], "#dfe3da r0.3", low=True, high=True)]
        made += [box((.03, .02, .16), (s * .73, y + .555, .06), CHAR) for s in (-1, 1)]
    # The tank, its sight glass, a pump and hoses.
    made += [loft([ring(.62 - i, .26 - i, .04, yy, .36, .04, 5) for yy, i in ((.1, .02), (.115, 0), (.34, 0), (.355, .02))], SAGE_DARK, low=True, high=True), lathe([(.045, 0), (.045, .018), (.038, .024), (0, .024)], ORANGE, (.5, .353, .04), sides=20), tube([(.12, .14, .175), (.12, .32, .175)], .006, "#b9cdb0 r0.3", sides=8), *label(.16, .04, (.42, .24, .1705))]
    made += [lathe([(0, 0), (.055, 0), (.058, .006), (.058, .1), (.05, .112), (.02, .116), (.02, .13), (0, .13)], CHAR, (-.14, .19, .04), (0, 0, 90), sides=22), box((.16, .02, .12), (-.2, .09, .04), CHAR, r=.003), *[box((.012, .05, .03), (-.2 + s * .05, .1, .04), CHAR) for s in (-1, 1)]]
    made += [tube([(-.27, .19, .04), (-.42, .19, .04), (-.7, .24, -.02), (-.73, .5, -.09), (-.7, .53, -.1)], .01, "#cfd6cc r0.5", sides=10, smooth=4), tube([(-.73, .5, -.09), (-.735, .8, -.095), (-.73, 1.1, -.1), (-.7, 1.13, -.1)], .01, "#cfd6cc r0.5", sides=10, smooth=4), tube([(-.02, .19, .04), (.03, .2, .04), (.06, .2, .04)], .01, "#cfd6cc r0.5", sides=8)]
    # Feed, seed packets, a trowel.
    sack = seat_cushion(.26, .12, .2, (-.55, .15, .05), "#cdb88a", (0, 6, 0), .6, corded=False)
    made += sack + held(folded(.24, .07, .18, "#c3ab78"), (-.55, .235, .05), (0, -5, 0))
    made += [box((.075, .1, .006), (-.62 + i * .012, 1.957, .06 + i * .016), ("#6f7a3a r0.9", "#c4922c r0.9", "#a0482a r0.9", "#e8e2d0 r0.9")[i % 4], turn=(-14, 0, 0)) for i in range(5)] + [box((.1, .05, .12), (-.6, 1.931, .08), "#5c3d28 r0.5", r=.003)]
    made += plant_pot(.06, .11, (.6, 1.931, .04), "#b5653a r0.9")
    return {"lettuce": ({"body": shade(made, .08, .4)}, True)}, (1.0, 1.6, 3.4), (0, 1.0, 0)


if __name__ == "__main__":
    run()
