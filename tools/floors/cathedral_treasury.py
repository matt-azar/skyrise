"""The treasury and the Chapel of the Resurrection, on level 75 of the cathedral, beside the crypt.
Run cathedral.py, not this.

The treasury is a small museum in rows about its middle line, x = 15: cases with church plate, crosses,
reliquaries and vestments, icons on the walls, and a table of copies to pick up. The things are scans from
museums, and each card says what the museum's page says. The chapel (its room is still called `ossuary`) has
its altar on the north wall, chairs before it and the echo organ at the back.

Scripts are game/props/cathedral/treasury_*.gd. Pictures come from tools/cathedral/treasury_pictures.py and
sounds from tools/audio/cathedral_treasury.py.
"""
from cathedral_kit import *

K, S = "cathedral_treasury_", "cathedral/treasury_"
GLASS, STRIP, CARD = "#e4eef0 r0.05 a0.045", "#ffe3ba g2.0", "#e9e1cc r0.9"
DAMASK, WHITE = "#e8e0cc r0.8", "#f1ece0 r0.9"
GOLD = "#c79a45 r0.42 m0.75"
BLUE, NAVY = "#26468f r0.8", "#1f3768 r0.95" # Painted wood, and the cloth in the cases
LEAF, PLATE_BRASS = "#d9ac55 r0.45 m0.25", "#a08142 r0.5 m0.2" # Gilt that also shows where there is little to mirror


def cm(name, x=0, y=0, z=0, yaw=0, **k):
    return {**model("cathedral_crypt", x, y, z, yaw, **k), "scene": f"res://art/models/cathedral_crypt/{name}.glb"}


def scan(name, x=0, y=0, z=0, yaw=0, **k): return model(K + name, x, y, z, yaw, **k)


def cross(tall, wide, t, x, y, z, mat, depth=.02, foot=None):
    """A cross with trefoil ends, standing on its foot at x, y, z."""
    arm = tall * .66
    ends = [(0, tall), (-wide / 2, arm), (wide / 2, arm)]
    q = [prism([[-t / 2, 0], [t / 2, 0], [t / 2, tall], [-t / 2, tall]], depth, x, y, z, mat), prism([[-wide / 2, arm - t / 2], [wide / 2, arm - t / 2], [wide / 2, arm + t / 2], [-wide / 2, arm + t / 2]], depth * .98, x, y, z, mat)]
    for a, c in ends:
        out = (0 if a == 0 else math.copysign(1, a), 1 if a == 0 else 0)
        for turn in (-1, 0, 1):
            along = .55 if turn == 0 else 0
            px, py = a + t * .85 * (out[0] * along + (turn * .7 if out[1] else 0)), c + t * .85 * (out[1] * along + (turn * .7 if out[0] else 0))
            q.append(prism([[px + t * .5 * math.cos(i * math.pi / 6), py + t * .5 * math.sin(i * math.pi / 6)] for i in range(12)], depth * 1.05, x, y, z, mat))
    return q


# --- Light and wood -------------------------------------------------------------------------------------

def sconce():
    """An iron bracket for the wall, and its candle."""
    q = [b(.09, .24, .014, 0, -.2, .007, IRON_MAT, r=.004), tube([[0, -.12, .01], [0, -.16, .08], [0, -.1, .15], [0, -.02, .16]], .009, IRON)]
    q += [lathe([[0, -.012], [.03, -.01], [.045, .004], [.042, .006], [.02, -.002], [0, -.002]], 0, 0, .16, IRON, 14), cyl(.034, .15, 0, 0, .16, WAX), lathe([[.017, 0], [.023, .01], [.019, .045], [.0165, .05]], 0, .083, .16, WAX, 10)]
    return prop(q, script=S + "light")


SCONCE_FLAME = [[0, .152, .16]]


def kneeler():
    q = [s(.62, .1, .5, 0, 0, -.12, OAK_LOOSE)]
    q += [s(.05, .86, .3, x, 0, .24, OAK_LOOSE) for x in (-.29, .29)] + [b(.54, .5, .025, 0, .26, .36, OAK_LOOSE), s(.68, .035, .36, 0, .84, .22, OAK_LOOSE, turn=[14, 0, 0]), b(.68, .03, .025, 0, .8, .045, OAK_LOOSE)]
    q += [prism(pointed_outline(.1, .2, .13, 0, 6), .012, 0, .36, .342, DARKOAK)]
    return prop(q, models=[made_of("kneeling_pad_crypt", 0, .099, -.2)], script=S + "kneeler", seats=[{"at": [0, .36, -.26], "size": [.56, 1.1, .4]}])


def bench(long, seats, back=True):
    """An oak bench whose sitters face +Z, with its back at z = 0."""
    q = [s(long, .045, .40, 0, .415, .23, OAK_LOOSE, r=.012), b(long - .1, .08, .025, 0, .34, .39, OAK_LOOSE)]
    for sd in (-1, 1):
        q += [prism([[-.17, 0], [-.08, 0], [0, .09], [.08, 0], [.17, 0], [.14, .42], [-.14, .42]], .05, sd * (long / 2 - .12), 0, .23, OAK_LOOSE, turn=[0, 90, 0])]
    if back:
        q += [b(long, .13, .024, 0, y, .03, OAK_LOOSE, r=.006) for y in (.60, .80)] + [b(.05, .95, .045, sd * (long / 2 - .12), 0, .028, OAK_LOOSE, r=.01) for sd in (-1, 1)]
    return prop(q + [hit(long, .42, .4, 0, 0, .22)], seats=[{"at": [rn((i - (seats - 1) / 2) * .6), .46, .23], "size": [.56, .95, .44]} for i in range(seats)])


# --- The chapel -----------------------------------------------------------------------------------------

STEP = .08 # Low enough to walk up
CHAIRS = [-1.16, -.58, 0, .58, 1.16]


def step():
    return prop([s(4.2, STEP, 1.75, 0, 0, 0, CHECKER), b(4.24, .05, .06, 0, STEP - .052, .86, CARVED, r=.018)] + [b(.06, .05, 1.74, sd * 2.09, STEP - .052, 0, CARVED, r=.018) for sd in (-1, 1)])


def altar():
    """A stone altar with a white cloth and frontal, two candles and a vase of lilies on each side of the cross."""
    top = .98
    q = [s(2.0, .10, .84, 0, 0, 0, CARVED), s(1.9, .78, .74, 0, .10, 0, CARVED), b(1.98, .04, .82, 0, .85, 0, CARVED, r=.012), s(2.12, .09, .90, 0, .89, 0, CARVED, r=.02)]
    q += [b(2.13, .006, .91, 0, top, 0, WHITE), b(2.13, .14, .006, 0, top - .134, .455, WHITE)] + [b(.006, .56, .91, sd * 1.067, top - .554, 0, WHITE) for sd in (-1, 1)]
    q += [b(2.12, .012, .004, 0, top - .12, .459, GOLD), prism([[-1.06 + .053 * i, -.0 - (.028 if i % 2 else 0)] for i in range(41)] + [[1.06, .012], [-1.06, .012]], .003, 0, top - .134, .456, WHITE)]
    # The frontal, in white and gold
    q += [b(1.94, .70, .010, 0, .11, .386, DAMASK), b(1.94, .045, .004, 0, .115, .394, GOLD)] + [b(.055, .69, .004, x, .115, .394, GOLD) for x in (-.94, -.44, .44, .94)]
    q += [b(1.94, .012, .004, 0, .72, .394, GOLD)]
    q += [q_ for x in (-.69, .69) for q_ in foil(.085, x, .40, .394)]
    q += [prism(ngon(.20, 24), .003, 0, .44, .393, "#24469a r0.8"), *[prism([[.19 * math.cos(a), .19 * math.sin(a)], [.245 * math.cos(a + .1), .245 * math.sin(a + .1)], [.19 * math.cos(a + .2), .19 * math.sin(a + .2)]], .003, 0, .44, .393, GOLD) for a in [math.pi * i / 8 for i in range(16)]]]
    q += cross(.27, .19, .032, 0, .31, .398, GOLD, .006)
    for x in (-.66, .66): # Candlesticks
        q += [lathe([[0, 0], [.075, 0], [.078, .012], [.05, .03], [.026, .045], [.018, .07], [.03, .09], [.034, .105], [.022, .125], [.015, .16], [.014, .235], [.024, .25], [.015, .265], [.017, .285], [.05, .305], [.052, .312], [.02, .312], [0, .312]], x, top + .006, -.12, BRASS, 24), cyl(.036, .24, x, top + .316, -.12, WAX), lathe([[.0175, 0], [.022, .012], [.019, .04], [.0172, .05]], x, top + .506, -.12, WAX, 10)]
    q += [b(.32, .018, .22, .30, top + .02, .16, OAK_LOOSE, turn=[24, 0, 0]), b(.30, .03, .012, .30, top + .008, .275, OAK_LOOSE), b(.27, .025, .19, .30, top + .042, .15, "#7d1d2a r0.6", turn=[24, 0, 0]), b(.12, .008, .18, .235, top + .068, .146, PAPER, turn=[24, 0, 0]), b(.12, .008, .18, .365, top + .068, .146, PAPER, turn=[24, 0, 0])] # The altar book, open
    models = [scan("altar_cross", 0, top + .006, -.16, 0, scale=1.32)]
    for x in (-.90, .90):
        q += [lathe([[0, 0], [.045, 0], [.05, .008], [.028, .03], [.05, .08], [.06, .13], [.045, .19], [.026, .225], [.032, .25], [.026, .248], [0, .2]], x, top + .006, -.12, BRASS, 22)]
        models.append(model("flowers_calla", x, top + .19, -.12, 40 if x > 0 else 200, scale=.8))
    return prop(q, models=models, script=S + "light")


ALTAR_FLAMES = [[x, .98 + .558, -.12] for x in (-.66, .66)]


def foil(r, x, y, z):
    """A small gold quatrefoil sewn on cloth."""
    return [prism([[r * .45 * dx + r * .5 * math.cos(i * math.pi / 7), r + r * .45 * dy + r * .5 * math.sin(i * math.pi / 7)] for i in range(14)], .003, x, y, z, GOLD) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]


PAINTED = (1.70, 1.499) # The altarpiece


def reredos():
    """The altarpiece's frame: two pilasters, a blue frieze with gilt letters and a round pediment. y = 0 is its foot."""
    w, h = PAINTED
    half, foot = w / 2, .22
    top = foot + h
    q = [b(w + .56, .05, .13, 0, 0, .065, LEAF, r=.012), b(w + .50, foot - .08, .08, 0, .05, .04, BLUE), b(w + .54, .03, .11, 0, foot - .03, .055, LEAF, r=.008), b(w, h, .015, 0, foot, .0075, DARKOAK)]
    for sd in (-1, 1):
        x = sd * (half + .13)
        q += [b(.17, h, .06, x, foot, .03, LEAF, r=.006), b(.11, h - .30, .006, x, foot + .15, .061, BLUE), b(.21, .05, .085, x, foot, .0425, LEAF, r=.008), b(.19, .03, .075, x, foot + .05, .0375, LEAF, r=.01), b(.21, .035, .09, x, top - .035, .045, LEAF, r=.008), b(.19, .05, .078, x, top - .09, .039, LEAF, r=.016)]
        q += [b(.022, h, .035, sd * (half + .011), foot, .0175, LEAF, r=.008)]
        for i in range(5): # Vine leaves up the pilaster
            y = foot + .27 + i * (h - .54) / 4
            q += [prism([[0, -.05], [.03, -.012], [.022, .02], [0, .055], [-.022, .02], [-.03, -.012]], .008, x, y, .064, LEAF)]
    q += [b(w, .022, .035, 0, y, .0175, LEAF, r=.008) for y in (foot, top - .022)]
    q += [b(w + .50, .16, .07, 0, top, .035, BLUE), b(w + .54, .025, .095, 0, top, .0475, LEAF, r=.008), b(w + .62, .05, .16, 0, top + .16, .08, LEAF, r=.014), b(w + .56, .02, .12, 0, top + .145, .06, LEAF, r=.006)]
    arc_ = [[(half + .28) * math.cos(math.pi * i / 24), .30 * math.sin(math.pi * i / 24)] for i in range(25)]
    q += [prism(arc_, .05, 0, top + .21, .025, BLUE), tube([[p[0], p[1], .06] for p in arc_], .026, LEAF, 0, top + .21, 0, 8)]
    q += [prism(ngon(.085, 20), .012, 0, top + .335, .055, LEAF), *[prism([[.08 * math.cos(a), .08 * math.sin(a)], [(.24 if i % 2 else .17) * math.cos(a + .06), (.24 if i % 2 else .17) * math.sin(a + .06)], [.08 * math.cos(a + .12), .08 * math.sin(a + .12)]], .008, 0, top + .335, .054, LEAF) for i, a in enumerate([math.pi * i / 10 for i in range(-1, 11)])]]
    return prop(q, merge=True)


def niche(name, tall, yaw=0):
    """A statue on a stone bracket against the wall, under a small canopy. y = 0 is the bracket's top."""
    q = [prism([[-.02, 0], [.10, -.34], [.34, -.06], [.34, 0]], .30, 0, 0, .0, CARVED, turn=[0, -90, 0]), s(.46, .05, .40, 0, -.05, .20, CARVED, r=.012), s(.40, .03, .35, 0, -.085, .175, CARVED, r=.01), b(.50, tall + .32, .03, 0, 0, .015, CARVED)]
    q += [prism(pointed_outline(.21, tall - .02, .20, .02, 8), .008, 0, 0, .031, BLUE), tube([[p[0], p[1], .036] for p in pointed_outline(.225, tall - .02, .215, .0, 8)], .016, CARVED, 0, 0, 0, 6)]
    return prop(q, models=[scan(name, 0, 0, .20, yaw)])


def chairs():
    q, seats = [], []
    for x in CHAIRS:
        q += [b(.419, .926, .497, x, 0, 0, "none", shape="model", scene="res://art/models/cathedral_things/chair_row.glb", only="Chair", fit=[1, 1, 1]), hit(.42, .46, .4, x, 0, 0), hit(.42, .5, .06, x, .46, -.2)]
        q += [b(.308, .228, .228, x, 0, .42, "none", shape="model", scene="res://art/models/cathedral_things/hassock.glb", only="Hassock", fit=[1, 1, 1])] if x in (-1.16, 0, 1.16) else []
        seats += [{"at": [x, .465, .02], "size": [.44, .8, .42]}]
    return prop(q, seats=seats, merge=True)


def paschal():
    """The tall Easter candle on its stand, with the cross, Alpha and Omega."""
    q = [lathe([[0, 0], [.20, 0], [.205, .025], [.17, .05], [.10, .07], [.05, .11], [.035, .16], [.05, .20], [.055, .23], [.035, .27], [.028, .40], [.026, .62], [.042, .66], [.05, .69], [.042, .72], [.026, .76], [.028, .92], [.05, .96], [.11, .99], [.115, 1.0], [.05, 1.0], [0, 1.0]], 0, 0, 0, OAK_LOOSE, 24), hit(.3, 1.1, .3, 0, 0, 0)]
    q += [lathe([[.046, 0], [.05, 0], [.05, .05], [.046, .05]], 0, 1.0, 0, BRASS, 20), cyl(.085, .82, 0, 1.0, 0, "#efe5cb r0.5"), lathe([[.041, 0], [.047, .02], [.044, .05], [.041, .06]], 0, 1.765, 0, WAX, 14)]
    q += [b(.007, .15, .003, 0, 1.36, .0425, "#8a1f2a r0.6"), b(.05, .007, .003, 0, 1.45, .0425, "#8a1f2a r0.6")]
    return prop(q, script=S + "light")


def lectern():
    q = [lathe([[0, 0], [.24, 0], [.24, .06], [.2, .1], [.06, .16], [.05, .3], [.07, .34], [.05, .38], [.045, .9], [.08, .98], [0, .98]], 0, 0, 0, OAK_LOOSE, 8), b(.62, .035, .46, 0, 1.01, 0, OAK_LOOSE, turn=[24, 0, 0], r=.008), b(.62, .05, .03, 0, .92, .215, OAK_LOOSE, r=.006), hit(.4, 1.0, .3, 0, 0, 0)]
    q += [b(.46, .03, .34, 0, 1.045, .0, "#7d1d2a r0.6", turn=[24, 0, 0], r=.006)] + [b(.21, .02, .31, x, 1.07, 0, PAPER, turn=[24, 0, 0], r=.008) for x in (-.108, .108)]
    return prop(q)


def organ():
    """The echo organ. Its keys, sliders and lever are made by its script."""
    q = [s(1.14, .7, .3, 0, .03, .17, OAK_LOOSE), b(1.2, .06, .36, 0, 0, .17, OAK_LOOSE, r=.01), b(1.18, .04, .36, 0, .72, .17, OAK_LOOSE, r=.008)] # Chest
    q += [b(.42, .5, .012, x, .13, .322, OAK_LOOSE, r=.004) for x in (-.27, .27)] + [prism(pointed_outline(.12, .16, .17, 0, 7), .01, x, .2, .331, DARKOAK) for x in (-.27, .27)]
    q += [s(.84, .055, .24, 0, .70, .42, OAK_LOOSE, r=.006), b(.86, .11, .03, 0, .78, .325, OAK_LOOSE)] + [b(.05, .1, .2, x, .755, .42, OAK_LOOSE, r=.012) for x in (-.385, .385)] + [b(.71, .02, .02, 0, .757, .345, "#1d1512 r0.6")]
    q += [prism([[0, 0], [.16, .16], [0, .16]], .04, x, .54, .32, OAK_LOOSE, turn=[0, -90, 0]) for x in (-.36, .36)]
    # Case, and its pipes: wood behind, tin in front, tallest in the middle
    q += [s(.05, 1.42, .3, x, .75, .17, OAK_LOOSE) for x in (-.545, .545)] + [b(1.04, 1.3, .02, 0, .75, .03, DARKOAK), b(1.04, .1, .28, 0, .76, .17, OAK_LOOSE), b(1.24, .05, .38, 0, 2.17, .18, OAK_LOOSE, r=.012), b(1.18, .06, .33, 0, 2.11, .17, OAK_LOOSE, r=.01)]
    q += [prism([[-.62, 0], [.62, 0], [.45, .05], [.2, .09], [.08, .17], [0, .24], [-.08, .17], [-.2, .09], [-.45, .05]], .04, 0, 2.22, .2, OAK_LOOSE), *cross(.20, .13, .022, 0, 2.44, .2, GILT, .014)]
    for i in range(13):
        k = abs(i - 6)
        x, h, r = (i - 6) * .078, 1.12 - .075 * k, .031 - .0016 * k
        q += [lathe([[0, 0], [.009, 0], [r, .13], [r, h], [r - .003, h]], x, .86, .24, "#a3a39c r0.3 m0.85", 16), b(r * 1.25, .028, .004, x, 1.0, .24 + r - .002, "#1b1c1d r0.7")]
    for sd in (-1, 1): # Pierced carving over the pipes
        q += [prism([[sd * .50, 0], [sd * .50, -.55], [sd * .40, -.42], [sd * .27, -.24], [sd * .12, -.09], [0, -.03], [0, 0]][::sd], .014, 0, 2.11, .29, OAK_LOOSE)]
    q += [b(.055, 1.0 - .06 * i, .055, -.42 + .12 * i, .86, .12, "#8a6a45 r0.8") for i in range(8)]
    q += [b(.36, .24, .012, .12, .985, .325, OAK_LOOSE, turn=[-11, 0, 0]), b(.38, .02, .05, .12, .975, .352, OAK_LOOSE), b(.3, .19, .002, .12, 1.0, .334, PAPER, turn=[-11, 0, 0])] # Music desk
    q += [b(.34, .012, .05, -.23, .888, .315, "#1d1512 r0.6"), b(.12, .3, .26, .6, .5, .17, LEATHER, r=.03), b(.13, .02, .28, .6, .5, .17, OAK_LOOSE), b(.13, .02, .28, .6, .8, .17, OAK_LOOSE)]
    return prop(q, script=S + "organ")


def stool():
    return prop([hit(.28, .45, .28, 0, 0, 0)], models=[made_of("stool_cobalt")], seats=[{"at": [0, .515, 0], "size": [.42, .9, .42]}])


def beam(long):
    """An oak tie beam on its two stone corbels."""
    q = [b(long, .26, .24, 0, 0, 0, OAK_LOOSE), b(long, .04, .28, 0, .26, 0, OAK_LOOSE)] + [b(long - 1.2, .02, .025, 0, -.012, sd * .11, OAK_LOOSE) for sd in (-1, 1)]
    return prop(q + [b(w, h, w * .9, sd * (long / 2 - w / 2 + .12), y, 0, CARVED, r=.02) for sd in (-1, 1) for w, y, h in ((.42, -.1, .1), (.32, -.2, .1), (.22, -.32, .12))])


def brass(w, h):
    """A memorial brass let into a slab of dark stone. The words are a document."""
    q = [b(w + .16, h + .16, .03, 0, -.08, .015, "#2b2d30 r0.45"), b(w + .03, h + .03, .006, 0, -.015, .032, PLATE_BRASS)]
    q += [lathe([[0, 0], [.012, 0], [.009, .006], [0, .008]], sd * (w / 2 + .045), h * k, .03, PLATE_BRASS, 10, turn=[90, 0, 0]) for sd in (-1, 1) for k in (.06, .94)]
    return prop(q)


# --- The treasury ---------------------------------------------------------------------------------------

def vitrine(long, deep, low, tall, posts=.026):
    """An oak case with a glass top. Its visitors stand at +Z, and its back can be seen through too."""
    top = low + .05
    q = [s(long, low - .1, deep, 0, .1, 0, OAK_LOOSE), b(long + .06, .1, deep + .06, 0, 0, 0, OAK_LOOSE, r=.014), b(long + .05, .05, deep + .05, 0, low, 0, OAK_LOOSE, r=.014), b(long - .06, .012, deep - .06, 0, top, 0, NAVY)]
    n = max(1, round(long / .5))
    for sd in (-1, 1): # Panels with pointed arches
        for i in range(n):
            x, w = (i - (n - 1) / 2) * long / n, long / n - .10
            q += [b(w, low - .26, .012, x, .18, sd * (deep / 2 + .002), OAK_LOOSE, r=.005), prism(pointed_outline(w * .34, (low - .26) * .5, (low - .26) * .3, 0, 7), .008, x, .20, sd * (deep / 2 + .009), DARKOAK)]
    for sx in (-1, 1):
        q += [b(posts, tall, posts, sx * (long / 2 - posts / 2), top, sz * (deep / 2 - posts / 2), BRASS, r=.004) for sz in (-1, 1)]
        q += [b(.006, tall, deep - .06, sx * (long / 2 - .012), top, 0, GLASS)]
    q += [b(long - .06, tall, .006, 0, top, sz * (deep / 2 - .012), GLASS) for sz in (-1, 1)]
    q += [b(long + .02, .055, deep + .02, 0, top + tall, 0, OAK_LOOSE, r=.012), b(long - .16, .012, .03, 0, top + tall - .012, deep / 2 - .10, STRIP), b(long - .16, .012, .03, 0, top + tall - .012, -deep / 2 + .10, STRIP)]
    return q + [hit(long, tall, deep, 0, low, 0)]


def blocks(*rows):
    """Plinths inside a case: x, how high, how wide, z, how deep. They carry the cloth on."""
    return [b(w, h, d, x, LOW, z, "#24469a r0.95", r=.004) for x, h, w, z, d in rows]


LOW = .912 # The cloth in a low case
CASE = (1.9, .70)


def case(*more): return prop(vitrine(*CASE, .85, .62) + list(more), script=S + "case")


def tower():
    """The tall case in the middle of the room."""
    low = 1.0
    q = vitrine(.84, .84, low, .98)
    q += [lathe([[0, 0], [.20, 0], [.20, .02], [.17, .04], [.15, .10], [.16, .11], [0, .11]], 0, low + .062, 0, CARVED, 8, turn=[0, 22.5, 0])]
    return prop(q, script=S + "case")


ROBES = (5.4, .95, 2.45) # The case for vestments: how long, deep and high


def robes():
    """The case along the north wall. Its foot is z = 0 at the wall, and it is open to the front through glass."""
    w, d, h = ROBES
    q = [s(w, .28, d, 0, 0, d / 2, OAK_LOOSE), b(w + .06, .09, d + .04, 0, 0, d / 2, OAK_LOOSE, r=.014), b(w + .04, .04, d + .03, 0, .28, d / 2, OAK_LOOSE, r=.012), b(w - .06, .01, d - .06, 0, .32, d / 2, "#cfc6b2 r0.95")]
    q += [b(w, h - .32, .03, 0, .32, .015, "#d8cfba r0.95")] + [s(.05, h - .32, d, sd * (w / 2 - .025), .32, d / 2, OAK_LOOSE) for sd in (-1, 1)]
    q += [b(w + .10, .10, d + .07, 0, h, d / 2 + .01, OAK_LOOSE, r=.018), b(w, .16, .05, 0, h - .16, d - .03, OAK_LOOSE, r=.006), b(w - .2, .02, .05, 0, h - .03, d - .12, STRIP)]
    q += [b(.035, h - .46, .035, x, .32, d - .0325, BRASS, r=.004) for x in (-.56, .56)] + [b(w - .1, h - .46, .006, 0, .32, d - .034, GLASS)]
    q += [prism([[-.10 + .02 * i, 0 if i % 2 else .03] for i in range(11)] + [[.10, .08], [-.10, .08]], .012, x, h - .20, d - .002, OAK_LOOSE) for x in [-w / 2 + .2 + .25 * i for i in range(21)]]
    # Stands for the two chasubles and the miter
    for x in (-1.05, 1.05):
        q += [lathe([[0, 0], [.17, 0], [.17, .02], [.05, .05], [.02, .09], [.018, 1.05], [0, 1.05]], x, .33, .46, DARKOAK, 16), tube([[x - .20, 1.70, .46], [x, 1.76, .46], [x + .20, 1.70, .46]], .02, DARKOAK)]
    q += [lathe([[0, 0], [.26, 0], [.26, .03], [.22, .05], [.20, .07], [.20, .76], [.22, .79], [.26, .82], [.26, .86], [0, .86]], 0, .33, .46, "#24469a r0.9", 32)]
    return prop(q + [hit(w, h, d, 0, 0, d / 2)], script=S + "case")


def handling():
    """A table with copies to pick up."""
    q = [s(1.7, .05, .72, 0, .80, 0, OAK_LOOSE, r=.012), b(1.58, .10, .60, 0, .70, 0, OAK_LOOSE), b(1.5, .05, .05, 0, .16, 0, OAK_LOOSE), b(1.5, .006, .54, 0, .85, 0, NAVY)]
    q += [lathe([[0, 0], [.036, 0], [.042, .04], [.026, .08], [.036, .14], [.030, .18], [.034, .52], [.044, .56], [.036, .60], [.042, .70], [0, .70]], x, 0, z, OAK_LOOSE, 14) for x in (-.74, .74) for z in (-.25, .25)] + [b(.05, .05, .5, x, .16, 0, OAK_LOOSE) for x in (-.74, .74)]
    q += [b(.30, .012, .20, x, .856, 0, "#1b3270 r0.95", r=.005) for x in (-.52, 0, .52)] # Pads
    return prop(q + [hit(1.6, .7, .6, 0, 0, 0)])


def frame(w, h, kind="gilt"):
    """A frame for a picture whose middle is the origin."""
    if kind == "gilt": # Painting: a deep molding stepping in to the canvas
        steps = [(.085, .035, .055, GILT, .012), (.055, .055, .030, GILT, .010), (.028, .032, .032, "#2b2119 r0.6", .004), (.008, .040, .012, GILT, .004)]
    elif kind == "leaf": # A leaf of a book: a mount and a plain oak frame
        steps = [(.075, .034, .022, OAK_LOOSE, .005), (.052, .012, .052, "#eee7d6 r0.95", None), (.004, .014, .006, GILT, None)]
    else:
        steps = [(.05, .04, .045, OAK_LOOSE, .008), (.01, .026, .012, GILT, .003)]
    q = [b(w + .02, h + .02, .012, 0, -h / 2 - .01, .006, DARKOAK)]
    for off, deep, wide, mat, r in steps: # `off` is how far the outer edge is from the picture
        q += [b(w + 2 * off, wide, deep, 0, y - (wide if y > 0 else 0), deep / 2, mat, r=r) for y in (h / 2 + off, -h / 2 - off)]
        q += [b(wide, h + 2 * off - .002, deep - .0006, sd * (w / 2 + off - wide / 2), -h / 2 - off + .001, deep / 2, mat, r=r) for sd in (-1, 1)]
    if kind == "gilt":
        for sx in (-1, 1): # Leaves at the corners
            for sy in (-1, 1):
                x, y = sx * (w / 2 + .058), sy * (h / 2 + .058)
                q += [prism([[0, 0], [.05, .012], [.085, 0], [.05, -.012]], .010, x, y, .056, GILT, turn=[0, 0, a]) for a in {(1, 1): (180, 270, 225), (-1, 1): (0, 270, 315), (1, -1): (180, 90, 135), (-1, -1): (0, 90, 45)}[(sx, sy)]]
    return prop(q, script=S + "picture", merge=True)


PICTURES = { # name: width, height, frame
    "resurrection": (*PAINTED, None), "disciples": (1.06, 1.296, "gilt"), "magdalene": (1.24, .70, "gilt"), "emmaus": (1.406, 1.073, "gilt"), "galilee": (1.692, 1.160, "gilt"),
    "easter_introit": (.40, .549, "leaf"), "easter_marys": (.40, .558, "leaf"), "embroidery": (.62, .429, "plain"), "psalter_choir": (.40, .522, "leaf"),
    "hours_nativity": (.30, .385, "leaf"), "hours_visitation": (.30, .399, "leaf"), "bible_paul": (.30, .412, "leaf"),
}


def picture_light(w):
    """A brass lamp over a picture. The picture's middle is at the origin and its top is `w[1]` / 2 up."""
    y = w[1] / 2 + .13
    return prop([tube([[0, y - .02, .01], [0, y + .06, .05], [0, y + .06, .16], [0, y + .02, .19]], .007, BRASS), b(.07, .07, .012, 0, y - .05, .006, BRASS, r=.004), cyl(.04, min(.7, w[0] * .6), 0, y + .02 - min(.7, w[0] * .6) / 2, .19, BRASS, turn=[0, 0, 90]), b(min(.66, w[0] * .55), .006, .022, 0, y - .001, .19, STRIP)])


DEEP = {"deesis": .024, "hodegetria": .028, "protection": .064, "nativity": .157} # Half how deep each is
ICONS = {"deesis": (.76, 1.05), "hodegetria": (.72, .9), "protection": (.79, 1.0), "nativity": (1.27, 1.3)}


def icon(name): return prop([], models=[scan("icon_" + name, yaw=-90 if name == "deesis" else 0)])


def relief():
    """The Agony in the Garden on a stone shelf."""
    q = [s(2.0, .10, .56, 0, .80, .28, CARVED, r=.018), b(1.9, .05, .50, 0, .75, .25, CARVED, r=.012)] + [prism([[0, 0], [.10, 0], [.44, .42], [.44, .50], [0, .50]], .20, x, .25, 0, CARVED, turn=[0, -90, 0]) for x in (-.7, .7)]
    return prop(q + [hit(1.8, .7, .4, 0, .1, .2)], models=[scan("garden", 0, .90, .27)])


def pedestal(name, tall, yaw=0):
    q = [s(.52, .10, .52, 0, 0, 0, CARVED, r=.012), s(.42, .74, .42, 0, .10, 0, CARVED), b(.46, .04, .46, 0, .80, 0, CARVED, r=.012), s(.54, .07, .54, 0, .84, 0, CARVED, r=.016)] + [b(.30, .54, .008, 0, .20, sd * .211, CARVED, r=.004) for sd in (-1, 1)]
    return prop(q + [hit(.34, tall, .34, 0, .9, 0)], models=[scan(name, 0, .91, 0, yaw)])


def notice():
    """A reading stand by the way in."""
    q = [lathe([[0, 0], [.20, 0], [.20, .03], [.05, .06], [.02, .10], [.018, 1.0], [0, 1.0]], 0, 0, 0, BRONZE, 20), hit(.3, 1.0, .3, 0, 0, 0), b(.50, .02, .38, 0, 1.0, 0, OAK_LOOSE, turn=[35, 0, 0], r=.006)]
    return prop(q)


def border(wide, deep, band=.1):
    m = "#3b3f46 r0.75"
    q = [b(wide, .004, band, 0, 0, side * (deep - band) / 2, m) for side in (-1, 1)] + [b(band, .004, deep - 2 * band, side * (wide - band) / 2, 0, 0, m) for side in (-1, 1)]
    q += [b(wide - 4 * band, .004, .03, 0, 0, side * (deep / 2 - 2 * band), m) for side in (-1, 1)] + [b(.03, .004, deep - 4 * band, side * (wide / 2 - 2 * band), 0, 0, m) for side in (-1, 1)]
    return prop(q, merge=True)


PROPS = {
    # Both rooms
    K + "sconce": sconce(), K + "bench": bench(1.8, 3), K + "border": border(3.0, 11.2),
    # The chapel
    K + "step": step(), K + "altar": altar(), K + "reredos": reredos(), K + "chairs": chairs(), K + "kneeler": kneeler(), K + "paschal": paschal(), K + "lectern": lectern(),
    K + "niche_christ": niche("christ_wood", 1.2), K + "niche_paul": niche("paul", 1.2), K + "organ": organ(), K + "stool": stool(), K + "beam": beam(9.7), K + "brass": brass(.62, .46),
    # The treasury
    K + "span": prop([hit(.36, 2.45, .4, x, 0, 0) for x in (-5.72, 5.72)], models=[cm("span")]),
    K + "gate": prop([b(.06, 2.6, .1, side * .88, 0, 0, IRON_MAT) for side in (-1, 1)] + [b(1.8, .06, .1, 0, 2.54, 0, IRON_MAT)], script=S + "leaf"),
    K + "case_plate": case(*blocks((-.66, .03, .28, -.10, .28), (-.22, .10, .28, -.10, .28), (.22, .10, .28, -.10, .28), (.66, .03, .28, -.10, .28))),
    K + "case_crosses": case(*blocks((-.6, .05, .28, -.10, .22), (0, .05, .28, -.10, .22), (.6, .05, .28, -.10, .22))),
    K + "case_abbot": case(*blocks((-.62, .05, .30, -.10, .28), (.62, .05, .30, -.10, .28))),
    K + "case_saints": case(*blocks((-.66, .02, .28, -.10, .28), (-.22, .12, .24, -.10, .24), (.22, .12, .24, -.10, .24), (.66, .02, .30, -.10, .28))),
    K + "tower": tower(), K + "robes": robes(), K + "handling": handling(), K + "copy": prop(script=S + "copy"), K + "relief": relief(), K + "pedestal_christ": pedestal("christ_risen", .75, 90), K + "notice": notice(),
    **{K + "picture_" + n: frame(w, h, k) if k else prop([], script=S + "picture") for n, (w, h, k) in PICTURES.items()},
    **{K + "light_" + n: picture_light(PICTURES[n][:2]) for n in ("disciples", "magdalene", "emmaus", "galilee")},
    **{K + "icon_" + n: icon(n) for n in ICONS}, **{K + "icon_light_" + n: picture_light((w, h)) for n, (w, h) in ICONS.items()},
}

TYNIEC = "Museum of the Benedictine Abbey, Tyniec"
SACZ = "District Museum, Nowy Sącz"


def piece(model_, x, z, y, name, title, text, w, h, card=None, **k):
    """One thing in a case, with its card in front of it. `y` counts from the cloth."""
    return {"model": model_, "at": [rn(x), rn(LOW + y), rn(z)], "name": name, "title": title, "text": text, "size": [w, h], "card": [rn(x), LOW + .045, .235] if card is None else card, "wide": .40, "high": .15, **k}


PLATE = [
    piece("chalice_gilt", -.66, -.10, .03, "gilded chalice", "Chalice", f"Silver, partly gilded. Kraków, first quarter of the 18th century. {TYNIEC}.", .15, .26),
    piece("chalice_basket", -.22, -.10, .10, "chalice", "Chalice", f"The cup sits in an openwork basket of flowers and shells. Kraków, first quarter of the 18th century. {TYNIEC}.", .15, .25),
    piece("chalice_wawel", .22, -.10, .10, "jeweled chalice", "Chalice", "Wawel Royal Castle, State Art Collection, Kraków.", .13, .20),
    piece("pyx", .66, -.10, .03, "ciborium", "Ciborium", f"A covered cup for consecrated bread. Kraków, 1691. Given by the Benedictine Rupert Mierkowski. {TYNIEC}.", .14, .30),
]
CROSSES = [
    piece("guild_butchers", -.6, -.10, .05, "butchers' cross", "Cross of the butchers' guild", "Kęty, Poland. Aleksander Kłosiński Museum, Kęty.", .24, .36, yaw=-90),
    piece("three_bar", 0, -.10, .05, "cross with three bars", "Cross with three crossbeams", f"The Eastern form of the cross. {SACZ}.", .15, .34),
    piece("antrim", .6, -.10, .05, "Antrim Cross", "The Antrim Cross", "Bronze and enamel, early 9th century. It was once riveted to another surface. The Hunt Museum, Limerick.", .18, .18),
]
ABBOT = [
    piece("chalice_abbot", -.62, -.10, .05, "abbot's chalice", "Chalice of an abbot", f"About 1050. Found in 1961 in an abbot's grave in the abbey church at Tyniec. {TYNIEC}.", .10, .12),
    piece("crosier_abbot", 0, -.08, .0, "crozier", "Crozier of an abbot", f"The crook, knob and fitting of a pastoral staff, about 1050. Found at Tyniec in 1961. {TYNIEC}.", .40, .12, yaw=90),
    piece("paten", .62, -.10, .05, "paten", "Paten", f"The plate for the bread, about 1050. It shows the hand of God giving a blessing. Found with the chalice. {TYNIEC}.", .14, .14),
]
SAINTS = [
    piece("arm", -.66, -.10, .02, "arm reliquary", "Reliquary of Saint Stanislaus", "Made in the form of a hand giving a blessing. Archdiocesan Museum, Kraków.", .2, .5),
    piece("becket", -.22, -.10, .12, "ivory of Saint Thomas Becket", "Saint Thomas Becket", "Walrus ivory, medieval. The archbishop stands with his clergy in Canterbury Cathedral in 1170. The Hunt Museum, Limerick.", .1, .12),
    piece("flask", .22, -.10, .12, "pilgrim's flask", "Flask of Saint Menas", "Pilgrims carried home oil or water from his shrine in Egypt in flasks like this. Archaeological Museum, Kraków.", .1, .11),
    piece("bust", .66, -.10, .02, "reliquary bust", "Reliquary bust", "A cleric in painted wood, medieval. The relic lay behind the crystal in the head. The Hunt Museum, Limerick.", .27, .30),
]
MONSTRANCE = [{"model": "monstrance", "at": [0, 1.172, 0], "name": "monstrance", "title": "Monstrance", "text": f"It shows the consecrated bread behind glass, in a sun of gilded rays. Ears of grain and grapes are on its foot. First half of the 18th century, with early 17th century parts. {TYNIEC}.", "size": [.30, .62], "card": [0, 1.107, .30], "wide": .56, "high": .15}]


def robe(model_, x, y, name, title, text, w, h, **k):
    return {"model": model_, "at": [x, y, .46], "name": name, "title": title, "text": text, "size": [w, h], "card": [x, .372, .80], "wide": .56, "high": .15, **k}


ROBED = [
    robe("cope", -2.05, .34, "red cope", "Cope", f"Red silk damask woven with silk and gold, now faded. France, early 18th century. It bears the arms of the Szembek family. {TYNIEC}.", 1.0, 1.5),
    robe("chasuble_red", -1.05, .62, "rose chasuble", "Chasuble", f"Rose silk damask with silk and gold thread, 18th century. A priest wears it to celebrate the Eucharist. {TYNIEC}.", .7, 1.15),
    robe("mitre", 0, 1.19, "miter", "Miter of Abbot Ponętowski", "Olomouc, 1577 to 1587. Jagiellonian University Museum, Kraków.", .5, .6),
    robe("chasuble_green", 1.05, .62, "green chasuble", "Green chasuble", f"Velvet with gold thread, 18th century. Green is worn on ordinary Sundays. {TYNIEC}.", .7, 1.1),
    robe("crosier", 2.05, .55, "abbot's crozier", "Crozier of Abbot Ponętowski", "The pastoral staff of an abbot, in three pieces. Olomouc, 1577 to 1587. Jagiellonian University Museum, Kraków.", .5, 1.2, tip=-90, yaw=180, shift=[0, .6, -.2]),
]


def flames(id, kind, points, x, z, yaw=0, y=None, **k): return P(id, K + kind, x, z, yaw, y, flames=points, **k)


def place():
    p, lights, walls = [], [], []
    put = lambda id, kind, x, z, yaw=0, y=None, **k: p.append(P("treasury_" + id, K + kind, x, z, yaw, y, **k))
    off = lambda yaw, k: (.02 * round(math.sin(math.radians(yaw))), .02 * round(math.cos(math.radians(yaw)))) if k.get("standing") and not k.get("fixed") else (0, 0)
    read = lambda id, x, z, yaw, y, text=None, **k: p.append(paper("treasury_" + id, x + off(yaw, k)[0], z + off(yaw, k)[1], yaw, y, "cathedral_treasury/" + (text or id), **k)) # Cards stand a little off the rough wall
    light = lambda id, x, z, y=2.0, e=1.0, r=6.0, c=CANDLE: lights.append(glow("treasury_" + id, x, z, y, e, r, c))
    hang = lambda name, x, z, yaw, y, prompt="Look at the painting": put("picture_" + name, "picture_" + name, x, z, yaw, y, picture=name, width=PICTURES[name][0], height=PICTURES[name][1], prompt=prompt)

    # --- The Chapel of the Resurrection. The altar is on the north wall, and the way through the room passes behind the chairs.
    for i, x in enumerate((-6, -2, 2, 6)):
        put(f"beam_{i}", "beam", x, -10, 90, 3.4)
    put("step", "step", 0, -13.95)
    p.append(flames("treasury_altar", "altar", ALTAR_FLAMES, 0, -14.28, 0, STEP, thing="candles"))
    foot = 1.19
    put("reredos", "reredos", 0, -14.84, 0, foot)
    put("picture_resurrection", "picture_resurrection", 0, -14.84, 0, foot + .22 + PAINTED[1] / 2, picture="resurrection", width=PAINTED[0], height=PAINTED[1], prompt="Look at the altarpiece", reach=.25)
    p.append(carve("treasury_risen", 0, -14.766, 0, foot + .22 + PAINTED[1] + .082, "HE IS RISEN, AS HE SAID", .095, material=LEAF, depth=.004, spacing=.1))
    for side, words in ((-1, "SAINT MATTHEW"), (1, "CHAPTER 28")): # On each side of the altar cross
        p.append(carve("treasury_risen_" + ("book" if side < 0 else "chapter"), side * .42, -14.756, 0, foot + .112, words, .062, material=LEAF, depth=.003, spacing=.12))
    for sd, name in ((-1, "christ"), (1, "paul")):
        put("niche_" + name, "niche_" + name, sd * 4.3, -14.84, 0, 1.12)
        put(f"kneeler_{name}", "kneeler", sd * 4.3, -13.55, 180)
        p.append(flames(f"treasury_sconce_{name}_0", "sconce", SCONCE_FLAME, sd * 4.3 - .52, -14.84, 0, 1.72, thing="candle")), p.append(flames(f"treasury_sconce_{name}_1", "sconce", SCONCE_FLAME, sd * 4.3 + .52, -14.84, 0, 1.72, thing="candle"))
    read("prayer_christ", -4.3, -13.33, 180, .878, "prayer_easter"), read("prayer_paul", 4.3, -13.33, 180, .878)
    p.append(flames("treasury_paschal", "paschal", [[0, 1.832, 0]], -2.75, -13.3, thing="Easter candle", size=2.2))
    for y, letter in ((1.56, "Α"), (1.33, "Ω")):
        p.append(carve("treasury_paschal_" + ("alpha" if letter == "Α" else "omega"), -2.75, -13.2725, 0, y, letter, .055, material="#8a1f2a r0.6", depth=.002, font="serif_bold", spacing=0))
    put("lectern", "lectern", 2.75, -13.3, 180), read("lesson", 2.75, -13.30, 180, 1.098)
    p.append(P("treasury_hymn_board", "cathedral_nave_hymn_board", 2.62, -14.84, 0, 1.55, rows=[67, 112, 18]))
    for row in range(4):
        for sd in (-1, 1):
            put(f"chairs_{'west' if sd < 0 else 'east'}_{row}", "chairs", sd * 2.25, -12.05 + .92 * row, 180)
    # The side walls: four meetings with the risen Christ, in order from the northwest corner
    for name, x, z, yaw in (("disciples", -7.9, -12.75, 90), ("magdalene", -7.9, -7.25, 90), ("emmaus", 7.9, -12.35, -90), ("galilee", 7.9, -6.65, -90)):
        w, h = PICTURES[name][:2]
        hang(name, x, z, yaw, 1.75), put("light_" + name, "light_" + name, x, z, yaw, 1.75)
        side = -1 if yaw == 90 else 1 # The card is to the picture's right
        read("card_" + name, x, z + side * (w / 2 + .27), yaw, 1.32, standing=True)
        light("picture_" + name, x * .86, z, 2.5, .5, 3.2)
    # The back wall
    put("organ", "organ", 0, -5.17, 180), put("stool", "stool", 0, -6.36)
    p.append(flames("treasury_organ_candle", "sconce", SCONCE_FLAME, .92, -5.1, 180, 1.5, thing="candle"))
    read("organs", -1.15, -5.1, 180, 1.4, standing=True)
    hang("easter_introit", 1.75, -5.1, 180, 1.62, "Look at the music"), hang("easter_marys", -2.0, -5.1, 180, 1.62, "Look at the music")
    read("card_introit", 1.75, -5.1, 180, 1.10, standing=True), read("card_marys", -2.0, -5.1, 180, 1.10, standing=True)
    for sd, name in ((-1, "hallam"), (1, "choir")):
        put("brass_" + name, "brass", sd * 4.6, -5.1, 180, 1.42), read("words_" + name, sd * 4.6, -5.137, 180, 1.65, fixed=True, standing=True)
        put(f"bench_{name}", "bench", sd * 4.6, -5.12, 180)
        p.append(flames(f"treasury_sconce_back_{name}", "sconce", SCONCE_FLAME, sd * 3.3, -5.1, 180, 1.85, thing="candle"))
    light("altar", 0, -13.0, 2.3, 1.5, 7), light("altar_west", -4.3, -13.9, 2.1, .8, 4.5), light("altar_east", 4.3, -13.9, 2.1, .8, 4.5), light("chapel_west", -4.4, -9.0, 2.8, 1.0, 6.5), light("chapel_east", 4.4, -9.0, 2.8, 1.0, 6.5), light("chapel_back", 0, -6.4, 2.4, .8, 5.5)

    # --- The treasury. Everything stands in pairs about x = 15.
    put("gate", "gate", 15, 1.3, 180, leaves=[{"size": [.84, 2.44, .03], "hinge": [side * .85, 1.3, 0], "middle": [-side * .42, 0, 0], "angle": side * 88, "bars": True} for side in (-1, 1)], title="gate", open=True, plays="cathedral_treasury_gate")
    put("span_0", "span", 13.98, -5.6), put("span_1", "span", 13.98, -11.2)
    put("border", "border", 15, -5.5, y=.002)
    for id, x, z, yaw, pieces in (("plate", 12.3, -2.3, 90, PLATE), ("crosses", 17.7, -2.3, -90, CROSSES), ("abbot", 12.3, -8.4, 90, ABBOT), ("saints", 17.7, -8.4, -90, SAINTS)):
        put("case_" + id, "case_" + id, x, z, yaw, pieces=pieces, front=CASE[1] / 2)
        light("case_" + id, x + (.9 if yaw == 90 else -.9), z, 2.5, .8, 4.5, "#ffe0b4")
    put("tower", "tower", 15, -8.4, pieces=MONSTRANCE, front=.42, lit=1.92)
    put("robes", "robes", 15, -14.84, pieces=ROBED, front=ROBES[1])
    light("robes_west", 13.4, -13.2, 2.6, .9, 4.5, "#ffe0b4"), light("robes_east", 16.6, -13.2, 2.6, .9, 4.5, "#ffe0b4"), light("tower", 15, -7.2, 2.7, .7, 5, "#ffe0b4")
    put("notice", "notice", 13.5, .25, 0), read("welcome", 13.5, .255, 0, 1.035)
    # Icons on the east wall, and the relief beyond them
    for name, x, z, yaw, y in (("hodegetria", 19.85, -.55, -90, 1.15), ("deesis", 19.85, -2.3, -90, 1.10), ("protection", 19.85, -4.05, -90, 1.12), ("nativity", 19.85, -13.1, -90, 1.05)):
        w, h = ICONS[name]
        put("icon_" + name, "icon_" + name, x - DEEP[name], z, yaw, y), put("icon_light_" + name, "icon_light_" + name, x, z, yaw, y + h / 2)
        read("card_" + name, x, z + w / 2 + .20, yaw, 1.28, standing=True)
        light("icon_" + name, 18.7, z, 2.6, .5, 3.0, "#ffe0b4")
    put("relief", "relief", 19.85, -8.4, -90), read("card_garden", 19.85, -7.0, -90, 1.28, standing=True), light("relief", 18.4, -8.4, 2.6, .8, 4, "#ffe0b4")
    # The west side: a bench by the steps, leaves of old books, and the table of copies
    put("bench_steps", "bench", 9.45, -2.0, 90)
    for name, z in (("bible_paul", -5.95 - .45), ("hours_nativity", -7.0), ("hours_visitation", -7.6)):
        hang(name, 8.1, z, 90, 1.60, "Look at the leaf")
    read("card_leaves", 8.1, -7.0, 90, 1.08, standing=True), light("steps", 9.8, -2.0, 2.5, .7, 5, "#ffe0b4"), light("leaves", 9.3, -7.0, 2.5, .6, 3.5, "#ffe0b4")
    put("handling", "handling", 8.62, -13.1, 90)
    for name, dz, title, size, more in (("chalice_pewter", -.52, "Chalice", [.14, .24, .14], {}), ("guild_tailors", 0, "Cross", [.26, .36, .03], {"lying": [-90, 0, 0], "grow": .8}), ("pyx", .52, "Ciborium", [.14, .30, .14], {})):
        put("copy_" + name, "copy", 8.62, -13.1 - dz, 90, .869, model=name, title=title, size=size, **more)
    read("card_handling", 8.1, -13.1, 90, 1.42, standing=True), hang("psalter_choir", 8.1, -12.25, 90, 1.62, "Look at the leaf"), hang("embroidery", 8.1, -14.05, 90, 1.62, "Look at the embroidery")
    read("card_psalter", 8.1, -12.25, 90, 1.12, standing=True), read("card_embroidery", 8.1, -14.05, 90, 1.16, standing=True)
    light("handling", 9.6, -13.1, 2.5, .8, 4.5, "#ffe0b4")
    put("pedestal_christ", "pedestal_christ", 19.35, -10.35, -90), read("card_christ", 19.85, -10.95 + .1, -90, 1.28, standing=True)
    return {"props": p, "lights": lights}


FLOORS = {"ossuary": {"floor": CHECKER, "ceiling": PLASTER}}

VIEWS = [
    {"name": "chapel", "level": 75, "at": [0, 1.67, -6.9], "yaw": 0, "pitch": -2},
    {"name": "altar", "level": 75, "at": [.9, 1.67, -11.9], "yaw": 14, "pitch": -2},
    {"name": "chapel_door", "level": 75, "at": [-7.4, 1.67, -9.6], "yaw": 316, "pitch": -3},
    {"name": "chapel_back", "level": 75, "at": [0, 1.67, -12.6], "yaw": 180, "pitch": -4},
    {"name": "chapel_statue", "level": 75, "at": [-3.6, 1.67, -11.9], "yaw": 14, "pitch": -4},
    {"name": "organ", "level": 75, "at": [1.2, 1.67, -7.9], "yaw": 156, "pitch": -6},
    {"name": "organ_keys", "level": 75, "at": [0, 1.67, -7], "yaw": 180, "pitch": -20, "station": "Generated/Props/TreasuryOrgan/Station", "use": True},
    {"name": "room", "level": 75, "at": [15.0, 1.67, .5], "yaw": 0, "pitch": -4},
    {"name": "from_chapel", "level": 75, "at": [8.6, 1.67, -9.4], "yaw": 285, "pitch": -4},
    {"name": "back", "level": 75, "at": [16.2, 1.67, -13.2], "yaw": 160, "pitch": -4},
    {"name": "monstrance", "level": 75, "at": [15.5, 1.67, -6.9], "yaw": 18, "pitch": -8},
    {"name": "robes", "level": 75, "at": [15.0, 1.67, -11.2], "yaw": 0, "pitch": -6},
    {"name": "plate", "level": 75, "at": [13.6, 1.67, -2.0], "yaw": 94, "pitch": -24},
    {"name": "crosses", "level": 75, "at": [16.4, 1.67, -2.3], "yaw": 270, "pitch": -24},
    {"name": "abbot", "level": 75, "at": [13.6, 1.67, -8.4], "yaw": 90, "pitch": -26},
    {"name": "saints", "level": 75, "at": [16.4, 1.67, -8.4], "yaw": 270, "pitch": -22},
    {"name": "icons", "level": 75, "at": [18.2, 1.67, -3.1], "yaw": 270, "pitch": -2},
    {"name": "relief", "level": 75, "at": [18.2, 1.67, -6.8], "yaw": 313, "pitch": -4},
    {"name": "handling", "level": 75, "at": [10.0, 1.67, -13.1], "yaw": 90, "pitch": -14},
    {"name": "leaves", "level": 75, "at": [9.6, 1.67, -7.0], "yaw": 90, "pitch": -6},
    {"name": "look_chalice", "level": 75, "at": [13.6, 1.67, -2.0], "yaw": 90, "pitch": 0, "station": "Generated/Props/TreasuryCasePlate/Look0", "use": True},
]
