"""The ward: ten beds and the night round.

Beds 1 to 5 run down the west wall between the windows and 6 to 10 down the east wall.
The numbers of a bed and its table must agree with ward_bed.gd and ward_stand.gd.
"""
from hospital_kit import *

KINDS = {}
WOOL, STRIPE = "#ddd3ba r1", "#1c3a94 r1"
BLUE_GLASS = "#1b3fb0 r0.08 a0.75"
INK = "#26241f r0.8"
WEST, EAST, NORTH, SOUTH = -19.85, -8.1, 3.1, 14.85  # The faces of the walls


def light(q):
    """Small parts with few triangles: thin rods for cylinders, and no rounding nobody can see."""
    q = dict(q)
    w, h, d = q["size"]
    turn = q.get("turn") or [0, 0, 0]
    if q.get("shape") == "cylinder" and w < .07 and q["material"] != "none" and turn in ([0, 0, 0], FLAT, [0, 0, 90]):
        way = {0: (0, 1, 0), 1: (0, 0, 1), 2: (1, 0, 0)}[[[0, 0, 0], FLAT, [0, 0, 90]].index(turn)]
        x, y, z = q["at"]
        a = [-c * h / 2 for c in way]
        # A tube's height is counted from its underside
        return tube([[a[0], a[1] + h / 2, a[2]], [-a[0], -a[1] + h / 2, -a[2]]], w / 2, q["material"], x, y, z, sides=6 if w < .02 else 8 if w < .035 else 12)
    if q.get("shape", "box") == "box" and "radius" in q and min(w, h, d) < .021:
        del q["radius"]
    if q.get("shape") == "sphere" and max(w, h, d) < .06:
        q["sides"] = min(8, q.get("sides", 8))
    return q


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return sorted(map(light, boxes), key=lambda q: (q.get("shape", "box") not in ("box", "cylinder"), "turn" in q))


def add(kind, boxes, script=None, **more):
    KINDS["hospital_ward_" + kind] = prop(clean(boxes), script=script and "hospital/ward_" + script, **more)


def castor(x, z, r=.03):
    return [cyl(r * 2, .022, x, r - .011, z, RUBBER, turn=[0, 0, 90]), b(.03, .035, .03, x, r * 1.4, z, STEEL), cyl(.014, .05, x, r * 2, z, STEEL)]


# The bed

def bed():
    q = [hit(.98, .6, 2.0, 0, 0, 0), hit(.98, 1.1, .05, 0, 0, -.98), hit(.98, .84, .05, 0, 0, .98)]
    for z, tall in ((-.98, 1.1), (.98, .8)):
        q += [tube([[-.46, .12, 0], [-.46, tall - .1, 0], [-.44, tall - .035, 0], [-.38, tall, 0], [0, tall + .035, 0], [.38, tall, 0], [.44, tall - .035, 0], [.46, tall - .1, 0], [.46, .12, 0]], .018, ENAMEL, 0, 0, z, sides=10)]
        q += [cyl(.016, tall - .42, x, .42, z, ENAMEL) for x in (-.3, -.15, 0, .15, .3)]
        q += [cyl(.022, .92, 0, .4 - .46 + .02, z, ENAMEL, turn=[0, 0, 90]), cyl(.02, .92, 0, tall - .1 - .46, z, ENAMEL, turn=[0, 0, 90])]
        for x in (-.46, .46):
            q += castor(x, z, .038)
    q += [b(.03, .06, 1.94, x, .4, 0, ENAMEL) for x in (-.46, .46)] + [b(.9, .02, 1.9, 0, .44, 0, "#8f918e r0.5 m0.5")]
    q += [b(.9, .13, 1.072, 0, .47, .39, LINEN, r=.035)]
    # The crank's works under the foot, and the screw that lifts the backrest
    q += [b(.09, .09, .1, 0, .315, .95, STEEL, r=.01), cyl(.022, 1.0, 0, -.14, .42, STEEL, turn=FLAT)]
    # A number, a chart on its board, and the frame the round's card goes in
    q += [cyl(.13, .012, 0, .784, 1.0, COBALT, turn=FLAT), cyl(.145, .008, 0, .786, .996, ENAMEL, turn=FLAT)]
    q += [b(.23, .31, .01, -.23, .505, 1.022, BIRCH, r=.004), b(.205, .27, .004, -.23, .515, 1.03, PAPER), b(.08, .025, .014, -.23, .785, 1.034, STEEL, r=.004), b(.02, .03, .03, -.23, .79, 1.0, STEEL)]
    q += [b(.12, .003, .002, -.27, .75 - i * .024, 1.0325, INK) for i in range(3)] + [b(.17, .002, .002, -.23, .66 - i * .02, 1.0325, "#8a8272 r0.9") for i in range(6)]
    q += [b(.27, .012, .012, .2, .508, 1.02, STEEL), b(.02, .03, .03, .2, .7, 1.0, STEEL), b(.012, .19, .008, .072, .51, 1.02, STEEL), b(.012, .19, .008, .328, .51, 1.02, STEEL)]
    # The call button: a pear on a cord down from the wall
    q += [lathe([[0, 0], [.012, 0], [.019, .012], [.018, .035], [.008, .06], [0, .062]], .4, .71, -.9, "#e6d9b8 r0.4", sides=12), cyl(.012, .006, .4, .705, -.9, COBALT)]
    q += [tube([[.4, .77, -.9], [.41, .9, -.96], [.36, 1.0, -.99], [.2, 1.2, -1.05], [.08, 1.52, -1.075]], .003, RUBBER, sides=6)]
    q += [b(.03, .012, .05, -.3, 1.03, -.97, STEEL, r=.004)]
    add("bed", q, script="bed", lods=True)


# Bedside tables. Each patient's own things stand on the same table.

T = .76


def book(x, y, z, w, h, d, color, yaw=0):
    return [b(w, h, d, x, y, z, color, turn=[0, yaw, 0]), b(w - .008, h - .008, d + .001, x + .003, y + .004, z, PAPER, turn=[0, yaw, 0])]


def cup(x, z, y=T, color=ENAMEL):
    return [lathe([[0, 0], [.022, 0], [.034, .012], [.038, .06], [.036, .06], [.031, .014], [0, .008]], x, y, z, color, sides=16), tube([[.036, .05, 0], [.055, .045, 0], [.055, .02, 0], [.034, .016, 0]], .004, color, x, y, z, sides=6)]


def glass_of(x, z, tall=.09):
    return [lathe([[0, 0], [.026, 0], [.032, tall], [.029, tall], [.024, .006], [0, .006]], x, T, z, "#dcecf0 r0.05 a0.35", sides=16)]


def ring(r, tube_, y, mat, x, z, n=20):
    return tube([[r * math.cos(math.tau * i / n), 0, r * math.sin(math.tau * i / n)] for i in range(n + 1)], tube_, mat, x, y, z, sides=6)


OWN = {
    # A clock in pieces on a cloth, in the order they came out
    "quill": [b(.2, .003, .15, -.08, T, .11, "#efe7d2 r1")] + [cyl(d, .004, x, T + .003, z, BRASS) for d, x, z in ((.05, -.15, .08), (.034, -.105, .075), (.026, -.07, .07), (.04, -.14, .135), (.018, -.1, .125), (.014, -.08, .13), (.012, -.066, .13))]
        + [cyl(d, .006, x, T + .007, z, STEEL) for d, x, z in ((.01, -.15, .08), (.008, -.105, .075), (.009, -.14, .135))] + [ring(.022, .0016, T + .006, "#4a5a8a r0.3 m0.7", -.035, .08)]
        + [cyl(.006, .1, -.02, T - .045, .14, BIRCH, turn=[90, 0, 0]), cyl(.003, .05, -.02, T - .02, .07, STEEL, turn=[90, 0, 0]), cyl(.03, .024, -.05, T, .17, RUBBER)],
    # A biscuit tin, put somewhere low, and the reacher she was given
    "renner": [cyl(.17, .1, -.1, T, .1, "#17307f r0.3"), cyl(.176, .024, -.1, T + .09, .1, "#e6d9b8 r0.3"), cyl(.12, .003, -.1, T + .113, .1, "#d8a838 r0.4"), b(.09, .022, .003, -.1, T + .04, .186, PAPER)]
        + [cyl(.012, .62, .245, .3, .2, BIRCH, turn=[8, 0, 0]), b(.02, .05, .05, .245, .92, .245, STEEL, r=.006), *cup(.03, .17)],
    # A railwayman's cap, timetable, whistle and his radio
    "tull": [b(.24, .15, .1, 0, T, .05, BIRCH, r=.02), b(.13, .1, .006, -.04, T + .025, .1, "#6a5a3a r1"), cyl(.05, .004, .075, T + .104 - .002, .102, "#ffe2b0 r0.4 g0.9", turn=FLAT), b(.002, .02, .003, .078, T + .096, .105, OXBLOOD), b(.13, .006, .012, 0, T + .15, .05, STEEL)]
        + [cyl(.17, .05, .02, T + .152, .03, "#17223f r0.9"), cyl(.19, .02, .02, T + .19, .03, "#17223f r0.9"), cyl(.173, .012, .02, T + .156, .03, BRASS), lathe([[0, 0], [.085, 0], [.1, .008], [0, .012]], .02, T + .15, .07, INK, sides=20)]
        + [cyl(.024, .02, -.15, T, .14, BRASS), b(.012, .012, .05, -.143, T + .005, .165, BRASS, r=.003), ring(.012, .002, T + .008, BRASS, -.16, .118), b(.09, .006, .14, .15, T, .13, "#8c2f2b r0.8", turn=[0, 12, 0]), b(.07, .001, .02, .15, T + .006, .1, PAPER, turn=[0, 12, 0])],
    # Library books, one open
    "moss": sum([book(-.13, T + y, .09, w, h, d, c, yaw) for y, w, h, d, c, yaw in ((0, .12, .034, .17, OXBLOOD, 4), (.034, .11, .026, .16, "#17307f r0.7", -7), (.06, .115, .03, .165, "#8a6a2e r0.7", 10), (.09, .1, .02, .15, "#5a4a3a r0.7", -3))], [])
        + [b(.235, .006, .17, .08, T, .09, "#17307f r0.7", turn=[0, 6.9, 0]), b(.112, .022, .16, .023, T + .004, .097, PAPER, r=.008, turn=[0, 6.9, 0]), b(.112, .022, .16, .137, T + .004, .083, PAPER, r=.008, turn=[0, 6.9, 0])]
        + [cyl(.007, .15, .02, T - .07, .19, "#d8a838 r0.6", turn=[90, 80, 0])],
    # A porter's keys, his notebook of other people's dreams, and rice pudding
    "dray": [b(.14, .012, .18, .09, T, .08, INK, r=.004), b(.132, .008, .172, .092, T + .003, .081, PAPER), b(.02, .002, .19, .13, T + .012, .08, OXBLOOD), b(.07, .001, .03, .08, T + .012, .04, PAPER)]
        + [lathe([[0, 0], [.035, 0], [.06, .035], [.064, .045], [.06, .045], [.03, .006], [0, .006]], -.12, T, .12, ENAMEL, sides=20), cyl(.108, .004, -.12, T + .032, .12, "#f1e6c6 r0.8"), cyl(.012, .003, -.12, T + .036, .11, "#7a4a2a r0.9"), b(.012, .004, .13, -.075, T + .042, .13, STEEL, turn=[8, 25, 0])]
        + [ring(.028, .0025, T + .004, STEEL, .0, -.03)] + [b(.007, .003, .05, .02 + math.cos(a) * .02, T + .003, -.03 + math.sin(a) * .03, BRASS, turn=[0, a * 57, 0]) for a in (0, .5, 1, 1.5)],
    # A metronome and her sheet music
    "abbott": [prism([[-.055, 0], [.055, 0], [.024, .19], [-.024, .19]], .09, .03, T, .03, "#5a2a18 r0.35"), prism([[-.04, 0], [.04, 0], [.02, .15], [-.02, .15]], .002, .03, T + .025, .0762, "#e6d9b8 r0.6"), b(.125, .018, .105, .03, T, .03, "#4a2214 r0.35", r=.004)]
        + [b(.002, .11, .002, .03, T + .05, .078, INK)] + [b(.03 - i * .003, .0015, .002, .03, T + .06 + i * .018, .078, INK) for i in range(6)]
        + [b(.2, .004, .15, -.08, T, .13, PAPER, turn=[0, 14, 0]), b(.19, .003, .145, -.075, T + .004, .125, "#f3eee0 r0.9", turn=[0, 7, 0])] + [b(.15, .0008, .001, -.075, T + .0072, .07 + i * .004 + (i // 5) * .014, INK, turn=[0, 7, 0]) for i in range(15)] + cup(.17, .13, color="#e6d9b8 r0.3"),
    # Yours: water, a folded card, slippers beneath
    "visitor": glass_of(.12, .08) + [cyl(.05, .06, .12, T + .006, .08, "#bcd8e4 r0.02 a0.45")] + [b(.12, .07, .002, -.05, T + .0, .1, "#f6f0dc r0.9", turn=[-16, 10, 0]), b(.12, .07, .002, -.055, T, .075, "#f6f0dc r0.9", turn=[16, 10, 0])]
        + [b(.085, .03, .25, x, .0, .31, "#17307f r1", r=.014) for x in (-.06, .06)] + [b(.09, .055, .12, x, .004, .36, "#1c3a94 r1", r=.026) for x in (-.06, .06)],
    # Two of everything, and the tools of his trade
    "lindgren": [lathe([[0, 0], [.014, 0], [.012, .012], [.007, .02], [.018, .032], [.022, .05], [.019, .05], [.014, .036], [0, .03]], x, T, .16, ENAMEL, sides=14) for x in (.08, .15)] + [sph(.036, .046, .036, x, T + .034, .16, "#d9b48a r0.7", sides=12) for x in (.08, .15)]
        + [b(.012, .003, .1, x, T, .08, STEEL, r=.001) for x in (.09, .115)] + cup(.05, -.02) + cup(.16, .02)
        + [b(.2, .014, .02, -.1, T + .01, .16, BRASS, r=.003), b(.2, .02, .004, -.1, T, .17, RUBBER), cyl(.02, .13, -.1, T - .03, .1, BIRCH, turn=[80, 0, 0]), sph(.1, .05, .07, -.13, T, .05, "#d8b45a r1", sides=10)],
    # Warm milk, paper and a pencil
    "ivy": [lathe([[0, 0], [.028, 0], [.034, .12], [.031, .12], [.026, .006], [0, .006]], .1, T, .08, "#dcecf0 r0.05 a0.35", sides=20), cyl(.085, .006, .1, T - .001, .08, "#efe7d2 r1"), cyl(.052, .072, .1, T + .007, .08, "#f8f4ea r0.4")]
        + [cyl(.007, .045, -.06, T - .019, .15, "#d8a838 r0.6", turn=[90, 60, 0]), cyl(.0072, .008, -.04, T - .0, .162, "#c86a6a r0.8", turn=[90, 60, 0]), b(.1, .002, .13, -.1, T, .1, PAPER, turn=[0, -8, 0])],
    # A watchman's flashlight, thermos and case
    "crane": [cyl(.036, .15, -.15, T + .024 - .075, .1, STEEL, turn=FLAT), cyl(.05, .03, -.15, T + .024 - .015, .17, STEEL, turn=FLAT), cyl(.037, .02, -.15, T + .014, .04, INK, turn=FLAT), b(.01, .006, .024, -.15, T + .04, .12, COBALT)]
        + [cyl(.08, .19, .0, T, -.1, "#17307f r0.3"), cyl(.074, .05, .0, T + .19, -.1, STEEL), cyl(.082, .012, 0, T + .14, -.1, STEEL)],
}


def stand(who):
    q = [hit(.44, T, .42, 0, 0, 0), b(.44, .02, .42, 0, T - .02, 0, ENAMEL, r=.008), b(.42, .012, .4, 0, T - .034, 0, COBALT, r=.004)]
    q += [b(.014, .44, .38, x, .29, 0, ENAMEL) for x in (-.2, .2)] + [b(.4, .44, .014, 0, .29, -.185, ENAMEL), b(.4, .014, .38, 0, .53, 0, ENAMEL), b(.4, .014, .38, 0, .28, 0, ENAMEL), b(.4, .02, .36, 0, .12, 0, ENAMEL)]
    q += [tube([[x, .73, z], [x, .0, z]], .012, ENAMEL, sides=8) for x in (-.2, .2) for z in (-.185, .185)] + [cyl(.032, .02, x, 0, z, RUBBER) for x in (-.2, .2) for z in (-.185, .185)]
    q += [b(.3, .05, .22, -.02, .294, .02, WOOL, r=.018), b(.3, .052, .03, -.02, .293, .02, STRIPE, r=.018), b(.24, .06, .2, .02, .344, .02, LINEN, r=.02)]
    KINDS["hospital_ward_stand_" + who] = prop(clean(q + OWN[who]), script="hospital/ward_stand", lods=True)


# Everything else

def call():
    q = [b(.13, .3, .02, 0, -.12, .01, ENAMEL, r=.008), cyl(.09, .012, 0, .07 - .006, .024, STEEL, turn=FLAT), b(.05, .05, .02, 0, -.09, .025, "#e6d9b8 r0.4", r=.006)]
    # A small reading lamp on an arm
    q += [tube([[.03, -.03, .02], [.05, -.02, .1], [.1, .02, .17], [.13, .03, .2]], .007, STEEL, sides=8)]
    q += [lathe([[0, .062], [.012, .062], [.03, .05], [.062, .0], [.056, .002], [.026, .044], [0, .05]], .14, -.005, .215, COBALT, sides=18), sph(.05, .045, .05, .14, .0, .215, OPAL, sides=12)]
    add("call", q, script="call")


def table():
    q = [hit(1.7, T, .82, 0, 0, 0), b(1.7, .035, .82, 0, T - .035, 0, BIRCH, r=.012), b(1.5, .004, .64, 0, T - .001, .02, "#17307f r0.85")]
    q += [b(.44, .6, .7, x, .1, 0, BIRCH, r=.008) for x in (-.6, .6)] + [b(.46, .06, .66, x, .04, 0, INK) for x in (-.6, .6)] + [b(.8, .3, .02, 0, .42, -.3, BIRCH)]
    for x in (-.6, .6):
        q += [b(.4, .17, .012, x, .12 + i * .19, .352, BIRCH, r=.005) for i in range(3)] + [b(.1, .014, .02, x, .19 + i * .19, .366, STEEL, r=.005) for i in range(3)]
    # Shaded lamp
    q += [cyl(.17, .018, -.7, T, -.25, BRASS), tube([[0, .01, 0], [0, .3, 0], [.0, .36, .01], [.02, .385, .03]], .008, BRASS, -.7, T, -.25)]
    q += [lathe([[.11, 0], [.105, .03], [.085, .07], [.03, .1], [0, .104], [0, .1], [.028, .096], [.08, .066], [.1, .028], [.105, 0]], -.68, T + .29, -.22, COBALT, sides=28)]
    # The round sheet on its board
    q += [b(.26, .01, .35, .02, T, .14, BIRCH, r=.004, turn=[0, 2.9, 0]), b(.235, .002, .32, .02, T + .0105, .145, PAPER, turn=[0, 2.9, 0]), b(.09, .014, .03, .012, T + .01, -.02, STEEL, r=.004, turn=[0, 2.9, 0])]
    # Miss Greer's tray, with her watch pinned on a cloth
    q += [b(.44, .008, .3, .56, T + .004, .02, ENAMEL, r=.003)] + [b(.44, .02, .008, .56, T + .004, .02 + z, ENAMEL, r=.003) for z in (-.146, .146)] + [b(.008, .02, .3, .56 + x, T + .004, .02, ENAMEL, r=.003) for x in (-.216, .216)] + [b(.4, .002, .26, .56, T + .012, .02, LINEN)]
    q += [cyl(.044, .008, .72, T + .014, -.07, STEEL), cyl(.038, .0012, .72, T + .022, -.07, "#f6f1e2 r0.5"), b(.03, .004, .012, .72, T + .016, -.03, COBALT), b(.0015, .001, .014, .72, T + .0232, -.076, INK), b(.011, .001, .0015, .725, T + .0232, -.07, INK)]
    # Pencils in a glass, a hand bell, a box of matches
    q += [cyl(.06, .08, .24, T, -.24, BLUE_GLASS)] + [cyl(.007, .15, .24 + dx, T + .01, -.24 + dz, c, turn=[dz * 500, 0, -dx * 500]) for dx, dz, c in ((.012, .005, "#d8a838 r0.6"), (-.012, .01, OXBLOOD), (.002, -.013, "#17307f r0.5"))]
    q += [lathe([[.036, 0], [.033, .012], [.022, .035], [.01, .045], [0, .046]], -.1, T, -.24, BRASS, sides=20), lathe([[0, 0], [.008, 0], [.007, .02], [.012, .045], [.008, .062], [0, .066]], -.1, T + .044, -.24, OAK, sides=14)]
    KINDS["hospital_ward_table"] = prop(clean(q), script="hospital/ward", lods=True)


def chairs():
    tubes = [tube([[x, .02, -.2], [x, .44, -.2], [x, .82, -.25], [x * .7, .87, -.26], [-x * .7, .87, -.26]], .013, STEEL) for x in (-.2, .2)] + [tube([[x, .02, .2], [x, .41, .2], [x, .43, .18], [x, .43, -.18]], .013, STEEL) for x in (-.2, .2)]
    q = [hit(.42, .45, .42, 0, 0, 0), b(.44, .05, .43, 0, .43, .01, LEATHER, r=.022), b(.37, .22, .03, 0, .62, -.225, LEATHER, r=.014, turn=[-7, 0, 0]), b(.38, .02, .02, 0, .2, .2, STEEL)]
    q += tubes + [cyl(.032, .02, x, 0, z, RUBBER) for x in (-.2, .2) for z in (-.2, .2)]
    add("chair", q, seats=[seat(0, .48, 0, w=.48, d=.5)])


def folded(x, y, h, mat):
    """A folded blanket or sheet on a shelf, its fold to the front."""
    return [b(.42, h - .004, .31, x, y, -.01, mat), tube([[-.21, h / 2, 0], [.21, h / 2, 0]], h / 2 - .002, mat, x, y, .147, sides=10)]


def linen():
    q = [hit(1.04, 1.95, .44, 0, 0, 0), b(1.04, .03, .46, 0, 1.92, 0, ENAMEL, r=.01), b(1.04, .08, .4, 0, .02, 0, "#cfc8b4 r0.5"), b(1.0, 1.82, .02, 0, .1, -.21, ENAMEL)]
    q[0] = hit(1.04, 1.95, .3, 0, 0, -.07)
    q += [b(.02, 1.84, .43, x, .1, -.01, ENAMEL) for x in (-.51, .51)] + [b(1.0, .02, .4, 0, y, -.02, ENAMEL) for y in (.1, .47, .86, 1.24, 1.6)]
    for y, n in ((.12, 3), (.49, 4)):
        for x in (-.25, .25):
            for i in range(n):
                q += folded(x, y + i * .078, .078, WOOL) + [b(.05, .06, .004, x + dx, y + i * .078 + .008, .186, STRIPE) for dx in (-.1, .0, .1)]
    for x in (.24,):
        q += [c for i in range(5) for c in folded(x, .88 + i * .058, .058, LINEN)]
    q += [b(.17, .05, .24, -.35 + i * .12, .89, 0, c, r=.022, turn=[0, 0, 80]) for i, c in enumerate((STRIPE, WOOL, STRIPE))] + [cyl(.032, .03, -.35 + i * .12, 1.0, .12, "#7a1c14 r0.6", turn=FLAT) for i in range(3)]
    q += [b(.44, .13, .36, x, 1.26 + i * .11, -.02, LINEN, r=.055) for x in (-.25, .25) for i in range(2)] + [b(.4, .16, .3, -.25, 1.62, -.02, BIRCH, r=.01), b(.36, .06, .32, .25, 1.62, -.02, WOOL, r=.025)]
    add("cupboard", q, script="cupboard", lods=True)


def sink():
    # The tap comes from game/props/tap.gd: its spout is at 1.12 high and 0.05 out
    q = [hit(.62, .92, .46, 0, 0, .0)]
    q += [b(.62, .05, .48, 0, .86, 0, ENAMEL, r=.022), b(.62, .16, .05, 0, .74, .205, ENAMEL, r=.02), b(.62, .16, .05, 0, .74, -.2, ENAMEL, r=.02), b(.05, .16, .42, -.285, .74, 0, ENAMEL, r=.02), b(.05, .16, .42, .285, .74, 0, ENAMEL, r=.02), b(.56, .02, .42, 0, .73, 0, ENAMEL)]
    q[1] = b(.62, .05, .07, 0, .86, .2, ENAMEL, r=.022)
    q += [b(.62, .05, .1, 0, .86, -.2, ENAMEL, r=.022), b(.09, .05, .4, -.268, .86, 0, ENAMEL, r=.022), b(.09, .05, .4, .268, .86, 0, ENAMEL, r=.022), b(.62, .34, .02, 0, .9, -.235, ENAMEL, r=.008), cyl(.05, .004, 0, .75, .0, STEEL)]
    q += [tube([[0, .74, 0], [0, .5, 0], [0, .45, -.03], [0, .45, -.08], [0, .5, -.12], [0, .52, -.22]], .02, STEEL), tube([[-.25, .74, .16], [-.25, 0, .16]], .016, ENAMEL), tube([[.25, .74, .16], [.25, 0, .16]], .016, ENAMEL)]
    q += [b(.1, .035, .07, -.24, .91, .08, "#e6d9b8 r0.5", r=.014)]
    # A towel on a rail
    q += [cyl(.014, .4, .31 + .04, .62 - .2 + .02, 0, STEEL, turn=FLAT), b(.02, .42, .26, .352, .23, 0, LINEN, r=.008), b(.022, .03, .262, .352, .28, 0, STRIPE, r=.008)]
    KINDS["hospital_ward_sink"] = prop(clean(q), script="tap")


def bottle(x, y, z, h, mat, d=.05, cap="#e9e4d4 r0.4"):
    return [lathe([[0, 0], [d / 2, 0], [d / 2, h * .66], [d * .22, h * .82], [d * .22, h], [0, h]], x, y, z, mat, sides=12), cyl(d * .55, .014, x, y + h, z, cap)]


def trolley():
    q = [hit(.72, .92, .44, 0, .04, 0)]
    for y in (.24, .9):
        q += [b(.72, .014, .44, 0, y, 0, ENAMEL, r=.005)] + [b(.72, .035, .01, 0, y, z, ENAMEL, r=.004) for z in (-.215, .215)] + [b(.01, .035, .44, x, y, 0, ENAMEL, r=.004) for x in (-.355, .355)]
    q += [tube([[x, .07, z], [x, 1.0, z]], .011, STEEL) for x in (-.34, .34) for z in (-.2, .2)] + [tube([[-.34, 1.0, -.2], [-.4, 1.02, -.2], [-.42, 1.02, -.17], [-.42, 1.02, .17], [-.4, 1.02, .2], [-.34, 1.0, .2]], .011, STEEL)]
    for x in (-.34, .34):
        for z in (-.2, .2):
            q += castor(x, z, .035)
    for i, (h, m) in enumerate(((.14, COBALT_GLASS), (.12, COBALT_GLASS), (.16, COBALT_GLASS), (.11, "#6a3414 r0.1 a0.85"), (.13, "#6a3414 r0.1 a0.85"))):
        q += bottle(-.28 + i * .068, .914, -.14, h, m) + [b(.032, .035, .002, -.28 + i * .068, .945, -.114, PAPER)]
    q += [b(.3, .012, .17, -.16, .914, .06, BIRCH, r=.004)] + [lathe([[0, 0], [.012, 0], [.018, .035], [.016, .035], [.01, .004], [0, .004]], -.26 + (i % 5) * .05, .926, .02 + (i // 5) * .07, "#dcecf0 r0.05 a0.4", sides=10) for i in range(10)]
    # Peppermints, for staff
    q += [lathe([[0, 0], [.035, 0], [.062, .03], [.07, .055], [.066, .055], [.056, .03], [0, .01]], .24, .914, .08, COBALT_GLASS, sides=20)] + [sph(.024, .016, .024, .24 + .03 * math.cos(i * 2.4), .945 + (i % 3) * .008, .08 + .03 * math.sin(i * 2.4), "#f6f1e6 r0.5", sides=8) for i in range(9)]
    q += [b(.13, .09, .1, .22, .914, -.12, ENAMEL, r=.012), b(.05, .012, .003, .22, .955, -.069, OXBLOOD), b(.012, .05, .003, .22, .936, -.069, OXBLOOD)]
    q += [b(.3, .05, .3, -.15, .254, 0, LINEN, r=.02), b(.28, .05, .28, -.14, .304, .01, LINEN, r=.02), lathe([[0, 0], [.1, 0], [.14, .09], [.15, .1], [.136, .09], [.096, .008], [0, .008]], .18, .254, 0, ENAMEL, sides=24), cyl(.3, .006, .18, .345, 0, "none")]
    q = [k for k in q if not (k["material"] == "none" and k.get("shape"))]
    add("trolley", q, script="rolling", lods=True)


def book_cart():
    """Miss Moss's: the library comes round at night too."""
    colors = [OXBLOOD, "#17307f r0.7", "#8a6a2e r0.7", "#3a3a40 r0.7", "#a8452e r0.7", "#d9c79a r0.8", "#2a56a0 r0.7", "#5a4a3a r0.7"]
    q = [hit(.78, .95, .4, 0, .04, 0)] + [b(.03, .92, .4, x, .08, 0, BIRCH, r=.008) for x in (-.39, .39)]
    for y in (.16, .56):
        q += [b(.76, .02, .38, 0, y, 0, BIRCH), b(.76, .3, .014, 0, y, 0, BIRCH)]
        for side in (-1, 1):
            x, i = -.36, int(y * 100) + side
            while x < .3:
                w, h = .022 + (i * 7 % 5) * .006, .2 + (i * 11 % 6) * .014
                q += [b(w - .001, h, .135, x + w / 2, y + .02, side * .085, colors[(i * 5 + int(y * 7)) % 8]), b(w - .008, h - .01, .13, x + w / 2, y + .026, side * .08, PAPER), b(w, .012, .002, x + w / 2, y + .02 + h * .75, side * .1535, BRASS)]
                x += w + .001
                i += 1
    q += [b(.8, .02, .42, 0, .985, 0, BIRCH, r=.006)] + book(-.2, 1.005, 0, .15, .04, .21, OXBLOOD, 8) + book(-.2, 1.045, 0, .14, .03, .2, "#17307f r0.7", -5) + [b(.13, .09, .003, .16, 1.0, 0, ENAMEL, turn=[-12, 0, 0]), b(.1, .012, .001, .16, 1.05, .004, COBALT, turn=[-12, 0, 0])]
    for x in (-.34, .34):
        for z in (-.15, .15):
            q += castor(x, z, .035)
    add("book_cart", q, script="rolling")


def screen():
    q = [hit(1.56, 1.6, .12, 0, .1, 0)]
    for i, (x, yaw) in enumerate(((-.52, 9), (0, -9), (.52, 9))):
        t = math.radians(yaw)
        ends = [(x + s_ * .25 * math.cos(t), -s_ * .25 * math.sin(t)) for s_ in (-1, 1)]
        q += [tube([[ex, .07, ez], [ex, 1.72, ez]], .013, ENAMEL) for ex, ez in ends] + [tube([[ends[0][0], y, ends[0][1]], [ends[1][0], y, ends[1][1]]], .011, ENAMEL) for y in (.2, 1.7)]
        q += [b(.46, 1.36, .008, x, .28, 0, "#ebe4d0 r1", turn=[0, yaw, 0])] + [b(.03, 1.34, .012, x + dx * math.cos(t), .29, -dx * math.sin(t), "#e2dac2 r1", turn=[0, yaw, 0]) for dx in (-.17, -.085, 0, .085, .17)] + [b(.462, .05, .013, x, .3, 0, STRIPE, turn=[0, yaw, 0])]
        for ex, ez in ends:
            q += castor(ex, ez, .03)
    q += [b(.03, .03, .3, x, .07, 0, ENAMEL) for x in (-.76, .76)] + [c for x in (-.76, .76) for z in (-.15, .15) for c in castor(x, z, .03)]
    add("screen", q, script="rolling")


def light_box():
    q = [b(.5, .6, .07, 0, -.28 - .04, .035, ENAMEL, r=.012), b(.44, .02, .02, 0, .245, .08, STEEL, r=.005), b(.05, .03, .012, .17, -.3, .072, "#e6d9b8 r0.4", r=.004), b(.014, .02, .016, .17, -.293, .08, COBALT, r=.004), b(.2, .03, .003, -.08, -.3, .071, PAPER)]
    q += [b(.44, .015, .02, 0, -.26, .08, STEEL, r=.005)]
    add("light_box", q, script="lightbox")


def jigsaw_table():
    q = [hit(1.14, .72, .74, 0, 0, 0), b(1.14, .028, .74, 0, .706, 0, BIRCH, r=.012), b(1.0, .05, .6, 0, .656, 0, BIRCH)]
    q += [tube([[x, .68, z], [x * 1.06, .02, z * 1.08]], .02, BIRCH) for x in (-.48, .48) for z in (-.28, .28)] + [cyl(.04, .02, x * 1.06, 0, z * 1.08, RUBBER) for x in (-.48, .48) for z in (-.28, .28)]
    # Its box, with the lid leaning on it
    q += [b(.2, .05, .14, .0, .734, -.29, "#17307f r0.7"), b(.21, .025, .15, 0, .784, -.29, "#e6d9b8 r0.7"), b(.16, .002, .1, 0, .809, -.29, "#c89a50 r0.7"), b(.12, .003, .02, 0, .811, -.29, PAPER)]
    add("jigsaw", q, script="jigsaw")


def radiator():
    q = [hit(1.2, .66, .16, 0, .08, 0)]
    for i in range(14):
        x = -.52 + i * .08
        q += [tube([[x, .13, -.045], [x, .63, -.045], [x, .675, -.03], [x, .69, 0], [x, .675, .03], [x, .63, .045], [x, .13, .045]], .031, ENAMEL_WORN, sides=8)]
    q += [tube([[-.57, .14, z], [.57, .14, z]], .034, ENAMEL_WORN, sides=8) for z in (-.045, .045)] + [tube([[-.57, .6, 0], [.57, .6, 0]], .03, ENAMEL_WORN, sides=8)]
    q += [b(.05, .1, .13, x, 0, 0, ENAMEL_WORN) for x in (-.52, .52)] + [tube([[.55, .13, 0], [.62, .13, 0], [.62, .13, .06], [.62, .0, .1]], .016, ENAMEL_WORN)]
    add("radiator", q, script="radiator", lods=True)


def globes():
    q = []
    for x in GLOBES_X:
        for z in GLOBES_Z:
            q += globe(x + 14, H, z - 9, drop=.42, size=.36)
    add("globes", q, lods=True)


def rail_things():
    # A shelf by the sink: carafes upside down, and a card
    q = [b(.7, .02, .16, 0, 0, .08, ENAMEL, r=.006)] + [b(.02, .1, .12, x, -.1, .07, ENAMEL, r=.006) for x in (-.28, .28)]
    q += [lathe([[.028, 0], [.022, .015], [.024, .06], [.052, .115], [.054, .18], [.046, .198], [0, .2]], -.24 + i * .13, .02, .08, "#dcecf0 r0.05 a0.35", sides=18) for i in range(3)] + cup(.17, .08, .02) + cup(.27, .085, .02)
    add("shelf", q)


GLOBES_X, GLOBES_Z = (-16.4, -11.6), (5.2, 9.0, 12.8)
bed()
for who_ in OWN:
    stand(who_)
KINDS["hospital_ward_curtain"] = prop([], script="hospital/ward_curtain")
KINDS["hospital_ward_blind"] = prop([], script="hospital/ward_blind")
call(), table(), chairs(), linen(), sink(), trolley(), book_cart(), screen(), light_box(), jigsaw_table(), radiator(), globes(), rail_things()

def middle():
    """A runner down the room, and a round table with flowers on it."""
    q = [b(w, .003 + i * .002, d, 0, 0, 0, c) for i, (w, d, c) in enumerate(((2.5, 7.6, "#17307f r0.98"), (2.3, 7.4, "#c9b98c r0.98"), (2.22, 7.32, "#1b2c66 r0.98")))]
    q += [b(.03, .009, 6.9, x, 0, 0, "#c9b98c r0.98") for x in (-.95, .95)]
    add("runner", q)
    q = [cyl(.9, .72, 0, 0, 0, "none"), cyl(.9, .03, 0, .7, 0, BIRCH), cyl(.09, .66, 0, .04, 0, BIRCH), cyl(.5, .04, 0, 0, 0, BIRCH)]
    q += [lathe([[0, 0], [.05, 0], [.085, .05], [.09, .11], [.05, .19], [.065, .23], [.055, .23], [.042, .19], [0, .1]], 0, .73, 0, COBALT, sides=24)]
    for i in range(13):
        a, r = i * 2.4, .05 + .012 * (i % 5) + .03 * (i % 3)
        x, y, z = math.cos(a) * r, .17 + .035 * (i * 5 % 4), math.sin(a) * r
        q += [tube([[0, 0, 0], [x * .35, y * .6, z * .35], [x, y, z]], .003, "#3f6a3a r0.8", 0, .92, 0, sides=5), sph(.07, .05, .07, x, .92 + y - .02, z, ["#f3efe2 r0.8", "#2a56a0 r0.8", "#d8a838 r0.8", "#f3efe2 r0.8"][i % 4], sides=8)]
        q += [sph(.05, .015, .1, x * .7, .92 + y * .5, z * .7, "#3f6a3a r0.8", sides=6)] if i % 2 else []
    add("flowers", q, lods=True)


middle()

# Where it all stands. On which side of the bed its table is: 1 is the bed's own +X.
BEDS = {1: (3.72, -1), 2: (6.0, -1), 3: (8.8, -1), 4: (11.6, -1), 5: (14.28, 1), 6: (3.68, 1), 7: (8.18, -1), 8: (10.24, -1), 9: (12.3, -1), 10: (14.3, -1)}
WHO = list(OWN)
LAMP_Z = {1: 3.34, 5: 14.42}
OUT_FROM_WALL = 1.09
PROPS = [P("ward_table", "hospital_ward_table", -14, 9.0, 90)]  # First: the others ask it for things.
for n, (z, side) in BEDS.items():
    west = n <= 5
    yaw = 90 if west else -90
    x = WEST + OUT_FROM_WALL if west else EAST - OUT_FROM_WALL
    along = -side if west else side  # +X of a bed is north on the west wall, and south on the east
    # The table stands at the head, its front to the room
    PROPS += [P(f"ward_bed_{n}", "hospital_ward_bed", x, z, yaw, bed=n),
              P(f"ward_stand_{n}", "hospital_ward_stand_" + WHO[n - 1], WEST + .27 if west else EAST - .27, z + along * .73, yaw, bed=n),
              P(f"ward_call_{n}", "hospital_ward_call", WEST if west else EAST, LAMP_Z.get(n, z), yaw, y=1.62, bed=n)]
PROPS += [
    P("ward_runner", "hospital_ward_runner", -14, 8.0), P("ward_flowers", "hospital_ward_flowers", -14, 6.1), P("ward_magazine_vantage", "magazine_vantage", -14.27, 6.2, 20, .732), P("ward_magazine_supper", "magazine_slow_supper", -13.73, 5.98, 160, .732),
    P("ward_curtain_5", "hospital_ward_curtain", WEST + OUT_FROM_WALL, BEDS[5][0], 90, left=-.56, right=1.12, without="left"),
    P("ward_curtain_7", "hospital_ward_curtain", EAST - OUT_FROM_WALL, BEDS[7][0], -90, left=-1.02, right=.72),
    P("ward_curtain_10", "hospital_ward_curtain", EAST - OUT_FROM_WALL, BEDS[10][0], -90, left=-1.02, right=.5, without="right"),
    P("ward_chair_nurse", "hospital_ward_chair", -13.15, 9.0, -90),
    P("ward_chair_ivy", "hospital_ward_chair", -9.35, 11.5, 0),
    P("ward_chair_2", "hospital_ward_chair", -18.35, 7.1, 180), P("ward_chair_3", "hospital_ward_chair", -18.35, 9.95, 180), P("ward_chair_4", "hospital_ward_chair", -18.35, 12.8, 180),
    P("ward_chair_1", "hospital_ward_chair", -18.0, 4.82, 180),
    P("ward_jigsaw", "hospital_ward_jigsaw", -14.2, 13.3), P("ward_chair_j1", "hospital_ward_chair", -14.2, 14.08, 180), P("ward_chair_j2", "hospital_ward_chair", -13.2, 13.3, -90),
    P("ward_cupboard", "hospital_ward_cupboard", -11.05, NORTH + .24), P("ward_linen_list", "document", -12.05, NORTH + .012, 0, y=1.5, text="hospital_ward/linen", standing=True, fixed=True),
    P("ward_sink", "hospital_ward_sink", -16.85, NORTH + .25), P("ward_shelf", "hospital_ward_shelf", -16.85, NORTH, y=1.5),
    P("ward_light_box", "hospital_ward_light_box", -12.6, NORTH, y=1.55),
    P("ward_trolley", "hospital_ward_trolley", -12.1, 11.2, 25, title="the medicine trolley", mints=True), P("ward_screen", "hospital_ward_screen", -16.3, 11.0, 70, title="the screen", size=[1.56, 1.72, .3]),
    P("ward_book_cart", "hospital_ward_book_cart", -16.0, 6.6, -70, title="the library cart", size=[.8, 1.0, .42], books=True),
    P("ward_globes", "hospital_ward_globes", -14, 9),
    P("ward_log", "document", -14.28, 9.28, 90 + 14, y=.768, text="hospital_ward/log"),
    P("ward_speaker", "hospital_speaker", -14.0, NORTH, y=2.95), P("ward_clock", "hospital_clock", -14.2, SOUTH, 180, y=2.6),
    P("ward_sign_lobby", "hospital_sign", EAST, 6.2, -90, y=2.72, text="ADMISSIONS"), P("ward_sign_night", "hospital_sign", -14.0, NORTH, y=2.42, text="NIGHT STAFF"),
]
for i, z in enumerate((4.6, 7.4, 10.2, 13.0)):
    PROPS.append(P(f"ward_blind_w{i + 1}", "hospital_ward_blind", WEST, z, 90, smear=i == 2))
for i, x in enumerate((-18.4, -15.6, -12.8, -10.0)):
    PROPS.append(P(f"ward_blind_s{i + 1}", "hospital_ward_blind", x, SOUTH, 180))
PROPS += [P(f"ward_radiator_{i + 1}", "hospital_ward_radiator", WEST + .14, z, 90) for i, z in enumerate((7.72, 10.52))] + [P(f"ward_radiator_{i + 3}", "hospital_ward_radiator", x, SOUTH - .14, 180) for i, x in enumerate((-15.9, -12.4))]

LIGHTS = [Lt(f"ward_globe_{i + 1}", x, z, H - .75, (.4, .4), 1.35, 7.5, WARM, panel=False) for i, (x, z) in enumerate((x, z) for z in GLOBES_Z for x in GLOBES_X)]

S = "Generated/Props/"
VIEWS = [
    view("ward_long", -14, 3.7, 180, -8), view("ward_south", -11.2, 14.2, 30, -8), view("ward_table_top", -13.3, 9.0, 90, -58, y=1.75), view("ward_bed3", -17.2, 9.7, 60, -24),
    view("ward_bed5", -16.6, 13.4, 118, -16), view("ward_bed7", -10.9, 7.4, -110, -18), view("ward_bed9", -10.7, 11.4, -118, -16), view("ward_north", -14, 7.8, 0, -4),
    view("ward_stand_4", -18.75, 12.5, 60, -42, y=1.45), view("ward_window", -17.6, 10.2, 90, -2),
    {**view("ward_use_sheet", -13, 9, 90), "station": S + "WardTable/Station", "use": True}, {**view("ward_use_jigsaw", -14, 12, 180), "station": S + "WardJigsaw/Station", "use": True},
]
