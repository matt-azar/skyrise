"""The crypt, level 75 of the cathedral: Saint Peter's chapel, the bishops' tombs, the baptistery and the
foot of the stairs. Run cathedral.py, not this. The treasury and the ossuary are in cathedral_treasury.py.

Its stone comes from tools/cathedral/crypt_models.py, its figures from crypt_scans.py, its pictures from
crypt_pictures.py and its sounds from tools/audio/cathedral_crypt.py. Scripts are game/props/cathedral/crypt_*.gd.
"""
from cathedral_kit import *

K, S = "cathedral_crypt_", "cathedral/crypt_"
SPAN_Z = (6.5, 9.9) # Where stone arches cross the bishops' room and the baptistery
AXIS = 8.15 # The chapel's middle line, from the west wall to the altar in the east
TOMB = {"wide": 1.24, "long": 2.5, "top": 0.92}
ALTAR = {"wide": 1.9, "deep": 0.8, "top": 1.0}
FONT = {"across": 1.02, "top": 1.0, "bowl": 0.37, "spire": 0.72}
STEP = 0.06 # How high the altar's platform is
EFFIGIES = {"arden": 0.0, "lisle": 0.0, "wray": 0.0, "margaret": -0.04} # How far each is moved toward the head
# Name: width and height in meters, and its frame
PICTURES = {"baptism": (1.24, 1.947, "gilt"), "calling": (1.15, 1.08, "gilt"), "draught": (1.76, 1.029, "gilt"), "keys": (1.36, 0.858, "print"), "prison": (1.16, 0.937, "print"), "water": (0.72, 0.974, "print"), "peter": (1.12, 1.523, "gilt"), "lazarus": (1.6, 1.28, "gilt")}


def cm(name, x=0, y=0, z=0, yaw=0, **k):
    return {**model("cathedral_crypt", x, y, z, yaw, **k), "scene": f"res://art/models/cathedral_crypt/{name}.glb"}


def scan(name, x=0, y=0, z=0, yaw=0, **k):
    return {**model("cathedral_crypt_" + name, x, y, z, yaw, **k), "scene": f"res://art/models/cathedral_crypt_{name}/cathedral_crypt_{name}.gltf"}


# --- Furniture ------------------------------------------------------------------------------------------

def stone_bench(long, seats):
    q = [s(long, .09, .44, 0, .36, .22, CARVED, r=.018), b(long - .1, .04, .38, 0, .32, .2, CARVED)]
    for x in [-long / 2 + .22, long / 2 - .22] + ([0] if long > 2.4 else []):
        q += [s(.2, .32, .34, x, 0, .19, CARVED), b(.26, .06, .4, x, 0, .2, CARVED)]
    return prop(q, seats=[{"at": [rn((i - (seats - 1) / 2) * long / seats), .45, .24], "size": [.6, 1.0, .46]} for i in range(seats)])


def oak_bench(long, seats):
    q = [s(long, .045, .36, 0, .425, 0, OAK_LOOSE, r=.01), b(long - .3, .1, .03, 0, .31, 0, OAK_LOOSE)]
    for x in (-long / 2 + .16, long / 2 - .16):
        q += [prism([[-.17, 0], [-.08, 0], [0, .09], [.08, 0], [.17, 0], [.13, .43], [-.13, .43]], .05, x, 0, 0, OAK_LOOSE, turn=[0, 90, 0])]
    return prop(q + [hit(long, .4, .3, 0, 0, 0)], seats=[{"at": [rn((i - (seats - 1) / 2) * long / seats), .47, 0], "size": [.6, 1.0, .46]} for i in range(seats)])


KNEELER_TOP = (.68, .035, .36, 0, .84, .22) # It slopes down to whoever kneels, at -Z.


def kneeler():
    q = [s(.62, .1, .5, 0, 0, -.12, OAK_LOOSE)]
    q += [s(.05, .86, .3, x, 0, .24, OAK_LOOSE) for x in (-.29, .29)] + [b(.54, .5, .025, 0, .26, .36, OAK_LOOSE), b(*KNEELER_TOP, OAK_LOOSE, turn=[-14, 0, 0]), lip(KNEELER_TOP, -14, .66, OAK_LOOSE, -1), hit(.66, .06, .30, 0, .82, .22)]
    q += recess(.12, .44, 0, .29, .3475, 180)
    q += [rested("HymnBlue", KNEELER_TOP, -14, -.13, -.055, 184), rested("PrayerBlack", KNEELER_TOP, -14, .15, -.075, 171)]
    return prop(q, models=[made_of("kneeling_pad_crypt", 0, .099, -.2)], script=S + "kneeler", seats=[{"at": [0, .36, -.26], "size": [.56, 1.1, .4]}])


def sconce(candles=1):
    """An iron bracket for the wall, and its candles."""
    q = [b(.09, .24, .014, 0, -.2, .007, IRON_MAT, r=.004), tube([[0, -.12, .01], [0, -.16, .08], [0, -.1, .15], [0, -.02, .16]], .009, IRON)]
    spread = [rn((i - (candles - 1) / 2) * .13) for i in range(candles)]
    if candles > 1:
        q += [tube([[spread[0], -.015, .16], [0, -.035, .16], [spread[-1], -.015, .16]], .008, IRON)]
    for x, h in zip(spread, (.13, .17, .11)):
        q += [lathe([[0, -.012], [.03, -.01], [.045, .004], [.042, .006], [.02, -.002], [0, -.002]], x, 0, .16, IRON, 14), cyl(.034, h, x, 0, .16, WAX), lathe([[.017, 0], [.023, .01], [.019, .045], [.0165, .05]], x, h * .55, .16, WAX, 10)]
    return prop(q, script=S + "light")


SCONCE = {1: [[0, .132, .16]], 3: [[-.13, .132, .16], [0, .172, .16], [.13, .112, .16]]}


def floor_candle(script="light"):
    """A tall bronze candlestick that stands on the floor on three feet, and its candle."""
    q = [lathe([[0, .04], [.10, .045], [.125, .06], [.128, .075], [.105, .09], [.06, .11], [.036, .15], [.026, .20], [.040, .225], [.046, .24], [.040, .255], [.024, .28], [.020, .40], [.022, .58], [.036, .60], [.050, .63], [.052, .65], [.040, .68], [.024, .70], [.018, .84], [.020, .96], [.034, .98], [.042, .995], [.030, 1.015], [.022, 1.03], [.040, 1.05], [.082, 1.072], [.090, 1.088], [.084, 1.09], [.04, 1.078], [0, 1.078]], 0, 0, 0, BRONZE, 24), hit(.24, 1.1, .24, 0, 0, 0)]
    q += [tube([[.09 * math.cos(a), .07, .09 * math.sin(a)], [.135 * math.cos(a), .055, .135 * math.sin(a)], [.155 * math.cos(a), .02, .155 * math.sin(a)], [.175 * math.cos(a), .012, .175 * math.sin(a)]], .015, BRONZE) for a in (.52, 2.62, 4.71)]
    return prop(q + [lathe([[0, 0], [.029, 0], [.029, .018], [.0265, .024], [.026, .222], [.021, .232], [.010, .226], [0, .225]], 0, 1.078, 0, WAX, 16)], merge=True, lods=True, script=S + script)


def tool_table():
    q = [s(.44, .035, .8, 0, .76, 0, OAK_LOOSE, r=.008), b(.38, .08, .72, 0, .68, 0, OAK_LOOSE), b(.36, .025, .7, 0, .2, 0, OAK_LOOSE), b(.4, .006, .5, 0, .794, 0, COBALT_LOOSE), b(.05, .02, .05, 0, .225, .2, WAX)]
    q += [lathe([[0, 0], [.028, 0], [.032, .05], [.02, .09], [.03, .16], [.026, .5], [.034, .56], [.034, .68], [0, .68]], x, 0, z, OAK_LOOSE, 12) for x in (-.16, .16) for z in (-.34, .34)]
    q += [lathe([[0, 0], [.075, 0], [.085, .02], [.09, .2], [.06, .26], [.035, .28], [.035, .32], [.045, .33], [0, .33]], 0, .225, -.18, "#6b4632 r0.6", 18), cyl(.06, .03, 0, .555, -.18, "#b59a6d r1")] # A jar of oil below
    return prop(q + [hit(.4, .7, .74, 0, 0, 0)])


def candle_stand():
    q = [b(1.06, .012, .15, 0, .785 + .13 * i - .012, .15 - .15 * i, IRON) for i in range(3)] + [b(1.08, .035, .008, 0, .775 + .13 * i, .225 - .15 * i, IRON) for i in range(3)]
    q += [cyl(.034, .006, -.44 + .11 * k, .785 + .13 * i, .15 - .15 * i, "#1a1c1e r0.6 m0.5") for i in range(3) for k in range(9)]
    for x in (-.5, .5):
        q += [tube([[x, .02, .26], [x, .06, .2], [x, .4, .06], [x, .78, .16]], .013, IRON), tube([[x, .02, -.26], [x, .06, -.2], [x, .5, -.08], [x, 1.04, -.17]], .013, IRON), tube([[x, .4, .06], [x, .45, -.09]], .009, IRON)]
    q += [b(1.0, .02, .02, 0, .4, .06, IRON), s(.7, .2, .24, 0, .12, 0, OAK_LOOSE), b(.3, .01, .03, 0, .32, .03, "#121314 r1")] + [b(.02, .12, .3, x, 0, 0, IRON) for x in (-.36, .36)] # A box for candle ends
    return prop(q + [hit(1.06, 1.05, .5, 0, 0, 0)], script=S + "candles")


def cupboard():
    q = [s(.05, 1.75, .36, x, 0, .18, OAK_LOOSE) for x in (-.52, .52)] + [b(1.0, 1.75, .02, 0, 0, .01, DARKOAK), s(1.0, .14, .35, 0, 0, .18, OAK_LOOSE), b(1.0, .1, .35, 0, 1.65, .18, OAK_LOOSE), b(1.18, .05, .44, 0, 1.75, .2, OAK_LOOSE, r=.012), b(1.12, .03, .4, 0, 1.72, .19, OAK_LOOSE)]
    q += [b(.99, .025, .31, 0, y, .17, OAK_LOOSE) for y in (.6, 1.12)] + [b(.04, 1.5, .03, 0, .15, .33, OAK_LOOSE)]
    q += [cyl(.032, .24, -.42 + .042 * i, 1.145 + .032 * (j % 2) * 0, .1 + .05 * j, WAX) for i in range(9) for j in range(3)] # Candles, standing
    q += [lathe([[0, 0], [.07, 0], [.08, .02], [.085, .17], [.05, .22], [.03, .24], [.036, .28], [0, .28]], x, .625, .17, m, 16) for x, m in ((-.36, "#6b4632 r0.6"), (-.16, "#5f3d2c r0.6"), (.05, "#6b4632 r0.6"))]
    q += [b(.2, .1, .14, .34, 1.145, .17, "#7c6a4a r0.9"), b(.16, .05, .1, .34, 1.245, .17, PAPER), b(.28, .16, .2, .3, .625, .17, COBALT_LOOSE, r=.03)]
    q += [lathe([[0, 0], [.12, 0], [.13, .2], [.125, .22], [.11, .2], [.1, .02], [0, .02]], -.2, .14, .18, "#6c6d6c r0.5 m0.7", 18)]
    return prop(q + [hit(1.1, 1.7, .1, 0, 0, .05)], script=S + "leaf")


CUPBOARD = [{"size": [.485, 1.48, .028], "hinge": [side * .495, .9, .35], "middle": [-side * .2425, 0, 0], "angle": side * 112, "bands": [[[.3, 1.2, .012], [0, 0, .014], "cathedral_oak_loose"], [[.03, .05, .02], [-side * .2, 0, .022], IRON]]} for side in (-1, 1)]


def candlestick(tall=.42):
    """A brass altar candlestick on a round foot, and its candle. The flame is at tall + 0.255."""
    q = [lathe([[0, 0], [.082, 0], [.084, .008], [.074, .016], [.070, .026], [.048, .034], [.024, .052], [.017, .075], [.026, .092], [.030, .104], [.024, .118], [.013, .132], [.011, .2], [.013, tall - .12], [.024, tall - .105], [.026, tall - .092], [.016, tall - .075], [.012, tall - .05], [.026, tall - .026], [.044, tall - .012], [.047, tall], [.042, tall], [.02, tall - .006], [0, tall - .006]], 0, 0, 0, BRASS, 24)]
    q += [lathe([[0, 0], [.019, 0], [.019, .015], [.0165, .02], [.016, .236], [.013, .243], [0, .24]], 0, tall - .006, 0, WAX, 14)]
    return prop(q, merge=True, lods=True, script=S + "light")


CANDLESTICK = [[0, .655, 0]]


# --- Saint Peter's chapel -----------------------------------------------------------------------------------

def platform(): return prop([s(2.75, STEP, 3.9, 0, 0, 0, CARVED, r=.012), b(2.55, .003, 3.7, 0, STEP, 0, "cathedral_checker")])


def altar():
    w, d, h = ALTAR["wide"], ALTAR["deep"], ALTAR["top"]
    q = [hit(w, h + .02, d, 0, 0, 0)]
    q += [b(1.56, .886, .010, 0, .096, d / 2 - .066, "#7a1f1c r0.95")] # What the frontal is sewn to
    return prop(q, models=[cm("altar"), cm("altar_cloth"), scan("altar_cross", 0, h + .006, -.2), open_book(.36, h + .008, .12, -8)])


def niche():
    return prop([hit(.70, 1.1, .56, 0, 0, .29)], models=[cm("niche"), scan("peter", 0, 1.158, .27)])


def hanging_lamp():
    """The sanctuary lamp, y = 0 at the bottom of its bowl. Its script adds the oil, the flame and what can be done."""
    q = [lathe([[0, 0], [.010, .004], [.018, .016], [.010, .028], [.022, .040], [.060, .062], [.098, .100], [.118, .148], [.122, .168], [.130, .174], [.130, .188], [.120, .192], [.110, .180], [.106, .150], [.086, .108], [.050, .075], [0, .066]], 0, 0, 0, BRASS, 32)]
    q += [lathe([[.052, 0], [.070, .02], [.076, .07], [.072, .12], [.080, .15], [.077, .15], [.069, .12], [.073, .07], [.067, .02], [.050, .003]], 0, .125, 0, "#a81822 r0.06 a0.45 g0.25", 24)]
    for i in range(3):
        a = 2 * math.pi * i / 3 + .5
        q += [sph(.022, .03, .022, .126 * math.cos(a), .20, .126 * math.sin(a), BRASS, 10)]
        links = 13
        for k in range(links): # A chain of small links, each a turn from the last
            t = (k + .5) / links
            r = .126 * (1 - t) + .022 * t
            q += [b(.0045, .042, .013, r * math.cos(a), .215 + .40 * t - .02, r * math.sin(a), BRASS, turn=[0, 90 * (k % 2) + math.degrees(-a), 0])]
    q += [lathe([[0, 0], [.034, .004], [.046, .016], [.024, .03], [.012, .045], [0, .05]], 0, .612, 0, BRASS, 20), tube([[0, .65, 0], [0, 1.68, 0]], .006, BRASS, sides=6)]
    q += [lathe([[0, 0], [.02, .002], [.05, .02], [.06, .03], [.06, .04], [0, .04]], 0, 1.65, 0, BRASS, 18)]
    return prop(q, merge=True, lods=True, script=S + "lamp")


def tablet(wide, high):
    """A smooth panel of stone let into the rough wall, for carved words. y = 0 is its foot."""
    return prop([s(wide, high, .030, 0, 0, .008, CARVED, r=.006), b(wide + .07, .030, .045, 0, -.030, .012, CARVED), b(wide + .07, .030, .045, 0, high, .012, CARVED)])


TABLETS = {"rock": (2.35, .46), "lazarus": (2.75, .36), "beloved": (2.95, .30), "nations": (4.3, .92)}


# --- The bishops -------------------------------------------------------------------------------------------------

BISHOPS = [ # Who, where, the chest's sides, and what is carved on its foot: words and their height
    ("arden", (-16.6, 4.9), "tomb_saints", (("THOMAS ARDEN", .056), ("FIRST BISHOP", .034), ("1841 TO 1912", .034), None, ("LORD, I HAVE LOVED THE", .026), ("HABITATION OF THY HOUSE", .026), ("PSALM 26:8", .02))),
    ("lisle", (-16.6, 11.5), "tomb_tracery", (("EDWARD LISLE", .056), ("SECOND BISHOP", .034), ("1858 TO 1934", .034), None, ("LET US GO INTO THE", .026), ("HOUSE OF THE LORD", .026), ("PSALM 122:1", .02))),
    ("wray", (-12.4, 4.9), "tomb_saints", (("HENRY WRAY", .056), ("THIRD BISHOP", .034), ("1879 TO 1952", .034), None, ("THY WORD IS A LAMP", .026), ("UNTO MY FEET", .026), ("PSALM 119:105", .02))),
    ("margaret", (-12.4, 11.5), "tomb_tracery", (("MARGARET ARDEN", .056), ("FOUNDER OF THE CHOIR SCHOOL", .026), ("1846 TO 1920", .034), None, ("I WILL SING UNTO THE LORD", .026), ("AS LONG AS I LIVE", .026), ("PSALM 104:33", .02))),
]


def tomb(who, sides):
    w, long, top = TOMB["wide"], TOMB["long"], TOMB["top"]
    m = [cm(sides), scan(who, 0, top - .004, .0 + EFFIGIES[who])]
    if sides == "tomb_saints": # Six saints under arches, on both long sides
        m += [scan("saints", side * (w / 2 - .152), .178, 0, side * 90, scale=.825) for side in (-1, 1)]
    return prop([hit(w + .1, top, long + .1, 0, 0, 0), hit(.55, .3, 1.9, 0, top, 0)], models=m)


def crucifix(): return prop([], models=[scan("crucifix", 0, 0, .17)])


def side_altar():
    """A narrow stone table on two carved brackets, with a linen runner."""
    q = [s(1.5, .075, .44, 0, .86, .22, CARVED, r=.014), b(1.42, .045, .38, 0, .815, .19, CARVED), b(1.40, .022, .34, 0, .795, .17, CARVED)]
    q += [b(.52, .006, .452, 0, .935, .224, LINEN), b(.52, .24, .005, 0, .70, .4485, LINEN), b(.52, .010, .006, 0, .702, .4500, GILT), b(.030, .13, .004, 0, .755, .4518, GILT), b(.09, .028, .004, 0, .81, .4518, GILT)]
    return prop(q + [hit(1.5, .94, .42, 0, 0, .21)], models=[cm("bracket", x, .432, 0, scale=1.65) for x in (-.52, .52)])


# --- The baptistery -------------------------------------------------------------------------------------------------

def font():
    q = [hit(1.02, 1.0, 1.02, 0, 0, 0)]
    return prop(q, models=[cm("font")], script=S + "font")


def basin(): return prop([hit(.78, .95, .36, 0, 0, .18)], models=[cm("basin")], script=S + "tap")


def paschal():
    """The Easter candle on its stand, with the cross, the first and last Greek letters and five grains of incense."""
    q = [lathe([[0, 0], [.20, 0], [.205, .012], [.19, .024], [.17, .03], [.10, .055], [.055, .10], [.035, .16], [.048, .19], [.054, .205], [.044, .225], [.026, .245], [.024, .55], [.040, .57], [.050, .595], [.040, .62], [.024, .64], [.022, .93], [.032, .95], [.055, .975], [.105, 1.0], [.110, 1.012], [.098, 1.014], [.055, .995], [0, .995]], 0, 0, 0, BRASS, 28)]
    q += [lathe([[.047, 0], [.052, .004], [.052, .045], [.043, .05]], 0, .995, 0, BRASS, 20), lathe([[0, 0], [.039, 0], [.039, .92], [.034, .935], [.015, .928], [0, .925]], 0, .998, 0, "#efe6cf r0.5", 24)]
    red, face = "#8f1d22 r0.6", .0385
    q += [b(.012, .23, .004, 0, 1.36, face, red), b(.0045, .012, .110, 0, 1.485, 0, "none", solid=False)][:1]
    q += [tube([[.0395 * math.sin(a), 1.50, .0395 * math.cos(a)] for a in (-.95, -.6, -.3, 0, .3, .6, .95)], .006, red, sides=5)]
    alpha = [[-.017, 0], [-.012, 0], [-.008, .012], [.008, .012], [.012, 0], [.017, 0], [.003, .04], [-.003, .04]]
    q += [prism(alpha, .003, 0, 1.635, face, red)]
    omega = [[.017 * math.sin(a), .020 + .019 * math.cos(a), face + .001] for a in [math.radians(-150 + 25 * i) for i in range(13)]]
    q += [tube([[-.019, 0.002, face + .001]] + omega + [[.019, .002, face + .001]], .0028, red, 0, 1.285, 0, sides=5)]
    q += [sph(.012, .012, .012, x, y, z, GILT, 8) for x, y, z in ((0, 1.50, .043), (0, 1.57, .041), (0, 1.40, .041), (.027, 1.50, .031), (-.027, 1.50, .031))]
    return prop(q + [hit(.34, 1.2, .34, 0, 0, 0)], merge=True, lods=True, script=S + "light")


def baptism_table():
    """What a baptism needs: shells to pour with, towels, and the ewer's place."""
    q = [s(1.3, .04, .46, 0, .82, .25, OAK_LOOSE, r=.008), b(1.2, .10, .40, 0, .72, .25, OAK_LOOSE), b(1.16, .03, .38, 0, .22, .25, OAK_LOOSE), b(1.34, .004, .30, 0, .86, .25, LINEN)] + [b(.004, .16, .30, side * .6545, .70, .25, LINEN) for side in (-1, 1)]
    q += [lathe([[0, 0], [.028, 0], [.034, .05], [.022, .08], [.03, .14], [.024, .22], [.034, .26], [.026, .5], [.036, .58], [.036, .73], [0, .73]], x, 0, z, OAK_LOOSE, 14) for x in (-.56, .56) for z in (.09, .41)]
    q += [s(.34, .038, .25, .02 * (i % 2), .25 + .040 * i, .25, LINEN, r=.017, turn=[0, (i * 5) % 7 - 3, 0]) for i in range(4)] + [s(.30, .036, .22, .38, .864 + .038 * i, .25, LINEN, r=.016, turn=[0, i * 3 - 3, 0]) for i in range(3)]
    q += [lathe([[0, 0], [.10, 0], [.17, .012], [.185, .02], [.18, .025], [.10, .008], [0, .006]], -.08, .864, .25, "#b9b4a6 r0.3 m0.85", 28)]
    m = [scan("shell", x, .871, z, yaw, turn=[-90, yaw, 0]) for x, z, yaw in ((-.13, .30, 20), (-.03, .30, -35), (-.07, .19, 160))]
    return prop(q + [hit(1.3, .84, .44, 0, 0, .25)], models=m)


def picture(name):
    w, h, _ = PICTURES[name]
    return prop([b(w + .02, h + .02, .012, 0, -h / 2 - .01, .008, "#1f1712 r0.9")], models=[cm(f"frame_{name}")], script=S + "picture")


PROPS = {
    # What finishes the vaults, and arches for the plain rooms
    K + "edge": prop([], models=[cm("edge")]), K + "edge_pier": prop([hit(.5, 2.0, .76, 0, 0, -.4)], models=[cm("edge_pier")]), K + "edge_half": prop([hit(.4, 2.0, .76, 0, 0, -.4)], models=[cm("edge_half")]),
    K + "pendant": prop([], models=[cm("pendant")]), K + "corbel": prop([], models=[cm("corbel")]),
    K + "span": prop([hit(.36, 2.45, .4, x, 0, 0) for x in (-5.72, 5.72)], models=[cm("span")]),
    # Things for any room
    K + "bench": stone_bench(3.0, 3), K + "bench_short": stone_bench(1.9, 2), K + "oak_bench": oak_bench(1.7, 2), K + "sconce": sconce(1), K + "sconce_three": sconce(3), K + "floor_candle": floor_candle(), K + "candlestick": candlestick(),
    K + "kneeler": kneeler(), K + "tool": prop(script=S + "tool"), **{K + "picture_" + name: picture(name) for name in PICTURES}, K + "side_altar": side_altar(), **{K + "tablet_" + name: tablet(*size) for name, size in TABLETS.items()},
    # Saint Peter's chapel
    K + "platform": platform(), K + "altar": altar(), K + "frontal": prop(script=S + "picture"), K + "niche": niche(), K + "lamp": hanging_lamp(), K + "table": tool_table(), K + "candles": candle_stand(), K + "cupboard": cupboard(),
    # The bishops' tombs
    **{K + "tomb_" + who: tomb(who, sides) for who, _, sides, _ in BISHOPS}, K + "tomb_candle": floor_candle("tomb"), K + "crucifix": crucifix(),
    # The baptistery
    K + "font": font(), K + "basin": basin(), K + "paschal": paschal(), K + "baptism_table": baptism_table(),
    # The foot of the stairs
    K + "shelf": prop([b(.7, .04, .24, 0, 0, .12, OAK_LOOSE, r=.006)] + [prism([[0, 0], [.03, 0], [.2, .2], [0, .2]], .04, x, -.2, 0, OAK_LOOSE, turn=[0, -90, 0]) for x in (-.25, .25)]),
    K + "sign": prop([b(1.5, .72, .035, 0, -.36, .0175, OAK_LOOSE, r=.006)] + [b(1.56, .04, .06, 0, y, .03, OAK_LOOSE, r=.006) for y in (-.40, .36)]),
}


def flames(id, kind, points, x, z, yaw=0, y=None, **k): return P(id, K + kind, x, z, yaw, y, flames=points, **k)


def place():
    p, lights = [], []
    put = lambda id, kind, x, z, yaw=0, y=None, **k: p.append(P("crypt_" + id, K + kind, x, z, yaw, y, **k))
    fire = lambda id, kind, points, x, z, yaw=0, y=None, **k: p.append(flames("crypt_" + id, kind, points, x, z, yaw, y, **k))
    read = lambda id, text, x, z, yaw, y, **k: p.append(paper("crypt_" + id, x, z, yaw, y, "cathedral_crypt/" + text, **k))
    words = lambda id, x, z, yaw, y, text, height, **k: p.append(carve("crypt_words_" + id, x, z, yaw, y, text, height, **k))
    light = lambda id, x, z, y=2.0, e=1.0, r=6.0, c=CANDLE: lights.append(glow("crypt_" + id, x, z, y, e, r, c))
    hang = lambda name, x, z, yaw, y, prompt="Look at the painting", **k: put("picture_" + name, "picture_" + name, x, z, yaw, y, picture=name, width=PICTURES[name][0], height=PICTURES[name][1], prompt=prompt, **k)

    # --- Saint Peter's chapel. First what finishes its vaults.
    for i, x in enumerate((-6, -2, 2, 6)):
        put(f"edge_north_{i}", "edge", x, 2.15), put(f"edge_south_{i}", "edge", x, 14.15, 180)
    for side, x in (("west", -4), ("east", 4)):
        put(f"pier_north_{side}", "edge_pier", x, 2.15), put(f"pier_south_{side}", "edge_pier", x, 14.15, 180)
    put("pier_south_middle", "edge_pier", 0, 14.15, 180), put("pendant", "pendant", 0, 2.03)
    for side, x in (("west", -7.7), ("east", 7.7)):
        put(f"half_north_{side}", "edge_half", x, 2.15), put(f"half_south_{side}", "edge_half", x, 14.15, 180)
        for i, z in enumerate((6.15, 10.15)):
            put(f"corbel_{side}_{i}", "corbel", x * 7.86 / 7.7, z)
    # The altar stands in the east, with Saint Peter behind it.
    ax = 6.3
    put("platform", "platform", 6.5, AXIS), put("altar", "altar", ax, AXIS, -90, STEP), put("niche", "niche", 7.9, AXIS, -90)
    put("frontal", "frontal", ax - ALTAR["deep"] / 2 + .058, AXIS, -90, STEP + .10 + .44, picture="frontal", width=1.55, height=.88, prompt="Look at the altar frontal", off=.012)
    for side, dz in (("north", -.62), ("south", .62)):
        fire(f"altar_candle_{side}", "candlestick", CANDLESTICK, ax + .2, AXIS + dz, -90, STEP + ALTAR["top"] + .006, thing="candle")
    words("peter", 7.9 - .6, AXIS, -90, .80, "SAINT PETER", .034, material="#3b342b r0.9", depth=.004)
    put("lamp", "lamp", 5.35, 7.0, -90, 1.86)
    put("table", "table", 7.62, 9.72, -90)
    for kind, dz in (("oil", .14), ("taper", -.18)):
        put("tool_" + kind, "tool", 7.62, 9.72 + dz, -90, .8, tool=kind)
    read("lamp_note", "lamp", 7.88, 9.72, -90, 1.42, standing=True)
    put("candles", "candles", 7.45, 6.72, -90)
    put("kneeler_north", "kneeler", 4.62, AXIS - .62, 90), put("kneeler_south", "kneeler", 4.62, AXIS + .62, 90)
    # Pews need 1.40 m from row to row, which leaves 0.76 m to walk in. One reaches 0.27 m to its front and 0.37 m to its back.
    # The nave pew has two sorts, `cathedral_nave_pew` and `cathedral_nave_pew_b`, whose books lie differently. Take them in turns.
    for i, x in enumerate((3.05, 1.65, -1.45, -2.85)):
        for side, dz in (("north", -1.42), ("south", 1.42)):
            p.append(P(f"crypt_pew_{side}_{i}", "cathedral_nave_pew" + ("_b" if i % 2 else ""), x, AXIS + dz, 90))
    # Saint Peter's life, along the south wall from the east, and north of the altar
    for name, x, prompt in (("calling", 6, "Look at the painting"), ("draught", 2, "Look at the painting"), ("keys", -2, "Look at the engraving"), ("prison", -6, "Look at the engraving")):
        w, h, _ = PICTURES[name]
        hang(name, x, 14.86, 180, 1.66, prompt)
        put(f"bench_{name}", "bench_short", x, 14.85, 180)
        read("plate_" + name, name, x, 14.86, 180, 1.66 - h / 2 - .20, standing=True)
        for side in (-1, 1):
            if side > 0 or name != "calling":
                fire(f"sconce_{name}_{'west' if side < 0 else 'east'}", "sconce", SCONCE[1], x + side * 1.28, 14.86, 180, 1.62, thing="candle")
        light(name, x, 13.7, 2.1, .9, 4.5)
    hang("water", 5.9, 1.41, 0, 1.62, "Look at the engraving"), read("plate_water", "water", 5.9, 1.41, 0, .93, standing=True)
    fire("sconce_water", "sconce_three", SCONCE[3], 4.95, 1.42, 0, 1.6)
    hang("peter", -7.89, AXIS, 90, 1.72), read("plate_peter", "peter", -7.89, AXIS, 90, .76, standing=True)
    for side, dz in (("north", -1.1), ("south", 1.1)):
        fire(f"sconce_west_{side}", "sconce_three", SCONCE[3], -7.89, AXIS + dz, 90, 1.62)
    put("tablet_rock", "tablet_rock", -7.89, AXIS, 90, 2.63), words("rock_1", -7.868, AXIS, 90, 2.94, "THOU ART PETER, AND UPON THIS ROCK", .085), words("rock_2", -7.868, AXIS, 90, 2.80, "I WILL BUILD MY CHURCH", .085), words("rock_3", -7.868, AXIS, 90, 2.69, "MATTHEW 16:18", .05)
    put("cupboard", "cupboard", -5.9, 1.42, leaves=CUPBOARD, title="cupboard", says="Candles, lamp oil and clean linen.")
    light("altar", 5.0, AXIS, 2.4, 1.5, 6.5), light("niche", 6.9, AXIS, 2.7, .45, 3.0), light("pews", .0, AXIS, 2.6, 1.1, 7), light("west", -6.9, AXIS, 2.2, 1.0, 5.5), light("lift", 0, 3.6, 2.3, .8, 5), light("north_east", 5.4, 3.0, 2.1, .7, 4.5), light("north_west", -5.6, 3.2, 2.1, .7, 5), light("votive", 6.9, 6.7, 1.5, .6, 3)

    # --- The bishops' tombs
    for i, z in enumerate(SPAN_Z):
        put(f"span_founders_{i}", "span", -13.98, z), put(f"span_spring_{i}", "span", 13.98, z)
    for who, (x, z), _, lines in BISHOPS:
        put("tomb_" + who, "tomb_" + who, x, z, 90) # Heads to the west, so that they face the east
        near = 1 if z < AXIS else -1
        fire("tomb_candle_" + who, "tomb_candle", [[0, 1.313, 0]], x + 1.02, z + near * 1.0, bishop=who, **({"thing": "candle"}))
        y = .755
        for n, line in enumerate(lines):
            if line is None:
                y -= .022
                continue
            text, high = line
            y -= high
            words(f"{who}_{n}", x + TOMB["long"] / 2 - .1 - .030, z, 90, y, text, high, material="#352e26 r0.9", depth=.003, spacing=.06)
            y -= .023
    put("crucifix", "crucifix", -19.87, 8.2, 90, 1.12), put("crucifix_table", "side_altar", -19.87, 8.2, 90)
    for side, dz in (("north", -.55), ("south", .55)):
        fire(f"crucifix_candle_{side}", "candlestick", CANDLESTICK, -19.62, 8.2 + dz, 90, .936, thing="candle")
    put("founders_kneeler_north", "kneeler", -18.45, 7.72, -90), put("founders_kneeler_south", "kneeler", -18.45, 8.68, -90)
    for side, dz in (("north", -1.1), ("south", 1.1)):
        p.append(P(f"crypt_founders_pew_{side}", "cathedral_nave_pew", -9.6, 8.2 + dz, -90))
    hang("lazarus", -14.5, 14.86, 180, 1.72), put("bench_lazarus", "bench", -14.5, 14.85, 180), read("plate_lazarus", "lazarus", -14.5, 14.86, 180, .82, standing=True)
    put("tablet_lazarus", "tablet_lazarus", -14.5, 14.86, 180, 2.67), words("lazarus_1", -14.5, 14.838, 180, 2.86, "I AM THE RESURRECTION, AND THE LIFE", .10), words("lazarus_2", -14.5, 14.838, 180, 2.73, "JOHN 11:25", .055)
    read("hallam", "hallam", -18.0, 1.41, 0, 1.6, standing=True)
    for i, (x, z, yaw, y) in enumerate(((-19.86, 6.0, 90, 1.7), (-19.86, 10.4, 90, 1.7), (-15.9, 14.86, 180, 1.66), (-13.1, 14.86, 180, 1.66), (-19.1, 1.42, 0, 1.7), (-13.4, 1.42, 0, 1.7), (-8.08, 8.2, -90, 1.8))):
        fire(f"sconce_founders_{i}", "sconce_three" if i in (0, 1, 6) else "sconce", SCONCE[3 if i in (0, 1, 6) else 1], x, z, yaw, y, thing="candles" if i in (0, 1, 6) else "candle")
    light("crucifix", -18.7, 8.2, 2.4, 1.3, 5), light("tombs_north", -14.5, 5.9, 2.5, 1.2, 6.5), light("tombs_south", -14.5, 10.6, 2.5, 1.2, 6.5), light("tombs_west_north", -18.6, 3.8, 2.4, .8, 5), light("tombs_west_south", -18.6, 12.6, 2.4, .8, 5), light("founders_east", -9.8, 8.2, 2.3, .9, 5.5), light("lazarus", -14.5, 13.6, 2.4, 1.0, 5), light("founders_north", -14.6, 2.6, 2.2, .7, 5.5)

    # --- The baptistery
    x, z = 14.0, 8.2
    put("font", "font", x, z, flames=[[-1.25, .95, -.85, 1.2], [.2, 1.0, 3.2, .8], [5.7, .7, -.6, .8], [5.7, .7, .6, .8]])
    fire("paschal", "paschal", [[0, 1.925, 0]], x - 1.2, z - .85, -55, .0, thing="Easter candle", size=2.2)
    hang("baptism", 19.86, z, -90, 1.99), put("baptism_ledge", "side_altar", 19.87, z, -90)
    for side, dz in (("north", -.60), ("south", .60)):
        fire(f"baptism_candle_{side}", "candlestick", CANDLESTICK, 19.62, z + dz, -90, .936, thing="candle")
    read("plate_baptism", "baptism", 19.41, z, -90, .56, standing=True)
    put("tablet_beloved", "tablet_beloved", 19.86, z, -90, 3.12), words("beloved_1", 19.838, z, -90, 3.29, "THOU ART MY BELOVED SON, IN WHOM I AM WELL PLEASED", .072), words("beloved_2", 19.838, z, -90, 3.18, "MARK 1:11", .05)
    for i, (text, high) in enumerate((("GO YE THEREFORE, AND TEACH ALL NATIONS,", .13), ("BAPTIZING THEM IN THE NAME OF THE FATHER,", .13), ("AND OF THE SON, AND OF THE HOLY GHOST", .13), ("MATTHEW 28:19", .07))):
        words(f"nations_{i}", x, 14.838, 180, (2.55, 2.34, 2.13, 1.96)[i], text, high)
    put("tablet_nations", "tablet_nations", x, 14.86, 180, 1.88)
    put("bench_nations", "bench", x, 14.85, 180)
    put("basin", "basin", 11.2, 1.41), put("baptism_table", "baptism_table", 12.65, 1.41), put("ewer", "tool", 12.25, 1.66, 0, .864, tool="ewer"), read("baptism_note", "font", 12.65, 1.41, 0, 1.5, standing=True)
    for side, dz in (("north", -1.1), ("south", 1.1)):
        p.append(P(f"crypt_spring_pew_{side}", "cathedral_nave_pew", 10.9, z + dz, 90))
    put("bench_baptism", "bench_short", 17.9, 1.42)
    for side, dz in (("north", 4.3), ("south", 12.1)):
        put(f"bench_east_{side}", "bench_short", 19.86, dz, -90)
        fire(f"spring_stand_{side}", "floor_candle", [[0, 1.313, 0]], 19.35, z + (-1.25 if side == "north" else 1.25), thing="candle")
    for i, (sx, sz, yaw, y) in enumerate(((10.3, 14.86, 180, 1.75), (17.7, 14.86, 180, 1.75), (17.9, 1.42, 0, 1.75), (19.86, 4.3, -90, 1.75), (19.86, 12.1, -90, 1.75), (8.08, 8.2, 90, 1.75), (10.35, 1.42, 0, 1.62))):
        fire(f"sconce_spring_{i}", "sconce_three" if i in (0, 1, 5) else "sconce", SCONCE[3 if i in (0, 1, 5) else 1], sx, sz, yaw, y, thing="candles" if i in (0, 1, 5) else "candle")
    light("font", 13.3, 7.6, 2.4, 1.6, 6), light("baptism", 18.4, 8.2, 2.3, 1.2, 5.5), light("nations", 14, 13.4, 2.5, 1.2, 6.5), light("spring_west", 10.2, 8.2, 2.2, .8, 5.5), light("basin", 12.0, 2.7, 2.2, 1.0, 5), light("spring_east", 18.2, 3.4, 2.1, .7, 5), light("spring_south_east", 18.4, 12.6, 2.1, .6, 4.5)

    # --- The foot of the stairs
    put("sign", "sign", -9.9, -14.85, 0, 1.75)
    for i, text in enumerate(("SAINT PETER'S CHAPEL", "BISHOPS' TOMBS", "BAPTISTERY", "TREASURY", "CHAPEL OF THE RESURRECTION")):
        words(f"sign_{i}", -9.9, -14.81, 0, 1.98 - .125 * i, text, .066, material="#e2c987 r0.7", depth=.003)
    put("stairs_bench", "oak_bench", -9.9, -14.55, 0)
    put("lantern_shelf", "shelf", -12.2, -12.6, 90, 1.05), put("lantern", "tool", -12.07, -12.45, 90, 1.09, tool="lantern"), read("lantern_card", "lantern", -12.19, -12.6, 90, 1.5, standing=True)
    fire("sconce_stairs", "sconce", SCONCE[1], -8.1, -12.8, -90, 1.8, thing="candle"), fire("sconce_stairs_2", "sconce", SCONCE[1], -12.2, -7.3, 90, 1.8, thing="candle")
    light("stairs_foot", -10.2, -12.6, 2.2, .8, 6)
    return {"props": p, "lights": lights}


FLOORS = {}

VIEWS = [
    {"name": "arrival", "level": 75, "at": [.3, 1.67, 2.5], "yaw": 232, "pitch": -3},
    {"name": "hall", "level": 75, "at": [-3.9, 1.67, 8.15], "yaw": 270, "pitch": -2},
    {"name": "altar", "level": 75, "at": [3.9, 1.67, 8.5], "yaw": 276, "pitch": -4},
    {"name": "peter", "level": 75, "at": [5.5, 1.67, 8.9], "yaw": 295, "pitch": 14},
    {"name": "lamp", "level": 75, "at": [4.1, 1.67, 7.6], "yaw": 300, "pitch": 4},
    {"name": "life", "level": 75, "at": [3.4, 1.67, 11.6], "yaw": 158, "pitch": -2},
    {"name": "west", "level": 75, "at": [-4.7, 1.67, 7.2], "yaw": 108, "pitch": 6},
    {"name": "founders", "level": 75, "at": [-9.0, 1.67, 11.0], "yaw": 68, "pitch": -7},
    {"name": "tomb_arden", "level": 75, "at": [-16.9, 1.67, 6.05], "yaw": 27, "pitch": -26},
    {"name": "tomb_lisle", "level": 75, "at": [-16.9, 1.67, 10.35], "yaw": 153, "pitch": -26},
    {"name": "tomb_wray", "level": 75, "at": [-12.7, 1.67, 6.05], "yaw": 27, "pitch": -26},
    {"name": "tomb_margaret", "level": 75, "at": [-12.7, 1.67, 10.35], "yaw": 153, "pitch": -26},
    {"name": "tomb_foot", "level": 75, "at": [-14.1, 1.3, 5.0], "yaw": 86, "pitch": -30},
    {"name": "crucifix", "level": 75, "at": [-16.9, 1.67, 8.2], "yaw": 90, "pitch": 3},
    {"name": "spring", "level": 75, "at": [10.0, 1.67, 9.6], "yaw": 290, "pitch": -5},
    {"name": "font", "level": 75, "at": [13.0, 1.67, 9.3], "yaw": 318, "pitch": -30},
    {"name": "baptism", "level": 75, "at": [16.9, 1.67, 8.2], "yaw": 270, "pitch": 3},
    {"name": "basin", "level": 75, "at": [12.0, 1.67, 3.4], "yaw": 5, "pitch": -14},
    {"name": "nations", "level": 75, "at": [12.6, 1.67, 9.6], "yaw": 195, "pitch": 1},
    {"name": "stairs_foot", "level": 75, "at": [-11.2, 1.67, -8.0], "yaw": 340, "pitch": -4},
]
