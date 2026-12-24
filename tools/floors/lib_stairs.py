"""The great stair, with its owls, listening booths, posters, busts and the case of things found in books.

`stair_hall` is on level 28 and `stair_top` on 29, both x 8..20, z -5..1.3. The stair climbs west along the
north wall, x 18.2 to 11.2. Its scripts are game/props/lib/stairs_*.gd. The posters' words are in
data/grand_library/stairs_posters.json and the recordings in stairs_recordings.json.
"""
from lib_kit import *

PROPS = {}


def add(name, boxes=None, script=None, **k): PROPS["lib_stairs_" + name] = prop(boxes, script=script and "lib/stairs_" + script, **k)


# The great stair's dress: its origin is on the floor below the edge of the steps, at (14.7, -2.42)
OX, OZ = 14.7, -2.42
RUN, STEPS = 7.0, 25
SLOPE = LIFT / RUN
CAST = "#4f7267 r0.62 m0.35" # Verdigris iron, a little worn


def lx(x): return x - OX
def climb(x): return (18.2 - x) * SLOPE # The height of the steps' edge at x
def ring(x, y, z, r, thick, mat, n=16): return tube([[r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), 0] for i in range(n + 1)], thick, mat, x, y, z, sides=6)


def rosette(x, y, z, r=.055):
    """A carved flower with a face toward +Z."""
    out = [ring(x, y, z, r * 1.25, r * .13, STONE, 18), sph(r * .55, r * .55, r * .5, x, y - r * .275, z, STONE, 10)]
    for i in range(8):
        a = i * math.tau / 8
        out.append(sph(r * .62, r * .62, r * .34, x + r * .68 * math.cos(a), y - r * .31 + r * .68 * math.sin(a), z, STONE, 8))
    return out


def baluster(x, y, tall, z=0.0):
    """One iron bar with a collar, and a scroll beside every other one."""
    return [b(.018, tall, .018, x, y, z, CAST), sph(.042, .05, .042, x, y + tall * .52, z, BRASS, 8), b(.034, .03, .034, x, y, z, CAST)]


def scroll(x, y, z=0.0, s=1.0):
    """An S of flat iron, 0.12 wide and 0.5 tall."""
    pts = []
    for i in range(15):
        a = math.radians(-90 + i * 30)
        r = .012 + .05 * i / 14
        pts.append([r * math.cos(a) * s, .11 + r * math.sin(a), 0])
    top = [[-p[0], .5 - p[1], 0] for p in reversed(pts)]
    return [tube(pts + top, .006, CAST, x, y, z, sides=5)]


def newel(x, z, y, tall, lantern=True):
    q = [s(.32, tall, .32, x, y, z, "none"), b(.36, .14, .36, x, y, z, STONE, r=.015), b(.28, tall - .24, .28, x, y + .14, z, STONE), b(.3, .03, .3, x, y + tall - .2, z, STONE, r=.01),
         b(.38, .1, .38, x, y + tall - .1, z, STONE, r=.03)]
    for sx, sz, turn in ((0, 1, 0), (0, -1, 0), (1, 0, 90), (-1, 0, 90)): # A sunk panel on each face
        q.append(b(.18, tall - .52, .012, x + sx * .143, y + .22, z + sz * .143, "#b9ae90 r0.9", r=.004, turn=[0, turn, 0]))
    if lantern: # The founder's name, more or less
        h = y + tall
        q += [lathe([[0, 0], [.1, 0], [.105, .02], [.045, .05], [.03, .09], [.06, .13], [.09, .14], [0, .14]], x, h, z, BRASS, sides=16),
              lathe([[.06, 0], [.085, .04], [.095, .13], [.075, .22], [.05, .25]], x, h + .14, z, GLOW, sides=8),
              *[tube([[.062 * math.cos(a), 0, .062 * math.sin(a)], [.1 * math.cos(a), .06, .1 * math.sin(a)], [.1 * math.cos(a), .16, .1 * math.sin(a)], [.055 * math.cos(a), .255, .055 * math.sin(a)]], .006, BRASS, x, h + .14, z, sides=5) for a in (math.tau * i / 8 for i in range(8))],
              lathe([[.075, 0], [.08, .012], [.05, .05], [.02, .075], [.012, .1], [.02, .115], [0, .13]], x, h + .385, z, BRASS, sides=16)]
    return q


t = []
# The string: a sloping beam of stone with moldings and flowers, over the ends of the steps
lean = math.degrees(math.atan(SLOPE))
for low, high, deep in ((-.32, .1, .1), (.06, .13, .16), (-.35, -.27, .15)):
    t.append(prism([[lx(18.24), climb(18.24) + low if low > 0 else max(climb(18.24) + low, 0)], [lx(18.24 if low > 0 else 18.2 + low / SLOPE), max(climb(18.2) + low, 0)], [lx(11.2), LIFT + low], [lx(11.2), LIFT + high], [lx(18.24), climb(18.24) + high]], deep, 0, 0, 0, STONE))
for i in range(12):
    x = 17.55 - i * .55
    t += rosette(lx(x), climb(x) - .105, .055)
# Balusters stand on the string, a brass rail lies over them
for i in range(STEPS * 2):
    x = 18.08 - i * (RUN - .1) / (STEPS * 2)
    y = climb(x) + .11
    if i % 4 == 2: t += scroll(lx(x), y + .19)
    else: t += baluster(lx(x), y, .83)
t.append(tube([[lx(18.3), .93, 0], [lx(18.05), climb(18.05) + .96, 0], [lx(11.4), climb(11.4) + .96, 0], [lx(11.2), LIFT + .98, 0]], .03, BRASS, sides=12))
t.append(tube([[lx(18.1), climb(18.1) + .9, 0], [lx(11.3), climb(11.3) + .9, 0]], .012, CAST, sides=6))
t += newel(lx(18.42), 0, 0, 1.16) + newel(lx(11.1), 0, LIFT, 1.1)
for i in range(12): # What stops the player, in steps that follow the slope
    a = 18.2 - i * RUN / 12
    top = climb(a - RUN / 12) + 1.0
    t.append(hit(RUN / 12, 1.55, .08, lx(a - RUN / 24), max(top - 1.55, 0) if i > 2 else 0, 0))
# Under the stair: carved panels beside the booths, a stone front above them and the end wall
E1, W1 = 17.62, 14.68
t.append(prism([[lx(E1), 0], [lx(W1), 0], [lx(W1), climb(W1) - .3], [lx(E1), climb(E1) - .3]], .07, 0, 0, -.02, STONE, solid=False))
t.append(hit(E1 - W1, 1.0, .1, lx((E1 + W1) / 2), 0, -.02))
inner_tri = [[lx(W1 + .22), .2], [lx(17.02), .2], [lx(W1 + .22), climb(W1 + .22) - .55]]
t.append(tube([[*p, 0] for p in inner_tri + inner_tri[:1]], .022, STONE, 0, 0, .02, sides=8))
t.append(b(E1 - W1, .12, .05, lx((E1 + W1) / 2), 0, .02, STONE, r=.012))
book = (lx(15.5), .68) # An open book in a wreath
t += [ring(*book, .03, .29, .03, STONE, 28), ring(*book, .03, .225, .008, STONE, 24)]
for sx in (-1, 1):
    t += [b(.15, .19, .03, book[0] + sx * .078, book[1] - .095, .035, STONE, r=.012, turn=[0, sx * 14, 0]), *[b(.105, .006, .006, book[0] + sx * .08, book[1] - .06 + k * .03, .055, "#a89c7e r0.9", turn=[0, sx * 14, 0]) for k in range(5)]]
for i in range(20):
    a = i * math.tau / 20
    t.append(sph(.075, .035, .02, book[0] + .29 * math.cos(a), book[1] - .018 + .29 * math.sin(a), .058, STONE, 8))
t.append(prism([[lx(11.2), 2.06], [lx(14.68), 2.06], [lx(14.68), climb(14.68) - .3], [lx(11.2), LIFT - .3]], .07, 0, 0, -.02, STONE))
t.append(b(3.5, .07, .11, lx(12.95), 2.02, -.01, STONE, r=.02))
t.append(s(.1, LIFT - .3, 2.4, lx(11.22), 0, -1.24, STONE)); t.append(b(.13, .12, 2.42, lx(11.2), 0, -1.24, STONE, r=.012))
for z in (-.62, -1.86): t += [b(.02, 2.6, .9, lx(11.16), .5, z, "#b9ae90 r0.9", r=.004), b(.028, 2.44, .74, lx(11.158), .58, z, STONE, r=.004)]
# Up above: iron and brass around the well
def edge(x0, z0, x1, z1, y):
    long = math.hypot(x1 - x0, z1 - z0); n = round(long / .14); q = []
    for i in range(1, n):
        x, z = x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n
        if i % 5 == 0 and z0 == z1: q += scroll(x, y + .24, z)
        else: q += baluster(x, y + .06, .88, z)
    q += [tube([[x0, y + .98, z0], [x1, y + .98, z1]], .03, BRASS, sides=12), tube([[x0, y + .9, z0], [x1, y + .9, z1]], .01, CAST, sides=6), tube([[x0, y + .07, z0], [x1, y + .07, z1]], .014, CAST, sides=6)]
    return q + [hit(max(long if z0 == z1 else 0, .08), 1.05, max(long if x0 == x1 else 0, .08), (x0 + x1) / 2, y, (z0 + z1) / 2)]
upper = edge(lx(11.26), .07, lx(18.2), .07, 0) + edge(lx(18.27), .07, lx(18.27), -2.43, 0) + newel(lx(18.27), .07, 0, 1.1)
add("trim", t)
add("rail", upper)

# The owls' plinths. The birds are owls.glb.
add("owl", [s(.76, .16, .84, 0, 0, 0, STONE, r=.012), b(.7, .05, .78, 0, .16, 0, STONE, r=.02), b(.64, .42, .72, 0, .2, 0, STONE), b(.7, .04, .78, 0, .6, 0, STONE, r=.018), b(.74, .07, .82, 0, .63, 0, STONE, r=.02), hit(.72, 2.0, .78, 0, 0, 0),
    b(.52, .26, .012, 0, .27, .362, "#c9bd9c r0.85", r=.004), *[b(.012, .28, .5, sx * .322, .26, 0, "#c9bd9c r0.85", r=.004) for sx in (-1, 1)]], script="owl")

# Listening booths of oak: 1.08 wide, open to the front, with a stool, a horn and a card
W, D, H = 1.08, 1.24, 2.0
felt = "#22355c r0.95"
q = [s(.05, H, D, sx * (W / 2 - .025), 0, 0, OAK) for sx in (-1, 1)] + [s(W, H, .05, 0, 0, -D / 2 + .025, OAK), b(W, .05, D, 0, H - .05, 0, OAK), b(W, .02, D, 0, 0, 0, OAK_DARK)]
q += [b(.02, 1.0, D - .2, sx * (W / 2 - .06), .86, 0, felt, r=.008) for sx in (-1, 1)] + [b(.03, .05, D - .1, sx * (W / 2 - .06), .8, 0, OAK_DARK, r=.01) for sx in (-1, 1)]
q += [b(W, .2, .06, 0, H - .2, D / 2 - .03, OAK), b(.5, .11, .014, 0, H - .155, D / 2 + .004, BRASS, r=.004), *[b(.09, H, .08, sx * (W / 2 - .045), 0, D / 2 - .02, OAK, r=.012) for sx in (-1, 1)],
      tube([[-W / 2 + .06, H - .24, D / 2 - .1], [W / 2 - .06, H - .24, D / 2 - .1]], .009, BRASS)]
# The cabinet on the back wall, with a sloping desk for the card
q += [s(.9, .78, .26, 0, 0, -D / 2 + .17, OAK), b(.94, .04, .32, 0, .78, -D / 2 + .19, OAK_DARK, r=.01), *[b(.36, .5, .012, sx * .21, .14, -D / 2 + .304, OAK_DARK, r=.006) for sx in (-1, 1)], *[sph(.025, .025, .025, sx * .05, .4, -D / 2 + .32, BRASS, 10) for sx in (-1, 1)]]
q += [b(.6, .74, .02, .13, .93, -D / 2 + .075, OAK_DARK, r=.006), b(.54, .68, .012, .13, .96, -D / 2 + .088, PAPER)]
q += [lathe([[0, 0], [.085, 0], [.09, .015], [.075, .03], [0, .034]], -.32, .9, -D / 2 + .075, BRASS, sides=28, turn=[90, 0, 0])]
# The horn: brass petals over the dial, turned to whoever sits here
q += [tube([[-.32, 1.1, -D / 2 + .06], [-.32, 1.14, -D / 2 + .14], [-.32, 1.24, -D / 2 + .16], [-.32, 1.33, -D / 2 + .18]], .012, BRASS, sides=10),
      lathe([[.012, 0], [.016, .05], [.03, .1], [.06, .145], [.115, .18], [.118, .176], [.064, .138], [.034, .094], [.02, .045]], -.32, 1.33, -D / 2 + .18, BRASS, sides=20, turn=[62, 0, 0])]
q += [cyl(.3, .05, 0, .46, .22, LEATHER), cyl(.31, .03, 0, .435, .22, OAK_DARK), *[tube([[.1 * math.cos(a), .44, .1 * math.sin(a)], [.15 * math.cos(a), 0, .15 * math.sin(a)]], .014, OAK, z=.22) for a in (math.radians(d) for d in (45, 135, 225, 315))]]
add("booth", q, script="booth")

add("poster", script="poster")
add("carving", script="carving")

# A crate for books for soldiers: slats, a stenciled front and straw
q = [hit(.72, .5, .5, 0, 0, 0), b(.68, .02, .46, 0, .04, 0, WOOD_FLAT)]
for y in (.02, .18, .34):
    q += [b(.72, .14, .018, 0, y, sz * .241, "#9a7748 r0.85", r=.003) for sz in (-1, 1)] + [b(.018, .14, .464, sx * .351, y, 0, "#94713f r0.85", r=.003) for sx in (-1, 1)]
q += [b(.05, .5, .02, sx * .3, 0, sz * .26, "#7d5c33 r0.85", r=.003) for sx in (-1, 1) for sz in (-1, 1)] + [b(.022, .5, .05, sx * .371, 0, sz * .19, "#7d5c33 r0.85", r=.003) for sx in (-1, 1) for sz in (-1, 1)]
for i in range(46):
    a, c, d = (i * 37 % 60) / 60 - .5, (i * 23 % 40) / 40 - .5, (i * 71) % 180
    q.append(b(.12, .004, .004, a * .54, .25 + (i % 5) * .012, c * .34, "#c9ad62 r0.95", turn=[0, d, (i % 7 - 3) * 6]))
q += [tube([[sx * .36, .33, -.07], [sx * .4, .29, -.05], [sx * .4, .29, .05], [sx * .36, .33, .07]], .009, "#b39a68 r0.95") for sx in (-1, 1)]
add("crate", q, script="crate")

# Things found in books: a glass case on turned legs
W, D = 1.7, .62
def leg(x, z, h, w=.06, m=OAK): return lathe([[0, 0], [w * .55, 0], [w * .6, .03], [w * .35, .07], [w * .5, h * .25], [w * .62, h * .5], [w * .4, h * .72], [w * .62, h * .8], [w * .62, h], [0, h]], x, 0, z, m, sides=12)
q = [hit(W, 1.02, D, 0, 0, 0), b(W, .16, D, 0, .68, 0, OAK, r=.008), b(W + .04, .025, D + .04, 0, .66, 0, OAK_DARK, r=.008), b(W - .06, .012, D - .06, 0, .84, 0, LAPIS), *[leg(sx * (W / 2 - .06), sz * (D / 2 - .06), .67, .08) for sx in (-1, 1) for sz in (-1, 1)], b(W - .1, .025, .04, 0, .16, 0, OAK_DARK),
     *[b(.04, .025, D - .1, sx * (W / 2 - .06), .16, 0, OAK_DARK) for sx in (-1, 1)], b(.5, .06, .008, 0, .73, D / 2 + .003, BRASS, r=.003)]
q += [b(.018, .13, .018, sx * (W / 2 - .012), .84, sz * (D / 2 - .012), BRASS) for sx in (-1, 1) for sz in (-1, 1)]
add("found", q, script="found")

# Pedestals for busts that turn
def pedestal(h=1.02):
    return [hit(.42, h, .42, 0, 0, 0), b(.46, .09, .46, 0, 0, 0, STONE, r=.012), b(.4, .05, .4, 0, .09, 0, STONE, r=.02), b(.34, h - .24, .34, 0, .13, 0, STONE), b(.4, .05, .4, 0, h - .12, 0, STONE, r=.02), b(.44, .06, .44, 0, h - .07, 0, STONE, r=.01),
            lathe([[0, 0], [.17, 0], [.175, .008], [.165, .02], [0, .02]], 0, h - .01, 0, BRASS, sides=28), b(.24, .1, .008, 0, h - .34, .172, BRASS, r=.003)]
add("bust", pedestal(), script="bust")

# The donors: a slab of pale stone in a frame, with a ledge
q = [b(2.96, 2.3, .03, 0, 0, .015, "#d9cfb4 r0.55"), *[b(.09, 2.42, .06, sx * 1.5, -.06, .03, STONE, r=.015) for sx in (-1, 1)], b(3.2, .12, .09, 0, 2.28, .045, STONE, r=.02), b(3.3, .06, .13, 0, 2.38, .065, STONE, r=.02), s(3.2, .06, .13, 0, -.06, .065, STONE, r=.015),
     b(2.7, .006, .006, 0, 1.93, .031, GILT), b(.006, 1.5, .004, -.47, .3, .031, "#b8ad90 r0.8"), b(.006, 1.5, .004, .47, .3, .031, "#b8ad90 r0.8")]
q += [sph(.01, .006, .01, .72 + (i * 29 % 40) / 100, 0, .07 + (i * 13 % 9) / 200, "#e9e2cf r1", 6) for i in range(26)] # Fresh dust
add("donors", q, script="donors")

# A brass bowl on a marble shell, on the wall. fountain.gd makes the water at (0, 0.97, 0.2).
add("fountain", [b(.62, 1.5, .03, 0, .12, .015, STONE, r=.01), prism([[-.31, 0], [.31, 0], [.31, .06], [.2, .2], [0, .27], [-.2, .2], [-.31, .06]], .03, 0, 1.62, .015, STONE), *rosette(0, 1.72, .032, .06), hit(.5, .95, .42, 0, 0, .2),
    lathe([[0, 0], [.15, 0], [.16, .03], [.1, .07], [.075, .16], [.07, .5], [.09, .62], [.12, .68], [0, .68]], 0, .0, .2, STONE, sides=24),
    lathe([[.1, 0], [.2, .05], [.25, .13], [.27, .2], [.285, .21], [.285, .225], [.25, .225], [.2, .13], [.08, .06], [0, .055]], 0, .68, .2, BRASS, sides=32), cyl(.05, .008, 0, .738, .2, "#2c2a26 r0.6"),
    tube([[.14, .86, .2], [.14, .93, .2], [.12, .965, .2], [.1, .965, .2]], .011, BRASS), lathe([[0, 0], [.02, 0], [.022, .015], [.012, .03], [0, .03]], .2, .905, .2, BRASS, sides=14),
    tube([[-.17, 1.16, .03], [-.17, 1.13, .05], [-.17, 1.12, .07]], .004, BRASS), lathe([[0, 0], [.026, 0], [.032, .06], [.036, .066], [.033, .066], [.029, .06], [.024, .004], [0, .004]], -.17, 1.04, .07, BRASS, sides=16)], script="fountain")

# Seats: a stone bench below, a cushioned one in the window
add("bench", [hit(1.4, .45, .42, 0, 0, 0), b(1.4, .09, .44, 0, .37, 0, STONE, r=.02), b(1.3, .03, .38, 0, .455, 0, LEATHER, r=.012), *[b(.12, .37, .36, sx * .52, 0, 0, STONE, r=.015) for sx in (-1, 1)], *[lathe([[0, 0], [.07, 0], [.075, .02], [.06, .04], [0, .045]], sx * .52, .2, .18, STONE, sides=16, turn=[90, 0, 0]) for sx in (-1, 1)]],
    seats=[{"at": [x, .485, .02], "size": [.62, .8, .5]} for x in (-.34, .34)])
add("window_seat", [s(1.66, .42, .52, 0, 0, 0, OAK, r=.006), b(1.7, .035, .56, 0, .41, .01, OAK_DARK, r=.01), b(1.6, .09, .5, 0, .44, 0, "#22355c r0.95", r=.035), *[b(.46, .28, .012, (i - 1) * .53, .07, .262, OAK_DARK, r=.005) for i in range(3)], *[b(.4, .22, .012, (i - 1) * .53, .1, .268, OAK, r=.004) for i in range(3)],
    b(.36, .32, .12, -.6, .54, -.1, "#5c7f73 r0.95", r=.05, turn=[-14, 24, 6]), b(.34, .3, .12, .62, .54, -.12, "#c39a4a r0.95", r=.05, turn=[-12, -20, -5])],
    seats=[{"at": [x, .53, .03], "size": [.7, .9, .5]} for x in (-.36, .36)])


def picture(id, name, x, z, yaw, tall=1.04, y=1.64, **k): return P(f"stairs_{id}", "lib_stairs_poster", x, z, yaw, y=y, picture=name, tall=tall, **k)


WEST, SOUTH = 8.08, 1.22 # The faces of the walls
WAR = ("books_wanted", "camp_library", "hey_fellows", "lonely_hours", "war_service")
WPA = ("january", "march", "september", "october")
MAGAZINES = ("thanksgiving", "harper_may98", "harper_may99", "twins", "his_book")


def place():
    low = [P("stairs_trim", "lib_stairs_trim", OX, OZ), P("stairs_owl_silence", "lib_stairs_owl", 17.45, -1.86, words_on_it="SILENCE", bird="look"), P("stairs_owl_exceptions", "lib_stairs_owl", 19.5, -1.86, words_on_it="EXCEPTIONS", bird="pat"),
           *[P(f"stairs_booth_{n + 1}", "lib_stairs_booth", 11.88 + n * 1.13, -3.1, booth=which, number=n + 1) for n, which in enumerate(("old", "night", "page"))],
           P("stairs_bench", "lib_stairs_bench", 15.75, -2.05), P("stairs_crate", "lib_stairs_crate", 8.42, -1.42, 90),
           P("stairs_carved_listen", "lib_stairs_carving", 12.35, OZ + .02, y=2.3, words_on_it="HEAR THEM", tall=.15)]
    low += [picture(f"war_{i + 1}", name, WEST, .58 - i * 1.09, 90, 1.0) for i, name in enumerate(WAR)]
    low += [picture(f"wpa_{i + 1}", name, 12.0 - i * 1.06, SOUTH, 180) for i, name in enumerate(WPA)]
    low += [picture(f"wpa_{i + 5}", name, 16.2 + i * 1.3, SOUTH, 180, 1.12) for i, name in enumerate(("curb", "passports"))]
    high = [P("stairs_rail", "lib_stairs_rail", OX, OZ), P("stairs_augusta", "lib_stairs_poster", WEST, -3.65, 90, y=1.75, picture="augusta", tall=1.3, gilt=True),
            P("stairs_carved_open", "lib_stairs_carving", 14.6, -4.9, y=2.5, words_on_it="SINCE NOBODY CAN SAY WHEN THEY WILL NEED IT", tall=.17),
            P("stairs_donors", "lib_stairs_donors", WEST, -.72, 90, y=.52),
            *[P(f"stairs_bust_{who}", "lib_stairs_bust", 12.0 + i * 1.4, -1.95, who=who) for i, who in enumerate(("keller", "lincoln", "nobody", "anonymous", "reserved"))],
            P("stairs_found", "lib_stairs_found", 16.6, -.3), P("stairs_fountain", "lib_stairs_fountain", 19.15, -4.92),
            P("stairs_window_seat", "lib_stairs_window_seat", 19.56, -.55, 270), P("stairs_umbrellas", "salon_umbrella_stand", 12.35, 1.0, 180),
            *[picture(f"magazine_{i + 1}", name, x, SOUTH, 180, 1.12) for i, (name, x) in enumerate(zip(MAGAZINES, (18.6, 17.3, 16.0, 11.0, 9.6)))]]
    return {"props": on(LOW, *low) + on(HIGH, *high), "lights": on(LOW, glow("stairs_posters_28", 9.2, -1.2, 3.2, .8, 5), glow("stairs_owls_28", 18.5, -.6, 3.2, .8, 5)) + on(HIGH, glow("stairs_landing_29", 9.4, -3.0, 3.4, .8, 5), glow("stairs_window_29", 18.2, -1.0, 3.4, .7, 5))}


VIEWS = [
    {"name": "foot", "level": 28, "at": [18.5, 1.67, .9], "yaw": 5, "pitch": -4}, {"name": "hall", "level": 28, "at": [8.6, 1.67, .9], "yaw": 300, "pitch": -2}, {"name": "owl", "level": 28, "at": [18.3, 1.6, -.5], "yaw": 32, "pitch": -4},
    {"name": "booths", "level": 28, "at": [13.0, 1.6, .2], "yaw": 0, "pitch": 0}, {"name": "booth", "level": 28, "at": [11.88, 1.25, -2.75], "yaw": 0, "pitch": -5}, {"name": "war", "level": 28, "at": [11.4, 1.6, -1.2], "yaw": 90, "pitch": -4},
    {"name": "wpa", "level": 28, "at": [11.2, 1.6, -2.0], "yaw": 190, "pitch": 0}, {"name": "landing", "level": 29, "at": [12.0, 1.67, -.2], "yaw": 62, "pitch": -2}, {"name": "busts", "level": 29, "at": [13.6, 1.6, .9], "yaw": 345, "pitch": -8},
    {"name": "found", "level": 29, "at": [16.6, 1.75, .4], "yaw": 0, "pitch": -45}, {"name": "top", "level": 29, "at": [12.4, 1.67, -.4], "yaw": 78, "pitch": -4}, {"name": "well", "level": 29, "at": [10.3, 1.67, -3.6], "yaw": 270, "pitch": -14},
]
