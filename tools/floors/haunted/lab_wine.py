"""The wine cellar: racks, a tasting table, a bottle organ, a cask nobody should drink from, and a rack that is a door."""
import math

from floor_kit import *
from haunted.lab import BRASS, IRON, LAB, PAPER, WARM, WOOD, leg
from haunted.lab_cellar import BRICK, STONE, ellipse, vault

GREEN, AMBER = "#1a2c1c r0.08", "#5a3a14 r0.08"
SPOTS = [[-.6, 1.31], [0, 1.514], [.6, 1.106]]


def rack(w=2.0, h=2.1, d=.36, skip=()):
    """Square bins of bottles lying down, necks to the back. `skip` leaves room for ones to take."""
    cols, rows = round(w / .2), 10
    p = [b(w, h, .02, 0, 0, -d / 2 + .01, WOOD), b(w + .08, .06, d + .06, 0, h, 0, WOOD, .014), b(w + .06, .08, d + .04, 0, 0, 0, WOOD, .01), hit(w, h, d, 0, 0, 0)]
    p += [b(.018, h - .08, d - .04, -w / 2 + .009 + i * (w - .018) / cols, .08, 0, WOOD) for i in range(cols + 1)]
    p += [b(w, .018, d - .04, 0, .08 + i * .204, 0, WOOD) for i in range(rows)]
    for c in range(cols):
        for r in range(rows - 1):
            x, y = -w / 2 + .1 + c * (w - .02) / cols + .009, .098 + r * .204
            if (c * 7 + r * 5) % 13 in (0, 6) or any(abs(x - a) < .11 and abs(y + .037 - e) < .11 for a, e in skip):
                continue
            p.append(lathe([[0, 0], [.026, .004], [.034, 0], [.037, .008], [.037, .16], [0, .17]], x, y - .048, .045, GREEN if (c + r) % 4 else AMBER, sides=8, turn=[-90, 0, 0]))
            if (c * 3 + r) % 5 == 0: # A paper tag on a string.
                p.append(b(.035, .05, .002, x, y + .06, d / 2 + .002, PAPER, turn=[0, 0, 6 * ((c + r) % 3 - 1)]))
    return p


def housing():
    """What hides Josiah's reserve. The origin is on the wall; the rack in front is made by secret_rack.gd."""
    p = [s(.24, 2.62, .87, x, 0, .435, BRICK) for x in (-.85, .85)] + [b(1.46, .52, .87, 0, 2.11, .435, BRICK), b(2.1, .08, .95, 0, 2.6, .46, STONE, .015)]
    p += [b(1.46, .04, .56, 0, .86, .28, STONE, .01), b(1.46, .86, .5, 0, 0, .25, BRICK), hit(1.46, 2.1, .56, 0, 0, .28), b(1.46, 1.3, .01, 0, .88, .005, "haunted_velvet_plum")]
    # The bottle for the last funeral, on a cloth, with two glasses and a photograph.
    p += [b(.5, .008, .36, 0, .9, .3, "haunted_velvet_black", .003), lathe([[0, 0], [.036, 0], [.038, .008], [.038, .17], [.032, .2], [.015, .225], [.014, .285], [.017, .29], [0, .295]], 0, .908, .28, "#16241a r0.05", sides=18), lathe([[.0385, .05], [.0385, .13]], 0, .908, .28, "#d8c490 r0.9", sides=18), sph(.034, .02, .034, 0, 1.198, .28, "#8a1c24 r0.4", sides=10)]
    for x in (-.14, .14):
        p.append(lathe([[0, 0], [.03, .001], [.03, .004], [.004, .008], [.004, .07], [.02, .08], [.034, .11], [.032, .15]], x, .908, .34, "#dfe8e8 r0.03 a0.25", sides=16))
    p += [b(.2, .26, .02, -.42, .9, .16, BRASS, .006, turn=[-10, 0, 0]), b(.16, .22, .004, -.42, .92, .171, "#2a241c r0.6", turn=[-10, 0, 0]), sph(.05, .065, .006, -.42, 1.04, .176, "#8a7a60 r0.8", sides=12), prism([[-.055, 0], [.055, 0], [.03, .07], [-.03, .07]], .004, -.42, .965, .184, "#5a5040 r0.8")]
    p += [lathe([[0, 0], [.045, 0], [.05, .01], [.02, .02], [.014, .05], [.02, .06], [.02, .07], [0, .07]], .36, .9, .3, BRASS, sides=16), lathe([[0, 0], [.012, 0], [.012, .19], [0, .192]], .36, .97, .3, "haunted_wax", sides=10)]
    return p


def cask():
    """The Amontillado, on its side in a cradle, end on."""
    r = .82
    bulge = [[0, 0], [r - .12, 0], [r - .12, .03], [r - .06, .03]] + [[r - .06 + .06 * math.sin(math.pi * i / 8), .03 + 1.5 * i / 8] for i in range(1, 8)] + [[r - .06, 1.53], [r - .12, 1.53], [r - .12, 1.5], [0, 1.5]]
    p = [lathe(bulge, 0, .99 - .765, 0, "#5a3c20 r0.6", sides=36, turn=[90, 0, 0])]
    for z in (-.62, -.35, .35, .62):
        k = r - .055 + .06 * math.sin(math.pi * (z + .75) / 1.5)
        p.append(lathe([[k - .006, 0], [k + .006, 0], [k + .006, .06], [k - .006, .06]], 0, .99 - .03, z, IRON, sides=36, turn=[90, 0, 0]))
    p += [b(.1, .012, .02, 0, 1.3, .752, "#3a2414 r0.6")] + [b(.008, 1.36, .004, x, .31, .7355, "#33200f r0.8") for x in (-.36, -.12, .12, .36)]
    for z in (-.5, .5):
        p += [s(1.3, .18, .16, 0, 0, z, WOOD, .01), prism([[-.75, 0], [.75, 0], [.75, .4], [.66, .46]] + [[.66 * math.sin(math.radians(a)), .84 - .78 * math.cos(math.radians(a))] for a in range(50, -51, -10)] + [[-.66, .46], [-.75, .4]], .14, 0, .0, z, WOOD)]
    p += [b(.62, .2, .012, 0, 1.0, .757, "#d8c89a r0.8", .003), b(.58, .16, .006, 0, 1.02, .762, "#2a1810 r0.7", .002)]
    p += [lathe([[0, 0], [.02, 0], [.026, .05], [.02, .1], [.024, .14], [0, .15]], 0, .575, .82, BRASS, sides=14, turn=[90, 0, 0]), tube([[0, .65, .86], [0, .6, .92], [0, .55, .92]], .012, BRASS), hit(1.5, 1.8, 1.5, 0, 0, 0)]
    p += [lathe([[0, 0], [.11, 0], [.13, .22], [.135, .23], [.12, .22], [.1, .02], [0, .02]], 0, 0, .95, "#6a5030 r0.8")]
    return p


def organ_table():
    y = .92
    p = [b(1.2, .035, .42, 0, y - .035, 0, WOOD, .01), b(1.1, .09, .34, 0, y - .125, 0, WOOD, .006), hit(1.2, y, .42, 0, 0, 0), b(1.04, .03, .03, 0, y, .075, WOOD, .006), b(1.04, .03, .03, 0, y, -.045, WOOD, .006)]
    p += [lathe(leg(y - .035, .03), x, 0, z, WOOD, sides=12) for x in (-.52, .52) for z in (-.14, .14)]
    return p


def tasting():
    y = .76
    p = [lathe([[0, 0], [.5, 0], [.52, .012], [.51, .03], [0, .035]], 0, y - .035, 0, WOOD, sides=36), lathe([[0, 0], [.32, 0], [.33, .03], [.26, .06], [.09, .1], [.06, .16], [.1, .3], [.06, .42], [.05, .56], [.1, .64], [.3, .7], [.3, .725], [0, .725]], 0, 0, 0, WOOD), hit(.72, y, .72, 0, 0, 0)]
    p += [lathe([[0, 0], [.05, 0], [.04, .02], [.055, .06], [.075, .09], [.07, .094], [.045, .065], [0, .06]], -.26, y, -.22, BRASS, sides=18), b(.12, .004, .03, .28, y, -.2, "#c0b8a0 r0.9"), lathe([[0, 0], [.006, .002], [.01, .03], [.008, .034], [0, .036]], .2, y, -.12, "#b89060 r0.9", sides=10)]
    return p


def pillar():
    p = [s(.42, 1.7, .42, 0, 0, 0, BRICK), b(.52, .12, .52, 0, 0, 0, STONE, .015), b(.5, .09, .5, 0, 1.62, 0, STONE, .015), b(.56, .05, .56, 0, 1.71, 0, STONE, .015)]
    return p


def arcade(span, top=2.74):
    """One arch of the row down the middle, from pillar to pillar."""
    w = span / 2
    curve = ellipse(w, 1.76, 2.5, 14)
    return [prism([[-w, top], [-w, 1.76]] + curve[::-1][1:-1] + [[w, 1.76], [w, top]], .38, 0, 0, 0, BRICK)]


PROPS = {
    "haunted_lab_wine_rack": prop(rack(skip=SPOTS), script=LAB + "rack", merge=True),
    "haunted_lab_wine_housing": prop(housing(), script=LAB + "secret_rack", merge=True),
    "haunted_lab_wine_cask": prop(cask(), script=LAB + "cask", merge=True),
    "haunted_lab_wine_organ": prop(organ_table(), script=LAB + "organ", merge=True),
    "haunted_lab_wine_table": prop(tasting(), script=LAB + "tasting", merge=True),
    "haunted_lab_wine_candle": prop([], script=LAB + "bottle_candle"),
    "haunted_lab_wine_pillar": prop(pillar(), merge=True),
    "haunted_lab_wine_arch": prop(arcade(3.4), merge=True),
    "haunted_lab_wine_vault": prop(vault(2.42, 2.62, 2.93, 2.99, 9.8), merge=True),
}


def standing(id, wine, x, z, yaw=0):
    return P(id, "haunted_lab_wine_rack", x, z, yaw, **{"from": wine}, spots=SPOTS)


PLACED = [
    P("lab_wine_vault_north", "haunted_lab_wine_vault", 13.0, -12.42, 90),
    P("lab_wine_vault_south", "haunted_lab_wine_vault", 13.0, -7.52, 90),
    *[P(f"lab_wine_arch_{i + 1}", "haunted_lab_wine_arch", 9.6 + i * 3.4, -9.97) for i in range(3)][1:],
    P("lab_wine_arch_1", "haunted_lab_wine_arch", 9.6, -9.97),
    P("lab_wine_pillar_1", "haunted_lab_wine_pillar", 11.3, -9.97), P("lab_wine_pillar_2", "haunted_lab_wine_pillar", 14.7, -9.97), P("lab_wine_pillar_3", "haunted_lab_wine_pillar", 17.95, -9.97),
    standing("lab_wine_rack_1", 0, 10.35, -14.64), standing("lab_wine_rack_2", 3, 15.7, -14.64),
    P("lab_wine_reserve", "haunted_lab_wine_housing", 13.0, -14.85),
    P("lab_wine_reserve_card", "document", 13.24, -14.45, -14, y=.905, text="haunted_lab/reserve"),
    standing("lab_wine_rack_3", 5, 13.2, -5.29, 180), standing("lab_wine_rack_4", 8, 15.9, -5.29, 180),
    P("lab_wine_table", "haunted_lab_wine_table", 13.0, -9.97),
    P("lab_wine_card", "document", 13.02, -10.22, 0, y=.762, text="haunted_lab/tasting"),
    P("lab_wine_table_candle", "haunted_lab_wine_candle", 12.98, -9.99, 0, y=.76, shines=True),
    P("lab_wine_stool_1", "haunted_lab_stool", 12.35, -9.3), P("lab_wine_stool_2", "haunted_lab_stool", 13.75, -9.35),
    P("lab_wine_cask", "haunted_lab_wine_cask", 8.9, -8.55, 90),
    P("lab_wine_cask_name", "haunted_lab_words", 9.67, -8.55, 90, y=1.1, text="AMONTILLADO", height=.075, color="e0cf9c", face="deco"),
    P("lab_wine_barrel", "haunted_lab_cellar_barrel", 8.55, -6.6, 40),
    P("lab_wine_barrel_candle", "haunted_lab_wine_candle", 8.55, -6.6, 0, y=.87),
    P("lab_wine_organ", "haunted_lab_wine_organ", 8.36, -11.15, 90),
    P("lab_wine_organ_card", "document", 8.085, -11.15, 90, y=1.55, text="haunted_lab/organ", standing=True),
    P("lab_wine_ledge_candle", "haunted_lab_wine_candle", 8.32, -11.66, 0, y=.92, glass="#4a3a14 r0.08 a0.8"),
    P("lab_wine_bracket_a", "haunted_house_bracket", 11.55, -5.08, 180, y=1.8, shines=True),
    P("lab_wine_bracket_b", "haunted_house_bracket", 19.85, -13.8, -90, y=1.8, shines=True, energy=.7),
    P("lab_wine_crates", "haunted_lab_cellar_crates", 19.0, -14.55),
    P("lab_wine_hidden", "haunted_lab_words", 14.45, -14.84, 0, y=2.38, text="pull the eldest", height=.13, color="8affc8", face="hand", hidden=True),
    P("lab_wine_web_a", "haunted_lab_web", 8.1, -14.6, 60, y=2.6, size=.8, seed_number=4.0, spider=True),
    P("lab_wine_web_b", "haunted_lab_web", 17.0, -5.12, 180, y=2.6, size=.7, seed_number=6.0),
    P("lab_wine_web_c", "haunted_lab_web", 14.14, -14.0, -90, y=2.55, size=.5, seed_number=8.0),
]
LIGHTS = [
    Lt("lab_wine_light_table", 13.0, -9.6, 1.5, e=.4, r=5.5, c=WARM, panel=False),
    Lt("lab_wine_light_door", 11.55, -5.7, 2.0, e=.45, r=6, c=WARM, panel=False),
    Lt("lab_wine_light_stairs", 19.3, -13.8, 2.0, e=.4, r=6, c=WARM, panel=False),
    Lt("lab_wine_light_organ", 8.7, -11.7, 1.6, e=.3, r=4.5, c=WARM, panel=False),
]
VIEWS = [{"name": "haunted_lab_wine", "level": 65, "at": [17.4, 1.67, -6.4], "yaw": 62, "pitch": -5}]
