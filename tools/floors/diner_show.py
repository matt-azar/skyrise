#!/usr/bin/env python3
"""The movies of the drive-in: the screen, the booth with its two projectors, and the
speaker posts on the lot. Run through diner.py. See there.

The films come from tools/diner/films.py and the sounds from tools/audio/diner_show.py.
Scripts are in game/props/diner/show_*.gd. DinerShow, on the screen, runs the evening.
"""
import math

from diner_kit import *

SCRIPT = "diner/show"
MACHINE, DARK, BLACK, GALV = "#3d5552 r0.42 m0.35", "#23272b r0.5 m0.4", "#121417 r0.85", "#8f979a r0.5 m0.6"
PANEL, WOOD, CARD = "#e6e3d8 r0.8", "#8a5a34 r0.6", "#f1e7d0 r0.8"
SCREEN = (-11.3, -14.2)
kinds = {}


def add(kind, boxes, script=None, **more):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    boxes = sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))
    kinds["diner_show_" + kind] = prop(boxes, script=SCRIPT + script if script is not None else None, merge=True, **more)


def bar(a, c, w, mat):
    """A square bar from one point to another."""
    v = [c[i] - a[i] for i in range(3)]
    long, flat = math.dist(a, c), math.hypot(v[0], v[2])
    return b(w, long, w, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2 - long / 2, (a[2] + c[2]) / 2, mat, turn=[math.degrees(math.atan2(flat, v[1])), math.degrees(math.atan2(v[0], v[2])), 0])


def lying(r, long, x, y, z, mat, axis="z"):
    """A cylinder on its side, by its middle."""
    return cyl(2 * r, long, x, y - long / 2, z, mat, turn=[90, 0, 0] if axis == "z" else [0, 0, 90])


def screen():
    q = [b(8.5, 6.4, .05, 0, 1.15, -.02, BLACK), s(8.9, 7.45, .6, 0, 0, -.36, "none")]
    for x in (-4.21, 4.21): q.append(b(.12, 6.5, .1, x, 1.12, .02, CREAM, r=.02))
    q += [b(8.54, .1, .1, 0, 1.08, .02, CREAM, r=.02), b(8.54, .1, .1, 0, 7.44, .02, CREAM, r=.02), b(10.6, .06, .56, 0, 7.53, -.26, STEEL)]
    # The skirt under the picture, in turquoise boards with a stripe
    q += [b(8.5, 1.0, .05, 0, .08, .0, TURQUOISE), b(8.52, .055, .07, 0, .92, .01, CHERRY), b(8.52, .03, .07, 0, .85, .01, CREAM), b(8.52, .1, .08, 0, 0, .01, DARK)]
    for i in range(18): q.append(b(.035, .74, .02, -4.13 + i * .486, .1, .032, "#36a097 r0.4"))
    # Footlights in a trough
    q += [b(8.5, .2, .035, 0, .16, .77, GALV, r=.01), b(8.5, .03, .34, 0, .16, .62, GALV), b(8.5, .035, .05, 0, .355, .775, CHERRY, r=.012), s(8.5, .4, .36, 0, 0, .62, "none")]
    for i in range(12): q.append(lathe([[.03, 0], [.105, .05], [.115, .1]], -3.85 + i * .7, .21, .59, STEEL, 12))
    for x in (-4, -2, 0, 2, 4): q.append(b(.09, .17, .24, x, 0, .62, DARK))
    for side in (-1, 1):
        # Wings, folded forward like a stage's
        q += [b(1.0, 7.1, .05, side * 4.74, .1, .16, CREAM, turn=[0, -side * 24, 0]), hit(1.0, 7.1, .3, side * 4.74, 0, .16)]
        for i in range(4):
            q.append(b(.05, 7.0, .03, side * (4.42 + i * .2), .14, .055 + i * .089, TURQUOISE, turn=[0, -side * 24, 0]))
        q.append(b(.07, 7.2, .07, side * 5.2, 0, .37, STEEL, r=.02))
        for i, y in enumerate((5.9, 4.6, 3.3)): # A comet for each act
            q += [sph(.26 - i * .04, .26 - i * .04, .05, side * 4.78, y, .24, CHERRY if i % 2 == 0 else BUTTER)]
        # The steel behind, and its braces
        for x in (4.5, 5.05):
            q += [b(.09, 7.4, .09, side * x, 0, -.62, GALV), b(.09, 7.4, .09, side * x, 0, -.14, GALV)]
            for i in range(6):
                y = .15 + i * 1.2
                q += [bar((side * x, y, -.6), (side * x, y + 1.15, -.16), .045, GALV), b(.05, .05, .5, side * x, y, -.38, GALV)]
        for i in range(6): q.append(bar((side * 4.5, .15 + i * 1.2, -.62), (side * 5.05, 1.3 + i * 1.2, -.62), .04, GALV))
        q.append(hit(.75, 7.4, .6, side * 4.8, 0, -.38))
    return q


add("screen", screen(), "")


def projector():
    """A carbon arc machine on its pedestal. The numbers are those of show_projector.gd."""
    q = [s(.5, .06, 1.15, 0, 0, -.06, DARK, r=.02), lathe([[.2, 0], [.19, .05], [.13, .14], [.115, .5], [.12, .95], [.17, 1.1], [.18, 1.16]], 0, .06, -.32, MACHINE, 24), hit(.28, 2.7, 1.1, 0, 0, -.06),
         b(.26, .09, 1.05, 0, 1.4, -.06, MACHINE, r=.03), bar((0, .1, .38), (0, 1.42, .3), .07, MACHINE), b(.16, .22, .2, 0, 1.2, -.32, MACHINE, r=.02)]
    # Lamp house, with its louvers and its chimney
    q += [b(.46, .62, .64, 0, 1.56, -.36, MACHINE, r=.07), b(.468, .03, .56, 0, 1.6, -.36, "chrome"), b(.468, .018, .56, 0, 2.02, -.36, "chrome"), cyl(.17, .92, 0, 2.18, -.36, GALV), cyl(.24, .05, 0, 2.17, -.36, DARK), cyl(.24, .03, 0, 3.06, -.36, DARK)]
    for i in range(5): q.append(b(.47, .012, .16, 0, 1.69 + i * .03, -.54, DARK))
    q += [lying(.055, .012, .232, 2.09, -.32, CREAM, "x"), lying(.062, .008, .231, 2.09, -.32, "chrome", "x"), lying(.075, .16, 0, 1.92, -.02, DARK), lying(.1, .03, 0, 1.92, -.05, "chrome")]
    # Head, sound head and lens
    q += [b(.25, .5, .3, 0, 1.76, .16, MACHINE, r=.03), b(.252, .47, .22, 0, 1.775, .15, "#d9d4c4 r0.4"), b(.24, .26, .28, 0, 1.49, .2, MACHINE, r=.03), b(.254, .1, .1, 0, 1.6, .16, "chrome", r=.01),
          lying(.062, .16, 0, 1.95, .38, DARK), lying(.052, .2, 0, 1.95, .5, "chrome"), lying(.058, .02, 0, 1.95, .6, "brass"), lying(.066, .035, 0, 1.95, .47, "brass"), lying(.04, .012, 0, 1.95, .608, "#0e1c2c r0.05 m0.2")]
    # Magazines: a back and a rim, open on the operator's side
    for y, z in ((2.45, .14), (1.2, .2)):
        q += [lathe([[.205, 0], [.21, .11], [.2, .11], [.2, .006], [0, .006]], .025, y, z, MACHINE, 32, turn=[0, 0, -90]), b(.05, .1, .08, 0, y - .28 if y > 2 else y + .2, z, DARK)]
    q += [b(.12, .2, .16, -.17, 1.5, .28, DARK, r=.03), lying(.07, .14, -.17, 1.62, .42, DARK), bar((.0, 2.2, -.02), (.0, 2.62, .1), .035, DARK)]
    q += [b(.02, .05, .16, .2, .06, .34, "chrome", r=.008)]
    return q


# The lathe on its side turns around the middle of its height, so these magazines are placed by hand.
def magazines():
    q = []
    for y, z in ((2.45, .14), (1.2, .2)):
        ring_ = [[0, y + .2 * math.cos(a), z + .2 * math.sin(a)] for a in [math.tau * i / 28 for i in range(29)]]
        q += [lying(.205, .012, .045, y, z, MACHINE, "x")]
        for x in (.055, .075, .095, .115): q.append(tube([[p[0] + x, p[1], p[2]] for p in ring_], .011, MACHINE, sides=6))
        q.append(tube([[p[0] + .126, p[1], p[2]] for p in ring_], .008, "chrome", sides=6))
        q.append(b(.07, .1, .09, .06, y - .27 if y > 2 else y + .19, z, DARK))
    return q


add("projector", [p for p in projector() if not (p.get("shape") == "lathe" and p["size"][0] == .42)] + magazines(), "_projector", lods=True)

q = [b(.92, 1.0, .02, 0, 0, 0, CARD, r=.006), b(.8, .006, .004, 0, .85, .02, CHERRY)]
for x in (-.465, .465): q.append(b(.03, 1.03, .035, x, -.015, .004, STEEL, r=.01))
for y in (-.03, .99): q.append(b(.96, .03, .035, 0, y, .004, STEEL, r=.01))
q += [b(.8, .001, .003, 0, .774 - i * .052, .02, "#c9bfa6 r0.9") for i in range(13)]
q += [b(.17, .14, .02, 0, .015, .02, DARK, r=.008), b(.02, .06, .012, -.02, .06, .034, "chrome"), b(.02, .06, .012, .02, .06, .034, "chrome")]
add("board", q, "_board")

# A wire rack for a dozen cans
q = [hit(1.4, 2.05, .22, 0, 0, 0)]
for x in (-.7, .7): q += [b(.03, 2.05, .03, x, 0, -.08, CHERRY, r=.008), b(.03, .8, .03, x, 0, .1, CHERRY, r=.008), bar((x, .8, .1), (x, 2.03, -.08), .03, CHERRY)]
for row in range(3):
    y = .9 + row * .36
    q += [b(1.4, .02, .2, 0, y, 0.02, STEEL), b(1.4, .035, .012, 0, y + .015, .12, CHERRY, r=.004), b(1.4, .014, .014, 0, y + .22, -.06, STEEL)]
    q += [b(.012, .1, .16, -.5025 + i * .335 - .1675, y + .01, .02, STEEL) for i in range(5)]
q += [b(1.46, .03, .26, 0, .55, 0, WOOD, r=.006), b(1.46, .03, .26, 0, .12, 0, WOOD, r=.006)]
for i, (x, y) in enumerate(((-.5, .58), (-.5, .62), (-.1, .58), (.35, .58), (.35, .62), (.35, .66), (-.35, .15), (.25, .15), (.25, .19))): # Empty cans
    q.append(cyl(.24 if i % 2 else .25, .035, x, y, 0, GALV if i % 3 else "#9a7f5a r0.6 m0.4"))
add("rack", q, "_rack")

# The sound rack
q = [s(.56, 1.95, .36, 0, 0, 0, DARK, r=.02), b(.5, .34, .02, 0, 1.45, .18, MACHINE, r=.01), b(.5, .4, .02, 0, 1.03, .185, "#d9d4c4 r0.45", r=.01), b(.5, .22, .01, 0, .76, .175, BLACK), b(.5, .03, .06, 0, .745, .2, STEEL), b(.5, .55, .02, 0, .16, .18, MACHINE, r=.01),
     b(.16, .1, .01, 0, 1.29, .2, "#fff2d2 r0.5 g0.9"), b(.18, .12, .008, 0, 1.28, .198, "chrome")]
q += [b(.4, .008, .012, 0, 1.5 + i * .026, .193, DARK) for i in range(10)] + [b(.36, .012, .012, 0, .24 + i * .045, .192, DARK) for i in range(9)]
q += [cyl(.016, .012, x, y, .196, "chrome", turn=[90, 0, 0]) for x in (-.235, .235) for y in (.18, .68, 1.05, 1.4, 1.47, 1.76)]
add("sound", q, "_sound")

# Walter's lantern for slides, on an iron stand
q = [s(.36, .03, .5, 0, 1.06, 0, WOOD, r=.008), b(.22, .2, .24, 0, 1.12, -.16, DARK, r=.03), cyl(.09, .1, 0, 1.31, -.16, DARK), cyl(.12, .02, 0, 1.4, -.16, DARK), b(.1, .04, .5, 0, 1.09, 0.02, DARK, r=.01),
     lying(.055, .1, 0, 1.22, -.0, "brass"), lying(.042, .1, 0, 1.22, .2, "brass"), lying(.048, .03, 0, 1.22, .27, "brass"), hit(.36, 1.1, .5, 0, 0, 0), b(.14, .09, .1, .1, 1.09, -.02, WOOD, r=.004)]
q += [bar((x * .5, 0, z * 1.25), (x * .4, 1.06, z), .025, DARK) for x in (-.4, .4) for z in (-.2, .2)] + [b(.012, .07, .07, .06 + i * .014, 1.13, -.02, "#7fc6d8 r0.1") for i in range(6)]
add("slides", q, "_slides")
kinds["diner_show_port"] = prop([lying(.09, .02, 0, 0, 0, STEEL), lying(.06, .024, 0, 0, 0, BLACK)], merge=True)

q = [cyl(.36, .02, 0, 0, 0, DARK), cyl(.045, .6, 0, .02, 0, "chrome"), lathe([[.05, 0], [.17, .02], [.18, .05], [.165, .085], [.05, .1], [0, .1]], 0, .62, 0, VINYL, 28), lathe([[.178, 0], [.184, .015], [.178, .03]], 0, .635, 0, "chrome", 28), hit(.34, .7, .34, 0, 0, 0)]
q.append(tube([[.15 * math.cos(a), 0, .15 * math.sin(a)] for a in [math.tau * i / 20 for i in range(21)]], .009, "chrome", y=.25))
add("stool", q, seats=[{"at": [0, .72, 0], "size": [.42, .85, .42]}])
add("desk", [b(.5, .025, .26, 0, 0, 0, WOOD, r=.006), b(.5, .03, .015, 0, .012, .128, WOOD), bar((-.2, -.2, -.12), (-.2, 0, .1), .02, DARK), bar((.2, -.2, -.12), (.2, 0, .1), .02, DARK), hit(.5, .04, .26, 0, 0, 0)])

# A post with a lamp to find it by, and two cradles
q = [lathe([[.15, 0], [.14, .05], [.05, .09]], 0, 0, 0, "#cfcabb r0.9", 14), cyl(.05, 1.12, 0, .02, 0, TURQUOISE), b(.12, .17, .1, 0, .84, 0, TURQUOISE, r=.025), b(.124, .02, .104, 0, .93, 0, CREAM), hit(.14, 1.2, .14, 0, 0, 0),
     lathe([[.03, 0], [.075, .015], [.078, .025], [.03, .075], [0, .085]], 0, 1.17, 0, CHERRY, 14), lathe([[0, 0], [.05, .004], [.045, .03]], 0, 1.145, 0, "#ffdf9c r0.4 g1.8", 12)]
for side in (-1, 1): q += [b(.05, .02, .09, side * .06, 1.09, 0, STEEL, r=.006), b(.012, .09, .09, side * .062, 1.02, 0, STEEL)]
add("post", q, "_post", lods=True)
wprops(apart=True, name="diner_show", props=kinds)

COLUMNS, ROWS = (-19.3, -16.1, -12.9, -9.7, -6.5), (-2.7, 6.4)
WATCHING = (4, 6, 9, 10) # Spaces with a speaker on the window already


def post(row, i):
    space = row * 5 + i + 1
    return P(f"show_post_{space}", "diner_show_post", COLUMNS[i], ROWS[row] - .95, west=space - 1 if i else 0, east=space, in_use=space in WATCHING, **({"wrong": True} if space == 10 else {}))


PROPS = [
    P("show_screen", "diner_show_screen", *SCREEN),
    *[post(row, i) for row in (0, 1) for i in range(5)],
    P("show_projector_1", "diner_show_projector", -13.8, 12.3, 180, side=0), P("show_projector_2", "diner_show_projector", -12.6, 12.3, 180, side=1),
    P("show_board", "diner_show_board", -11.475, 12.5, -90, 1.03), P("show_sound", "diner_show_sound", -15.24, 12.72, 90),
    P("show_slides", "diner_show_slides", -14.85, 11.98, 180), P("show_port", "diner_show_port", -14.85, 11.4, 0, 1.22, scale=None),
    P("show_rack", "diner_show_rack", -12.45, 14.78, 180), P("show_bench", "rewind_bench", -14.25, 14.62, 180), P("show_stool", "diner_show_stool", -13.75, 14.05),
    P("show_desk", "diner_show_desk", -13.2, 11.6, 0, 1.06), paper("show_log", -13.2, 11.61, 0, 1.087, "diner_show/log_1"), paper("show_cue", -13.2, 11.475, 0, 1.72, "diner_show/cue", standing=True),
    paper("show_ticket", -14.25, 14.45, 180, .885, "diner_show/ticket"), paper("show_rule", -15.565, 12.75, -90, 1.62, "diner_show/rule", standing=True),
]
LIGHTS = [glow("show_bench_lamp", -13.6, 14.0, 2.3, .5, 2.6), glow("show_board_lamp", -12.0, 12.6, 2.3, .4, 2.0)]
VIEWS = [
    view("show_space3", -11.5, -1.0, 0, 9, y=1.5), view("show_lot", -9.7, 9.8, 6, 2), view("show_side", -4.4, -10.6, 52, 8), view("show_foot", -14.2, -11.0, -25, -6),
    view("show_booth", -14.9, 13.9, -52, -4), view("show_machines", -14.45, 13.2, -40, 0), view("show_wall", -12.8, 12.4, 200, -10), view("show_board", -12.35, 12.55, -90, 0),
    view("show_rack", -14.6, 12.7, 90, -8), view("show_post", -10.4, -2.3, 35, -18), view("show_ivy", -7.3, 6.7, -45, -14), view("show_back", -11.3, -9.0, 180, 3), view("show_port", -13.2, 12.9, 0, 0),
]
