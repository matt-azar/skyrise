"""Mrs. Adeyemi's children's room: level 28, x 8 to 20, z -15 to -5.

The giant pop-up book lies in the middle, turned to whoever comes from the stairs. Story hour is in the
northeast corner, the hollow tree in the northwest one, the boat, the dollhouse and the desk along the south.
The pictures and tales come from tools/assets/lib_children.py, and scripts are game/props/lib/children_*.gd.
"""
from lib_kit import *

OAKY, DARKY, LAPIS_CLOTH, RED, GOLD, GREEN, PLUM = "lib_oak", "lib_oak_dark", "#2b4270 r0.95", "#8e3b32 r0.95", "#b58c42 r0.95", "#5c7f73 r0.95", "#6e4a6a r0.95"
PROPS = {}


def turned(points, x, z, y=0, mat=OAKY, sides=16): return lathe(points, x, y, z, mat, sides)
def leg(x, z, h): return turned([[.028, 0], [.032, .02], [.02, .05], [.03, h * .3], [.022, h * .6], [.034, h - .1], [.034, h]], x, z)
def soft(w, h, d, x, y, z, mat, yaw=0, tip=0): return b(w, h, d, x, y, z, mat, r=round(min(w, h, d) * .45, 3), turn=[tip, yaw, 0])


# The pop-up book: a round step, then the book's boards and pages. The paper is the script's.
RIM = [hit(4.9, .07, 1.6, 0, 0, 0), hit(4.3, .07, 2.9, 0, 0, 0), hit(3.2, .07, 4.1, 0, 0, 0), hit(1.6, .07, 4.9, 0, 0, 0)]
PROPS["lib_children_popup"] = prop(RIM + [
    lathe([[2.62, 0], [2.64, .01], [2.64, .045], [2.6, .062], [2.52, .07], [0, .07]], 0, 0, 0, OAKY, 64), lathe([[2.44, 0], [2.44, .003], [0, .0035]], 0, .07, 0, "#22355c r0.95", 64),
    s(4.0, .022, 3.16, 0, .072, 0, "#7c2a22 r0.75", r=.008), s(1.93, .036, 3.02, -.968, .094, 0, PAPER), s(1.93, .036, 3.02, .968, .094, 0, PAPER)]
    + [b(1.94, .0015, 3.025, sx * .968, .1 + i * .009, 0, "#b9a985 r0.95") for sx in (-1, 1) for i in range(3)], script="lib/children_popup")

# Story hour
PROPS["lib_children_story"] = prop([], models=[model("Rockingchair_01")], script="lib/children_story", seats=[{"at": [.95, .45, -.85], "size": [.62, 1.0, .62]}])
PROPS["lib_children_rug"] = prop([lathe([[1.5, 0], [1.5, .006], [1.44, .01], [0, .01]], 0, 0, 0, "#22355c r0.95", 56)] + [lathe([[r, 0], [r, .0015], [0, .0015]], 0, .01 + i * .0016, 0, c, 56) for i, (r, c) in enumerate(((1.36, "#c0a263 r0.95"), (1.31, "#7c3a30 r0.95"), (.98, "#c0a263 r0.95"), (.94, "#2f4a45 r0.95"), (.42, "#c0a263 r0.95"), (.38, "#22355c r0.95")))]
    + [cyl(.1, .0012, 1.15 * math.sin(a), .0195 - .0062, 1.15 * math.cos(a), "#d9c28a r0.95") for a in (math.tau * i / 16 for i in range(16))]
    + [prism([[(.3 if k % 2 == 0 else .12) * math.sin(math.pi * k / 5), .3 + (.3 if k % 2 == 0 else .12) * math.cos(math.pi * k / 5)] for k in range(9, -1, -1)], .0015, 0, .0205, .3, "#d9c28a r0.95", turn=[-90, 0, 0])])
for name, one, two in (("red", RED, GOLD), ("lapis", LAPIS_CLOTH, GREEN), ("gold", GOLD, PLUM), ("green", GREEN, RED)):
    PROPS[f"lib_children_cushion_{name}"] = prop([soft(.54, .15, .54, 0, 0, 0, one), soft(.44, .1, .44, .012, .115, -.01, two, 14), sph(.03, .02, .03, .012, .208, -.01, GILT_FLAT)], seats=[{"at": [0, .2, 0], "size": [.6, .5, .6]}])
PROPS["lib_children_basket"] = prop([b(.2, .27, .03, -.05 + i * .045, .06, .02 * (i % 2), m, turn=[0, 80 + 6 * i, -8 + 5 * i]) for i, m in enumerate((RED, LAPIS_CLOTH, GREEN, GOLD))], models=[model("wicker_basket_01", scale=.8)])

# Cases, and what has been left on top of them
PROPS["lib_children_case"] = case(3, 3, cornice=False)
PROPS["lib_children_toys"] = prop([b(.2, .032, .15, -.4, 0, 0, "#8e3b32 r0.7", turn=[0, 12, 0]), b(.19, .028, .14, -.4, .032, .005, "#22355c r0.7", turn=[0, -8, 0]), b(.17, .025, .13, -.41, .06, 0, "#a8823e r0.7", turn=[0, 20, 0]),
    *[b(.05, .05, .05, .05 + (i % 3) * .056 + (i // 3) * .028, (i // 3) * .05, 0, c, r=.004, turn=[0, 5 * i, 0]) for i, c in enumerate(("#d0b487 r0.7", "#c2a477 r0.7", "#d0b487 r0.7", "#c2a477 r0.7", "#d0b487 r0.7"))],
    lathe([[0, 0], [.008, .012], [.05, .055], [.055, .07], [.045, .082], [.012, .09], [.009, .13], [0, .132]], .5, 0, 0, "#a33a2c r0.4", turn=[0, 0, 24])])
# Noah's ark, much handled, with whoever is still aboard
ARK = [prism([[-.2, 0], [.2, 0], [.26, .1], [-.26, .1]], .13, 0, 0, 0, "#8a5a34 r0.7"), b(.26, .09, .1, 0, .1, 0, "#c9b07c r0.7"), prism([[-.16, 0], [.16, 0], [0, .07]], .13, 0, .19, 0, "#a33a2c r0.7"), b(.035, .05, .004, 0, .1, .051, "#3a2a1e r0.8")]
def beast(x, z, w, h, mat, yaw=0): return [b(w, h * .5, .022, x, h * .42, z, mat, r=.004, turn=[0, yaw, 0]), b(.012, h * .45, .02, x - w * .36, 0, z, mat), b(.012, h * .45, .02, x + w * .36, 0, z, mat), b(w * .35, h * .35, .02, x + w * .55, h * .7, z, mat, r=.004)]
PROPS["lib_children_ark"] = prop(ARK + [q for i, (w, h, m) in enumerate(((.075, .075, "#8d8f94 r0.7"), (.07, .07, "#8d8f94 r0.7"), (.05, .06, "#c99a4a r0.7"), (.05, .055, "#c99a4a r0.7"), (.035, .035, "#e4d9bd r0.8"))) for q in beast(.38 + i * .1, .02 * (-1) ** i, w, h, m)])

# Low tables and stools
def table(w, d, h, mat=OAKY): return [s(w, .032, d, 0, h - .032, 0, mat, r=.008), b(w - .1, .06, d - .1, 0, h - .09, 0, OAK_DARK), *[leg(sx * (w / 2 - .07), sz * (d / 2 - .07), h - .032) for sx in (-1, 1) for sz in (-1, 1)], hit(w - .06, h, d - .06, 0, 0, 0)]
PROPS["lib_children_stamps"] = prop(table(1.2, .68, .64), script="lib/children_stamps")
PROPS["lib_children_train"] = prop(table(1.6, .62, .52), script="lib/children_train")
PROPS["lib_children_flip"] = prop([], script="lib/children_flip")
for name, cloth in (("a", RED), ("b", LAPIS_CLOTH), ("c", GREEN)):
    PROPS[f"lib_children_stool_{name}"] = prop([lathe([[.15, 0], [.17, .02], [.17, .035], [0, .036]], 0, .27, 0, OAKY), soft(.32, .07, .32, 0, .3, 0, cloth), hit(.3, .33, .3, 0, 0, 0)] + [tube([[.13 * math.sin(a), 0, .13 * math.cos(a)], [.09 * math.sin(a), .28, .09 * math.cos(a)]], .014, OAKY) for a in (.5, .5 + math.tau / 3, .5 + 2 * math.tau / 3)], seats=[{"at": [0, .37, 0], "size": [.42, .6, .42]}])

PROPS["lib_children_boat"] = prop([sph(2.5, .022, 3.9, 0, -.011, 0, "#2f527c r0.95", 48), sph(2.2, .022, 3.5, 0, -.009, 0, "#3f6890 r0.95", 48)]
    + [tube([[x0 + .055 * i, .0135, z0 + .03 * math.sin(i * 1.5)] for i in range(9)], .006, "#d9d2b8 r0.95", sides=5) for x0, z0 in ((-1.12, -.3), (-1.0, .9), (.62, .45), (.66, -.8), (-.95, -1.15), (.5, 1.42), (-.4, 1.68))]
    + [b(.09, .14, 1.0, sx * .32, 0, .3, OAK_DARK, turn=[0, 0, sx * 14]) for sx in (-1, 1)], script="lib/children_boat")
PROPS["lib_children_tree"] = prop([], script="lib/children_tree")
PROPS["lib_children_moons"] = prop([], script="lib/children_moons")
PROPS["lib_children_frieze"] = prop([], script="lib/children_frieze")
PROPS["lib_children_picture"] = prop([], script="lib/children_picture")
PROPS["lib_children_sign"] = prop([], script="lib/children_sign")
PROPS["lib_children_heights"] = prop([], script="lib/children_heights")
PROPS["lib_children_jar"] = prop([], script="lib/children_jar")
PROPS["lib_children_globe"] = prop([], script="lib/children_globe")

# Her desk
PROPS["lib_children_desk"] = prop([s(1.15, .034, .52, 0, .71, 0, OAKY, r=.01), b(1.05, .13, .012, 0, .585, -.22, OAKY), b(.16, .13, .4, -.45, .585, .02, OAKY), b(.16, .13, .4, .45, .585, .02, OAKY), b(1.05, .02, .42, 0, .57, .0, OAK_DARK),
    *[leg(sx * .5, sz * .2, .6) for sx in (-1, 1) for sz in (-1, 1)], hit(1.12, .74, .46, 0, 0, -.02),
    b(.24, .006, .17, .02, .744, .1, "#e4d9bd r0.95", turn=[0, 8, 0]), b(.24, .006, .17, .02, .75, .1, "#efe6cf r0.95", turn=[0, 3, 0]), cyl(.009, .17, .16, .754, .1, "#a33a2c r0.4", turn=[90, 30, 0])], script="lib/children_desk")

# The shadow theater
PROPS["lib_children_shadows"] = prop([hit(1.3, 1.9, .16, 0, 0, -.03), *[b(.07, .98, .07, sx * .56, 0, -.02, OAKY) for sx in (-1, 1)], *[b(.09, .05, .34, sx * .56, 0, 0, OAKY, r=.01) for sx in (-1, 1)], b(1.12, .05, .05, 0, .34, -.02, OAKY),
    b(1.28, .1, .14, 0, .92, -.02, "#22355c r0.6"), b(1.28, .1, .14, 0, 1.63, -.02, "#22355c r0.6"), *[b(.14, .62, .14, sx * .57, 1.01, -.02, "#22355c r0.6") for sx in (-1, 1)], b(1.28, .8, .02, 0, .93, -.1, OAK_DARK),
    prism([[-.64, 0], [.64, 0], [.4, .16], [.14, .2], [0, .3], [-.14, .2], [-.4, .16]], .05, 0, 1.73, -.02, "#22355c r0.6"), prism([[(.07 if k % 2 == 0 else .03) * math.sin(math.pi * k / 5), .07 + (.07 if k % 2 == 0 else .03) * math.cos(math.pi * k / 5)] for k in range(9, -1, -1)], .012, 0, 1.79, .012, GILT_FLAT),
    *[b(1.02, .008, .008, 0, y, .012, GILT_FLAT) for y in (1.0, 1.632)], *[b(.008, .64, .008, sx * .505, 1.0, .012, GILT_FLAT) for sx in (-1, 1)],
    *[b(.05, .5 - .06 * i, .03, sx * (.5 - .035 * i), 1.13 + .06 * i, .03, "#7c2a22 r0.95", r=.012) for sx in (-1, 1) for i in range(3)]], script="lib/children_shadows")

# The dollhouse on its chest of drawers. The rooms match ROOMS in children_dollhouse.gd
Y, UP, BACK, FRONT = .62, .37, -.2, .17
ROOMS = {"stacks": (-.72, -.44, 0, "#6d6658 r0.8", "#7d7a70 r0.6"), "stacks_high": (-.72, -.44, 1, "#b3a68c r0.9", "#7d7a70 r0.6"), "hall": (-.42, .12, 0, "#b7ab92 r0.9", "#7a5d42 r0.6"), "bindery": (.14, .42, 0, "#a08a68 r0.9", "#8a6238 r0.6"),
         "maps": (.14, .42, 1, "#7f9488 r0.9", "#8a6238 r0.6"), "children": (.44, .72, 0, "#c9b07c r0.9", "#3a4a7a r0.95"), "rare": (.44, .72, 1, "#6b3a34 r0.9", "#4a3220 r0.7")}
SPINES = ("#5a2a1f r0.8", "#2f3d36 r0.8", "#22355c r0.8", "#7a5a3a r0.8", "#6e2a22 r0.8", "#a08a62 r0.8")
def shelf(x, y, z, w, h, rows, yaw=0, seed=0):
    side = yaw != 0; q = [b(.05 if side else w, h, w if side else .05, x, y, z, "#5b3d22 r0.7")]
    for r in range(rows):
        n = 5
        for i in range(n):
            u = (i - (n - 1) / 2) * w * .9 / n; at = (x + .012 * (1 if yaw > 0 else -1), y + .012 + r * h / rows, z + u) if side else (x + u, y + .012 + r * h / rows, z + .012)
            q.append(b(.032 if side else w * .86 / n, h / rows * .72, w * .86 / n if side else .032, *at, SPINES[(i * 5 + r * 3 + seed) % 6]))
    return q
def little_table(x, y, z, w, d, h=.055, mat="#8a6238 r0.6"): return [b(w, .006, d, x, y + h, z, mat), b(w * .8, h, .008, x, y, z, "#5b3d22 r0.7"), b(.008, h, d * .8, x, y, z, "#5b3d22 r0.7")]
def doll():
    top = Y + 2 * UP; q = [s(1.56, .56, .46, 0, .04, -.02, OAKY, r=.01), b(1.62, .03, .5, 0, .6, -.02, OAK_DARK, r=.008), b(1.5, .04, .4, 0, 0, -.02, OAK_DARK), hit(1.5, 1.0, .42, 0, .6, -.02)]
    for i in range(3): # A chest of drawers to stand on
        for sx in (-1, 1): q += [b(.7, .15, .012, sx * .37, .08 + i * .17, .212, OAK_DARK, r=.004), cyl(.022, .02, sx * .37, .155 + i * .17, .225, BRASS, turn=[90, 0, 0])]
    q += [b(1.5, .012, .39, 0, Y - .012, -.015, "#8f8570 r0.85"), b(1.5, .76, .012, 0, Y, BACK - .012, "#a89c80 r0.85"), b(1.54, .02, .42, 0, top + .002, -.015, "#8f8570 r0.85"), *[b(.012, .75, .37, x, Y, -.015, "#cfc4a8 r0.85") for x in (-.745, -.43, .13, .43, .745)]]
    for id, (x0, x1, up, wallc, floorc) in ROOMS.items():
        high = UP * 2 if id == "hall" else UP; y = Y + UP * up; mid, wide = (x0 + x1) / 2, x1 - x0
        q += [b(wide, high - .008, .004, mid, y, BACK, wallc), b(wide, .004, .36, mid, y, -.015, floorc)]
        if up: q.append(b(wide + .02, .008, .37, mid, y - .008, -.015, "#cfc4a8 r0.85"))
    # The stacks
    for up in (0, 1):
        for i in range(3): q += shelf(-.665 + i * .085, Y + UP * up + .004, -.08, .2, .25, 4, 90 if i % 2 else -90, i + up)
    # The Reading Room: tables, lamps, tall cases, a gallery and its rail
    for x in (-.36, -.25, -.05, .06): q += shelf(x, Y + .004, -.17, .1, .3, 5, 0, int(x * 100))
    q += [b(.54, .008, .06, -.15, Y + UP - .01, -.17, "#5b3d22 r0.7"), *[b(.002, .035, .002, -.41 + i * .04, Y + UP, -.142, "#2a2a2c r0.5") for i in range(14)], b(.54, .003, .003, -.15, Y + UP + .035, -.142, "#2a2a2c r0.5")]
    for x in (-.33, -.05): q += shelf(x, Y + UP, -.18, .14, .2, 3, 0, 4)
    for x in (-.28, -.02):
        q += little_table(x, Y + .004, .03, .17, .08)
        for dx in (-.05, .05): q += [cyl(.004, .02, x + dx, Y + .065, .03, BRASS), cyl(.02, .008, x + dx, Y + .083, .03, LAMP_GLASS)]
        for dx in (-.055, 0, .055): q += [b(.022, .032, .022, x + dx, Y + .004, .088, "#5b3d22 r0.7"), b(.022, .04, .004, x + dx, Y + .034, .099, "#5b3d22 r0.7")]
    # The bindery: a press, a bench and hanging sheets
    q += [*little_table(.35, Y + .004, -.06, .09, .2, .06), b(.05, .012, .05, .35, Y + .065, -.1, "#8e3b32 r0.8"), b(.05, .008, .035, .35, Y + .065, -.02, PAPER), b(.075, .02, .1, .21, Y + .004, -.08, IRON), b(.014, .13, .014, .18, Y + .02, -.08, IRON), b(.014, .13, .014, .24, Y + .02, -.08, IRON), b(.08, .02, .03, .21, Y + .145, -.08, IRON), cyl(.03, .05, .21, Y + .07, -.08, IRON),
          b(.24, .001, .001, .28, Y + .29, -.15, PAPER), *[b(.03, .035, .001, .19 + i * .045, Y + .254, -.15, "#efe6cf r0.95") for i in range(5)]]
    # The map room: a globe, a chart table, a map on the wall
    q += [*little_table(.24, Y + UP + .004, .0, .12, .15, .06), b(.1, .002, .12, .24, Y + UP + .067, 0, "#d9c9a0 r0.9"), cyl(.03, .04, .36, Y + UP + .004, .0, "#5b3d22 r0.7"), sph(.075, .075, .075, .36, Y + UP + .045, .0, "#5f8f9c r0.5"), b(.2, .14, .003, .28, Y + UP + .15, BACK + .005, "#d9c9a0 r0.9"), b(.05, .1, .002, .27, Y + UP + .17, BACK + .008, "#5c7f73 r0.9")]
    # The rare books: a case, a red rug, a chest
    q += [*shelf(.58, Y + UP + .004, -.17, .24, .27, 4, 0, 2), b(.18, .002, .16, .58, Y + UP + .004, .03, "#8e3b32 r0.95"), *little_table(.64, Y + UP + .004, .02, .08, .07), b(.05, .008, .035, .64, Y + UP + .067, .02, "#c39a4a r0.5 m0.5")]
    # This room: low shelves, a rug, the pop-up book, a boat, a tree, and a dollhouse
    q += [*shelf(.5, Y + .004, -.175, .1, .08, 2, 0, 1), cyl(.15, .003, .56, Y + .004, .01, "#22355c r0.95"), b(.08, .004, .06, .56, Y + .007, .01, PAPER), prism([[-.035, 0], [.035, 0], [.02, .045], [-.01, .03], [-.028, .05]], .002, .56, Y + .011, -.005, "#5c7f73 r0.9"), prism([[-.03, 0], [.03, 0], [0, .035]], .002, .56, Y + .011, .015, "#a33a2c r0.9"),
          cyl(.05, .3, .465, Y + .004, -.13, "#5a4330 r0.9"), sph(.13, .05, .11, .49, Y + .29, -.11, "#8f9a62 r0.95"), b(.035, .022, .075, .69, Y + .006, .05, "#5c7f73 r0.6", r=.006), cyl(.003, .11, .69, Y + .02, .03, OAKY), b(.045, .05, .001, .69, Y + .07, .035, "#a33a2c r0.9")]
    x, y, z = .645, Y + .004, -.13 # Its own dollhouse, whose front is open
    q += [b(.07, .035, .035, x, y, z, "#8a6238 r0.6"), b(.066, .046, .003, x, y + .035, z - .014, "#cfc4a8 r0.8"), *[b(.003, .046, .028, x + dx, y + .035, z, "#cfc4a8 r0.8") for dx in (-.033, -.011, .011, .033)], b(.066, .002, .028, x, y + .057, z, "#cfc4a8 r0.8"), b(.07, .003, .032, x, y + .081, z, "#8f8570 r0.8"), b(.012, .012, .012, x, y + .084, z, "#cfc4a8 r0.8"), prism([[-.009, 0], [.009, 0], [0, .012]], .014, x, y + .096, z, VERDIGRIS), b(.006, .006, .003, x + .022, y + .043, z - .011, GLOW)]
    # The roof: a ledge, and the lantern that gives the building its name
    q += [b(1.56, .03, .43, 0, top + .02, -.015, "#b9ac8e r0.8", r=.006), b(1.4, .05, .3, 0, top + .05, -.02, "#cfc4a8 r0.85"), *[b(.012, .035, .012, -.72 + i * .08, top + .05, .18, "#b9ac8e r0.8") for i in range(19)], b(1.5, .008, .016, 0, top + .085, .18, "#b9ac8e r0.8"),
          cyl(.24, .03, 0, top + .1, -.02, "#b9ac8e r0.8"), cyl(.17, .11, 0, top + .13, -.02, "#3f66c4 r0.25 g0.7"), *[b(.012, .11, .012, .092 * math.sin(a), top + .13, -.02 + .092 * math.cos(a), GILT_FLAT) for a in (math.tau * i / 8 for i in range(8))], lathe([[.12, 0], [.12, .012], [.1, .03], [.06, .08], [.02, .11], [.008, .12], [.006, .17], [0, .175]], 0, top + .24, -.02, VERDIGRIS), sph(.022, .022, .022, 0, top + .39, -.02, GILT)]
    return prop(q, script="lib/children_dollhouse")
PROPS["lib_children_dollhouse"] = doll()


def place():
    def picture(work, x, z, yaw, y=2.25): return P(f"children_picture_{work}", "lib_children_picture", x, z, yaw, y, work=work)
    story = (17.1, -12.2)
    ring = [("red", -165), ("lapis", -128), ("gold", -92), ("green", -56), ("red", -20), ("lapis", 14)]
    cushions = []
    for i, (color, a) in enumerate(ring):
        x, z = story[0] + 1.06 * math.sin(math.radians(a)), story[1] + 1.06 * math.cos(math.radians(a))
        cushions.append(P(f"children_cushion_{i + 1}", f"lib_children_cushion_{color}", x, z, round(math.degrees(math.atan2(18.6 - x, -13.6 - z)))))
    props = [
        P("children_popup", "lib_children_popup", 13.9, -9.8, -35), P("children_story", "lib_children_story", *story), P("children_rug", "lib_children_rug", *story), *cushions, P("children_basket", "lib_children_basket", 15.85, -13.6, 20),
        P("children_case_west", "lib_children_case", 8.28, -11.0, 90, bays=3, shelves=3, case_id="children_case_1", number=61), P("children_case_south", "lib_children_case", 12.7, -5.28, 180, bays=3, shelves=3, case_id="children_case_2", number=62),
        P("children_toys", "lib_children_toys", 8.27, -9.9, 90, 1.29), P("children_ark", "lib_children_ark", 13.5, -5.26, 180, 1.29),
        P("children_sign", "lib_children_sign", 8.1, -11.0, 90, 1.58, letter="F", title="Children's Books", line="Picture books and tales"),
        P("children_tree", "lib_children_tree", 9.12, -13.88, 45), P("children_boat", "lib_children_boat", 18.72, -7.25), P("children_moons", "lib_children_moons", 14, -10), P("children_frieze", "lib_children_frieze", 14, -10),
        P("children_heights", "lib_children_heights", 10.47, -5.1, 180), P("children_desk", "lib_children_desk", 15.35, -5.4, 180), P("children_globe", "lib_children_globe", 14.98, -5.42, 180, .744), P("children_jar", "lib_children_jar", 15.77, -5.42, 180, .744), P("children_dollhouse", "lib_children_dollhouse", 17.05, -5.36, 180),
        P("children_stamps", "lib_children_stamps", 12.55, -14.24), P("children_train", "lib_children_train", 14.65, -14.3), P("children_flip", "lib_children_flip", 15.2, -14.1, -8, .52), P("children_shadows", "lib_children_shadows", 19.5, -10.0, -90),
        P("children_stool_1", "lib_children_stool_a", 11.6, -13.62, 180), P("children_stool_2", "lib_children_stool_b", 13.5, -13.55, 180), P("children_stool_3", "lib_children_stool_c", 14.5, -13.68, 180), P("children_stool_4", "lib_children_stool_a", 18.6, -9.45),
        P("children_birthdays", "document", 8.11, -6.25, 90, 1.62, text="lib_children/birthdays", standing=True, fixed=True), P("children_rules", "document", 15.9, -5.11, 180, 1.42, text="lib_children/rules", standing=True, fixed=True),
        picture("book_week", 8.1, -11.0, 90, 2.42), picture("fairy_tales", 8.1, -11.98, 90, 2.35), picture("farmers_boy", 8.1, -10.05, 90), picture("lion_in_wood", 8.1, -9.35, 90),
        picture("aesop_fox", 11.35, -5.1, 180), picture("night", 12.1, -5.1, 180), picture("aesop_lion", 12.85, -5.1, 180), picture("snow_queen", 13.6, -5.1, 180), picture("queen_of_hearts", 14.3, -5.1, 180), picture("fir_tree", 15.1, -5.1, 180, 2.3), picture("steps", 16.55, -5.1, 180, 2.45), picture("apple_tree", 17.45, -5.1, 180, 2.45),
    ]
    lights = [glow("children_moonlight", 10.4, -8.1, 2.9, .55, 4.5), glow("children_story_light", 18.7, -12.1, 1.3, .5, 3.5), glow("children_boat_light", 18.4, -7.2, 3.0, .4, 4.5)]
    return {"props": props, "lights": lights}


def view(name, x, z, yaw, pitch=-6, y=1.67): return {"name": name, "level": 28, "at": [x, y, z], "yaw": yaw, "pitch": pitch}
VIEWS = [view("room", 9.6, -6.0, -42), view("back", 18.4, -11.0, 128), view("popup", 11.6, -7.0, -38, -8), view("inside", 13.5, -9.2, -35, 2), view("story", 15.6, -10.6, -48, -4), view("tree", 10.9, -12.2, 47, 2), view("boat", 16.6, -8.4, -122, -10),
         view("doll", 17.05, -6.4, 180, -18), view("desk", 15.5, -6.6, 180, -16), view("stamps", 12.55, -13.2, 0, -24), view("train", 14.7, -13.2, 0, -24), view("shadows", 18.1, -10.0, -90, -6), view("heights", 10.47, -5.75, 180, -10, 1.45), view("south", 13.5, -8.0, 180, 4), view("west", 11.4, -10.8, 90, 6)]
