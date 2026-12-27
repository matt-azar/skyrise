#!/usr/bin/env python3
"""Shapes the furniture and fittings of the secret lab's front office, airlock and passages: art/models/lab_front/.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/office_front.py [--look FILE.jpg NAME ...]

Each stands where its prop in tools/floors/lab_front.py stands: feet on y = 0, or its back on a wall at z = 0, facing +Z.
Those that move are put in place by game/props/secret_lab/front_*.gd.
"""
from office_shapes import *

GREENISH, GREENDARK = ENAMEL + "#8d8b74", ENAMEL + "#7c7a65" # The office's steel
FACE = ENAMEL + "#949279"
OAKS = grain("#b98a5a", .12)
TRIM = OAK + "#a87848"
LINO = "#59604a r0.55"
IVORY, SAND, STONE = ENAMEL + "#e8e3d1", ENAMEL + "#bda880", ENAMEL + "#94928a"
ALUMINUM, STEEL = METAL + "#c8cbcc", METAL + "#8c9193"
MAGENTA, YELLOW = "#a81f6b r0.5", "#e0b01c r0.5"


def counter():
    """The public side is +Z, the clerk's -Z. It runs from the wall at x = -3.7 to a free end at 1.6."""
    low, high = -3.7, 1.6
    long, mid = high - low, (low + high) / 2
    out = framed(long, .8, .03, (mid, .12, .225), OAKS, 7, border=.075, sink=.014)
    out += moved_by(framed(.45, .8, .03, (0, .12, 0), OAKS, 1, border=.075, sink=.014), (high - .015, 0, 0), (0, 90, 0))
    out += [box((long - .06, .12, .4), (mid - .02, 0, .0), "#211c17 r0.8"), slab([(0, 0), (.022, 0), (.022, .085), (.014, .1), (0, .104)], long, TRIM, (mid, .118, .24)), slab([(0, 0), (.01, 0), (.024, .02), (.024, .036), (0, .036)], long, TRIM, (mid, .92, .24))]
    # Lino let into a thick rounded edge
    out += [box((long + .03, .042, .63), (mid + .015, .957, 0), TRIM, r=.014, steps=3), box((long - .1, .002, .5), (mid + .005, .9985, 0), LINO), box((long - .092, .0012, .508), (mid + .005, .9985, 0), GOLD)]
    # The clerk's side: open shelves
    out += [box((long - .03, .84, .012), (mid, .1, .2), OAK + "#8a6440"), box((long - .02, .022, .4), (mid, .12, -.01), OAKS(3), r=.004), box((long - .02, .022, .38), (mid, .52, .0), OAKS(5), r=.004)]
    out += [box((.024, .82, .42), (low + .02 + i * (long - .04) / 5, .12, -.01), OAKS(i), r=.004) for i in range(6)]
    out += [box((long, .05, .024), (mid, .905, -.215), TRIM, r=.004)]
    return shade(out, .12, .55, 16)


def counter_things():
    """A letter tray, a speaker, a blotter, a pen on a chain, a card and the pad for the stamp, on a top at y = 0."""
    out = [box((.46, .004, .31), (.72, 0, .02), "#4b5641 r0.95", r=.0015), *[cut_out([(0, 0), (.05, 0), (0, .05)], .0016, "#5a3122 r0.45", at=(.72 + a * .23, .0048, .02 + b * .155), turn=(-90, 0, {(-1, 1): 0, (1, 1): 90, (1, -1): 180, (-1, -1): 270}[(a, b)])) for a in (-1, 1) for b in (-1, 1)]]
    out += [box((.21, .0012, .15), (.71, .004, .02), CARDS, turn=(0, 1.5, 0))]
    # Tray: folded steel with a dropped front
    tray = GREENISH
    out += [box((.27, .0025, .345), (.02, .008, .05), tray), *[slab([(-.172, 0), (.172, 0), (.172, .022), (.12, .05), (-.172, .05)], .003, tray, (.02 + s * .134, .008, .05)) for s in (-1, 1)], box((.27, .05, .003), (.02, .008, -.121), tray)]
    out += [box((.215, .003, .285), (.02 + (i % 3 - 1) * .003, .011 + i * .0032, .055), CARDS, turn=(0, (i * 41) % 5 - 2, 0)) for i in range(7)]
    out += [lathe([(0, 0), (.008, 0), (.007, .008), (0, .008)], SOFT, at=(.02 + a * .115, 0, .05 + b * .14), sides=8) for a in (-1, 1) for b in (-1, 1)]
    # Pen stand and its chain
    out += [lathe([(0, 0), (.05, 0), (.052, .004), (.047, .013), (.02, .017), (.011, .03), (.0085, .03), (.0075, .02), (0, .02)], BLACK, at=(.3, 0, .17), sides=24), tube([(.3, .024, .17), (.355, .115, .15)], .0045, "#1d2f55 r0.3", sides=8), tube([(.3, .02, .17), (.289, .003, .178)], .001, GOLD, sides=4)]
    out += [tube([(.349, .112, .152), (.40, .03, .14), (.37, .004, .09), (.30, .004, .08), (.268, .004, .13), (.28, .012, .165)], .0017, CHROME, smooth=5, sides=4)]
    # Speaker: a crackled case with a pressed grille and two knobs
    x = -.35
    out += [sunk(.18, .135, .1, (x, .006, 0), CRACKLE + "#6d6a5e", .012, .004, .008, steps=2), *[box((.13, .004, .003), (x, .048 + i * .0105, .0465), CHROME, r=.001, steps=1) for i in range(8)], box((.134, .09, .001), (x, .044, .0462), "#0f0f0f r0.95")]
    out += [lathe([(.011, 0), (.0125, .003), (.009, .005), (.008, .014), (0, .015)], BLACK, at=(x + s * .04, .026, .046), turn=(90, 0, 0), sides=14) for s in (-1, 1)] + [box((.02, .006, .02), (x + a * .07, 0, b * .035), SOFT) for a in (-1, 1) for b in (-1, 1)]
    out += [tube([(x, .03, -.05), (x, .012, -.075), (x + .02, .005, -.12), (x + .05, .004, -.24)], .0035, SOFT, smooth=4, sides=6)]
    # Card on an easel
    out += [box((.185, .105, .0025), (1.3, .003, .094), CARDS, turn=(-14, 0, 0)), box((.2, .012, .055), (1.3, 0, .085), TRIM, r=.004)]
    out += [sunk(.1, .012, .07, (.888, 0, .115), CRACKLE + "#3a3a38", .007, .005, .002, up=True), box((.084, .002, .054), (.888, .007, .115), "#5a1f28 r0.95")]
    return shade(out, .06, .5, 16)


def files():
    """A four-drawer cabinet without its drawers, whose faces stand at z = 0.3."""
    out = [box((.52, 1.335, .598), (0, .05, 0), GREENISH, r=.009, steps=2), box((.5, .055, .55), (0, 0, -.01), "#25241f r0.7")]
    out += [box((.49, .293, .005), (0, .94 - i * .325 + .1385, .2985), "#15150f r0.95") for i in range(4)]
    out += [box((.494, .028, .0075), (0, .911 + .16 - i * .325 + .0, .2985), GREENDARK) for i in range(3)]
    return shade(out, .05, .4, 12)


def file_face():
    """The front of one of its drawers, 0.48 by 0.3, with its middle at the origin and its face at z = 0.011."""
    out = [sunk(.48, .3, .022, (0, -.15, 0), FACE, .024, .004, .005, slope=.004, steps=2)]
    out += holder(0, .051, .007, .13, .05) + cup_pull(0, -.045, .007, .12)
    out += [lathe([(.011, 0), (.011, .006), (.008, .008), (0, .008)], CHROME, at=(.17, .05, .007), turn=(90, 0, 0), sides=14), box((.0015, .008, .001), (.17, .046, .0151), "#141414 r0.9")]
    return shade(out, .04, .5, 16)


def desk_face(high):
    """A desk's drawer front, 0.37 wide."""
    return lambda: shade([sunk(.37, high, .022, (0, -high / 2, 0), FACE, .02, .0035, .005, slope=.003, steps=2), *cup_pull(0, high * .5 - .055, .0075, .13)], .04, .5, 16)


def secret_door():
    """Two cabinets and four boxes on them, all one hollow front on castors. Its back is plywood. Faces at z = 0.44."""
    out = []
    for side in (-1, 1):
        x = side * .275
        whole = [box((.535, 1.335, .42), (0, .05, .21), GREENISH, r=.009, steps=2), box((.5, .055, .39), (0, .012, .2), "#25241f r0.7")]
        whole += [box((.49, .293, .005), (0, .94 - i * .325 + .1385, .4192), "#15150f r0.95") for i in range(4)]
        for i in range(4):
            whole += moved_by(file_face(), (0, 1.225 - i * .325, .423))
        for k in range(2):
            whole += moved_by(stock.file_box("#b99a68" if (k + side) % 2 else "#a98d5e", .5, .365, .4), (.008 * (k - side), 1.387 + k * .37, .21), (0, 1.2 * (k - .5) * side, 0))
        out += moved_by(whole, (x, 0, 0))
    ply = OAK + "#d9b98a"
    out += [box((1.12, 2.1, .014), (0, .06, -.004), ply, r=.002), *[box((1.1, .07, .024), (0, .2 + i * .88, -.022), OAK + "#b08a5c", r=.003) for i in range(3)], *[box((.07, 1.76, .022), (s * .5, .27, -.021), OAK + "#b08a5c", r=.003) for s in (-1, 1)]]
    out += [box((math.hypot(.9, .8), .06, .02), (0, .665 + i * .88 - .03, -.021), OAK + "#a98354", r=.003, turn=(0, 0, 41 * (1 - 2 * i))) for i in range(2)]
    out += [screw(s * .5, .235 + i * .88 + k * .02, -.0345, turn=(-90, 0, 0)) for s in (-1, 1) for i in range(3) for k in (-1, 1)]
    for part in pull(0, 0, 0, .16, IRONY):
        out += moved_by([part], (.36, 1.115, -.034), (0, 180, 0))
    for x in (-.48, .48):
        for z in (.06, .36):
            out += [lathe([(0, -.012), (.02, -.012), (.022, -.008), (.022, .008), (.02, .012), (0, .012)], SOFT, at=(x, .022, z), turn=(0, 0, 90), sides=14), box((.034, .034, .03), (x, .026, z), IRONY, r=.003)]
    return shade(out, .06, .45, 12)


def desk():
    """A steel desk for one person at -Z... its drawers and knees face +Z. The drawers' faces are not here."""
    out = [box((1.6, .03, .78), (0, .727, 0), LINO, r=.003), slab([(-.401, 0), (.401, 0), (.405, .006), (.405, .024), (.401, .03), (-.401, .03), (-.405, .024), (-.405, .006)], 1.622, CHROME, (0, .7225, 0), r=.002)]
    out[0].matrix_world = Matrix.Translation(game(0, .7305, 0))
    for s in (-1, 1):
        x = s * .56
        out += [box((.43, .655, .68), (x, .065, 0), FACE, r=.016, steps=3), box((.385, .575, .0048), (x, .092, .3395), "#15150f r0.95"), box((.36, .07, .6), (x, 0, -.01), "#25241f r0.7")]
        out += [box((.385, .022, .0072), (x, y, .3395), GREENDARK) for y in (.322, .499)]
    out += [sunk(.69, .5, .02, (0, .2, -.31), FACE, .05, .006, .004, turn=(0, 180, 0)), box((.69, .06, .012), (0, .66, .3), FACE, r=.004), box((.69, .02, .6), (0, .7, 0), FACE)]
    out += [lathe([(.014, 0), (.018, .003), (.018, .02), (.01, .026)], SOFT, at=(s * .56 + a * .15, 0, b * .26), sides=10) for s in (-1, 1) for a in (-1, 1) for b in (-1, 1)]
    return shade(out, .1, .5, 16)


def desk_things():
    """What lies on Miss Crane's desk, on a top at y = 0. Her side is +Z."""
    out = [box((.52, .003, .37), (0, 0, .12), "#4b5641 r0.95"), *[box((.035, .006, .372), (s * .243, 0, .12), "#5a3122 r0.45", r=.002) for s in (-1, 1)]]
    # The nameplate and two trays on posts
    out += [slab([(-.026, 0), (.026, 0), (.006, .05), (-.006, .05)], .27, WALNUT + "#8a6a52", (.42, 0, -.325), r=.002)]
    for y in (.012, .1):
        out += [box((.27, .002, .345), (-.6, y, .12), GREENISH), *[slab([(-.172, 0), (.172, 0), (.172, .014), (.13, .034), (-.172, .034)], .0025, GREENISH, (-.6 + s * .134, y, .12)) for s in (-1, 1)], box((.27, .034, .0025), (-.6, y, -.051), GREENISH)]
        out += [box((.213, .0035, .28), (-.6 + (i % 3 - 1) * .003, y + .002 + i * .0036, .125), CARDS, turn=(0, (i * 53) % 5 - 2, 0)) for i in range(6 if y < .05 else 3)]
    out += [tube([(-.6 + a * .131, 0, .12 + b * .16), (-.6 + a * .131, .128, .12 + b * .16)], .0035, CHROME, sides=6) for a in (-1, 1) for b in (-1, 1)]
    # Pencils in a cup, a mug of coffee gone cold, a paperweight-sized ink bottle and a stapler
    out += [lathe([(0, 0), (.033, 0), (.035, .003), (.036, .088), (.034, .091), (.032, .088), (.031, .006), (0, .006)], "#8f3328 r0.4", at=(.66, 0, -.2), sides=20)]
    for i, (tip, lean, tone_) in enumerate(((3, -8, "#c39a2c"), (-6, 5, "#c39a2c"), (5, 9, "#8a2f26"), (-3, -4, "#3d5a48"))):
        out += moved_by([lathe([(0, 0), (.0036, 0), (.0036, .145), (.0008, .158), (0, .16)], tone_ + " r0.5", sides=6)], (.655 + (i % 2) * .012, .006, -.206 + (i // 2) * .012), (tip, 0, lean))
    out += [lathe([(0, 0), (.032, 0), (.036, .006), (.04, .045), (.0405, .088), (.039, .091), (.037, .088), (.036, .045), (.03, .009), (0, .009)], "#e4dfcd r0.3", at=(.3, 0, .3), sides=24), lathe([(0, 0), (.0365, 0)], "#2a180e r0.15", at=(.3, .066, .3), sides=20),
            tube([(.338, .074, .3), (.365, .072, .3), (.372, .046, .3), (.36, .024, .3), (.336, .02, .3)], .0055, "#e4dfcd r0.3", smooth=4, sides=8)]
    out += [lathe([(0, 0), (.026, 0), (.028, .004), (.028, .03), (.014, .04), (.014, .046), (.0165, .046), (.0165, .06), (0, .061)], "#14161f r0.12", at=(.52, 0, -.22), sides=18)]
    out += [box((.03, .008, .13), (.5, 0, .1), BLACK, r=.003, turn=(0, 24, 0)), box((.022, .018, .125), (.5, .014, .1), CRACKLE + "#4a4c4a", r=.006, turn=(5, 24, 0))]
    return shade(out, .06, .5, 16)


def low_shelf():
    """A long low bookcase, 1.5 by 0.86 by 0.3, its back on the wall at z = 0."""
    out = [box((1.5, .028, .32), (0, .835, .16), TRIM, r=.007, steps=2), box((1.46, .76, .01), (0, .07, .006), OAK + "#8a6440"), box((1.44, .07, .26), (0, 0, .14), OAK + "#6d4c32")]
    out += [box((.024, .765, .29), (x, .07, .15), OAKS(i), r=.003) for i, x in enumerate((-.735, 0, .735))] + [box((.71, .02, .275), (x, y, .148), OAKS(i), r=.003) for i, (x, y) in enumerate(((-.367, .07), (.367, .07), (-.367, .45), (.367, .45)))]
    return shade(out, .1, .5, 16)


BALUSTER = [(.013, 0), (.013, .08), (.018, .1), (.0195, .28), (.0125, .46), (.018, .475), (.013, .49), (.013, .565)]


def low_rail():
    """A wooden rail 2.3 long to keep the public from the desks, 0.86 high. Its left end is on a wall."""
    e = 1.15
    out = [box((2.28, .034, .085), (0, .826, 0), TRIM, r=.012, steps=3), box((2.24, .06, .034), (0, .12, 0), TRIM, r=.004), box((2.24, .05, .034), (0, .74, 0), TRIM, r=.004)]
    out += [box((.075, .9, .075), (e - .038, 0, 0), TRIM, r=.006, steps=2), box((.09, .016, .09), (e - .038, .9, 0), TRIM, r=.006), box((.06, .826, .06), (.03 - e, 0, 0), TRIM, r=.005), box((.05, .13, .05), (0, 0, 0), TRIM, r=.004)]
    out += [lathe(BALUSTER, OAKS(i), at=(-1.01 + i * .134, .178, 0), sides=8) for i in range(16)]
    return shade(out, .08, .5, 14)


def gate_leaf():
    """A swing gate to match, 1.08 wide, hung at x = 0."""
    w = 1.06
    out = [box((w, .055, .034), (w / 2 + .01, y, 0), TRIM, r=.004) for y in (.12, .74)] + [box((.055, .68, .036), (x, .12, 0), TRIM, r=.004) for x in (.038, w - .018)] + [box((w + .02, .028, .07), (w / 2 + .01, .795, 0), TRIM, r=.01, steps=2)]
    out += [lathe(BALUSTER, OAKS(i + 3), at=(.155 + i * .128, .175, 0), sides=8) for i in range(7)]
    out += [q for y in (.2, .68) for q in hinge(.0, y, .02, .09, .008, GOLD)]
    return shade(out, .08, .5, 14)


def cupboard():
    """A steel stores cupboard with two doors, 0.92 by 1.84 by 0.46, its back at z = 0."""
    grey = ENAMEL + "#8f927f"
    out = [sunk(.92, 1.78, .44, (0, .06, .22), grey, .014, .004, .008, steps=2), box((.88, .06, .4), (0, 0, .21), "#25241f r0.7"), box((.003, 1.75, .001), (0, .075, .4365), "#15150f r0.95")]
    for s in (-1, 1):
        out += [sunk(.44, 1.73, .016, (s * .2235, .085, .444), grey, .03, .004, .005, steps=2)] + [box((.2, .0045, .004), (s * .2235, y + i * .022, .4495), "#26261f r0.9") for y in (.2, 1.62) for i in range(5)]
        out += [q for y in (.25, .95, 1.6) for q in hinge(s * .447, y, .446, .08, .006, CHROME)]
    out += [sunk(.03, .15, .008, (.032, .88, .455), CHROME, .005, .004, .002), box((.018, .1, .016), (.032, .905, .462), CHROME, r=.004), *holder(-.2235, 1.42, .4525, .12, .05)]
    return shade(out, .08, .45, 16)


def buckets():
    """Three fire buckets of sand on a board, 0.95 wide. The board's middle is at y = 0 and its back on the wall."""
    out = [box((.98, .11, .02), (0, -.055, .01), OAK + "#8a6440", r=.004)]
    for x in (-.32, 0, .32):
        out += [lathe([(0, -.3), (.095, -.3), (.1, -.296), (.137, -.045), (.142, -.04), (.139, -.034), (.133, -.04), (.13, -.075)], ENAMEL + "#8f3026", at=(x, 0, .165), sides=20), lathe([(0, -.07), (.08, -.074), (.131, -.085)][::-1], "#b39a6c r1", at=(x, 0, .165), sides=16)]
        out += [tube([(x - .139, -.045, .165), (x - .125, .03, .13), (x - .06, .085, .06), (x, .1, .035), (x + .06, .085, .06), (x + .125, .03, .13), (x + .139, -.045, .165)], .0035, IRONY, smooth=3, sides=5), tube([(x, .02, .018), (x, .02, .045), (x, .05, .05), (x, .105, .048)], .006, IRONY, smooth=2, sides=6)]
    return shade(out, .05, .5, 14)


def weights():
    """Five iron test weights with rings, from fifty pounds down, 0.95 across."""
    out, x = [], -.42
    for i, w in enumerate((.2, .17, .14, .11, .085)):
        h, iron = w * .82, CRACKLE + ("#4a4a48", "#454644", "#4d4c49", "#494a48", "#46474a")[i]
        x += w / 2
        out += [box((w, h, w * .8), (x, 0, 0), iron, r=w * .12, steps=2), box((w * .6, h * .2, w * .4), (x, h * .9, 0), iron, r=w * .05, steps=2)]
        ring = [(x + math.cos(a) * w * .22, h * 1.22 + math.sin(a) * w * .2, 0) for a in [math.tau * k / 14 for k in range(15)]]
        out += [tube(ring, w * .045, IRONY, sides=8), lathe([(.0, 0), (w * .12, 0), (w * .1, .003), (0, .003)], GOLD, at=(x, h * .5, w * .4), turn=(90, 0, 0), sides=16)]
        x += w / 2 + .045
    return shade(out, .06, .5, 16)


def table():
    """The weighing bench: 2.15 by 0.76, its top at y = 0.9. The user's side is +Z."""
    out = [box((2.15, .045, .76), (0, .855, 0), TRIM, r=.009, steps=2), *[box((2.0, .1, .024), (0, .755, z), OAKS(i), r=.003) for i, z in enumerate((.315, -.315))], *[box((.024, .1, .6), (x, .755, 0), OAKS(4), r=.003) for x in (-1, 1)]]
    for x in (-1, 1):
        for z in (-.315, .315):
            out += [box((.075, .24, .075), (x, .615, z), OAKS(2), r=.005), lathe([(.02, 0), (.024, .012), (.018, .03), (.026, .1), (.032, .22), (.035, .3), (.024, .335), (.036, .35), (.036, .365), (.026, .38), (.03, .4)], OAKS(6), at=(x, 0, z), sides=16), box((.07, .22, .07), (x, .4, z), OAKS(2), r=.012, steps=2)]
    out += [box((1.99, .022, .56), (0, .208, -.02), OAKS(7), r=.005), *[box((.05, .045, .63), (x, .185, 0), OAKS(1), r=.005) for x in (-1, 1)]]
    return shade(out, .12, .5, 16)


def measures():
    """The cupboard under the copper measures: 1.8 by 1.02 by 0.44. Its top is at y = 1.02."""
    out = [box((1.74, .06, .36), (0, 0, -.02), "#25241f r0.7"), box((1.76, .88, .4), (0, .06, -.01), GREENISH, r=.007, steps=2), box((1.8, .032, .45), (0, .988, 0), TRIM, r=.009, steps=3), box((1.74, .05, .4), (0, .94, -.01), OAKS(3), r=.003)]
    for i in range(3):
        x = (i - 1) * .58
        out += [sunk(.562, .84, .022, (x, .08, .197), FACE, .05, .006, .005, slope=.004, steps=2)]
        side = 1 if i != 2 else -1
        out += [q for y in (.2, .8) for q in hinge(x - side * .283, y, .208, .07, .005)]
        out += [box((.022, .1, .003), (x + side * .235, .46, .208), CHROME, r=.001), lathe([(.008, 0), (.007, .012), (.014, .02), (.012, .028), (0, .03)], CHROME, at=(x + side * .235, .525, .209), turn=(90, 0, 0), sides=14)]
    # A moulded back with a small shelf rail
    out += [sunk(1.8, .47, .02, (0, 1.018, -.215), OAKS(1), .05, .008, .004), box((1.84, .03, .05), (0, 1.485, -.205), TRIM, r=.007, steps=2)]
    return shade(out, .1, .5, 16)


def regulator():
    """The case of the seconds clock: 1.3 high, 0.42 wide, its back on the wall."""
    wood = WALNUT + "#b0896a"
    deep, light = WALNUT + "#7d5c44", WALNUT + "#c39a78"
    out = [box((.32, 1.14, .012), (0, -.57, .006), deep), *[box((.028, 1.14, .1), (s * .162, -.57, .05), wood, r=.004) for s in (-1, 1)]]
    out += [slab([(0, 0), (.118, 0), (.13, .012), (.13, .026), (.118, .036), (.112, .05), (0, .05)], .4, wood, (0, -.62, 0), r=.002), slab([(0, 0), (.08, 0), (.045, .05), (0, .06)], .24, wood, (0, -.675, 0), r=.002)]
    out += [slab([(0, 0), (.108, 0), (.112, .014), (.128, .026), (.136, .034), (.136, .05), (0, .05)], .42, wood, (0, .555, 0), r=.002)]
    crest = [(-.2, 0), (.2, 0), (.19, .03)] + [(.17 * math.cos(a), .03 + .085 * math.sin(a)) for a in [math.pi * k / 14 for k in range(15)]] + [(-.19, .03)]
    out += [cut_out(crest, .03, wood, at=(0, .605, .06), r=.004), lathe([(0, 0), (.02, 0), (.022, .006), (.012, .012), (.016, .03), (.006, .046), (0, .05)], GOLD, at=(0, .72, .06), sides=14)]
    # Half columns at the front, the dial's board and a brass door frame
    for s in (-1, 1):
        out += [lathe([(.013, 0), (.017, .006), (.013, .018), (.0115, .5), (.011, .98), (.016, .995), (.013, 1.01)], light, at=(s * .162, -.5, .1), sides=12)]
    out += [cut_out(rounded(.292, .31, .004), .02, wood, at=(0, .36, .048), r=.002, holes=[circle(.118, sides=36)[::-1]]), lathe([(.112, 0), (.126, 0), (.128, .006), (.119, .014), (.112, .008)], GOLD, at=(0, .36, .058), turn=(90, 0, 0), sides=36)]
    out += [box((.2, .036, .003), (0, -.53, .012), GOLD, r=.001), box((.292, .012, .02), (0, .2, .092), light, r=.003), box((.292, .012, .02), (0, -.51, .092), light, r=.003)]
    out += [lathe([(.006, 0), (.006, .004), (.0, .005)], GOLD, at=(.15, -.1, .118), turn=(90, 0, 0), sides=10)]
    return shade(out, .06, .5, 18)


def extinguisher():
    """A copper soda-acid bottle, 0.6 high, with its hose clipped round it."""
    copper = "#a8623a r0.3 m0.9"
    out = [lathe([(0, .004), (.07, .004), (.079, 0), (.0875, .003), (.0885, .014), (.0855, .02), (.0865, .034), (.0865, .37), (.0885, .374), (.0885, .386), (.0855, .39), (.078, .425), (.058, .45), (.04, .462), (.037, .478)], copper, sides=32)]
    out += [lathe([(.042, .474), (.045, .478), (.045, .5), (.04, .506), (.024, .512), (.018, .52), (0, .522)], GOLD, sides=24), *[box((.014, .02, .012), (math.sin(a) * .044, .479, math.cos(a) * .044), GOLD, r=.003, turn=(0, math.degrees(a), 0)) for a in [math.tau * k / 6 for k in range(6)]]]
    out += [tube([(-.03, .515, 0), (-.05, .535, 0), (-.05, .575, 0), (-.03, .59, 0), (.03, .59, 0), (.05, .575, 0), (.05, .535, 0), (.03, .515, 0)], .0062, GOLD, smooth=4, sides=8)]
    # An embossed plate wrapped round the front
    plate = sheet((.11, .15), GOLD, turn=(90, 0, 0), parts=(8, 2))
    plate.data.transform(plate.matrix_world)
    plate.matrix_world = Matrix.Identity(4)
    bend(plate, lambda p: Vector((math.sin(p.x / .0885) * .0885, p.y + .24, math.cos(p.x / .0885) * .0885)))
    modify(plate, "SOLIDIFY", thickness=.0014, offset=1)
    out += [plate]
    for i in range(5):
        w = (.07, .05, .08, .074, .06)[i]
        line = sheet((w, .006 if i else .012), "#4a2f1a r0.6 m0.5", turn=(90, 0, 0), parts=(6, 1))
        line.data.transform(line.matrix_world)
        line.matrix_world = Matrix.Identity(4)
        out += [bend(line, lambda p, i=i: Vector((math.sin(p.x / .091) * .0908, p.y + .293 - i * .025, math.cos(p.x / .091) * .0908)))]
    out += [tube([(.03, .458, .02), (.07, .486, .04), (.108, .44, .055), (.108, .3, .05), (.104, .2, .045), (.1, .12, .04)], .0085, SOFT, smooth=5, sides=8), lathe([(.0095, 0), (.0095, .02), (.006, .05), (.0045, .052), (.0045, .0)], GOLD, at=(.1, .125, .04), turn=(180, 0, 0), sides=12)]
    out += [tube([(.088, .3, .0), (.104, .3, .03), (.12, .3, .05), (.108, .3, .064)], .003, GOLD, sides=5, smooth=2), lathe([(.0125, 0), (.0125, .012)], GOLD, at=(.034, .452, .022), turn=(0, 0, -40), sides=10)]
    return shade(out, .06, .45, 18)


def extinguisher_hook():
    """The board it hangs on: 0.24 by 0.72, with a shelf."""
    out = [sunk(.24, .74, .018, (0, -.05, .009), OAK + "#b08a5c", .02, .004, .003), box((.18, .014, .003), (0, .645, .0145), MAGENTA)]
    out += [slab([(0, 0), (.2, 0), (.205, .004), (.205, .016), (.201, .016), (.2, .006), (0, .006)], .2, STEEL, (0, -.012, .014)), *[slab([(0, 0), (.0, -.05), (.012, -.05), (.17, -.002), (.17, 0)], .004, STEEL, (s * .07, -.012, .014)) for s in (-1, 1)]]
    out += [tube([(-.095, .4, .014), (-.098, .4, .1), (-.06, .4, .185), (.0, .4, .205)], .004, STEEL, smooth=3, sides=6), tube([(.095, .4, .014), (.098, .4, .06)], .004, STEEL, sides=6)]
    out += screws(.2, .7, 0, .32, .018)
    return shade(out, .06, .5, 14)


def trial_chairs():
    """Three plywood and steel chairs, whose seats are 0.2, 0.44 and 0.78 high."""
    out = []
    for i, high in enumerate((.2, .44, .78)):
        x = -.85 + i * .85
        ply = OAK + ("#c79a68", "#bd9060", "#c49562")[i]
        seat = box((.42, .013, .41), (0, 0, 0), ply)
        modify(seat, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
        bend(seat, lambda p: Vector((p.x * (1 - .07 * (.2 - p.z) / .4 - .1 * max(0, abs(p.z) / .205 - .8)), p.y + high - .013 - .012 * (1 - (p.x / .21) ** 2) * (1 - (p.z / .3) ** 2) - .02 * max(0, p.z / .205 - .5) ** 1.6 * 2 + .012 * max(0, -p.z / .205 - .6), p.z)))
        back = box((.4, .17, .011), (0, 0, 0), ply)
        modify(back, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
        bend(back, lambda p: Vector((p.x * (1 - .06 * abs(p.y / .17 - .5)), p.y + high + .22, p.z - .205 - .03 * (1 - (p.x / .2) ** 2) - (p.y - .08) * .16)))
        for q in (bevel(seat, .003, 1, 40), bevel(back, .003, 1, 40)):
            out += moved_by([q], (x, 0, 0))
        steel = METAL + "#767b7c"
        for s in (-1, 1):
            q = x + s * .165
            out += [tube([(q + s * .02, .008, .19), (q, high - .045, .16), (q, high - .022, .13), (q, high - .022, -.13), (q, high + .02, -.185), (q, high + .3, -.225)], .0105, steel, smooth=3, sides=8), tube([(q + s * .02, .008, -.2), (q, high - .03, -.12)], .0105, steel, sides=8)]
            out += [lathe([(.013, 0), (.016, .003), (.015, .02), (.0115, .024)], SOFT, at=(q + s * .02, 0, z), sides=8) for z in (.19, -.2)]
            out += [lathe([(.007, 0), (.006, .003), (0, .004)], CHROME, at=(q, high + d, -.212 - (d - .22) * .16), turn=(85, 0, 0), sides=8) for d in (.265, .34)]
            if high > .3:
                out += [tube([(q + s * .02 * (1 - .3), high * .35, .178), (q + s * .02 * .7, high * .35, -.168)], .007, steel, sides=6)]
        out += [tube([(x - .165, high - .03, z), (x + .165, high - .03, z)], .008, steel, sides=6) for z in (.12, -.12)]
        if i == 2:
            out += [tube([(x - .175, .3, .182), (x + .175, .3, .182)], .009, steel, sides=8), box((.3, .012, .06), (x, .305, .182), ply, r=.003)]
    return shade(out, .08, .45, 14)


def mat():
    """Ribbed rubber with a sloped edge, 1.3 by 0.8."""
    grid = bmesh.new()
    rows = ((.65, .4, 0), (.65, .4, .003), (.612, .362, .0115), (.6, .35, .0115), (.6, .35, .007))
    rings = [[grid.verts.new(game(x * a, y, z * b)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for x, z, y in rows]
    for one, two in zip(rings, rings[1:]):
        for i in range(4):
            grid.faces.new((one[i], one[(i + 1) % 4], two[(i + 1) % 4], two[i]))
    grid.faces.new(rings[-1])
    mesh = bpy.data.meshes.new("mat")
    grid.to_mesh(mesh)
    grid.free()
    edge = kit._add("mat", mesh, "#2a2825 r0.8")
    tidy(edge)
    sharpen(edge, 20)
    out = [edge]
    for i in range(45):
        x = -.587 + i * 1.174 / 44
        out.append(slab([(-.35, 0), (.35, 0), (.35, .0045), (-.35, .0045)], .0145, CLOTH + ("#5d5648", "#565042", "#625a4b")[i * 7 % 3], (x, .007, 0)))
    return out


def shower():
    """The decontamination arch: 1.24 clear between two cabinets, 2.46 high, with its blower and duct on top."""
    out = []
    for s in (-1, 1):
        x = s * .74
        out += [box((.24, 2.12, .7), (x, .1, 0), IVORY, r=.022, steps=3), box((.236, .1, .68), (x, 0, 0), "#1d1d1c r0.7")]
        out += [box((.2425, .05, .7025), (x, 1.53, 0), MAGENTA, r=.022, steps=3), box((.2425, .035, .7025), (x, 1.49, 0), YELLOW, r=.022, steps=3)]
        inner = moved_by([sunk(.6, 1.86, .012, (0, .2, 0), ALUMINUM, .03, .006, .003)], (x - s * .116, 0, 0), (0, -90 * s, 0))
        out += inner + moved_by([box((.13, 1.56, .004), (0, .37, .001), "#33362f r0.5"), *[box((.007, 1.6, .012), (k * .07, .35, .002), CHROME, r=.002) for k in (-1, 1)]], (x - s * .121, 0, 0), (0, -90 * s, 0))
        for z in (-.2, .2):
            for i in range(4):
                out += moved_by([lathe([(.026, 0), (.026, .004), (.018, .009), (.0165, .02), (0, .022)], CHROME, sides=8)], (x - s * .117, .42 + i * .45, z), (0, 0, 90 * s))
        # The outer side opens for the filters
        door = [sunk(.58, 1.12, .012, (0, .2, 0), IVORY, .03, .004, .003, slope=.003), *louvers(0, .3, .003, .38, 9, IVORY, .024, .008), *[q for y in (.3, 1.2) for q in hinge(-.295, y, .004, .08, .006)], lathe([(.02, 0), (.02, .005), (.012, .008), (0, .008)], CHROME, at=(.24, .8, .004), turn=(90, 0, 0), sides=16), box((.012, .05, .014), (.24, .775, .012), CHROME, r=.003)]
        out += moved_by(door, (x + s * .1195, 0, 0), (0, 90 * s, 0))
    out += [box((1.72, .25, .7), (0, 2.21, 0), IVORY, r=.022, steps=3), sunk(1.16, .17, .014, (0, 2.25, .348), IVORY, .016, .006, .003), *[sunk(.4, .02, .56, (k * .42 - .0, 2.196, 0), ALUMINUM, .02, .004, .002) for k in (-1, 0, 1)]]
    for k in (-1.2, -.4, .4, 1.2):
        for z in (-.16, .16):
            out.append(moved_by([lathe([(.05, 0), (.048, .008), (.03, .014), (.028, .03), (.05, .042), (.052, .046), (.044, .046), (.02, .034), (0, .034)], CHROME, sides=12)], (k * .3, 2.2, z), (180, 0, 0))[0])
    # The grate: a frame, bearers and bars
    out += [box((1.24, .014, .03), (0, 0, z), IRONY, r=.002) for z in (-.385, .385)] + [box((.026, .014, .76), (x, 0, 0), IRONY, r=.002) for x in (-.607, .607)] + [box((1.2, .001, .75), (0, .0004, 0), "#0f0f0e r0.95")]
    out += [box((1.19, .009, .006), (0, .004, -.352 + i * .032), IRONY) for i in range(23)] + [box((.006, .007, .74), (x, .003, 0), IRONY) for x in (-.3, 0, .3)]
    # Blower, motor and duct up to the ceiling
    out += [lathe([(0, 0), (.2, 0), (.205, .01), (.205, .17), (.2, .18), (.06, .19), (0, .19)], SAND, at=(-.3, 2.635, -.02), turn=(90, 0, 0), sides=28), box((.3, .06, .22), (-.3, 2.455, .07), SAND, r=.006), box((.19, .2, .17), (-.3, 2.64, .07), SAND, r=.006)]
    out += [lathe([(0, 0), (.06, 0), (.066, .006), (.066, .15), (.055, .165), (0, .17)], CRACKLE + "#5c6058", at=(-.3, 2.635, .16), turn=(90, 0, 0), sides=18), box((.1, .1, .1), (-.3, 2.46, .24), IRONY, r=.004)]
    out += [tube([(-.1, 2.72, .07), (.12, 2.72, .07), (.3, 2.74, .05), (.34, 2.85, .02), (.34, 3.0, .02)], .075, METAL + "#a8acad", smooth=6, sides=18)] + [lathe([(.075, 0), (.09, 0), (.09, .012), (.075, .012)], STEEL, at=(.34, y, .02), sides=20) for y in (2.9, 2.985)] + [lathe([(.075, 0), (.09, 0), (.09, .012), (.075, .012)], STEEL, at=(x, 2.72, .07), turn=(0, 0, 90), sides=20) for x in (.0, .1)]
    out += [tube([(.2, 2.46, -.24), (.2, 2.56, -.24), (.26, 2.6, -.24), (.7, 2.6, -.24), (.76, 2.56, -.24), (.76, 2.46, -.24)], .018, STEEL, smooth=4, sides=10), tube([(.78, 2.45, .2), (.78, 3.0, .2)], .011, STEEL, sides=8)]
    # The switch box, a pressure gauge and a plate
    out += [sunk(.14, .18, .034, (.78, 1.11, .366), STEEL, .014, .005, .005, steps=2), lathe([(.041, 0), (.043, .004), (.036, .008), (.034, .004)], CHROME, at=(.78, 1.2, .379), turn=(90, 0, 0), sides=22), tube([(.78, 1.29, .36), (.78, 1.4, .36), (.78, 1.44, .33)], .008, STEEL, sides=8, smooth=2)]
    out += [lathe([(0, 0), (.045, 0), (.048, .004), (.048, .022), (.043, .027), (.041, .02), (0, .02)], IRONY, at=(-.78, 1.32, .351), turn=(90, 0, 0), sides=24), lathe([(0, 0), (.041, 0)], CARDS, at=(-.78, 1.32, .3725), turn=(90, 0, 0), sides=20), box((.0022, .034, .001), (-.783, 1.316, .3735), "#8f3328 r0.5", turn=(0, 0, 35))]
    out += [box((.0015, .007, .0006), (-.78 + math.sin(a) * .034, 1.3165 + math.cos(a) * .034, .3728), "#222 r0.6".replace("#222", "#222222"), turn=(0, 0, -math.degrees(a))) for a in [math.radians(d) for d in range(-120, 121, 30)]]
    return shade(out, .12, .5, 16)


def lockers():
    """Four lockers without their doors: 1.62 wide, 0.44 deep, with a sloping top."""
    tone_, inner = ENAMEL + "#a39c86", ENAMEL + "#8f8872"
    out = [box((1.6, .1, .4), (0, 0, .2), "#25241f r0.7"), box((1.62, 1.82, .012), (0, .1, .006), inner), slab([(0, 0), (.45, 0), (.45, .012), (0, .16)], 1.62, tone_, (0, 1.915, 0), r=.002), box((1.6, .01, .42), (0, .1, .22), inner)]
    out += [box((.014 if 0 < i < 4 else .018, 1.815, .43), (-.8 + i * .4, .1, .22), tone_, r=.002) for i in range(5)] + [box((1.6, .012, .36), (0, 1.33, .2), inner, r=.002)]
    for i in range(4):
        x = -.6 + i * .4
        out += [box((.386, .02, .014), (x, y, .43), tone_, r=.002) for y in (.1, 1.895)]
        out += [tube([(x, 1.225, .02), (x, 1.22, .05), (x, 1.2, .062), (x, 1.19, .05)], .003, CHROME, sides=5), box((.02, .05, .003), (x, 1.2, .013), CHROME), tube([(x - .19, 1.25, .2), (x + .19, 1.25, .2)], .007, STEEL, sides=6)]
    return shade(out, .12, .5, 14)


def locker_door():
    """Its hinges are at x = 0. 0.376 by 1.74, from y = 0.02."""
    tone_ = ENAMEL + "#a69f89"
    w = .376
    out = [sunk(w, 1.74, .02, (w / 2, .02, 0), tone_, .018, .004, .003, slope=.003), *louvers(w / 2, 1.565, .006, .2, 6, tone_, .019, .007), *louvers(w / 2, .13, .006, .2, 6, tone_, .019, .007)]
    out += holder(w / 2, 1.5, .006, .17, .04, card=False) + [box((.17, .04, .001), (w / 2, 1.48, .006), "#e8e3d1 r0.5")]
    # A recessed handle with its latch
    out += [sunk(.05, .16, .008, (w - .055, .84, .0098), CHROME, .006, .006, .002), box((.018, .07, .014), (w - .055, .87, .012), CHROME, r=.004, steps=2), lathe([(.007, 0), (.006, .003), (0, .003)], IRONY, at=(w - .055, .965, .01), turn=(90, 0, 0), sides=10)]
    out += [q for y in (.2, .9, 1.6) for q in hinge(-.001, y, .006, .07, .005, STEEL)]
    return shade(out, .05, .5, 14)


def slat_bench():
    """A locker room's bench: 1.5 long, 0.46 high, slats on two iron stands."""
    out = [box((1.5, .03, .105), (0, .43, z), OAKS(i), r=.007, steps=2) for i, z in enumerate((-.115, 0, .115))]
    for x in (-.52, .52):
        iron = CRACKLE + "#55584f"
        out += [slab([(-.165, .405), (.165, .405), (.165, .43), (-.165, .43)], .045, iron, (x, 0, 0), r=.003), tube([(x, .01, 0), (x, .41, 0)], .022, iron, sides=14), lathe([(0, 0), (.09, 0), (.092, .006), (.07, .014), (.03, .024), (.024, .05)], iron, at=(x, 0, 0), sides=20)]
        out += [tube([(x, .3, s * .0), (x, .38, s * .1), (x, .41, s * .14)], .008, iron, sides=6) for s in (-1, 1)]
        out += [screw(x + a * .065, .012, b * .02, r=.006, turn=(0, 0, 0)) for a in (-1, 1) for b in (0,)] + [screw(x, .46, z, r=.006, turn=(0, 0, 0)) for z in (-.115, 0, .115)]
    return shade(out, .08, .5, 14)


def clock_case():
    """A long case with three round openings, 1.34 by 0.5. The faces stand at z = 0.032."""
    out = [cut_out(rounded(1.34, .5, .05, steps=5), .05, SAND, at=(0, 0, .025), r=.008), box((1.24, .003, .006), (0, -.132, .05), STEEL), box((1.24, .06, .003), (0, -.205, .0495), IVORY, r=.001)]
    for i in range(3):
        x = (i - 1) * .42
        out += [lathe([(.148, .0), (.168, .0), (.17, .012), (.165, .024), (.156, .03), (.15, .024), (.148, .01)], CHROME, at=(x, .04, .044), turn=(90, 0, 0), sides=40)]
        out += [lathe([(0, 0), (.15, 0)], "#e9e4d3 r0.7", at=(x, .04, .0505), turn=(90, 0, 0), sides=32)]
    out += screws(1.26, .42, 0, 0, .05) + conduit(.0, .25, 1.05)
    return shade(out, .05, .5, 14)


def post():
    """A steel guard round the end of the passage's wall, 3 high and 0.34 wide."""
    out = [slab([(0, 0), (.0, 2.98), (.004, 2.98), (.004, 0)], .34, STEEL, (0, .01, 0)), box((.06, 2.98, .03), (-.14, .01, .012), STEEL, r=.006, steps=2), box((.06, 2.98, .03), (.14, .01, .012), STEEL, r=.006, steps=2), box((.3, .16, .026), (0, 0, .01), "#25241f r0.7", r=.004)]
    out += [screw(x, .3 + i * .6, .027, r=.007) for x in (-.14, .14) for i in range(5)]
    out += [box((.21, .5, .003), (0, .75 + .0, .005), "#e0b01c r0.6")] + [cut_out([(-.105, 0), (-.02, 0), (.105, .1), (.105, .17), (.02, .1)][:5], .002, MAGENTA, at=(0, .77 + i * .17, .0075)) for i in range(2)]
    return shade(out, .05, .4, 12)


def fountain():
    """A drinking fountain: a steel cabinet 0.42 wide under a stainless basin, 0.9 high."""
    bright = METAL + "#c6cacb"
    out = [box((.415, .7, .355), (0, .08, 0), IVORY, r=.02, steps=3), box((.38, .085, .32), (0, 0, -.005), "#1d1d1c r0.7"), sunk(.34, .42, .008, (0, .13, .1775), IVORY, .018, .003, .002, slope=.002), *screws(.31, .39, 0, .34, .1815), *louvers(0, .18, .179, .22, 7, IVORY, .022, .008)]
    # The basin is a deep dish with a rolled rim
    def ring(w, d, y, r, z=0): return [game(a, y, z + b) for a, b in rounded(w, d, r, steps=5)]
    rings = [ring(.4, .35, .775, .03), ring(.45, .41, .8, .05), ring(.462, .422, .83, .055), ring(.462, .422, .885, .055), ring(.452, .412, .899, .052), ring(.43, .39, .902, .048), ring(.4, .32, .892, .05, .02), ring(.37, .29, .868, .06, .02), ring(.2, .13, .852, .05, .03), ring(.06, .06, .848, .02, .04)]
    grid = bmesh.new()
    rows = [[grid.verts.new(p) for p in r] for r in rings]
    for one, two in zip(rows, rows[1:]):
        for i in range(len(one)):
            grid.faces.new((one[i], one[(i + 1) % len(one)], two[(i + 1) % len(one)], two[i]))
    grid.faces.new(rows[-1])
    mesh = bpy.data.meshes.new("basin")
    grid.to_mesh(mesh)
    grid.free()
    basin = kit._add("basin", mesh, bright)
    tidy(basin)
    out.append(sharpen(basin, 50))
    out += [lathe([(0, 0), (.024, 0), (.026, .003), (.02, .004), (0, .003)], CHROME, at=(.0, .8485, .04), sides=18), *[box((.026, .001, .003), (0, .852, .034 + i * .006), "#141414 r0.9") for i in range(3)]]
    # The splash plate behind
    out += [cut_out([(-.215, 0), (.215, 0), (.215, .2), (.19, .235), (-.19, .235), (-.215, .2)], .012, bright, at=(0, .9, -.193), r=.003), *screws(.38, .16, 0, 1.02, -.187)]
    # The bubbler and its guard, and the plate of the push button
    out += [lathe([(.026, 0), (.026, .006), (.016, .012), (.014, .04), (.017, .044), (.013, .052), (0, .054)], CHROME, at=(-.13, .894, .035), sides=18), tube([(-.13, .94, .035), (-.122, .962, .042), (-.106, .966, .05)], .008, CHROME, smooth=3, sides=10), lathe([(.006, 0), (.0085, .0), (.0085, .014), (.006, .014)], CHROME, at=(-.112, .966, .047), turn=(0, 0, -70), sides=10)]
    out += [tube([(-.158, .895, .02), (-.158, .975, .03), (-.13, .996, .045), (-.102, .975, .06)], .0045, CHROME, smooth=4, sides=6)]
    out += [lathe([(.024, 0), (.031, 0), (.031, .006), (.026, .01), (.023, .006)], CHROME, at=(.12, .85, .209), turn=(90, 0, 0), sides=22)]
    # The supply and the drain
    out += [tube([(-.14, .0, -.15), (-.225, .1, -.15), (-.232, .3, -.16), (-.232, .32, -.19)], .008, CHROME, smooth=3, sides=8), lathe([(.014, 0), (.014, .02), (.009, .024), (.009, .04), (.02, .04), (.02, .046), (0, .046)], GOLD, at=(-.232, .28, -.162), turn=(0, 0, 90), sides=12)]
    return shade(out, .08, .45, 18)


def beacon():
    """The bracket and base of a turning light. The dome stands on y = 0.03, the wall is at z = -0.1."""
    out = [lathe([(0, 0), (.072, 0), (.078, .004), (.078, .02), (.07, .028), (.066, .032), (0, .032)], CRACKLE + "#3a3c3e", sides=28), lathe([(.062, .03), (.068, .03), (.068, .038), (.0625, .04)], CHROME, sides=28)]
    out += [slab([(-.1, -.12), (-.094, -.12), (-.094, -.03), (-.075, -.006), (.06, -.006), (.06, 0), (-.1, 0)], .1, STEEL, (0, 0, 0), r=.001), *[slab([(-.094, -.1), (-.094, -.006), (.03, -.006)], .003, STEEL, (s * .045, 0, 0)) for s in (-1, 1)]]
    out += [screw(s * .035, -.1, -.094, r=.006) for s in (-1, 1)] + [tube([(0, -.004, -.02), (0, -.03, -.02), (0, -.045, -.05), (0, -.045, -.1)], .0065, SOFT, smooth=3, sides=6), *[screw(math.sin(a) * .07, .022, math.cos(a) * .07, r=.004, turn=(0, 0, 0)) for a in (.8, 2.4, 3.9, 5.5)]]
    return shade(out, .05, .5, 16)


def geiger_shelf():
    """A pressed steel shelf, its top at y = 0. The wall is at z = -0.12."""
    out = [slab([(-.12, .27), (-.114, .27), (-.114, .008), (-.106, 0), (.15, 0), (.156, -.006), (.156, -.026), (.152, -.026), (.15, -.008), (-.12, -.008)], .5, ENAMEL + "#a89a76", (0, 0, 0), r=.0012)]
    out += [slab([(-.116, -.008), (-.116, -.16), (-.1, -.16), (.1, -.03), (.12, -.008)], .004, STEEL, (s * .19, 0, 0)) for s in (-1, 1)] + [box((.03, .16, .004), (s * .19, -.165, -.117), STEEL, r=.001) for s in (-1, 1)] + screws(.38, .08, 0, -.1, -.113) + screws(.46, .2, 0, .15, -.1135)
    out += [box((.26, .008, .012), (0, 0, -.045), SOFT, r=.003), box((.26, .008, .012), (0, 0, .085), SOFT, r=.003), *[box((.012, .008, .13), (s * .13, 0, .02), SOFT, r=.003) for s in (-1, 1)]]
    return shade(out, .06, .5, 16)


def geiger():
    """A survey meter to carry: 0.12 by 0.1 by 0.19. Its dial goes on the lid at x = 0.02."""
    yellow = ENAMEL + "#dba91a"
    out = [box((.12, .056, .19), (0, .002, 0), yellow, r=.014, steps=3), box((.1235, .006, .1935), (0, .057, 0), CHROME, r=.002), box((.122, .038, .192), (0, .0625, 0), yellow, r=.011, steps=3)]
    out += [box((.014, .034, .005), (0, .04, s * .096), CHROME, r=.0015) for s in (-1, 1)] + [box((.02, .012, .008), (0, .064, s * .096), CHROME, r=.002) for s in (-1, 1)]
    out += [tube([(-.035, .1, -.075), (-.035, .135, -.074), (-.035, .149, -.055), (-.035, .149, .045), (-.035, .135, .064), (-.035, .1, .066)], .0065, CHROME, smooth=4, sides=8), tube([(-.035, .149, -.045), (-.035, .149, .035)], .0105, SOFT, sides=10), *[lathe([(.012, 0), (.012, .003), (.008, .005)], CHROME, at=(-.035, .1, z), sides=12) for z in (-.075, .066)]]
    # The probe in its clips, with a coiled cord
    out += [lathe([(0, 0), (.012, 0), (.0145, .004), (.0145, .06), (.0165, .063), (.0165, .072), (.0145, .075), (.0145, .138), (.012, .145), (0, .146)], CHROME, at=(.082, .052, -.09), turn=(90, 0, 0), sides=16), *[box((.0165, .003, .012), (.069, .036, z), IRONY) for z in (-.055, .025)], *[tube([(.064, .037, z), (.082, .034, z), (.099, .042, z), (.0985, .056, z)], .002, IRONY, smooth=3, sides=5) for z in (-.055, .025)]]
    coil_ = []
    for i in range(49):
        t, a = i / 48, math.tau * i / 6
        mid = Vector((.082, .052, .056)).lerp(Vector((.03, .03, .1)), t) + Vector((.012 * math.sin(t * math.pi), -.012 * math.sin(t * math.pi), .02 * math.sin(t * math.pi)))
        coil_.append((mid.x + .006 * math.cos(a) * min(1, 8 * t, 8 * (1 - t)), mid.y + .006 * math.sin(a) * min(1, 8 * t, 8 * (1 - t)), mid.z))
    out += [tube(coil_, .0018, SOFT, sides=4), lathe([(.007, 0), (.007, .008), (.004, .01)], IRONY, at=(.03, .03, .094), turn=(90, 0, 0), sides=10)]
    out += [lathe([(.012, 0), (.0125, .003), (.009, .005), (.0085, .013), (.0075, .0145), (0, .0145)], BLACK, at=(.032, .1, .066), sides=16), box((.0012, .001, .008), (.032, .1144, .062), CARDS), lathe([(.0075, 0), (.0095, .0), (.0095, .003), (.0068, .004)], CHROME, at=(-.04, .1, .08), sides=12)]
    out += [cut_out(rounded(.08, .06, .008), .003, BLACK, at=(.02, .0995, 0), turn=(-90, 0, 0), r=.0008)]
    return shade(out, .04, .45, 18)


def cabinet_on_wall(w, h, d, finish, low, pipe, top=1.05, field=None):
    """A shallow steel case on a wall, its underside at y = low, with a conduit up to the ceiling."""
    out = [sunk(w, h, d, (0, low, d / 2), finish, .012, .003, .009, steps=2)]
    out += [q for y in (low + h * .2, low + h * .8) for q in hinge(-w / 2, y, d - .014, .05, .0055)]
    out += conduit(pipe, low + h - .002, top)
    return out + [lathe([(.018, 0), (.018, .008), (.013, .011)], STEEL, at=(pipe, low + h - .002, .018), sides=8)]


def address():
    """The speaker system's case, 0.4 by 0.38, its front at z = 0.08."""
    out = cabinet_on_wall(.4, .38, .083, STONE, -.19, 0, 1.4) + [box((.2, .062, .001), (0, .052, .0815), "#0e0e0e r0.95"), *[box((.2, .0035, .0045), (0, .056 + i * .0094, .0815), CHROME) for i in range(6)], *screws(.375, .355, 0, 0, .083, r=.005)]
    out += [lathe([(.0205, 0), (.0225, .0), (.022, .005), (.019, .006), (.0185, .002)], CHROME, at=(-.108 + i * .072, -.018, .0815), turn=(90, 0, 0), sides=18) for i in range(4)]
    out += [q for s in (-1, 1) for q in moved_by(louvers(0, -.08, 0, .04, 8, STONE, .018, .005), (s * .2, 0, .04), (0, 90 * s, 0))]
    return shade(out, .05, .5, 16)


def alarm():
    """The test alarm's case, 0.32 by 0.44, its front at z = 0.08."""
    red = ENAMEL + "#b02a76"
    out = cabinet_on_wall(.32, .44, .083, red, -.2, .1, 1.6) + [sunk(.27, .2, .012, (0, -.14, .082), "#e0b01c r0.45", .01, .005, .003), *screws(.29, .41, 0, .02, .083, r=.005)]
    out += [lathe([(.036, 0), (.036, .006), (.028, .011), (0, .011)], CHROME, at=(0, -.02, .083), turn=(90, 0, 0), sides=22)]
    return shade(out, .05, .5, 16)


def board():
    """The clearance board's case, 0.82 by 0.96, its front at z = 0.06."""
    out = [sunk(.82, .97, .062, (0, -.485, .031), STONE, .016, .004, .009, steps=2), *screws(.79, .94, 0, 0, .062, r=.005), *conduit(.2, .485, 1.45), box((.12, .03, .05), (.2, .48, .028), STEEL, r=.004)]
    return shade(out, .05, .5, 14)


def day_board():
    """1.06 by 0.58 with a pressed rim; its face at z = 0.0165."""
    out = [sunk(1.06, .58, .024, (0, -.29, .012), STONE, .018, .0085, .005, steps=2), *screws(1.04, .56, 0, 0, .024, r=.0045)]
    return shade(out, .03, .4, 12)


def button_box():
    """A push button's box on a plate, 0.32 by 0.36."""
    out = [box((.33, .37, .014), (0, -.145, .007), STONE, r=.004), *screws(.3, .34, 0, .04, .014), sunk(.16, .16, .036, (0, -.12, .024), ALUMINUM, .012, .003, .008, steps=2), *screws(.135, .135, 0, -.04, .04, r=.004), lathe([(.052, 0), (.058, 0), (.058, .01), (.053, .016), (.05, .01)], CHROME, at=(0, -.04, .036), turn=(90, 0, 0), sides=26)]
    out += conduit(0, .225, 1.55)
    return shade(out, .04, .5, 16)


def time_clock():
    """A punch clock 0.28 wide in a crackled case with a glass-fronted dial, and a rack for cards beside it."""
    x, case = -.12, CRACKLE + "#6f6c60"
    out = [sunk(.28, .44, .125, (x, -.21, .0625), case, .02, .006, .02, steps=3), lathe([(.074, 0), (.09, 0), (.091, .006), (.084, .014), (.076, .01)], CHROME, at=(x, .09, .119), turn=(90, 0, 0), sides=32)]
    out += [slab([(0, 0), (.03, .004), (.034, .012), (.03, .03), (0, .036)], .16, STEEL, (x, -.128, .118), r=.002), box((.092, .005, .02), (x, -.093, .135), "#0e0e0e r0.9"), box((.12, .03, .002), (x, -.045, .119), GOLD, r=.001), tube([(x + .14, -.09, .07), (x + .175, -.09, .07), (x + .185, -.05, .075), (x + .185, .0, .08)], .006, CHROME, smooth=3, sides=8), lathe([(0, 0), (.011, 0), (.013, .01), (.009, .026), (0, .03)], BLACK, at=(x + .185, .0, .08), sides=12), lathe([(.012, 0), (.012, .003), (0, .003)], CHROME, at=(x + .09, .195, .119), turn=(90, 0, 0), sides=12)]
    wood = ENAMEL + "#8d8b74"
    out += [box((.28, .6, .012), (.3, -.32, .006), wood, r=.002), *[box((.012, .6, .05), (.3 + s * .134, -.32, .027), wood, r=.002) for s in (-1, 1)], box((.004, .58, .04), (.3, -.31, .024), wood)]
    out += [slab([(.0, 0), (.04, .012), (.044, .05), (.041, .05), (.036, .016), (0, .004)], .256, wood, (.3, .2 - .082 - i * .135, .008)) for i in range(4)] + [box((.28, .04, .05), (.3, .28, .027), wood, r=.003)]
    return shade(out, .06, .5, 14)


def stand():
    """A plant stand, 0.34 across and 0.42 high."""
    out = [box((.32, .022, .32), (0, .4, 0), TRIM, r=.007, steps=2)] + [post_((a * .13, 0, b * .13), (a * .115, .4, b * .115), OAKS(i)) for i, (a, b) in enumerate(((-1, -1), (-1, 1), (1, 1), (1, -1)))]
    out += [box((.24, .014, .24), (0, .14, 0), OAKS(5), r=.003), *[box((.23, .04, .014), (0, .36, s * .115), TRIM, r=.002) for s in (-1, 1)], *[box((.014, .04, .23), (s * .115, .36, 0), TRIM, r=.002) for s in (-1, 1)]]
    return shade(out, .08, .5, 14)


def post_(low, high, finish): return stock.post(low, high, .011, .016, finish)


def mail_rack():
    """Eight pigeonholes, 0.96 by 0.68 by 0.25, its back on the wall."""
    out = [box((.94, .66, .01), (0, -.27, .005), OAK + "#8a6440"), slab([(0, 0), (.25, 0), (.262, .006), (.262, .016), (.25, .022), (0, .022)], .98, TRIM, (0, -.29, 0), r=.002), slab([(0, 0), (.236, 0), (.236, .118), (.262, .128), (.262, .14), (0, .14)], .98, TRIM, (0, .262, 0), r=.002), box((.93, .012, .235), (0, .0, .122), OAKS(2), r=.002)]
    out += [box((.018 if i in (0, 4) else .011, .55, .236), (-.455 + i * .2275 if i in (0, 4) else -.45 + i * .225, -.27, .122), OAKS(i), r=.002) for i in range(5)] + [box((.92, .03, .004), (0, y, .2415), IVORY, r=.001) for y in (-.265, .0)]
    return shade(out, .1, .55, 14)


def bracket_shelf():
    """A wall shelf 1.5 long for binders, its top at y = 0.025."""
    out = [box((1.5, .025, .27), (0, 0, .135), TRIM, r=.005, steps=2)]
    for x in (-.6, .6):
        curve_ = [(0, 0), (.0, -.16), (.02, -.16)] + [(.02 + .19 * math.sin(a), -.16 + .15 * (1 - math.cos(a))) for a in [math.pi / 2 * k / 8 for k in range(1, 9)]] + [(.23, -.01), (.23, 0)]
        out += [slab(curve_, .022, TRIM, (x, 0, 0), r=.002), box((.06, .19, .008), (x, -.18, .004), TRIM, r=.002)]
    return shade(out, .06, .5, 14)


MAKE = {f.__name__: f for f in (counter, counter_things, files, file_face, secret_door, desk, desk_things, low_shelf, low_rail, gate_leaf, weights, table, measures, regulator, extinguisher, extinguisher_hook, trial_chairs, mat,
        shower, lockers, locker_door, slat_bench, clock_case, post, fountain, beacon, geiger_shelf, geiger, address, alarm, board, day_board, button_box, time_clock, stand, mail_rack, bracket_shelf, cupboard, buckets)}
MAKE.update({f"desk_face_{round(h * 100)}": desk_face(h) for h in (.14, .15, .22)})

if __name__ == "__main__":
    main(MAKE, "art/models/lab_front", "The secret lab's front office, airlock and passages: counter, desks, cabinets, lockers and fittings", "tools/secret_lab/office_front.py")
