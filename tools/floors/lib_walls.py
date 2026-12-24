"""What is between the library's walls: three hidden doors, the brick passages, the room of lost books and Augusta's study.

Both storeys of the hollow core. The large props `lib_walls_low` and `lib_walls_high` stand at the plan's middle,
so their parts are given in the plan's own coordinates.
"""
import math

from lib_kit import *

DARK, LIGHT, PIPE, LEAD, COPPER = "lib_oak_dark", OAK, "#4c4a45 r0.6 m0.4", "#6d6a63 r0.7 m0.3", "#8a5a3c r0.45 m0.7"
DARK_L, OAK_L, IRON_L, BRASS_L, LEATHER_L = "lib_oak_dark_loose", "lib_oak_loose", "lib_iron_loose", "lib_brass_loose", "lib_leather_loose"
WORN = "#b8924e r0.4 m0.35" # Brass that still shows as brass in the dark
PORCELAIN, SOOT, NIGHT, INK = "#d8d2c0 r0.3", "#141210 r0.95", "#141a2c r0.8", "#22283a r0.7"
PROPS = {}


def panel(w, h, x, y, z, wood=OAK_L, dark=DARK_L, out=1): # A raised panel on a flat face looking along `out` z
    return [b(w, h, .012, x, y, z, dark), b(w - .05, h - .05, .02, x, y + .025, z + .003 * out, wood, r=.007)]
def run(pts, r, mat, sides=8): return tube(pts, r, mat, sides=sides) # Along a wall, in plan coordinates
def collars(pts, r, mat): return [b(r * 3, r * 3, r * 3, x, y - r * 1.5, z, mat, r=r * .6) for x, y, z in pts]


# --- Door 1: a piece of the Reading Room's paneling, with a case of books nobody asks for
q = [s(.18, 2.14, .08, sx * .575, 0, .14, DARK) for sx in (-1, 1)] + [s(1.4, .62, .08, 0, 2.14, .14, DARK)]
for sx in (-1, 1):
    q += panel(.13, .82, sx * .575, .2, .186, OAK, DARK) + panel(.13, .82, sx * .575, 1.16, .186, OAK, DARK)
    q += [b(.2, .14, .1, sx * .575, 0, .145, DARK, r=.008), b(.2, .05, .1, sx * .575, 2.06, .145, OAK, r=.012)]
q += panel(1.16, .34, 0, 2.3, .186, OAK, DARK)
q += [b(1.46, .05, .13, 0, 2.74, .155, OAK, r=.016), b(1.52, .06, .17, 0, 2.79, .165, DARK, r=.02), b(1.44, .03, .1, 0, 2.18, .15, OAK, r=.01)]
for sx in (-1, 1): # A small brass rosette either side, and the left one is an owl with a hole for an eye
    q += [lathe([[0, 0], [.03, 0], [.034, .006], [.022, .012], [.024, .018], [0, .022]], sx * .62, 2.445, .206, BRASS, turn=[90, 0, 0], sides=16)]
q += [b(.012, .012, .005, x * .03 - .0, 2.455 + y * .03, .214, BLACK) for x in (-1, 0, 1) for y in (-1, 0, 1)] # Where the tube comes out
q += [lathe([[0, 0], [.075, 0], [.078, .006], [.07, .01], [0, .01]], 0, 2.4, .206, BRASS, turn=[90, 0, 0], sides=24)]
q += [lathe([[0, 0], [.02, 0], [.024, .005], [.012, .009], [0, .009]], .575, 1.575, .194, BRASS, turn=[90, 0, 0], sides=12)] # The spy hole's eye
q += [b(.014, 2.1, .3, sx * .475, 0, .03, DARK) for sx in (-1, 1)] + [b(.97, .02, .3, 0, 2.085, .03, DARK)] # The lining, so that no stone shows round the leaf
PROPS["lib_walls_panel_door"] = prop(q, script="lib/walls_door_panel")
CASE_ROWS = [.86, 1.16, 1.46, 1.76]
q = [b(.93, .8, .05, 0, .01, .1, DARK_L), b(.93, 2.07, .02, 0, .01, -.09, DARK_L), b(.93, .08, .08, 0, .01, .13, DARK_L, r=.01)]
q += [b(.03, 2.07, .2, sx * .45, .01, .01, DARK_L) for sx in (-1, 1)] + panel(.8, .56, 0, .16, .13)
q += [b(.9, .022, .19, 0, y - .022, .0, OAK_L) for y in CASE_ROWS] + [b(.93, .05, .2, 0, 2.03, .02, OAK_L, r=.01), b(.93, .035, .04, 0, .815, .12, OAK_L, r=.01)]
q += [b(.7, .05, .02, 0, 1.0, -.105, DARK_L, r=.006), b(.7, .05, .02, 0, .3, -.105, DARK_L, r=.006), b(.05, 1.6, .02, 0, .25, -.105, DARK_L, r=.006), tube([[.3, 1.02, -.11], [.3, 1.02, -.17], [.3, 1.2, -.17], [.3, 1.2, -.11]], .01, IRON_L)]
PROPS["lib_walls_panel_leaf"] = prop(q)

# --- Door 2: a press in the stacks that draws back and rolls aside
q = [b(.05, 2.16, .06, sx * .505, 0, .12, IRON) for sx in (-1, 1)] + [b(1.06, .08, .06, 0, 2.1, .12, IRON, r=.01), b(1.06, .1, .03, 0, 2.2, .115, OAK)]
q += [tube([[-.5, 2.13, -.33], [1.5, 2.13, -.33]], .014, IRON_L), b(2.0, .012, .03, .5, 0, -.33, IRON_L)]
q += [b(.014, 2.1, .24, sx * .475, 0, .01, IRON_L) for sx in (-1, 1)] + [b(.97, .02, .24, 0, 2.085, .01, IRON_L)]
PROPS["lib_walls_shelf_door"] = prop(q, script="lib/walls_door_shelf")
q = [b(.93, .09, .23, 0, .02, 0, IRON_L, r=.006), b(.93, 2.0, .016, 0, .08, -.1, IRON_L), b(.93, .03, .23, 0, 2.05, 0, IRON_L, r=.006)]
q += [b(.022, 1.98, .22, sx * .455, .09, 0, IRON_L) for sx in (-1, 1)] + [b(.89, .016, .21, 0, y - .016, .0, IRON_L) for y in (.16, .54, .92, 1.3, 1.68)]
q += [b(.09, .035, .004, 0, y - .034, .108, BRASS_L) for y in (.54, .92, 1.68)]
q += [cyl(.07, .025, sx * .36, -.005, 0, BRASS_L, turn=[90, 0, 0]) for sx in (-1, 1)]
q += [tube([[-.3, 1.0, -.112], [-.3, 1.0, -.16], [-.3, 1.22, -.16], [-.3, 1.22, -.112]], .01, BRASS_L)]
PROPS["lib_walls_shelf_leaf"] = prop(q)

# --- Door 3: a portrait as large as life, in the gallery
PROPS["lib_walls_portrait_door"] = prop([b(.03, 2.1, .2, sx * .46, 0, 0, DARK) for sx in (-1, 1)] + [b(.93, .03, .2, 0, 2.07, 0, DARK)], script="lib/walls_door_portrait")
W, H, LOWEST = 1.16, 2.27, .06
q = [b(W - .1, H - .1, .02, 0, LOWEST + .05, -.03, "#8d7a5c r0.95")]
for sx in (-1, 1):
    q += [b(.1, H, .05, sx * (W / 2 - .05), LOWEST, 0, GILT_FLAT, r=.018), b(.03, H - .14, .03, sx * (W / 2 - .105), LOWEST + .07, .016, GILT, r=.01), b(.024, H, .03, sx * (W / 2 - .012), LOWEST, .025, GILT, r=.01)]
for y in (LOWEST, LOWEST + H - .1):
    q += [b(W, .1, .05, 0, y, 0, GILT_FLAT, r=.018), b(W, .024, .03, 0, y + (.076 if y > 1 else 0), .025, GILT, r=.01)]
q += [b(W - .18, .03, .03, 0, y, .016, GILT, r=.01) for y in (LOWEST + .09, LOWEST + H - .12)]
q += [b(.06, H - .1, .03, sx * .42, LOWEST + .05, -.045, OAK_L) for sx in (-1, 1)] + [b(.9, .06, .03, 0, y, -.045, OAK_L) for y in (.12, 1.15, 2.2)] # The stretcher behind
PROPS["lib_walls_portrait_leaf"] = prop(q)

# --- Gas, spy holes and the tube
PROPS["lib_walls_bracket"] = prop([
    lathe([[0, 0], [.055, 0], [.06, .008], [.045, .016], [.03, .018], [.022, .03], [0, .032]], 0, -.03, 0, BRASS_L, turn=[90, 0, 0], sides=18),
    tube([[0, 0, .02], [0, -.02, .07], [0, -.055, .13], [0, -.05, .19], [0, 0, .22], [0, .05, .22]], .007, BRASS_L, sides=6), sph(.022, .022, .022, 0, -.045, .1, BRASS_L, 10), b(.03, .012, .004, 0, -.03, .14, BRASS_L),
    lathe([[.0, 0], [.012, 0], [.03, .012], [.034, .018], [.01, .02], [.007, .045], [0, .045]], 0, .045, .22, PORCELAIN, sides=12),
    b(.16, .3, .004, 0, .12, .004, "#1a1613 r1 a0.45", r=None)], script="lib/walls_bracket")
PROPS["lib_walls_spy"] = prop([b(.15, .15, .012, 0, 1.545, .006, WORN, r=.02), b(.012, .06, .006, 0, 1.5, .012, WORN), b(.24, .03, .016, 0, 1.435, .008, "#cfc4a8 r0.6", r=.004)], script="lib/walls_spy")
PROPS["lib_walls_tube"] = prop([b(.2, .34, .025, 0, 1.3, .0125, DARK_L, r=.012), tube([[0, 1.4, .02], [0, 1.4, .07], [0, 1.45, .1]], .018, BRASS_L), run([[0, 1.64, .02], [0, 2.05, .02], [0, 2.4, .02]], .016, BRASS_L),
    lathe([[.0, 0], [.02, 0], [.024, .02], [.05, .05], [.054, .055], [.04, .05], [0, .02]], 0, 1.44, .1, BRASS_L, turn=[28, 0, 0], sides=20), b(.14, .03, .004, 0, 1.345, .027, "#cfc4a8 r0.6")], script="lib/walls_tube")

# --- The counterweight, behind a grille in the shaft's wall
q = [b(1.0, 1.5, .02, 0, .75, .012, SOOT), b(.76, .69, .14, 0, 0, .07, DARK_L), b(.36, 1.82, .14, 0, 2.28, .07, DARK_L)]
q += [b(.02, 1.5, .02, x, .75, .05, "#8a8478 r0.4 m0.7") for x in (0, .06)] # The ropes only slide, so they can stand still
q += [b(.06, 1.62, .07, sx * .53, .69, .04, IRON) for sx in (-1, 1)] + [b(1.12, .06, .07, 0, y, .04, IRON) for y in (.69, 2.25)]
q += [b(.012, 1.52, .012, -.42 + i * .12, .72, .16, IRON) for i in range(8)] + [b(1.0, .02, .012, 0, y, .165, IRON) for y in (1.1, 1.6)]
q += [b(.05, .05, .17, sx * .5, y, .085, IRON) for sx in (-1, 1) for y in (.72, 2.2)] + [hit(1.12, 1.62, .18, 0, .69, .09)]
q += [b(.2, .3, .03, .76, 1.1, .02, DARK, r=.01), lathe([[0, 0], [.05, 0], [.055, .008], [.03, .014], [0, .016]], .76, 1.2, .045, BRASS, turn=[90, 0, 0], sides=18)]
PROPS["lib_walls_counterweight"] = prop(q, script="lib/walls_counterweight")
PROPS["lib_walls_weight"] = prop([b(.62, .11, .07, 0, i * .115, 0, "#34322f r0.75 m0.4", r=.006) for i in range(7)] + [b(.4, .05, .06, 0, .81, 0, IRON_L, r=.01), b(.3, .07, .004, .0, .36, .037, "#c9b98a r0.8")])

# --- The first storey's passages
q = []
q += [run([[2.2, 2.62, 1.06], [7.75, 2.62, 1.06], [7.75, 2.62, -3.6], [7.75, 4.0, -3.6]], .055, PIPE), run([[2.2, 2.44, 1.1], [7.8, 2.44, 1.1], [7.8, 2.44, -4.8]], .028, COPPER, 6)]
q += collars([[x, 2.62, 1.06] for x in (3.0, 4.4, 5.8, 7.0)] + [[7.75, 2.62, z] for z in (0, -1.4, -2.8)], .055, PIPE)
q += [run([[6.86, y, .0], [6.86, y, -2.25]], .02, LEAD, 6) for y in (.3, .42)] # The gas main and its branch
q += [run([[2.15, y, -2.17], [6.58, y, -2.17], [6.58, y, -.12]], r, m, 6) for y, r, m in ((2.7, .045, PIPE), (2.9, .03, LEAD))]
q += [run([[2.05, y, -1.76], [-2.1, y, -1.76]], r, m) for y, r, m in ((.32, .07, PIPE), (.56, .045, LEAD), (2.5, .055, PIPE), (2.68, .03, COPPER))]
q += collars([[x, .32, -1.76] for x in (-1.4, .2, 1.7)] + [[x, 2.5, -1.76] for x in (-1.7, -.2, 1.3)], .06, PIPE)
q += [run([[-.8, .56, -1.76], [-.8, 2.68, -1.76]], .03, LEAD, 6), run([[1.1, .32, -1.76], [1.1, 4.0, -1.76]], .045, PIPE)]
q += [lathe([[0, 0], [.012, 0], [.012, .07], [0, .07]], 1.1, 1.2, -1.69, IRON, turn=[90, 0, 0], sides=8), tube([[.1 * math.cos(a / 12 * math.tau) + 1.1, 1.235 + .1 * math.sin(a / 12 * math.tau), -1.635] for a in range(13)], .011, "#7a2f24 r0.5", sides=6), b(.2, .016, .012, 1.1, 1.227, -1.635, "#7a2f24 r0.5"), b(.016, .2, .012, 1.1, 1.135, -1.635, "#7a2f24 r0.5")]
for i in range(6): # Bell wires, on porcelain
    y = 2.12 + i * .045
    q += [run([[6.55, y, -2.415], [3.42, y, -2.415]], .0028, COPPER, 4), run([[1.9, y, -4.875], [-2.5, y, -4.875]], .0028, COPPER, 4)]
q += [b(.03, .32, .02, x, 2.08, -2.4, DARK) for x in (6.4, 5.4, 4.4, 3.5)] + [b(.03, .32, .02, x, 2.08, -4.888, DARK) for x in (1.8, .9, -.9, -1.8)]
for x0, x1, z in ((2.5, 7.75, .65), (3.9, 6.9, -3.1), (-2.4, 3.6, -3.3)): # Duckboards
    for k, dz in enumerate((-.21, 0, .21)):
        q.append(b(x1 - x0 - .11 * k, .022, .185, (x0 + x1) / 2 + .03 * k, .014, z + dz, DARK, r=.004))
for z0, z1, x in ((.2, -3.6, 7.33),):
    for k, dx in enumerate((-.21, 0, .21)):
        q.append(b(.185, .022, z0 - z1 - .1 * k, x + dx, .014, (z0 + z1) / 2, DARK, r=.004))
for i, (x, z, t) in enumerate(((3.62, -.17, 4), (3.92, -.19, 6), (4.15, -.16, 5))): # Planks and a sash stood out of the way
    q.append(b(.2, 2.5 - .2 * i, .03, x, .02, z + -.12, "lib_oak", turn=[t, 0, 0]))
q += [s(.62, .5, .5, 5.0, 0, -4.42, "lib_oak"), s(.5, .42, .44, 5.72, 0, -4.4, "lib_oak_dark"), s(.44, .34, .4, 4.94, .5, -4.44, "lib_oak_dark")] # Crates under the stair
q += [b(.66, .04, .54, 5.0, y, -4.42, DARK) for y in (.06, .4)] + [b(.3, .1, .004, 5.0, .22, -4.167, CARD)]
q += [s(.9, .3, .3, 6.05, 0, -.5, "lib_oak_dark", r=.01), s(.32, .26, .3, 5.9, .3, -.5, "lib_brick")] # Bricks left over
q += [b(.22, .07, .1, 5.2 + .24 * i, .0, -.32 - .03 * (i % 2), "lib_brick", turn=[0, 9 * i, 0]) for i in range(2)]
PROPS["lib_walls_low"] = prop(q)
PROPS["lib_walls_chair"] = prop([b(.42, .03, .4, 0, .43, 0, DARK_L, r=.01), b(.36, .03, .34, 0, .455, .01, LEATHER_L, r=.014)] + [b(.035, .43, .035, sx * .18, 0, .17, DARK_L, r=.006) for sx in (-1, 1)] + [b(.035, .95, .035, sx * .18, 0, -.18, DARK_L, r=.006, turn=[-4, 0, 0]) for sx in (-1, 1)]
    + [b(.36, .1, .02, 0, .82, -.208, DARK_L, r=.008), b(.34, .05, .016, 0, .66, -.197, DARK_L, r=.006)] + [b(.02, .02, .33, sx * .18, .18, -.01, DARK_L) for sx in (-1, 1)] + [hit(.42, .48, .42, 0, 0, 0)], seats=[{"at": [0, .485, .02], "size": [.5, .95, .5]}])

# --- The room of lost books: an octagon 4.6 m across, about (-5, -2.4)
OX, OZ, FLAT, SIDE = -5.0, -2.4, 2.3, 1.905
LOST_ROWS = [.2, .56, .92, 1.28, 1.64, 2.0]
q = [hit(1.88, 2.5, .2, 0, 0, 0), b(1.88, 2.5, .02, 0, 0, -.09, DARK), b(1.9, .14, .23, 0, 0, .005, DARK, r=.008), b(1.9, .06, .22, 0, 2.36, 0, DARK)]
q += [b(.04, 2.4, .2, x, .1, 0, DARK) for x in (-.93, -.31, .31, .93)] + [b(1.86, .022, .18, 0, y - .022, 0, DARK) for y in LOST_ROWS] + [b(.022, 2.2, .012, x, .16, .104, GILT_FLAT) for x in (-.93, -.31, .31, .93)]
PROPS["lib_walls_lost_case"] = prop(q)
def octagon(r): # Corners, for a circle that touches its sides at r
    return [[r / math.cos(math.pi / 8) * math.cos(math.pi / 8 + i * math.pi / 4), r / math.cos(math.pi / 8) * math.sin(math.pi / 8 + i * math.pi / 4)] for i in range(8)]
def slab(r, thick, y, mat): # An octagon lying flat
    pts = octagon(r); low = min(p[1] for p in pts)
    return prism([[x, z - low] for x, z in pts], thick, 0, y - (-low) + thick / 2, 0, mat, turn=[90, 0, 0])
corners = octagon(FLAT + .02)
q = [slab(1.95, .008, .001, BLACK), slab(1.9, .008, .003, CARPET), slab(2.42, .05, 2.76, NIGHT)]
for i, (x, z) in enumerate(corners):
    q += [cyl(.13, 2.62, x, 0, z, DARK), cyl(.17, .12, x, 0, z, DARK), cyl(.17, .06, x, 2.42, z, GILT_FLAT)]
    x2, z2 = corners[(i + 1) % 8]
    turn = [0, -math.degrees(math.atan2(z2 - z, x2 - x)), 0]
    long = math.dist((x, z), (x2, z2))
    q += [b(long, .26, .09, (x + x2) / 2, 2.5, (z + z2) / 2, DARK, turn=turn), b(long, .03, .15, (x + x2) / 2, 2.52, (z + z2) / 2, GILT_FLAT, turn=turn)]
rng = __import__("random").Random(24)
for i in range(70): # Stars, thinly, and one gap where a bright one should be
    a, r = rng.random() * math.tau, 2.1 * math.sqrt(rng.random())
    q.append(b(.02, .006, .02, r * math.cos(a), 2.752, r * math.sin(a), "#e8cf8c g0.7", turn=[0, 45, 0]) if i % 5 else b(.035, .006, .035, r * math.cos(a), 2.752, r * math.sin(a), "#f0dca0 g1", turn=[0, 45, 0]))
q += [cyl(.012, .62, 0, 2.14, 0, BRASS), lathe([[0, 0], [.05, 0], [.05, .02], [0, .04]], 0, 2.72, 0, BRASS, sides=16)] # The black glass lamp
q += [lathe([[.24, 0], [.25, .005], [.2, .11], [.1, .17], [.03, .19], [0, .19]], 0, 1.98, 0, "#0b0c12 r0.08", sides=28), lathe([[0, 0], [.1, .004], [.19, .07], [.19, .075], [0, .075]], 0, 1.985, 0, GLOW, sides=20)]
q += [lathe([[0, 0], [.3, 0], [.31, .03], [.2, .06], [.07, .12], [.05, .4], [.09, .62], [.06, .66], [0, .66]], 0, .008, 0, DARK, sides=24), lathe([[0, 0], [.5, 0], [.52, .012], [.52, .03], [.5, .042], [0, .042]], 0, .67, 0, OAK, sides=32), lathe([[0, 0], [.46, 0], [.46, .003], [0, .003]], 0, .711, 0, LEATHER, sides=32), hit(.8, .71, .8, 0, 0, 0)]
PROPS["lib_walls_lost_room"] = prop(q, script="lib/walls_lost")
# Where the south side was, on a second visit
q = [b(.09, 2.36, .24, sx * .9, 0, 0, DARK) for sx in (-1, 1)] + [b(1.88, .1, .24, 0, 2.32, 0, DARK)]
q += [prism([[-.86, 0], [-.86, .3], [.86, .3], [.86, 0], [.7, .14], [.4, .22], [0, .25], [-.4, .22], [-.7, .14]], .16, 0, 2.02, 0, DARK)]
PROPS["lib_walls_turning"] = prop(script="lib/walls_turning")
PROPS["lib_walls_arch"] = prop(q)
q = [b(3.0, .03, .2, 0, 1.12, 0, DARK), b(3.0, .03, .2, 0, 1.5, 0, DARK)] + [b(.03, .43, .2, x, 1.1, 0, DARK) for x in (-1.5, -.5, .5, 1.5)] + [b(3.0, .43, .012, 0, 1.1, -.094, DARK)] + [b(.16, .05, .004, -1.25 + i * .5, 1.52 - .44, .102, CARD) for i in range(6)]
PROPS["lib_walls_not_yet"] = prop(q, script="lib/walls_not_yet")

# --- The upper storey's passages, and the night desk's corner
q = []
q += [run([[-1.9, y, -4.86], [2.0, y, -4.86]], .0028, COPPER, 4) for y in (2.12, 2.165, 2.21, 2.255, 2.3)] + [b(.03, .3, .02, x, 2.07, -4.888, DARK) for x in (-1.7, -.6, .6, 1.8)]
q += [run([[-1.85, y, -1.76], [2.12, y, -1.76], [2.12, y, 1.1]], r, m) for y, r, m in ((2.5, .055, PIPE), (2.7, .03, COPPER))] + collars([[x, 2.5, -1.76] for x in (-1.2, .3, 1.6)], .055, PIPE)
q += [run([[7.8, 0, -4.7], [7.8, 4.1, -4.7]], .07, PIPE), run([[7.82, 0, -4.5], [7.82, 4.1, -4.5]], .04, COPPER)]
for x0, x1, z in ((-1.85, 1.9, -3.0), (2.1, 7.7, -2.65)):
    for k, dz in enumerate((-.21, 0, .21)):
        q.append(b(x1 - x0 - .1 * k, .022, .185, (x0 + x1) / 2 + .03 * k, .014, z + dz, DARK, r=.004))
q += [b(2.2, .012, 1.5, 6.1, 0, -.35, "lib_carpet")] # An end of carpet from downstairs
PROPS["lib_walls_high"] = prop(q)
q = [s(1.1, .035, .52, 0, .72, 0, DARK_L, r=.008), b(1.0, .09, .46, 0, .63, 0, OAK_L)] + [s(.05, .7, .05, sx * .5, 0, sz * .21, OAK_L, r=.006) for sx in (-1, 1) for sz in (-1, 1)]
q += [b(.34, .006, .24, .05, .755, .05, "#22355c r0.8"), b(.16, .03, .11, .34, .755, .06, BLACK, r=.006), b(.13, .006, .08, .34, .784, .06, "#5a2030 r0.95")]
q += [b(.11, .004 * (i + 1), .15, -.32, .755, .08, CARD, turn=[0, i * 3, 0]) for i in range(4)]
q += [lathe([[0, 0], [.036, 0], [.04, .01], [.042, .085], [.038, .085], [.036, .012], [0, .012]], -.12, .755, -.14, "#c9c2ae r0.3", sides=18), lathe([[0, 0], [.036, 0], [.036, .003], [0, .003]], -.12, .825, -.14, "#4a2a14 r0.2", sides=18), tube([[-.082, .82, -.14], [-.055, .81, -.14], [-.055, .785, -.14], [-.08, .775, -.14]], .005, "#c9c2ae r0.3", sides=6)]
PROPS["lib_walls_night"] = prop(q, script="lib/walls_night")
q = [b(1.5, .03, .22, 0, 1.55, .11, DARK_L)] + [b(.03, .16, .18, sx * .6, 1.39, .1, IRON_L) for sx in (-1, 1)]
q += [b(.9, .06, .03, 0, 1.15, .015, OAK_L, r=.006)] + [tube([[x, 1.18, .03], [x, 1.18, .08], [x, 1.21, .1]], .008, BRASS_L, sides=6) for x in (-.35, 0, .35)]
q += [b(.3, .9, .1, -.35, .3, .1, "#2a3040 r0.95", r=.045), b(.12, .75, .09, -.51, .36, .1, "#2a3040 r0.95", r=.04), b(.12, .75, .09, -.19, .36, .1, "#2a3040 r0.95", r=.04), b(.24, .06, .11, -.35, 1.15, .1, "#1e2432 r0.95", r=.025)] # A coat
q += [lathe([[0, 0], [.15, 0], [.155, .006], [.09, .012], [.08, .1], [.04, .115], [0, .105]], 0, 1.13, .11, "#23262c r0.95", sides=22, turn=[62, 0, 0])]
q += [b(.16, .22, .1, -.5, 1.58, .11, "#6e2a22 r0.5 m0.2", r=.01), lathe([[0, 0], [.05, 0], [.052, .14], [.04, .15], [0, .15]], .0, 1.58, .1, "#c9c2ae r0.35", sides=16), b(.03, .2, .14, .3, 1.58, .1, "#34453f r0.7"), b(.035, .19, .14, .336, 1.58, .1, "#5a2a1f r0.7"), b(.14, .035, .2, .5, 1.58, .11, "#7a5a3a r0.7", turn=[0, 12, 0])]
PROPS["lib_walls_shelf"] = prop(q)

# --- Augusta's study
q = [b(1.42, .045, .76, 0, .72, 0, DARK_L, r=.012), b(1.18, .005, .54, 0, .765, .03, LEATHER_L), hit(1.42, .78, .76, 0, 0, 0)] # Desk, its front at +Z
for sx in (-1, 1):
    q += [b(.36, .02, .66, sx * .5, .12, 0, OAK_L), b(.36, .02, .66, sx * .5, .52, 0, OAK_L), b(.36, .6, .02, sx * .5, .12, -.32, OAK_L), b(.018, .6, .66, sx * .5 - .171, .12, 0, OAK_L), b(.018, .6, .66, sx * .5 + .171, .12, 0, OAK_L), b(.36, .17, .3, sx * .5, .535, 0, OAK_L), b(.4, .12, .7, sx * .5, 0, 0, DARK_L, r=.008)] + panel(.24, .5, sx * .5, .17, -.332, out=-1)
q += [b(.62, .1, .6, 0, .62, -.02, OAK_L)]
q += [lathe([[0, 0], [.028, 0], [.03, .02], [.022, .036], [.012, .04], [0, .04]], .52, .77, -.22, "#1a2440 r0.15", sides=16), tube([[.52, .81, -.22], [.545, .9, -.24], [.57, .98, -.27]], .0025, "#e0d8c4 r0.8", sides=5)] # Ink and a pen
q += [b(.15, .012, .21, .42, .765, .0, PAPER, turn=[0, 12, 0]), b(.13, .014, .19, .45, .777, .02, CARD, turn=[0, -6, 0]), b(.03, .025, .03, -.6, .77, -.28, BRASS_L), lathe([[0, 0], [.03, 0], [.034, .006], [0, .03]], -.38, .77, -.26, "#b9a67c r0.6", sides=14)]
PROPS["lib_walls_desk"] = prop(q, script="lib/walls_desk")
q = [lathe([[0, 0], [.09, 0], [.095, .012], [.05, .024], [.014, .034], [.012, .3], [.02, .32], [0, .32]], 0, 0, 0, BRASS_L, sides=24), tube([[.05, .3, .05], [.05, .2, .05]], .0018, BRASS_L, sides=4), sph(.012, .012, .012, .05, .19, .05, BRASS_L, 8)]
PROPS["lib_walls_lamp"] = prop(q, script="lib/walls_lamp")
q = [s(1.5, .1, .4, 0, 0, .12, STONE), hit(1.36, 1.2, .3, 0, 0, .02)]
q += [b(.24, 1.02, .2, sx * .54, .1, .06, STONE, r=.01) for sx in (-1, 1)] + [b(1.32, .2, .2, 0, 1.02, .06, STONE, r=.01), b(1.5, .05, .32, 0, 1.22, .1, DARK_L, r=.014), b(1.42, .04, .27, 0, 1.18, .085, OAK_L, r=.012)]
q += [b(.84, .9, .02, 0, .1, -.05, SOOT), b(.84, .02, .2, 0, .1, .02, SOOT)] + [b(.02, .9, .18, sx * .42, .1, .03, "lib_brick") for sx in (-1, 1)]
q += [b(.56, .012, .012, 0, .24, .06 + i * .035 - .04, IRON_L) for i in range(4)] + [tube([[sx * .27, .1, .16], [sx * .27, .3, .17], [sx * .27, .36, .17]], .012, IRON_L) for sx in (-1, 1)] + [sph(.045, .045, .045, sx * .27, .36, .17, BRASS_L, 12) for sx in (-1, 1)]
q += [b(.3, .06, .012, 0, 1.09, .165, OAK_L, r=.004)]
PROPS["lib_walls_fire"] = prop(q, script="lib/walls_fire")
q = [b(.36, .04, .02, 0, 0, 0, DARK_L), lathe([[0, 0], [.155, 0], [.165, .012], [.15, .03], [.13, .034], [0, .034]], 0, .17 - .017, .02, WORN, turn=[90, 0, 0], sides=36), lathe([[0, 0], [.13, 0], [.13, .0016], [0, .0016]], 0, .1692, .0383, "#e8dcc0 r0.8 g0.12", turn=[90, 0, 0], sides=36)]
PROPS["lib_walls_clock"] = prop(q[1:], script="lib/walls_clock")
q = [b(1.28, .06, .16, 0, .86, .06, OAK_L, r=.012), b(1.3, .1, .14, 0, 1.91, .07, OAK_L, r=.014)] + [b(.05, 1.02, .12, sx * .57, .91, .06, OAK_L, r=.01) for sx in (-1, 1)] # The window that can't be one
q += [b(1.1, 1.0, .01, 0, .92, .008, "#e8dcc0 r0.9 g0.35")]
q += [tube([[-.84, 2.02, .15], [.84, 2.02, .15]], .012, BRASS_L)] + [sph(.04, .04, .04, sx * .85, 2.0, .15, BRASS_L, 12) for sx in (-1, 1)]
for sx in (-1, 1):
    q += [b(.055, 1.42, .05, sx * (.6 + i * .04), .57, .13 + .018 * (i % 2), LAPIS, r=.024) for i in range(5)] + [b(.24, .03, .08, sx * .68, 1.1, .14, GILT_FLAT, r=.012)]
PROPS["lib_walls_window"] = prop(q, script="lib/walls_window")
q = [b(.62, .74, .03, 0, 1.12, .015, DARK_L, r=.01), b(.56, .68, .008, 0, 1.15, .032, OAK_L, r=.004)] + [b(.6, .035, .05, 0, 1.86, .025, DARK_L, r=.012)]
PROPS["lib_walls_bells"] = prop(q, script="lib/walls_bells")
q = [s(.8, .035, .46, 0, .7, 0, DARK_L, r=.01), b(.72, .08, .4, 0, .62, 0, OAK_L)] + [s(.045, .68, .045, sx * .36, 0, sz * .19, OAK_L, r=.006) for sx in (-1, 1) for sz in (-1, 1)] + [b(.74, .02, .4, 0, .16, 0, DARK_L)] # The dictating machine
q += [b(.34, .11, .24, -.18, .735, .0, "#1c1a19 r0.4", r=.012), b(.36, .02, .26, -.18, .735, .0, OAK_L, r=.006), b(.2, .02, .05, -.18, .845, -.05, IRON_L), b(.018, .07, .05, -.28, .845, .02, BRASS_L), b(.018, .07, .05, -.09, .845, .02, BRASS_L)]
q += [tube([[-.18, .93, -.02], [-.18, 1.0, -.06], [-.16, 1.06, -.1]], .009, "#1c1a19 r0.4", sides=8), lathe([[.012, 0], [.02, .06], [.045, .13], [.1, .19], [.105, .19], [.04, .12], [.01, .0]], -.155, 1.04, -.03, "#1c1a19 r0.35 m0.3", turn=[38, 0, 0], sides=22)]
q += [b(.3, .02, .13, .22, .735, .06, OAK_L, r=.004), b(.2, .13, .012, -.18, .19, .0, CARD)]
PROPS["lib_walls_cylinders"] = prop(q, script="lib/walls_cylinders")
PROPS["lib_walls_book"] = prop(script="lib/walls_book")
PROPS["lib_walls_daybed"] = prop([hit(1.95, .46, .82, 0, 0, 0), hit(.1, .8, .82, -.94, 0, 0), b(.5, .11, .34, .66, .47, -.1, LAPIS, r=.05, turn=[0, 0, 14]), b(.75, .03, .84, -.5, .45, -.04, "#5c7f73 r0.95", r=.014)], models=[model("vintage_day_bed")], script="lib/walls_daybed", seats=[{"at": [-.25, .47, .05], "size": [1.0, .9, .85]}])
PROPS["lib_walls_armchair"] = prop([hit(.82, .42, .74, 0, 0, 0), hit(.82, 1.0, .16, 0, 0, -.32)], models=[model("ArmChair_01")], seats=[{"at": [0, .46, .02], "size": [.85, 1.0, .8]}])
# Paneling, ceiling and everything that keeps the study a room, in plan coordinates
X0, X1, Z0, Z1, TOP = -7.86, -2.14, -4.86, 1.16, 3.02
q = [b(X1 - X0, .03, Z1 - Z0, (X0 + X1) / 2, TOP, (Z0 + Z1) / 2, "#cfc6ae r0.95")]
q += [b(X1 - X0, .12, .12, (X0 + X1) / 2, TOP - .12, z, OAK) for z in (-3.4, -1.85, -.3)] + [b(.14, .09, Z1 - Z0, x, TOP - .09, (Z0 + Z1) / 2, OAK) for x in (X0 + .07, X1 - .07)] + [b(X1 - X0, .09, .14, (X0 + X1) / 2, TOP - .09, z, OAK) for z in (Z0 + .07, Z1 - .07)]
def wainscot(a, c, fixed, along, out): # Between a and c along x or z, on the wall at `fixed`
    long = abs(c - a); n = max(1, round(long / .62)); made = []
    def put(w, h, d, at, y, off, mat, r=None):
        x, z = (at, fixed + out * off) if along == "x" else (fixed + out * off, at)
        made.append(b(*((w, h, d) if along == "x" else (d, h, w)), x, y, z, mat, r=r))
    put(long, 1.0, .02, (a + c) / 2, 0, .01, DARK); put(long, .05, .05, (a + c) / 2, 1.0, .025, OAK, .012); put(long, .12, .035, (a + c) / 2, 0, .018, DARK, .008)
    for i in range(n):
        put(long / n - .12, .72, .018, a + (c - a) * (i + .5) / n, .2, .022, OAK, .007)
    return made
q += wainscot(X0, -5.6, Z1, "x", -1) + wainscot(-4.4, X1, Z1, "x", -1) + wainscot(X0, X1, Z0, "x", 1) + wainscot(Z0, Z1, X0, "z", 1) + wainscot(Z0, -3.85, X1, "z", -1) + wainscot(-2.75, Z1, X1, "z", -1)
q += [b(.06, 2.2, .14, -2.08, 0, z, OAK, r=.01) for z in (-3.8, -2.8)] + [b(.06, .12, 1.14, -2.08, 2.16, -3.3, OAK, r=.01)]
q += [b(.05, 2.24, .13, X1 - .025, 0, z, OAK, r=.01) for z in (-3.84, -2.76)] + [b(.06, .13, 1.3, X1 - .03, 2.2, -3.3, OAK, r=.012)]
q += [b(.13, 2.14, .05, -5 + sx * .545, 0, Z1 - .025, OAK, r=.01) for sx in (-1, 1)] + [b(1.32, .13, .06, -5, 2.1, Z1 - .03, OAK, r=.012)] # The way in from the passage
q += [b(2.7, .008, 2.0, -4.75, .001, -1.15, CARPET), b(2.76, .006, 2.06, -4.75, .0, -1.15, GILT_FLAT)]
PROPS["lib_walls_study"] = prop(q)
PROPS["lib_walls_low_case"] = prop([hit(1.5, .95, .3, 0, 0, 0), b(1.5, .95, .02, 0, 0, -.14, DARK_L), b(1.54, .08, .32, 0, 0, 0, DARK_L, r=.008), b(1.56, .04, .33, 0, .92, 0, OAK_L, r=.01)] + [b(.03, .9, .3, x, .05, 0, OAK_L) for x in (-.735, 0, .735)] + [b(1.46, .02, .28, 0, y - .02, 0, OAK_L) for y in (.1, .5)], script="lib/walls_books")
q = [s(.42, .03, .42, 0, .58, 0, DARK_L, r=.01), b(.36, .02, .36, 0, .18, 0, OAK_L)] + [b(.035, .58, .035, sx * .17, 0, sz * .17, DARK_L, r=.006) for sx in (-1, 1) for sz in (-1, 1)] # What is beside the armchair
q += [lathe([[0, 0], [.07, 0], [.078, .008], [0, .006]], .06, .61, .07, "#e6e2d6 r0.25", sides=20), lathe([[0, 0], [.022, 0], [.042, .045], [.038, .045], [.02, .006], [0, .006]], .06, .618, .07, "#e6e2d6 r0.25", sides=20), lathe([[0, 0], [.036, 0], [0, .001]], .06, .654, .07, "#5a3010 r0.2", sides=16)]
q += [b(.13, .024, .19, -.09, .61, -.05, "#6b3a25 r0.8", turn=[0, 20, 0]), b(.122, .018, .182, -.09, .613, -.05, PAPER, turn=[0, 20, 0]), b(.14, .03, .2, 0, .2, 0, "#22355c r0.8", turn=[0, -15, 0]), b(.13, .026, .19, .01, .23, 0, "#5c7f73 r0.8", turn=[0, 8, 0])]
PROPS["lib_walls_side_table"] = prop(q)
q = [lathe([[.0, 0], [.11, 0], [.14, .3], [.132, .3], [.104, .01], [0, .01]], 0, 0, 0, "#8a6a42 r0.9", sides=14), hit(.24, .3, .24, 0, 0, 0)] + [sph(.075, .065, .07, x, y, z, "#e4d9bd r0.95", 7) for x, y, z in ((.02, .05, .03), (-.05, .09, -.03), (.05, .12, -.04), (0, .16, .05), (-.03, .21, 0))]
PROPS["lib_walls_basket"] = prop(q)
q = [b(.12, .012, .12, 0, 0, 0, WORN, r=.004), b(.092, .13, .092, 0, .016, 0, "#ffb868 g1.1"), b(.12, .012, .12, 0, .148, 0, WORN, r=.004), lathe([[0, 0], [.062, 0], [.03, .035], [.012, .045], [0, .045]], 0, .16, 0, WORN, sides=4), tube([[-.03, .2, 0], [-.028, .24, 0], [0, .256, 0], [.028, .24, 0], [.03, .2, 0]], .0035, WORN, sides=6)] # A lanthorn
q += [b(.01, .14, .01, sx * .05, .012, sz * .05, WORN) for sx in (-1, 1) for sz in (-1, 1)]
PROPS["lib_walls_lantern"] = prop(q)
PROPS["lib_walls_passage"] = prop(script="lib/walls_passage")
PROPS["lib_walls_gas"] = prop(script="lib/walls_gas")

BRACKETS = { # id: x, z, yaw, storey. They light in turn as somebody walks by.
    "entry": (3.6, .1, 0, 0), "corner": (7.9, .72, -90, 0), "east": (6.78, -1.5, 90, 0), "stair": (7.9, -3.4, -90, 0), "lane": (4.9, -2.38, 180, 0), "weights": (4.6, -2.22, 0, 0),
    "back": (.55, -1.7, 180, 0), "tally": (-1.55, -4.9, 0, 0), "top": (1.5, -1.7, 180, 1), "landing": (-1.3, -4.9, 0, 1), "loft": (4.95, -1.58, 180, 1), "far": (7.9, -3.3, -90, 1),
}


def place():
    low = [
        P("walls_panel_door", "lib_walls_panel_door", 5, 1.3), P("walls_shelf_door", "lib_walls_shelf_door", -8, -4.3, -90), P("walls_low", "lib_walls_low", 0, 0),
        P("walls_passage", "lib_walls_passage", 0, 0), P("walls_gas", "lib_walls_gas", 0, 0),
        P("walls_spy_hall", "lib_walls_spy", 5.575, 1.2, 180, room="the Reading Room", trick="lamp", trick_at=[-3.4, 0, -4.6]), P("walls_spy_stairs", "lib_walls_spy", 7.9, -.9, -90, room="the stair hall", trick="umbrella", trick_at=[.3, 0, -4.4]),
        P("walls_spy_bindery", "lib_walls_spy", .3, -4.9, 0, room="the bindery", trick="chair", trick_at=[0, 0, -2.4]),
        P("walls_tube", "lib_walls_tube", 2.1, .65, 90), P("walls_counterweight", "lib_walls_counterweight", 2.1, -.75, 90),
        P("walls_lost", "lib_walls_lost_room", OX, OZ), P("walls_turning", "lib_walls_turning", OX, OZ + FLAT + .1, 180), P("walls_not_yet", "lib_walls_not_yet", -4.6, 1.09, 180), P("walls_not_yet_chair", "lib_walls_chair", -7.35, .66, 90),
        P("walls_notice", "document", 3.05, .11, 0, y=1.5, text="lib_walls/notice", standing=True, fixed=True),
        P("walls_slip", "document", OX + .12, OZ + .15, 25, y=.716, text="lib_walls/shelfmark"),
    ]
    for k, a in (("n", 0), ("ne", -45), ("se", -135), ("sw", 135), ("w", 90)):
        r = math.radians(a)
        low.append(P(f"walls_lost_{k}", "lib_walls_lost_case", OX - math.sin(r) * (FLAT + .1), OZ - math.cos(r) * (FLAT + .1), a))
    high = [
        P("walls_high", "lib_walls_high", 0, 0), P("walls_portrait_door", "lib_walls_portrait_door", -5, 1.3), P("walls_study", "lib_walls_study", 0, 0),
        P("walls_spy_gallery", "lib_walls_spy", 3.4, 1.2, 180, room="the Reading Room, from above", trick="dart", trick_at=[0, .4, -6]), P("walls_spy_landing", "lib_walls_spy", 7.9, -2.3, -90, room="the head of the stairs"),
        P("walls_spy_maps", "lib_walls_spy", .3, -4.9, 0, room="the map room"), P("walls_spy_stacks", "lib_walls_spy", X0, .35, 90, room="the stacks", trick="light", trick_at=[.6, 1.4, -5]),
        P("walls_night", "lib_walls_night", 6.3, .72, 180), P("walls_night_chair", "lib_walls_chair", 6.3, -.02, 0), P("walls_night_shelf", "lib_walls_shelf", 7.9, -.3, -90),
        P("walls_night_slips", "document", 6.62, .64, 176, y=.7785, text="lib_walls/night_slips"),
        P("walls_rules", "document", 5.25, 1.19, 180, y=1.55, text="lib_walls/rules", standing=True, fixed=True),
        P("walls_desk", "lib_walls_desk", X0 + .42, -2.3, 90), P("walls_desk_chair", "lib_walls_chair", X0 + 1.12, -2.3, -90), P("walls_lamp", "lib_walls_lamp", X0 + .24, -2.82, 90, y=.77), P("walls_book", "lib_walls_book", X0 + .5, -2.26, 90, y=.772),
        P("walls_window", "lib_walls_window", X0, -2.3, 90), P("walls_fire", "lib_walls_fire", X1, -.55, -90), P("walls_clock", "lib_walls_clock", X1, -.55, -90, y=1.75), P("walls_armchair", "lib_walls_armchair", -3.75, .15, -125),
        P("walls_daybed", "lib_walls_daybed", -5.5, Z0 + .52, 0), P("walls_low_case", "lib_walls_low_case", -3.35, Z0 + .18, 0), P("walls_side_table", "lib_walls_side_table", -2.92, .72, 10), P("walls_basket", "lib_walls_basket", X0 + .32, -1.32), P("walls_case_west", "lib_walls_low_case", X0 + .18, -.42, 90), P("walls_lantern", "lib_walls_lantern", X0 + .2, -.85, 100, y=.96),
        P("walls_bells", "lib_walls_bells", -3.6, Z1 - .02, 180), P("walls_cylinders", "lib_walls_cylinders", -6.5, Z1 - .27, 180),
    ]
    for i, (name, y) in enumerate((("builders", 1.95), ("trustees", 1.95), ("reader", 1.95), ("pym", 1.95))):
        high.append(P(f"walls_letter_{name}", "document", -7.45 + i * .46, Z1 - .012, 180, y=1.62, text=f"lib_walls/{name}", standing=True, fixed=True))
    for name, (x, z, yaw, storey) in BRACKETS.items():
        (high if storey else low).append(P(f"walls_gas_{name}", "lib_walls_bracket", x, z, yaw, y=1.85))
    T = .16
    walls = on(LOW,
        wall("walls_a", [2.0, .02], [6.7, .02], BRICK, thickness=T), wall("walls_b", [6.7, .02], [6.7, -2.3], BRICK, thickness=T), wall("walls_c", [3.4, -2.3], [6.7, -2.3], BRICK, thickness=T),
        wall("walls_d", [-2.68, -4.95], [-2.68, -1.6], BRICK, [gap("walls_lost_way", 2.55, 1.2, 2.3)], thickness=T), wall("walls_e", [-2.68, -1.6], [-2.0, -1.6], BRICK, thickness=T),
    ) + on(HIGH,
        wall("walls_f", [2.0, -1.5], [7.95, -1.5], BRICK, [gap("walls_night_way", 1.9, 1.2, 2.3)], thickness=T),
        wall("walls_g", [-1.96, -4.95], [-1.96, -1.6], BRICK, [gap("walls_study_way", 1.65, .98, 2.2)], thickness=.08), wall("walls_h", [-2.1, -4.95], [-2.1, 1.25], "lib_walls_paper", [gap("walls_study_way_in", 1.65, .98, 2.2)], thickness=.08, height=TOP + .05),
        wall("walls_i", [-7.9, -4.9], [-7.9, 1.2], "lib_walls_paper", thickness=.08, height=TOP + .05), wall("walls_j", [-7.9, -4.9], [-2.1, -4.9], "lib_walls_paper", thickness=.08, height=TOP + .05),
        wall("walls_k", [-7.9, 1.2], [-2.1, 1.2], "lib_walls_paper", [gap("walls_study_out", 2.9, .97, 2.1)], thickness=.08, height=TOP + .05),
    )
    lights = on(LOW, glow("walls_light_entry", 4.6, .65, 2.2, .35, 3.5), glow("walls_light_east", 7.3, -1.8, 2.2, .35, 3.5), glow("walls_light_lane", 4.6, -3.1, 2.2, .4, 4), glow("walls_light_weights", 4.0, -1.1, 2.2, .4, 4),
                glow("walls_light_lost", OX, OZ, 1.85, 1.1, 4.5), glow("walls_light_vestibule", -7.4, -4.4, 2.2, .3, 2), glow("walls_light_cell", -4.6, .6, 2.2, .45, 4)) \
        + on(HIGH, glow("walls_light_night", 6.0, .1, 2.0, .7, 4), glow("walls_light_loft", 5.0, -2.6, 2.2, .35, 4), glow("walls_light_hearth", -2.9, -.55, .9, .7, 4, "#ffb070"), glow("walls_light_desk", X0 + .5, -2.8, 1.5, .6, 3.5), glow("walls_light_study", -5, -1.6, 2.7, .8, 6))
    return {"props": low + on(HIGH, *high), "walls": walls, "lights": lights}


def V(name, level, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
VIEWS = [
    V("panel", 28, 5, 3.6, 0), V("entry", 28, 6.4, .65, 90), V("east", 28, 7.35, .9, 0), V("lane", 28, 6.6, -3.1, 90), V("weights", 28, 5.6, -1.0, 90), V("back", 28, 1.8, -3.3, 90), V("lost", 28, -2.95, -2.4, 90), V("lost_south", 28, -5.6, -3.9, 200),
    V("shelf_in", 28, -6.4, -3.9, 100), V("shelf_out", 28, -9.75, -4.3, 270), V("stair", 28, 7.45, -4.4, 90, 25), V("portrait", 29, -5, 3.7, 0), V("landing", 29, 1.5, -3.0, 90), V("loft", 29, 2.4, -2.65, 270), V("night", 29, 4.2, -.9, 235),
    V("study", 29, -2.5, -3.3, 70), V("study_desk", 29, -5.6, -1.6, 70, -14), V("study_fire", 29, -6.6, -2.4, 255), V("study_south", 29, -5.4, -2.6, 180), V("cell", 28, -2.6, .66, 90),
    V("spy_stairs", 28, 7.3, -.9, 270, station="Generated/Props/WallsSpyStairs/Station", use=True), V("spy_stacks", 29, -7.2, .35, 90, station="Generated/Props/WallsSpyStacks/Station", use=True),
]
