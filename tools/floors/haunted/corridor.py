"""The upstairs corridor of the Merrow House, and the two stair wells beside it.

It repeats itself every 10 m between x = -14 and x = 9.6, because the long walk
(game/props/haunted/corridor/walk.gd) moves the player back by that much without a sign.
So anything hung or stood there needs a twin 10 m away, or a place in walk.gd's HIDDEN list.
"""
from floor_kit import *

WOOD, BRASS, IRON, FLOOR = "haunted_wood", "haunted_brass", "haunted_iron", "haunted_floor"
GREEN, PLUM = "haunted_paper_green", "haunted_velvet_plum"
NORTH, SOUTH = -7.42, -5.08 # The walls' faces.
UP = 2


def leg(x, z, h, r=0.022, mat=WOOD, y=0):
    """A turned leg."""
    p = [[0, 0], [r * .55, 0], [r * .8, h * .05], [r * .5, h * .1], [r * .62, h * .3], [r, h * .55], [r * .6, h * .66], [r * 1.05, h * .7], [r * .7, h * .74], [r * 1.1, h * .79], [r * 1.1, h], [0, h]]
    return lathe(p, x, y, z, mat, sides=12)


def legs(w, d, h, r=0.022, mat=WOOD): return [leg(sx * w / 2, sz * d / 2, h, r, mat) for sx in (-1, 1) for sz in (-1, 1)]


def round_table(r=0.2, h=0.72):
    foot = [tube([[0, 0.24, 0], [0.09 * c, 0.2, 0.09 * s_], [0.17 * c, 0.05, 0.17 * s_], [0.21 * c, 0.015, 0.21 * s_]], 0.017, WOOD) for c, s_ in ((0, 1), (.866, -.5), (-.866, -.5))]
    return foot + [lathe([[0, .16], [.03, .16], [.04, .22], [.022, .28], [.02, .4], [.038, .5], [.02, .58], [.024, h - .05], [.07, h - .02], [0, h - .02]], 0, 0, 0, WOOD, sides=16),
        lathe([[0, h - .02], [r - .01, h - .02], [r, h - .012], [r, h - .004], [r - .008, h], [0, h]], 0, 0, 0, WOOD, sides=32), hit(r * 1.5, h, r * 1.5, 0, 0, 0)]


def book(x, y, z, yaw=0, mat="book_red", w=.13, d=.19, h=.028):
    return [b(w, h - .006, d - .008, x, y + .003, z, "#d8ccb0 r0.9", turn=[0, yaw, 0]), b(w + .004, .003, d, x, y, z, mat, turn=[0, yaw, 0]), b(w + .004, .003, d, x, y + h - .003, z, mat, turn=[0, yaw, 0]),
        b(.004, h, d, x - w / 2 * math.cos(math.radians(yaw)), y, z + w / 2 * math.sin(math.radians(yaw)), mat, turn=[0, yaw, 0])]


def lily(x, y, z, lean, turn, h=.34):
    """A dead lily on its stem."""
    a, l = math.radians(turn), math.radians(lean)
    tip = [math.sin(l) * h * math.sin(a), math.cos(l) * h, math.sin(l) * h * math.cos(a)]
    droop = [tip[0] * 1.35, tip[1] - .03, tip[2] * 1.35]
    parts = [tube([[0, 0, 0], [tip[0] * .4, tip[1] * .6, tip[2] * .4], tip, droop], .0035, "#4c4a2a r0.9", x, y, z, sides=6)]
    for k in range(5):
        t = a + k * math.tau / 5
        end = [droop[0] + math.sin(t) * .045, droop[1] - .045 - .012 * (k % 2), droop[2] + math.cos(t) * .045]
        parts.append(tube([droop, [(droop[0] + end[0]) / 2 + math.sin(t) * .012, droop[1] - .012, (droop[2] + end[2]) / 2 + math.cos(t) * .012], end], .006, "#b3a078 r0.9" if k % 2 else "#9a8458 r0.9", x, y, z, sides=5))
    return parts


def urn(x, y, z, mat="#3a2c44 r0.25", s_=1.0):
    return lathe([[p * s_, q * s_] for p, q in [[0, 0], [.045, 0], [.05, .012], [.025, .03], [.03, .05], [.07, .11], [.075, .16], [.05, .21], [.032, .24], [.042, .265], [.036, .265], [.026, .24], [0, .2]]], x, y, z, mat, sides=20)


def frame(w, h, mat=WOOD, rail=.055, deep=.035):
    """A picture frame round a w by h picture. The origin is the middle, on the wall."""
    parts = []
    for sy in (-1, 1):
        parts += [b(w + rail * 2, rail, deep * .7, 0, sy * (h + rail) / 2 - rail / 2, deep * .35, mat, r=.008), b(w + rail * 2 - .01, .016, deep, 0, sy * (h / 2 + rail - .012) - .008, deep / 2, mat, r=.006), b(w + .01, .01, deep * .9, 0, sy * (h / 2 + .004) - .005, deep * .45, BRASS)]
    for sx in (-1, 1):
        parts += [b(rail, h, deep * .7, sx * (w + rail) / 2, -h / 2, deep * .35, mat, r=.008), b(.016, h + rail * 2 - .01, deep, sx * (w / 2 + rail - .012), -h / 2 - rail + .005, deep / 2, mat, r=.006), b(.01, h, deep * .9, sx * (w / 2 + .004), -h / 2, deep * .45, BRASS)]
    return parts


def breast():
    """A shallow projecting bay with fluted ends, a console table and a mirror under crepe."""
    W, D, H = 3.4, 0.13, 2.8
    p = [s(W, H, D, 0, 0, D / 2, GREEN), b(W + .02, .18, .03, 0, 0, D + .015, WOOD), b(W, .82, .012, 0, .18, D + .006, WOOD), b(W + .06, .05, .05, 0, 1.0, D + .02, WOOD), b(W, .1, .024, 0, .9, D + .012, WOOD), b(W, .05, .024, 0, .18, D + .012, WOOD)]
    n = 6
    for i in range(n + 1): p.append(b(.09, .82, .026, -W / 2 + .045 + (W - .09) * i / n, .18, D + .013, WOOD))
    for x in (-W / 2 + .11, W / 2 - .11):
        p += [b(.2, H - 1.05 - .12, .03, x, 1.05, D + .015, WOOD), b(.24, .08, .05, x, 1.05, D + .025, WOOD, r=.01), b(.24, .06, .06, x, H - .3, D + .03, WOOD, r=.01), b(.22, .03, .05, x, H - .34, D + .025, BRASS)]
        p += [b(.018, 1.1, .012, x + k * .042, 1.2, D + .034, WOOD, r=.005) for k in (-1.5, -.5, .5, 1.5)]
    p += [b(W + .1, .12, .09, 0, H - .12, D + .02, WOOD), b(W + .18, .06, .14, 0, H - .06, D + .03, WOOD), b(W, .035, .03, 0, H - .62, D + .015, WOOD)]
    # The console: a serpentine top on two scrolled legs.
    z = D + .05
    top = [[-.62, 0], [.62, 0], [.62, -.2], [.4, -.27], [.18, -.25], [0, -.29], [-.18, -.25], [-.4, -.27], [-.62, -.2]]
    p += [prism([[q[0], -q[1]] for q in top], .03, 0, .795 - .145 + .015, z + .145, WOOD, turn=[90, 0, 0]), b(1.16, .1, .2, 0, .69, z + .1, WOOD), b(.5, .06, .02, 0, .7, z + .21, WOOD, r=.008)]
    for x in (-.5, .5):
        p += [tube([[x, .7, .2], [x, .58, .22], [x, .4, .13], [x, .2, .1], [x, .07, .17], [x, .02, .2]], .026, WOOD, z=z), sph(.07, .07, .07, x, 0, z + .2, WOOD, sides=12)]
    p += [b(.96, .04, .05, 0, .14, z + .1, WOOD, r=.01), hit(1.24, .82, .29, 0, 0, z + .145)]
    # What stands on it.
    p += [urn(-.42, .825, z + .13)] + lily(-.42, 1.0, z + .13, 28, 20) + lily(-.42, 1.0, z + .13, 40, 130, .3) + lily(-.42, 1.0, z + .13, 34, 250, .36) + lily(-.42, 1.0, z + .13, 16, 300, .4)
    p += book(.3, .825, z + .13, 12, "book_green") + book(.31, .853, z + .13, -9, "book_tan", .11, .17)
    p += [lathe([[0, 0], [.055, 0], [.06, .006], [.03, .012], [0, .012]], .5, .825, z + .11, BRASS, sides=16)]
    # The mirror's frame, with a crest.
    m = [q | {"at": [q["at"][0], rn(q["at"][1] + 1.72), rn(q["at"][2] + D)]} for q in frame(.72, 1.0, "hotel_gold", .06, .045)]
    p += m + [prism([[-.3, 0], [.3, 0], [.22, .06], [.1, .08], [.05, .14], [0, .16], [-.05, .14], [-.1, .08], [-.22, .06]], .03, 0, 2.27, D + .02, "hotel_gold")]
    return p


def hall_chair():
    """A narrow hall chair nobody has ever been comfortable in, with a moth cut in its back."""
    p = [b(.44, .035, .42, 0, .43, 0, WOOD, r=.012), b(.4, .06, .37, 0, .375, 0, WOOD), hit(.44, .46, .42, 0, 0, 0), hit(.42, .75, .06, 0, .45, -.19)]
    p += [leg(x, .17, .38, .024) for x in (-.17, .17)] + [tube([[x, 0, -.24], [x, .2, -.2], [x, .45, -.19]], .018, WOOD) for x in (-.17, .17)]
    back = [[-.17, 0], [.17, 0], [.15, .2], [.2, .42], [.17, .56], [.08, .6], [.04, .68], [0, .7], [-.04, .68], [-.08, .6], [-.17, .56], [-.2, .42], [-.15, .2]]
    p += [prism(back, .03, 0, .465, -.21, WOOD, turn=[-6, 0, 0]), prism([[-.12, .06], [-.03, .02], [0, -.05], [.03, .02], [.12, .06], [.1, -.02], [.05, -.05], [0, -.1], [-.05, -.05], [-.1, -.02]], .012, 0, .98, -.198, BRASS, turn=[-6, 0, 0])]
    p += [b(.36, .03, .34, 0, .465, .01, "haunted_velvet_green", r=.014)]
    return p


def window_seat(w=1.7):
    p = [s(w, .4, .46, 0, 0, .23, WOOD), b(w + .04, .03, .5, 0, .4, .24, WOOD, r=.008), b(w - .06, .09, .42, 0, .43, .24, PLUM, r=.035)]
    p += [b(w / 3 - .08, .24, .014, (i - 1) * w / 3, .08, .465, WOOD, r=.005) for i in range(3)]
    p += [b(.4, .36, .14, x, .52, .1, m, r=.06, turn=[-18, y, 0]) for x, y, m in ((-w / 2 + .26, 14, "haunted_velvet_green"), (w / 2 - .28, -10, "#8a6a3a r0.95"))]
    p += [sph(.03, .03, .03, x + sx * .17, .53, .19, BRASS, sides=8) for x in (-w / 2 + .26,) for sx in (-1, 1)]
    return p


def fern_stand():
    p = [lathe([[0, 0], [.14, 0], [.15, .02], [.05, .05], [.03, .12], [.045, .3], [.028, .5], [.04, .74], [.13, .78], [.14, .8], [0, .8]], 0, 0, 0, WOOD, sides=16), lathe([[0, 0], [.08, 0], [.12, .15], [.125, .16], [.11, .16], [.1, .13], [0, .13]], 0, .8, 0, "#5a6a72 r0.3", sides=20), hit(.26, .95, .26, 0, 0, 0)]
    for k in range(13):
        a, h, out = k * 2.4, .16 + .1 * ((k * 7) % 5) / 5, .2 + .1 * ((k * 3) % 4) / 4
        p.append(tube([[0, 0, 0], [math.cos(a) * out * .5, h, math.sin(a) * out * .5], [math.cos(a) * out, h * .7, math.sin(a) * out], [math.cos(a) * out * 1.2, h * .2 - .05, math.sin(a) * out * 1.2]], .007, "#6b5a32 r0.95" if k % 3 else "#544a26 r0.95", y=.93, sides=5))
    return p


def umbrella_stand():
    p = [lathe([[0, 0], [.13, 0], [.135, .02], [.11, .05], [.105, .45], [.125, .52], [.115, .52], [.095, .45], [.095, .03], [0, .03]], 0, 0, 0, BRASS, sides=20), hit(.25, .55, .25, 0, 0, 0)]
    for x, z, lx, lz, mat in ((-.03, .02, -.05, .02, "#141218 r0.8"), (.04, -.02, .06, -.03, "#1d2a24 r0.8")):
        p += [tube([[x, .05, z], [x + lx * .8, .5, z + lz * .8], [x + lx, .62, z + lz]], .022, mat), tube([[x + lx, .6, z + lz], [x + lx * 1.4, .84, z + lz * 1.4], [x + lx * 1.4 + .03, .9, z + lz * 1.4], [x + lx * 1.4 + .07, .87, z + lz * 1.4], [x + lx * 1.4 + .075, .84, z + lz * 1.4]], .009, WOOD)]
    p.append(tube([[-.05, .05, -.05], [.02, .7, .03], [.03, .86, .04]], .01, "#6b4a2a r0.5"))
    p.append(sph(.05, .05, .05, .03, .85, .04, "haunted_bone", sides=12))
    return p


def pegs(n=5):
    p = [b(n * .2 + .1, .12, .022, 0, -.06, .011, WOOD, r=.006)]
    for i in range(n):
        x = (i - (n - 1) / 2) * .2
        p += [cyl(.022, .05, x, -.03, .045, WOOD, turn=[80, 0, 0]), sph(.036, .036, .03, x, -.012, .075, WOOD, sides=10)]
    return p


def coat(x, mat, long=1.05):
    """A coat hanging from a peg at the origin's height."""
    return [lathe([[0, .04], [.17, 0], [.19, 0], [.15, long - .5], [.17, long - .25], [.13, long - .08], [.05, long - .02], [0, long]], x, -long, .1, mat, sides=14)]


def broom():
    return [tube([[0, .2, .08], [0, 1.35, .02]], .012, "#8a6a42 r0.7"), lathe([[0, 0], [.14, 0], [.1, .16], [.03, .24], [0, .24]], 0, 0, .09, "#a5894e r0.95", sides=12), tube([[-.11, .13, .09], [0, .135, .2], [.11, .13, .09]], .004, "#5a2a20 r0.8")]


def bucket():
    return [lathe([[0, 0], [.1, 0], [.135, .24], [.14, .25], [.128, .25], [.094, .02], [0, .02]], 0, 0, 0, "#6a7072 r0.45 m1", sides=20), tube([[-.135, .24, 0], [-.12, .17, .09], [0, .1, .15], [.12, .17, .09], [.135, .24, 0]], .004, IRON), hit(.24, .24, .24, 0, 0, 0)]


def trunk(w=.95, h=.5, d=.5):
    p = [b(w, h * .62, d, 0, .02, 0, "#3c2a1c r0.7", r=.01), hit(w, h, d, 0, 0, 0)]
    arch = [[-d / 2, 0], [d / 2, 0], [d / 2 - .03, h * .2], [d / 4, h * .33], [0, h * .37], [-d / 4, h * .33], [-d / 2 + .03, h * .2]]
    p.append(prism(arch, w, 0, .02 + h * .63, 0, "#3c2a1c r0.7", turn=[0, 90, 0]))
    for x in (-w * .36, 0, w * .36):
        p += [b(.05, h * .62, d + .016, x, .02, 0, "#7a5a34 r0.6"), prism([[q[0] * 1.02, q[1] * 1.02] for q in arch], .05, x, .02 + h * .63, 0, "#7a5a34 r0.6", turn=[0, 90, 0])]
    p += [b(.09, .1, .02, 0, h * .55, d / 2 + .012, BRASS, r=.006), b(w + .01, .025, d + .012, 0, h * .6, 0, IRON), b(w + .01, .03, d + .012, 0, .02, 0, IRON)]
    return p


def sheeted():
    """A tall something under a sheet. Best left."""
    return [lathe([[0, 1.72], [.06, 1.7], [.12, 1.6], [.13, 1.48], [.24, 1.36], [.29, 1.2], [.31, .8], [.37, .3], [.45, .01], [0, .01]][::-1], 0, 0, 0, "dust_sheet", sides=26)] + [
        tube([[math.cos(a) * .27, 1.2, math.sin(a) * .27], [math.cos(a) * .33, .6, math.sin(a) * .33], [math.cos(a + .1) * .45, .02, math.sin(a + .1) * .45]], .022, "dust_sheet") for a in [k * math.tau / 11 for k in range(11)]] + [hit(.6, 1.7, .6, 0, 0, 0)]


PROPS = {
    "haunted_corridor_runner": prop([b(38.6, .008, 1.25, 0, 0, 0, "haunted_corridor_runner")], merge=True),
    "haunted_corridor_breast": prop(breast(), script="haunted/corridor/crepe_mirror", merge=True),
    "haunted_corridor_picture": prop(frame(.5, .64) + [tube([[-.2, .37, .006], [0, .56, .004], [.2, .37, .006]], .002, BRASS), sph(.02, .02, .02, 0, .55, .008, BRASS, sides=8), b(.16, .035, .006, 0, -.372, .037, BRASS, r=.002)], script="haunted/corridor/walk_picture", merge=True),
    "haunted_corridor_table": prop(round_table() + book(.02, .72, .02, 25, "book_red") + [lathe([[0, 0], [.05, .004], [.06, .02], [.055, .02], [.045, .008], [0, .006]], -.1, .72, -.06, "haunted_silver", sides=16)], merge=True),
    "haunted_corridor_chair": prop(hall_chair(), merge=True, seats=[{"at": [0, .49, 0], "size": [.5, 1.2, .5]}]),
    "haunted_corridor_seat": prop(window_seat(), merge=True, seats=[{"at": [0, .52, .26], "size": [1.7, .9, .6]}]),
    "haunted_corridor_fern": prop(fern_stand(), merge=True),
    "haunted_corridor_umbrellas": prop(umbrella_stand(), merge=True),
    "haunted_corridor_pegs": prop(pegs() + coat(-.4, "#1b1a20 r0.95") + coat(0, "#3a2a24 r0.95", .8), merge=True),
    "haunted_corridor_broom": prop(broom(), merge=True),
    "haunted_corridor_bucket": prop(bucket(), merge=True),
    "haunted_corridor_trunk": prop(trunk(), merge=True, seats=[{"at": [0, .5, 0], "size": [.95, .8, .5]}]),
    "haunted_corridor_sheeted": prop(sheeted(), merge=True, script="haunted/corridor/sheeted"),
    # The parts of the long walk that only stand there while it lasts.
    "haunted_corridor_walk": prop([b(.13, .16, .012, 0, 1.42, .006, BRASS, r=.004), lathe([[0, 0], [.02, 0], [.03, .012], [.012, .02], [0, .02]], 0, 1.49, .012, BRASS, turn=[90, 0, 0])], script="haunted/corridor/walk", merge=True),
    "haunted_corridor_end": prop([s(2.4, 2.8, .1, 0, 0, 0, GREEN), b(2.4, .18, .03, 0, 0, .06, WOOD), b(2.4, .85, .012, 0, .18, .055, WOOD), b(2.4, .05, .06, 0, 1.0, .07, WOOD), b(2.4, .12, .08, 0, 2.68, .08, WOOD)] + [b(.09, .82, .026, x, .18, .06, WOOD) for x in (-1.1, -.55, 0, .55, 1.1)], merge=True),
    "haunted_corridor_papered": prop([b(1.36, 2.4, .11, 0, 0, .055, GREEN), sph(.09, .09, .07, .4, .82, .11, GREEN, sides=14), hit(1.36, 2.4, .11, 0, 0, .055), b(1.36, .18, .03, 0, 0, .12, WOOD)], merge=True),
    "haunted_corridor_phone": prop([lathe([[0, 0], [.062, 0], [.064, .012], [.05, .025], [.018, .04], [.013, .06], [.012, .21], [.02, .235], [0, .24]], 0, 0, 0, "#121114 r0.3", sides=20), lathe([[0, 0], [.012, 0], [.03, .035], [.032, .045], [.024, .045], [0, .02]], 0, .235, .01, "#121114 r0.3", turn=[70, 0, 0], sides=16), tube([[0, .19, 0], [.03, .2, 0], [.05, .235, 0], [.07, .235, 0]], .004, BRASS), cyl(.05, .004, 0, .024, .03, BRASS)], script="haunted/corridor/walk_phone", merge=True),
    "haunted_corridor_tea": prop(round_table(.27, .75) + [lathe([[0, 0], [.2, .002], [.24, 0], [.262, -.01], [.27, -.05], [.274, -.05], [.268, -.004], [.24, .006], [0, .006]], 0, .752, 0, "hotel_linen", sides=28),
        lathe([[0, 0], [.035, 0], [.07, .008], [.072, .011], [.035, .005], [0, .004]], -.05, .758, .06, "hotel_china", sides=20), lathe([[0, 0], [.018, 0], [.024, .008], [.036, .03], [.04, .05], [.037, .05], [.033, .03], [0, .006]], -.05, .763, .06, "hotel_china", sides=20),
        tube([[-.012, .806, .06], [.008, .8, .06], [.008, .785, .06], [-.016, .778, .06]], .0035, "hotel_china"), b(.1, .085, .002, .09, .757, .1, "#efe6d0 r0.9", turn=[-20, 0, 0]), b(.1, .085, .002, .09, .757, .07, "#efe6d0 r0.9", turn=[20, 0, 0]),
        b(.012, .003, .12, .03, .758, -.02, "haunted_silver", turn=[0, 70, 0])], script="haunted/corridor/walk_tea", merge=True),
    "haunted_corridor_chair_empty": prop([hit(.66, .5, .7, 0, .1, .05)], models=[model("wheelchair_01")], merge=False),
    "haunted_corridor_knocker": prop([], script="haunted/corridor/knocker"),
    "haunted_corridor_wheelchair": prop([hit(.66, .5, .7, 0, .1, .05), hit(.6, .5, .1, 0, .6, -.3)], script="haunted/corridor/wheelchair", models=[model("wheelchair_01")], merge=False),
    "haunted_corridor_watcher": prop([], script="haunted/corridor/watcher"),
}


def card(id, x, z, yaw, y, text): return P(id, "document", x, z, yaw, y=y, text="haunted_corridor/" + text, standing=True, fixed=True)


def picture(i, x, side, work, y=1.72): return P(f"corridor_picture_{i}", "haunted_corridor_picture", x, NORTH if side == "n" else SOUTH, 0 if side == "n" else 180, y=y, work=work)


def bracket(i, x, side, shines=False): return P(f"corridor_bracket_{i}", "haunted_house_bracket", x, NORTH if side == "n" else SOUTH, 0 if side == "n" else 180, y=1.86, **({"shines": True, "energy": 1.0} if shines else {}))


PLACED = on(UP,
    P("corridor_runner", "haunted_corridor_runner", 0, -6.25),
    P("corridor_breast", "haunted_corridor_breast", 0, SOUTH + .005, 180),
    # Gas: the four over against the doors give real light.
    *[bracket(f"s{i}", x, "s", True) for i, x in enumerate((-15, -5, 5, 15))],
    *[bracket(f"n{i}", x, "n") for i, x in enumerate((-10, 0, 10))], bracket("west", -18.4, "s"), bracket("east", 18.6, "n"),
    *[picture(f"n{i}", x, "n", w) for i, (x, w) in enumerate(((-12, "waugh"), (-8, "beard"), (-2, "stefanina"), (2, "count"), (8, "mandolin")))],
    *[picture(f"s{i}", x, "s", w) for i, (x, w) in enumerate(((-12.5, "sheet"), (-7.5, "draftsman"), (-2.5, "window"), (2.5, "thinking"), (7.5, "sheet")))],
    picture("east", 14.2, "n", "beard"), picture("far", 17.6, "s", "walk_0"), picture("west", -17.4, "n", "draftsman"),
    *[P(f"corridor_table_{i}", "haunted_corridor_table", x, -7.17, yaw) for i, (x, yaw) in enumerate(((-10, 0), (0, 0), (10, 0)))],
    *[P(f"corridor_chair_{i}", "haunted_corridor_chair", x, -5.37, 180) for i, x in enumerate((-6.4, 3.6))],
    P("corridor_walk", "haunted_corridor_walk", -18.9, NORTH),
    card("corridor_sign", -18.45, NORTH + .012, 0, 1.5, "walk_sign"), card("corridor_sign_east", 19.2, NORTH + .012, 0, 1.5, "other_end"),
    P("corridor_seat_west", "haunted_corridor_seat", -19.84, -6.25, 90), P("corridor_drapes_west", "hotel_curtains", -19.83, -6.25, 90, width=1.7, height=2.6, material=PLUM),
    P("corridor_drapes_east", "hotel_curtains", 19.83, -6.25, -90, width=1.7, height=2.6, material=PLUM),
    P("corridor_watcher", "haunted_corridor_watcher", 19.25, -6.25, 90),
    P("corridor_wheelchair", "haunted_corridor_wheelchair", 12.9, -6.6, -90),
    P("corridor_fern", "haunted_corridor_fern", 19.5, -5.35), P("corridor_umbrellas", "haunted_corridor_umbrellas", 12.75, -5.3),
    *[P(f"corridor_knocker_{i + 1}", "haunted_corridor_knocker", x, NORTH, number=i + 1) for i, x in enumerate((-15, -5, 5, 16.4))],
    # The servants' stair.
    P("corridor_stair_bracket", "haunted_house_bracket", 12.62, -8.15, -90, y=1.86), P("corridor_stair_pegs", "haunted_corridor_pegs", 10.385, -8.1, 90, y=1.75),
    P("corridor_stair_print", "haunted_corridor_picture", 12.62, -10.4, -90, y=1.9, work="walk_1"), P("corridor_stair_print_low", "haunted_corridor_picture", 12.62, -12.1, -90, y=1.9, work="waugh"),
    P("corridor_stair_rules", "document", 10.39, -8.95, 90, y=1.5, text="haunted_corridor/servants", standing=True, fixed=True),
    # The way up to the attic.
    P("corridor_attic_bracket", "haunted_house_bracket", 11.92, -2.9, -90, y=1.86), P("corridor_attic_trunk", "haunted_corridor_trunk", 11.62, -.9, -90),
    P("corridor_attic_sheeted", "haunted_corridor_sheeted", 11.45, .75), P("corridor_attic_broom", "haunted_corridor_broom", 11.84, -3.7, -90), P("corridor_attic_bucket", "haunted_corridor_bucket", 11.7, -4.2),
    P("corridor_attic_picture", "haunted_corridor_picture", 11.92, -1.9, -90, y=1.7, work="stefanina"),
    P("corridor_attic_note", "document", 10.3, 1.21, 180, y=1.5, text="haunted_corridor/attic", standing=True, fixed=True),
)
GAS = "#ffb469"
LIGHTS = on(UP,
    *[Lt(f"corridor_light_s{i}", x, -5.4, 2.0, e=.5, r=6.5, c=GAS, panel=False) for i, x in enumerate((-15, -5, 5, 15))],
    *[Lt(f"corridor_light_n{i}", x, -7.1, 2.0, e=.35, r=5, c=GAS, panel=False) for i, x in enumerate((-10, 0, 10))],
    Lt("corridor_light_west", -18.6, -5.4, 2.0, e=.4, r=5, c=GAS, panel=False), Lt("corridor_light_east", 18.6, -7.1, 2.0, e=.4, r=5, c=GAS, panel=False),
    Lt("corridor_light_stair", 12.2, -8.2, 2.1, e=.45, r=5.5, c=GAS, panel=False), Lt("corridor_light_attic", 11.6, -2.9, 2.1, e=.45, r=5.5, c=GAS, panel=False))
VIEWS = [
    {"name": "haunted_corridor_west", "level": 67, "at": [-17.8, 1.67, -6.25], "yaw": -90, "pitch": -3},
    {"name": "haunted_corridor_east", "level": 67, "at": [9.0, 1.67, -6.4], "yaw": 90, "pitch": -3},
]
