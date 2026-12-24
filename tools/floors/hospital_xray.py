"""The X-ray rooms, [8,6,20,15]: the machine and its booth, the film room and the darkroom.

Numbers here must agree with the scripts: the machine's table and rail with
xray_machine.gd, the panels of the light boxes with xray_light_box.gd, the ten boxes
with xray_quiz.gd, the drawers with xray_files.gd and the trays with xray_trays.gd.
"""
from hospital_kit import *

X = "hospital/xray_"
CHROME = STEEL
MILK = "#f3f1ea r0.18"
LEAD = "#6d747c r0.55 m0.35"
BAKELITE = "#1b1412 r0.3"
RED_LIT = "#ff2a14 g1.6"
LEAD_GLASS = "#cfd8a8 r0.05 a0.16"
SIDE = [0, 0, 90]


def bolts(xs, ys, z, d=.012, mat=CHROME):
    return [cyl(d, .006, x, y - .003, z, mat, turn=FLAT) for x in xs for y in ys]


def castor(x, z, s=1.0):
    return [cyl(.06 * s, .024, x, .03 * s - .012, z, RUBBER, turn=SIDE), b(.036, .03, .05, x, .035 * s, z, CHROME, .006)]


# The machine: a table on two pillars, with a rail behind it. The column, the tube and
# the plate's light are made by the script.
def leg(x):
    return [b(.46, .05, .6, x, 0, 0, MILK, .02, solid=True), b(.47, .012, .61, x, .05, 0, CHROME, .004), lathe([[.17, 0], [.13, .03], [.115, .10], [.115, .56], [.15, .63], [.19, .65], [0, .65]], x, .05, 0, MILK, 32), cyl(.236, .02, x, .3, 0, CHROME), cyl(.236, .02, x, .34, 0, COBALT), hit(.26, .7, .3, x, 0, 0)]


machine = [
    *leg(-.6), *leg(.6), b(1.5, .07, .16, 0, .56, 0, MILK, .02), b(1.51, .012, .165, 0, .59, 0, COBALT, .004),
    b(2.1, .05, .70, 0, .72, 0, MILK, .024, solid=True), b(2.12, .016, .72, 0, .705, 0, CHROME, .006), b(2.02, .022, .62, 0, .77, 0, "#12100f r0.35", .01),
    *[tube([[-.95, 0, 0], [-.95, .03, .02], [.95, .03, .02], [.95, 0, 0]], .009, CHROME, 0, .735, sz * .355) for sz in (1,)],
    *[q for sx in (-1, 1) for q in (b(.05, .05, .7, sx * 1.045, .72, 0, CHROME, .012), cyl(.05, .74, sx * 1.075, .70, .37, CHROME, turn=FLAT))],
    # The round plate of blue glass, and the drawer for the cassette below it
    cyl(.5, .008, 0, .790, 0, CHROME), cyl(.465, .004, 0, .797, 0, "#274a9a r0.08"),
    b(.56, .10, .62, 0, .615, .03, MILK, .014), b(.50, .066, .014, 0, .632, .342, CHROME, .006),
    # The rail along the floor and the one under the ceiling
    b(3.3, .018, .16, .35, 0, -.62, "#3a3634 r0.5 m0.4", .006), *[b(3.3, .012, .018, .35, .018, -.62 + dz, CHROME, .004) for dz in (-.045, .045)], *[b(.05, .05, .17, x, 0, -.62, OXBLOOD, .012) for x in (-1.3, 2.0)],
    b(3.3, .07, .11, .35, 3.41, -.62, MILK, .012), *[b(3.3, .014, .02, .35, 3.396, -.62 + dz, CHROME, .004) for dz in (-.035, .035)],
    # A head rest, sandbags, a folded sheet and a pillow
    b(.40, .07, .46, -.78, .792, 0, LINEN, .034), b(.32, .012, .5, -.78, .858, 0, "#dfd8c4 r0.95", .006), b(.30, .05, .44, .80, .792, 0, LINEN, .012), b(.302, .01, .442, .80, .808, 0, COBALT, .004), b(.302, .01, .442, .80, .826, 0, COBALT, .004),
]
# The upright stand, against the wall. Its plate faces +Z.
stand = [
    b(.62, .04, .5, 0, 0, .10, MILK, .016, solid=True), b(.5, .008, .36, 0, .04, .12, "#12100f r0.6", .004), *[q for sx in (-1, 1) for q in (cyl(.05, 2.05, sx * .24, .03, 0, CHROME), sph(.066, .066, .066, sx * .24, 2.06, 0, CHROME, 14), b(.08, .05, .09, sx * .24, 1.9, -.05, MILK, .012))],
    b(.56, .68, .06, 0, 1.0, .03, MILK, .024, solid=True), b(.575, .012, .066, 0, 1.03, .03, COBALT, .004), b(.575, .012, .066, 0, 1.638, .03, COBALT, .004), cyl(.5, .008, 0, 1.336, .062, CHROME, turn=FLAT), cyl(.465, .004, 0, 1.338, .067, "#274a9a r0.08", turn=FLAT),
    b(.22, .05, .09, 0, 1.685, .035, LEATHER, .022), *[tube([[0, 0, 0], [0, 0, .07], [0, .22, .07], [0, .22, 0]], .011, CHROME, sx * .33, 1.12, .02) for sx in (-1, 1)], *[b(.10, .02, .03, sx * .29, y, .02, CHROME, .006) for sx in (-1, 1) for y in (1.11, 1.33)],
    *[b(.003, .012 if i % 5 else .022, .002, -.24, .2 + i * .04, .026, IRON) for i in range(18)],
    b(.36, .10, .10, 0, .82, .03, MILK, .014), b(.32, .06, .012, 0, .84, .084, CHROME, .005),
]
# The booth. Its glass looks south, and one gets in on the east side.
BW, BZ0, BZ1 = 3.0, -.86, .88
booth = [
    b(BW, 1.0, .07, 0, .03, BZ1, CREAM, .008, solid=True), b(BW, .06, .09, 0, 0, BZ1, IRON), b(BW + .02, .03, .10, 0, .70, BZ1, COBALT, .006), b(BW + .04, .045, .15, 0, 1.03, BZ1, MILK, .014), b(BW + .02, .06, .09, 0, 2.18, BZ1, MILK, .012), hit(BW, 1.2, .06, 0, 1.03, BZ1),
    b(.07, 1.0, BZ1 - BZ0, -BW / 2, .03, 0, CREAM, .008, solid=True), b(.10, .03, BZ1 - BZ0 + .02, -BW / 2, .70, 0, COBALT, .006), b(.15, .045, BZ1 - BZ0, -BW / 2, 1.03, 0, MILK, .014), b(.09, .06, BZ1 - BZ0, -BW / 2, 2.18, 0, MILK, .012), hit(.06, 1.2, BZ1 - BZ0, -BW / 2, 1.03, 0),
    b(.07, 1.0, .46, BW / 2, .03, BZ1 - .23, CREAM, .008, solid=True), b(.10, .03, .47, BW / 2, .70, BZ1 - .23, COBALT, .006), b(.15, .045, .48, BW / 2, 1.03, BZ1 - .23, MILK, .014), b(.09, .06, .48, BW / 2, 2.18, BZ1 - .23, MILK, .012), hit(.06, 1.2, .46, BW / 2, 1.03, BZ1 - .23),
    *[b(.055, 1.14, .055, x, 1.07, z, CHROME, .008) for x, z in ((-BW / 2, BZ1), (-.5, BZ1), (.5, BZ1), (BW / 2, BZ1), (BW / 2, BZ1 - .45), (-BW / 2, 0), (-BW / 2, BZ0 + .03))],
    b(BW - .06, 1.12, .022, 0, 1.07, BZ1, LEAD_GLASS), b(.022, 1.12, BZ1 - BZ0 - .06, -BW / 2, 1.07, 0, LEAD_GLASS), b(.022, 1.12, .42, BW / 2, 1.07, BZ1 - .23, LEAD_GLASS),
    *bolts([-1.4 + i * .28 for i in range(11)], (.10, .60), BZ1 + .036, .02), *bolts([-1.4 + i * .28 for i in range(11)], (.86,), BZ1 + .036, .02),
]
# The control desk. Front +Z is where one stands; the panel slopes toward it.
desk = [
    b(1.5, .74, .52, 0, .06, -.02, MILK, .03, solid=True), b(1.44, .06, .46, 0, 0, -.02, IRON), b(1.51, .016, .53, 0, .12, -.02, COBALT, .004), b(1.51, .016, .53, 0, .74, -.02, CHROME, .004),
    b(1.44, .02, .47, 0, .815, .0, "#2a2522 r0.35", .008, [15, 0, 0]), b(1.40, .012, .43, 0, .829, .0, "#d8cfb6 r0.35", .006, [15, 0, 0]),
    b(1.5, .10, .12, 0, .78, -.23, MILK, .024), b(1.5, .15, .10, 0, .80, -.245, MILK, .03),
    *[b(.60, .5, .012, sx * .36, .19, .242, "#e2ddcf r0.25", .01) for sx in (-1, 1)], *[b(.10, .014, .02, sx * .14, .45, .256, CHROME, .005) for sx in (-1, 1)], *[b(.34, .006, .004, sx * .36, .24 + i * .022, .249, "#b8b2a2 r0.4") for sx in (-1, 1) for i in range(5)],
    b(.30, .09, .004, 0, .60, .243, COBALT, .003), *bolts((-.7, .7), (.16, .70), .242, .016),
    # The hooded screen stands at the back on the left
    cyl(.12, .16, -.52, .92, -.22, CHROME), lathe([[.15, 0], [.165, .01], [.165, .18], [.175, .19], [.178, .235], [.166, .236], [.160, .19], [.150, .185], [.150, .02], [0, .02]], -.52, 1.10, -.20, BAKELITE, 40, turn=[78, 0, 0]),
]
bench = [  # The dry side of the darkroom, 3.2 m
    *[b(.9, .80, .54, x, .06, -.02, BIRCH, .008, solid=True) for x in (-1.12, 1.12)], b(3.1, .06, .48, 0, 0, -.02, IRON), hit(3.2, .86, .56, 0, 0, 0), b(3.2, .045, .62, 0, .86, 0, "#3a2a22 r0.5", .01), b(3.2, .10, .02, 0, .905, -.30, "#3a2a22 r0.5", .004), b(1.36, .06, .54, 0, .80, -.02, BIRCH),
    *[q for x in (-1.12, 1.12) for i in range(3) for q in (b(.84, .235, .018, x, .09 + i * .25, .258, BIRCH, .008), b(.13, .016, .022, x, .20 + i * .25, .276, CHROME, .006), b(.10, .034, .003, x, .26 + i * .25, .268, PAPER))],
    # Upper shelf with bottles and boxes of film
    b(3.1, .03, .24, 0, 1.52, -.19, BIRCH, .006), b(3.1, .03, .24, 0, 1.92, -.19, BIRCH, .006), *[b(.03, .5, .24, x, 1.44, -.19, BIRCH, .006) for x in (-1.54, -.4, .6, 1.54)],
    *[q for i in range(7) for q in (cyl(.085, .16, -1.44 + i * .145, 1.55, -.18, COBALT_GLASS), cyl(.04, .05, -1.44 + i * .145, 1.71, -.18, COBALT_GLASS), cyl(.045, .022, -1.44 + i * .145, 1.76, -.18, "#d8d2c0 r0.5"), b(.06, .06, .002, -1.44 + i * .145, 1.59, -.137, PAPER))],
    *[b(.30, .042, .22, -.10 + (i % 3) * .004, 1.55 + i * .044, -.19, ["#b8342a r0.6", "#e0b848 r0.6", COBALT][i % 3], .003, [0, (i * 7) % 5 - 2, 0]) for i in range(6)], *[b(.05, .28 - .02 * (i % 3), .2, .68 + i * .058, 1.55, -.19, ["#3a2a22 r0.7", COBALT, OXBLOOD, "#8a7a5a r0.7"][i % 4], .004) for i in range(13)],
    *[q for i in range(5) for q in (cyl(.13, .20, .72 + i * .17, 1.95, -.18, ["#6a4a30 r0.35", BAKELITE][i % 2]), cyl(.05, .03, .72 + i * .17, 2.15, -.18, BAKELITE), b(.09, .07, .002, .72 + i * .17, 2.0, -.114, PAPER))],
    # The mat, and the box of new film
    b(.62, .006, .46, 0, .905, .04, "#0f2048 r0.9", .002), b(.36, .06, .29, -.62, .905, -.02, "#e0b848 r0.6", .004), b(.366, .03, .296, -.62, .938, -.02, "#b8342a r0.6", .004), b(.20, .10, .002, -.62, .968, -.02, PAPER, None, FLAT) | {"at": [-.62, .919, -.02]},
    # A guillotine
    b(.34, .03, .30, -1.18, .905, .0, BIRCH, .004), b(.03, .012, .34, -1.02, .935, .0, STEEL, .003, [14, 0, 0]), cyl(.026, .10, -1.02, .955, .19, BAKELITE, turn=[84, 0, 0]),
    # The rack for cassettes that wait
    b(.98, .02, .26, .98, .905, -.08, BIRCH, .004), b(.98, .12, .02, .98, .905, .04, BIRCH, .004), b(.98, .22, .02, .98, .905, -.20, BIRCH, .004), *[b(.014, .16, .24, .98 + (i - 2.5) * .19, .905, -.08, BIRCH, .004) for i in range(6)],
]
trays = [  # The wet side: a lead sink with four trays, 3.4 m
    b(3.4, .06, .60, 0, .80, 0, LEAD, .012), b(3.4, .15, .03, 0, .80, .30, LEAD, .012), b(3.4, .20, .03, 0, .80, -.30, LEAD, .012), *[b(.03, .15, .6, sx * 1.70, .80, 0, LEAD, .012) for sx in (-1, 1)], hit(3.42, .95, .62, 0, 0, 0),
    *[b(.07, .80, .07, sx * x, 0, z, MILK, .01) for sx in (-1, 1) for x in (.55, 1.64) for z in (-.25, .25)], b(3.3, .03, .5, 0, .20, 0, BIRCH, .006), *[q for i, x in enumerate((-1.35, -1.12, -.2, .05, .3, 1.2)) for q in (lathe([[.10, 0], [.11, .02], [.11, .24], [.05, .33], [.045, .38], [0, .38]], x, .23, .02 * (i % 2), ["#6a3a20 r0.2", COBALT_GLASS][i % 2], 18), cyl(.06, .04, x, .60, .02 * (i % 2), BAKELITE), b(.11, .09, .002, x, .32, .02 * (i % 2) + .111, PAPER))],
    *[q for i, x in enumerate((-1.2, -.4, .4, 1.2)) for q in (b(.56, .03, .02, x, .955, -.335, MILK, .004), b(.30, .10, .008, x, 1.12, -.337, [OXBLOOD, "#b88a28 r0.4", COBALT, "#2a2522 r0.4"][i], .004))],
    b(3.4, .5, .012, 0, .98, -.345, TILE), b(3.4, .02, .016, 0, 1.48, -.343, COBALT, .004), cyl(.03, .10, 1.52, .72, .1, CHROME),
]
line = [b(2.5, .03, .05, 0, 1.96, -.02, BIRCH, .006), *[q for x in (-1.2, 0, 1.2) for q in (b(.03, .05, .20, x, 1.95, .06, CHROME, .008), cyl(.012, .012, x, 1.95, .14, CHROME))], tube([[-1.24, 0, 0], [0, -.012, 0], [1.24, 0, 0]], .003, "#d8d2c0 r0.6", 0, 1.94, .14),
        b(2.4, .03, .28, 0, .10, .02, LEAD, .008), *[b(2.4, .05, .012, 0, .10, z, LEAD, .004) for z in (-.12, .16)], *[b(.012, .05, .28, sx * 1.2, .10, .02, LEAD, .004) for sx in (-1, 1)], *[b(.06, .10, .06, sx * 1.1, 0, .02, IRON, .006) for sx in (-1, 1)]]
hatch = [  # Through the wall at the origin, a door on either side
    b(.50, .06, .46, 0, .92, 0, MILK, .012), b(.50, .06, .46, 0, 1.50, 0, MILK, .012), *[b(.05, .56, .46, sx * .235, .95, 0, MILK, .012) for sx in (-1, 1)], b(.42, .54, .30, 0, .97, 0, "#2a2826 r0.7"),
    *[q for sz in (-1, 1) for q in (b(.52, .012, .012, 0, 1.51, sz * .231, COBALT, .004), b(.34, .055, .004, 0, 1.585, sz * .205, COBALT, .003), b(.02, .5, .02, -.21, .97, sz * .222, CHROME, .006))],
]
rack = [b(1.0, .90, .40, 0, .05, -.02, BIRCH, .01, solid=True), b(.96, .05, .36, 0, 0, -.02, IRON), b(1.04, .03, .44, 0, .95, 0, MILK, .01), *[q for sx in (-1, 1) for q in (b(.47, .82, .016, sx * .245, .08, .184, BIRCH, .008), b(.014, .10, .022, sx * .05, .48, .198, CHROME, .005))],
        b(.92, .02, .24, 0, .98, -.05, BIRCH, .004), b(.92, .10, .016, 0, .98, .07, BIRCH, .004), b(.92, .24, .016, 0, .98, -.17, BIRCH, .004), *[b(.014, .16, .23, (i - 2) * .226, .98, -.05, BIRCH, .004) for i in range(5)]]
shelf = [  # Curiosities and lost property, two long shelves
    b(3.6, .05, .42, 0, 0, 0, IRON), *[q for y in (.06, .50) for q in (b(3.6, .03, .44, 0, y, 0, BIRCH, .006, solid=True),)], b(3.6, .035, .46, 0, .96, 0, BIRCH, .008, solid=True), b(3.62, .012, .464, 0, .966, 0, COBALT, .004), *[b(.03, .95, .42, x, .03, 0, BIRCH, .006, solid=True) for x in (-1.79, -.6, .6, 1.79)], b(3.6, .95, .02, 0, .03, -.21, BIRCH),
    b(3.5, .03, .30, 0, 1.44, -.07, BIRCH, .006), *[b(.03, .5, .28, x, .99, -.07, BIRCH, .006) for x in (-1.74, 0, 1.74)], b(3.5, .48, .012, 0, .99, -.205, "#d9cfb2 r0.7"),
    # Below: umbrellas, hats, boxes, boots
    *[b(.30, .20, .30, -1.60 + i * .35, .09, 0, ["#a88858 r0.8", COBALT, "#8a7a5a r0.8"][i % 3], .006) for i in range(3)], *[b(.304, .03, .304, -1.60 + i * .35, .26, 0, "#cbb890 r0.7", .004) for i in range(3)], *[cyl(.26, .11, -1.45 + i * .42, .53, 0, [OXBLOOD, "#2a2522 r0.8"][i % 2]) for i in range(2)], *[cyl(.36, .012, -1.45 + i * .42, .53, 0, [OXBLOOD, "#2a2522 r0.8"][i % 2]) for i in range(2)],
    *[b(.055, .30, .22, -.50 + i * .062, .53, -.04, [COBALT, "#8a7a5a r0.8", OXBLOOD, "#3a2a22 r0.8"][i % 4], .006) for i in range(15)], *[b(.24, .06, .30, -.40 + (i % 3) * .4, .09 + (i // 3) * .062, 0, ["#cbb890 r0.8", "#b8a47c r0.8"][i % 2], .004, [0, i * 5 % 9 - 4, 0]) for i in range(6)],
    *[q for i in range(3) for q in (b(.10, .06, .27, .78 + i * .30, .09, .02, ["#1c1512 r0.4", "#5a3420 r0.5", OXBLOOD][i], .024), b(.10, .06, .27, .90 + i * .30, .09, .02, ["#1c1512 r0.4", "#5a3420 r0.5", OXBLOOD][i], .024), b(.095, .13, .12, .78 + i * .30, .12, -.05, ["#1c1512 r0.4", "#5a3420 r0.5", OXBLOOD][i], .024), b(.095, .13, .12, .90 + i * .30, .12, -.05, ["#1c1512 r0.4", "#5a3420 r0.5", OXBLOOD][i], .024))],
    b(.46, .28, .30, .95, .53, 0, "#6a4a2c r0.6", .02), b(.40, .24, .28, 1.44, .53, 0, "#2f3a4a r0.7", .02), b(.12, .02, .03, .95, .815, 0, "#3a2414 r0.5", .008), b(.12, .02, .03, 1.44, .775, 0, IRON, .008),
]
aprons = [b(1.1, .07, .03, 0, 1.72, .015, BIRCH, .008), *[tube([[0, 0, 0], [0, -.03, .05], [0, -.01, .09], [0, .03, .10]], .009, CHROME, (i - 1) * .36, 1.75, .03) for i in range(3)]]
transformer = [  # High tension, humming in its corner
    b(.86, .10, .62, 0, 0, 0, IRON, .012), b(.82, 1.30, .58, 0, .10, 0, MILK, .05, solid=True), b(.84, .02, .60, 0, .22, 0, COBALT, .006), b(.84, .02, .60, 0, 1.24, 0, COBALT, .006), b(.86, .05, .62, 0, 1.40, 0, CHROME, .012),
    *[b(.03, .86, .035, -.34 + i * .062, .30, .292, "#d6d0c2 r0.3", .012) for i in range(12)],
    *[q for x in (-.22, .22) for q in (lathe([[.10, 0], [.10, .02], *[[r, .03 + i * .032 + d] for i in range(7) for r, d in ((.05, 0), (.085, .008), (.082, .016), (.05, .022))], [.04, .27], [0, .27]], x, 1.45, 0, "#7a3418 r0.12", 28), sph(.09, .09, .09, x, 1.70, 0, CHROME, 16), tube([[0, 0, 0], [0, .5, 0], [.05 * (1 if x < 0 else -1), 1.2, .1], [0, 1.72, .3]], .016, RUBBER, x, 1.74, 0))],
    b(.34, .15, .006, 0, 1.03, .315, OXBLOOD, .004)]
quiz = [  # Ten closed boxes, and a lit window for a film beside each
    b(2.5, .86, .34, 0, 0, 0, BIRCH, .012, solid=True), b(2.44, .06, .30, 0, 0, .0, IRON), b(2.54, .03, .38, 0, .86, .01, MILK, .01), b(2.5, 1.06, .20, 0, .89, -.07, BIRCH, .012, solid=True), b(2.54, .05, .24, 0, 1.95, -.06, BIRCH, .012),
    *[q for i in range(5) for q in (b(.47, .74, .014, -.98 + i * .49, .08, .172, BIRCH, .008), cyl(.03, .02, -.98 + i * .49 + .18, .5, .19, CHROME, turn=FLAT))], b(2.4, .02, .012, 0, 1.41, .034, COBALT, .004), b(2.4, .02, .012, 0, .915, .034, COBALT, .004), b(2.4, .02, .012, 0, 1.915, .034, COBALT, .004),
]
files = [  # Twelve shallow drawers of film
    b(1.36, 1.26, .5, 0, .05, 0, MILK, .014, solid=True), b(1.3, .05, .44, 0, 0, 0, IRON), b(1.40, .03, .54, 0, 1.31, 0, CHROME, .008), b(1.37, .014, .51, 0, .11, 0, COBALT, .004),
    lathe([[.09, 0], [.10, .01], [.10, .12], [.092, .12], [.092, .02], [0, .02]], .46, 1.34, .04, COBALT, 24), *[cyl(.008, .17, .46 + .03 * math.cos(i * 1.3), 1.36, .04 + .03 * math.sin(i * 1.3), ["#c83020 r0.4", "#e0b848 r0.4", "#ece9de r0.4"][i % 3], turn=[9 * math.sin(i * 2), 0, 9 * math.cos(i * 2)]) for i in range(5)],
    b(.30, .05, .24, -.40, 1.34, 0, PAPER, .004), b(.28, .03, .22, -.39, 1.39, .01, "#d8c49a r0.8", .004, [0, 7, 0]),
]
reading = [
    b(1.5, .035, .72, 0, .73, 0, BIRCH, .01, solid=True), b(1.51, .012, .73, 0, .72, 0, CHROME, .004), *[b(.38, .60, .64, sx * .53, .11, -.02, BIRCH, .01, solid=True) for sx in (-1, 1)], *[b(.05, .11, .05, sx * x, 0, z, IRON, .008) for sx in (-1, 1) for x in (.38, .68) for z in (-.28, .24)],
    *[q for sx in (-1, 1) for i in range(3) for q in (b(.35, .185, .014, sx * .53, .115 + i * .197, .305, BIRCH, .006), b(.10, .014, .018, sx * .53, .20 + i * .197, .32, CHROME, .005))], b(.70, .36, .02, 0, .36, -.32, BIRCH),
    b(.46, .003, .32, .02, .765, .12, "#12244e r0.9"), *[b(.21, .0015, .28, .02 + .01 * i, .7685 + i * .0018, .12, [PAPER, "#e4d8b8 r0.85"][i % 2], None, [0, i * 17 % 13 - 6, 0]) for i in range(4)], cyl(.009, .15, .16, .768, .14, COBALT, turn=[90, 24, 0]),
]
chair = [b(.46, .06, .44, 0, .44, 0, LEATHER, .026), hit(.44, .46, .42, 0, 0, 0), b(.40, .015, .38, 0, .43, 0, CHROME, .006), b(.42, .22, .04, 0, .70, -.215, LEATHER, .02, [-8, 0, 0]), *[tube([[0, 0, 0], [0, .43, 0], [0, .5, -.03], [0, .92, -.09]], .012, CHROME, sx * .19, 0, -.16) for sx in (-1, 1)], *[tube([[0, 0, 0], [0, .43, -.02]], .012, CHROME, sx * .19, 0, .19) for sx in (-1, 1)], *[cyl(.03, .012, sx * .19, 0, z, RUBBER) for sx in (-1, 1) for z in (-.16, .19)]]
stool = [cyl(.34, .05, 0, .54, 0, LEATHER), cyl(.35, .014, 0, .53, 0, CHROME), hit(.3, .56, .3, 0, 0, 0), cyl(.04, .42, 0, .12, 0, CHROME), cyl(.10, .04, 0, .10, 0, CHROME), *[q for a in range(0, 360, 72) for q in (tube([[0, 0, 0], [.13 * math.cos(math.radians(a)), -.02, .13 * math.sin(math.radians(a))], [.22 * math.cos(math.radians(a)), -.055, .22 * math.sin(math.radians(a))]], .012, CHROME, 0, .115, 0), cyl(.05, .02, .22 * math.cos(math.radians(a)), .02, .22 * math.sin(math.radians(a)), RUBBER, turn=[90, a, 0]))]]


def light_box(columns, rows):
    """See xray_light_box.gd for the panels."""
    w, h = columns * .44 + .08, rows * .58 + .06
    out = [b(w, h, .075, 0, -h / 2, .0375, MILK, .02), b(w - .03, h - .03, .006, 0, -h / 2 + .015, .077, "#d9d6cb r0.3", .003)]
    for i in range(columns):
        for j in range(rows):
            x, y = (i - (columns - 1) / 2) * .44, ((rows - 1) / 2 - j) * .58 + .03
            out += [b(.416, .012, .02, x, y + .236, .085, CHROME, .004), b(.416, .012, .02, x, y - .248, .085, CHROME, .004), *[b(.012, .496, .02, x + sx * .202, y - .248, .085, CHROME, .004) for sx in (-1, 1)],
                    *[b(.05, .022, .016, x + dx, y + .213, .10, CHROME, .005) for dx in (-.1, .1)], b(.09, .02, .003, x - .12, y - .272, .081, PAPER)]
    return out


KINDS = {
    "hospital_xray_machine": prop(machine, script=X + "machine", lods=True), "hospital_xray_stand": prop(stand, script=X + "stand", lods=True), "hospital_xray_booth": prop(booth), "hospital_xray_desk": prop(desk, script=X + "desk"),
    "hospital_xray_shelf": prop(shelf, script=X + "shelf"), "hospital_xray_rack": prop(rack, script=X + "rack"), "hospital_xray_hatch": prop(hatch, script=X + "hatch"), "hospital_xray_aprons": prop(aprons, script=X + "aprons"), "hospital_xray_transformer": prop(transformer, script=X + "transformer", lods=True),
    "hospital_xray_lamp": prop([b(.46, .17, .09, 0, -.085, .045, MILK, .02), b(.47, .012, .094, 0, -.078, .045, CHROME, .004)], script=X + "lamp"),
    "hospital_xray_bench": prop(bench, script=X + "bench", lods=True), "hospital_xray_trays": prop(trays, script=X + "trays", lods=True), "hospital_xray_line": prop(line, script=X + "line"), "hospital_xray_dark": prop([b(.20, .28, .012, 0, -.14, .006, MILK, .008), b(.21, .008, .014, 0, .10, .006, COBALT, .003)], script=X + "dark"),
    "hospital_xray_light_box_small": prop(light_box(1, 1), script=X + "light_box"), "hospital_xray_light_box_pair": prop(light_box(2, 1), script=X + "light_box"), "hospital_xray_light_bank": prop(light_box(8, 2), script=X + "light_box"),
    "hospital_xray_quiz": prop(quiz, script=X + "quiz"), "hospital_xray_files": prop(files, script=X + "files"), "hospital_xray_reading_desk": prop(reading),
    "hospital_xray_stereo": prop([], script=X + "stereo"), "hospital_xray_recorder": prop([], script=X + "recorder"), "hospital_xray_desk_lamp": prop([cyl(.17, .016, 0, 0, 0, COBALT), tube([[0, 0, 0], [0, .24, 0], [0, .33, .05], [0, .36, .13]], .008, CHROME, 0, .01, 0)], script=X + "desk_lamp"),
    "hospital_xray_chair": prop(chair, seats=[seat(0, .5, 0)]), "hospital_xray_stool": prop(stool, seats=[seat(0, .59, 0)]),
    "hospital_xray_globe": prop(globe(0, H, 0)),
}

PROPS = [
    P("xray_booth", "hospital_xray_booth", 11.8, 6.98), P("xray_desk", "hospital_xray_desk", 11.8, 7.50, 180),
    P("xray_machine", "hospital_xray_machine", 11.3, 11.7, 180), P("xray_stand", "hospital_xray_stand", 8.22, 11.7, 90),
    P("xray_shelf", "hospital_xray_shelf", 10.55, 14.67, 180), P("xray_rack", "hospital_xray_rack", 14.68, 10.15, -90), P("xray_hatch", "hospital_xray_hatch", 15, 11.5, -90),
    P("xray_aprons", "hospital_xray_aprons", 14.9, 6.85, -90), P("xray_transformer", "hospital_xray_transformer", 14.3, 14.52, 180),
    P("xray_stool", "hospital_xray_stool", 12.75, 10.75, 20), P("xray_waiting_chair", "hospital_xray_chair", 9.65, 6.42),
    P("xray_technique", "document", 11.8, 6.105, 0, 1.52, text="hospital_xray/technique", standing=True), P("xray_property_card", "document", 12.05, 14.60, 180, .996, text="hospital_xray/property"),
    P("xray_beam_lamp", "hospital_xray_lamp", 12.7, 7.90, 0, 2.36, says="X-RAYS", follows="beam"), P("xray_dark_lamp", "hospital_xray_lamp", 14.9, 13, -90, 2.4, says="DARKROOM\nIN USE", follows="dark"),
    P("xray_clock", "hospital_clock", 9.4, 6.1, 0, 2.6), P("xray_speaker", "hospital_speaker", 14.9, 9.4, -90, 2.9),
    P("xray_sign_out", "hospital_sign", 8.1, 7.6, 90, 2.42, text="WAY OUT", height=.07), P("xray_sign_films", "hospital_sign", 14.9, 8.4, -90, 2.42, text="FILM ROOM", height=.07), P("xray_sign_keep", "hospital_sign", 11.8, 7.90, 0, .52, text="HOLD STILL. BREATHE IN.\nTHINK OF NOTHING.", height=.055),
    P("xray_sign_property", "hospital_sign", 10.55, 14.84, 180, 1.98, text="CURIOSITIES  AND  LOST  PROPERTY", height=.06),
    P("xray_globe", "hospital_xray_globe", 9.7, 9.3), P("xray_globe_2", "hospital_xray_globe", 13.3, 9.5), P("xray_globe_3", "hospital_xray_globe", 9.7, 13.6), P("xray_globe_4", "hospital_xray_globe", 13.3, 13.3), P("xray_globe_5", "hospital_xray_globe", 11.8, 6.85),
    # The film room
    P("xray_bank", "hospital_xray_light_bank", 17.5, 6.15, 0, 1.62, columns=8, rows=2, throws=True, shows="tulips,,seahorse,telephone,,slipper,,fish,,umbrella,,egg,,,lindgren,", on="1,0,1,1,0,1,0,1,0,1,0,1,0,0,1,0"),
    P("xray_quiz", "hospital_xray_quiz", 19.7, 8.4, -90), P("xray_files", "hospital_xray_files", 18.5, 10.23, 180), P("xray_reading", "hospital_xray_reading_desk", 16.35, 10.1, 180), P("xray_reading_chair", "hospital_xray_chair", 16.35, 9.42, 180),
    P("xray_stereo", "hospital_xray_stereo", 16.82, 10.12, 180, .765), P("xray_recorder", "hospital_xray_recorder", 15.84, 10.12, 180, .765), P("xray_desk_lamp", "hospital_xray_desk_lamp", 16.33, 10.33, 180, .765),
    P("xray_film_clock", "hospital_clock", 15.1, 9.75, 90, 2.6), P("xray_film_speaker", "hospital_speaker", 15.1, 6.9, 90, 2.9), P("xray_sign_back", "hospital_sign", 15.1, 8.4, 90, 2.42, text="X-RAY", height=.07), P("xray_sign_ten", "hospital_sign", 19.84, 8.4, -90, 2.2, text="WHAT  IS  IN  THE  BOX?", height=.06),
    P("xray_globe_6", "hospital_xray_globe", 17.3, 8.5),
    # The darkroom
    P("xray_dark", "hospital_xray_dark", 15.1, 13.95, 90, 1.32), P("xray_bench", "hospital_xray_bench", 17.75, 11.02), P("xray_trays", "hospital_xray_trays", 17.75, 14.5, 180), P("xray_line", "hospital_xray_line", 19.8, 12.8, -90),
    P("xray_dark_stool", "hospital_xray_stool", 19.1, 12.1, 40),
    P("xray_dark_speaker", "hospital_speaker", 15.1, 12.0, 90, 2.9), P("xray_dark_note", "document", 15.1, 14.45, 90, 1.42, text="hospital_xray/dark", standing=True),
]
LIGHTS = [
    Lt("xray_a", 9.7, 9.3, 2.7, (.34, .34), 1.7, 7.5, WARM, panel=False), Lt("xray_b", 13.3, 9.5, 2.7, (.34, .34), 1.7, 7.5, WARM, panel=False), Lt("xray_c", 9.7, 13.6, 2.7, (.34, .34), 1.7, 7.5, WARM, panel=False), Lt("xray_d", 13.3, 13.3, 2.7, (.34, .34), 1.6, 7.5, WARM, panel=False), Lt("xray_e", 11.8, 6.85, 2.7, (.34, .34), 1.0, 4.5, WARM, panel=False),
    Lt("xray_films", 17.3, 8.5, 2.7, (.34, .34), 1.1, 6, WARM, panel=False),
    Lt("xray_dark_sink", 17.75, 14.2, 2.15, (.2, .2), .32, 5, RED, panel=False), Lt("xray_dark_bench", 17.75, 11.3, 2.15, (.2, .2), .26, 5, RED, panel=False),
]
M, D = "Generated/Props/XrayMachine", "Generated/Props/"
VIEWS = [
    view("xray_door", 8.7, 7.7, 218, -8), view("xray_corner", 14.4, 14.0, 40, -10), view("xray_machine", 11.0, 9.3, 184, -12), view("xray_table", 10.7, 10.5, 200, -32), view("xray_booth", 9.9, 10.0, -35, -8), view("xray_in_booth", 13.0, 6.6, 125, -12), view("xray_shelf", 10.5, 13.2, 180, -16), view("xray_shelf_left", 11.6, 13.7, 180, -14), view("xray_shelf_right", 9.5, 13.7, 180, -14), view("xray_stand", 9.8, 11.2, 105, -8), view("xray_rack", 13.4, 10.8, -90, -12), view("xray_corner_hv", 13.0, 13.0, 205, -8),
    view("xray_desk_use", 11.8, 6.6, 180, 0, station=D + "XrayDesk/Station", use=True), view("xray_hand_use", 11.3, 10.8, 180, 0, station=M + "/HandStation", use=True), view("xray_stand_use", 9.0, 11.7, 90, 0, station=D + "XrayStand/Station", use=True),
    view("xray_film_door", 15.7, 8.5, 285, -4), view("xray_film_bank", 17.5, 7.9, 0, 0), view("xray_film_south", 17.2, 7.4, 180, -14), view("xray_film_quiz", 17.9, 8.4, -90, -8), view("xray_quiz_use", 18.5, 8.4, -90, 0, station=D + "XrayQuiz/Station", use=True), view("xray_stereo_use", 16.8, 9.3, 180, 0, station=D + "XrayStereo/Station", use=True),
    view("xray_dark_door", 15.7, 13.0, 270, -6), view("xray_dark_bench", 17.75, 12.6, 0, -16), view("xray_dark_sink", 17.75, 12.8, 180, -22), view("xray_dark_line", 17.6, 12.6, -90, -6), view("xray_dark_west", 18.6, 12.7, 75, -6),
]
