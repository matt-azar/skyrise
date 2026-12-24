"""Mr. Lindqvist's pharmacy: a wall of shelves to sort, a hundred and five drawers, a bench to
make medicines at, and the counter in the hatch.

Drawers, things and jars are listed in data/hospital/pharmacy.json, the drawers' labels are
drawn by tools/hospital/pharmacy_labels.py, and the scripts are game/props/hospital/pharmacy_*.gd.
Heights of shelves are in those scripts too, so change both.
"""
import math

from hospital_kit import *

KINDS, PROPS, LIGHTS = {}, [], []
S = "hospital/pharmacy_"
DARK, BACK = "#6b4527 r0.6", "#33221a r0.85"
INLAY = "#17307f r0.4"
MARBLE = "#e4e1da r0.2"
SLATE = "#2b3036 r0.32"  # The bench, so that white china shows on it
STRAW = "#c8a45a r0.95"
CRATE = "#a5804f r0.8"


def add(name, *a, **k): KINDS["hospital_pharmacy_" + name] = prop(*a, **k)
def I(id, kind, x, z, yaw=0, y=None, **k): PROPS.append(P("pharmacy_" + id, "hospital_pharmacy_" + kind, x, z, yaw, y, **k))
def shared(id, kind, x, z, yaw=0, y=None, **k): PROPS.append(P("pharmacy_" + id, kind, x, z, yaw, y, **k))
def label(id, text, x, y, z, yaw=0, **k): PROPS.append(P("pharmacy_label_" + id, "hospital_pharmacy_label", x, z, yaw, y, text=text, **k))


def arch(w, h, r, n=14):
    """A panel w wide and h high with a round arch of radius r cut from its lower edge."""
    return [[-w / 2, h], [-w / 2, 0], [-r, 0]] + [[-r * math.cos(math.radians(a)), r * math.sin(math.radians(a))] for a in [i * 180 / n for i in range(1, n)]] + [[r, 0], [w / 2, 0], [w / 2, h]]


def curve(r, y, z, x=0, n=16):
    return [[x - r * math.cos(math.pi * i / n), y + r * math.sin(math.pi * i / n), z] for i in range(n + 1)]


def panel(w, h, x, y, z, mat=BIRCH, frame=DARK):
    """A door or drawer front with a sunk middle, facing +Z."""
    return [b(w, h, .018, x, y, z, mat), b(w - .09, h - .09, .004, x, y + .045, z + .0095, frame), b(w - .1, h - .1, .008, x, y + .05, z + .0095, mat)]


# --- The great wall. Five bays of 1.15 m; tops of the shelves at 1.01, 1.45, 1.89 and 2.33.

PITCH, BAYS, W = 1.15, 5, 5 * 1.15 + .09
wall_parts = [
    s(W, .97, .36, 0, 0, 0, BIRCH), s(W + .04, .04, .47, 0, .97, .045, MARBLE), b(W, .1, .39, 0, 0, .0, DARK),
    b(W, 2.3, .02, 0, 1.01, -.168, BACK), hit(W, 2.4, .2, 0, 1.0, -.08),
    b(W + .02, .1, .4, 0, 3.27, .0, BIRCH), b(W + .06, .035, .46, 0, 3.37, .02, BIRCH), b(W + .03, .02, .43, 0, 3.255, .01, INLAY),
    tube([[-W / 2 + .05, 2.475, .24], [W / 2 - .05, 2.475, .24]], .013, BRASS, sides=10),
]
for i in range(BAYS + 1):
    x = (i - BAYS / 2) * PITCH
    wall_parts += [b(.09, 2.26, .36, x, 1.01, 0, BIRCH), b(.05, 2.0, .006, x, 1.06, .181, INLAY), b(.11, .05, .38, x, 2.63, .0, BIRCH), b(.11, .06, .385, x, 1.01, 0, BIRCH),
                   cyl(.022, .06, x, 2.445, .21, BRASS, turn=FLAT), cyl(.055, .008, x, 2.471, .186, BRASS, turn=FLAT)]
for i in range(BAYS):
    x = (i - 2) * PITCH
    wall_parts += [b(1.06, .033, .33, x, y - .033, .015, BIRCH) for y in (1.45, 1.89, 2.33)]
    wall_parts += [b(.13, .034, .008, x, y - .0335, .186, "#ece9de r0.22") for y in (1.01, 1.45, 1.89)]
    wall_parts += [b(.124, .028, .008, x, y - .0305, .188, "#17307f r0.22") for y in (1.01, 1.45, 1.89)]
    wall_parts += [prism(arch(1.06, .64, .5), .03, x, 2.66, .12, BIRCH), tube(curve(.5, 2.66, .137, x), .012, BRASS, sides=6), tube(curve(.522, 2.66, .134, x), .007, INLAY, sides=5)]
    for side in (-1, 1):
        wall_parts += panel(.5, .74, x + side * .262, .15, .185)
        wall_parts += [sph(.028, .028, .028, x + side * .035, .5, .212, BRASS, 10)]
add("wall", wall_parts, script=S + "wall")
add("ladder", script=S + "ladder")

# --- A hundred and five drawers with a ledge of jars, and a case over them

DW = 5.35
drawer_parts = [
    s(DW, 1.345, .46, 0, 0, -.005, BIRCH), b(DW + .02, .1, .485, 0, 0, 0, DARK), b(DW - .06, 1.235, .006, 0, .112, .2255, "#3e2817 r0.8"),
    s(DW + .04, .035, .52, 0, 1.345, .02, MARBLE), b(DW + .01, .014, .48, 0, 1.331, .005, INLAY),
]
drawer_parts += [b(.03, 1.25, .485, e * (DW / 2 - .012), .1, .0, BIRCH) for e in (-1, 1)]
add("drawers", drawer_parts, script=S + "drawers")
add("jars", script=S + "jars")
case = [b(DW, .035, .28, 0, 1.96, 0, BIRCH), b(DW, .03, .26, 0, 2.5, 0, BIRCH), b(DW, 1.34, .015, 0, 1.96, -.135, BACK), b(DW + .06, .07, .34, 0, 3.24, .02, BIRCH), b(DW + .1, .03, .38, 0, 3.31, .03, BIRCH),
        b(DW + .02, .016, .31, 0, 3.225, .01, INLAY), hit(DW, 1.38, .3, 0, 1.96, 0)]
for i in range(6):
    x = (i - 2.5) * (DW - .07) / 5
    case += [b(.07, 1.3, .28, x, 1.96, 0, BIRCH), b(.03, 1.2, .005, x, 2.0, .1405, INLAY)]
    case += [tube([[x, 1.96, .1], [x, 1.8, -.02], [x, 1.74, -.12]], .012, BRASS, sides=7)]
for i in range(5):
    x = (i - 2) * (DW - .07) / 5
    case += [b(.985, .1, .02, x, 3.14, .12, BIRCH), prism([[-.4925, 0], [-.4925, .14], [-.3, .14]], .02, x, 3.0, .12, BIRCH), prism([[.3, .14], [.4925, .14], [.4925, 0]], .02, x, 3.0, .12, BIRCH)]
add("case", case)
add("stock", script=S + "stock")

# --- The counter in the hatch. The pharmacy is at +Z.

counter = [
    s(3.18, 1.0, .5, 0, 0, 0, BIRCH), s(3.2, .04, .62, 0, 1.0, 0, MARBLE), b(3.19, .1, .53, 0, 0, 0, DARK), b(3.19, .03, .53, 0, .955, 0, INLAY),
    # The lobby's side has fluting and tile, the pharmacy's has cupboards
    *[b(.05, .78, .03, -1.5 + i * .12, .13, -.255, BIRCH, r=.012) for i in range(26)],
    b(.44, .13, .012, .45, .865, .2515, DARK),
]
for x in (-1.2, -.72, -.24, .24, .72, 1.2):
    counter += panel(.45, .68, x, .13, .252) + [sph(.026, .026, .026, x + .17, .66, .278, BRASS, 10)]
add("counter", counter, script=S + "counter")
add("globe", [
    lathe([[0, 0], [.085, 0], [.085, .012], [.05, .025], [.02, .045], [.016, .08], [.03, .1], [.06, .125], [.068, .15], [.06, .152], [0, .13]], 0, 0, 0, BRASS, 24),
    *[tube([[math.cos(a) * .062, .15, math.sin(a) * .062], [math.cos(a) * .1, .2, math.sin(a) * .1], [math.cos(a) * .124, .29, math.sin(a) * .124]], .004, BRASS, sides=6) for a in (.5, 2.6, 4.7)],
    tube([[math.cos(i / 24 * 2 * math.pi) * .1235, .292, math.sin(i / 24 * 2 * math.pi) * .1235] for i in range(25)], .004, BRASS, sides=6),
    tube([[0, .13, .055], [0, .13, .1], [0, .112, .108]], .008, BRASS), b(.034, .005, .008, 0, .145, .085, BRASS), cyl(.008, .016, 0, .132, .085, BRASS),
], script=S + "globe")
add("out", [
    s(1.12, .98, .24, 0, 0, 0, BIRCH), b(1.13, .1, .25, 0, 0, 0, DARK), s(1.16, .025, .28, 0, .98, .01, MARBLE), b(1.11, .66, .012, 0, 1.0, -.112, BACK), hit(1.1, .64, .1, 0, 1.0, -.06),
    *[b(1.11, .02, .23, 0, y, 0, BIRCH) for y in (1.0, 1.3, 1.6)], *[b(.018, .6, .23, (i - 2.5) * .21, 1.01, 0, BIRCH) for i in range(6)],
    b(1.16, .03, .27, 0, 1.62, .01, BIRCH), b(1.12, .012, .245, 0, 1.612, .004, INLAY),
    *[q for x in (-.275, .275) for q in panel(.52, .78, x, .14, .122) + [sph(.026, .026, .026, x - math.copysign(.22, x), .55, .147, BRASS, 10)]],
], script=S + "out")

# --- The big table, the delivery on it, and the card box

TW, TD = 2.95, .98
add("table", [
    s(TW, .05, TD, 0, .87, 0, BIRCH, r=.008), b(TW - .1, .1, TD - .12, 0, .77, 0, BIRCH), b(TW - .098, .012, TD - .118, 0, .775, 0, INLAY),
    *[lathe([[0, 0], [.035, 0], [.045, .03], [.03, .07], [.042, .3], [.05, .55], [.036, .66], [.052, .7], [.052, .78], [0, .78]], x, 0, z, BIRCH, 14) for x in (-1.36, 1.36) for z in (-.38, .38)],
    b(2.6, .03, .66, 0, .2, 0, BIRCH), hit(2.8, .87, .8, 0, 0, 0),
    *[q for i, x in enumerate((-.95, -.3, .85)) for q in [b(.5, .24, .4, x, .23, .02 * i, CRATE), *[b(.51, .06, .41, x, .245 + k * .078, .02 * i, "#8a6638 r0.85") for k in range(3)], b(.46, .02, .36, x, .465, .02 * i, STRAW)]],
    *[q for x in (-.95, 0, .95) for q in panel(.6, .09, x, .775, .432)[:1] + [sph(.024, .024, .024, x, .81, .45, BRASS, 10)]],
])
crates = []
for n in range(5):
    x = -1.02 + n * .43
    crates += [b(.39, .015, .33, x, 0, 0, CRATE), b(.35, .05, .29, x, .012, 0, STRAW)]
    for k in range(2):
        crates += [b(.39, .07, .013, x, .012 + k * .083, e * .1585, CRATE) for e in (-1, 1)] + [b(.013, .07, .33, x + e * .1885, .012 + k * .083, 0, CRATE) for e in (-1, 1)]
    crates += [b(.022, .165, .022, x + e * .174, .01, f * .141, "#8a6638 r0.85") for e in (-1, 1) for f in (-1, 1)]
    for k in range(14): # Loose ends of straw
        a = k * 2.4 + n
        crates.append(b(.004, .004, .11, x + math.cos(a) * .13, .062 + .004 * (k % 3), math.sin(a) * .1, "#dcbc74 r0.95", turn=[12 * math.sin(a * 3), math.degrees(a) * 1.7, 0]))
crates += [b(.19, .008, .27, 1.22, 0, .16, "#7a5430 r0.6"), b(.17, .003, .235, 1.22, .008, .165, PAPER), b(.17, .002, .235, 1.225, .011, .163, "#f0c8c0 r0.9"), b(.07, .014, .03, 1.22, .01, .045, STEEL), cyl(.008, .15, 1.22, -.05, .2, COBALT, turn=[90, 25, 0]),
           *[b(.11 - .02 * (i % 3), .0008, .004, 1.215, .0132, .1 + i * .022, "#3a3a4a r0.9") for i in range(7)]]
add("delivery", crates, script=S + "delivery")
add("cards", [
    b(.25, .012, .33, 0, 0, 0, BIRCH), b(.012, .1, .33, -.119, .01, 0, BIRCH), b(.012, .1, .33, .119, .01, 0, BIRCH), b(.25, .12, .012, 0, .01, -.16, BIRCH), b(.25, .075, .012, 0, .01, .16, BIRCH),
    b(.09, .034, .004, 0, .03, .168, BRASS), b(.078, .024, .004, 0, .035, .1695, PAPER),
], script=S + "cards")

# --- The bench and its sink, under the windows

add("bench", [
    s(5.2, .88, .56, 0, 0, -.02, BIRCH), s(5.22, .04, .62, 0, .88, 0, SLATE), b(5.2, .1, .58, 0, 0, -.02, DARK), b(5.21, .012, .6, 0, .868, 0, INLAY), b(5.2, .07, .02, 0, .92, -.3, SLATE),
    *[q for i in range(8) for q in panel(.61, .52, -2.275 + i * .65, .13, .262) + [sph(.026, .026, .026, -2.275 + i * .65 + (.25 if i % 2 == 0 else -.25), .44, .288, BRASS, 10)]],
    *[q for i in range(8) for q in panel(.61, .17, -2.275 + i * .65, .675, .262) + [sph(.024, .024, .024, -2.275 + i * .65, .75, .288, BRASS, 10)]],
    # The stand for a prescription, and a dish for its parts
    b(.25, .014, .1, -2.12, .92, -.05, BRASS), b(.23, .3, .008, -2.12, .925, -.06, DARK, turn=[-11.5, 0, 0]), b(.06, .02, .02, -2.12, 1.215, -.077, BRASS),
    b(.34, .01, .24, -1.72, .92, 0, "#ece9de r0.22", r=.004), b(.35, .006, .25, -1.72, .92, 0, "#17307f r0.22", r=.003),
], script=S + "bench")
add("gooseneck", [ # A lamp bent over the bench
    lathe([[0, 0], [.07, 0], [.07, .012], [.02, .025], [0, .026]], 0, 0, 0, BRASS, 20), tube([[0, .02, 0], [0, .42, 0], [0, .52, .03], [0, .56, .1], [0, .54, .17]], .009, BRASS, sides=9),
    lathe([[.1, 0], [.075, .05], [.03, .085], [.02, .1], [0, .101]], 0, .45, .185, COBALT, 24), lathe([[0, 0], [.09, .002], [.066, .045], [0, .05]], 0, .452, .185, "#fff0d0 r0.3 g1.2", 20),
])
add("sink", [
    s(1.15, .84, .54, 0, 0, -.02, BIRCH), b(1.15, .1, .56, 0, 0, -.02, DARK), *[q for x in (-.28, .28) for q in panel(.52, .56, x, .13, .252) + [sph(.026, .026, .026, x - math.copysign(.2, x), .44, .278, BRASS, 10)]],
    s(1.17, .03, .6, 0, .84, 0, ENAMEL), b(1.17, .16, .08, 0, .84, .26, ENAMEL, r=.02), b(1.17, .16, .06, 0, .84, -.27, ENAMEL, r=.015), b(.2, .16, .5, -.485, .84, 0, ENAMEL, r=.02), b(.2, .16, .5, .485, .84, 0, ENAMEL, r=.02),
    cyl(.06, .004, 0, .87, 0, STEEL), b(1.17, .5, .02, 0, 1.0, -.295, TILE), hit(1.17, .17, .6, 0, .84, 0),
    b(.12, .03, .07, .46, 1.0, .05, "#e8d9a8 r0.5", r=.012),
], script="tap")
add("carboy", [ # A demijohn in a basket
    lathe([[0, 0], [.2, 0], [.225, .05], [.225, .28], [.215, .29], [0, .29]], 0, 0, 0, "#8a6638 r0.9", 20),
    *[tube([[math.cos(i / 20 * 2 * math.pi) * .226, y, math.sin(i / 20 * 2 * math.pi) * .226] for i in range(21)], .011, "#a5804f r0.9", sides=5) for y in (.03, .09, .15, .21, .27)],
    lathe([[.2, .28], [.21, .32], [.18, .42], [.09, .5], [.04, .53], [.036, .59], [.05, .595], [.05, .61], [0, .61]], 0, 0, 0, COBALT, 24), cyl(.055, .05, 0, .605, 0, "#b08a5a r0.9"), hit(.44, .6, .44, 0, 0, 0),
], lods=True)

# --- The desk, the seats and the cat

add("desk", [
    s(1.55, .035, .7, 0, .72, 0, BIRCH, r=.008), s(.42, .72, .62, -.53, 0, 0, BIRCH), s(.42, .72, .62, .53, 0, 0, BIRCH), b(.7, .3, .02, 0, .42, -.28, BIRCH), b(.43, .08, .63, -.53, 0, 0, DARK), b(.43, .08, .63, .53, 0, 0, DARK),
    *[q for x in (-.53, .53) for k in range(3) for q in panel(.37, .185, x, .105 + k * .2, .312) + [sph(.024, .024, .024, x, .185 + k * .2, .336, BRASS, 10)]],
    b(1.54, .012, .69, 0, .708, 0, INLAY), b(.62, .004, .42, 0, .755, .08, OXBLOOD),
    # A blotter's neighbors: labels in rolls, a pot of paste
    *[cyl(.07, .035, -.62 + i * .085, .755, -.2, PAPER) for i in range(3)], lathe([[0, 0], [.035, 0], [.04, .03], [.03, .06], [.032, .07], [0, .07]], -.36, .755, -.21, COBALT, 16), cyl(.008, .13, -.35, .78, -.21, BIRCH, turn=[0, 0, -14]),
])
add("typewriter", [
    b(.36, .025, .34, 0, .012, .02, "#17307f r0.3", r=.008), b(.35, .1, .16, 0, .03, -.06, "#17307f r0.3", r=.012),
    b(.35, .045, .2, 0, .025, .09, "#17307f r0.3", r=.01), lathe([[.06, 0], [.075, .004], [.07, .012], [.055, .01]], 0, .128, -.035, STEEL, 20), b(.12, .014, .003, 0, .092, .0215, BRASS),
    *[cyl(.03, .012, x, 0, z, RUBBER) for x in (-.15, .15) for z in (-.11, .15)],
], script=S + "typewriter")
add("chair", [ # A desk chair on a swivel
    s(.44, .06, .42, 0, .44, 0, LEATHER, r=.025), b(.4, .02, .38, 0, .425, 0, BIRCH), cyl(.05, .3, 0, .13, 0, STEEL), *[b(.035, .03, .27, math.sin(a) * .13, .075, math.cos(a) * .13, BIRCH, turn=[0, math.degrees(a), 0]) for a in (0, 1.57, 3.14, 4.71)],
    *[sph(.05, .05, .05, math.sin(a) * .25, 0, math.cos(a) * .25, RUBBER, 10) for a in (0, 1.57, 3.14, 4.71)],
    b(.4, .2, .035, 0, .72, -.2, BIRCH, r=.012), *[b(.03, .34, .02, x, .45, -.195, BIRCH) for x in (-.13, .13)], hit(.42, .44, .4, 0, 0, 0),
], seats=[seat(0, .5, 0)])
add("stool", [
    lathe([[0, 0], [.15, 0], [.165, .02], [.16, .05], [0, .06]], 0, .58, 0, LEATHER, 24), lathe([[.15, 0], [.168, .004], [.168, .016], [.15, .02]], 0, .575, 0, BRASS, 24), cyl(.045, .42, 0, .16, 0, STEEL),
    *[tube([[0, .2, 0], [math.sin(a) * .1, .15, math.cos(a) * .1], [math.sin(a) * .19, .012, math.cos(a) * .19]], .012, STEEL, sides=7) for a in (.4, 2.0, 3.55, 5.1)],
    tube([[math.sin(i / 20 * 2 * math.pi) * .15, .24, math.cos(i / 20 * 2 * math.pi) * .15] for i in range(21)], .008, STEEL, sides=6), hit(.3, .6, .3, 0, 0, 0),
], seats=[seat(0, .64, 0, w=.4, d=.4)])
add("settle", [ # Where the ward waits for its bottles
    s(1.6, .05, .44, 0, .4, 0, BIRCH, r=.01), b(1.54, .06, .4, 0, .445, .01, LEATHER, r=.025), *[b(.05, .4, .4, x, 0, 0, BIRCH) for x in (-.72, 0, .72)], b(1.6, .07, .03, 0, .3, .17, BIRCH), hit(1.6, .4, .42, 0, 0, 0),
], seats=[seat(-.4, .505, 0, w=.7, d=.5), seat(.4, .505, 0, w=.7, d=.5)])
add("radiator", [
    *[q for i in range(14) for q in (lathe([[0, 0], [.03, 0], [.032, .03], [.022, .08], [.022, .5], [.032, .55], [.026, .6], [0, .61]], -.52 + i * .08, .08, 0, ENAMEL_WORN, 10), b(.05, .5, .1, -.52 + i * .08, .13, 0, ENAMEL_WORN, r=.02))],
    *[b(.05, .1, .12, x, 0, 0, ENAMEL_WORN) for x in (-.48, .48)], tube([[.56, .16, 0], [.64, .16, 0], [.64, 0, 0]], .014, BRASS), cyl(.06, .03, .64, .2, 0, BIRCH), cyl(.02, .05, .64, .15, 0, BRASS), hit(1.2, .7, .16, 0, 0, 0),
], lods=True)
add("saucer", [lathe([[0, 0], [.035, 0], [.045, .006], [.068, .018], [.07, .021], [.064, .021], [.043, .009], [0, .005]], 0, 0, 0, ENAMEL, 24), tube([[math.cos(i / 24 * 2 * math.pi) * .067, .021, math.sin(i / 24 * 2 * math.pi) * .067] for i in range(25)], .0016, COBALT, sides=5),
               b(.46, .006, .24, .1, 0, 0, "#8c2a22 r0.95")], script=S + "saucer")
add("pendant", [q for q in globe(0, 0, 0, .55, .36)] + [cyl(.07, .02, 0, -.6, 0, BRASS), tube([[math.cos(i / 24 * 2 * math.pi) * .183, -.77, math.sin(i / 24 * 2 * math.pi) * .183] for i in range(25)], .007, BRASS, sides=6)])
add("frame", [b(.42, .54, .015, 0, -.27, .0075, BIRCH), b(.36, .48, .004, 0, -.24, .0145, PAPER)])
add("label", script=S + "label")

add("bronze", [ # The great mortar of 1889 on an oak block
    lathe([[0, 0], [.24, 0], [.25, .03], [.235, .06], [.23, .5], [.245, .54], [.245, .58], [0, .58]], 0, 0, 0, OAK, 12),
    lathe([[0, 0], [.13, 0], [.14, .03], [.105, .07], [.125, .13], [.15, .27], [.185, .38], [.19, .4], [.172, .4], [.135, .28], [.1, .14], [0, .1]], 0, .58, 0, "#8a6632 r0.3 m0.85", 28),
    *[tube([[math.cos(i / 28 * 2 * math.pi) * r, y, math.sin(i / 28 * 2 * math.pi) * r] for i in range(29)], .006, "#8a6632 r0.3 m0.85", sides=6) for r, y in ((.128, .72), (.143, .8), (.19, .98))],
    *[sph(.045, .05, .045, e * .165, .84, 0, "#8a6632 r0.3 m0.85", 10) for e in (-1, 1)],
    cyl(.05, 1.42, 0, .55, -.34, IRON), cyl(.16, .03, 0, 0, -.34, IRON), cyl(.034, .58, 0, 0, -.34, IRON), b(.03, .03, .18, 0, .5, -.25, IRON),
    hit(.46, 1.0, .46, 0, 0, 0), hit(.1, 1.9, .1, 0, 0, -.34),
], script=S + "bronze", lods=True)

# --- Where it all stands

N, SOUTH, E, WEST = 9.1, 14.85, 7.9, -7.9  # Faces of the walls
I("wall", "wall", E - .18, 11.98, -90)
I("ladder", "ladder", E - .42, 11.98, -90)
I("drawers", "drawers", 4.55, N + .235)
I("jars", "jars", 4.55, N + .23, 0, 1.38)
I("case", "case", 4.55, N + .15)
I("case_stock", "stock", 4.55, N + .15, 0, 0, wide=5.28, shelves=[1.995, 2.53])
I("counter", "counter", 0, 9)
I("globe_west", "globe", -1.3, 9.02, 0, 1.04, blue=3.0, red=0.0, yellow=0.0, dyes_to=1.0)
I("globe_east", "globe", 1.3, 9.02, 0, 1.04, blue=0.0, red=1.0, yellow=2.0, dyes_to=-1.0)
I("out", "out", -2.35, N + .125)
I("table", "table", 3.4, 12.0)
I("delivery", "delivery", 3.4, 11.85, 0, .92)
I("cards", "cards", 3.85, 12.27, 0, .92)
I("bench", "bench", 3.55, 14.53, 180)
I("lamp_scales", "gooseneck", 5.15, 14.72, 180, .92)
I("lamp_slab", "gooseneck", 1.75, 14.72, 180, .92)
I("sink", "sink", .12, 14.54, 180)
I("desk", "desk", -2.9, 14.47, 180)
I("typewriter", "typewriter", -2.9, 14.42, 180, .76)
I("lamp_desk", "gooseneck", -3.5, 14.66, 180, .755)
I("chair", "chair", -2.9, 13.72, 180)
I("stool_bench", "stool", 1.25, 13.85, 180)
I("stool_table", "stool", 1.45, 11.75, 90)
I("stool_hatch", "stool", -.95, 9.72, 180)
I("settle", "settle", -7.65, 12.2, 90)
I("radiator", "radiator", -6.0, 14.74, 180)
I("bronze", "bronze", -4.7, 12.95, 90)
I("saucer", "saucer", -7.35, 14.35, 180)
for i, (x, z) in enumerate(((-7.6, 9.42), (-7.62, 9.93), (-7.18, 9.38))):
    I(f"carboy_{i + 1}", "carboy", x, z, i * 40)
I("notice_frame", "frame", -4.25, N, 0, 1.55)
shared("notice", "document", -4.25, N + .018, 0, 1.55, text="hospital_pharmacy/system", standing=True)
shared("unneeded", "document", -2.42, 14.38, 180, .76, text="hospital_pharmacy/unneeded")
shared("sea_letter", "document", -3.28, 14.33, 175, .76, text="hospital_pharmacy/sea")
shared("cass_note", "document", 2.35, 12.3, 8, .925, text="hospital_pharmacy/cass")
shared("clock", "hospital_clock", 0, N, 0, 2.66)
shared("speaker", "hospital_speaker", -4.25, N, 0, 2.95)
shared("sign", "hospital_sign", 0, 9, 0, 2.2, text="DISPENSARY", height=.1, hangs=.1)
shared("sign_out", "hospital_sign", -5.8, N, 0, 2.36, text="WARDS THIS WAY", height=.06)

# What he has labeled
for id, text, x, y, z, yaw, more in [
    ("wall", "WALL", WEST, 1.62, 13.55, 90, {"height": .02}), ("door", "DOOR\nOPENS, THEN SHUTS", -5.05, 1.5, N, 0, {}), ("window", "WINDOW", -4.4, 1.75, SOUTH, 180, {"height": .018}),
    ("window_2", "ALSO A WINDOW", -1.2, 1.75, SOUTH, 180, {"height": .015}), ("evening", "EVENING\n(NOT OURS)", -4.78, 1.5, SOUTH, 180, {}), ("heat", "HEAT", -5.18, .55, SOUTH, 180, {}),
    ("water", "WATER\nBOTH KINDS", .12, 1.4, 14.823, 180, {}), ("table", "TABLE, FOR NOW", 3.4, .79, 12.4365, 0, {}), ("cat", "THE CAT'S.\nNOT THE CAT.", -7.45, .16, SOUTH, 180, {"tilt": 3}),
    ("top", "TOP. WELL DONE.", 7.47, 3.405, 11.2, -90, {"height": .016}), ("dust", "DUST, 1951.\nDO NOT DISTURB.", 7.47, 3.405, 13.2, -90, {}),
    ("settle", "BENCH, FOR WAITING", -7.426, .33, 12.2, 90, {}), ("bell", "BELL. RINGS.", .62, 1.0205, 9.312, 0, {"height": .01}),
    ("post", "THIS LABEL IS LEVEL", -1.75, 1.75, N, 0, {"tilt": -4}), ("clock", "NEARLY", .3, 2.62, N, 0, {}), ("floor", "FLOOR", -3.6, .002, 11.2, 0, {"height": .03, "lies": True}),
    ("bronze", "MORTAR, LARGE.\nPLEASE RING.", -4.4525, .32, 12.95, 90, {}), ("jar_ledge", "LEDGE", 4.55, 1.363, 9.6155, 0, {"height": .012}), ("lamp", "ON", -3.5, .772, 14.58, 180, {"lies": True}),
]:
    label(id, text, x, y, z, yaw, **more)

for i, (x, z) in enumerate(((-5.3, 11.9), (-1.6, 11.9), (2.0, 11.9), (5.0, 11.9))):
    I(f"pendant_{i + 1}", "pendant", x, z, 0, H)
    LIGHTS.append(Lt(f"pharmacy_light_{i + 1}", x, z, 2.45, (.4, .4), 1.7, 7.5, WARM, panel=False))
LIGHTS += [Lt("pharmacy_light_scales", 5.15, 14.45, 1.3, (.2, .2), .7, 3.2, WARM, panel=False), Lt("pharmacy_light_desk", -3.5, 14.4, 1.15, (.2, .2), .7, 3.2, WARM, panel=False)]

ST = "Generated/Props/Pharmacy"
VIEWS = [
    view("pharmacy_door", -5.4, 10.2, 252, -3), view("pharmacy_nave", -1.5, 12.6, 270, 0), view("pharmacy_wall", 5.0, 11.98, 270, 4), view("pharmacy_wall_near", 6.7, 11.1, 270, -12),
    view("pharmacy_drawers", 4.4, 11.0, 0, -8), view("pharmacy_drawers_near", 4.6, 10.3, 0, -28), view("pharmacy_table", 3.4, 13.4, 0, -28), view("pharmacy_bench", 3.4, 13.2, 180, -20),
    view("pharmacy_hatch", 0, 10.7, 0, -14), view("pharmacy_from_lobby", 0, 6.6, 180, -4), view("pharmacy_desk", -3.6, 13.0, 200, -24), view("pharmacy_west", -2.5, 12.6, 90, -6), view("pharmacy_out", -2.3, 10.4, 0, -14),
    view("pharmacy_type", -2.9, 13.4, 180, -20, station=ST + "Typewriter/Station", use=True), view("pharmacy_card", 3.85, 13.0, 0, -20, station=ST + "Cards/Station", use=True),
    *[view(f"pharmacy_step_{name}", 5.0, 13.6, 180, -20, station=ST + "Bench/Station", use=True, call=["moment", *call]) for name, call in {
        "weigh": ("charcoal", 0, 2.6), "grind": ("iron", 2, .3), "pour": ("tolu", 1, 2.5), "stir": ("chamomile", 4, .4), "press": ("charcoal", 4), "fold": ("willow", 3), "spread": ("camphor", 4), "bottle": ("iron", 5, .7)}.items()],
    view("pharmacy_zz_fill", 5.0, 13.6, 180, -20, station=ST + "Bench/Station", use=True, call=["moment", "finished"]),
    view("pharmacy_zz_wall", 4.6, 11.98, 270, 6), view("pharmacy_zz_nave", -3.6, 12.9, 270, 0), view("pharmacy_zz_near", 6.5, 11.4, 270, -4), view("pharmacy_zz_drawers", 5.9, 10.35, 0, -42), view("pharmacy_up", 6.6, 12.5, 270, -20, station=ST + "Ladder/Carriage/Station", use=True),
]
