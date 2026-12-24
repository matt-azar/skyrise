#!/usr/bin/env python3
"""The diner's yard, alley, office and store room, and the night over all of it. Run
through diner.py. See docs/diner.md. Scripts are game/props/diner/yard_*.gd.

What crosses the sky is DinerMoonwatch (yard_moonwatch.gd), at the floor's origin.
"""
from diner_kit import *

SOIL, WOOD, DARK = "#5f4e38 r1", "#8a6a48 r0.75", "#2a2c30 r0.6"
OFFICE, LAMINATE = "#4c9a94 r0.4 m0.2", "#d9cba6 r0.35"
RUST, IRON, GALV = "#7a4a30 r0.9", "#5c6264 r0.5 m0.6", "#a4aaac r0.45 m0.7"
K = {}


def add(kind, boxes, script=None, **k):
    K["diner_yard_" + kind] = prop(boxes, script="diner/yard_" + script if script else None, **k)


def star(r, n=5, inner=.42, turn=90): return [[r * (1 if i % 2 == 0 else inner) * math.cos(math.radians(turn + i * 180 / n)), r + r * (1 if i % 2 == 0 else inner) * math.sin(math.radians(turn + i * 180 / n))] for i in range(2 * n)]


def flat(points, thick, x, y, z, mat):
    """A shape cut from [x, z] points, lying with its underside at y."""
    low, high = min(p[1] for p in points), max(p[1] for p in points)
    return prism([[p[0], high - p[1]] for p in points], thick, x, y + thick / 2 - (high - low) / 2, z + (low + high) / 2, mat, turn=[-90, 0, 0])


def patch(w, d, seed=1, n=18):
    """The uneven edge of bare ground."""
    return [[w / 2 * math.cos(math.tau * i / n) * (.86 + .14 * math.sin(i * 2.3 + seed)), d / 2 * math.sin(math.tau * i / n) * (.86 + .14 * math.cos(i * 3.1 + seed))] for i in range(n)]


# --- Behind the scenes, at the floor's origin

add("sky", [], "moonwatch")
add("night", [], "night")

# --- The playground

frame = []
for x in (-1.6, 1.6):
    for z in (-.86, .86):
        frame.append(tube([[x, 0, z], [x * .985, 2.3, z * .035]], .029, TURQUOISE, sides=12))
        frame.append(tube([[x, .02, z], [x * .998, .34, z * .855]], .0305, RUST, sides=12)) # Where the paint gave up
        frame += [hit(.07, 1.1, .4, x, 0, z * .8), cyl(.11, .02, x, 0, z, GALV)]
    frame += [tube([[x * .994, .95, -.52], [x * .994, .95, .52]], .018, CREAM, sides=10), b(.075, .13, .1, x * .985, 2.27, 0, GALV, r=.012)]
frame.append(tube([[-1.62, 2.36, 0], [1.62, 2.36, 0]], .034, TURQUOISE, sides=14))
for x in (-.6, .6):
    for s_ in (-.215, .215):
        frame.append(tube([[x + s_, 2.39, 0], [x + s_, 2.31, 0]], .012, GALV, sides=8))
    frame.append(flat(patch(.8, 2.3, x * 9), .012, x, -.002, 0, SOIL))
    frame.append(flat(patch(.5, 1.2, x * 5), .012, x, .001, 0, "#4e3f2c r1"))
add("swings", frame, "swings")

saw = [flat(patch(.7, .9, 3), .012, 0, -.002, 1.4, SOIL), flat(patch(.7, .9, 5), .012, 0, -.002, -1.4, SOIL)]
for x in (-.15, .15):
    saw += [tube([[x, 0, -.3], [x * .85, .53, 0]], .024, CHERRY, sides=10), tube([[x, 0, .3], [x * .85, .53, 0]], .024, CHERRY, sides=10)]
saw += [tube([[-.17, .53, 0], [.17, .53, 0]], .03, GALV, sides=12), hit(.4, .5, .5, 0, 0, 0), hit(.22, .34, 3.0, 0, .3, 0)]
for z in (-1.52, 1.52):
    saw.append(lathe([[.16, 0], [.17, .04], [.13, .075], [.08, .06], [.08, 0]], 0, 0, z, "#1c1e20 r0.9", 18)) # Half a buried tire
add("seesaw", saw, "seesaw")

add("round", [cyl(.5, .06, 0, 0, 0, IRON), cyl(.16, .2, 0, 0, 0, IRON), flat(patch(3.1, 3.1, 2, 26), .012, 0, -.002, 0, SOIL), hit(1.45, .9, 1.45, 0, 0, 0), hit(2.0, .3, .8, 0, 0, 0), hit(.8, .3, 2.0, 0, 0, 0)], "round", lods=False)

# The rocket: three fins, a cream hull with rivets, a cherry nose, and a slide out of its belly.
R = .5
hull = [[.30, .34], [.42, .5], [.49, .85], [.51, 1.5], [.51, 2.4], [.475, 2.95], [.40, 3.3]]
nose = [[.40, 3.3], [.31, 3.62], [.18, 3.95], [.06, 4.2], [.02, 4.42], [0, 4.44]]
rocket = [lathe(hull, 0, 0, 0, "#e9dfc6 r0.42", 36), lathe(nose, 0, 0, 0, CHERRY, 36), lathe([[.16, .06], [.27, .06], [.31, .16], [.27, .34], [.2, .36]], 0, 0, 0, IRON, 28)]
for y, r in ((.86, .497), (1.75, .515), (2.95, .483)):
    rocket.append(lathe([[r - .01, y - .022], [r + .008, y - .015], [r + .008, y + .015], [r - .01, y + .022]], 0, 0, 0, TURQUOISE, 36))
for i in range(4):
    a = 45 + 90 * i
    fin = [[0, .95], [.36, .5], [.5, 0], [.4, 0], [.2, .18], [0, .3]]
    rocket.append(prism(fin, .045, .42 * math.cos(math.radians(a)) + 0, 0, -.42 * math.sin(math.radians(a)), CHERRY, turn=[0, a, 0]))
for i in range(28): # Rivets
    a = math.tau * i / 28
    rocket.append(sph(.022, .022, .022, .512 * math.cos(a), 1.64, .512 * math.sin(a), GALV, sides=6))
# Hatches, each a dark opening with a frame: over the slide, and at the head of the ladder.
rocket += [b(.6, .92, .1, 0, 2.03, .43, "#14181c r0.9", r=.045), b(.7, 1.02, .08, 0, 1.98, .425, TURQUOISE, r=.035), b(.1, .92, .56, -.43, 2.03, 0, "#14181c r0.9", r=.045), b(.08, 1.02, .66, -.425, 1.98, 0, TURQUOISE, r=.035)]
for a in (0, 180): # Portholes, east and back
    s_ = 1 if a == 0 else 0
    x, z, ry = (.5, 0, 90) if s_ else (0, -.5, 0)
    rocket += [cyl(.3, .06, x, 2.45, z, GALV, turn=[90, ry, 0] if not s_ else [0, 0, 90]), cyl(.23, .075, x, 2.443, z, "#23384e r0.08 m0.3", turn=[90, 0, 0] if not s_ else [0, 0, 90])]
# The slide: a pressed steel trough, polished in the middle.
def slope(t):
    f = (t * t * (3 - 2 * t)) * .45 + t * .55
    return 2.02 + (.34 - 2.02) * f, .42 + 2.72 * t
n = 14
for i in range(n):
    (y0, z0), (y1, z1) = slope(i / n), slope((i + 1) / n)
    long, tilt = math.hypot(y1 - y0, z1 - z0), math.degrees(math.atan2(y0 - y1, z1 - z0))
    rocket.append(b(.46, .012, long + .012, 0, (y0 + y1) / 2 - .012, (z0 + z1) / 2, "#c4cacc r0.16 m0.95", turn=[tilt, 0, 0]))
for x in (-.245, .245):
    rocket.append(tube([[x, slope(i / n)[0] + .1, slope(i / n)[1]] for i in range(n + 1)] + [[x, .36, 3.24]], .02, CHERRY, sides=8))
    for i in range(n):
        (y0, z0), (y1, z1) = slope(i / n), slope((i + 1) / n)
        long, tilt = math.hypot(y1 - y0, z1 - z0), math.degrees(math.atan2(y0 - y1, z1 - z0))
        rocket.append(b(.012, .11, long + .01, x, (y0 + y1) / 2 - .012, (z0 + z1) / 2, CREAM, turn=[tilt, 0, 0]))
    for t in (.32, .72):
        y, z = slope(t)
        rocket.append(tube([[x * 1.15, 0, z], [x, y - .01, z]], .02, IRON, sides=8))
for t in (.32, .72):
    y, z = slope(t)
    rocket.append(tube([[-.25, y - .03, z], [.25, y - .03, z]], .016, IRON, sides=8))
# The ladder
for z in (-.2, .2):
    rocket += [tube([[-.78, 0, z], [-.6, 2.02, z], [-.6, 2.62, z], [-.5, 2.78, z]], .02, CHERRY, sides=8)]
for i in range(8):
    y = .24 + i * .235
    x = -.78 + .18 * y / 2.02
    rocket.append(tube([[x, y, -.2], [x, y, .2]], .015, GALV, sides=8))
rocket += [flat(patch(1.0, .9, 4), .012, 0, -.002, 3.6, SOIL), flat(patch(.8, .8, 7), .012, -1.0, -.002, 0, SOIL),
           hit(1.0, 3.0, 1.0, 0, 0, 0), hit(.5, 1.6, 1.0, 0, 0, 1.0), hit(.5, .9, 1.6, 0, 0, 2.2)]
add("slide", rocket, "slide", lods=True)

add("rocket", [b(.62, .1, 1.3, 0, 0, 0, TURQUOISE, r=.03, solid=True), b(.56, .012, 1.24, 0, .1, 0, "#2a2c30 r0.8"), lathe([[.13, .1], [.12, .16], [.075, .22], [.065, .45], [0, .45]], 0, 0, 0, STEEL, 24),
               b(.3, .5, .2, 0, .1, .7, CREAM, r=.03, solid=True), b(.31, .06, .21, 0, .5, .7, CHERRY, r=.02), b(.06, .05, .012, 0, .36, .802, STEEL, r=.004), b(.09, .06, .02, 0, .2, .802, "#17191d r0.5", r=.006), hit(.7, 1.0, 1.4, 0, .1, -.05)], "rocket")

sand = [b(1.36, .06, 1.36, 0, .11, 0, "#bda57c r1", solid=True), hit(1.6, .16, 1.6, 0, 0, 0)]
for s_ in (-1, 1):
    sand += [b(1.64, .19, .1, 0, 0, s_ * .77, "#a9895c r0.85", r=.012), b(.1, .19, 1.44, s_ * .77, 0, 0, "#a9895c r0.85", r=.012), b(1.4, .008, .11, 0, .188, s_ * .77, "#c2a87c r0.7", r=.003)]
    for t in (-1, 1): sand.append(b(.34, .025, .34, s_ * .64, .185, t * .64, [CHERRY, TURQUOISE][(s_ == t) * 1], r=.008, turn=[0, 45, 0]))
for x, z, w in ((-.4, .1, .5), (.3, -.35, .6), (.25, .4, .45)): sand.append(sph(w, .09, w * .8, x, .125, z, "#b89f75 r1", sides=14)) # Heaps
sand.append(tube([[-.5, .215, .72], [.55, .215, .76]], .012, WOOD, sides=8))
sand += [tube([[-.5, .215, .72 + d] for d in (-.09, .09)], .008, CHERRY, sides=6)]
add("sand", sand, "sand")

# --- The satellite watch

trestle = [s(2.2, .035, .5, 0, .885, 0, "#a5804f r0.6", r=.006)]
for i in range(3): trestle.append(b(2.2, .002, .004, 0, .9195, -.12 + i * .12, "#6e5232 r0.9"))
for x in (-.86, .86):
    for z in (-.2, .2):
        trestle.append(b(.045, .93, .06, x, -.02, z, "#8f6c41 r0.75", turn=[-14 if z > 0 else 14, 0, 0]))
    trestle += [b(.04, .05, .5, x, .84, 0, "#8f6c41 r0.75"), b(.03, .04, .36, x, .34, 0, "#8f6c41 r0.75")]
trestle += [b(1.72, .06, .03, 0, .5, 0, "#8f6c41 r0.75"), hit(2.2, .88, .42, 0, 0, 0),
            cyl(.075, .006, .62, .92, .16, "#2f4f46 r0.7"), lathe([[.03, 0], [.032, .07], [.029, .07], [.027, .01], [0, .01]], -.93, .92, .12, "#f1ece0 r0.4", 18), tube([[-.895, .975, .12], [-.875, .965, .12], [-.875, .945, .12], [-.897, .935, .12]], .004, "#f1ece0 r0.4", sides=6)]
add("scopes", trestle, "scopes")
mast = [cyl(.1, .12, 0, 0, 0, IRON, True), tube([[0, 0, 0], [0, 6.3, 0]], .022, "#d8d4c4 r0.5", sides=10), tube([[-.55, 6.3, 0], [.55, 6.3, 0]], .014, "#d8d4c4 r0.5", sides=8), sph(.05, .05, .05, 0, 6.3, 0, CHERRY, sides=10), hit(.1, 2.2, .1, 0, 0, 0)]
for i in range(9): mast.append(cyl(.047, .12, 0, .8 + i * .6, 0, CHERRY))
for a in (90, 210, 330):
    x, z = .75 * math.cos(math.radians(a)), .75 * math.sin(math.radians(a))
    mast += [tube([[x, 0, z], [0, 3.6, 0]], .003, GALV, sides=5), tube([[x * 1.02, .0, z * 1.02], [x * .97, .13, z * .97]], .01, IRON, sides=6)]
add("mast", mast)
board = [b(1.14, .78, .03, 0, .86, .008, "#8f6c41 r0.7", r=.008, turn=[-12, 0, 0]), b(1.0, .035, .07, 0, .815, .125, "#8f6c41 r0.7", r=.006), hit(1.1, 1.6, .14, 0, 0, -.24)]
for x in (-.46, .46): board.append(tube([[x, 0, .22], [x * .8, 1.72, -.12]], .02, "#8f6c41 r0.75", sides=8))
board.append(tube([[0, 0, -.62], [0, 1.6, -.1]], .018, "#8f6c41 r0.75", sides=8))
add("log", board, "log")
plaid = [b(1.34, .012, 1.72, 0, 0, 0, "#8a2c30 r0.95", r=.004)]
for i in range(5): plaid += [b(1.341, .0125, .07, 0, .0003, -.68 + i * .34, "#33524e r0.95", r=.004), b(.07, .0128, 1.721, -.52 + i * .26, .0005, 0, "#d8c48e r0.95", r=.004)]
plaid += [b(.46, .1, .3, -.1, .01, -.64, "#e8dcc0 r0.9", r=.048), lathe([[.045, 0], [.047, .02], [.047, .2], [.034, .235], [.034, .26], [.04, .262], [.04, .31], [0, .315]], -.5, .012, .5, "#3a6a5c r0.35 m0.2", 22), lathe([[.0475, .06], [.0475, .13]], -.5, .012, .5, CREAM, 22),
          b(.19, .012, .24, .44, .012, .62, "#1f2a3f r0.6", r=.003, turn=[0, 12, 0]), b(.176, .024, .226, .44, .022, .62, "#e8e2d0 r0.9", turn=[0, 12, 0]),
          lathe([[.013, 0], [.013, .1], [.022, .13], [.022, .15], [.019, .15], [0, .135]], .38, .03, .36, STEEL, 16, turn=[90, 40, 0])]
add("blanket", plaid, "blanket")
add("lamp", [cyl(.13, .02, 0, .19, .012, TURQUOISE, turn=[90, 0, 0]), tube([[0, .2, 0], [0, .23, .12], [0, .24, .28], [0, .2, .39], [0, .1, .42]], .013, TURQUOISE, sides=10), lathe([[.17, 0], [.155, .02], [.09, .07], [.045, .095], [.035, .14], [0, .142]], 0, 0, .42, TURQUOISE, 28), lathe([[.166, .004], [0, .05]], 0, 0, .42, "#fff2cc r0.5 g0.5", 28), sph(.075, .1, .075, 0, -.05, .42, "#ffe9b4 r0.3 g3", sides=14)], "lamp")
owl = [lathe([[.02, 0], [.06, .02], [.075, .08], [.068, .15], [.06, .175], [.066, .21], [.05, .25], [0, .262]], 0, 0, 0, "#6d5a44 r0.95", 18), sph(.09, .13, .03, 0, .045, .062, "#cdbd9c r0.95", sides=12)]
for x in (-1, 1): owl += [sph(.05, .055, .02, x * .025, .185, .055, "#d8ccb0 r0.95", sides=12), sph(.024, .024, .012, x * .024, .2, .064, "#e8a020 r0.2 g0.5", sides=10), sph(.012, .012, .008, x * .024, .206, .0695, "#050505 r0.2", sides=8), prism([[-.014, 0], [.014, 0], [x * .006, .045]], .012, x * .04, .238, .02, "#5a4936 r0.95"), sph(.03, .14, .1, x * .07, .05, -.01, "#54432f r0.95", sides=10)]
owl.append(prism([[-.008, .02], [.008, .02], [0, 0]], .02, 0, .178, .068, "#c8a050 r0.6"))
add("owl", owl)

# --- The telephones. The back is at z 0 and the front faces +z.

def phone(kind):
    q = [b(.3, .5, .012, -.03, 1.13, .006, STEEL, r=.004), b(.2, .36, .115, 0, 1.17, .066, "#0f1113 r0.25", r=.022), b(.05, .012, .05, -.17, 1.418, .045, "chrome", r=.004), b(.05, .012, .05, -.17, 1.37, .045, "chrome", r=.004)]
    if kind == "booth":
        q += [b(.2, .13, .11, 0, 1.52, .063, "#0f1113 r0.25", r=.02), b(.15, .03, .014, 0, 1.585, .115, "chrome", r=.004), b(.012, .004, .004, -.045, 1.6, .1235, "#050505 r0.9"), b(.012, .004, .004, 0, 1.6, .1235, "#050505 r0.9"), b(.012, .004, .004, .045, 1.6, .1235, "#050505 r0.9"),
              b(.2, .16, .12, 0, 1.0, .066, "#15181b r0.3", r=.016), b(.06, .05, .012, .05, 1.03, .126, "chrome", r=.004), cyl(.03, .008, -.05, 1.07, .13, "chrome", turn=[90, 0, 0])]
    else:
        q += [b(.18, .045, .1, 0, 1.51, .06, "#0f1113 r0.25", r=.018), cyl(.06, .02, -.045, 1.58, .06, "chrome"), cyl(.06, .02, .045, 1.58, .06, "chrome")]
    return q
W, H, D = .92, 2.24, .86
booth = [b(W, .06, D, 0, 0, 0, "#8a8f90 r0.5 m0.5", r=.01), b(W + .06, .16, D + .06, 0, H - .14, 0, CHERRY, r=.03), b(W + .02, .03, D + .02, 0, H - .17, 0, STEEL), b(W - .1, .02, D - .1, 0, H - .2, 0, "#fff0cc r0.5 g1.6")]
for x in (-1, 1):
    for z in (-1, 1): booth.append(s(.05, H - .1, .05, x * (W / 2 - .025), .03, z * (D / 2 - .025), "chrome"))
for x in (-1, 1): # Glass above, ribbed steel below.
    booth += [s(.02, .8, D - .1, x * (W / 2 - .025), .06, 0, TURQUOISE), b(.012, 1.12, D - .1, x * (W / 2 - .025), .9, 0, "#a8c8c8 r0.05 a0.16"), b(.03, .04, D - .1, x * (W / 2 - .025), .86, 0, STEEL), hit(.03, 2.0, D, x * (W / 2 - .02), 0, 0)]
    for i in range(5): booth.append(b(.026, .72, .02, x * (W / 2 - .025), .1, -.28 + i * .14, "#358f88 r0.4"))
booth += [s(W - .1, H - .2, .02, 0, .03, -D / 2 + .025, "#4f7774 r0.6"), b(W - .16, .03, .24, 0, .92, -D / 2 + .16, STEEL, r=.008), b(.05, H - .3, .34, W / 2 - .09, .05, D / 2 - .2, "#a8c8c8 r0.05 a0.16"), b(.02, H - .3, .03, W / 2 - .09, .05, D / 2 - .05, STEEL)]
booth += [b(.24, .045, .17, .24, .95, -D / 2 + .15, "#1f3f6a r0.8", r=.006), b(.23, .035, .16, .24, .955, -D / 2 + .152, "#e8e0c8 r0.9"), sph(.05, .05, .05, 0, H - .24, 0, "#ffe9b4 r0.3 g3", sides=10)]
add("booth", booth)
add("booth_phone", phone("booth"), "telephone")
add("wall_phone", phone("wall") + [b(.36, .7, .014, -.02, 1.0, .002, "#6d4a30 r0.5", r=.006), b(.2, .02, .1, 0, 1.05, .055, "#6d4a30 r0.5", r=.005), b(.13, .014, .08, 0, 1.07, .055, "#efe7d0 r0.9", r=.002)], "telephone")

# --- The office

desk = [s(1.6, .04, .8, 0, .72, 0, LAMINATE, r=.012), b(1.62, .022, .82, 0, .729, 0, STEEL, r=.009), b(1.5, .5, .02, 0, .2, -.35, OFFICE)]
for x in (-1, 1):
    desk += [b(.42, .03, .74, x * .55, .09, 0, OFFICE), b(.42, .62, .02, x * .55, .1, -.36, OFFICE), b(.42, .02, .74, x * .55, .7, 0, OFFICE), hit(.42, .62, .6, x * .55, .1, -.05)]
    for x2 in (-1, 1): desk += [b(.02, .62, .74, x * .55 + x2 * .2, .1, 0, OFFICE)] + [cyl(.035, .1, x * .55 + x2 * .17, 0, z, "chrome") for z in (-.32, .32)]
for y in (.555, .385): desk += [b(.4, .008, .02, x * .55, y, .36, OFFICE) for x in (-1, 1)]
# On top: a blotter, a cup of pencils, an in-tray and a picture frame.
desk += [b(.62, .006, .42, 0, .76, .1, "#2f4f46 r0.95", r=.002), b(.05, .008, .42, -.29, .76, .1, "#5a2a20 r0.5", r=.002), b(.05, .008, .42, .29, .76, .1, "#5a2a20 r0.5", r=.002),
         lathe([[.036, 0], [.036, .1], [.033, .1], [.031, .008], [0, .008]], -.42, .76, -.24, CHERRY, 20)]
for i in range(5): desk.append(tube([[-.42 + .014 * math.cos(i * 1.3), .775, -.24 + .014 * math.sin(i * 1.3)], [-.42 + .034 * math.cos(i * 1.3), .93, -.24 + .034 * math.sin(i * 1.3)]], .0038, ["#e0b040 r0.5", "#c4202b r0.5", "#3a6a9a r0.5"][i % 3], sides=6))
add("desk", desk, "desk")
add("adding_machine", [b(.24, .03, .32, 0, 0, 0, "#55706c r0.4 m0.2", r=.01, solid=True), b(.22, .12, .16, 0, .02, -.07, "#6f8f8a r0.38 m0.2", r=.03), b(.21, .05, .2, 0, .02, .05, "#55706c r0.4 m0.2", r=.012, turn=[14, 0, 0]), b(.09, .004, .03, 0, .139, -.05, "chrome", r=.0015),
                       b(.244, .005, .324, 0, .004, 0, "chrome", r=.002), cyl(.05, .09, 0, .12, -.115, "#efe6cf r0.9", turn=[0, 0, 90]), b(.004, .06, .03, -.05, .13, -.115, "chrome"), b(.004, .06, .03, .05, .13, -.115, "chrome"), cyl(.044, .012, .115, .075, -.05, "chrome", turn=[0, 0, 90])])
K["diner_yard_adding_machine"]["script"] = "res://game/theater/manager_adding_machine.gd"
add("fan", [lathe([[0, 0], [.095, 0], [.098, .01], [.085, .024], [.045, .036], [.022, .05], [.016, .09], [.014, .17], [0, .17]], 0, .002, 0, "#4c9a94 r0.3 m0.2", solid=True), cyl(.2, .006, 0, .008, 0, "chrome"), cyl(.036, .008, 0, .1, 0, "chrome")])
K["diner_yard_fan"]["script"] = "res://game/theater/manager_fan.gd"
chair = [cyl(.08, .06, 0, .09, 0, "chrome"), cyl(.05, .28, 0, .13, 0, "chrome"), b(.5, .09, .48, 0, .41, .01, VINYL, r=.04, solid=True), b(.51, .02, .49, 0, .42, .01, STEEL, r=.008), b(.42, .34, .07, 0, .62, -.24, VINYL, r=.033, turn=[-9, 0, 0], solid=True), b(.05, .28, .02, 0, .43, -.27, STEEL, r=.008, turn=[-9, 0, 0])]
for a in (0, 72, 144, 216, 288):
    x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
    chair += [tube([[0, .11, 0], [x * .24, .065, z * .24]], .016, "chrome", sides=8), sph(.05, .05, .05, x * .24, 0, z * .24, DARK, sides=10)]
add("chair", chair, seats=[{"at": [0, .5, .03], "size": [.6, 1.05, .6]}])
couch = [b(1.86, .16, .78, 0, .14, 0, OFFICE, r=.03, solid=True), b(1.86, .46, .2, 0, .36, -.3, VINYL, r=.07, solid=True, turn=[-8, 0, 0])]
for x in (-.46, .46): couch += [b(.88, .16, .62, x, .29, .07, VINYL, r=.06, solid=True)]
for x in (-1, 1): couch += [b(.12, .1, .72, x * .92, .5, .0, "#8a6a48 r0.45", r=.03, solid=True), tube([[x * .92, .5, -.3], [x * .92, .14, -.3]], .015, "chrome", sides=8), tube([[x * .92, .5, .3], [x * .92, .02, .3]], .015, "chrome", sides=8)]
for x in (-.75, .75): couch += [cyl(.03, .14, x, 0, z, "chrome") for z in (-.3,)]
couch += [b(.44, .1, .34, -.66, .47, .04, "#e8dcc0 r0.9", r=.045, turn=[10, 18, 0]), b(.6, .03, .6, .55, .455, .08, "#d8c48e r0.95", r=.012, turn=[0, 6, 0])] # Mel sleeps here on Saturdays.
add("couch", couch, seats=[{"at": [-.1, .46, .08], "size": [.6, 1.0, .7]}, {"at": [.55, .49, .08], "size": [.6, 1.0, .7]}])
low = [s(.84, .025, .44, 0, .38, 0, LAMINATE, r=.01), b(.85, .014, .45, 0, .384, 0, STEEL, r=.006)]
for x in (-.34, .34):
    for z in (-.15, .15): low.append(tube([[x, .38, z], [x * 1.12, 0, z * 1.15]], .009, DARK, sides=8))
low += [lathe([[.055, 0], [.075, .012], [.078, .028], [.066, .026], [.05, .012], [0, .01]], .3, .405, -.08, "#c98a2e r0.12", 22)]
add("low_table", low)
add("radio_table", [s(1.36, .035, .6, 0, .7, 0, WOOD, r=.008), hit(1.3, .7, .3, 0, 0, -.1)] + [b(.05, .7, .05, x, 0, z, WOOD, r=.008) for x in (-.62, .62) for z in (-.24, .24)] + [b(1.2, .08, .02, 0, .62, .26, WOOD), b(1.24, .02, .5, 0, .2, 0, WOOD),
    b(.26, .19, .3, -.4, .22, 0, "#5a2a20 r0.8", r=.01), b(.2, .24, .16, .05, .22, .05, "#33524e r0.8", r=.008), b(.04, .23, .16, .19, .22, .05, "#c9b58c r0.8", r=.004), b(.05, .21, .16, .24, .22, .05, "#8a2c30 r0.8", r=.004)])
# A receiver in gray wrinkle paint, with a grille at the side.
GRAY = "#4a5052 r0.75 m0.2"
radio = [b(.62, .32, .29, 0, .035, 0, GRAY, r=.012, solid=True), b(.58, .285, .012, 0, .05, .146, "#6a7274 r0.55 m0.3", r=.004), b(.47, .1, .01, 0, .222, .148, "chrome", r=.004), b(.055, .06, .012, -.15, .085, .1455, "chrome", r=.004), b(.048, .052, .013, -.15, .089, .1456, "#efe6cc r0.5 g0.25", r=.003)]
for x in (-.25, .25):
    radio += [b(.04, .035, .04, x, 0, .1, DARK), b(.04, .035, .04, x, 0, -.1, DARK)]
for x in (-.285, .285): radio += [tube([[x, .09, .152], [x, .09, .19], [x, .3, .19], [x, .3, .152]], .006, "chrome", sides=8)]
for i in range(3): radio.append(lathe([[.016, 0], [.015, .018], [0, .019]], [-.24, .21, .245][i], [.1, .175, .11][i] - .01, .16, "#16181b r0.35", 16, turn=[90, 0, 0]))
for i in range(9): radio.append(b(.4, .003, .02, 0, .355, -.1 + i * .025, "#16181b r0.8"))
radio += [lathe([[.075, 0], [.085, .02], [.05, .045], [.02, .05], [0, .05]], -.46, .0, .02, "#16181b r0.4", 20), tube([[-.54, .02, .03], [-.5, .15, .02], [-.46, .18, .02], [-.42, .15, .02], [-.38, .02, .03]], .005, "chrome", sides=8), lathe([[.075, 0], [.085, .02], [.05, .045], [0, .05]], -.4, .0, .12, "#16181b r0.4", 20), hit(.62, .34, .3, 0, 0, 0)]
add("radio", radio, "radio", lods=False)
safe = [b(.62, .06, .56, 0, .06, 0, "#2f5f5c r0.35 m0.35", r=.012), b(.62, .05, .56, 0, .76, 0, "#2f5f5c r0.35 m0.35", r=.012), b(.045, .68, .56, -.2875, .1, 0, "#2f5f5c r0.35 m0.35"), b(.045, .68, .56, .2875, .1, 0, "#2f5f5c r0.35 m0.35"), b(.6, .68, .04, 0, .1, -.26, "#2f5f5c r0.35 m0.35"),
        b(.53, .62, .004, 0, .12, -.238, DARK), b(.53, .07, .5, 0, .115, 0, "#3a4446 r0.6"), hit(.62, .8, .5, 0, 0, -.03)]
for x in (-.24, .24): safe += [lathe([[.035, 0], [.04, .02], [.035, .05], [0, .06]], x, 0, z, IRON, 16) for z in (-.2, .2)]
add("safe", safe, "safe")
add("calendar", [b(.37, .53, .008, 0, -.265, .004, "#efe6d0 r0.9"), b(.37, .02, .014, 0, .25, .006, STEEL, r=.004), cyl(.012, .012, 0, .272, .01, STEEL, turn=[90, 0, 0])], "calendar")
# Mel's model, 1:50 or so, under no glass at all.
m = [b(1.04, .03, .62, 0, 0, 0, WOOD, r=.008, solid=True), b(1.0, .004, .58, 0, .028, 0, "#77736a r1"), b(.32, .005, .24, .13, .028, -.17, "#3d5136 r1"), b(.14, .0045, .58, .235, .0285, 0, "#3b3e42 r0.9"),
     b(.18, .045, .56, .415, .03, 0, "#dfe3e4 r0.3 m0.6", r=.012), b(.185, .006, .565, .415, .073, 0, CHERRY, r=.002), b(.1, .12, .09, .17, .03, 0, TURQUOISE, r=.01),
     b(.178, .13, .006, -.17, .104, -.236, WHITE), b(.012, .08, .012, -.24, .03, -.24, DARK), b(.012, .08, .012, -.1, .03, -.24, DARK), b(.16, .05, .07, -.16, .03, .24, CREAM, r=.006)]
for i in range(5):
    for z in (-.05, .12):
        c = ["#3fb5ac r0.3", "#c4202b r0.3", "#f1e7d0 r0.3", "#e8c258 r0.3", "#3a4a6a r0.3"][(i * 2 + (z > 0)) % 5]
        if (i, z) in ((1, -.05), (2, .12), (4, -.05)): continue
        m += [b(.034, .011, .078, -.34 + i * .075, .036, z, c, r=.005), b(.028, .01, .034, -.34 + i * .075, .046, z + .004, "#cfd8da r0.15", r=.004)]
for x, z in ((-.46, -.26), (-.47, .02), (-.45, .26), (.05, -.26), (.02, -.12)): m += [cyl(.006, .03, x, .03, z, WOOD), sph(.05, .055, .05, x, .05, z, "#4d6a3c r1", sides=10)]
m += [b(.03, .012, .02, .44, .03, .275, DARK)]
add("model", m, "model", lods=False)
add("model_table", [s(1.2, .03, .72, 0, .72, 0, LAMINATE, r=.01), b(1.21, .016, .73, 0, .724, 0, STEEL, r=.006), hit(1.1, .7, .5, 0, 0, 0)] + [tube([[x, .72, z], [x * 1.06, 0, z * 1.08]], .014, "chrome", sides=8) for x in (-.54, .54) for z in (-.3, .3)])
add("crossword", [b(.27, .004, .33, 0, 0, 0, "#cfc7b0 r0.95", turn=[0, 4, 0])], "crossword")
cork = [b(1.3, .72, .014, 0, 0, .007, "#a87c4c r1"), b(1.34, .03, .024, 0, -.02, .012, WOOD), b(1.34, .03, .024, 0, .71, .012, WOOD), b(.03, .72, .024, -.655, 0, .012, WOOD), b(.03, .72, .024, .655, 0, .012, WOOD)]
add("cork", cork)
add("pin", [sph(.014, .014, .014, 0, 0, 0, CHERRY, sides=8)])

# --- The store room

def shelf(w, d, h, levels, mat=GALV):
    q = [hit(w, h, d / 2 - .03, 0, 0, -d / 4)]
    for x in (-1, 1):
        for z in (-1, 1): q.append(b(.035, h, .035, x * (w / 2 - .018), 0, z * (d / 2 - .018), mat))
    for y in levels: q += [b(w - .02, .025, d - .02, 0, y - .025, 0, mat), b(w - .03, .04, .008, 0, y - .035, d / 2 - .012, mat)]
    return q
def cartons(*rows): return [f"{x},{y},{z},{w},{h}|{name}|{words}" for x, y, z, w, h, name, words in rows]
CARTONS_A = cartons(
    (-.62, .2, .02, .44, .3, "NAPKINS", "Napkins, two thousand. One has a poem on it. The rest are waiting."), (-.12, .2, .02, .4, .28, "STRAWS", "Straws, red and white. Nobody here has ever run out of straws."), (.5, .2, .02, .6, .3, "CUPS", "Paper cups with a comet on them. The tail is on the wrong side. Four cents off."),
    (-.55, .75, .02, .5, .3, "TRAY CLIPS", "Rubber pads for car windows. June says they hum."), (.05, .75, .02, .46, .26, "MATCHES", "Matchbooks. Inside the cover: You were here."), (.6, .75, .02, .42, .32, "BULBS", "Spare bulbs for the sign. Pink, blue, and one the color of morning."),
    (-.5, 1.3, .02, .56, .28, "XMAS", "Tinsel, and forty paper stars. Mel would not let anyone hang them."), (.18, 1.3, .02, .5, .24, "1951", "Balloons from the grand opening. Two are still holding air."), (.65, 1.3, .02, .32, .22, "RUTHIE", "Rocks, a jar with holes in the lid, a map of the parking lot."))
CARTONS_B = cartons(
    (-.5, .2, .02, .5, .3, "BUNS", "Empty. It smells like Tuesday."), (.12, .2, .02, .5, .3, "PICKLES", "Pickle jars, packed in the county paper. Every page is the same Friday."), (.58, .2, .02, .32, .3, "SUGAR", "Sugar, in cubes. A spoon that belongs to the planetarium."),
    (-.45, .75, .02, .56, .32, "MENUS", "Old menus. In 1951 the pie was fifteen cents and came with advice."), (.3, .75, .02, .6, .26, "CHERRIES", "Cherries. Eleven jars. They keep the twelfth out front."),
    (-.35, 1.3, .02, .5, .26, "FILM. W.F.", "An empty reel and a sandwich. Walter's. The sandwich is new."))
add("shelf_a", shelf(1.8, .42, 2.05, (.2, .75, 1.3, 1.85)), "shelf")
add("shelf_b", shelf(1.6, .42, 2.05, (.2, .75, 1.3, 1.85)) + [lathe([[.09, 0], [.1, .02], [.1, .26], [.09, .28], [.04, .3], [.04, .33], [0, .33]], .28 + i * .22, 1.3, 0, ["#8a2c30 r0.25", "#5a3a1c r0.25"][i], 20) for i in range(2)], "shelf")
add("paint_shelf", shelf(1.2, .4, 1.62, (.45, .87, 1.27, 1.62), WOOD) + [b(1.0, .43, .02, 0, 1.72, -.19, WOOD, r=.004)] + [tube([[x, .47, .02], [x, .6, .05], [x + .01, .74, .06]], .01, WOOD, sides=8) for x in (-.42, -.34)]
    + [b(.07, .07, .018, x, .73, .065, "#2a2c30 r0.9") for x in (-.41, -.33)] + [lathe([[.09, 0], [.11, .17], [.106, .17], [.086, .01], [0, .01]], .05, .45, 0, GALV, 22), tube([[.36, .47, -.1], [.36, .47, .16]], .06, "#e0d8c4 r0.95", sides=14)], "paints")
drum = [lathe([[.23, 0], [.235, .015], [.225, .03], [.225, .24], [.232, .25], [.232, .265], [.225, .275], [.225, .5], [.235, .515], [.23, .53], [.215, .53], [.21, .52], [0, .52]], 0, 0, 0, "#ffffff r0.45", 32), hit(.44, .53, .44, 0, 0, 0), cyl(.06, .02, .11, .52, 0, "chrome")]
for name, color, dark in (("cherry", "#a8242c r0.4 m0.2", ""), ("cola", "#4a2c1c r0.4 m0.2", "")):
    q = json.loads(json.dumps(drum)); q[0]["material"] = color
    add("drum_" + name, q + [lathe([[.2262, .1], [.2262, .2]], 0, 0, 0, CREAM, 32)])
add("letters", [b(1.08, .68, .015, 0, -.34, .0075, "#5f4a34 r0.85", r=.004)] + [cyl(.012, .03, (i % 5 - 2) * .19, .3 - .3 * (i // 5), .02, STEEL, turn=[90, 0, 0]) for i in range(10)], "letters")
ladder = [hit(.44, .5, .5, 0, 0, 0), hit(.4, 1.3, .3, 0, 0, -.05)]
for x in (-1, 1): ladder += [b(.03, 1.3, .07, x * .2, -.01, .16, WOOD, turn=[-15, 0, 0]), b(.025, 1.28, .045, x * .19, 0, -.2, WOOD, turn=[13, 0, 0]), tube([[x * .185, .62, -.17], [x * .185, .62, .15]], .005, STEEL, sides=6)]
for i in range(4): ladder.append(b(.39, .022, .11, 0, .26 + i * .27, .27 - i * .07, WOOD, r=.004))
ladder += [b(.46, .028, .22, 0, 1.27, -.02, WOOD, r=.006)] + [sph(.03, .003, .024, -.12 + i * .07, 1.298, -.05 + (i % 3) * .04, c, sides=8) for i, c in enumerate(("#26375e r0.6", "#f6f2e2 r0.6", "#0f1a34 r0.6", "#efe2b4 r0.6"))]
add("ladder", ladder, "ladder")
fuse = [b(.46, .52, .08, 0, -.29, .04, "#7f8a88 r0.5 m0.35", r=.01, solid=True), b(.41, .47, .004, 0, -.265, .0805, "#d8d2c0 r0.6", r=.001), tube([[-.1, .23, .04], [-.1, 1.6, .04]], .014, GALV, sides=8), tube([[.1, .23, .04], [.1, 1.6, .04]], .014, GALV, sides=8)]
for i in range(6): fuse.append(b(.045, .085, .008, (i % 3 - 1) * .125, .105 - .2 * (i // 3) - .0425, .087, "#2a2c30 r0.5", r=.003))
fuse += [b(.02, .5, .44, -.245, -.28, .3, "#7f8a88 r0.5 m0.35", r=.006, turn=[0, 0, 0])] # Its door, open against the shelf's side
add("fuses", fuse, "fuses")
crate = [hit(.6, .32, .42, 0, 0, 0), b(.58, .02, .4, 0, .02, 0, WOOD)]
for s_ in (-1, 1):
    for i in range(3): crate += [b(.6, .085, .014, 0, .02 + i * .1, s_ * .2, "#a5804f r0.8"), b(.014, .085, .4, s_ * .293, .02 + i * .1, 0, "#a5804f r0.8")]
# In it: an umbrella, a glove, a shoe in bronze, a hat, a house key on the rim.
crate += [tube([[-.24, .2, -.12], [.2, .36, .08]], .022, "#1c2b4a r0.8", sides=10), tube([[.2, .36, .08], [.29, .4, .12], [.31, .37, .13]], .009, WOOD, sides=8), lathe([[.15, 0], [.15, .008], [.085, .012], [.08, .09], [0, .1]], -.1, .24, .06, "#6a5a44 r0.95", 24), lathe([[.0815, .014], [.0805, .035]], -.1, .24, .06, "#2a2018 r0.7", 24),
          b(.07, .05, .13, .14, .22, -.09, "#9a6a34 r0.3 m0.85", r=.022), b(.1, .02, .16, .05, .25, .12, "#8a2c30 r0.9", r=.009, turn=[0, 30, 8])]
add("lost_box", crate)
top = [lathe([[0, 0], [.17, 0], [.17, .1], [.165, .1], [.165, .01], [0, .01]], 0, 0, 0, "#b8892f r0.4 m0.5", 28)] # On the highest shelf: a round tin of gold paper stars, never opened, and a doll of the sky.
for i in range(16): top.append(prism(star(.022), .0015, .1 * math.cos(i * 2.4) * (i / 16) ** .5, .03, .1 * math.sin(i * 2.4) * (i / 16) ** .5, "#ecc860 r0.3 m0.6", turn=[-90 + 8 * (i % 3), 25 * i, 0]))
add("star_tin", top)

rug = [b(3.0, .012, 2.1, 0, 0, 0, "#7d2a2c r1", r=.004), b(2.8, .0125, 1.9, 0, .0006, 0, "#d9c594 r1", r=.004), b(2.7, .013, 1.8, 0, .0009, 0, "#2f5f5c r1", r=.004)]
rug += [flat(star(.3), .0004, x, .0139, -.3, "#d9c594 r1") for x in (-.85, 0, .85)]
add("rug", rug)
stand = [lathe([[0, 0], [.17, 0], [.17, .015], [.05, .04], [.02, .06], [.017, 1.72], [.03, 1.76], [0, 1.78]], 0, 0, 0, WOOD, 20), hit(.2, 1.7, .2, 0, 0, 0)]
for a in range(4):
    x, z = math.cos(math.radians(45 + a * 90)), math.sin(math.radians(45 + a * 90))
    stand += [tube([[x * .015, 1.6, z * .015], [x * .1, 1.58, z * .1], [x * .16, 1.66, z * .16]], .009, WOOD, sides=8), sph(.026, .026, .026, x * .16, 1.655, z * .16, WOOD, sides=10)]
# Mel's gray hat and raincoat.
stand += [lathe([[.15, .005], [.155, .012], [.09, .014], [.083, .11], [.05, .118], [0, .1]], .113, 1.665, .113, "#6e6f6c r0.95", 26), lathe([[.0925, .016], [.0905, .042]], .113, 1.665, .113, "#26282c r0.7", 26),
          lathe([[.15, .62], [.155, .7], [.12, 1.2], [.085, 1.45], [.03, 1.58], [0, 1.59]], -.13, 0, -.09, "#b7a27a r0.95", 14), tube([[-.2, 1.42, -.17], [-.27, 1.1, -.2], [-.26, .84, -.16]], .042, "#ac976f r0.95", sides=10), tube([[-.04, 1.42, .0], [.0, 1.1, .02], [-.0, .84, .04]], .042, "#ac976f r0.95", sides=10)]
add("coat_stand", stand)
basket = [lathe([[.11, 0], [.15, .3], [.146, .3], [.107, .01], [0, .01]], 0, 0, 0, OFFICE, 24), hit(.24, .3, .24, 0, 0, 0)] # Letters he began.
for i in range(9): basket.append(b(.085, .07, .08, .06 * math.cos(i * 2.2), .12 + .02 * i, .06 * math.sin(i * 2.2), "#efe9da r0.95", r=.03, turn=[i * 40, i * 70, i * 25]))
add("basket", basket)

wprops("diner_yard", K)

PROPS = [
    P("yard_sky", "diner_yard_sky", 0, 0), P("yard_night", "diner_yard_night", 0, 0),
    P("yard_swings", "diner_yard_swings", 2.7, -13.0, 180), P("yard_slide", "diner_yard_slide", -1.35, -13.7), P("yard_seesaw", "diner_yard_seesaw", -1.75, -8.05),
    P("yard_round", "diner_yard_round", 2.15, -9.0), P("yard_sand", "diner_yard_sand", 2.9, -6.6, -4), P("yard_rocket", "diner_yard_rocket", 1.75, -4.0, 180),
    P("yard_scopes", "diner_yard_scopes", -.35, -5.75), P("yard_mast", "diner_yard_mast", -.1, -11.35), P("yard_log", "diner_yard_log", -1.95, -4.2, 62), P("yard_blanket", "diner_yard_blanket", .55, -7.55, -14),
    P("yard_lamp", "diner_yard_lamp", 4.885, -6.9, -90, 2.52), P("yard_owl", "diner_yard_owl", 4.78, -11.9, -80, 3.70),
    paper("yard_moonwatch_card", -.75, -5.62, 6, .925, "diner_yard/moonwatch"),
    # The alley
    P("yard_booth", "diner_yard_booth", 3.09, -.85, 90), P("yard_booth_phone", "diner_yard_booth_phone", 2.70, -.85, 90),
    paper("yard_phone_card", 2.706, -1.115, 90, 1.5, "diner_yard/phone_card", standing=True), paper("yard_lineman", 2.706, -.63, 90, 1.72, "diner_yard/lineman", standing=True),
    paper("yard_look", 2.708, .55, 90, 1.5, "diner_yard/look", standing=True),
    P("yard_wall_phone", "diner_yard_wall_phone", 12.298, 1.75, -90, place="diner"),
    # The office
    P("yard_desk", "diner_yard_desk", 17.3, -8.9, 180), P("yard_desk_chair", "diner_yard_chair", 17.3, -9.85, 8), P("yard_guest_chair", "diner_yard_chair", 16.7, -7.75, 170),
    P("yard_adding_machine", "diner_yard_adding_machine", 17.85, -8.95, 172, .76), P("yard_fan", "diner_yard_fan", 16.72, -8.75, 205, .76),
    P("yard_safe", "diner_yard_safe", 19.5, -10.45, -90), P("yard_couch", "diner_yard_couch", 14.35, -10.45), P("yard_low_table", "diner_yard_low_table", 14.35, -9.5),
    P("yard_crossword", "diner_yard_crossword", 14.25, -9.5, -8, .405), P("yard_calendar", "diner_yard_calendar", 12.502, -9.35, 90, 1.55),
    P("yard_radio_table", "diner_yard_radio_table", 18.75, -5.45, 180), P("yard_radio", "diner_yard_radio", 18.75, -5.47, 180, .735), P("yard_radio_chair", "diner_yard_chair", 19.5, -6.75, 205),
    paper("yard_radio_card", 19.28, -5.42, 186, .738, "diner_yard/radio_card"),
    P("yard_model_table", "diner_yard_model_table", 16.4, -5.5, 180), P("yard_model", "diner_yard_model", 16.4, -5.5, 180, .75),
    paper("yard_plans", 16.4, -5.106, 180, 1.72, "diner_yard/plans", standing=True), paper("yard_deed", 15.62, -5.106, 180, 1.68, "diner_yard/deed", standing=True),
    P("yard_cork", "diner_yard_cork", 14.35, -10.899, 0, 1.3), paper("yard_petition", 13.95, -10.88, 0, 1.68, "diner_yard/petition", standing=True), paper("yard_proof", 14.32, -10.88, 0, 1.67, "diner_yard/proof", standing=True),
    paper("yard_five_points", 14.72, -10.88, 0, 1.7, "diner_yard/five_points", standing=True),
    *[P(f"yard_pin_{i}", "diner_yard_pin", x, -10.872, 0, y) for i, (x, y) in enumerate(((13.95, 1.81), (14.32, 1.83), (14.72, 1.76)))],
    P("yard_rug", "diner_yard_rug", 17.0, -8.4), P("yard_coat_stand", "diner_yard_coat_stand", 15.72, -10.6), P("yard_basket", "diner_yard_basket", 18.45, -9.3),
    # The store room
    P("yard_shelf_a", "diner_yard_shelf_a", 12.72, -3.25, 90, cartons=CARTONS_A), P("yard_shelf_b", "diner_yard_shelf_b", 16.5, -4.0, -90, cartons=CARTONS_B), P("yard_star_tin", "diner_yard_star_tin", 16.5, -3.7, 0, 1.852),
    P("yard_paints", "diner_yard_paint_shelf", 12.7, .2, 90), P("yard_letters", "diner_yard_letters", 15.52, -4.898, 0, 1.62), P("yard_ladder", "diner_yard_ladder", 13.0, -4.6, 90, focus=[0, 2.0, 1]),
    P("yard_fuses", "diner_yard_fuses", 16.72, -.62, -90, 1.5), P("yard_drum_a", "diner_yard_drum_cherry", 16.45, .1), P("yard_drum_b", "diner_yard_drum_cola", 16.45, .65), P("yard_drum_c", "diner_yard_drum_cherry", 15.95, .68),
    P("yard_lost_box", "diner_yard_lost_box", 15.3, .72), paper("yard_lost_list", 15.3, .945, 180, 1.45, "diner_yard/lost_list", standing=True),
]
LIGHTS = [
    glow("yard_lamp_glow", 4.4, -6.9, 2.4, 1.0, 5.0), glow("yard_booth_glow", 3.3, -.85, 1.95, .5, 2.4), Lt("yard_desk_glow", 17.3, -8.7, 1.9, (.3, .3), .6, 3, WARM, panel=False),
]
VIEWS = [
    view("yard_playground", -5.6, -4.6, -55, 2), view("yard_from_swings", 2.4, -14.4, 170, 12), view("yard_watch", 1.6, -3.3, 38, 4), view("yard_seesaw", .3, -5.0, 38, -14),
    view("yard_rocket", -4.4, -8.6, -28, 6), view("yard_round", 4.2, -5.2, 32, -14), view("yard_sky_north", -.3, -4.4, 0, 48), view("yard_sky_west", -9, -1, 80, 40),
    view("yard_alley", 4.4, 1.2, 40, -4), view("yard_booth", 4.3, -.85, 90, -4), view("yard_log", -1.0, -4.0, 85, -14), view("yard_blanket", .6, -6.3, 10, -40),
    view("yard_office", 13.1, -7.6, -62), view("yard_desk", 17.0, -10.75, 190, -28), view("yard_radio", 18.6, -6.7, 184, -18), view("yard_couch", 15.6, -7.4, 25, -12), view("yard_safe", 18.3, -9.6, -58, -20), view("yard_model", 16.3, -6.8, 180, -16),
    view("yard_store", 14.2, .4, 5), view("yard_store_east", 13.6, -3.4, -120), view("yard_paints", 14.0, .2, 90, -6), view("yard_letters", 15.0, -3.2, -20, 0), view("yard_wall_phone", 11.2, 1.75, -90),
    view("yard_at_radio", 18.75, -6.6, 180, station="Generated/Props/YardRadio/Station", use=True),
    view("yard_at_crossword", 14.25, -8.8, 0, station="Generated/Props/YardCrossword/Station", use=True), view("yard_at_calendar", 13.4, -9.35, 90, station="Generated/Props/YardCalendar/Station", use=True),
    view("yard_at_notebook", .5, -6.4, 0, station="Generated/Props/YardBlanket/Notebook", use=True), view("yard_at_phone", 3.6, -.85, 90, station="Generated/Props/YardBoothPhone/Telephone", use=True),
    view("yard_at_scope", -.35, -5.0, 0, station="Generated/Props/YardScopes/Scope2", use=True),
]
