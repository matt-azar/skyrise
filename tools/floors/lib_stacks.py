"""The iron book stacks on both storeys: rows of cases, lights on timers, the sliding presses, the
book lift, the cart, Mr. Pym's corner and the range that is longer than the room.

Rows run east and west, and the main aisle runs north from the hall. The row north of an aisle has
its timer. `ROWS` and `HIGH_ROWS` are the middles of the rows; AISLES tells the lights where to hang.
"""
from lib_kit import *

DEEP = 0.28 # Of one side of a case
IRON_L, BRASS_L, IRON_FLAT, IRON_DARK = "lib_iron_loose", "lib_brass_loose", "#4a675d r0.6 m0.35", "#2c3d38 r0.65 m0.35"
PALE = "#6f9688 r0.55 m0.2"
LOW_TOP, HIGH_TOP = 4.08, 4.18


def top_of(shelves): return SHELF_FIRST + shelves * SHELF_STEP


def scroll(x, y, z, w, h, way, mat, axis="z", rad=.009):
    """A cast C, its back to the post. `way` is which way it opens."""
    pts = []
    for i in range(13): # Curls in at both ends
        a = math.radians(-205 + 410 * i / 12)
        r = .5 if abs(a) < 2.4 else .32
        pts.append([way * w * (.5 - r * math.cos(a)), h * (.5 + r * math.sin(a))])
    return tube([[px, py, 0] if axis == "x" else [0, py, px] for px, py in pts], rad, mat, x, y, z, sides=4)


def iron_end(x, side, deep, high, iron):
    """The end of a row: a plate with a raised border and an arched head, a rosette and a frame for the label."""
    out = side * .022
    q = [b(.022, high, deep, x, 0, 0, iron)]
    q += [b(.014, high - .1, .035, x + out, .05, sz * (deep / 2 - .03), iron) for sz in (-1, 1)]
    q += [b(.014, .035, deep - .06, x + out, y, 0, iron) for y in (.05, .92, 1.98)]
    q += [b(.03, .12, deep + .03, x, 0, 0, iron)]
    # A cast flower in the panel below, and a fan above, picked out in a paler green
    face, o = x + side * .011, side * .012
    q += [lathe([[.075, 0], [.078, .008], [.045, .018], [.022, .012], [.02, .028], [0, .032]], face + side * .016, .484, 0, PALE, sides=12, turn=[0, 0, -90 * side])]
    q += [tube([[o, .5 + .1 * math.cos(a), .085 * math.sin(a)], [o, .5 + .2 * math.cos(a) , .12 * math.sin(a) * 1.4], [o, .5 + .3 * math.cos(a), .62 * deep * math.sin(a) * .56]], .009, PALE, face, 0, 0, sides=4) for a in [math.radians(45 + 90 * i) for i in range(4)]]
    q += [tube([[o, 2.06, 0], [o, 2.06 + .33 * math.cos(a), .3 * math.sin(a)]], .009, PALE, face, 0, 0, sides=4) for a in [math.radians(d) for d in (-46, -23, 0, 23, 46)]]
    q += [tube([[o, 2.06 + .2 * math.cos(a), .2 * math.sin(a)] for a in [math.radians(-60 + 20 * i) for i in range(7)]], .009, PALE, face, 0, 0, sides=4)]
    # The brass frame. Its words come from the script.
    q += [b(.006, .19, .3, x + side * .032, 1.5, 0, BRASS if iron == IRON else BRASS_L), b(.008, .16, .27, x + side * .033, 1.515, 0, CARD)]
    return q


def iron_case(bays, shelves=7, sides=2, posts=None, iron=IRON, depth=DEEP, rail_at=None, **k):
    """An iron case for LibStacksCase, like case() in lib_kit. `posts` is the height of the floor its columns carry."""
    wide, top, deep = bays * BAY, top_of(shelves), depth * sides
    q = [hit(wide + .07, top + .1, deep, 0, 0, 0), b(wide, top, .012, 0, 0, 0 if sides == 2 else -depth / 2 + .006, IRON_DARK), b(wide, .1, deep - .04, 0, 0, 0, iron)]
    for i in range(1, bays):
        q.append(b(.03, top, deep - .01, (i - bays / 2) * BAY, 0, 0, iron))
    for i in range(shelves):
        q.append(b(wide, .014, deep - .02, 0, shelf_height(i) - .014, 0, iron))
        q += [b(wide, .03, .008, 0, shelf_height(i) - .03, sz * (deep / 2 - .008), iron) for sz in ((-1, 1) if sides == 2 else (1,))]
    q += [b(wide + .06, .04, deep, 0, top, 0, iron), b(wide + .1, .035, deep + .05, 0, top + .04, 0, iron, r=.01)]
    for side in (-1, 1):
        q += iron_end(side * (wide / 2 + .012), side, deep, top, iron)
    if posts:
        ends = [(i - bays / 2) * BAY for i in range(bays + 1)] if bays < 4 else [-wide / 2, 0, wide / 2]
        high = posts - top - .075
        for x in ends:
            x = max(-wide / 2 + .03, min(wide / 2 - .03, x))
            q.append(lathe([[.06, 0], [.06, .03], [.034, .06], [.03, high - .34], [.045, high - .32], [.032, high - .29], [.07, high - .16], [.075, high - .12], [0, high - .119]], x, top + .075, 0, iron, sides=8))
        q += [b(wide + .1, .14, .018, 0, posts - .16, 0, iron), b(wide + .1, .02, .11, 0, posts - .18, 0, iron), b(wide + .1, .02, .11, 0, posts - .02, 0, iron)]
        for i, x in enumerate(ends):
            q += [scroll(x, posts - .5, 0, .3, .3, way, iron, "x") for way in (-1, 1) if 0 < i + (way > 0) <= len(ends) - (way < 0) and not (i == 0 and way < 0) and not (i == len(ends) - 1 and way > 0)]
    if rail_at:
        z = depth / 2
        q += [tube([[-wide / 2, rail_at, z + .08], [wide / 2, rail_at, z + .08]], .014, BRASS)]
        q += [tube([[(i - bays / 2) * BAY, rail_at, z - .01], [(i - bays / 2) * BAY, rail_at, z + .08]], .01, BRASS, sides=6) for i in range(bays + 1)]
    return prop(q, script="lib/stacks_case", **k)


PROPS = {
    "lib_stacks_row": iron_case(3, posts=LOW_TOP), "lib_stacks_row_short": iron_case(2, posts=LOW_TOP), "lib_stacks_row_high": iron_case(2, posts=HIGH_TOP),
    "lib_stacks_wall_case": iron_case(4, 8, sides=1, depth=.34, rail_at=2.6), "lib_stacks_press_case": iron_case(3, iron=IRON_L, posts=None),
}
def add(id, boxes=None, script=None, **k): PROPS["lib_stacks_" + id] = prop(boxes, script=f"lib/stacks_{script}" if script else None, **k)


add("lights", script="lights")
add("ceiling", script="ceiling")

# --- The presses: rails in the floor, and a stop at each end. The cases are made by the script.
PRESS_RUN = 3.5
add("presses", [*[b(.05, .018, PRESS_RUN + .1, x, 0, 0, IRON) for x in (-1.5, 0, 1.5)], *[b(.12, .1, .06, x, 0, sz * (PRESS_RUN / 2 + .03), IRON) for x in (-1.5, 1.5) for sz in (-1, 1)]], script="presses")

# --- The book lift: an iron shaft against the wall, with a hatch.
W, D = .78, .52
add("lift", [hit(W + .16, 3.0, D, 0, 0, 0), hit(W + .16, 1.0, D, 0, 3.0, 0),
    b(W + .16, .84, D, 0, 0, 0, IRON), b(W + .16, LOW_TOP - 1.72, D, 0, 1.72, 0, IRON), *[b(.08, .88, D, sx * (W / 2 + .04), .84, 0, IRON) for sx in (-1, 1)], b(W, .88, .02, 0, .84, -D / 2 + .01, IRON_DARK),
    *[b(.03, 2.9, .03, sx * (W / 2 + .06), .06, D / 2 + .01, IRON, r=.008) for sx in (-1, 1)], *[b(W + .2, .05, .05, 0, y, D / 2 + .01, IRON, r=.012) for y in (.08, .78, 1.74, 2.92)],
    *[b(.012, 2.0, .03, x, 1.0, D / 2 + .004, BRASS) for x in (-W / 2 + .012, W / 2 - .012)],
    b(W + .24, .06, .16, 0, .8, D / 2 + .05, OAK, r=.012), lathe([[.1, 0], [.11, .01], [.06, .03], [.03, .02], [0, .04]], 0, 2.32, D / 2, IRON, sides=16, turn=[90, 0, 0]),
    *[scroll(sx * .14, 2.18, D / 2 + .015, .2, .3, sx, IRON, "x", .011) for sx in (-1, 1)],
    # A brass bell on a spring beside the hatch, and the hook for slips
    tube([[-.55, 1.98, .16], [-.55, 2.02, .24], [-.55, 1.97, .3]], .006, BRASS), b(.05, .09, .012, -.55, 1.93, .16, IRON), b(.14, .2, .02, .57, 1.16, .2, OAK), *[b(.09, .02, .012, .5, y, .186, IRON) for y in (1.2, 1.3)], b(.06, .02, .012, .57, 1.34, .216, BRASS)], script="lift")

# --- Sorting: the cart, the table and its lamp
add("cart", [hit(.94, .9, .5, 0, 0, 0), *[b(.92, .02, .24, 0, y, sz * .115, OAK, turn=[sz * 14, 0, 0]) for y in (.34, .74) for sz in (-1, 1)], *[b(.92, .13, .012, 0, y, 0, OAK) for y in (.36, .76)],
    *[b(.026, .98, .42, sx * .47, .12, 0, OAK, r=.01) for sx in (-1, 1)], *[b(.03, .05, .46, sx * .47, 1.08, 0, OAK_DARK, r=.012) for sx in (-1, 1)], b(.9, .03, .03, 0, .14, 0, IRON),
    *[cyl(.11, .03, sx * .42, .003, sz * .17, BLACK, turn=[0, 0, 90]) for sx in (-1, 1) for sz in (-1, 1)], *[b(.05, .06, .05, sx * .42, .09, sz * .17, IRON) for sx in (-1, 1) for sz in (-1, 1)],
    tube([[.5, 1.02, -.16], [.57, 1.03, -.14], [.57, 1.03, .14], [.5, 1.02, .16]], .012, BRASS)], script="cart")
def leg(x, z, h, w=.055): return [b(w, h, w, x, 0, z, OAK_DARK, r=.006), b(w + .016, .05, w + .016, x, .06, z, OAK_DARK, r=.008)]
def books(x, y, z, colors, w=.2, d=.14): # A pile, a little untidy
    q = []
    for i, c in enumerate(colors):
        turn = [0, (-6, 5, -2, 9, 3)[i % 5], 0]
        q += [b(w, .004, d, x, y, z, c + " r0.7", turn=turn), b(w - .008, .026, d - .008, x, y + .004, z + .003, PAPER, turn=turn), b(w, .004, d, x, y + .03, z, c + " r0.7", turn=turn), b(w, .034, .004, x, y, z - d / 2, c + " r0.7", turn=turn)]
        y += .034
    return q
add("table", [hit(1.6, .78, .8, 0, 0, 0), b(1.6, .035, .8, 0, .74, 0, OAK, r=.01), b(1.5, .1, .7, 0, .64, 0, OAK_DARK), *[q for x in (-.72, .72) for z in (-.33, .33) for q in leg(x, z, .74)],
    b(1.0, .003, .56, 0, .775, 0, LEATHER), *books(-.6, .776, -.22, ["#5a2a1f", "#34453f", "#8c7350"]), *books(.56, .776, -.24, ["#22355c", "#6e2a22", "#a08a62", "#3a2a20", "#54402c"]), *books(.62, .776, .12, ["#7a5a3a"]),
    # Marking things: paste pot, brush, labels, an ink pad
    lathe([[0, 0], [.035, 0], [.038, .05], [.03, .06], [.032, .07], [0, .07]], -.34, .776, -.2, "#e6e0cf r0.3", sides=16), cyl(.05, .008, -.34, .842, -.2, "#7a2a22 r0.5"), tube([[0, .06, 0], [.03, .17, -.02]], .004, WOOD_FLAT, -.34, .776, -.2),
    b(.1, .02, .07, .2, .776, -.24, "#20242c r0.5"), *[b(.045, .002, .03, .02 + .05 * i, .778, .08 + .035 * (i % 3), CARD, turn=[0, 9 * i, 0]) for i in range(5)]])
add("stool", [hit(.36, .43, .36, 0, 0, 0)], script="stool")
add("pan_lamp", [cyl(.012, 1.62, 0, 2.48, 0, BLACK), lathe([[.2, 0], [.205, .006], [.13, .08], [.05, .12], [.03, .17], [0, .175]], 0, 2.32, 0, "#3b5a4e r0.4 m0.2", sides=20), lathe([[0, .01], [.1, .06], [.19, .004], [.2, 0]], 0, 2.318, 0, "#efe6cf r0.5 g0.5", sides=20), sph(.075, .1, .075, 0, 2.3, 0, GLOW, 12)])

# --- Mr. Pym's corner
add("desk", [hit(1.5, .78, .72, 0, 0, 0), b(1.5, .035, .72, 0, .74, 0, OAK, r=.01), b(1.3, .003, .5, 0, .775, .04, LEATHER), *[b(.4, .66, .64, sx * .52, .07, 0, OAK) for sx in (-1, 1)], *[b(.42, .07, .66, sx * .52, 0, 0, OAK_DARK) for sx in (-1, 1)],
    # Pigeonholes along the back
    b(1.44, .02, .22, 0, 1.12, -.24, OAK), b(1.44, .36, .015, 0, .775, -.345, OAK_DARK), *[b(.014, .345, .21, x, .775, -.24, OAK) for x in (-.71, -.36, 0, .36, .71)], *[b(.35, .012, .2, x, .94, -.24, OAK) for x in (-.54, .54)],
    *[b(.012 + .004 * (i % 3), .1, .15, -.68 + i * .021, .955, -.25, [CARD, PAPER, "#c9b98c r0.95"][i % 3]) for i in range(14)], *[b(.27, .012, .16, .54, .776 + i * .013, -.25, [CARD, PAPER][i % 2], turn=[0, (i * 7) % 9 - 4, 0]) for i in range(7)],
    *[b(.24, .035, .14, -.18, .776 + .036 * i, -.25, c + " r0.7") for i, c in enumerate(["#34453f", "#6e2a22", "#22355c"])],
    # Ink, pens in a jar, a rack of rubber stamps and the green lamp
    lathe([[0, 0], [.03, 0], [.032, .035], [.014, .045], [.016, .055], [0, .055]], -.38, .778, -.06, "#1a2438 r0.15", sides=14), lathe([[0, 0], [.032, 0], [.036, .09], [.032, .09], [.03, .01], [0, .01]], .3, .778, -.08, "#cfc4a8 r0.4", sides=14),
    *[tube([[0, .01, 0], [dx, .19, dz]], .0035, c, .3, .778, -.08, sides=6) for dx, dz, c in ((.02, .01, WOOD_FLAT), (-.02, .015, "#7a2a22 r0.4"), (.005, -.022, BLACK))]], script="desk_drawers")
add("chair", [hit(.44, .46, .44, 0, 0, 0), hit(.44, 1.0, .08, 0, 0, -.2), b(.44, .035, .43, 0, .43, 0, OAK_DARK, r=.012), *[tube([[sx * .16, .43, sz * .16], [sx * .2, 0, sz * .2]], .017, OAK_DARK) for sx in (-1, 1) for sz in (-1, 1)],
    *[tube([[x, .46, -.18], [x * 1.12, .96, -.25]], .0095, OAK_DARK, sides=6) for x in (-.17, -.1, -.03, .03, .1, .17)], b(.48, .07, .024, 0, .94, -.252, OAK_DARK, r=.01), b(.4, .03, .38, 0, .465, .01, LEATHER, r=.012)], seats=[{"at": [0, .495, .02], "size": [.46, 1.0, .46]}])
add("spectacles", script="spectacles")
add("lamp", [lathe([[0, 0], [.09, 0], [.09, .012], [.03, .03], [.012, .05], [.01, .3], [.016, .31], [0, .312]], 0, 0, 0, BRASS, sides=20), tube([[0, .3, 0], [0, .38, 0], [0, .385, .07]], .007, BRASS)], script="lamp")
add("kettle", [b(.42, .16, .36, 0, 0, 0, OAK_DARK), b(.42, .16, .36, 0, .64, 0, OAK_DARK), b(.42, .48, .02, 0, .16, -.17, OAK_DARK), *[b(.04, .48, .36, sx * .19, .16, 0, OAK_DARK) for sx in (-1, 1)], *books(-.05, .16, 0, ["#6b7f73", "#8c7350"]), cyl(.1, .14, .09, .16, -.02, "#7a2a22 r0.4"), cyl(.104, .02, .09, .3, -.02, "#c39a4a r0.4 m0.6"), b(.46, .03, .4, 0, .8, 0, OAK, r=.008), hit(.44, .84, .38, 0, 0, 0), b(.34, .012, .3, 0, .83, 0, IRON), lathe([[.07, 0], [.075, .02], [.05, .035], [.04, .03], [0, .03]], -.02, .842, 0, IRON, sides=16),
    *[tube([[.03 * math.cos(a), .055, .03 * math.sin(a)], [.085 * math.cos(a), .055, .085 * math.sin(a)], [.095 * math.cos(a), 0, .095 * math.sin(a)]], .006, IRON, -.02, .842, 0, sides=5) for a in [math.radians(90 * i + 45) for i in range(4)]], tube([[.05, .855, 0], [.19, .86, 0], [.215, .6, 0], [.215, .1, -.1]], .009, BRASS)], script="kettle")
add("tube", [b(.16, .3, .02, 0, 1.38, 0, OAK, r=.008), tube([[0, 1.62, .03], [0, 1.9, .03], [0, 3.6, .03], [0, 4.0, .03]], .02, BRASS), *[cyl(.055, .03, 0, y, .03, BRASS) for y in (1.9, 2.9, 3.7)], lathe([[.02, 0], [.02, .03], [.03, .05], [.055, .09], [.058, .095], [.05, .09], [.022, .05], [0, .05]], 0, 1.5, .05, BRASS, sides=20, turn=[58, 0, 0])], script="tube")
add("window_seat", [hit(1.5, .44, .42, 0, 0, 0), b(1.5, .4, .4, 0, .03, 0, OAK), b(1.56, .035, .44, 0, .42, 0, OAK_DARK, r=.01), *[b(.42, .26, .01, x, .1, .2, OAK_DARK) for x in (-.48, 0, .48)], b(1.44, .07, .4, 0, .45, 0, LEATHER, r=.03),
    b(.36, .32, .12, -.52, .53, -.08, "#33508c r0.95", r=.05, turn=[-14, 0, 0]), *books(.56, .52, .02, ["#8c7350", "#2f3d36"])], seats=[{"at": [.02, .52, .03], "size": [1.1, 1.0, .5]}])
add("blind", [b(.84, .09, .09, 0, 3.38, .06, IRON, r=.03), *[b(.03, .06, .1, sx * .41, 3.4, .05, BRASS) for sx in (-1, 1)]], script="blind")
add("trap", [b(.055, .009, .1, 0, 0, 0, "#b08a58 r0.8")], script="trap")
add("dust", [hit(1.2, .8, .62, 0, 0, 0), b(1.2, .04, .62, 0, .76, 0, OAK_DARK, r=.012), b(1.1, .1, .52, 0, .66, 0, OAK_DARK), *[q for x in (-.52, .52) for z in (-.24, .24) for q in leg(x, z, .76)]], script="dust")
add("carrel", [hit(.98, .76, .56, 0, 0, 0), hit(.04, 1.36, .6, -.5, 0, 0), b(.98, .03, .56, 0, .73, 0, OAK, r=.008), b(.86, .003, .42, 0, .76, .02, LEATHER), b(.98, .62, .02, 0, .74, -.28, OAK), b(.98, .02, .2, 0, 1.14, -.19, OAK), *[b(.03, 1.36, .6, sx * .5, 0, 0, OAK) for sx in (-1, 1)], *[b(.045, .05, .64, sx * .5, 1.36, 0, OAK_DARK, r=.012) for sx in (-1, 1)],
    *[b(.035 + .006 * (i % 3), .2 + .02 * (i % 4), .15, -.44 + i * .047, 1.16, -.19, c + " r0.7") for i, c in enumerate(["#5a2a1f", "#3a2a20", "#34453f", "#8c7350", "#22355c", "#6b3a25", "#54402c"])]])

# --- The range that is longer than the room. The script makes what repeats.
LONG, LONG_WIDE = 13.8, 1.78
add("long", [hit(.33, 2.8, LONG, -LONG_WIDE / 2 + .165, 0, -LONG / 2), hit(.33, 2.8, LONG, LONG_WIDE / 2 - .165, 0, -LONG / 2), hit(LONG_WIDE, .1, LONG, 0, 2.8, -LONG / 2),
    # Seen from the room: its back, and the front of it
    b(.02, 2.9, LONG, LONG_WIDE / 2, 0, -LONG / 2, IRON), *[b(.045, 2.8, .09, LONG_WIDE / 2 + .02, .05, -.1 - 1.36 * i, IRON, r=.01) for i in range(11)], *[q for i in range(10) for q in (lathe([[.13, 0], [.135, .01], [.08, .028], [.04, .016], [.035, .04], [0, .045]], LONG_WIDE / 2 + .03, 1.42, -.78 - 1.36 * i, PALE, sides=14, turn=[0, 0, -90]), *[tube([[0, .16 * math.cos(a), .16 * math.sin(a)], [0, .4 * math.cos(a), .52 * math.sin(a)]], .011, PALE, LONG_WIDE / 2 + .016, 1.445, -.78 - 1.36 * i, sides=4) for a in [math.radians(45 + 90 * k) for k in range(4)]])], *[b(.025, .05, LONG, LONG_WIDE / 2 + .018, y, -LONG / 2, IRON) for y in (.05, .95, 1.95, 2.83)],
    b(LONG_WIDE + .04, .05, LONG, 0, 2.9, -LONG / 2, IRON),
    *[b(.36, 2.9, .03, sx * (LONG_WIDE / 2 - .18), 0, .015, IRON) for sx in (-1, 1)], *[b(.05, 2.9, .05, sx * (LONG_WIDE / 2 - .37), 0, .03, IRON, r=.012) for sx in (-1, 1)], b(LONG_WIDE + .1, .3, .05, 0, 2.62, .03, IRON), b(LONG_WIDE + .16, .05, .1, 0, 2.92, .04, IRON, r=.012),
    *[scroll(sx * .53, 2.3, .03, .3, .3, -sx, IRON, "x", .012) for sx in (-1, 1)], b(.62, .16, .008, 0, 2.7, .058, BRASS), b(.58, .13, .008, 0, 2.715, .06, CARD)], script="long")

# --- The plan
WEST_LOW, EAST_LOW, WEST_HIGH, EAST_HIGH = -16.62, -11.98, -15.76, -11.98
STEP = 1.72
ROWS_WEST = [-3.1 - STEP * i for i in range(5)]
ROWS_EAST = [-1.5, -3.22, -4.94, -9.98, -11.7]
ROWS_HIGH_WEST = [-1.5 - STEP * i for i in range(7)]
ROWS_HIGH_EAST = [z for i, z in enumerate(ROWS_HIGH_WEST) if i != 4]
PRESSES_Z = -13.06
SAYS = ["Annual reports, bound", "Proceedings, 1871–1888", "Duplicates", "Reports of committees", "Sermons, unopened", "Almanacs", "Gifts. Not yet looked at", "Catalogs of other libraries", "Bound newspapers", "Withdrawn. Not forgotten",
    "City directories", "Folios, laid flat", "Transactions, incomplete", "Transactions, the rest", "Grammars", "Timetables, expired", "Seed catalogs", "Railway surveys", "Tide tables", "Tables of interest", "Telephone books", "Books about books", "Unsigned", "Not lent"]
REAL_LOW = {("w", 1): 1, ("e", 2): 2}
REAL_HIGH = {("w", 1): 1, ("e", 2): 2, ("w", 4): 3, ("e", 4): 4}


def place():
    low, high, n = [], [], 0
    def rows(out, storey, side, kind, x, centers, bays, real):
        nonlocal n
        for i, z in enumerate(centers):
            which = real.get((side, i))
            name = f"stacks_{'high' if storey else 'low'}_{which or side + str(i + 1)}"
            out.append(P(name, kind, x, z, bays=bays, shelves=7, depth=DEEP, sides=2, number=40 + n, **({"case_id": name} if which else {"says": SAYS[n % len(SAYS)], "full": [1.0, .93, .86, 1.0][n % 4]})))
            n += 1
    rows(low, 0, "w", "lib_stacks_row", WEST_LOW, ROWS_WEST, 3, REAL_LOW)
    rows(low, 0, "e", "lib_stacks_row_short", EAST_LOW, ROWS_EAST, 2, REAL_LOW)
    rows(high, 1, "w", "lib_stacks_row_high", WEST_HIGH, ROWS_HIGH_WEST, 2, REAL_HIGH)
    rows(high, 1, "e", "lib_stacks_row_high", EAST_HIGH, ROWS_HIGH_EAST, 2, REAL_HIGH)
    low += [
        P("stacks_low_3", "lib_stacks_wall_case", -10.64, -14.66, bays=4, shelves=8, depth=.34, sides=1, case_id="stacks_low_3", number=33, high_every=3),
        P("stacks_ladder", "lib_core_ladder", -10.64, -14.66, reach=1.75, start=1.2),
        P("stacks_presses", "lib_stacks_presses", WEST_LOW, PRESSES_Z),
        P("stacks_lights_low", "lib_stacks_lights", 0, 0, ceiling=LOW_TOP, aisles=[[WEST_LOW, z + STEP / 2, 3, 1] for z in ROWS_WEST] + [[EAST_LOW, z + STEP / 2, 2, -1] for z in ROWS_EAST]),
        P("stacks_ceiling", "lib_stacks_ceiling", -14, -6.85),
        P("stacks_lift", "lib_stacks_lift", -11.35, .93, 180), P("stacks_cart", "lib_stacks_cart", -12.55, -6.35, 0), P("stacks_table", "lib_stacks_table", -11.55, -7.9, 90),
        P("stacks_table_lamp", "lib_stacks_pan_lamp", -11.55, -7.9), P("stacks_stool_low", "lib_stacks_stool", -11.2, -13.2),
        P("stacks_desk", "lib_stacks_desk", -17.35, .78, 180), P("stacks_chair", "lib_stacks_chair", -17.35, .12), P("stacks_desk_lamp", "lib_stacks_lamp", -16.75, .72, 160, y=.777), P("stacks_spectacles", "lib_stacks_spectacles", -17.2, .55, 195, y=.778),
        P("stacks_kettle", "lib_stacks_kettle", -18.75, .95, 180), P("stacks_tube", "lib_stacks_tube", -16.0, 1.19, 180), P("stacks_window_seat", "lib_stacks_window_seat", -19.62, -1.95, 90),
        *[P(f"stacks_blind_{i + 1}", "lib_stacks_blind", -19.85, z, 90, drawn=d) for i, (z, d) in enumerate(zip((-11.75, -9.3, -6.85, -4.4, -1.95), (1, 1, 1, 1, 0)))],
        P("stacks_trap", "lib_stacks_trap", -9.02, -1.15, 70),
        P("stacks_marks", "document", -17.62, .5, 184, y=.779, text="lib_stacks/marks"), P("stacks_corrections", "document", -17.02, .62, 172, y=.778, text="lib_stacks/corrections"),
        P("stacks_sort_note", "document", -11.5, -7.6, 80, y=.781, text="lib_stacks/cart"),
        P("stacks_lift_note", "document", -10.2, 1.185, 180, y=1.5, standing=True, fixed=True, text="lib_stacks/lift"), P("stacks_press_note", "document", -14.87, -10.9, 90, y=1.5, standing=True, fixed=True, text="lib_stacks/presses"),
        P("stacks_trap_note", "document", -9.08, -1.4, 95, y=.003, text="lib_stacks/trap"),
        P("stacks_timer_note", "document", -15.2, 1.185, 180, y=1.45, standing=True, fixed=True, text="lib_stacks/timers"),
    ]
    high += [
        P("stacks_lights_high", "lib_stacks_lights", 0, 0, ceiling=HIGH_TOP, aisles=[[WEST_HIGH, z + STEP / 2, 2, 1] for z in ROWS_HIGH_WEST[1:]] + [[EAST_HIGH, z + STEP / 2, 2, -1] for z in ROWS_HIGH_EAST[1:]]),
        P("stacks_long", "lib_stacks_long", -18.93, -1.0), P("stacks_long_note", "document", -17.62, 1.185, 180, y=1.5, standing=True, fixed=True, text="lib_stacks/long"),
        P("stacks_dust", "lib_stacks_dust", -12.0, -8.4, 0), P("stacks_stool_high", "lib_stacks_stool", -11.0, -7.7), P("stacks_stool_far", "lib_stacks_stool", -13.9, -13.4),
        *[P(f"stacks_carrel_{i + 1}", "lib_stacks_carrel", -16.9 + i * 1.6, -14.54) for i in range(5)], *[P(f"stacks_carrel_chair_{i + 1}", "lib_stacks_chair", -16.9 + i * 1.6 + (.05, -.08, .02, .1, -.04)[i], -13.98, 180 + (6, -9, 3, 24, -4)[i]) for i in range(5)],
        *[P(f"stacks_carrel_lamp_{i + 1}", "lib_stacks_lamp", -16.6 + i * 1.6, -14.6, y=.763, on=i in (1, 3)) for i in range(5)],
        P("stacks_carrel_note", "document", -12.15, -14.42, 8, y=.766, text="lib_stacks/carrel"),
    ]
    return {"props": on(LOW, *low) + on(HIGH, *high), "lights": on(LOW, glow("stacks_sorting", -11.55, -7.9, 2.2, .8, 4), glow("stacks_pym", -17.0, .4, 1.9, .6, 3.5), glow("stacks_lift_light", -11.6, .1, 3.2, .5, 3.5), glow("stacks_low_main", -14.0, -4.2, 3.3, .35, 4.5, COLD, rep=(1, 2, 1, -4.2)))
        + on(HIGH, glow("stacks_carrels", -15.2, -13.9, 1.9, .4, 3.5, rep=(2, 1, 3.2, 1)), glow("stacks_high_main", -13.85, -4.2, 3.5, .35, 4.5, COLD, rep=(1, 2, 1, -4.2)), glow("stacks_stair", -10.2, -7.2, 3.4, .5, 4))}


def view(name, level, x, z, yaw, pitch=0, y=1.6, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
VIEWS = [
    view("door", 28, -14, 1.0, 0), view("row", 28, -14.2, -1.6, 35), view("aisle", 28, -14.9, -5.7, 90), view("end", 28, -13.7, -4.4, 60), view("corner", 28, -15.6, -1.9, 140, -10), view("desk", 28, -17.4, -.5, 180, -28), view("lift", 28, -11.9, -.9, 195, -4),
    view("sorting", 28, -9.6, -6.0, 45, -14), view("cart", 28, -13.3, -5.5, 330, -28), view("aisle_w3", 28, -16.6, -4.0, 180, 0), view("presses", 28, -14.0, -11.9, 90, -4), view("ladder", 28, -9.0, -12.5, 50), view("stair", 28, -10.1, .8, 335, 4), view("up", 28, -14, -7.4, 10, 50), view("seat", 28, -17.6, -1.4, 100, -8), view("trap", 28, -9.95, -1.2, 270, -50, 1.1),
    view("high_door", 29, -14, 1.0, 0), view("long", 29, -18.3, .8, 15), view("long_in", 29, -18.93, -5.6, 0), view("carrels", 29, -14.0, -12.6, 45, -10), view("dust", 29, -12.0, -7.4, 0, -40), view("high_stair", 29, -10.0, -9.2, 200, -6), view("high_aisle", 29, -14.4, -2.4, 90),
]
