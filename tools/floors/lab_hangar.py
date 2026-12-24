"""The secret lab's hangar and its control gallery: the bay doors, the lifting field and what it lifts,
the crane, the benches, and the porch under the gallery.

What moves is in game/props/secret_lab/hangar_*.gd. The scripts of the crane, the loose things, the
wall signs and the doors keep their places by the plan, so move things there and here together.
"""
from lab_kit import *

HAZARD, WOOD, OLDWOOD, WHITE = "lab_hangar_hazard", "#8a6a45 r0.8", "#6f5233 r0.85", "#e9e4d4 r0.6"
CRAFT = (-9, -8.6)
UP = GALLERY
script = lambda name: f"secret_lab/hangar_{name}"


def ngon(cx, cz, r, start, end, n): return [(cx + r * math.sin(math.radians(a)), cz - r * math.cos(math.radians(a)), a) for a in (start + (end - start) * (i + .5) / n for i in range(n))]


# --- The hall itself, laid out round the plan's (-8, -8.6)
def roof():
    ox, oz = -8, -8.6
    p = []
    for x in (-18.4, -14.7, -11.6, -6.2, -3.9, .5, 3.2): # Lattice trusses, over the crane
        X = x - ox
        for dx in (-.045, .045):
            p += [b(.05, .06, 12.7, X + dx, 7.12, 0, STONE), b(.05, .06, 12.7, X + dx, 6.84, 0, STONE)]
        for k in range(16):
            z = -5.9 + k * .787
            p.append(b(.03, .4, .035, X, 6.82, z, STONE, turn=[62 if k % 2 else -62, 0, 0]))
        for z in (-6.24, 6.22): p.append(b(.2, .36, .06, X, 6.8, z, STEEL))
    for z in (-4.3, 0, 4.3): p.append(b(23.7, .05, .07, 0, 7.14, z, STONE))
    for z, side in ((-6.02, -1), (6.02, 1)): # The crane's runways, on brackets
        p += [b(20.2, .02, .16, -1.9, 6.24, z, SAND), b(20.2, .14, .03, -1.9, 6.26, z, SAND), b(20.2, .02, .16, -1.9, 6.385, z, SAND), b(20.2, .03, .04, -1.9, 6.4, z, STEEL)]
        for x in (-11.7, -8.2, -4.6, 0, 4.4, 7.9):
            depth = .22
            p.append(b(.12, .07, depth, x, 6.17 if side > 0 else 6.21, z + side * depth / 2, STEEL))
            if side > 0: p.append(b(.05, .04, .4, x, 6.02, z + .1, STEEL, turn=[52, 0, 0]))
        for x in (-11.95, 8.15): p.append(b(.06, .2, .2, x, 6.42, z, HAZARD))
    for x, z in ((-16.5, -12), (-16.5, -5), (-9, -8.6), (-2, -5), (-1.6, -12)): # Floodlight housings
        X, Z = x - ox, z - oz
        for dx, dz, w, d in ((-.4, 0, .02, .82), (.4, 0, .02, .82), (0, -.4, .82, .02), (0, .4, .82, .02)): p.append(b(w, .3, d, X + dx, 6.84, Z + dz, SAND))
        for k in (-1, 0, 1): p.append(b(.8, .012, .012, X, 6.85, Z + k * .2, STEEL))
    X = 3.35 - ox # Air duct over the gallery
    p += [b(.55, .5, 12.4, X, 5.95, 0, "#a5a9a9 r0.45 m0.6")] + [b(.59, .54, .04, X, 5.93, -6 + k * 1.5, "#8f9494 r0.45 m0.6") for k in range(9)]
    for z in (-3.6, -.4, 2.8):
        p.append(b(.02, .3, .7, X - .285, 6.05, z, DARK))
        p += [b(.02, .02, .66, X - .295, 6.08 + k * .055, z, "#c4c7c6 r0.4 m0.7", turn=[0, 0, 25]) for k in range(5)]
        p.append(b(.02, .02, .02, X, 5.94, z, STEEL))
    Z = -10 - oz # The gallery's tube light hangs here
    p += [b(1.35, .1, .4, 2.1 - ox, 5.41, Z, IVORY)] + [cyl(.012, 1.7, 2.1 - ox + dz, 5.5, Z, STEEL) for dz in (-.5, .5)]
    # A cable tray down the west side, with drops
    X = -19.7 - ox
    p += [b(.24, .012, 12.4, X, 5.5, 0, STEEL), b(.012, .06, 12.4, X - .12, 5.5, 0, STEEL), b(.012, .06, 12.4, X + .12, 5.5, 0, STEEL)]
    p += [tube([[X - .07 + k * .045, 5.53 + (k % 2) * .012, -6.1], [X - .06 + k * .04, 5.53, 0], [X - .07 + k * .045, 5.53, 6.1]], .014, m, sides=5) for k, m in enumerate((RUBBER, RUBBER, "#5a4a3a r0.8", RUBBER))]
    for z in (-1.95, 2.55): p += [cyl(.035, 4.0 if z < 0 else 4.2, X - .1, 1.5 if z < 0 else 1.3, z, STEEL)] # Down to the benches
    p += [b(.3, .04, .04, X, 5.46, z, STEEL) for z in (-5.5, -2.7, 0, 2.7, 5.5)]
    # Conduits along the south wall, over the way in
    for k in range(3): p.append(tube([[-11.6, 4.35 + k * .07, 6.24], [11.6, 4.35 + k * .07, 6.24]], .017, STEEL, sides=6))
    p += [b(.05, .24, .05, x, 4.32, 6.27, STEEL) for x in (-10, -6, -2, 2, 6, 10)] + [b(.22, .3, .1, x, 4.28, 6.24, STONE) for x in (-8.2, 4.4)]
    return prop(p, merge=True)


def floor_marks():
    ox, oz = -8, -8.6
    p = []
    paint = "#d9a91a r0.7"
    def line(x0, z0, x1, z1, w=.08, m=paint): p.append(b(abs(x1 - x0) + w, .003, abs(z1 - z0) + w, (x0 + x1) / 2 - ox, .001, (z0 + z1) / 2 - oz, m))
    for x, z, a in ngon(*CRAFT, 5.62, 0, 360, 40): # The striped tape round the Article, open toward the ramp
        if abs(a - 180) > 13: p.append(b(.89, .004, .1, x - ox, .001, z - oz, HAZARD, turn=[0, -a, 0]))
    for x in (-10.7, -7.3): line(x, -3.2, x, -2.45)
    for k in range(5): line(-10.2 + k * .6, -2.95, -9.9 + k * .6, -2.95, .1)
    line(-14.6, -14.55, -3.4, -14.55, .1, "#a81f6b r0.7")
    for x0, z0, x1, z1 in ((-19.4, -3.95, -18, -2.6), (-16.85, -3.95, -15.75, -2.75), (-2.2, -7.0, -.8, -5.6), (-3.9, -4.15, -1.4, -2.5)): # Where the loads and the tractor stand
        for a in ((x0, z0, x1, z0), (x0, z1, x1, z1), (x0, z0, x0, z1), (x1, z0, x1, z1)): line(*a, .06)
    p += [b(4.0, .022, .3, -1.72 - ox, 0, -8.6 - oz, RUBBER, r=.01), b(4.0, .024, .03, -1.72 - ox, 0, -8.76 - oz, paint), b(4.0, .024, .03, -1.72 - ox, 0, -8.44 - oz, paint)] # The coils' cables, on their way to the gallery
    for k in range(3): p.append(tube([[.24 - ox, .02, -8.68 + k * .08 - oz], [.3 - ox, .4, -8.68 + k * .08 - oz], [.3 - ox, 2.95, -8.68 + k * .08 - oz]], .022, RUBBER, sides=6))
    # Drains and a plate or two, so the slab isn't bare
    for x, z in ((-16.6, -7.4), (-1.0, -11.4)):
        p.append(b(.36, .004, .36, x - ox, 0, z - oz, STEEL)); p += [b(.3, .006, .018, x - ox, 0, z - oz - .13 + k * .043, DARK) for k in range(7)]
    return prop(p, merge=True)


# --- Furniture
def console():
    p = []
    for i, x in enumerate((-2.07, -.69, .69, 2.07)):
        shape = [(-.27, 0), (-.27, .09), (-.33, .1), (-.33, .775), (-.033, .895), (.01, 1.092), (.05, 1.11), (.31, 1.11), (.31, 0)]
        p.append(prism(shape, 1.34, x, 0, 0, SAND, turn=[0, 90, 0]))
        p += [b(1.3, .5, .012, x, .19, .331, IVORY), b(.5, .012, .012, x, .6, .34, ALUMINUM), b(1.36, .03, .05, x, .765, .33, ALUMINUM, r=.01)]
        p += [b(.4, .012, .006, x - .3, .27 + k * .03, .339, DARK) for k in range(5)] + [b(.4, .012, .006, x + .3, .27 + k * .03, .339, DARK) for k in range(5)]
        p.append(b(.03, .3, .008, x - .57, .27, .335, HAZARD))
    for x in (-2.75, -1.38, 0, 1.38, 2.75): p.append(prism([(-.335, 0), (-.335, .785), (-.036, .905), (.007, 1.1), (.05, 1.12), (.32, 1.12), (.32, 0)], .035, x, 0, 0, STONE, turn=[0, 90, 0]))
    p.append(hit(5.54, 1.1, .64, 0, 0, 0))
    return prop(p, merge=True, lods=True, script=script("console"))


def chair():
    p = [b(.036, .03, .28, math.sin(a) * .14, .06, math.cos(a) * .14, STEEL, turn=[0, math.degrees(a), 0]) for a in (math.tau * i / 5 for i in range(5))]
    p += [cyl(.054, .054, math.sin(a) * .27, 0, math.cos(a) * .27, RUBBER) for a in (math.tau * i / 5 for i in range(5))]
    p += [cyl(.044, .34, 0, .08, 0, STEEL), b(.44, .07, .42, 0, .41, .02, "#6d7a5c r0.7", r=.028), b(.05, .34, .012, 0, .39, -.23, STEEL, turn=[6, 0, 0]), b(.4, .26, .05, 0, .66, -.215, "#6d7a5c r0.7", r=.022, turn=[-6, 0, 0]), hit(.44, .45, .44, 0, 0, 0)]
    return prop(p, merge=True, seats=[{"at": [0, .48, .02], "size": [.52, .95, .52]}])


def racks():
    p = []
    for x in (-.7, 0, .7):
        if x:
            p += [b(.66, 2.0, .56, x, .06, 0, IVORY, r=.012), b(.56, .7, .008, x, .2, .283, SAND)]
            p += [b(.46, .014, .008, x, .3 + k * .045, .288, DARK) for k in range(10)]
            p += [b(.05, .012, .02, x + .2, 1.2, .29, ALUMINUM)]
        else: # The rectifier is hollow
            p += [b(.66, 2.0, .02, 0, .06, -.27, DARK), b(.02, 2.0, .56, -.32, .06, 0, IVORY), b(.02, 2.0, .56, .32, .06, 0, IVORY), b(.66, .2, .56, 0, 1.87, 0, IVORY), b(.66, .12, .56, 0, .06, 0, IVORY), b(.62, .02, .5, 0, .6, 0, STEEL), b(.62, .02, .5, 0, 1.1, 0, STEEL)]
    p += [b(2.1, .06, .5, 0, 0, 0, DARK), b(2.0, .1, .012, 0, 1.94, .286, STONE), hit(2.08, 2.06, .58, 0, 0, 0)]
    p += [tube([[x, 2.05, -.1], [x, 2.6, -.12], [x, 2.9, -.14]], .03, RUBBER, sides=6) for x in (-.8, -.6, -.1, .1, .6, .8)]
    return prop(p, merge=True, lods=True, script=script("racks"))


def table():
    return prop([b(1.5, .04, .62, 0, .72, 0, "#8a7a5c r0.45", r=.008), b(1.44, .1, .56, 0, .62, 0, STONE)] + [b(.04, .62, .04, x, 0, z, STEEL) for x in (-.7, .7) for z in (-.25, .25)]
                + [b(1.4, .02, .02, 0, .2, -.25, STEEL), b(.3, .022, .22, .5, .762, -.12, "#5a3626 r0.7", turn=[0, 8, 0]), b(.28, .02, .2, .5, .784, -.12, "#3c5a44 r0.7", turn=[0, -5, 0]), b(.2, .05, .1, -.6, .76, -.18, STONE, r=.01)] + [cyl(.012, .15, -.62 + k * .03, .8, -.18, m) for k, m in enumerate(("#e0b01c r0.5", "#7a2b22 r0.5", "#26282a r0.6"))] + [hit(1.5, .76, .62, 0, 0, 0)], merge=True)


def binders():
    p = [b(.03, 1.9, .3, x, 0, 0, STEEL) for x in (-.5, .5)] + [b(1.0, .02, .3, 0, y, 0, STEEL) for y in (.1, .5, .9, 1.3, 1.7)] + [hit(1.03, 1.9, .3, 0, 0, 0)]
    inks = (STONE, "#4b5864 r0.7", "#5d4a3a r0.7", "#6d7a5c r0.7", STONE)
    for row in range(4):
        x = -.45
        k = row
        while x < .4:
            w = (.05, .065, .08, .06)[k % 4]
            if (k * 7 + row) % 6: p.append(b(w - .004, .3 + (k % 3) * .015, .22, x + w / 2, .12 + row * .4, .02, inks[(k * 3 + row) % 5])); p.append(b(w * .6, .08, .004, x + w / 2, .28 + row * .4, .131, PAPER))
            x += w; k += 1
    return prop(p, merge=True)


def scrap_bench():
    p = [b(2.1, .07, .78, 0, .85, 0, "#6b6d6c r0.45 m0.7", r=.01), b(2.0, .06, .68, 0, .25, 0, STEEL)] + [b(.09, .85, .09, x, 0, z, STONE) for x in (-.95, .95) for z in (-.3, .3)]
    p += [b(2.1, .75, .03, 0, 1.0, -.375, STONE), b(2.1, .03, .1, 0, 1.75, -.35, STEEL), hit(2.1, .92, .78, 0, 0, 0), hit(2.1, .85, .06, 0, .92, -.36)]
    # The clamp at the sheet's left end
    p += [b(.07, .12, .3, -.315, .92, .02, "#4f5a4e r0.45 m0.3", r=.01), b(.07, .035, .3, -.315, 1.055, .02, "#4f5a4e r0.45 m0.3", r=.01), cyl(.02, .12, -.33, 1.06, .02, STEEL), b(.02, .02, .14, -.33, 1.17, .02, STEEL)]
    # Bins of scrap that nobody has managed to use up
    for x in (-.8, .78):
        p += [b(.3, .14, .02, x, .92, -.02 + dz, SAND) for dz in (-.25, -.02)] + [b(.02, .14, .25, x + dx, .92, -.155, SAND) for dx in (-.15, .15)]
        p += [b(.12 + k * .01, .003, .1, x - .06 + k * .025, .95 + k * .018, -.15, "#b9bcc6 r0.22 m0.9", turn=[20 * (k % 3 - 1), 37 * k, 14 * (k % 2)]) for k in range(6)]
    # Gas bottles beside it, and the hoses' gauges
    for x, m in ((1.25, "#7a2b22 r0.5"), (1.5, "#3c5a44 r0.5")): p += [lathe([[.1, 0], [.11, .02], [.11, 1.05], [.08, 1.17], [.03, 1.22], [.03, 1.3], [0, 1.3]], x, 0, -.2, m, sides=20), cyl(.05, .03, x, 1.3, -.2, STEEL), cyl(.06, .025, x + .06, 1.22, -.14, IVORY, turn=[90, 0, 0])]
    p += [b(.56, .03, .02, 1.375, .8, -.08, STEEL), hit(.5, 1.3, .26, 1.375, 0, -.2)]
    p += [b(.16, .012, .16, x, .94, .3, STONE) for x in ()]
    # A magnifier lamp on an arm
    p += [cyl(.09, .03, -.62, .92, -.27, STONE), tube([[-.62, .94, -.27], [-.6, 1.4, -.3], [-.36, 1.62, -.16]], .012, STEEL, sides=6), lathe([[.1, 0], [.11, .02], [.07, .06], [.02, .08], [0, .08]], -.32, 1.6, -.14, SAND, sides=20), cyl(.16, .006, -.32, 1.598, -.14, "#fff0d0 g1.4")]
    return prop(p, merge=True, lods=True, script=script("scrap"))


def workbench():
    p = [b(2.2, .07, .72, 0, .85, 0, WOOD, r=.008), b(2.1, .05, .6, 0, .2, 0, OLDWOOD)] + [b(.1, .85, .1, x, 0, z, OLDWOOD) for x in (-1.0, 0, 1.0) for z in (-.28, .28)] + [hit(2.2, .92, .72, 0, 0, 0)]
    # Drill press
    g = "#5f6a5e r0.45 m0.2"
    p += [b(.3, .04, .36, .62, .92, -.04, g, r=.01), cyl(.06, .78, .62, .96, -.18, ALUMINUM), b(.24, .025, .22, .62, 1.1, .0, STEEL, r=.006), b(.16, .22, .42, .62, 1.42, -.06, g, r=.03), b(.18, .07, .46, .62, 1.62, -.07, g, r=.03), cyl(.12, .16, .62, 1.38, -.26, DARK), b(.1, .05, .1, .62, 1.12, .0, WOOD)]
    # Vise
    p += [b(.17, .05, .2, .12, .92, .18, "#4f5a4e r0.45 m0.3", r=.01), b(.14, .1, .06, .12, 1.0, .18, "#4f5a4e r0.45 m0.3", r=.008), b(.06, .04, .2, .12, .99, .2, STEEL)]
    # Hot plate, percolator and mugs
    p += [b(.24, .05, .24, -.52, .92, .02, IVORY, r=.012), cyl(.17, .012, -.52, .97, .02, DARK), cyl(.13, .004, -.52, .981, .02, "#ff7a3a g1.2"), cyl(.02, .014, -.44, .94, .142, BAKELITE, turn=[90, 0, 0])]
    p += [lathe([[.07, 0], [.075, .01], [.06, .16], [.056, .2], [.05, .22], [.02, .235], [.018, .25], [0, .25]], -.52, .986, .02, ALUMINUM, sides=22), tube([[-.45, 1.03, .02], [-.41, 1.1, .02], [-.39, 1.17, .02]], .012, ALUMINUM), tube([[-.58, 1.16, .02], [-.65, 1.15, .02], [-.65, 1.03, .02], [-.595, 1.01, .02]], .01, BAKELITE), cyl(.034, .045, -.52, 1.235, .02, "#d8d2c0 r0.1")]
    p += [q for k in range(3) for q in (cyl(.08, .09, -.86 + k * .095, .92, -.22, "#e9e4d2 r0.3"),)]
    # Pegboard with the tools' shapes painted on it
    p += [b(2.2, .9, .03, 0, 1.0, -.345, "#b9a889 r0.85"), hit(2.2, .9, .06, 0, .95, -.34)]
    for x, w, h in ((-.95, .05, .26), (-.84, .04, .3), (-.74, .045, .22), (-.2, .06, .3), (-.08, .05, .24), (.98, .05, .3)): p += [b(w, h, .004, x, 1.45, -.329, "#7d6d51 r0.9"), b(w * .6, h * .94, .014, x, 1.455, -.32, STEEL), b(w * .8, h * .35, .022, x, 1.44, -.32, "#7a2b22 r0.6")]
    p += [b(.3, .02, .15, -.45, 1.5, -.27, STEEL)] + [cyl(.06, .1, -.55 + k * .075, 1.52, -.27, m) for k, m in enumerate(("#a9712e r0.5", ALUMINUM, "#3c5a44 r0.6"))]
    p += [b(.3, .16, .24, -.5 + k * .4, .25, 0, m, r=.01) for k, m in enumerate((SAND, STONE, "#5d4a3a r0.7", SAND))]
    return prop(p, merge=True, lods=True, script=script("workbench"))


def chest():
    p = [b(.86, .86, .5, 0, .16, -.02, STONE, r=.012), b(.88, .03, .54, 0, 1.07, -.01, STEEL, r=.008), b(.8, .05, .46, 0, 1.1, -.02, SAND, r=.01), hit(.88, 1.1, .52, 0, 0, -.02)]
    p = [b(.03, .94, .5, x, .14, -.02, STONE) for x in (-.425, .425)] + [b(.86, .94, .02, 0, .14, -.26, STONE), b(.86, .03, .5, 0, .13, -.02, STONE), b(.89, .05, .53, 0, 1.075, -.01, STONE, r=.01), hit(.88, 1.12, .5, 0, 0, -.03)]
    p += [q for x in (-.36, .36) for z in (-.2, .17) for q in (cyl(.1, .04, x, .03, z, RUBBER, turn=[0, 0, 90]), b(.06, .05, .06, x, .09, z, STEEL))]
    p += [tube([[.45, .75, -.16], [.5, .77, -.16], [.5, .77, .12], [.45, .75, .12]], .012, ALUMINUM, sides=6), b(.3, .06, .16, -.15, 1.125, -.1, "#7a2b22 r0.5", r=.01), cyl(.09, .05, .26, 1.125, -.05, YELLOW)]
    return prop(p, merge=True, lods=True, script=script("chest"))


def locker(n):
    p = [b(.44, 1.8, .02, 0, .1, -.23, STONE), b(.02, 1.8, .46, -.21, .1, 0, STONE), b(.02, 1.8, .46, .21, .1, 0, STONE), b(.44, .02, .46, 0, .1, 0, STONE), b(.44, .02, .46, 0, 1.88, 0, STONE), b(.4, .015, .4, 0, 1.55, -.02, STONE), b(.44, .1, .4, 0, 0, -.02, DARK), hit(.44, 1.9, .44, 0, 0, -.01)]
    if n == 0: p += [b(.3, .9, .1, 0, .55, -.05, "#5d6b78 r0.95", r=.04), b(.08, .5, .08, -.17, .85, -.05, "#5d6b78 r0.95", r=.035, turn=[0, 0, -6]), b(.08, .5, .08, .16, .85, -.05, "#5d6b78 r0.95", r=.035, turn=[0, 0, 6]), b(.11, .1, .28, -.08, .12, 0, "#3a2a1e r0.6", r=.03), b(.11, .1, .28, .08, .12, 0, "#3a2a1e r0.6", r=.03), b(.22, .13, .2, 0, 1.565, 0, "#2e3b45 r0.4 m0.3", r=.01)]
    else: p += [q for k in range(12) for q in (b(.115, .115, .115, -.13 + k % 3 * .125, .12 + k // 3 * .12, -.06, ("#c9b18a r0.9", "#d6c39f r0.9")[k % 2]),)] + [b(.2, .24, .02, 0, 1.0, -.21, PAPER), b(.3, .06, .2, 0, 1.565, 0, "#7a2b22 r0.9", r=.02)]
    return prop(p, merge=True, script="hinged")


def trolley():
    p = [b(.95, .03, .55, 0, y, 0, STONE, r=.006) for y in (.35, .83)] + [b(.95, .05, .012, 0, y, z, STONE) for y in (.35, .81) for z in (-.27, .27)] + [cyl(.028, .84, x, .06, z, STEEL) for x in (-.45, .45) for z in (-.25, .25)]
    p += [cyl(.1, .035, x, .0, z, RUBBER, turn=[0, 0, 90]) for x in (-.45, .45) for z in (-.25, .25)] + [tube([[-.47, .84, -.22], [-.58, .95, -.22], [-.58, .95, .22], [-.47, .84, .22]], .012, STEEL, sides=6), hit(.95, .86, .55, 0, 0, 0)]
    p += [b(.36, .16, .24, .15, .38, 0, "#7d5b38 r0.85"), b(.2, .1, .2, -.25, .38, .05, "#7a2b22 r0.5", r=.01), b(.3, .004, .24, .3, .86, .05, "#7a7468 r0.95", turn=[0, 12, 0])]
    return prop(p, merge=True)


def scale():
    m = "#7d7f7c r0.5 m0.5"
    p = [b(1.5, .045, 1.5, 0, 0, 0, m, solid=True), b(1.42, .003, 1.42, 0, .045, 0, "plant_plate")] + [b(1.52, .05, .05, 0, 0, z, YELLOW) for z in (-.76, .76)] + [b(.05, .05, 1.52, .76, 0, 0, YELLOW)]
    p += [b(.16, .06, .5, -.86, 0, 0, STONE), b(.12, 1.05, .16, -1.0, 0, 0, SAND, r=.02), hit(.26, 1.7, .5, -1.0, 0, 0)]
    return prop(p, merge=True, script=script("scale"))


def tractor():
    body, dark = SAND, DARK
    p = [b(.94, .3, 1.94, 0, .3, .05, body, r=.05), b(.72, .42, .9, 0, .56, .56, body, r=.06), b(.5, .34, .02, 0, .56, 1.015, dark)] + [b(.46, .016, .03, 0, .6 + k * .045, 1.02, ALUMINUM) for k in range(7)]
    p += [b(.98, .12, .12, 0, .3, 1.04, dark, r=.03), b(.98, .1, .02, 0, .31, 1.105, HAZARD), b(.9, .05, .9, 0, .58, -.45, dark, r=.02), b(.7, .32, .06, 0, .55, .17, body, r=.02), b(.46, .24, .1, 0, .86, .24, body, r=.03, turn=[25, 0, 0])]
    for x in (-.43, .43):
        for z, r in ((.72, .24), (-.6, .29)):
            p += [lathe([[r * .62, 0], [r * .9, .005], [r, .04], [r, .13], [r * .9, .165], [r * .62, .17], [0, .17]], x + (.085 if x > 0 else -.085), r - .085, z, RUBBER, sides=26, turn=[0, 0, -90 if x > 0 else 90]), cyl(r * 1.1, .02, x + (.085 if x > 0 else -.085) * 2.05, r - .01, z, IVORY, turn=[0, 0, 90]), cyl(.09, .03, x + (.085 if x > 0 else -.085) * 2.2, r - .015, z, STEEL, turn=[0, 0, 90])]
        p.append(b(.2, .04, .62, x * 1.05, .6, -.6, body, r=.02))
        p += [lathe([[.05, 0], [.085, .02], [.09, .07], [.08, .075], [0, .07]], x * .7, .8 - .035, .985, dark, sides=20, turn=[90, 0, 0])]
    p += [b(.5, .1, .46, 0, .66, -.42, "#5d4a3a r0.7", r=.04), b(.48, .42, .1, 0, .78, -.68, "#5d4a3a r0.7", r=.04, turn=[-8, 0, 0]), b(.3, .06, .3, 0, .62, -.42, dark)]
    p += [tube([[0, .7, .2], [0, .92, .13], [0, 1.05, .035]], .02, dark), tube([[.36, .8, .7], [.36, 1.25, .7]], .025, STEEL), b(.1, .06, .2, 0, .35, -1.0, STEEL), cyl(.03, .16, 0, .36, -1.06, STEEL)]
    p += [b(.09, .012, .14, x, .63, .05, STEEL, turn=[28, 0, 0]) for x in (-.16, .12)] + [hit(1.0, .62, 2.1, 0, 0, 0), hit(.7, .42, .7, 0, .6, .66)]
    return prop(p, merge=True, lods=True, script=script("tractor"), seats=[{"at": [0, .76, -.4], "size": [.96, 1.2, .8]}])


def flood():
    p = [cyl(.05, 1.95, 0, .1, 0, STEEL)] + [tube([[0, .55, 0], [math.sin(a) * .42, .02, math.cos(a) * .42]], .018, STEEL, sides=6) for a in (.5, .5 + math.tau / 3, .5 + math.tau * 2 / 3)]
    p += [b(.18, .24, .12, 0, .93, .06, STONE, r=.01), b(.03, .05, .03, .04, 1.03, .13, RUBBER), tube([[0, .93, .06], [.05, .5, .1], [.1, .03, .2], [.6, .012, .3]], .012, RUBBER, sides=6), hit(.3, 2.1, .3, 0, 0, 0)]
    return prop(p, merge=True, script=script("flood"))


def porch():
    """A house front with nothing behind it. The wall is at z = 0 and the porch comes toward +z."""
    p, door, siding = [], .55, "#d9dccf r0.7"
    left, right = -1.8, 1.8
    for k in range(17):
        y = .03 + k * .155
        for x0, x1 in ((left, door - .53), (door + .53, right)) if y < 2.12 else ((left, right),): p.append(b(x1 - x0, .165, .016, (x0 + x1) / 2, y, .04 + .006, siding, turn=[-4, 0, 0]))
    p += [b(3.6, 2.68, .02, 0, 0, .012, "#8f9187 r0.9")] # Behind the boards, and in the doorway
    p += [b(.09, 2.14, .1, door + k * .5, .02, .06, WHITE) for k in (-1, 1)] + [b(1.18, .1, .11, door, 2.1, .06, WHITE), b(1.0, .03, .14, door, .02, .07, OLDWOOD)]
    # A window with its lamp lit
    p += [b(.8, 1.05, .02, -1.0, .95, .055, "#ffdf9f g1.1"), b(.02, 1.05, .03, -1.0, .95, .065, WHITE), b(.8, .03, .03, -1.0, 1.47, .065, WHITE)] + [b(.07, 1.19, .05, -1.0 + k * .43, .88, .07, WHITE) for k in (-1, 1)] + [b(.93, .07, .05, -1.0, y, .07, WHITE) for y in (.88, 2.0)] + [b(1.0, .03, .12, -1.0, .86, .09, WHITE)]
    p += [b(.16, 1.02, .012, -1.0 + k * .31, .96, .069, "#efe6d2 r0.9") for k in (-1, 1)] + [b(.14, .56, .05, -1.0 + k * .56, 1.0 + j * .58, .07, "#3f5a4a r0.6") for k in (-1, 1) for j in (0,)] + [b(.14, .5, .05, -1.0 + k * .56, 1.6, .07, "#3f5a4a r0.6") for k in (-1, 1)]
    # Boards underfoot, posts, rail and a strip of roof
    p += [b(3.6, .02, .13, 0, 0, .1 + k * .138, "#8c8f88 r0.75" if k % 3 else "#84877f r0.75") for k in range(13)]
    for x in (-1.72, 1.72): p += [b(.1, 2.6, .1, x, .02, 1.78, WHITE, r=.008), b(.15, .08, .15, x, .02, 1.78, WHITE), b(.15, .06, .15, x, 2.5, 1.78, WHITE), hit(.12, 2.6, .12, x, 0, 1.78)]
    p += [b(3.6, .12, .08, 0, 2.58, 1.78, WHITE), b(1.3, .05, .06, -1.05, .78, 1.78, WHITE), b(1.3, .04, .05, -1.05, .14, 1.78, WHITE)] + [cyl(.032, .62, -1.6 + k * .11, .17, 1.78, WHITE) for k in range(11)] + [b(.08, .84, .08, -.4, .02, 1.78, WHITE), hit(1.35, .84, .08, -1.05, 0, 1.78)]
    for row in range(5): p += [b(.294, .02, .3, -1.65 + k * .3 + (row % 2) * .04, 2.645 + row * .032, 1.86 - row * .22, ("#6e5a4c r0.95", "#63503f r0.95", "#75614f r0.95")[(k * 5 + row * 2) % 3], turn=[8, 0, 0]) for k in range(12)]
    # The light, its switch, the bell, a mat and the mail
    X = door + .82
    p += [b(.1, .16, .02, X, 1.93, .065, "#a9712e r0.35 m0.8"), tube([[X, 2.03, .08], [X, 2.13, .16], [X, 2.13, .27]], .011, "#a9712e r0.35 m0.8"), lathe([[.1, 0], [.105, .01], [.05, .06], [.02, .08], [0, .08]], X, 2.03, .27, "#a9712e r0.35 m0.8", sides=20)]
    p += [b(.08, .13, .012, door + .62, 1.135, .064, "#efe6d2 r0.4", r=.004), b(.012, .03, .02, door + .62, 1.185, .07, "#efe6d2 r0.4"), b(.1, .025, .003, door + .62, 1.255, .07, "#c9b177 r0.9", turn=[0, 0, 6])]
    p += [b(.055, .1, .014, door - .6, 1.15, .064, "#a9712e r0.35 m0.8", r=.004), cyl(.022, .012, door - .6, 1.19, .073, IVORY, turn=[90, 0, 0])]
    p += [b(.8, .014, .46, door, .02, .62, "#7d6a45 r0.98"), b(.7, .003, .36, door, .034, .62, "#8d7950 r0.98")]
    p += [b(.3, .2, .1, 1.42, 1.1, .11, "#3f5a4a r0.4 m0.3", r=.01), b(.32, .015, .12, 1.42, 1.3, .115, "#3f5a4a r0.4 m0.3")]
    # A small table with a glass on it, set out every evening
    p += [lathe([[.14, 0], [.14, .015], [.025, .03], [.02, .5], [.2, .52], [.2, .54], [0, .54]], -.35, .02, 1.0, WHITE, sides=22), cyl(.06, .12, -.4, .56, .97, "#cfd6d2 r0.08"), cyl(.054, .09, -.4, .565, .97, "#e8d480 r0.1"), b(.13, .008, .19, -.27, .56, 1.04, "#6d3a2e r0.8", turn=[0, 20, 0]), hit(.3, .56, .3, -.35, 0, 1.0)]
    return prop(p, merge=True, lods=True, script=script("porch"))


def plot():
    tilt = dict(turn=[-38, 0, 0])
    p = [b(1.98, 1.54, .04, 0, 1.0 - .77, -.005, WOOD, **tilt)]
    c, sn = math.cos(math.radians(38)), math.sin(math.radians(38))
    for y in (-.75, .75): p.append(b(1.98, .06, .06, 0, 1.0 + y * c - .03, .02 - y * sn + .02, OLDWOOD, turn=[-38, 0, 0]))
    for x in (-.96, .96): p.append(b(.06, 1.54, .06, x, 1.0 - .77, .0 + .02, OLDWOOD, **tilt))
    p += [b(.06, 1.35, .06, x, 0, -.42, STONE) for x in (-.8, .8)] + [b(.06, .62, .06, x, 0, .4, STONE) for x in (-.8, .8)] + [b(.05, .05, .84, x, .1, 0, STONE) for x in (-.8, .8)] + [b(1.6, .05, .05, 0, .1, -.42, STONE)]
    p += [b(1.7, .16, .2, 0, .34, .5, SAND, r=.015), b(.34, .02, .16, .62, .5, .52, DARK), b(.02, .1, .02, .62, .5, .56, STEEL, turn=[30, 0, 0]), sph(.045, .045, .045, .62, .585, .585, MAGENTA, 12)]
    p += [b(.5, .5, .4, -.3, .13, -.15, STONE, r=.02), hit(1.98, 1.1, .5, 0, 0, -.2), hit(1.7, .5, .7, 0, 0, .2)] + [cyl(.02, .02, -.6 + k * .12, .49, .54, m) for k, m in enumerate((AMBER, OFF_AMBER, AMBER))]
    return prop(p, merge=True, script=script("plot"))


def transit():
    p = [tube([[0, 1.2, 0], [math.sin(a) * .3, .01, math.cos(a) * .3]], .016, WOOD, sides=8) for a in (.4, .4 + math.tau / 3, .4 + math.tau * 2 / 3)]
    p += [cyl(.13, .03, 0, 1.19, 0, "#a9712e r0.3 m0.85"), cyl(.09, .05, 0, 1.22, 0, STEEL), b(.016, .2, .04, -.05, 1.25, 0, "#a9712e r0.3 m0.85"), b(.016, .2, .04, .05, 1.25, 0, "#a9712e r0.3 m0.85"), b(.11, .02, .04, 0, 1.26, 0, "#a9712e r0.3 m0.85"), hit(.3, 1.2, .3, 0, 0, 0)]
    return prop(p, merge=True, script=script("transit"))


def cartons():
    p = [b(1.6, .03, .5, 0, y, 0, STEEL) for y in (.15, .75, 1.35)] + [b(.04, 1.9, .04, x, 0, z, STEEL) for x in (-.78, .78) for z in (-.23, .23)] + [hit(1.6, 1.9, .5, 0, 0, 0)]
    for y in (.18, .78, 1.38):
        for k in range(5):
            if (k + int(y * 10)) % 5: p += [b(.27, .3 + (k % 2) * .06, .36, -.62 + k * .31, y, 0, ("#c9b18a r0.9", "#bfa67c r0.9")[k % 2]), b(.27, .05, .004, -.62 + k * .31, y + .16, .181, "#a81f6b r0.8"), b(.12, .08, .004, -.62 + k * .31, y + .05, .181, PAPER)]
    return prop(p, merge=True)


def board(): return prop([b(1.5, .95, .03, 0, 1.15, .015, "#a5835a r0.95"), *(b(1.56, .05, .05, 0, y, .025, OLDWOOD) for y in (1.12, 2.08)), *(b(.05, .95, .05, x, 1.15, .025, OLDWOOD) for x in (-.76, .76))], merge=True)


def bare(**k): return prop([hit(.1, .1, .1, 0, 0, 0)], **k) if k.pop("solid", False) else prop([], **k)


def recorder(): return prop([b(.44, .09, .36, 0, 0, 0, "#6b6256 r0.5", r=.015), b(.42, .008, .34, 0, .088, 0, ALUMINUM), b(.4, .004, .07, 0, .096, .12, DARK), b(.05, .02, .03, 0, .096, .045, STEEL), cyl(.026, .012, -.15, .1, .12, IVORY), cyl(.026, .012, .15, .1, .12, IVORY), tube([[.22, .05, .0], [.27, .04, .05], [.27, .01, .14]], .006, RUBBER, sides=5)], merge=True, script=script("tape"))


PROPS = {
    "lab_hangar_roof": roof(), "lab_hangar_floor": floor_marks(), "lab_hangar_marks": bare(script=script("marks")), "lab_hangar_doors": bare(script=script("doors")),
    "lab_hangar_door_post": prop([b(.1, .95, .1, 0, 0, 0, STONE), b(.34, .03, .3, 0, 0, 0, STONE), hit(.4, .84, .3, 0, 0, 0)], script=script("door_box")), "lab_hangar_door_wall": prop([b(.06, 1.2, .06, 0, 1.55, .03, STEEL)], script=script("door_box")),
    "lab_hangar_console": console(), "lab_hangar_chair": chair(), "lab_hangar_racks": racks(), "lab_hangar_table": table(), "lab_hangar_binders": binders(), "lab_hangar_tape": recorder(), "lab_hangar_transit": transit(),
    "lab_hangar_loose": bare(script=script("loose")), "lab_hangar_crane": bare(script=script("crane")), "lab_hangar_scale": scale(), "lab_hangar_scrap": scrap_bench(), "lab_hangar_workbench": workbench(), "lab_hangar_chest": chest(),
    "lab_hangar_locker_0": locker(0), "lab_hangar_locker_1": locker(1), "lab_hangar_trolley": trolley(), "lab_hangar_tractor": tractor(), "lab_hangar_flood": flood(), "lab_hangar_tarp": bare(script=script("tarp")),
    "lab_hangar_porch": porch(), "lab_hangar_plot": plot(), "lab_hangar_cartons": cartons(), "lab_hangar_board": board(), "lab_hangar_days": prop([b(1.16, .7, .025, 0, 1.95, .015, DARK), b(.14, .16, .04, 0, 1.42, .02, STONE, r=.01), cyl(.05, .02, 0, 1.475, .05, MAGENTA, turn=[90, 0, 0]), b(.025, .4, .02, 0, 1.56, .012, STEEL)], merge=True, script=script("days")),
    "lab_hangar_extinguisher": prop([b(.2, .7, .02, 0, .75, .01, "#8c2a20 r0.6"), b(.18, .03, .2, 0, .77, .1, STEEL), b(.2, .025, .16, 0, 1.12, .08, STEEL)], merge=True, script=script("extinguisher")),
}


def doc(id, text, x, z, yaw=0, y=0, up=False): return P(f"hangar_{id}", "document", x, z, yaw, y=y, text=f"lab_hangar/{text}", **({"standing": True} if up else {}))


def place():
    west, south, north = -19.85, -2.3, -14.85
    locks = {"door": [.4, 1.74, .02], "at": [0, 1.0, .235], "material": "#a89f86 r0.5"}
    return {
        "props": [
            P("hangar_doors", "lab_hangar_doors", -9, -15), P("hangar_console", "lab_hangar_console", .72, -9.4, 90, y=UP), P("hangar_loose", "lab_hangar_loose", 0, 0), P("hangar_crane", "lab_hangar_crane", 0, 0),
            P("hangar_roof", "lab_hangar_roof", -8, -8.6), P("hangar_floor", "lab_hangar_floor", -8, -8.6), P("hangar_marks", "lab_hangar_marks", 0, 0),
            P("hangar_door_post", "lab_hangar_door_post", .72, -6.2, 90, y=UP), P("hangar_door_wall", "lab_hangar_door_wall", -16.2, north, 0, hangs=True),
            # The gallery
            P("hangar_seat_north", "lab_hangar_chair", 1.72, -10.75, -90, y=UP), P("hangar_seat_south", "lab_hangar_chair", 1.72, -8.0, -100, y=UP), P("hangar_racks", "lab_hangar_racks", 3.58, -11.6, -90, y=UP),
            P("hangar_table", "lab_hangar_table", 3.55, -8.9, -90, y=UP), P("hangar_tape", "lab_hangar_tape", 3.55, -9.0, -90, y=UP + .76), P("hangar_binders", "lab_hangar_binders", 3.72, -6.9, -90, y=UP), P("hangar_transit", "lab_hangar_transit", .85, -12.85, 90, y=UP),
            doc("checklist", "checklist", 3.45, -8.45, -90, UP + .765), doc("observed", "observed", 3.9 - .012, -8.9, -90, UP + 1.62, True),
            # Along the west wall
            P("hangar_scrap", "lab_hangar_scrap", west + .42, -5.9, 90), P("hangar_chest", "lab_hangar_chest", west + .31, -7.78, 90), P("hangar_workbench", "lab_hangar_workbench", west + .4, -9.6, 90),
            P("hangar_locker_a", "lab_hangar_locker_0", west + .25, -11.1, 90, title="Rourke's locker", **locks), P("hangar_locker_b", "lab_hangar_locker_1", west + .25, -11.55, 90, title="the spare bulbs", **locks),
            P("hangar_tarp", "lab_hangar_tarp", -18.55, -13.5), P("hangar_scale", "lab_hangar_scale", -16.6, -10.6), doc("scrap_log", "scrap_log", west + .5, -5.12, 90, .925),
            # South wall
            P("hangar_flood", "lab_hangar_flood", -14.9, -4.6, 124), P("hangar_board", "lab_hangar_board", -14.2, south, 180), P("hangar_extinguisher", "lab_hangar_extinguisher", -12.85, south, 180), P("hangar_days", "lab_hangar_days", -4.1, south, 180),
            doc("rules", "rules", -13.85, south - .036, 180, 1.62, True), doc("crane_card", "crane_card", -14.2, south - .036, 180, 1.6, True), doc("notice", "notice", -14.56, south - .036, 180, 1.63, True),
            P("hangar_tractor", "lab_hangar_tractor", -2.65, -3.33, -90), P("hangar_trolley", "lab_hangar_trolley", -1.45, -8.72),
            # Under the gallery
            P("hangar_porch", "lab_hangar_porch", 3.9, -11.1, -90), P("hangar_plot", "lab_hangar_plot", 3.1, -7.25, -90), P("hangar_cartons", "lab_hangar_cartons", 3.05, -14.55, 0),
            doc("bulb_log", "bulb_log", 2.86, -11.37, -78, .57), doc("plot_note", "plot_note", 3.9 - .012, -5.4, -90, 1.6, True),
        ],
        "lights": [desk_glow("hangar_porch_glow", 3.3, -10.0, 1.9, .5, 3.2), tubes("hangar_under_light", 1.2, -6.9, 2.8, .5, 4), desk_glow("hangar_bench_glow", -19.3, -5.6, 1.6, .35, 2.2)],
        "walls": [],
    }


def view(name, x, y, z, yaw, pitch, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


E = 1.67
VIEWS = [
    view("wide", -1, 2.4, -3.0, 62, 2), view("arrival", -9, E, -1.2, 0, 8), view("west", -11.5, E, -3.2, 78, 0), view("scrap", -17.9, E, -5.6, 90, -18), view("bench", -17.6, E, -9.4, 90, -10), view("tarp", -16.3, E, -11.9, 48, -14), view("scale", -14.6, 1.8, -9.4, 60, -12),
    view("south", -11, E, -7.5, 205, 2), view("southeast", -6.2, E, -6.6, 222, -8), view("east", -4.6, E, -7.6, 270, 2), view("porch", -.4, E, -11.2, 270, -4), view("porch_near", 2.1, E, -10.4, 280, -4), view("plot", 1.2, E, -7.2, 270, -14),
    view("gallery", 2.6, UP + E, -13.7, 150, -14), view("gallery_back", 1.5, UP + E, -6.2, 335, -8), view("over", 1.6, UP + E, -9, 78, -20), view("chairs", -2.4, E, -12.6, 200, -12), view("roof", -12, E, -5, 320, 38),
    view("doors", -5, E, -10.5, 20, 4),
    view("up_0", 0, 5, 0, 0, 0, station="Generated/Props/HangarConsole/Field", call=["start_up", 1.0]), view("up_east", -5.5, E, -5.2, 290, 6), view("up_west", -11.5, E, -4.2, 85, 6), view("up_over", 1.0, UP + E, -5.9, 70, -14), view("up_tarp", -16.0, E, -11.6, 48, -4),
    view("crane", -5.2, E, -4, 180, 0, station="Generated/Props/HangarCrane/Station", use=True, call=["restore", {"hook": [-13.6, 3.4, -5.2], "carried": 0, "loads": [[-13.6, 2.4, -5.2], [-18.7, 0, -3.3], [-1.5, 0, -6.3]]}]), view("scrap_use", -17.9, E, -5.6, 90, -18, station="Generated/Props/HangarScrap/Station", use=True, call=["work", 0.5]),
    view("dash", -2.25, 1.55, -3.33, 90, -38),
    view("power", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Power", use=True), view("coils", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Coils", use=True),
    view("tuning", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Tuning", use=True), view("field", 1.6, UP + E, -7.4, 90, -28, station="Generated/Props/HangarConsole/Field", use=True, call=["start_up", 1.0]),
]
