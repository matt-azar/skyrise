"""The circulation desk and the card catalog, in the middle of the Reading Room.

The desk is an octagon of oak and marble around (0, 7.5). Readers stand outside it, facing south, and staff walk
in from the south. Scripts are in game/props/lib/desk_*.gd and use the same measures as the numbers here.
"""
from lib_kit import *

MARBLE, MARBLE_DARK = "hotel_marble_cream", "marble_black"
OAK_LOOSE, DARK_LOOSE, BRASS_LOOSE = OAK + "_loose", OAK_DARK + "_loose", BRASS + "_loose"
PROPS = {}
CX, CZ = 0.0, 7.5 # The middle of the desk
TOP = 1.04 # Height of the counter
WALL = 1.4 # The face of the core's south wall


def add(name, boxes=None, script=None, **k): PROPS["lib_desk_" + name] = prop(boxes, script=script and "lib/desk_" + script, **k)


def spin(q, x, z, yaw):
    """Moves a part made in front of a wall that faces +Z to (x, z), turned by yaw."""
    a = math.radians(yaw); px, py, pz = q["at"]; q = dict(q)
    q["at"] = [rn(x + px * math.cos(a) + pz * math.sin(a)), py, rn(z - px * math.sin(a) + pz * math.cos(a))]
    t = q.get("turn", [0, 0, 0]); q["turn"] = [t[0], rn(t[1] + yaw), t[2]]
    return q


def flat(corners, y, thick, mat):
    """A slab with these [x, z] corners."""
    x0, x1 = min(c[0] for c in corners), max(c[0] for c in corners); z0, z1 = min(c[1] for c in corners), max(c[1] for c in corners)
    mx, deep = (x0 + x1) / 2, z1 - z0
    pts = [[c[0] - mx, z1 - c[1]] for c in corners]
    if sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(pts, pts[1:] + pts[:1])) < 0: pts.reverse()
    q = prism(pts, thick, mx, y + thick / 2 - deep / 2, (z0 + z1) / 2, mat, turn=[-90, 0, 0])
    return q


# The desk. Its faces, going round, by their outer corners. The south one has the way in.
HX, HZ, CUT, DEEP = 2.9, 2.0, 1.1, 0.62


def ring(inset):
    """The outline moved in by `inset`. The ends beside the way in stay where they are."""
    k = inset * math.tan(math.radians(22.5))
    x, z, c = HX - inset, HZ - inset, HX - CUT - k
    e = HZ - CUT - k
    pts = [[-c, -z], [c, -z], [x, -e], [x, e], [c, z], [0.72, z]]
    return pts + [[-a, b] for a, b in reversed(pts[2:])]


def around(outer, inner, y, thick, mat):
    a, c = ring(outer), ring(inner)
    return [flat([a[i], a[i + 1], c[i + 1], c[i]], y, thick, mat) for i in range(len(a)) if i != 5 and i + 1 < len(a)] + [flat([a[-1], a[0], c[0], c[-1]], y, thick, mat)]


desk = around(.08, .12, 0, .1, OAK_DARK) + around(.05, .57, .9, .06, OAK_DARK) + around(.02, .6, .96, .025, OAK) + around(-.03, .65, TOP - .055, .055, MARBLE)
desk += around(.09, .115, .09, .82, OAK) + around(.5, .52, .09, .82, OAK_DARK) + around(.085, .5, .06, .03, OAK_DARK)
faces = []
o = ring(0)
for i in range(len(o)):
    a, c = o[i], o[(i + 1) % len(o)]
    if i == 5: continue # The way in
    wide = math.dist(a, c); mx, mz = (a[0] + c[0]) / 2, (a[1] + c[1]) / 2
    nx, nz = (c[1] - a[1]) / wide, -(c[0] - a[0]) / wide
    yaw = math.degrees(math.atan2(nx, nz)); faces.append((mx, mz, wide, yaw))
    q = [hit(wide - .02, TOP, DEEP, 0, 0, -DEEP / 2)]
    n = max(1, round(wide / .62)); w = (wide - .1) / n
    for j in range(n):
        x = -wide / 2 + .05 + (j + .5) * w
        if abs(mz + HZ) < .01 and j == n - 1: # The book drop has this panel's place
            continue
        q += [b(w - .08, .66, .018, x, .17, -.082, OAK_DARK, r=.006), b(w - .18, .56, .02, x, .22, -.072, OAK, r=.007), b(w - .3, .44, .02, x, .28, -.064, OAK_DARK, r=.006), sph(.045, .045, .02, x, .478, -.053, BRASS)]
    for j in range(n + 1): # Pilasters, with a brass foot and head
        x = -wide / 2 + .05 + j * w
        q += [b(.07, .8, .03, x, .1, -.07, OAK, r=.006), b(.085, .03, .04, x, .86, -.068, BRASS, r=.006), b(.085, .04, .04, x, .1, -.068, BRASS, r=.006)]
    q += [tube([[-wide / 2 + .04, .16, .07], [wide / 2 - .04, .16, .07]], .019, BRASS)] # The foot rail
    q += [tube([[x, .16, -.1], [x, .16, .07]], .011, BRASS, sides=6) for x in ([-wide / 2 + .12, wide / 2 - .12] if wide > .9 else [0])]
    q += [b(wide - .5, .5, .012, 0, .2, -.515, OAK, r=.004)] # The staff's side
    desk += [spin(p, mx, mz, yaw) for p in q]
for sx in (-1, 1): # Ends beside the way in
    desk += [b(.03, .9, DEEP - .16, sx * .735, .06, HZ - .31, OAK), b(.02, .56, .3, sx * .722, .2, HZ - .31, OAK_DARK, r=.006), lathe([[0, 0], [.05, 0], [.055, .02], [.03, .05], [.05, .09], [.05, .11], [.02, .14], [0, .145]], sx * .82, TOP, HZ - .1, BRASS, sides=16)]
rr = ring(.03) # A low brass gallery on the outer edge of the diagonals and sides
def gallery(a, c, posts):
    q = [tube([[a[0], TOP + .1, a[1]], [c[0], TOP + .1, c[1]]], .009, BRASS)]
    for i in range(posts):
        t = i / (posts - 1); x, z = a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t
        q.append(lathe([[0, 0], [.014, 0], [.016, .008], [.006, .02], [.005, .085], [.012, .1], [.006, .116], [0, .118]], x, TOP, z, BRASS, sides=10))
    return q
for i in (3, 7): desk += gallery(rr[i], rr[(i + 1) % 10], 5)
add("counter", desk, lods=True)

# The sign over it, on two brass standards
sign = [lathe([[0, 0], [.07, 0], [.075, .02], [.04, .05], [.022, .09], [.02, .5], [.034, .53], [.02, .56], [.018, 1.1], [.03, 1.14], [.03, 1.52], [.04, 1.55], [.02, 1.6], [.035, 1.64], [.012, 1.72], [0, 1.74]], sx * 1.65, 0, 0, BRASS, sides=18) for sx in (-1, 1)]
sign += [b(3.24, .34, .05, 0, 1.17, 0, OAK_DARK, r=.012), b(3.12, .24, .058, 0, 1.22, 0, LAPIS_DARK, r=.006), b(3.3, .035, .08, 0, 1.51, 0, OAK, r=.012), b(3.3, .035, .08, 0, 1.135, 0, OAK, r=.012),
    prism([[-.55, 0], [.55, 0], [.42, .06], [.2, .09], [.1, .16], [-.1, .16], [-.2, .09], [-.42, .06]], .05, 0, 1.54, 0, OAK), sph(.09, .09, .07, 0, 1.6, 0, BRASS), b(3.3, .06, .04, 0, 1.075, 0, OAK_DARK)]
add("sign", sign, script="sign")

# Lapis lamps
add("lamp", [lathe([[0, 0], [.085, 0], [.09, .012], [.06, .025], [.025, .04], [.014, .07], [.012, .3], [.02, .32], [.012, .34], [.01, .4], [0, .4]], 0, 0, 0, BRASS, sides=20),
    tube([[0, .38, 0], [0, .43, .02], [0, .435, .07]], .008, BRASS), hit(.2, .45, .2, 0, 0, 0)], script="lamp")

# On the counter
def leaf(w, d, x, y, z, mat=PAPER, turn=0): return b(w, .002, d, x, y, z, mat, turn=[0, turn, 0])
add("bell", [lathe([[0, 0], [.055, 0], [.058, .008], [.05, .014], [0, .014]], 0, 0, 0, DARK_LOOSE, sides=20), b(.13, .05, .09, .2, 0, 0, DARK_LOOSE, r=.006), b(.1, .004, .008, .2, .048, .02, BLACK), b(.11, .012, .003, .2, .022, .046, BRASS_LOOSE)], script="bell")
add("ticket", [b(.62, .012, .42, 0, 0, 0, DARK_LOOSE, r=.004), b(.58, .004, .38, 0, .012, 0, LAPIS, r=.002), b(.62, .02, .05, 0, .01, -.2, OAK_LOOSE, r=.006), b(.05, .022, .06, .24, .012, -.19, "#1c2126 r0.2"),
    lathe([[0, 0], [.032, 0], [.036, .01], [.034, .035], [.02, .045], [.018, .055], [0, .056]], .24, .028, -.2, "#6f8ea0 r0.1 m0.1", sides=16), b(.18, .09, .1, -.2, .01, -.15, OAK_LOOSE, r=.006), b(.15, .05, .07, -.2, .055, -.15, CARD),
    b(.16, .018, .004, -.2, .05, -.098, BRASS_LOOSE)], script="ticket")
add("stamper", [b(.92, .012, .5, 0, 0, 0, DARK_LOOSE, r=.004), b(.86, .004, .44, 0, .012, 0, "#2f4b41 r0.95"), *[b(.07, .008, .5, sx * .43, .012, 0, LEATHER + "_loose", r=.002) for sx in (-1, 1)],
    b(.1, .03, .07, .3, .014, -.17, "#26201a r0.6", r=.004), b(.085, .006, .055, .3, .044, -.17, "#4a2a5e r0.9")], script="stamper")
add("easel", [lathe([[0, 0], [.09, 0], [.095, .01], [.05, .025], [.02, .035], [0, .036]], 0, 0, 0, BRASS_LOOSE, sides=20), tube([[0, .03, 0], [0, .1, -.02]], .009, BRASS_LOOSE), b(.24, .008, .2, 0, .1, -.01, DARK_LOOSE, turn=[38, 0, 0], r=.003), b(.22, .02, .01, 0, .045, .068, BRASS_LOOSE, turn=[38, 0, 0], r=.003)], script="easel")
add("register", [b(.78, .03, .5, 0, 0, 0, DARK_LOOSE, r=.006), prism([[-.24, 0], [.24, 0], [.24, .03], [-.24, .16]], .03, -.34, .03, 0, OAK_LOOSE, turn=[0, 90, 0]), prism([[-.24, 0], [.24, 0], [.24, .03], [-.24, .16]], .03, .34, .03, 0, OAK_LOOSE, turn=[0, 90, 0])], script="register")
add("till", [b(.44, .1, .4, 0, 0, 0, OAK_LOOSE, r=.008), b(.46, .02, .42, 0, .1, 0, BRASS_LOOSE, r=.006), prism([[-.17, 0], [.15, 0], [.13, .06], [0, .15], [-.05, .27], [-.17, .27]], .4, 0, .12, 0, BRASS_LOOSE, turn=[0, -90, 0]),
    b(.42, .03, .14, 0, .38, -.1, BRASS_LOOSE, r=.01), *[b(.02, .1, .1, sx * .19, .41, -.1, BRASS_LOOSE, r=.005) for sx in (-1, 1)], b(.4, .02, .12, 0, .5, -.1, BRASS_LOOSE, r=.008), b(.36, .09, .004, 0, .41, -.12, "#1b1a19 r0.4"),
    prism([[-.12, 0], [.12, 0], [.08, .05], [.03, .06], [0, .1], [-.03, .06], [-.08, .05]], .02, 0, .52, -.1, BRASS_LOOSE), hit(.46, .5, .42, 0, 0, 0)], script="till")
add("inkstand", [b(.26, .014, .13, 0, 0, 0, DARK_LOOSE, r=.004), *[lathe([[0, 0], [.026, 0], [.03, .01], [.028, .03], [.016, .04], [.015, .046], [0, .047]], sx * .07, .014, -.02, "#7f98a8 r0.08 m0.1", sides=16) for sx in (-1, 1)], b(.2, .006, .012, 0, .014, .045, BRASS_LOOSE, r=.002)], script="inkstand")

# The drop for returned books, set into the front of the desk
add("drop", [b(.52, .5, .03, 0, .3, -.06, OAK_DARK, r=.006), b(.46, .22, .02, 0, .5, -.045, BRASS, r=.008), b(.38, .13, .012, 0, .545, -.036, BLACK), b(.34, .055, .008, 0, .375, -.042, LAPIS_DARK, r=.003), *[sph(.014, .014, .008, sx * .21, .5 + y, -.034, BRASS, 8) for sx in (-1, 1) for y in (.02, .19)]], script="drop")

# The book lift, facing the staff: a shaft that stands through the counter
LW, LH, LD = .74, .98, .56
lift = [hit(LW, LH, LD, 0, 0, 0), b(LW, .05, LD, 0, 0, 0, OAK_DARK, r=.006), b(LW + .06, .06, LD + .06, 0, LH - .06, 0, OAK, r=.014), b(LW + .02, .03, LD + .02, 0, LH, 0, OAK_DARK, r=.01), b(LW, LH - .1, .03, 0, .04, -LD / 2 + .015, OAK),
    b(LW, .16, .04, 0, LH - .22, LD / 2 - .02, OAK), b(.5, .09, .014, 0, LH - .185, LD / 2, LAPIS_DARK, r=.004), b(LW - .12, .02, .02, 0, LH - .235, LD / 2 - .005, BRASS), b(LW - .1, .6, .012, 0, .12, -LD / 2 + .036, "#2a2622 r0.8"),
    b(.4, .3, .016, 0, .34, -LD / 2 - .002, OAK_DARK, r=.006), b(.3, .2, .02, 0, .39, -LD / 2 - .004, OAK, r=.006)]
for sx in (-1, 1): lift += [b(.05, LH - .1, LD, sx * (LW / 2 - .025), .04, 0, OAK), b(.012, .64, LD - .1, sx * (LW / 2 - .058), .1, 0, "#2a2622 r0.8"), b(.02, .66, .02, sx * (LW / 2 - .062), .06, LD / 2 - .012, BRASS)]
add("lift", lift, script="lift")

# Pigeonholes for the staff's letters
PW, PH = 1.36, .66
holes = [hit(PW, PH, .34, 0, 0, 0), b(PW, PH, .02, 0, 0, -.16, OAK_DARK), b(PW + .04, .03, .38, 0, PH, 0, OAK, r=.01), b(PW, .03, .34, 0, 0, 0, OAK), b(PW, .022, .32, 0, .32, .0, OAK)]
holes += [b(.022, PH, .32, -PW / 2 + .011 + i * (PW - .022) / 4, 0, 0, OAK) for i in range(5)] + [b(.2, .034, .004, -PW / 2 + PW / 8 + i * PW / 4, y, .163, BRASS, r=.001) for i in range(4) for y in (.0, .315)]
add("pigeonholes", holes, script="pigeonholes")
add("back_board", [b(PW, PH, .02, 0, 0, 0, OAK, r=.004), b(PW - .12, PH - .12, .022, 0, .06, .002, OAK_DARK, r=.006)])

add("stool", [hit(.36, .66, .36, 0, 0, 0), cyl(.36, .03, 0, .625, 0, OAK), sph(.35, .07, .35, 0, .635, 0, LEATHER), lathe([[.178, 0], [.186, .004], [.186, .022], [.178, .026]], 0, .628, 0, BRASS, sides=24), lathe([[0, 0], [.03, 0], [.034, .1], [.03, .45], [.06, .5], [0, .5]], 0, .13, 0, IRON, sides=12),
    *[tube([[0, .2, 0], [.13 * math.cos(a), .15, .13 * math.sin(a)], [.2 * math.cos(a), .02, .2 * math.sin(a)]], .016, IRON) for a in (math.radians(d) for d in (45, 135, 225, 315))], tube([[.17 * math.cos(math.radians(a)), .26, .17 * math.sin(math.radians(a))] for a in range(0, 361, 30)], .009, BRASS)],
    seats=[{"at": [0, .69, 0], "size": [.42, .85, .42]}])

# The return cart: two sloped shelves and a deck on iron wheels. The deck is for what comes in.
cart = [hit(.9, .92, .44, 0, 0, 0), b(.9, .03, .44, 0, .82, 0, OAK, r=.006), *[b(.86, .02, .4, 0, y, 0, OAK, r=.004) for y in (.2, .5)]]
cart += [b(.04, .98, .42, sx * .45, .12, 0, OAK_DARK, r=.008) for sx in (-1, 1)] + [b(.86, .1, .014, 0, y, -.2, OAK_DARK, r=.003) for y in (.22, .52, .85)] + [tube([[.47, .95, -.15], [.54, .97, -.15], [.54, .97, .15], [.47, .95, .15]], .012, BRASS)]
cart += [q for sx in (-1, 1) for sz in (-1, 1) for q in (cyl(.11, .025, sx * .38, .043, sz * .17, "#26241f r0.6", turn=[90, 0, 0]), b(.02, .1, .05, sx * .38, .07, sz * .17, IRON))]
def spines(x, y, z, wide, seed):
    out, i = [], seed; end = x + wide
    while x < end - .03:
        w = (.026, .034, .04, .03, .046)[i % 5]; h = (.2, .23, .19, .25, .215, .24)[i % 6]
        out.append(b(w - .002, h, .15, x + w / 2, y, z, ("#5a2a1f r0.7", "#22355c r0.7", "#34453f r0.7", "#8c7350 r0.75", "#3a2a20 r0.7", "#6e2a22 r0.7", "#a08a62 r0.8")[(i * 3) % 7], r=.003)); x += w; i += 1
    return out
cart += spines(-.4, .22, .08, .52, 1) + spines(-.12, .52, .08, .5, 4) + spines(-.38, .22, -.09, .7, 3)
add("cart", cart, script="cart")

# The card catalog. A bank is two cabinets wide, and its drawers are made by desk_catalog.gd.
BW, COLS, ROWS, CW, RH, LOWEST = 2.6, 12, 6, .206, .163, .2
bank = [hit(BW, 1.5, .46, 0, 0, 0), b(BW, .09, .48, 0, 0, 0, OAK_DARK, r=.008), b(BW, .05, .44, 0, .09, 0, OAK), b(BW, 1.12, .02, 0, .1, -.21, OAK_DARK), b(BW - .02, .085, .42, 0, 1.098, -.005, OAK), b(BW, .04, .5, 0, 1.18, .005, OAK, r=.012)]
bank += [b(.02 if i not in (0, 6, 12) else .044, 1.06, .42, (i - 6) * CW, .13, -.01, OAK) for i in range(13)] + [b(BW - .02, .014, .42, 0, LOWEST - .081 + i * RH - .007, -.01, OAK) for i in range(ROWS + 1)] + [b(.05, 1.06, .435, sx * (BW / 2 - .025), .13, -.0, OAK) for sx in (-1, 1)]
bank += [prism([[-.23, 0], [.25, 0], [.25, .03], [-.05, .2], [-.23, .2]], .03, sx * (BW / 2 - .015), 1.22, 0, OAK_DARK, turn=[0, -90, 0]) for sx in (-1, 1)]
slope = math.degrees(math.atan2(.17, .3))
bank += [b(BW - .02, .022, .37, 0, 1.31, .095, OAK, turn=[slope, 0, 0], r=.004), b(BW - .02, .025, .02, 0, 1.248, .245, BRASS, r=.004), b(BW - .02, .024, .2, 0, 1.41, -.14, OAK, r=.004), b(BW - .02, .2, .02, 0, 1.22, -.22, OAK_DARK)]
bank += [b(1.1, .16, .03, 0, 1.434, -.15, OAK_DARK, r=.008), b(1.02, .11, .034, 0, 1.456, -.15, LAPIS_DARK, r=.004), b(1.14, .02, .05, 0, 1.594, -.15, BRASS, r=.004)]
bank += [q for x in (-.75, .62) for q in (b(.12, .03, .09, x, 1.434, -.14, DARK_LOOSE, r=.004), leaf(.09, .06, x, 1.464, -.14, PAPER))]
bank += [b(.1, .035, .08, .95, 1.434, -.13, "#4a4a48 r0.4 m0.6", r=.008), cyl(.007, .15, .98, 1.445, -.13, "#c79a34 r0.6", turn=[70, 20, 0]), leaf(.13, .08, -.4, 1.344, .1, PAPER) | {"turn": [slope, 8, 0]}]
add("catalog", bank, script="catalog")
add("guide", script="guide")

# Lost property: a cupboard over a deep drawer
lost = [hit(.86, 1.5, .44, 0, 0, 0), b(.88, .09, .46, 0, 0, 0, OAK_DARK, r=.008), b(.9, .05, .5, 0, 1.45, .005, OAK, r=.014), b(.84, 1.36, .02, 0, .09, -.21, OAK_DARK), *[b(.03, 1.36, .43, sx * .415, .09, 0, OAK) for sx in (-1, 1)], b(.82, .025, .42, 0, .46, 0, OAK), b(.82, .02, .42, 0, .095, 0, OAK), b(.8, .018, .36, 0, .98, -.02, OAK),
    b(.7, .12, .03, 0, 1.52, .0, OAK_DARK, r=.008), b(.62, .075, .034, 0, 1.543, 0, LAPIS_DARK, r=.004), b(.66, .02, .05, 0, 1.5, 0, BRASS)]
add("lost", lost, script="lost")

# The notice board, and the prints on it
add("board", [b(2.5, 1.22, .03, 0, 0, .015, OAK_DARK, r=.008), b(2.4, 1.12, .012, 0, .05, .03, "#7c6a4a r1"), *[b(2.54, .05, .05, 0, y, .025, OAK, r=.01) for y in (-.02, 1.19)], *[b(.05, 1.22, .05, sx * 1.245, 0, .025, OAK, r=.01) for sx in (-1, 1)], b(.9, .08, .03, 0, 1.24, .02, LAPIS_DARK, r=.006)], script="board")
add("print", script="print")


def place():
    N, W, E = CZ - HZ, -HX + .31, HX - .31
    def on_top(id, kind, x, z, yaw=0, **k): return P("desk_" + id, "lib_desk_" + kind, x, CZ + z, yaw, y=TOP, **k)
    def d(id, x, y, z, w, yaw=0, **k): return P("desk_doc_" + id, "document", x, z, yaw, y=y, text="lib_desk/" + id, standing=True, fixed=True, **k)
    m = .5 * .7071
    props = [
        P("desk_counter", "lib_desk_counter", CX, CZ), on_top("sign", "sign", 0, -1.4, 180),
        on_top("ticket", "ticket", 1.18, -1.74, 180), on_top("bell", "bell", .62, -1.8, 180), on_top("easel", "easel", .1, -1.68, 180), on_top("stamper", "stamper", -.68, -1.72, 180),
        P("desk_drop", "lib_desk_drop", -1.44, CZ - HZ, 180),
        on_top("register", "register", -2.35 + .22, -1.45 + .22, 225), on_top("till", "till", 2.35 - .23, -1.45 + .23, 135),
        on_top("lift", "lift", E, 0, 270), on_top("pigeonholes", "pigeonholes", W - .02, 0, 90), on_top("back_board", "back_board", W - .22, 0, 270),
        on_top("lamp_1", "lamp", -1.42, -1.62, 180), on_top("lamp_2", "lamp", 1.62, -1.6, 180), on_top("lamp_3", "lamp", -2.12, 1.22, 45), on_top("lamp_4", "lamp", 2.12, 1.22, 315),
        on_top("inkstand", "inkstand", 1.25, 1.66, 0),
        P("desk_stool_1", "lib_desk_stool", -.95, CZ - .75), P("desk_stool_2", "lib_desk_stool", 1.05, CZ + .75), P("desk_cart", "lib_desk_cart", 4.35, 9.0, 285),
        P("desk_catalog_author", "lib_desk_catalog", 2.9, WALL + .23, by="author"), P("desk_catalog_title", "lib_desk_catalog", -2.9, WALL + .23, by="title"), P("desk_catalog_subject", "lib_desk_catalog", -5.5, WALL + .23, by="subject"),
        P("desk_lost", "lib_desk_lost", -7.3, WALL + .23), P("desk_guide", "lib_desk_guide", 0, 3.4),
        P("desk_board", "lib_desk_board", -4.2, WALL, y=1.98), d("rules", -5.05, 2.62, WALL + .04, .5), d("cases", -4.42, 2.62, WALL + .04, .4),
    ]
    prints = json.loads((R / "data/grand_library/desk_prints.json").read_text()) if (R / "data/grand_library/desk_prints.json").exists() else {}
    props += [P("desk_print_" + id, "lib_desk_print", p["at"][0], p["at"][2], y=p["at"][1], print=id) for id, p in prints.items()]
    lights = [glow("desk_above", 0, CZ, 3.3, 1.1, 6), glow("desk_catalog", -4.6, 2.9, 3.2, .8, 5, rep=(2, 1, 7.5, 1))]
    return {"props": props, "lights": lights}


VIEWS = [{"name": n, "level": 28, "at": [x, y, z], "yaw": yaw, "pitch": p} for n, x, y, z, yaw, p in (
    ("front", 0, 1.67, 3.2, 180, -8), ("corner", -5.2, 1.9, 3.6, 218, -12), ("counter", .1, 1.7, 4.75, 180, -28), ("west_end", -2.9, 1.7, 4.6, 208, -25), ("east_end", 2.9, 1.7, 4.6, 152, -25), ("inside", 0, 1.67, 9.2, 0, -12), ("inside_east", -1.0, 1.67, 7.6, 270, -10),
    ("inside_west", 1.0, 1.67, 7.6, 90, -10), ("back", 3.0, 1.7, 12.0, 25, -8), ("catalog", -4.2, 1.67, 4.3, 0, -3), ("catalog_east", 2.9, 1.67, 3.4, 0, -10), ("lost", -7.2, 1.6, 3.0, 0, -15), ("board", -4.2, 1.67, 3.1, 0, 14), ("cart", 3.3, 1.6, 7.9, 226, -28))]
