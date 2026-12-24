"""The bedrooms, the sewing room and the linen closet of the Merrow House, upstairs.
Moving parts are in game/props/haunted/sleep/. This file has the furniture and where it stands."""
import math

from floor_kit import *

WOOD, IRON, BRASS, SILVER = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_silver"
PLUM, BLACK, GREEN = "haunted_velvet_plum", "haunted_velvet_black", "haunted_velvet_green"
LINEN = "#cfc6b2 r0.95"
AT = "haunted/sleep/"
UP = 2


def leg(x, z, h, thick=0.032, y=0, mat=WOOD):
    """A turned leg."""
    t = thick
    return lathe([[t * .55, 0], [t * .8, h * .03], [t * .55, h * .08], [t * .7, h * .2], [t * 1.0, h * .5], [t * 1.1, h * .64], [t * .6, h * .69], [t * 1.15, h * .73], [t * .6, h * .77], [t * 1.0, h * .82], [t * 1.0, h]], x, y, z, mat, sides=12)


def legs(w, d, h, thick=0.032, z=0): return [leg(x * w / 2, z + s_ * d / 2, h, thick) for x in (-1, 1) for s_ in (-1, 1)]
def slab(w, h, d, x, y, z, mat=WOOD, r=.008, solid=False): return b(w, h, d, x, y, z, mat, r=r, solid=solid)


def molded(w, h, d, x, y, z, mat=WOOD):
    """A shelf edge in three steps, widest at the top."""
    return [b(w - .05, h * .3, d - .025, x, y, z - .012, mat), b(w - .02, h * .3, d - .01, x, y + h * .3, z - .005, mat), slab(w, h * .4, d, x, y + h * .6, z, mat)]


def cobweb(size=.45, n=5):
    """A web across a corner, from the wall behind (-z) to the wall on the left (-x)."""
    t, mat = [], "#b8b4a8 r1 a0.16"
    out = [[size * math.sin(math.radians(90 * i / n)), size * math.cos(math.radians(90 * i / n))] for i in range(n + 1)]
    for x, y in out: t.append(tube([[0, 0, 0], [x, -y * .5, .02], [x, -y, 0]], .001, mat, sides=3))
    for k in (.35, .55, .75, .95):
        t.append(tube([[p[0] * k, -p[1] * k * (.93 if i % 1 == 0 else 1), .012 * k] for i, p in enumerate(out)], .001, mat, sides=3))
    return t


def frame(w, h, y, z, bar=.05, d=.03, mat=WOOD):
    return [slab(w + bar, bar, d, 0, y - bar / 2, z, mat), slab(w + bar, bar, d, 0, y + h - bar / 2, z, mat)] + [slab(bar, h, d, x * w / 2, y, z, mat) for x in (-1, 1)]


# --- Adelaide's room

def four_poster():
    W, L, TOP = 1.7, 1.98, .68
    p = [hit(W + .1, TOP - .02, L, 0, 0, 0), b(W - .02, .2, L - .04, 0, TOP - .2, 0, "#b8ae98 r0.95", r=.05), b(W, .05, L - .02, 0, TOP - .04, 0, LINEN, r=.02)]
    for x in (-1, 1):
        p += [slab(.05, .2, L, x * (W / 2 + .02), .3, 0), b(.012, .03, L - .1, x * (W / 2 + .05), .39, 0, BRASS)]
        for z in (-1, 1):
            X, Z = x * (W / 2 + .06), z * (L / 2 + .03)
            p += [s(.12, .5, .12, X, 0, Z, WOOD, r=.012), b(.13, .05, .13, X, .47, Z, WOOD, r=.01), b(.14, .06, .14, X, 0, Z, WOOD, r=.012),
                  lathe([[.03, 0], [.058, .03], [.03, .07], [.046, .16], [.056, .4], [.05, .62], [.03, .68], [.05, .72], [.03, .76], [.038, .9], [.034, 1.5], [.028, 1.78], [.05, 1.83], [.036, 1.88], [.036, 1.98]], X, .52, Z, WOOD, sides=16)]
            for i in range(5):  # A twist of vine up each post.
                a = [[X + .047 * math.sin(k * .9 + i * 1.25), 1.44 + .011 * k * 7, Z + .047 * math.cos(k * .9 + i * 1.25)] for k in range(7)]
                p.append(tube(a, .006, WOOD, sides=5)) if i < 2 else None
    # The tester: a frame, a pleated plum ceiling and a valance.
    p += [slab(W + .32, .07, .1, 0, 2.5, z * (L / 2 + .06)) for z in (-1, 1)] + [slab(.1, .07, L + .22, x * (W / 2 + .11), 2.5, 0) for x in (-1, 1)]
    p += [slab(W + .4, .04, L + .3, 0, 2.565, 0), b(W + .1, .02, L, 0, 2.52, 0, PLUM)]
    n = 15
    for i in range(n):
        x = (i - (n - 1) / 2) * (W + .16) / n
        p.append(lathe([[0, 0], [.045, .01], [.062, .09], [.058, .2]], x, 2.31, L / 2 + .105, PLUM, sides=8))
        p.append(sph(.016, .024, .016, x, 2.29, L / 2 + .105, BRASS, sides=6))
    for x in (-1, 1):
        for i in range(17):
            z = (i - 8) * (L + .06) / 17
            p.append(lathe([[0, 0], [.045, .01], [.058, .09], [.055, .2]], x * (W / 2 + .155), 2.31, z, PLUM, sides=8))
    # Headboard: three panels under a moth with open wings.
    z = -L / 2 - .02
    p += [b(W + .02, 1.25, .04, 0, .4, z, WOOD), slab(W + .02, .06, .09, 0, 1.62, z)]
    for x in (-1, 0, 1): p += [slab(.5, .72, .02, x * .56, .84, z + .025), b(.42, .6, .012, x * .56, .9, z + .036, PLUM, r=.004)]
    wing = lambda m: prism([[0, 0], [.52 * m, .1], [.6 * m, .22], [.44 * m, .25], [.2 * m, .2], [.08 * m, .28]], .035, 0, 1.68, z, WOOD)
    p += [wing(1), wing(-1), sph(.07, .3, .06, 0, 1.67, z + .02, WOOD), *[lathe([[0, 0], [.035, 0], [.03, .012], [0, .016]], m * .4, 1.84, z + .016, BRASS, sides=12, turn=[90, 0, 0]) for m in (-1, 1)]]
    p += [slab(W + .02, .34, .05, 0, .36, L / 2 + .02), slab(1.0, .18, .02, 0, .44, L / 2 + .05), b(W, .04, .07, 0, .69, L / 2 + .02, WOOD, r=.01)]
    return [q for q in p if q]


def chimneypiece():
    """A breast 1.8 m wide with a grate, a mantel at 1.25 m and a tiled hearth."""
    p = [s(1.8, 3.18, .2, 0, 0, .1, "haunted_paper_plum")]
    p[0] = s(1.8, 1.9, .2, 0, 1.28, .1, "haunted_paper_plum")
    p += [s(.5, 1.28, .2, x * .65, 0, .1, "haunted_paper_plum") for x in (-1, 1)] + [b(.8, .5, .2, 0, .8, .1, "haunted_paper_plum")]
    p += [b(.8, .8, .02, 0, 0, .06, "#0c0a09 r1"), b(.02, .8, .19, -.39, 0, .1, "#14100e r1"), b(.02, .8, .19, .39, 0, .1, "#14100e r1"), b(.8, .02, .19, 0, .79, .1, "#0c0a09 r1")]
    p += [s(1.84, .05, .72, 0, 0, .38, "haunted_stone")]
    p += [b(.1, .07, .1, x * .2, .02 + .05, .12 + i * .1, IRON) for x in (-1, 1) for i in range(2)]
    # Iron arch and tiles either side of the opening.
    for x in (-1, 1):
        p += [b(.09, .82, .03, x * .42, .05, .215, IRON, r=.006)]
        for i in range(6): p += [b(.128, .128, .012, x * .535, .08 + i * .134, .207, ("#3a2438 r0.2" if i % 2 else "#cabfa4 r0.2"), r=.004)]
        for i in range(0, 6, 2): p += [prism([[0, 0], [x * .04, .02], [x * .032, .05], [0, .035]], .004, x * .535 - x * .02, .12 + i * .134, .215, "#5a3a58 r0.3")]
        # Pilasters with a lily in the block above.
        p += [s(.2, 1.06, .09, x * .72, .05, .24, WOOD, r=.008), slab(.24, .14, .13, x * .72, .05, .25), slab(.24, .05, .13, x * .72, 1.06, .25)]
        for i in range(3): p.append(b(.022, .7, .012, x * .72 + (i - 1) * .05, .26, .288, WOOD, r=.005))
        for a in (-35, 0, 35): p.append(b(.024, .1, .02, x * .72 + math.sin(math.radians(a)) * .028, 1.0 - abs(a) * .0006 - .02, .3, BRASS, r=.01, turn=[0, 0, -a]))
    p += [b(.92, .13, .035, 0, .79, .215, IRON, r=.006), slab(1.64, .2, .08, 0, .94, .235), slab(1.1, .11, .02, 0, .985, .28)]
    for m in (-1, 1): p.append(prism([[0, 0], [.16 * m, .015], [.19 * m, .05], [.12 * m, .07], [.03 * m, .055]], .016, 0, 1.0, .295, BRASS))
    p += [*molded(1.9, .1, .4, 0, 1.15, .2), hit(1.9, .06, .4, 0, 1.19, .2)]
    # Basket grate with bars and two finials.
    p += [b(.56, .012, .22, 0, .16, .2, IRON)] + [tube([[-.28, .2 + .045 * i, .31], [0, .2 + .045 * i, .335], [.28, .2 + .045 * i, .31]], .007, IRON) for i in range(3)]
    for x in (-1, 1): p += [cyl(.018, .3, x * .28, .05, .31, IRON), sph(.034, .04, .034, x * .28, .345, .31, BRASS), cyl(.016, .16, x * .26, .03, .1, IRON)]
    # A low brass fender, and irons on a stand.
    p += [tube([[-.82, .12, .5], [-.8, .12, .74], [.8, .12, .74], [.82, .12, .5]], .013, BRASS)] + [cyl(.012, .08, x * .8 / 3 * 1.0, .05, .74, BRASS) for x in range(-3, 4)]
    return p


def mantel_clock():
    slate = "#141316 r0.22"
    return [slab(.36, .03, .17, 0, 0, 0, slate), slab(.32, .03, .15, 0, .03, 0, slate), hit(.34, .4, .16, 0, 0, 0), b(.27, .24, .13, 0, .06, 0, slate, r=.01),
            lathe([[0, 0], [.135, 0], [.135, .13], [0, .13]], 0, .2, -.065, slate, sides=28, turn=[90, 0, 0]),
            *[lathe([[.016, 0], [.012, .01], [.011, .2], [.016, .21], [.017, .22], [0, .22]], x * .118, .06, .06, BRASS, sides=12) for x in (-1, 1)],
            b(.25, .01, .006, 0, .075, .066, BRASS), sph(.05, .04, .05, 0, .345, 0, BRASS), b(.18, .004, .004, 0, .1, .067, BRASS)]


PROFILE = [[-.03, -.2], [.1, -.2], [.13, -.15], [.05, -.1], [.045, -.05], [.07, -.035], [.075, -.005], [.062, .005], [.07, .02], [.064, .032], [.088, .05], [.066, .08], [.07, .12], [.05, .165], [0, .19], [-.05, .185], [-.09, .16], [-.12, .15], [-.13, .11], [-.1, .08], [-.07, .05], [-.055, 0], [-.06, -.1], [-.15, -.15], [-.17, -.2]]
def silhouettes():
    """Three cut-paper profiles in oval frames. The last one faces the wrong way."""
    p = []
    for i, x in enumerate((-.42, 0, .42)):
        m = -1 if i == 2 else 1
        oval = lambda k: [[k * .15 * math.sin(math.radians(a)), k * .2 * math.cos(math.radians(a))] for a in range(0, 360, 15)]
        y = [0, .05, 0][i]
        p += [prism(oval(1.12), .018, x, y, .009, WOOD), prism(oval(1.0), .003, x, y, .02, "#cbbf9f r1"), prism([[u * m * .78, v * .82] for u, v in PROFILE], .002, x, y, .0225, "#0c0b0c r1"), sph(.02, .02, .012, x, y + .23, .012, BRASS), b(.09, .016, .003, x, y - .262, .004, BRASS, r=.001)]
    return p


def spools():
    """Pegs of mourning thread, black to gray to one red."""
    p = [slab(1.0, .62, .02, 0, 0, .012)]
    tone = ["#0e0d10 r0.8", "#1c1a20 r0.8", "#34303a r0.8", "#5b5662 r0.8", "#7d7884 r0.8", "#b8b2a8 r0.8", "#46304c r0.8"]
    for row in range(4):
        p.append(slab(1.0, .014, .07, 0, .03 + row * .15, .05))
        for i in range(11):
            if (row * 11 + i * 5) % 13 == 6: continue
            m = "#a01c24 r0.8" if (row, i) == (2, 7) else tone[(i + row * 2) % 7]
            p.append(lathe([[0, 0], [.022, 0], [.022, .008], [.018, .012], [.019, .045], [.018, .058], [.022, .062], [.022, .07], [0, .07]], -.45 + i * .09, .044 + row * .15, .055, m, sides=12))
    return p


def bonnets():
    """Mourning bonnets on pegs, with their ribbons down."""
    p = [slab(1.5, .12, .025, 0, 0, .013)]
    for i, x in enumerate((-.56, -.19, .19, .56)):
        p.append(lathe([[0, 0], [.014, 0], [.01, .03], [.016, .08], [0, .09]], x, .06, .025, WOOD, sides=10, turn=[90, 0, 0]))
        if i == 2: continue
        m = [BLACK, "#2c2732 r1", "", PLUM][i]
        p += [lathe([[0, .13], [.06, .125], [.1, .09], [.115, .02], [.17, -.0], [.172, -.008], [.11, 0], [0, .02]], x, .0, .055, m, sides=20, turn=[72, 0, 0]), lathe([[.112, 0], [.12, .012], [.112, .024]], x, .002, .075, ["#46304c r0.7", BLACK, "", BLACK][i], sides=20, turn=[72, 0, 0])]
        for s_, l in ((-1, .34), (1, .29)): p.append(tube([[x + s_ * .05, -.06, .07], [x + s_ * .065, -.2, .06], [x + s_ * .05, -.06 - l, .045]], .008, "#17141a r0.6", sides=5))
    return p


def rag_rug():
    p, tone = [], ["#2c2732 r1", "#5a4a5c r1", "#1c2c22 r1", "#7a6e5c r1", "#17141a r1"]
    for i in range(9):
        r, k = .95 - i * .105, 0
        ring = [[r * 1.45 * math.sin(math.radians(a)), .012, r * math.cos(math.radians(a))] for a in range(0, 361, 12)]
        p += [tube([[x, y, z] for x, y, z in ring], .012, tone[i % 5], y=-.004, sides=5), prism([[x, z] for x, _, z in ring[:-1]], .002, 0, .003 + i * .0007, 0, tone[(i + 1) % 5], turn=[-90, 0, 0])]
    return p


def tea_table(d=.52, h=.62):
    return [lathe([[0, 0], [d / 2, 0], [d / 2 + .008, .012], [d / 2, .026], [0, .026]], 0, h - .026, 0, WOOD, sides=32), lathe([[.05, 0], [.028, .05], [.022, .14], [.04, .24], [.02, .3], [.026, .38], [.05, .41], [0, .41]], 0, .18, 0, WOOD, sides=16), hit(.3, h, .3, 0, 0, 0),
            *[tube([[0, .22, 0], [.1 * math.sin(a), .2, .1 * math.cos(a)], [.19 * math.sin(a), .06, .19 * math.cos(a)], [.23 * math.sin(a), .014, .23 * math.cos(a)]], .015, WOOD) for a in (0, 2.094, 4.189)]]


def decanter():
    glass = "#9a5a30 r0.05 a0.6"
    return [lathe([[0, 0], [.19, 0], [.195, .012], [.185, .012], [.18, .004], [0, .004]], 0, 0, 0, SILVER, sides=28), lathe([[0, 0], [.045, 0], [.052, .02], [.048, .09], [.02, .13], [.016, .19], [.024, .205], [.012, .205], [.012, .13], [0, .13]], -.05, .006, -.04, glass), sph(.034, .04, .034, -.05, .205, -.04, "#c8d0d0 r0.05 a0.5"),
            *[q for x, z in ((.07, .05), (-.02, .11)) for q in (lathe([[0, 0], [.024, 0], [.005, .006], [.004, .045], [.02, .06], [.024, .09], [.022, .09], [.017, .062], [0, .055]], x, .006, z, "#c8d0d0 r0.05 a0.4", sides=16),)]]


def vanity():
    W, D = 1.32, .48
    p = [hit(W, .76, D, 0, 0, D / 2), *legs(W - .14, D - .12, .58, .034, D / 2), slab(W - .06, .16, D - .04, 0, .58, D / 2 - .02), *molded(W, .035, D + .02, 0, .735, D / 2 + .01),
         slab(W - .3, .06, .16, 0, .77, .1), slab(W - .5, .05, .05, 0, .82, .12), *[slab(.06, .14, .06, x * .29, .77, .14) for x in (-1, 1)]]
    for x in (-1, 1): p += [lathe([[.024, 0], [.03, .02], [.012, .06], [.02, .2], [.012, .3], [.024, .33], [0, .37]], x * .6, .77, .08, WOOD, sides=12)]
    p += [prism([[-.2, .05], [-.08, .02], [0, .0], [.08, .02], [.2, .05]], .02, 0, .55, D - .04, WOOD)]
    # A lace runner.
    p += [b(.42, .003, D + .02, 0, .7705, D / 2 + .012, "#8f8878 r1"), *[lathe([[0, 0], [.028, 0], [.028, .003], [0, .003]], -.182 + i * .052, .757, D + .022, "#8f8878 r1", sides=14, turn=[90, 0, 0]) for i in range(8)]]
    return p


def stool(cloth=PLUM, h=.46):
    return [*legs(.36, .28, h - .1, .026), slab(.46, .06, .36, 0, h - .12, 0), b(.44, .09, .34, 0, h - .07, 0, cloth, r=.04), hit(.42, h, .32, 0, 0, 0), *[sph(.012, .012, .012, x * .22, h - .055, z * .06, BRASS, sides=6) for x in (-1, 1) for z in range(-2, 3)]]


def wardrobe():
    W, H, D = 1.5, 2.3, .6
    p = [s(W, .16, D - .03, 0, 0, D / 2 - .015, WOOD), s(.05, 2.0, D - .04, -W / 2 + .035, .16, D / 2 - .02, WOOD), s(.05, 2.0, D - .04, W / 2 - .035, .16, D / 2 - .02, WOOD), s(W - .04, 2.0, .02, 0, .16, .01, "#2a1c14 r0.9"), s(W, .1, D - .02, 0, 2.12, D / 2 - .01, WOOD),
         slab(W + .06, .05, D + .05, 0, 0, D / 2), *molded(W + .14, .12, D + .09, 0, 2.2, D / 2 + .03), slab(W + .02, .05, D + .01, 0, .13, D / 2)]
    for m in (-1, 1):
        p.append(prism([[0, 0], [.55 * m, 0], [.6 * m, .07], [.4 * m, .14], [.2 * m, .13], [.06 * m, .24]], .04, 0, 2.31, D - .05, WOOD))
        p += [lathe([[.02, 0], [.028, .05], [.016, .1], [.022, 1.0], [.016, 1.7], [.028, 1.76], [.02, 1.8]], m * (W / 2 - .015), .24, D + .005, WOOD, sides=10), lathe([[0, 0], [.04, 0], [.032, .014], [0, .02]], m * .36, 2.39, D - .03, BRASS, sides=14, turn=[90, 0, 0])]
        p += [lathe([[.04, 0], [.05, .02], [.03, .05]], m * (W / 2 - .06), -.0, D - .05, WOOD, sides=12)]
    # Shoes on its floor.
    for i, x in enumerate((-.5, -.36, .36, .5)): p += [sph(.07, .07, .2, x, .16, .3, "#141014 r0.35", sides=10), lathe([[.034, 0], [.036, .1], [.042, .17]], x, .19, .24, "#141014 r0.4", sides=10)]
    return p


def trunk():
    W, H, D = 1.05, .5, .5
    p = [s(W, .06, D, 0, .04, 0, WOOD), s(W, H - .06, .03, 0, .06, D / 2 - .015, WOOD), s(W, H - .06, .03, 0, .06, -D / 2 + .015, WOOD), *[s(.03, H - .06, D, x * (W / 2 - .015), .06, 0, WOOD) for x in (-1, 1)],
         slab(W + .03, .07, D + .03, 0, .0, 0), b(W - .06, .02, D - .06, 0, .32, 0, "#3a2a30 r1")]
    for x in (-1, 0, 1): p += [slab(.27, .26, .014, x * .33, .14, D / 2 + .004)]
    for x in (-1, 1): p += [b(.04, H, D + .012, x * .36 / .72 * .36 * 1.0 + x * .18, 0.0, 0, IRON), tube([[x * W / 2, .34, -.07], [x * (W / 2 + .03), .32, -.06], [x * (W / 2 + .03), .32, .06], [x * W / 2, .34, .07]], .007, IRON)]
    p += [b(.09, .11, .012, 0, .39, D / 2 + .008, BRASS, r=.004)]
    return p


def desk():
    """A writing table with a slope on it, for standing under a window."""
    W, D = .95, .5
    p = [hit(W, .75, D, 0, 0, D / 2), *legs(W - .1, D - .1, .6, .03, D / 2), slab(W - .03, .13, D - .04, 0, .59, D / 2 - .01), *molded(W, .035, D, 0, .715, D / 2)]
    p += [slab(.44, .05, .3, 0, .75, .24), b(.44, .014, .3, 0, .82, .24, WOOD, r=.004, turn=[11, 0, 0]), b(.38, .004, .24, 0, .832, .24, "haunted_velvet_green", turn=[11, 0, 0]), b(.44, .02, .012, 0, .8, .386, WOOD)]
    p += [lathe([[0, 0], [.03, 0], [.032, .03], [.02, .04], [.02, .05], [.012, .05], [.012, .034], [0, .034]], .33, .75, .16, "#1a1c28 r0.1", sides=12), tube([[.36, .76, .28], [.3, .79, .2], [.33, .84, .14]], .0028, "#d8d0bc r0.8")]
    return p


def pot():
    china = "#c9c6ba r0.2"
    return [lathe([[0, 0], [.07, 0], [.1, .03], [.12, .09], [.11, .13], [.125, .14], [.113, .135], [.1, .09], [0, .03]], 0, 0, 0, china), lathe([[.115, 0], [.118, .006], [.04, .022], [0, .024]], 0, .138, 0, china), sph(.03, .024, .03, 0, .158, 0, china), tube([[.118, .115, 0], [.165, .11, 0], [.16, .05, 0], [.105, .045, 0]], .009, china)]


def cage_stand():
    return [lathe([[.16, 0], [.17, .02], [.1, .05], [.03, .09], [.02, .2], [.03, .5], [.018, .55], [.018, 1.0], [.05, 1.07], [.06, 1.1], [0, 1.1]], 0, 0, 0, WOOD, sides=20), hit(.2, 1.5, .2, 0, 0, 0)]


def gown_rail():
    return [hit(1.25, 1.7, .3, 0, 0, 0), *[q for x in (-1, 1) for q in (cyl(.026, 1.72, x * .62, .03, 0, WOOD), slab(.05, .04, .46, x * .62, 0, 0), sph(.05, .05, .05, x * .62, 1.73, 0, BRASS))], tube([[-.62, 1.66, 0], [.62, 1.66, 0]], .012, BRASS), slab(1.24, .03, .04, 0, .1, 0)]


# --- The guest room

def iron_bed():
    W, L, TOP = 1.4, 1.98, .6
    p = [hit(W, TOP - .02, L, 0, 0, 0), b(W - .02, .18, L - .06, 0, TOP - .18, 0, "#b8ae98 r0.95", r=.05), b(W - .01, .04, L - .04, 0, TOP - .03, 0, LINEN, r=.018), *[b(.03, .06, L, x * W / 2, .34, 0, IRON) for x in (-1, 1)]]
    for z, h in ((-1, 1.28), (1, .92)):
        Z = z * (L / 2 + .01)
        for x in (-1, 1): p += [cyl(.036, h, x * (W / 2), 0, Z, IRON), sph(.07, .07, .07, x * W / 2, h - .01, Z, BRASS), lathe([[.02, 0], [.032, .01], [.02, .02]], x * W / 2, h - .06, Z, BRASS, sides=12)]
        p += [tube([[-W / 2, h - .12, Z], [-W / 4, h + .02, Z], [0, h + .07, Z], [W / 4, h + .02, Z], [W / 2, h - .12, Z]], .015, IRON), tube([[-W / 2, .5, Z], [W / 2, .5, Z]], .013, IRON)]
        for i in range(-4, 5): p.append(tube([[i * .15, .5, Z], [i * .15, h - .12 + .18 * (1 - (abs(i) / 4.4) ** 2), Z]], .008, IRON, sides=6))
        for x in (-1, 0, 1): p += [tube([[x * .3 - .1, h - .24, Z + .012], [x * .3 - .05, h - .3, Z + .012], [x * .3, h - .22, Z + .012], [x * .3 + .05, h - .3, Z + .012], [x * .3 + .1, h - .24, Z + .012]], .006, BRASS), sph(.03, .03, .03, x * .3, h - .23, Z + .012, BRASS)]
    return p


def washstand():
    W, D = .92, .5
    p = [hit(W, .84, D, 0, 0, D / 2), *legs(W - .1, D - .1, .7, .028, D / 2), slab(W - .04, .1, D - .04, 0, .7, D / 2), b(W, .03, D, 0, .81, D / 2, "haunted_stone", r=.006), b(W, .22, .02, 0, .84, .012, "haunted_stone", r=.004), slab(W - .1, .02, D - .1, 0, .16, D / 2)]
    p += [*frame(.36, .48, 1.32, .04), b(.36, .48, .012, -.0, 1.32, .02, WOOD)]
    p = [({**q, "at": [rn(q["at"][0] - .05), *q["at"][1:]]} if q["at"][1] > 1.2 else q) for q in p]
    p += [lathe([[0, 0], [.1, 0], [.12, .2], [.128, .25], [.12, .25], [.112, .2], [0, .02]], .18, .18, .26, "#c9c6ba r0.2"), tube([[.06, .42, .26], [.1, .52, .26], [.18, .55, .26], [.26, .52, .26], [.3, .42, .26]], .004, IRON)]
    p += [tube([[-.45, .78, .06], [-.49, .78, .06], [-.49, .78, .44], [-.45, .78, .44]], .008, BRASS), b(.02, .42, .3, -.492, .37, .25, "#b9b09a r1", r=.008), b(.024, .03, .302, -.492, .42, .25, "#5a3a58 r1")]
    p += [b(.07, .024, .045, .3, .84, .4, "#c8b890 r0.5", r=.01)]
    return p


def rack():
    return [hit(.66, .44, .42, 0, 0, 0), *legs(.58, .34, .44, .02), *[slab(.66, .025, .035, 0, .42, z * .17) for z in (-1, 1)], *[b(.05, .008, .4, x * .2, .444, 0, "#4a3020 r0.8") for x in (-1, 0, 1)]]


def cabinet(W=.8, H=.78, D=.42):
    """A low cupboard for a phonograph."""
    p = [s(W, H - .1, D, 0, .07, D / 2, WOOD), slab(W + .03, .07, D + .02, 0, 0, D / 2), *molded(W + .05, .035, D + .03, 0, H - .035, D / 2)]
    for x in (-1, 1): p += [slab(W / 2 - .06, H - .24, .016, x * (W / 4 - .005), .14, D + .004), slab(W / 2 - .16, H - .36, .014, x * (W / 4 - .005), .2, D + .014), sph(.022, .022, .022, x * .035, .42, D + .024, BRASS)]
    return p


def chest(W, H, D, rows, columns=1, low=.1):
    """A carcass for drawers.gd to fill. Its front is open."""
    p = [hit(W, H, D - .02, 0, 0, D / 2 - .01), slab(W, low, D, 0, 0, D / 2), *[slab(.03, H - low - .03, D, x * (W / 2 - .015), low, D / 2, r=.004) for x in (-1, 1)], b(W, H - low, .02, 0, low, .01, WOOD), *molded(W + .04, .04, D + .03, 0, H - .04, D / 2 + .005)]
    cell = (H - low - .05) / rows
    for i in range(rows + 1): p.append(b(W - .04, .016, D - .02, 0, low + i * cell - .008, D / 2, WOOD))
    for i in range(1, columns): p.append(b(.016, H - low - .05, D - .02, -W / 2 + i * W / columns, low, D / 2, WOOD))
    return p


def tumbler(): return [lathe([[0, 0], [.03, 0], [.034, .09], [.031, .09], [.028, .012], [0, .01]], 0, 0, 0, "#c8d4d4 r0.05 a0.35", sides=16), cyl(.056, .05, 0, .011, 0, "#9ab0b4 r0.02 a0.4")]
def handbell(): return [lathe([[.036, 0], [.034, .008], [.024, .03], [.018, .045], [.006, .052], [0, .052]], 0, 0, 0, BRASS, sides=18), lathe([[.005, 0], [.009, .02], [.006, .05], [.01, .06], [0, .066]], 0, .05, 0, WOOD, sides=10)]


# --- The sewing room

def treadle_table():
    p = [hit(1.0, .74, .46, 0, 0, .25), *molded(1.02, .035, .48, 0, .725, .25)]
    for x in (-1, 1):
        X = x * .4
        p += [slab(.14, .13, .4, x * .42, .59, .25), sph(.02, .02, .02, x * .42, .645, .46, BRASS)]
        p += [tube([[X, .59, .1], [X, .4, .16], [X, .2, .1], [X, .02, .04]], .014, IRON), tube([[X, .59, .42], [X, .4, .34], [X, .2, .4], [X, .02, .48]], .014, IRON), tube([[X, .02, .02], [X, .05, .25], [X, .02, .5]], .013, IRON), tube([[X, .38, .16], [X, .46, .25], [X, .38, .34], [X, .3, .25], [X, .38, .16]], .009, IRON), lathe([[0, 0], [.034, 0], [.03, .01], [0, .014]], X, .38, .25, BRASS, sides=10, turn=[0, 0, 90])]
    p += [tube([[-.4, .1, .3], [.4, .1, .3]], .01, IRON), tube([[-.4, .36, .2], [.4, .36, .2]], .008, IRON), b(.006, .5, .012, .27, .3, .06, "#2a1a12 r0.8"), b(.006, .5, .012, .27, .3, .34, "#2a1a12 r0.8")]
    return p


def wheel_frame():
    p = [b(.09, .05, .8, 0, .36, .0, WOOD, r=.012, turn=[-14, 0, 0]), hit(.3, .7, .8, 0, 0, 0)]
    for x, z, y in ((-1, .3, .44), (1, .3, .44), (0, -.36, .3)): p.append(tube([[x * .03, y, z * .85], [x * .1, y * .5, z * .95], [x * .15, .01, z * 1.05]], .017, WOOD))
    for x in (-1, 1): p.append(tube([[x * .06, .34, -.2], [x * .055, .5, -.2], [x * .05, .64, -.2]], .015, WOOD))
    for x in (-1, 1): p.append(lathe([[.012, 0], [.018, .06], [.01, .1], [.02, .2], [.012, .3], [.02, .4], [0, .44]], x * .075, .46, .26, WOOD, sides=10))
    p += [b(.2, .03, .05, 0, .5, .26, WOOD, r=.01), lathe([[.01, 0], [.012, .4], [.03, .42], [.055, .52], [.05, .64], [.02, .74], [0, .75]], -.02, .46, .36, "#a89c84 r1", sides=14), b(.14, .014, .3, 0, .09, .1, WOOD, r=.006, turn=[8, 0, 0]), tube([[.03, .1, .05], [.05, .3, -.08], [.04, .6, -.2]], .006, WOOD)]
    return p


def button_case():
    W, D = 1.24, .36
    p = [hit(W, 1.45, D, 0, 0, D / 2), *legs(W - .1, D - .08, .62, .03, D / 2), slab(W - .03, .08, D - .02, 0, .6, D / 2), b(W - .04, .66, .02, 0, .68, .012, "#2a1c14 r0.9"), *molded(W + .05, .06, D + .05, 0, 1.36, D / 2 + .01), slab(W, .05, D, 0, .68, D / 2)]
    for i in range(6): p.append(b(.014, .64, D - .02, (i - 2.5) * .23, .72, D / 2 - .01, WOOD))
    for i in range(5): p.append(b(5 * .23, .012, D - .02, 0, .739 + i * .15, D / 2 - .01, WOOD))
    return p


def bolts():
    W, H, D = 1.3, 2.0, .4
    p = [s(.04, H, D, x * W / 2, 0, D / 2, WOOD) for x in (-1, 1)] + [s(W, .03, D, 0, y, D / 2, WOOD) for y in (.08, .55, 1.02, 1.49, 1.96)] + [b(W, H, .02, 0, 0, .012, WOOD), slab(W + .08, .06, D + .05, 0, H, D / 2)]
    colors = ["#17141a r0.9", BLACK, "#2c2732 r0.95", "#5b5662 r0.95", PLUM, "#bdb39c r0.95", "#0f0e12 r0.7", "#726a78 r0.95", "#3a2a40 r0.9"]
    n = 0
    for row, y in enumerate((.11, .58, 1.05, 1.52)):
        for i in range(5 - row % 2):
            for k in range(2 if (i + row) % 3 else 1):
                m, x = colors[(n * 4 + row) % 9], -.5 + i * .25
                p += [b(.2, .09, .33, x + .01 * math.sin(n * 3), y + k * .1 + .006, .21, m, r=.035), b(.14, .016, .36, x, y + k * .1 + .04, .22, "#8a7050 r1")]
                if n % 3 == 0: p.append(b(.18, .13, .006, x, y + k * .1 - .06, .385, m, r=.002))
                n += 1
    return p


def embroidery_stand():
    p = [hit(.6, .8, .3, 0, 0, 0)]
    for x in (-1, 1): p += [lathe([[.02, 0], [.014, .1], [.022, .3], [.014, .5], [.02, .7], [.016, .98]], x * .34, .03, 0, WOOD, sides=10), slab(.05, .04, .44, x * .34, 0, 0), sph(.045, .05, .045, x * .34, 1.0, 0, WOOD)]
    p += [tube([[-.34, .3, 0], [.34, .3, 0]], .014, WOOD)]
    t = math.radians(-24)
    for y in (-.345, .345): p.append(tube([[-.34, .98 + y * math.cos(t), .02 + y * math.sin(t)], [.34, .98 + y * math.cos(t), .02 + y * math.sin(t)]], .018, WOOD))
    for x in (-1, 1): p.append(tube([[x * .3, .98 - .36 * math.cos(t), .02 - .36 * math.sin(t)], [x * .3, .98 + .36 * math.cos(t), .02 + .36 * math.sin(t)]], .012, WOOD))
    return p


def cutting_table():
    W, D = 2.15, 1.0
    p = [hit(W, .9, D, 0, 0, 0), *molded(W, .045, D, 0, .855, 0), slab(W - .12, .12, D - .12, 0, .735, 0), slab(W - .2, .03, D - .2, 0, .2, 0)]
    p += [leg(x, z * .4, .74, .045) for x in (-.98, 0, .98) for z in (-1, 1)]
    for i, m in enumerate((BLACK, "#5b5662 r0.95", LINEN, "#3a2a40 r0.9")): p += [b(.36, .12, .5, -.7 + i * .45, .23, 0, m, r=.05)]
    # Paper patterns, chalk, a pincushion, a yardstick.
    p += [prism([[0, 0], [.26, .02], [.3, .18], [.16, .3], [.05, .28], [-.02, .14]], .0015, -.95, .902, -.32, "#a58c66 r1", turn=[-90, 10, 0]), b(1.0, .006, .03, -.2, .902, .43, "#b8944a r0.6", turn=[0, 2, 0]), b(.05, .012, .03, .5, .902, .41, "#d8d8d0 r1", r=.004)]
    p += [sph(.1, .07, .1, .85, .89, -.36, "#8a1c22 r0.9")] + [q for i in range(9) for q in (tube([[.85 + .03 * math.sin(i * 2.4), .95, -.36 + .03 * math.cos(i * 2.4)], [.85 + .055 * math.sin(i * 2.4), .985, -.36 + .055 * math.cos(i * 2.4)]], .001, SILVER, sides=4), sph(.005, .005, .005, .85 + .056 * math.sin(i * 2.4), .984, -.36 + .056 * math.cos(i * 2.4), "#d8d0c0 r0.2", sides=6))]
    return p


def ironing():
    p = [hit(1.2, .84, .4, 0, 0, .22), *legs(1.0, .28, .8, .03, .22), slab(1.2, .035, .42, 0, .8, .22), b(1.16, .025, .38, 0, .835, .22, "#b8ae98 r1", r=.01), b(.5, .01, .3, -.25, .858, .22, BLACK, r=.004)]
    p += [b(.2, .02, .2, .42, .858, .22, IRON), *[cyl(.012, .02, .42 + x * .08, .862, .22 + z * .08, IRON) for x in (-1, 1) for z in (-1, 1)]]
    return p


def goose(): return [prism([[-.04, -.07], [.04, -.07], [.045, .02], [0, .1], [-.045, .02]], .035, 0, .02, 0, IRON, turn=[-90, 0, 0]), tube([[0, .035, .05], [0, .09, .06], [.0, .11, .02], [0, .1, -.05], [0, .04, -.05]], .008, IRON), tube([[0, .11, .04], [0, .105, -.04]], .013, WOOD)]
def patterns():
    """Paper patterns pinned over one another on the wall."""
    p, paper = [], ["#a58c66 r1", "#b59b72 r1", "#96805c r1"]
    for i, (x, y, k, t) in enumerate(((-.5, .1, 1.0, 4), (-.1, 0, 1.2, -5), (.35, .12, .9, 8), (-.3, .5, .8, -12), (.2, .55, 1.0, 3))):
        shape = [[-.13, 0], [.13, 0], [.17, .3], [.11, .5], [.05, .46], [-.05, .46], [-.11, .5], [-.17, .3]] if i % 2 else [[-.16, 0], [.18, .03], [.1, .4], [.03, .52], [-.06, .4]]
        p += [prism([[a * k, c * k] for a, c in shape], .0015, x, y, .004 + .002 * i, paper[i % 3], turn=[0, 0, t]), sph(.008, .008, .008, x, y + .4 * k, .008 + .002 * i, "#a02028 r0.2", sides=6)]
    return p


def scraps():
    p = []
    for i in range(26):
        a = i * 2.4
        r = .28 * math.sqrt(i)
        p.append(b(.03 + .05 * ((i * 7) % 5) / 5, .0016, .02 + .03 * ((i * 3) % 4) / 4, r * math.cos(a) * 1.3, .001, r * math.sin(a) * .8, ["#17141a r1", "#c8beaa r1", "#5b5662 r1", "#a02028 r1"][i % 4 if i % 9 == 0 or i % 4 < 3 else 0], turn=[0, i * 37, 0]))
    return p


# --- The linen closet

def shelves(W=1.9, H=2.3, D=.45, seed=0):
    p = [s(.035, H, D, x * W / 2, 0, D / 2, WOOD) for x in (-1, 0, 1)] + [s(W, .03, D, 0, y, D / 2, WOOD) for y in (.06, .5, .92, 1.34, 1.76, 2.2)] + [slab(W + .08, .06, D + .05, 0, H, D / 2)]
    tones = [LINEN, "#beb49e r0.95", "#d8d0be r0.95", "#a89e8a r0.95"]
    n = seed
    for y in (.09, .53, .95, 1.37, 1.79):
        for x in (-.7, -.24, .24, .7):
            n += 1
            if (n * 7 + seed) % 11 == 3 or ([seed, y, x] in FREE): continue
            count, h = 3 + (n * 5) % 5, .034
            for k in range(count): p.append(b(.39 - .01 * (k % 2), h - .003, .33, x + .005 * math.sin(n + k), y + k * h, .23, tones[(n + k // 2) % 4], r=.013))
            if n % 4 == 0: p += [b(.012, count * h + .004, .336, x, y, .23, ["#5a3a58 r0.8", "#8a1c22 r0.8"][n % 8 // 4])]
    for x in (-.7, .24): p += [b(.09, .035, .003, x, .905, D + .002, "#d8caa4 r1"), b(.09, .035, .003, x, 1.325, D + .002, "#d8caa4 r1")]
    return p


FREE = [[1, .95, .7], [3, .95, -.7]]  # Gaps where the breathing stack and the usable sheets lie.


def chute():
    return [s(.62, .66, .06, 0, .84, .03, WOOD), *frame(.52, .52, .88, .07, .06, .03), b(.44, .42, .006, 0, .94, .062, "#060505 r1"), slab(.66, .04, .12, 0, 1.48, .06)]


def hamper():
    w = "#8a6a40 r0.9"
    p = [hit(.6, .46, .46, 0, 0, 0), b(.54, .4, .4, 0, .02, 0, "#5a4428 r1", r=.02)]
    for i in range(10): p.append(tube([[-.29, 0, -.22], [.29, 0, -.22], [.3, 0, .22], [-.3, 0, .22], [-.29, 0, -.22]], .011, w, y=.03 + i * .045, sides=6))
    for i in range(9):
        for z in (-1, 1): p.append(b(.012, .44, .012, (i - 4) * .07, .01, z * .225, w))
    p += [slab(.62, .03, .48, 0, .44, 0, "#6a4e2c r0.9")]
    return p


def mothballs(): return [lathe([[0, 0], [.05, 0], [.055, .02], [.055, .1], [.04, .12], [.04, .13], [.036, .13], [.05, .1], [.05, .02], [0, .01]], 0, 0, 0, "#b8c8c4 r0.05 a0.4", sides=18), lathe([[.044, 0], [.046, .014], [.01, .02], [0, .03]], 0, .13, 0, "haunted_iron", sides=14), *[sph(.017, .017, .017, .03 * math.sin(i * 2.4), .012 + .006 * i, .03 * math.cos(i * 2.4), "#e4e6e2 r0.6", sides=8) for i in range(13)]]
def steps(): return [s(.42, .03, .2, 0, .2, .12, WOOD), s(.42, .03, .22, 0, .42, -.08, WOOD), *[prism([[-.21, 0], [.23, 0], [.23, .2], [.02, .2], [.02, .42], [-.21, .42]], .025, x * .19, 0, 0, WOOD, turn=[0, -90, 0]) for x in (-1, 1)]]


# --- Rugs, with borders in the house's colors

def rug(W, L, ground, line, edge):
    p = [b(W, .008, L, 0, 0, 0, edge), b(W - .16, .0095, L - .16, 0, 0, 0, line), b(W - .22, .0105, L - .22, 0, 0, 0, ground), b(W - .5, .0115, L - .5, 0, 0, 0, line), b(W - .54, .0125, L - .54, 0, 0, 0, ground)]
    def bloom(x, z, k, turn=0):
        """A flat lily of seven petals."""
        for i in range(7):
            a = (i - 3) * 27
            q = lambda u, v: [k * (u * math.cos(math.radians(a)) + v * math.sin(math.radians(a))), k * (v * math.cos(math.radians(a)) - u * math.sin(math.radians(a)))]
            p.append(prism([q(0, .02), q(.055, .3), q(0, .5 - abs(i - 3) * .05), q(-.055, .3)], .002, x, .0145, z, line, turn=[-90, turn, 0]))
    for turn in (0, 180): bloom(0, 0, .8, turn)
    for x in (-1, 1):
        for z in (-1, 1): bloom(x * (W / 2 - .45), z * (L / 2 - .45), .52, (45 if z < 0 else 135) * -x)
    for i in range(4):
        a = i * 90 + 45
        p.append(lathe([[0, 0], [.03, 0], [.03, .002], [0, .002]], .42 * math.cos(math.radians(a)), .0125, .42 * math.sin(math.radians(a)), line, sides=12))
    for i in range(int(L / .035)):
        for x in (-1, 1): p.append(b(.05, .003, .006, x * (W / 2 + .022), .001, -L / 2 + .02 + i * .035, "#8a7a5c r1", turn=[0, (i * 53) % 17 - 8, 0]))
    return p


K = "haunted_sleep_"
SMALL = dict(script=AT + "oddment")
PROPS = {
    K + "four_poster": prop(four_poster(), script=AT + "four_poster"),
    K + "chimneypiece": prop(chimneypiece(), script=AT + "fire"),
    K + "clock": prop(mantel_clock(), script=AT + "clock"),
    K + "portrait": prop([], script=AT + "portrait"),
    K + "her_chair": prop([hit(.6, .42, .55, 0, 0, 0)], models=[model("GreenChair_01")], script=AT + "her_chair", seats=[{"at": [0, .45, 0], "size": [.66, 1.05, .66]}]),
    K + "visitors_chair": prop([hit(.7, .42, .6, 0, 0, 0)], models=[model("ArmChair_01")], script=AT + "vigil", seats=[{"at": [0, .45, 0], "size": [.8, 1.05, .74]}]),
    K + "tea_table": prop(tea_table()),
    K + "decanter": prop(decanter(), **SMALL),
    K + "vanity": prop(vanity(), script=AT + "vanity"),
    K + "stool": prop(stool(), seats=[{"at": [0, .46, 0], "yaw": 180, "size": [.46, .5, .36]}]),
    K + "jewel_box": prop([], script=AT + "jewel_box"),
    K + "scent": prop([], script=AT + "scent"),
    K + "hairbrush": prop([], script=AT + "hairbrush"),
    K + "wardrobe": prop(wardrobe(), script=AT + "wardrobe"),
    K + "blanket_chest": prop(trunk(), script=AT + "trunk"),
    K + "hatboxes": prop([], script=AT + "hatbox"),
    K + "drapes": prop([], script=AT + "drapes"),
    K + "papered_door": prop([], script=AT + "papered_door"),
    K + "birdcage": prop(cage_stand(), script=AT + "birdcage"),
    K + "bell_pull": prop([], script=AT + "bell_pull"),
    K + "desk": prop(desk()),
    K + "chair": prop([hit(.4, .44, .4, 0, 0, 0)], models=[model("dining_chair_02")], seats=[{"at": [0, .46, 0], "size": [.44, .95, .5]}]),
    K + "nightstand": prop(chest(.46, .68, .4, 2, low=.16) + [slab(.4, .02, .34, 0, .69, .2)], script=AT + "chest"),
    K + "drawers": prop(chest(1.1, .92, .46, 3), script=AT + "chest"),
    K + "pot": prop(pot(), **SMALL),
    K + "letter": prop([b(.19, .0015, .25, 0, 0, 0, "#e2d9c2 r0.95"), *[b(.13 - .03 * (i % 3 == 2), .0004, .002, -.01, .0016, -.08 + i * .016, "#2a2a4a r1") for i in range(9)]], **SMALL),
    K + "book": prop([slab(.15, .004, .21, 0, 0, 0, "#241a24 r0.6", r=.001), b(.143, .022, .2, .002, .004, 0, "#d8ccae r1"), slab(.15, .004, .21, 0, .026, 0, "#241a24 r0.6", r=.001), b(.08, .001, .012, 0, .03, -.05, BRASS)], **SMALL),
    K + "rug_plum": prop(rug(3.5, 2.3, "#2e1624 r1", "#7a6238 r1", "#17101a r1")),
    K + "rug_green": prop(rug(2.9, 1.9, "#1c2c22 r1", "#7a6238 r1", "#141a16 r1")),
    K + "cobweb": prop(cobweb()),
    K + "iron_bed": prop(iron_bed(), script=AT + "guest_bed"),
    K + "guest_book": prop([], script=AT + "guest_book"),
    K + "phonograph": prop([], script=AT + "phonograph"),
    K + "cabinet": prop(cabinet()),
    K + "washstand": prop(washstand(), script=AT + "washstand"),
    K + "luggage_rack": prop(rack()),
    K + "suitcase": prop([], script=AT + "suitcase"),
    K + "rocking_chair": prop([hit(.5, .4, .4, 0, 0, 0)], models=[model("Rockingchair_01", y=-.1)], script=AT + "rocking_chair", seats=[{"at": [0, .4, .02], "size": [.66, 1.0, .7]}]),
    K + "slippers": prop([], script=AT + "slippers"),
    K + "wall_faces": prop([], script=AT + "wall_faces"),
    K + "tumbler": prop(tumbler(), **SMALL),
    K + "handbell": prop(handbell(), **SMALL),
    K + "dress_form": prop([hit(.36, 1.5, .34, 0, 0, 0)], script=AT + "dress_form"),
    K + "treadle": prop(treadle_table(), script=AT + "treadle"),
    K + "spinning_wheel": prop(wheel_frame(), script=AT + "spinning_wheel"),
    K + "button_cabinet": prop(button_case(), script=AT + "button_cabinet"),
    K + "bolts": prop(bolts()),
    K + "sampler": prop(embroidery_stand(), script=AT + "sampler"),
    K + "cutting_table": prop(cutting_table(), script=AT + "cutting_table"),
    K + "cheval_glass": prop([*[q for x in (-1, 1) for q in (lathe([[.024, 0], [.018, .1], [.026, .3], [.016, .6], [.024, .98], [.03, 1.0], [.012, 1.03], [0, 1.08]], x * .37, .05, 0, WOOD, sides=12), tube([[x * .37, .09, 0], [x * .37, .05, .16], [x * .37, .015, .27]], .018, WOOD), tube([[x * .37, .09, 0], [x * .37, .05, -.1], [x * .37, .015, -.17]], .018, WOOD))], tube([[-.37, .16, 0], [.37, .16, 0]], .014, WOOD), hit(.74, 1.7, .16, 0, 0, 0)], script=AT + "cheval_glass"),
    K + "gown_rail": prop(gown_rail(), script=AT + "gown_rail"),
    K + "ironing": prop(ironing()),
    K + "goose": prop(goose(), **SMALL),
    K + "patterns": prop(patterns(), **SMALL),
    K + "scraps": prop(scraps()),
    K + "silhouettes": prop(silhouettes(), **SMALL), K + "spools": prop(spools(), **SMALL), K + "bonnets": prop(bonnets(), **SMALL), K + "rag_rug": prop(rag_rug()),
    K + "red_thread": prop([], script=AT + "red_thread"),
    K + "pendant": prop([lathe([[.0, 0], [.07, 0], [.05, .03], [.012, .05], [0, .05]], 0, -.05, 0, BRASS, sides=18), tube([[0, 0, 0], [0, -.95, 0]], .008, BRASS), sph(.05, .07, .05, 0, -.9, 0, BRASS), tube([[0, -.87, 0], [-.12, -.82, 0], [-.27, -.92, 0], [-.3, -.9, 0], [-.3, -.88, 0]], .007, BRASS), tube([[0, -.87, 0], [.12, -.82, 0], [.27, -.92, 0], [.3, -.9, 0], [.3, -.88, 0]], .007, BRASS)], script=AT + "pendant"),
    K + "shelves_a": prop(shelves(seed=0)), K + "shelves_b": prop(shelves(seed=1)), K + "shelves_c": prop(shelves(seed=2)), K + "shelves_d": prop(shelves(seed=3)),
    K + "breathing_stack": prop([], script=AT + "breathing_stack"),
    K + "linen_stack": prop([b(.42, .031, .33, .004 * math.sin(i * 2), .034 * i, .003 * math.cos(i * 3), [LINEN, "#d8d0be r0.95"][i % 2], r=.013) for i in range(8)], script=AT + "linen_stack"),
    K + "polite_ghost": prop(hamper(), script=AT + "polite_ghost"),
    K + "chute": prop(chute(), script=AT + "linen_chute"),
    K + "string_light": prop([], script=AT + "string_light"),
    K + "mothballs": prop(mothballs(), **SMALL),
    K + "steps": prop(steps(), seats=[{"at": [0, .45, -.04], "size": [.42, .5, .44]}]),
}

A = "sleep_"
A_NOISE = "haunted_sleep_"
def S(id, kind, *a, **k): return P(A + id, K + kind, *a, **k)
def candle(id, x, z, y, **k): return P(A + id, "haunted_house_candle", x, z, y=y, **k)
def bracket(id, x, z, yaw, **k): return P(A + id, "haunted_house_bracket", x, z, yaw, y=1.75, **k)


mistress = [
    S("four_poster", "four_poster", -8, 13.72, 180),
    S("fireplace", "chimneypiece", -8, 7.575),
    S("mantel_clock", "clock", -8, 7.8, y=1.25),
    candle("mantel_candle_west", -8.62, 7.8, 1.25, height=.16), candle("mantel_candle_east", -7.42, 7.8, 1.25, height=.09),
    S("portrait_old", "portrait", -8, 7.775, y=2.36, texture="res://art/pictures/haunted/sleep_adelaide_old.jpg", width=.6, height=.82, title="Miss Adelaide Merrow, 1929",
      lines=["Painted in that chair, in this room. She made the painter sit up straight, too.", "She is looking at the second chair."]),
    S("portrait_young", "portrait", -4.08, 10.9, -90, y=1.95, texture="res://art/pictures/haunted/sleep_adelaide_young.jpg", width=.42, height=.86, title="A. Merrow, 1884",
      lines=["The first funeral she conducted alone. Nobody was late.", "She has her gloves on. She is about to go to work."]),
    S("her_chair", "her_chair", -9.75, 9.35, 100), S("visitors_chair", "visitors_chair", -6.5, 9.5, -104),
    S("tea_table", "tea_table", -8.05, 10.0), S("decanter", "decanter", -8.05, 10.0, 20, y=.62, prompt="Pour a glass", size=[.34, .24, .34], hop=0, noise="hotel_glass", noise_db=-16, lines=["Sherry. It was poured for two, some time ago, and only one has gone down.", "You leave it. It isn't yours yet."]),
    S("rug", "rug_plum", -8, 10.75),
    S("vanity", "vanity", -11.88, 10.75, 90), S("vanity_stool", "stool", -11.05, 10.75, 90),
    S("jewel_box", "jewel_box", -11.55, 11.18, 70, y=.772), S("scent", "scent", -11.6, 10.3, 90, y=.772), S("hairbrush", "hairbrush", -11.5, 10.85, 90, y=.772),
    candle("vanity_candle", -11.66, 10.08, .77, height=.1),
    S("wardrobe", "wardrobe", -4.12, 12.05, -90), S("papered_door", "papered_door", -4.085, 13.75, -90),
    S("blanket_chest", "blanket_chest", -8, 12.3, 180), S("hatboxes", "hatboxes", -10.65, 14.5, 160),
    *[S(f"drapes_{i}", "drapes", x, z, yaw, width=1.62, **k) for i, x, z, yaw, k in ((1, -9.6, 7.575, 0, dict(prints=True)), (2, -6.4, 7.575, 0, {}), (3, -10, 14.85, 180, dict(drawn_shut=True, breathes=True)), (4, -6, 14.85, 180, {}))],
    S("birdcage", "birdcage", -11.45, 8.15), S("bell_pull", "bell_pull", -4.085, 9.75, -90),
    S("desk", "desk", -5.7, 14.8, 180), S("desk_chair", "chair", -5.7, 13.98), S("last_letter", "letter", -5.7, 14.56, 180, y=.842, prompt="Read the letter", size=[.24, .04, .3], hop=0, page="unsent", noise="page"),
    S("night_table_left", "nightstand", -9.24, 14.8, 180, size=[.38, .2, .34], first=[0, .295, .395], step=[0, .23, 0], things=["linen", "spectacles"], lines=["Handkerchiefs with black borders. The borders get narrower toward the bottom.", "Her spectacles. Everything is a little sharper than it should be."]),
    S("night_table_right", "nightstand", -6.76, 14.8, 180, size=[.38, .2, .34], first=[0, .295, .395], step=[0, .23, 0], things=["dust", "keys"], lines=["Dust, lying in the shape of a small box.", "Keys. One of them is for a door that was papered over."]),
    S("bedside_book", "book", -9.22, 14.55, 165, y=.71, prompt="Read the bedside book", size=[.2, .05, .26], hop=0, page="bedside", page_after="bedside_after adelaide", noise="page"),
    candle("bedside_candle", -6.72, 14.64, .71, shines=True, height=.13),
    S("chamber_pot", "pot", -7.0, 13.25, 30, prompt="Look under the bed", size=[.32, .2, .3], hop=.01, noise="hotel_china", noise_db=-16, lines=["A chamber pot. Nobody uses it. Nobody is quite firm about this.", "The lid is on. Leave the lid on."]),
    bracket("bracket_west", -11.925, 12.15, 90), bracket("bracket_east", -4.075, 10.2, -90, shines=True, energy=.7),
    S("silhouettes", "silhouettes", -11.915, 9.35, 90, y=1.75, prompt="Look at the profiles", size=[1.2, .5, .08], hop=0, noise="", lines=["Three ladies in profile. Adelaide, Constance, and one with no name on the plate.", "The third one used to face the other way."]),
    S("web_1", "cobweb", -11.9, 7.6, 0, y=3.1), S("web_2", "cobweb", -4.1, 14.82, 180, y=3.1),
]
guest = [
    S("iron_bed", "iron_bed", 8, 13.72, 180, width=1.4, top=.6, cover="haunted_velvet_green"),
    S("guest_table", "nightstand", 6.93, 14.8, 180, size=[.38, .2, .34], first=[0, .295, .395], step=[0, .23, 0], things=["candles", "watch"], lines=["Candles. Enough for one night, if it is the usual length.", "Somebody's watch. It stopped at three."]),
    candle("guest_candle", 6.84, 14.66, .71, shines=True, height=.11), S("guest_glass", "tumbler", 7.04, 14.68, 0, y=.71, prompt="Drink the water", size=[.09, .12, .09], hop=.12, noise="slurp", noise_db=-18, lines=["Water. It is very cold, and the glass is still full.", "Still full."]),
    S("guest_bell", "handbell", 7.03, 14.5, 0, y=.71, prompt="Ring the bell", size=[.1, .14, .1], hop=.05, noise="hotel_lib_bell", lines=["You ring. A long way off, somebody rings back, to say they heard.", "They heard."]),
    S("slippers", "slippers", 7.05, 13.4, 90),
    S("guest_desk", "desk", 4.12, 11.35, 90), S("guest_chair", "chair", 4.95, 11.35, -90), S("guest_book", "guest_book", 4.36, 11.35, 90, y=.85),
    P(A + "rules_card", "document", 4.09, 9.75, 90, y=1.62, text="haunted_sleep/rules", standing=True, fixed=True),
    *[S(f"turned_{i + 1}", "portrait", 11.92, z, -90, y=1.9, width=w, height=h, turned=True, title=t, **k) for i, (z, w, h, t, k) in enumerate((
        (10.1, .44, .55, "Capt. Strake. Do not let him watch the bed.", dict(texture="res://art/pictures/haunted/sleep_guest_captain.jpg", lines=["Colonel Strake, retired. He stayed until 3:01.", "He looks as if he heard something behind you."])),
        (10.78, .42, .565, "Miss Lunt and the dog. The dog died first.", dict(texture="res://art/pictures/haunted/sleep_guest_dog.jpg", lines=["Miss Ida Lunt, with her dog. The dog is looking at the door.", "The dog is still looking at the door."])),
        (11.45, .5, .4, "Mr. Dell. Insured.", dict(texture="res://art/pictures/haunted/sleep_guest_scott.jpg", lines=["Mr. Dell, of the insurance company. He had a policy for this.", "It did not pay."])),
        (12.12, .42, .525, "The next one.", dict(mirror=True, lines=["It is a mirror. The plate says: The Next One."]))))],
    S("guest_drawers", "drawers", 11.88, 11.1, -90, size=[1.02, .245, .38], first=[0, .24, .455], step=[0, .257, 0], things=["linen", "bones", "dust"], lines=["Your things, folded. You did not bring any things.", "Dominoes. A game is laid out, and it is your turn.", "Empty. It was full when you came in. You are almost sure."]),
    S("phonograph_stand", "cabinet", 8, 7.6), S("phonograph", "phonograph", 8, 7.82, y=.78),
    S("washstand", "washstand", 11.88, 8.9, -90), S("rocker", "rocking_chair", 9.95, 9.2, 20),
    S("luggage_rack", "luggage_rack", 8, 12.15, 180), S("suitcase", "suitcase", 8, 12.15, 180, y=.452),
    S("wall_faces", "wall_faces", 4.082, 13.2, 90, y=2.05), S("guest_rug", "rug_green", 8, 10.55),
    *[S(f"drapes_{i}", "drapes", x, z, yaw, width=1.62, material="#38472f r0.95") for i, x, z, yaw in ((5, 6.4, 7.575, 0), (6, 9.6, 7.575, 0), (7, 6, 14.85, 180), (8, 10, 14.85, 180))],
    bracket("bracket_guest_west", 4.075, 10.3, 90, shines=True, energy=.7), bracket("bracket_guest_east", 11.925, 9.6, -90),
    S("portrait_reader", "portrait", 8, 7.58, y=2.15, texture="res://art/pictures/haunted/sleep_guest_reader.jpg", width=.5, height=.625, title="Miss Vane. Still here.", lines=["Arrived in 1893, for one night. There is no line for her leaving.", "She looks well rested. It is the rest that did it."]),
    S("web_6", "cobweb", 4.1, 14.82, 90, y=3.1),
    S("web_3", "cobweb", 11.9, 7.6, -90, y=3.1),
]
THREAD = [3.05, .5, -.02, 2.9, .3, .5, 2.7, .006, .75, 2.2, .003, 1.1, 1.5, .003, 1.05, .7, .003, 1.35, -.3, .003, 1.25, -1.2, .003, 1.6, -2.0, .003, 1.9, -2.7, .006, 2.35, -2.9, .3, 2.45, -3.08, .75, 2.5]
sewing = [
    S("cutting_table", "cutting_table", 16.2, .1), S("order_book", "book", 15.32, .43, 15, y=.902, prompt="Read the order book", size=[.2, .05, .26], hop=0, page="orders", noise="page"),
    S("pendant", "pendant", 16.2, .1, y=3.1), S("scraps", "scraps", 16.3, 1.2),
    S("treadle", "treadle", 19.84, 0, -90), S("treadle_stool", "stool", 19.0, 0, -90),
    S("spinning_wheel", "spinning_wheel", 17.3, 4.15, 65), S("cheval_glass", "cheval_glass", 19.3, 4.2, -135),
    S("button_cabinet", "button_cabinet", 12.1, -1.95, 90), S("bolts", "bolts", 12.1, .35, 90),
    S("sampler", "sampler", 12.65, 2.6, 90), S("sampler_chair", "chair", 13.45, 2.6, -90),
    *[S(f"form_{i + 1}", "dress_form", x, z, yaw, look=look, **k) for i, (x, z, yaw, look, k) in enumerate(((17.35, -4.25, -8, 1, {}), (18.25, -4.05, -20, 0, {}), (19.2, -4.2, -38, 2, {}), (19.35, -3.1, -70, 0, dict(hollow=True))))],
    S("gown_rail", "gown_rail", 15.85, -4.55), S("ironing", "ironing", 15.6, 4.9, 180), S("goose_iron", "goose", 15.18, 4.68, 150, y=.88, prompt="Lift the flat iron", size=[.14, .16, .24], hop=.09, noise="thud", noise_db=-16, lines=["Nine pounds, and still hot. The stove went out in 1919.", "Still hot. It presses very sharp creases in very quiet people."]),
    S("patterns", "patterns", 19.84, -1.75, -90, y=1.15, prompt="Look at the patterns", size=[1.2, 1.0, .05], hop=0, noise="rustle", noise_db=-18, lines=["Front, back, sleeve. There is a piece here for a third arm. It has been used.", "All cut to one size, then taken in."]),
    S("red_thread", "red_thread", 16.2, .1, path=THREAD, pull_at=[2.2, 0, 1.1]),
    *[S(f"drapes_{i}", "drapes", x, z, yaw, width=1.55, material="#4a463c r1") for i, x, z, yaw in ((9, 19.85, 0, -90),)],
    S("drapes_10", "drapes", 12.075, 3.2, 90, width=1.62, material="#4a463c r1"),
    bracket("bracket_sewing", 17.9, 4.925, 180), bracket("bracket_buttons", 12.075, -.75, 90, shines=True, energy=.7),
    candle("sewing_candle", 19.55, .42, .762, height=.1),
    S("spools", "spools", 19.92, 2.35, -90, y=1.25, prompt="Look over the thread", size=[1.05, .66, .12], hop=0, noise=A_NOISE + "thread", noise_db=-14, lines=["Black, blacker, widow's gray, second-year lilac. And one red.", "The red one is a little emptier than it was."]),
    S("bonnets", "bonnets", 14.75, -4.925, 0, y=1.75, prompt="Try on a bonnet", size=[1.5, .5, .2], hop=0, noise="rustle", noise_db=-16, lines=["It fits. They were all made to fit whoever was next.", "Three bonnets and four pegs. Somebody is out."]),
    S("rag_rug", "rag_rug", 14.1, 2.6, 90),
    S("web_4", "cobweb", 19.8, -4.9, -90, y=2.9),
]
linen = [
    S("shelves_1", "shelves_a", -11.92, -3.55, 90), S("shelves_2", "shelves_b", -11.92, -1.45, 90), S("shelves_3", "shelves_c", -8.08, -3.55, -90), S("shelves_4", "shelves_d", -8.08, -1.45, -90),
    S("breathing_stack", "breathing_stack", -11.69, -2.15, 90, y=.95), S("linen_stack", "linen_stack", -8.31, -2.15, -90, y=.95),
    S("polite_ghost", "polite_ghost", -9.0, .72, 190), S("chute", "chute", -10.7, 1.2, 180), S("linen_steps", "steps", -11.5, .35, 90),
    S("string_light", "string_light", -10, -1.6, y=2.8), S("mothballs", "mothballs", -8.31, -.75, 0, y=1.37, prompt="Open the mothballs", size=[.14, .2, .14], hop=.01, noise="clink", noise_db=-14, lines=["Mothballs. Several have been nibbled.", "The moths have been at them. They seem to have acquired the taste."]),
    P(A + "linen_list", "document", -8.75, -4.92, 0, y=1.55, text="haunted_sleep/linen_list", standing=True, fixed=True),
    S("web_5", "cobweb", -11.9, -4.9, 0, y=2.65),
]
PLACED = on(UP, *mistress, *guest, *sewing, *linen)

GAS, COALS, DUSK = "#ffb469", "#ff8a48", "#7f93c4"
def glow(id, x, z, y, e=.4, r=5.5, c=GAS): return Lt(A + id, x, z, y, size=(.2, .2), e=e, r=r, c=c, panel=False)


LIGHTS = on(UP,
    glow("fire_glow", -8, 8.5, .6, .5, 5, COALS), glow("east_glow", -4.5, 10.2, 1.95, .42), glow("west_glow", -11.5, 12.1, 1.95, .34), glow("mantel_glow", -8, 8.2, 1.7, .22, 4), glow("bed_glow", -6.7, 14.2, 1.1, .26, 3.6), glow("mistress_dusk", -6, 13.6, 1.9, .16, 5, DUSK),
    glow("guest_west_glow", 4.5, 10.3, 1.95, .42), glow("guest_east_glow", 11.5, 9.7, 1.95, .34), glow("guest_bed_glow", 6.9, 14.1, 1.1, .26, 3.6), glow("guest_dusk", 9.6, 8.4, 1.9, .18, 5, DUSK),
    glow("table_glow", 16.2, .1, 2.0, .6, 7), glow("button_glow", 12.5, -.8, 1.95, .34, 5), glow("sewing_south_glow", 17.9, 4.4, 1.95, .34, 5), glow("sewing_dusk", 18.8, -1.2, 1.9, .2, 5, DUSK),
    glow("linen_glow", -10, -1.6, 2.1, .5, 5))

VIEWS = [
    {"name": "haunted_mistress", "level": 67, "at": [-4.6, 1.67, 9.2], "yaw": 118, "pitch": -6},
    {"name": "haunted_mistress_fire", "level": 67, "at": [-8.4, 1.67, 12.0], "yaw": -8, "pitch": -4},
    {"name": "haunted_guest", "level": 67, "at": [4.6, 1.67, 8.5], "yaw": -142, "pitch": -8},
    {"name": "haunted_sewing", "level": 67, "at": [13.2, 1.67, 4.2], "yaw": -48, "pitch": -8},
    {"name": "haunted_linen", "level": 67, "at": [-10, 1.67, -4.6], "yaw": 180, "pitch": -6},
]
