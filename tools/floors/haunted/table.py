"""The dining room: thirteen places, and what is missing from them. The kitchen and pantry are in
table_kitchen.py and the conservatory in table_garden.py, which borrow furniture parts from here."""
import math

from floor_kit import *

WOOD, IRON, BRASS, SILVER, WAX = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_silver", "haunted_wax"
DARK = "#2e190f r0.34"      # Polished mahogany, for things that move.
CHINA = "#d8d0bc r0.24"
BAND = "#241c22 r0.4"       # The black rim of the Merrows' china.
GLASS = "#c8d4d0 r0.06 a0.3"
FIRELIGHT = "#ffb469"


# --- Parts of furniture

def leg(h, x, z, mat=WOOD, r=0.045, solid=False):
    """A turned leg: foot, taper, ring, vase and square top."""
    pts = [[0, 0], [r * .7, 0], [r * .8, .02], [r * .55, .05], [r * .62, h * .3], [r * .95, h * .52], [r * 1.05, h * .58], [r * .6, h * .63],
           [r * .62, h * .66], [r * 1.0, h * .68], [r * 1.0, h * .7], [r * .7, h * .72], [r * .75, h * .8], [0, h * .8]]
    return [lathe(pts, x, 0, z, mat, sides=14, solid=solid), b(r * 1.9, h * .22, r * 1.9, x, h * .78, z, mat, r=.004)]


def panel(w, h, x, y, z, mat=WOOD, t=.02, facing="z"):
    """A board with a raised field, facing +z (or -x and +x with facing "x")."""
    size = (lambda a, c, d: (a, c, d)) if facing == "z" else (lambda a, c, d: (d, c, a))
    out = [b(*size(w, h, t), x, y, z, mat)]
    out.append(b(*size(w - .1, h - .1, t + .012), x, y + .05, z, mat, r=.004))
    out.append(b(*size(w - .16, h - .16, t + .022), x, y + .08, z, mat, r=.005))
    return out


def knob(x, y, z, mat=BRASS, size=1.0):
    return lathe([[0, 0], [.012 * size, 0], [.006 * size, .008], [.016 * size, .018], [.014 * size, .027], [0, .03]], x, y - .015, z + .013, mat, sides=12, turn=[90, 0, 0])


def cobweb(x, y, z, size, yaw=0):
    """Threads across a corner, spreading along the wall and down."""
    c, d = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    out = []
    spokes = [(math.cos(a) * size, -math.sin(a) * size) for a in (0.05, .45, .8, 1.15, 1.5)]
    for u, v in spokes:
        out.append(tube([[0, 0, 0], [u * c, v, -u * d]], .0011, "#a8a49c r1 a0.5", x, y, z, sides=3))
    for k in (.4, .62, .85):
        ring = [[u * k * c * (.9 if i % 2 else 1), v * k * (.9 if i % 2 else 1), -u * k * d] for i, (u, v) in enumerate(spokes)]
        out.append(tube(ring, .001, "#a8a49c r1 a0.45", x, y, z, sides=3))
    return out


# --- The table

LENGTH, WIDTH, HEIGHT = 4.5, 1.26, 0.76
PLACES = [(-2.0, 0, 90)] + [(-1.72 + .7 * i, -.42, 0) for i in range(6)] + [(1.78 - .7 * i, .42, 180) for i in range(6)]
# What Mrs. Tansy still wants, by place. The script lays them.
NO_PLATE, NO_GLASS, NO_SPOON = 3, 5, 9


def around(px, pz, yaw, right, near):
    """A point beside a plate: `right` and `near` as the sitter sees them. Yaw 0 sits north and looks south."""
    a = math.radians(yaw)
    x, z = -right, -near
    return px + x * math.cos(a) + z * math.sin(a), pz - x * math.sin(a) + z * math.cos(a)


def soup_plate(x, y, z):
    return [lathe([[0, 0], [.06, 0], [.075, .012], [.085, .022], [.118, .03], [.119, .033], [.084, .026], [.07, .012], [0, .008]], x, y, z, CHINA, sides=20),
            lathe([[.108, .0275], [.119, .0305], [.119, .034], [.108, .0315]], x, y, z, BAND, sides=20)]


def goblet(x, y, z):
    return [lathe([[0, 0], [.032, 0], [.03, .004], [.006, .01], [.005, .07], [.014, .085], [.034, .11], [.038, .14], [.033, .18], [.031, .18], [.035, .14], [.031, .112], [0, .09]], x, y, z, GLASS, sides=14)]


def cutlery(px, pz, yaw, right, kind, y):
    a, c = around(px, pz, yaw, right, .075), around(px, pz, yaw, right, -.05)
    out = [tube([[a[0], y + .004, a[1]], [(a[0] * 2 + c[0]) / 3, y + .009, (a[1] * 2 + c[1]) / 3], [c[0], y + .007, c[1]]], .0035, SILVER, sides=5)]
    tip = around(px, pz, yaw, right, -.075)
    if kind == "spoon":
        out.append(b(.03, .01, .046, tip[0], y + .002, tip[1], SILVER, turn=[0, yaw, 0], shape="sphere", sides=10))
    elif kind == "knife":
        out.append(b(.014, .003, .1, *(lambda t: (t[0], y + .005, t[1]))(around(px, pz, yaw, right, -.09)), SILVER, turn=[0, yaw, 0]))
    else:
        for k in (-.007, 0, .007):
            t0, t1 = around(px, pz, yaw, right + k, -.05), around(px, pz, yaw, right + k, -.105)
            out.append(tube([[t0[0], y + .006, t0[1]], [t1[0], y + .01, t1[1]]], .0016, SILVER, sides=4))
        out.append(b(.02, .003, .012, *(lambda t: (t[0], y + .006, t[1]))(around(px, pz, yaw, right, -.05)), SILVER, turn=[0, yaw, 0]))
    return out


def table():
    top = HEIGHT - .04
    out = [s(LENGTH, .04, WIDTH, 0, top, 0, WOOD, r=.018), b(LENGTH - .1, .012, WIDTH - .1, 0, top - .012, 0, WOOD, r=.005)]
    for side in (-1, 1):
        out.append(b(LENGTH - .3, .11, .025, 0, top - .12, side * (WIDTH / 2 - .13), WOOD))
        out.append(b(.025, .11, WIDTH - .28, side * (LENGTH / 2 - .15), top - .12, 0, WOOD))
        for x in (-LENGTH / 2 + .2, 0, LENGTH / 2 - .2):
            out += leg(top - .01, x, side * (WIDTH / 2 - .19), r=.058, solid=True)
    out.append(b(LENGTH + .06, .004, .4, 0, HEIGHT, 0, "haunted_velvet_plum"))
    for end in (-1, 1):
        out.append(b(.004, .2, .4, end * (LENGTH / 2 + .028), HEIGHT - .2, 0, "haunted_velvet_plum"))
        for i in range(14):
            out.append(cyl(.012, .05, end * (LENGTH / 2 + .028), HEIGHT - .25, -.182 + i * .028, BRASS))
        for zz in (-.16, .16):
            out.append(b(LENGTH + .05, .0045, .012, 0, HEIGHT, zz, BRASS))
    y = HEIGHT
    for i, (x, z, yaw) in enumerate(PLACES):
        out.append(cyl(.36, .003, x, y, z, "#1a1216 r0.95"))
        out.append(lathe([[0, 0], [.09, 0], [.135, .01], [.136, .013], [.088, .005], [0, .005]], x, y + .003, z, SILVER, sides=22))
        if i != NO_PLATE:
            out += soup_plate(x, y + .009, z)
        out += cutlery(x, z, yaw, -.165, "fork", y) + cutlery(x, z, yaw, .165, "knife", y)
        if i != NO_SPOON:
            out += cutlery(x, z, yaw, .2, "spoon", y)
        if i != NO_GLASS:
            gx, gz = around(x, z, yaw, .2, -.17)
            out += goblet(gx, y, gz)
        nx, nz = around(x, z, yaw, -.24, 0)
        out.append(prism([[-.03, 0], [.03, 0], [.012, .035], [0, .06], [-.012, .035]], .12, nx, y, nz, "#cfc4a8 r0.95", turn=[0, yaw, 0]))
        out.append(lathe([[.017, 0], [.02, 0], [.02, .025], [.017, .025]], nx, y + .012, nz, SILVER, sides=10, turn=[90, yaw, 0]))
    # Three-armed candelabra. The script adds the candles.
    for x in (-1.3, 1.3):
        out.append(lathe([[0, 0], [.085, 0], [.088, .012], [.05, .022], [.022, .04], [.016, .08], [.026, .1], [.014, .13], [.012, .2], [.03, .23], [.012, .25], [0, .33]], x, y + .004, 0, SILVER, sides=18))
        for side in (-1, 1):
            out.append(tube([[side * .01, .21, 0], [side * .06, .19, 0], [side * .11, .2, 0], [side * .135, .24, 0], [side * .13, .275, 0]], .006, SILVER, x, y + .004, 0))
        for dx, h in ((-.13, .275), (0, .33), (.13, .275)):
            out.append(lathe([[0, 0], [.012, 0], [.034, .012], [.034, .016], [.014, .014], [.013, .03], [0, .03]], x + dx, y + .004 + h, 0, SILVER, sides=12))
    # An epergne for the wax fruit.
    out.append(lathe([[0, 0], [.07, 0], [.072, .01], [.025, .03], [.014, .06], [.02, .1], [.012, .13], [.06, .15], [.16, .175], [.165, .185], [.06, .162], [0, .155]], -.62, y + .004, 0, SILVER, sides=22))
    # A vase without its rose, and a mat for the tureen.
    out.append(lathe([[0, 0], [.035, 0], [.03, .01], [.045, .05], [.04, .09], [.016, .13], [.014, .17], [.024, .19], [.022, .19], [.012, .17], [0, .168]], .62, y + .004, 0, SILVER, sides=16))
    out.append(lathe([[0, 0], [.17, 0], [.172, .006], [.15, .01], [0, .01]], 0, y + .004, 0, SILVER, sides=24))
    return out


def chair():
    out = [b(.46, .055, .45, 0, .4, 0, DARK, r=.012), s(.4, .43, .4, 0, 0, 0, "none"), b(.42, .07, .41, 0, .445, .005, "haunted_velvet_plum", r=.032), hit(.4, .65, .06, 0, .45, -.23)]
    for x in (-.19, .19):
        out += leg(.42, x, .185, DARK, r=.026)
        out.append(tube([[x, 0, -.27], [x, .2, -.215], [x, .42, -.2], [x, .7, -.235], [x * .96, .9, -.27], [x * .55, 1.03, -.295], [0, 1.11, -.305]], .017, DARK))
        out.append(tube([[x, .16, -.2], [x, .15, .18]], .009, DARK))
    out.append(tube([[-.19, .155, 0], [.19, .155, 0]], .009, DARK))
    out.append(b(.37, .035, .022, 0, .52, -.208, DARK, r=.008, turn=[-6, 0, 0]))
    # The splat is a lily.
    out.append(prism([[-.045, 0], [.045, 0], [.03, .1], [.05, .16], [.105, .27], [.05, .24], [.028, .3], [0, .42], [-.028, .3], [-.05, .24], [-.105, .27], [-.05, .16], [-.03, .1]], .014, 0, .54, -.243, DARK, turn=[-8, 0, 0]))
    out.append(lathe([[0, 0], [.018, .005], [.024, .025], [.012, .045], [.005, .07], [0, .075]], 0, 1.105, -.305, DARK, sides=10))
    return prop(out, script="haunted/table/chair", merge=True)


def sideboard():
    w, d = 1.9, .5
    out = [s(w, .05, d, 0, 0.0, 0, WOOD), s(w + .06, .035, d + .05, 0, .915, .01, "marble_black", r=.008), b(w - .04, .02, d - .03, 0, .7, 0, WOOD), b(w - .04, .02, d - .05, 0, .08, 0, WOOD)]
    out += [s(.035, .87, d, x, .05, 0, WOOD) for x in (-w / 2 + .018, w / 2 - .018)] + [b(.03, .65, d - .04, x, .06, 0, WOOD) for x in (-.335, .335)] + [b(w - .04, .86, .015, 0, .05, -d / 2 + .01, WOOD), hit(w, .9, d - .04, 0, 0, -.02)]
    out += [b(.56, .015, d - .1, x, .38, -.02, WOOD) for x in (-.63, .63)]
    for x in (-w / 2 + .03, w / 2 - .03):
        out.append(lathe([[0, 0], [.03, 0], [.034, .02], [.02, .05], [.018, .3], [.027, .48], [.018, .52], [.032, .56], [.032, .6], [0, .6]], x, .1, d / 2 + .005, WOOD, sides=12))
    # The niche in the middle, with an arch.
    out.append(prism([[-.32, .6], [-.32, .35], [-.27, .48], [-.15, .56], [0, .6], [.15, .56], [.27, .48], [.32, .35], [.32, .6]], .03, 0, .09, d / 2 - .02, WOOD))
    out.append(lathe([[0, 0], [.1, 0], [.12, .02], [.16, .12], [.14, .2], [.07, .24], [.06, .28], [.08, .3], [.07, .3], [.05, .27], [0, .26]], 0, .1, .02, "#3a2a3a r0.2", sides=24))
    # The back: a mirror between columns, with a crest.
    out += [b(w - .1, .95, .025, 0, .95, -d / 2 + .02, WOOD), b(1.16, .7, .01, 0, 1.06, -d / 2 + .036, "#30363a r0.08 m0.9")]
    for side in (-1, 1):
        out += [b(.05, .78, .03, side * .6, 1.02, -d / 2 + .045, WOOD, r=.006), b(.3, .02, .2, side * .77, 1.38, -d / 2 + .12, WOOD, r=.005)]
        out.append(lathe([[0, 0], [.022, 0], [.024, .02], [.012, .05], [.014, .2], [.02, .3], [.012, .36], [.022, .4], [.022, .43], [0, .43]], side * .87, .95, -d / 2 + .19, WOOD, sides=12))
        out.append(lathe([[0, 0], [.02, .005], [.028, .03], [.012, .06], [.004, .09], [0, .095]], side * .9, 1.955, -d / 2 + .035, WOOD, sides=10))
        # A pair of urns on the brackets.
        out.append(lathe([[0, 0], [.03, 0], [.012, .02], [.045, .07], [.05, .12], [.025, .15], [.03, .17], [.01, .19], [0, .21]], side * .77, 1.4, -d / 2 + .12, "marble_black", sides=16))
    out += [b(1.26, .05, .03, 0, 1.0, -d / 2 + .045, WOOD, r=.006), b(1.26, .05, .03, 0, 1.76, -d / 2 + .045, WOOD, r=.006), b(w, .05, .07, 0, 1.9, -d / 2 + .045, WOOD, r=.01)]
    out.append(prism([[-.6, 0], [.6, 0], [.5, .05], [.3, .06], [.18, .14], [.1, .12], [0, .24], [-.1, .12], [-.18, .14], [-.3, .06], [-.5, .05]], .035, 0, 1.94, -d / 2 + .04, WOOD))
    return prop(out, script="haunted/table/sideboard", merge=True)


def fireplace():
    stone, black = "marble_black", "#0c0a0a r0.95"
    out = [s(1.9, 3.38, .2, 0, 0, -.2, "haunted_paper_plum"), s(1.7, .05, .5, 0, 0, .32, stone, r=.01)]
    # A dark box to burn things in.
    out += [b(.9, .02, .3, 0, .05, .02, black), b(.9, .85, .02, 0, .05, -.09, black)]
    for side in (-1, 1):
        out += [s(.35, 1.12, .28, side * .625, 0, .02, stone), b(.02, .82, .26, side * .44, .05, .02, black)]
        out += [b(.2, .82, .04, side * .625, .16, .17, WOOD, r=.008), b(.26, .1, .07, side * .625, .02, .18, WOOD, r=.01), b(.26, .07, .08, side * .625, 1.0, .18, WOOD, r=.015)]
        out.append(lathe([[0, 0], [.035, 0], [.04, .03], [.026, .06], [.022, .4], [.03, .62], [.02, .68], [.042, .74], [.042, .78], [0, .78]], side * .625, .18, .225, WOOD, sides=14))
        # Firedogs.
        out += [lathe([[0, 0], [.03, 0], [.012, .04], [.01, .2], [.028, .23], [.028, .26], [.008, .3], [0, .31]], side * .28, .05, .13, BRASS, sides=12), b(.015, .02, .22, side * .28, .12, .02, IRON)]
    out += [s(1.6, .22, .28, 0, .9, .02, stone), b(1.3, .16, .03, 0, .93, .17, WOOD, r=.006), s(1.86, .06, .36, 0, 1.12, .06, WOOD, r=.014), b(1.7, .035, .3, 0, 1.09, .05, WOOD, r=.01)]
    # A moth over a lily on the lintel.
    for side in (-1, 1):
        out.append(prism([[0, .03], [side * .07, .075], [side * .11, .07], [side * .09, .035], [side * .02, .015]], .012, 0, .97, .19, BRASS))
        out.append(prism([[0, 0], [side * .05, .02], [side * .045, .035], [side * .01, .02]], .012, 0, .955, .19, BRASS))
        out += [b(.12, .008, .012, side * .3, 1.02, .187, BRASS), b(.12, .008, .012, side * .3, .98, .187, BRASS)]
    for z, y, turn in ((-.02, .15, 5), (.05, .15, -9), (.01, .22, 14)):
        out.append(cyl(.085, .56, 0, y - .24, z, "#241712 r0.95", turn=[0, turn, 90]))
    # A fire screen to one side and tools.
    out += [tube([[.98, .05, .3], [.98, .7, .3]], .008, BRASS), cyl(.16, .02, .98, .0, .3, IRON)]
    for i, (dx, dz) in enumerate(((-.05, .02), (.05, .02), (0, -.05))):
        out.append(tube([[.98 + dx, .1, .3 + dz], [.98 + dx * .9, .62, .3 + dz * .9]], .005, BRASS))
        out.append(sph(.025, .03, .025, .98 + dx * .9, .62, .3 + dz * .9, BRASS, sides=8))
    out.append(tube([[.92, .62, .32], [1.04, .62, .32], [.98, .62, .24], [.92, .62, .32]], .004, BRASS, sides=5))
    out += [b(.11, .012, .1, .93, .09, .33, IRON), b(.07, .1, .035, 1.03, .06, .33, "#4a3524 r1")]
    return prop(out, script="haunted/table/fire", merge=True)


def gasolier():
    out = [lathe([[0, 0], [.08, .0], [.1, .03], [.05, .05], [.012, .06], [0, .06]], 0, 1.24, 0, BRASS, sides=18), cyl(.022, 1.0, 0, .26, 0, BRASS),
           lathe([[0, 0], [.012, .01], [.03, .05], [.06, .09], [.075, .13], [.05, .17], [.02, .2], [.035, .24], [.014, .28], [0, .28]], 0, 0, 0, BRASS, sides=18)]
    for i in range(6):
        a = math.tau * i / 6
        c, d = math.cos(a), math.sin(a)
        out.append(tube([[c * .05, .13, d * .05], [c * .2, .04, d * .2], [c * .36, .05, d * .36], [c * .45, .13, d * .45], [c * .45, .2, d * .45]], .009, BRASS))
        out.append(tube([[c * .22, .05, d * .22], [c * .27, .13, d * .27], [c * .2, .17, d * .2], [c * .17, .12, d * .17]], .005, BRASS, sides=5))
        out.append(lathe([[0, 0], [.012, 0], [.045, .012], [.046, .016], [.014, .018], [0, .018]], c * .45, .2, d * .45, BRASS, sides=12))
    return prop(out, script="haunted/table/gasolier", merge=True)


def curtains():
    out = [cyl(.028, 1.62, 0, 2.6 - .81, .07, BRASS, turn=[0, 0, 90])]
    for side in (-1, 1):
        out += [sph(.06, .06, .06, side * .84, 2.57, .07, BRASS, sides=12), tube([[side * .7, 2.6, 0], [side * .7, 2.6, .07]], .008, BRASS)]
    # Swags of black crepe over the top.
    for k in (-1, 1):
        for i in range(4):
            drop = .08 + i * .055
            out.append(tube([[k * .74, 2.6 - i * .012, .085], [k * .55, 2.6 - drop * .75, .1 + i * .004], [k * .37, 2.6 - drop, .105 + i * .004], [k * .18, 2.6 - drop * .75, .1 + i * .004], [0, 2.6 - i * .012, .085]], .022 - i * .002, "haunted_velvet_black", sides=6))
        out.append(prism([[-.05, .5], [-.07, 0], [-.02, .05], [.02, .02], [.07, .1], [.05, .5]], .05, k * .76, 2.1, .09, "haunted_velvet_black"))
    return prop(out, script="haunted/table/curtains", merge=True)


def gong():
    out = [b(.62, .04, .3, 0, .03, 0, WOOD, r=.01, solid=True), hit(.6, 1.2, .16, 0, 0, 0)]
    for side in (-1, 1):
        out += [lathe([[0, 0], [.03, 0], [.03, .05], [.018, .08], [.016, .5], [.026, .56], [.016, .62], [.016, 1.0], [.028, 1.04], [.012, 1.1], [0, 1.12]], side * .27, .07, 0, WOOD, sides=12), b(.07, .03, .32, side * .27, 0, 0, WOOD, r=.01)]
    out += [b(.6, .045, .04, 0, 1.06, 0, WOOD, r=.01), prism([[-.2, 0], [.2, 0], [.1, .06], [0, .1], [-.1, .06]], .025, 0, 1.1, 0, WOOD)]
    return prop(out, script="haunted/table/gong", merge=True)


def hatch():
    """A dumbwaiter hatch. The origin is on the floor, against the wall."""
    out = [s(.86, 1.1, .32, 0, 0, .16, WOOD), b(.92, .035, .4, 0, 1.0, .19, WOOD, r=.01), s(.86, .5, .32, 0, 1.72, .16, WOOD), b(.94, .06, .38, 0, 2.2, .18, WOOD, r=.015)]
    out += [s(.09, .75, .32, x, 1.0, .16, WOOD) for x in (-.385, .385)] + [b(.7, .72, .02, 0, 1.03, .02, "#0b0908 r1")]
    out += panel(.34, .7, -.2, .18, .325) + panel(.34, .7, .2, .18, .325) + panel(.7, .34, 0, 1.79, .325)
    out += [b(.8, .1, .02, 0, 0, .33, WOOD)]
    return prop(out, script="haunted/table/hatch", merge=True)


def portrait_frame(w, h):
    """Gilded, with a black ribbon. The origin is the middle, on the wall."""
    gold, out = "#6a4a20 r0.45 m0.7", []
    for inset, wide, deep in ((0, .05, .03), (.045, .03, .045), (.07, .02, .026)):
        for side in (-1, 1):
            out += [b(w + .2 - 2 * inset, wide, deep, 0, side * (h / 2 + .1 - inset - wide / 2) - wide / 2, deep / 2, gold, r=.006), b(wide, h + .2 - 2 * inset, deep, side * (w / 2 + .1 - inset - wide / 2), -h / 2 - .1 + inset, deep / 2, gold, r=.006)]
    for x in (-1, 1):
        for y in (-1, 1):
            out.append(sph(.09, .09, .05, x * (w / 2 + .06), y * (h / 2 + .06) - .045, .03, gold, sides=10))
    out.append(tube([[-w / 2, h / 2 + .1, .01], [0, h / 2 + .32, .006], [w / 2, h / 2 + .1, .01]], .004, "#5a1f34 r0.8", sides=4))
    return prop(out, script="haunted/table/portrait", merge=True)


SAYS = [ # Who sits where, and what the chair is like.
    ("Josiah", "The head of the table. The seat is very straight."), ("Mrs. Merrow", "Somebody has stitched a lily into the cushion."), ("Dr. Ambrose", "It smells of carbolic."),
    ("Adelaide", "The best view of both doors."), ("Pip", "A book is under the cushion, to make it higher."), ("Mlle. Odile", "Your fingers start to tap on the table."), ("You", "It is exactly your height."),
    ("Mr. Finch", "From here everybody is in the picture."), ("Uncle Obadiah", "He was always late. The seat is still cold."), ("Aunt Constance", "The soup plate looks at you with disapproval."),
    ("The Reverend", "He asked for the place nearest the sherry."), ("Ivy, if she comes", "Nobody has sat here. They always lay it anyway."), ("Mrs. Tansy", "Forty years, and the varnish is not worn at all."),
]
PROPS = {
    "haunted_table_table": prop(table(), script="haunted/table/table", merge=True),
    "haunted_table_chair": chair(),
    "haunted_table_sideboard": sideboard(),
    "haunted_table_fireplace": fireplace(),
    "haunted_table_gasolier": gasolier(),
    "haunted_table_curtains": curtains(),
    "haunted_table_gong": gong(),
    "haunted_table_hatch": hatch(),
    "haunted_table_portrait": portrait_frame(.6, .75),
    "haunted_table_portrait_tall": portrait_frame(.8, 1.0),
    "haunted_table_slate": prop([b(.56, .74, .02, 0, -.37, .012, "#16191a r0.85")] + [b(.62, .04, .035, 0, y, .018, WOOD, r=.006) for y in (-.4, .36)] + [b(.04, .8, .035, x, -.4, .018, WOOD, r=.006) for x in (-.29, .29)]
        + [b(.4, .015, .05, 0, -.41, .04, WOOD), cyl(.01, .05, .1, -.415, .05, "#e8e4da r1", turn=[0, 20, 90])], script="haunted/table/slate", merge=True),
    "haunted_table_cake": prop([lathe([[0, 0], [.08, 0], [.075, .012], [.02, .03], [.018, .08], [.05, .1], [.155, .108], [.158, .116], [0, .114]], 0, 0, 0, CHINA, sides=28), lathe([[.148, .107], [.159, .111], [.159, .118], [.148, .117]], 0, 0, 0, BAND, sides=28)], script="haunted/table/cake"),
    "haunted_table_sherry": prop([lathe([[0, 0], [.17, 0], [.175, .012], [.168, .012], [0, .006]], 0, 0, 0, SILVER, sides=28)], script="haunted/table/sherry"),
    "haunted_table_carpet": prop(script="haunted/table/carpet"),
    "haunted_table_writing": prop(script="haunted/table/writing"),
    "haunted_table_web": prop(cobweb(0, 0, 0, .7), merge=True),
    "haunted_table_plant_stand": prop([*leg(.62, 0, 0, r=.06), s(.34, .03, .34, 0, .62, 0, WOOD, r=.012), hit(.2, .6, .2, 0, 0, 0), b(.3, .03, .3, 0, .02, 0, WOOD, r=.01),
        lathe([[0, 0], [.09, 0], [.13, .1], [.15, .2], [.16, .22], [.14, .22], [.12, .18], [0, .17]], 0, .65, 0, "#23382e r0.25", sides=22),
        *[tube([[math.cos(a) * .02, .82, math.sin(a) * .02], [math.cos(a) * .12, 1.05 + .05 * (i % 3), math.sin(a) * .12], [math.cos(a) * (.27 + .04 * (i % 2)), 1.0 - .06 * (i % 3), math.sin(a) * .3]], .004, "#4b3a22 r1", sides=4) for i, a in enumerate(k * 2.4 for k in range(11))],
        *[b(.1, .003, .05, math.cos(a) * .26, .98 - .06 * (i % 3), math.sin(a) * .28, "#5a4426 r1", turn=[25, -math.degrees(a), -40], shape="sphere", sides=6) for i, a in enumerate(k * 2.4 for k in range(11))]], merge=True),
}

TX, TZ = 7.95, 11.2 # The middle of the table.


def chairs():
    out = []
    for i, (x, z, yaw) in enumerate(PLACES):
        cx, cz = (x - .52, z) if i == 0 else (x, z + (-.44 if z < 0 else .44))
        name, says = SAYS[i]
        out.append(P(f"table_chair_{i}", "haunted_table_chair", TX + cx, TZ + cz, yaw, place=i, who=name, says=says))
    return out


PLACED = on(1,
    P("table_carpet", "haunted_table_carpet", TX, TZ),
    P("table_table", "haunted_table_table", TX, TZ), *chairs(),
    P("table_sideboard", "haunted_table_sideboard", 8, 7.86),
    P("table_cake", "haunted_table_cake", 7.55, 7.9, y=.95), P("table_sherry", "haunted_table_sherry", 8.4, 7.9, y=.95),
    P("table_fireplace", "haunted_table_fireplace", 8, 14.62, 180),
    P("table_mantel_candle_1", "haunted_house_candle", 7.3, 14.52, y=1.18, height=.16), P("table_mantel_candle_2", "haunted_house_candle", 8.7, 14.52, y=1.18, height=.09),
    P("table_over_mantel", "haunted_table_portrait_tall", 8, 14.715, 180, y=2.05, work="lavinia", title="Mrs. Josiah Merrow", wide=.8, high=1.0),
    P("table_portrait_1", "haunted_table_portrait", 4.09, 10.3, 90, y=1.95, work="obadiah", title="Uncle Obadiah, who was late"),
    P("table_portrait_2", "haunted_table_portrait", 4.09, 11.5, 90, y=1.95, work="constance", title="Aunt Constance, who was not"),
    P("table_portrait_3", "haunted_table_portrait", 4.09, 12.7, 90, y=1.95, work="reverend", title="The Reverend Thrupp, a frequent guest"),
    P("table_gong", "haunted_table_gong", 4.55, 14.0, 55),
    P("table_hatch", "haunted_table_hatch", 11.92, 13.7, -90),
    P("table_slate", "haunted_table_slate", 11.92, 9.75, -90, y=1.55),
    P("table_gasolier", "haunted_table_gasolier", TX, TZ, y=2.2),
    P("table_bracket_1", "haunted_house_bracket", 4.09, 9.55, 90, y=1.8), P("table_bracket_2", "haunted_house_bracket", 4.09, 13.4, 90, y=1.8), P("table_bracket_3", "haunted_house_bracket", 11.91, 12.55, -90, y=1.8),
    P("table_curtains_1", "haunted_table_curtains", 6.4, 7.58), P("table_curtains_2", "haunted_table_curtains", 9.6, 7.58),
    P("table_curtains_3", "haunted_table_curtains", 6, 14.85, 180), P("table_curtains_4", "haunted_table_curtains", 10, 14.85, 180),
    P("table_plant", "haunted_table_plant_stand", 11.5, 8.05),
    P("table_writing_wall", "haunted_table_writing", 10.95, 14.83, 180, y=1.75, text="She never\nsat down.", height=.2),
    P("table_web_1", "haunted_table_web", 4.1, 7.62, y=3.3), P("table_web_2", "haunted_table_web", 11.88, 14.8, 180, y=3.3),
)
LIGHTS = on(1,
    Lt("table_light_candles", TX, TZ, 1.55, e=.6, r=6, c=FIRELIGHT, panel=False),
    Lt("table_light_gas", TX, TZ, 2.5, e=.5, r=6, c=FIRELIGHT, panel=False),
    Lt("table_light_fire", 8, 13.9, .6, e=.5, r=5, c="#ff8c44", panel=False),
    Lt("table_light_west", 4.5, 11.5, 1.95, e=.3, r=4.5, c=FIRELIGHT, panel=False),
    Lt("table_light_east", 11.6, 12.5, 1.95, e=.25, r=4, c=FIRELIGHT, panel=False),
)
VIEWS = [
    {"name": "haunted_dining", "level": 66, "at": [4.7, 1.67, 14.3], "yaw": -52, "pitch": -10},
    {"name": "haunted_dining_place", "level": 66, "at": [9.6, 1.45, 9.4], "yaw": 160, "pitch": -28},
]
