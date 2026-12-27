#!/usr/bin/env python3
"""Shapes the furniture of the secret lab's crate store, briefing room and colonel's office: art/models/lab_files/.

  ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/office_files.py [--look FILE.jpg NAME ...]

Each stands where its prop in tools/floors/lab_files.py stands, on y = 0 and facing +Z. Those that move
are put in place by game/props/secret_lab/files_*.gd.
"""
from office_shapes import *

WOOD, DEEP, LIGHT = WALNUT + "#9c7a62", WALNUT + "#6d5242", WALNUT + "#b8937a"
WOODS_ = grain("#a28068", .14, WALNUT)
PINE = grain("#d8ac74", .2)
SAND, IVORY, OLIVE = ENAMEL + "#bda880", ENAMEL + "#e8e3d1", ENAMEL + "#7f7a60"
STEEL = METAL + "#8c9193"
BODY, TRIM, DARK = CRACKLE + "#7d8474", METAL + "#b4b8b9", "#1d1d1c r0.45"
LEATHER_ = LEATHER + "#4a5a44"


def bail(x, y, z, wide=.09, way=1):
    """A brass handle that hangs from two studs, sticking out along +Z, or -Z if `way` is -1."""
    q = wide / 2
    out = [lathe([(.013, 0), (.012, .002), (.007, .004), (.006, .012), (0, .013)], GOLD, at=(x + s * q, y, z), turn=(90 * way, 0, 0), sides=12) for s in (-1, 1)]
    return out + [tube([(x - q, y, z + way * .01), (x - q * .96, y - .014, z + way * .014), (x - q * .6, y - .023, z + way * .016), (x + q * .6, y - .023, z + way * .016), (x + q * .96, y - .014, z + way * .014), (x + q, y, z + way * .01)], .0032, GOLD, smooth=3, sides=6)]


def desk():
    """The colonel's desk, 1.7 by 0.86. Visitors see +Z. The drawers, on the other side, are apart."""
    out = [slab([(-.43, 0), (.43, 0), (.436, .008), (.436, .024), (.424, .036), (-.424, .036), (-.436, .024), (-.436, .008)], 1.71, WOOD, (0, .729, 0), r=.002), box((1.66, .014, .82), (0, .716, 0), DEEP, r=.003)]
    out += framed(1.62, .6, .024, (0, .1, .36), WOODS_, 3, border=.06, sink=.012)
    out += [box((1.64, .1, .03), (0, .0, .362), DEEP, r=.006, steps=2), slab([(0, 0), (.02, 0), (.016, .012), (0, .018)], 1.64, DEEP, (0, .1, .372))]
    for s in (-1, 1):
        out += moved_by(framed(.72, .6, .02, (0, .1, 0), WOODS_, 1, border=.065, sink=.01), (s * .795, 0, .0), (0, 90 * s, 0))
        out += [box((.03, .1, .76), (s * .795, 0, .0), DEEP, r=.006, steps=2), box((.022, .66, .74), (s * .36, .06, 0), WOOD, r=.002), box((.44, .02, .74), (s * .575, .06, 0), WOOD), box((.43, .06, .7), (s * .575, 0, .0), "#22170f r0.6"), box((.42, .63, .42), (s * .575, .08, .14), "#22170f r0.9")]
        out += [box((.42, .012, .02), (s * .575, y, -.355), WOOD) for y in (.283, .488, .696)]
        # Reeded corners toward the visitor
        out += [tube([(s * (.788 - i * .0095), .12, .3725), (s * (.788 - i * .0095), .69, .3725)], .0045, LIGHT, sides=6) for i in range(3)]
    out += [box((.71, .07, .02), (0, .645, -.37), WOOD, r=.003), lathe([(.009, 0), (.009, .002), (0, .003)], GOLD, at=(0, .682, -.38), turn=(-90, 0, 0), sides=12)]
    # A leather panel with a gilt line, let into the top
    out += [box((1.18, .0012, .6), (0, .7645, -.03), GOLD), box((1.168, .0016, .588), (0, .7645, -.03), LEATHER_)]
    return shade(out, .1, .5, 18)


def desk_drawer():
    """One drawer front, 0.405 by 0.195, its underside at y = 0 and its face toward -Z at z = -0.01."""
    out = moved_by([sunk(.405, .193, .02, (0, 0, 0), WOOD, .022, .004, .003, slope=.003), *bail(0, .11, .006)], (0, .0, 0), (0, 180, 0))
    return shade(out, .04, .45, 14)


def desk_last():
    """The same without a handle, for the drawer that opens last, behind a brass plate."""
    return shade(moved_by([sunk(.405, .193, .02, (0, 0, 0), WOOD, .022, .004, .003, slope=.003), *screws(.205, .06, 0, .105, .0125, r=.0035, finish=GOLD)], (0, 0, 0), (0, 180, 0)), .04, .45, 14)


def desk_things():
    """A blotter, a tray of papers, a pen stand, an ashtray and books on the colonel's desk, its top at y = 0. He sits at -Z."""
    out = [box((.7, .004, .46), (0, .0005, -.12), "#3d4a3c r0.95", r=.001), *[box((.05, .008, .462), (k * .33, .0005, -.12), LEATHER + "#4a2c1e", r=.0025) for k in (-1, 1)], box((.3, .0012, .21), (.05, .0045, -.13), CARDS, turn=(0, -4, 0))]
    x, z = -.66, .12
    out += [box((.27, .01, .35), (x, 0, z), WOOD, r=.002), *[box((.011, .055, .35), (x + k * .13, .002, z), WOOD, r=.003) for k in (-1, 1)], box((.27, .055, .011), (x, .002, z + .17), WOOD, r=.003), *[box((.212, .0032, .28), (x + (i % 3 - 1) * .005, .0105 + i * .0034, z - .008), CARDS, turn=(0, (i * 37) % 7 - 3, 0)) for i in range(9)]]
    out += [box((.24, .02, .1), (.1, 0, .3), "#1c1712 r0.3", r=.006, steps=2)]
    for k in (-1, 1):
        out += [lathe([(0, 0), (.014, 0), (.011, .012), (.0085, .018), (0, .018)], GOLD, at=(.1 + k * .06, .02, .3), sides=12), *moved_by([lathe([(0, 0), (.003, .004), (.0055, .03), (.006, .09), (.0045, .13), (.002, .152), (0, .153)], BLACK, sides=10)], (.1 + k * .06, .03, .3), (18, 0, -20 * k))]
    # An ashtray made of a shell case, with a pipe in it
    out += [lathe([(0, 0), (.05, 0), (.052, .003), (.05, .022), (.054, .026), (.051, .028), (.046, .024), (.045, .006), (0, .005)], GOLD, at=(.33, 0, .28), sides=26)]
    out += [lathe([(0, 0), (.012, .002), (.016, .014), (.0155, .034), (.013, .036), (.011, .034), (.01, .012), (0, .01)], WALNUT + "#8a4a2c", at=(.325, .012, .285), turn=(0, 0, -20), sides=14), tube([(.333, .022, .285), (.36, .026, .29), (.4, .045, .3), (.43, .05, .31)], .0042, BLACK, smooth=3, sides=7)]
    return shade(out, .05, .5, 14)


def lectern():
    """0.68 wide and 1.1 high. The speaker stands at -Z."""
    out = [slab([(-.24, 0), (.24, 0), (.24, .05), (.222, .07), (-.222, .07), (-.24, .05)], .68, DEEP, (0, 0, 0), r=.002)]
    out += framed(.6, .92, .02, (0, .07, .196), WOODS_, 1, border=.075, sink=.012)
    for s in (-1, 1):
        out += moved_by(framed(.4, .92, .02, (0, .07, 0), WOODS_, 1, border=.07, sink=.01), (s * .3, 0, 0), (0, 90 * s, 0))
        out += [tube([(s * (.303 - i * .011), .1, .2065), (s * (.303 - i * .011), .96, .2065)], .005, LIGHT, sides=6) for i in range(3)]
    out += [slab([(-.21, 0), (.215, 0), (.24, .03), (.24, .045), (-.235, .08), (-.235, .03)], .66, WOOD, (0, .985, 0), r=.002)]
    # The reading top, a lip for the papers, and an open shelf behind
    out += [box((.68, .022, .5), (0, 1.09, 0), WOOD, r=.006, steps=2, turn=(-14, 0, 0)), box((.62, .02, .016), (0, 1.052, -.232), LIGHT, r=.004, turn=(-14, 0, 0))]
    out[-2].matrix_world = Matrix.Translation(game(0, 1.0895, 0)) @ turned(-14, 0, 0)
    out += [box((.58, .02, .36), (0, y, -.0), WOODS_(3)) for y in (.62, .1)] + [box((.27, .2, .2), (-.12, .64, .06), CARD_BROWN), box((.2, .05, .25), (.16, .64, .02), "#3e4a3a r0.8", r=.004)]
    out += [lathe([(.012, 0), (.02, 0), (.02, .004), (.012, .008), (.0075, .03)], TRIM, at=(.2, 1.083, -.14), sides=14), lathe([(.012, 0), (.02, 0), (.02, .004), (.012, .008), (.0075, .03)], GOLD, at=(-.24, 1.14, .2), sides=14)]
    return shade(out, .1, .5, 16)


CARD_BROWN = "#8a6d45 r0.9"


def microphone():
    """A broadcast microphone, a capsule of slots with its yoke, its middle at the origin and its face toward -Z."""
    out = [lathe([(0, -.05), (.012, -.05), (.021, -.044), (.0245, -.034), (.0245, .034), (.021, .044), (.012, .05), (0, .05)], TRIM, sides=22)]
    out += [lathe([(.0248, 0), (.0258, .0008), (.0258, .0026), (.0248, .0034)], DARK, at=(0, -.03 + i * .0086, 0), sides=20) for i in range(8)]
    out += [box((.054, .012, .054), (0, -.006, 0), TRIM, r=.006, steps=2), tube([(-.031, .002, 0), (-.034, -.02, 0), (-.022, -.062, 0), (.0, -.068, 0), (.022, -.062, 0), (.034, -.02, 0), (.031, .002, 0)], .004, TRIM, smooth=3, sides=8)]
    return shade(out, .03, .5, 14)


def pedestal():
    """The stand for the model of the craft: 0.7 by 0.44, its top at y = 0.83."""
    out = [slab([(-.21, 0), (.21, 0), (.21, .05), (.19, .078), (-.19, .078), (-.21, .05)], .66, DEEP, r=.002)]
    out += framed(.6, .68, .02, (0, .078, .17), WOODS_, 2, border=.05, sink=.01)
    for s in (-1, 1):
        out += moved_by(framed(.34, .68, .02, (0, .078, 0), WOODS_, 1, border=.05, sink=.01), (s * .29, 0, 0), (0, 90 * s, 0))
    out += [box((.58, .68, .01), (0, .078, -.17), DEEP), slab([(-.17, 0), (.18, 0), (.205, .03), (.205, .045), (-.205, .045), (-.205, .03)], .67, WOOD, (0, .755, 0), r=.002), box((.7, .03, .44), (0, .8, 0), WOOD, r=.008, steps=3)]
    out += [q for x in (-.02, .02) for q in [lathe([(.006, 0), (.0055, .01), (.0105, .018), (.009, .024), (0, .026)], GOLD, at=(x, .5, .18), turn=(90, 0, 0), sides=12)]]
    return shade(out, .1, .5, 16)


def side_table(w, d):
    def make():
        out = [slab([(-d / 2, 0), (d / 2, 0), (d / 2 + .004, .006), (d / 2, .022), (-d / 2, .022), (-d / 2 - .004, .006)], w, WOOD, (0, .728, 0), r=.002), box((w - .07, .085, d - .07), (0, .643, 0), WOODS_(1), r=.002), sunk(w - .19, .066, .012, (0, .652, d / 2 - .036), LIGHT, .008, .002, .002)]
        out += [lathe([(.007, 0), (.006, .008), (.012, .016), (.01, .021), (0, .023)], GOLD, at=(0, .685, d / 2 - .031), turn=(90, 0, 0), sides=12)]
        for a in (-1, 1):
            for c in (-1, 1):
                x, z = a * (w / 2 - .048), c * (d / 2 - .048)
                leg = box((.038, .65, .038), (0, 0, 0), WOODS_(a + c + 3), r=.003, steps=1)
                bend(leg, lambda p: Vector((p.x * (.62 + .38 * min(1, p.y / .55)), p.y, p.z * (.62 + .38 * min(1, p.y / .55)))))
                out += moved_by([leg], (x, .008, z)) + [lathe([(0, 0), (.011, 0), (.0125, .01)], GOLD, at=(x, 0, z), sides=10)]
        return shade(out, .1, .5, 16)
    return make


def cart():
    """A steel table on castors for the projectors: 1.5 by 0.56, a rubber mat at y = 0.89."""
    frame = ENAMEL + "#8a8c80"
    out = [sunk(1.5, .034, .56, (0, .853, 0), frame, .012, .006, .006, up=True, steps=2), box((1.472, .009, .532), (0, .881, 0), SOFT, r=.002), sunk(1.42, .03, .5, (0, .3, 0), frame, .01, .022, .003, up=True)]
    for a in (-1, 1):
        for c in (-1, 1):
            x, z = a * .705, c * .237
            out += [slab([(-.017, 0), (.017, 0), (.017, .004), (-.017, .004)], .78, frame, (0, 0, 0))][:0]
            out += [box((.034, .78, .004), (x, .085, z + c * .0165), frame, r=.001), box((.004, .78, .034), (x + a * .0165, .085, z), frame, r=.001)]
            out += [lathe([(0, 0), (.012, 0), (.012, .02), (.006, .024), (.006, .05)], TRIM, at=(x, .066, z), sides=10), lathe([(0, -.012), (.03, -.012), (.033, -.008), (.033, .008), (.03, .012), (0, .012)], SOFT, at=(x + .012, .033, z), turn=(0, 20 * a, 90), sides=18), *[box((.003, .05, .03), (x + .012 + k * .0155, .03, z), TRIM, r=.001) for k in (-1, 1)]]
            out += [screw(x + a * .0185, y, z, r=.005, turn=(0, 0, -90 * a)) for y in (.31, .84)]
    out += [tube([(.75, .8, -.2), (.785, .8, -.19), (.79, .8, -.15), (.79, .8, .15), (.785, .8, .19), (.75, .8, .2)], .009, TRIM, smooth=3, sides=8)]
    # An amplifier with its knobs and a valve cage, and its cable
    out += [sunk(.4, .13, .28, (-.45, .31, 0), CRACKLE + "#55584f", .008, .005, .008, steps=2), *[lathe([(.017, 0), (.018, .003), (.013, .006), (.012, .017), (.01, .019), (0, .019)], DARK, at=(-.58 + i * .06, .355, .1355), turn=(90, 0, 0), sides=14) for i in range(4)], sunk(.09, .05, .012, (-.32, .352, .139), IVORY, .005, .003, .002), box((.36, .02, .001), (-.45, .4, .1352), TRIM)]
    out += [box((.35, .05, .2), (-.45, .435, -.01), "#26261f r0.7", r=.006), *[box((.004, .054, .204), (-.62 + i * .0425, .434, -.01), TRIM) for i in range(9)]]
    out += [tube([(-.45, .36, -.14), (-.45, .3, -.27), (-.5, .15, -.29), (-.55, .02, -.32), (-.4, .006, -.38), (.1, .006, -.36), (.5, .006, -.42)], .005, SOFT, smooth=4, sides=6)]
    return shade(out, .08, .5, 16)


def projector():
    """The still parts of the 16 mm projector. Its lens looks along +Z and the film runs at x = 0.118."""
    out = [box((.215, .04, .48), (0, .012, -.02), BODY, r=.014, steps=3), *[lathe([(0, 0), (.014, 0), (.013, .014), (0, .014)], SOFT, at=(a * .085, 0, -.02 + b * .2), sides=10) for a in (-1, 1) for b in (-1, 1)]]
    out += [box((.17, .32, .34), (0, .055, 0), BODY, r=.032, steps=4), sunk(.3, .3, .02, (.09, .09, .03), ENAMEL + "#a9ab9c", .009, .003, .008, turn=(0, 90, 0), steps=2)]
    # The lamp house: a finned block with a hood over it
    out += [box((.152, .2, .17), (-.02, .19, -.12), CRACKLE + "#666b5e", r=.03, steps=3), *[box((.156, .005, .15), (-.02, .215 + i * .019, -.122), CRACKLE + "#565b4f", r=.002) for i in range(8)], box((.1, .012, .11), (-.02, .396, -.12), DARK, r=.004), *[box((.012, .012, .012), (-.02 + a * .035, .386, -.12 + b * .035), TRIM) for a in (-1, 1) for b in (-1, 1)]]
    # Lens, gate and its latch
    out += [lathe([(.036, 0), (.04, .004), (.04, .03), (.034, .034), (.034, .07), (.036, .074), (.036, .082), (.031, .086)], DARK, at=(.02, .27, .168), turn=(90, 0, 0), sides=28), lathe([(.031, 0), (.04, 0), (.0415, .004), (.0415, .026), (.039, .031), (.031, .031), (.028, .022)], TRIM, at=(.02, .27, .259), turn=(90, 0, 0), sides=28), lathe([(0, .0), (.02, .002), (.0285, .0)], "#1c2a3a r0.06", at=(.02, .27, .2815), turn=(90, 0, 0), sides=20)]
    out += [box((.028, .17, .02), (.112, .185, .178), DARK, r=.003), box((.034, .034, .026), (.113, .253, .18), TRIM, r=.003), box((.006, .15, .026), (.129, .195, .178), TRIM, r=.002), tube([(.128, .28, .165), (.15, .285, .16), (.152, .305, .158)], .003, TRIM, sides=6)]
    # Sprockets with flanges, rollers and the sound drum
    for y, z, r in ((.36, .1, .022), (.19, .1, .022), (.125, .02, .03), (.155, .065, .011), (.2, -.11, .011), (.42, .18, .011)):
        out += [lathe([(0, -.017), (r + .003, -.017), (r + .003, -.014), (r * .92, -.012), (r * .92, .012), (r + .003, .014), (r + .003, .017), (r * .4, .018), (r * .36, .023), (0, .023)], TRIM, at=(.118, y, z), turn=(0, 0, -90), sides=18)]
    out += [box((.03, .02, .02), (.112, .405, .098), DARK, r=.003), box((.03, .02, .02), (.112, .145, .1), DARK, r=.003), lathe([(0, 0), (.02, 0), (.022, .006), (.02, .03), (0, .032)], DARK, at=(.1, .12, -.045), turn=(0, 0, -90), sides=16)]
    # Arms to the reels, cast with a rib, and their spindles
    for a, m, e in (((.088, .345, .05), (.095, .45, .105), (.103, .55, .15)), ((.088, .31, -.09), (.095, .42, -.175), (.103, .52, -.23))):
        out += [tube([a, m, e], .013, BODY, smooth=4, sides=10), lathe([(0, 0), (.022, 0), (.022, .012), (.016, .016), (0, .016)], BODY, at=(e[0] - .012, e[1], e[2]), turn=(0, 0, -90), sides=16), lathe([(.007, 0), (.007, .07), (.004, .078), (0, .079)], TRIM, at=(e[0], e[1], e[2]), turn=(0, 0, -90), sides=10), lathe([(.03, 0), (.034, .003), (.034, .012), (.03, .015), (0, .015)], BODY, at=(a[0] - .012, a[1], a[2]), turn=(0, 0, -90), sides=18)]
    # The back's switch panel, a cord and a handle on top
    out += [sunk(.18, .085, .03, (0, .055, -.175), DARK, .005, .003, .005, turn=(0, 180, 0), steps=2), lathe([(.013, 0), (.013, .02), (.008, .024), (.006, .03)], DARK, at=(-.07, .16, -.168), turn=(-90, 0, 0), sides=12), tube([(-.07, .16, -.19), (-.075, .13, -.24), (-.09, .02, -.27), (-.12, .006, -.3)], .0045, SOFT, smooth=4, sides=6)]
    out += [tube([(.0, .37, .1), (.0, .4, .1), (.0, .412, .08), (.0, .412, .0), (.0, .4, -.015), (.0, .37, -.015)], .008, SOFT, smooth=3, sides=8), sunk(.12, .05, .006, (-.0865, .115, .06), GOLD, .004, .0015, .001, turn=(0, -90, 0)), *[screw(.1, y, z, r=.005, turn=(0, 0, -90)) for y in (.105, .375) for z in (-.105, .165)]]
    # The dimmer for the room, on a cord of its own
    out += [box((.08, .045, .105), (-.25, .0, -.17), DARK, r=.01, steps=3), lathe([(.02, 0), (.021, .003), (.015, .006), (.014, .013), (0, .014)], TRIM, at=(-.25, .044, -.16), sides=16), tube([(-.25, .015, -.12), (-.2, .006, 0), (-.13, .006, .05), (-.08, .02, .05)], .0045, SOFT, smooth=4, sides=6)]
    return shade(out, .05, .5, 18)


def slide_projector():
    """Its lens looks along +Z. The slides' tray goes in the channel at x = 0.09, y = 0.2."""
    shell, base = ENAMEL + "#c9c0a6", CRACKLE + "#4a453b"
    out = [box((.27, .05, .35), (0, .012, 0), base, r=.018, steps=3), box((.26, .115, .34), (0, .06, 0), shell, r=.028, steps=4), box((.2625, .006, .3425), (0, .066, 0), TRIM, r=.022, steps=2)]
    out += [lathe([(.034, 0), (.038, .004), (.038, .024), (.033, .028), (.033, .07), (.039, .074), (.039, .092), (.035, .095), (.031, .086)], DARK, at=(0, .13, .15), turn=(90, 0, 0), sides=28), *[box((.004, .004, .016), (math.cos(a) * .039, .128 + math.sin(a) * .039, .232), TRIM, turn=(0, 0, math.degrees(a))) for a in [math.tau * k / 14 for k in range(14)]], lathe([(0, 0), (.022, .002), (.032, 0)], "#1c2a3a r0.06", at=(0, .13, .237), turn=(90, 0, 0), sides=20)]
    out += louvers(-.06, .0, 0, .1, 0, shell) + [box((.1, .0025, .0055), (-.055, .1742, .04 + i * .012), "#26241f r0.9", r=0) for i in range(9)]
    out += [slab([(-.2, 0), (.2, 0), (.2, .006), (-.2, .006)], .074, base, (.09, .172, 0)), *[box((.006, .026, .4), (.09 + s * .037, .172, 0), base, r=.002) for s in (-1, 1)]]
    out += [box((.17, .006, .05), (0, .171, -.143), DARK, r=.002), tube([(-.1, .09, -.165), (-.11, .06, -.21), (-.13, .008, -.25), (-.1, .006, -.3)], .0045, SOFT, smooth=4, sides=6)]
    out += [q for s in (-1, 1) for q in moved_by(louvers(0, .085, 0, .16, 4, shell, .016, .005), (s * .1295, 0, 0), (0, 90 * s, 0))]
    out += [lathe([(0, 0), (.012, 0), (.013, .014), (0, .014)], SOFT, at=(a * .1, 0, b * .13), sides=10) for a in (-1, 1) for b in (-1, 1)]
    return shade(out, .05, .5, 16)


DRAB = ENAMEL + "#626153"


def safe():
    """The safe's body, 0.62 by 0.88 by 0.58, open at the front, on four feet."""
    out = []
    shell = sunk(.62, .84, .58, (0, .035, 0), DRAB, .05, .53, .014, steps=3)
    out += [shell, box((.505, .012, .44), (0, .45, -.02), ENAMEL + "#4a493f", r=.002), box((.53, .75, .004), (0, .08, -.236), "#3b3a33 r0.7")]
    out += [lathe([(.03, 0), (.034, .006), (.03, .03), (.02, .036)], IRONY, at=(a * .24, 0, b * .22), sides=14) for a in (-1, 1) for b in (-1, 1)]
    out += [box((.012, .74, .012), (s * .262, .085, .262), IRONY) for s in (-1, 1)]
    # A gilt line round the body, as on a banker's
    for w, h, y in ((.56, .003, .055), (.56, .003, .85)):
        out += [box((w, h, .0012), (0, y, .29), GOLD)]
    return shade(out, .1, .5, 16)


def safe_door():
    """0.51 by 0.76 and hung at x = 0; its middle is at 0.255, 0.45 and its face at z = 0.025."""
    out = [sunk(.51, .762, .05, (.255, .069, 0), DRAB, .034, .006, .008, slope=.006, steps=3), box((.44, .69, .03), (.255, .105, -.036), ENAMEL + "#55544a", r=.006), sunk(.34, .5, .008, (.255, .2, -.052), ENAMEL + "#4d4c42", .012, .003, .002, turn=(0, 180, 0))]
    out += [box((.4, .003, .0012), (.255, y, .0192), GOLD) for y in (.13, .765)] + [box((.003, .638, .0012), (.255 + k * .1985, .13, .0192), GOLD) for k in (-1, 1)]
    for y in (.2, .7):
        out += [lathe([(0, -.012), (.007, -.012), (.013, -.006), (.02, 0), (.02, .1), (.013, .106), (.007, .112), (0, .112)], TRIM, at=(-.006, y - .05, .012), sides=16), box((.07, .06, .008), (.03, y - .03, .025), TRIM, r=.002), *[screw(.045, y + k * .018, .033, r=.005) for k in (-1, 1)]]
    for y in (.22, .45, .68):
        out += [lathe([(.016, 0), (.016, .03), (.013, .034), (0, .034)], TRIM, at=(.47, y, -.036), turn=(0, 0, -90), sides=14)]
    out += [sunk(.18, .046, .008, (.3, .682, .024), "#1a1916 r0.4", .004, .002, .002), lathe([(.03, 0), (.034, .003), (.026, .01), (.022, .012)], TRIM, at=(.3, .36, .02), turn=(90, 0, 0), sides=22), lathe([(.074, 0), (.08, .003), (.078, .008), (.0735, .009)], TRIM, at=(.3, .56, .02), turn=(90, 0, 0), sides=36)]
    return shade(out, .05, .5, 16)


def sideboard():
    """The colonel's drinks: a low open cabinet, 1.1 by 0.89 by 0.46."""
    out = [slab([(-.225, 0), (.225, 0), (.232, .008), (.228, .028), (-.225, .028)], 1.12, WOOD, (0, .862, 0), r=.002), box((1.06, .8, .012), (0, .07, -.205), DEEP)]
    out += [box((.026, .79, .43), (s * .53, .072, .0), WOODS_(s + 2), r=.003) for s in (-1, 1)] + [box((1.04, .022, .42), (0, y, 0), WOODS_(i + 4), r=.003) for i, y in enumerate((.06, .432))] + [box((1.06, .05, .022), (0, .81, .2), WOOD, r=.003), box((1.06, .03, .022), (0, .055, .206), LIGHT, r=.003)]
    # A rail of brass round the top, and turned feet
    for path in ([(-.53, .012, .19), (-.53, .012, -.205), (.53, .012, -.205), (.53, .012, .19)],):
        out += [tube([(x, y + .905, z) for x, y, z in path], .0035, GOLD, sides=6)] + [lathe([(.005, 0), (.005, .004), (.003, .008), (.003, .022), (.0048, .026), (0, .031)], GOLD, at=(x, .89, z), sides=8) for x, z in ((-.53, .19), (-.53, 0), (-.53, -.205), (-.18, -.205), (.18, -.205), (.53, -.205), (.53, 0), (.53, .19))]
    out += [lathe([(.012, 0), (.014, .003), (.022, .04), (.028, .058), (.03, .062)], DEEP, at=(a * .48, 0, b * .17), sides=14) for a in (-1, 1) for b in (-1, 1)]
    return shade(out, .12, .5, 16)


def film_rack():
    """A steel rack of film on edge: 0.92 by 1.4 by 0.4, with shelves at 0.11, 0.53, 0.95 and 1.39."""
    out = [q for s in (-1, 1) for q in (sunk(.4, 1.39, .02, (s * .45, 0, 0), OLIVE, .03, .004, .003, turn=(0, 90 * s, 0)),)] + [box((.88, 1.3, .006), (0, .07, -.19), OLIVE)]
    out += [slab([(-.19, 0), (.19, 0), (.196, .006), (.196, .03), (.19, .034), (.186, .03), (-.19, .03)], .88, OLIVE, (0, y, 0)) for y in (.08, .5, .92)] + [slab([(-.2, 0), (.2, 0), (.206, .006), (.206, .026), (.2, .032), (-.2, .032)], .93, OLIVE, (0, 1.358, 0), r=.002)]
    out += [box((.88, .07, .3), (0, 0, -.02), "#25241f r0.7")] + [q for y in (.08, .5) for q in holder(-.3, y + .017, .1965, .12, .022)]
    for level, y in enumerate((.114, .534)):
        out += [tube([(-.43, y + .06, .165), (.43, y + .06, .165)], .004, TRIM, sides=6), tube([(-.43, y + .2, -.13), (.43, y + .2, -.13)], .004, TRIM, sides=6)]
        for i in range(12):
            if (i * 7 + level * 3) % 9:
                tin = METAL + ("#a9adae" if i % 4 else "#6f757a")
                r = .152 if (i + level) % 5 else .128
                can = lathe([(0, .001), (r - .008, .001), (r, .004), (r, .022), (r + .002, .022), (r + .002, .034), (r - .008, .035), (0, .035)], tin, sides=18)
                x = -.4 + i * .066
                out += moved_by([can], (x, y + r + .002, 0), (0, 0, -88 + (i * 5) % 3))
                out += [box((.022, .05, .001), (x + .018, y + r - .02, r + .003), CARDS if i % 3 else "#c9a05a r0.8")]
    return shade(out, .08, .5, 14)


def gate_frame():
    """The channel round the gate to the other aisles, 1.41 wide, with its rollers' track."""
    out = [q for s in (-1, 1) for q in (box((.09, 2.36, .012), (s * .66, 0, .14), SAND, r=.003), box((.012, 2.36, .14), (s * .699, 0, .07), SAND, r=.003), box((.012, 2.36, .1), (s * .621, 0, .05), SAND, r=.003), box((.13, .012, .16), (s * .66, 0, .08), SAND, r=.003), *[screw(s * .66 + k * .045, .012, .13, r=.008, turn=(0, 0, 0)) for k in (-1, 1)])]
    out += [box((1.41, .13, .012), (0, 2.23, .14), SAND, r=.003), box((1.41, .012, .14), (0, 2.35, .07), SAND, r=.003), box((1.23, .02, .05), (0, 2.21, .085), STEEL, r=.003), box((1.23, .012, .06), (0, 0, .085), STEEL, r=.002)]
    out += [sunk(1.41, .3, .026, (0, 2.42, .031), IVORY, .012, .003, .004), *screws(1.36, .25, 0, 2.57, .044, r=.006)]
    return shade(out, .08, .5, 14)


def gate_bars():
    """A folding gate drawn across, 1.23 wide and 2.2 high, in the plane z = 0."""
    out, steel, wide = [], METAL + "#7d7a6c", 1.23
    for i in range(9):
        x = (i - 4) * wide / 8.4
        out += [box((.004, 2.19, .02), (x - .007, .012, 0), steel), box((.004, 2.19, .02), (x + .007, .012, 0), steel)]
    for i in range(8):
        for j in range(5):
            x, y = (i - 3.5) * wide / 8.4, .235 + j * .435
            for way in (-1, 1):
                out.append(box((.017, .46, .003), (x, y - .23, .0145 * way), steel, turn=(0, 0, 0)))
                out[-1].matrix_world = Matrix.Translation(game(x, y, .0145 * way)) @ turned(0, 0, way * 18.5) @ Matrix.Translation(game(0, -.23, 0))
            out.append(lathe([(.007, 0), (.0055, .003), (0, .004)], TRIM, at=(x, y, .016), turn=(90, 0, 0), sides=6))
    out += [box((.028, 2.19, .034), (.565, .012, 0), steel, r=.003), sunk(.09, .16, .044, (.555, .97, .02), GOLD, .006, .002, .006, steps=2), lathe([(.012, 0), (.012, .002), (0, .003)], IRONY, at=(.555, 1.03, .043), turn=(90, 0, 0), sides=12), box((.004, .014, .001), (.555, 1.018, .0455), "#111111 r0.9")]
    out += [lathe([(.026, -.005), (.034, -.005), (.034, .005), (.026, .005), (.026, -.005)], TRIM, at=(.555, 1.15, .03), turn=(90, 0, 0), sides=20)]
    return shade(out, .04, .4, 10)


def rack_frame():
    """One upright frame of the crate store's racks: two channels 3.3 high, 0.84 apart from front (+Z) to back, tied together."""
    out = []
    for s in (-1, 1):
        z = s * .385
        out += [box((.07, 3.3, .004), (0, .006, z + s * .028), SAND, r=0), *[box((.004, 3.3, .056), (k * .033, .006, z), SAND, r=0) for k in (-1, 1)], box((.12, .008, .11), (0, 0, z), STEEL, r=0)]
        out += [flat(.012, .026, (k * .017, .22 + i * .15, z + s * .0304), "#1d1a14 r0.95", turn=(0, 0 if s > 0 else 180, 0)) for i in range(21) for k in (-1, 1)]
    ups = [.25, 1.0, 1.75, 2.5, 3.2]
    for i, (a, c) in enumerate(zip(ups, ups[1:])):
        w = 1 if i % 2 else -1
        out += [tube([(0, a, -.36 * w), (0, c, .36 * w)], .009, SAND, sides=4)]
    out += [tube([(0, y, -.36), (0, y, .36)], .009, SAND, sides=4) for y in (.25, 3.2)]
    return shade(out, .05, .45, 12)


def rack_shelf():
    """A shelf between two of them, 2.06 long and 0.84 deep: two folded beams and a deck of boards. The boards' top is y = 0.14."""
    beam = ENAMEL + "#a8683a"
    out = []
    for s in (-1, 1):
        z = s * .4
        out += moved_by([slab([(-.02, 0), (.018, 0), (.022, .004), (.022, .096), (.018, .1), (-.02, .1)], 2.06, beam, r=.0015)], (0, .03, z), (0, 0 if s > 0 else 180, 0))
        out += [box((.004, .16, .056), (k * 1.028, .0, z), beam, r=0) for k in (-1, 1)] + [lathe([(.007, 0), (.006, .004), (0, .005)], IRONY, at=(k * 1.0, .055 + j * .05, z + s * .022), turn=(90 * s, 0, 0), sides=6) for k in (-1, 1) for j in range(2)]
    for i in range(6):
        out.append(box((2.04, .02, .118), (0, .12, -.31 + i * .124), PINE(i * 3 + 1), r=0))
    out += [flat(.17, .06, (0, .08, .4225), CARDS)]
    return shade(out, .08, .5, 12)


def bench():
    """The inventory desk: 1.5 by 0.6, its top at y = 0.91, with a drawer, a shelf and a board at the back."""
    out = [box((1.5, .046, .118), (0, .864, -.24 + i * .12), PINE(i), r=.004) for i in range(5)] + [box((1.5, .13, .022), (0, .91, -.29), PINE(6), r=.003)]
    for a in (-1, 1):
        for c in (-1, 1):
            out += [box((.08, .864, .08), (a * .68, 0, c * .235), PINE(a + c * 3 + 5), r=.005)]
        out += [box((.03, .09, .4), (a * .68, .76, 0), PINE(3), r=.003), box((.03, .07, .4), (a * .68, .2, 0), PINE(8), r=.003)] + [lathe([(.011, 0), (.008, .005), (0, .006)], IRONY, at=(a * .721, y, .235), turn=(0, 0, -90 * a), sides=10) for y in (.8, .24)]
    out += [box((1.28, .1, .024), (0, .755, z), PINE(4 + i), r=.003) for i, z in enumerate((.25, -.25))] + [box((1.38, .022, .15), (0, .258, -.16 + i * .16), PINE(i * 2), r=.003) for i in range(3)]
    out += [sunk(.5, .085, .02, (-.32, .763, .268), PINE(9), .012, .003, .003), *cup_pull(-.32, .81, .276, .1, IRONY)]
    # A roll of kraft paper on a cutter
    out += [lathe([(0, 0), (.048, 0), (.05, .003), (.05, .357), (.048, .36), (0, .36)], "#a98a5e r0.9", at=(.62, .985, -.18), turn=(0, 0, 90), sides=20)][:0]
    return shade(out, .12, .5, 16)


def cabinet():
    """A four-drawer cabinet without drawers, 0.46 by 1.36 by 0.56. Their faces stand at z = 0.28."""
    out = [sunk(.46, 1.3, .56, (0, .055, 0), SAND, .015, .5, .008, steps=2), box((.44, .06, .52), (0, 0, -.01), "#25241f r0.7")]
    return shade(out, .08, .45, 14)


def cabinet_face():
    """The front of a drawer, 0.425 by 0.313 from y = 0.006, its face at z = 0.283."""
    out = [sunk(.424, .312, .022, (0, .0065, .272), SAND, .022, .0035, .005, slope=.003, steps=2)] + holder(0, .215, .2797, .124, .052) + cup_pull(0, .115, .2797, .11)
    return shade(out, .04, .5, 14)


def coat_stand():
    """A bent walnut stand, 1.78 high."""
    out = [lathe([(.02, .1), (.024, .11), (.02, .13), (.0185, .5), (.017, 1.2), (.019, 1.6), (.025, 1.64), (.019, 1.67), (.014, 1.7), (.022, 1.73), (.016, 1.765), (0, 1.775)], WOOD, sides=16), lathe([(0, 0), (.03, 0), (.03, .02), (0, .02)], WOOD, at=(0, .1, 0), sides=14)]
    for i in range(4):
        a = math.tau * i / 4 + .4
        x, z = math.cos(a), math.sin(a)
        out += [tube([(.015 * x, .36, .015 * z), (.05 * x, .24, .05 * z), (.13 * x, .1, .13 * z), (.21 * x, .012, .21 * z)], .0125, WOOD, smooth=5, sides=8), tube([(.016 * x, 1.5, .016 * z), (.07 * x, 1.5, .07 * z), (.13 * x, 1.56, .13 * z), (.15 * x, 1.64, .15 * z), (.135 * x, 1.7, .135 * z)], .009, WOOD, smooth=5, sides=8), kit.lathe([(0, -.014), (.01, -.01), (.014, 0), (.01, .01), (0, .014)], GOLD, at=(.135 * x, 1.705, .135 * z), sides=10)]
    ring = [(math.cos(a) * .135, .2, math.sin(a) * .135) for a in [math.tau * k / 20 for k in range(21)]]
    return shade(out + [tube(ring, .006, GOLD, sides=6)], .06, .5, 14)


def credenza():
    """A low walnut cupboard with sliding doors for the wall under the colonel's pictures, 1.5 by 0.62 by 0.42."""
    out = [slab([(-.21, 0), (.21, 0), (.216, .008), (.212, .026), (-.21, .026)], 1.52, WOOD, (0, .6, 0), r=.002), box((1.48, .47, .39), (0, .13, -.005), WOODS_(2), r=.003), box((1.4, .12, .3), (0, 0, -.02), "#1c1410 r0.7")]
    out += [sunk(.362, .43, .018, ((i - 1.5) * .366, .15, .197), WOODS_(i * 3), .03, .006, .002) for i in range(4)] + [lathe([(.006, 0), (.0055, .01), (.0105, .018), (.009, .024), (0, .026)], GOLD, at=((i - 1.5) * .366 + (.14 if i % 2 == 0 else -.14), .37, .2), turn=(90, 0, 0), sides=12) for i in range(4)]
    out += [lathe([(.012, 0), (.02, .1), (.024, .13)], DEEP, at=(a * .69, 0, b * .16), sides=12) for a in (-1, 1) for b in (-1, 1)]
    return shade(out, .1, .5, 14)


def easel_board():
    """A blackboard on a wooden easel with castors, 1.3 by 1.85, for the briefing room."""
    out = [box((1.3, .86, .014), (0, .86, 0), "#2c3732 r0.9"), box((1.36, .05, .034), (0, 1.7, 0), WOOD, r=.005), box((1.36, .05, .034), (0, .82, 0), WOOD, r=.005), *[box((.05, .93, .034), (s * .655, .82, 0), WOOD, r=.005) for s in (-1, 1)], slab([(0, 0), (.075, 0), (.075, .02), (.068, .02), (.066, .008), (0, .008)], 1.1, WOOD, (0, .8, .017), r=.001)]
    for s in (-1, 1):
        out += [box((.05, 1.75, .04), (s * .7, .1, 0), WOOD, r=.005), box((.05, .06, .6), (s * .7, .07, 0), WOOD, r=.008, steps=2), lathe([(.012, 0), (.03, .002), (.028, .014), (.012, .02), (0, .022)], GOLD, at=(s * .725, 1.27, 0), turn=(0, 0, -90 * s), sides=14)]
        out += [q for z in (-.26, .26) for q in (lathe([(0, -.01), (.026, -.01), (.028, -.006), (.028, .006), (.026, .01), (0, .01)], SOFT, at=(s * .7, .028, z), turn=(0, 25, 90), sides=14), box((.03, .035, .028), (s * .7, .038, z), TRIM, r=.003))]
    out += [box((1.36, .05, .035), (0, .3, 0), WOOD, r=.004), box((.12, .035, .05), (.3, .81, .055), "#8f7a54 r0.95", r=.006), *[tube([(-.35 + i * .06, .815, .05), (-.31 + i * .06, .815, .055)], .005, ("#e9e6dc r0.95", "#e9e6dc r0.95", "#d9c878 r0.95")[i], sides=6) for i in range(3)]]
    return shade(out, .06, .5, 14)


MAKE = {f.__name__: f for f in (desk, desk_drawer, desk_last, desk_things, lectern, microphone, pedestal, cart, projector, slide_projector, safe, safe_door, sideboard, film_rack, gate_frame, gate_bars, rack_frame, rack_shelf, bench, cabinet, cabinet_face, coat_stand, credenza, easel_board)}
MAKE.update(side_table=side_table(.5, .4), water_table=side_table(.7, .45))

if __name__ == "__main__":
    main(MAKE, "art/models/lab_files", "The secret lab's crate store, briefing room and colonel's office: desk, lectern, projectors, safe, racks and cabinets", "tools/secret_lab/office_files.py")
