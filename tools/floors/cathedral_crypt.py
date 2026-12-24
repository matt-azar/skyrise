"""The crypt, level 75 of the cathedral: Saint Maren's boat, the founders, the spring, the treasury and
the ossuary. Run cathedral.py, not this.

Its models come from tools/cathedral/crypt_models.py and its sounds from tools/audio/cathedral_crypt.py.
Scripts are game/props/cathedral/crypt_*.gd.
"""
from cathedral_kit import *

K, S = "cathedral_crypt_", "cathedral/crypt_"
WORN, SILVER, KELP = "cathedral_crypt_worn", "cathedral_crypt_silver", "cathedral_crypt_kelp"
STRAW, PLASTERED, GLASS = "#a08a4c r1", "#d8d2c3 r0.9", "#b9cdd0 r0.05 a0.13"
DEAL, DEAL2, DEAL3 = "#8b6f4b r0.85", "#7b6040 r0.9", "#96794f r0.85" # Crates
SPAN_Z = (6.5, 9.9) # Where stone arches cross the founders' room and the spring
SHRINE = (0, 8.15)


def cm(name, x=0, y=0, z=0, yaw=0, **k):
    return {**model("cathedral_crypt", x, y, z, yaw, **k), "scene": f"res://art/models/cathedral_crypt/{name}.glb"}


def look(prompt, says, at=(0, 0, 0), size=(0.4, 0.4, 0.2), **k):
    return {"prompt": prompt, "says": [says] if isinstance(says, str) else says, "at": list(at), "size": list(size), **k}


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


def kneeler():
    q = [s(.62, .1, .5, 0, 0, -.12, OAK_LOOSE), b(.56, .07, .3, 0, .1, -.2, COBALT_LOOSE, r=.03)]
    q += [s(.05, .86, .3, x, 0, .24, OAK_LOOSE) for x in (-.29, .29)] + [b(.54, .5, .025, 0, .26, .36, OAK_LOOSE), s(.68, .035, .36, 0, .84, .22, OAK_LOOSE, turn=[14, 0, 0]), b(.68, .03, .025, 0, .8, .045, OAK_LOOSE)]
    q += [prism(pointed_outline(.1, .2, .13, 0, 6), .012, 0, .36, .342, DARKOAK)]
    q += [b(.13, .024, .18, .1, .888, .2, "#1f3f94 r0.7", turn=[14, -8, 0]), b(.122, .016, .172, .1, .893, .2, PAPER, turn=[14, -8, 0])]
    return prop(q, script=S + "kneeler", seats=[{"at": [0, .36, -.26], "size": [.56, 1.1, .4]}])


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


def floor_candle():
    q = [lathe([[0, 0], [.17, 0], [.17, .02], [.12, .035], [.03, .06], [.022, .1], [.022, .5], [.045, .53], [.022, .56], [.02, 1.02], [.03, 1.05], [.1, 1.08], [.1, 1.09], [0, 1.088]], 0, 0, 0, IRON, 16), hit(.24, 1.1, .24, 0, 0, 0)]
    return prop(q + [cyl(.055, .22, 0, 1.09, 0, WAX), lathe([[.027, 0], [.036, .02], [.031, .08], [.0265, .09]], 0, 1.19, 0, WAX, 12)], script=S + "light")


# --- The hall ----------------------------------------------------------------------------------------------

def shrine():
    q = [hit(3.02, .58, 1.02, 0, 0, 0), hit(2.7, .6, .95, 0, .55, 0), hit(3.4, .5, .4, 0, .95, 0)]
    # An iron crook out of the boat, and the lamp hanging from it
    lamp = .86
    q += [tube([[1.24, .92, 0], [1.25, 1.6, 0], [1.24, 1.98, 0], [1.17, 2.12, 0], [1.02, 2.17, 0], [.9, 2.12, 0], [lamp, 2.03, 0]], .015, IRON, sides=10), b(.16, .03, .16, 1.24, .985, 0, IRON), sph(.05, .05, .05, 1.24, 2.06, 0, IRON, 10)]
    q += [lathe([[0, 0], [.012, .002], [.02, .018], [.01, .03], [.035, .045], [.085, .085], [.105, .13], [.11, .15], [.116, .155], [.116, .165], [.1, .165], [.094, .13], [.076, .095], [0, .085]], lamp, 1.3, 0, BRASS, 24)]
    for i in range(3):
        a = 2 * math.pi * i / 3 + .5
        q += [tube([[lamp + .11 * math.cos(a), 1.46, .11 * math.sin(a)], [lamp + .05 * math.cos(a), 1.8, .05 * math.sin(a)], [lamp, 2.0, 0]], .0035, BRASS, sides=5)]
    q += [lathe([[0, 0], [.03, .002], [.05, .014], [.012, .03], [0, .032]], lamp, 1.985, 0, BRASS, 16), cyl(.016, .07, lamp, 1.4, 0, "#cfc3a4 r1")]
    for i in range(12): # Little clay lamps in the niches. One niche is empty.
        if i < 11:
            q += [lathe([[0, 0], [.03, 0], [.042, .014], [.036, .022], [.012, .02], [0, .02]], rn(-1.1 + .44 * (i % 6)), .152, .335 if i < 6 else -.335, "#8c5237 r0.9", 12)]
    return prop(q, models=[cm("shrine")], script=S + "shrine")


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


def organ():
    """The echo organ. Its keys, sliders and lever are made by its script."""
    q = [s(1.14, .7, .3, 0, .03, .17, OAK_LOOSE), b(1.2, .06, .36, 0, 0, .17, OAK_LOOSE), b(1.18, .04, .36, 0, .72, .17, OAK_LOOSE)] # Chest
    q += [b(.42, .5, .012, x, .13, .322, OAK_LOOSE, r=.004) for x in (-.27, .27)] + [prism(pointed_outline(.12, .16, .17, 0, 7), .01, x, .2, .331, DARKOAK) for x in (-.27, .27)]
    q += [s(.84, .055, .24, 0, .70, .42, OAK_LOOSE, r=.006), b(.86, .11, .03, 0, .78, .325, OAK_LOOSE)] + [b(.05, .1, .2, x, .755, .42, OAK_LOOSE, r=.012) for x in (-.385, .385)] + [b(.71, .02, .02, 0, .757, .345, "#1d1512 r0.6")]
    q += [prism([[0, 0], [.16, .16], [0, .16]], .04, x, .54, .32, OAK_LOOSE, turn=[0, -90, 0]) for x in (-.36, .36)]
    # Case, and its pipes: wood behind, tin in front, tallest in the middle
    q += [s(.05, 1.42, .3, x, .75, .17, OAK_LOOSE) for x in (-.545, .545)] + [b(1.04, 1.3, .02, 0, .75, .03, DARKOAK), b(1.04, .1, .28, 0, .76, .17, OAK_LOOSE), b(1.24, .05, .38, 0, 2.17, .18, OAK_LOOSE, r=.012), b(1.18, .06, .33, 0, 2.11, .17, OAK_LOOSE)]
    q += [prism([[-.62, 0], [-.45, .05], [-.2, .09], [0, .24], [.2, .09], [.45, .05], [.62, 0]], .04, 0, 2.22, .2, OAK_LOOSE)]
    for i in range(13):
        k = abs(i - 6)
        x, h, r = (i - 6) * .078, 1.12 - .075 * k, .031 - .0016 * k
        q += [lathe([[0, 0], [.009, 0], [r, .13], [r, h], [r - .003, h]], x, .86, .24, "#8f8f8a r0.35 m0.85", 14), b(r * 1.25, .028, .004, x, 1.0, .24 + r - .002, "#1b1c1d r0.7")]
    q += [b(.055, 1.0 - .06 * i, .055, -.42 + .12 * i, .86, .12, "#8a6a45 r0.8") for i in range(8)]
    q += [b(.36, .24, .012, .12, .985, .325, OAK_LOOSE, turn=[-11, 0, 0]), b(.38, .02, .05, .12, .975, .352, OAK_LOOSE), b(.3, .19, .002, .12, 1.0, .334, PAPER, turn=[-11, 0, 0])] # Music desk
    q += [b(.34, .012, .05, -.23, .888, .315, "#1d1512 r0.6"), b(.12, .3, .26, .6, .5, .17, LEATHER, r=.03), b(.13, .02, .28, .6, .5, .17, OAK_LOOSE), b(.13, .02, .28, .6, .8, .17, OAK_LOOSE)]
    q += [b(.004, .003 + .012 * (i % 3), .1 - .02 * (i % 4), -.572, .32 + .045 * i, .2, "#c6a878 r0.9", turn=[(i * 37) % 24 - 12, 0, 0]) for i in range(7)]
    return prop(q, script=S + "organ")


def stool():
    q = [cyl(.34, .04, 0, .45, 0, OAK_LOOSE), cyl(.3, .025, 0, .49, 0, COBALT_LOOSE)] + [tube([[.1 * math.cos(a), .45, .1 * math.sin(a)], [.16 * math.cos(a), .01, .16 * math.sin(a)]], .016, OAK_LOOSE) for a in (.5, 2.6, 4.7)]
    return prop(q + [hit(.28, .45, .28, 0, 0, 0)], seats=[{"at": [0, .515, 0], "size": [.42, .9, .42]}])


# --- The founders ----------------------------------------------------------------------------------------------

FOUNDERS = [ # In the order of their lives: name, column, row
    ("boatman", 0, 1), ("mason", 1, 2), ("abbess", 0, 0), ("carpenter", 1, 1), ("founder", 0, 2), ("keeper", 1, 0)]
TOMB_X, TOMB_Z = (-17.6, -13.2), (4.35, 8.2, 12.05)


def tomb(who):
    q = [hit(1.06, .75, 2.36, 0, 0, 0), hit(.5, .2, 1.5, 0, .74, 0)]
    q += [cyl(.05, .07, .40, .74, 1.06, WAX), lathe([[0, 0], [.05, 0], [.055, .008], [.03, .01], [0, .01]], .40, .74, 1.06, IRON, 14)]
    q += [b(.6, .44, .03, 0, .145, 1.085, WORN, r=.008)] # What is written, at the feet
    return prop(q, models=[cm("tomb"), cm(f"effigy_{who}", 0, .74, 0)], script=S + "tomb")


def founders_table():
    q = [s(1.5, .05, .5, 0, .86, 0, CARVED, r=.012), b(1.42, .05, .44, 0, .81, 0, CARVED)] + [s(.2, .82, .4, x, 0, 0, CARVED) for x in (-.55, .55)] + [b(.28, .08, .46, x, 0, 0, CARVED) for x in (-.55, .55)]
    q += [b(.5, .008, .52, 0, .91, 0, COBALT_LOOSE), b(.5, .2, .006, 0, .71, .256, COBALT_LOOSE), b(.5, .02, .008, 0, .7, .257, GILT)]
    q += [lathe([[0, 0], [.04, 0], [.055, .04], [.06, .08], [.04, .12], [.044, .135], [.037, .13], [0, .11]], -.45, .91, .02, "#4a5a63 r0.35", 18)] # The jar
    return prop(q)


# --- The spring ---------------------------------------------------------------------------------------------------

POOL = (16.85, 8.2) # The prop's own middle is that of the water: x from -2.7 to 2.7, z from -1.09 to 1.09
POOL_LIGHTS = [[-2.88, .82, -1.27], [-2.88, .82, 1.27]]


def pool():
    q = []
    for z in (-1.27, 1.27): # Kerbs along the sides, and across the end
        q += [s(5.96, .42, .36, .02, 0, z, CARVED), b(6.02, .06, .42, .01, .42, z, CARVED, r=.016), b(6.04, .1, .44, .02, 0, z, CARVED)]
    q += [s(.36, .42, 2.2, -2.88, 0, 0, CARVED), b(.42, .06, 2.2, -2.88, .42, 0, CARVED, r=.016), b(.44, .1, 2.2, -2.88, 0, 0, CARVED)]
    q += [prism(pointed_outline(.12, .1, .1, 0, 5), .012, rn(-2.35 + .47 * i), .15, side * 1.452, "#5d574d r1") for i in range(11) for side in (-1, 1)]
    q += [prism(pointed_outline(.12, .1, .1, 0, 5), .012, -3.062, .15, z, "#5d574d r1", turn=[0, 90, 0]) for z in (-.94, -.47, 0, .47, .94)]
    q += [hit(5.4, .42, 2.2, 0, 0, 0), hit(.5, .9, .5, 2.75, .9, 0), hit(.3, .5, .3, -2.88, .48, -1.27), hit(.3, .5, .3, -2.88, .48, 1.27)]
    for x, y, z in POOL_LIGHTS: # Candles on the corners
        q += [lathe([[0, 0], [.09, 0], [.095, .012], [.03, .03], [.02, .09], [.05, .11], [.05, .115], [0, .115]], x, .48, z, IRON, 16), cyl(.05, .22, x, .595, z, WAX), lathe([[.0245, 0], [.033, .02], [.028, .07], [.024, .08]], x, .7, z, WAX, 10)]
    seats = [{"at": [x, .48, side * 1.3], "yaw": 0 if side > 0 else 180, "size": [.7, 1.0, .4]} for side in (-1, 1) for x in (-1.6, .2)]
    return prop(q, models=[cm("spout", 2.99, 0, 0, -90)], script=S + "pool", seats=seats)


def ledge():
    q = [s(1.8, .07, .34, 0, .88, .17, CARVED, r=.014), b(1.7, .05, .28, 0, .83, .14, CARVED), b(1.8, .02, .02, 0, .945, .325, CARVED)] + [prism([[0, 0], [.05, 0], [.24, .3], [0, .3]], .16, x, .54, 0, CARVED, turn=[0, -90, 0]) for x in (-.65, .65)]
    q += [lathe([[0, 0], [.06, 0], [.1, .015], [.115, .03], [.11, .032], [.09, .02], [0, .012]], .5, .95, .18, "#6b5a3a r0.4 m0.8", 22)]
    return prop(q + [hit(1.8, .3, .3, 0, .65, .15)], script=S + "coins")


def dipper_post():
    q = [lathe([[0, 0], [.16, 0], [.16, .1], [.12, .16], [.1, .2], [.085, .8], [.12, .9], [.15, .94], [.15, 1.0], [0, 1.0]], 0, 0, 0, CARVED, 8), hit(.24, 1.0, .24, 0, 0, 0)]
    return prop(q)


def border(wide, deep, band=.14):
    """A line of dark stone let into the floor, with a small wave at each corner."""
    m = "#3b3f46 r0.75"
    q = [b(wide, .004, band, 0, 0, side * (deep - band) / 2, m) for side in (-1, 1)] + [b(band, .004, deep - 2 * band, side * (wide - band) / 2, 0, 0, m) for side in (-1, 1)]
    q += [b(wide - 4 * band, .004, .03, 0, 0, side * (deep / 2 - 2 * band), m) for side in (-1, 1)] + [b(.03, .004, deep - 4 * band, side * (wide / 2 - 2 * band), 0, 0, m) for side in (-1, 1)]
    return prop(q, merge=True)


def sea_pink():
    """A tub of thrift and sea grass, grown by candlelight."""
    q = [lathe([[0, 0], [.17, 0], [.2, .05], [.23, .3], [.25, .32], [.25, .36], [.22, .36], [.21, .32], [0, .31]], 0, 0, 0, CARVED, 10), hit(.42, .36, .42, 0, 0, 0)]
    for i in range(30):
        a, r = i * 2.4, .03 + .16 * math.sqrt(i / 30)
        x, z, lean = r * math.cos(a), r * math.sin(a), .35 + .5 * r / .19
        top = [x + lean * .16 * math.cos(a), .32 + .2 + .06 * (i * 7 % 5) / 4, z + lean * .16 * math.sin(a)]
        q += [tube([[x, .31, z], [x + .02 * math.cos(a), .42, z + .02 * math.sin(a)], top], .0035, ["#5d7350 r0.9", "#6d7f58 r0.9", "#4f6650 r0.9"][i % 3], sides=4)]
        if i % 4 == 0:
            q += [sph(.034, .026, .034, top[0], top[1] - .006, top[2], "#b98a9c r0.95", 7)]
    return prop(q)


def mop():
    q = [lathe([[0, 0], [.11, 0], [.14, .24], [.145, .25], [.13, .25], [.1, .02], [0, .02]], 0, 0, .2, "#6c6d6c r0.5 m0.7", 18), cyl(.25, .004, 0, .17, .2, "#20282a r0.1"), tube([[-.13, .24, .2], [-.09, .36, .2], [0, .41, .2], [.09, .36, .2], [.13, .24, .2]], .004, IRON)]
    q += [cyl(.028, 1.35, .3, .1, .08, PALEOAK, turn=[-6, 0, 0]), b(.26, .1, .1, .3, 0, .14, "#cfc7b4 r1", r=.04)]
    return prop(q + [hit(.3, .3, .3, 0, 0, .2)])


# --- The treasury -----------------------------------------------------------------------------------------------------

def showcase():
    """Silver behind glass."""
    q = [s(1.5, .8, .66, 0, 0, 0, OAK_LOOSE), b(1.58, .1, .74, 0, 0, 0, OAK_LOOSE), b(1.58, .05, .74, 0, .8, 0, OAK_LOOSE, r=.01), b(1.4, .01, .56, 0, .85, 0, COBALT_LOOSE)]
    q += [b(.44, .52, .012, x, .18, .333, OAK_LOOSE, r=.004) for x in (-.48, 0, .48)]
    q += [b(.028, .66, .028, x, .85, z, DARKOAK) for x in (-.73, .73) for z in (-.31, .31)] + [b(1.5, .03, .03, 0, 1.5, z, DARKOAK) for z in (-.31, .31)] + [b(.03, .03, .6, x, 1.5, 0, DARKOAK) for x in (-.73, .73)]
    q += [lathe([[0, 0], [.07, 0], [.075, .008], [.02, .03], [.014, .05], [.025, .075], [.014, .1], [.018, .125], [.05, .16], [.062, .21], [.064, .235], [.058, .235], [.045, .165], [0, .15]], x, .86, z, m, 22) for x, z, m in ((-.52, .06, GILT), (-.3, -.1, SILVER))] # Chalices
    q += [lathe([[0, 0], [.08, 0], [.16, .015], [.17, .02], [.165, .024], [.08, .008], [0, .008]], x, y, z, SILVER, 28, turn=t) for x, y, z, t in ((-.02, .86, .1, None), (.02, .95, -.2, [72, 0, 0]))]
    q += [lathe([[0, 0], [.055, 0], [.06, .01], [.025, .03], [.06, .08], [.07, .13], [.045, .2], [.03, .25], [.042, .29], [.036, .29], [.02, .25], [0, .24]], .33, .86, -.05, SILVER, 22), tube([[.36, 1.13, -.05], [.43, 1.12, -.05], [.44, 1.02, -.05], [.4, .95, -.05]], .006, SILVER)] # A ewer
    q += [lathe([[0, 0], [.06, 0], [.065, .012], [.02, .03], [.013, .08], [.026, .11], [.013, .14], [.016, .26], [.036, .28], [.036, .285], [0, .285]], x, .86, z, SILVER, 18) for x, z in ((.56, .1), (.62, -.12))]
    q += [b(.02, .008, .17, -.16, .862, .2, SILVER, turn=[0, 40, 0]), sph(.035, .01, .05, -.22, .862, .13, SILVER, 10)]
    return prop(q + [hit(1.5, .7, .62, 0, .85, 0)], script=S + "look")


def glass_box():
    return prop([b(1.44, .62, .004, 0, 0, z, GLASS) for z in (-.31, .31)] + [b(.004, .62, .6, x, 0, 0, GLASS) for x in (-.73, .73)], merge=True)


def cushion_table():
    """Three crowns on cushions. The middle one can be lifted: see crypt_crown.gd."""
    q = [s(1.7, .05, .62, 0, .8, 0, OAK_LOOSE, r=.01), b(1.6, .1, .52, 0, .7, 0, OAK_LOOSE)] + [s(.07, .7, .07, x, 0, z, OAK_LOOSE) for x in (-.74, .74) for z in (-.22, .22)] + [b(1.4, .05, .05, 0, .16, 0, OAK_LOOSE)]
    q += [b(.36, .075, .36, x, .85, 0, m, r=.034) for x, m in ((-.52, "#6b2530 r0.95"), (0, COBALT_LOOSE), (.52, "#6b2530 r0.95"))]
    q += [sph(.03, .03, .03, x + dx, .875, dz, GILT, 8) for x in (-.52, 0, .52) for dx in (-.175, .175) for dz in (-.175, .175)]
    return prop(q + [hit(1.6, .7, .5, 0, 0, 0)], models=[cm("kelp_crown", -.52, .925, 0, 40), cm("kelp_crown", .52, .925, 0, 170, scale=.86)])


def relic_shelf():
    q = [s(4.6, .1, .5, 0, .85, .25, CARVED, r=.015), b(4.5, .05, .44, 0, .8, .22, CARVED)] + [s(.3, .8, .4, x, 0, .2, CARVED) for x in (-1.9, 0, 1.9)] + [b(.4, .1, .48, x, 0, .22, CARVED) for x in (-1.9, 0, 1.9)]
    q += [prism(pointed_outline(.42, .55, .5, 0, 9), .03, x, 1.0, .015, "#3f3a33 r1") for x in (-1.45, 0, 1.45)]
    for x in (-1.45, 0, 1.45): # A hood over each
        path = [[p[0], p[1], .03] for p in pointed_outline(.45, .55, .54, 0, 9)]
        q += [tube(path, .035, CARVED, x, 1.0, 0, sides=6)]
    return prop(q)


def reliquary(inside):
    q = [b(.3, .006, .13, 0, .051, 0, "#5b1f29 r0.95")]
    if inside == "rope":
        q += [tube([[-.045, .075, .01], [-.01, .07, .025], [.03, .075, .005], [.045, .08, -.02]], .0125, "#a58d62 r1")] + [tube([[.045, .08, -.02], [.055 + .008 * math.sin(i), .083 + .01 * math.cos(i * 2), -.035 - .004 * i]], .002, "#a58d62 r1", sides=4) for i in range(6)]
    elif inside == "oil":
        q += [lathe([[0, 0], [.022, 0], [.024, .004], [.005, .01], [.004, .03], [.012, .036], [0, .034]], 0, .057, 0, GILT, 14), sph(.022, .027, .022, 0, .089, 0, "#c98a1e r0.05 g0.35", 14)]
    else:
        q += [lathe([[0, 0], [.013, .002], [.013, .035], [.009, .045], [.0085, .1], [.006, .105], [0, .106]], 0, .057, 0, "#6f5234 r0.7", 10, turn=[0, 0, 74])]
    return prop(q, models=[cm("reliquary")], script=S + "leaf")


RELIC_DOOR = [{"size": [.116, .125, .006], "hinge": [-.06, .125, .083], "middle": [.06, 0, 0], "angle": -125, "bands": [[[.004, .012, .01], [.045, 0, .005], GILT]]}]


def bell_frame():
    q = [b(1.7, .1, .12, 0, 0, z, OAK_LOOSE) for z in (-.42, .42)]
    for x in (-.74, .74):
        q += [s(.11, .11, 1.0, x, .06, 0, OAK_LOOSE)] + [b(.1, 1.75, .1, x, .06, side * .2, OAK_LOOSE, turn=[-side * 13, 0, 0]) for side in (-1, 1)] + [b(.09, .08, .44, x, .82, 0, OAK_LOOSE)]
    q += [b(1.8, .16, .16, 0, 1.7, 0, OAK_LOOSE), b(.24, .05, .19, 0, 1.655, 0, IRON), b(.05, .28, .2, -.1, 1.67, 0, IRON), b(.05, .28, .2, .1, 1.67, 0, IRON)]
    return prop(q + [hit(.14, 1.8, .6, x, 0, 0) for x in (-.74, .74)], script=S + "bell")


def lectern():
    q = [lathe([[0, 0], [.24, 0], [.24, .06], [.2, .1], [.06, .16], [.05, .3], [.07, .34], [.05, .38], [.045, .9], [.08, .98], [0, .98]], 0, 0, 0, OAK_LOOSE, 8), b(.62, .035, .46, 0, 1.01, 0, OAK_LOOSE, turn=[24, 0, 0]), b(.62, .05, .03, 0, .92, .215, OAK_LOOSE), hit(.4, 1.0, .3, 0, 0, 0)]
    q += [b(.46, .03, .34, 0, 1.045, .0, "#1f3f94 r0.7", turn=[24, 0, 0])] + [b(.21, .02, .31, x, 1.07, 0, PAPER, turn=[24, 0, 0]) for x in (-.108, .108)]
    return prop(q)


def boats():
    """Twelve silver boats on a bar. Eleven carry a light."""
    q = [tube([[-1.75, 0, 0], [0, .05, 0], [1.75, 0, 0]], .011, IRON)] + [tube([[x, .02, 0], [x * .97, .62, 0]], .004, IRON, sides=5) for x in (-1.2, 1.2)]
    m = []
    for i in range(12):
        x = rn(-1.65 + .3 * i)
        low = -.42 - .1 * ((i * 5) % 3)
        q += [tube([[x, .03 - abs(x) * .02, 0], [x, low + .12, 0]], .0014, SILVER, sides=4)]
        if i != 7:
            q += [cyl(.012, .022, rn(x + .035), rn(low + .014), 0, WAX)]
        m.append(cm("silver_boat", x, rn(low), 0, (i * 47) % 40 - 20, scale=1.25))
    return prop(q, models=m, script=S + "light")


BOAT_FLAMES = [[rn(-1.65 + .3 * i + .035), rn(-.42 - .1 * ((i * 5) % 3) + .037), 0] for i in range(12) if i != 7]


def chest():
    q = [s(1.3, .5, .56, 0, .06, 0, OAK_LOOSE), b(1.36, .07, .62, 0, 0, 0, OAK_LOOSE)] + [b(.05, .5, .012, x, .06, .284, IRON) for x in (-.45, 0, .45)] + [b(.1, .13, .014, x, .4, .288, IRON, r=.004) for x in (-.45, 0, .45)] + [b(.012, .03, .004, x, .44, .297, "#0e0f10 r1") for x in (-.45, 0, .45)]
    return prop(q + [b(1.2, .02, .46, 0, .56, 0, "#1b1512 r1"), b(.5, .06, .36, -.3, .565, 0, COBALT_LOOSE, r=.02), b(.44, .04, .3, .3, .565, 0, LINEN, r=.015), b(.2, .006, .012, -.3, .626, .1, GILT)], script=S + "leaf")


CHEST = [{"size": [1.36, .07, .64], "hinge": [0, .62, -.3], "middle": [0, .035, .3], "axis": "x", "angle": -78, "bands": [[[.05, .012, .64], [x, .037, 0], IRON] for x in (-.45, 0, .45)]}]


def picture(name, w, h):
    q = [b(w + .1, h + .1, .02, 0, -h / 2 - .05, .01, "#e4dcc8 r0.95")]
    for wide, deep, off in ((.05, .04, .05),):
        q += [b(w + 2 * off + 2 * wide, wide, deep, 0, side * (h / 2 + off + wide / 2) - wide / 2, deep / 2, DARKOAK) for side in (-1, 1)] + [b(wide, h + 2 * off, deep, side * (w / 2 + off + wide / 2), -h / 2 - off, deep / 2, DARKOAK) for side in (-1, 1)]
    return prop(q, script=S + "print")


def banner():
    """Saint Maren's, in blue: her lamp, her bell, the sea and the boats. Carried on December 13."""
    q = [cyl(.03, 1.3, 0, 1.36, .05, OAK_LOOSE, turn=[0, 0, 90]), sph(.06, .06, .06, -.66, 1.98, .05, GILT, 10), sph(.06, .06, .06, .66, 1.98, .05, GILT, 10)]
    wave = [[-.54, 0]] + [[rn(-.54 + 1.08 * i / 36), rn(-.12 * abs(math.sin(i / 36 * math.pi * 3)))] for i in range(37)] + [[.54, 1.9], [-.54, 1.9]]
    q += [prism([[a, c + .12] for a, c in wave[1:]], .012, 0, .02, .05, COBALT_LOOSE)]
    q += [b(1.08, .025, .004, 0, y, .058, GILT) for y in (1.86, .26)] + [b(.02, 1.6, .004, side * .5, .26, .058, GILT) for side in (-1, 1)]
    q += [b(.05, .1, .02, -.45 + .3 * i, 1.94, .05, COBALT_LOOSE) for i in range(4)]
    bell = [[0, .2], [.03, .198], [.055, .17], [.066, .1], [.085, .04], [.11, 0]]
    q += [prism([[a * 1.6, c * 1.6] for a, c in [[.11, 0], [.085, .04], [.066, .1], [.055, .17], [.03, .198]] + [[-a, c] for a, c in bell[1:]]], .006, 0, .92, .059, GILT), sph(.05, .05, .012, 0, .885, .059, GILT, 10)]
    q += [prism([[-.09, 0], [.09, 0], [.09, .03], [-.09, .03]], .006, 0, 1.36, .059, GILT), prism([[.1, .2], [0, .3], [-.1, .2]], .006, 0, 1.36, .059, GILT), prism([[.03, .04], [.034, .09], [0, .17], [-.034, .09], [-.03, .04]], .006, 0, 1.36, .06, AMBER)] + [b(.014, .17, .006, side * .068, 1.39, .059, GILT) for side in (-1, 1)]
    q += [b(.008, .11, .004, .2 * math.cos(a), 1.46 + .2 * math.sin(a), .059, GILT, turn=[0, 0, math.degrees(a) - 90]) for a in [math.radians(20 + 28 * i) for i in range(6)]]
    for row, (y, count) in enumerate(((.72, 6), (.52, 6))):
        for i in range(count):
            x = (i - 2.5) * .165
            q += [prism([[.06, .035], [-.055, .03], [-.035, 0], [.04, 0]], .005, x, y, .059, LINEN if not (row and i == 5) else "#35559c r0.9"), b(.005, .07, .004, x, y + .03, .059, GILT)]
    q += [b(1.0, .012, .004, 0, y, .058, "#6f8fd0 r0.9") for y in (.49, .69)]
    return prop(q)


def procession():
    """A rack of the poles that are carried in processions: two lanterns, a boat and a plain staff."""
    q = [b(1.7, .06, .3, 0, 0, .16, OAK_LOOSE), b(1.7, .05, .16, 0, 1.0, .1, OAK_LOOSE), b(1.7, .1, .02, 0, 1.0, .19, OAK_LOOSE)] + [s(.07, 1.05, .07, x, 0, .06, OAK_LOOSE) for x in (-.81, .81)]
    for i, x in enumerate((-.6, -.2, .2, .6)):
        tall = (1.75, 1.95, 1.95, 1.75)[i]
        q += [cyl(.034, tall, x, .06, .13, DARKOAK if i in (1, 2) else PALEOAK)] + [lathe([[.017, 0], [.026, .006], [.026, .02], [.017, .026]], x, y, .13, BRASS, 12) for y in (.5, 1.3, tall)]
        if i in (0, 3):
            q += [lathe([[0, 0], [.06, .02], [.075, .04], [.075, .05], [0, .05]], x, tall + .05, .13, BRASS, 8), lathe([[.075, 0], [.05, .06], [.02, .09], [.012, .12], [0, .13]], x, tall + .24, .13, BRASS, 8), lathe([[.06, 0], [.06, .19]], x, tall + .05, .13, "#8a6a35 r0.2 m0.2", 8)]
            q += [cyl(.007, .19, x + .064 * math.cos(a), tall + .05, .13 + .064 * math.sin(a), BRASS) for a in (.4, 1.45, 2.5, 3.5, 4.6, 5.6)]
        elif i == 2:
            q += [lathe([[.02, 0], [.05, .03], [.03, .06], [.012, .09], [0, .2]], x, tall + .03, .13, GILT, 12)]
    return prop(q + [hit(1.7, 1.9, .28, 0, 0, .15)], models=[cm("silver_boat", -.2, 2.03, .13, 20, scale=1.5)])


# --- The ossuary ---------------------------------------------------------------------------------------------------------

def crate_boxes(w, h, d, x, y, z, paint, turn=0):
    """One packing case. Boards, battens and corner irons are close enough to see from the walk."""
    c, sn = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    at = lambda px, py, pz: (x + px * c + pz * sn, y + py, z - px * sn + pz * c)
    def one(sw, sh, sd, px, py, pz, m, solid=False):
        return b(sw, sh, sd, *at(px, py, pz), m, turn=[0, turn, 0] if turn else None, solid=solid)
    q = [one(w - .04, h - .02, d - .04, 0, .01, 0, paint, True)]
    for side in (-1, 1):
        q += [one(.09, h, .022, px, 0, side * (d / 2 - .012), paint) for px in (-w / 2 + .045, w / 2 - .045)] + [one(w - .18, .09, .022, 0, py, side * (d / 2 - .012), paint) for py in (0, h - .09)]
        q += [one(.022, h, .09, side * (w / 2 - .012), 0, pz, paint) for pz in (-d / 2 + .067, d / 2 - .067)]
    return q


def stack(*crates):
    q = []
    for crate in crates:
        q += crate_boxes(*crate)
    return prop(q)


def open_crate(paint, inside):
    """A case with its lid on hinges, the front boards thin enough to look in over."""
    w, h, d = .95, .62, .66
    q = [s(w, h, .03, 0, 0, side * (d / 2 - .015), paint) for side in (-1, 1)] + [s(.03, h, d - .06, side * (w / 2 - .015), 0, 0, paint) for side in (-1, 1)] + [s(w - .06, .36, d - .06, 0, .02, 0, STRAW)]
    q += [b(.09, h, .022, px, 0, d / 2 + .01, paint) for px in (-w / 2 + .045, w / 2 - .045)] + [b(w - .18, .09, .022, 0, py, d / 2 + .01, paint) for py in (0, h - .09)]
    q += [tube([[-.4 + .1 * i, .37, -.25 + .05 * (i * 3 % 7)], [-.33 + .1 * i, .42 + .015 * (i % 3), -.2 + .06 * (i * 5 % 6)], [-.28 + .09 * i, .37, -.1 + .05 * (i * 4 % 6)]], .004, STRAW, sides=4) for i in range(8)]
    more, models = [], []
    if inside == "bird":
        models = [cm("bird", 0, .3, -.05, 25, scale=.8)]
    elif inside == "cups": # A tea set, for the masons
        more = [lathe([[0, 0], [.022, 0], [.036, .03], [.04, .06], [.036, .06], [.03, .03], [0, .012]], x, .39, z, "#e6e1d4 r0.25", 16) for x, z in ((-.25, .05), (-.12, .1), (-.2, -.1), (-.05, -.04))] + [lathe([[0, 0], [.05, 0], [.085, .05], [.08, .1], [.04, .13], [.012, .14], [.014, .155], [0, .16]], .2, .38, 0, "#33507e r0.25", 20), tube([[.27, .43, 0], [.33, .46, 0], [.35, .52, 0]], .01, "#33507e r0.25")]
    else:
        models = [cm("boss_bell", 0, .33, 0, 20)]
    return prop(q + more, models=models, script=S + "leaf")


LID = [{"size": [.97, .028, .7], "hinge": [0, .62, -.34], "middle": [0, .014, .34], "axis": "x", "angle": -104, "bands": [[[.09, .02, .68], [x, .022, 0], "PAINT"] for x in (-.36, .36)]}]


def lid(paint): return [{**LID[0], "bands": [[q[0], q[1], paint] for q in LID[0]["bands"]]}]


def cast_shelf():
    """Plaster casts of the carving, made before the stones were packed."""
    q = [s(.06, 1.9, .42, x, 0, .21, DEAL2) for x in (-1.75, 0, 1.75)] + [s(3.5, .035, .42, 0, y, .21, DEAL) for y in (.1, .72, 1.34, 1.88)]
    q += [b(.28, .3, .02, x, y, .2, PLASTERED, turn=[-14, 0, 0]) for x, y in ((-.4, .755), (.35, 1.375), (1.3, .135))] # Slabs, leaning
    q += [prism(foil_points(.11), .025, x, y + .05, .215, PLASTERED, turn=[-14, 0, 0]) for x, y in ((-.4, .755), (.35, 1.375), (1.3, .135))]
    q += [lathe([[0, 0], [.1, 0], [.1, .03], [.07, .05], [.07, .16], [.1, .18], [.1, .21], [0, .21]], x, y, .2, PLASTERED, 8) for x, y in ((-1.45, 1.375), (.85, .135), (1.45, 1.375))]
    q += [b(.3, .14, .2, -.75, .135, .2, PLASTERED, r=.02), b(.24, .1, .18, -.72, .275, .2, "#c9c2b1 r0.95", r=.02)]
    m = [cm("capital", -1.2, .755, .21, 10, scale=.8), cm("capital_broken", .95, .755, .21, -20, scale=.8), cm("boss_leaf", -.95, 1.375, .21), cm("boss_bell", .95, 1.375, .2, 0, turn=[62, 0, 0], scale=.8), cm("bird", -1.3, .135, .22, 20, scale=.85), cm("boss_leaf", .3, .135, .2, 30)]
    return prop(q, models=m, script=S + "look")


def foil_points(r, lobes=4, steps=7):
    out = []
    for i in range(lobes):
        a = 2 * math.pi * i / lobes
        out += [[r * .5 * math.cos(a) + r * .52 * math.cos(a + t), r + r * .5 * math.sin(a) + r * .52 * math.sin(a + t)] for t in [math.radians(-85 + 170 * k / (steps - 1)) for k in range(steps)]]
    return out


def arch():
    w = 1.06
    q = [hit(.44, 1.24, .5, x, 0, 0) for x in (-w, w)] + [hit(.44, .5, .5, x, 1.24, 0) for x in (-w - .02, w + .02)]
    for x, long, z in ((2.62, 2.5, .12), (-2.62, 2.0, -.1)): # Trestles for the stones
        q += [s(.46, .06, long, x, .4, z, DEAL)] + [b(.4, .06, .08, x, .34, z + side * (long / 2 - .3), DEAL2) for side in (-1, 1)] + [b(.06, .37, .07, x + dx, 0, z + side * (long / 2 - .3), DEAL2, turn=[0, 0, -dx * 60]) for side in (-1, 1) for dx in (-.17, .17)] + [hit(.44, .4, long, x, 0, z)]
    return prop(q, models=[cm("arch_foot", -w), cm("arch_foot", w)], script=S + "arch")


def easel():
    q = [b(.03, 1.75, .03, x, 0, 0, DEAL2, turn=[-8, 0, -t]) for x, t in ((-.26, 5), (.26, -5))] + [b(.03, 1.7, .03, 0, 0, -.38, DEAL2, turn=[13, 0, 0]), b(.74, .035, .07, 0, .86, .07, DEAL2), b(.5, .04, .02, 0, 1.55, -.09, DEAL2), b(.7, .52, .015, 0, .9, .02, "#5c4a33 r0.9", turn=[-8, 0, 0])]
    return prop(q + [hit(.6, 1.6, .5, 0, 0, -.15)])


def beam(long): return prop([b(long, .26, .24, 0, 0, 0, OAK_LOOSE), b(long, .04, .28, 0, .26, 0, OAK_LOOSE)] + [b(w, .1, w + .02, side * (long / 2 - w / 2 + .1), y, 0, ROUGH) for side in (-1, 1) for w, y in ((.42, -.1), (.32, -.2), (.22, -.3))])


PROPS = {
    # What finishes the vaults, and arches for the plain rooms
    K + "edge": prop([], models=[cm("edge")]), K + "edge_pier": prop([hit(.5, 2.0, .76, 0, 0, -.4)], models=[cm("edge_pier")]), K + "edge_half": prop([hit(.4, 2.0, .76, 0, 0, -.4)], models=[cm("edge_half")]),
    K + "pendant": prop([], models=[cm("pendant")]), K + "corbel": prop([], models=[cm("corbel")]),
    K + "span": prop([hit(.36, 2.45, .4, x, 0, 0) for x in (-5.72, 5.72)], models=[cm("span")]), K + "beam_long": beam(9.7),
    # Things for any room
    K + "bench": stone_bench(3.0, 3), K + "bench_short": stone_bench(1.9, 2), K + "oak_bench": oak_bench(1.7, 2), K + "sconce": sconce(1), K + "sconce_three": sconce(3), K + "floor_candle": floor_candle(), K + "tool": prop(script=S + "tool"), K + "look": prop(script=S + "look"),
    # The hall
    K + "shrine": shrine(), K + "table": tool_table(), K + "candles": candle_stand(), K + "kneeler": kneeler(), K + "cupboard": cupboard(), K + "organ": organ(), K + "stool": stool(),
    **{K + f"relief_{n}": prop([], models=[cm(f"relief_{n}")], script=S + "look") for n in ("lamp", "frost", "harbor", "rope", "eleven", "morning", "ringing", "twelfth")},
    K + "hall_border": border(6.8, 3.0, .1),
    # The founders
    **{K + f"tomb_{who}": tomb(who) for who, _, _ in FOUNDERS}, K + "founders_table": founders_table(), K + "sprigs": prop(script=S + "sprigs"),
    # The spring
    K + "pool": pool(), K + "pool_light": prop(script=S + "light"), K + "ledge": ledge(), K + "post": dipper_post(), K + "pool_border": border(7.2, 4.3), K + "sea_pink": sea_pink(), K + "mop": mop(),
    # The treasury
    K + "treasury_border": border(3.0, 8.6, .1),
    K + "gate": prop([b(.06, 2.6, .1, side * .88, 0, 0, IRON_MAT) for side in (-1, 1)] + [b(1.8, .06, .1, 0, 2.54, 0, IRON_MAT)], script=S + "leaf"),
    K + "showcase": showcase(), K + "glass": glass_box(), K + "crowns": cushion_table(), K + "crown": prop(script=S + "crown"), K + "relic_shelf": relic_shelf(), **{K + f"relic_{n}": reliquary(n) for n in ("rope", "oil", "pin")},
    K + "bell": bell_frame(), K + "lectern": lectern(), K + "banner": banner(), K + "procession": procession(), K + "boats": boats(), K + "chest": chest(), K + "print_coast": picture("coast", 1.02, .8), K + "print_wind": picture("wind", 1.01, .8),
    # The ossuary
    K + "stack_a": stack((1.2, .7, .8, -.62, 0, 0, DEAL), (1.1, .62, .74, .66, 0, .03, DEAL2, 3), (1.15, .66, .76, -.56, .7, -.02, DEAL3, -3), (.8, .55, .66, .56, .62, 0, DEAL, 6), (.74, .5, .6, -.5, 1.36, 0, DEAL2, 5)),
    K + "stack_b": stack((1.3, .8, .8, 0, 0, 0, DEAL2), (1.0, .6, .7, -.1, .8, 0, DEAL, 4), (.7, .5, .6, .1, 1.4, 0, DEAL3, -7)),
    K + "stack_c": stack((.95, .62, .7, -.5, 0, 0, DEAL3, 2), (1.0, .7, .74, .55, 0, 0, DEAL), (1.05, .6, .7, .0, .7, 0, DEAL2, -4)),
    **{K + f"crate_{n}": open_crate(p, n) for n, p in (("bird", DEAL3), ("cups", DEAL), ("boss", DEAL2))}, K + "crate_seat": prop(crate_boxes(.6, .45, .5, 0, 0, 0, DEAL3), seats=[{"at": [0, .455, 0], "size": [.55, 1.0, .5]}]),
    K + "casts": cast_shelf(), K + "arch": arch(), K + "easel": easel(),
    K + "rubble": prop([b(.34, .2, .3, -.3, 0, 0, WORN, r=.03, turn=[4, 20, 0]), b(.26, .24, .22, .08, 0, .1, WORN, r=.03, turn=[0, -30, 6]), b(.2, .14, .2, .35, 0, -.06, WORN, r=.03, turn=[0, 50, 0]), b(.24, .16, .2, -.12, .2, .02, WORN, r=.03, turn=[8, 70, 3]), hit(.9, .3, .4, 0, 0, 0)]),
    # The foot of the stairs
    K + "shelf": prop([b(.7, .04, .24, 0, 0, .12, OAK_LOOSE, r=.006)] + [prism([[0, 0], [.03, 0], [.2, .2], [0, .2]], .04, x, -.2, 0, OAK_LOOSE, turn=[0, -90, 0]) for x in (-.25, .25)]),
    K + "sign": prop([b(1.1, .5, .035, 0, -.25, .0175, OAK_LOOSE, r=.006)] + [b(1.16, .04, .06, 0, y, .03, OAK_LOOSE, r=.006) for y in (-.28, .24)]),
}

SCENES = [ # Along the south wall from the east, as they are read walking west
    ("lamp", "Maren keeps the harbor lamp on Sund."), ("frost", "One midwinter night the oil freezes."), ("harbor", "Twelve boats are still out."), ("rope", "She takes the bell rope in her hands."),
    ("eleven", "They steer by ear. Eleven come home."), ("morning", "In the morning there is a gap at the quay."), ("ringing", "She never stopped. It only got harder to hear."), ("twelfth", "One boat by itself. The stone is polished where people have touched it."),
]


def flames(id, kind, points, x, z, yaw=0, y=None, **k): return P(id, K + kind, x, z, yaw, y, flames=points, **k)


def place():
    p, lights = [], []
    put = lambda id, kind, x, z, yaw=0, y=None, **k: p.append(P("crypt_" + id, K + kind, x, z, yaw, y, **k))
    read = lambda id, text, x, z, yaw, y, **k: p.append(paper("crypt_" + id, x, z, yaw, y, "cathedral_crypt/" + text, **k))
    light = lambda id, x, z, y=2.0, e=1.0, r=6.0, c=CANDLE: lights.append(glow("crypt_" + id, x, z, y, e, r, c))

    # --- The hall
    for i, x in enumerate((-6, -2, 2, 6)):
        put(f"edge_north_{i}", "edge", x, 2.15), put(f"edge_south_{i}", "edge", x, 14.15, 180)
    for side, x in (("west", -4), ("east", 4)):
        put(f"pier_north_{side}", "edge_pier", x, 2.15), put(f"pier_south_{side}", "edge_pier", x, 14.15, 180)
    put("pier_south_middle", "edge_pier", 0, 14.15, 180), put("pendant", "pendant", 0, 2.03)
    for side, x in (("west", -7.7), ("east", 7.7)):
        put(f"half_north_{side}", "edge_half", x, 2.15), put(f"half_south_{side}", "edge_half", x, 14.15, 180)
        for i, z in enumerate((6.15, 10.15)):
            put(f"corbel_{side}_{i}", "corbel", x * 7.86 / 7.7, z)
    x, z = SHRINE
    put("shrine", "shrine", x, z)
    put("table", "table", 2.55, z)
    for kind, dz in (("trimmers", .22), ("oil", 0), ("taper", -.24)):
        put("tool_" + kind, "tool", 2.55, z + dz, 0, .8, tool=kind)
    put("candles", "candles", -2.6, z, -90)
    put("kneeler_west", "kneeler", -1.55, 10.05, 180), put("kneeler_east", "kneeler", 1.55, 10.05, 180)
    put("cupboard", "cupboard", -5.9, 1.42, leaves=CUPBOARD, title="cupboard", says="Candles, oil, a bucket. Every label is in the same hand.")
    read("lamp_note", "lamp", -5.02, 1.42, 0, 1.45, standing=True)
    put("organ", "organ", 5.9, 1.43), put("stool", "stool", 5.9, 2.62, 180)
    for i, (scene, says) in enumerate(SCENES):
        bay = 6 - 4 * (i // 2)
        put("relief_" + scene, "relief_" + scene, bay + (.78 if i % 2 == 0 else -.78), 14.85, 180, 1.02, **look("Look at the carving", says, (0, .5, .1), (.9, 1.0, .12)))
        if i % 2 == 0:
            put(f"bench_{i // 2}", "bench", bay, 14.85, 180)
            p.append(flames(f"crypt_sconce_south_{i // 2}", "sconce", SCONCE[1], bay, 14.85, 180, 2.02, thing="candle"))
            light(f"south_{i // 2}", bay, 14.2, 2.15, .8, 4.5)
    for side, x, yaw in (("west", -7.9, 90), ("east", 7.9, -90)):
        put(f"bench_{side}", "bench", x, 8.15, yaw)
        p.append(flames(f"crypt_sconce_{side}", "sconce_three", SCONCE[3], x, 8.15, yaw, 1.7))
        light(f"hall_{side}", x * .92, 8.15, 2.0, 1.0, 6)
    light("shrine", 0, 8.15, 1.95, 1.6, 8), light("shrine_candles", -2.7, 8.15, 1.4, .8, 5), light("organ", 4.7, 3.0, 1.9, .45, 4), light("cupboard", -5.6, 3.0, 2.0, .6, 5)
    p.append(flames("crypt_organ_candle", "sconce", SCONCE[1], 5.0, 1.42, 0, 1.55, thing="candle"))

    put("hall_border", "hall_border", 0, 8.15, y=.002)

    # --- The founders
    for i, z in enumerate(SPAN_Z):
        put(f"span_founders_{i}", "span", -13.98, z), put(f"span_spring_{i}", "span", 13.98, z)
    for order, (who, column, row) in enumerate(FOUNDERS):
        x, z = TOMB_X[column], TOMB_Z[row]
        put("tomb_" + who, "tomb_" + who, x, z, 90, order=order)
        read("words_" + who, who, x + 1.104, z, 90, .365, standing=True)
    for i, (text, fx, fz) in enumerate((("vergers", -15.4, 6.3), ("ropes", -15.4, 10.1), ("cat", -10.2, 6.6))): # Floor stones
        read("floor_" + text, text, fx, fz, 0, .003, fixed=True)
    put("founders_table", "founders_table", -15.4, 14.5, 180)
    put("sprigs", "sprigs", -14.95, 14.48, 0, .94)
    read("founders_note", "calling", -15.5, 14.5, 180, .92)
    put("founders_bench", "bench_short", -8.1, 8.2, -90), put("founders_bench_south", "bench", -10.6, 14.85, 180)
    p.append(flames("crypt_sconce_founders_east", "sconce_three", SCONCE[3], -8.1, 8.2, -90, 1.75))
    for i, (x, z, yaw) in enumerate(((-19.85, 6.0, 90), (-19.85, 10.4, 90), (-17.6, 14.85, 180), (-12.9, 14.85, 180), (-18.0, 1.4, 0), (-13.4, 1.4, 0))):
        p.append(flames(f"crypt_sconce_founders_{i}", "sconce", SCONCE[1], x, z, yaw, 1.75, thing="candle"))
    for i, (x, z) in enumerate(((-16.0, 3.0), (-16.3, 13.4))):
        p.append(flames(f"crypt_floor_candle_{i}", "floor_candle", [[0, 1.313, 0]], x if i == 0 else -16.7, z if i == 0 else 14.4, thing="candle"))
    light("founders_1", -15.4, 5.6, 2.3, 1.0, 6.5), light("founders_2", -15.4, 11.6, 2.3, 1.0, 6.5), light("founders_3", -9.6, 8.2, 2.2, .9, 5.5), light("founders_4", -18.9, 8.2, 2.0, .5, 4)

    # --- The spring
    x, z = POOL
    put("pool", "pool", x, z, lights=[[a, c + .05, d, 1.0] for a, c, d in POOL_LIGHTS] + [[-.9, 2.2, 6.4, .8], [-4.7, 1.95, -6.5, .5], [2.6, 2.0, -3.9, .6]])
    p.append(flames("crypt_pool_light", "pool_light", [[a, c, d] for a, c, d in POOL_LIGHTS[:1]], x, z, thing="candle")), p.append(flames("crypt_pool_light_south", "pool_light", [[a, c, d] for a, c, d in POOL_LIGHTS[1:]], x, z, thing="candle"))
    put("pool_border", "pool_border", 16.0, 8.2, y=.002)
    for i, (sx, sz) in enumerate(((13.3, 9.75), (19.3, 10.5), (19.3, 5.9), (13.2, 14.4))):
        put(f"sea_pink_{i}", "sea_pink", sx, sz)
    put("mop", "mop", 9.0, 14.75, 180)
    put("dipper_post", "post", 13.25, 6.95), put("dipper", "tool", 13.25, 6.95, 0, 1.0, tool="dipper")
    put("ledge", "ledge", 19.85, 12.3, -90), read("coins_card", "coins", 19.84, 12.3, -90, 1.32, standing=True)
    read("spring_note", "spring", 8.12, 8.95, 90, 1.5, standing=True)
    put("spring_bench", "bench_short", 8.1, 7.7, 90), put("spring_bench_south", "bench", 15.95, 14.85, 180), put("spring_bench_south_2", "bench_short", 11.2, 14.85, 180)
    for i, (sx, sz, yaw, y) in enumerate(((15.95, 14.85, 180, 1.75), (12.1, 1.4, 0, 1.75), (19.85, 4.3, -90, 1.75), (8.1, 9.6, 90, 1.75))):
        p.append(flames(f"crypt_sconce_spring_{i}", "sconce_three" if i < 1 else "sconce", SCONCE[3 if i < 1 else 1], sx, sz, yaw, y, thing="candles" if i < 1 else "candle"))
    light("spring_1", 13.6, 8.2, 1.7, .9, 6), light("spring_2", 16.0, 13.6, 2.1, 1.0, 6), light("spring_3", 12.3, 2.6, 2.1, .8, 5.5), light("spring_4", 18.9, 4.3, 2.1, .7, 5), light("spring_water", 17.5, 8.2, 1.0, .5, 4, "#a8c4c0")

    # --- The treasury
    put("gate", "gate", 15, 1.3, 180, leaves=[{"size": [.84, 2.44, .03], "hinge": [side * .85, 1.3, 0], "middle": [-side * .42, 0, 0], "angle": side * 88, "bars": True} for side in (-1, 1)], title="gate", open=True, plays="cathedral_crypt_gate")
    put("span_treasury_0", "span", 13.98, -5.6), put("span_treasury_1", "span", 13.98, -11.2)
    put("silver", "showcase", 17.4, -3.0, **look("Look at the silver", ["Two cups, a plate, a jug. Polished last week, by the look of it.", "There is a dent in the plate the size of a thumb."], (0, 1.15, .1), (1.3, .5, .56)))
    put("silver_glass", "glass", 17.4, -3.0, 0, .86)
    put("crowns", "crowns", 12.5, -3.0), put("crown", "crown", 12.5, -3.0, 0, .85), read("crowns_card", "crowns", 12.76, -2.77, 0, .851)
    put("relic_shelf", "relic_shelf", 19.85, -8.4, -90)
    for name, dz, says in (("rope", -1.45, "The end of a bell rope, worn through by two hands."), ("oil", 0, "One drop of lamp oil. It froze that night, and has not thawed."), ("pin", 1.45, "A wooden oar pin. Eleven boats kept theirs. This one washed up.")):
        put("relic_" + name, "relic_" + name, 19.58, -8.4 + dz, -90, .95, leaves=RELIC_DOOR, title="little door", material=SILVER, plays="cathedral_crypt_casket", says=says)
    put("bell", "bell", 15, -13.3), read("bell_card", "bell", 16.4, -14.84, 0, 1.0, standing=True)
    p.append(flames("crypt_boats", "boats", BOAT_FLAMES, 15, -5.6, 0, 2.95, thing="lights in the boats", size=1.0))
    put("lectern", "lectern", 17.7, .55, 180), read("ledger", "ledger", 17.7, .56, 180, 1.125)
    put("chest", "chest", 8.55, -12.6, 90, leaves=CHEST, title="chest", says="An altar cloth in blue, and a white one. The locks are for show.")
    put("print_coast", "print_coast", 12.3, -14.85, 0, 1.62, picture="coast", width=1.02, height=.8, says="A coast in the north, 1819. Not Sund, but someone has written \"like this\" on the back.")
    put("print_wind", "print_wind", 18.4, -14.85, 0, 1.62, picture="wind", width=1.01, height=.8, says="\"A great and strong wind,\" 1620. Under the ship somebody drew a very small bell.")
    put("banner", "banner", 19.85, -13.3, -90, .9), put("procession", "procession", 8.1, -6.6, 90)
    put("treasury_border", "treasury_border", 15, -7.6, y=.002)
    for i, x in enumerate((13.4, 16.6)):
        p.append(flames(f"crypt_bell_candle_{i}", "floor_candle", [[0, 1.313, 0]], x, -13.9, thing="candle"))
    put("treasury_bench", "oak_bench", 19.55, -2.2, -90)
    for i, (sx, sz, yaw) in enumerate(((15.0, -14.85, 0), (19.85, -5.0, -90), (19.85, -11.7, -90), (8.1, -14.0, 90))):
        p.append(flames(f"crypt_sconce_treasury_{i}", "sconce_three" if i == 0 else "sconce", SCONCE[3 if i == 0 else 1], sx, sz, yaw, 2.3 if i == 0 else 1.8, thing="candles" if i == 0 else "candle"))
    light("treasury_1", 15, -3.0, 2.6, 1.0, 6.5), light("treasury_2", 18.6, -8.4, 2.2, 1.0, 6), light("treasury_3", 15, -13.4, 2.6, 1.0, 6), light("treasury_4", 10.0, -7.2, 2.2, .7, 6)

    # --- The ossuary
    for i, x in enumerate((-5.2, 0, 5.2)):
        put(f"beam_{i}", "beam_long", x, -10, 90, 3.4)
    put("arch", "arch", 0, -10, 90)
    put("easel", "easel", 2.35, -11.6, 125), read("drawing", "drawing", 2.375, -11.615, 125, 1.21, standing=True)
    for id, kind, x, z, yaw in (("stack_1", "stack_a", -6.2, -14.35, 0), ("stack_2", "stack_b", -4.1, -14.35, 0), ("stack_3", "stack_c", -2.3, -14.4, 0), ("stack_4", "stack_a", 4.4, -14.35, 0), ("stack_5", "stack_b", 6.6, -14.35, 0), ("stack_6", "stack_c", 7.4, -11.8, -90), ("stack_7", "stack_b", -7.4, -12.6, 90), ("stack_8", "stack_c", -7.35, -6.6, 90)):
        put(id, kind, x, z, yaw)
    for id, kind, x, z, yaw, paint, says in (("crate_1", "crate_bird", 4.3, -12.9, 0, DEAL3, "A stone gull, packed in straw. Its label says ROOF, and then, ROOF?"), ("crate_2", "crate_cups", -4.4, -12.9, 0, DEAL, "The masons' tea things. Never unpacked."), ("crate_3", "crate_boss", 6.3, -6.2, 180, DEAL2, "A boss from the vault, with a bell on it. There was one too many.")):
        put(id, kind, x, z, yaw, leaves=lid(paint), title="crate", material=paint, says=says)
    put("casts_1", "casts", -3.4, -5.1, 180, **look("Tap a cast", ["Plaster. Hollow, and a little out of tune.", "Every leaf on the building was cast before it was moved, in case."], (0, 1.15, .3), (3.3, 1.5, .3), plays="cathedral_crypt_tap"))
    put("casts_2", "casts", 2.6, -5.1, 180, **look("Tap a cast", ["Plaster. The pencil on the back says: better than the real one.", "This one has a thumbprint in it, from 1911."], (0, 1.15, .3), (3.3, 1.5, .3), plays="cathedral_crypt_tap"))
    put("rubble", "rubble", -5.9, -8.0, 40), put("rubble_2", "rubble", 3.6, -8.2, -20)
    put("crate_seat_1", "crate_seat", 2.2, -8.35, 230), put("crate_seat_2", "crate_seat", 3.6, -11.0, -70), put("crate_seat_3", "crate_seat", -2.3, -11.3, 100)
    read("manifest", "manifest", -7.88, -7.7, 90, 1.5, standing=True)
    for i, (x, y, z, yaw, text) in enumerate(((-6.82, .22, -13.94, 0, "SUND  3,107"), (-4.1, .28, -13.94, 0, "SUND  3,108"), (3.78, .22, -13.94, 0, "SUND  9,660"), (6.6, .28, -13.94, 0, "SUND  11,214"), (-6.99, .28, -12.6, 90, "THIS WAY UP"))):
        p.append(carve(f"crypt_stencil_{i}", x, z, yaw, y + .08, text, .1, material="#241f1b r1", depth=.001, font="bold"))
    for i, (sx, sz, yaw) in enumerate(((-7.9, -8.2, 90), (7.9, -7.1, -90), (.0, -14.85, 0), (-.4, -5.1, 180))):
        p.append(flames(f"crypt_sconce_ossuary_{i}", "sconce", SCONCE[1], sx, sz, yaw, 2.05, thing="candle"))
    light("ossuary_1", -4.6, -10, 2.6, 1.0, 6.5), light("ossuary_2", 4.6, -10, 2.6, 1.0, 6.5), light("ossuary_3", 0, -12.8, 2.4, .6, 5), light("ossuary_4", 0, -7, 2.4, .6, 5)

    # --- The foot of the stairs
    put("sign", "sign", -9.9, -14.85, 0, 1.75)
    p.append(carve("crypt_sign_1", -9.9, -14.81, 0, 1.87, "FOUNDERS   SAINT MAREN   SPRING", .062, material=GILT, depth=.003)), p.append(carve("crypt_sign_2", -9.9, -14.81, 0, 1.73, "TREASURY   OSSUARY", .062, material=GILT, depth=.003))
    p.append(carve("crypt_sign_3", -9.9, -14.81, 0, 1.6, "Please leave the lamp as you would wish to find it.", .05, material="#cbb88c r0.8", depth=.002, font="serif", spacing=0))
    put("stairs_bench", "oak_bench", -9.9, -14.55, 0)
    put("lantern_shelf", "shelf", -12.2, -12.6, 90, 1.05), put("lantern", "tool", -12.07, -12.45, 90, 1.09, tool="lantern"), read("lantern_card", "lantern", -12.19, -12.6, 90, 1.5, standing=True)
    p.append(flames("crypt_sconce_stairs", "sconce", SCONCE[1], -8.1, -12.8, -90, 1.8, thing="candle")), p.append(flames("crypt_sconce_stairs_2", "sconce", SCONCE[1], -12.2, -7.3, 90, 1.8, thing="candle"))
    light("stairs_foot", -10.2, -12.6, 2.2, .8, 6)
    return {"props": p, "lights": lights}


FLOORS = {}

VIEWS = [
    {"name": "hall", "level": 75, "at": [-2.4, 1.67, 3.0], "yaw": 208, "pitch": -4},
    {"name": "shrine", "level": 75, "at": [1.9, 1.67, 9.6], "yaw": 48, "pitch": -14},
    {"name": "founders", "level": 75, "at": [-9.6, 1.67, 13.4], "yaw": 52, "pitch": -8},
    {"name": "spring", "level": 75, "at": [15.6, 1.67, 10.4], "yaw": 306, "pitch": -20},
    {"name": "treasury", "level": 75, "at": [15.0, 1.67, -4.4], "yaw": 352, "pitch": -4},
    {"name": "ossuary", "level": 75, "at": [4.6, 1.67, -9.7], "yaw": 84, "pitch": -5},
    {"name": "organ", "level": 75, "at": [4.3, 1.67, 4.4], "yaw": 322, "pitch": -6},
    {"name": "organ_keys", "level": 75, "at": [5.9, 1.67, 3.2], "yaw": 0, "pitch": -20, "station": "Generated/Props/CryptOrgan/Station", "use": True},
    {"name": "reliefs", "level": 75, "at": [4.0, 1.67, 11.6], "yaw": 212, "pitch": -4},
    {"name": "steps", "level": 75, "at": [10.6, 1.67, 3.6], "yaw": 25, "pitch": -4},
    {"name": "stairs_foot", "level": 75, "at": [-11.2, 1.67, -8.0], "yaw": 340, "pitch": -4},
]
