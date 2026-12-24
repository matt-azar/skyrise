"""Rooms 2 and 3 on the upstairs corridor: the one that is upside down, and the one that is never the same.

The furniture of room 2 is written the right way up, with the middle of the room as its
origin, and game/props/haunted/corridor/upside_room.gd hangs it from the ceiling. Each set of
room 3 is a small room inside the real one. Its origin is the doorway, and it goes toward -Z.
"""
from floor_kit import *
from haunted.corridor import WOOD, BRASS, IRON, UP, GAS, leg, legs, book, round_table, urn, lily, frame, hall_chair

GOLD, LINEN, CHINA, BLUE, RED = "hotel_gold", "hotel_linen", "hotel_china", "haunted_paper_blue", "haunted_paper_red"
TALL = 3.1 # Room 2's height.


def moved(parts, x=0, y=0, z=0, yaw=0):
    """Parts somewhere else, turned about the upright axis."""
    a = math.radians(yaw)
    out = []
    for q in parts:
        px, py, pz = q["at"]
        t = q.get("turn", [0, 0, 0])
        o = q | {"at": [rn(x + px * math.cos(a) + pz * math.sin(a)), rn(y + py), rn(z - px * math.sin(a) + pz * math.cos(a))]}
        if yaw: o["turn"] = [t[0], rn(t[1] + yaw), t[2]]
        out.append(o)
    return out


def drape(w, h, x, z, mat, y=.02, folds=None, amp=.035):
    """Cloth in folds, extruded upward. It hangs along x."""
    n = folds or max(6, int(w / .07))
    front = [[-w / 2 + w * i / (n * 2), amp * (1 if i % 2 else .1) + .02 * math.sin(i * 1.7) * amp / .035] for i in range(n * 2 + 1)]
    pts = front + [[p[0], p[1] - .012] for p in reversed(front)]
    low = min(p[1] for p in pts)
    pts = [[p[0], p[1] - low] for p in pts]
    top = max(p[1] for p in pts)
    # Turned to stand up: its y becomes z.
    return prism(pts, h, x, y + h / 2 - top / 2, z, mat, turn=[90, 0, 0])


def chair(mat="haunted_velvet_plum"):
    p = [b(.44, .05, .43, 0, .42, 0, WOOD, r=.012), b(.41, .06, .4, 0, .455, .005, mat, r=.028), hit(.42, .45, .42, 0, 0, 0), hit(.42, .5, .05, 0, .45, -.2)] + [leg(x, .18, .42, .023) for x in (-.18, .18)]
    p += [tube([[x, 0, -.25], [x, .2, -.21], [x, .45, -.2], [x, .75, -.225], [x, .95, -.27]], .017, WOOD) for x in (-.18, .18)]
    p += [prism([[-.21, 0], [.21, 0], [.2, .07], [.1, .11], [0, .13], [-.1, .11], [-.2, .07]], .025, 0, .88, -.262, WOOD, turn=[-8, 0, 0]), b(.13, .36, .015, 0, .52, -.222, WOOD, r=.005, turn=[-6, 0, 0]), b(.35, .04, .02, 0, .52, -.21, WOOD, r=.006)]
    return p


def bookcase(w=1.1, h=1.95, d=.32):
    p = [s(w, h, .02, 0, 0, -d / 2 + .01, WOOD), b(w + .06, .09, d + .04, 0, 0, .01, WOOD, r=.008), b(w + .08, .07, d + .06, 0, h - .03, .02, WOOD, r=.012), hit(w, h, d, 0, 0, 0)] + [b(.03, h, d, x, 0, 0, WOOD) for x in (-w / 2 + .015, w / 2 - .015)]
    colors = ["book_red", "book_green", "book_tan", "#2c3346 r0.6", "#4a2a3a r0.6"]
    for i in range(5):
        y = .1 + i * .36
        p.append(b(w - .05, .02, d - .02, 0, y, 0, WOOD))
        x, k = -w / 2 + .05, i * 7
        while x < w / 2 - .12:
            t, tall = .022 + .018 * ((k * 5) % 7) / 7, .2 + .08 * ((k * 3) % 5) / 5
            if (k * 11) % 13 != 0:
                p.append(b(t - .002, tall, .17 + .03 * (k % 3), x + t / 2, y + .02, .02, colors[(k * 7 + i) % 5], turn=[0, 0, 0 if k % 9 else 6]))
            x, k = x + t, k + 1
    return p


def bed():
    p = [b(.98, .2, 1.95, 0, .3, 0, "#d8cfba r0.9", r=.06), b(1.0, .09, 1.45, 0, .45, .24, "haunted_velvet_green", r=.04), b(1.02, .28, .03, 0, .22, .97, "haunted_velvet_green", r=.012), b(.7, .13, .36, 0, .49, -.74, LINEN, r=.06), hit(1.0, .54, 1.95, 0, 0, 0)]
    for z, h in ((-1.0, 1.35), (1.0, .95)):
        p += [lathe([[0, 0], [.02, 0], [.03, .05], [.018, .1], [.018, h - .1], [.028, h - .06], [.02, h - .03], [.032, h], [.02, h + .04], [0, h + .05]], x, 0, z, IRON, sides=12) for x in (-.5, .5)]
        p += [tube([[-.5, h - .1, 0], [-.3, h + .02, 0], [0, h + .08, 0], [.3, h + .02, 0], [.5, h - .1, 0]], .013, IRON, z=z), tube([[-.5, .4, 0], [.5, .4, 0]], .011, IRON, z=z)]
        p += [tube([[x, .4, 0], [x, h - .02 + .08 * (1 - abs(x) / .4), 0]], .007, BRASS, z=z, sides=6) for x in (-.3, -.15, 0, .15, .3)]
        p.append(hit(1.04, h, .06, 0, 0, z))
    return p


def chandelier():
    """Hangs down from its origin."""
    p = [lathe([[0, 0], [.03, .01], [.07, .05], [.075, .06], [0, .06]], 0, -.06, 0, BRASS), tube([[0, 0, 0], [0, .5, 0]], .008, BRASS, y=-.55), lathe([[0, 0], [.02, .01], [.05, .06], [.03, .12], [.06, .18], [.045, .26], [.015, .34], [0, .36]], 0, -.88, 0, BRASS)]
    for k in range(6):
        c, q = math.cos(k * math.tau / 6), math.sin(k * math.tau / 6)
        p += [tube([[c * .04, .1, q * .04], [c * .16, .0, q * .16], [c * .32, .02, q * .32], [c * .38, .1, q * .38]], .009, BRASS, y=-.82), lathe([[0, 0], [.035, .005], [.045, .02], [.02, .02], [.014, .03], [0, .03]], c * .38, -.72, q * .38, BRASS, sides=14), cyl(.022, .09, c * .38, -.695, q * .38, "haunted_wax")]
        for j in range(3): p.append(sph(.018, .034, .018, c * (.1 + j * .09), -.86 - .012 * (j % 2), q * (.1 + j * .09), "#dfeaf0 r0.05 a0.6", sides=8))
    return p


def upside():
    """Everything in room 2 but the chair you sit in."""
    p = [b(3.6, .01, 2.6, 0.9, .001, -.2, "#22304a r0.95"), b(3.4, .003, 2.4, .9, .011, -.2, "haunted_velvet_plum"), b(3.3, .002, 2.3, .9, .0135, -.2, "#22304a r0.95")]
    tx, tz = 1.5, -.3
    p += moved(round_table(.5, .74), tx, 0, tz) + [lathe([[0, .75], [.5, .752], [.515, .74], [.53, .6], [.555, .5], [.56, .5], [.54, .6], [.522, .75], [.5, .762], [0, .76]], tx, 0, tz, LINEN, sides=36)]
    for x, z, yaw in ((tx - .85, tz + .1, 90), (tx + .1, tz - .85, 0), (tx + .85, tz - .1, -90)): p += moved(chair(), x, 0, z, yaw)
    # Tea: two cups, a cake and a candlestick.
    for a in (0, 2.2):
        x, z = tx + math.cos(a) * .33, tz + math.sin(a) * .33
        p += [lathe([[0, 0], [.035, 0], [.07, .008], [.072, .011], [.035, .005], [0, .004]], x, .762, z, CHINA, sides=20), lathe([[0, 0], [.018, 0], [.024, .008], [.036, .03], [.04, .05], [.037, .05], [.033, .03], [0, .006]], x, .767, z, CHINA, sides=20)]
    p += [lathe([[0, 0], [.05, 0], [.04, .02], [.02, .05], [.09, .07], [.11, .075], [0, .072]], tx - .2, .762, tz - .22, CHINA), lathe([[0, 0], [.075, 0], [.078, .045], [.07, .055], [0, .058]], tx - .2, .834, tz - .22, "#5a3324 r0.7"), sph(.018, .018, .018, tx - .2, .89, tz - .22, "#8a1a20 r0.3", sides=8)]
    p += moved(chandelier(), -.7, TALL, .9)
    p += moved(bookcase(), -4.72, 0, -1.6, 90) + moved(bed(), 4.32, 0, -2.4)
    # A writing desk by the west wall, with a lamp that is somebody else's problem.
    p += moved([b(1.1, .035, .55, 0, .73, 0, WOOD, r=.008), b(1.0, .1, .47, 0, .635, 0, WOOD), hit(1.1, .76, .55, 0, 0, 0), b(1.0, .16, .14, 0, .765, -.18, WOOD), b(.3, .003, .22, .1, .766, .08, "#e8dfc8 r0.9")] + legs(.98, .42, .64, .024) + [lathe([[0, 0], [.024, 0], [.026, .03], [.012, .035], [.012, .04], [0, .04]], .38, .765, .06, "#1a2440 r0.15", sides=12), tube([[.38, .8, .06], [.42, .95, .04]], .0025, "#e8e4d8 r0.8")], -4.62, 0, 1.4, 90) + moved(chair(), -4.0, 0, 1.4, -90)
    # Curtains, sewn together.
    p += [drape(1.9, 2.72, 0, -3.5, "haunted_velvet_green"), b(2.1, .14, .16, 0, 2.7, -3.51, WOOD, r=.01), b(1.9, .05, .1, 0, 1.2, -3.44, GOLD, r=.015)]
    # A plant that has adapted, and pictures.
    p += moved([urn(0, .55, 0, "#2f4a44 r0.25", 1.3)] + lily(0, .8, 0, 25, 40) + lily(0, .8, 0, 35, 170) + lily(0, .8, 0, 20, 290) + [leg(x, z, .55, .02) for x in (-.13, .13) for z in (-.13, .13)] + [cyl(.4, .025, 0, .53, 0, WOOD), hit(.36, .8, .36, 0, 0, 0)], 4.55, 0, 2.9)
    p += [b(.6, .5, .3, -2.2, 0, -3.4, WOOD, r=.01), b(.54, .4, .01, -2.2, .05, -3.245, "#3a2616 r0.6"), hit(.6, .5, .3, -2.2, 0, -3.4)]
    return p


def your_chair():
    """The one chair in room 2 that is the right way up: a wing chair."""
    p = [b(.66, .22, .62, 0, .16, 0, "haunted_velvet_plum", r=.04), b(.54, .14, .56, 0, .36, .03, "haunted_velvet_plum", r=.06), b(.62, .72, .14, 0, .42, -.27, "haunted_velvet_plum", r=.06, turn=[-9, 0, 0]), hit(.66, .45, .62, 0, 0, 0), hit(.62, .7, .12, 0, .45, -.28)]
    for x in (-.31, .31): p += [b(.11, .28, .56, x, .32, 0, "haunted_velvet_plum", r=.05), b(.07, .45, .26, x * .98, .68, -.2, "haunted_velvet_plum", r=.03, turn=[-9, 0, 0]), lathe([[0, 0], [.02, 0], [.028, .06], [.018, .1], [.03, .16], [0, .16]], x * .88, 0, .25, WOOD, sides=12), lathe([[0, 0], [.02, 0], [.028, .06], [.018, .1], [.03, .16], [0, .16]], x * .88, 0, -.26, WOOD, sides=12)]
    p += [sph(.014, .014, .01, x, .62 + .18 * k, -.2 - .03 * k, BRASS, sides=8) for k in range(2) for x in (-.14, 0, .14)]
    # A jar of marbles beside it.
    p += [lathe([[0, 0], [.05, 0], [.056, .02], [.056, .1], [.045, .12], [.045, .13], [.041, .13], [.041, .12], [.05, .1], [.05, .01], [0, .01]], .52, 0, .1, "#cfe0e4 r0.05 a0.3", sides=20)]
    p += [sph(.022, .022, .022, .52 + .028 * math.cos(k * 2.4) * (k % 3 > 0), .012 + .02 * (k // 4), .1 + .028 * math.sin(k * 2.4) * (k % 3 > 0), ["#7a1f2a r0.1", "#1f4a7a r0.1", "#2a7a4a r0.1", "#c8a24a r0.1"][k % 4], sides=8) for k in range(14)]
    return p


def overdoor():
    """Room 2's door seen from the ceiling: upside down, its sill at 0.95 m. Origin on the wall."""
    p = [s(1.4, TALL, .06, 0, 0, .03, BLUE), b(1.4, .18, .03, 0, 0, .075, WOOD), b(1.4, .12, .05, 0, TALL - .12, .085, WOOD)]
    p += [b(.95, 2.15, .02, 0, .95, .065, WOOD)] + [b(.1, 2.15, .04, x, .95, .08, WOOD) for x in (-.525, .525)] + [b(1.21, .13, .045, 0, .82, .08, WOOD), b(1.29, .04, .08, 0, .8, .1, WOOD)]
    p += [b(.3, h, .014, x, y, .08, WOOD, r=.004) for x in (-.21, .21) for y, h in ((1.02, .3), (1.42, .62), (2.18, .62))]
    p += [lathe([[0, 0], [.028, 0], [.028, .004], [.01, .008], [.01, .026], [.026, .036], [.03, .05], [.022, .062], [0, .066]], .4, 2.24 - .033, .075 + .033, BRASS, sides=16, turn=[90, 0, 0])]
    return p


# --- Room 3


def shell(w, d, h, floor, wall_, ceiling, x=0.0, skirting=WOOD, cornice=WOOD):
    """A small room behind the door, with a hole for it. The front wall covers the real room's trim."""
    t, f = .06, .14
    front = -f - t / 2
    p = [b(w, .012, d + f, x, .001, -(d + f) / 2, floor), s(w + 2 * t, h, t, x, 0, -f - d - t / 2, wall_), s(t, h, d, x - w / 2 - t / 2, 0, -f - d / 2, wall_), s(t, h, d, x + w / 2 + t / 2, 0, -f - d / 2, wall_), s(w + 2 * t, .05, d + 2 * t, x, h, -f - d / 2, ceiling)]
    left, right, hole = x - w / 2, x + w / 2, .62
    p += [s(-hole - left, h, t, (left - hole) / 2, 0, front, wall_), s(right - hole, h, t, (right + hole) / 2, 0, front, wall_), b(hole * 2, h - 2.32, t, 0, 2.32, front, wall_)]
    p += [b(.02, 2.32, .1, side * hole, 0, -.11, skirting or wall_) for side in (-1, 1)] + [b(hole * 2, .02, .1, 0, 2.31, -.11, skirting or wall_)]
    for mat, y, tall, deep in ((skirting, 0, .12, .02), (cornice, h - .07, .07, .04)):
        if mat:
            p += [b(w, tall, deep, x, y, -f - d + deep / 2, mat), b(deep, tall, d, left + deep / 2, y, -f - d / 2, mat), b(deep, tall, d, right - deep / 2, y, -f - d / 2, mat)]
            if y: p.append(b(w, tall, deep, x, y, -f - t - deep / 2, mat))
            else: p += [b(-hole - left, tall, deep, (left - hole) / 2, y, -f - t - deep / 2, mat), b(right - hole, tall, deep, (right + hole) / 2, y, -f - t - deep / 2, mat)]
    return p


def child():
    p = shell(4.4, 4.0, 2.5, "carpet", "#8fa9c4 r0.9", "#e9e4d6 r0.95", skirting="#efeadc r0.5", cornice="#efeadc r0.5")
    white = "#efeadc r0.5"
    # Bed along the west wall, made.
    p += moved([b(.92, .16, 1.8, 0, .28, 0, "#f3efe4 r0.9", r=.05), b(.94, .1, 1.3, 0, .4, .24, "#b8433a r0.9", r=.045), b(.6, .12, .34, 0, .45, -.68, "#e8e0bc r0.9", r=.05), b(.96, .75, .05, 0, 0, -.93, white, r=.02), b(.96, .5, .05, 0, 0, .93, white, r=.02), b(.9, .2, 1.8, 0, .1, 0, white), hit(.96, .5, 1.88, 0, 0, 0)] + [b(.06, .002, .5, -.3 + i * .15, .501, .2, "#e8e0bc r0.9") for i in range(5)], -1.68, 0, -3.1)
    # A low bookcase, blocks, a ball and a train.
    p += [s(1.3, .03, .32, 1.35, .62, -3.95, white), s(.03, .62, .32, .715, 0, -3.95, white), s(.03, .62, .32, 1.985, 0, -3.95, white), b(1.3, .03, .32, 1.35, .3, -3.95, white), b(1.3, .62, .02, 1.35, 0, -4.1, white)]
    p += [b(.03 + .012 * (i % 3), .2 + .03 * (i % 2), .2, .8 + i * .047, .33, -3.95, ["#b8433a r0.7", "#3f6aa0 r0.7", "#d8a83a r0.7", "#4a8a5a r0.7"][i % 4]) for i in range(12)]
    for i, (x, y, z, m) in enumerate(((.9, .012, -1.9, "#b8433a r0.6"), (1.03, .012, -1.94, "#3f6aa0 r0.6"), (.965, .13, -1.92, "#d8a83a r0.6"), (1.3, .012, -2.15, "#4a8a5a r0.6"))): p += [b(.115, .115, .115, x, y, z, m, r=.008, turn=[0, i * 11, 0])]
    p += [sph(.24, .24, .24, 1.8, .012, -2.6, "#b8433a r0.4"), b(1.5, .006, 1.1, .5, .012, -2.4, "#d8a83a r0.95")]
    p += [b(.16, .02, .06, 1.75 - i * .19, .69, -3.93, ["#b8433a r0.5", "#3f6aa0 r0.5", "#4a8a5a r0.5"][i], r=.005) for i in range(3)] + [b(.12, .06, .055, 1.75 - i * .19, .71, -3.93, ["#b8433a r0.5", "#3f6aa0 r0.5", "#4a8a5a r0.5"][i], r=.008) for i in range(3)] + [cyl(.035, .012, 1.75 - i * .19 + sx * .05, .665, -3.93 + sz * .035, "#141414 r0.5", turn=[90, 0, 0]) for i in range(3) for sx in (-1, 1) for sz in (-1, 1)]
    # Little table with the toy bells, and a chair to fit.
    p += [cyl(.62, .03, 1.45, .45, -1.2, white)] + [cyl(.04, .45, 1.45 + c * .22, 0, -1.2 + q * .22, white) for c, q in ((1, 0), (-.5, .86), (-.5, -.86))] + [hit(.5, .48, .5, 1.45, 0, -1.2)]
    # The measuring board by the door.
    p += [b(.16, 1.95, .015, -1.1, .02, -.21, "#e8d9a8 r0.8")] + [b(.05 if i % 5 else .09, .004, .004, -1.15, .1 + i * .09, -.22, "#4a3a2a r0.8") for i in range(21)]
    return p


def office():
    p = shell(4.6, 4.2, 2.7, "carpet", "plaster", "ceiling", skirting="trim", cornice=None)
    p += [b(1.2, .02, .3, x, 2.69, z, "light_panel") for x, z in ((-1, -1.4), (1, -1.4), (-1, -3.2), (1, -3.2))]
    # Blinds over a window that is lit from behind.
    p += [b(2.6, 1.3, .02, 0, 1.0, -4.32, "#dfe8ee r0.9 g0.7"), b(2.7, .06, .05, 0, 2.3, -4.3, "trim")] + [b(2.6, .04, .003, 0, 1.0 + i * .062, -4.295, "#d8d4c8 r0.6", turn=[35, 0, 0]) for i in range(21)]
    p += [s(.62, 1.35, .46, 1.95, 0, -3.9, "painted_steel", r=.008)] + [b(.56, .27, .015, 1.95, .06 + i * .32, -3.665, "metal", r=.004) for i in range(4)] + [b(.12, .016, .02, 1.95, .25 + i * .32, -3.65, "chrome", r=.005) for i in range(4)]
    return p


def cabin():
    logs = "haunted_boards"
    p = shell(4.8, 4.4, 2.55, "haunted_boards", logs, logs, skirting=None, cornice=None)
    for i in range(9): # Round logs on the walls.
        y = .02 + i * .28
        p += [cyl(.26, 4.8, 0, y - 2.27, -4.5, "#5a4028 r0.85", turn=[0, 0, 90]) | {"at": [0, rn(y + .13 - 2.4), -4.5]}] if not 3 <= i <= 6 else [cyl(.26, 1.7, x, y + .13 - .85, -4.5, "#5a4028 r0.85", turn=[0, 0, 90]) for x in (-1.55, 1.55)]
        p += [cyl(.26, 4.4, x, y + .13 - 2.2, -2.34, "#543a24 r0.85", turn=[90, 0, 0]) for x in (-2.36, 2.36)]
    # The window: the pane itself is made in the script. Snow has come in under it.
    p += [b(1.44, .08, .2, 0, .82, -4.4, "#6b4c30 r0.8"), b(1.44, .08, .2, 0, 1.98, -4.4, "#6b4c30 r0.8"), b(.07, 1.1, .16, -.7, .88, -4.4, "#6b4c30 r0.8"), b(.07, 1.1, .16, .7, .88, -4.4, "#6b4c30 r0.8"), b(.03, 1.1, .04, 0, .88, -4.38, "#6b4c30 r0.8"), b(1.4, .03, .04, 0, 1.4, -4.38, "#6b4c30 r0.8")]
    p += [sph(1.5, .26, .6, .1, .84, -4.42, "museum_snow"), sph(1.9, .5, 1.0, .2, -.22, -4.3, "museum_snow"), sph(1.1, .34, .8, -1.0, -.16, -4.35, "museum_snow"), sph(.8, .2, .7, -.75, -.1, -.35, "museum_snow"), sph(.6, .14, .9, .75, -.07, -.5, "museum_snow")]
    # A bunk with a red blanket.
    p += moved([b(.9, .3, 1.9, 0, .1, 0, "#6b4c30 r0.8"), b(.84, .14, 1.84, 0, .38, 0, "#cfc4a8 r0.95", r=.05), b(.88, .1, 1.3, 0, .47, .26, "#7a2420 r0.95", r=.045), b(.6, .12, .34, 0, .5, -.68, "#cfc4a8 r0.95", r=.05), hit(.92, .5, 1.92, 0, 0, 0)] + [b(.89, .004, .07, 0, .569, .3 + k * .35, "#141216 r0.95") for k in (0, 1)], 1.85, 0, -3.1)
    # Logs, snowshoes, a table.
    p += [cyl(.12, .42, -2.05 + .13 * (i % 3) + .06 * (i // 3 % 2), .02 + .11 * (i // 3) - .15, -1.75, "museum_bark", turn=[90, 0, 0]) for i in range(8)] + [hit(.5, .35, .45, -1.9, 0, -1.75)]
    for x in (1.5, 1.85): p += [tube([[.0, 0, 0], [.11, .15, 0], [.12, .5, 0], [.06, .72, 0], [0, .76, 0], [-.06, .72, 0], [-.12, .5, 0], [-.11, .15, 0], [0, 0, 0]], .012, "#7a5a34 r0.7", x, 1.0, -.24)] + [tube([[-.11, y, 0], [.11, y + .1, 0]], .003, "#cfc4a8 r0.9", x, 1.0, -.24, sides=5) for y in (.15, .25, .35, .45)] + [tube([[.11, y, 0], [-.11, y + .1, 0]], .003, "#cfc4a8 r0.9", x, 1.0, -.24, sides=5) for y in (.15, .25, .35, .45)]
    p += moved([b(.8, .04, .5, 0, .7, 0, "#6b4c30 r0.8", r=.01), hit(.8, .74, .5, 0, 0, 0)] + [b(.06, .7, .06, x, 0, z, "#6b4c30 r0.8") for x in (-.34, .34) for z in (-.19, .19)] + [lathe([[0, 0], [.035, 0], [.038, .07], [.034, .07], [.03, .01], [0, .01]], .2, .74, .05, "#8a9aa0 r0.4 m1", sides=16)], -.2, 0, -3.65)
    return p


def white():
    p = shell(5.0, 4.8, 2.9, "#e6e6e4 r0.95", "#ececea r0.95", "#f0f0ee r0.95", skirting=None, cornice=None)
    return p + [cyl(.012, .07, .9, .012, -4.6, "#7aa0d8 r0.95"), b(.09, .03, .06, .75, .012, -4.62, "#e8e4d8 r0.95")]


def lift():
    p = shell(2.3, 2.05, 2.6, "stone_dark", "metal_dark", "steel", skirting=None, cornice=None)
    for x in (-1.13, 1.13): p += [b(.02, 1.4, 1.9, x, 1.05, -1.17, "wood", r=.004), b(.02, .9, 1.9, x, .1, -1.17, "wood", r=.004), b(.035, .035, 1.7, x * .95, .95, -1.17, "steel", r=.017)] + [b(.05, .015, .03, x * .97, .955, z, "steel") for z in (-.5, -1.85)]
    p += [b(2.1, 1.4, .02, 0, 1.05, -2.17, "wood", r=.004), b(2.1, .9, .02, 0, .1, -2.17, "wood", r=.004), b(2.0, .02, 1.75, 0, 2.585, -1.15, "light_panel"), b(1.86, .03, 1.61, 0, 2.54, -1.15, "steel", r=.012)] + [cyl(.11, .01, x, 2.532, z, "light_panel") for x in (-.5, .5) for z in (-.7, -1.6)]
    # The panel beside the door.
    p += [b(.34, 1.0, .02, .92, .85, -.215, "steel", r=.004), b(.26, .13, .01, .92, 1.66, -.225, "#0c0f10 r0.2")]
    return p


def end():
    p = shell(3.4, 3.4, 2.7, "haunted_floor", "haunted_paper_ochre", "haunted_ceiling")
    p += [b(2.2, .008, 1.7, 0, .013, -1.95, "haunted_velvet_plum"), b(2.05, .002, 1.55, 0, .021, -1.95, "#8a6a3a r0.95"), b(1.95, .002, 1.45, 0, .023, -1.95, "haunted_velvet_plum")]
    # The long table that holds the model of the corridor.
    p += [b(2.3, .05, .5, 0, .8, -2.1, WOOD, r=.008), b(2.2, .1, .42, 0, .7, -2.1, WOOD), hit(2.3, .85, .5, 0, 0, -2.1)] + moved(legs(2.1, .36, .7, .034), 0, 0, -2.1)
    p += [b(2.12, .012, .2, 0, .85, -2.1, "haunted_velvet_green")]
    # A desk for the book.
    p += [b(.7, .04, .42, -1.3, .92, -3.2, WOOD, r=.006, turn=[14, 0, 0]), b(.6, .9, .34, -1.3, 0, -3.24, WOOD, r=.01), hit(.7, .95, .42, -1.3, 0, -3.2), b(.5, .36, .01, -1.3, .28, -3.07, "#3a2616 r0.6")]
    p += moved(hall_chair(), 1.25, 0, -3.05, -25)
    p += [q | {"at": [rn(q["at"][0]), rn(q["at"][1] + 1.75), rn(q["at"][2] - 3.54)]} for q in frame(.5, .64)]
    return p


def dressed(mat="dust_sheet"):
    """An armchair under a sheet."""
    return [b(.84, .5, .8, 0, .02, 0, mat, r=.09), b(.82, .62, .26, 0, .42, -.27, mat, r=.1, turn=[-8, 0, 0]), b(.2, .3, .72, -.35, .4, .02, mat, r=.08), b(.2, .3, .72, .35, .4, .02, mat, r=.08), lathe([[.4, .3], [.47, .08], [.52, .005], [.45, .0], [0, .3]][::-1], 0, 0, 0, mat, sides=18), hit(.86, .95, .84, 0, 0, 0)]


def cage():
    p = [lathe([[0, 0], [.17, 0], [.175, .012], [.17, .03], [0, .03]], 0, 0, 0, BRASS)] + [tube([[math.cos(a) * .16, .03, math.sin(a) * .16], [math.cos(a) * .16, .32, math.sin(a) * .16], [math.cos(a) * .11, .43, math.sin(a) * .11], [0, .5, 0]], .0028, BRASS, sides=5) for a in [k * math.tau / 16 for k in range(16)]]
    return p + [tube([[-.1, .2, 0], [.1, .2, 0]], .005, WOOD), lathe([[.158, 0], [.164, 0], [.164, .006], [.158, .006]], 0, .31, 0, BRASS), tube([[0, .5, 0], [.02, .53, 0], [0, .56, 0], [-.02, .53, 0], [0, .5, 0]], .004, BRASS)]


PROPS = {
    "haunted_corridor_rooms_upside": prop([], script="haunted/corridor/upside_room"),
    "haunted_corridor_rooms_furniture": prop(upside(), merge=True, seats=[{"at": [.65, .51, -.2], "yaw": 90, "size": [.5, 1.1, .5]}, {"at": [1.6, .51, -1.15], "size": [.5, 1.1, .5]}, {"at": [2.35, .51, -.4], "yaw": -90, "size": [.5, 1.1, .5]}, {"at": [-4.0, .51, 1.4], "yaw": -90, "size": [.5, 1.1, .5]}, {"at": [3.9, .54, -2.2], "yaw": -90, "size": [.4, .9, 1.4]}]),
    "haunted_corridor_rooms_your_chair": prop(your_chair(), merge=True),
    "haunted_corridor_rooms_overdoor": prop(overdoor(), merge=True),
    "haunted_corridor_rooms_changing": prop([], script="haunted/corridor/changing_room"),
    "haunted_corridor_rooms_child": prop(child(), merge=True, script="haunted/corridor/set_child", seats=[{"at": [-1.45, .5, -3.0], "yaw": 90, "size": [.6, .9, 1.4]}]),
    "haunted_corridor_rooms_office": prop(office(), merge=True, script="haunted/corridor/set_office"),
    "haunted_corridor_rooms_cabin": prop(cabin(), merge=True, script="haunted/corridor/set_cabin", seats=[{"at": [1.6, .55, -3.0], "yaw": -90, "size": [.6, .9, 1.6]}, {"at": [-.75, .5, -2.2], "yaw": -35, "size": [.7, 1.1, .7]}], models=[model("barrel_stove", -1.8, 0, -3.3), model("Rockingchair_01", -.75, -.1, -2.2, -35)]),
    "haunted_corridor_rooms_white": prop(white(), merge=True, script="haunted/corridor/set_white"),
    "haunted_corridor_rooms_lift": prop(lift(), merge=True, script="haunted/corridor/set_lift"),
    "haunted_corridor_rooms_end": prop(end(), merge=True, script="haunted/corridor/set_end", seats=[{"at": [1.25, .49, -3.05], "yaw": -25, "size": [.5, 1.2, .5]}]),
    "haunted_corridor_rooms_red_sheeted": prop(dressed(), merge=True, seats=[{"at": [0, .55, .05], "size": [.86, 1.05, .84]}]),
    "haunted_corridor_rooms_red_bed": prop(bed(), merge=True, seats=[{"at": [.4, .55, .1], "yaw": 90, "size": [.5, .9, 1.4]}]),
    "haunted_corridor_rooms_red_cage": prop(moved(round_table(.24, .7)) + moved(cage(), 0, .7, 0), merge=True, script="haunted/corridor/cage"),
    "haunted_corridor_rooms_red_rug": prop([b(4.2, .008, 3.0, 0, .001, 0, "#3a1218 r0.95"), b(4.0, .003, 2.8, 0, .009, 0, "#7a5a34 r0.95"), b(3.9, .002, 2.7, 0, .0115, 0, "#4a1820 r0.95")], merge=True),
    "haunted_corridor_rooms_red_rocker": prop([hit(.55, .45, .55, 0, 0, 0)], models=[model("Rockingchair_01", y=-.1)], merge=False, script="haunted/corridor/rocker"),
}
PLACED = on(UP,
    P("corridor_rooms_upside", "haunted_corridor_rooms_upside", -5, -11.25), P("corridor_rooms_changing", "haunted_corridor_rooms_changing", 5, -7.5),
    # Room 3 as it was let. The script hides all of this behind the other rooms.
    P("corridor_rooms_red_rug", "haunted_corridor_rooms_red_rug", 5, -11.3), P("corridor_rooms_red_bed", "haunted_corridor_rooms_red_bed", 8.6, -13.7),
    P("corridor_rooms_red_sheeted_a", "haunted_corridor_rooms_red_sheeted", 1.3, -13.6, 40), P("corridor_rooms_red_sheeted_b", "haunted_corridor_rooms_red_sheeted", 1.2, -9.6, 100),
    P("corridor_rooms_red_cage", "haunted_corridor_rooms_red_cage", 3.2, -13.9), P("corridor_rooms_red_rocker", "haunted_corridor_rooms_red_rocker", 6.4, -11.2, -120),
    P("corridor_rooms_red_picture", "haunted_corridor_picture", 10.2, -10.6, -90, y=1.75, work="walk_0"), P("corridor_rooms_red_picture_b", "haunted_corridor_picture", .1, -11.6, 90, y=1.75, work="mandolin"),
    P("corridor_rooms_red_bracket_a", "haunted_house_bracket", 7.6, -7.58, 180, y=1.75, shines=True, energy=.9), P("corridor_rooms_red_bracket_b", "haunted_house_bracket", 2.2, -14.84, 0, y=1.75, shines=True, energy=.8),
    P("corridor_rooms_red_drapes", "hotel_curtains", 5, -14.84, width=1.8, height=2.75, material="haunted_velvet_plum"), P("corridor_rooms_red_card", "document", 6.05, -7.585, 180, y=1.5, text="haunted_corridor/room_3", standing=True, fixed=True))
LIGHTS = on(UP, Lt("corridor_rooms_light_north_a", -8.6, -9.0, 1.4, e=.4, r=7, c=GAS, panel=False), Lt("corridor_rooms_light_north_b", -1.4, -13.2, 1.4, e=.4, r=7, c=GAS, panel=False),
    Lt("corridor_rooms_light_red_a", 7.6, -8.1, 1.95, e=.5, r=7, c=GAS, panel=False), Lt("corridor_rooms_light_red_b", 2.2, -14.3, 1.95, e=.5, r=7, c=GAS, panel=False))
VIEWS = [{"name": "haunted_corridor_upside", "level": 67, "at": [-1.0, 1.6, -8.4], "yaw": 50, "pitch": 8}, {"name": "haunted_corridor_red", "level": 67, "at": [9.6, 1.6, -8.2], "yaw": 50, "pitch": -6}]
