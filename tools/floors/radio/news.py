"""The newsroom, [-20,-15,-4,-5]: wire machines, clocks, weather, scanner, tape bench and desks."""
from floor_kit import *

W = "radio_walnut"; CREAM = "#e0d2b0 r0.45"; ORANGE = "#b8532a r0.4"; TEAL = "#1f4a4c r0.45"; INK = "#2a2420 r0.5"
AMBER = "#ffb04a g1.6"; BRASS = "#c89a50 r0.35 m0.8"; PAPER = "#ece2c6 r0.85"; ALU = "#b4b4ac r0.35 m0.7"
flat = [90, 0, 0]


def knob(x, y, z, d=.03, mat="plastic_black"):
    return [cyl(d, .022, x, y - .011, z + .011, mat, turn=flat), cyl(d * .65, .006, x, y - .003, z + .025, "chrome", turn=flat)]


def screws(xs, ys, z, d=.008):
    return [cyl(d, .004, x, y - .002, z, "chrome", turn=flat) for x in xs for y in ys]


# Wire machines -------------------------------------------------------------------
teletype = [
    s(.6, .66, .46, 0, .06, 0, TEAL, .03), b(.5, .06, .36, 0, 0, 0, "plastic_black"),
    b(.62, .03, .5, 0, .71, .01, CREAM, .01), s(.62, .2, .4, 0, .74, -.05, CREAM, .035),
    b(.56, .07, .3, 0, .74, .26, CREAM, .02, [14, 0, 0]),
    b(.34, .05, .006, 0, .71, .258, INK, .002), b(.6, .018, .004, 0, .6, .231, ORANGE), b(.6, .01, .004, 0, .575, .231, "#c89030 r0.4"),
    b(.44, .1, .2, 0, .93, .04, "metal_dark", .03), b(.3, .02, .06, 0, 1.0, .1, INK, .008),
    cyl(.035, .3, 0, .865, .02, "plastic_black", turn=[0, 0, 90]), cyl(.05, .02, .19, .995, .02, "plastic_black", turn=[0, 0, 90]), cyl(.05, .02, -.19, .995, .02, "plastic_black", turn=[0, 0, 90]),
    b(.09, .012, .05, .2, .955, .215, "metal_dark", .004), cyl(.03, .008, .2, .968, .225, "chrome"),
    *[b(.026, .012, .022, -.215 + i * .043 + r * .008, .823 - r * .014 + .004, .205 + r * .038, INK if (i + r) % 7 else ORANGE, .004, [14, 0, 0]) for r in range(3) for i in range(10)],
    b(.2, .012, .022, 0, .772, .322, INK, .004, [14, 0, 0]),
    *[b(.4, .006, .008, 0, .3 + i * .035, .228, "plastic_black") for i in range(6)],
    b(.36, .2, .012, 0, .82, -.262, "metal_dark"), cyl(.12, .24, 0, .62, -.31, PAPER, turn=[0, 0, 90]),
    *[b(.012, .16, .1, sx * .15, .62, -.29, "metal_dark") for sx in (-1, 1)],
    tube([[.24, .1, -.2], [.27, .03, -.26], [.3, .012, -.32]], .008, "plastic_black"),
]
paper_shelf = [
    s(1.9, .03, .36, 0, .78, 0, W, .008), s(1.9, .03, .34, 0, .36, 0, W, .008), s(1.9, .05, .34, 0, .05, 0, W, .008),
    *[s(.035, .8, .36, x, 0, 0, W, .008) for x in (-.95, -.32, .32, .95)],
    *[cyl(.15, .24, -.8 + i * .165, .41, .02, PAPER, turn=[90, 0, 0]) for i in range(3)], *[cyl(.15, .24, -.72 + i * .165, .545, .02, PAPER, turn=[90, 0, 0]) for i in range(2)],
    *[cyl(.045, .245, -.8 + i * .165, .4625, .02, "#6a4a2a r0.8", turn=[90, 0, 0]) for i in range(3)],
    b(.44, .24, .28, 0, .39, 0, "#b08a58 r0.9", .008), b(.445, .02, .285, 0, .5, 0, "#d8c49a r0.6"),
    b(.24, .2, .28, .5, .39, 0, "#b08a58 r0.9", .008), b(.24, .15, .28, .78, .39, 0, "#a07a48 r0.9", .008),
    *[b(.05, .26 + .02 * (i % 3), .24, -.86 + i * .056, .1, 0, [ORANGE, TEAL, CREAM, "#c89030 r0.6"][i % 4], .004) for i in range(9)],
    *[b(.05, .27 - .02 * (i % 2), .24, .4 + i * .056, .1, 0, [TEAL, CREAM, TEAL, ORANGE][i % 4], .004) for i in range(9)],
    b(.5, .1, .28, 0, .1, 0, "#b08a58 r0.9", .008),
    b(.3, .06, .22, -.6, .81, 0, PAPER, .004), b(.3, .02, .22, -.6, .87, .004, "#d8c49a r0.8", .004, [0, 4, 0]),
    b(.32, .03, .24, -.6, .81, 0, "metal_dark", .006),
    cyl(.07, .12, .1, .81, .04, TEAL), *[cyl(.007, .1, .085 + i * .012, .86, .03 + .012 * (i % 2), ["#c89030 r0.5", ORANGE, INK][i], turn=[6 * (i - 1), 0, 8 * (i - 1)]) for i in range(3)],
    b(.16, .1, .12, .42, .81, 0, CREAM, .02), b(.1, .004, .06, .42, .905, .01, INK),
]
# Clocks --------------------------------------------------------------------------
clock = [
    b(.4, .5, .035, 0, -.27, -.018, W, .012), b(.36, .46, .008, 0, -.25, .008, "#3a2418 r0.4", .003),
    lathe([[.142, 0], [.168, 0], [.168, .018], [.158, .026], [.146, .026], [.142, .018]], 0, 0, 0, BRASS, 40, turn=flat) | {"at": [0, -.013, .025]},
    cyl(.292, .008, 0, -.004, .028, "#efe6cc r0.6", turn=flat),
    b(.26, .055, .006, 0, -.235, .026, INK, .003), *screws((-.155, .155), (-.225, .2), .014),
]
# Weather wall --------------------------------------------------------------------
island = [[-.52, -.02], [-.44, -.07], [-.3, -.075], [-.12, -.05], [.05, -.035], [.2, 0], [.36, .02], [.5, .05], [.62, .1], [.655, .16], [.62, .2], [.5, .2], [.35, .185], [.2, .19], [0, .17], [-.15, .15], [-.3, .12], [-.42, .09], [-.5, .045]]
wall_y = 1.5
def on_board(pts, y0): return [[p[0], p[1] - y0] for p in pts]
low = min(p[1] for p in island)
weather = [
    b(1.62, 1.22, .03, 0, .89, .015, W, .01), b(1.5, 1.1, .012, 0, .95, .036, "#2a5f62 r0.5"),
    *[b(1.5, .0025, .002, 0, 1.0 + i * .1, .043, "#3f787a r0.5") for i in range(11)], *[b(.0025, 1.1, .002, -.7 + i * .1, .95, .043, "#3f787a r0.5") for i in range(15)],
    
    prism(on_board(island, low), .014, 0, wall_y + low, .05, "#d8c49a r0.55"),
    prism([[-.12, 0], [.13, 0], [.13, .06], [-.12, .05]], .006, .25, wall_y + .075, .058, "#7a8a4a r0.6"),
    prism([[-.75, 0], [-.3, 0], [0, .06], [.3, .09], [.75, .15], [.75, .02], [.75, -.0], [-.75, -.0]], .01, 0, .955, .047, "#b89a68 r0.6"),
    prism([[-.75, .0], [-.75, -.1], [-.1, -.07], [.4, -.06], [.75, -.04], [.75, .0]], .01, 0, 2.045, .047, "#b89a68 r0.6"),
    *[b(.012, .3, .01, x, wall_y - .4 + dy, .056, ORANGE, None, [0, 0, a]) for x, dy, a in ((-.2, .03, 12), (.02, .04, 0), (.22, .07, -10))],
    *[b(.003, .15, .004, -.4 + i * .12, wall_y - .05 + i * .012, .0585, "#b8a070 r0.7") for i in range(9)], b(.95, .003, .004, .02, wall_y + .06, .0585, "#b8a070 r0.7", None, [0, 0, 7]),
    cyl(.016, .012, -.03, wall_y + .105, .062, ORANGE, turn=flat),
    b(1.5, .02, .05, 0, .955, .065, W, .006), b(1.62, .03, .1, 0, .872, .06, W, .008),
    # The forecast, on a clipboard
    b(.5, .78, .018, -1.04, 1.12, .01, "#5a3a22 r0.6", .008), b(.46, .7, .004, -1.04, 1.14, .022, PAPER), b(.458, .7, .003, -1.035, 1.137, .019, "#e0d4b4 r0.9", None, [0, 0, 1]),
    b(.14, .05, .02, -1.04, 1.835, .032, "chrome", .006), b(.08, .03, .016, -1.04, 1.87, .03, "chrome", .006), b(.4, .003, .001, -1.04, 1.757, .0245, ORANGE),
    # Barometer and wind
    b(.42, .92, .03, 1.04, 1.07, .015, W, .03), b(.38, .88, .006, 1.04, 1.09, .031, "#3a2418 r0.4", .003),
    *[q for y in (1.78, 1.32) for q in (cyl(.31, .02, 1.04, y - .01, .038, BRASS, turn=flat), cyl(.28, .022, 1.04, y - .011, .04, "#efe6cc r0.6", turn=flat), cyl(.022, .01, 1.04, y - .005, .06, BRASS, turn=flat))],
    # Shelf under the map
    s(2.5, .035, .3, 0, .5, .15, W, .01), *[s(.035, .5, .28, x, 0, .15, W, .008) for x in (-1.2, 0, 1.2)], b(2.4, .03, .26, 0, .1, .15, W, .008),
    *[cyl(.045, .5, -.95 + i * .05, .535 + .0 , .1 + .04 * (i % 2), [PAPER, CREAM, "#c8b48a r0.8"][i % 3], turn=[0, 0, 90]) for i in range(0)],
    b(.34, .09, .24, -.9, .535, .15, "#5a3a22 r0.7", .008), b(.32, .012, .22, -.9, .625, .15, PAPER), b(.3, .012, .21, -.89, .637, .15, "#d8c49a r0.8", None, [0, 6, 0]),
    *[b(.036, .24 + .015 * (i % 4), .19, .4 + i * .04, .535, .13, [TEAL, ORANGE, CREAM, "#c89030 r0.6", "#6a3a22 r0.6"][i % 5], .004) for i in range(12)],
    b(.2, .2, .2, -.2, .13, .15, "#b08a58 r0.9", .006), *[cyl(.05, .7, -.8, .15 + i * .052, .1 + .05 * (i % 2), PAPER, turn=[0, 0, 90]) for i in range(4)],
    lathe([[.0, 0], [.05, 0], [.06, .02], [.03, .05], [.028, .1], [.055, .13], [.0, .13]], 1.05, .535, .15, BRASS), sph(.15, .15, .15, 1.05, .655, .15, "#2a5f62 r0.3"), b(.02, .02, .17, 1.05, .72, .15, BRASS),
]
# Scanner -------------------------------------------------------------------------
scanner = [
    s(.54, .22, .24, 0, .012, 0, W, .014), b(.505, .19, .008, 0, .028, .12, CREAM, .003), *[cyl(.03, .012, x, 0, z, "plastic_black") for x in (-.22, .22) for z in (-.08, .08)],
    b(.18, .15, .004, -.155, .048, .125, INK, .002), *[b(.17, .004, .004, -.155, .056 + i * .0125, .128, "#5a4a3a r0.6") for i in range(11)],
    b(.22, .03, .003, .06, .137, .1255, "#1a0e06 r0.2", .001), b(.3, .002, .002, .1, .172, .125, ORANGE), b(.3, .002, .002, .1, .167, .125, TEAL),
    b(.075, .062, .003, .218, .105, .1255, "#efe6cc r0.5", .001), *[b(.0012, .008, .001, .218 + x, .16 - abs(x) * .3, .1275, INK) for x in (-.027, -.014, 0, .014, .027)],
    cyl(.012, .01, -.2, .232, -.06, "chrome"), cyl(.004, .46, -.2, .235, -.06, "chrome", turn=[0, 0, 9]), sph(.01, .01, .01, -.236, .688, -.06, "chrome"),
    b(.14, .02, .08, .06, .232, 0, "#5a3a22 r0.5", .008), *screws((-.245, .245), (.04, .205), .124, .006),
]
# Tape bench ----------------------------------------------------------------------
bench = [
    s(2.5, .05, .82, 0, .82, 0, W, .014), b(2.5, .012, .006, 0, .838, .41, ORANGE), s(.5, .74, .7, -.95, .06, -.03, W, .01), s(.5, .74, .7, .95, .06, -.03, W, .01), b(2.4, .06, .62, 0, 0, -.04, "plastic_black"),
    b(1.4, .74, .02, 0, .06, -.37, W), *[b(.46, .17, .016, sx * .95, .1 + i * .232, .325, CREAM if i < 2 else TEAL, .006) for sx in (-1, 1) for i in range(3)],
    *[b(.13, .014, .018, sx * .95, .19 + i * .232, .34, "chrome", .005) for sx in (-1, 1) for i in range(3)],
    # The machine
    s(1.62, .52, .2, 0, .87, -.2, W, .016), b(1.56, .46, .03, 0, .9, -.092, ALU, .008), b(.92, .4, .01, -.14, .93, -.075, "#ccc8ba r0.4 m0.4", .004),
    b(.24, .035, .05, -.14, .945, -.05, "metal_dark", .008), *[b(.03, .05, .035, -.14 + x, .945, -.03, m, .004) for x, m in ((-.07, "chrome"), (0, "plastic_black"), (.07, "chrome"))],
    *[cyl(.024, .05, x, .955, -.045, "chrome", turn=flat) for x in (-.36, -.27, .0, .08)], cyl(.045, .03, .045, .94, -.05, "plastic_black", turn=flat),
    tube([[-.33, 0, 0], [-.36, -.17, 0], [-.27, -.215, 0], [-.18, -.2, 0], [-.1, -.2, 0], [0, -.215, 0], [.08, -.2, 0], [.05, 0, 0]], .0022, "#3a2014 r0.35", 0, 1.17, -.035, 5),
    b(.17, .13, .012, .44, 1.17, -.066, INK, .006), b(.15, .11, .004, .44, 1.18, -.058, "#f0d890 r0.4 g0.35", .002), *[b(.0014, .009, .001, .44 + .05 * (i - 3) / 3 * 1.05, 1.268 - .012 * abs(i - 3) / 3, -.0535, INK) for i in range(7)],
    b(.15, .042, .006, .44, 1.095, -.056, "#1a0e06 r0.2", .002), b(.215, .37, .003, .645, .975, -.0745, PAPER, None, [0, 0, 1.2]), b(.07, .022, .001, .645, 1.33, -.0725, "#d8c890 r0.6 a0.7", None, [0, 0, -4]),
    *[b(.03, .02, .02, .37 + i * .036, 1.03, -.06, [ORANGE, "plastic_black", "plastic_black", TEAL, "plastic_black"][i], .005) for i in range(5)], *knob(.38, .96, -.075, .04), *knob(.45, .96, -.075, .04), *knob(.52, .96, -.075, .04),
    b(.13, .4, .01, -.7, .93, -.075, "radio_baffle", .003), b(.14, .41, .006, -.7, .925, -.076, INK, .003), *screws((-.765, .765), (.915, 1.345), -.076, .009),
    # Hooks
    b(1.62, .64, .02, 0, 1.4, -.385, W, .008), b(1.54, .57, .01, 0, 1.43, -.372, "radio_teal"),
    b(1.5, .05, .012, 0, 1.94, -.362, INK, .004), b(1.52, .022, .016, 0, 1.848, -.36, W, .004),
    *[tube([[0, 0, 0], [0, 0, .022], [0, -.014, .03], [0, -.02, .022]], .0025, "chrome", (i - 4) * .165, 1.858, -.352, 6) for i in range(9)],
    # Splicing rail
    b(1.56, .02, .13, 0, .888, .21, ALU, .006, [43, 0, 0]), b(1.5, .012, .004, 0, .911, .222, "#3a2014 r0.35", None, [-47, 0, 0]), b(1.6, .025, .12, 0, .87, .2, W, .006), *[b(.0016, .003, .11, (i - 4.5) * .165, .905, .214, INK, None, [43, 0, 0]) for i in range(10)],
    b(.03, .02, .07, .82, .885, .24, "chrome", .004), b(.09, .004, .018, .84, .872, .32, "chrome", None, [0, 30, 0]), b(.05, .006, .02, .8, .872, .34, ORANGE, None, [0, 30, 0]),
    # The switch to the air
    s(.24, .2, .16, .93, .87, 0, W, .012), b(.21, .17, .008, .93, .885, .081, "#1a3c3e r0.5", .003),
    # Lamp, grease pencils, spare reel boxes
    cyl(.13, .02, -1.02, .87, .05, "metal_dark"), tube([[0, 0, 0], [0, .42, 0], [.03, .5, .02], [.1, .53, .04], [.17, .51, .06]], .007, BRASS, -1.02, .88, .05), lathe([[0, .08], [.03, .08], [.045, .06], [.085, 0], [.08, 0], [.04, .055], [0, .07]], -.83, 1.33, .12, ORANGE, turn=[0, 0, 12]), sph(.045, .045, .045, -.835, 1.33, .12, "#ffe0a0 g2.4"),
    *[b(.2, .022, .2, -1.08, .87 + i * .023, -.24, [TEAL, CREAM, ORANGE, "#c89030 r0.6", CREAM, TEAL][i], .003, [0, (i * 37) % 9 - 4, 0]) for i in range(6)],
    *[cyl(.008, .14, -1.1 + i * .03, .872, .27, ["#e8e0c8 r0.5", ORANGE][i % 2], turn=[90, 20 * i, 0]) for i in range(2)],
    cyl(.06, .018, .95, .87, .28, "#e8dcc0 r0.6"), cyl(.03, .02, .95, .87, .28, INK),
    b(.26, .26, .014, 1.09, .87, -.3, TEAL, .003, [-8, 0, 0]), b(.26, .26, .014, 1.05, .872, -.265, ORANGE, .003, [-10, 0, 0]), b(.18, .05, .002, 1.05, 1.0, -.253, PAPER, None, [-10, 0, 0]),
]
# Desks ---------------------------------------------------------------------------
def desk_parts(drawers=1):
    o = [s(1.6, .035, .8, 0, .715, 0, W, .01), b(1.61, .012, .81, 0, .704, 0, BRASS, .004), b(1.5, .42, .02, 0, .28, -.32, TEAL, .006),
         b(1.42, .012, .004, 0, .55, -.332, ORANGE)]
    for sx in ((-1, 1) if drawers == 2 else (1,)):
        x = sx * .55
        o += [s(.42, .58, .68, x, .12, 0, CREAM, .012), b(.4, .02, .64, x, .1, 0, "metal_dark")]
        for i, h in enumerate((.23, .15, .15)):
            y = .135 + sum((.23, .15, .15)[:i]) + i * .012
            o += [b(.39, h, .016, x, y, .342, "#d4c49e r0.45", .005), b(.12, .012, .018, x, y + h - .045, .357, "chrome", .005), b(.05, .022, .003, x, y + h - .085, .352, PAPER, .001)]
        o += [cyl(.03, .1, x + dx, 0, z, "chrome") for dx in (-.17, .17) for z in (-.28, .28)]
    if drawers == 1: o += [tube([[-.74, 0, -.34], [-.74, .69, -.34]], .014, "chrome"), tube([[-.74, 0, .34], [-.74, .69, .34]], .014, "chrome"), hit(.05, .7, .7, -.74, 0, 0)]
    return o
def tray(x, z, n=3):
    return [b(.27, .012, .34, x, .75, z, "metal_dark", .004), *[b(.27, .05, .008, x, .75, z - .168, "metal_dark"), b(.008, .05, .34, x - .132, .75, z, "metal_dark"), b(.008, .05, .34, x + .132, .75, z, "metal_dark")],
            *[b(.21, .004, .28, x + .004 * (i % 2), .763 + i * .0045, z, [PAPER, "#d8c49a r0.85", "#e8d890 r0.85"][i % 3], None, [0, (i * 53) % 7 - 3, 0]) for i in range(n)]]
def cup(x, z, mat=TEAL): return [cyl(.07, .1, x, .75, z, mat), *[cyl(.008, .15, x + dx, .77, z + dz, m, turn=[t, 0, u]) for dx, dz, m, t, u in ((-.012, .01, "#c89030 r0.5", 5, 8), (.012, 0, ORANGE, -6, -9), (0, -.014, INK, -9, 4), (.008, .014, "#c89030 r0.5", 9, -3))]]
blotter = [b(.56, .004, .4, 0, .75, .14, "radio_teal"), *[b(.03, .007, .4, x, .75, .14, "#5a3a22 r0.5", .002) for x in (-.27, .27)]]
spike = [cyl(.08, .012, -.66, .75, .16, "metal_dark"), cyl(.004, .13, -.66, .76, .16, "chrome"), *[b(.09, .0015, .09, -.66, .775 + i * .011, .16, [PAPER, "#e8d890 r0.85"][i % 2], None, [0, i * 31, 0]) for i in range(5)]]
def pages(x, z, n=3, seed=1): return [b(.21, .0015, .27, x + .015 * ((i * seed) % 3 - 1), .7505 + i * .0018, z, [PAPER, "#e4d8b8 r0.85"][i % 2], None, [0, (i * seed * 47) % 24 - 12, 0]) for i in range(n)]
desk_a = desk_parts() + blotter + tray(-.6, -.18, 4) + cup(.42, -.28, ORANGE) + pages(.56, .12, 3, 2)
desk_b = desk_parts() + tray(.6, -.2, 6) + cup(-.62, -.3) + spike + pages(-.05, .16, 5, 1) + [b(.24, .035, .17, .2, .75, -.25, "#6a3a22 r0.6", .005, [0, 12, 0]), b(.23, .03, .16, .2, .785, -.25, TEAL, .005, [0, 5, 0]), b(.3, .02, .02, .1, .753, .33, "#c89a50 r0.4", .003, [0, 6, 0])]
desk_editor = desk_parts(2) + blotter + tray(.62, -.2, 7) + tray(-.62, .08, 2) + [b(.3, .06, .05, 0, .75, -.33, W, .01), b(.26, .035, .004, 0, .763, -.304, BRASS, .001)]
scan_desk = desk_parts() + [b(.28, .025, .2, -.52, .75, .1, "#1f3a3c r0.6", .004), b(.24, .004, .17, -.52, .775, .1, PAPER, None, [0, 3, 0]), cyl(.007, .14, -.42, .778, .1, ORANGE, turn=[90, 25, 0]), b(.34, .003, .26, .5, .75, .12, "#b8c4a8 r0.8", None, [0, -8, 0]), b(.3, .002, .22, .5, .7535, .12, "#9cb0a0 r0.8", None, [0, -8, 0]),
    # headphones
    tube([[-.085, 0, 0], [-.08, .06, .03], [-.03, .1, .05], [.03, .1, .05], [.08, .06, .03], [.085, 0, 0]], .008, INK, -.5, .8, -.2), *[cyl(.075, .035, -.5 + sx * .085, .765, -.2, ORANGE, turn=[0, 0, 90]) for sx in (-1, 1)]]
chair = [
    b(.5, .09, .48, 0, .41, 0, "radio_orange", .042), hit(.48, .48, .46, 0, 0, 0), b(.44, .4, .08, 0, .62, -.235, "radio_orange", .038, [-9, 0, 0]), b(.46, .42, .03, 0, .61, -.272, W, .014, [-9, 0, 0]),
    b(.06, .3, .02, 0, .42, -.265, "chrome", .006, [-9, 0, 0]), b(.4, .02, .4, 0, .395, 0, "metal_dark", .008), cyl(.05, .3, 0, .11, 0, "chrome"), cyl(.08, .06, 0, .08, 0, "plastic_black"),
    *[b(.04, .03, .28, .14 * math.sin(math.radians(a)), .07, .14 * math.cos(math.radians(a)), "chrome", .012, [0, a, 0]) for a in range(0, 360, 72)],
    *[sph(.055, .055, .055, .275 * math.sin(math.radians(a)), .002, .275 * math.cos(math.radians(a)), "plastic_black", 10) for a in range(0, 360, 72)],
]
typewriter = [
    b(.4, .055, .3, 0, .012, -.06, ORANGE, .022), hit(.4, .1, .36, 0, 0, 0), *[cyl(.028, .014, x, 0, z, "plastic_black") for x in (-.16, .16) for z in (-.16, .13)],
    b(.38, .035, .17, 0, .034, .085, ORANGE, .016, [24, 0, 0]), b(.3, .02, .13, 0, .05, .08, INK, .006, [27, 0, 0]),
    *[b(.075, .085, .17, sx * .16, .05, -.08, ORANGE, .024) for sx in (-1, 1)], b(.26, .06, .02, 0, .05, -.165, ORANGE, .008), b(.26, .035, .05, 0, .085, .002, ORANGE, .014),
    b(.24, .02, .12, 0, .06, -.06, "metal_dark"), *[b(.0025, .012, .07, -.075 + i * .0107, .09, -.045, ALU) for i in range(15)], *[cyl(.055, .008, sx * .085, .1, -.06, "metal_dark") for sx in (-1, 1)],
    b(.11, .014, .003, 0, .096, .0275, "#e8dcc0 r0.4", .001), b(.13, .008, .016, -.006, .038, .148, INK, .003), b(.4, .02, .01, 0, .012, .09, "chrome", .003) | {"at": [0, .014, .125]},
]
phone = [
    prism([[-.1, 0], [.1, 0], [.1, .035], [-.1, .075]], .2, 0, .006, 0, ORANGE, turn=[0, 90, 0]), hit(.2, .06, .2, 0, 0, 0), b(.21, .008, .21, 0, 0, 0, "plastic_black", .003),
    *[b(.035, .022, .035, -.055, .066 + (.0 if z > 0 else .0), z, ORANGE, .008) for z in (-.055, .055)],
    *[b(.016, .008, .014, .012 + c * .024, .073 - r * .0045, -.045 + r * .022, "#efe6cc r0.5", .002, [11, 0, 0]) for r in range(4) for c in range(3)],
    *[b(.013, .008, .012, -.012 + i * .02, .052, .066, AMBER if i == 3 else "#efe6cc r0.5", .002, [11, 0, 0]) for i in range(5)],
    tube([[-.1, .03, .06], [-.13, .008, .08], [-.15, .012, .04], [-.17, .006, .0], [-.15, .01, -.05], [-.1, .02, -.07]], .005, INK),
]
cabinet = [s(.48, 1.3, .52, 0, 0, 0, TEAL, .01), b(.5, .02, .54, 0, 1.3, 0, W, .006), b(.46, .05, .02, 0, .01, .25, "plastic_black")]
cabinet_tops = {
    "a": cabinet + [b(.34, .2, .26, 0, 1.32, 0, "#b08a58 r0.9", .008), b(.345, .02, .265, 0, 1.44, 0, "#d8c49a r0.6")],
    "b": cabinet + [b(.3, .05, .22, -.03, 1.32, 0, ORANGE, .005), b(.28, .04, .22, -.02, 1.37, .01, CREAM, .005, [0, 7, 0]), b(.29, .045, .21, -.03, 1.41, 0, "#6a3a22 r0.6", .005, [0, -4, 0])],
    "c": cabinet + [lathe([[0, 0], [.07, 0], [.1, .06], [.105, .15], [.095, .15], [.09, .06], [0, .05]], 0, 1.32, 0, ORANGE), cyl(.18, .01, 0, 1.44, 0, "#2a1c12 r0.95"),
                    *[tube([[0, 0, 0], [.07 * math.sin(a), .12 + .03 * (i % 3), .07 * math.cos(a)], [.19 * math.sin(a), .13 + .04 * (i % 2), .19 * math.cos(a)], [.26 * math.sin(a), .02 + .05 * (i % 3), .26 * math.cos(a)]], .006, "plant", 0, 1.45, 0, 5) for i, a in enumerate(math.radians(q * 40) for q in range(9))],
                    *[sph(.07, .012, .035, (.21) * math.sin(a), 1.55 + .02 * (i % 2), .21 * math.cos(a), "plant", 8) for i, a in enumerate(math.radians(q * 40) for q in range(9))]],
}
dead_sign = [b(.72, .7, .03, 0, -.35, -.005, W, .014), b(.66, .64, .008, 0, -.32, .016, "#1a3c3e r0.5", .003), b(.56, .3, .014, 0, -.13, .02, INK, .005),
             *[tube([[(i - 1) * .17 + dx, 0, 0], [(i - 1) * .17 + dx, .016, .012], [(i - 1) * .17 + dx, 0, .024]], .003, "chrome", 0, .148, .026, 6) for i in range(3) for dx in (-.04, .04)], b(.6, .006, .004, 0, .27, .021, ORANGE)]
cork = [b(2.3, 1.06, .03, 0, 0, .015, W, .01), b(2.2, .96, .012, 0, .05, .032, "#b08a58 r0.95"), *[b(w, h, .002, x, y, .0385, m, None, [0, 0, a]) for w, h, x, y, m, a in
        ((.17, .12, -.95, .75, "#c8b48a r0.8", 4), (.1, .1, -.34, .82, "#e8d890 r0.8", -6), (.2, .14, .97, .7, "#a8b4a0 r0.8", 3), (.12, .17, .95, .3, PAPER, -4), (.09, .06, .38, .16, "#d89060 r0.8", 8), (.13, .09, -.95, .2, "#d8c49a r0.8", 5))],
        *[sph(.013, .013, .013, x, y, .044, m, 8) for x, y, m in ((-.95, .855, ORANGE), (-.34, .905, TEAL), (.97, .825, "#c89030 r0.4"), (.95, .455, ORANGE), (.38, .21, TEAL), (-.95, .275, "#c89030 r0.4"))]]
credenza = [s(2.1, .56, .42, 0, .12, 0, W, .012), b(2.14, .025, .45, 0, .68, 0, W, .008), *[b(.5, .5, .014, -.78 + i * .52, .15, .212, [TEAL, CREAM, CREAM, TEAL][i], .006) for i in range(4)], *[cyl(.03, .014, -.78 + i * .52 + (.19 if i % 2 == 0 else -.19), .4, .224, BRASS, turn=flat) for i in range(4)],
            *[cyl(.03, .12, x, 0, z, "chrome") for x in (-.95, .95) for z in (-.15, .15)],
            # A hot plate with a pot, a stack of cups, a bowl of sugar
            b(.24, .05, .26, .72, .705, 0, CREAM, .012), cyl(.17, .008, .72, .755, 0, "metal_dark"), sph(.012, .012, .012, .81, .72, .13, "#ff8030 g2", 8),
            lathe([[0, 0], [.075, 0], [.088, .03], [.08, .09], [.05, .125], [.052, .15], [.046, .15], [.044, .126], [0, .124]], .72, .764, 0, "#3a1c0c r0.08 a0.8"), cyl(.108, .02, .72, .878, 0, ORANGE), tube([[.05, .1, 0], [.12, .1, 0], [.125, .03, 0], [.085, .02, 0]], .008, INK, .72, .764, 0),
            *[cyl(.075, .075, .42, .705 + i * .028, .02, CREAM) for i in range(3)], lathe([[0, 0], [.04, 0], [.05, .03], [.045, .06], [0, .062]], .27, .705, -.02, TEAL)]
basket = [lathe([[0, 0], [.11, 0], [.14, .33], [.146, .33], [.146, .342], [.132, .342], [.104, .012], [0, .012]], 0, 0, 0, "metal_dark"), hit(.26, .32, .26, 0, 0, 0), lathe([[.139, .3], [.147, .3], [.148, .325], [.141, .325]], 0, 0, 0, ORANGE)]
ashtray = [lathe([[0, 0], [.07, 0], [.082, .012], [.08, .03], [.066, .03], [.056, .01], [0, .009]], 0, 0, 0, "#8a5a18 r0.12"), cyl(.075, .003, 0, .01, 0, "#8a847a r0.95"), cyl(.007, .055, .03, .0, .006, PAPER, turn=[0, 20, -78]) | {"at": [.028, .004, .006]},
           *[cyl(.008, .02, x, .012, z, "#c8a070 r0.8", turn=[80, a, 0]) for x, z, a in ((-.02, .015, 30), (-.01, -.025, 110), (.012, .03, 200))]]
lampbase = [cyl(.17, .018, 0, 0, 0, ORANGE), lathe([[.03, 0], [.024, .05], [.02, .14], [.022, .3], [0, .3]], 0, .012, 0, CREAM), sph(.07, .07, .07, 0, .255, 0, "#ffe0a0 g2.2")]
blind = [b(2.84, .06, .09, 0, 2.63, 0, W, .01), tube([[1.26, -.72, .06], [1.26, 0, .06]], .0025, "#efe6cc r0.7", 0, 2.63, 0, 5), tube([[1.29, -.8, .06], [1.29, 0, .06]], .0025, "#efe6cc r0.7", 0, 2.63, 0, 5), sph(.022, .05, .022, 1.26, 1.87, .06, ORANGE, 8), sph(.022, .05, .022, 1.29, 1.79, .06, ORANGE, 8)]
def trim(length):
    """Walnut boards to waist height and three stripes under the ceiling."""
    n = max(1, round(length / .6)); step = length / n
    return [b(length, .9, .02, 0, 0, .01, W), b(length, .035, .045, 0, .9, .022, W, .006), *[b(.006, .78, .003, -length / 2 + step * i, .1, .0205, "#24140c r0.7") for i in range(1, n)],
            b(length, .11, .006, 0, 2.86, .003, ORANGE), b(length, .045, .006, 0, 2.79, .003, "#c89030 r0.45"), b(length, .045, .006, 0, 2.72, .003, TEAL)]

TRIMS = {"radio_news_trim_w": trim(9.6), "radio_news_trim_sw": trim(6.1), "radio_news_trim_se": trim(8.2), "radio_news_trim_ne": trim(6.7), "radio_news_trim_e": trim(1.7)}

PROPS = {
    "radio_news_teletype": prop(teletype, script="radio/teletype"),
    "radio_news_paper_shelf": prop(paper_shelf),
    "radio_news_world_clock": prop(clock, script="radio/world_clocks", merge=True),
    "radio_news_weather_desk": prop(weather, script="radio/weather_desk"),
    "radio_news_scanner": prop(scanner, script="radio/scanner"),
    "radio_news_tape_editor": prop(bench, script="radio/tape_editor"),
    "radio_news_desk_a": prop(desk_a), "radio_news_desk_b": prop(desk_b), "radio_news_desk_editor": prop(desk_editor), "radio_news_desk_scan": prop(scan_desk),
    "radio_news_chair": prop(chair, seats=[{"at": [0, .5, 0], "yaw": 0, "size": [.6, 1.1, .6]}]),
    "radio_news_typewriter": prop(typewriter, script="radio/news_typewriter"),
    "radio_news_desk_phone": prop(phone, script="radio/news_phone"),
    **{f"radio_news_cabinet_{k}": prop(v, script="radio/news_cabinet") for k, v in cabinet_tops.items()},
    "radio_news_dead_air_sign": prop(dead_sign, script="radio/news_sign"),
    "radio_news_corkboard": prop(cork), "radio_news_credenza": prop(credenza),
    "radio_news_wastebasket": prop(basket, script="radio/news_basket", merge=True),
    "radio_news_ashtray": prop(ashtray, script="radio/news_ashtray"),
    "radio_news_coffee": prop([], script="radio/news_cup"),
    "radio_news_mushroom_lamp": prop(lampbase, script="radio/news_lamp", merge=True),
    "radio_news_blinds": prop(blind, script="radio/news_blinds"),
    "radio_news_sheet": prop([], script="radio/news_sheet"), "radio_news_post": prop([b(.34, 3.4, .05, 0, 0, .025, W, .008), b(.36, .16, .06, 0, 0, .03, W, .008)]),
    "radio_news_letters": prop([], script="radio/news_letters"),
    **{k: prop(v) for k, v in TRIMS.items()},
}

SOUTH = -5.1; EAST = -4.1; WEST = -19.85; NORTH = -14.85
D = .75  # the height of a desk
def doc(id, name, x, z, yaw, y, **k): return P("news_" + id, "document", x, z, yaw, y, text="radio_news/" + name, **k)
clocks = [("honolulu", 0), ("new_york", 1), ("here", 90), ("london", 2), ("nairobi", 3), ("tokyo", 4), ("nameless", 91)]
PLACES = [
    P("news_trim_w", "radio_news_trim_w", WEST, -9.95, 90),
    P("news_trim_sw", "radio_news_trim_sw", -16.7, SOUTH, 180), P("news_trim_se", "radio_news_trim_se", -8.3, SOUTH, 180),
    P("news_trim_ne", "radio_news_trim_ne", EAST, -11.4, -90), P("news_trim_e", "radio_news_trim_e", EAST, -6.0, -90),
    *[P(f"news_blinds_{i+1}", "radio_news_blinds", x, NORTH + .1, 0, start=st) for i, (x, st) in enumerate(((-18, 0), (-15, 0), (-12, 2), (-9, 0), (-6, 1)))],
    # South wall, east of the door: the wire and the clocks
    P("news_teletype_city", "radio_news_teletype", -10.55, -5.52, 180, by_itself=True), P("news_teletype_far", "radio_news_teletype", -9.55, -5.52, 180, first=9, plate="ALL OTHER PLACES"),
    P("news_paper_shelf", "radio_news_paper_shelf", -7.7, -5.33, 180), P("news_basket_wire", "radio_news_wastebasket", -8.93, -5.36, 180),
    *[P(f"news_clock_{n}", "radio_news_world_clock", -5.82 - i * .88, SOUTH - .04, 180, 2.2, place=v) for i, (n, v) in enumerate(clocks)],
    doc("clocks_memo", "clocks_memo", -7.05, -5.38, 180, .815),
    # South wall, west of the door
    P("news_corkboard", "radio_news_corkboard", -17.4, SOUTH, 180, 1.12), P("news_credenza", "radio_news_credenza", -17.4, -5.36, 180),
    doc("clip_marrow", "clip_marrow", -17.25, SOUTH - .045, 180, 1.78, standing=True), doc("clip_dog", "clip_dog", -16.78, SOUTH - .045, 180, 1.8, standing=True),
    doc("clip_crowd", "clip_crowd", -17.75, SOUTH - .045, 180, 1.76, standing=True), doc("line_four", "line_four", -17.45, SOUTH - .045, 180, 1.42, standing=True),
    doc("postcard", "postcard", -16.95, SOUTH - .045, 180, 1.46, standing=True),
    doc("rundown", "rundown", -15.1, SOUTH - .035, 180, 1.55, standing=True, fixed=True),
    P("news_coffee_pot_cup", "radio_news_coffee", -17.55, -5.32, 0, .705), P("news_coffee_desk", "radio_news_coffee", -12.45, -10.35, 40, D),
    # West wall
    P("news_bench", "radio_news_tape_editor", WEST + .45, -10, 90), doc("cut_sheet", "cut_sheet", -19.05, -10.62, 90, .873),
    P("news_scan_desk", "radio_news_desk_scan", WEST + .44, -13.3, 90), P("news_scanner", "radio_news_scanner", WEST + .3, -13.3, 90, D), P("news_scan_chair", "radio_news_chair", -18.6, -13.3, -105),
    P("news_cabinet_1", "radio_news_cabinet_a", WEST + .3, -7.75, 90, labels="A-C|CORRECTIONS|D-F|G-I", inside="|radio_news/corrections||"),
    P("news_cabinet_2", "radio_news_cabinet_b", WEST + .3, -7.23, 90, labels="PAYROLL|J-L|STYLE|M-P", inside="radio_news/payroll||radio_news/style_guide|"),
    P("news_cabinet_3", "radio_news_cabinet_c", WEST + .3, -6.71, 90, labels="YESTERDAY|TODAY|TOMORROW|Q-Z", inside="||tomorrow|"),
    P("news_dead_air_sign", "radio_news_dead_air_sign", WEST + .04, -7.23, 90, 2.1),
    # Desks in the middle
    P("news_desk_1", "radio_news_desk_a", -13.1, -10.2, 0), P("news_desk_2", "radio_news_desk_b", -11.45, -10.2, 0),
    P("news_desk_3", "radio_news_desk_b", -13.1, -11.02, 180), P("news_desk_4", "radio_news_desk_a", -11.45, -11.02, 180),
    P("news_chair_1", "radio_news_chair", -13.15, -9.45, 168), P("news_chair_2", "radio_news_chair", -11.4, -9.4, 205),
    P("news_chair_3", "radio_news_chair", -13.0, -11.8, 14), P("news_chair_4", "radio_news_chair", -11.45, -11.75, -10),
    P("news_typewriter_1", "radio_news_typewriter", -13.1, -10.18, 0, D), P("news_typewriter_4", "radio_news_typewriter", -11.45, -11.04, 180, D),
    P("news_phone_2", "radio_news_desk_phone", -11.75, -10.1, 12, D), P("news_phone_3", "radio_news_desk_phone", -12.8, -11.1, 170, D, first=2),
    P("news_ashtray", "radio_news_ashtray", -11.3, -9.95, 0, D), P("news_basket", "radio_news_wastebasket", -14.15, -9.75, 0),
    # The editor
    P("news_desk_editor", "radio_news_desk_editor", -7.6, -11.4, 90), P("news_chair_editor", "radio_news_chair", -6.85, -11.35, -96),
    P("news_typewriter_editor", "radio_news_typewriter", -7.5, -11.4, 90, D, haunted=True), P("news_lamp", "radio_news_mushroom_lamp", -7.75, -10.95, 90, D), P("news_phone_editor", "radio_news_desk_phone", -7.4, -11.82, 80, D, first=4),
    P("news_sheet", "radio_news_sheet", -13.6, -9.95, 6, D + .003, number=4), P("news_sheet_editor", "radio_news_sheet", -7.35, -11.05, 95, D + .017, number=11),
    P("news_post", "radio_news_post", -8, SOUTH, 180),
    # Weather
    P("news_weather", "radio_news_weather_desk", EAST, -11.8, -90),
    P("news_letters", "radio_news_letters", -12.4, 0, 180) | {"id": "news_letters", "at": [-16.7, SOUTH - .02], "y": 2.48, "set": {"text": "THE NIGHT DESK", "height": .24, "color": "b8532a"}},
]
LIGHTS = [Lt("news_west", -17.4, -9.9, 3.35, (1.2, .3), 2, 7, "#ffd9a8", yaw=90), Lt("news_middle", -12.3, -10.4, 3.35, (1.2, .3), 2, 7, "#ffd9a8"),
          Lt("news_wire", -8.2, -6.9, 3.35, (1.2, .3), 1.7, 6, "#ffd9a8"), Lt("news_weather", -6.0, -11.6, 3.35, (1.2, .3), 1.8, 6, "#ffd9a8", yaw=90)]
def V(n, x, z, yaw, pitch=-6, y=1.67, **k): return {"name": "radio_news_" + n, "level": 52, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def S(n, node, **k): return {"name": "radio_news_" + n, "level": 52, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", **k}
VIEWS = [V("door", -13, -5.7, 0), V("west", -11, -8, 100), V("southeast", -14.5, -11.8, -135), V("east", -10.5, -8.2, -65), V("drama", -4.8, -7.4, 80), V("corner", -14.6, -8.2, 150, -8),
         V("desks", -10.2, -8.9, 40, -22), V("bench", -17.6, -10, 90, -8), V("wire", -10.05, -7.0, 180, -8), V("cabinets", -18.3, -7.2, 90, -8),
         V("sheet", -13.6, -9.75, 0, -78, 1.25), V("corner_ne", -7.8, -9.6, -50, -12), S("station_bench", "NewsBench"), S("station_map", "NewsWeather"), S("station_scanner", "NewsScanner"), S("station_teletype", "NewsTeletypeCity"), S("station_typewriter", "NewsTypewriter1"), S("station_clock", "NewsClockHere")]
