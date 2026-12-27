"""The song school (77), the chained library (78), the north gallery and the high passages of the cathedral.

Run cathedral.py, not this. Scripts are in game/props/cathedral/school_*.gd. Things that stand against a
wall have the wall at their z = 0 and face +Z. The instruments come from tools/cathedral/school_models.py, the leaves
of the chained books from school_manuscripts.py, the scribe's page from school_page.py and the pictures from
school_pictures.py. The statues are scans, fetched with tools/assets/find_model.py.
"""
from cathedral_kit import *

G, C = GALLERIES, CLERESTORY
SCRIPTS = "cathedral/school_"
OLDOAK, FELT, BLACKBOARD, CHALK = "#4a3322 r0.6", "#1f2f63 r1", "#22302c r0.85", "#e9e7dc r0.95"
SHELL = "#b08a4c r0.42 m0.55" # Bronze that still shows in the dim passage.
VELVET = "#24407f r0.95" # The accent as paint, because the cobalt cloth goes black in these rooms.
CREAM, WORN = "#c9bfa6 r0.8", "#a58a60 r0.55"
PROPS = {}


def add(name, boxes=None, script=None, **k): PROPS["cathedral_school_" + name] = prop(boxes, script=script and SCRIPTS + script, **k)
def glb(file, only, x=0, y=0, z=0, turn=None, scale=None):
    return {"scene": f"res://art/models/cathedral_school/{file}.glb", "at": [rn(x), rn(y), rn(z)], "only": [only], **({"turn": turn} if turn else {}), **({"scale": scale} if scale else {})}
def turned(x, z, h, w=.055, m=OAK, y=0):
    """A turned leg."""
    return lathe([[0, 0], [w * .5, 0], [w * .62, .02], [w * .62, .05], [w * .38, .08], [w * .5, h * .3], [w * .62, h * .55], [w * .4, h * .74], [w * .62, h * .8], [w * .62, h], [0, h]], x, y, z, m, sides=12)
def arch_panel(w, h, x, y, z, m=OLDOAK, d=.02):
    """A pointed panel, like tracery on oak."""
    return prism(pointed_outline(w / 2, h - w * .8, w * .8, 0, 5), d, x, y, z, m)
def sconce(x, y, z): # A candle in a bracket
    return [b(.05, .12, .012, x, y - .06, z + .006, IRON), tube([[x, y - .03, z + .01], [x, y - .05, z + .07], [x, y, z + .11]], .006, IRON, sides=6), lathe([[0, 0], [.03, .0], [.036, .012], [.03, .012], [0, .006]], x, y, z + .11, BRASS, 12),
            cyl(.022, .11, x, y + .006, z + .11, WAX), lathe([[0, 0], [.007, .008], [.005, .024], [0, .04]], x, y + .12, z + .11, FLAME, 8)]


# --- The song school ----------------------------------------------------------------------------

def dado(long, high=1.02):
    """Oak panels along a wall."""
    n = max(1, round(long / .52))
    w = long / n
    q = [b(long, high - .07, .022, 0, 0, .011, OAK), b(long, .15, .04, 0, 0, .02, OLDOAK), b(long, .02, .05, 0, .15, .025, OLDOAK), b(long, .06, .055, 0, high - .06, .0275, OLDOAK, r=.012), b(long, .025, .03, 0, high - .1, .02, OLDOAK)]
    q += [b(.055, high - .25, .036, -long / 2 + i * w + (.0275 if i == 0 else -.0275 if i == n else 0), .15, .018, OLDOAK) for i in range(n + 1)]
    q += [arch_panel(w - .16, high - .36, -long / 2 + (i + .5) * w, .2, .026, OAK, .012) for i in range(n)]
    return q


for name, long in (("south", 15.8), ("north", 15.8), ("west_a", 4.2), ("west_b", 4.3), ("east_a", 5.2), ("east_b", 3.3)):
    add("dado_" + name, dado(long))

W, LOW, HIGH = 3.0, .98, 1.32 # The board's width, where it starts and how high it is. board.gd uses the same numbers.
add("board", [s(W + .16, HIGH + .16, .05, 0, LOW - .08, .055, OLDOAK), b(W, HIGH, .012, 0, LOW, .083, BLACKBOARD), b(W + .2, .03, .11, 0, LOW - .1, .1, OAK, r=.008), b(W + .24, .06, .1, 0, LOW + HIGH + .08, .06, OAK, r=.015),
    b(.15, .035, .055, 1.2, LOW - .07, .12, "#8b2f2a r0.9", r=.006), b(.15, .018, .055, 1.2, LOW - .035, .12, OAK), *[cyl(.011, .07 - i * .012, -1.1 + i * .06, LOW - .064, .12, CHALK, turn=[0, i * 20, 90]) for i in range(4)],
    *[arch_panel(.22, .2, x, LOW + HIGH + .13, .06, OAK, .05) for x in (-.9, 0, .9)]], script="board")

add("bench", [s(2.1, .045, .36, 0, .43, 0, OAK, r=.012), b(1.9, .1, .025, 0, .33, .12, OLDOAK), b(1.9, .1, .025, 0, .33, -.12, OLDOAK), *[prism([[-.17, 0], [-.10, 0], [-.05, .08], [.05, .08], [.10, 0], [.17, 0], [.13, .2], [.16, .43], [-.16, .43], [-.13, .2]], .05, x, 0, 0, OAK, turn=[0, 90, 0]) for x in (-.88, .88)],
    b(1.7, .05, .03, 0, .1, 0, OLDOAK), b(.4, .003, .26, -.5, .474, 0, WORN), b(.4, .003, .26, .5, .474, 0, WORN)], seats=[{"at": [x, .478, 0], "size": [.6, 1.0, .5]} for x in (-.65, 0, .65)])

def stand_boxes(): # A music stand of iron and oak
    return [lathe([[0, 0], [.05, 0], [.045, .03], [.018, .05], [.014, .5], [.02, .52], [.012, .54], [.011, 1.02], [0, 1.02]], 0, .05, 0, IRON_MAT, 10), *[tube([[0, .1, 0], [.13 * math.cos(a), .08, .13 * math.sin(a)], [.23 * math.cos(a), .01, .23 * math.sin(a)]], .011, IRON_MAT, sides=6) for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)], hit(.3, 1.2, .3, 0, 0, 0)]
add("stand", stand_boxes(), script="stand")

add("stove", [s(1.15, .05, 1.0, 0, 0, .5, SLATE), b(.62, .06, .56, 0, .24, .45, IRON_MAT), *[lathe([[0, 0], [.04, 0], [.03, .04], [.022, .12], [.04, .19], [0, .19]], x, .05, z, IRON_MAT, 10) for x in (-.24, .24) for z in (.26, .64)],
    b(.56, .52, .05, 0, .3, .22, IRON_MAT), b(.05, .52, .5, -.27, .3, .45, IRON_MAT), b(.05, .52, .5, .27, .3, .45, IRON_MAT), b(.56, .07, .05, 0, .75, .69, IRON_MAT), b(.12, .38, .05, -.22, .37, .69, IRON_MAT), b(.12, .38, .05, .22, .37, .69, IRON_MAT), b(.56, .07, .05, 0, .3, .69, IRON_MAT),
    b(.66, .05, .6, 0, .82, .45, IRON_MAT, r=.012), b(.7, .025, .16, 0, .29, .76, IRON_MAT, r=.006), *[arch_panel(.13, .34, s_ * .296, .38, z, IRON, .012) | {"turn": [0, 90, 0]} for s_ in (-1, 1) for z in (.33, .57)],
    cyl(.15, 3.24, 0, .87, .34, IRON_MAT), lathe([[.075, 0], [.1, 0], [.1, .04], [.075, .05]], 0, .87, .34, IRON), lathe([[.075, 0], [.09, 0], [.09, .04], [.075, .04]], 0, 2.2, .34, IRON), lathe([[0, 0], [.16, 0], [.16, .02], [0, .02]], 0, 4.08, .34, IRON),
    lathe([[0, 0], [.085, 0], [.1, .04], [.085, .11], [.04, .14], [.012, .145], [.016, .165], [0, .17]], .16, .87, .58, "#3b4a63 r0.35", 18), tube([[.235, .92, .6], [.29, .95, .61], [.31, 1.0, .61]], .011, "#3b4a63 r0.35"), tube([[.08, .95, .58], [.09, 1.07, .58], [.16, 1.1, .58], [.23, 1.07, .58], [.24, .95, .58]], .006, IRON),
    # The scuttle, and gloves drying on the pipe's rail
    lathe([[0, 0], [.11, 0], [.16, .24], [.15, .24], [.1, .02], [0, .02]], .48, .05, .28, IRON, 16), *[sph(.09, .07, .08, .48 + x, .2 + y, .28 + z, "#101012 r0.7", 8) for x, y, z in ((-.05, .02, 0), (.05, .03, .03), (0, .05, -.05), (.01, .06, .04))],
    hit(.66, 1.0, .66, 0, 0, .45), hit(.18, 3.2, .18, 0, .9, .34)], script="stove")

add("chair", [hit(.42, .46, .4, 0, 0, 0), hit(.42, .5, .06, 0, .46, -.2)], models=[made_of("chair_oak")],
    seats=[{"at": [0, .475, .02], "size": [.5, 1.0, .5]}])

add("desk", [s(1.5, .045, .74, 0, .75, 0, OAK, r=.01), *[s(.4, .62, .62, x, .1, 0, OAK) for x in (-.5, .5)], *[b(.42, .1, .64, x, 0, 0, OLDOAK) for x in (-.5, .5)], b(.6, .1, .6, 0, .65, 0, OAK), *[b(.34, .15, .015, x, y, -.315, OLDOAK) for x in (-.5, .5) for y in (.15, .34, .53)], *[sph(.025, .025, .025, x, y + .065, -.33, BRASS, 8) for x in (-.5, .5) for y in (.15, .34, .53)],
    b(1.44, .56, .015, 0, .12, .30, OLDOAK), b(.62, .004, .42, 0, .796, -.08, "#24457a r0.9"), lathe([[0, 0], [.04, 0], [.045, .02], [.04, .05], [.02, .055], [0, .05]], -.36, .795, .24, "#22242a r0.2", 14)], script="desk")

bells = 8
add("bell_table", [s(2.5, .05, .62, 0, .8, 0, OAK), *[turned(x, z, .8, .07) for x in (-1.16, 1.16) for z in (-.23, .23)], b(2.4, .05, .04, 0, .12, 0, OLDOAK), b(2.56, .008, .68, 0, .85, 0, VELVET), b(2.56, .24, .008, 0, .615, .342, VELVET), b(2.56, .02, .012, 0, .62, .346, GILT), b(2.56, .24, .008, 0, .615, -.342, VELVET),
    *[b(.008, .24, .68, x, .615, 0, VELVET) for x in (-1.28, 1.28)], b(.46, .02, .1, 0, .858, -.2, OAK), b(.5, .4, .014, 0, .875, -.235, OAK, turn=[-14, 0, 0]), hit(2.4, .8, .5, 0, 0, 0)], script="bells")

shelf_w, shelf_n = 3.2, 5
add("partbooks", [s(shelf_w + .1, .1, .36, 0, 0, .18, OLDOAK), *[s(.045, 2.15, .34, (i - 1) * shelf_w / 2, 0, .17, OAK) for i in range(3)], *[b(shelf_w, .028, .32, 0, .1 + i * .4, .17, OAK) for i in range(shelf_n)], b(shelf_w, 2.1, .015, 0, .05, .012, OLDOAK), b(shelf_w + .14, .07, .4, 0, 2.13, .19, OAK, r=.018), *[arch_panel(.3, .16, x, 2.2, .2, OLDOAK, .03) for x in (-1.2, -.4, .4, 1.2)], hit(shelf_w, 2.1, .32, 0, 0, .17)],
    script="shelf", )

add("pegs", [b(2.7, .11, .025, 0, 1.72, .013, OAK), b(2.8, .03, .2, 0, 1.92, .1, OAK, r=.008), *[b(.03, .12, .14, x, 1.8, .07, OLDOAK) for x in (-1.3, 0, 1.3)], *[tube([[x, 1.77, .02], [x, 1.765, .07], [x, 1.80, .09]], .008, IRON, sides=6) for x in (-1.13, -.68, -.23, .23, .68, 1.13)]], script="robes")

add("marks", [b(.74, 1.5, .03, .29, .42, .015, "#b59f78 r0.7"), b(.02, 1.5, .036, -.09, .42, .018, OAK), b(.02, 1.5, .036, .67, .42, .018, OAK), b(.8, .03, .045, .29, 1.92, .02, OAK), b(.8, .03, .045, .29, .4, .02, OAK), b(.7, 1.4, .04, .29, .47, -.02, OLDOAK)], script="marks")

add("ring", [ # A hanging ring of candles
    tube([[.55 * math.cos(math.radians(a)), 0, .55 * math.sin(math.radians(a))] for a in range(0, 361, 15)], .018, IRON_MAT, y=0, sides=8), *[tube([[.55 * math.cos(a), .01, .55 * math.sin(a)], [0, .62, 0]], .006, IRON, sides=5) for a in (0, math.pi / 2, math.pi, math.pi * 1.5)], cyl(.02, .9, 0, .6, 0, IRON),
    *[q for i in range(8) for x, z in [(.55 * math.cos(i * math.pi / 4 + .39), .55 * math.sin(i * math.pi / 4 + .39))] for q in (lathe([[0, 0], [.035, 0], [.042, .015], [0, .012]], x, .015, z, BRASS, 10), cyl(.026, .11 - (i * 5 % 4) * .012, x, .025, z, WAX), lathe([[0, 0], [.008, .009], [.005, .026], [0, .044]], x, .137 - (i * 5 % 4) * .012, z, FLAME, 8))]])
add("sconce", sconce(0, 0, 0))
PROPS["cathedral_school_piano"] = prop(scene="res://game/music/upright_piano.tscn")

# --- The library ----------------------------------------------------------------------------------

PRESS = 2.9 # Long, and its shelves as shelf.gd fills them
def press():
    q = [s(PRESS, .12, .72, 0, 0, 0, OLDOAK), hit(PRESS, 2.3, .62, 0, 0, 0)]
    for x in (-PRESS / 2, 0, PRESS / 2):
        q += [b(.05, 2.25, .5, x, 0, 0, OAK)]
    for x in (-PRESS / 2, PRESS / 2): # The ends: a panel, a card and a poppy head
        way = 1 if x > 0 else -1
        q += [b(.05, .98, 1.16, x, 0, 0, OAK), prism(pointed_outline(.18, .8, .3, 0, 6), .02, x + way * .035, 1.15, 0, OLDOAK, turn=[0, 90, 0]), prism(pointed_outline(.14, .4, .22, 0, 6), .02, x + way * .03, .25, -.3, OLDOAK, turn=[0, 90, 0]), prism(pointed_outline(.14, .4, .22, 0, 6), .02, x + way * .03, .25, .3, OLDOAK, turn=[0, 90, 0]),
              lathe([[0, 0], [.05, 0], [.055, .03], [.03, .06], [.05, .1], [.07, .15], [.05, .21], [.015, .26], [0, .3]], x, 2.36, 0, OAK, 14)]
    q += [b(PRESS + .12, .08, .62, 0, 2.27, 0, OAK, r=.02), b(PRESS, .03, .52, 0, .5, 0, OAK), b(PRESS, .03, .5, 0, 1.28, 0, OAK), b(PRESS, .03, .5, 0, 1.74, 0, OAK), b(PRESS, 2.2, .02, 0, .1, 0, OLDOAK)]
    for side in (-1, 1):
        q += [b(PRESS - .06, .03, .42, 0, .97, side * .415, OAK, turn=[side * 24, 0, 0]), b(PRESS - .06, .045, .025, 0, .90, side * .612, OLDOAK, turn=[side * 24, 0, 0]), b(PRESS - .06, .09, .03, 0, .82, side * .56, OLDOAK), hit(PRESS, .95, .3, 0, 0, side * .44),
              tube([[-PRESS / 2, 1.245, side * .272], [PRESS / 2, 1.245, side * .272]], .007, IRON, sides=6), tube([[-PRESS / 2, 1.70, side * .272], [PRESS / 2, 1.70, side * .272]], .007, IRON, sides=6)]
    return q
add("press", press(), script="shelf")
add("book", script="book")
add("gone", [], script="gone")

BAYS_WIDE, BAYS_N, SECRET = 1.2, 11, 7 # shelf.gd and secret.gd use the same numbers
def cases():
    long = BAYS_WIDE * BAYS_N
    q = [b(long + .08, .1, .54, 0, 0, .27, OLDOAK), b(long, 3.3, .015, 0, 0, .008, OLDOAK), b(long + .16, .1, .62, 0, 3.3, .3, OAK, r=.025), b(long + .1, .05, .56, 0, 3.25, .27, OLDOAK)]
    for i in range(BAYS_N + 1):
        x = (i - BAYS_N / 2) * BAYS_WIDE
        q += [b(.05, 3.25, .5, x, 0, .25, OAK), b(.075, 3.2, .025, x, .1, .505, OLDOAK, r=.008), arch_panel(.09, .3, x, 2.9, .52, OAK, .015)]
    for i in range(BAYS_N):
        x = (i - (BAYS_N - 1) / 2) * BAYS_WIDE
        if i != SECRET:
            q += [b(BAYS_WIDE - .05, .028, .48, x, .102 + k * .385, .25, OAK) for k in range(8)]
            q.append(hit(BAYS_WIDE, 3.3, .5, x, 0, .25))
        else:
            q += [b(BAYS_WIDE - .05, .028, .48, x, .102 + k * .385, .25, OAK) for k in (6, 7)] + [hit(BAYS_WIDE, .9, .5, x, 2.41, .25)]
        q.append(prism([[-.55, 0], [-.55, .14], [.55, .14], [.55, 0], [.42, .06], [.2, .1], [0, .11], [-.2, .1], [-.42, .06]], .02, x, 3.1, .5, OLDOAK))
    q += [tube([[-long / 2, 2.35, .60], [long / 2, 2.35, .60]], .013, BRASS), *[tube([[(i - BAYS_N / 2) * BAYS_WIDE, 2.35, .51], [(i - BAYS_N / 2) * BAYS_WIDE, 2.35, .6]], .009, BRASS, sides=6) for i in range(BAYS_N + 1)]]
    return q
add("cases", cases(), script="shelf")
add("secret", script="secret")
rungs = [.24, .52, .8, 1.08, 1.36, 1.64, 1.92, 2.2]
add("ladder_body", [q for sx in (-1, 1) for q in (b(.034, 2.5, .07, sx * .21, .02, .44, OAK_LOOSE, r=.008, turn=[-9.4, 0, 0]), b(.09, .026, .09, sx * .21, .032, .642, IRON, turn=[0, 0, 90], shape="cylinder"), tube([[sx * .21, 2.3, .27], [sx * .21, 2.375, .25], [sx * .21, 2.35, .228]], .009, BRASS))]
    + [b(.4, .026, .09, 0, y, .64 - (y / 2.45) * .4, OAK_LOOSE, r=.006) for y in rungs])
add("ladder", script="ladder")

add("scribe", [s(1.25, .05, .5, 0, .74, .3, OAK), *[turned(x, z, .74, .07) for x in (-.55, .55) for z in (.12, .5)], b(1.1, .05, .04, 0, .14, .5, OLDOAK), b(1.25, .1, .03, 0, .65, .54, OAK), hit(1.2, .95, .55, 0, 0, .3),
    b(1.0, .025, .62, 0, .90, .38, OAK, turn=[28, 0, 0]), b(1.0, .035, .02, 0, .785, .64, OLDOAK, turn=[28, 0, 0]), *[prism([[-.27, 0], [.27, 0], [-.27, .27]], .03, x, .79, .36, OLDOAK, turn=[0, -90, 0]) for x in (-.46, .46)], b(1.25, .035, .16, 0, 1.06, .08, OAK), *[b(.03, .3, .03, x, .78, .06, OAK) for x in (-.58, .58)],
    # Horns of ink, a knife, a candle
    *[lathe([[0, 0], [.012, 0], [.026, .07], [.024, .07], [.01, .02], [0, .02]], x, 1.095, .1, m, 12) for x, m in ((-.42, "#5a4630 r0.4"), (-.34, "#6b5236 r0.4"))], b(.012, .006, .13, .2, 1.097, .1, "#9a9a98 r0.3 m0.9", turn=[0, 70, 0]), b(.014, .012, .07, .29, 1.096, .07, OLDOAK, turn=[0, 70, 0]),
    lathe([[0, 0], [.055, 0], [.06, .012], [.02, .02], [.016, .05], [.024, .06], [.02, .06], [0, .05]], .46, 1.095, .1, BRASS, 16), cyl(.026, .13, .46, 1.15, .1, WAX)], script="scribe")
add("pigment", [s(1.3, .05, .6, 0, .84, .32, OAK), *[turned(x, z, .84, .07) for x in (-.57, .57) for z in (.1, .54)], b(1.2, .04, .5, 0, .2, .32, OAK), b(.5, .035, .42, -.18, .89, .36, "#8d3a34 r0.25", r=.006), hit(1.25, .88, .55, 0, 0, .32),
    b(1.3, .03, .18, 0, 1.45, .1, OAK), *[b(.025, .3, .14, x, 1.17, .08, OLDOAK) for x in (-.55, .55)], *[q for i, (c, h) in enumerate((("#23408f r0.9", .5), ("#2f6d4c r0.9", .35), ("#a92f24 r0.9", .6), ("#c49a3a r0.9", .4), ("#e2dccb r0.9", .55), ("#33251c r0.9", .3))) for q in (lathe([[0, 0], [.035, 0], [.036, .09], [.024, .105], [.028, .12], [0, .12]], -.47 + i * .19, 1.48, .1, c, 14), cyl(.05, .02, -.47 + i * .19, 1.6, .1, WORN))],
    lathe([[0, 0], [.05, 0], [.085, .06], [.08, .06], [.045, .012], [0, .012]], -.4, .24, .32, "#c9bfa6 r0.4", 18), lathe([[0, 0], [.09, 0], [.12, .16], [.115, .16], [.085, .012], [0, .012]], .15, .24, .32, "#7a5a3c r0.7", 18)], script="pigment")
add("stool", [hit(.3, .48, .3, 0, 0, 0)], models=[made_of("stool_cobalt")], seats=[{"at": [0, .525, 0], "size": [.42, .9, .42]}])
add("table", [s(2.3, .055, .95, 0, .72, 0, OAK, r=.012), b(2.1, .1, .75, 0, .62, 0, OLDOAK), *[turned(x, z, .72, .1) for x in (-1.0, 1.0) for z in (-.34, .34)], b(1.95, .06, .07, 0, .1, 0, OLDOAK), *[b(.07, .06, .68, x, .1, 0, OLDOAK) for x in (-1.0, 1.0)], hit(2.2, .72, .85, 0, 0, 0),
    closed("Brown", .72, .775, -.06, 8), closed("Blue", .73, .8175, -.06, -6), closed("Green", .725, .846, -.055, 14), lathe([[0, 0], [.07, 0], [.075, .015], [.02, .03], [.014, .1], [.022, .12], [.045, .13], [.045, .14], [0, .135]], -.2, .775, -.2, BRASS, 16), cyl(.03, .16, -.2, .91, -.2, WAX), lathe([[0, 0], [.009, .01], [.006, .03], [0, .05]], -.2, 1.075, -.2, FLAME, 8)])
def globe_foot():
    q = [lathe([[.355, 0], [.41, 0], [.415, .02], [.41, .035], [.35, .035], [.35, 0]], 0, .88, 0, OAK, 40), lathe([[0, 0], [.05, 0], [.06, .05], [.03, .1], [.05, .2], [.035, .33], [0, .33]], 0, .12, 0, OAK, 16)]
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        q += [turned(.36 * math.cos(a), .36 * math.sin(a), .88, .055), tube([[0, .16, 0], [.35 * math.cos(a), .16, .35 * math.sin(a)]], .014, OLDOAK, sides=6)]
    return q + [hit(.6, .9, .6, 0, 0, 0)]
add("globe", globe_foot(), script="globe")
DW, DROWS, DCOLS = .22, 6, 5 # drawers.gd uses the same numbers
add("drawers", [s(DW * DCOLS + .1, .5, .5, 0, 0, .25, OAK), b(DW * DCOLS + .14, .09, .54, 0, 0, .26, OLDOAK), b(DW * DCOLS + .1, .15 * DROWS + .06, .02, 0, .5, .01, OAK), *[b(.05, .15 * DROWS + .06, .48, x * (DW * DCOLS / 2 + .025), .5, .24, OAK) for x in (-1, 1)], b(DW * DCOLS + .18, .06, .56, 0, .15 * DROWS + .56, .27, OAK, r=.015),
    *[b(DW * DCOLS, .012, .47, 0, .5 + i * .15, .235, OLDOAK) for i in range(DROWS + 1)], *[b(.012, .15 * DROWS, .47, (i - DCOLS / 2) * DW, .5, .235, OLDOAK) for i in range(1, DCOLS)], *[arch_panel(.38, .3, x, .13, .5, OLDOAK, .02) for x in (-.3, .3)], hit(DW * DCOLS + .1, 1.45, .48, 0, 0, .24)], script="drawers")
def rug(w, d, ground, edge, line):
    """A woven rug: a border, a line of gold, a field with lozenges down the middle."""
    q = [b(w, .008, d, 0, 0, 0, edge, r=.003), b(w - .16, .003, d - .16, 0, .008, 0, line), b(w - .2, .003, d - .2, 0, .0095, 0, ground)]
    n = int(w / .62)
    return q + [part for i in range(n) for x in [(i - (n - 1) / 2) * .6] for part in (
        b(.26, .002, .26, x, .0125, 0, line, turn=[0, 45, 0]), b(.2, .002, .2, x, .0136, 0, edge, turn=[0, 45, 0]))]
add("rug_library", rug(3.4, 2.5, "#5b1f22 r1", "#1d2b55 r1", "#a98a4e r1"), merge=True)
add("rug_school", rug(4.6, 1.5, "#2a3a63 r1", "#4a1d20 r1", "#a98a4e r1"), merge=True)
add("cat", script="cat")

# --- The north gallery ----------------------------------------------------------------------------

MW, MB, K = 2.3, .80, 1 / 20 # The table, where the crypt's floor is on it, and the model's size. model.gd uses the same numbers.
PALE, CUT, INK = "#cbbfa3 r0.85", "#8f4a3a r0.8", "#2a2d36 r0.7"


def tiny():
    """The cathedral, cut open down the middle of the nave and seen from the south. x is the plan's x times K."""
    up = lambda h: MB + h * K
    q = [b(2.12, .02, .5, 0, MB - .02, .31, OAK), b(2.0, 23.6 * K, .016, 0, MB, .100, PALE)]
    for side in (-1, 1): # End walls, the west one higher at the front where the great window is
        q += [b(.02, 23.6 * K, .4, side * 1.0, MB, .30, PALE), b(.022, 23.6 * K, .006, side * 1.0, MB, .503, CUT)]
    for i, h in enumerate(LIFT): # Floors. Over the nave there is none until the vault.
        deep = .40 if i in (0, 1, 4) else .235
        q += [b(1.98, .014, deep, 0, up(h) - .014, .10 + deep / 2, PALE)]
        if i in (0, 1, 4): q.append(b(1.98, .016, .006, 0, up(h) - .015, .503, CUT))
    q += [b(2.04, .014, .41, 0, up(23.6), .30, "#5d6570 r0.6"), b(2.04, .016, .006, 0, up(23.6) - .001, .506, CUT)]
    bays = [(a, c) for a, c in zip([-19.8, -16.65] + PIERS, [-16.65] + PIERS)] + [(15.3, 19.8)]
    def arched(a, c, base, spring, rise, high, z, m=PALE, parapet=0.0, side=.42, depth=.02):
        w, x = (c - a) * K, (a + c) / 2 * K
        half = w / 2 - side * K
        head = [[x_, y] for x_, y in pointed_outline(half, spring * K, rise * K, 0, 5)]
        q.append(prism([[-w / 2, 0], [w / 2, 0], [w / 2, high * K], [-w / 2, high * K]][:0] + [[w / 2, 0], [w / 2, high * K], [-w / 2, high * K], [-w / 2, 0]] + head[::-1], depth, x, up(base), z, m))
        if parapet: q.append(b(w, parapet * K, .010, x, up(base), z + .004, m))
    for a, c in bays:
        arched(a, c, 4.0, 2.7, 1.7, 4.75, .335)
        arched(a, c, 9.0, 2.4, 1.2, 4.2, .335, parapet=1.1, side=.7)
        arched(a, c, 13.4, 2.6, 1.6, 4.75, .335, parapet=1.1, side=.6)
        q += [cyl(.022, 9.6 * K, a * K, up(4.0), .35, PALE), tube([[a * K, up(13.6), .355]] + [[x * K + (a + c) / 2 * K, up(13.6 + y), .36] for x, y in pointed_outline((c - a) / 2, 0, 4.1, 0, 5)[1:-1][::-1]] + [[c * K, up(13.6), .355]], .0045, PALE, sides=5)]
        q += [b(.006, 1.5 * K, .003, ((a + c) / 2 + d) * K, up(5.6), .110, "#3c5fae r0.3 g0.5") for d in (-.35, .35)]
    # The crossing's great arch, with the transept's window far behind
    q += [cyl(.036, 13.9 * K, x * K, up(4.0), .35, PALE) for x in (CROSS_WEST, CROSS_EAST)] + [b(.236, .35, .006, 12.4 * K, up(8.6), .112, "#223c86 r0.3 g0.4"), *[b(.006, .35, .004, (12.4 + d) * K, up(8.6), .117, PALE) for d in (-1.4, 0, 1.4)], *[b(.05, .05, .004, (12.4 + d) * K, up(9 + i * 1.5), .116, m) for i, (d, m) in enumerate(((-.7, "#a8323a r0.3 g0.4"), (.7, "#c79a45 r0.3 g0.4"), (-.7, "#3f7a5a r0.3 g0.4")))]]
    arched(CROSS_WEST, CROSS_EAST, 4.0, 9.6, 3.6, 14.2, .345, side=.3, depth=.014)
    # East and west windows, set in the end walls
    q += [b(.004, .52, .15, .988, up(7.2), .40, "#2a4aa0 r0.3 g0.5"), *[b(.006, .52, .005, .986, up(7.2), .40 + d, PALE) for d in (-.045, 0, .045)], *[b(.006, .05, .035, .986, up(8 + i * 2.2), .378 + (i % 2) * .045, m) for i, m in enumerate(("#a8323a r0.3 g0.5", "#c79a45 r0.3 g0.5", "#a8323a r0.3 g0.5", "#3f7a5a r0.3 g0.5"))]]
    q += [cyl(.2, .004, -.986, up(15.0), .40, "#5a3f9a r0.3 g0.5", turn=[0, 0, -90]), cyl(.09, .005, -.985, up(15.0), .40, "#c79a45 r0.3 g0.5", turn=[0, 0, -90])]
    # The organ on its loft
    q += [b(.33, .05, .13, -.83, up(9.0), .425, OAK), b(.10, .12, .12, -.93, up(9.0), .42, OLDOAK), b(.05, .045, .05, -.80, up(9) + .05, .42, "#3a281b r0.5")]
    q += [cyl(.010, .16 + .10 * abs(math.sin(i * 1.05)), -.875 + (i % 2) * .008, up(9) + .10, .355 + i * .0125, "#b9bfc4 r0.25 m0.9") for i in range(12)]
    # Nave: pews, the pulpit. Choir: stalls, the candle stand, the altar
    q += [b(.018, .040, .085, (-11.6 + i * .95) * K, up(4.0), .435, OAK) for i in range(13)] + [b(.022, .012, .085, (-11.75 + i * .95) * K, up(4.0) + .014, .435, OAK) for i in range(13)]
    q += [lathe([[0, 0], [.008, 0], [.008, .05], [.022, .065], [.022, .105], [0, .105]], .425, up(4.0), .40, OAK, 8), b(.07, .045, .03, .82, up(4.0), .38, OAK), cyl(.05, .006, .62, up(4.0), .345, IRON), b(.055, .012, .16, .93, up(4.0), .40, PALE), b(.032, .05, .11, .935, up(4.0) + .012, .40, "#1f3f94 r0.9"), b(.033, .004, .115, .935, up(4.0) + .062, .40, LINEN)]
    # Crypt: columns, Saint Peter's altar, two tombs, the font
    q += [cyl(.028, 3.7 * K, x * K, up(0), .36, "#a39a85 r0.9") for x in (-16, -12, -8, -4, 0, 4, 8, 12, 16)] + [b(.10, .05, .06, 0, up(0), .42, PALE), b(.09, .035, .05, -.55, up(0), .43, PALE), b(.09, .035, .05, -.72, up(0), .43, PALE), cyl(.10, .008, .62, up(0), .42, "#24458c r0.1")]
    # Galleries and passages: this table, the case of instruments, the verger's chair and flask
    q += [b(.05, .034, .018, -.30, up(9.0), .14, OAK), b(.034, .02, .012, -.30, up(9.0) + .034, .14, PALE), b(.05, .09, .014, .31, up(9.0), .125, OAK), b(.016, .02, .014, -.197, up(13.4), .25, OAK), b(.004, .012, .004, -.17, up(13.4) + .01, .25, "#b0202c r0.4")]
    # Roof: frames of oak, the crane's wheel, and the bells in their tower
    for i in range(20):
        x = -.93 + i * .098
        q += [b(.009, 5.0 * K, .012, x, up(18.4), .47, OAK), b(.009, 5.0 * K, .012, x, up(18.4), .15, OAK), b(.007, .010, .33, x, up(21.4), .31, OAK)]
    q += [tube([[.45 + .075 * math.cos(a), up(18.4) + .085 + .075 * math.sin(a), .30] for a in [i * math.pi / 8 for i in range(17)]], .004, OAK, sides=5), *[tube([[.45, up(18.4) + .085, .30], [.45 + .075 * math.cos(a), up(18.4) + .085 + .075 * math.sin(a), .30]], .0025, OAK, sides=4) for a in [i * math.pi / 4 for i in range(8)]]]
    q += [lathe([[0, .002], [r * 1.0, 0], [r * .72, r * .5], [r * .55, r * 1.2], [0, r * 1.4]], x, up(22.2) - r * 1.4, .24, BRASS, 12) for x, r in ((-.92, .034), (-.83, .030), (-.75, .026), (-.68, .022))] + [b(.32, .012, .014, -.80, up(22.2), .24, OLDOAK)]
    # The pointer's rail
    q += [cyl(.010, 1.2, 1.055, MB - .02, .47, BRASS), b(.05, 1.22, .008, 1.088, MB - .02, .494, OLDOAK)]
    return q


add("model", [s(MW, .06, .74, 0, .72, .39, OAK, r=.012), b(MW - .1, .11, .66, 0, .61, .39, OLDOAK), *[turned(x, z, .72, .09) for x in (-MW / 2 + .12, 0, MW / 2 - .12) for z in (.12, .66)], b(MW - .2, .04, .05, 0, .12, .66, OLDOAK), b(MW - .2, .04, .05, 0, .12, .12, OLDOAK),
    hit(MW, .75, .72, 0, 0, .38), hit(MW - .2, 1.25, .42, 0, .78, .30)] + tiny(), script="model")

# Eight small pipes to blow, D to D, on a chest against the wall. Their script is the organ workshop's rack.
FIRST_PIPES = [["principal", note, rn(-.56 + i * .16), long] for i, (note, long) in enumerate(((74, .60), (76, .54), (78, .48), (79, .455), (81, .405), (83, .36), (85, .325), (86, .305)))]
PROPS["cathedral_school_first_pipes"] = prop([s(1.5, .74, .42, 0, 0, .23, OAK), b(1.58, .1, .48, 0, 0, .24, OLDOAK, r=.012), b(1.6, .05, .5, 0, .74, .25, OLDOAK, r=.014), *[arch_panel(.38, .5, (i - 1.5) * .37, .16, .442, OLDOAK, .02) for i in range(4)],
    b(1.34, .07, .16, 0, .79, .15, OAK, r=.008), b(1.36, .035, .022, 0, 1.12, .075, OAK, r=.006), *[b(.03, .36, .03, x, .79, .07, OAK) for x in (-.66, .66)], hit(1.5, .8, .46, 0, 0, .24)], script="cathedral/pipes_rack")

CW = 2.3
add("instruments", [s(CW, .7, .46, 0, 0, .23, OAK), b(CW + .06, .1, .5, 0, 0, .25, OLDOAK), b(CW + .08, .045, .52, 0, .7, .255, OAK, r=.01), *[arch_panel(.44, .46, (i - 2) * .455, .14, .462, OLDOAK, .02) for i in range(5)], b(CW, 1.35, .03, 0, .74, .015, OLDOAK), b(CW - .08, 1.27, .012, 0, .78, .036, FELT), *[b(.05, 1.35, .3, x * (CW / 2 - .025), .74, .15, OAK) for x in (-1, 1)],
    b(CW + .12, .07, .4, 0, 2.09, .19, OAK, r=.02), *[b(.03, 1.3, .16, x, .76, .1, OAK) for x in (-.38, .38)], *[arch_panel(.24, .22, x, 2.14, .2, OLDOAK, .05) for x in (-.76, 0, .76)], hit(CW, 2.1, .3, 0, 0, .15), hit(CW, .74, .46, 0, 0, .23)], script="instruments")

PLINTH = "cathedral_carved"
def statue(name, scale=1.0, turn=0, z=.28):
    """A saint on a plinth against the wall. The top of the plinth is at .80."""
    return dict(boxes=[s(.66, .12, .52, 0, 0, .27, PLINTH, r=.015), b(.60, .05, .46, 0, .12, .25, PLINTH, r=.02), s(.52, .5, .38, 0, .17, .22, PLINTH), b(.58, .05, .43, 0, .67, .235, PLINTH, r=.02), b(.64, .08, .49, 0, .72, .26, PLINTH, r=.018), hit(.42, 1.3, .3, 0, .8, .26)],
        models=[{"scene": f"res://art/models/cathedral_school_{name}/cathedral_school_{name}.gltf", "at": [0, .80, z], **({"scale": scale} if scale != 1 else {}), **({"turn": turn} if turn else {})}])
for name, scale in (("anselm", 1), ("simeon", 1), ("zechariah", .92), ("nicholas", 1)):
    add("saint_" + name, **statue(name, scale, 0, .3 if name == "zechariah" else .25))
add("picture", script="picture")

def banner(x, cloth):
    """A processional banner on a pole: a gilt cross on velvet, with a fringe."""
    wavy = lambda i: .010 * math.sin(i * math.pi / 2.5)
    front = [[-.40 + i * .04, wavy(i) + .006] for i in range(21)]
    q = [prism(front + [[p, y - .012] for p, y in front[::-1]], 1.25, x, 1.655, .16, cloth, turn=[90, 0, 0])]
    q += [cyl(.03, 2.36, x, .08, .12, OLDOAK), tube([[x - .44, 2.30, .15], [x + .44, 2.30, .15]], .012, BRASS), *[sph(.036, .036, .036, x + side * .45, 2.30, .15, BRASS, 10) for side in (-1, 1)]]
    q += [b(.03, .20, .012, x, 2.46, .12, BRASS, r=.004), b(.12, .03, .012, x, 2.56, .12, BRASS, r=.004), lathe([[0, 0], [.02, .0], [.032, .02], [.02, .045], [0, .05]], x, 2.42, .12, BRASS, 12)]
    q += [b(.075, .66, .012, x, 1.30, .176, GILT), b(.42, .075, .012, x, 1.66, .1765, GILT), b(.74, .022, .010, x, 2.21, .175, GILT), b(.74, .022, .010, x, 1.09, .175, GILT), *[b(.022, 1.10, .0104, x + side * .36, 1.11, .175, GILT) for side in (-1, 1)]]
    return q + [b(.024, .075, .010, x - .385 + i * .035, .965, .16 + wavy(i * .875), GILT) for i in range(23)]
add("banners", [s(2.0, .09, .34, 0, 0, .2, OLDOAK, r=.012), *[lathe([[0, 0], [.06, 0], [.065, .03], [.035, .06], [.03, .14], [0, .14]], x, .09, .12, OAK, 12) for x in (-.52, .52)], *banner(-.52, "#7a1f2a r1"), *banner(.52, VELVET), hit(1.9, 2.3, .2, 0, 0, .15)], merge=True)
add("crucifix", [], models=[{"scene": "res://art/models/cathedral_cloister_crucifix/cathedral_cloister_crucifix.gltf", "at": [0, 0, .09], "scale": .6}])

add("ledge", [s(1.5, .06, .36, 0, .42, 0, CARVED, r=.015), *[b(.2, .42, .28, x, 0, 0, CARVED, r=.02) for x in (-.52, .52)], b(1.0, .02, .26, 0, .48, 0, VELVET, r=.008)], seats=[{"at": [x, .50, 0], "size": [.6, 1.0, .5]} for x in (-.35, .35)], merge=True)

# --- The passages ---------------------------------------------------------------------------------

add("ear", [lathe([[0, 0], [.17, 0], [.18, .012], [.165, .03], [.12, .022], [.05, .006], [0, .004]], 0, 1.5, .0, SHELL, 28, turn=[90, 0, 0]), lathe([[0, 0], [.27, 0], [.28, .006], [0, .008]], 0, 0, .55, SHELL, 32), lathe([[.2, 0], [.225, .003], [.2, .004]], 0, .0085, .55, GILT, 32)], script="ear", merge=True)
add("trolley", [b(.5, .03, .8, 0, .2, 0, OAK), b(.5, .03, .8, 0, .78, 0, OAK), *[cyl(.025, .84, x, .1, z, IRON) for x in (-.23, .23) for z in (-.37, .37)], *[tube([[x, .92, z] for z in (-.37, .37)], .012, IRON) for x in (-.23, .23)], tube([[-.23, .92, .37], [-.23, 1.0, .46], [.23, 1.0, .46], [.23, .92, .37]], .013, IRON),
    *[lathe([[0, 0], [.05, 0], [.055, .008], [.055, .022], [.05, .03], [0, .03]], x - .015, .055, z, IRON, 16, turn=[0, 0, -90]) for x in (-.24, .24) for z in (-.32, .32)], lathe([[0, 0], [.12, 0], [.15, .24], [.144, .24], [.115, .012], [0, .012]], .05, .23, -.18, "#7c8894 r0.4 m0.7", 20), lathe([[0, 0], [.135, 0]], .05, .4, -.18, "#39444c r0.15", 20),
    b(.3, .13, .22, -.05, .23, .2, WORN), *[cyl(.024, .27, -.15 + i * .05, .37, .16 + (i % 2) * .05, WAX, turn=[90, 0, 0]) for i in range(5)], b(.18, .04, .12, -.12, .81, -.25, "#7a4a30 r0.9", r=.01), lathe([[0, 0], [.04, 0], [.04, .09], [.015, .12], [.018, .14], [0, .14]], .14, .81, -.26, "#6b4a20 r0.3", 14), b(.26, .1, .34, .02, .81, .14, "#b9a77f r0.9"),
    cyl(.028, 1.35, .19, .25, -.33, WORN, turn=[4, 0, 0]), hit(.5, .95, .82, 0, 0, 0)], script="trolley")
add("perch", [ # Tolliver's folding chair, and a crate for a table
    *[b(.026, .95, .032, x, 0, .02, OAK, turn=[-20, 0, 0]) for x in (-.2, .2)], *[b(.026, .56, .032, x, 0, -.04, OAK, turn=[33, 0, 0]) for x in (-.17, .17)], *[b(.38, .014, .06, 0, .44, -.15 + i * .075, OAK) for i in range(5)], *[b(.4, .06, .014, 0, y, -.16 - (y - .5) * .36, OAK) for y in (.66, .78)], b(.36, .025, .3, 0, .455, 0, FELT, r=.012),
    hit(.4, .45, .38, 0, 0, 0), b(.4, .02, .34, .52, .38, -.02, WORN), *[b(.4, .09, .015, .52, y, z, WORN) for y in (.02, .15, .28) for z in (-.18, .14)], *[b(.015, .09, .32, .52 + x, y, -.02, WORN) for x in (-.19, .19) for y in (.02, .15, .28)], hit(.38, .4, .32, .52, 0, -.02)], script="perch", seats=[{"at": [0, .48, .0], "size": [.44, 1.0, .46]}])


def place():
    a = []
    put = lambda storey, id, kind, x, z, yaw=0, y=None, **k: a.append({**P("school_" + id, "cathedral_school_" + kind, x, z, yaw, y, **k), **({"storey": storey} if storey else {})})
    S, N, WE, EA = -5.1, -14.85, -7.9, 7.9 # Faces of the walls round the school and the library
    # Song school
    put(G, "dado_south", "dado_south", 0, S, 180); put(G, "dado_north", "dado_north", 0, N)
    put(G, "dado_west_a", "dado_west_a", WE, -12.75, 90); put(G, "dado_west_b", "dado_west_b", WE, -7.25, 90)
    put(G, "dado_east_a", "dado_east_a", EA, -12.25, -90); put(G, "dado_east_b", "dado_east_b", EA, -6.75, -90)
    put(G, "board", "board", 2.2, S, 180)
    for i, (x, z) in enumerate(((.95, -7.75), (3.45, -7.75), (.95, -8.75), (3.45, -8.75))):
        put(G, f"bench_{i + 1}", "bench", x, z)
    put(G, "piano", "piano", -3.3, S - .38, 180, rolls=["prelude_in_c"], player_piano=False, finish="walnut")
    put(G, "stove", "stove", -6.7, S, 180); put(G, "stove_chair", "chair", -5.55, -6.95, 125)
    put(G, "desk", "desk", -4.6, -12.9); put(G, "desk_chair", "chair", -4.6, -13.75)
    put(G, "robes", "pegs", WE + .03, -12.75, 90); put(G, "marks", "marks", EA - .045, -6.3, -90)
    put(G, "bells", "bell_table", 1.0, -12.9)
    put(G, "partbooks", "partbooks", EA, -12.6, -90, plan="partbooks")
    for i, (x, z, yaw) in enumerate(((5.7, -6.9, 215), (6.1, -7.8, 235), (-1.6, -7.2, 200))):
        put(G, f"stand_{i + 1}", "stand", x, z, yaw, sheet=i)
    for i, x in enumerate((-4.4, 3.4)):
        put(G, f"ring_{i + 1}", "ring", x, -9.6, 0, 2.6)
    hung = lambda storey, id, x, z, yaw, y, picture, height, **k: put(storey, "picture_" + id, "picture", x, z, yaw, y, picture=picture, height=height, **k)
    a.append(paper("school_rota", -.35, S - .06, 180, 1.55, "cathedral_school/rota", G, standing=True, fixed=True)); a.append(paper("school_rules", -1.35, S - .06, 180, 1.55, "cathedral_school/rules", G, standing=True, fixed=True))
    hung(G, "cecilia", -3.3, S, 180, 2.15, "cecilia", 1.05, painted=True); hung(G, "david", EA, -7.75, -90, 1.75, "david", .62)
    put(G, "crucifix", "crucifix", -.85, S, 180, 2.05)
    # Library
    for i, x in enumerate((-5.3, -2.1, 1.1)):
        put(C, f"press_{i + 1}", "press", x, -12.9, 90, plan="press", number=i + 1)
    slope = lambda x, side: (x + side * .43, 90 * side)
    for id, px, side, dz in (("chant", -5.3, 1, .1), ("bible", -2.1, -1, -.05), ("psalter", -2.1, 1, .1), ("hours", 1.1, 1, 0)):
        x, yaw = slope(px, side)
        put(C, "book_" + id, "book", x, -12.9 + dz, yaw, 1.0, book=id)
    x, yaw = slope(1.1, -1)
    put(C, "gone", "gone", x, -12.9, yaw, 1.0)
    put(C, "cases", "cases", -.9, S, 180, plan="cases"); put(C, "secret", "secret", -.9 - (SECRET - (BAYS_N - 1) / 2) * BAYS_WIDE, S, 180)
    put(C, "ladder", "ladder", -.9, S - .35, 180, reach=6.2, start=3.4)
    put(C, "scribe", "scribe", 5.0, N); put(C, "scribe_stool", "stool", 4.15, -13.5)
    put(C, "pigment", "pigment", EA, -12.2, -90)
    put(C, "table", "table", .6, -8.45); put(C, "table_chair_1", "chair", .1, -9.35); put(C, "table_chair_2", "chair", 1.2, -7.55, 180)
    put(C, "globe_land", "globe", 3.7, -8.3, sky=False); put(C, "globe_sky", "globe", -2.9, -8.3, sky=True)
    put(C, "drawers", "drawers", EA, -6.6, -90)
    put(C, "cat", "cat", 0, 0)
    put(C, "rug_library", "rug_library", .6, -8.45); put(G, "rug_school", "rug_school", 1.0, -11.3)
    for i, x in enumerate((-3.7, 2.7)):
        put(C, f"lamp_{i + 1}", "ring", x, -9.6, 0, 3.2)
    a.append(paper("school_cold", .05, -8.55, 6, .778, "cathedral_school/cold", C)); a.append(paper("school_pigment_notes", EA - .32, -12.72, -85, .893, "cathedral_school/colors", C))
    put(C, "anselm", "saint_anselm", WE, -7.6, 90); a.append({**carve("school_anselm_name", WE + .409, -7.6, 90, .44, "SAINT ANSELM", .045), "storey": C})
    hung(C, "jerome", EA, -10.55, -90, 1.75, "jerome", .7)
    # North gallery
    WALL_N, ARCH = 1.42, 4.28
    put(G, "model", "model", -5.95, WALL_N)
    put(G, "first_pipes", "first_pipes", -3.35, WALL_N, pipes=FIRST_PIPES, foot=.86); a[-1]["set"]["z"] = .15
    a.append(paper("school_pipes_card", -3.35, WALL_N + .40, 0, .792, "cathedral_school/pipes", G))
    hung(G, "antwerp", -1.75, WALL_N, 0, 1.75, "antwerp", .8); hung(G, "vienna", 1.75, WALL_N, 0, 1.75, "vienna", .8); hung(G, "reims", 4.35, WALL_N, 0, 1.75, "reims", .8)
    put(G, "simeon", "saint_simeon", 3.05, WALL_N); a.append(carve("school_simeon_name", 3.05, WALL_N + .409, 0, .44, "SIMEON", .05, storey=G)); a.append(carve("school_simeon_verse", 3.05, WALL_N + .409, 0, .34, "LUKE 2:25-35", .028, storey=G))
    put(G, "instruments", "instruments", 6.25, WALL_N)
    for i, x in enumerate((-11.4, -3.8, 3.8)):
        put(G, f"ledge_{i + 1}", "ledge", x, ARCH)
    put(G, "gallery_stand", "stand", 7.2, 4.1, 180, sheet=3)
    a.append(paper("school_model_card", -4.95, WALL_N + .68, 0, .783, "cathedral_school/model", G)); a.append(paper("school_play_card", 6.25, WALL_N + .36, 0, .747, "cathedral_school/play", G))
    # Passages
    put(C, "ear_west", "ear", -18.6, WALL_N, east=False); put(C, "ear_east", "ear", 6.9, WALL_N, east=True)
    put(C, "trolley", "trolley", -5.6, 1.95, 90); put(C, "perch", "perch", -3.95, 3.95)
    for i, x in enumerate((-18.3, 3.8)):
        put(C, f"passage_ledge_{i + 1}", "ledge", x, ARCH)
    put(C, "end_ledge", "ledge", 8.68, -14.5, scale=.72)
    for id, name, line, x in (("nicholas", "SAINT NICHOLAS", "BISHOP OF MYRA", -17.05), ("zechariah", "ZECHARIAH", "LUKE 1:5-25", 4.75)):
        put(C, id, "saint_" + id, x, WALL_N); a.append(carve(f"school_{id}_name", x, WALL_N + .409, 0, .44, name, .042, storey=C)); a.append(carve(f"school_{id}_verse", x, WALL_N + .409, 0, .34, line, .028, storey=C))
    put(C, "banners", "banners", -2.6, WALL_N)
    for id, x, z, yaw, picture, high in (("canterbury", -14.15, WALL_N, 0, "canterbury", .8), ("wells", -12.75, WALL_N, 0, "wells", .8), ("paris", -6.35, WALL_N, 0, "paris", .5), ("salisbury", 2.2, WALL_N, 0, "salisbury", .55), ("lincoln", 8.08, -4.6, 90, "lincoln", .8), ("rome", 8.08, -6.8, 90, "rome", .75), ("neeffs", 8.08, -11.9, 90, "neeffs", .55)):
        hung(C, id, x, z, yaw, 1.7, picture, high)
    a.append(paper("school_whisper_card_west", -19.25, WALL_N - .01, 0, 1.5, "cathedral_school/whisper_west", C, standing=True, fixed=True)); a.append(paper("school_whisper_card_east", 6.2, WALL_N - .01, 0, 1.5, "cathedral_school/whisper_east", C, standing=True, fixed=True))
    a.append({**carve("school_whisper_west", -18.6, WALL_N - .015, 0, 1.86, "WHISPERING GALLERY", .07), "storey": C}); a.append({**carve("school_whisper_east", 6.9, WALL_N - .015, 0, 1.86, "WHISPERING GALLERY", .07), "storey": C})
    for storey, id, x, z, yaw in ((G, "a", -7.6, WALL_N, 0), (G, "b", 7.72, WALL_N, 0), (C, "c", -7.2, WALL_N, 0), (C, "d", 3.4, WALL_N, 0), (C, "e", -13.4, WALL_N, 0)):
        put(storey, "sconce_" + id, "sconce", x, z, yaw, 1.75)
    lights = [glow("school_stove", -6.6, -6.2, .8, .9, 5, "#ff9a55", G), glow("school_rings", -4.4, -9.6, 2.7, 1.2, 8, storey=G, rep=(2, 1, 7.8, 0)), glow("school_day", -3.6, -14.0, 2.4, .7, 6, DUSK, G, rep=(2, 1, 7.2, 0)), glow("school_library_rings", -3.7, -9.6, 3.2, 1.3, 9, storey=C, rep=(2, 1, 6.4, 0)), glow("school_library_day", -5, -14.1, 2.6, .8, 6, DUSK, C, rep=(3, 1, 5, 0)),
              glow("school_gallery", -7.6, 2.6, 2.2, .8, 6, storey=G, rep=(2, 1, 15, 0)), glow("school_gallery_west", -12, 3, 2.6, .6, 5, storey=G), glow("school_passage", -18, 2.6, 2.4, .7, 6, storey=C), glow("school_passage_sconces", -13.4, 2.1, 2.0, .7, 5.5, storey=C, rep=(2, 1, 6.2, 0)), glow("school_passage_east", 3.4, 2.1, 2.0, .7, 6, storey=C), glow("school_transept_passage", 8.6, -3, 2.8, .6, 6, storey=C, rep=(1, 2, 0, -8))]
    return {"props": a, "lights": lights}


def _view(name, level, x, z, yaw, pitch=-4, **k): return {"name": name, "level": level, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch, **k}
def _using(name, level, node, fov): return {"name": name, "fov": fov, "level": level, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True}
VIEWS = [_view("room", 77, -7.3, -10.0, -72), _view("room_back", 77, 7.2, -9.4, 108), _view("bells", 77, 1.0, -11.4, 0, -18), _view("desk", 77, -4.6, -11.9, 0, -24), _view("board", 77, 2.2, -9.4, 180, 0),
    _view("library", 78, -7.3, -9.6, -62), _view("library_back", 78, 7.0, -9.2, 100), _view("presses", 78, -3.7, -10.4, 20, -14), _view("cases", 78, .5, -9.4, 170, 4), _view("scribe", 78, 5.0, -12.7, 0, -20),
    _view("gallery", 77, -8.0, 3.6, 290, -4), _view("model", 77, -5.95, 3.5, 0, -10), _using("psalter", 78, "SchoolBookPsalter", 43), _using("hours", 78, "SchoolBookHours", 43), _view("first_pipes", 77, -3.0, 3.3, 5, -10), _view("gallery_east", 77, 1.0, 3.7, 300, -3), _view("instruments", 77, 6.25, 3.4, 0, -6), _view("passage", 78, -7.6, 3.2, 270, -4), _view("perch", 78, -4.6, 2.2, 205, -14), _view("ear", 78, 6.2, 3.2, 338, -4), _view("transept_passage", 78, 8.9, -2.6, 8, -4), _view("passage_east", 78, 1.4, 3.6, 292, -3), _view("passage_west", 78, -13.4, 3.6, 62, -3), _view("banners", 78, -2.6, 3.7, 0, -3), _view("cecilia", 77, -2.4, -8.6, 180, 4), _view("anselm", 78, -5.0, -7.9, 82, -4),
    _view("stove", 77, -5.0, -7.4, 142, -14), _view("robes", 77, -5.6, -12.75, 90, -4), _view("pigment", 78, 5.9, -11.6, 302, -16), _view("table", 78, .7, -10.6, 180, -22), _view("marks", 77, 6.6, -6.3, 270, -16),
    _using("writing", 78, "SchoolScribe", 46), _using("reading", 78, "SchoolBookBible", 43), _using("model_near", 77, "SchoolModel", 62), _using("chalk", 77, "SchoolBoard", 58)]
