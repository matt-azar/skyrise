"""Mrs. Tansy's kitchen and her pantry."""
import math

from floor_kit import *
from made_things import bent
from haunted.table import BAND, BRASS, CHINA, DARK, FIRELIGHT, GLASS, IRON, SILVER, WOOD, cobweb, goblet, knob, leg, panel, soup_plate

PINE = "haunted_boards"
COPPER = "#8c4a2a r0.35 m0.75"
IRONWORK = "#121213 r0.4 m0.6"
STONE = "haunted_concrete"


def cooker():
    """The range in its chimney. The origin is on the floor at the wall. 2.3 m wide with the breast."""
    out = [s(.3, 3.38, .75, side * 1.2, 0, .375, "haunted_brick") for side in (-1, 1)]
    out += [s(2.1, 1.45, .75, 0, 1.93, .375, "haunted_brick"), b(2.1, 1.95, .04, 0, 0, .02, "haunted_brick"), b(2.8, .08, .9, 0, 1.92, .44, WOOD, r=.015), b(2.72, .05, .84, 0, 1.87, .42, WOOD, r=.01)]
    out += [b(2.7, .06, .5, 0, 0, .9, STONE, r=.01)]
    # The body: a firebox in the middle, an oven to each side.
    out += [s(1.96, .1, .66, 0, .0, .37, IRONWORK), s(1.96, .06, .74, 0, .82, .39, IRONWORK, r=.01), b(1.92, .7, .03, 0, .1, .06, IRONWORK), hit(1.9, .8, .1, 0, .05, .11)]
    out += [b(.03, .72, .6, x, .1, .36, IRONWORK) for x in (-.95, -.3, .3, .95)] + [b(1.92, .06, .03, 0, y, .66, IRONWORK) for y in (.1, .76)]
    out += [b(.58, .03, .5, 0, .3, .36, IRONWORK)] + [b(.02, .05, .45, -.2 + .1 * i, .33, .36, IRONWORK) for i in range(5)]
    for x in (-.62, 0, .62):
        for z in (.22, .54):
            out.append(lathe([[0, 0], [.125, 0], [.125, .006], [.118, .008], [.1, .004], [0, .004]], x, .88, z, "#1b1b1d r0.5 m0.6", sides=20))
    out += [tube([[-.96, .9, .75], [-.96, .9, .8], [.96, .9, .8], [.96, .9, .75]], .012, BRASS)]
    out += [cyl(.2, 1.1, .75, .88, .16, IRONWORK), lathe([[.1, 0], [.125, 0], [.125, .03], [.1, .03]], .75, 1.3, .16, BRASS, sides=18)]
    for side in (-1, 1):
        for k in range(3): # Cast scrolls on the side posts.
            out.append(tube([[side * .97, .2 + k * .2, .68], [side * .94, .25 + k * .2, .685], [side * .97, .3 + k * .2, .68]], .005, BRASS, sides=5))
    # A rack for spoons under the mantel, and a drying line.
    out += [tube([[-.9, 1.78, .1], [.5, 1.78, .1]], .006, BRASS)]
    for i, h in enumerate((.3, .36, .26, .33)):
        x = -.8 + i * .14
        out.append(tube([[x, 1.79, .1], [x, 1.79 - h, .1]], .005, SILVER, sides=6))
        out.append(sph(.075, .04, .075, x, 1.74 - h, .11, SILVER, sides=12) if i % 2 else cyl(.09, .006, x, 1.75 - h, .1, SILVER, turn=[90, 0, 0]))
    return prop(out, script="haunted/table/range", merge=True)


def worktable():
    out = [s(2.3, .06, .95, 0, .8, 0, PINE, r=.01), b(2.1, .14, .03, 0, .66, .38, PINE), b(2.1, .14, .03, 0, .66, -.38, PINE), b(2.1, .04, .7, 0, .2, 0, PINE)]
    for x in (-1.0, 1.0):
        for z in (-.36, .36):
            out += leg(.8, x, z, PINE, r=.055, solid=True)
    # Under it: bowls, a colander and a basket of onions.
    out += [lathe([[0, 0], [.09, 0], [.17, .11], [.18, .12], [.165, .12], [.08, .015], [0, .015]], -.7, .24, 0, "#b8a888 r0.4", sides=22), lathe([[0, 0], [.1, 0], [.19, .13], [.2, .14], [.185, .14], [.09, .015], [0, .015]], .15, .24, 0, COPPER, sides=22)]
    # On it: a board, a bowl of eggs, a rolling pin, a mortar, flour in a crock.
    out += [cyl(.055, .32, .28, .74, -.26, "#8a6844 r0.7", turn=[0, 0, 90]), cyl(.025, .48, .28, .66, -.26, "#5a3a22 r0.6", turn=[0, 0, 90])]
    out += [lathe([[0, 0], [.05, 0], [.04, .02], [.075, .1], [.082, .13], [.07, .13], [.05, .05], [0, .04]], -.95, .86, -.28, STONE, sides=18), tube([[-.95, .92, -.28], [-.89, 1.05, -.24]], .013, STONE)]
    out += [lathe([[0, 0], [.09, 0], [.1, .06], [.1, .2], [.09, .22], [.08, .22], [.08, .15], [0, .15]], .62, .86, -.3, "#b8a888 r0.35", sides=20), cyl(.16, .01, .62, 1.01, -.3, "#e4ddcc r1")]
    return prop(out, models=[model("yellow_onion", .72, .25, .05), model("yellow_onion", .8, .25, -.06, 70), model("yellow_onion", .66, .25, -.1, 140), model("wooden_cutting_board", -.62, .86, .12, 12)], script="haunted/table/worktable", merge=True)


def dresser():
    """Drawers and cupboards below, plates and glasses on open shelves above."""
    w, d = 1.9, .5
    out = [s(w + .04, .04, d + .03, 0, .86, 0, PINE, r=.008), b(w, .02, d - .03, 0, .62, 0, PINE), b(w, .03, d - .03, 0, .07, 0, PINE), b(w, .84, .015, 0, .02, -d / 2 + .01, PINE), hit(w, .86, d - .04, 0, 0, -.02)]
    out += [b(.03, .86, d, x, 0, 0, PINE) for x in (-w / 2 + .015, -.315, .315, w / 2 - .015)] + [b(w, .07, .02, 0, 0, d / 2 - .03, PINE)]
    out += [b(.6, .015, d - .1, x, .34, -.02, PINE) for x in (-.63, 0, .63)]
    out += [b(w, 1.2, .015, 0, .9, -d / 2 + .01, PINE), b(w + .1, .06, .32, 0, 2.08, -d / 2 + .16, PINE, r=.01), b(w, .1, .02, 0, 1.98, -d / 2 + .28, PINE), hit(w, 1.2, .2, 0, .9, -d / 2 + .1)]
    out += [b(.025, 1.2, .27, x, .9, -d / 2 + .14, PINE) for x in (-w / 2 + .013, w / 2 - .013)]
    for y in (1.26, 1.62):
        out += [b(w - .04, .022, .26, 0, y, -d / 2 + .14, PINE), b(w - .04, .02, .01, 0, y + .06, -d / 2 + .25, PINE)]
    for row, y in enumerate((1.28, 1.64)):
        for i in range(7):
            if row == 0 and i > 3:
                continue
            x = -.8 + i * .265
            out.append(lathe([[0, 0], [.07, 0], [.12, .016], [.121, .02], [.075, .008], [0, .008]], x, y + .105, -d / 2 + .07, CHINA, sides=18, turn=[78, 0, 0]))
            out.append(lathe([[.106, .0145], [.121, .0175], [.121, .021], [.106, .018]], x, y + .105, -d / 2 + .0715, BAND, sides=18, turn=[78, 0, 0]))
    for i in range(4): # Goblets on the right of the lower shelf.
        out += goblet(.36 + i * .15, 1.283, -d / 2 + .1)
    for i in range(6): # Cups on hooks.
        x = -.78 + i * .19
        out += [lathe([[0, 0], [.022, 0], [.036, .05], [.034, .05], [.02, .006], [0, .006]], x, 1.18, -d / 2 + .16, CHINA, sides=12), tube([[x + .034, 1.215, -d / 2 + .16], [x + .056, 1.205, -d / 2 + .16], [x + .03, 1.188, -d / 2 + .16]], .0035, CHINA, sides=5), tube([[x + .05, 1.26, -d / 2 + .16], [x + .056, 1.2, -d / 2 + .16]], .002, IRON, sides=4)]
    # A coffee mill, a tea caddy and scales on the top.
    out += [b(.14, .13, .14, -.78, .9, 0, WOOD, r=.008), lathe([[0, 0], [.05, 0], [.06, .05], [.055, .05], [0, .02]], -.78, 1.03, 0, BRASS, sides=16), tube([[-.78, 1.05, 0], [-.78, 1.11, 0], [-.68, 1.12, 0], [-.68, 1.15, 0]], .005, IRON)]
    out += [b(.13, .14, .1, .8, .9, -.03, "#22362e r0.35", r=.01), b(.1, .02, .07, .8, 1.04, -.03, BRASS, r=.006)]
    return prop(out, script="haunted/table/dresser", merge=True)


def sink():
    out = [s(1.3, .06, .62, 0, .84, .31, STONE, r=.01), s(.7, .26, .5, 0, .6, .33, STONE, r=.02), hit(1.2, .6, .5, 0, 0, .3)]
    out = [s(.32, .05, .6, side * .5, .84, .3, STONE, r=.01) for side in (-1, 1)] + [b(1.3, .05, .1, 0, .84, .05, STONE), b(1.3, .05, .08, 0, .84, .58, STONE, r=.01)]
    out += [b(.72, .22, .025, 0, .66, z, STONE) for z in (.1, .55)] + [b(.025, .22, .46, x, .66, .32, STONE) for x in (-.35, .35)] + [b(.7, .025, .46, 0, .64, .32, STONE), cyl(.06, .004, 0, .665, .32, BRASS)]
    out += [s(.12, .84, .5, side * .55, 0, .3, "haunted_brick") for side in (-1, 1)] + [hit(1.0, .62, .5, 0, 0, .3), b(1.3, .28, .03, 0, .89, .015, "haunted_tile")]
    out += [tube([[0, .64, .32], [0, .42, .32], [0, .36, .22], [0, .42, .1], [0, .42, .02]], .022, "#5a5a5c r0.5 m0.6")]
    out += [lathe([[0, 0], [.12, 0], [.14, .24], [.146, .25], [.13, .25], [.11, .02], [0, .02]], -.22, 0, .42, "#6a5a44 r0.8", sides=18)]
    # Brass taps.
    out += [tube([[0, 1.02, .02], [0, 1.02, .16], [0, 1.0, .24], [0, .96, .25]], .013, BRASS), cyl(.05, .015, 0, 1.012, .03, BRASS, turn=[90, 0, 0]), tube([[0, 1.02, .1], [0, 1.07, .1]], .008, BRASS), b(.09, .012, .012, 0, 1.07, .1, BRASS, r=.004)]
    # A soap dish and a brush, plates drying in a rack.
    out += [b(.09, .012, .06, .46, .89, .3, CHINA, r=.005), b(.07, .022, .04, .46, .902, .3, "#a08a50 r0.5", r=.01)]
    for i in range(5):
        out.append(lathe([[0, 0], [.07, 0], [.11, .014], [.111, .018], [.07, .007], [0, .007]], -.62 + i * .05, .98, .32, CHINA, sides=16, turn=[0, 0, 78]))
    out += [b(.34, .015, .24, -.5, .89, .32, PINE)] + [tube([[-.66 + i * .05, .9, z], [-.655 + i * .05, 1.0, z]], .004, PINE, sides=4) for i in range(7) for z in (.24, .4)]
    return prop(out, script="haunted/table/sink", merge=True)


def icebox():
    w, h, d = .95, 1.45, .55
    out = [s(w, .1, d, 0, 0, 0, WOOD), s(w + .04, .05, d + .04, 0, h - .05, 0, WOOD, r=.01), b(w, h, .02, 0, 0, -d / 2 + .01, WOOD), hit(w - .1, h, d - .2, 0, 0, -.08)]
    out += [b(.04, h - .1, d, x, .1, 0, WOOD) for x in (-w / 2 + .02, 0, w / 2 - .02)] + [b(w, .04, d, 0, .8, 0, WOOD)]
    zinc = "#6c7070 r0.35 m0.7"
    out += [b(w - .06, h - .16, .01, 0, .12, -d / 2 + .03, zinc), b(.42, .01, d - .08, -.24, .845, 0, zinc), b(.42, .01, d - .08, .24, .45, 0, zinc), b(.42, .01, d - .08, .24, .845, 0, zinc), b(.42, .01, d - .08, -.24, .45, 0, zinc), b(w - .08, .01, d - .08, 0, .1, 0, zinc)]
    out += [b(.32, .26, .3, -.24, .86, 0, "#c8dce4 r0.08 a0.6", r=.03)]
    out.append(b(.3, .06, .008, 0, h - .13, d / 2 + .003, BRASS))
    out += [lathe([[0, 0], [.14, 0], [.16, .05], [.15, .05], [.13, .01], [0, .01]], 0, 0.0, .37, zinc, sides=18)]
    return prop(out, script="haunted/table/icebox", merge=True)


def pan_rack():
    """Hangs from the ceiling over the worktable. The origin is on the rail."""
    out = [tube([[-1.0, 0, -.25], [1.0, 0, -.25], [1.0, 0, .25], [-1.0, 0, .25], [-1.0, 0, -.25]], .012, IRON)]
    out += [tube([[x, 0, -.25], [x, 0, .25]], .009, IRON) for x in (-.5, 0, .5)] + [tube([[x, 0, z], [x * .9, 1.15, z * .3]], .006, IRON, sides=5) for x in (-.95, .95) for z in (-.25, .25)]
    # Herbs, long dry.
    for i, (x, z) in enumerate(((-.5, 0), (-.42, .06), (.5, .02))):
        for k in range(7):
            a = k * 2.4
            out.append(tube([[x, -.02, z], [x + math.cos(a) * .03, -.18, z + math.sin(a) * .03], [x + math.cos(a) * .07, -.3 - .02 * (k % 3), z + math.sin(a) * .07]], .003, "#5d5a34 r1", sides=4))
            out.append(sph(.045, .09, .03, x + math.cos(a) * .065, -.34 - .02 * (k % 3), z + math.sin(a) * .065, "#5d5a34 r1", sides=6))
    return prop(out, script="haunted/table/pans", merge=True)


def kitchen_chair():
    out = [b(.42, .035, .4, 0, .43, 0, "#4a3222 r0.55", r=.012), hit(.38, .43, .36, 0, 0, 0), hit(.36, .5, .05, 0, .46, -.2)]
    wood = "#4a3222 r0.55"
    for x in (-.15, .15):
        out += [tube([[x * 1.2, 0, .19], [x, .2, .165], [x * .95, .44, .14]], .015, wood), tube([[x * 1.2, 0, -.2], [x, .2, -.17], [x * .95, .44, -.14]], .015, wood), tube([[x * 1.12, .15, .175], [x * 1.12, .15, -.18]], .008, wood)]
    out.append(tube([[-.19, .15, 0], [.19, .15, 0]], .008, wood))
    out.append(tube(bent([[-.19, .46, -.17], [-.2, .72, -.22], [-.15, .9, -.25], [0, .96, -.26], [.15, .9, -.25], [.2, .72, -.22], [.19, .46, -.17]], 5), .013, wood))
    for i in range(5):
        x = -.12 + i * .06
        out.append(tube([[x, .46, -.17], [x * 1.1, .93 - abs(i - 2) * .012, -.252]], .006, wood, sides=6))
    return prop(out, merge=True, seats=[dict(at=[0, .465, 0], size=[.45, .95, .45])])


def tea_table():
    out = [lathe([[0, 0], [.5, 0], [.51, .012], [.5, .026], [0, .026]], 0, .7, 0, "#4a3222 r0.45", sides=32), lathe([[0, 0], [.05, 0], [.035, .05], [.06, .2], [.035, .34], [.05, .46], [.09, .5], [0, .5]], 0, .2, 0, "#4a3222 r0.45", sides=16), s(.6, .72, .6, 0, 0, 0, "none")]
    for i in range(3):
        a = i * math.tau / 3
        out.append(tube([[math.cos(a) * .03, .3, math.sin(a) * .03], [math.cos(a) * .2, .22, math.sin(a) * .2], [math.cos(a) * .34, .03, math.sin(a) * .34], [math.cos(a) * .39, .02, math.sin(a) * .39]], .02, "#4a3222 r0.45"))
    out.append(cyl(.56, .003, 0, .726, 0, "#b8ab8c r0.95"))
    return prop(out, script="haunted/table/tea_table", merge=True)


def shelves(w, rows, d=.3, mat=PINE):
    """Pantry shelves against a wall. The origin is on the floor at the wall."""
    top = rows[-1] + .42
    out = [s(.035, top, d, x, 0, d / 2, mat) for x in (-w / 2, 0, w / 2)] + [s(w, .028, d, 0, y - .028, d / 2, mat) for y in rows] + [b(w + .06, .04, d + .04, 0, top, d / 2, mat, r=.008), hit(w, top, .12, 0, 0, .06)]
    out += [b(w, .025, .008, 0, y - .03, d + .002, "#c8bea0 r1") for y in rows] # Paper edging.
    out += [prism([[0, 0], [.03, .04], [-.03, .04]], .004, -w / 2 + .04 + i * .06, y - .068, d + .002, "#c8bea0 r1") for y in rows for i in range(int(w / .06))]
    return out


def seasoning_shelf():
    out = [s(1.0, .02, .13, 0, 0, .075, WOOD, r=.004), s(1.0, .02, .13, 0, .24, .075, WOOD, r=.004), b(1.0, .5, .012, 0, -.04, .008, WOOD)] + [b(.02, .5, .14, x, -.04, .075, WOOD, r=.004) for x in (-.5, .5)]
    out += [b(1.0, .02, .008, 0, y, .136, BRASS) for y in (.028, .268)]
    # Tins with paper labels below, stoppered jars above.
    for i, m in enumerate(("#8a2a22 r0.45", "#2a4a3a r0.45", "#b08a3a r0.4 m0.6", "#24384a r0.45", "#8a2a22 r0.45", "#4a3a2a r0.5", "#2a4a3a r0.45")):
        x = -.39 + i * .13
        out += [b(.078, .11 - .014 * (i % 2), .07, x, .01, .078, m, r=.006), b(.05, .04, .002, x, .03, .114, "#e8dcc0 r0.9"), b(.08, .012, .072, x, .12 - .014 * (i % 2), .078, "#8a8a84 r0.35 m1", r=.004)]
        out += [lathe([[0, 0], [.036, 0], [.038, .012], [.038, .09], [.022, .108], [.022, .118], [0, .118]], x + .02, .25, .075, ["#c8d4d0 r0.15 a0.55", "#d8c49a r0.3", "#c8d4d0 r0.15 a0.55"][i % 3], sides=12),
                cyl(.04, .016, x + .02, .368, .075, "#8a6a42 r0.8"), cyl(.064, .06 - .01 * (i % 3), x + .02, .252, .075, ["#8a3a1e r0.95", "#c8a040 r0.95", "#5a5a2a r0.95", "#3a2418 r0.95", "#b85a28 r0.95"][i % 5])]
    return prop(out, merge=True)


PROPS = {
    "haunted_table_kitchen_range": cooker(),
    "haunted_table_kitchen_worktable": worktable(),
    "haunted_table_kitchen_dresser": dresser(),
    "haunted_table_kitchen_sink": sink(),
    "haunted_table_kitchen_icebox": icebox(),
    "haunted_table_kitchen_pans": pan_rack(),
    "haunted_table_kitchen_chair": kitchen_chair(),
    "haunted_table_kitchen_tea": tea_table(),
    "haunted_table_kitchen_spices": seasoning_shelf(),
    "haunted_table_kitchen_bells": prop([b(1.5, .34, .025, 0, -.17, .013, WOOD, r=.006), b(1.56, .03, .05, 0, .17, .025, WOOD, r=.006), b(1.5, .02, .03, 0, -.19, .02, WOOD)], script="haunted/table/bells", merge=True),
    "haunted_table_kitchen_knives": prop([b(.72, .5, .02, 0, -.25, .01, WOOD, r=.006), b(.66, .44, .006, 0, -.22, .022, "#241812 r0.9")], script="haunted/table/knives"),
    "haunted_table_kitchen_trap": prop([b(.09, .012, .17, 0, 0, 0, "#9a7a50 r0.8")], script="haunted/table/trap"),
    "haunted_table_kitchen_rocker": prop([hit(.5, .5, .5, 0, 0, 0)], models=[model("Rockingchair_01", 0, -.1, 0)], script="haunted/table/rocker"),
    "haunted_table_kitchen_coal": prop([lathe([[0, 0], [.13, 0], [.12, .03], [.16, .12], [.17, .28], [.16, .28], [.15, .12], [0, .1]], 0, 0, 0, "#1a1a1c r0.4 m0.6", sides=18), tube(bent([[-.16, .26, 0], [-.12, .4, 0], [0, .46, 0], [.12, .4, 0], [.16, .26, 0]], 5), .007, BRASS)]
        + [b(.07, .06, .06, math.cos(k * 2.4) * .02 * k ** .6, .2 + .012 * (k % 4), math.sin(k * 2.4) * .024 * k ** .6, "#0d0d0e r0.35", r=.01, turn=[k * 40, k * 25, 0]) for k in range(12)] + [hit(.3, .3, .3, 0, 0, 0)], merge=True),
    "haunted_table_kitchen_settle": prop([b(1.2, .04, .4, 0, .43, .2, WOOD, r=.01), hit(1.2, .43, .4, 0, 0, .2), s(1.2, .7, .03, 0, .43, .02, WOOD)] + [q for x in (-.4, 0, .4) for q in panel(.38, .6, x, .5, .04)]
        + [b(.04, 1.13, .42, x, 0, .2, WOOD, r=.01) for x in (-.6, .6)] + [b(1.14, .4, .02, 0, .03, .38, WOOD)], merge=True, seats=[dict(at=[x, .47, .22], size=[.55, 1.1, .45]) for x in (-.3, .3)]),
    "haunted_table_kitchen_mat": prop([b(1.3, .012, .75, 0, 0, 0, "#3a2c2c r1", r=.005)] + [b(1.22 - i * .16, .0135 + i * .0015, .67 - i * .16, 0, 0, 0, c, r=.005) for i, c in enumerate(("#6a4436 r1", "#3c4436 r1", "#7a6a48 r1", "#4a2c34 r1"))], merge=True),
    "haunted_table_kitchen_crates": prop([hit(.8, .32, .42, 0, 0, 0), hit(.36, .5, .34, -.62, 0, .05)], models=[model("wooden_crate_01", 0, 0, 0, only=["wooden_crate_01"]), model("haunted_sack", -.62, 0, .05, 40, .68),
        *[model("food_potatoes", x, .19, z, yaw) for x, z, yaw in ((-.21, .01, 20), (.02, -.02, 140), (.23, .01, 260))]], merge=True),
    "haunted_table_kitchen_churn": prop([lathe([[0, 0], [.17, 0], [.175, .02], [.135, .62], [.14, .64], [.1, .67], [0, .67]], 0, 0, 0, "haunted_boards", sides=18), hit(.3, .7, .3, 0, 0, 0), cyl(.03, .5, 0, .66, 0, "#7a5c3c r0.8")]
        + [lathe([[r - .012, 0], [r, 0], [r, .025], [r - .012, .025]], 0, y, 0, IRON, sides=18) for r, y in ((.176, .08), (.158, .34), (.142, .57))], merge=True),
    "haunted_table_kitchen_high_shelf": prop([b(1.5, .025, .22, 0, 0, .11, PINE), *[prism([[0, 0], [.18, .18], [0, .18]], .03, x, -.18, .0, PINE, turn=[0, -90, 0]) for x in (-.6, .6)]]
        + [lathe([[0, 0], [r * .7, 0], [r, h * .3], [r * .9, h * .7], [r * .5, h * .85], [r * .6, h], [r * .5, h], [0, h * .8]], x, .025, .11, m, sides=16) for x, r, h, m in ((-.6, .08, .22, "#a8987a r0.35"), (-.4, .06, .15, COPPER), (-.2, .09, .26, "#4a3a34 r0.3"), (.05, .07, .17, "#a8987a r0.35"), (.25, .06, .2, COPPER), (.5, .1, .18, "#7a6a54 r0.4"))], merge=True),
    "haunted_table_kitchen_broom": prop([tube([[0, .3, .02], [0, 1.45, -.2]], .013, "#7a5c3c r0.8")] + [tube([[0, .32, .02], [math.cos(k * 2.4) * .03 * k ** .4, 0, .05 + math.sin(k * 2.4) * .02 * k ** .4]], .006, "#9a8450 r1", sides=4) for k in range(20)], merge=True),
    "haunted_table_kitchen_washing": prop([tube([[-1.6, .15, 0], [0, 0, 0], [1.6, .15, 0]], .004, "#8a7a58 r1", sides=4)], models=[model("haunted_washing")], merge=True),
    # The pantry.
    "haunted_table_kitchen_jars": prop(shelves(2.3, [.45, .88, 1.3, 1.7]) , script="haunted/table/jars", merge=True),
    "haunted_table_kitchen_sack": prop([hit(.4, .5, .4, 0, 0, 0)], models=[model("haunted_sack")], script="haunted/table/sack"),
    "haunted_table_kitchen_sacks": prop([hit(.8, .4, .5, .2, 0, .15)], models=[model("haunted_sack", yaw=70, scale=.72), model("haunted_sack", .42, 0, .08, 200, .62), model("haunted_sack", .16, 0, .4, -40, .56)], merge=True),
    "haunted_table_kitchen_saucer": prop([lathe([[0, 0], [.05, 0], [.085, .016], [.086, .02], [.05, .006], [0, .006]], 0, 0, 0, CHINA, sides=20), lathe([[.076, .0145], [.086, .0185], [.086, .021], [.076, .0175]], 0, 0, 0, BAND, sides=20)], script="haunted/table/saucer"),
    "haunted_table_kitchen_trapdoor": prop([b(1.1, .035, .07, 0, 0, z, PINE, r=.006) for z in (-.515, .515)] + [b(.07, .035, 1.1, x, 0, 0, PINE, r=.006) for x in (-.515, .515)], script="haunted/table/trapdoor"),
    "haunted_table_kitchen_north": prop([*shelves(2.4, [.5, .95, 1.4, 1.8], .34)], script="haunted/table/cook_shelf", merge=True),
    "haunted_table_kitchen_barrels": prop([hit(.7, .9, .7, 0, 0, 0)], models=[model("wine_barrel_01")], merge=None),
    "haunted_table_kitchen_hams": prop([tube([[-.9, 0, 0], [.9, 0, 0]], .012, IRON)], merge=True,
        models=[model("food_ham", -.6, .02, 0, 20, .85), model("food_ham", 0, .02, 0, 200), model("food_ham", .55, .02, 0, 100, .78), model("food_onion_braid", -.3, .01, 0, 0, .55)]),
}

PLACED = on(1,
    # Kitchen
    P("table_kitchen_range", "haunted_table_kitchen_range", 17, -4.92),
    P("table_kitchen_spices", "haunted_table_kitchen_spices", 18.95, -4.92, y=1.4),
    P("table_kitchen_knives", "haunted_table_kitchen_knives", 15.05, -4.92, y=1.6),
    P("table_kitchen_coal", "haunted_table_kitchen_coal", 18.75, -4.45),
    P("table_kitchen_rocker", "haunted_table_kitchen_rocker", 18.9, -3.3, -120),
    P("table_kitchen_mat", "haunted_table_kitchen_mat", 17, -3.35),
    P("table_kitchen_worktable", "haunted_table_kitchen_worktable", 16.4, -1.2),
    P("table_kitchen_pans", "haunted_table_kitchen_pans", 16.4, -1.2, y=2.15),
    P("table_kitchen_stool", "haunted_table_kitchen_chair", 14.75, -1.2, 90),
    P("table_kitchen_sink", "haunted_table_kitchen_sink", 19.82, 0, -90),
    P("table_kitchen_icebox", "haunted_table_kitchen_icebox", 19.55, 1.75, -90),
    P("table_kitchen_dresser", "haunted_table_kitchen_dresser", 17.6, 4.67, 180),
    P("table_kitchen_slate", "haunted_table_slate", 15.0, 4.91, 180, y=1.55),
    P("table_kitchen_settle", "haunted_table_kitchen_settle", 12.09, .75, 90),
    P("table_kitchen_tea", "haunted_table_kitchen_tea", 15.3, 2.2),
    P("table_kitchen_chair_1", "haunted_table_kitchen_chair", 15.3, 1.45), P("table_kitchen_chair_2", "haunted_table_kitchen_chair", 16.05, 2.35, -100), P("table_kitchen_chair_3", "haunted_table_kitchen_chair", 14.5, 2.4, 95),
    P("table_kitchen_bells", "haunted_table_kitchen_bells", 12.09, 0.75, 90, y=2.3),
    P("table_kitchen_hatch", "haunted_table_hatch", 12.09, -3.55, 90),
    P("table_kitchen_trap", "haunted_table_kitchen_trap", 19.55, 3.3, -60),
    P("table_kitchen_recipes", "document", 15.6, -1.05, 20, y=.87, text="haunted_table/recipes"),
    P("table_kitchen_rules", "document", 12.1, -.3, 90, y=1.5, text="haunted_table/rules", standing=True),
    P("table_kitchen_writing", "haunted_table_writing", 19.83, -2.0, -90, y=1.7, text="Stock pot:\nskim it daily,\ntop it up at night", height=.13),
    P("table_kitchen_bracket_1", "haunted_house_bracket", 14.4, -4.91, y=1.8), P("table_kitchen_bracket_2", "haunted_house_bracket", 19.83, 3.0, -90, y=1.8), P("table_kitchen_bracket_3", "haunted_house_bracket", 12.09, 2.0, 90, y=1.8), P("table_kitchen_bracket_4", "haunted_house_bracket", 16.2, 4.91, 180, y=1.9),
    P("table_kitchen_web_1", "haunted_table_web", 19.8, -4.88, 180, y=3.25), P("table_kitchen_web_2", "haunted_table_web", 12.1, 4.88, 90, y=3.25),
    P("table_kitchen_crates", "haunted_table_kitchen_crates", 19.35, 4.35, -160), P("table_kitchen_churn", "haunted_table_kitchen_churn", 12.6, 4.45),
    P("table_kitchen_high_shelf", "haunted_table_kitchen_high_shelf", 19.83, -1.95, -90, y=2.15), P("table_kitchen_broom", "haunted_table_kitchen_broom", 12.62, -4.6),
    P("table_kitchen_mat_2", "haunted_table_kitchen_mat", 18.75, 0, 90), P("table_kitchen_washing", "haunted_table_kitchen_washing", 13.9, .3, 90, y=2.75),
    # Pantry
    P("table_kitchen_jars_1", "haunted_table_kitchen_jars", 8.09, -2.95, 90, row="odd", glows=True),
    P("table_kitchen_jars_2", "haunted_table_kitchen_jars", 8.09, -.35, 90, row="plain"),
    P("table_kitchen_north", "haunted_table_kitchen_north", 10.35, -4.92),
    P("table_kitchen_sack", "haunted_table_kitchen_sack", 8.6, -4.55), P("table_kitchen_sacks", "haunted_table_kitchen_sacks", 11.2, .75, 200),
    P("table_kitchen_saucer", "haunted_table_kitchen_saucer", 11.55, -.75),
    P("table_kitchen_trapdoor", "haunted_table_kitchen_trapdoor", 10.4, -3.1),
    P("table_kitchen_hams", "haunted_table_kitchen_hams", 10.0, .3, y=2.7),
    P("table_kitchen_barrel", "haunted_table_kitchen_barrels", 9.0, .85),
    P("table_kitchen_cat_note", "document", 11.91, -.55, -90, y=1.45, text="haunted_table/cat", standing=True),
    P("table_kitchen_bracket_5", "haunted_house_bracket", 11.91, -2.7, -90, y=1.75, shines=True, energy=.6),
    P("table_kitchen_web_3", "haunted_table_web", 8.1, -4.88, y=2.65),
)
LIGHTS = on(1,
    Lt("table_kitchen_light_range", 17, -3.9, .8, e=.55, r=5, c="#ff8c44", panel=False),
    Lt("table_kitchen_light_table", 16, .4, 2.3, e=.55, r=7, c=FIRELIGHT, panel=False),
    Lt("table_kitchen_light_south", 15.6, 4.0, 2.0, e=.45, r=5, c=FIRELIGHT, panel=False),
    Lt("table_kitchen_light_west", 12.8, .8, 2.0, e=.3, r=4.5, c=FIRELIGHT, panel=False),
    Lt("table_kitchen_light_pantry", 11.3, -2.6, 1.9, e=.4, r=4.5, c=FIRELIGHT, panel=False),
    Lt("table_kitchen_light_jars", 8.8, -2.9, 1.3, e=.25, r=3, c="#ff9030", panel=False),
)
VIEWS = [
    {"name": "haunted_kitchen", "level": 66, "at": [13.0, 1.67, 4.0], "yaw": -40, "pitch": -8},
    {"name": "haunted_pantry", "level": 66, "at": [11.4, 1.6, .2], "yaw": 40, "pitch": -8},
]
