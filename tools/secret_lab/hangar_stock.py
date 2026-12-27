"""The hangar's loads and what lifts them, its tow of loose things, and what stands about on the floor."""
from hangar_shapes import *


def eye(y, r=.075, thick=.017, finish=IRON):
    """A lifting eye for the crane's hook, which passes through it from left to right. See _rest in hangar_crane.gd."""
    return [ring(r, thick, finish, (0, y + .085, 0), (0, 0, 90), 18, 8), lathe([(.06, 0), (.06, .012), (.034, .02), (.022, .034), (0, .034)], finish, at=(0, y - .012, 0), sides=14)]


def weight():
    """The one-ton weight: cast iron, with its words raised in the casting on two sides."""
    cast, bright = ENAMEL + "#3b3d3d", ENAMEL + "#d6cba4"
    p = [lathe([(0, 0), (.33, 0), (.355, .012), (.365, .035), (.365, .07), (.350, .085), (.350, .49), (.365, .505), (.365, .535), (.352, .56), (.30, .60), (.19, .632), (.145, .655), (.128, .69), (.130, .725), (.15, .75), (.152, .775), (.135, .795), (0, .80)], cast, sides=44, crease=28)]
    for side in (0, 180):
        p += [letters("1 TON", .13, bright, (0, .335, 0), (0, side, 0), .007, "serif_bold", .3495), letters("PROPERTY OF THE FRONT OFFICE", .024, bright, (0, .175, 0), (0, side, 0), .002, "sign", .3495)]
        p.append(lathe([(.03, 0), (.028, .005), (0, .005)], IRON, at=(.3495 * math.sin(math.radians(side + 90)), .29, .3495 * math.cos(math.radians(side + 90))), turn=(90, side + 90, 0), sides=14))  # Lead plugs, for setting it right
    return shade(p + eye(.80), .1, .5, 20)


def strap(w, h, d, x, finish=STEEL, wide=.04):
    """A steel band round a crate, over its lid."""
    t = .003
    return [bx(wide, h, t, x, 0, s * (d / 2 + t / 2), finish, .001) for s in (-1, 1)] + [bx(wide, t, d + 2 * t, x, h, 0, finish, .001)]


def bulb_crate():
    w, h, d = 1.1, .87, .9
    p = []
    tone = lambda i: OAK + ("#d9b482", "#cfa873", "#e0bd8d", "#c89f6b")[i % 4]
    y0, rows = .07, 5
    each = (h - y0 - .03) / rows
    for r in range(rows):
        for s in (-1, 1):
            p.append(bx(w - .06, each - .006, .02, 0, y0 + r * each, s * (d / 2 - .035), tone(r * 3 + s), .003))
            p.append(bx(.02, each - .006, d - .09, s * (w / 2 - .045), y0 + r * each, 0, tone(r * 2 + s + 1), .003))
    for i in range(6): p.append(bx(w, .024, d / 6 - .005, 0, h - .024, (i - 2.5) * d / 6, tone(i * 3 + 1), .003))
    for s in (-1, 1):
        for x in (-.5, .5): p.append(bx(.09, h - y0 - .03, .024, x, y0, s * (d / 2 - .013), tone(int(x * 4) + s), .003))
        for y in (y0, h - .115):
            p += [bx(w - .2, .085, .023, 0, y, s * (d / 2 - .0135), tone(int(y * 9) + s), .003), bx(.023, .085, d - .05, s * (w / 2 - .0225), y, 0, tone(int(y * 7) + s), .003)]
        p += [bx(.023, h - y0 - .2, .085, s * (w / 2 - .0225), y0 + .085, z, tone(int(z * 5) + s), .003) for z in (-.38, .38)]
        p += [bx(.05, .07, d - .04, s * .44, 0, 0, tone(2 + s), .004)]
        p += strap(w, h, d, s * .3)
    nails = [(sx * x, y, s * (d / 2 - .0008)) for s in (-1, 1) for x in (.48, .52) for y in (.12, .3, .47, .64, .8) for sx in (-1, 1)]
    p.append(quads(nails, .008, .008, INK))
    p.append(quads([(a, b, -c) for a, b, c in nails], .008, .008, INK, (0, 180, 0)))
    for turn, out in ((0, d / 2 - .0245), (180, d / 2 - .0245), (90, w / 2 - .0345), (-90, w / 2 - .0345)):
        q = [letters("LIGHT BULBS", .072, INK, (0, .585, out), (0, 0, 0), .001, "bold"), letters("100 W   5 GROSS", .036, INK, (0, .35, out), (0, 0, 0), .001, "bold")]
        p += place(q, (0, 0, 0), (0, turn, 0))
    # A lifting plate across both bands
    p += [bx(.68, .012, .09, 0, h + .003, 0, IRON, .003), *[lathe([(.012, 0), (.012, .009), (0, .01)], STEEL, at=(x, h + .015, z), sides=6) for x in (-.3, .3) for z in (-.028, .028)]]
    return shade(p + eye(.90), .09, .5, 18)


def drum(r, h, paint, sides=22):
    """A steel drum with rolled hoops, a rim and two bungs."""
    p = [lathe([(0, .012), (r * .955, .012), (r * .955, 0), (r * 1.01, 0), (r * 1.01, .014), (r * .985, .02), (r * .985, h * .325), (r * 1.02, h * .335), (r * 1.02, h * .345), (r * .985, h * .355), (r * .985, h * .645), (r * 1.02, h * .655), (r * 1.02, h * .665), (r * .985, h * .675), (r * .985, h - .02), (r * 1.01, h - .014), (r * 1.01, h), (r * .955, h), (r * .955, h - .014), (0, h - .012)], paint, sides=sides, crease=30)]
    p += [lathe([(.03, 0), (.03, .008), (.022, .012), (0, .012)], STEEL, at=(r * .62, h - .013, 0), sides=10), lathe([(.018, 0), (.018, .008), (0, .01)], STEEL, at=(-r * .66, h - .013, 0), sides=8)]
    return p


def coffee():
    """Four drums of coffee on a pallet, in a lifting cradle."""
    p = [bx(.09, .085, 1.0, x, 0, 0, OAK + "#a98558", .004) for x in (-.44, 0, .44)]
    p += [bx(1.0, .02, .13, 0, .085, (i - 3) * .145, OAK + ("#c39c69", "#b48d5c", "#cda774")[i % 3], .003) for i in range(7)]
    for k in range(4):
        at = (-.24 + k % 2 * .48, .105, -.24 + k // 2 * .48)
        d = drum(.23, .74, ENAMEL + ("#6b3d2a", "#74452f", "#64392a", "#6e412c")[k])
        for side in (15, 135, 255):
            d.append(letters("COFFEE", .062, PAPER, (0, .37, 0), (0, side + k * 20, 0), .001, "bold", .2268))
        p += place(d, at, (0, k * 75, 0))
    for x in (-.485, .485):  # The cradle: four rods from under the pallet to a cross on top
        for z in (-.42, .42):
            p += [bx(.024, .92, .024, x, .06, z, IRON, .004)]
        p.append(bx(.03, .03, .90, x, .97, 0, IRON, .004))
        p.append(bx(.03, .02, .90, x, .045, 0, IRON, .004))
    p += [bx(.95, .04, .05, 0, .975, 0, IRON, .005)]
    return shade(p + eye(1.02), .1, .5, 18)


def empty_drum():
    p = drum(.288, .87, SAND, 26)
    p += [letters("EMPTY", .075, INK, (0, .44, 0), (0, side, 0), .001, "bold", .2840) for side in (0, 180)]
    return shade(p, .08, .4, 18)


# --- The crane

def hook():
    """The block and its hook. Its origin is `hook` in hangar_crane.gd: the bowl's inside is 0.055 lower."""
    p = [cut_out([(-.07, .19), (.07, .19), (.105, .27), (.105, .38), (.07, .45), (-.07, .45), (-.105, .38), (-.105, .27)], .014, YELLOW, at=(0, 0, z), r=.003) for z in (-.05, .05)]
    p += [lathe([(.02, -.036), (.095, -.036), (.095, -.024), (.074, -.01), (.074, .01), (.095, .024), (.095, .036), (.02, .036)], IRON, at=(0, .35, 0), turn=(90, 0, 0), sides=22), lathe([(0, -.07), (.026, -.07), (.026, .07), (0, .07)], STEEL, at=(0, .35, 0), turn=(90, 0, 0), sides=12)]
    p += [bx(.15, .045, .114, 0, .205, 0, MAGENTA, .006)]
    p += [lathe([(.02, .06), (.034, .06), (.04, .07), (.04, .12), (.03, .135), (.022, .14), (.022, .2), (0, .2)], STEEL, sides=14)]
    p.append(limb([(0, .10, 0), (0, .05, 0), (.012, .035, 0), (.045, .022, 0), (.066, -.008, 0), (.062, -.045, 0), (.035, -.075, 0), (0, -.083, 0), (-.036, -.07, 0), (-.058, -.04, 0), (-.063, -.012, 0), (-.072, .012, 0)], [.017, .017, .017, .019, .021, .024, .026, .027, .023, .017, .012, .005], STEEL, 10))
    return shade(p, .06, .5, 20)


def hoist():
    """The crab that runs along the bridge. Its middle is the bridge's rail height."""
    p = [bx(1.04, .02, .70, 0, -.03, 0, IRON, .004)]
    for z in (-.34, .34): p.append(bx(1.04, .10, .02, 0, -.03, z, IRON, .004))
    for x in (-.42, .42):
        for z in (-.24, .24): p.append(lathe([(0, -.03), (.07, -.03), (.07, -.02), (.055, -.015), (.055, .02), (0, .02)], STEEL, at=(x, .05, z), turn=(0, 0, 90), sides=16))
    p += [lathe([(0, -.25), (.13, -.25), (.13, -.235), (.10, -.23), *[(.10 + (.006 if i % 2 else 0), -.2 + i * .0211) for i in range(20)], (.10, .23), (.13, .235), (.13, .25), (0, .25)], STEEL, at=(-.02, .12, -.04), turn=(0, 0, 90), sides=18, crease=50)]
    p += [bx(.02, .22, .24, x, -.01, -.04, OLIVE, .006) for x in (-.29, .25)]
    p += [lathe([(0, 0), (.09, 0), (.1, .012), *[(r, .03 + i * .014) for i in range(12) for r in ((.1,) if i % 2 else (.088,))], (.1, .21), (.07, .235), (0, .24)], OLIVE, at=(.27, .12, -.04), turn=(0, 0, -90), sides=16, crease=50)]
    p += [bx(.16, .20, .16, -.40, -.01, -.04, OLIVE, .012), bx(.26, .18, .12, .1, -.01, .25, BLACK, .008)]
    p += [tube([(.23, .08, .25), (.33, .06, .25), (.38, .08, .1), (.38, .10, .05)], .012, RUBBER, smooth=2, sides=6)]
    return shade(p, .12, .5, 16)


def pendant():
    """The crane's box of buttons, on its cable from the ceiling. It faces -Z. See _build_pendant in hangar_crane.gd."""
    p = [bx(.36, .5, .02, 0, 1.5, .055, SAND, .006), bx(.05, .05, .20, 0, 1.425, -.04, STEEL, .006), bx(.12, .12, .012, 0, 1.39, .06, STEEL, .003)]
    p += [tube([(0, 6.1, 0), (0, 3.0, .02), (.01, 1.75, -.10), (0, 1.5, -.14), (0, 1.42, -.14)], .011, RUBBER, smooth=3, sides=6), lathe([(.026, 0), (.024, .02), (.016, .05), (0, .05)], RUBBER, at=(0, 1.405, -.14), sides=12)]
    p += [bx(.115, .335, .085, 0, 1.07, -.14, YELLOW, .014), bx(.095, .31, .006, 0, 1.083, -.185, BLACK, .003)]
    front = Face((0, 1.24, -.188), (0, 180, 0))
    for k in range(6):
        p += [front.round([(.019, 0), (.019, .004), (.015, .005), (.014, .013), (0, .015)], BAKELITE if k < 4 else STEEL, .024 - k % 2 * .048, .11 - k // 2 * .052, 0, 14)]
    p += [front.round([(.028, 0), (.028, .003), (.012, .004), (.012, .012), (.022, .014), (.022, .022), (.014, .027), (0, .028)], MAGENTA, 0, -.10, 0, 16)] + [front.screw(x, y) for x in (-.04, .04) for y in (-.14, .145)]
    p += [front.box(.03, .004, .001, .024 - k % 2 * .048, .087 - k // 2 * .052, 0, PAPER, 0) for k in range(6)]
    return shade(p, .06, .5, 18)


# --- Loose things. Each lies as hangar_loose.gd puts it

def pail():
    """A workman's lunch pail with a domed lid."""
    tin = ENAMEL + "#35444f"
    dome = [(-.13, 0), (.13, 0), (.13, .155)] + [(.13 * math.cos(a), .155 + .075 * math.sin(a)) for a in (math.pi * i / 10 for i in range(1, 10))] + [(-.13, .155)]
    p = [cut_out(dome, .125, tin, r=.007), bx(.268, .008, .133, 0, .15, 0, tin, .003), bx(.264, .012, .129, 0, 0, 0, tin, .003)]
    p += [bx(.02, .045, .006, x, .13, .066, ALUMINUM, .002) for x in (-.075, .075)]
    p += [tube([(-.05, .226, 0), (-.048, .254, 0), (.048, .254, 0), (.05, .226, 0)], .0055, ALUMINUM, smooth=2, sides=6)] + [bx(.02, .008, .02, x, .224, 0, ALUMINUM, .002) for x in (-.05, .05)]
    p += [bx(.11, .03, .001, 0, .075, .0625, PAPER, 0), letters("P. ROURKE", .014, INK, (0, .09, .0637), deep=.0004, font="hand")]
    return shade(p, .05, .4, 16)


def bucket():
    zinc = METAL + "#aeb4b6"
    p = [lathe([(0, .012), (.1, .012), (.1, 0), (.106, 0), (.108, .02), (.127, .16), (.130, .163), (.130, .170), (.128, .174), (.141, .276), (.146, .28), (.146, .288), (.138, .288), (.136, .276), (.103, .022), (0, .02)], zinc, sides=24, crease=40)]
    p += [bx(.026, .034, .004, x * .144, .238, 0, zinc, .001, (0, 90, 0)) for x in (-1, 1)]
    p += [tube([(-.146, .258, 0), (-.13, .33, .05), (-.07, .39, .09), (0, .41, .10), (.07, .39, .09), (.13, .33, .05), (.146, .258, 0)], .0035, STEEL, smooth=3, sides=6), lathe([(0, -.045), (.01, -.045), (.012, -.03), (.012, .03), (.01, .045), (0, .045)], OAK + "#b98a58", at=(0, .41, .10), turn=(0, 0, 90), sides=10)]
    return shade(p, .1, .5, 16)


def broom():
    """A push broom that lies along x, its brush at -X."""
    p = [tube([(-.50, .055, 0), (.75, .016, 0)], .0125, MAPLE, sides=8), bx(.055, .045, .42, -.545, .03, 0, OAK + "#9a6a40", .008), limb([(-.545, .06, 0), (-.50, .055, 0), (-.46, .054, 0)], [.022, .02, .014], STEEL, 8)]
    import random
    dice = random.Random(3)
    for row in range(3):
        for i in range(17):
            z = (i - 8) * .0245
            tuft = flat(.075, .013, .021, -.60, .034 + row * .012 - .004, z, ("#c9ab6a", "#b99a5a", "#d3b87a")[dice.randrange(3)] + DULL, (0, dice.uniform(-6, 6), dice.uniform(-5, 7)))
            p.append(tuft)
    return shade(p, .05, .5, 14)


def clipboard():
    p = [bx(.225, .004, .315, 0, 0, 0, OAK + "#a97c4e", .0015), bx(.205, .0025, .27, 0, .004, .012, PAPER, .001), bx(.205, .0008, .268, .002, .0065, .013, PAPER, 0, (0, 1.2, 0))]
    p += [bx(.09, .004, .035, 0, .006, -.135, ALUMINUM, .0015), tube([(-.045, .012, -.15), (.045, .012, -.15)], .006, ALUMINUM, sides=6), bx(.07, .003, .02, 0, .012, -.162, ALUMINUM, .001, (18, 0, 0))]
    p += [flat(.15 - i % 3 * .02, .0004, .0025, -.012, .0074, -.085 + i * .022, INK) for i in range(9)]
    return shade(p, .03, .4, 14)


def mug():
    white = ENAMEL + "#ece7d8"
    p = [lathe([(0, 0), (.026, 0), (.027, .004), (.034, .012), (.038, .035), (.040, .088), (.0415, .092), (.039, .093), (.037, .088), (.034, .02), (0, .014)], white, sides=20, crease=50), tube([(.037, .076, 0), (.06, .075, 0), (.067, .055, 0), (.06, .032, 0), (.036, .024, 0)], .0052, white, smooth=3, sides=8)]
    return shade(p, .05, .3, 16)


def mug_annex(): return mug() + [letters("ANNEX", .014, INK, (0, .05, 0), (0, 0, 0), .0006, "bold", .0388)]


def spare_wheel():
    return shade(tire(.29, .17, .17, (0, .086, 0)), .08, .5, 16)


# --- On the floor

def cable_ramp():
    """One meter of a rubber cable guard along x, with yellow lids over its three channels."""
    p = []
    for s in (-.25, .25):
        profile = [(-.19, 0), (.19, 0), (.185, .008), (.095, .034), (-.095, .034), (-.185, .008)]
        p.append(cut_out(profile, .494, RUBBER, at=(s, 0, 0), turn=(0, 90, 0), r=.003))
        p.append(bx(.486, .006, .15, s, .0335, 0, ENAMEL + "#d9a91a", .002))
        for z in (-.05, .05): p.append(flat(.44, .0015, .012, s, .0392, z, ENAMEL + "#c4981a"))
        for z in (-1, 1): p += [flat(.02, .004, .06, s + (k - 3.5) * .055, .018, z * .137, RUBBER, (z * 16, 0, 0)) for k in range(8)]
    return shade(p, .03, .5, 14)


def stand():
    """A rolling work stand: a platform 1.2 up at +X, and six steps down to -X."""
    p = []
    y1, half = 1.2, .42
    tubes = lambda *paths, r=.02, f=YELLOW: [tube(q, r, f, sides=8) for q in paths]
    # Platform with a toe board
    p += [bx(.96, .05, .90, .62, y1 - .054, 0, STONE, .006), bx(.92, .006, .86, .62, y1 - .004, 0, BLACK, .002)]
    p += [bx(.92, .09, .012, .62, y1, s * .437, YELLOW, .003) for s in (-1, 1)] + [bx(.012, .09, .87, 1.088, y1, 0, YELLOW, .003)]
    for z in (-half, half):
        # Legs, braces, handrail
        p += tubes([(1.06, .14, z), (1.06, y1 + .98, z)], [(.18, .14, z), (.18, y1 + .98, z)], [(.18, .20, z), (1.06, .20, z)], [(.20, .24, z), (1.04, y1 - .08, z)])
        p += tubes([(1.06, y1 + 1.0, z), (.18, y1 + 1.0, z), (-1.02, 1.02, z), (-1.10, .94, z), (-1.10, .10, z)], [(1.06, y1 + .5, z), (.18, y1 + .5, z), (-1.08, .48, z)])
        p.append(cut_out([(-1.22, .0), (-1.06, .0), (.16, y1 - .05), (.16, y1 + .0), (.06, y1 + .0), (-1.22, .12)], .012, STONE, at=(0, 0, z * .97), r=.003))
        p += [t for x in (.18, 1.06) for t in caster(x, z, .058, STEEL, 25 if x > 1 else -30)]
        p += [lathe([(0, 0), (.045, 0), (.045, .008), (.014, .016), (.014, .22), (0, .22)], STEEL, at=(x, .005, z * 1.1), sides=10) for x in (.30, .94)] + [bx(.05, .04, .06, x, .19, z * 1.06, STEEL, .004) for x in (.30, .94)]
    p += tubes([(1.06, y1 + 1.0, -half), (1.06, y1 + 1.0, half)], [(1.06, y1 + .5, -half), (1.06, y1 + .5, half)], [(1.06, .20, -half), (1.06, .20, half)], [(.18, .20, -half), (.18, .20, half)], [(1.06, .24, -half), (1.06, y1 - .08, half)])
    for i in range(5):  # Steps
        y = (i + 1) * y1 / 6
        x = -1.13 + (i + .5) * 1.29 / 6 + .06
        p += [bx(.21, .022, .80, x, y - .022, 0, STONE, .004), bx(.02, .026, .80, x - .1, y - .024, 0, YELLOW, .003), *[flat(.012, .002, .74, x + .03 * k, y - .0005, 0, IRON) for k in range(-1, 3)]]
    # A tool tray on the rail
    p += [bx(.24, .008, .5, .97, y1 + .84, 0, STONE, .002)] + [bx(.24, .05, .008, .97, y1 + .84, z, STONE, .002) for z in (-.25, .25)] + [bx(.008, .05, .5, x, y1 + .84, 0, STONE, .002) for x in (.85, 1.09)]
    return shade(p, .1, .45, 16)


def flood_stand():
    p = [lathe([(0, .0), (.022, .0), (.022, 1.1), (.03, 1.1), (.03, 1.13), (.016, 1.14), (.016, 2.0), (0, 2.0)], STEEL, at=(0, .06, 0), sides=14)]
    p += [lathe([(.038, 0), (.038, .05), (.024, .055), (0, .055)], BLACK, at=(0, y, 0), sides=14) for y in (.60, .30)]
    p.append(tube([(.03, 1.175, 0), (.07, 1.175, 0)], .008, STEEL, sides=6))
    p.append(bx(.012, .045, .02, .075, 1.152, 0, BAKELITE, .003))
    for i in range(3):
        a = .5 + math.tau * i / 3
        s, c = math.sin(a), math.cos(a)
        p += [tube([(s * .035, .63, c * .035), (s * .44, .025, c * .44)], .0115, STEEL, sides=8), tube([(s * .035, .325, c * .035), (s * .24, .325, c * .24)], .007, STEEL, sides=6), lathe([(0, 0), (.02, 0), (.022, .02), (.014, .035), (0, .035)], RUBBER, at=(s * .443, 0, c * .443), sides=10)]
    # Switch box, plug and cable
    p += [bx(.16, .22, .09, 0, .95, .07, STONE, .012), bx(.13, .19, .006, 0, .965, .115, ALUMINUM, .002), bx(.05, .03, .06, 0, 1.03, .03, STEEL, .003)]
    p += [bx(.026, .05, .012, 0, 1.03, .12, BAKELITE, .004), bx(.012, .034, .024, 0, 1.045, .128, BAKELITE, .004, (22, 0, 0))]
    p += [tube([(0, .95, .06), (.03, .7, .08), (.09, .2, .14), (.16, .014, .25), (.3, .012, .36), (.48, .012, .30), (.62, .012, .38)], .009, RUBBER, smooth=4, sides=6)]
    p += [tube([(.02, 1.17, .07), (.06, 1.5, .05), (.03, 1.9, .03), (0, 2.03, .02)], .007, RUBBER, smooth=3, sides=6), ring(.075, .009, RUBBER, (-.04, .60, .05), (80, 20, 0), 16, 5), ring(.068, .009, RUBBER, (-.04, .592, .062), (74, 10, 0), 16, 5)]
    return shade(p, .06, .45, 16)


def flood_head():
    """Two lamps on a bar. The glass is made by hangar_flood.gd, 0.033 up and 0.155 forward."""
    p = [bx(.98, .04, .045, 0, -.02, 0, STEEL, .005), lathe([(.03, 0), (.03, .07), (0, .07)], BLACK, at=(0, -.06, 0), sides=12)]
    for x in (-.27, .27):
        q = [lathe([(0, -.02), (.045, -.018), (.06, .0), (.066, .05), (.10, .085), (.155, .165), (.172, .225), (.182, .23), (.182, .243), (.166, .243), (.160, .225), (.10, .10), (0, .08)], SAND, sides=24, crease=40)]
        q += [ring(.176, .004, STEEL, (0, .25, 0), sides=20, round_=5)] + [tube([(math.sin(a) * .176, .25, math.cos(a) * .176), (0, .262, 0), (-math.sin(a) * .176, .25, -math.cos(a) * .176)], .0025, STEEL, sides=5) for a in (0, math.pi / 3, math.pi * 2 / 3)]
        q += [ring(.05 + i * .004, .004, SAND, (0, .004 + i * .013, 0), sides=16, round_=5) for i in range(3)]
        p += place(q, (x, .063, -.06), (98, 0, 0))
        p.append(tube([(x - .20, .06, 0), (x - .20, -.0, 0), (x + .20, -.0, 0), (x + .20, .06, 0)], .008, STEEL, sides=6))
        p += [lathe([(.018, 0), (.018, .014), (0, .018)], BAKELITE, at=(x + s * .20, .055, 0), turn=(0, 0, -90 * s), sides=8) for s in (-1, 1)]
    return shade(p, .08, .5, 16)


def bottle():
    """A fire extinguisher of the time, standing at its own foot. Its hose hangs at +X."""
    p = [lathe([(0, .012), (.066, .012), (.070, 0), (.077, 0), (.080, .012), (.080, .385), (.076, .415), (.06, .445), (.034, .462), (.028, .466), (.028, .49), (0, .49)], RED, sides=26, crease=40)]
    p += [lathe([(.031, 0), (.031, .02), (.022, .028), (.018, .05), (0, .05)], BRASS, at=(0, .478, 0), sides=14)]
    p += [bx(.018, .007, .13, 0, .528, .032, STEEL, .002), bx(.02, .007, .15, 0, .556, .036, STEEL, .002, (-11, 0, 0)), bx(.016, .034, .018, 0, .524, -.03, STEEL, .002), ring(.012, .0018, STEEL, (.02, .545, .0), (0, 0, 90), 10, 5)]
    p += [tube([(.018, .505, 0), (.07, .51, 0), (.108, .46, .004), (.116, .34, .012), (.106, .22, .018)], .0095, RUBBER, smooth=4, sides=8), limb([(.106, .235, .018), (.104, .19, .018), (.101, .13, .018), (.10, .10, .018)], [.012, .013, .021, .027], BAKELITE, 12)]
    p += [bx(.026, .02, .03, .09, .30, .012, STEEL, .002)]
    label = letters("FIRE", .032, PAPER, (0, .29, 0), (0, 0, 0), .0008, "bold", .080)
    p += [label, letters("10 LB", .018, PAPER, (0, .245, 0), (0, 0, 0), .0008, "bold", .080), ring(.0805, .0025, PAPER, (0, .335, 0), sides=26, round_=4), ring(.0805, .0025, PAPER, (0, .222, 0), sides=26, round_=4)]
    return shade(p, .05, .4, 16)


def bracket():
    """Where the extinguisher hangs, against the wall at z = 0."""
    p = [bx(.22, .72, .012, 0, .74, .006, ENAMEL + "#8c2a20", .004), bx(.17, .012, .17, 0, .788, .115, STEEL, .003), bx(.17, .03, .01, 0, .788, .20, STEEL, .003)]
    p += [tube([(-.02, .80, .015), (-.09, .80, .05), (-.088, .80, .02)], .004, STEEL, sides=5)]
    p += [tube([(-.09, 1.12, .012), (-.089, 1.12, .13), (-.05, 1.12, .205), (.05, 1.12, .205), (.089, 1.12, .13), (.09, 1.12, .012)], .006, STEEL, smooth=3, sides=6)]
    p += [lathe([(.009, 0), (.008, .004), (0, .005)], STEEL, at=(x, y, .012), turn=(90, 0, 0), sides=8) for x in (-.085, .085) for y in (.77, 1.43)]
    return shade(p, .06, .4, 14)


THINGS = ({"cable_ramp": cable_ramp, "stand": stand, "flood_stand": flood_stand, "bracket": bracket},
          {"weight": weight, "bulb_crate": bulb_crate, "coffee": coffee, "empty_drum": empty_drum, "hook": hook, "hoist": hoist, "pendant": pendant, "pail": pail, "bucket": bucket, "broom": broom, "clipboard": clipboard, "mug": mug, "mug_annex": mug_annex,
           "spare_tire": spare_wheel, "flood_head": flood_head, "bottle": bottle})
