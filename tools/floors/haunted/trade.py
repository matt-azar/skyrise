"""The chapel of the Merrow House, where Josiah wants one last service.

trade_shop.py has the showroom next to it and trade_back.py the back hall. This
file also has the shapes that all three use. The words are in data/haunted_trade.json.
"""
import math
import random

from floor_kit import *

WOOD, BRASS, IRON, SILVER, WAX = "haunted_wood", "haunted_brass", "haunted_iron", "haunted_silver", "haunted_wax"
PLUM, BLACK, GREEN = "haunted_velvet_plum", "haunted_velvet_black", "haunted_velvet_green"
DARK, CARD, GILT, INK = "#1d1512 r0.4", "#e8dfc8 r0.9", "#b08a48 r0.35 m0.8", "#241c18 r0.8"
LILY, LEAF, STONE = "#ebe4d2 r0.75", "#3f5238 r0.85", "haunted_stone"
WARM = "#ffb469"


# --- Shapes


def slab(points, y, h, mat, x=0, z=0):
    """An outline of [x, z] seen from above, `h` thick, standing at y."""
    low, high = min(q[1] for q in points), max(q[1] for q in points)
    deep = high - low
    return prism([[px, high - pz] for px, pz in points], h, x, y + h / 2 - deep / 2, z + (low + high) / 2, mat, turn=[-90, 0, 0])


def side(points, wide, x, mat, z=0):
    """An outline of [z, y] seen from the east, `wide` thick, its middle at x."""
    return prism([[-pz, py] for pz, py in points], wide, x, 0, z, mat, turn=[0, 90, 0])


def turned(h, r, mat, x=0, y=0, z=0, sides=16):
    """A turned leg or post."""
    outline = [[0, 0], [.55, 0], [.7, .04], [.5, .08], [.62, .16], [.95, .26], [.8, .4], [.45, .5], [.42, .54], [.8, .56], [.8, .6], [.45, .62], [.6, .72], [.7, .82], [1, .86], [1, 1], [0, 1]]
    return lathe([[a * r, c * h] for a, c in outline], x, y, z, mat, sides=sides)


def folds(w, h, x, y, z, mat, waves=5, deep=.045, seed=1):
    """Cloth that hangs in folds."""
    dice, n = random.Random(seed), waves * 6
    front = [[-w / 2 + w * i / n, deep * math.sin(math.tau * waves * i / n + dice.uniform(-.25, .25))] for i in range(n + 1)]
    return slab(front + [[px, pz - .012] for px, pz in reversed(front)], y, h, mat, x, z)


def curtains(mat, seed=1, h=2.62):
    """A pair on a pole. The origin is on the floor under the window, on the wall."""
    parts = [cyl(.034, 1.95, 0, h - 1.95 / 2 + .06, .12, BRASS, turn=[0, 0, 90])]
    for way in (-1, 1):
        parts += [folds(.4, h, way * .76, .03, .11, mat, 5, seed=seed + way), sph(.07, .07, .07, way * 1.0, h + .025, .12, BRASS, sides=10)]
        parts += [cyl(.055, .008, way * (.6 + i * .08), h + .035, .12, BRASS, turn=[0, 0, 90]) for i in range(5)]
        parts.append(b(.44, .05, .13, way * .76, 1.05, .11, mat, r=.02))
    scallop = [[-.98 + 1.96 * i / 36, -.0 - .16 * abs(math.sin(math.pi * 3 * i / 36)) + .22] for i in range(37)]
    parts.append(prism(scallop + [[.98, .34], [-.98, .34]], .03, 0, h - .3, .19, mat))
    return prop(parts, merge=True)


def rug(w, d, main, edge, line=GILT):
    parts = [b(w, .008, d, 0, 0, 0, edge), b(w - .16, .009, d - .16, 0, 0, 0, line), b(w - .22, .01, d - .22, 0, 0, 0, main)]
    n = round(w / .05)
    parts += [b(.012, .004, .06, -w / 2 + (i + .5) * w / n, 0, way * (d / 2 + .03), "#8c7a58 r0.95") for i in range(n) for way in (-1, 1)]
    return prop(parts, merge=True)


def flower(x, y, z, tilt, yaw, size=1.0, mat=LILY):
    """A lily's trumpet on the end of its stem."""
    outline = [[0, 0], [.008, .0], [.014, .03], [.02, .06], [.038, .09], [.066, .105], [.05, .1], [.012, .05], [0, .045]]
    return lathe([[r * size, h * size] for r, h in outline], x, y, z, mat, sides=6, turn=[tilt, yaw, 0])


def lilies(count, x, y, z, seed, spread=.2, tall=.42):
    dice, parts = random.Random(seed), []
    for i in range(count):
        a = math.tau * (i + dice.uniform(-.3, .3)) / count
        r, h = spread * dice.uniform(.35, 1), tall * dice.uniform(.7, 1.1)
        top = [math.sin(a) * r, h, math.cos(a) * r]
        parts.append(tube([[0, 0, 0], [top[0] * .4, h * .55, top[2] * .4], top], .004, LEAF, x, y, z, sides=5))
        wilted = dice.random() < .25
        parts.append(flower(x + top[0] * 1.08, y + h - .04, z + top[2] * 1.08, 60 if wilted else 38, math.degrees(a), dice.uniform(.9, 1.25), "#b7a184 r0.85" if wilted else LILY))
        side_a = a + .8
        parts.append(prism([[-.001, 0], [.02, .1], [.012, .24], [0, .3], [-.014, .22], [-.018, .08]], .003, x + math.sin(side_a) * .05, y + h * .15, z + math.cos(side_a) * .05, LEAF, turn=[25, math.degrees(side_a), 0]))
    return parts


def wreath(r, seed=2, mat=LEAF):
    """Flat against a wall, its middle at the origin."""
    dice, parts = random.Random(seed), [tube([[r * math.cos(a), r * math.sin(a) + r, 0] for a in [math.tau * i / 20 for i in range(21)]], .03, "#2c3626 r0.9", 0, -r, .035, sides=6)]
    for i in range(34):
        a = math.tau * i / 34 + dice.uniform(-.06, .06)
        out = r + dice.uniform(-.035, .045)
        parts.append(sph(.034, .1, .02, out * math.cos(a), out * math.sin(a) - .05, .055 + dice.uniform(0, .025), mat, sides=6) | {"turn": [0, 0, rn(math.degrees(a) + dice.uniform(-50, 50))]})
    for way in (-1, 1):
        parts.append(prism([[0, .3], [way * .02, .3], [way * .1, .02], [way * .05, 0], [0, .25]], .006, 0, -r - .28, .08, BLACK))
        parts.append(sph(.12, .07, .04, way * .06, -r - .02, .08, BLACK, sides=8))
    return parts


def cobweb(size=.5):
    """For a corner: the origin is where the two walls and the ceiling meet, and it spreads along +X and down."""
    thread, spokes, parts = "#c9c9c4 r1 a0.22", [], []
    for i in range(6):
        a = math.radians(-90 * i / 5)
        spokes.append([math.cos(a) * size * (.8 + .2 * (i % 2)), math.sin(a) * size * (.8 + .2 * (i % 2)), size * .25])
        parts.append(tube([[0, 0, 0], spokes[-1]], .0012, thread, sides=3))
    for ring in range(1, 6):
        parts.append(tube([[c * ring / 6 for c in q] for q in spokes], .001, thread, sides=3))
    return prop(parts, merge=True)


# --- The chapel


def pew():
    """3.4 m long. People sit facing +Z."""
    long = 3.4
    end = [[.27, 0], [.27, .1], [.23, .16], [.23, .4], [.28, .47], [.29, .56], [.24, .61], [.17, .58], [.1, .56], [-.1, .62], [-.2, .84], [-.23, .95], [-.29, 1.0], [-.36, .97], [-.36, .9], [-.31, .84], [-.33, .16], [-.36, .1], [-.36, 0]]
    parts = []
    for x in (-long / 2, long / 2):
        parts += [side(end, .055, x, WOOD), cyl(.1, .07, x, .885, -.3, WOOD, turn=[0, 0, 90]), cyl(.05, .08, x, .91, -.3, BRASS, turn=[0, 0, 90])]
    parts.append(side(end[1:-1], .035, 0, WOOD))
    parts += [s(long, .04, .46, 0, .4, .01, WOOD, r=.012), b(long - .12, .035, .4, 0, .44, .01, PLUM, r=.015), s(long, .52, .03, 0, .44, -.255, WOOD, turn=[-9, 0, 0]),
              b(long, .05, .06, 0, .93, -.3, WOOD, r=.02), b(long, .09, .03, 0, .3, .18, WOOD)]
    parts += [b(.03, .4, .012, x, .5, -.226, WOOD, turn=[-9, 0, 0]) for x in (-1.35, -.8, -.27, .27, .8, 1.35)]
    parts += [b(long - .1, .02, .1, 0, .62, -.35, WOOD), b(long - .1, .06, .012, 0, .64, -.4, WOOD)] # The book rack.
    dice = random.Random(4)
    for x in (-1.3, -1.12, -.55, .2, .42, 1.05, 1.36):
        parts.append(b(.12, .17, .025, x + dice.uniform(-.03, .03), .64, -.375, dice.choice(["#4a1f26 r0.8", "#1f2630 r0.8", "#2c241c r0.8"]), turn=[-6, 0, dice.uniform(-5, 5)]))
    return prop(parts, script="haunted/trade/pew", merge=True, seats=[{"at": [rn(x), .47, .02], "size": [.62, 1.0, .5]} for x in (-1.3, -.65, 0, .65, 1.3)])


def candelabrum():
    """Shoulder high, for three candles. The script stands them on it."""
    parts = [lathe([[0, 0], [.17, 0], [.175, .02], [.13, .035], [.11, .06], [.05, .09], [.03, .13], [.045, .17], [.022, .22], [.018, .55], [.035, .6], [.035, .63], [.018, .68], [.016, 1.05], [.04, 1.1], [.03, 1.15], [.014, 1.2], [.014, 1.36], [0, 1.36]], 0, 0, 0, BRASS)]
    for way in (-1, 1):
        parts.append(tube([[0, 1.12, 0], [way * .08, 1.05, 0], [way * .17, 1.07, 0], [way * .22, 1.16, 0], [way * .22, 1.26, 0]], .01, BRASS))
        parts.append(tube([[way * .1, 1.055, 0], [way * .07, 1.0, 0], [way * .11, .97, 0], [way * .14, 1.0, 0]], .006, BRASS))
    for x, y in ((-.22, 1.25), (0, 1.35), (.22, 1.25)):
        parts.append(lathe([[0, 0], [.014, 0], [.045, .012], [.05, .022], [.02, .018], [.018, .05], [0, .05]], x, y, 0, BRASS))
    for i in range(3):
        a = math.tau * i / 3
        parts.append(sph(.06, .04, .06, .15 * math.sin(a), 0, .15 * math.cos(a), BRASS, sides=10))
    parts.append(s(.24, 1.1, .24, 0, 0, 0, "none"))
    return prop(parts, script="haunted/trade/candelabrum", merge=True)


def stand_of_lilies(seed):
    parts = [b(.34, .04, .34, 0, 0, 0, WOOD, r=.01), turned(.8, .1, WOOD, y=.04), b(.32, .035, .32, 0, .84, 0, WOOD, r=.012), s(.3, .87, .3, 0, 0, 0, "none")]
    parts.append(lathe([[0, 0], [.06, 0], [.065, .015], [.035, .03], [.045, .06], [.1, .14], [.11, .2], [.075, .27], [.08, .3], [.095, .31], [.08, .305], [.065, .27], [0, .26]], 0, .875, 0, SILVER))
    parts += lilies(13, 0, 1.13, 0, seed, .27, .46)
    dice = random.Random(seed + 9)
    parts += [sph(.05, .006, .03, dice.uniform(-.4, .4), .003, dice.uniform(-.1, .4), "#cfc3a6 r0.9", sides=6) for _ in range(7)] # Fallen petals.
    return prop(parts, merge=True)


def easel():
    parts = [tube([[way * .28, 0, .06], [way * .1, 1.5, -.12]], .014, WOOD) for way in (-1, 1)] + [tube([[0, 0, -.42], [0, 1.46, -.14]], .014, WOOD)]
    parts += [b(.64, .03, .07, 0, .62, .01, WOOD, r=.008), cyl(.02, .5, 0, 1.13, -.09, WOOD, turn=[0, 0, 90]), s(.6, 1.4, .3, 0, 0, -.08, "none")]
    tilt = [-6.5, 0, 0]
    parts += [b(.6, .8, .02, 0, .65, -.025, DARK, turn=tilt, r=.006), b(.54, .74, .004, 0, .68, -.01, CARD, turn=tilt)]
    return prop(parts, script="haunted/trade/service_card", merge=True)


def lectern():
    parts = [b(.56, .06, .46, 0, 0, 0, WOOD, r=.012), b(.48, .05, .38, 0, .06, 0, WOOD, r=.012), s(.34, .9, .26, 0, .11, 0, WOOD, r=.008), b(.4, .04, .32, 0, 1.0, 0, WOOD, r=.012)]
    parts += [b(.05, .8, .03, way * .13, .15, .135, WOOD) for way in (-1, 1)] + [b(.26, .05, .03, 0, y, .135, WOOD) for y in (.15, .9)]
    # A brass moth with its wings out under the desk.
    for way in (-1, 1):
        parts.append(prism([[way * .01, .14], [way * .07, .22], [way * .18, .25], [way * .16, .16], [way * .08, .12]], .012, 0, .45, .14, BRASS))
        parts.append(prism([[way * .01, .12], [way * .08, .11], [way * .11, .04], [way * .06, 0], [way * .01, .06]], .012, 0, .45, .145, BRASS))
    parts.append(sph(.025, .2, .03, 0, .47, .148, BRASS, sides=10))
    # The reader stands behind it, at -Z, and the desk slopes toward them.
    parts += [s(.56, .03, .44, 0, 1.07, -.01, WOOD, turn=[-18, 0, 0]), b(.56, .04, .02, 0, 1.03, -.225, WOOD, turn=[-18, 0, 0])]
    parts += [b(.42, .012, .28, 0, 1.1, -.02, "#4a1f26 r0.7", turn=[-18, 0, 0]), b(.19, .02, .26, -.1, 1.105, -.02, CARD, turn=[-18, 0, 3]), b(.19, .02, .26, .1, 1.105, -.02, CARD, turn=[-18, 0, -3])]
    parts += [folds(.3, .34, 0, .74, .19, PLUM, 4, .012, 3), b(.32, .012, .2, 0, 1.075, .14, PLUM, turn=[-18, 0, 0]), b(.3, .02, .008, 0, .75, .208, GILT)]
    return prop(parts, script="haunted/trade/lectern", merge=True)


def organ():
    """A reed organ taller than anyone needs. The player sits at +Z."""
    w, parts = 1.5, []
    parts += [s(w, .1, .62, 0, 0, -.02, WOOD, r=.01), s(w - .06, .62, .3, 0, .1, -.16, WOOD), s(w, .05, .62, 0, .66, -.0, WOOD, r=.012)]
    for way in (-1, 1):
        parts += [turned(.56, .045, WOOD, way * .69, .1, .23), s(.14, .19, .62, way * .68, .7, 0, WOOD, r=.012), s(.09, .9, .3, way * .705, .89, -.17, WOOD, r=.01)]
        parts.append(side([[-.02, 0], [.28, 0], [.29, .05], [.22, .1], [.1, .12], [.02, .3], [-.02, .42]], .05, way * .72, WOOD, 0) | {"at": [rn(way * .72), .89, 0]})
        parts += [b(.42, .4, .012, way * .36, .2, -.005, WOOD, r=.004), b(.34, .32, .02, way * .36, .24, -.005, WOOD, r=.008)]
    parts += [s(1.32, .1, .26, 0, .89, -.18, WOOD), s(1.32, .85, .1, 0, .95, -.27, WOOD)] # The stops' jamb, and the back.
    parts += [b(1.2, .2, .02, 0, .9, -.04, DARK, turn=[-14, 0, 0]), b(1.2, .02, .05, 0, .715, .29, WOOD, r=.008), b(1.24, .008, .02, 0, .75, .1, PLUM)]
    parts += [b(.62, .3, .015, 0, 1.13, -.1, WOOD, turn=[-16, 0, 0]), b(.66, .03, .05, 0, 1.11, -.06, WOOD, r=.008)]
    # Pipes that don't sound, tallest in the middle.
    for i in range(15):
        x, up = (i - 7) * .083, .58 - .045 * abs(i - 7) + (.05 if i % 2 else 0)
        parts.append(lathe([[0, 0], [.012, 0], [.031, .09], [.031, up], [.024, up], [.024, up - .02], [0, up - .02]], x, 1.42, -.16, GILT if i % 2 else SILVER, sides=12))
        parts.append(b(.03, .028, .01, x, 1.52, -.131, "#0b0a0a r0.9", turn=[-8, 0, 0]))
    parts += [b(1.36, .06, .16, 0, 1.4, -.17, WOOD, r=.012), b(1.34, .035, .05, 0, 1.68, -.12, WOOD, r=.01)]
    crown = [[-.75, 0], [.75, 0], [.75, .08], [.6, .1], [.45, .19], [.2, .22], [.12, .34], [0, .38], [-.12, .34], [-.2, .22], [-.45, .19], [-.6, .1], [-.75, .08]]
    parts += [b(1.56, .05, .36, 0, 1.78, -.18, WOOD, r=.014), prism(crown, .04, 0, 2.02 - .2, -.1, WOOD)]
    parts.append(sph(.1, .1, .03, 0, 2.0, -.075, BRASS, sides=14))
    # The stool.
    parts += [lathe([[0, 0], [.2, 0], [.21, .02], [.2, .06], [.15, .075], [0, .08]], 0, .48, .74, PLUM), lathe([[0, 0], [.03, 0], [.035, .12], [.025, .24], [.05, .3], [.16, .32], [0, .33]], 0, .15, .74, WOOD), s(.34, .5, .34, 0, 0, .74, "none")]
    parts += [tube([[0, .2, .74], [.2 * math.sin(a), .1, .74 + .2 * math.cos(a)], [.24 * math.sin(a), 0, .74 + .24 * math.cos(a)]], .016, WOOD) for a in [math.tau * (i + .5) / 4 for i in range(4)]]
    return prop(parts, script="haunted/trade/organ", merge=True)


def lancet():
    """Stone around a pointed window 0.9 by 2.1 m. The origin is the middle of its sill, on the wall."""
    def top(w, h, rise, n=10):
        out = []
        for i in range(n + 1):
            reach = 1 - i / n
            out.append([w / 2 * reach, h - rise * (1 - math.sqrt(1 - ((reach + 1) / 2) ** 2) / math.sqrt(.75))])
        return out + [[-px, py] for px, py in reversed(out[:-1])]
    outer = [[-.55, -.0], [.55, 0]] + top(1.1, 2.28, .54)
    parts = [prism([[x, y] for x, y in outer], .07, 0, -.1, .035, STONE), prism([[-.49, 0], [.49, 0]] + top(.98, 2.18, .5), .03, 0, -.05, .065, "#19151a r0.8")]
    parts += [b(1.24, .08, .2, 0, -.14, .1, STONE, r=.01)]
    return prop(parts, script="haunted/trade/lancet")


def hymn_board():
    parts = [b(.6, .92, .035, 0, -.46, .018, WOOD, r=.008), b(.5, .012, .03, 0, .3, .04, WOOD)]
    parts += [prism([[-.32, 0], [.32, 0], [.2, .06], [.08, .09], [0, .17], [-.08, .09], [-.2, .06]], .04, 0, .45, .02, WOOD), sph(.05, .05, .02, 0, .5, .042, BRASS, sides=12)]
    parts += [b(.52, .02, .035, 0, y, .045, WOOD, r=.004) for y in (.14, -.1, -.34)]
    parts += [b(.54, .05, .03, 0, -.46, .04, WOOD, r=.006)]
    return prop(parts, script="haunted/trade/hymn_board", merge=True)


def rope_corner():
    """Where the bell rope comes down. The rope itself is the script's."""
    coil = [[.13 * math.cos(a) * (1 - i / 160), .02 + .03 * i / 24, .13 * math.sin(a) * (1 - i / 160)] for i, a in enumerate([math.tau * k / 12 for k in range(40)])]
    return prop([lathe([[.05, 0], [.12, 0], [.14, .02], [.13, .035], [.05, .03]], 0, 3.665, 0, BRASS), tube(coil, .014, "#a08a62 r0.95", .25, 0, .1, sides=6),
                 b(.03, .1, .03, -.55, 1.5, .02, BRASS, r=.006)], script="haunted/trade/bell_rope")


def tablet(w, h):
    top = [[-w / 2, 0], [w / 2, 0], [w / 2, h - .1]] + [[w / 2 * math.cos(a), h - .1 + .1 * math.sin(a)] for a in [math.pi * i / 10 for i in range(1, 10)]] + [[-w / 2, h - .1]]
    return prop([prism(top, .03, 0, -h / 2, .015, "hotel_marble_white"), b(w + .06, .04, .06, 0, -h / 2 - .04, .03, "#2a2528 r0.3", r=.006), b(.05, .06, .04, -w / 3, -h / 2 - .1, .02, "#2a2528 r0.3"), b(.05, .06, .04, w / 3, -h / 2 - .1, .02, "#2a2528 r0.3")], script="haunted/trade/words")


def fans():
    """A brass stand of paper fans by the door."""
    parts = [turned(.75, .07, WOOD), b(.36, .03, .26, 0, .75, 0, WOOD, r=.01), s(.3, .8, .24, 0, 0, 0, "none"), b(.26, .02, .16, 0, 0, 0, WOOD, r=.006), b(.3, .06, .02, 0, .78, .09, BRASS), b(.3, .06, .02, 0, .78, -.09, BRASS)]
    parts += [b(.01, .1, .16, way * .15, .78, 0, BRASS) for way in (-1, 1)]
    return prop(parts, script="haunted/trade/fans")


def wax_flowers():
    """A round table with wax lilies under a glass dome."""
    parts = [lathe([[0, 0], [.33, 0], [.34, .015], [.33, .03], [0, .03]], 0, .72, 0, WOOD), turned(.64, .06, WOOD, 0, .09), s(.4, .72, .4, 0, 0, 0, "none"), folds(.1, .3, .0, .42, .325, BLACK, 2, .015, 3)]
    parts += [tube([[0, .18, 0], [.18 * math.sin(a), .12, .18 * math.cos(a)], [.27 * math.sin(a), 0, .27 * math.cos(a)]], .022, WOOD) for a in [math.tau * i / 3 for i in range(3)]]
    parts += [lathe([[0, 0], [.17, 0], [.175, .02], [.16, .035], [0, .035]], 0, .75, 0, "#0d0c0e r0.3"), lathe([[.15, 0], [.15, .3], [.13, .39], [.08, .45], [0, .47]], 0, .785, 0, "#cfe0e4 r0.02 a0.12"), sph(.03, .03, .03, 0, 1.25, 0, "#cfe0e4 r0.02 a0.4", sides=8)]
    return prop(parts + lilies(6, 0, .8, 0, 21, .08, .3), merge=True)


def crepe(w):
    """Black cloth swagged along a wall, `w` wide and hung from three hooks."""
    parts = []
    for bay in range(2):
        for i in range(5):
            y = -.0 - i * .035
            points = [[-w / 2 + w / 2 * (bay + k / 8), .35 + y * .3 - (.18 + i * .035) * math.sin(math.pi * k / 8), .03 + .03 * math.sin(math.pi * k / 8) + i * .004] for k in range(9)]
            parts.append(tube(points, .022, BLACK, 0, -.35, 0, sides=6))
    for x in (-w / 2, 0, w / 2):
        parts += [folds(.16, .6, x, -.62, .05, BLACK, 3, .02, 5), sph(.09, .09, .06, x, -.05, .06, BLACK, sides=10)]
    return prop(parts, merge=True)


K = "haunted_trade_"
PROPS = {
    K + "pew": pew(), K + "candelabrum": candelabrum(), K + "lilies": stand_of_lilies(3), K + "lilies_old": stand_of_lilies(11), K + "easel": easel(),
    K + "lectern": lectern(), K + "organ": organ(), K + "lancet": lancet(), K + "hymn_board": hymn_board(), K + "bell_rope": rope_corner(), K + "tablet": tablet(.8, .62),
    K + "fans": fans(), K + "wax_flowers": wax_flowers(), K + "crepe": crepe(2.4), K + "cobweb": cobweb(), K + "wreath": prop(wreath(.24), merge=True),
    K + "curtains_black": curtains(BLACK, 1), K + "curtains_plum": curtains(PLUM, 4),
    K + "runner": rug(1.35, 6.4, PLUM, BLACK), K + "rug": rug(3.4, 2.2, "#3c2030 r0.95", BLACK),
    K + "chandelier": prop([cyl(.02, .1, 0, 3.6, 0, IRON), sph(.09, .16, .09, 0, 2.86, 0, "#ffb060 g3.0")], models=[model("lantern_chandelier_01", 0, 3.62, 0, scale=1.25)]),
    # Josiah's coffin: the bier under it. The coffin is the script's.
    K + "bier": prop([s(1.9, .5, .6, 0, 0, 0, "none"), b(1.96, .04, .66, 0, .0, 0, WOOD, r=.012), b(2.0, .06, .7, 0, .52, 0, WOOD, r=.014), folds(1.84, .4, 0, .12, .33, BLACK, 16, .018, 2), folds(1.84, .4, 0, .12, -.32, BLACK, 16, .018, 6),
                      b(1.9, .05, .02, 0, .47, .36, GILT)] + [turned(.48, .06, WOOD, x, .04, z) for x in (-.9, .9) for z in (-.27, .27)], script="haunted/trade/josiahs_coffin", merge=True),
    K + "congregation": prop([], script="haunted/trade/congregation"),
    K + "words": prop([], script="haunted/trade/words"),
}


def pic(id, x, z, yaw, y, name, w, h, title="", **k): return P(id, "salon_picture", x, z, yaw, y=y, texture=f"res://art/pictures/haunted/{name}.jpg", width=w, height=h, title=title, **k)
def bracket(id, x, z, yaw, **k): return P(id, "haunted_house_bracket", x, z, yaw, y=1.75, **k)
def note(id, x, z, y, text, yaw=0, **k): return P(id, "document", x, z, yaw, y=y, text="haunted_trade/" + text, **k)


PLACED = on(1,
    *[P(f"trade_pew_{row + 1}{side_}", K + "pew", x, -10.55 + row * 1.15, 180, row=row + 1) for row in range(4) for side_, x in (("w", -2.95), ("e", 2.95))],
    P("trade_congregation", K + "congregation", 0, -10.55),
    P("trade_runner", K + "runner", 0, -8.9), P("trade_rug", K + "rug", 0, -12.75),
    P("trade_bier", K + "bier", 0, -13.0),
    P("trade_candelabrum_w", K + "candelabrum", -1.45, -12.9), P("trade_candelabrum_e", K + "candelabrum", 1.45, -12.9),
    P("trade_lilies_w", K + "lilies", -2.3, -14.3), P("trade_lilies_e", K + "lilies_old", 2.3, -14.3),
    P("trade_lectern", K + "lectern", -3.2, -12.6),
    P("trade_glass_w", K + "lancet", -1.5, -14.85, y=1.12, pane="lily"), P("trade_glass_m", K + "lancet", 0, -14.85, y=1.2, pane="moth"), P("trade_glass_e", K + "lancet", 1.5, -14.85, y=1.12, pane="moon"),
    P("trade_hymns", K + "hymn_board", 4.1, -14.81, y=1.75),
    P("trade_organ", K + "organ", 7.55, -11.6, -90),
    P("trade_rope", K + "bell_rope", -7.3, -13.9),
    P("trade_card", K + "easel", 0, -5.5, 180), P("trade_card_front", K + "easel", -4.6, -13.9, 20),
    P("trade_fans", K + "fans", -6.2, -5.35, 180),
    P("trade_curtains_w", K + "curtains_black", -6, -14.85), P("trade_curtains_e", K + "curtains_black", 6, -14.85),
    P("trade_chandelier", K + "chandelier", 0, -8.9),
    pic("trade_josiah", -7.88, -11.9, 90, 1.95, "trade_josiah", 1.24, 1.0, "JOSIAH MERROW, FOUNDER"),
    pic("trade_sampler", 7.88, -13.9, -90, 1.85, "trade_sampler_urns", .92, .65, "WORKED BY ADELAIDE, AGED NINE", crooked=1.6),
    pic("trade_churchyard", 7.88, -8.6, -90, 1.85, "trade_churchyard", .92, .756, "EVERGREEN HILL, A GOOD YEAR"),
    P("trade_tablet_josiah", K + "tablet", -4.6, -5.08, 180, y=1.75, text="JOSIAH MERROW\n1829 to 1899", small="He went ahead,\nto see that it was done right."),
    P("trade_tablet_pip", K + "tablet", -2.6, -5.08, 180, y=1.75, text="PHILIPPA MERROW\n1889 to 1897", small="Called Pip. Not lost.\nHiding."),
    P("trade_tablet_ambrose", K + "tablet", 2.6, -5.08, 180, y=1.75, text="DR. AMBROSE MERROW\n1858 to 1904", small="Under protest."),
    P("trade_tablet_adelaide", K + "tablet", 4.6, -5.08, 180, y=1.75, text="ADELAIDE MERROW\n1861 to 1931", small="Still at this address."),
    P("trade_wreath", K + "wreath", 0, -5.08, 180, y=2.35), P("trade_crepe_w", K + "crepe", -3.6, -5.08, 180, y=2.75), P("trade_crepe_e", K + "crepe", 3.6, -5.08, 180, y=2.75),
    P("trade_wax", K + "wax_flowers", 6.9, -7.6), P("trade_wreath_w", K + "wreath", -7.92, -9.35, 90, y=2.3), bracket("trade_bracket_nw", -3.4, -14.84, 0), bracket("trade_bracket_ne", 3.1, -14.84, 0),
    P("trade_chair_1", "haunted_trade_shop_chair", -7.35, -6.4, 100), P("trade_chair_2", "haunted_trade_shop_chair", 6.2, -5.5, 172),
    P("trade_bracket_w", "haunted_house_bracket", -7.92, -10.3, 90, y=1.75, shines=True, energy=.7), P("trade_bracket_e", "haunted_house_bracket", 7.92, -9.6, -90, y=1.75, shines=True, energy=.7),
    bracket("trade_bracket_sw", -1.35, -5.08, 180), bracket("trade_bracket_se", 1.35, -5.08, 180),
    note("trade_hymnal_front", -1.75, -11.0 + .43, .485, "hymnal", 165), note("trade_hymnal_back", 2.3, -7.1, .485, "hymnal", 190),
    P("trade_hidden_hymns", K + "words", 4.1, -14.84, y=2.52, text="129   171   199", height=.075, font="hand", color="9fe8c8", veiled=True),
    P("trade_hidden_pew", K + "words", 7.9, -7.6, -90, y=1.4, text="we kept your place", height=.12, font="hand", color="9fe8c8", veiled=True),
    P("trade_web_1", K + "cobweb", -7.9, -14.82, y=3.55, scale=1.5), P("trade_web_2", K + "cobweb", 7.9, -5.1, 180, y=3.55, scale=1.3),
)
LIGHTS = on(1, Lt("trade_l_chandelier", 0, -8.9, 2.7, e=.55, r=7, c=WARM, panel=False), Lt("trade_l_candles_w", -1.45, -12.7, 1.75, e=.4, r=5, c="#ff9f55", panel=False), Lt("trade_l_candles_e", 1.45, -12.7, 1.75, e=.4, r=5, c="#ff9f55", panel=False),
    Lt("trade_l_glass", 0, -14.2, 2.4, e=.35, r=5, c="#7f86e0", panel=False), Lt("trade_l_w", -7.5, -10.3, 1.95, e=.35, r=5, c=WARM, panel=False), Lt("trade_l_e", 7.5, -9.6, 1.95, e=.35, r=5, c=WARM, panel=False),
    Lt("trade_l_sw", -1.35, -5.5, 1.95, e=.3, r=4.5, c=WARM, panel=False), Lt("trade_l_se", 1.35, -5.5, 1.95, e=.3, r=4.5, c=WARM, panel=False))
VIEWS = [
    {"name": "haunted_chapel", "level": 66, "at": [0.7, 1.67, -5.9], "yaw": 5, "pitch": -4, "fov": 80},
    {"name": "haunted_chapel_organ", "level": 66, "at": [4.2, 1.67, -13.4], "yaw": -128, "pitch": -4, "fov": 75},
]
