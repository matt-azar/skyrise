"""The conservatory: dead things that are not entirely dead."""
import math

from floor_kit import *
from haunted.table import BRASS, FIRELIGHT, IRON, WOOD, leg

STONE, SOIL, WICKER = "haunted_concrete", "greenhouse_soil", "#8a7048 r0.85"
LEAD = "#0e1113 r0.5 m0.6"


def roof():
    """Iron ribs under panes that hold the last of the light. The origin is the room's middle, on the ground."""
    out, w, d, top = [], 7.8, 9.8, 3.66
    out.append(b(w, .008, d, 0, top - .01, 0, "#7f9cc4 r0.12 g0.22"))
    for i in range(9): # Ribs across, with arched brackets to the walls.
        z = -d / 2 + i * d / 8
        thick = .07 if i % 2 == 0 else .035
        out.append(b(w, .16 if i % 2 == 0 else .06, thick, 0, top - (.16 if i % 2 == 0 else .06), z, IRON))
        if i % 2 == 0:
            for side in (-1, 1):
                out.append(tube([[side * (w / 2 - .02), 2.55, z], [side * (w / 2 - .08), 2.95, z], [side * (w / 2 - .3), 3.25, z], [side * (w / 2 - .7), 3.44, z], [side * (w / 2 - 1.2), 3.5, z]], .022, IRON))
                out.append(tube([[side * (w / 2 - .02), 3.2, z], [side * (w / 2 - .14), 3.18, z], [side * (w / 2 - .2), 3.27, z], [side * (w / 2 - .13), 3.33, z], [side * (w / 2 - .08), 3.28, z]], .012, IRON, sides=6))
                out.append(lathe([[0, 0], [.03, 0], [.05, .06], [.03, .1], [0, .1]], side * (w / 2 - .04), 2.45, z, IRON, sides=10))
    for i in range(1, 12): # Glazing bars, and a heavy ridge.
        x = -w / 2 + i * w / 12
        out.append(b(.018 if i != 6 else .1, .03 if i != 6 else .2, d, x, top - (.03 if i != 6 else .2), 0, IRON))
    for k in range(5): # Drops along the ridge.
        out.append(lathe([[0, 0], [.012, .02], [.04, .08], [.02, .14], [.03, .17], [0, .17]], 0, top - .36, -d / 2 + (k + .5) * d / 5, IRON, sides=10))
    for i in range(16): # Leaves lying on the glass, dark against it.
        out.append(b(.14 + .05 * (i % 3), .004, .07, math.sin(i * 7.3) * 3.5, top - .016, math.cos(i * 4.1) * 4.5, "#1c2218 r1", turn=[0, i * 47, 0], shape="sphere", sides=6))
    return prop(out, merge=True)


def frames():
    """Iron tracery in the tall windows. Origin on the ground at the middle of one, on the wall's inner face."""
    w, low, high, out = 1.9, .45, 3.35, []
    out += [b(.05, high - low, .05, x, low, .02, IRON) for x in (-w / 2, w / 2)] + [b(w + .1, .06, .1, 0, low - .05, .04, IRON), b(w + .1, .07, .06, 0, high, .03, IRON)]
    out += [b(.025, 1.95, .03, x, low, .01, IRON) for x in (-w / 6, w / 6)] + [b(w, .03, .03, 0, y, .01, IRON) for y in (1.4, 2.4)]
    for k in (-1, 0, 1): # Pointed arches over three lights.
        x = k * w / 3
        out.append(tube([[x - w / 6, 2.4, .01], [x - w / 7, 2.75, .01], [x, 3.05, .01], [x + w / 7, 2.75, .01], [x + w / 6, 2.4, .01]], .014, IRON, sides=6))
    for k in (-.5, .5):
        x, y = k * w / 3, 3.05
        out.append(tube([[x + math.cos(a) * .17, y + math.sin(a) * .17, .01] for a in (i * math.tau / 14 for i in range(15))], .012, IRON, sides=6))
    return prop(out, merge=True)


def fountain():
    out = [lathe([[0, 0], [1.05, 0], [1.08, .06], [1.0, .1], [.98, .36], [1.06, .4], [1.08, .46], [1.0, .48], [.9, .46], [.88, .16], [0, .14]], 0, 0, 0, STONE, sides=40)]
    out += [hit(1.5, .48, 2.0, 0, 0, 0), hit(2.0, .48, 1.5, 0, 0, 0), hit(.5, 1.5, .5, 0, 0, 0)]
    out.append(lathe([[0, 0], [.24, 0], [.26, .08], [.14, .14], [.11, .3], [.16, .42], [.12, .5], [.12, .56], [0, .56]], 0, .14, 0, STONE, sides=20))
    out.append(lathe([[0, 0], [.14, 0], [.3, .05], [.52, .14], [.55, .19], [.5, .19], [.28, .1], [0, .08]], 0, .68, 0, STONE, sides=32))
    out.append(lathe([[0, 0], [.11, 0], [.07, .08], [.06, .2], [.1, .3], [.07, .36], [0, .36]], 0, .77, 0, STONE, sides=18))
    out.append(lathe([[0, 0], [.08, 0], [.17, .04], [.28, .1], [.29, .14], [.26, .14], [.14, .08], [0, .06]], 0, 1.12, 0, STONE, sides=26))
    # A stone lily on top.
    out.append(lathe([[0, 0], [.05, 0], [.03, .06], [.035, .14], [0, .16]], 0, 1.18, 0, STONE, sides=12))
    for i in range(6):
        a = i * math.tau / 6
        c, d = math.cos(a), math.sin(a)
        out.append(tube([[c * .015, 1.3, d * .015], [c * .05, 1.4, d * .05], [c * .11, 1.46, d * .11], [c * .15, 1.43, d * .15]], .014, STONE, sides=6))
    for i in range(18): # Leaves in the dry basin.
        a, r = i * 2.4, .35 + .5 * ((i * 7) % 10) / 10
        out.append(b(.11, .006, .06, math.cos(a) * r, .165, math.sin(a) * r, ("#4a3a22 r1", "#3a2a1a r1", "#50462a r1")[i % 3], turn=[8, i * 50, 10], shape="sphere", sides=6))
    out += [cyl(.05, .1, .0, .48, 1.03, BRASS), tube([[-.06, .59, 1.03], [.06, .59, 1.03]], .008, BRASS), tube([[0, .59, .97], [0, .59, 1.09]], .008, BRASS)]
    return prop(out, script="haunted/table/fountain", merge=True)


def bed(length):
    """A long raised bed of soil, against a wall. Dead canes stand at the back."""
    out = [s(length, .42, .07, 0, 0, .62, "haunted_brick"), s(length, .06, .12, 0, .42, .62, STONE, r=.012), b(length - .1, .36, .6, 0, 0, .3, SOIL)] + [s(.07, .42, .62, x, 0, .31, "haunted_brick") for x in (-length / 2 + .035, length / 2 - .035)] + [s(.12, .06, .68, x, .42, .32, STONE, r=.012) for x in (-length / 2 + .035, length / 2 - .035)]
    return out


def weave(prof, n=26, dark="#8a6a3c r0.8"):
    """Stakes up a turned wicker foot, with strands woven round them. `prof` is (radius, height) pairs."""
    out = [tube([[(r + .003) * math.cos(math.tau * i / n), y, (r + .003) * math.sin(math.tau * i / n)] for r, y in prof], .006, WICKER, sides=4) for i in range(n)]
    for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
        for k in (.25, .75):
            r, y = r0 + (r1 - r0) * k, y0 + (y1 - y0) * k
            out.append(tube([[(r + (.008 if i % 2 else 0)) * math.cos(math.tau * i / n), y, (r + (.008 if i % 2 else 0)) * math.sin(math.tau * i / n)] for i in range(n + 1)], .0045, dark, sides=4))
    return out


def wicker_chair():
    out = [hit(.56, .42, .52, 0, 0, 0), hit(.6, .5, .1, 0, .42, -.27), b(.5, .06, .48, 0, .4, .01, "haunted_velvet_green", r=.026)]
    out.append(lathe([[0, 0], [.27, 0], [.24, .2], [.29, .36], [.3, .39], [.27, .4], [0, .4]], 0, 0, 0, WICKER, sides=22))
    rim = [[.3 * math.cos(a) * (1 + .12 * max(0, -math.sin(a))), .62 + .36 * max(0, -math.sin(a)) ** .8, .3 * math.sin(a) * (1 + .15 * max(0, -math.sin(a)))] for a in (math.radians(20 - i * 11) for i in range(21))]
    out.append(tube(rim, .02, WICKER))
    out += weave([(.27, .01), (.24, .2), (.29, .36)])
    for i in range(0, 21): # Stakes, and three rounds woven through them.
        a = math.radians(20 - i * 11)
        out.append(tube([[.27 * math.cos(a), .38, .27 * math.sin(a)], rim[i]], .006, WICKER, sides=4))
    for k in (.2, .4, .6, .8):
        out.append(tube([[.27 * math.cos(a) * (1 - k) + rim[i][0] * k + math.cos(a) * (.007 if i % 2 else -.007), .38 * (1 - k) + rim[i][1] * k, .27 * math.sin(a) * (1 - k) + rim[i][2] * k] for i, a in enumerate(math.radians(20 - j * 11) for j in range(21))], .007, WICKER, sides=4))
    return prop(out, merge=True, seats=[dict(at=[0, .46, .02], size=[.6, 1.0, .58])])


def wicker_table():
    out = [lathe([[0, 0], [.22, 0], [.17, .28], [.2, .46], [.33, .5], [.33, .52], [0, .52]], 0, 0, 0, WICKER, sides=24), lathe([[0, 0], [.33, 0], [.335, .012], [0, .012]], 0, .52, 0, "#a8c0b8 r0.1 a0.35", sides=28), hit(.45, .53, .45, 0, 0, 0)] + weave([(.22, .01), (.17, .28), (.2, .46), (.33, .5)])
    return prop(out, script="haunted/table/garden_lamp", merge=True)


def bench():
    out = [s(1.9, .05, .55, 0, .82, .28, "haunted_boards", r=.006), b(1.9, .5, .02, 0, .87, .015, "haunted_boards"), b(1.9, .03, .16, 0, 1.36, .09, "haunted_boards", r=.004), b(1.8, .03, .45, 0, .22, .28, "haunted_boards"), hit(1.8, .82, .4, 0, 0, .25)]
    for x in (-.88, .88):
        for z in (.05, .5):
            out.append(b(.07, .82, .07, x, 0, z, "haunted_boards"))
    clay = "#6e4838 r0.95"
    pot = lambda x, y, z, k=1.0, turn=None: lathe([[0, 0], [.05 * k, 0], [.075 * k, .12 * k], [.085 * k, .12 * k], [.086 * k, .15 * k], [.074 * k, .15 * k], [.06 * k, .03 * k], [0, .03 * k]], x, y, z, clay, sides=16, turn=turn)
    out += [pot(-.75, 1.39, .09, .75), pot(-.58, 1.39, .09, .75), pot(.7, 1.39, .09, .8), pot(-.7, .25, .25, 1.4), pot(-.4, .25, .3, 1.2), pot(-.7, .45, .25, 1.4), pot(.5, .28, .3, 1.3, [0, 0, 84]), pot(.72, .87, .15, 1.1)]
    out += [b(.3, .012, .2, -.1, .87, .3, SOIL), sph(.2, .07, .16, -.12, .865, .32, SOIL, sides=12), pot(.12, .87, .22, .9)]
    out += [tube([[-.8 + i * .1, 1.22, .03], [-.8 + i * .1, 1.2, .06]], .005, IRON, sides=4) for i in range(5)]
    out += [tube([[-.6, 1.2, .05], [-.6, 1.02, .05]], .012, "#7a5430 r0.7"), b(.07, .16, .006, -.6, .88, .05, IRON, r=.002), tube([[-.8, 1.2, .05], [-.8, 1.05, .05], [-.83, .96, .05]], .008, IRON), tube([[-.8, 1.05, .05], [-.77, .96, .05]], .008, IRON)]
    return prop(out, models=[model("trowel_01", -.35, .92, .36, 60)], script="haunted/table/bench", merge=True)


def cage_stand():
    out = [lathe([[0, 0], [.2, 0], [.21, .02], [.06, .05], [.02, .1], [.016, .7], [.03, .74], [.016, .78], [.014, 1.0], [0, 1.0]], 0, 0, 0, IRON, sides=18), hit(.3, 1.6, .3, 0, 0, 0)]
    out.append(lathe([[0, 0], [.19, 0], [.2, .015], [.2, .05], [.19, .06], [0, .06]], 0, .98, 0, BRASS, sides=24))
    for i in range(18):
        a = i * math.tau / 18
        if i in (4, 5): # The little door is here, toward +z.
            continue
        c, d = math.cos(a), math.sin(a)
        out.append(tube([[c * .185, 1.03, d * .185], [c * .185, 1.36, d * .185], [c * .15, 1.5, d * .15], [c * .07, 1.58, d * .07], [0, 1.6, 0]], .0028, BRASS, sides=4))
    for y in (1.18, 1.36):
        out.append(tube([[math.cos(a) * .186, y, math.sin(a) * .186] for a in (math.radians(112 + i * 13.4) for i in range(25))], .0035, BRASS, sides=4))
    out += [lathe([[0, 0], [.02, 0], [.03, .03], [.01, .06], [0, .07]], 0, 1.59, 0, BRASS, sides=10), tube([[-.12, 1.2, 0], [.12, 1.2, 0]], .006, WOOD)]
    return prop(out, script="haunted/table/birdcage", merge=True)


def barrel():
    return prop([hit(.6, .9, .6, 0, 0, 0), cyl(.5, .005, 0, .93, 0, "#1a2426 r0.04 m0.2"), tube([[0, 2.6, -.28], [0, 1.4, -.28], [0, 1.2, -.12]], .035, IRON)], models=[model("wine_barrel_01")], script="haunted/table/water_barrel")


def pot_plant(big=1.0):
    clay = "#6e4838 r0.95"
    return prop([lathe([[0, 0], [.13 * big, 0], [.19 * big, .3 * big], [.21 * big, .3 * big], [.215 * big, .36 * big], [.185 * big, .36 * big], [.17 * big, .3 * big], [0, .3 * big]], 0, 0, 0, clay, sides=22), cyl(.35 * big, .02, 0, .29 * big, 0, SOIL), hit(.34 * big, .36 * big, .34 * big, 0, 0, 0)], script="haunted/table/plant")


def tangle():
    """Bare vines up a corner and along the wall. The origin is on the ground in the corner, running along +x and +z."""
    out = []
    for k in range(7):
        x, z, pts = .05 + .03 * k, .04, []
        for i in range(9):
            t = i / 8
            pts.append([x + t * (.25 + .28 * k) + .08 * math.sin(i * 1.7 + k), .05 + 3.3 * t ** (.8 + .05 * k), z + .05 * abs(math.sin(i * 2.1 + k))])
        out.append(tube(pts, .016 - .0015 * k, "#30241a r1", sides=5))
        for i in range(2, 9):
            p = pts[i]
            out.append(b(.12, .004, .08, p[0] + .05, p[1], p[2] + .05, ("#2c3a22 r0.9", "#46351d r1")[(i + k) % 3 == 0], turn=[60, 40 * i, 20 * k], shape="sphere", sides=6))
    return prop(out, merge=True)


STATUE = dict(models=[model("gothic_statue", 0, .3, .41)], script="haunted/table/statue")
PROPS = {
    "haunted_table_garden_roof": roof(),
    "haunted_table_garden_window": frames(),
    "haunted_table_garden_fountain": fountain(),
    "haunted_table_garden_roses": prop(bed(3.4), script="haunted/table/roses", merge=True),
    "haunted_table_garden_bed": prop(bed(2.3), script="haunted/table/bed", merge=True),
    "haunted_table_garden_chair": wicker_chair(),
    "haunted_table_garden_table": wicker_table(),
    "haunted_table_garden_bench": bench(),
    "haunted_table_garden_birdcage": cage_stand(),
    "haunted_table_garden_barrel": barrel(),
    "haunted_table_garden_plant": pot_plant(),
    "haunted_table_garden_plant_big": pot_plant(1.35),
    "haunted_table_garden_flytrap": prop([lathe([[0, 0], [.24, 0], [.3, .3], [.34, .42], [.37, .44], [.37, .5], [.32, .5], [.3, .42], [0, .4]], 0, 0, 0, "#23382e r0.3", sides=26), cyl(.6, .02, 0, .41, 0, SOIL), hit(.6, .5, .6, 0, 0, 0)], script="haunted/table/flytrap"),
    "haunted_table_garden_statue": prop([s(1.0, .06, .9, 0, 0, 0, STONE, r=.01), s(.92, .2, .82, 0, .06, 0, STONE), b(1.0, .05, .9, 0, .25, 0, STONE, r=.012), hit(.8, 1.4, .7, 0, .3, 0)], **STATUE),
    "haunted_table_garden_ivy": prop(script="haunted/table/ivy"),
    "haunted_table_garden_figure": prop(script="haunted/table/figure"),
    "haunted_table_garden_vines": tangle(),
    "haunted_table_garden_leaves": prop([b(.09 + .03 * (i % 3), .004, .05, math.cos(i * 2.4) * (.12 * i ** .75), .001 + .001 * (i % 4), math.sin(i * 2.4) * (.12 * i ** .75), ("#4a3a22 r1", "#3a2a1a r1", "#4c4a2a r1", "#5a3a20 r1")[i % 4], turn=[4 * (i % 3), i * 53, 5], shape="sphere", sides=6) for i in range(26)], merge=True),
}

PROPS["haunted_table_garden_basket"] = prop([tube([[math.cos(a) * .2, 0, math.sin(a) * .2], [0, .95, 0]], .003, IRON, sides=4) for a in (0, 2.1, 4.2)] + [lathe([[0, -.0], [.12, .02], [.2, .13], [.21, .15], [.18, .14], [0, .12]], 0, -.15, 0, "#3a3020 r1", sides=16)]
    + [tube([[math.cos(a) * .1, 0, math.sin(a) * .1], [math.cos(a) * .24, .07, math.sin(a) * .24], [math.cos(a) * .32, -.2 - .1 * (i % 3), math.sin(a) * .32], [math.cos(a) * .3, -.5 - .16 * (i % 4), math.sin(a) * .3]], .004, "#2c3a20 r0.9", sides=4) for i, a in enumerate(k * 2.4 for k in range(12))]
    + [b(.075, .004, .05, math.cos(a) * (.31 + .02 * (j % 2)), -.12 - .11 * j, math.sin(a) * (.31 + .02 * (j % 2)), ("#38502a r0.8", "#4a5c30 r0.8", "#5a4a26 r0.9")[(i + j) % 3], turn=[50, i * 60 + j * 40, 20], shape="sphere", sides=6) for i, a in enumerate(k * 2.4 for k in range(12)) for j in range(3 + i % 4)], merge=True)

PLACED = on(1,
    P("table_garden_basket_1", "haunted_table_garden_basket", 14.0, 9.9, y=2.55), P("table_garden_basket_2", "haunted_table_garden_basket", 18.2, 12.4, 70, y=2.5), P("table_garden_basket_3", "haunted_table_garden_basket", 17.4, 8.6, 200, y=2.62),
    P("table_garden_roof", "haunted_table_garden_roof", 16, 10),
    *[P(f"table_garden_window_e{i}", "haunted_table_garden_window", 19.84, z, -90) for i, z in enumerate((6.7, 9.1, 11.5, 13.7))],
    *[P(f"table_garden_window_s{i}", "haunted_table_garden_window", x, 14.84, 180) for i, x in enumerate((13.6, 16, 18.4))],
    P("table_garden_fountain", "haunted_table_garden_fountain", 16.3, 10.2),
    P("table_garden_roses", "haunted_table_garden_roses", 19.84, 10.4, -90),
    P("table_garden_bed", "haunted_table_garden_bed", 12.09, 13.6, 90),
    P("table_garden_flytrap", "haunted_table_garden_flytrap", 19.2, 13.6, -120),
    P("table_garden_chair_1", "haunted_table_garden_chair", 15.4, 13.7, 160), P("table_garden_chair_2", "haunted_table_garden_chair", 17.2, 13.7, 200),
    P("table_garden_table", "haunted_table_garden_table", 16.3, 14.1),
    P("table_garden_bench", "haunted_table_garden_bench", 16.8, 5.09),
    P("table_garden_barrel", "haunted_table_garden_barrel", 18.5, 5.5),
    P("table_garden_birdcage", "haunted_table_garden_birdcage", 14.0, 13.6, 140),
    P("table_garden_statue_1", "haunted_table_garden_statue", 14.75, 7.3, 20), P("table_garden_statue_2", "haunted_table_garden_statue", 18.1, 7.6, -40),
    P("table_garden_plant_1", "haunted_table_garden_plant", 12.45, 8.3, looks="fern"), P("table_garden_plant_2", "haunted_table_garden_plant_big", 19.35, 6.6, looks="tree"),
    P("table_garden_plant_3", "haunted_table_garden_plant", 14.6, 11.75, looks="calathea"), P("table_garden_plant_4", "haunted_table_garden_plant", 18.0, 11.9, looks="lily"),
    P("table_garden_plant_5", "haunted_table_garden_plant_big", 12.5, 7.35, looks="shrub"),
    P("table_garden_ivy", "haunted_table_garden_ivy", 12.09, 8.68, 90, y=2.4),
    P("table_garden_vines_1", "haunted_table_garden_vines", 14.6, 5.09), P("table_garden_vines_2", "haunted_table_garden_vines", 12.09, 14.8, 90), P("table_garden_vines_3", "haunted_table_garden_vines", 18.2, 5.09),
    P("table_garden_figure", "haunted_table_garden_figure", 18.7, 9.0, -70),
    P("table_garden_leaves_1", "haunted_table_garden_leaves", 14.3, 9.2), P("table_garden_leaves_2", "haunted_table_garden_leaves", 17.6, 12.9, 80), P("table_garden_leaves_3", "haunted_table_garden_leaves", 17.0, 7.3, 200),
    P("table_garden_note", "document", 16.2, 5.4, 15, y=.87, text="haunted_table/garden"),
    P("table_garden_bracket_1", "haunted_house_bracket", 14.35, 5.09, y=1.8), P("table_garden_bracket_2", "haunted_house_bracket", 12.09, 12.25, 90, y=1.8),
)
LIGHTS = on(1,
    Lt("table_garden_light_sky", 16, 10, 3.3, size=(5, 7), e=.35, r=7, c="#86a4d8", panel=False),
    Lt("table_garden_light_lamp", 16.3, 14.0, 1.1, e=.5, r=5, c=FIRELIGHT, panel=False),
    Lt("table_garden_light_north", 14.6, 5.6, 1.9, e=.35, r=4.5, c=FIRELIGHT, panel=False),
    Lt("table_garden_light_west", 12.7, 12.2, 1.9, e=.3, r=4, c=FIRELIGHT, panel=False),
)
VIEWS = [
    {"name": "haunted_conservatory", "level": 66, "at": [12.8, 1.67, 5.8], "yaw": -142, "pitch": -4},
    {"name": "haunted_conservatory_roses", "level": 66, "at": [17.6, 1.67, 12.6], "yaw": -55, "pitch": -12},
]
