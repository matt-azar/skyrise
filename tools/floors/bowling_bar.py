"""The Eleventh Frame's bar, lounge furniture and lights: writes data/props/bowling_bar.json and data/documents/bowling_bar.json.

`bar_set(x, z, yaw)` gives a floor script everything that stands on and behind the bar, in its right place.
"""
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

OX = "#5c1a1c r0.35"
OX_DARK = "#451214 r0.4"
BRASS = "#b08a3c r0.28 m1"
CHAR = "#23211f r0.6"
CREAM = "#efe2c6 r0.5"
TEAL = "#1d6b6e r0.4"
TANG = "#d4622a r0.4"
MUSTARD = "#d9a030 r0.45"
TOP = "#1a1210 r0.12"
STEEL = "#b9bdc0 r0.34 m0.75"
DARK_MIRROR = "#2a2320 r0.06 m0.75"
SCRIPTS = "bowling/"

props = {}


def flat(points, low, thick, mat):
    """A flat slab cut to an outline of [x, z] points, its underside at `low`."""
    zs = [p[1] for p in points]
    near, far = max(zs), min(zs)
    tall = near - far
    return prism([[p[0], near - p[1]] for p in points], thick, 0, low + thick / 2 - tall / 2, (near + far) / 2, mat, turn=[-90, 0, 0])


def stem(x, z, top, foot, low=0.0, mat="bowling_walnut", lean=0.05, thick=0.018):
    """A tapered leg that leans out from under (x, z)."""
    away = math.hypot(x, z) or 1
    fx, fz = x + x / away * lean, z + z / away * lean
    return [tube([[x, top, z], [(x + fx) / 2, (top + low) / 2, (z + fz) / 2], [fx, low + 0.05, fz]], thick, mat, sides=10),
            tube([[fx - (fx - x) * .05, low + 0.055, fz - (fz - z) * .05], [fx, low + 0.002, fz]], thick * .82, foot, sides=10)]


def star(x, y, z, r, mat=BRASS, points=8, depth=0.008, thin=0.13, turn=None):
    out = []
    for i in range(points * 2):
        a = math.pi * i / points
        far = (r if i % 4 == 0 else r * .62) if i % 2 == 0 else r * thin
        out.append([math.sin(a) * far, r + math.cos(a) * far])
    return prism(out, depth, x, y - r, z, mat, turn=turn)


def boomerang(x, y, z, w, mat, depth=0.006, flip=False):
    pts = [[-1, -.42], [-.82, -.5], [0, .02], [.82, -.5], [1, -.42], [.16, .5], [0, .56], [-.16, .5]]
    if flip:
        pts = [[a, -c] for a, c in pts]
    return prism([[a * w / 2, (c + .6) * w / 2] for a, c in pts], depth, x, y - .3 * w, z, mat)


# The bar itself. People sit along +Z and round the bend at the left; the open end on the right is the way behind it.
LEFT, RIGHT, FRONT, BEND, BACK = -2.75, 2.75, 0.32, 1.2, -1.6


def along(d, n=14, end=True):
    """The line that runs `d` inside the front edge of the top, from the open end round to the wall."""
    r = 0.30 - d
    line = []
    if end:
        line = [[RIGHT - .30 + r * math.cos(a), FRONT - .30 + r * math.sin(a)] for a in [math.radians(t) for t in range(0, 90, 9)]]
    line += [[RIGHT - .30, FRONT - d]]
    cx, cz = LEFT + BEND, FRONT - BEND
    line += [[cx + (BEND - d) * math.cos(math.radians(90 + 90 * i / n)), cz + (BEND - d) * math.sin(math.radians(90 + 90 * i / n))] for i in range(n + 1)]
    return line + [[LEFT + d, BACK]]


def ring(d0, d1):
    """The outline between two such lines."""
    inner = along(d1, end=False)
    r = (d1 - d0) / 2
    cx, cz = RIGHT - .30, FRONT - (d0 + d1) / 2
    cap = [[cx + r * math.cos(math.radians(t)), cz + r * math.sin(math.radians(t))] for t in range(-81, 90, 9)]
    return cap + along(d0, end=False) + inner[::-1]


def spaced(line, step, start=0.0):
    """Points every `step` along a line, with the way out from the bar."""
    spots, left = [], start
    for (ax, az), (bx, bz) in zip(line, line[1:]):
        long = math.hypot(bx - ax, bz - az)
        while left <= long and long > 0:
            t = left / long
            spots.append((ax + (bx - ax) * t, az + (bz - az) * t, (bz - az) / long * -1, (bx - ax) / long))
            left += step
        left -= long
    return spots


def round_end(d0, d1):
    r = (d1 - d0) / 2
    cx, cz = RIGHT - .30, FRONT - (d0 + d1) / 2
    return [[cx + r * math.cos(math.radians(t)), cz + r * math.sin(math.radians(t))] for t in range(-90, 90, 9)]


def counter():
    b_ = [flat(ring(.17, .52), 0, .13, CHAR), flat(ring(.11, .55), .12, .925, "bowling_walnut"), flat(ring(0, .60), 1.035, .045, TOP)]
    face = round_end(.11, .55) + along(.11, end=False)
    for x, z, _, _ in spaced(face, .0985, .05):
        b_.append(lathe([[0, 0], [.03, .004], [.048, .025], [.05, .05], [.05, .60], [.048, .625], [.03, .646], [0, .65]], x, .16, z, OX, sides=10))
    for y in (.15, .825, 1.022):
        b_.append(tube([[x, y, z] for x, z in round_end(.105, .555) + along(.105, end=False)], .007, BRASS, sides=6))
    # The padded edge for elbows, and the rail for feet.
    b_.append(tube([[x, 1.062, z] for x, z in along(.012, end=False)], .034, OX, sides=12))
    b_.append(sph(.068, .068, .068, RIGHT - .30, 1.028, FRONT - .012, OX, sides=12))
    rail = along(-.05, end=False)
    b_.append(tube([[x, .2, z] for x, z in rail], .021, BRASS, sides=12))
    b_.append(sph(.056, .056, .056, rail[0][0], .172, rail[0][1], BRASS, sides=14))
    inner = along(.13, end=False)
    for (x, z, nx, nz), (ix, iz, _, _) in zip(spaced(rail, .93, .35), spaced(inner, .93 * .985, .35)):
        b_.append(tube([[x, .2, z], [(x + ix) / 2, .205, (z + iz) / 2], [ix, .17, iz]], .011, BRASS, sides=8))
    for i in range(6):
        x = 2.05 - i * .7
        b_.append(boomerang(x, .925, FRONT - .109, .2, [TEAL, BRASS, TANG][i % 3], .008, flip=i % 2 == 1))
    # The bartender's side: a steel ledge with a trough of bottles, a drainboard and room for the sink.
    for x0, x1 in ((-1.42, -.92), (-.40, .62), (1.14, 2.3)):
        w, x = x1 - x0, (x0 + x1) / 2
        b_ += [s(w, .70, .26, x, .09, -.41, STEEL, .006), b(w, .09, .22, x, 0, -.39, CHAR), s(w, .022, .29, x, .79, -.425, STEEL, .008)]
        b_ += [b(w - .06, .26, .006, x, .15 + i * .3, -.543, "#a4a8ab r0.38 m1", .002) for i in range(2)]
    b_ += [b(1.1, .05, .012, 1.72, .81, -.555, STEEL, .004)]
    for i in range(6): # Glasses drying upside down on a rubber mat.
        b_.append(lathe([[.036, 0], [.0385, .001], [.036, .088], [0, .088]], 1.28 + (i // 2) * .1, .82, -.38 - (i % 2) * .1, "#cfdcdc r0.08 a0.3", sides=16))
    b_.append(b(.34, .008, .22, 1.38, .812, -.43, "#1c1c1e r0.9", .003))
    b_.append(b(.5, .5, .2, .88, .05, -.39, CHAR))
    # What stops the player, in pieces round the bend.
    solid = [hit(4.3, 1.08, .6, .6, 0, .02), hit(.6, 1.08, .72, -2.45, 0, -1.24)]
    for i in range(4):
        a = math.radians(90 + 22.5 * (i + .5))
        piece = hit(.5, 1.08, .6, LEFT + BEND + .9 * math.cos(a), 0, FRONT - BEND + .9 * math.sin(a))
        piece["turn"] = [0, -(22.5 * (i + .5)), 0]
        solid.append(piece)
    return b_ + solid


props["bowling_bar_counter"] = prop(counter())

props["bowling_bar_mixing"] = prop([
    b(1.02, .010, .30, .07, 0, .1, "#1b1b1d r0.85", .004), b(1.2, .010, .12, 0, 0, -.12, "#1b1b1d r0.85", .004),
    b(1.2, .006, .012, 0, .008, -.185, BRASS, .002),
    b(.34, .004, .11, .07, .010, .185, STEEL, .002)] + [b(.32, .002, .006, .07, .0135, .145 + i * .016, "#6f7375 r0.4 m1") for i in range(6)],
    script=SCRIPTS + "bar_mixing")


# The wall behind it.
def back_bar():
    out = []
    H = .92
    out += [s(5.5, .05, .52, 0, H - .05, 0, TOP, .008), b(5.46, .1, .44, 0, 0, -.02, CHAR), s(5.5, H - .05, .03, 0, 0, -.235, "bowling_walnut")]
    for x in (-2.75, -2.15, -1.15, -.55, .55, 1.15, 2.15, 2.75):
        out.append(s(.03, H - .15, .47, max(-2.735, min(2.735, x)), .1, 0, "bowling_walnut"))
    out.append(b(5.5, .02, .47, 0, .1, 0, "bowling_walnut"))
    out.append(s(.6, H - .16, .02, -2.45, .11, .235, "bowling_walnut"))
    for x0, x1 in ((-2.15, -1.15), (1.15, 2.15)): # A shelf inside each cupboard.
        out.append(b(x1 - x0 - .03, .018, .42, (x0 + x1) / 2, .47, -.01, "bowling_walnut"))
    out.append(b(.57, .018, .42, 2.45, .47, -.01, "bowling_walnut"))
    out += [s(1.07, H - .19, .02, 0, .12, .225, "bowling_walnut"), star(0, .5, .239, .24), boomerang(-.33, .5, .238, .22, TANG, .006, True), boomerang(.33, .5, .238, .22, TEAL, .006)]
    # Above: dark mirror, uprights, three lit shelves and a canopy.
    out += [b(5.44, 1.36, .02, 0, H, -.235, DARK_MIRROR), s(5.5, 1.48, .012, 0, H, -.252, "bowling_walnut")]
    for x in (-2.72, -.9, .9, 2.72):
        out.append(s(.055, 1.36, .30, x, H, -.10, "bowling_walnut", .008))
        out.append(b(.008, 1.32, .01, x, H + .02, .053, BRASS))
    for bay, (x0, x1) in enumerate(((-2.69, -.93), (-.87, .87), (.93, 2.69))):
        w, x = x1 - x0, (x0 + x1) / 2
        for y in ((1.06, 1.42, 1.78) if bay != 1 else (1.78,)):
            out += [b(w, .022, .27, x, y, -.09, "bowling_walnut"), b(w, .034, .012, x, y - .004, .048, BRASS, .003)]
    out.append(star(0, 1.545, -.215, .19))
    out += [s(5.56, .13, .40, 0, 2.27, -.05, "bowling_walnut", .01), b(5.56, .012, .012, 0, 2.29, .153, BRASS), b(5.4, .012, .012, 0, 2.38, .153, BRASS)]
    # The open shelf on the right: a trophy, the telephone book and spare score pads.
    out += [lathe([[0, 0], [.045, 0], [.045, .02], [.02, .03], [.012, .06], [.014, .09], [.05, .13], [.055, .18], [.052, .18], [.012, .1], [0, .1]], 2.5, .488, 0, BRASS, sides=20),
            b(.24, .055, .19, 2.42, .12, .03, MUSTARD, .004), b(.2, .03, .16, 2.4, .175, .03, "#d8cdb4 r0.8", .004), b(.24, .1, .2, 2.5, .12, -.12, CHAR, .01)]
    return out


props["bowling_back_bar"] = prop(back_bar(), script=SCRIPTS + "bar_back")

STOOL = [lathe([[0, 0], [.2, 0], [.205, .008], [.19, .018], [.06, .035], [.03, .06], [.026, .1], [.026, .5], [0, .5]], 0, 0, 0, BRASS, sides=28),
         tube([[.17 * math.cos(math.tau * i / 24), .27, .17 * math.sin(math.tau * i / 24)] for i in range(25)], .010, BRASS, sides=8)]
STOOL += [tube([[.02 * math.cos(a), .27, .02 * math.sin(a)], [.17 * math.cos(a), .27, .17 * math.sin(a)]], .007, BRASS, sides=6) for a in (0, math.tau / 3, math.tau * 2 / 3)]
props["bowling_bar_stool"] = prop(STOOL + [hit(.34, .75, .34, 0, 0, 0)], script=SCRIPTS + "bar_stool",
                                  seats=[{"at": [0, .78, 0], "yaw": 180, "size": [.42, 1.0, .42]}])

props["bowling_beer_taps"] = prop([
    b(.46, .018, .16, 0, 0, .075, STEEL, .006), lathe([[0, 0], [.055, 0], [.055, .012], [.036, .022], [.032, .05], [.032, .25], [0, .25]], 0, .0, -.05, BRASS, sides=24),
    tube([[-.19, .285, -.05], [.19, .285, -.05]], .042, BRASS, sides=20), sph(.1, .1, .1, -.19, .235, -.05, BRASS), sph(.1, .1, .1, .19, .235, -.05, BRASS),
    hit(.46, .33, .12, 0, 0, -.05)] + [b(.44, .003, .006, 0, .0175, .015 + i * .017, "#5f6365 r0.4 m1") for i in range(8)],
    script=SCRIPTS + "bar_taps")


# Small things for the bar top and behind it.
def under_counter():
    """A steel unit's frame: round legs on feet, braces, and the pipe from its bowl."""
    out = []
    for x in (-.24, .24):
        for z in (-.125, .125):
            out += [cyl(.028, .57, x, .022, z, STEEL), cyl(.042, .022, x, 0, z, "#3a3c3e r0.4 m1")]
        out.append(tube([[x, .18, -.125], [x, .18, .125]], .009, STEEL))
    out += [tube([[-.24, .18, z], [.24, .18, z]], .009, STEEL) for z in (-.125, .125)]
    out += [s(.49, .012, .27, 0, .2, 0, STEEL, .004)]
    out += [tube([[0, .6, 0], [0, .5, 0], [0, .47, -.03], [0, .46, -.07], [0, .48, -.11], [0, .48, -.16]], .02, "#8f9497 r0.3 m1"), cyl(.055, .025, 0, .575, 0, "#8f9497 r0.3 m1")]
    # A rolled rim all round, and the rivets of the bowl's skirt.
    out.append(tube([[-.26, .8, -.145], [.26, .8, -.145], [.26, .8, .145], [-.26, .8, .145], [-.26, .8, -.145]], .014, STEEL))
    out += [sph(.012, .012, .006, x * .07, .77, z, "#8f9497 r0.3 m1", sides=8) for x in range(-3, 4) for z in (-.142, .142)]
    return out


def bowl(floor, mat):
    """The four sides and the floor of the bowl."""
    deep = .79 - floor
    return [s(.5, deep, .016, 0, floor, .132, STEEL, .006), s(.5, deep, .016, 0, floor, -.132, STEEL, .006), s(.016, deep, .264, -.242, floor, 0, STEEL, .006), s(.016, deep, .264, .242, floor, 0, STEEL, .006), b(.48, .02, .26, 0, floor, 0, mat)]


def pressed(floor):
    """What makes the four sides of a bowl pressed steel: rounded corners, a swaged bead round its foot and a
    raised panel on each long side."""
    tall = .795 - floor
    out = [cyl(.034, tall, x, floor, z, STEEL) for x in (-.243, .243) for z in (-.128, .128)]
    out.append(tube([[-.245, floor + .014, -.142], [.245, floor + .014, -.142], [.256, floor + .014, -.13], [.256, floor + .014, .13],
                     [.245, floor + .014, .142], [-.245, floor + .014, .142], [-.256, floor + .014, .13], [-.256, floor + .014, -.13], [-.245, floor + .014, -.142]], .008, STEEL))
    out += [b(.4, tall - .085, .006, 0, floor + .04, z, "#a7abae r0.3 m0.8", .0028) for z in (-.1415, .1415)]
    return out


def splashback(high):
    """A back plate with a rolled top, over the rear rim."""
    return [b(.52, high, .016, 0, .795, -.15, STEEL, .006), tube([[-.262, .795 + high, -.15], [.262, .795 + high, -.15]], .011, STEEL)]


def speed_rail():
    """The rail of bottles a bartender reaches for, hung along the front."""
    out = [b(.47, .008, .085, 0, .555, .188, STEEL, .003)]
    out.append(tube([[-.235, .555, .15], [-.235, .625, .15], [-.235, .625, .232], [.235, .625, .232], [.235, .625, .15], [.235, .555, .15]], .006, STEEL))
    out.append(tube([[-.235, .556, .232], [.235, .556, .232]], .006, STEEL))
    out += [b(.012, .09, .02, x, .56, .148, STEEL, .004) for x in (-.21, .21)]
    for x, glass, cap in ((-.165, "#3d5a2a r0.1", "#b8862c r0.3 m1"), (-.055, "#7a3a14 r0.1", "#1d1d20 r0.4"),
                          (.055, "#9fb4b8 r0.08", "#8a1c1c r0.4"), (.165, "#5a2410 r0.1", "#e8e3d4 r0.4")):
        out.append(lathe([[0, 0], [.033, 0], [.036, .008], [.036, .13], [.031, .158], [.0135, .19], [.012, .235], [.0145, .238], [0, .238]], x, .563, .19, glass, sides=14))
        out.append(cyl(.031, .022, x, .8, .19, cap))
        out.append(cyl(.0745, .06, x, .615, .19, "#d8ccae r0.8"))
    return out


props["bowling_bar_ice_well"] = prop([*under_counter(), *bowl(.6, "#8f9497 r0.3 m1"), *pressed(.6), *splashback(.09), *speed_rail(),
    # The tap that lets the meltwater out.
    cyl(.03, .045, .15, .555, .05, STEEL), tube([[.15, .565, .05], [.15, .555, .1]], .009, STEEL), b(.012, .012, .06, .15, .548, .1, "#8a1c1c r0.4", .004),
    hit(.52, .6, .29, 0, 0, 0)], script=SCRIPTS + "bar_ice_well")
props["bowling_bar_sink"] = prop([*under_counter(), *bowl(.58, "#8f9497 r0.25 m1"), *pressed(.58), *splashback(.14), cyl(.05, .006, 0, .6, 0, "#3a3c3e r0.4 m1"),
    cyl(.07, .004, 0, .599, 0, STEEL), b(.52, .02, .05, 0, .79, -.125, STEEL, .006),
    # A rail on the front with a damp cloth folded over it.
    tube([[-.19, .72, .14], [-.19, .72, .185], [.19, .72, .185], [.19, .72, .14]], .007, STEEL),
    b(.15, .2, .006, .06, .526, .195, "#d9d6cc r0.95", .0028), b(.15, .09, .006, .06, .636, .175, "#d9d6cc r0.95", .0028), b(.15, .014, .03, .06, .718, .185, "#d9d6cc r0.95", .006),
    b(.152, .012, .007, .06, .556, .196, "#a8323c r0.95", .0025),
    hit(.52, .6, .29, 0, 0, 0)], script=SCRIPTS + "bar_sink")
props["bowling_bar_fridge"] = prop([
    s(.58, .02, .44, 0, .1, 0, "#d9dcd8 r0.4"), s(.58, .02, .44, 0, .83, 0, "#d9dcd8 r0.4"), s(.02, .74, .44, -.28, .1, 0, "#d9dcd8 r0.4"), s(.02, .74, .44, .28, .1, 0, "#d9dcd8 r0.4"), s(.58, .74, .02, 0, .1, -.21, "#d9dcd8 r0.4"),
    b(.54, .006, .38, 0, .46, 0, "chrome"), b(.4, .02, .02, 0, .805, .1, "#eaf6ff g1.2"), b(.56, .1, .4, 0, 0, -.02, CHAR),
    # The grille the motor breathes through, a worktop edge and two feet
    *[b(.46, .009, .012, 0, .022 + i * .018, .186, "chrome", r=.003) for i in range(4)],
    b(.6, .025, .465, 0, .845, -.002, "chrome", r=.01), *[cyl(.05, .012, x, 0, .2, "chrome") for x in (-.24, .24)]], script=SCRIPTS + "bar_fridge")
props["bowling_bar_register"] = prop([hit(.6, .6, .44, .07, 0, .04)], script=SCRIPTS + "bar_register")
props["bowling_bar_phone"] = prop([
    prism([[-.105, 0], [-.105, .018], [-.03, .105], [.06, .105], [.085, .05], [.09, 0]], .19, 0, 0, 0, "#6e1d1e r0.2", turn=[0, 90, 0]),
    b(.215, .014, .215, 0, 0, .008, "#6e1d1e r0.2", .006), hit(.2, .1, .2, 0, 0, 0)], script=SCRIPTS + "bar_phone")
props["bowling_nut_bowl"] = prop([lathe([[0, 0], [.035, 0], [.04, .006], [.07, .035], [.074, .045], [.071, .045], [.038, .012], [0, .01]], 0, 0, 0, "bowling_walnut", sides=28)], script=SCRIPTS + "bar_nuts")
props["bowling_matchbooks"] = prop([], script=SCRIPTS + "bar_matchbooks")
props["bowling_bar_rag"] = prop([], script=SCRIPTS + "bar_rag")
props["bowling_bar_siphon"] = prop([], script=SCRIPTS + "bar_siphon")
props["bowling_reserved"] = prop([], script=SCRIPTS + "bar_reserved")

# The lounge. Curved seats are outlines run at different distances from their outer edge.
def shell(line, inner, low, thick, mat):
    """A flat piece between an outer line and an inner one."""
    return flat(line + inner[::-1], low, thick, mat)


def tufts(line, y, tall, r, mat, step=None, start=None):
    step = step or r * 1.97
    out = []
    for x, z, _, _ in spaced(line, step, step / 2 if start is None else start):
        out.append(lathe([[0, 0], [r * .7, .006], [r * .97, .03], [r, .06], [r, tall - .06], [r * .97, tall - .03], [r * .7, tall - .006], [0, tall]], x, y, z, mat, sides=10))
    return out


def at(line, y):
    return [[p[0], y, p[1]] for p in line]


def horseshoe(d, half=1.0, back=-.85, front=.85, r=.7, n=10):
    """Runs from the right front corner round the back to the left, `d` inside the outside."""
    out = [[half - d, front]]
    out += [[half - r + (r - d) * math.cos(math.radians(a)), back + r - (r - d) * math.sin(math.radians(a))] for a in [90 * i / n for i in range(n + 1)]]
    out += [[-half + r - (r - d) * math.sin(math.radians(a)), back + r - (r - d) * math.cos(math.radians(a))] for a in [90 * i / n for i in range(n + 1)]]
    return out + [[-half + d, front]]


def rounded_rect(w, d, r, z=0, n=5):
    out = []
    for cx, cz, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        out += [[cx + r * math.cos(math.radians(a0 + 90 * i / n)), z + cz + r * math.sin(math.radians(a0 + 90 * i / n))] for i in range(n + 1)]
    return out


def booth():
    H = horseshoe
    out = [shell(H(.02), H(.5), 0, .08, CHAR), shell(H(0), H(.07), 0, 1.08, "bowling_walnut"), shell(H(.06), H(.52), .08, .27, OX_DARK),
           shell(H(.12), H(.56), .345, .105, OX), tube(at(H(.548), .398), .055, OX, sides=12), tube(at(H(.548), .452), .006, OX_DARK, sides=6)]
    out += tufts(H(.115)[:], .45, .60, .058, OX)
    out += [tube(at(H(.062), 1.085), .062, OX, sides=14), tube(at(H(-.004), .06), .008, BRASS, sides=6), tube(at(H(-.004), 1.03), .006, BRASS, sides=6)]
    for x in (-.94, .94): # The ends of the backs.
        out += [b(.13, 1.09, .03, x, 0, .845, "bowling_walnut", .012), sph(.124, .124, .124, x, 1.023, .85, OX), b(.40, .37, .02, x * .74, .07, .843, "bowling_walnut", .006), sph(.11, .11, .11, x * .4814, .343, .85, OX)]
    top = rounded_rect(.84, 1.05, .12, .24)
    out += [flat(top, .715, .028, "bowling_walnut"), tube(at(top + top[:1], .729), .015, BRASS, sides=8), lathe([[0, 0], [.21, 0], [.215, .01], [.06, .035], [.035, .08], [.03, .3], [.035, .6], [.1, .69], [.14, .715], [0, .715]], 0, 0, .24, BRASS, sides=28)]
    out += [hit(2, 1.15, .16, 0, 0, -.77), hit(.16, 1.15, 1.6, -.92, 0, .05), hit(.16, 1.15, 1.6, .92, 0, .05), hit(1.7, .46, .45, 0, 0, -.48), hit(.42, .46, 1.1, -.65, 0, .3), hit(.42, .46, 1.1, .65, 0, .3), hit(.84, .745, 1.05, 0, 0, .24)]
    return out


props["bowling_booth"] = prop(booth(), seats=[{"at": [x, .46, z], "yaw": yaw, "size": [.52, .95, .52]} for x, z, yaw in
    ((-.30, -.50, 8), (.30, -.50, -8), (-.66, -.02, 80), (.66, -.02, -80), (-.66, .52, 90), (.66, .52, -90))])


def polar(r, a0, a1, n, cx=0, cz=0):
    return [[cx + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.cos(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)]


def club_chair():
    # A tub: the back wraps from one arm to the other.
    out = [flat(polar(.30, 0, 351, 39, 0, .02), .16, .13, OX_DARK), lathe([[0, 0], [.27, 0], [.292, .02], [.297, .07], [.28, .115], [.2, .135], [0, .142]], 0, .29, .035, OX, sides=30), sph(.022, .012, .022, 0, .426, .035, OX_DARK)]
    out += [shell(polar(.375, 68, 292, 24), polar(.31, 68, 292, 24), .15, .50, "bowling_walnut")]
    out += tufts(polar(.318, 72, 288, 24), .28, .40, .034, OX)
    rim = [[.352 * math.sin(math.radians(a)), .655 + .075 * max(0, -math.cos(math.radians(a))), .352 * math.cos(math.radians(a))] for a in range(62, 299, 8)]
    out += [tube(rim, .046, OX, sides=14)] + [sph(.092, .092, .092, rim[i][0], rim[i][1] - .046, rim[i][2], OX) for i in (0, -1)]
    under = [[.345 * math.sin(math.radians(a)), .64 + .03 * max(0, -math.cos(math.radians(a))), .345 * math.cos(math.radians(a))] for a in range(68, 293, 8)]
    out += [tube(under, .032, OX, sides=10), tube([[.378 * math.sin(math.radians(a)), .16, .378 * math.cos(math.radians(a))] for a in range(68, 293, 8)], .006, BRASS, sides=6)]
    for x, z in ((.2, .2), (-.2, .2), (.2, -.2), (-.2, -.2)):
        out += stem(x, z, .165, BRASS, lean=.05)
    return out + [hit(.72, .42, .68, 0, 0, 0), hit(.72, .72, .12, 0, 0, -.31), hit(.1, .68, .5, -.32, 0, -.05), hit(.1, .68, .5, .32, 0, -.05)]


props["bowling_club_chair"] = prop(club_chair(), seats=[{"at": [0, .44, .02], "size": [.56, .9, .6]}])


def cocktail_table():
    out = [lathe([[0, 0], [.285, 0], [.285, .022], [0, .022]], 0, .53, 0, "bowling_walnut", sides=40), lathe([[.284, 0], [.292, .001], [.294, .012], [.292, .025], [.284, .026]], 0, .528, 0, BRASS, sides=40),
           lathe([[0, 0], [.06, 0], [.05, .03], [0, .03]], 0, .5, 0, "bowling_walnut"), star(0, .5525, 0, .11, BRASS, depth=.0014, turn=[-90, 0, 0])]
    for i in range(3):
        a = math.tau * i / 3 + .5
        out += stem(.1 * math.cos(a), .1 * math.sin(a), .53, BRASS, lean=.13, thick=.017)
        out += [tube([[0, .34, 0], [.12 * math.cos(a), .31, .12 * math.sin(a)], [.158 * math.cos(a), .3, .158 * math.sin(a)]], .006, BRASS, sides=6)]
    return out + [hit(.5, .555, .5, 0, 0, 0)]


props["bowling_cocktail_table"] = prop(cocktail_table())
props["bowling_table_lamp"] = prop([lathe([[0, 0], [.038, 0], [.04, .006], [.032, .014], [0, .014]], 0, 0, 0, BRASS, sides=22)], script=SCRIPTS + "bar_table_lamp")


def sofa():
    # An arc whose middle sits in front of the origin, so three people half face each other.
    cz, a0, a1 = 1.45, 147, 213
    P_ = lambda r, k=0: polar(r, a0 + k, a1 - k, 22, 0, cz)
    out = [shell(P_(1.98), P_(1.90), .16, .60, "bowling_walnut"), shell(P_(1.92), P_(1.18, .6), .17, .10, "bowling_walnut"), shell(P_(1.86), P_(1.14, .5), .27, .13, OX), tube(at(P_(1.15, .5), .335), .064, OX, sides=14)]
    out += tufts(P_(1.86, 1.4), .39, .40, .062, OX) + [tube(at(P_(1.91), .775), .068, OX, sides=14), tube(at(P_(1.985), .17), .008, BRASS, sides=6)]
    for a in (a0, a1): # Rounded arms.
        s_, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        side = b(.10, .37, .74, 1.51 * s_, .2, cz + 1.51 * c, OX, .03, turn=[0, a, 0])
        out += [side, tube([[1.13 * s_, .575, cz + 1.13 * c], [1.9 * s_, .575, cz + 1.9 * c]], .066, OX, sides=14), sph(.132, .132, .132, 1.13 * s_, .509, cz + 1.13 * c, OX),
                sph(.136, .136, .136, 1.91 * s_, .707, cz + 1.91 * c, OX), b(.075, .34, .01, 1.137 * s_, .21, cz + 1.137 * c, "bowling_walnut", .004, turn=[0, a, 0])]
    for a, r in ((a0 + 4, 1.26), (180, 1.24), (a1 - 4, 1.26), (a0 + 4, 1.86), (180, 1.88), (a1 - 4, 1.86)):
        x, z = r * math.sin(math.radians(a)), cz + r * math.cos(math.radians(a))
        out += [lathe([[0, 0], [.011, 0], [.012, .045], [.021, .175], [0, .175]], x, 0, z, "bowling_walnut", sides=12), cyl(.026, .04, x, 0, z, BRASS)]
    for a in (157, 180, 203):
        x, z = 1.55 * math.sin(math.radians(a)), cz + 1.55 * math.cos(math.radians(a))
        piece = hit(.66, .40, .78, x, 0, z)
        piece["turn"] = [0, a - 180, 0]
        back = hit(.72, .84, .12, 1.93 * math.sin(math.radians(a)), 0, cz + 1.93 * math.cos(math.radians(a)))
        back["turn"] = [0, a - 180, 0]
        out += [piece, back]
    return out


def sofa_seats():
    return [{"at": [1.45 * math.sin(math.radians(a)), .40, 1.45 + 1.45 * math.cos(math.radians(a))], "yaw": a - 180, "size": [.6, .85, .7]} for a in (158, 180, 202)]


props["bowling_sofa_curved"] = prop(sofa(), seats=[{"at": [rn(q["at"][0]), .4, rn(q["at"][2])], "yaw": q["yaw"], "size": q["size"]} for q in sofa_seats()])


def coffee_table():
    # One bent slab, wide in the middle and narrow at its round ends.
    left, right = [], []
    for i in range(25):
        t = i / 24
        a = math.radians(-62 + 124 * t)
        x, z = .62 * math.sin(a), .33 - .62 * math.cos(a)
        w = .115 + .085 * math.sin(math.pi * t)
        left.append([x + math.sin(a) * w, z - math.cos(a) * w])
        right.append([x - math.sin(a) * w, z + math.cos(a) * w])
    ends = []
    for a, way in ((62, 1), (-62, -1)):
        r = math.radians(a)
        x, z = .62 * math.sin(r), .33 - .62 * math.cos(r)
        ends.append([[x + .115 * (math.sin(r) * math.cos(q) + way * math.cos(r) * math.sin(q)), z + .115 * (-math.cos(r) * math.cos(q) + way * math.sin(r) * math.sin(q))] for q in [math.pi * k / 8 for k in range(1, 8)]])
    outline = left + ends[0] + right[::-1] + ends[1][::-1]
    out = [flat(outline, .375, .028, "bowling_walnut"), flat([[x * .93, z * .93 - .005] for x, z in outline], .4035, .003, TOP), tube(at(outline + outline[:1], .389), .0145, BRASS, sides=8)]
    for x, z in ((-.44, .06), (.44, .06), (0, -.32)):
        out += stem(x, z, .38, BRASS, lean=.07, thick=.017)
    return out + [hit(1.0, .405, .4, 0, 0, -.12)]


props["bowling_coffee_table_boomerang"] = prop(coffee_table())
props["bowling_ashtray"] = prop([], script=SCRIPTS + "bar_ashtray")
props["bowling_coasters"] = prop([], script=SCRIPTS + "bar_coasters")

# What divides and lights the room.
SEAT_TOP = [lathe([[0, 0], [.17, 0], [.186, .006], [.186, .026], [0, .026]], 0, .67, 0, BRASS, sides=28),
            lathe([[.18, 0], [.197, .01], [.2, .04], [.188, .066], [.15, .08], [.03, .074], [0, .068]], 0, .696, 0, OX, sides=28), cyl(.036, .2, 0, .48, 0, BRASS)]


def shifted(parts, x, z):
    return [{**q, "at": [rn(q["at"][0] + x), q["at"][1], rn(q["at"][2] + z)]} for q in parts]


def balcony():
    out = [s(2.4, .035, .34, 0, 1.03, -.28, BRASS, .012), b(2.34, .07, .26, 0, .96, -.28, "bowling_walnut", .006), b(2.36, .012, .012, 0, .985, -.146, BRASS)]
    for x in (-1.08, 0, 1.08):
        out += [prism([[-.03, 0], [.03, 0], [.022, .96], [-.022, .96]], .05, x, 0, -.32, "bowling_walnut"), tube([[x, .72, -.3], [x, .9, -.22], [x, .965, -.16]], .012, BRASS), b(.09, .02, .22, x, 0, -.3, BRASS, .006)]
    out += [tube([[-1.08, .2, -.28], [1.08, .2, -.28]], .015, BRASS, sides=10)]
    for x in (-.55, .55):
        out += shifted(STOOL + SEAT_TOP, x, .22) + [hit(.34, .74, .34, x, 0, .22)]
    return out


props["bowling_balcony_counter"] = prop(balcony(), seats=[{"at": [x, .77, .22], "yaw": 180, "size": [.42, 1.0, .42]} for x in (-.55, .55)])


def divider():
    out = [s(1.8, .06, .10, 0, 0, 0, "bowling_walnut", .01), s(1.8, .05, .07, 0, 2.15, 0, "bowling_walnut", .01), hit(1.8, 2.1, .06, 0, .05, 0)]
    cols, wide = 5, 1.8 / 5
    for i in range(cols + 1):
        out.append(b(.032, 2.11, .055, (i - cols / 2) * (wide - .0065), .05, 0, "bowling_walnut", .006))
    paint = {(0, 1): "#d08a2a r0.15 a0.6", (1, 3): "#1d6b6e r0.15 a0.6", (2, 0): "#8a2024 r0.15 a0.6", (3, 2): "#d08a2a r0.15 a0.6", (4, 3): "#8a2024 r0.15 a0.6", (4, 0): "#1d6b6e r0.15 a0.6", (2, 4): "#d08a2a r0.15 a0.6"}
    for i in range(cols):
        x = (i - (cols - 1) / 2) * (wide - .0065)
        tall = .525 if i % 2 == 0 else .42
        n = 4 if i % 2 == 0 else 5
        for j in range(n):
            y = .06 + (j + .5) * 2.09 / n
            w, h = wide / 2 - .024, 2.09 / n / 2 - .004
            lens = [[w * math.cos(math.tau * k / 28) * (1 - .18 * abs(math.sin(math.tau * k / 28))), h * math.sin(math.tau * k / 28)] for k in range(29)]
            out.append(tube([[x + a, y + c, 0] for a, c in lens], .0085, BRASS, sides=8))
            if (i, j) in paint:
                out.append(prism([[a * .97, c * .97 + h] for a, c in lens[:-1]], .006, x, y - h, 0, paint[(i, j)]))
            else:
                out.append(boomerang(x, y, 0, w * 1.05, "bowling_walnut" if (i + j) % 2 else BRASS, .012, flip=j % 2 == 1))
    return out


props["bowling_divider"] = prop(divider())
props["bowling_sputnik_lamp"] = prop([], script=SCRIPTS + "bar_sputnik")
props["bowling_pendant_row"] = prop([], script=SCRIPTS + "bar_pendants")
props["bowling_cone_sconce"] = prop([
    lathe([[0, 0], [.05, 0], [.05, .008], [.03, .016], [0, .016]], 0, -.05, .008, BRASS, turn=[90, 0, 0]), tube([[0, 0, .01], [0, 0, .075]], .008, BRASS), sph(.05, .05, .05, 0, -.025, .08, BRASS),
    lathe([[.017, 0], [.075, .17], [.073, .17], [.014, .004]], 0, .02, .08, BRASS, sides=28), lathe([[.055, 0], [.014, .11], [.016, .114], [.057, .002]], 0, -.13, .08, "bowling_walnut", sides=28)], script=SCRIPTS + "bar_sconce")


def coat_check():
    out = [s(2.0, 2.3, .03, 0, 0, -.6, "bowling_walnut"), s(.05, 2.3, 1.15, -.975, 0, -.02, "bowling_walnut"), s(.05, 2.3, 1.15, .975, 0, -.02, "bowling_walnut")]
    out += [s(2.06, .42, .06, 0, 1.94, .54, "bowling_walnut", .008), b(2.0, .03, 1.2, 0, 2.3, -.03, "bowling_walnut")]
    out += [s(1.9, .95, .04, 0, 0, .50, "bowling_walnut"), s(1.94, .045, .46, 0, .985, .40, TOP, .012), b(1.95, .02, .012, 0, .995, .636, BRASS), b(1.9, .1, .03, 0, 0, .515, CHAR)]
    for x, z, _, _ in spaced([[-.93, .528], [.93, .528]], .0985, .05):
        out.append(lathe([[0, 0], [.03, .004], [.048, .025], [.05, .05], [.05, .70], [.048, .725], [.03, .746], [0, .75]], x, .16, z - .012, OX, sides=10))
    out += [tube([[-.95, 1.72, -.24], [.95, 1.72, -.24]], .014, BRASS, sides=12), b(1.88, .02, .34, 0, 1.92, -.36, "bowling_walnut")]
    out += [lathe([[0, 0], [.13, 0], [.135, .004], [.11, .012], [.1, .1], [.085, .125], [0, .13]], .55, 1.94, -.38, "#4a3a30 r0.9", sides=24), lathe([[.101, 0], [.103, .002], [.1, .03]], .55, 1.955, -.38, "#23211f r0.9", sides=24)] # A hat nobody took.
    return out


props["bowling_coat_check"] = prop(coat_check(), script=SCRIPTS + "bar_coat_check")


def panel(w, h, edge):
    return [s(w, h, .05, 0, 0, .025, TEAL, .012), tube([[x * (w / 2 - .035), y, .052] for x, y in ((-1, .035), (1, .035), (1, h - .035), (-1, h - .035), (-1, .035))], .008, edge, sides=8)]


props["bowling_neon_sign"] = prop(panel(3.6, 1.4, BRASS) + [star(-1.42, 1.08, .054, .235, MUSTARD), star(1.4, .3, .054, .14, CREAM), star(1.62, 1.18, .054, .09, CREAM), star(-1.62, .3, .054, .08, CREAM)], script=SCRIPTS + "bar_neon", )
props["bowling_neon_lounge"] = prop([s(2.4, .8, .05, 0, 0, .025, "#231512 r0.35", .012), tube([[x * 1.165, y, .052] for x, y in ((-1, .035), (1, .035), (1, .765), (-1, .765), (-1, .035))], .007, BRASS)], script=SCRIPTS + "bar_neon_lounge")
props["bowling_light_switch"] = prop([b(.08, .12, .008, 0, -.06, .004, BRASS, .003)], script=SCRIPTS + "bar_light_switch")


# Papers.
HALVES = {0.25: "¼", 0.5: "½", 1: "1", 1.5: "1½", 2: "2", 3: "3", 4: "4"}
HOW = {"stir": "Stir with ice", "shake": "Shake with ice", "build": "Build over ice in the glass"}


def papers():
    drinks = json.loads((R / "data/bowling_drinks.json").read_text())
    names = {q["id"]: q["name"] for q in drinks["bottles"]}
    pages, menu = [], []
    for q in drinks["recipes"]:
        rows = [[HALVES[v] + " oz", "~ ~ ~ ~ ~ ~" if k == q.get("smudged") else names[k]] for k, v in q["parts"].items()]
        trim = []
        for what, n in q["garnish"].items():
            word = "slice of lemon" if what == "lemon" else "cherry" if n == 1 else "cherries"
            trim.append(({1: "A " if what == "lemon" else "One ", 3: "Three "}[n]) + word)
        page = [{"title": q["name"], "points": 82}, {"line": True}, {"gap": 6}, {"columns": rows, "points": 56}, {"gap": 10},
                {"text": f'{HOW[q["method"]]}. {drinks["glasses"][q["glass"]].capitalize()}. {" and ".join(trim).capitalize()}.', "points": 48}, {"gap": 6}, {"hand": q["says"], "points": 64}]
        if "smudged" in q:
            page.append({"hand": "This line got wet. Ask Sal what it was.", "points": 48, "color": "7a2a22"})
        pages.append(page)
        menu += [{"text": q["name"], "points": 44, "center": True}]
    price = ["85c", "75c", "90c", "85c", "80c", "35c"]
    docs = {
        "recipes": {"name": "recipe cards", "style": "letter", "size": [0.15, 0.2], "pages": pages},
        "menu": {"name": "drinks menu", "style": "deco", "paper": "3a1214", "accent": "e0b45a", "size": [0.16, 0.26], "pages": [
            [{"title": "The Lounge", "points": 92, "center": True}, {"small": "at The Eleventh Frame", "center": True}, {"line": True}, {"gap": 10},
             {"columns": [[q["name"], p] for q, p in zip(drinks["recipes"], price)], "points": 48}, {"gap": 10}, {"line": True},
             {"text": "On draft", "center": True, "points": 48}, {"columns": [["Eleventh Frame Lager", "30c"], ["Third Shift Stout", "35c"], ["Gutter Red", "30c"]], "points": 42}, {"gap": 14},
             {"small": "The bar closes when the lanes close.", "center": True}]]},
        "sal": {"name": "note from Sal", "style": "note", "size": [0.13, 0.17], "pages": [[
            {"title": "New help, read this", "points": 64}, {"text": "Put the ice in first. The rag is under the taps.", "points": 48},
            {"text": "The recipe card for Ivy's got wet and one line is gone. It is half an ounce of something red. The drink should come out purple.", "points": 48},
            {"text": "The last stool is reserved.", "points": 48}, {"text": "Sal", "points": 54}]]},
        "iou": {"name": "slip of paper", "style": "note", "size": [0.09, 0.06], "pages": [[{"title": "IOU $2.00", "points": 84}, {"text": "Walt", "points": 76}]]},
        "coat_rules": {"name": "coat check sign", "style": "deco", "paper": "3a1214", "accent": "e0b45a", "size": [0.24, 0.16], "pages": [[
            {"title": "Coat Check", "center": True, "points": 84}, {"line": True}, {"text": "Take a number. Ring for the attendant. We are not responsible for coats left overnight.", "center": True, "points": 44}]]},
        "claim": {"name": "claim ticket", "style": "typed", "paper": "d8a878", "size": [0.09, 0.05], "pages": [[
            {"title": "No. 11", "points": 150, "center": True}, {"text": "One coat, wool, red.", "points": 46, "center": True}]]},
    }
    lines = ["{"]
    for i, (k, v) in enumerate(docs.items()):
        head = json.dumps({a: c for a, c in v.items() if a != "pages"}, ensure_ascii=False)[1:-1]
        lines += [f'  "{k}": {{', f"    {head},", '    "pages": [']
        for j, page in enumerate(v["pages"]):
            lines += ["      ["] + ["        " + json.dumps(q, ensure_ascii=False) + ("," if n < len(page) - 1 else "") for n, q in enumerate(page)] + ["      ]" + ("," if j < len(v["pages"]) - 1 else "")]
        lines += ["    ]", "  }" + ("," if i < len(docs) - 1 else "")]
    (R / "data/documents/bowling_bar.json").write_text("\n".join(lines + ["}"]) + "\n")


# Where it all goes, from the middle of the bar: kind, x, y, z, yaw and settings.
BAR = [
    ("counter", "bowling_bar_counter", 0, 0, 0, 0, {}), ("back", "bowling_back_bar", 0, 0, -1.85, 0, {}),
    ("mixing", "bowling_bar_mixing", .05, 1.08, 0, 180, {}), ("taps", "bowling_beer_taps", 1.45, 1.08, .06, 180, {}),
    ("ice_well", "bowling_bar_ice_well", .88, 0, -.425, 180, {}), ("sink", "bowling_bar_sink", -.66, 0, -.425, 180, {}),
    ("fridge", "bowling_bar_fridge", .85, 0, -1.83, 0, {}),
    ("register", "bowling_bar_register", -.07, .92, -1.88, 0, {}), ("phone", "bowling_bar_phone", -1.02, 1.08, .0, 180, {}),
    ("siphon", "bowling_bar_siphon", .62, .92, -1.72, 0, {}),
    ("rag", "bowling_bar_rag", 1.95, 1.08, -.06, 180, {}), ("reserved", "bowling_reserved", 2.38, 1.08, .1, 0, {}),
    ("nuts_a", "bowling_nut_bowl", -1.35, 1.08, .1, 0, {}), ("nuts_b", "bowling_nut_bowl", 1.02, 1.08, .16, 0, {}),
    ("matches", "bowling_matchbooks", -1.75, 1.08, .02, 0, {}),
    ("recipes", "document", .95, 1.08, -.13, 170, {"text": "bowling_bar/recipes"}), ("menu", "document", -2.22, 1.08, -.22, -40, {"text": "bowling_bar/menu"}),
] + [(f"stool_{i + 1}", "bowling_bar_stool", x, 0, z, yaw, {}) for i, (x, z, yaw) in enumerate(
    [(2.38, .72, 0), (1.7, .72, 0), (1.02, .72, 0), (.34, .72, 0), (-.34, .72, 0), (-1.02, .72, 0), (-1.72, .70, -6), (-2.42, .43, -38), (-2.94, -.18, -62)])]


def bar_set(x, z, yaw=0, name="bar_"):
    """Props for wfloor: the whole bar, its middle at (x, z), with people sitting along +Z before `yaw`."""
    a = math.radians(yaw)
    return [P(name + id, kind, x + px * math.cos(a) + pz * math.sin(a), z - px * math.sin(a) + pz * math.cos(a), (turn + yaw) % 360, y or None, **more)
            for id, kind, px, y, pz, turn, more in BAR]


if __name__ == "__main__":
    wprops("bowling_bar", props, apart=True)
    papers()
