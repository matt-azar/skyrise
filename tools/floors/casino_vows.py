"""The Chapel of the Eleven Minutes, the foyer of level 63 and the high roller's Apogee Suite."""
from casino_kit import *

S2 = 2 # The storey all of it is on.
SCRIPT = "casino/vows_"
WHITE, MINT, BLUSH, ROSE_PAINT = "#f1ebdd r0.45", "#7fcfc4 r0.45", "#eeb7a4 r0.5", "#d9606c r0.45"
SHAG, CUSHION, SATIN = "#ece4d2 r1", "#c8452f r0.8", "#d8523c r0.32"
PINK_NEON, TEAL_NEON, WHITE_NEON = "#ff5f7e g2.4", "#4fe3e0 g2.2", "#fff0d0 g2.2"


def plate(points, low, thick, mat):
    """A flat slab cut to an outline of [x, z] points, its underside at `low`."""
    zs = [p[1] for p in points]
    near, far = max(zs), min(zs)
    return prism([[p[0], near - p[1]] for p in points], thick, 0, low + thick / 2 - (near - far) / 2, (near + far) / 2, mat, turn=[-90, 0, 0])


def sector(inner, outer, start, end, steps=28):
    """The outline of a piece of a ring. Degrees count from +X toward +Z."""
    return arc(0, 0, outer, start, end, steps) + arc(0, 0, inner, end, start, steps)


def heart(width, n=30):
    """A closed heart in x and y, standing on its point at y 0."""
    pts = []
    for i in range(n + 1):
        t = 2 * math.pi * i / n
        pts.append([16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)])
    k = width / 32
    return [[p[0] * k, (p[1] + 17) * k] for p in pts]


def neon(points, z, rad, mat, x=0, y=0):
    return tube([[p[0], p[1], 0] for p in points], rad, mat, x, y, z, sides=6)


def star_points(r, n=5, waist=0.42):
    pts = [[(r if i % 2 == 0 else r * waist) * math.sin(math.pi * i / n), (r if i % 2 == 0 else r * waist) * math.cos(math.pi * i / n) + r] for i in range(2 * n)]
    return pts + [pts[0]]


PROPS = {}

# --- The foyer

PROPS["casino_vows_rope"] = prop([], script=SCRIPT + "rope")
PROPS["casino_vows_directory"] = prop([
    s(1.3, 1.5, .06, 0, .85, .03, WALNUT, r=.02), b(1.2, 1.4, .02, 0, .9, .065, "#10231f r0.5"),
    *[b(1.24 if w else .03, .03 if w else 1.44, .02, x, y, .075, GOLD) for w, x, y in ((1, 0, .88), (1, 0, 2.29), (0, -.605, .88), (0, .605, .88))],
    starburst(.13, .02, 0, 2.36, .05, GOLD)], script=SCRIPT + "directory", merge=True)
PROPS["casino_vows_phone"] = prop([], script=SCRIPT + "phone")
PROPS["casino_vows_phone_shelf"] = prop([
    b(1.7, 1.35, .04, 0, .75, .02, WALNUT, r=.01), s(1.66, .05, .36, 0, .92, .2, WALNUT, r=.02), b(1.7, .02, .38, 0, .97, .2, CORAL),
    *[s(.035, .75, .36, x, .97, .2, "#1a6a6b r0.35", r=.015) for x in (-.83, 0, .83)],
    *[b(.7, .5, .015, x, 1.1, .045, VINYL["cream"], r=.03) for x in (-.415, .415)],
    *[b(.012, .012, .02, x + i * .16, y, .055, GOLD) for x in (-.415, .415) for i in (-1, 0, 1) for y in (1.25, 1.45)],
    *[tube([[x, .92, .3], [x, .5, .04]], .012, BRASS) for x in (-.7, .7)]], merge=True)
PROPS["casino_vows_chair"] = prop([
    hit(.62, .42, .6, 0, 0, 0), shaped("LoungeChair"),
    *splayed_legs(.56, .52, .35)], seats=[{"at": [0, .45, .02], "size": [.6, 1, .56]}], merge=True)
PROPS["casino_vows_ash_table"] = prop([
    s(.5, .5, .5, 0, 0, 0, "none"), plate([[p[0] * .34, p[1] * .27] for p in arc(0, 0, 1, 0, 340, 20)], .5, .03, CORAL),
    *splayed_legs(.4, .4, .5), lathe([[0, 0], [.07, 0], [.085, .035], [.075, .035], [.06, .012], [0, .012]], .03, .53, 0, TURQUOISE, sides=16)], merge=True)
PROPS["casino_vows_shine"] = prop([
    s(1.0, .3, 1.15, 0, 0, .58, WALNUT, r=.02), b(1.04, .04, 1.19, 0, .3, .58, BRASS, r=.01),
    s(.62, .32, .5, 0, .34, .36, WALNUT), b(.6, .12, .54, 0, .62, .38, VINYL["red"], r=.05), b(.6, .75, .12, 0, .72, .1, VINYL["red"], r=.05),
    *[b(.09, .06, .5, x, .84, .36, CHROME, r=.025) for x in (-.36, .36)], *[tube([[x, .34, .56], [x, .87, .56]], .016, CHROME) for x in (-.36, .36)],
    b(1.1, .55, .05, 0, 1.95, .03, "#7c1e26 r0.4", r=.02), *[tube([[x, 0, .03], [x, 1.98, .03]], .016, BRASS) for x in (-.45, .45)],
    *[b(.05, .16, .05, x, .34, .86, BRASS) for x in (-.14, .14)], *[plate([[-.05, -.14], [.05, -.14], [.055, .0], [.05, .13], [-.05, .13], [-.055, 0]], .5, .02, BRASS) for _ in (0,)],
    b(.36, .02, .1, 0, .49, .86, BRASS)], seats=[{"at": [0, .74, .4], "size": [.6, 1.2, .5]}], script=SCRIPT + "shine", merge=True)
PROPS["casino_vows_cart"] = prop([], script=SCRIPT + "cart")

# --- The chapel

heart_panel = [
    b(5.6, 3.1, .04, 0, .1, -.74, "#1c6a70 r0.5"), *[b(.03, 3.1, .02, -2.8 + i * .8, .1, -.715, "#2f8f90 r0.5") for i in range(8)],
    *[b(.16, 3.3, .1, x, 0, -.71, WHITE, r=.03) for x in (-2.86, 2.86)], b(5.9, .16, .1, 0, 3.2, -.71, WHITE, r=.03),
    *[neon([[p[0], p[1]] for p in star_points(r)], -.7, .009, TEAL_NEON, x, y) for x, y, r in ((-2.25, 2.4, .2), (2.25, 2.35, .22), (-1.8, 1.75, .12), (1.85, 1.6, .13), (-2.4, 1.3, .1), (2.45, 1.05, .1))],
    b(.62, .06, .5, 0, 1.05, -.12, WHITE, r=.02), s(.52, 1.05, .4, 0, 0, -.14, MINT, r=.02), b(.56, .1, .44, 0, 0, -.14, TURQUOISE),
    starburst(.16, .02, 0, .42, .07, GOLD),
    *[s(.4, .74, .34, x, 0, .55, "none") for x in (-1.75, 1.75)],
]
for x in (-1.75, 1.75): # Two small tables: the candle's and the rings'.
    heart_panel += [cyl(.42, .03, x, .72, .55, WHITE), cyl(.44, .015, x, .71, .55, BRASS), lathe([[.15, 0], [.15, .02], [.025, .06], [.02, .4], [.03, .71]], x, 0, .55, BRASS, sides=16)]
PROPS["casino_vows_service"] = prop(heart_panel, script=SCRIPT + "service", merge=True)
PROPS["casino_vows_pew"] = prop([
    s(1.7, .06, .44, 0, .4, .02, WHITE, r=.02), b(1.64, .05, .4, 0, .455, .03, "#2fa39b r0.8", r=.02), s(1.7, .5, .05, 0, .48, -.2, WHITE, r=.02), b(1.72, .05, .08, 0, .97, -.2, WALNUT, r=.02),
    *[s(.06, .86, .5, x, 0, 0, WHITE, r=.025) for x in (-.85, .85)],
    *[prism(heart(.2), .015, x * .885, .55, 0, ROSE_PAINT, turn=[0, 90, 0]) for x in (-1, 1)],
    # Raised panels on the back, a book rail behind, carved ends and a kneeler
    *[b(.5, .3, .014, x, .56, -.232, WHITE, r=.006) for x in (-.54, 0, .54)], *[b(.4, .2, .008, x, .61, -.243, "#f6dce0 r0.6", r=.003) for x in (-.54, 0, .54)],
    *[b(.014, .42, .012, x, .53, -.172, WALNUT) for x in (-.27, .27)],
    b(1.64, .018, .08, 0, .66, -.275, WALNUT, r=.006), b(1.64, .05, .014, 0, .66, -.312, WALNUT, r=.004),
    *[cyl(.11, .064, x, .815, .19, WALNUT, turn=[0, 0, 90]) for x in (-.85, .85)], *[b(.072, .03, .5, x, .855, -.02, WALNUT, r=.012) for x in (-.85, .85)],
    b(1.6, .04, .13, 0, .1, -.34, "#c9566a r0.85", r=.018), *[tube([[x, .02, -.2], [x, .09, -.34]], .012, BRASS) for x in (-.7, .7)]],
    seats=[{"at": [x, .5, .04], "size": [.75, 1, .46]} for x in (-.42, .42)], merge=True)
PROPS["casino_vows_runner"] = prop([b(1.3, .008, 6.6, 0, .006, 0, "#efe6d3 r1"), *[b(.03, .009, 6.6, x, .006, 0, GOLD) for x in (-.6, .6)]], merge=True)
PROPS["casino_vows_rug"] = prop([b(8.36, .006, 9.6, 0, 0, 0, CARPET_TEAL)])
counter = [s(4.4, .9, .56, 0, 0, 0, WHITE, r=.02), b(4.5, .05, .66, 0, .9, .02, TURQUOISE, r=.02), b(4.42, .1, .58, 0, 0, 0, WALNUT), b(4.5, .012, .02, 0, .92, .352, GOLD)]
counter += [prism(heart(.24), .015, -1.8 + i * .9, .36, .285, ROSE_PAINT if i % 2 == 0 else TURQUOISE) for i in range(5)]
counter += [b(1.5, 1.0, .05, .0, 1.5, -.52, WALNUT, r=.02), b(1.4, .9, .02, 0, 1.55, -.49, "#10231f r0.5")]
PROPS["casino_vows_counter"] = prop(counter, script=SCRIPT + "counter", merge=True)
PROPS["casino_vows_organ"] = prop([
    s(1.42, .62, .42, 0, 0, -.1, WHITE, r=.02), b(1.46, .08, .7, 0, .62, .04, WALNUT, r=.02), s(1.42, .42, .26, 0, .7, -.18, WHITE, r=.02), b(1.48, .04, .34, 0, 1.12, -.16, WALNUT, r=.015),
    *[s(.06, .62, .28, x, 0, .24, WALNUT, r=.02) for x in (-.68, .68)], hit(1.42, .72, .3, 0, 0, .22),
    b(1.26, .28, .012, 0, .16, .115, "#c9b98f r0.9"), *[starburst(.08, .01, x, .22, .125, GOLD) for x in (-.4, 0, .4)],
    b(.6, .3, .02, 0, 1.17, -.1, WALNUT, turn=[-14, 0, 0]), b(.6, .02, .05, 0, 1.16, -.06, WALNUT),
    s(1.0, .06, .3, 0, .46, .78, WHITE, r=.02), b(.96, .04, .28, 0, .52, .78, "#2fa39b r0.8", r=.015), *[s(.05, .46, .26, x, 0, .78, WALNUT) for x in (-.42, .42)]],
    seats=[{"at": [0, .56, .78], "yaw": 180, "size": [.9, .6, .3]}], script=SCRIPT + "organ", merge=True)
PROPS["casino_vows_bell"] = prop([
    b(.7, .06, .7, 0, 3.66, 0, TURQUOISE), *[b(.06, .85, .06, x, 2.85, z, WHITE) for x in (-.3, .3) for z in (-.3, .3)], b(.66, .05, .05, 0, 3.5, 0, WALNUT),
    *[b(.66, .05, .05, 0, 2.85, z, WHITE) for z in (-.3, .3)], *[b(.05, .05, .66, x, 2.85, 0, WHITE) for x in (-.3, .3)],
    b(.2, .02, .03, .0, 1.3, -.32, BRASS), b(.36, .16, .015, .0, 1.72, -.43, "#7c1e26 r0.4", r=.02)], script=SCRIPT + "bell", merge=True)
PROPS["casino_vows_camera"] = prop([], script=SCRIPT + "camera")
PROPS["casino_vows_guest_book"] = prop([
    hit(.5, 1.0, .4, 0, 0, 0), b(.56, .03, .42, 0, .98, 0, WALNUT, r=.012), lathe([[.18, 0], [.18, .03], [.03, .08], [.025, .6], [.05, .98]], 0, 0, 0, BRASS, sides=16)], script=SCRIPT + "guest_book", merge=True)
PROPS["casino_vows_photos"] = prop([b(2.9, .05, .04, 0, 1.0, .02, GOLD)], script=SCRIPT + "photos")
PROPS["casino_vows_bench"] = prop([
    s(1.5, .1, .46, 0, .36, 0, VINYL["red"], r=.045), *splayed_legs(1.4, .42, .37)], seats=[{"at": [x, .47, 0], "size": [.65, 1, .44]} for x in (-.37, .37)], merge=True)

# --- The suite

pit = [plate(sector(1.45, 1.95, -62, 242), .0, .36, SHAG), plate(sector(1.42, 1.98, -62, 242), .36, .12, CUSHION),
       plate(sector(1.95, 2.36, -62, 242), .0, .78, SHAG), plate(sector(1.86, 1.98, -61, 241), .46, .36, CUSHION), plate(sector(1.93, 2.38, -62, 242), .78, .035, WALNUT)]
# The opening is to the north, so the sector runs round the south.
pit += [tube([[x * 2.36 * math.cos(math.radians(62)), y, -2.36 * math.sin(math.radians(62)) + .02] for y in (.05, .8)], .02, BRASS) for x in (-1, 1)]
for i, (a, c) in enumerate(((0, TURQUOISE), (48, "#ecdcb6 r0.8"), (128, "#dd7a2c r0.8"), (180, TURQUOISE), (212, "#3a1730 r0.8"))): # Loose cushions
    pit.append(b(.38, .36, .12, 1.78 * math.cos(math.radians(a)), .5, 1.78 * math.sin(math.radians(a)), c, r=.055, turn=[-12, 270 - a, 0]))
PROPS["casino_vows_pit"] = prop(pit, script=SCRIPT + "pit", merge=True, seats=[
    {"at": [round(1.62 * math.cos(math.radians(a)), 3), .49, round(1.62 * math.sin(math.radians(a)), 3)], "yaw": 270 - a, "size": [.7, 1, .62]} for a in (-38, -5, 28, 62, 118, 152, 185, 218)])
PROPS["casino_vows_pit_rug"] = prop([plate(arc(0, 0, 1.42, 0, 350, 35), .004, .024, "#e8dcc2 r1"), plate(sector(.5, .8, 0, 359.5, 36), .024, .008, CORAL), plate(sector(1.1, 1.2, 0, 359.5, 36), .024, .008, TURQUOISE)], merge=True)
PROPS["casino_vows_carpet"] = prop([b(15.86, .012, 9.3, 0, 0, 0, "#fffaf0 r1")])
PROPS["casino_vows_panel"] = prop([
    s(.66, .78, .36, 0, 0, 0, WALNUT, r=.02), prism([[-.22, 0], [.24, 0], [.24, .05], [-.22, .26]], .74, 0, .78, 0, WALNUT, turn=[0, -90, 0]),
    b(.7, .05, .4, 0, 0, 0, BRASS), *splayed_legs(.0, .0, .01)[:0], b(.5, .3, .012, 0, .24, .182, "#c9b98f r0.9"), starburst(.12, .01, 0, .27, .192, GOLD)], script=SCRIPT + "panel", merge=True)
PROPS["casino_vows_curtains"] = prop([b(15.6, .2, .16, 0, 3.5, .0, WALNUT, r=.02), b(15.6, .02, .17, 0, 3.49, .0, BRASS)], script=SCRIPT + "curtains")
PROPS["casino_vows_lights"] = prop([], script=SCRIPT + "lights")
PROPS["casino_vows_bed"] = prop([
    lathe([[1.62, 0], [1.62, .1], [1.55, .14], [0, .14]], 0, 0, 0, SHAG, sides=40), lathe([[1.5, .14], [1.5, .165], [0, .165]], 0, 0, 0, BRASS, sides=40)], script=SCRIPT + "bed", merge=True)
PROPS["casino_vows_tub"] = prop([
    s(.46, .19, 1.4, -1.86, 0, .1, SHAG, r=.03), s(1.6, .19, .46, -.2, 0, -1.72, SHAG, r=.03)], script=SCRIPT + "tub")
PROPS["casino_vows_bar"] = prop([
    s(2.6, 1.02, .5, 0, 0, .0, WALNUT, r=.02), b(2.7, .05, .62, 0, 1.02, .02, "#c8452f r0.25", r=.02), b(2.72, .02, .64, 0, 1.01, .02, BRASS, r=.008),
    *[b(.78, .74, .02, x, .16, .255, VINYL["cream"], r=.03) for x in (-.84, 0, .84)], *[starburst(.2, .014, x, .33, .272, GOLD) for x in (-.84, 0, .84)],
    b(2.6, 1.3, .03, 0, 1.2, -.23, "#12595c r0.3", r=.01), *[b(2.4, .025, .2, 0, y, -.12, "#d9f3ee r0.1") for y in (1.55, 1.95)], *[b(2.4, .012, .012, 0, y, -.02, "#ffc978 g1.6") for y in (1.538, 1.938)],
    tube([[-1.2, .2, .42], [1.2, .2, .42]], .02, BRASS), *[tube([[x, .2, .42], [x, .28, .25]], .014, BRASS) for x in (-1.1, 0, 1.1)]], script=SCRIPT + "bar", merge=True)
PROPS["casino_vows_stool"] = prop([
    hit(.36, .7, .36, 0, 0, 0), lathe([[.2, 0], [.2, .02], [.035, .05], [.03, .68]], 0, 0, 0, CHROME, sides=18), shaped("SeatRed", 0, .675, 0, scale=1.03),
    tube([[p[0], .28, p[1]] for p in arc(0, 0, .15, 0, 360, 16)], .009, CHROME, sides=5)], seats=[{"at": [0, .77, 0], "yaw": 180, "size": [.42, 1, .42]}], merge=True)
PROPS["casino_vows_redcard"] = prop([
    hit(1.36, .74, 1.1, 0, 0, 0), plate([[p[0] * .8, p[1] * .62] for p in arc(0, 0, 1, 0, 350, 35)], .7, .05, WALNUT), plate([[p[0] * .7, p[1] * .52] for p in arc(0, 0, 1, 0, 350, 35)], .75, .008, FELT["night"]),
    lathe([[.3, 0], [.3, .03], [.08, .09], [.06, .5], [.2, .7]], 0, 0, 0, BRASS, sides=20), b(.2, .05, .13, -.42, .758, -.24, WALNUT, r=.015), b(.14, .1, .16, .48, .758, -.2, "#1b1512 r0.3", r=.02)], script=SCRIPT + "redcard", merge=True)
PROPS["casino_vows_table_chair"] = prop([
    hit(.5, .46, .5, 0, 0, 0), b(.52, .09, .5, 0, .4, 0, VINYL["red"], r=.04), b(.5, .36, .07, 0, .6, -.24, VINYL["red"], r=.03), *[tube([[x, .42, -.2], [x, .7, -.27]], .012, BRASS) for x in (-.18, .18)], *splayed_legs(.46, .44, .41)],
    seats=[{"at": [0, .5, .02], "size": [.5, 1, .5]}], merge=True)
PROPS["casino_vows_dumbwaiter"] = prop([
    s(.9, .72, .42, 0, 0, .0, WALNUT, r=.02), b(.9, .05, .46, 0, .72, .01, BRASS, r=.01), *[s(.09, .8, .42, x, .77, 0, WALNUT) for x in (-.405, .405)], s(.9, .3, .42, 0, 1.57, 0, WALNUT, r=.02),
    b(.72, .8, .02, 0, .77, -.19, "#3a3f42 r0.4 m0.6"), starburst(.08, .012, 0, 1.63, .215, GOLD)], script=SCRIPT + "dumbwaiter", merge=True)
PROPS["casino_vows_phone_table"] = prop([
    s(.44, .04, .36, 0, .62, 0, WALNUT, r=.015), b(.4, .14, .32, 0, .48, 0, CORAL, r=.015), *splayed_legs(.42, .34, .5)], merge=True)
PROPS["casino_vows_wardrobe"] = prop([
    s(1.8, .12, .6, 0, 0, 0, WALNUT, r=.01), s(1.8, .06, .6, 0, 2.16, 0, WALNUT, r=.01), *[s(.04, 2.05, .6, x, .12, 0, WALNUT) for x in (-.88, .88)], s(1.76, 2.05, .02, 0, .12, -.28, WALNUT),
    tube([[-.86, 1.92, 0], [.86, 1.92, 0]], .014, BRASS), hit(1.7, 1.9, .2, 0, .15, -.14)], script=SCRIPT + "wardrobe", merge=True)
PROPS["casino_vows_console"] = prop([
    s(2.0, .56, .46, 0, .26, 0, WALNUT, r=.03), *splayed_legs(1.9, .42, .28), b(1.94, .5, .02, 0, .29, .225, "#1b1512 r0.5"),
    *[b(.52, .44, .02, x, .32, .235, "#c9b98f r0.95", r=.01) for x in (-.68, .68)], *[starburst(.09, .01, x, .45, .25, GOLD) for x in (-.68, .68)],
    s(.78, .52, .36, 0, .86, -.02, "#ecdcb6 r0.35", r=.06), b(.12, .05, .2, 0, .82, 0, BRASS), b(.13, .4, .02, .3, .92, .165, "#d9a441 r0.35 m0.6", r=.01),
    *[tube([[0, 1.38, -.08], [x, 1.85, -.14]], .004, CHROME) for x in (-.3, .3)], sph(.09, .05, .09, 0, 1.36, -.08, INK)], script=SCRIPT + "console", merge=True)
PROPS["casino_vows_desk"] = prop([
    s(.8, .05, .42, 0, .72, 0, WALNUT, r=.015), b(.72, .1, .36, 0, .62, 0, TURQUOISE, r=.01), *splayed_legs(.76, .38, .63)], script=SCRIPT + "register", merge=True)


def place():
    q = lambda *a, **k: on(S2, P(*a, **k))[0]
    props = [
        # The foyer. The way from the elevator to the suite and the two ways out stay clear.
        sign("vows_sign_show", -7.93, 3.4, 90, 2.62, "THE PERIHELION ROOM", 2.6, .62, S2, small="DINAH VALE   AT MIDNIGHT", chase=3.0),
        sign("vows_sign_bar", 7.93, 3.4, -90, 2.62, "THE PORTHOLE", 2.75, .62, S2, small="COCKTAILS   POOL VIEW", style="neon", ink="#4fe3e0"),
        sign("vows_sign_suite", 0, 5.43, 180, 2.36, "THE APOGEE SUITE", 2.2, .5, S2, small="HIGH ROLLERS   PLEASE WALK IN", style="plain", board="#3a1730 r0.4"),
        sign("vows_sign_to_chapel", 6.0, 5.43, 180, 2.0, "GET MARRIED", 2.5, .62, S2, small="11 MINUTES   EAST, THEN NORTH PAST THE STAIRS", style="neon", ink="#ff738c"),
        q("vows_foyer_directory", "casino_vows_directory", 2.5, 1.36),
        q("vows_foyer_phones", "casino_vows_phone_shelf", -2.4, 5.385, 180),
        q("vows_foyer_phone_a", "casino_vows_phone", -1.98, 5.18, 180, .99), q("vows_foyer_phone_b", "casino_vows_phone", -2.82, 5.18, 180, .99, paint="#c8452f r0.25"),
        q("vows_foyer_rope", "casino_vows_rope", -5.6, 4.42),
        q("vows_foyer_shine", "casino_vows_shine", -5.4, 1.4), q("vows_foyer_cart", "casino_vows_cart", 3.4, 5.05),
        q("vows_foyer_chair_a", "casino_vows_chair", 4.6, 1.78), q("vows_foyer_chair_b", "casino_vows_chair", 6.4, 1.78), q("vows_foyer_table", "casino_vows_ash_table", 5.5, 1.75),
        q("vows_foyer_chair_c", "casino_vows_chair", -3.5, 1.78),
        q("vows_foyer_card", "document", 5.42, 1.85, 12, .535, text="casino_vows/foyer_card"),
        # The passage to the chapel
        sign("vows_sign_chapel", 11.2, -7.2, -90, 2.44, "CHAPEL OF THE\nELEVEN MINUTES", 3.9, .95, S2, style="neon", ink="#ff738c"),
        sign("vows_sign_passage", 9.9, -9.55, 0, 3.22, "WEDDINGS", 1.7, .5, S2, small="WALK-INS WELCOME", both_sides=True, chase=2.0),
        q("vows_passage_photos", "casino_vows_photos", 8.09, -12.2, 90), q("vows_passage_bench", "casino_vows_bench", 9.6, -14.5), q("vows_passage_bench_b", "casino_vows_bench", 10.95, -11.6, -90),
        q("vows_passage_rules", "document", 11.21, -9.0, -90, 1.5, text="casino_vows/rules", standing=True),
        # The chapel
        q("vows_chapel_rug", "casino_vows_rug", 15.62, -9.95), q("vows_chapel_runner", "casino_vows_runner", 15.6, -10.2),
        q("vows_chapel_service", "casino_vows_service", 15.6, -14.05),
        *[q(f"vows_chapel_pew_{i}{n}", "casino_vows_pew", x, z, 180) for n, z in enumerate((-9.9, -10.9, -11.9)) for i, x in (("w", 13.9), ("e", 17.3))],
        q("vows_chapel_organ", "casino_vows_organ", 11.78, -13.0, 90), q("vows_chapel_bell", "casino_vows_bell", 19.1, -14.3),
        q("vows_chapel_counter", "casino_vows_counter", 15.9, -5.62, 180), q("vows_chapel_camera", "casino_vows_camera", 15.6, -8.5),
        q("vows_chapel_guest_book", "casino_vows_guest_book", 19.4, -8.2, -90),
        q("vows_chapel_letter", "document", 13.78, -5.58, 172, .955, text="casino_vows/bev_letter"),
        # The suite
        q("vows_suite_carpet", "casino_vows_carpet", 0, 10.24),
        q("vows_suite_lights", "casino_vows_lights", 0, 7.1), q("vows_suite_pit", "casino_vows_pit", .3, 10.95), q("vows_suite_pit_rug", "casino_vows_pit_rug", .3, 10.95),
        q("vows_suite_panel", "casino_vows_panel", -2.8, 8.3, 180), q("vows_suite_curtains", "casino_vows_curtains", 0, 14.66, 180), q("vows_suite_bed", "casino_vows_bed", -5.35, 11.4, 90),
        q("vows_suite_wardrobe", "casino_vows_wardrobe", -6.6, 5.9), q("vows_suite_console", "casino_vows_console", -4.1, 5.82), q("vows_suite_desk", "casino_vows_desk", -1.7, 5.82),
        q("vows_suite_phone_table", "casino_vows_phone_table", 1.15, 5.8), q("vows_suite_phone", "casino_vows_phone", 1.15, 5.8, 0, .66, room_service=True, paint="#ecdcb6 r0.25"),
        q("vows_suite_dumbwaiter", "casino_vows_dumbwaiter", 2.2, 5.8), q("vows_suite_bar", "casino_vows_bar", 5.0, 5.86),
        q("vows_suite_stool_a", "casino_vows_stool", 4.5, 6.85), q("vows_suite_stool_b", "casino_vows_stool", 5.5, 6.85),
        q("vows_suite_redcard", "casino_vows_redcard", 5.2, 8.95, 90), q("vows_suite_redcard_chair", "casino_vows_table_chair", 6.25, 8.95, -90), q("vows_suite_redcard_chair_b", "casino_vows_table_chair", 4.2, 8.95, 90),
        q("vows_suite_tub", "casino_vows_tub", 6.15, 13.0),
        q("vows_suite_welcome", "document", 1.5, 11.6, 200, .02, text="casino_vows/welcome"),
    ]
    props = [p for p in props if p["id"] != "vows_suite_welcome"] + [
        q("vows_suite_welcome", "document", -1.98, 5.86, 6, .775, text="casino_vows/welcome"), q("vows_suite_rules", "document", 5.0, 8.62, 70, .76, text="casino_vows/red_dog")]
    walls = on(S2,
        wall("vows_chapel_west", [11.3, -15], [11.3, -5], PAPER, [gap("way", 7.8, 1.5, 2.3)], height=3.75),
        wall("vows_chapel_south", [11.3, -5], [20, -5], PAPER, height=3.75))
    y = 3.35
    lights = on(S2,
        Lt("vows_foyer_west", -5.6, 3.3, y, (.2, .2), 1.1, 5.5, WARM, panel=False), Lt("vows_foyer_east", 5.8, 3.3, y, (.2, .2), 1.1, 5.5, WARM, panel=False),
        Lt("vows_foyer_middle", 0, 4.4, y, (.2, .2), .9, 5, WARM, panel=False),
        Lt("vows_passage", 9.6, -12.4, y, (.2, .2), 1.0, 5.5, ROSE, panel=False),
        Lt("vows_chapel_front", 15.6, -12.4, 3.2, (.2, .2), 1.5, 6.5, "#ffe2cc", panel=False), Lt("vows_chapel_neon", 15.6, -13.6, 1.9, (.2, .2), .8, 5, ROSE, panel=False),
        Lt("vows_chapel_aisle", 13.6, -9.2, y, (.2, .2), 1.1, 6, WARM, panel=False), Lt("vows_chapel_aisle_b", 17.8, -9.2, y, (.2, .2), 1.1, 6, WARM, panel=False),
        Lt("vows_chapel_counter", 15.9, -6.7, y, (.2, .2), 1.2, 5.5, "#ffe2cc", panel=False), Lt("vows_chapel_sea", 12.4, -13.4, 2.8, (.2, .2), .6, 4.5, SEA, panel=False),
        Lt("vows_suite_north", -4.4, 7.3, y, (.2, .2), 1.2, 6.5, WARM, panel=False), Lt("vows_suite_bar", 4.8, 7.3, y, (.2, .2), 1.3, 6, WARM, panel=False),
        Lt("vows_suite_bed", -5.4, 11.4, y, (.2, .2), 1.1, 6, ROSE, panel=False), Lt("vows_suite_pit", .3, 9.2, y, (.2, .2), 1.1, 6.5, WARM, panel=False),
        Lt("vows_suite_south", .3, 13.2, y, (.2, .2), .8, 6, WARM, panel=False), Lt("vows_suite_tub", 6.1, 12.8, y, (.2, .2), 1.2, 5.5, SEA, panel=False),
        Lt("vows_suite_table", 5.3, 9.6, 2.9, (.2, .2), 1.0, 4.5, WARM, panel=False))
    return {"props": props, "walls": walls, "lights": lights}


def V(name, x, z, yaw, pitch=-4, y=1.67, **k):
    return {"name": name, "level": 63, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("foyer_west", 1.5, 3.6, 95), V("foyer_east", -1.0, 3.4, -90), V("foyer_south", 0, 2.0, 180), V("shine", -4.4, 3.6, 25, -14), V("directory", 2.5, 2.9, 0, -4),
    V("passage", 9.6, -6.0, 0), V("chapel_back", 15.6, -7.4, 0), V("chapel_front", 15.6, -12.2, 0), V("chapel_counter", 15.9, -7.9, 180, -14), V("chapel_organ", 13.8, -12.6, 85, -18),
    V("chapel_bell", 17.6, -12.4, -40, 6), V("chapel_corner", 19.2, -13.0, 140),
    V("suite_door", 0, 6.2, 180, -10), V("suite_west", 1.0, 7.6, 118, -10), V("suite_east", -1.0, 7.6, -118, -10), V("suite_north", 0, 14.0, 0, -8), V("suite_bed", -2.9, 11.0, 97, -20),
    V("suite_panel", -2.8, 7.45, 180, -40), V("suite_tub", 3.6, 11.4, -125, -22), V("suite_bar", 5.0, 7.6, 0, -8), V("suite_wall", -4.4, 8.2, 0, -10), V("suite_wait", 1.8, 7.6, 0, -14),
    V("suite_table", 6.4, 8.95, 90, -38), V("suite_pit", .3, 8.0, 180, -16),
]
