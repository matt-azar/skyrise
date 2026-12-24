"""The laboratory in the cellar: Dr. Merrow's life machine and everything he left round it.

The machine's origin is under the middle of its table. Its numbers match those in
game/props/haunted/lab/machine.gd, which makes the moving parts.
"""
import math

from floor_kit import *

WOOD, IRON, BRASS, SLATE = "haunted_wood", "haunted_iron", "haunted_brass", "#26282a r0.35"
COPPER, GLASS, CERAMIC, PAPER = "#b06a3a r0.25 m1", "#c8dcdc r0.04 a0.2", "#e4ddd0 r0.2", "#e8dcbc r0.9"
LAB = "haunted/lab/"


def leg(h, r=0.035):
    """A turned table leg of height h."""
    return [[0, 0], [r * .55, 0], [r * .8, .02], [r * .55, .05], [r * .7, .1], [r * .95, h * .35], [r * .65, h * .55], [r * 1.1, h * .62], [r * .7, h * .66], [r, h * .7], [r, h], [0, h]]


def legs(w, d, h, mat=WOOD, r=0.035, inset=.06):
    return [lathe(leg(h, r), x, 0, z, mat, sides=12) for x in (-w / 2 + inset, w / 2 - inset) for z in (-d / 2 + inset, d / 2 - inset)]


def table(w, d, h, top=WOOD, apron=.1, r=.035, solid=True):
    """A table with turned legs, an apron and a molded top."""
    parts = legs(w, d, h - .035, r=r) + [b(w, .02, d, 0, h - .02, 0, top, .006), b(w - .03, .016, d - .03, 0, h - .036, 0, WOOD, .005)]
    for z in (-1, 1):
        parts.append(b(w - .14, apron, .02, 0, h - .036 - apron, z * (d / 2 - .06), WOOD))
    for x in (-1, 1):
        parts.append(b(.02, apron, d - .14, x * (w / 2 - .06), h - .036 - apron, 0, WOOD))
    return parts + ([hit(w, h, d, 0, 0, 0)] if solid else [])


def books(x, y, z, colors, tilt=0):
    out = []
    for i, c in enumerate(colors):
        w, h = .028 + .012 * ((i * 7) % 3), .2 + .02 * ((i * 5) % 4)
        out += [b(w, h, .15, x + w / 2, y, z, c, .004), b(w + .001, .008, .1512, x + w / 2, y + h * .75, z, "haunted_brass"), b(w - .008, h - .012, .004, x + w / 2, y + .006, z - .0765, PAPER)]
        x += w + .002
    return out


def ring_path(r, n=28, y=0):
    return [[r * math.sin(math.tau * i / n), y, r * math.cos(math.tau * i / n)] for i in range(n + 1)]


def machine():
    p = []
    # The brass table.
    p += [b(1.9, .03, .8, 0, .91, 0, BRASS, .012), b(1.86, .06, .76, 0, .85, 0, "#5a3a1c r0.35 m0.4", .01)]
    p += [tube([[x, .97, -.36] for x in (-.9, .9)], .012, BRASS)] + [tube([[-.9, .94, -.36], [-.9, .97, -.36]], .012, BRASS), tube([[.9, .94, -.36], [.9, .97, -.36]], .012, BRASS)]
    for x in (-.62, .62):
        p += [lathe([[0, 0], [.2, 0], [.21, .02], [.18, .05], [.07, .09], [.05, .2], [.075, .3], [.05, .4], [.05, .62], [.09, .7], [.16, .78], [.17, .85], [0, .85]], x, 0, 0, IRON, sides=20)]
    p += [tube([[-.62, .3, 0], [.62, .3, 0]], .02, IRON), cyl(.16, .05, 0, .275, 0, IRON, turn=[90, 0, 0]), hit(1.9, .94, .8, 0, 0, 0)]
    p += [lathe([[0, 0], [.21, 0], [.21, .02], [.19, .04], [0, .04]], 0, .94, 0, WOOD), b(.16, .045, .012, 0, .93, .2, BRASS, .003)]
    for i in range(4): # Straps on the jar.
        a = math.radians(45 + 90 * i)
        p.append(tube([[.17 * math.sin(a), .98, .17 * math.cos(a)], [.176 * math.sin(a), 1.28, .176 * math.cos(a)]], .005, BRASS, sides=6))
    p.append(tube(ring_path(.176, y=1.28), .006, BRASS, sides=6))
    # Leyden jars in two banks.
    for side in (-1, 1):
        x0, z0 = side * 2.1, -.17
        p += [b(.76, .04, .76, x0, .46, z0, WOOD, .01), b(.7, .03, .7, x0, .14, z0, WOOD, .006), hit(.76, 1.1, .76, x0, 0, z0)]
        p += [lathe(leg(.46, .035), x0 + a * .32, 0, z0 + c * .32, WOOD, sides=12) for a in (-1, 1) for c in (-1, 1)]
        for i in range(4):
            x, z = x0 + (.17 if i % 2 == 0 else -.17), -.34 * (i // 2)
            p += [lathe([[0, 0], [.124, 0], [.127, .01], [.127, .33], [.1, .37], [.095, .4]], x, .5, z, GLASS, sides=20), lathe([[.128, .0], [.1295, .0], [.1295, .14], [.128, .14]], x, .5, z, "#b8b4a8 r0.3 m1", sides=20)]
            p += [lathe([[0, 0], [.1, 0], [.1, .035], [0, .035]], x, .895, z, WOOD, sides=18), tube([[0, 0, 0], [0, .2, 0]], .008, BRASS, x, .9, z), sph(.06, .06, .06, x, 1.08, z, BRASS, sides=14)]
        for z in (0, -.34):
            p.append(tube([[-.17, 0, 0], [.17, 0, 0]], .007, BRASS, x0, 1.11, z))
        p.append(tube([[0, 0, -.34], [0, 0, 0]], .007, BRASS, x0, 1.11, 0))
        p += [b(.14, .1, .12, x0, .17, z0, "#6a2a24 r0.8"), lathe([[0, 0], [.06, 0], [.07, .1], [.05, .2], [.05, .22], [0, .22]], x0 + .2, .17, z0, "#3a4a44 r0.3", sides=14)]
    # The funnel.
    p += [lathe([[.012, 0], [.016, .12], [.03, .16], [.13, .3], [.137, .3], [.036, .155], [.022, .12], [.018, 0]], 2.1, 1.06, .36, COPPER, sides=24), tube([[0, 0, 0], [0, -.35, 0], [0, -.42, -.05], [0, -.42, -.12]], .012, COPPER, 2.1, 1.07, .36)]
    p += [tube(ring_path(.07), .006, IRON, 2.1, 1.24, .36), tube([[0, 0, 0], [0, 0, -.1]], .008, IRON, 2.1, 1.24, .29)]
    # Two Jacob's ladders.
    for side in (-1, 1):
        x = side * 1.5
        p += [b(.34, .06, .34, x, 0, -1.55, SLATE, .01), b(.26, .7, .26, x, .06, -1.55, WOOD, .01), b(.32, .05, .32, x, .76, -1.55, WOOD, .012), hit(.34, 2.0, .34, x, 0, -1.55)]
        p += [b(.2, .5, .012, x, .16, -1.418, "#4a2c18 r0.5", .004)]
        for k in (-1, 1):
            p.append(lathe([[0, 0], [.035, 0], [.05, .03], [.032, .05], [.05, .08], [.032, .1], [.05, .13], [.032, .15], [.045, .18], [.02, .21], [0, .21]], x + k * .075, .81, -1.55, CERAMIC, sides=16))
            p.append(tube([[k * .075, 1.0, 0], [k * .06, 1.06, 0], [k * .03, 1.12, 0], [k * .05, 1.5, 0], [k * .1, 2.2, 0], [k * .17, 2.76, 0], [k * .24, 2.86, 0]], .007, COPPER, x, 0, -1.55))
    # The hoop that hangs over the table, and its cables.
    p += [tube(ring_path(.5), .022, BRASS, 0, 2.2, 0, sides=10), tube(ring_path(.3), .01, COPPER, 0, 2.26, 0)]
    for i in range(3):
        a = math.tau * i / 3
        p.append(tube([[.5 * math.sin(a), 2.2, .5 * math.cos(a)], [.1 * math.sin(a), 2.95, .1 * math.cos(a)], [0, 3.2, 0]], .008, IRON))
    for i in range(5):
        a = math.tau * i / 5
        p += [lathe([[0, 0], [.012, .02], [.018, .06], [.008, .09], [.03, .11], [.03, .13], [0, .14]], .5 * math.sin(a), 2.08, .5 * math.cos(a), BRASS, sides=12)]
    p.append(lathe([[0, 0], [.1, .01], [.12, .06], [.03, .1], [0, .1]], 0, 3.1, 0, BRASS))
    swag = lambda a, c, drop, r=.012, mat="#1c1a1c r0.8": tube([[a[k] + (c[k] - a[k]) * i / 12 - (drop * math.sin(math.pi * i / 12) if k == 1 else 0) for k in range(3)] for i in range(13)], r, mat, sides=6)
    for side in (-1, 1):
        p += [swag((side * .5, 2.22, 0), (side * 2.1, 1.13, -.17), .28), swag((side * 1.26, 2.84, -1.55), (side * .3, 2.2, -.4), .25), swag((side * 2.1, 1.13, -.34), (side * 1.4, 2.0, -3.95), .3)]
        p += [swag((side * .9, .3, -.1), (side * .9, .05, -1.4), .0), swag((side * .9, .05, -1.4), (side * .7, .06, -3.7), .02)]
    # The switchboard: a slate panel in a wooden frame, on a cabinet.
    p += [b(3.5, .8, .5, 0, .06, -4.12, WOOD, .01), b(3.56, .06, .54, 0, 0, -4.12, WOOD), b(3.6, .045, .58, 0, .86, -4.1, WOOD, .014), hit(3.5, 2.2, .5, 0, 0, -4.15)]
    for i in range(6):
        x = -1.45 + i * .58
        p += [b(.5, .62, .02, x, .15, -3.875, WOOD, .008), b(.38, .5, .02, x, .21, -3.868, "#3a2414 r0.4", .008), sph(.028, .028, .028, x + .2, .48, -3.85, BRASS, sides=10)]
    p += [b(3.3, 1.16, .07, 0, .92, -3.965, SLATE), b(3.5, .09, .13, 0, 2.06, -3.95, WOOD, .012), b(3.62, .05, .2, 0, 2.15, -3.95, WOOD, .014)]
    p += [b(.09, 1.16, .12, x, .9, -3.95, WOOD, .01) for x in (-1.69, 1.69)]
    for x in (-.62, 0, .62):
        p += [cyl(.46, .03, x, 1.435, -3.92, BRASS, turn=[90, 0, 0]), cyl(.42, .034, x, 1.433, -3.92, "#eadfc0 r0.6", turn=[90, 0, 0]), b(.34, .075, .02, x, 1.122, -3.93, "#1a1512 r0.4", .004)]
        for n in range(19):
            a = math.radians(135 - n * 15)
            p.append(b(.004, .018, .002, x - math.sin(a) * .197, 1.45 + math.cos(a) * .197 - .009, -3.9, "#1c1610", turn=[0, 0, math.degrees(a)]))
    p += [cyl(.24, .03, 0, 1.875, -3.92, BRASS, turn=[90, 0, 0]), cyl(.21, .034, 0, 1.873, -3.92, "#eadfc0 r0.6", turn=[90, 0, 0])]
    # Knife switch, fuses and lamps on the slate.
    p += [b(.24, .5, .03, -1.32, 1.17, -3.92, "#4a2c18 r0.4", .008)]
    for k in (-.05, .05):
        p += [b(.03, .05, .06, -1.32 + k, 1.265, -3.88, COPPER, .004), b(.03, .06, .07, -1.32 + k, 1.51, -3.885, COPPER, .004)]
    for i in range(3):
        for k in range(2):
            x, y = 1.12 + i * .2, 1.2 + k * .36
            p += [cyl(.075, .02, x, y + .02, -3.92, CERAMIC, turn=[90, 0, 0]), lathe([[0, 0], [.028, 0], [.036, .03], [.034, .06], [.012, .085], [0, .087]], x, y - .013, -3.875, "#ffd9a0 r0.05 a0.45", sides=14, turn=[90, 0, 0])]
    p += [tube([[-1.15, 1.8, 0], [-.4, 1.92, 0], [-.13, 1.88, 0]], .006, COPPER, 0, 0, -3.92, sides=6), tube([[.13, 1.88, 0], [.4, 1.92, 0], [1.12, 1.75, 0], [1.12, 1.62, 0]], .006, COPPER, 0, 0, -3.92, sides=6)]
    p += [b(.8, .07, .006, 0, 2.07, -3.88, BRASS, .002)]
    # Pillars for the glass globes.
    for x in (-2.35, 2.35):
        p += [lathe([[0, 0], [.2, 0], [.2, .04], [.15, .09], [.1, .13], [.085, .5], [.1, .9], [.15, .98], [.16, 1.05], [.07, 1.1], [.05, 1.17], [.1, 1.215], [.105, 1.23], [.095, 1.235], [0, 1.2]], x, 0, -3.75, WOOD, sides=24), lathe([[.1, 0], [.12, .012], [.1, .03]], x, 1.2, -3.75, BRASS), hit(.36, 1.2, .36, x, 0, -3.75)]
        p.append(sph(.41, .41, .41, x, 1.215, -3.75, "#b8c8e8 r0.02 a0.08", sides=28))
    # The electric engine with the crank.
    x, z = 3.12, 1.9
    p += [b(.46, .72, 1.1, x, .05, z, WOOD, .012), b(.52, .05, 1.16, x, 0, z, WOOD), b(.52, .035, 1.16, x, .77, z, WOOD, .012), hit(.5, 1.75, 1.1, x, 0, z)]
    for k in (-1, 1):
        p += [b(.012, .5, .42, x - .235, .16, z + k * .26, "#3a2414 r0.4", .004)]
        p += [lathe([[0, 0], [.04, 0], [.045, .02], [.022, .05], [.018, .3], [.028, .5], [.03, .56], [0, .6]], 3.0 + k * .15, .8, z, BRASS, sides=14)]
        p += [lathe([[0, 0], [.035, 0], [.045, .03], [.03, .05], [.045, .08], [.03, .1], [.045, .13], [.03, .16], [.02, .2], [.018, .42], [0, .42]], 3.0, .8, z + k * .5, CERAMIC, sides=14), sph(.09, .09, .09, 3.0, 1.2, z + k * .5, BRASS, sides=16)]
        p += [tube([[0, 1.25, k * .5], [0, 1.32, k * .47], [0, 1.32, k * .3]], .007, BRASS, 3.0, 0, z)]
    p += [tube([[-.19, 1.32, 0], [.19, 1.32, 0]], .012, IRON, 3.0, 0, z), tube([[-.21, .88, 0], [.1, .88, 0]], .012, IRON, 3.0, 0, z)]
    p += [tube([[-.17, .88, -.05], [-.17, 1.32, -.035]], .004, "#3a2414 r0.8", 3.0, 0, z, sides=6), tube([[-.17, .88, .05], [-.17, 1.32, .035]], .004, "#3a2414 r0.8", 3.0, 0, z, sides=6)]
    p.append(tube([[3.0, 1.24, 1.4], [2.7, 1.3, .9], [2.35, 1.35, .3], [2.27, 1.13, 0]], .009, COPPER))
    return p


def chemistry():
    p = []
    for x in (-.98, 0, .98): # Drawers under a soapstone top.
        p += [b(.6 if x else 1.36, .78, .56, x, .08, -.02, WOOD, .008)]
    p += [b(2.56, .08, .5, 0, 0, -.04, "#1c120a r0.7"), b(2.7, .05, .74, 0, .87, .02, "#34383a r0.3", .008), hit(2.66, .92, .7, 0, 0, 0)]
    for i in range(4):
        x = -.96 + i * .64
        for k in range(3):
            p += [b(.56, .2, .02, x, .13 + k * .235, .262, WOOD, .008), b(.44, .12, .012, x, .17 + k * .235, .27, "#3a2414 r0.4", .004), sph(.026, .026, .026, x, .22 + k * .235, .29, BRASS, sides=10)]
    # Shelves for the reagents.
    for x in (-1.26, 1.26):
        p += [b(.035, .66, .2, x, .92, -.22, WOOD, .006), lathe([[0, 0], [.016, 0], [.024, .02], [.012, .035], [0, .05]], x, 1.58, -.22, BRASS, sides=12)]
    p += [b(2.5, .025, .2, 0, 1.17, -.2, WOOD, .005), b(2.5, .078, .012, 0, 1.116, -.098, "#e2d3aa r0.8", .003), b(2.52, .025, .2, 0, 1.55, -.22, WOOD, .005), b(2.5, .62, .012, 0, .94, -.31, "#3a2414 r0.6")]
    p += [b(.42, .1, .01, 1.02, 1.42, -.255, "#1a1512 r0.4", .003)]
    # The burner's tripod.
    p += [tube(ring_path(.062), .005, IRON, 0, 1.052, .12)] + [tube([[.06 * math.sin(a), 1.052, .06 * math.cos(a)], [.1 * math.sin(a), .925, .1 * math.cos(a)]], .005, IRON, 0, 0, .12) for a in (0, 2.094, 4.189)]
    p += [cyl(.13, .003, 0, 1.054, .12, "#8a8880 r0.6 m0.6"), lathe([[0, 0], [.045, 0], [.045, .01], [.014, .02], [.012, .075], [0, .075]], 0, .92, .12, BRASS, sides=18), tube([[0, .935, 0], [.1, .925, .08], [.24, .925, .14], [.32, .935, .18]], .006, "#5a2a20 r0.8", 0, 0, .12), lathe([[0, 0], [.03, 0], [.03, .02], [.012, .03], [.012, .06], [0, .06]], .32, .92, .3, BRASS, sides=14), b(.05, .008, .012, .32, .98, .3, BRASS)]
    # Glassware that has seen use.
    for x, kind in ((-1.1, 0), (-.95, 1), (-.8, 2), (.74, 1), (.9, 0)):
        c = ("#4a7ad0", "#c04a3a", "#5aa05a")[kind]
        shape = ([[0, 0], [.05, 0], [.052, .008], [.016, .09], [.016, .14], [.02, .145]], [[0, 0], [.03, 0], [.05, .03], [.05, .05], [.016, .09], [.015, .17], [.019, .175]], [[0, 0], [.035, 0], [.036, .11], [.041, .118]])[kind]
        p += [lathe(shape, x, .92, .05, GLASS, sides=16), lathe([[0, .003], [shape[1][0] * .9, .004], [shape[1][0] * (.85 if kind else .6), .035], [0, .035]], x, .92, .05, c + " r0.1 a0.8", sides=16)]
    p += [b(.3, .012, .06, 1.08, .92, .14, WOOD, .003), b(.3, .012, .06, 1.08, 1.02, .14, WOOD, .003), b(.012, .11, .06, .94, .92, .14, WOOD), b(.012, .11, .06, 1.22, .92, .14, WOOD)]
    for i in range(6):
        c = ("#d04a4a", "#4ab0a0", "#d0b040", "#6a50b0", "#e8e4d8", "#50a050")[i]
        p += [lathe([[0, 0], [.008, .004], [.0095, .14], [.012, .142]], .97 + i * .044, .932, .14, GLASS, sides=10), lathe([[0, .003], [.0075, .006], [.008, .06 + .008 * (i % 3)], [0, .06 + .008 * (i % 3)]], .97 + i * .044, .932, .14, c + " r0.1", sides=10)]
    p += books(-1.18, 1.575, -.22, ["#3a1c18 r0.6", "#1c2c38 r0.6", "#4a3a1c r0.6", "#20301f r0.6", "#3a1c18 r0.6", "#2a2028 r0.6"])
    p += [sph(.17, .2, .19, .2, 1.575, -.21, "haunted_bone"), b(.11, .06, .07, .2, 1.56, -.135, "haunted_bone", .015)]
    p += [sph(.04, .038, .02, .2 + s_ * .035, 1.655, -.122, "#0c0a08 r1", sides=10) for s_ in (-1, 1)]
    p += [lathe([[0, 0], [.05, 0], [.052, .1], [.06, .12]], -.35, 1.575, -.2, CERAMIC, sides=16), lathe([[0, 0], [.014, .01], [.01, .06], [.007, .15], [.012, .17], [0, .175]], -.34, 1.6, -.2, CERAMIC, sides=10, turn=[0, 0, -18]), lathe([[0, 0], [.06, 0], [.065, .02], [.02, .05], [.055, .1], [.055, .21], [.02, .25], [.02, .27], [0, .27]], .7, 1.575, -.22, "#4a2c10 r0.08 a0.8", sides=18), lathe([[0, 0], [.04, 0], [.045, .12], [.03, .15], [.02, .17], [0, .17]], .92, 1.575, -.22, "#1c3a48 r0.08 a0.85", sides=16)]
    return p


def desk_telegraph():
    p = table(1.3, .6, .76)
    y = .76
    p += [b(.62, .025, .34, 0, y, .05, "#4a2c18 r0.35", .006)]
    k = lambda x, z: (x, z + .02)
    # The key's frame, the sounder and a reel of paper tape.
    p += [b(.12, .012, .18, -.12, y + .025, .02, BRASS, .003), b(.012, .045, .02, -.145, y + .037, .02, BRASS), b(.012, .045, .02, -.095, y + .037, .02, BRASS), cyl(.02, .012, -.12, y + .037, .12, BRASS)]
    for x in (.02, .07):
        p += [lathe([[0, 0], [.018, 0], [.018, .05], [0, .05]], x, y + .03, -.05, "#6a2a1c r0.6", sides=14)]
    p += [b(.09, .008, .02, .045, y + .09, -.05, BRASS), b(.008, .075, .02, .1, y + .025, -.05, BRASS)]
    p += [b(.26, .046, .2, .24, y + .025, .1, WOOD, .005), b(.225, .002, .12, .24, y + .071, .1, "#f0e8d0 r0.9"), cyl(.12, .02, .24, y + .09, -.04, "#f0e8d0 r0.9", turn=[90, 0, 0]), tube([[0, .0, -.04], [0, .1, -.04]], .006, BRASS, .24, y + .07, .0)]
    for x in (-.24, -.27):
        p.append(lathe([[0, 0], [.012, 0], [.012, .012], [.005, .016], [.01, .026], [0, .028]], x, y + .025, .0, BRASS, sides=12))
    p += [lathe([[0, 0], [.05, 0], [.055, .012], [.055, .11], [.045, .125], [.045, .13]], -.5, y, -.12, GLASS, sides=16), lathe([[0, .004], [.05, .005], [.05, .08], [0, .08]], -.5, y, -.12, "#3a6a8a r0.1 a0.7", sides=16), cyl(.025, .14, -.5, y + .02, -.12, "#4a4a4a r0.5 m0.8"), tube([[-.5, .15, -.12], [-.44, .17, -.06], [-.36, .04, -.02], [-.27, .04, 0]], .003, COPPER, 0, y, 0, sides=5)]
    return p


def desk_phonograph():
    p = table(1.35, .62, .76)
    for x in (-.4, .4):
        p += [b(.4, .1, .02, x, .625, .262, WOOD, .006), sph(.024, .024, .024, x, .663, .28, BRASS, sides=10)]
    return p


def phonograph():
    """A cylinder phonograph with a flower of a horn. The origin is on the table."""
    p = [b(.42, .14, .26, 0, 0, -.02, WOOD, .008), b(.46, .02, .3, 0, 0, -.02, WOOD, .006), b(.46, .018, .3, 0, .135, -.02, WOOD, .006), b(.2, .05, .003, 0, .05, .112, BRASS, .001)]
    for x in (-.1, .06):
        p.append(b(.014, .09, .03, x, .15, .02, IRON))
    p += [tube([[-.12, .235, .02], [.1, .235, .02]], .006, IRON), tube([[.22, .07, -.02], [.27, .07, -.02], [.27, .0, -.02], [.3, .0, -.02]], .006, IRON, 0, .04, 0), tube([[-.14, .355, 0], [.12, .355, 0]], .006, BRASS), b(.012, .22, .02, -.13, .15, -.01, BRASS), b(.012, .22, .02, .11, .15, -.01, BRASS)]
    # The horn, bent up and forward.
    p.append(tube([[0, .345, .015], [0, .42, -.05], [0, .5, -.06]], .011, BRASS))
    p.append(lathe([[.011, 0], [.02, .1], [.04, .2], [.08, .29], [.15, .36], [.19, .385], [.186, .388], [.146, .365], [.075, .294], [.034, .2]], 0, .45, .08, "#4a1c2c r0.3 m0.4", sides=22, turn=[48, 0, 0]))
    return p


def microscope_table():
    return table(1.25, .56, .8)


def microscope():
    """The origin is on the table."""
    p = [b(.1, .002, .06, .16, 0, .06, "#8a6a48 r0.8")]
    for i in range(5):
        p.append(b(.016, .0014, .052, .124 + i * .018, .002, .06, "#cfe4e6 r0.05"))
    return p


def galvanometer():
    p = [b(.42, .03, .24, 0, 0, 0, WOOD, .008), b(.36, .29, .11, 0, .03, 0, WOOD, .02), cyl(.34, .02, 0, .17 - .01, .062, BRASS, turn=[90, 0, 0]), cyl(.315, .024, 0, .17 - .012, .063, "#eadfc0 r0.6", turn=[90, 0, 0]), b(.36, .1, .012, 0, .03, .06, WOOD, .004)]
    for x in (-1, 1):
        p += [tube([[x * .21, .02, .06], [x * .23, .02, .14], [x * .2, .02, .19]], .003, "#2a1c1c r0.8", sides=5), lathe([[0, 0], [.012, 0], [.014, .01], [.014, .09], [.012, .1], [0, .1]], x * .16, -.035, .19, BRASS, sides=14, turn=[0, 0, 90])]
    return p


def blackboard():
    p = [b(2.3, 1.12, .02, 0, .1, .01, "#1c2622 r0.85")]
    for x in (-1.18, 1.18):
        p.append(b(.07, 1.26, .045, x, .03, .012, WOOD, .008))
    for y in (.03, 1.22):
        p.append(b(2.43, .07, .045, 0, y, .012, WOOD, .008))
    p += [b(2.2, .018, .09, 0, .02, .05, WOOD, .005), b(.13, .035, .05, .6, .038, .05, "#4a4038 r0.95", .006), b(.13, .012, .05, .6, .072, .05, WOOD, .004)]
    p += [cyl(.01, .07, -.3 + i * .09, .012, .06 - .01 * (i % 2), c, turn=[0, 20 * i, 90]) for i, c in enumerate(("#f0f0ea", "#e8b0a0", "#f0f0ea"))]
    for i in range(7): # Old sums, half wiped.
        p.append(b(.35 + .1 * (i % 3), .05, .001, -.7 + .33 * i * (1 if i % 2 else .7), .2 + .13 * i, .0206, "#3a4440 r0.95 a0.35", turn=[0, 0, 4 * (i % 3 - 1)]))
    return p


def fluoroscope():
    """A tall cabinet with a glass plate to put a hand behind."""
    p = [b(.66, .1, .42, 0, 0, -.06, WOOD, .01), b(.6, .86, .34, 0, .1, -.06, WOOD, .01), b(.66, .04, .42, 0, .95, -.05, WOOD, .012), hit(.64, 1.8, .4, 0, 0, -.06)]
    p += [b(.42, .6, .014, 0, .22, .114, "#3a2414 r0.4", .006), sph(.03, .03, .03, .24, .5, .12, BRASS, sides=10)]
    for x in (-1, 1):
        p += [b(.07, .66, .1, x * .22, .99, .08, WOOD, .01), b(.05, .66, .22, x * .27, .99, -.12, WOOD, .01)]
    p += [b(.52, .1, .1, 0, 1.55, .08, WOOD, .012), b(.52, .06, .1, 0, .99, .08, WOOD, .012), b(.6, .05, .4, 0, 1.64, -.06, WOOD, .014), b(.4, .05, .006, 0, 1.575, .132, BRASS, .002), b(.54, .6, .02, 0, 1.0, -.24, "#1a1210 r0.8")]
    p += [b(.02, .46, .02, x * .19, 1.07, .125, BRASS, .004) for x in (-1, 1)] + [b(.4, .02, .02, 0, y, .125, BRASS, .004) for y in (1.06, 1.52)]
    # The tube, glowing a little above.
    p += [sph(.17, .17, .17, 0, 1.78, -.08, "#c8f0d0 r0.03 a0.25", sides=20), tube([[-.24, .06, 0], [-.05, .06, 0]], .018, "#d8f0dc r0.05 a0.4", 0, 1.8, -.08), tube([[.05, .06, 0], [.24, .06, 0]], .018, "#d8f0dc r0.05 a0.4", 0, 1.8, -.08), cyl(.05, .006, -.02, 1.84, -.08, COPPER, turn=[0, 0, 60]), sph(.03, .03, .03, .03, 1.85, -.08, "#b0ffc0 g1.5", sides=10)]
    for x in (-.24, .24):
        p += [tube([[x, 0, 0], [x, .18, 0]], .008, BRASS, 0, 1.69, -.08), sph(.05, .05, .05, x, 1.84, -.08, BRASS, sides=12)]
    return p


def stand():
    """What Bartholomew hangs on."""
    p = [lathe([[0, 0], [.24, 0], [.245, .025], [.2, .04], [.04, .06], [.02, .1], [0, .1]], 0, 0, -.1, IRON), tube([[0, .08, -.16], [0, 1.72, -.16], [0, 1.78, -.13], [0, 1.77, -.04], [0, 1.72, -.02]], .009, IRON), hit(.5, 1.75, .3, 0, 0, -.04)]
    return p


def shelf(w, rows=(0,), d=.26):
    p = []
    for y in rows:
        p += [b(w, .028, d, 0, y, 0, WOOD, .006)]
        for x in (-w / 2 + .16, w / 2 - .16):
            p += [tube([[x, -.2, -d / 2 + .01], [x, -.01, -d / 2 + .01]], .008, IRON, 0, y, 0), tube([[x, -.19, -d / 2 + .01], [x, -.12, -.02], [x, -.01, d / 2 - .05]], .007, IRON, 0, y, 0)]
    return p


def armchair():
    p = [hit(.62, .42, .6, 0, 0, 0), hit(.62, .6, .1, 0, .42, -.28)]
    return p


def side_table():
    return [lathe([[0, 0], [.22, 0], [.22, .02], [.06, .06], [.03, .12], [.045, .3], [.025, .5], [.06, .54], [.24, .56], [.25, .575], [.24, .59], [0, .59]], 0, 0, 0, WOOD), hit(.4, .59, .4, 0, 0, 0), b(.2, .03, .14, .02, .59, 0, "#3a1c18 r0.6", .004), b(.19, .024, .13, .02, .593, .003, PAPER), b(.2, .006, .14, .02, .62, 0, "#3a1c18 r0.6", .002)]


def stool():
    p = [lathe([[0, 0], [.17, 0], [.18, .012], [.17, .035], [0, .04]], 0, .5, 0, WOOD), hit(.32, .52, .32, 0, 0, 0)]
    for i in range(3):
        a = math.tau * i / 3
        p.append(tube([[.17 * math.sin(a), 0, .17 * math.cos(a)], [.1 * math.sin(a), .5, .1 * math.cos(a)]], .015, WOOD))
    p.append(tube(ring_path(.145), .007, WOOD, 0, .17, 0))
    return p


def coat():
    """His coat and goggles on a peg rail."""
    p = [b(.7, .08, .02, 0, 1.72, .01, WOOD, .006)] + [tube([[x, 1.75, .02], [x, 1.74, .08], [x, 1.78, .1]], .008, BRASS) for x in (-.25, 0, .25)]
    p += [prism([[-.08, 0], [.08, 0], [.19, -.12], [.23, -.6], [.27, -.98], [-.27, -.98], [-.23, -.6], [-.19, -.12]], .07, -.12, 1.7, .07, "#d8d0bc r0.95")]
    p += [tube([[-.17, 1.56, 0], [-.23, 1.2, .03], [-.21, .96, .05]], .045, "#d0c8b4 r0.95", -.12, 0, .07), tube([[.17, 1.56, 0], [.23, 1.2, .03], [.22, .96, .05]], .045, "#d0c8b4 r0.95", -.12, 0, .07)]
    p += [tube([[0, 1.68, .037], [0, .74, .037]], .003, "#8a806c r1", -.12, 0, .07, sides=5)] + [cyl(.02, .006, -.1, 1.5 - i * .16, .11, "#3a3026 r0.4", turn=[90, 0, 0]) for i in range(4)]
    p += [b(.09, .1, .008, -.2, 1.08, .108, "#c4bca8 r0.95", .003), b(.06, .04, .004, -.02, 1.42, .11, "#5a3a24 r0.9 a0.7")]
    return p


def dado(runs, h, mat, cap, off=.004):
    """Glazed tile up a wall, with a cap. Each run is (axis, line, from, to, way in)."""
    p = []
    for axis, at, a, c, way in runs:
        box = lambda y, high, deep, m, r=None: p.append(b(c - a, high, deep, (a + c) / 2, y, at + way * deep / 2, m, r) if axis == "x" else b(deep, high, c - a, at + way * deep / 2, y, (a + c) / 2, m, r))
        box(0, h, off * 2, mat)
        box(h, .05, .03, cap, .008)
        box(0, .12, .02, cap)
    return p


# The laboratory's walls between its doors, counted from the middle of the room.
X, Z = -16, 8.15
LAB_WALLS = [("x", 1.375 - Z, -19.85 - X, -16.73 - X, 1), ("x", 1.375 - Z, -15.27 - X, -12.075 - X, 1), ("x", 14.85 - Z, -19.85 - X, -12.075 - X, -1), ("z", -19.85 - X, 1.375 - Z, 14.85 - Z, 1),
             ("z", -12.075 - X, 1.375 - Z, 3.72 - Z, -1), ("z", -12.075 - X, 5.08 - Z, 12.8 - Z, -1), ("z", -12.075 - X, 14.0 - Z, 14.85 - Z, -1)]

PROPS = {
    "haunted_lab_dado": prop(dado(LAB_WALLS, 1.3, "aq_tile_green", "#16241f r0.25"), merge=True),
    "haunted_lab_machine": prop(machine(), script=LAB + "machine", merge=True),
    "haunted_lab_chemistry": prop(chemistry(), script=LAB + "chemistry", merge=True),
    "haunted_lab_telegraph_desk": prop(desk_telegraph(), merge=True),
    "haunted_lab_telegraph": prop([], script=LAB + "telegraph"),
    "haunted_lab_desk": prop(desk_phonograph(), merge=True),
    "haunted_lab_phonograph": prop(phonograph(), script=LAB + "phonograph", merge=True),
    "haunted_lab_side_bench": prop(microscope_table(), merge=True),
    "haunted_lab_microscope": prop(microscope(), models=[model("vintage_microscope")], script=LAB + "microscope", merge=True),
    "haunted_lab_galvanometer": prop(galvanometer(), script=LAB + "galvanometer", merge=True),
    "haunted_lab_blackboard": prop(blackboard(), script=LAB + "blackboard", merge=True),
    "haunted_lab_fluoroscope": prop(fluoroscope(), script=LAB + "fluoroscope", merge=True),
    "haunted_lab_skeleton": prop(stand(), script=LAB + "skeleton", merge=True),
    "haunted_lab_jars": prop(shelf(1.62, (0, .44)), script=LAB + "jars", merge=True),
    "haunted_lab_chart": prop([], script=LAB + "picture"),
    "haunted_lab_words": prop([], script=LAB + "words"),
    "haunted_lab_web": prop([], script=LAB + "web"),
    "haunted_lab_armchair": prop(armchair(), models=[model("GreenChair_01")], seats=[{"at": [0, .46, .02], "size": [.66, 1.0, .62]}]),
    "haunted_lab_side_table": prop(side_table(), merge=True),
    "haunted_lab_stool": prop(stool(), merge=True, seats=[{"at": [0, .54, 0], "size": [.4, .5, .4]}]),
    "haunted_lab_coat": prop(coat(), merge=True),
    "haunted_lab_rug": prop([b(2.0, .012, 1.4, 0, 0, 0, "#3a1820 r1", .005), b(1.8, .013, 1.2, 0, 0, 0, "#6a4a2c r1", .005), b(1.7, .014, 1.1, 0, 0, 0, "#42202a r1", .005), b(.9, .015, .5, 0, 0, 0, "#6a4a2c r1", .005), b(.8, .016, .4, 0, 0, 0, "#2c1820 r1", .005)], merge=True),
}

CHARTS = (("griffin", "lab_griffin", ["The House Griffin. Guards the good spoons.", "In pencil: ours lives behind the furnace."]),
          ("bat", "lab_umbrella_bat", ["The Umbrella Bat. Generally left on trains.", "In pencil: bit Finch. Finch apologized."]),
          ("fish", "lab_candlefish", ["The Candlefish. Reads by its own light.", "In pencil: borrowed my newspaper."]))
CHART = {k: dict(chart=c, words_said=w) for k, c, w in CHARTS}

PLACED = [
    P("lab_dado", "haunted_lab_dado", X, Z),
    P("lab_machine", "haunted_lab_machine", -16, 10.4, 180),
    P("lab_chemistry", "haunted_lab_chemistry", -19.5, 4.4, 90),
    P("lab_notebook", "document", -19.22, 5.42, 75, y=.925, text="haunted_lab/notebook"),
    P("lab_telegraph_desk", "haunted_lab_telegraph_desk", -18.45, 1.72, 0),
    P("lab_telegraph", "haunted_lab_telegraph", -18.45, 1.77, 0, y=.785),
    P("lab_morse", "document", -17.35, 1.385, 0, y=1.72, text="haunted_lab/morse", standing=True, fixed=True),
    P("lab_jars", "haunted_lab_jars", -18.55, 1.52, 0, y=1.34),
    P("lab_desk", "haunted_lab_desk", -13.45, 1.74, 0),
    P("lab_phonograph", "haunted_lab_phonograph", -13.3, 1.64, 0, y=.76),
    P("lab_cylinder_list", "document", -13.95, 1.88, 12, y=.765, text="haunted_lab/phonograph"),
    P("lab_chart_griffin", "haunted_lab_chart", -13.45, 1.385, 0, y=2.12, **CHART["griffin"]),
    P("lab_blackboard", "haunted_lab_blackboard", -12.08, 6.95, -90, y=.92),
    P("lab_skeleton", "haunted_lab_skeleton", -12.4, 8.85, -90),
    P("lab_fluoroscope", "haunted_lab_fluoroscope", -12.36, 10.6, -90),
    P("lab_xray_card", "document", -12.085, 11.35, -90, y=1.5, text="haunted_lab/xray", standing=True, fixed=True),
    P("lab_chart_bat", "haunted_lab_chart", -19.84, 6.55, 90, y=1.7, **CHART["bat"]),
    P("lab_chart_fish", "haunted_lab_chart", -19.84, 7.4, 90, y=1.7, **CHART["fish"]),
    P("lab_side_bench", "haunted_lab_side_bench", -19.52, 10.9, 90),
    P("lab_microscope", "haunted_lab_microscope", -19.5, 11.2, 90, y=.8),
    P("lab_galvanometer", "haunted_lab_galvanometer", -19.56, 10.62, 90, y=.8),
    P("lab_stool", "haunted_lab_stool", -18.75, 5.95, 0),
    P("lab_rug", "haunted_lab_rug", -18.75, 13.3, 90),
    P("lab_armchair", "haunted_lab_armchair", -19.2, 13.9, 125),
    P("lab_side_table", "haunted_lab_side_table", -19.45, 12.75, 0),
    P("lab_candle", "haunted_house_candle", -19.55, 12.68, 0, y=.59),
    P("lab_coat", "haunted_lab_coat", -12.08, 2.75, -90),
    P("lab_bracket_north", "haunted_house_bracket", -14.75, 1.38, 0, y=1.85, shines=True),
    P("lab_bracket_west", "haunted_house_bracket", -19.85, 8.6, 90, y=1.95),
    P("lab_bracket_east", "haunted_house_bracket", -12.08, 12.4, -90, y=1.85),
    P("lab_hidden_nine", "haunted_lab_words", -18.9, 14.84, 180, y=2.1, text="Nine.|It was always nine.", height=.2, color="8affc8", face="hand", hidden=True),
    P("lab_hidden_box", "haunted_lab_words", -14.9, 14.84, 180, y=.75, text="Pip stood here|and held the lamp", height=.1, color="8affc8", face="hand", hidden=True),
    P("lab_web_a", "haunted_lab_web", -19.84, 14.6, 90, y=3.18, size=.9, seed_number=2.0),
    P("lab_web_b", "haunted_lab_web", -12.5, 1.4, 180, y=3.18, size=.7, seed_number=5.0),
]

WARM = "#ffb469"
LIGHTS = [
    Lt("lab_light_north", -14.75, 1.9, 2.2, e=.5, r=6, c=WARM, panel=False),
    Lt("lab_light_west", -19.3, 8.6, 2.2, e=.5, r=6, c=WARM, panel=False),
    Lt("lab_light_east", -12.6, 12.4, 2.2, e=.45, r=5.5, c=WARM, panel=False),
    Lt("lab_light_bench", -19.1, 4.4, 1.9, e=.35, r=4.5, c="#9ac8ff", panel=False),
    Lt("lab_light_corner", -19.2, 12.9, 1.3, e=.3, r=4, c=WARM, panel=False),
    Lt("lab_light_board", -16, 13.5, 2.3, e=.35, r=5, c="#a8bcff", panel=False),
]

VIEWS = [
    {"name": "haunted_lab", "level": 65, "at": [-13.2, 1.67, 4.6], "yaw": 150, "pitch": -4},
    {"name": "haunted_lab_bench", "level": 65, "at": [-17.6, 1.67, 4.4], "yaw": 90, "pitch": -12},
]
