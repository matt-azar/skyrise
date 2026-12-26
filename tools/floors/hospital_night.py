"""The night room, [-20,-3,-8,3]: the switchboard, the night kitchen, and where the staff sit and sleep."""
from hospital_kit import *

A = "hospital_night_"
SHADE = "#17307f r0.3"
BASKET = "#9a6c38 r0.85"
GREEN = "#3a5a2a r0.8"
MUG = "#ece9de r0.2"
WOOL = "#7a2a22 r0.95"
CARDIGAN = "#23408f r0.95"
APRON = "#d8cfb8 r0.9"


def ring_of(n, r, part):
    return [part(r * math.sin(math.tau * i / n), r * math.cos(math.tau * i / n), 360 * i / n) for i in range(n)]


def spun(pts, turn, rad, mat, x=0, y=0, z=0, sides=8):
    """A bar turned about the upright axis, in degrees."""
    s_, c_ = math.sin(math.radians(turn)), math.cos(math.radians(turn))
    return tube([[p[0] * c_ + p[2] * s_, p[1], p[2] * c_ - p[0] * s_] for p in pts], rad, mat, x, y, z, sides)


def circle(r, n=16):
    return [[r * math.cos(math.tau * i / n), 0, r * math.sin(math.tau * i / n)] for i in range(n + 1)]


def mug(x, y, z, inside="#2a150a r0.1"):
    return [lathe([[0, 0], [.03, 0], [.038, .03], [.04, .078], [.036, .078], [.034, .02], [0, .012]], x, y, z, MUG, 16),
            cyl(.071, .003, x, y + .06, z, inside), lathe([[.0385, 0], [.041, 0], [.041, .007], [.0385, .007]], x, y + .066, z, COBALT, 16)]


def book(w, h, d, x, y, z, mat, turn=0):
    return [b(w, h, d, x, y, z, mat, .003, [0, turn, 0]), b(w - .008, h - .008, d + .002, x + .004, y + .004, z, PAPER, None, [0, turn, 0])]


# The switchboard ------------------------------------------------------------------
switchboard = [
    s(1.5, .74, .34, 0, .02, -.25, BIRCH, .012), b(1.44, .05, .3, 0, 0, -.24, IRON), *[s(.05, .76, .62, x, .02, .11, BIRCH, .012) for x in (-.725, .725)],
    s(1.5, .036, .62, 0, .742, .12, BIRCH, .01), b(1.5, .02, .012, 0, .75, .432, BRASS, .004),
    s(1.46, .92, .3, 0, .778, -.27, BIRCH, .012), b(1.56, .045, .38, 0, 1.698, -.25, BIRCH, .014), b(1.34, .68, .012, 0, .94, -.122, "#2a211b r0.5", .004),
    *[b(1.34, .01, .016, 0, y, -.118, BRASS, .003) for y in (.945, 1.605)], *[b(.01, .67, .016, x, .945, -.118, BRASS, .003) for x in (-.665, .665)],
    # The strip the cords rise from
    b(1.3, .008, .2, 0, .777, .03, "#2a211b r0.5", .003), *[cyl(.026, .006, (i - 1.5) * .24, .7815, -.03 + w * .07, BRASS) for i in range(4) for w in range(2)],
    *[b(.012, .012, .5, x, .778, .16, BRASS, .003) for x in (-.66, .66)],
    # A long hooded lamp over the board
    *[tube([[0, 0, 0], [0, .09, 0], [0, .11, .05], [0, .1, .13]], .008, BRASS, x, 1.74, -.2) for x in (-.45, .45)], cyl(.11, 1.1, 0, 1.285, -.05, SHADE, turn=[0, 0, 90]),
    cyl(.05, 1.06, 0, 1.283, -.045, OPAL, turn=[0, 0, 90]),
    # Peg's things on top: a fern, the city directory, a mug, and knitting
    lathe([[0, 0], [.055, 0], [.08, .1], [.084, .1], [.084, .115], [.074, .115], [0, .1]], .62, 1.743, -.27, COBALT, 18),
    *made("fern", .62, 1.835, -.27),
    *book(.24, .07, .3, -.55, 1.743, -.26, "#8a2a20 r0.6", 5), *book(.22, .04, .28, -.55, 1.813, -.26, COBALT, -4), *made("yarn_red", -.52, 1.853, -.22, 120),
    *[cyl(.006, .26, -.5 + dx, 1.86, -.24, "#d8c090 r0.5", turn=[70, a, 0]) for dx, a in ((0, 20), (.02, -25))],
    # The operator's headset on its hook
    tube([[0, 0, 0], [0, .02, .03], [0, .0, .045]], .005, BRASS, .77, 1.45, -.12), tube([[0, -.02, .02], [0, .05, .0], [0, .085, .06], [0, .05, .12], [0, -.02, .1]], .005, "chrome", .785, 1.38, -.12),
    *[cyl(.06, .022, .785, 1.34, -.12 + z, "#23211f r0.3", turn=FLAT) for z in (.02, .1)],
]
operator_chair = [
    lathe([[0, 0], [.17, 0], [.205, .02], [.205, .045], [.18, .06], [0, .062]], 0, .5, 0, LEATHER, 28), hit(.4, .55, .4, 0, 0, 0), cyl(.05, .28, 0, .22, 0, "chrome"), cyl(.09, .04, 0, .47, 0, IRON), cyl(.08, .05, 0, .2, 0, IRON),
    *ring_of(4, .001, lambda x, z, a: spun([[0, .22, 0], [.14, .2, 0], [.23, .03, 0]], a + 45, .014, "chrome")), tube(circle(.16), .008, "chrome", 0, .2, 0),
    tube([[0, 0, -.12], [0, .03, -.21], [0, .36, -.235]], .012, "chrome", 0, .5, 0), b(.34, .2, .045, 0, .78, -.225, LEATHER, .02, [-6, 0, 0]),
    # A cardigan over the back
    *cloth("cardigan", 0, .985, -.228, scale=.98),
]

# The call board and the microphone ------------------------------------------------
call_board = [b(1.02, .56, .03, 0, -.28, .015, BIRCH, .01), *[b(1.0, .012, .012, 0, y, .032, BRASS, .003) for y in (-.268, .256)],
              *[lathe([[.036, 0], [.044, 0], [.042, .012], [.036, .014]], (i % 5 - 2) * .18, .0764 - (i // 5) * .1876 - .007, .038, BRASS, 20, turn=FLAT) for i in range(10)],
              *[sph(.066, .066, .04, (i % 5 - 2) * .18, .0764 - (i // 5) * .1876 - .033, .034, "#b8b2a0 r0.2", 16) for i in range(10)],
              b(.12, .07, .05, .42, .28, .025, IRON, .008), sph(.06, .06, .05, .42, .285, .05, BRASS, 14)]
paging = [
    s(.86, .04, .5, 0, .74, 0, BIRCH, .01), b(.8, .09, .44, 0, .65, 0, BIRCH, .006), *[s(.045, .74, .045, x, 0, z, BIRCH, .008) for x in (-.38, .38) for z in (-.2, .2)], b(.74, .025, .4, 0, .18, 0, BIRCH, .006),
    # Batteries and spare valves on the lower shelf
    *[b(.12, .17, .18, -.24 + i * .14, .205, 0, ["#5a1a14 r0.6", COBALT, "#5a1a14 r0.6"][i], .008) for i in range(3)], b(.2, .1, .24, .24, .205, 0, "#b08a58 r0.9", .005),
    # The amplifier
    s(.6, .34, .2, 0, .78, -.13, "#3a4048 r0.6 m0.2", .02), b(.56, .3, .008, 0, .8, -.028, "#4a525c r0.4 m0.3", .004), b(.15, .1, .006, -.17, 1.055 - .02, -.022, "#23211f r0.4", .004), b(.13, .08, .003, -.17, 1.105 - .06, -.0185, "#f4e2b0 r0.4 g0.35", .002),
    *[b(.0014, .01, .001, -.17 + dx, 1.105 + .012 - abs(dx) * .15, -.0165, IRON) for dx in (-.045, -.03, -.015, 0, .015, .03, .045)], cyl(.03, .016, 0, 1.162, -.026, "chrome", turn=FLAT),
    *[q for x in (.09, .17, .24) for q in (cyl(.044, .022, x, .969, -.015, "#23211f r0.3", turn=FLAT), b(.003, .017, .003, x, .985, -.003, CREAM))], *[b(.1, .006, .004, .165, 1.07 + i * .014, -.023, "#23211f r0.6") for i in range(5)],
    *[cyl(.045, .09, x, 1.12, -.14, "#ffb060 r0.1 g1.1 a0.8") for x in (.1, .2)], *[cyl(.05, .02, x, 1.115, -.14, IRON) for x in (.1, .2)], *[sph(.045, .04, .045, x, 1.19, -.14, "#dfe6ea r0.05 a0.5", 12) for x in (.1, .2)],
    # The microphone, and the card stand
    lathe([[0, 0], [.075, 0], [.078, .012], [.05, .025], [.014, .035], [.012, .2], [0, .2]], .2, .78, .1, "chrome", 24), b(.075, .11, .05, .2, .975, .1, "chrome", .022), *[b(.058, .005, .053, .2, .99 + i * .013, .1, "#5a5e62 r0.5 m0.5", .002) for i in range(6)], b(.011, .11, .056, .2, .976, .1, "chrome", .005), b(.05, .02, .03, .2, .784, .165, IRON, .006),
    b(.24, .012, .09, -.17, .78, .09, BRASS, .004), b(.22, .11, .004, -.17, .862, .062, "#a88850 r0.4 m0.5", None, [-18, 10, 0]),
    tube([[.1, .3, -.2], [.14, .1, -.24], [.1, .0, -.24]], .008, IRON, 0, .6, 0),
]

# Miss Greer's desk ----------------------------------------------------------------
D = .79
desk = [
    s(1.5, .035, .74, 0, .752, 0, BIRCH, .01), b(1.36, .004, .56, 0, .7855, .02, OXBLOOD, .002), *[b(1.36, .0045, .006, 0, .7857, .02 + z, BRASS) for z in (-.265, .265)], *[b(.006, .0045, .53, x, .7857, .02, BRASS) for x in (-.665, .665)],
    # A pedestal of drawers on the right, legs on the left
    s(.42, .64, .66, .5, .11, -.01, BIRCH, .01), b(.38, .11, .6, .5, 0, -.01, IRON), *[b(.39, h, .018, .5, y, .33, BIRCH, .006) for y, h in ((.125, .27), (.41, .16), (.585, .155))], *[b(.11, .012, .02, .5, y, .348, "chrome", .005) for y in (.33, .5, .67)], *[b(.07, .025, .003, .5, y, .341, PAPER) for y in (.285, .455, .625)],
    *[s(.05, .752, .05, -.7, 0, z, BIRCH, .008) for z in (-.32, .32)], b(.14, .15, .02, -.62, .6, .335, BIRCH, .004), b(1.2, .4, .02, -.1, .35, -.34, BIRCH, .004), b(.05, .14, .6, -.565, .605, 0, BIRCH, .004), b(.05, .14, .6, -.075, .605, 0, BIRCH, .004), b(.35, .14, .02, .12, .605, .335, BIRCH, .004),
    # Trays, blotter, pencils that all point the same way, a bell, an ink stand
    *[q for i in range(2) for q in (b(.27, .008, .34, -.56, D + i * .075, -.15, "chrome", .003), b(.22, .02 + .01 * i, .29, -.56, D + .008 + i * .075, -.15, PAPER, None, [0, i * 3 - 1, 0]))], *[cyl(.006, .15, -.69 + (i % 2) * .26, D, -.31 + (i // 2) * .32, "chrome") for i in range(4)],
    *[b(.012, .007, .17, .335 + i * .016, D, .2, ["#c8a030 r0.5", COBALT, "#8a2018 r0.5"][i % 3], .003) for i in range(6)], *[lathe([[0, 0], [.0055, 0], [0, .014]], .335 + i * .016, D - .004, .108, "#e0c090 r0.7", 8, turn=[-90, 0, 0]) for i in range(6)],
    b(.2, .02, .1, .02, D, -.25, OXBLOOD, .006), *[lathe([[0, 0], [.024, 0], [.026, .03], [.012, .036], [.012, .046], [0, .046]], x, D + .02, -.25, "#17307f r0.08 a0.85", 14) for x in (-.03, .07)],
    # The open incident book, under the page that can be read
    b(.44, .012, .3, 0, D - .0005, .06, COBALT, .004), b(.21, .008, .285, -.106, D + .004, .06, PAPER, .003), b(.208, -.0 + .006, .284, .11, D - .008, .06, PAPER, .002), *[b(.15, .0006, .002, -.11, D + .0122, -.05 + i * .017, "#4a5a90 r0.8") for i in range(14)], b(.008, .002, .34, -.004, D + .0118, .08, "#8a2018 r0.7"),
    *mug(.62, D, .05), b(.1, .003, .1, .62, D - .002, .05, COBALT, .001), *book(.17, .035, .24, .58, D, -.22, "#3a4a3a r0.7", 8), *book(.16, .03, .22, .58, D + .035, -.22, OXBLOOD, -5),
]
desk_lamp = [lathe([[0, 0], [.085, 0], [.09, .012], [.03, .026], [.012, .04], [.011, .34], [0, .34]], 0, 0, 0, BRASS, 24), tube([[0, 0, 0], [0, .05, .01], [0, .07, .05], [0, .06, .1]], .008, BRASS, 0, .33, 0), lathe([[.028, .1], [.05, .095], [.13, .015], [.135, 0], [.128, 0], [.046, .088], [.024, .092]], 0, .33, .1, SHADE, 28)]
staff_chair = [
    b(.46, .05, .44, 0, .43, 0, LEATHER, .022), hit(.44, .46, .44, 0, 0, 0), b(.46, .03, .45, 0, .405, 0, BIRCH, .01), *[tube([[x * .19, .41, z * .18], [x * .21, 0, z * .21]], .016, BIRCH) for x in (-1, 1) for z in (-1, 1)],
    *[tube([[x * .19, .42, -.19], [x * .195, .7, -.215], [x * .18, .92, -.26]], .015, BIRCH) for x in (-1, 1)], b(.4, .11, .022, 0, .8, -.245, BIRCH, .009, [-10, 0, 0]), b(.38, .05, .018, 0, .64, -.213, BIRCH, .007, [-7, 0, 0]), *[b(.02, .02, .36, x, .2, 0, BIRCH, .006) for x in (-.2, .2)],
]

# Lockers --------------------------------------------------------------------------
CW, CH = .43, .9
def cell(i): return ((i % 4 - 1.5) * CW, .08 + (1 - i // 4) * CH)
LOCK = "#d8d0b8 r0.4"
def coat(x, y, name):
    """A coat on a hook under the roof of a locker, turned a little to fit."""
    return cloth("coat_small_" + name, x, y + .83, -.07, 14, .68)
def contents(i):
    x, y = cell(i); f = y + .012
    return [
        # Cass: a pillow, a rolled blanket, a lunch pail
        [*cloth("pillow", x, f, .01, scale=.72), *cloth("pillow", x, f + .085, .02, 6, .68), cyl(.12, .32, x, f + .23, .05, "#8a8f98 r0.95", turn=[0, 0, 90]), *[cyl(.122, .02, x + dx, f + .38, .05, COBALT, turn=[0, 0, 90]) for dx in (-.1, .1)], *coat(x, y, "white")],
        # Peg: wool, a jar of peppermints, a small mirror
        [*made("yarn_red", x - .1, f, .05, 200, 1.05), *made("yarn_gold", x + .01, f, -.02, 60, .95), lathe([[0, 0], [.045, 0], [.05, .01], [.05, .09], [.04, .1], [0, .1]], x + .11, f, .07, "#dfe9ee r0.05 a0.35", 16), *[sph(.022, .014, .022, x + .11 + .02 * math.cos(k * 2.4), f + .008 + .009 * k, .07 + .02 * math.sin(k * 2.4), "#f4f0e8 r0.4" if k % 2 else "#b02a20 r0.4", 8) for k in range(8)], cyl(.075, .015, x + .11, f + .1, .07, COBALT), *coat(x, y, "red")],
        # Pike: camera on a tripod head, film boxes
        [b(.13, .08, .06, x, f + .14, .05, "#23211f r0.5", .01), cyl(.055, .05, x, f + .152, .1, "chrome", turn=FLAT), cyl(.045, .052, x, f + .158, .102, "#0c1440 r0.05", turn=FLAT), b(.035, .02, .03, x, f + .22, .05, "chrome", .004), cyl(.11, .006, x + .1, f + .19, .04, "chrome", turn=FLAT), *[tube([[x, f + .14, .05], [x + dx, f, dz]], .007, BIRCH) for dx, dz in ((-.1, .1), (.1, .1), (0, -.08))], *[b(.09, .03, .06, x - .13, f + k * .031, -.1, ["#c89030 r0.6", "#8a2018 r0.6"][k % 2], .003) for k in range(4)], *coat(x, y, "brown")],
        # Lindqvist: everything labeled
        [b(.13, .15, .13, x - .08, f, .02, "#23211f r0.4", .02), b(.11, .05, .04, x - .08, f + .15, .04, IRON, .008), *[b(.09, .035, .06, x + .1, f + k * .037, .02, CREAM, .003) for k in range(5)], *[b(.05, .016, .002, x + .1, f + .01 + k * .037, .051, PAPER) for k in range(5)], b(.07, .03, .002, x - .08, f + .06, .086, PAPER), b(.08, .034, .002, x + .03, y + .52, -.033, PAPER), b(.06, .026, .002, x + .1, y + .82, -.2, PAPER), *coat(x, y, "slate")],
        # Bell: a mouse, a jar of eyes, half a bear
        [lathe([[0, 0], [.045, 0], [.05, .01], [.05, .08], [.04, .09], [0, .09]], x + .11, f, .06, "#dfe9ee r0.05 a0.35", 16), *[cyl(.018, .005, x + .11 + .026 * math.cos(k * 2.1), f + .006 + .006 * k, .06 + .026 * math.sin(k * 2.1), ["#23211f r0.2", "#8a5a18 r0.2", "#2a6a3a r0.2", COBALT][k % 4]) for k in range(11)], sph(.05, .035, .08, x - .01, f, .09, "#8a8a90 r0.9", 12), *[sph(.022, .022, .006, x - .01 + d, f + .026, .112, "#b89a98 r0.9", 8) for d in (-.014, .014)], tube([[0, .01, 0], [.02, .008, -.05], [-.01, .006, -.09]], .0025, "#b89a98 r0.8", x - .01, f, .05), b(.014, .012, .004, x - .01, f + .032, .08, BRASS, .002),
         sph(.12, .14, .1, x - .11, f, -.05, "#a8743c r0.95", 14), sph(.1, .095, .09, x - .11, f + .125, -.045, "#a8743c r0.95", 14), sph(.045, .035, .035, x - .11, f + .145, -.0, "#d8b080 r0.95", 10), sph(.035, .035, .02, x - .15, f + .2, -.045, "#a8743c r0.95", 8), cyl(.014, .004, x - .13, f + .178, -.002, "#2a6a3a r0.2", turn=FLAT), cyl(.014, .004, x - .09, f + .178, -.002, "#8a5a18 r0.2", turn=FLAT), *coat(x, y, "khaki")],
        # Vale: three jars
        [*[q for k, (dx, m) in enumerate(((-.12, "#c8b060 r0.5"), (0, "#8a96a8 r0.5"), (.12, "#e89aa8 r0.5"))) for q in (lathe([[0, 0], [.042, 0], [.046, .01], [.046, .1], [.038, .11], [0, .11]], x + dx, f, .05, "#dfe9ee r0.05 a0.35", 16), sph(.06 + .01 * k, .045, .06, x + dx, f + .01, .05, m, 12), cyl(.07, .016, x + dx, f + .11, .05, COBALT), b(.045, .022, .002, x + dx, f + .05, .0975, PAPER))], *coat(x, y, "white")],
        # Amsel: a photograph, folded gloves, nothing out of place
        [b(.12, .16, .012, x, f, .05, BRASS, .003, [-9, 0, 0]), b(.1, .14, .004, x, f + .01, .0565, "#c8b898 r0.7", None, [-9, 0, 0]), sph(.045, .055, .004, x, f + .06, .06, "#6a5644 r0.8", 12), b(.08, .025, .003, x, f + .03, .061, "#54443a r0.8", None, [-9, 0, 0]), b(.09, .02, .12, x + .13, f, .04, OXBLOOD, .008), b(.085, .018, .115, x + .13, f + .02, .04, OXBLOOD, .008), *coat(x, y, "ink")],
        # Farrow: glasses, and more glasses
        [*[q for k in range(7) for q in (*[tube([[.019 * math.cos(t) + sx * .023, .019 * math.sin(t), 0] for t in [math.tau * j / 10 for j in range(11)]], .0018, [BRASS, "#23211f r0.3", "chrome", "#6a3a1a r0.3"][k % 4], x - .12 + (k % 3) * .12, f + .022 + (k // 3) * .075, .1 - (k // 3) * .05, 5) for sx in (-1, 1)], b(.01, .002, .002, x - .12 + (k % 3) * .12, f + .024 + (k // 3) * .075, .1 - (k // 3) * .05, BRASS))], *[b(.36, .07 + r * .075, .045, x, f - .01, .045 - r * .05, "#8a6a4a r0.8", .004) for r in range(2)], *coat(x, y, "khaki")],
    ][i]
lockers = [
    s(1.74, .08, .44, 0, 0, 0, IRON, .006), hit(1.74, 1.88, .02, 0, 0, -.22), b(1.74, 1.82, .012, 0, .08, -.222, LOCK), *[s(.014, 1.82, .45, (i - 2) * CW, .08, 0, LOCK) for i in range(5)], *[s(1.734, .014, .45, 0, .08 + i * CH, 0, LOCK) for i in range(3)], b(1.78, .03, .5, 0, 1.888, .01, LOCK, .008),
    *[b(1.74, .02, .012, 0, .078 + i * CH, .226, LOCK, .003) for i in range(3)], *[q for i in range(8) for q in contents(i)],
    # A hat box, a violin case, and a globe nobody has claimed
    cyl(.32, .18, -.62, 1.918, -.02, COBALT), cyl(.33, .03, -.62, 2.09, -.02, CREAM), b(.7, .1, .22, .02, 1.918, -.04, "#3a2a20 r0.6", .045), sph(.24, .24, .24, .66, 1.96, 0, "#3a5a8a r0.4", 20), lathe([[0, 0], [.08, 0], [.02, .03], [.012, .05], [0, .05]], .66, 1.918, 0, BRASS), tube([[.125 * math.sin(t), .125 * math.cos(t), 0] for t in [math.pi * i / 12 for i in range(13)]], .005, BRASS, .66, 2.08, 0),
]
LOCKER_DOORS = [[f"locker", cell(i)[0], cell(i)[1] + CH / 2 + .006, .236, CW - .02, CH - .024, "left"] for i in range(8)]

# The master clock -----------------------------------------------------------------
master_clock = [
    s(.62, .5, .3, 0, 0, 0, BIRCH, .01), b(.66, .09, .34, 0, 0, .005, BIRCH, .012), b(.48, .32, .012, 0, .12, .151, BIRCH, .006), b(.4, .24, .012, 0, .16, .156, COBALT, .004), b(.2, .035, .004, 0, .265, .163, BRASS, .002),
    s(.62, 1.56, .02, 0, .5, -.14, BIRCH), *[s(.03, 1.56, .3, x, .5, 0, BIRCH, .006) for x in (-.295, .295)], s(.62, .1, .3, 0, 2.04, 0, BIRCH, .01), b(.7, .05, .36, 0, 2.14, .01, BIRCH, .014), b(.56, .04, .3, 0, 2.19, 0, BIRCH, .014),
    b(.56, 1.5, .008, 0, .52, -.126, "#e8dfc4 r0.7"), lathe([[.185, 0], [.215, 0], [.21, .022], [.195, .028], [.185, .02]], 0, 1.669, .016, BRASS, 48, turn=FLAT), cyl(.38, .012, 0, 1.674, .027, "#f4f0e2 r0.4", turn=FLAT), b(.09, .4, .1, 0, 1.48, -.07, IRON, .004),
    b(.5, .014, .05, 0, 1.425, -.09, BRASS, .003), cyl(.075, .01, 0, 1.425, -.03, BRASS, turn=FLAT), *ring_of(14, .04, lambda x, z, a: b(.008, .012, .008, x, 1.424 + z, -.028, BRASS, None, [0, 0, -a])), cyl(.05, .012, .06, 1.49, -.035, BRASS, turn=FLAT), cyl(.03, .014, -.05, 1.5, -.035, BRASS, turn=FLAT),
    # The contacts that work the other clocks, and their wires
    b(.12, .16, .02, -.18, 1.33, -.11, "#23211f r0.5", .004), *[cyl(.014, .02, -.215 + i * .035, 1.352, -.095, BRASS, turn=FLAT) for i in range(3)], *[tube([[-.215 + i * .035, 1.35, -.095], [-.23 + i * .02, 1.0, -.11], [-.24 + i * .012, .53, -.11]], .003, [COBALT, "#8a2018 r0.5", "#c8a030 r0.5"][i]) for i in range(3)],
    b(.3, .03, .004, 0, .56, -.12, BRASS, .002), *[b(.0015, .018, .002, -.12 + i * .02, .58, -.119, IRON) for i in range(13)], hit(.56, .02, .28, 0, .5, 0),
]

# The night kitchen ----------------------------------------------------------------
TOP = .9
stove_ring = lambda x, z, r=.17: [cyl(r, .012, x, TOP + .045, z, IRON), *[lathe([[k, 0], [k + .008, 0], [k + .008, .004], [k, .004]], x, TOP + .056, z, "#3a1408 r0.5 g0.25", 20) for k in (r * .18, r * .32)]]
counter = [
    # Carcase, open at the front behind the doors
    s(2.66, .1, .52, 0, 0, -.02, IRON), s(2.66, .015, .58, 0, .1, 0, ENAMEL), s(2.66, .8, .015, 0, .1, -.29, ENAMEL), *[s(.02, .78, .58, x, .1, 0, ENAMEL) for x in (-1.32, -.66, 0, .66, 1.32)], *[b(1.3, .012, .5, sx * .66, .48, -.03, ENAMEL) for sx in (-1, 1)],
    # The top, in pieces round the sink
    s(2.0, .035, .62, .35, TOP - .035, .0, ENAMEL, .01), s(.14, .035, .62, -1.27, TOP - .035, 0, ENAMEL, .01), b(.6, .035, .12, -.93, TOP - .035, .25, ENAMEL, .008), b(.6, .035, .13, -.93, TOP - .035, -.245, ENAMEL, .008), b(2.7, .012, .008, 0, TOP - .024, .312, COBALT, .003), hit(.6, .1, .6, -.93, .72, 0),
    b(.56, .012, .38, -.93, .74, .01, "#e4e0d4 r0.15"), *[b(.012, .15, .38, -.93 + sx * .275, .74, .01, "#e4e0d4 r0.15") for sx in (-1, 1)], *[b(.56, .15, .012, -.93, .74, z, "#e4e0d4 r0.15") for z in (-.18, .195)], cyl(.045, .004, -.93, .752, .01, "chrome"),
    # A splashback of tile and one long shelf
    b(2.66, .46, .015, 0, TOP, -.298, TILE), b(2.66, .02, .024, 0, TOP + .46, -.296, COBALT, .004), b(2.5, .028, .22, 0, 1.43, -.19, BIRCH, .008), *[b(.022, .16, .18, x, 1.27, -.21, BIRCH, .008) for x in (-1.1, 0, 1.1)],
    # Plates in a rack, tins, and the two jars that are stirred up
    *[cyl(.24, .008, -1.0 + i * .035, 1.458, -.19, MUG, turn=[0, 0, 82]) for i in range(6)], *[tube([[0, 0, -.08], [0, .06, -.08], [0, .06, .08], [0, 0, .08]], .004, "chrome", x, 1.458, -.19) for x in (-1.06, -.74)],
    *[q for i, m in enumerate((COBALT, CREAM, OXBLOOD)) for q in (b(.13 - i * .012, .2 - i * .028, .13, -.52 + i * .15, 1.458, -.19, m, .012), b(.134 - i * .012, .02, .134, -.52 + i * .15, 1.652 - i * .028, -.19, "chrome", .006), b(.07, .05, .002, -.52 + i * .15, 1.52, -.124, PAPER))],
    lathe([[0, 0], [.058, 0], [.064, .01], [.064, .11], [.048, .135], [.048, .15], [0, .15]], .28, 1.458, -.18, "#3a180a r0.1", 20), cyl(.1, .022, .28, 1.608, -.18, "#23211f r0.3"), b(.085, .06, .002, .28, 1.49, -.115, PAPER), b(.07, .01, .001, .28, 1.52, -.1135, OXBLOOD),
    lathe([[0, 0], [.05, 0], [.066, .02], [.068, .08], [.05, .115], [.05, .13], [0, .13]], .58, 1.458, -.18, "#d89a20 r0.08 a0.92", 20), cyl(.106, .02, .58, 1.588, -.18, COBALT), *[q for i in range(3) for q in made("lemon", .7 + .05 * i, 1.478, -.18 + .045 * (i % 2), 50 + 70 * i, .72, kit="pier_food_things")],
    *[cyl(.09, .13 - .02 * i, .9 + .1 * i, 1.458, -.19, [CREAM, COBALT, CREAM][i]) for i in range(3)],
    # The hot plate
    b(.98, .045, .54, .79, TOP, -.01, ENAMEL, .012), b(.94, .03, .012, .79, TOP + .006, .262, COBALT, .004), *[q for i in range(4) for q in (cyl(.036, .02, .46 + i * .22, TOP + .008, .276, "#23211f r0.3", turn=FLAT),)], *stove_ring(.45, -.1), *stove_ring(.82, -.06, .22), *stove_ring(1.13, .1, .15), *stove_ring(.46, .15, .13),
    # The percolator
    lathe([[0, 0], [.085, 0], [.09, .01], [.078, .2], [.08, .206], [.074, .23], [.05, .25], [.024, .258], [.024, .27], [0, .27]], .45, .957, -.1, "#c8ccce r0.2 m0.9", 28), tube([[.07, .06, 0], [.12, .12, 0], [.128, .2, 0], [.14, .215, 0]], .011, "#c8ccce r0.2 m0.9", .45, .957, -.1), tube([[-.078, .19, 0], [-.13, .2, 0], [-.14, .16, 0], [-.13, .08, 0], [-.085, .06, 0]], .01, "#23211f r0.4", .45, .957, -.1), lathe([[.08, 0], [.083, 0], [.0825, .012], [.0795, .012]], .45, .975, -.1, COBALT, 28),
    # The soup pot, whose lid is made by the script
    lathe([[0, 0], [.118, 0], [.128, .012], [.128, .2], [.133, .205], [.133, .212], [.12, .212], [.12, .16], [0, .158]], .82, .957, -.06, ENAMEL, 28), lathe([[.1285, 0], [.134, 0], [.134, .01], [.1285, .01]], .82, 1.158, -.06, COBALT, 28), *[tube([[0, 0, -.035], [sx * .03, .004, -.035], [sx * .03, .004, .035], [0, 0, .035]], .006, COBALT, .82 + sx * .125, 1.09, -.06) for sx in (-1, 1)],
    # The milk pan and the egg pan
    lathe([[0, 0], [.07, 0], [.076, .01], [.078, .085], [.083, .09], [.072, .09], [.07, .06], [0, .058]], 1.13, .957, .1, ENAMEL, 24), cyl(.142, .002, 1.13, 1.016, .1, "#f4eede r0.15"), tube([[.076, .07, 0], [.12, .076, .03], [.2, .08, .07]], .007, "#23211f r0.4", 1.13, .957, .1),
    lathe([[0, 0], [.055, 0], [.06, .008], [.061, .06], [.065, .064], [.055, .064], [.054, .045], [0, .043]], .46, .957, .15, ENAMEL, 24), cyl(.108, .002, .46, 1.001, .15, "#c8d8dc r0.05 a0.7"), tube([[-.06, .05, 0], [-.1, .055, .03], [-.17, .058, .06]], .006, "#23211f r0.4", .46, .957, .15),
    # The toaster, whose slices and lever are made by the script
    b(.26, .15, .13, -.08, TOP + .012, 0, "#c8ccce r0.15 m0.95", .045), b(.27, .014, .14, -.08, TOP, 0, "#23211f r0.4", .005), b(.15, .003, .1, -.08, TOP + .1605, 0, "#23211f r0.6"), *[b(.0125, .085, .006, .0585, TOP + .055, 0, "#23211f r0.6")], *[b(.1, .004, .002, -.08, TOP + .06 + i * .012, .0655, COBALT) for i in range(3)], tube([[-.21, .03, -.02], [-.26, .01, -.1], [-.2, .008, -.24], [-.2, .15, -.285]], .005, IRON, 0, TOP, 0),
    # A tree of clean cups
    cyl(.15, .014, -.42, TOP, 0, BIRCH), cyl(.018, .33, -.42, TOP, 0, BIRCH), sph(.028, .028, .028, -.42, TOP + .325, 0, COBALT, 12),
    *[q for i in range(6) for a in [math.radians(i * 60 + (30 if i % 2 else 0))] for h in [.1 + .13 * (i % 2)] for q in (
        tube([[0, 0, 0], [.055 * math.sin(a), .03, .055 * math.cos(a)]], .004, BIRCH, -.42, TOP + h + .06, 0, 5),
        lathe([[0, 0], [.028, 0], [.036, .03], [.038, .07], [.034, .07], [.032, .02], [0, .01]], -.42 + .082 * math.sin(a), TOP + h, .082 * math.cos(a), MUG, 14, turn=[14 * math.cos(a), 0, -14 * math.sin(a)]))],
    # Bread, a breadboard and a tea towel
    b(.26, .018, .18, -.44, TOP, .19, BIRCH, .006), *[q for part in ("Loaf", "Slices") for q in made(part, -.48 + (.1 if part == "Slices" else 0), TOP + .018, .19, 0, .82, kit="food_cut_loaf")],
    b(.22, .3, .012, -1.0, .6, .325, LINEN, .005), *[b(.222, .014, .0125, -1.0, .64 + i * .03, .325, COBALT) for i in range(2)],
    # Behind the doors: pans, flour, tins
    *[q for q in (lathe([[0, 0], [.1, 0], [.12, .02], [.12, .13], [.112, .13], [.11, .02], [0, .012]], -1.0, .115, 0, ENAMEL, 20), b(.2, .26, .12, -.42, .492, -.05, "#e4d8b8 r0.95", .03), b(.12, .08, .002, -.42, .58, .011, COBALT), cyl(.13, .15, -.2, .492, -.05, COBALT),
      *[cyl(.075, .11, .12 + (i % 4) * .1, .492 + .112 * (i // 4), -.08, [OXBLOOD, CREAM, COBALT, "#c89030 r0.5"][i % 4]) for i in range(7)], *made("basket", .95, .115, -.04, scale=.82), *[q for i in range(4) for q in made("onion", .87 + .055 * i, .2, -.07 + .06 * (i % 2), i * 90, .08 / extent("onion", "rome_food")[0], kit="rome_food")], *[cyl(.2 - .02 * i, .02, .3, .115 + .022 * i, 0, MUG) for i in range(4)],
      *[cyl(.06, .2, .8 + i * .11, .492, -.06, ["#17307f r0.1 a0.8", "#e8e4d8 r0.2", "#17307f r0.1 a0.8", "#6a2a10 r0.1"][i]) for i in range(4)])],
]
KITCHEN_DOORS = [["cupboard", -.985, .5, .3, .63, .75, "left"], ["cupboard", -.33, .5, .3, .63, .75, "right"], ["cupboard", .33, .5, .3, .63, .75, "left"], ["cupboard", .985, .5, .3, .63, .75, "right"]]
icebox = [
    s(.7, .1, .54, 0, 0, -.01, IRON), *[s(.05, 1.5, .56, x, .1, -.01, ENAMEL, .01) for x in (-.325, .325)], s(.7, 1.5, .04, 0, .1, -.28, ENAMEL), *[s(.7, h, .56, 0, y, -.01, ENAMEL, .01) for y, h in ((.1, .05), (1.13, .04), (1.56, .04))], *[b(.6, .012, .48, 0, y, -.02, "chrome") for y in (.48, .82)],
    b(.6, 1.0, .006, 0, .14, -.255, "#f4f2ea r0.3"), b(.74, .04, .62, 0, 1.6, 0, ENAMEL, .016), lathe([[0, 0], [.17, 0], [.17, .1], [.15, .12], [0, .12]], 0, 1.64, -.04, ENAMEL, 28), *[b(.005, .08, .012, .172 * math.sin(a), 1.65, -.04 + .172 * math.cos(a), IRON, None, [0, math.degrees(a), 0]) for a in [math.tau * i / 22 for i in range(22)]],
    # On its shelves
    *[q for i in range(3) for q in (lathe([[0, 0], [.036, 0], [.038, .01], [.038, .12], [.018, .17], [.018, .19], [0, .19]], -.22 + i * .09, .832, -.12, "#f2eee2 r0.12", 14), cyl(.042, .012, -.22 + i * .09, 1.02, -.12, COBALT))], b(.13, .05, .08, .14, .832, -.12, "#e8d070 r0.6", .008), b(.17, .008, .11, .14, .824, -.12, MUG, .003),
    lathe([[0, 0], [.05, 0], [.055, .01], [.055, .12], [.045, .13], [0, .13]], .2, .492, -.1, "#dfe9ee r0.05 a0.4", 18), sph(.085, .07, .085, .2, .5, -.1, "#c8b060 r0.5", 14), cyl(.09, .016, .2, .622, -.1, COBALT), b(.07, .03, .002, .2, .54, -.044, PAPER),
    *[q for i in range(6) for q in made(["apple_red", "apple_gold", "onion"][i % 3], -.2 + i * .068, .152, -.05 + .06 * (i % 2), i * 80, .07 / extent("apple_red", "rome_food")[0], kit="rome_food")], b(.3, .03, .2, 0, .14, -.04, MUG, .01), b(.42, .2, .3, 0, 1.18, -.08, "#dcecf4 r0.08 a0.7", .02),
]
ICEBOX_DOORS = [["icebox", 0, .635, .29, .66, .97, "left"], ["ice chest", 0, 1.365, .29, .66, .38, "left"]]
tray_cart = [
    s(.86, .022, .44, 0, .84, 0, "chrome", .008), b(.82, .018, .4, 0, .3, 0, "chrome", .006), hit(.84, .8, .4, 0, .06, 0), *[tube([[x, .08, z], [x, .84, z]], .011, "chrome") for x in (-.4, .4) for z in (-.19, .19)], *[q for x in (-.4, .4) for z in (-.19, .19) for q in (cyl(.08, .025, x, .0, z, RUBBER, turn=[0, 0, 90]) | {"at": [x, .0275, z]}, b(.02, .05, .04, x, .055, z, IRON, .005))],
    tube([[.4, .7, -.19], [.47, .82, -.19], [.47, .82, .19], [.4, .7, .19]], .01, "chrome"), *[b(.86, .03, .008, 0, .86, z, "chrome", .003) for z in (-.216,)],
    # The card stand
    *[tube([[x, .86, -.2], [x, 1.42, -.2]], .008, BRASS) for x in (-.17, .17)], b(.42, .02, .03, 0, 1.18, -.19, BRASS, .005), *[tube([[x, 1.42, -.2], [x, 1.44, -.185], [x, 1.42, -.17]], .005, BRASS) for x in (-.1, .1)], *[b(.4, .22, .002, 0, 1.2, -.187 + .003 * i, PAPER, None, [-6, 0, .5 * i]) for i in range(3)],
    # More trays and folded napkins underneath
    *[b(.5, .012, .32, -.12, .318 + i * .014, 0, STEEL, .005) for i in range(5)], *folds(["fold_towel"] * 3, .27, .318, 0, .2),
]
table = [
    s(1.4, .035, .78, 0, .72, 0, ENAMEL, .014), b(1.41, .014, .79, 0, .73, 0, COBALT, .006), b(1.26, .08, .64, 0, .64, 0, BIRCH, .006), *[s(.055, .72, .055, x, 0, z, BIRCH, .012) for x in (-.6, .6) for z in (-.3, .3)],
    # A bowl of apples, sugar, and a vase with one flower
    lathe([[0, 0], [.06, 0], [.12, .045], [.13, .07], [.122, .07], [.06, .012], [0, .01]], -.05, .755, -.1, COBALT, 28), *[q for i in range(6) for q in made(["apple_red", "apple_red", "apple_gold"][i % 3], -.05 + .062 * math.sin(i * 1.3) * (i < 5), .765 + .055 * (i == 5), -.1 + .062 * math.cos(i * 1.3) * (i < 5), i * 70, .075 / extent("apple_red", "rome_food")[0], (8 * (i % 3) - 8, 9 * (i % 2)), kit="rome_food")],
    lathe([[0, 0], [.035, 0], [.045, .02], [.04, .06], [.032, .066], [0, .068]], .24, .755, -.16, MUG, 20), sph(.014, .014, .014, .24, .82, -.16, COBALT, 8), lathe([[0, 0], [.028, 0], [.036, .03], [.014, .09], [.018, .12], [.013, .12], [0, .1]], .12, .755, -.22, "#17307f r0.08 a0.8", 18), tube([[0, .09, 0], [.01, .2, .005], [.025, .27, 0]], .0025, GREEN, .12, .755, -.22), *[sph(.034, .018, .034, .145 + .018 * math.sin(a), 1.02 + .003 * i, -.22 + .018 * math.cos(a), "#f2ead8 r0.8", 8) for i, a in enumerate(math.tau * q / 6 for q in range(6))], sph(.018, .018, .018, .145, 1.028, -.22, "#d8a030 r0.8", 8),
]

# Where they sit -------------------------------------------------------------------
armchair = [
    b(.62, .2, .66, 0, .14, .04, LEATHER, .04), b(.54, .13, .56, 0, .32, .1, LEATHER, .055), hit(.86, .42, .74, 0, 0, 0), b(.62, .62, .17, 0, .36, -.28, LEATHER, .075, [-11, 0, 0]), b(.5, .44, .08, 0, .45, -.185, LEATHER, .036, [-11, 0, 0]),
    *[b(.15, .34, .7, sx * .37, .2, .02, LEATHER, .06) for sx in (-1, 1)], *[lathe([[0, 0], [.022, 0], [.028, .06], [.034, .15], [0, .15]], x, 0, z, BIRCH, 12) for x in (-.34, .34) for z in (-.26, .32)],
    *[sph(.016, .016, .01, x, .62 + y, -.158 - y * .2, "#2e0d0a r0.5", 8) for x in (-.14, 0, .14) for y in (0, .15)], *[sph(.014, .014, .008, sx * .37 + dx, .5, .371, BRASS, 8) for sx in (-1, 1) for dx in (-.045, -.015, .015, .045)], hit(.86, .5, .16, 0, .42, -.32),
]
throw = cloth("throw", .02, .975, -.335, tip=(-10, 0))
footstool = [lathe([[0, 0], [.21, 0], [.23, .03], [.23, .1], [.2, .13], [0, .14]], 0, .2, 0, LEATHER, 30), hit(.38, .32, .38, 0, 0, 0), lathe([[.229, 0], [.234, 0], [.234, .02], [.229, .02]], 0, .22, 0, BRASS, 30), *[lathe([[0, 0], [.016, 0], [.024, .2], [0, .2]], sx * .13, 0, sz * .13, BIRCH, 10) for sx in (-1, 1) for sz in (-1, 1)]]
side_table = [cyl(.5, .025, 0, .52, 0, BIRCH, solid=True), cyl(.51, .01, 0, .528, 0, BRASS), lathe([[0, 0], [.03, 0], [.022, .1], [.028, .3], [.02, .48], [0, .48]], 0, .04, 0, BIRCH, 16), *ring_of(3, .001, lambda x, z, a: spun([[0, .1, 0], [.12, .06, 0], [.2, .012, 0]], a, .014, BIRCH)), hit(.3, .5, .3, 0, 0, 0), *mug(.13, .545, .08), *book(.13, .025, .19, -.1, .545, -.08, COBALT, 25), *book(.12, .02, .18, -.1, .57, -.08, "#c89030 r0.6", 10)]
floor_lamp = [lathe([[0, 0], [.15, 0], [.155, .015], [.05, .035], [.013, .05], [.012, 1.42], [0, 1.42]], 0, 0, 0, BRASS, 28), hit(.24, 1.4, .24, 0, 0, 0), lathe([[.1, .25], [.105, .25], [.215, 0], [.208, 0]], 0, 1.38, 0, "#f0dcae r0.8 g0.5", 32), lathe([[.105, .243], [.108, .243], [.108, .255], [.1, .255]], 0, 1.38, 0, COBALT, 32), lathe([[.21, 0], [.218, 0], [.216, .014], [.209, .014]], 0, 1.38, 0, COBALT, 32), *ring_of(3, .001, lambda x, z, a: spun([[0, 0, 0], [.1, 0, 0]], a, .003, BRASS, 0, 1.6, 0))]
rug = [b(2.7, .008, 2.1, 0, 0, 0, OXBLOOD.replace("r0.45", "r0.98"), .003), *[q for k, m in enumerate((COBALT, CREAM, COBALT)) for i in [(.1 + k * .07)] for q in (*[b(2.7 - 2 * i, .0095, .03, 0, 0, sz * (1.05 - i), m.replace("r0.22", "r0.98").replace("r0.45", "r0.98")) for sz in (-1, 1)], *[b(.03, .0095, 2.1 - 2 * i, sx * (1.35 - i), 0, 0, m.replace("r0.22", "r0.98").replace("r0.45", "r0.98")) for sx in (-1, 1)])],
       *[b(.17, .01, .17, -.75 + i * .5, 0, 0, [CREAM, "#23408f r0.98"][i % 2].replace("r0.45", "r0.98"), None, [0, 45, 0]) for i in range(4)], *[b(.09, .0105, .09, -.75 + i * .5, 0, 0, OXBLOOD.replace("r0.45", "r0.98"), None, [0, 45, 0]) for i in range(4)], *[b(.07, .006, .008, sx * 1.375, 0, -1.02 + i * .06, LINEN) for sx in (-1, 1) for i in range(35)]]
card_table = [s(.84, .03, .84, 0, .7, 0, BIRCH, .01), b(.74, .004, .74, 0, .7275, 0, "#1c3a78 r0.98", .002), *[s(.04, .7, .04, x, 0, z, BIRCH, .008) for x in (-.37, .37) for z in (-.37, .37)], b(.76, .06, .76, 0, .64, 0, BIRCH, .005),
              *mug(-.3, .7315, .3), *mug(-.31, .7315, -.3, "#2a150a r0.1"), lathe([[0, 0], [.05, 0], [.058, .01], [.056, .02], [.046, .02], [.042, .006], [0, .005]], .32, .7315, -.3, COBALT, 20), *[sph(.022, .012, .016, .32 + .02 * math.cos(i * 2.2), .738, -.3 + .02 * math.sin(i * 2.2), "#c8a070 r0.8", 8) for i in range(4)], b(.007, .007, .12, .36, .7345, .12, "#c8a030 r0.5", .003, [0, 14, 0])]
other_chair = staff_chair + cloth("jacket", 0, .925, -.258)  # A jacket over the back

# The bunk -------------------------------------------------------------------------
def mattress(y): return [b(1.86, .13, .8, 0, y, 0, "#d8d4c6 r0.95", .045), *[b(.012, .131, .802, -.8 + i * .16, y, 0, "#8a9cc8 r0.95", .004) for i in range(11)]]
bunk = [
    *[s(.05, 1.78, .05, x, 0, z, ENAMEL, .012) for x in (-.98, .98) for z in (-.41, .41)], *[sph(.07, .07, .07, x, 1.76, z, BRASS, 14) for x in (-.98, .98) for z in (-.41, .41)],
    *[q for y in (.3, 1.34) for q in (*[b(1.94, .05, .03, 0, y, z, ENAMEL, .008) for z in (-.41, .41)], *[b(.03, .05, .8, x, y, 0, ENAMEL, .008) for x in (-.98, .98)])], *[b(.075, .012, .8, -.84 + i * .21, .335, 0, BIRCH) for i in range(9)], *[b(.12, .014, .8, -.87 + i * .1935, 1.352, 0, BIRCH) for i in range(10)],
    *[tube([[x, y, -.4], [x, y, .4]], .011, ENAMEL) for x in (-.98, .98) for y in (.62, .8, 1.52, 1.68)], *mattress(.348), *mattress(1.366), hit(1.9, .16, .82, 0, .32, 0), hit(1.9, .16, .82, 0, 1.34, 0),
    *cloth("pillow", -.72, .465, 0, 93, 1.08), *cloth("pillow", .7, 1.485, 0, 90, 1.08),
    # On top: spare blankets, folded
    *folds(["fold_blanket", "fold_red", "fold_blanket", "fold_blanket"], -.3, 1.496, 0, .54, 90),
    # A ladder
    *[tube([[x, 0, .56], [x, 1.5, .44]], .013, BIRCH) for x in (.58, .9)], *[cyl(.022, .32, .74, .3 + i * .28 - .16, .535 - i * .0225, BIRCH, turn=[0, 0, 90]) for i in range(5)],
    # Pinned over the sleeper: stars cut from a chocolate wrapper
    *[prism([[r * math.sin(math.pi * k / 5), .02 + r * math.cos(math.pi * k / 5)] for k in range(10) for r in [.02 if k % 2 == 0 else .009]], .002, x, 1.349 - .02, z, "#e0b040 r0.25 m0.7 g0.25", turn=[90, 0, 0]) for x, z in ((-.05, .22), (.1, .05), (.02, -.2), (.24, .2), (.3, -.12), (-.13, -.28), (.42, .06))],
    # The slippers
    *cloth("slippers_tan", -.39, 0, .58, 6),
]
crate = [hit(.36, .5, .36, 0, 0, 0), *[b(.36, .11, .014, 0, .02 + i * .125, z, "#b89460 r0.85", .003) for i in range(4) for z in (-.173, .173)], *[b(.014, .11, .34, x, .02 + i * .125, 0, "#b89460 r0.85", .003) for i in range(4) for x in (-.173, .173)], *[b(.03, .5, .03, x, 0, z, "#a08050 r0.85") for x in (-.15, .15) for z in (-.15, .15)], b(.36, .016, .36, 0, .484, 0, "#b89460 r0.85", .003)]

# The radio and the shelves --------------------------------------------------------
radio = [
    b(.52, .42, .28, 0, .02, 0, "#6a3a20 r0.25", .04), hit(.5, .44, .28, 0, 0, 0), *[b(.05, .02, .2, x, 0, 0, "#23211f r0.6", .006) for x in (-.18, .18)], cyl(.52, .28, 0, .28, 0, "#6a3a20 r0.25", turn=FLAT),
    b(.44, .15, .006, 0, .355, .148, BRASS, .012), b(.42, .19, .004, 0, .075, .142, "#c8a870 r0.95"), *[b(.012, .2, .012, -.15 + i * .06, .07, .146, "#6a3a20 r0.25", .004) for i in range(6)], b(.44, .012, .012, 0, .27, .146, "#6a3a20 r0.25", .004), b(.38, .07, .004, 0, .28, .141, "#532c16 r0.3", .002),
]
sideboard = [s(1.5, .7, .42, 0, .1, 0, BIRCH, .012), b(1.54, .03, .46, 0, .8, 0, BIRCH, .01), b(1.4, .1, .36, 0, 0, 0, IRON),
             # Open at the front in the look of it: books and boxed games
             b(1.42, .62, .004, 0, .14, .2115, "#33261a r0.8"), b(1.42, .02, .03, 0, .45, .205, BIRCH), *[b(.02, .62, .03, x, .14, .205, BIRCH) for x in (-.24, .24)]]
def shelf_books(x0, x1, y, high, seed):
    out, x, i = [], x0, seed
    while x < x1 - .03:
        w = .022 + .007 * (i * 7 % 4); h = high * (.78 + .05 * (i * 5 % 5)); m = [OXBLOOD, COBALT, CREAM, "#c89030 r0.6", "#3a4a3a r0.7", "#6a4a2a r0.7"][i * 11 % 6]
        out += [b(w - .002, h, .03, x + w / 2, y, .222, m, .003), b(w - .001, .008, .031, x + w / 2, y + h * .75, .2225, BRASS)]; x += w; i += 1
    return out
sideboard += [*shelf_books(-.7, -.27, .47, .25, 1), *shelf_books(-.7, -.36, .16, .26, 4), *shelf_books(.27, .6, .47, .25, 9), *shelf_books(.27, .69, .16, .26, 13), *[b(.4, .05, .03, 0, .16 + i * .052, .222, [COBALT, CREAM, OXBLOOD, "#c89030 r0.6"][i % 4], .004) for i in range(4)], *[b(.36, .045, .03, 0, .47 + i * .047, .222, [OXBLOOD, "#c89030 r0.6", COBALT][i % 3], .004) for i in range(4)]]
notices = [b(1.1, .76, .03, 0, 0, .015, BIRCH, .01), b(1.02, .68, .012, 0, .04, .028, "#b08a58 r0.95"), *[b(w, h, .002, x, y, .0345, m, None, [0, 0, a]) for w, h, x, y, m, a in ((.12, .09, .42, .56, "#c8d0dc r0.8", 5), (.1, .1, .4, .1, "#e8d890 r0.8", -5), (.13, .1, -.42, .08, PAPER, 4))], *[sph(.014, .014, .012, x, y, .04, m, 8) for x, y, m in ((.42, .64, COBALT), (.4, .185, "#8a2018 r0.4"), (-.42, .165, BRASS))]]
basket = [*made("basket", 0, 0, 0), hit(.3, .16, .3, 0, 0, 0), *made("yarn_blue", -.06, .075, .045, 40), *made("yarn_gold", .065, .08, .02, 170, .95), *made("yarn_cream", 0, .085, -.07, 260, .95),
          *[cyl(.006, .28, x, .1, z, "#d8c090 r0.5", turn=[a, 0, c]) for x, z, a, c in ((.02, -.02, 24, 12), (-.02, .0, 16, -20))]]
hooks = [b(1.0, .1, .025, 0, 0, .0125, BIRCH, .008), *[q for i in range(5) for q in (tube([[0, .02, 0], [0, .015, .05], [0, .045, .065]], .006, BRASS, -.4 + i * .2, .03, .02), sph(.018, .018, .018, -.4 + i * .2, .068, .085, BRASS, 8))],
         # A cape, a coat and an umbrella
         *cloth("cape", -.4, .055, .1), *cloth("coat_tan", .04, .055, .1, 6, .92)]
umbrella = [{"scene": "res://art/models/basement_umbrella_black/basement_umbrella_black.gltf", "at": [.4, -.27, .085], "turn": [0, 0, 90]}]
wastebasket = [lathe([[0, 0], [.1, 0], [.13, .3], [.137, .3], [.137, .312], [.122, .312], [.094, .012], [0, .012]], 0, 0, 0, SHADE, 24), hit(.22, .3, .22, 0, 0, 0), *[sph(.07, .06, .065, x, .02 + y, z, PAPER, 7) for x, y, z in ((-.03, 0, .02), (.04, 0, -.02), (0, .05, 0))]]

KINDS = {
    A + "switchboard": prop(switchboard, script="hospital/night_switchboard", lods=True),
    A + "operator_chair": prop(operator_chair, seats=[seat(0, .56, 0)], lods=True),
    A + "calls": prop(call_board, script="hospital/night_calls", lods=True),
    A + "paging": prop(paging, script="hospital/night_paging", lods=True),
    A + "desk": prop(desk, script="hospital/night_desk", lods=True),
    A + "desk_lamp": prop(desk_lamp, script="hospital/night_lamp", merge=True),
    A + "chair": prop(staff_chair, seats=[seat(0, .48, 0)]),
    A + "lockers": prop(lockers, script="hospital/night_lockers", lods=True),
    A + "master_clock": prop(master_clock, script="hospital/night_clock", lods=True),
    A + "counter": prop(counter, script="hospital/night_kitchen", lods=True),
    A + "tap": prop([], script="tap"),
    A + "icebox": prop(icebox, script="hospital/night_doors", lods=True),
    A + "tray_cart": prop(tray_cart, script="hospital/night_tray", lods=True),
    A + "table": prop(table, lods=True),
    A + "armchair": prop(armchair, seats=[seat(0, .45, .1, w=.6)], lods=True),
    A + "armchair_throw": prop(armchair + throw, seats=[seat(0, .45, .1, w=.6)], lods=True),
    A + "footstool": prop(footstool), A + "side_table": prop(side_table),
    A + "floor_lamp": prop(floor_lamp, script="hospital/night_lamp", lods=True),
    A + "rug": prop(rug),
    A + "card_table": prop(card_table, script="hospital/night_cards"),
    A + "other_chair": prop(other_chair, seats=[seat(0, .48, 0)]),
    A + "bunk": prop(bunk, script="hospital/night_bunk", lods=True),
    A + "crate": prop(crate),
    A + "radio": prop(radio, script="hospital/night_radio", lods=True),
    A + "sideboard": prop(sideboard), A + "notices": prop(notices), A + "basket": prop(basket, lods=True), A + "hooks": prop(hooks, umbrella, lods=True), A + "wastebasket": prop(wastebasket),
    A + "globe": prop(globe(0, H, 0, .55, .4)),
}

NORTH, SOUTH, EAST, WEST = -2.9, 2.9, -8.1, -19.85


def doc(id, x, z, yaw, y, name=None, **k):
    return P("night_doc_" + id, "document", x, z, yaw, y, text="hospital_night/" + (name or id), **k)


BOARD, DESK, CLOCK, LOCK_Z, COUNTER = -11.3, -13.35, .62, -1.2, -11.82
PROPS = [
    P("night_switchboard", A + "switchboard", BOARD, NORTH + .43, 0), P("night_operator_chair", A + "operator_chair", BOARD, -1.62, 180),
    P("night_paging", A + "paging", -9.72, NORTH + .27, 0),
    P("night_calls", A + "calls", DESK, NORTH, 0, 1.72), P("night_desk", A + "desk", DESK, NORTH + .4, 0), P("night_desk_lamp", A + "desk_lamp", DESK + .38, NORTH + .2, -30, D, bulb=[0, .37, .1], size=.036, energy=.8, reach=3.6), P("night_desk_chair", A + "chair", DESK - .02, -1.68, 180),
    P("night_wastebasket", A + "wastebasket", -12.42, NORTH + .25, 0),
    P("night_lockers", A + "lockers", EAST - .24, LOCK_Z, -90, doors=LOCKER_DOORS, paint="#e4dcc4 r0.35", latch="chrome"), P("night_master_clock", A + "master_clock", EAST - .17, CLOCK, -90),
    P("night_counter", A + "counter", COUNTER, SOUTH - .31, 180, doors=KITCHEN_DOORS), P("night_tap", A + "tap", COUNTER + .93, SOUTH - .33, 180, spout=[0, 1.1, 0], fall=.34),
    P("night_icebox", A + "icebox", -10.08, SOUTH - .31, 180, doors=ICEBOX_DOORS, shelves=[["rice_pudding", -.14, .494, .08], ["spinach", .05, .494, .09], ["lunch", .16, .834, .06]]),
    P("night_tray_cart", A + "tray_cart", -15.3, SOUTH - .27, 180),
    P("night_table", A + "table", -11.35, .5, 0), P("night_table_chair_1", A + "chair", -10.3, .5, -90), P("night_table_chair_2", A + "chair", -12.4, .55, 86),
    # By the windows
    P("night_rug", A + "rug", -18.2, .55, 0), P("night_armchair_1", A + "armchair_throw", -19.15, .95, 70), P("night_armchair_2", A + "armchair", -17.05, .72, -100), P("night_footstool", A + "footstool", -18.2, 1.05, 0), P("night_side_table", A + "side_table", -19.35, .15, 90),
    P("night_floor_lamp", A + "floor_lamp", -16.75, -.05, 0, bulb=[0, 1.47, 0], size=.045, energy=1.0, reach=4.6), P("night_basket", A + "basket", -17.55, .13, 20),
    P("night_card_table", A + "card_table", -18.72, -1.35, 90), P("night_other_chair", A + "other_chair", -19.4, -1.35, 90), P("night_card_chair", A + "chair", -17.95, -1.3, -84),
    P("night_bunk", A + "bunk", -18.55, SOUTH - .46, 180), P("night_crate", A + "crate", -17.33, SOUTH - .22, 180),
    P("night_sideboard", A + "sideboard", -17.2, NORTH + .22, 0), P("night_radio", A + "radio", -17.0, NORTH + .2, 0, .83),
    P("night_notices", A + "notices", -19.05, NORTH, 0, 1.3), P("night_hooks", A + "hooks", EAST, -2.45, -90, 1.7),
    P("night_globe_1", A + "globe", -11.6, .5), P("night_globe_2", A + "globe", -15.6, -.2), P("night_globe_3", A + "globe", -18.6, .2),
    # Paper
    doc("peg", BOARD + .47, NORTH + .57, -8, .786), doc("report", DESK - .33, NORTH + .52, 5, D), doc("cards_rules", -19.38, .03, 60, .5455),
    doc("rota", -19.2, NORTH + .036, 0, 1.76, standing=True), doc("choir", -18.85, NORTH + .036, 0, 1.78, standing=True),
    doc("trays", -15.95, SOUTH - .005, 180, 1.5, standing=True), doc("icebox", -10.03, SOUTH - .62, 180, 1.36, standing=True),
    doc("master_clock", EAST - .05, CLOCK - .135, -90, 1.0, standing=True),
    *[doc("locker_" + who, EAST - .03, LOCK_Z + cell(i)[0], -90, cell(i)[1] + .44, standing=True) for i, who in enumerate(("cass", "peg", "pike", "", "", "", "amsel", "")) if who],
    P("night_magazine", "magazine_idle_hour", -17.62, NORTH + .24, 12, .832),
    # On the walls
    P("night_speaker", "hospital_speaker", -14.0, SOUTH, 180, 2.9), P("night_clock", "hospital_clock", COUNTER, SOUTH, 180, 2.55),
    P("night_sign_lobby", "hospital_sign", EAST, 2.15, -90, 2.42, text="LOBBY"), P("night_sign_ward", "hospital_sign", -14, SOUTH, 180, 2.42, text="WARD"), P("night_sign_theater", "hospital_sign", -15, NORTH, 0, 2.42, text="OLD THEATER"),
]
LIGHTS = [
    Lt("night_kitchen", -11.6, .5, 2.65, (.3, .3), 2.0, 8, WARM, panel=False), Lt("night_middle", -15.6, -.2, 2.65, (.3, .3), 1.6, 8, WARM, panel=False), Lt("night_window", -18.6, .2, 2.65, (.3, .3), 1.4, 7, WARM, panel=False),
    Lt("night_board", BOARD, NORTH + .55, 1.72, (1.0, .1), 1.0, 5, WARM, panel=False),
]
ST = "Generated/Props/"
VIEWS = [
    view("night_west", -12.6, .0, 80),
    view("night_back", -19.2, 2.0 - .4, -68),
    view("night_kitchen", -11.8, .9, 180, -18),
    view("night_board", -11.3, -.9, 0, -12),
    view("night_desk", -13.3, -1.2, 5, -22),
    view("night_lockers", -9.9, -1.2, -90, -10),
    view("night_cards", -17.6, -1.3, 90, -30),
    view("night_bunk", -17.6, 1.0, 145, -20),
    view("night_chairs", -16.2, 1.6, 65, -20),
    view("night_use_board", -11.3, -1, 0, station=ST + "NightSwitchboard/Station", use=True),
    view("night_use_cards", -17.6, -1.3, 90, station=ST + "NightCardTable/Station", use=True),
    view("night_use_clock", -9.4, .62, -90, station=ST + "NightMasterClock/Station", use=True, call=["swing_door", True]),
]
