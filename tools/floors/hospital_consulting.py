"""Dr. Farrow's consulting room: five tests to do on oneself, a stethoscope that hears
through everything, and the doctor's desk. Scripts are game/props/hospital/consulting_*.gd,
and their numbers follow the shapes here.

The eye test looks down the whole north side of the room, so keep z -2.1 to -1.2 clear.
"""
from hospital_kit import *

kinds = {}
PAINT_BIRCH = "#c39a66 r0.5"
FELT = "#22335e r0.95"
W, N, S, E = 8.1, -2.4, 5.9, 19.85  # The faces of the walls


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return sorted(boxes, key=lambda q: (q.get("shape", "box") not in ("box", "cylinder"), "turn" in q))


def add(kind, boxes, script=None, **more):
    kinds["hospital_consulting_" + kind] = prop(clean(boxes), script=script and "hospital/consulting_" + script, **more)


def disc(d, thick, x, y, z, mat):
    return cyl(d, thick, x, y - thick / 2, z, mat, turn=FLAT)


def legs(w, d, h, mat, dia=.03, foot=RUBBER):
    return [q for x in (-w / 2, w / 2) for z in (-d / 2, d / 2) for q in (cyl(dia, h, x, 0, z, mat), cyl(dia + .012, .025, x, 0, z, foot))]


# Eyes

def eyes():
    q = [cyl(.62, .035, 0, 0, 0, ENAMEL_WORN), lathe([[0, 0], [.3, 0], [.29, .02], [.1, .05], [.055, .09], [.05, .36], [0, .36]], 0, .035, 0, ENAMEL), cyl(.075, .08, 0, .39, 0, STEEL)]
    q += [b(.5, .05, .48, 0, .46, 0, ENAMEL, r=.02), b(.5, .1, .5, 0, .5, .01, LEATHER, r=.04), b(.46, .56, .09, 0, .68, -.25, LEATHER, r=.04, turn=[-8, 0, 0]), b(.44, .5, .02, 0, .7, -.312, ENAMEL, r=.01, turn=[-8, 0, 0])]
    q += [b(.26, .13, .08, 0, 1.3, -.33, LEATHER, r=.035), b(.03, .16, .02, 0, 1.2, -.35, STEEL)]
    for x in (-.3, .3):
        q += [b(.07, .05, .36, x, .72, .02, LEATHER, r=.022), b(.03, .24, .05, x, .5, -.1, STEEL, r=.01)]
    q += [b(.36, .025, .2, 0, .2, .4, STEEL, r=.01), b(.05, .03, .26, 0, .2, .22, STEEL), hit(.54, .6, .54, 0, 0, 0), hit(.5, .8, .12, 0, .6, -.28)]
    # The column with the lenses on its arm
    X = -.66
    q += [lathe([[0, 0], [.2, 0], [.2, .03], [.07, .07], [.04, .12], [0, .12]], X, 0, -.05, ENAMEL), cyl(.06, 1.62, X, .08, -.05, ENAMEL), sph(.09, .09, .09, X, 1.67, -.05, STEEL), s(.12, 1.7, .12, X, 0, -.05, "none")]
    q += [b(.2, .3, .16, X, .74, -.03, ENAMEL, r=.03), disc(.05, .02, X - .04, .95, .058, COBALT), disc(.05, .02, X + .04, .95, .058, OXBLOOD), b(.12, .03, .01, X, .81, .052, BRASS, r=.004)]
    q += [tube([[X, 1.45, -.05], [X, 1.45, .2], [X + .06, 1.45, .3], [-.02, 1.45, .3], [0, 1.43, .3], [0, 1.33, .3]], .016, STEEL), cyl(.07, .05, X, 1.425, -.05, STEEL)]
    for side in (-1, 1):  # Two plates of lenses, one for each eye
        x = side * .092
        q += [disc(.19, .035, x, 1.22, .3, ENAMEL), disc(.17, .045, x, 1.22, .3, "#26282b r0.4 m0.3"), disc(.14, .055, x, 1.22, .3, ENAMEL), disc(.034, .062, side * .033, 1.215, .3, "#0c0d0e r0.1"), disc(.044, .06, side * .033, 1.215, .3, STEEL)]
        for i in range(8):
            a = math.tau * i / 8
            q.append(disc(.017, .05, x + .077 * math.cos(a), 1.22 + .077 * math.sin(a), .3, "#17307f r0.1" if i % 2 else BRASS))
        q += [cyl(.03, .02, x + side * .1, 1.21, .3, BRASS)]
    q += [b(.06, .02, .03, 0, 1.31, .3, STEEL)]
    # A shelf for the color plates
    q += [cyl(.03, 1.02, .6, .08, .34, STEEL), lathe([[0, 0], [.15, 0], [.15, .02], [.03, .06], [0, .06]], .6, 0, .34, ENAMEL), hit(.1, 1.0, .1, .6, 0, .34)]
    add("eyes", q, "eyes", lods=True)

    # The chart: a lit cabinet with a drum of single letters under it
    q = [lathe([[0, 0], [.2, 0], [.2, .03], [.05, .08], [.03, .12], [0, .12]], 0, 0, 0, ENAMEL), cyl(.045, .78, 0, .08, 0, STEEL), b(.64, 1.2, .14, 0, .8, 0, ENAMEL, r=.03), hit(.62, 2.0, .16, 0, 0, 0)]
    q += [b(.56, .8, .01, 0, 1.15, .068, STEEL, r=.004), b(.535, .775, .008, 0, 1.1625, .073, "#f6efdc r0.6 g0.75"), b(.25, .25, .01, 0, .85, .068, STEEL, r=.004), b(.225, .225, .008, 0, .8625, .073, "#f6efdc r0.6 g0.75")]
    q += [cyl(.06, .05, .345, .95, 0, BRASS, turn=[0, 0, 90]), b(.3, .02, .1, 0, 2.0, 0, STEEL, r=.008)]
    add("chart", q, "chart")
    add("mark", [b(.05, .002, .9, 0, 0, 0, COBALT), b(.42, .003, .13, 0, 0, 0, BRASS)], "mark")


# Ears

def booth():
    L, D, T = 1.7, 1.32, .06
    x0, x1, z1 = -L / 2, L / 2, D / 2
    q = [b(L, .06, D, 0, 0, 0, OXBLOOD), s(L, .1, D, 0, 2.14, 0, CREAM, r=.02), b(L + .04, .05, D + .04, 0, 2.2, 0, BIRCH, r=.01)]
    q += [s(T, 2.1, D, x0 + T / 2, .04, 0, CREAM), s(L, 2.1, T, 0, .04, -z1 + T / 2, CREAM)]  # East and back
    q += [s(T, 1.04, D, x1 - T / 2, .04, 0, CREAM), s(T, .3, D, x1 - T / 2, 1.84, 0, CREAM), s(T, .8, .16, x1 - T / 2, 1.06, -z1 + .08, CREAM), s(T, .8, .16, x1 - T / 2, 1.06, z1 - .08, CREAM)]  # West, with a window
    q += [s(.86, 1.04, T, x1 - .43, .04, z1 - T / 2, CREAM), s(.86, .3, T, x1 - .43, 1.84, z1 - T / 2, CREAM), s(.1, .8, T, x1 - .81, 1.06, z1 - T / 2, CREAM), s(.12, .8, T, x1 - .06, 1.06, z1 - T / 2, CREAM)]  # Front, the same
    q += [b(.02, .8, D - .3, x1 - T / 2, 1.06, 0, GLASS), b(.66, .8, .02, x1 - .43, 1.06, z1 - T / 2, GLASS), hit(.03, .8, D - .3, x1 - T / 2, 1.06, 0), hit(.66, .8, .03, x1 - .43, 1.06, z1 - T / 2)]
    for w, y in ((.7, 1.045), (.7, 1.845)):
        q += [b(w, .025, .085, x1 - .43, y, z1 - T / 2, BIRCH, r=.006), b(.085, .025, D - .26, x1 - T / 2, y, 0, BIRCH, r=.006)]
    q += [b(.8, .1, T, x0 + .43, 2.04, z1 - T / 2, CREAM), b(.03, 2.02, .08, x0 + .045, .06, z1 - T / 2, BIRCH, r=.008), b(.03, 2.02, .08, x1 - .87, .06, z1 - T / 2, BIRCH, r=.008), b(.8, .03, .08, x0 + .43, 2.03, z1 - T / 2, BIRCH, r=.008)]
    for i in range(6):  # Quilted felt
        q.append(b(.25, 1.9, .035, x0 + .2 + i * .262, .14, -z1 + .075, FELT, r=.016))
    for i in range(4):
        q.append(b(.035, 1.9, .27, x0 + .075, .14, -.42 + i * .28, FELT, r=.016))
    q += [b(1.5, .02, 1.14, 0, 2.115, 0, FELT), cyl(.16, .03, .1, 2.09, 0, STEEL), sph(.13, .06, .13, .1, 2.05, 0, OPAL)]
    # Inside: the shelf with the machine, and a stool
    q += [s(.44, .035, 1.14, .58, .74, 0, BIRCH, r=.01), b(.03, .16, .3, .4, .58, -.45, BIRCH), b(.03, .16, .3, .4, .58, .45, BIRCH)]
    q += [lathe([[0, 0], [.19, 0], [.18, .02], [.03, .05], [.03, .42], [0, .42]], -.4, .06, 0, STEEL), lathe([[0, 0], [.15, 0], [.17, .025], [.165, .06], [.12, .075], [0, .07]], -.4, .48, 0, LEATHER)]
    # The machine: a black crackle case with a sloping face
    q += [prism([[-.18, 0], [.17, 0], [.17, .34], [.06, .34], [-.18, .1]], .78, .57, .775, 0, "#25272a r0.65"), b(.02, .3, .02, .75, .79, -.38, STEEL)]
    add("booth", q, "hearing", lods=True)


# Reflexes, pressure, height and weight

def desk_tests():
    q = [b(1.0, .035, .52, 0, .72, 0, BIRCH, r=.012), b(.92, .07, .44, 0, .65, 0, ENAMEL), *legs(.86, .4, .66, ENAMEL, .035), b(.86, .02, .38, 0, .2, 0, ENAMEL, r=.008), hit(1.0, .74, .5, 0, 0, 0)]
    q += [b(.3, .05, .2, -.24, .755, -.08, "#3c2415 r0.35", r=.012), cyl(.035, .12, -.24, .8, -.1, BRASS), disc(.31, .07, -.24, 1.03, -.1, BRASS), disc(.285, .076, -.24, 1.03, -.1, "#f4efe0 r0.5"), sph(.03, .03, .03, -.24, 1.195, -.1, BRASS)]
    q += [b(.16, .035, .13, .13, .755, -.12, "#3c2415 r0.35", r=.01), cyl(.05, .1, .13, .79, -.12, BRASS)]
    q += [b(.17, .022, .11, .1, .755, .12, "#3c2415 r0.35", r=.008), b(.05, .02, .03, .06, .777, .12, BRASS, r=.005), cyl(.012, .03, .1, .777, .12, BRASS)]
    q += [b(.17, .03, .2, .35, .755, .06, ENAMEL, r=.01), cyl(.03, .14, .35, .785, -.03, "#23211f r0.5", turn=[0, 0, 90])]
    q += [cyl(.09, .02, .37, .755, -.17, ENAMEL), cyl(.075, .1, .37, .765, -.17, COBALT_GLASS)]
    q += [b(.18, .05, .13, -.2, .22, 0, "#6e2a1c r0.7"), b(.16, .04, .12, -.19, .27, .01, "#24345f r0.7"), b(.24, .11, .22, .22, .22, 0, ENAMEL, r=.02), b(.25, .02, .23, .22, .33, 0, COBALT, r=.008)]
    add("reflexes", q, "reflexes", lods=True)

    q = [b(.66, .03, .46, 0, .73, 0, ENAMEL, r=.012), b(.6, .1, .4, 0, .63, 0, ENAMEL, r=.01), *legs(.56, .36, .66, ENAMEL, .035), b(.58, .02, .36, 0, .24, 0, ENAMEL, r=.008), hit(.66, .74, .46, 0, 0, 0), sph(.03, .03, .03, 0, .68, .21, STEEL, 12)]
    q += [b(.24, .035, .16, -.02, .76, -.1, "#2a2624 r0.4", r=.01), b(.13, .5, .035, -.02, .79, -.12, "#d9d4c4 r0.3", r=.012), b(.15, .025, .05, -.02, 1.28, -.12, BRASS, r=.008), cyl(.035, .05, -.02, .79, -.09, STEEL), cyl(.008, .44, -.02, .83, -.095, GLASS)]
    q += [b(.2, .1, .15, -.22, .25, 0, "#5a1a14 r0.6", r=.02), b(.22, .015, .3, .14, .26, 0, LINEN, r=.006), b(.22, .015, .3, .14, .276, 0, LINEN, r=.006), b(.222, .017, .02, .14, .276, .1, COBALT)]
    add("pressure", q, "pressure", lods=True)

    q = [b(.46, .05, .58, 0, .02, .06, ENAMEL, r=.02), b(.4, .012, .44, 0, .07, .1, RUBBER, r=.004), s(.46, .07, .58, 0, 0, .06, "none"), b(.2, .1, .1, 0, .02, -.22, ENAMEL, r=.02), b(.09, 1.16, .06, 0, .1, -.22, ENAMEL, r=.02), hit(.12, 1.5, .08, 0, 0, -.22)]
    q += [cyl(.05, .03, x, 0, z, IRON) for x in (-.2, .2) for z in (-.2, .3)]
    q += [b(.12, .1, .05, -.23, 1.22, -.22, ENAMEL, r=.012), b(.3, .03, .03, -.1, 1.2, -.22, STEEL, r=.008), b(.05, .05, .05, 0, 1.24, -.22, ENAMEL, r=.012)]
    q += [b(.018, .12, .012, .292, 1.26, -.19, BRASS), b(.05, .012, .014, .284, 1.255, -.19, BRASS), b(.05, .012, .014, .284, 1.375, -.19, BRASS), b(.24, .02, .02, .13, 1.2, -.22, STEEL)]
    q += [b(.022, 1.0, .012, .02, 1.2, -.25, BRASS), b(.05, .03, .04, .02, 2.18, -.25, STEEL, r=.008)]
    add("scale", q, "measure", lods=True)
    add("heights", [b(.16, 1.5, .012, 0, .55, .006, PAINT_BIRCH, r=.004), b(.18, .02, .018, 0, 2.05, .009, OXBLOOD), b(.18, .02, .018, 0, .53, .009, OXBLOOD)], "heights")


# The desk

def desk():
    top = .76
    q = [b(1.7, .035, .84, 0, top - .035, 0, BIRCH, r=.014), b(1.72, .012, .86, 0, top - .042, 0, OXBLOOD, r=.005), b(.86, .006, .52, 0, top - .0005, .1, "#5a1a14 r0.6", r=.002)]
    for side in (-1, 1):
        q += [b(.44, .6, .76, side * .6, .1, 0, BIRCH, r=.01), b(.4, .1, .7, side * .6, 0, 0, "#2a1a10 r0.7")]
    q += [b(.8, .4, .03, 0, .32, -.34, BIRCH), hit(.46, top, .8, -.6, 0, 0), hit(.46, top, .8, .6, 0, 0), hit(.8, .5, .06, 0, .25, -.34), hit(1.7, .04, .84, 0, top - .045, 0)]
    q += [b(.76, .1, .02, 0, .6, .36, PAINT_BIRCH)]
    # A lamp with a glass shade
    x, z = -.62, -.2
    q += [lathe([[0, 0], [.09, 0], [.085, .015], [.02, .035], [.014, .06], [0, .06]], x, top, z, BRASS), tube([[0, 0, 0], [0, .3, 0], [.03, .37, .01], [.1, .4, .03]], .009, BRASS, x, top + .04, z), lathe([[.12, 0], [.125, .008], [.1, .06], [.035, .1], [0, .105]], x + .11, top + .34, z + .035, "#e6efff r0.25 g1.1"), cyl(.05, .015, x + .11, top + .445, z + .035, BRASS)]
    # Blotter corners, inkwell, tray, picture
    q += [b(.2, .02, .1, .02, top, -.24, "#2a1a10 r0.4", r=.006), cyl(.05, .04, -.04, top + .02, -.24, COBALT_GLASS), cyl(.05, .04, .08, top + .02, -.24, "#5a1a14 r0.1 a0.85"), cyl(.03, .01, -.04, top + .06, -.24, BRASS), cyl(.03, .01, .08, top + .06, -.24, BRASS)]
    q += [b(.26, .012, .34, .68, top, .16, ENAMEL, r=.004)] + [b(.22, .004, .3, .68 + dx, top + .012 + i * .004, .16 + dz, PAPER, turn=[0, a, 0]) for i, (dx, dz, a) in enumerate(((0, 0, 0), (.006, .004, 3), (-.004, -.003, -4), (.002, .0, 1.5)))]
    add("desk", q, "desk", lods=True)
    q = [b(.2, .012, .1, 0, 0, 0, BRASS, r=.004), b(.17, .008, .07, 0, .01, 0, FELT, r=.003), b(.2, .03, .008, 0, .006, -.046, BRASS, r=.003)]
    add("dish", q, "dish")
    q = [lathe([[0, 0], [.055, 0], [.075, .02], [.08, .07], [.07, .13], [.05, .15], [.05, .16], [.045, .16], [.045, .148], [.065, .125], [.073, .07], [.068, .025], [0, .01]], 0, 0, 0, GLASS, sides=20), hit(.17, .2, .17, 0, 0, 0)]
    add("jar", q, "jar")
    q = [b(.26, .02, .1, 0, 0, 0, "#3c2415 r0.4", r=.008), b(.26, .012, .05, 0, .085, -.02, "#3c2415 r0.4", r=.005), b(.012, .08, .06, -.12, .015, -.015, "#3c2415 r0.4"), b(.012, .08, .06, .12, .015, -.015, "#3c2415 r0.4")]
    add("pipes", q, "pipes")
    q = [b(.38, .13, .28, 0, 0, 0, "#5b2a1c r0.45", r=.018), b(.36, .012, .26, 0, .128, 0, "#d9d0b8 r0.3 m0.2", r=.004), b(.38, .02, .282, 0, .03, 0, BRASS, r=.018), b(.16, .07, .012, .08, .04, .137, "#2a2624 r0.8", r=.004)]
    q += [b(.14, .005, .008, .08, .048 + i * .012, .144, BRASS) for i in range(5)] + [hit(.38, .15, .28, 0, 0, 0)]
    add("recorder", q, "recorder")
    q = [cyl(.05, .3, 0, .1, 0, STEEL)] + [q2 for i in range(5) for a in [math.tau * i / 5] for q2 in (tube([[0, .1, 0], [.14 * math.sin(a), .09, .14 * math.cos(a)], [.27 * math.sin(a), .06, .27 * math.cos(a)]], .017, STEEL), sph(.055, .055, .03, .27 * math.sin(a), 0, .27 * math.cos(a), RUBBER, 12))]
    add("chair", q + [hit(.4, .5, .4, 0, 0, 0)], "chair")
    q = [*legs(.4, .4, .42, PAINT_BIRCH, .034), b(.44, .04, .44, 0, .4, 0, PAINT_BIRCH, r=.012), b(.42, .06, .42, 0, .43, 0, LEATHER, r=.026), cyl(.034, .5, -.2, .4, -.2, PAINT_BIRCH), cyl(.034, .5, .2, .4, -.2, PAINT_BIRCH), b(.44, .2, .035, 0, .7, -.2, PAINT_BIRCH, r=.015), b(.34, .15, .04, 0, .725, -.186, LEATHER, r=.016), hit(.42, .48, .42, 0, 0, 0), hit(.42, .5, .05, 0, .42, -.2)]
    add("patient_chair", q, seats=[seat(0, .49, 0, w=.48, d=.5)])
    q = [cyl(.36, .02, 0, .02, 0, STEEL), cyl(.045, .42, 0, .03, 0, STEEL), lathe([[0, 0], [.15, 0], [.175, .02], [.175, .05], [.15, .07], [0, .068]], 0, .45, 0, LEATHER), hit(.28, .5, .28, 0, 0, 0)]
    add("stool", q, seats=[seat(0, .52, 0, w=.4, d=.4)])
    add("rug", [b(3.0, .008, 2.3, 0, .001, 0, "#7a2a20 r0.95", r=.002), b(2.84, .009, 2.14, 0, .001, 0, "#d9cba8 r0.95", r=.002), b(2.76, .01, 2.06, 0, .001, 0, "#17307f r0.95", r=.002), b(2.64, .011, 1.94, 0, .001, 0, "#7a2a20 r0.95", r=.002)])


# Things that stand about

def shelves():
    L, D, T = 3.3, .34, .03
    q = [b(L, .035, D + .02, 0, .875, 0, BIRCH, r=.01), b(L, .84, .02, 0, .04, -D / 2 + .01, BIRCH), b(L, .05, D - .02, 0, 0, -.01, "#2a1a10 r0.7"), b(L, T, D, 0, .05, 0, BIRCH), b(L, .025, D - .02, 0, .46, 0, BIRCH), hit(L, .9, D, 0, 0, 0)]
    q += [b(T, .84, D, -L / 2 + T / 2 + i * (L - T) / 4, .04, 0, BIRCH) for i in range(5)]
    import random
    pick = random.Random(51)
    colors = ["#6e2a1c r0.7", "#24345f r0.7", "#7d6a45 r0.8", "#2f2a26 r0.7", "#8a7a5a r0.8", "#4c1712 r0.7", "#d0c19c r0.85", "#17307f r0.6"]
    for bay in range(4):
        for row, y in ((0, .08), (1, .485)):
            x, end = -L / 2 + .045 + bay * (L - T) / 4, -L / 2 + .02 + (bay + 1) * (L - T) / 4
            stop_ = end - pick.choice((.02, .1, .24))
            while x < stop_ - .06:
                n, c = pick.randint(1, 4), pick.choice(colors)
                w, h, d = pick.uniform(.024, .055), pick.uniform(.23, .34), pick.uniform(.18, .24)
                for _ in range(n):
                    if x + w > stop_:
                        break
                    q += [b(w - .002, h, d, x + w / 2, y, D / 2 - .03 - d / 2, c, r=.004), b(w - .001, .012, .003, x + w / 2, y + h * .78, D / 2 - .0295, BRASS)]
                    x += w
            if end - stop_ > .2:
                q += [b(.17, .03, .22, end - .12, y + i * .03, 0, pick.choice(colors), r=.004) for i in range(3)]
    add("shelves", q, "shelves", lods=True)
    q = [cyl(.3, .02, 0, 0, 0, "#3c2415 r0.4"), lathe([[0, 0], [.1, 0], [.05, .03], [.02, .05], [.025, .1], [0, .1]], 0, .02, 0, "#3c2415 r0.4"), tube([[.19 * math.sin(math.radians(a)), .19 - .19 * math.cos(math.radians(a)), 0] for a in range(-23, 200, 12)], .008, BRASS, 0, .11, 0), hit(.3, .45, .3, 0, 0, 0)]
    add("globe", q, "globe")
    q = [b(.42, .03, .26, 0, 0, 0, "#2a1a10 r0.35", r=.01), b(.2, .028, .004, 0, .001, .13, BRASS), hit(.42, .68, .24, 0, 0, 0)]
    add("torso", q, "torso")


def skeleton():
    q = [cyl(.03, 1.78, 0, .06, -.14, STEEL), tube([[0, 0, 0], [0, .06, .02], [0, .07, .1], [0, .04, .145], [0, -.01, .135]], .008, STEEL, 0, 1.82, -.14), sph(.05, .05, .05, 0, 1.82, -.14, BRASS, 12)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        q += [tube([[0, .09, 0], [.3 * math.sin(a), .055, .3 * math.cos(a)]], .014, STEEL, 0, 0, -.14), cyl(.05, .04, .3 * math.sin(a), 0, .3 * math.cos(a) - .14, RUBBER)]
    add("skeleton", q + [hit(.28, 1.6, .16, 0, .1, -.08)], "skeleton")


def couch():
    q = [b(1.95, .05, .68, 0, .56, 0, BIRCH, r=.015), b(1.93, .1, .66, 0, .6, 0, LEATHER, r=.045), b(.55, .012, .5, .0, .698, 0, PAPER), b(1.4, .008, .5, -.2, .698, 0, PAPER, r=.003), b(.42, .1, .46, .72, .69, 0, LINEN, r=.045, turn=[0, 4, 0]), hit(1.95, .7, .68, 0, 0, 0)]
    q += [b(.06, .56, .06, x, 0, z, BIRCH, r=.01) for x in (-.88, .88) for z in (-.27, .27)] + [b(1.7, .025, .5, 0, .16, 0, BIRCH, r=.008), cyl(.09, .5, -1.045, .35, 0, PAPER, turn=FLAT)] + [b(.13, .03, .012, -1.0, .585, z, STEEL) for z in (-.262, .262)]
    q += [b(.5, .06, .36, .5, .185, 0, "#17307f r0.95", r=.025), b(.5, .06, .36, .5, .245, 0, LINEN, r=.025), b(.502, .062, .04, .5, .245, .1, COBALT, r=.02), b(.36, .16, .3, -.4, .185, 0, ENAMEL, r=.02)]
    add("couch", q, "couch")
    add("curtain", [], "curtain")
    add("ceiling_card", [b(.3, .012, .46, 0, 0, 0, PAPER, r=.003)], "ceiling_card")
    q = [b(.4, .1, .22, 0, 0, 0, STEEL), b(.28, .16, .18, 0, .1, 0, STEEL, r=.02)]
    add("step", [b(.44, .03, .3, 0, .2, 0, RUBBER, r=.01), *legs(.36, .22, .2, STEEL, .024), hit(.44, .22, .3, 0, 0, 0)])


def walls_():
    # A washbasin with elbow taps
    q = [b(.6, .16, .44, 0, .72, .22, ENAMEL, r=.05), b(.48, .012, .3, 0, .872, .25, "#c9c6ba r0.3", r=.005), cyl(.04, .003, 0, .885, .25, STEEL), b(.62, .5, .02, 0, .86, .01, "hospital_tile"), cyl(.05, .6, 0, .12, .16, STEEL), tube([[0, 0, .16], [0, -.06, .16], [0, -.06, .02]], .024, STEEL, 0, .14, 0), hit(.58, .88, .42, 0, 0, .21)]
    q += [b(.12, .03, .07, .22, .9, .05, ENAMEL, r=.01), b(.07, .025, .045, .22, .925, .055, "#e9dfae r0.35", r=.012), cyl(.02, .5, -.42, .98, .06, STEEL, turn=[0, 0, 90]), b(.3, .46, .02, -.42, .76, .075, LINEN, r=.008), b(.302, .03, .022, -.42, .84, .075, COBALT)]
    add("sink", q, "sink")
    q = [b(.9, 1.0, .02, 0, .82, -.16, ENAMEL), s(.92, .84, .36, 0, 0, 0, ENAMEL, r=.02), b(.02, 1.0, .34, -.45, .84, 0, ENAMEL), b(.02, 1.0, .34, .45, .84, 0, ENAMEL), b(.92, .06, .36, 0, 1.82, 0, ENAMEL, r=.015), hit(.92, 1.9, .1, 0, 0, -.13), *[b(.86, .012, .3, 0, y, -.01, GLASS) for y in (1.14, 1.48)]]
    for i in range(6):  # Bottles, cobalt mostly
        h, d = (.2, .15, .23)[i % 3], (.075, .09, .065)[i % 3]
        x = -.36 + i * .1
        q += [cyl(d, h * .7, x, .86, -.06, COBALT_GLASS), cyl(d * .4, h * .3, x, .86 + h * .7, -.06, COBALT_GLASS), cyl(d * .45, .02, x, .86 + h, -.06, STEEL), b(d * .7, .05, .004, x, .9, -.06 + d / 2, PAPER)]
    q += [lathe([[0, 0], [.07, 0], [.11, .05], [.115, .055], [.105, .055], [.065, .01], [0, .01]], .28, .86, .02, ENAMEL), sph(.1, .06, .1, .28, .875, .02, LINEN, 12)]
    for i in range(5):
        q += [cyl(.012, .16, -.34 + i * .055, 1.153, -.02, STEEL, turn=[90, 0, 4 * i]), sph(.03, .014, .03, -.34 + i * .055, 1.225, .06, STEEL, 10)]
    q += [b(.22, .05, .12, .02, 1.153, -.02, ENAMEL, r=.022), b(.2, .1, .14, .28, 1.153, -.03, "#5b2a1c r0.6", r=.008), cyl(.14, .1, -.3, 1.493, -.03, ENAMEL), cyl(.145, .015, -.3, 1.593, -.03, COBALT), cyl(.14, .1, -.12, 1.493, -.03, ENAMEL), cyl(.145, .015, -.12, 1.593, -.03, COBALT), b(.3, .14, .16, .2, 1.493, -.03, "#d9d0b8 r0.8", r=.004), b(.31, .03, .17, .2, 1.62, -.03, OXBLOOD, r=.004)]
    add("cabinet", q, "cabinet", lods=True)
    add("hook", [b(.34, .2, .02, 0, -.1, .01, PAINT_BIRCH, r=.006), b(.3, .16, .004, 0, -.08, .021, "#b48a58 r0.5", r=.002), lathe([[0, 0], [.012, 0], [.012, .05], [.022, .055], [.018, .07], [0, .072]], 0, .0, .02, BRASS, turn=[90, 0, 0])], "hook")
    q = [b(.2, .3, .09, 0, -.15, .045, "#1a1817 r0.3", r=.025), disc(.12, .02, .02, .04, .095, "#e9e4d4 r0.4"), disc(.1, .024, .02, .04, .097, "#1a1817 r0.3"), b(.14, .05, .02, .02, -.11, .09, "#1a1817 r0.3", r=.008), b(.24, .34, .02, 0, -.17, .01, PAINT_BIRCH, r=.008)]
    add("telephone", q, "telephone")
    q = [b(.78, .56, .1, 0, 0, .05, ENAMEL, r=.02), b(.7, .44, .01, 0, .08, .1, "#3c3f42 r0.5", r=.004), b(.72, .02, .03, 0, .515, .105, STEEL, r=.006), b(.72, .02, .03, 0, .07, .105, STEEL, r=.006), disc(.03, .02, .33, .035, .105, OXBLOOD)]
    add("light_box", q, "light_box")
    q = [cyl(.05, 1.72, 0, .06, 0, "#3c2415 r0.4"), lathe([[0, 0], [.2, 0], [.19, .03], [.05, .07], [0, .08]], 0, 0, 0, "#3c2415 r0.4"), sph(.07, .07, .07, 0, 1.76, 0, "#3c2415 r0.4"), hit(.3, 1.7, .3, 0, 0, 0)]
    q += [tube([[0, 0, 0], [.12 * math.sin(a), .02, .12 * math.cos(a)], [.17 * math.sin(a), .1, .17 * math.cos(a)]], .01, "#3c2415 r0.4", 0, 1.64, 0) for a in (0, 1.571, 3.142, 4.712)]
    q += [lathe([[.2, 0], [.21, .01], [.17, .5], [.13, .8], [.1, .95], [.04, 1.0], [0, 1.0]], 0, .64, .06, "#ece9de r0.9", sides=14), tube([[-.13, .9, .06], [-.2, .65, .09], [-.19, .3, .12]], .048, "#ece9de r0.9", 0, .64, 0), tube([[.13, .9, .06], [.2, .65, .09], [.19, .3, .12]], .048, "#ece9de r0.9", 0, .64, 0), b(.12, .13, .02, -.1, 1.02, .245, "#ece9de r0.9", r=.008), b(.12, .13, .02, .1, 1.02, .245, "#ece9de r0.9", r=.008), b(.01, .75, .012, 0, .72, .252, "#b9b4a4 r0.9")]
    q += [lathe([[0, .12], [.085, .115], [.09, .02], [.16, .01], [.165, 0], [0, 0]][::-1], 0, 1.76, 0, "#3a332c r0.9"), cyl(.186, .03, 0, 1.78, 0, OXBLOOD)]
    add("coats", q, "coats", lods=True)
    q = [q2 for i in range(12) for q2 in (b(.05, .5, .14, -.55 + i * .1, .1, 0, ENAMEL, r=.022),)] + [cyl(.045, 1.24, 0, .13, 0, ENAMEL, turn=[0, 0, 90]), b(.05, .1, .1, -.5, 0, 0, ENAMEL, r=.01), b(.05, .1, .1, .5, 0, 0, ENAMEL, r=.01), cyl(.03, .3, .67, 0, 0, STEEL), cyl(.06, .03, .67, .3, 0, COBALT), hit(1.3, .62, .16, 0, 0, 0)]
    add("radiator", q, "radiator")
    q = [lathe([[0, 0], [.11, 0], [.13, .3], [.135, .3], [.125, .3], [.105, .01], [0, .01]], 0, 0, 0, ENAMEL), hit(.24, .3, .24, 0, 0, 0), sph(.08, .07, .08, .02, .02, .01, PAPER, 6)]
    add("bin", q)
    add("globe_lamp", globe(0, 0, 0, .52, .36))


eyes(), booth(), desk_tests(), desk(), shelves(), skeleton(), couch(), walls_()
KINDS = kinds


def C(id, kind, x, z, yaw=0, **more):
    return P("consulting_" + id, "hospital_consulting_" + kind, x, z, yaw, **more)


def D(id, x, z, y, yaw=0, standing=False):
    return P("consulting_" + id, "document", x, z, yaw, y=y, text="hospital_consulting/" + id, **({"standing": True, "fixed": True} if standing else {}))


DX, DZ, TOP = 17.3, 1.35, .76
LAMPS = [(10.2, .6), (13.2, 2.6), (17.2, 3.9), (18.4, -1.2)]
PROPS = [
    P("consulting_speaker", "hospital_speaker", 14.6, N, y=2.9), P("consulting_clock", "hospital_clock", W, .2, 90, y=2.6),
    P("consulting_sign_lab", "hospital_sign", 10.2, N, y=2.42, text="LABORATORY"), P("consulting_sign_lobby", "hospital_sign", W, 3.8, 90, y=2.62, text="LOBBY"),
    # Eyes, down the north side
    C("eyes", "eyes", 18.55, -1.62, -90), C("chart", "chart", 11.75, -1.62, 90), C("eyes_mark", "mark", 17.9, -1.62, 90, text="20 FEET"),
    # Ears
    C("hearing", "booth", 11.95, 5.24, 180),
    # Along the west wall
    C("sink", "sink", W, -1.5, 90), C("telephone", "telephone", W, -.72, 90, y=1.42), C("hook", "hook", W, -.28, 90, y=1.5), C("cabinet", "cabinet", W + .19, .32, 90), C("reflexes", "reflexes", W + .27, 1.72, 90),
    # Scales, and the couch behind its curtains
    C("measure", "scale", 14.05, 5.55, 180), C("heights", "heights", 14.62, S, 180), C("couch", "couch", 16.45, 5.5, 180), C("ceiling_card", "ceiling_card", 16.5, 5.5, 180, y=3.485), C("step", "step", 16.9, 4.96),
    C("curtain_side", "curtain", 15.2, 5.2, 90, y=2.2, long=1.3, drawn=True), C("curtain_front", "curtain", 16.45, 4.62, 180, y=2.2, long=2.4),
    # Blood pressure, in the corner by the window
    C("pressure", "pressure", 18.75, 5.6, 180), C("pressure_stool", "stool", 18.2, 4.75, 180), C("skeleton", "skeleton", 19.4, 3.5, -90),
    # The desk
    C("rug", "rug", DX - .1, DZ, 90), C("desk", "desk", DX, DZ, 90), C("chair", "chair", DX + .98, DZ), C("patient_chair", "patient_chair", DX - 1.0, DZ + .65, 70),
    C("recorder", "recorder", DX - .22, DZ - .28, -90, y=TOP), C("jar", "jar", DX - .28, DZ + .68, y=TOP), C("pipes", "pipes", DX - .27, DZ + .3, 90, y=TOP), C("dish", "dish", DX + .02, DZ - .46, 90, y=TOP),
    D("diary", DX + .22, DZ - .6, TOP + .001, 78), D("letter", DX + .17, DZ + .52, TOP + .03, 96),
    C("light_box", "light_box", E, .7, -90, y=1.3), C("radiator", "radiator", E - .13, 2.3, -90), C("radiator_2", "radiator", E - .13, -.75, -90), C("bin", "bin", 18.15, 2.55),
    # Low shelves between the desk and the eye test
    C("shelves", "shelves", 14.7, -.45), C("torso", "torso", 13.75, -.45, y=.91), C("globe", "globe", 15.95, -.45, y=.91), D("primer", 15.35, -.42, .911, 8),
    C("coats", "coats", 8.55, 5.45, 135), C("wait_chair", "patient_chair", 9.5, 5.6, 180), C("wait_stool", "stool", 9.35, 1.9, -90),
    *[C(f"lamp_{i + 1}", "globe_lamp", x, z, y=3.5) for i, (x, z) in enumerate(LAMPS)],
]
LIGHTS = [Lt(f"consulting_lamp_{i + 1}", x, z, 2.72, (.36, .36), 1.7 if i < 3 else 1.0, 7.5 if i < 3 else 5.5, WARM, panel=False) for i, (x, z) in enumerate(LAMPS)]
LIGHTS += [Lt("consulting_desk", DX - .16, DZ + .5, 1.06, (.16, .16), 1.0, 3.2, WARM, panel=False), Lt("consulting_booth", 11.85, 5.24, 1.95, (.12, .12), .7, 2.4, WARM, panel=False)]


def using(name, prop_, **more):
    return view("consulting_" + name, 12, 0, 0, station=f"Generated/Props/{prop_}/Station", use=True, **more)


VIEWS = [
    view("consulting_west", 13.6, 2.2, 90), view("consulting_desk", 15.1, 3.4, -60, -14), view("consulting_desk_back", 18.9, 1.9, 75, -28), view("consulting_lane", 19.2, -1.2, 82, -4), view("consulting_eyes", 16.4, -1.0, -105, -6),
    view("consulting_booth", 10.6, 3.2, 205, -8), view("consulting_scale", 14.1, 3.5, 180, -8), view("consulting_couch", 15.3, 3.5, 215, -10), view("consulting_corner", 17.0, 3.4, 240, -8), view("consulting_reflexes", 9.9, 1.4, 100, -20),
    view("consulting_wall", 10.2, -.3, 95, -8), view("consulting_shelves", 14.7, 1.2, 0, -14), view("consulting_chart", 13.0, -1.6, 90, -2, 1.5), view("consulting_skeleton", 17.9, 3.4, 268, -6),
    using("hearing_use", "ConsultingHearing", fov=52), using("reflexes_use", "ConsultingReflexes", fov=52), using("pressure_use", "ConsultingPressure", fov=54), using("measure_use", "ConsultingMeasure", fov=58), using("desk_use", "ConsultingDesk", fov=48), using("torso_use", "ConsultingTorso", fov=50), using("couch_use", "ConsultingCouch", fov=40),
    # The driver never gets up, so the eye test comes last: its picture stays in front of the others.
    using("eyes_use", "ConsultingEyes", fov=9.6), using("eyes_e", "ConsultingEyes", call=["show_phase", "letters"], fov=2.6), using("eyes_last", "ConsultingEyes", call=["show_phase", "last"], fov=1.9), using("eyes_plate", "ConsultingEyes", call=["show_phase", "plates"], fov=34),
]
