"""The séance parlor and the music room of the Merrow House.

Scripts are in game/props/haunted/parlor/, words in data/haunted_parlor.json, and the
pictures and sounds are made by tools/assets/haunted_parlor.py and tools/audio/haunted_parlor.py.
"""
import math

from floor_kit import *

WOOD, BRASS, IRON, PLUM, GREEN, BLACK = "haunted_wood", "haunted_brass", "haunted_iron", "haunted_velvet_plum", "haunted_velvet_green", "haunted_velvet_black"
JET, SLATE = "#141217 r0.2", "#1d1b22 r0.35"
S = "haunted/parlor/"

# A turned leg, as (radius, height) for a leg 1 tall.
TURNED = [(.55, 0), (.75, .015), (.75, .04), (.4, .075), (.5, .1), (.72, .3), (.9, .5), (.95, .62), (.6, .7), (.5, .72), (.95, .745), (.95, .765), (.55, .79), (.9, .82), (1, .84), (1, 1)]


def leg(x, z, tall, r, y=0.0, mat=WOOD, sides=10): return lathe([[a * r, c * tall] for a, c in TURNED], x, y, z, mat, sides=sides)
def turned(pts, x, y, z, mat, sides=20): return lathe(pts, x, y, z, mat, sides=sides)
def ring(r, thick, x, y, z, mat, n=24, sides=6, squash=1.0): return tube([[r * math.cos(math.tau * i / n), 0.0, r * squash * math.sin(math.tau * i / n)] for i in range(n + 1)], thick, mat, x, y, z, sides=sides)


def bow(points, n=6):
    """A smooth path through a few points."""
    p = [points[0], *points, points[-1]]
    out = []
    for a, b_, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append([.5 * (2 * b_[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b_[k] + 4 * c[k] - d[k]) * t * t + (3 * b_[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in range(3)])
    return out + [points[-1]]


def chair():
    """A balloon-back chair. It faces +Z."""
    parts = [b(.45, .07, .43, 0, .405, .01, PLUM, r=.033), b(.46, .045, .44, 0, .375, .01, WOOD, r=.012)]
    parts += [leg(x, .2, .385, .024, sides=8) for x in (-.19, .19)]
    parts += [tube(bow([[x, 0, -.27], [x * .98, .2, -.215], [x, .4, -.19]], 3), .017, WOOD, sides=6) for x in (-.18, .18)]
    hoop = bow([[-.17, .4, -.19], [-.155, .52, -.205], [-.205, .74, -.24], [-.14, .92, -.275], [0, .965, -.285], [.14, .92, -.275], [.205, .74, -.24], [.155, .52, -.205], [.17, .4, -.19]], 4)
    parts += [tube(hoop, .017, WOOD, sides=6), tube(bow([[-.165, .6, -.215], [-.06, .645, -.232], [0, .62, -.228], [.06, .645, -.232], [.165, .6, -.215]], 3), .012, WOOD, sides=6)]
    parts += [sph(.075, .05, .03, 0, .945, -.283, WOOD, sides=10), hit(.44, .43, .42, 0, 0, 0), hit(.4, .5, .05, 0, .45, -.24)]
    return prop(parts, merge=True, seats=[{"at": [0, .475, .02], "size": [.48, 1.0, .5]}])


def sofa():
    """A camel-backed sofa with buttoned velvet. It faces +Z and its back is at z = -0.42."""
    parts = [b(1.94, .1, .74, 0, .2, -.02, WOOD, r=.02), b(1.6, .03, .02, 0, .185, .35, WOOD, r=.008)]
    for x in (-.54, 0, .54): parts.append(b(.535, .15, .64, x, .3, .03, PLUM, r=.06))
    back = bow([[-.86, .3, 0], [-.86, .72, 0], [-.6, .84, 0], [-.3, .93, 0], [0, 1.0, 0], [.3, .93, 0], [.6, .84, 0], [.86, .72, 0], [.86, .3, 0]], 5)
    parts.append(prism([[x, y - .3] for x, y, _ in back], .13, 0, .3, -.3, PLUM))
    parts.append(tube([[x, y, -.25] for x, y, _ in back[4:-4]], .026, WOOD, sides=8))
    parts += [sph(.16, .09, .05, 0, .985, -.24, WOOD, sides=12), sph(.07, .07, .05, -.1, .965, -.24, WOOD, sides=10), sph(.07, .07, .05, .1, .965, -.24, WOOD, sides=10)]
    for row, y in enumerate((.58, .72, .85)):
        for i in range(-4 + row, 5 - row):
            x = i * .19 + (.095 if row % 2 else 0)
            if abs(x) < .8 - row * .17: parts.append(sph(.024, .024, .014, x, y - .012, -.236, WOOD, sides=8))
    for k in (-1, 1):
        parts += [b(.14, .3, .62, k * .87, .28, -.02, PLUM, r=.05), tube([[k * .88, .6, -.3], [k * .88, .6, .3]], .075, PLUM, sides=14)]
        parts += [turned([[0, 0], [.05, .004], [.06, .016], [.04, .026], [0, .03]], k * .88, .6, .3, WOOD).copy() | {"turn": [90, 0, 0], "at": [rn(k * .88), .5925, .315]}]
        parts += [leg(k * .86, .3, .2, .034), leg(k * .86, -.32, .2, .034)]
        parts.append(hit(.2, .66, .72, k * .87, 0, 0))
    parts += [leg(0, .3, .2, .034), hit(1.7, .42, .72, 0, 0, 0), hit(1.8, .9, .14, 0, 0, -.32)]
    return prop(parts, merge=True, seats=[{"at": [x, .45, .06], "size": [.52, .95, .6]} for x in (-.54, 0, .54)])


def small_table(r=.26, h=.7, top=WOOD):
    parts = [turned([[0, h - .03], [r - .03, h - .03], [r, h - .018], [r - .004, h - .006], [r - .012, h], [0, h]], 0, 0, 0, top, sides=28)]
    parts.append(turned([[0, .16], [.03, .16], [.045, .2], [.024, .24], [.03, .3], [.045, .4], [.024, .5], [.03, .54], [.018, .58], [.05, h - .03]], 0, 0, 0, WOOD, sides=14))
    for i in range(3):
        a = math.tau * i / 3 + .5
        parts.append(tube(bow([[math.cos(a) * d, y, math.sin(a) * d] for d, y in ((.02, .2), (.12, .19), (.19, .06), (.25, .025))], 4), .016, WOOD, sides=7))
    return parts + [hit(r * 1.6, h, r * 1.6, 0, 0, 0)]


def fireplace():
    """Black marble with a mirror over it. The origin is on the wall."""
    p = [s(2.0, .045, .95, 0, 0, .475, SLATE, r=.01)]
    for k in (-1, 1):
        p += [s(.42, 1.08, .34, k * .72, .045, .17, JET), b(.26, .72, .03, k * .72, .2, .345, JET, r=.01), b(.46, .16, .38, k * .72, .045, .19, JET, r=.012), b(.46, .06, .39, k * .72, .98, .19, JET, r=.012)]
        p += [tube(bow([[k * .63, 1.12, .3], [k * .63, 1.0, .41], [k * .63, .92, .37]], 4), .03, JET, sides=8), tube(bow([[k * .81, 1.12, .3], [k * .81, 1.0, .41], [k * .81, .92, .37]], 4), .03, JET, sides=8)]
        p += [b(.11, .72, .3, k * .455, .045, .16, "haunted_tile"), b(.02, .7, .02, k * .395, .045, .335, BRASS)]
        p += [leg(k * .3, .5, .24, .022, .045, BRASS), sph(.05, .05, .05, k * .3, .3, .5, BRASS, sides=12)] # Andirons.
        p += [b(.09, 1.36, .07, k * .72, 1.27, .055, WOOD, r=.012), sph(.12, .12, .1, k * .72, 2.62, .06, WOOD, sides=14)]
    p += [s(1.04, .32, .34, 0, .8, .17, JET), b(.78, .02, .02, 0, .745, .335, BRASS), s(.82, .72, .05, 0, .045, .025, "#0c0a09 r1"), b(.8, .03, .3, 0, .045, .16, "#0c0a09 r1")]
    lily = [[0, 0], [.03, .05], [.1, .07], [.05, .1], [.035, .16], [0, .1], [-.035, .16], [-.05, .1], [-.1, .07], [-.03, .05]]
    p += [prism([[x * .8, y * .8] for x, y in lily], .02, 0, .885, .343, SLATE)]
    for i in range(7): p.append(tube([[(i - 3) * .09, .2, .36], [(i - 3) * .09, .13, .4], [(i - 3) * .09, .13, .1]], .009, IRON, sides=6))
    p += [tube([[-.32, .24, .37], [.32, .24, .37]], .011, IRON, sides=6), tube([[-.32, .19, .37], [.32, .19, .37]], .009, IRON, sides=6)]
    p += [s(1.96, .05, .48, 0, 1.17, .24, JET, r=.012), b(1.86, .045, .42, 0, 1.13, .21, JET, r=.01)]
    # The mirror leans on the shelf, gone dark at the edges.
    p += [b(1.36, 1.24, .02, 0, 1.3, .03, "#39424a r0.09 m0.95"), b(1.52, .1, .08, 0, 1.22, .055, WOOD, r=.012)]
    crown = bow([[-.8, 0, 0], [-.6, .1, 0], [-.3, .13, 0], [0, .27, 0], [.3, .13, 0], [.6, .1, 0], [.8, 0, 0]], 5)
    p += [prism([[x, y] for x, y, _ in crown], .06, 0, 2.52, .05, WOOD), tube([[x, 2.52 + y, .085] for x, y, _ in crown], .013, BRASS, sides=6)]
    p += [prism([[x * 1.1, y * .9] for x, y in lily], .025, 0, 2.55, .09, BRASS)]
    # Poker, tongs and shovel.
    p += [cyl(.18, .02, 1.18, 0, .35, BRASS), tube([[1.18, 0, .35], [1.18, .72, .35]], .008, BRASS), ring(.05, .005, 1.18, .62, .35, BRASS, 16)]
    for i, end in enumerate((0.0, .03, .045)):
        a = i * 2.1; x, z = 1.18 + .055 * math.cos(a), .35 + .055 * math.sin(a)
        p += [tube([[x, .1, z], [x, .66, z]], .005, IRON, sides=6), sph(.025, .035, .025, x, .66, z, BRASS, sides=8)] + ([b(end * 2, .09, .008, x, .05, z, IRON)] if end else [])
    return prop(p, merge=True, script=S + "parlor_fire")


def cabinet():
    """The medium's cabinet, open at the front, with a chair in it."""
    W, D, H = 1.46, .8, 2.2
    p = [s(W, .1, D, 0, 0, 0, WOOD, r=.01), s(W, H, .04, 0, .1, -.37, WOOD), b(W - .1, H - .1, .01, 0, .12, -.343, BLACK), s(W, .05, D, 0, H + .1, 0, WOOD)]
    for k in (-1, 1):
        p += [s(.04, H, D - .04, k * (W / 2 - .02), .1, 0, WOOD), b(.075, H, .075, k * (W / 2 - .037), .1, .365, WOOD, r=.012), b(.09, .12, .09, k * (W / 2 - .042), .1, .365, WOOD, r=.01), b(.09, .07, .09, k * (W / 2 - .042), H - .02, .365, WOOD, r=.01)]
        p += [b(.012, .86, .5, k * (W / 2 + .003), y, 0, WOOD, r=.004) for y in (.28, 1.25)]
        p.append(sph(.1, .13, .1, k * (W / 2 - .05), H + .22, .33, WOOD, sides=14))
    p += [b(W - .1, .13, .04, 0, H - .03, .36, WOOD, r=.008), b(W + .06, .05, D + .05, 0, H + .15, .01, WOOD, r=.014), b(W + .02, .03, D + .02, 0, H + .12, .01, BRASS)]
    moth = [[0, 0], [.03, -.06], [.09, -.1], [.09, -.02], [.2, .06], [.17, .12], [.05, .09], [0, .05], [-.05, .09], [-.17, .12], [-.2, .06], [-.09, -.02], [-.09, -.1], [-.03, -.06]]
    p += [prism([[x * 1.3, (y + .1) * 1.3] for x, y in moth], .03, 0, H + .15, .39, BRASS), tube([[-W / 2 + .06, H - .05, .36], [W / 2 - .06, H - .05, .36]], .012, BRASS)]
    # Her chair, a cushion, and the ropes she was tied with, neatly undone.
    p += [b(.42, .05, .4, -.3, .5, -.08, WOOD, r=.012), b(.4, .05, .38, -.3, .545, -.08, GREEN, r=.022), b(.4, .06, .03, -.3, 1.05, -.27, WOOD, r=.012), b(.36, .32, .025, -.3, .7, -.27, GREEN, r=.012)]
    p += [leg(-.3 + x, -.08 + z, .4, .02, .1, sides=8) for x in (-.17, .17) for z in (-.16, .16)] + [b(.035, .56, .03, -.3 + x, .55, -.27, WOOD, r=.01) for x in (-.18, .18)]
    p += [ring(.09 - .012 * i, .009, .3, .115 + .015 * i, .12, "#a08a5c r0.95", 20) for i in range(4)] + [tube(bow([[.3, .12, .2], [.12, .11, .24], [.02, .11, .16], [-.1, .11, .22]], 5), .009, "#a08a5c r0.95", sides=6)]
    p += [turned([[.02, 0], [.05, .015], [.055, .05], [.048, .05], [.04, .02], [0, .012]], W / 2 - .3, H + .175, .1, BRASS)]
    return prop(p, merge=True, script=S + "trick_cabinet", seats=[{"at": [-.3, .6, -.05], "size": [.44, 1.1, .4]}])


def ball_stand():
    p = [turned([[0, .82], [.1, .82], [.13, .835], [.13, .85], [.105, .862], [.07, .87], [0, .87]], 0, 0, 0, WOOD, sides=28), turned([[0, .1], [.03, .1], [.05, .16], [.025, .22], [.035, .4], [.05, .52], [.03, .6], [.022, .7], [.045, .78], [.09, .82]], 0, 0, 0, WOOD, sides=16)]
    for i in range(3):
        a = math.tau * i / 3 + .52; c, q = math.cos(a), math.sin(a)
        p.append(tube(bow([[c * d, y, q * d] for d, y in ((.02, .2), (.12, .19), (.2, .07), (.27, .03))], 4), .017, WOOD, sides=8))
        p.append(tube(bow([[c * d, y, q * d] for d, y in ((.06, .865), (.1, .89), (.105, .94), (.088, .965))], 4), .009, BRASS, sides=8))
        p.append(sph(.02, .02, .02, c * .27, .012, q * .27, BRASS, sides=8))
    p.append(turned([[0, .87], [.085, .87], [.1, .885], [.085, .9], [.05, .898], [0, .895]], 0, 0, 0, PLUM, sides=24))
    return prop(p + [hit(.26, .87, .26, 0, 0, 0)], merge=True, script=S + "crystal_ball")


def tarot_table():
    p = small_table(.47, .725) + [turned([[0, .726], [.47, .726], [.478, .72], [.49, .6], [.486, .6], [.474, .72]], 0, 0, 0, PLUM, sides=36), ring(.489, .008, 0, .598, 0, BRASS, 36)]
    p.append(turned([[0, .729], [.36, .729], [.36, .7275]], 0, 0, 0, BLACK, sides=36))
    for i in range(36):
        a = math.tau * i / 36
        p.append(cyl(.007, .05, .489 * math.cos(a), .55, .489 * math.sin(a), BRASS))
    return prop(p, merge=True, script=S + "tarot")


def lantern_table():
    p = [b(.5, .035, .62, 0, .715, 0, WOOD, r=.01), b(.44, .1, .54, 0, .62, 0, WOOD), hit(.48, .75, .6, 0, 0, 0)] + [leg(x, z, .62, .026) for x in (-.2, .2) for z in (-.26, .26)]
    TIN, y = "#23242a r0.35 m0.6", .75
    p += [b(.2, .02, .34, 0, y, -.04, BRASS, r=.006), b(.18, .25, .2, 0, y + .03, -.07, TIN, r=.012), b(.2, .015, .22, 0, y + .28, -.07, BRASS, r=.005), b(.006, .09, .07, .092, y + .19, -.06, "#ffb050 g0.7 r0.4")]
    p += [turned([[.055, 0], [.055, .09], [.075, .1], [.05, .14], [.05, .17], [.085, .18], [.02, .23], [0, .23]], 0, y + .29, -.07, TIN)]
    p += [turned([[0, 0], [.06, 0], [.06, .06], [.068, .065], [.068, .075], [.045, .08], [.045, .14], [.053, .145], [.053, .17], [.04, .17], [.036, .13], [0, .125]], 0, y + .24, .035, BRASS) | {"turn": [90, 0, 0], "at": [0, .905, .12]}]
    p += [b(.3, .11, .1, .0, .775, -.24, WOOD, r=.006)] + [b(.012, .09, .08, -.12 + i * .03, .8, -.24, "#3a2a20 r0.6") for i in range(5)]
    return prop(p, merge=True, script=S + "magic_lantern")


def screen():
    """A cloth screen on a roller. The origin is on the wall."""
    p = [cyl(.06, 1.7, 0, 1.62, .06, WOOD, turn=[0, 0, 90]), b(1.56, 1.58, .004, 0, .94, .05, "#ded4bd r0.95"), cyl(.028, 1.62, 0, .13, .05, WOOD, turn=[0, 0, 90])]
    p += [tube(bow([[0, .93, .05], [.02, .86, .05], [0, .8, .05]], 4), .004, BRASS), sph(.03, .04, .03, 0, .77, .05, BRASS, sides=8)]
    p += [b(.04, .1, .08, k * .82, 2.42, .04, BRASS, r=.006) for k in (-1, 1)]
    return prop(p, merge=True)


def jewel_case():
    p = [b(1.04, .05, .56, 0, .74, 0, WOOD, r=.012), b(.98, .06, .5, 0, .68, 0, WOOD, r=.008), b(.93, .02, .45, 0, .84, 0, PLUM, r=.008), b(1.0, .05, .52, 0, .79, 0, WOOD)]
    p += [leg(x, z, .69, .03) for x in (-.45, .45) for z in (-.2, .2)] + [tube([[-.45, .12, -.2], [.45, .12, .2]], .01, WOOD), tube([[.45, .12, -.2], [-.45, .12, .2]], .01, WOOD)]
    for z in (-.25, .25): p += [b(1.0, .014, .014, 0, y, z, BRASS) for y in (.84, .985)]
    for x in (-.493, .493): p += [b(.014, .014, .5, x, y, 0, BRASS) for y in (.84, .985)] + [b(.014, .15, .014, x, .84, z, BRASS) for z in (-.25, .25)]
    glass = "#dcecec r0.04 a0.08"
    p += [b(.98, .004, .5, 0, .99, 0, glass), b(.98, .14, .003, 0, .85, .25, glass), b(.98, .14, .003, 0, .85, -.25, glass), hit(1.02, .99, .54, 0, 0, 0)]
    return prop(p, merge=True, script=S + "jewel_case")


def flower(x, y, z, r, mat, lean, turn):
    """A wax lily opening toward +Z, tilted."""
    cup = [[0, 0], [.2 * r, .1 * r], [.35 * r, .6 * r], [.75 * r, 1.15 * r], [r, 1.2 * r], [.6 * r, .95 * r], [.25 * r, .5 * r], [0, .2 * r]]
    return [turned(cup, x, y, z, mat, sides=6) | {"turn": [lean, turn, 0]}, sph(.12 * r, .8 * r, .12 * r, x, y + .55 * r, z, BRASS, sides=6)]


def dome():
    p = [turned([[0, 0], [.13, 0], [.135, .012], [.125, .022], [.12, .034], [0, .036]], 0, 0, 0, JET, sides=32), turned([[0, 0], [.03, 0], [.045, .03], [.04, .07], [.028, .085], [.034, .095], [0, .09]], 0, .036, 0, "#d9d2c0 r0.2")]
    for i, (x, z, y, r) in enumerate(((0, 0, .235, .036), (.045, .015, .19, .03), (-.045, .01, .2, .032), (.01, .05, .165, .028), (-.02, -.045, .215, .03), (.04, -.035, .225, .026), (-.055, .045, .15, .022))):
        p.append(tube(bow([[0, .12, 0], [x * .4, .14, z * .4], [x, y, z]], 4), .0022, "#41573a r0.5", sides=5))
        p += flower(x, y - .005, z, r, ("#efe6d2 r0.3", "#e8d8c8 r0.3", "#d9b9bb r0.3")[i % 3], -z * 500, 0)
        p.append(sph(.012, .002, .05, x * 1.25, y - .05, z * 1.25, "#41573a r0.5", sides=8))
    return prop(p, merge=True, script=S + "glass_dome")


def wreath():
    """Flowers and leaves worked in hair, in a deep frame. The origin is its middle, on the wall."""
    p = [b(.62, .72, .05, 0, -.36, .025, "#a89a7c r0.95"), b(.6, .7, .003, 0, -.35, .098, "#dcecec r0.04 a0.07")]
    for k in (-1, 1): p += [b(.07, .82, .11, k * .33, -.41, .055, WOOD, r=.02), b(.73, .07, .11, 0, .34 if k > 0 else -.41, .055, WOOD, r=.02), b(.012, .7, .012, k * .292, -.35, .1, BRASS), b(.6, .012, .012, 0, .338 if k > 0 else -.35, .1, BRASS)]
    HAIR = ("#4a2c16 r0.5", "#8a6a3c r0.5", "#1c1410 r0.5", "#a8a096 r0.5", "#6a2c14 r0.5")
    for i in range(15): # A horseshoe, left open at the top as the custom was.
        a = math.radians(120 + i * 300 / 14); x, y = .19 * math.cos(a), .225 * math.sin(a); mat = HAIR[(i * 2) % 5]
        for petal in range(10): # Two rounds of loops, one inside the other.
            size = (.033 + .014 * (i % 3 == 0)) * (1 if petal % 2 else .62)
            q = math.tau * petal / 10 + i; ox, oy = math.cos(q), math.sin(q)
            p.append(tube(bow([[x, y, .06], [x + size * (ox - .5 * oy) * .8, y + size * (oy + .5 * ox) * .8, .075], [x + size * 1.3 * ox, y + size * 1.3 * oy, .08], [x + size * (ox + .5 * oy) * .8, y + size * (oy - .5 * ox) * .8, .075], [x, y, .06]], 3), .0031, mat, sides=4))
        p.append(sph(.012, .012, .012, x, y - .006, .076, "#d8cdb8 r0.3", sides=6))
        p.append(tube(bow([[x * .82, y * .82, .058], [x * .68 + .01, y * .7, .068], [x * .6, y * .62 + .01, .064]], 3), .0032, HAIR[(i + 1) % 5], sides=4))
        for k in (-1, 1): p.append(sph(.034, .016, .006, x * 1.16 + .012 * k, y * 1.14 + .008 * k, .06, HAIR[(i + 2 + k) % 5], sides=8))
    return prop(p, merge=True)


def vase():
    p = [turned([[0, 0], [.05, 0], [.055, .01], [.045, .03], [.085, .12], [.09, .19], [.055, .27], [.04, .3], [.055, .325], [.05, .325], [.034, .3], [0, .28]], 0, 0, 0, "#23303e r0.15", sides=24)]
    for i in range(9):
        a, r = i * 2.4, .05 + .012 * i; tip = [math.cos(a) * r * 1.6, .62 + .03 * (i % 4), math.sin(a) * r * 1.6]
        p += [tube(bow([[0, .3, 0], [math.cos(a) * r * .5, .46, math.sin(a) * r * .5], tip], 4), .002, "#5c4e34 r0.9", sides=4), sph(.03, .045, .03, tip[0], tip[1] - .02, tip[2], ("#6a3c34 r0.9", "#8a7450 r0.9", "#4a3040 r0.9")[i % 3], sides=7)]
        p += [sph(.03, .003, .012, tip[0] * .7, tip[1] - .1, tip[2] * .7, "#6a5e40 r0.9", sides=6)]
    return prop(p, merge=True)


def rug(w, d, name):
    p = [b(w, .008, d, 0, 0, 0, "#2a2226 r1")]
    for i in range(int(d / .03)):
        for k in (-1, 1): p.append(b(.06, .003, .008, k * (w / 2 + .028), .002, -d / 2 + .02 + i * .03, "#a8946c r1"))
    return prop(p, merge=True, script=S + "rug")


def music_stand():
    p = [turned([[0, .3], [.02, .3], [.016, .5], [.022, .7], [.012, .75], [.012, 1.05], [.02, 1.08], [0, 1.09]], 0, 0, 0, BRASS, sides=10)]
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 6
        p.append(tube(bow([[0, .33, 0], [math.cos(a) * .1, .28, math.sin(a) * .1], [math.cos(a) * .22, .02, math.sin(a) * .22]], 4), .009, BRASS, sides=6))
    # A lyre holds the page.
    for k in (-1, 1): p.append(tube(bow([[0, 1.0, .02], [k * .13, 1.03, .015], [k * .17, 1.16, -.015], [k * .11, 1.27, -.045], [k * .16, 1.33, -.06]], 5), .008, BRASS, sides=6))
    p += [b(.44, .012, .05, 0, 1.045, .045, BRASS, r=.004), hit(.12, 1.1, .12, 0, 0, 0)]
    p += [tube([[x, 1.04, .015], [x, 1.3, -.05]], .003, BRASS, sides=4) for x in (-.05, 0, .05)]
    return prop(p, merge=True)


def harp():
    G = "#a8843c r0.32 m0.85"
    p = [turned([[0, 0], [.06, 0], [.066, .02], [.05, .05], [.04, .08], [.03, .12], [.028, 1.4], [.04, 1.44], [.046, 1.5], [.034, 1.54], [.03, 1.6], [0, 1.62]], -.42, .1, 0, G)]
    p += [tube([[-.42 + .03 * math.cos(t * .5), .22 + t * .02, .03 * math.sin(t * .5)] for t in range(64)], .004, G, sides=5)]
    base = bow([[-.32, .1, 0], [-.3, .27, 0], [.42, 1.1, 0], [.47, 1.13, 0]], 6)
    p += [prism([[-.36, .22], [.4, 1.05], [.47, 1.1], [.52, 1.0], [-.2, .12], [-.4, .1]], .16, 0, 0, 0, "#6a3a1c r0.3"), prism([[-.33, .285], [.385, 1.06], [.4, 1.045], [-.315, .27]], .11, 0, 0, 0, "#c89a5c r0.35")]
    neck = bow([[-.42, 1.68, 0], [-.3, 1.73, 0], [-.1, 1.58, 0], [.12, 1.44, 0], [.3, 1.46, 0], [.43, 1.36, 0], [.48, 1.1, 0]], 6)
    p += [tube(neck, .036, G, sides=10), sph(.13, .13, .1, -.42, 1.68, 0, G, sides=16), turned([[0, 0], [.05, 0], [.055, .03], [.03, .06], [.035, .08], [0, .11]], -.42, 1.78, 0, G)]
    p += [s(.62, .1, .3, -.13, 0, 0, G, r=.02)] + [sph(.07, .05, .1, x, 0, z, G, sides=10) for x in (-.4, .14) for z in (-.12, .12)]
    p += [tube([[-.3 + i * .09, .06, .15], [-.3 + i * .09, .055, .22]], .008, BRASS, sides=6) for i in range(5)]
    for i in range(24): # Pegs where harp.gd's strings end.
        t = i / 23; x, y = -.3 + .66 * t, 1.63 - .23 * t - .13 * math.sin(t * math.pi)
        p.append(b(.005, .012, .09, x, y, 0, BRASS))
    return prop(p + [hit(.95, 1.0, .2, 0, 0, 0)], merge=True, script=S + "harp")


def glasses_table():
    p = [b(.8, .03, .38, 0, .77, 0, WOOD, r=.01), b(.74, .09, .32, 0, .68, 0, WOOD), hit(.78, .8, .36, 0, 0, 0)] + [leg(x, z, .68, .024) for x in (-.34, .34) for z in (-.13, .13)]
    p += [tube([[-.37, .802, -.16], [.37, .802, -.16], [.37, .802, .16], [-.37, .802, .16], [-.37, .802, -.16]], .005, BRASS)]
    return prop(p, merge=True, script=S + "singing_glasses")


def drum():
    p = [turned([[.225, 0], [.235, 0], [.235, .3], [.225, .3]], 0, .32, 0, WOOD, sides=32)] + [turned([[.23, 0], [.245, .004], [.245, .03], [.23, .034]], 0, y, 0, BRASS, sides=32) for y in (.32, .592)]
    n = 10
    for i in range(n):
        a, c = math.tau * i / n, math.tau * (i + .5) / n
        p.append(tube([[.246 * math.cos(a), .345, .246 * math.sin(a)], [.246 * math.cos(c), .6, .246 * math.sin(c)], [.246 * math.cos(a + math.tau / n), .345, .246 * math.sin(a + math.tau / n)]], .004, "#cdbf9c r0.9", sides=5))
    for i in range(14): # Black cloth, swagged round it.
        a = math.tau * i / 14; q = math.tau * (i + .5) / 14; e = math.tau * (i + 1) / 14
        p.append(tube(bow([[.25 * math.cos(a), .56, .25 * math.sin(a)], [.262 * math.cos(q), .47, .262 * math.sin(q)], [.25 * math.cos(e), .56, .25 * math.sin(e)]], 4), .018, BLACK, sides=6))
    for i in range(3):
        a = math.tau * i / 3 + .3
        p.append(tube([[.2 * math.cos(a), .34, .2 * math.sin(a)], [-.24 * math.cos(a), .0, -.24 * math.sin(a)]], .013, WOOD, sides=7))
    return prop(p + [hit(.42, .62, .42, 0, 0, 0)], merge=True, script=S + "funeral_drum")


def phonograph():
    p = [b(.66, .03, .46, 0, .75, 0, WOOD, r=.01), s(.6, .035, .4, 0, .3, 0, WOOD), s(.6, .43, .03, 0, .32, -.19, WOOD), hit(.6, .3, .4, 0, 0, 0)] + [s(.035, .72, .42, k * .3, .03, 0, WOOD, r=.008) for k in (-1, 1)] + [leg(x, z, .3, .028) for x in (-.27, .27) for z in (-.17, .17)]
    y = .78
    p += [b(.34, .13, .24, 0, y, .02, WOOD, r=.012), b(.38, .025, .28, 0, y, .02, WOOD, r=.008), b(.3, .012, .2, 0, y + .13, .02, BRASS, r=.004), b(.015, .06, .03, -.095, y + .14, .04, BRASS), b(.015, .06, .03, .055, y + .14, .04, BRASS)]
    p += [tube([[-.09, y + .235, .015], [.06, y + .235, .015]], .004, BRASS), tube([[.17, y + .07, .03], [.22, y + .07, .03], [.22, y + .02, .06]], .006, IRON), sph(.024, .024, .024, .235, y + .0, .06, WOOD, sides=10)]
    p += [prism([[-.14, 0], [.14, 0], [.1, .035], [-.1, .035]], .003, 0, y + .045, .142, BRASS)]
    return prop(p + [hit(.36, .16, .26, 0, y, .02)], merge=True, script=S + "phonograph")


def plinth():
    p = [b(.42, .1, .42, 0, 0, 0, WOOD, r=.012), b(.34, .86, .34, 0, .1, 0, WOOD, r=.01), b(.4, .05, .4, 0, .96, 0, WOOD, r=.012), b(.44, .09, .44, 0, 1.01, 0, WOOD, r=.014), b(.2, .6, .01, 0, .22, .17, WOOD, r=.004), hit(.4, 1.1, .4, 0, 0, 0)]
    return prop(p, merge=True, script=S + "composer_bust")


def gasolier():
    y = -1.25
    p = [turned([[0, -.03], [.07, -.03], [.09, -.01], [.09, 0], [0, 0]], 0, 0, 0, BRASS), cyl(.018, 1.2, 0, -1.22, 0, BRASS), turned([[0, -.1], [.02, -.09], [.03, -.06], [.055, -.03], [.06, .02], [.035, .07], [.02, .12], [.03, .16], [.012, .2], [0, .2]], 0, y, 0, BRASS)]
    for i in range(4):
        a = math.tau * i / 4 + .4; c, q = math.cos(a), math.sin(a)
        p += [tube(bow([[c * d, y + h, q * d] for d, h in ((.04, 0), (.14, -.05), (.26, -.02), (.34, .05), (.34, .11))], 5), .009, BRASS, sides=7), tube(bow([[c * d, y + h, q * d] for d, h in ((.05, .06), (.13, .1), (.17, .04), (.12, .01), (.1, .05))], 5), .005, BRASS, sides=5)]
        p.append(turned([[0, 0], [.03, .003], [.034, .01], [.01, .016], [0, .016]], c * .34, y + .09, q * .34, BRASS, sides=12))
    p += [tube([[0, y - .1, 0], [0, y - .42, 0]], .003, BRASS, sides=5), sph(.03, .045, .03, 0, y - .46, 0, BRASS, sides=10)]
    return prop(p, merge=True, script=S + "gasolier")


PROPS = {
    "haunted_parlor_chair": chair(), "haunted_parlor_sofa": sofa(), "haunted_parlor_side": prop(small_table(), merge=True), "haunted_parlor_wide_side": prop(small_table(.36, .72), merge=True),
    "haunted_parlor_armchair": prop([hit(.6, .42, .56, 0, 0, 0), hit(.6, .95, .12, 0, 0, -.26)], models=[model("GreenChair_01")], seats=[{"at": [0, .46, .02], "size": [.62, 1.0, .6]}]),
    "haunted_parlor_fire": fireplace(),
    "haunted_parlor_seance": prop([hit(1.2, .03, .8, 0, .72, 0), hit(.8, .03, 1.2, 0, .72, 0), hit(.3, .72, .3, 0, 0, 0)], script=S + "seance_table"),
    "haunted_parlor_ball": ball_stand(), "haunted_parlor_tarot": tarot_table(), "haunted_parlor_cabinet": cabinet(),
    "haunted_parlor_lantern": lantern_table(), "haunted_parlor_screen": screen(), "haunted_parlor_jewels": jewel_case(), "haunted_parlor_dome": dome(),
    "haunted_parlor_wreath": wreath(), "haunted_parlor_vase": vase(), "haunted_parlor_gasolier": gasolier(),
    "haunted_parlor_clock": prop([hit(.36, .18, .14, 0, 0, 0)], models=[model("mantel_clock_01")]),
    "haunted_parlor_rug_seance": rug(3.4, 3.0, "seance"), "haunted_parlor_rug_music": rug(3.6, 2.6, "music"), "haunted_parlor_rug_players": rug(3.9, 2.0, "players"),
    "haunted_parlor_piano": prop([], script=S + "waltz_piano"), "haunted_parlor_strip": prop([], script=S + "waltz_strip_prop"), "haunted_parlor_writing": prop([], script=S + "veiled_words"),
    "haunted_parlor_quartet": prop([], script=S + "quartet"), "haunted_parlor_stand": music_stand(), "haunted_parlor_harp": harp(), "haunted_parlor_glasses": glasses_table(),
    "haunted_parlor_drum": drum(), "haunted_parlor_metronome": prop([], script=S + "metronome"), "haunted_parlor_music_box": prop([], script=S + "music_box"), "haunted_parlor_phonograph": phonograph(),
    "haunted_parlor_bust": plinth(), "haunted_parlor_audience": prop([], script=S + "audience"),
    "haunted_parlor_page": prop([b(.38, .25, .004, 0, 0, 0, "#e2d6b8 r0.95"), *[b(.15, .0012, .001, k * .092, .03 + .05 * j + .006 * i, .0025, "#3a3230 r1") for k in (-1, 1) for j in range(4) for i in range(5)],
        *[sph(.008, .006, .002, k * .092 - .066 + .0165 * n, .032 + .05 * j + .006 * ((n * 7 + j * 3 + k) % 5) - .003, .003, "#241c1c r1", sides=6) for k in (-1, 1) for j in range(4) for n in range(8)]], merge=True),
}

PICTURE = "res://art/pictures/haunted/parlor_%s.jpg"


def picture(id, x, z, yaw, y, name, title, w, h, **k): return P("parlor_" + id, "salon_picture", x, z, yaw, y=y, texture=PICTURE % name, title=title, width=w, height=h, **k)
def drapes(id, x, z, yaw, width=1.68, **k): return P("parlor_" + id, "hotel_curtains", x, z, yaw, width=width, height=k.pop("height", 2.92), material=k.pop("material", GREEN), **k)
def gas(id, x, z, yaw, **k): return P("parlor_" + id, "haunted_house_bracket", x, z, yaw, y=1.78, **k)


def round_table():
    out = []
    for i in range(1, 6):
        a = math.radians(60 * i)
        out.append(P(f"parlor_sitter_{i}", "haunted_parlor_chair", -7.9 + 1.0 * math.sin(a), 11.3 + 1.0 * math.cos(a), 60 * i + 180 + (7, -5, 12, -9, 4)[i - 1]))
    return out


NEAR_W, NEAR_E, NORTH, SOUTH, WEST, EAST = -11.925, -4.075, 7.575, 14.85, -19.85, -12.075

PLACED = on(1,
    # The parlor.
    P("parlor_rug", "haunted_parlor_rug_seance", -7.9, 11.3, pattern="seance", size=[3.4, 3.0]), P("parlor_seance", "haunted_parlor_seance", -7.9, 11.3), *round_table(),
    P("parlor_fire", "haunted_parlor_fire", -8, 14.84, 180), P("parlor_fire_chair_1", "haunted_parlor_armchair", -9.45, 13.35, 140), P("parlor_fire_chair_2", "haunted_parlor_armchair", -6.65, 13.35, 215),
    P("parlor_dome", "haunted_parlor_dome", -7.45, 14.6, 180, y=1.22), P("parlor_clock", "haunted_parlor_clock", -8, 14.62, 180, y=1.22), P("parlor_mantel_candle_1", "haunted_house_candle", -8.45, 14.58, y=1.22, height=.17), P("parlor_mantel_candle_2", "haunted_house_candle", -8.66, 14.62, y=1.22, height=.1),
    P("parlor_vase", "haunted_parlor_vase", -4.55, 12.72, 0, y=.7), P("parlor_side", "haunted_parlor_side", -4.55, 12.72),
    P("parlor_cabinet", "haunted_parlor_cabinet", -8, 8.0), P("parlor_ball", "haunted_parlor_ball", -10.05, 14.1, 180),
    P("parlor_tarot", "haunted_parlor_tarot", -5.05, 13.75, 180), P("parlor_reader", "haunted_parlor_chair", -5.05, 14.42, 180),
    P("parlor_sofa", "haunted_parlor_sofa", -4.56, 11.3, -90),
    P("parlor_lantern", "haunted_parlor_lantern", -9.4, 9.0, -90, throw=2.47, high=1.72, wide=1.4), P("parlor_screen", "haunted_parlor_screen", NEAR_W + .01, 9.0, 90),
    P("parlor_jewels", "haunted_parlor_jewels", -11.58, 13.35, 90), P("parlor_wreath", "haunted_parlor_wreath", NEAR_W, 13.35, 90, y=1.75),
    P("parlor_wreath_label", "document", NEAR_W + .01, 13.35, 90, y=1.24, text="haunted_parlor/wreath", standing=True, fixed=True),
    P("parlor_rules", "document", NEAR_E - .008, 9.72, -90, y=1.55, text="haunted_parlor/seance", standing=True, fixed=True),
    P("parlor_gasolier", "haunted_parlor_gasolier", -7.9, 10.6, y=3.48, energy=.65),
    gas("gas_1", NEAR_W, 12.42, 90), gas("gas_2", NEAR_E, 12.62, -90), gas("gas_3", NEAR_E, 10.12, -90),
    drapes("drapes_1", -9.6, NORTH, 0), drapes("drapes_2", -6.4, NORTH, 0), drapes("drapes_3", -10, SOUTH, 180, shut=True), drapes("drapes_4", -6, SOUTH, 180),
    picture("ghost_story", NEAR_E, 11.35, -90, 1.95, "ghost_story", "The Ghost Story. Walter MacEwen, 1887", 1.18, .74), picture("ruins", NEAR_E, 13.7, -90, 1.8, "ruins", "Ruins by Moonlight. Mary Altha Nims, 1840", .62, .53, crooked=-3.0),
    picture("sorrow", NEAR_W, 10.02, 90, 1.8, "sorrow", "", .36, .46),
    P("parlor_words", "haunted_parlor_writing", -8.0, SOUTH - .02, 180, y=3.05, text="she used her left foot", height=.13, lean=2.0),
    # The music room.
    P("parlor_rug_music", "haunted_parlor_rug_music", -17.0, 7.4, pattern="music", size=[3.6, 2.6]), P("parlor_piano", "haunted_parlor_piano", -16.75, 7.25, -90),
    *[P(f"parlor_guest_{r * 4 + c + 1}", "haunted_parlor_chair", -18.0 + .72 * c, 10.0 + .95 * r, 180 + ((r * 5 + c * 3) % 7 - 3) * 2) for r in range(3) for c in range(4)],
    P("parlor_audience", "haunted_parlor_audience", -18.0, 10.0), P("parlor_programme", "document", -16.56, 10.02, 170, y=.478, text="haunted_parlor/programme"),
    P("parlor_rug_players", "haunted_parlor_rug_players", -17.1, 13.75, pattern="players", size=[3.9, 2.0]), P("parlor_quartet", "haunted_parlor_quartet", -17.1, 14.0, 180),
    *[P(f"parlor_player_{i + 1}", "haunted_parlor_chair", -17.1 - x, 14.0 - z, 180 + a) for i, (x, z, a) in enumerate(((-1.45, .35, 34), (-.52, -.05, 11), (.52, -.05, -11), (1.45, .35, -34)))],
    *[P(f"parlor_stand_{i + 1}", "haunted_parlor_stand", -17.1 - x, 14.0 - z, a) for i, (x, z, a) in enumerate(((-.92, 1.05, 34), (-.34, .82, 11), (.34, .82, -11), (.86, 1.12, -34)))],
    *[P(f"parlor_part_{i + 1}", "haunted_parlor_page", -17.1 - x + .012 * math.sin(math.radians(a)), 14.0 - z + .03, a, y=1.06) for i, (x, z, a) in enumerate(((-.92, 1.05, 34), (-.34, .82, 11), (.86, 1.12, -34)))],
    P("parlor_strip_stand", "haunted_parlor_strip", -17.1 - .34, 14.0 - .82 + .035, -11, y=1.13, index=2),
    P("parlor_strip_wall", "haunted_parlor_strip", WEST, 13.75, 90, y=1.5, index=5, veiled=True), P("parlor_words_wall", "haunted_parlor_writing", WEST, 13.75, 90, y=1.72, text="here, where I stopped looking", height=.085, lean=-2.0),
    P("parlor_words_piano", "haunted_parlor_writing", -17.32, 5.09, 0, y=1.75, text="it climbs. it looks back.\nit comes down like someone\nwho has changed her mind.", height=.105, lean=1.5),
    P("parlor_harp", "haunted_parlor_harp", -12.75, 9.3, -80), P("parlor_glasses", "haunted_parlor_glasses", -12.36, 7.75, -90),
    P("parlor_drum", "haunted_parlor_drum", -14.85, 13.75), P("parlor_phonograph", "haunted_parlor_phonograph", -19.5, 10.0, 90),
    P("parlor_bust", "haunted_parlor_bust", -19.45, 5.45, 45), P("parlor_bust_label", "document", -19.31, 5.59, 45, y=.66, text="haunted_parlor/quill", standing=True, fixed=True),
    P("parlor_metronome_side", "haunted_parlor_wide_side", -18.35, 5.55), P("parlor_metronome", "haunted_parlor_metronome", -18.27, 5.5, 8, y=.72), P("parlor_letter", "document", -18.5, 5.68, 14, y=.722, text="haunted_parlor/odile"),
    P("parlor_box_side", "haunted_parlor_wide_side", -12.5, 13.0), P("parlor_music_box", "haunted_parlor_music_box", -12.5, 13.0, -80, y=.72), P("parlor_corner_chair", "haunted_parlor_armchair", -12.75, 14.15, -125),
    P("parlor_gasolier_music", "haunted_parlor_gasolier", -16.4, 9.2, y=3.48, energy=.7),
    gas("gas_4", EAST, 8.55, -90, shines=True, energy=.55), gas("gas_5", WEST, 6.55, 90), gas("gas_6", -16, SOUTH, 180), gas("gas_7", EAST, 12.65, -90),
    drapes("drapes_5", WEST, 8, 90, material=BLACK), drapes("drapes_6", WEST, 12, 90, material=BLACK), drapes("drapes_7", -18, SOUTH, 180, material=BLACK, shut=True), drapes("drapes_8", -14, SOUTH, 180, material=BLACK),
    drapes("drapes_9", EAST, 6.2, -90, width=1.42, material=BLACK),
    picture("spinet", -16.2, 5.075, 0, 2.05, "spinet", "Woman at the Spinet. François Bonvin, 1860", .7, .96), picture("company", -18.4, 5.075, 0, 1.95, "company", "A Musical Company. Jacob Ochtervelt, c. 1668", .62, .75),
    picture("violinist", EAST, 9.65, -90, 1.9, "violinist", "The Violin Player. J. M. Whistler, c. 1892", .52, .8), picture("moth", WEST, 10.0, 90, 2.15, "hawk_moth", "Hawk Moth. Maria Sibylla Merian, c. 1680", .72, .56),
    picture("hamlet", -12.4 - .35, 5.075, 0, 1.75, "hamlet", "Hamlet. Eugène Delacroix, 1835", .5, .63, crooked=2.5),
)

WARM, EMBER = "#ffb469", "#ff9a55"
LIGHTS = on(1,
    Lt("parlor_light_gas", -7.9, 10.6, 2.35, e=.55, r=6.5, c=WARM, panel=False), Lt("parlor_light_fire", -8, 14.0, .75, e=.45, r=4.5, c=EMBER, panel=False), Lt("parlor_light_west", -11.6, 12.42, 1.95, e=.35, r=4, c=WARM, panel=False), Lt("parlor_light_east", -4.4, 11.4, 1.95, e=.35, r=4.5, c=WARM, panel=False),
    Lt("parlor_light_music", -16.4, 9.2, 2.35, e=.6, r=7, c=WARM, panel=False), Lt("parlor_light_music_east", -12.4, 8.55, 1.95, e=.35, r=4.5, c=WARM, panel=False), Lt("parlor_light_music_west", -19.5, 6.55, 1.95, e=.35, r=4.5, c=WARM, panel=False),
    Lt("parlor_light_music_south", -16, 14.5, 1.95, e=.35, r=4.5, c=WARM, panel=False), Lt("parlor_light_music_door", -12.4, 12.65, 1.95, e=.3, r=4, c=WARM, panel=False),
)


def shot(name, x, z, yaw, pitch=-6, y=1.67, **k): return {"name": "haunted_" + name, "level": 66, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [shot("parlor", -4.7, 9.0, 125), shot("parlor_cabinet", -8.4, 13.6, 0), shot("music", -12.6, 11.2, 62), shot("music_quartet", -14.0, 9.2, 145)]
