"""The control room and the observatory, and the dish, the solar array and the floodlights outside.

`net` must stay the first prop, because the others ask it for the state of things. Machines have
their cases here and their working parts in game/props/moon/control_*.gd. The consoles share one
shape, which control_deck.gd's panel lies on.
"""
from moon_kit import *

CASTER = "#1a1c1c r0.5"


def chair():
    boxes = [cyl(.05, .3, 0, .1, 0, ALUMINUM), cyl(.11, .03, 0, .375, 0, CHARCOAL)]
    for i in range(5):
        a = math.tau * i / 5 + .3
        boxes += [tube([[0, .11, 0], [math.sin(a) * .27, .075, math.cos(a) * .27]], .016, ALUMINUM), sph(.055, .055, .055, math.sin(a) * .27, 0, math.cos(a) * .27, CASTER, 10)]
    return prop([*boxes, hit(.46, .48, .44, 0, 0, 0)], script="moon/control_chair", seats=[{"at": [0, .5, 0], "yaw": 0, "size": [.6, 1.05, .58]}])


def console(script, *more):
    # The side, from the front of the desk up the sloping panel and over the back. x is toward the back.
    side = [(-.14, 0), (-.14, .66), (-.42, .70), (-.44, .715), (-.44, .74), (-.42, .752), (-.14, .762), (.19, 1.085), (.22, 1.1), (.36, 1.1), (.38, 1.08), (.38, 0)]
    cheek = [(-.18, 0), (-.18, .64), (-.46, .69), (-.47, .76), (-.15, .80), (.17, 1.115), (.40, 1.125), (.41, 0)]
    boxes = [prism(side, 1.44, 0, 0, 0, SAGE, [0, 90, 0]), *[prism(cheek, .035, x, 0, 0, ENAMEL, [0, 90, 0]) for x in (-.735, .735)],
             b(1.3, .1, .02, 0, 0, .15, CHARCOAL), b(1.3, .44, .012, 0, .16, .145, SAGE_DARK),
             *[b(.008, .4, .02, x, .18, .146, ALUMINUM) for x in (-.33, 0, .33)],
             b(1.42, .012, .02, 0, .748, .425, ALUMINUM), # The edge of the desk
             b(1.36, .5, .012, 0, .3, -.387, SAGE_DARK), *[b(1.2, .012, .02, 0, .36 + i * .06, -.392, CHARCOAL) for i in range(6)], # Slots in the back
             s(1.5, .74, .56, 0, 0, -.1, "none"), s(1.5, .3, .3, 0, .74, -.2, "none"), s(1.44, .1, .3, 0, .65, .28, "none"), *more]
    return prop(boxes, script=script)


def cup(x, y, z, mat=PAPER):
    return [cyl(.105, .001, x + .11, y, z - .03, "#7a5a3c r0.8"), cyl(.095, .0014, x + .11, y, z - .03, SAGE), # A ring from the last one
            lathe([(0, 0), (.036, 0), (.042, .01), (.042, .09), (.038, .09), (.037, .012), (0, .012)], x, y, z, mat, 20), cyl(.074, .002, x, y + .068, z, "#3a2316 r0.2"),
            tube([[.04, .072, 0], [.066, .066, 0], [.068, .036, 0], [.04, .024, 0]], .006, mat, x, y, z)]


def headset(x, y, z):
    arch = [[math.cos(math.pi * i / 10) * .078, math.sin(math.pi * i / 10) * .02 + .012, -math.sin(math.pi * i / 10) * .11] for i in range(11)]
    return [tube(arch, .006, CHARCOAL, x, y, z), *[lathe([(0, 0), (.034, 0), (.036, .012), (.028, .03), (0, .03)], x + o, y, z, m, 16) for o in (-.078, .078) for m in (BLACK,)],
            tube([[.078, .02, 0], [.09, .03, .06], [.05, .016, .11]], .003, ALUMINUM, x, y, z), sph(.018, .014, .018, x + .05, y + .009, z + .11, ORANGE, 10),
            tube([[-.078, .012, 0], [-.12, .006, .05], [-.06, .006, .1], [-.14, .006, .13]], .003, CHARCOAL, x, y, z)]


def papers(x, y, z, turn=8): return [b(.21, .012, .28, x, y, z, PAPER, turn=[0, turn, 0]), b(.21, .002, .28, x + .02, y + .012, z + .01, "#e0d9c0 r0.9", turn=[0, turn - 11, 0])]


def desk(w, d, h=.74, top=ENAMEL):
    """A bench with rounded legs and a drawer front."""
    return [b(w, .035, d, 0, h - .035, 0, top, .015), b(w - .02, .012, d - .02, 0, h - .05, 0, ALUMINUM), *[lathe([(0, 0), (.014, 0), (.024, h - .05), (0, h - .05)], x * (w / 2 - .07), 0, z * (d / 2 - .07), ALUMINUM, 12) for x in (-1, 1) for z in (-1, 1)],
            b(.42, .13, d - .1, w / 2 - .32, h - .18, 0, SAGE, .012), b(.16, .015, .02, w / 2 - .32, h - .12, d / 2 - .04, ORANGE, .006), s(w, h - .02, d, 0, 0, 0, "none")]


def radio():
    f = .17
    slits = [b(.17, .006, .006, .24, .84 + i * .016, f + .002, CHARCOAL) for i in range(8)]
    return prop([
        *desk(2.1, .7), s(.96, .48, .34, -.02, .74, 0, "none"), s(.62, .48, .34, .76, .74, 0, "none"),
        b(.96, .48, .34, -.02, .742, 0, SAGE, .045), b(.92, .435, .02, -.02, .766, f - .012, ENAMEL, .009), *[lathe([(0, 0), (.02, 0), (.017, .02), (0, .02)], x, .74, z, BLACK, 12) for x in (-.4, .36) for z in (-.1, .1)],
        b(.62, .33, .008, -.17, .848, f - .004, CHARCOAL), *slits,
        *[cyl(.008, .012, x, .75 + .01, f + .002, STEEL, turn=[90, 0, 0]) for x in (-.44, .4)],
        b(.62, .48, .32, .76, .742, 0, SAGE, .045), b(.585, .44, .02, .76, .762, f - .022, ALUMINUM, .009), # The tape deck
        *[b(.045, .022, .02, .60 + i * .06, .775, f - .006, m, .006) for i, m in enumerate((ENAMEL, ENAMEL, ORANGE, ENAMEL, ENAMEL))], b(.09, .05, .03, .755, .845, f - .004, CHARCOAL, .01),
        *headset(-.32, .742, .28), *cup(.36, .742, .26), *papers(.06, .742, .275, -6), b(.012, .008, .17, .2, .755, .27, "#d8a92c r0.5", turn=[0, 24, 0]),
        tube([[-.5, 1.21, -.1], [-.5, 1.5, -.12], [-.51, 1.72, -.13]], .004, ALUMINUM), sph(.02, .02, .02, -.51, 1.71, -.13, ORANGE, 10),
    ], script="moon/control_radio")


def teletype():
    body = [(-.24, 0), (.24, 0), (.25, .1), (.25, .2), (.02, .22), (-.1, .30), (-.24, .30)]
    return prop([
        b(.5, .56, .44, 0, .12, 0, SAGE, .03), b(.46, .5, .01, 0, .15, .218, SAGE_DARK), *[cyl(.04, .12, x, 0, z, ALUMINUM) for x in (-.2, .2) for z in (-.16, .16)], b(.18, .02, .02, 0, .52, .226, ORANGE, .008),
        prism([(-.26, 0), (-.26, .30), (-.19, .33), (-.05, .33), (.03, .27), (.2, .23), (.2, 0)][::-1], .52, 0, .68, 0, ENAMEL, [0, -90, 0]),
        prism([(.18, 0), (.18, .11), (.42, .07), (.42, 0)], .44, 0, .68, 0, SAGE_DARK, [0, -90, 0]),
        b(.3, .035, .05, 0, .955, .0, CHARCOAL, .012), cyl(.05, .3, 0, .805, -.02, BLACK, turn=[0, 0, -90]), *[cyl(.07, .02, x, .955, -.02, ORANGE, turn=[0, 0, 90]) for x in (-.17, .19)],
        cyl(.13, .24, 0, .835, -.14, PAPER, turn=[0, 0, 90]), b(.4, .028, .012, 0, .892, .2, CHARCOAL, .004),
        s(.52, 1.0, .5, 0, 0, 0, "none"), s(.46, .08, .2, 0, .7, .32, "none"),
    ], script="moon/control_teletype")


def television():
    return prop([
        b(.86, .56, .46, 0, .81, 0, ENAMEL, .09), b(.80, .50, .03, 0, .84, .225, CHARCOAL, .012), b(.62, .47, .03, -.09, .855, .238, BLACK, .06), b(.17, .44, .012, .29, .87, .25, ENAMEL, .005),
        cyl(.05, .02, 0, 1.36, 0, CHARCOAL), tube([[0, 1.37, 0], [-.3, 1.86, -.06]], .005, ALUMINUM), tube([[0, 1.37, 0], [.24, 1.9, .02]], .005, ALUMINUM), sph(.02, .02, .02, -.3, 1.85, -.06, ORANGE, 10), sph(.02, .02, .02, .24, 1.89, .02, ORANGE, 10),
        # A trolley
        *[tube([[x * .33, .8, z * .16], [x * .4, .06, z * .24]], .016, ALUMINUM) for x in (-1, 1) for z in (-1, 1)], b(.78, .025, .5, 0, .785, 0, WALNUT, .01), b(.74, .02, .48, 0, .3, 0, WALNUT, .008), *[sph(.06, .06, .05, x * .4, 0, z * .24, CASTER, 10) for x in (-1, 1) for z in (-1, 1)],
        *papers(-.14, .32, 0, 14), b(.24, .06, .18, .2, .32, 0, SAGE, .012), # The tapes nobody has labeled
        s(.86, 1.36, .5, 0, 0, 0, "none"),
    ], script="moon/control_television")


def computer():
    f = .34
    doors = [b(.92, 1.92, .012, -.48, .1, f - .004, ENAMEL, .005), b(.94, 1.92, .012, .48, .1, f - .004, ENAMEL, .005)]
    return prop([
        b(1.94, 1.98, .66, 0, .06, 0, SAGE, .04), b(1.84, .07, .56, 0, 0, 0, CHARCOAL), *doors, b(1.9, .05, .02, 0, 2.0 - .02, f - .004, ORANGE, .008),
        b(.90, .84, .01, -.47, 1.0, f + .002, CHARCOAL, .004), b(.62, .3, .01, .52, 1.37, f - .001, CHARCOAL, .004),
        *[b(.8, .012, .01, -.47, .24 + i * .055, f + .002, SAGE_DARK) for i in range(10)], *[b(.8, .012, .01, .48, .24 + i * .055, f + .002, SAGE_DARK) for i in range(10)],
        b(.34, .16, .06, .52, .93, f + .01, SAGE, .015), b(.1, .018, .03, .88, .6, f + .01, ALUMINUM, .006), b(.1, .018, .03, -.08, .6, f + .01, ALUMINUM, .006),
        b(.5, .16, .3, -.5, 2.04, 0, CHARCOAL, .02), *[b(.30, .34, .22, .3 + i * .33, 2.04, -.05, m, .01) for i, m in enumerate(("#8a7a58 r0.9", "#9a8a66 r0.9"))], # Cartons of cards
        s(1.94, 2.04, .66, 0, 0, 0, "none"),
    ], script="moon/control_computer")


def board():
    return prop([b(1.6, 1.06, .02, 0, -.53, .01, "school_cork"), *[b(1.66, .035, .035, 0, y, .016, ALUMINUM, .008) for y in (-.55, .515)], *[b(.035, 1.04, .035, x, -.52, .016, ALUMINUM, .008) for x in (-.812, .812)]], script="moon/control_board")


def plot():
    return prop([b(3.76, 1.98, .02, 0, -.99, .01, SAGE_DARK), *[b(3.84, .05, .05, 0, y, .025, ALUMINUM, .012) for y in (-1.02, .97)], *[b(.05, 2.0, .05, x, -1.0, .025, ALUMINUM, .012) for x in (-1.895, 1.895)], b(.04, 1.9, .03, .09, -.95, .02, ALUMINUM, .008),
                 b(3.5, .05, .12, 0, 1.0, .07, ENAMEL, .015), b(3.4, .012, .06, 0, .99, .08, "#fff3d8 g0.8"), b(3.7, .03, .09, 0, -1.05, .06, ALUMINUM, .01), *[cyl(.014, .09, -1.5 + i * .11, -1.02, .065, m, turn=[0, 0, 90]) for i, m in enumerate((ORANGE, "#26304a r0.5", CHARCOAL))]],
                script="moon/control_plot")


def telescope():
    return prop([
        lathe([(0, 0), (.44, 0), (.44, .05), (.36, .09), (.23, .16), (.19, .5), (.17, 1.2), (.2, 1.26), (.2, 1.36), (0, 1.36)], 0, 0, 0, SAGE, 36), *[cyl(.05, .03, math.sin(a) * .39, .05, math.cos(a) * .39, STEEL) for a in [math.tau * i / 8 for i in range(8)]],
        lathe([(0, 0), (.24, 0), (.24, .07), (0, .07)], 0, 1.2, 0, ORANGE, 36), cyl(.28, .1, 0, 1.36, 0, ALUMINUM),
        *[prism([(-.13, 0), (.13, 0), (.07, .42), (-.07, .42)], .05, x, 1.44, 0, ENAMEL, [0, 90, 0]) for x in (-.24, .24)], b(.54, .06, .26, 0, 1.42, 0, ENAMEL, .02),
        b(.13, .22, .1, .3, .99, -.12, SAGE, .02), tube([[.3, 1.0, -.1], [.26, .7, -.06], [.2, .5, 0]], .01, CHARCOAL),
        cyl(3.9, .008, 0, 0, 0, "#59615d r0.7"), s(.5, 1.5, .5, 0, 0, 0, "none"),
    ], script="moon/control_telescope")


def bench():
    tray = lambda x, m: [b(.42, .02, .32, x, .902, .02, m, .008), *[b(.42, .055, .014, x, .902, .02 + z, m, .006) for z in (-.16, .16)], *[b(.014, .055, .32, x + o, .902, .02, m, .006) for o in (-.205, .205)], b(.39, .002, .29, x, .932, .02, "#3a3d38 r0.05 a0.55")]
    bottles = [(-.02, .3, "#5c3420 r0.15"), (.12, .26, "#5c3420 r0.15"), (.24, .22, "#dfe2dc r0.3")]
    return prop([
        *desk(2.3, .66, .9), *tray(-.72, ENAMEL), *tray(-.24, "#c9a08a r0.4"), *tray(.24, SAGE),
        *[lathe([(0, 0), (.045, 0), (.045, h * .65), (.016, h * .8), (.016, h * .93), (.022, h * .93), (.022, h), (0, h)], .72 + x, .9, .02, m, 16) for x, h, m in bottles], cyl(.13, .02, .66, .9, .2, ALUMINUM),
        *[tube([[x, .9, -.29], [x, 1.8, -.29], [x, 1.8, -.09]], .012, ALUMINUM) for x in (-1.06, 1.06)], lathe([(0, 0), (.09, 0), (.05, .11), (0, .11)], .86, 1.40, -.13, CHARCOAL, 20), tube([[.86, 1.5, -.13], [.86, 1.7, -.2], [1.06, 1.72, -.29]], .008, CHARCOAL),
        b(1.1, .02, .26, -.3, .28, 0, ENAMEL, .008), b(.3, .16, .2, -.6, .3, 0, WALNUT, .01), b(.26, .1, .2, -.1, .3, 0, SAGE, .01),
    ], script="moon/control_bench")


def study():
    books = [(.05, .24, "#4f6256 r0.7"), (.035, .21, "#a84e2a r0.7"), (.06, .26, "#2f3a4a r0.7"), (.04, .22, "#c8b88a r0.8"), (.05, .25, "#6a2a24 r0.7"), (.03, .2, "#8fa392 r0.7")]
    row, x = [], -.68
    for w, h, m in books:
        row += [b(w - .003, h, .17, x + w / 2, .74, -.2, m), b(w - .001, .02, .172, x + w / 2, .74 + h * .75, -.2, "#c9a55a r0.5")]
        x += w
    return prop([*desk(1.5, .64, .74, OAK), *row, b(.02, .14, .16, x + .012, .74, -.2, ALUMINUM), *cup(.6, .742, -.12, SAGE), *papers(.08, .742, .04, 5),
                 # A lamp with a jointed arm
                 cyl(.16, .02, .28, .74, -.2, SAGE_DARK), tube([[.28, .75, -.2], [.34, 1.06, -.22], [.16, 1.25, -.08]], .009, ALUMINUM), lathe([(.085, 0), (.09, 0), (.04, .1), (.02, .12), (.016, .12), (.036, .095)], .14, 1.15, -.06, ORANGE, 20, turn=[14, 0, 0]), sph(.05, .05, .05, .14, 1.16, -.06, "#ffe2ad g2")])


def shelf():
    """Tapes and binders over the radio."""
    row, x = [], -.6
    for i in range(15):
        w, h, m = (.075, .28, [SAGE, SAGE_DARK, ORANGE, "#26304a r0.5"][(i * 7) % 4]) if i < 7 else (.034, .19, [PAPER, "#8a7a58 r0.9", "#d9d2bc r0.8"][i % 3])
        row += [b(w - .004, h, .2, x + w / 2, .02, 0, m, .003), b(w * .6, h * .3, .002, x + w / 2, .02 + h * .5, .1, "#f1eedf r0.9")]
        x += w + (.05 if i == 6 else 0)
    return prop([b(1.3, .022, .26, 0, 0, 0, OAK, .006), *[b(.02, .16, .22, i * .5, -.16, -.01, ALUMINUM) for i in (-1, 1)], *row,
                 *[cyl(.13, .018, .47, .022 + i * .02, 0, m) for i, m in enumerate((ALUMINUM, CHARCOAL, "#4a2f22 r0.5"))], s(1.3, .32, .26, 0, 0, 0, "none")], merge=True)


def cabinet():
    fronts = []
    for row in range(5):
        for col in range(2):
            x, y = -.235 + col * .47, .12 + row * .24
            fronts += [b(.45, .22, .02, x, y, .24, SAGE, .008), b(.1, .034, .006, x, y + .13, .252, PAPER), b(.09, .015, .025, x, y + .06, .26, ALUMINUM, .006)]
    return prop([b(.98, 1.34, .48, 0, .06, 0, SAGE_DARK, .02), b(.9, .06, .4, 0, 0, 0, CHARCOAL), *fronts, s(.98, 1.4, .5, 0, 0, 0, "none")])


def stool():
    return prop([lathe([(0, 0), (.2, 0), (.2, .02), (.05, .05), (.025, .08), (.025, .58), (0, .58)], 0, 0, 0, ALUMINUM, 28), lathe([(0, 0), (.15, 0), (.175, .02), (.175, .055), (.15, .075), (0, .08)], 0, .57, 0, RUST, 28), tube(arc3(.14, .24), .009, ALUMINUM), hit(.3, .6, .3, 0, 0, 0)],
                seats=[{"at": [0, .65, 0], "yaw": 0, "size": [.5, .9, .5]}])


def arc3(r, y): return [[math.cos(math.tau * i / 20) * r, y, math.sin(math.tau * i / 20) * r] for i in range(21)]


def easel(): # The star atlas lies open on it.
    return prop([lathe([(0, 0), (.2, 0), (.2, .02), (.04, .05), (.025, .08), (.025, .92), (0, .92)], 0, 0, 0, ALUMINUM, 24), b(.62, .02, .44, 0, .98, 0, WALNUT, .008, [28, 0, 0]), b(.6, .03, .02, 0, .865, .19, WALNUT, .006, [28, 0, 0]), hit(.5, 1.0, .4, 0, 0, 0)])


def dish():
    return prop([lathe([(0, -.3), (1.1, -.3), (1.1, .12), (.95, .2), (0, .2)], 0, 0, 0, "#c9ccc6 r0.7", 32), lathe([(0, 0), (.42, 0), (.3, .4), (.26, 2.35), (.4, 2.5), (.4, 2.62), (0, 2.62)], 0, .15, 0, "#e4e6e0 r0.55", 28), *[tube([[math.sin(a) * .95, .15, math.cos(a) * .95], [math.sin(a) * .27, 1.9, math.cos(a) * .27]], .035, "#b4b9bb r0.38 m0.75") for a in [math.tau * (i + .5) / 6 for i in range(6)]],
                 cyl(.6, .06, 0, 1.55, 0, ORANGE), b(.2, .3, .3, 0, .8, .36, "#e4e6e0 r0.55", .03), s(1.5, .5, 1.5, 0, -.3, 0, "none"), s(.7, 2.6, .7, 0, .1, 0, "none")], script="moon/control_dish")


def array():
    legs = []
    for x in (-5.4, -.45, .45, 5.4):
        legs += [tube([[x, 1.62, 0], [x, -.25, -.7]], .035, "#b4b9bb r0.38 m0.75"), tube([[x, 1.62, 0], [x, -.25, .7]], .035, "#b4b9bb r0.38 m0.75"), tube([[x, .5, -.41], [x, .5, .41]], .025, "#b4b9bb r0.38 m0.75"), b(.3, .06, .3, x, -.06, -.66, SAGE, .02), b(.3, .06, .3, x, -.06, .66, SAGE, .02), hit(.16, 1.6, .9, x, 0, 0)]
    return prop([*legs, cyl(.1, 1.15, 0, -.2, .2, "#b4b9bb r0.38 m0.75"), b(.5, .08, .5, 0, -.04, .2, SAGE, .02), tube([[-.45, 1.63, 0], [.45, 1.63, 0]], .05, SAGE), hit(.36, 1.3, .3, 0, 0, .2)], script="moon/control_array")


def flood():
    return prop([*[tube([[0, 1.3, 0], [math.sin(a) * .6, -.12, math.cos(a) * .6]], .022, "#b4b9bb r0.38 m0.75") for a in [math.tau * i / 3 for i in range(3)]], cyl(.07, 2.9, 0, .7, 0, "#e4e6e0 r0.55"), cyl(.09, .06, 0, 1.28, 0, ORANGE), b(.1, .2, .1, 0, 3.4, 0, SAGE, .02), hit(.3, 3.4, .3, 0, 0, 0)], script="moon/control_flood")


PROPS = {
    "moon_control_net": prop([], script="moon/control_net"),
    "moon_control_chair": chair(),
    "moon_control_outside": console("moon/control_outside", *cup(-.5, .752, .32), *papers(.35, .752, .3, 7)),
    "moon_control_radar": console("moon/control_radar", *headset(.38, .752, .31), b(.3, .006, .2, -.2, .752, .31, "#dfe6e2 r0.9", turn=[0, -5, 0])),
    "moon_control_antenna": console("moon/control_antenna", *cup(.55, .752, .31, SAGE), *headset(.02, .752, .32)),
    "moon_control_plot": plot(), "moon_control_clocks": prop([], script="moon/control_clocks"),
    "moon_control_radio": radio(), "moon_control_teletype": teletype(), "moon_control_television": television(), "moon_control_computer": computer(), "moon_control_board": board(),
    "moon_control_telescope": telescope(), "moon_control_bench": bench(), "moon_control_study": study(), "moon_control_cabinet": cabinet(), "moon_control_stool": stool(), "moon_control_easel": easel(),
    "moon_control_globe": prop([lathe([(0, 0), (.1, 0), (.1, .015), (.03, .03), (.02, .075), (0, .075)], 0, 0, 0, WALNUT, 24), hit(.2, .3, .2, 0, 0, 0)], script="moon/control_globe"),
    "moon_control_picture": prop([], script="moon/control_picture"),
    "moon_control_shelf": shelf(), "moon_control_dish": dish(), "moon_control_array": array(), "moon_control_flood": flood(),
}


def place():
    picture = lambda id, file, label, w, h, x, y, z, yaw: P(f"control_{id}", "moon_control_picture", x, z, yaw, y=y, picture=file, label=label, width=w, height=h)
    paper = lambda id, text, x, y, z, yaw=0, lying=False: P(id, "document", x, z, yaw, y=y, text="moon_control/" + text, **({} if lying else {"standing": True}))
    seat = lambda id, name, x, z, yaw: P(f"control_chair_{id}", "moon_control_chair", x, z, yaw, owner_name=name)
    return {
        "props": [
            P("control_net", "moon_control_net", 12, 3, y=0),
            # The room looks north, at the plot.
            P("control_plot", "moon_control_plot", 12, -.9, y=1.36), P("control_clocks", "moon_control_clocks", 12, -.9, y=2.655, scale=.8),
            P("control_console_outside", "moon_control_outside", 10.34, 3.1, 14), P("control_console_radar", "moon_control_radar", 12, 2.9), P("control_console_antenna", "moon_control_antenna", 13.66, 3.1, -14),
            seat("lionel", "BRANDYWINE", 10.5, 4.0, 190), seat("ed", "POKORNY", 12.05, 3.85, 176), seat("theo", "LAMB", 13.45, 4.05, 160),
            P("control_radio", "moon_control_radio", 12, 6.52, 180), seat("peg", "SORRELL", 11.85, 5.62, 10),
            P("control_shelf", "moon_control_shelf", 11.45, 6.86, 180, y=1.72),
            P("control_teletype", "moon_control_teletype", 6.42, 2.3, 90), P("control_board", "moon_control_board", 6.11, 4.6, 90, y=1.48),
            paper("control_paper_new", "new_here", 6.135, 1.77, 4.6 - .42, 90), paper("control_paper_count", "chair_count", 6.135, 1.26, 4.6 - .30, 90),
            paper("control_paper_menu", "menu", 6.135, 1.24, 4.6 - .62, 90),
            P("control_television", "moon_control_television", 17.45, 5.95, -118), seat("sam", "ACHTERBERG", 15.75, 5.3, 58), seat("iris", "CALLOWAY", 16.55, 4.45, 27),
            P("control_computer", "moon_control_computer", 17.55, .55, -90), seat("ivy", "IVY", 16.9, 2.55, -108),
            # The observatory
            P("control_telescope", "moon_control_telescope", 15, -6, y=0), P("control_stool", "moon_control_stool", 15.95, -7.35, 0),
            P("control_bench", "moon_control_bench", 17.55, -9.35, -90), P("control_cabinet", "moon_control_cabinet", 12.72, -10.6, 0),
            P("control_study", "moon_control_study", 17.55, -2.9, -90), P("control_globe", "moon_control_globe", 17.5, -2.45, 0, y=.74), P("control_stool_desk", "moon_control_stool", 16.75, -2.95, 90),
            P("control_easel", "moon_control_easel", 13.0, -8.0, 90), paper("control_atlas", "star_atlas", 13.0 + .008, 1.012, -8.0, 90, True),
            picture("mosaic", "lunar_mosaic_1962", "USAF LUNAR WALL MOSAIC, 1962", 1.18, 1.017, 12.98, 1.62, -1.1, 180), picture("earth", "earth_1966", "THE EARTH.  LUNAR ORBITER 1, AUGUST 23, 1966", .95, .755, 12.1, 1.6, -3.2, 90),
            picture("copernicus", "copernicus_1966", "COPERNICUS.  LUNAR ORBITER 2, 1966", .74, .875, 12.1, 1.6, -9.0, 90),
            picture("mars", "mars_1965", "MARS.  MARINER 4, JULY 1965", .52, .49, 16.18, 1.62, -1.1, 180), picture("mars_hand", "mars_by_hand_1965", "THE SAME PLANET, COLORED BY HAND WHILE THEY WAITED", .82, .422, 17.1, 1.62, -1.1, 180),
            # Outside
            O("control_dish", "moon_control_dish", 15, 24), O("control_array", "moon_control_array", -31, -10, -105),
            O("control_flood_east", "moon_control_flood", 10.5, 15.5, 200, lit_by_lamp=True), O("control_flood_west", "moon_control_flood", -10.5, 13.5, 150, lit_by_lamp=False),
        ],
        "lights": [
            # Low, because the room's own lamps have a switch: see control_net.gd.
            Lt("control_glow_plot", 12, -.35, 2.42, (3.4, .1), .35, 4.5, LAMP, panel=False), Lt("control_glow_radio", 12, 6.0, 1.9, (1.0, .2), .25, 3.0, LAMP, panel=False), Lt("control_glow_tube", 7.0, 1.0, H - .3, (.6, .3), .22, 5.0, TUBE, panel=False),
            Lt("control_glow_screen", 16.7, 5.4, 1.3, (.3, .3), .2, 3.0, "#cfe0ff", panel=False),
            Lt("control_desk_lamp", 17.45, -2.85, 1.12, (.12, .12), .7, 4.2, LAMP, panel=False), Lt("control_observatory_light", 13.2, -3.2, H, (1.2, .3), .4, 6.0, TUBE), Lt("control_observatory_far", 14.2, -9.6, H, (1.2, .3), .35, 6.0, TUBE),
        ],
    }


def view(name, at, yaw, pitch=0, **k): return {"name": name, "at": [at[0], at[1] if len(at) > 2 else 1.67, at[-1]], "yaw": yaw, "pitch": pitch, **k}
def using(name, node, **k): return view(name, [0, 0], 0, station=f"Generated/Props/{node}/Station", use=True, **k)


VIEWS = [
    view("room", [6.7, .3], 236, -8), view("back", [17.4, 6.5], 55, -8), view("plot", [12, 1.9], 0, -4), view("consoles", [12, 4.9], 0, -20), view("radio", [12.1, 5.1], 180, -22), view("west", [8.6, 3.6], 88, -8),
    view("tv", [15.4, 4.6], 236, -10), view("computer", [15.6, .9], 266, -4), view("scope", [13.2, -2.2], -25, 6),
    view("darkroom", [15.2, -8.6], 285, -14), view("study", [15.4, -4.4], 235, -10), view("pictures", [15.2, -5.4], 140, 0), view("dish", [10, 1.17, 30], -40, 14), view("array", [-39, 1.17, -8], -75, 4), view("floods", [0, 1.17, 27], 0, 4),
    using("use_radio", "ControlRadio"), using("use_teletype", "ControlTeletype"), using("use_log", "ControlBoard"), using("use_plot", "ControlPlot"), using("use_dish", "ControlConsoleAntenna"), using("use_eyepiece", "ControlTelescope"),
]
