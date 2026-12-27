"""The crew's benches along the hangar's west wall, with their tools, chest, lockers, scale and trolley."""
from hangar_shapes import *

BENCH = .92  # The top of both benches


# --- Hand tools, lying flat on a board that faces +Z. Each gives its outline, for the painted shape behind it.

def wrench(high, x, y, z, finish=STEEL):
    """A combination wrench, hung by its ring at x, y."""
    w = high * .055
    r = high * .085
    jaw = high * .10
    cy = -high + jaw
    ring_ = [(r * math.cos(a), r * math.sin(a)) for a in (math.radians(-50 + 280 * i / 12) for i in range(13))]
    open_ = [(jaw * math.cos(a), cy + jaw * math.sin(a)) for a in (math.radians(120 + 105 * i / 5) for i in range(6))]
    slot = [(-jaw * .45, cy - jaw * .9), (-jaw * .4, cy + jaw * .1), (0, cy + jaw * .3), (jaw * .4, cy + jaw * .1), (jaw * .45, cy - jaw * .9)]
    other = [(-a, b) for a, b in reversed(open_)]
    outline = ring_ + open_ + slot + other
    hole = [(r * .55 * math.cos(math.tau * i / 8), r * .55 * math.sin(math.tau * i / 8)) for i in range(8)]
    return [cut_out(outline, .007, finish, at=(x, y, z + .006), holes=[hole])], [(a * 1.12, b * 1.02) for a, b in outline]


def screwdriver(high, x, y, z, grip):
    return [limb([(x, y, z), (x, y - high * .08, z), (x, y - high * .3, z), (x, y - high * .38, z), (x, y - high * .4, z)], [.009, .0135, .012, .0125, .006], grip, 8), tube([(x, y - high * .38, z), (x, y - high * .97, z)], .0034, STEEL, sides=6), bx(.008, .02, .0025, x, y - high, z, STEEL, .0008)], [(-.018, .004), (.018, .004), (.018, -high * .4), (.008, -high * .42), (.008, -high * 1.02), (-.008, -high * 1.02), (-.008, -high * .42), (-.018, -high * .4)]


def pliers(high, x, y, z, grip):
    p = []
    for s in (-1, 1):
        p.append(limb([(x + s * .004, y, z), (x + s * .009, y - high * .16, z), (x + s * .006, y - high * .27, z)], [.004, .008, .009], STEEL, 6))
        p.append(tube([(x - s * .004, y - high * .27, z), (x - s * .021, y - high * .42, z), (x - s * .026, y - high * .7, z), (x - s * .018, y - high, z)], .0062, grip, smooth=2, sides=6))
    p.append(lathe([(.013, 0), (.013, .013), (0, .015)], STEEL, at=(x, y - high * .27, z - .006), turn=(90, 0, 0), sides=10))
    return p, [(-.014, .004), (.014, .004), (.02, -high * .25), (.04, -high * .5), (.036, -high * 1.02), (-.036, -high * 1.02), (-.04, -high * .5), (-.02, -high * .25)]


def hammer(high, x, y, z):
    return [limb([(x, y + .01, z), (x, y - high * .5, z), (x, y - high, z)], [.009, .011, .014], OAK + "#d9a868", 8), limb([(x - .062, y, z), (x - .035, y, z), (x - .03, y, z), (x + .02, y, z), (x + .06, y, z)], [.0165, .0165, .012, .0125, .004], STEEL, 10)], [(-.07, .022), (.07, .012), (.07, -.012), (.02, -.02), (.021, -high * 1.03), (-.021, -high * 1.03), (-.018, -.02), (-.07, -.022)]


def hacksaw(wide, x, y, z):
    return [tube([(x + wide * .42, y - .10, z), (x + wide * .42, y, z), (x - wide * .42, y, z), (x - wide * .42, y - .10, z)], .006, STEEL, smooth=1, sides=6), flat(wide * .84, .012, .0015, x, y - .108, z, IRON), limb([(x - wide * .42, y - .04, z), (x - wide * .46, y - .08, z), (x - wide * .52, y - .15, z)], [.010, .013, .012], RED, 8)], [(-wide * .46, .014), (wide * .46, .014), (wide * .46, -.12), (-wide * .4, -.12), (-wide * .5, -.17), (-wide * .58, -.15), (-wide * .48, -.05)]


def try_square(x, y, z):
    return [bx(.022, .15, .012, x, y - .15, z, OAK + "#9a6a40", .002), bx(.19, .028, .002, x + .10, y - .03, z, STEEL, .0005)], [(-.017, .006), (.20, .006), (.20, -.036), (.017, -.036), (.017, -.157), (-.017, -.157)]


def folded_bin(w, h, d, x, y, z, finish=SAND):
    t = .003
    return [bx(w, t, d, x, y, z, finish, .001)] + [bx(w, h, t, x, y, z + s * d / 2, finish, .001) for s in (-1, 1)] + [bx(t, h, d, x + s * w / 2, y, z, finish, .001) for s in (-1, 1)] \
        + [bx(w + .012, .006, .012, x, y + h - .003, z + s * d / 2, finish, .0025) for s in (-1, 1)] + [bx(.012, .006, d, x + s * w / 2, y + h - .003, z, finish, .0025) for s in (-1, 1)] + [bx(.07, .025, .001, x, y + h * .4, z + d / 2 + .002, PAPER, 0)]


def workbench():
    """The spindle, the drill's levers and the vise's jaw are made in hangar_workbench.gd."""
    p = [bx(2.2, .06, .142, 0, BENCH - .06, (i - 2) * .144, OAK + ("#e9bf86", "#dcb079", "#f0c894", "#d9ab72", "#e5ba82")[i], .004) for i in range(5)]
    wood = OAK + "#b48a5a"
    p += [bx(.09, .83, .09, x, .03, z, wood, .006) for x in (-1.02, 0, 1.02) for z in (-.28, .28)] + [bx(.10, .03, .10, x, 0, z, RUBBER, .004) for x in (-1.02, 0, 1.02) for z in (-.28, .28)]
    p += [bx(2.1, .11, .03, 0, BENCH - .17, .27, wood, .004), bx(2.1, .11, .03, 0, BENCH - .17, -.27, wood, .004)] + [bx(.06, .08, .5, x, .17, 0, wood, .004) for x in (-1.02, 0, 1.02)]
    p += [bx(2.12, .022, .148, 0, .25, (i - 1.5) * .152, OAK + ("#a57b4d", "#af8655", "#9c7346", "#aa8050")[i], .003) for i in range(4)]
    p += [lathe([(.011, 0), (.01, .005), (0, .006)], STEEL, at=(x, .80, .286), turn=(90, 0, 0), sides=6) for x in (-1.02, -.99, 0, .99, 1.02)]
    # Pegboard
    p += [bx(2.2, .90, .012, 0, 1.0, -.345, ENAMEL + "#c2b08c", .002)] + [bx(2.2, .03, .03, 0, y, -.345, wood, .004) for y in (.985, 1.885)] + [bx(.03, .92, .03, x, .99, -.345, wood, .004) for x in (-1.1, 1.1)]
    p.append(quads([(-1.05 + i * .05, 1.05 + j * .05, -.3383) for i in range(43) for j in range(17)], .008, .008, INK))
    z, paint = -.322, ENAMEL + "#8a7a5a"

    def hang(made, x, y):
        things, outline = made
        p.extend(things)
        p.append(cut_out([(a, b) for a, b in outline], .0012, paint, at=(x, y, -.3376)))
        p.append(tube([(x, y + .008, -.34), (x, y + .008, -.312), (x, y + .016, -.309)], .0022, STEEL, sides=5))
    for i, h in enumerate((.30, .27, .245, .22, .20, .18, .165)): hang(wrench(h, -1.0 + i * .066, 1.82, z), -1.0 + i * .066, 1.82)
    for i, (h, g) in enumerate(((.27, RED), (.24, YELLOW), (.21, RED), (.17, BAKELITE))): hang(screwdriver(h, -.50 + i * .055, 1.83, z, g), -.50 + i * .055, 1.83)
    for i, (h, g) in enumerate(((.21, RED), (.19, RED), (.18, BAKELITE))): hang(pliers(h, -.24 + i * .1, 1.82, z, g), -.24 + i * .1, 1.82)
    hang(hammer(.31, .10, 1.81, z), .10, 1.81)
    hang(hammer(.26, .26, 1.81, z), .26, 1.81)
    hang(hacksaw(.34, -.80, 1.36, z), -.80, 1.36)
    hang(try_square(.88, 1.82, z), .88, 1.82)
    # A shelf of tins on the board
    p += [bx(.42, .008, .11, -.34, 1.36, -.283, STEEL, .002), bx(.42, .025, .004, -.34, 1.36, -.23, STEEL, .001)]
    for i, (r, h, tone) in enumerate(((.034, .10, RED), (.034, .10, SAND), (.03, .085, GREEN), (.04, .06, ALUMINUM), (.028, .11, YELLOW))):
        p.append(lathe([(0, 0), (r, 0), (r * 1.04, .003), (r, .006), (r, h - .008), (r * 1.05, h - .004), (r * .95, h), (0, h - .002)], tone, at=(-.51 + i * .085, 1.368, -.284), sides=14))
        p.append(lathe([(r * 1.004, h * .28), (r * 1.004, h * .72)], PAPER, at=(-.51 + i * .085, 1.368, -.284), sides=14))
    # Drill press
    X, green = .62, OLIVE
    p += [bx(.30, .035, .40, X, BENCH, -.05, green, .01), bx(.17, .012, .20, X, BENCH + .034, .02, STEEL, .003), lathe([(.058, 0), (.05, .03), (.036, .06), (.031, .065), (.031, .82), (0, .82)], STEEL, at=(X, BENCH + .03, -.19), sides=16)]
    p += [lathe([(0, 0), (.11, 0), (.117, .006), (.117, .018), (.11, .022), (0, .022)], STEEL, at=(X, 1.10, 0), sides=22), bx(.06, .045, .19, X, 1.06, -.10, green, .012), lathe([(.045, 0), (.05, .006), (.05, .07), (.045, .076), (0, .076)], green, at=(X, 1.05, -.19), sides=14)]
    p += [flat(.012, .001, .15, X, 1.1222, 0, INK), flat(.15, .001, .012, X, 1.1222, 0, INK), tube([(X + .05, 1.09, -.19), (X + .09, 1.09, -.19), (X + .09, 1.06, -.16)], .005, STEEL, sides=6)]
    head = lambda z_, w, y0, y1, r: [(x_ + X, y_, z_) for x_, y_, z_ in hoop(z_, w, y0, y1, r, 4, .02)]
    p.append(loft([head(-.26, .10, 1.46, 1.60, .04), head(-.245, .13, 1.43, 1.62, .05), head(-.1, .14, 1.42, 1.625, .05), head(-.05, .165, 1.40, 1.63, .05), head(.055, .165, 1.40, 1.63, .06), head(.075, .13, 1.43, 1.61, .05)], green))
    guard = [(.075 * math.cos(a), .02 + .085 * math.sin(a)) for a in (math.pi * i / 8 for i in range(9))] + [(-.095 * math.cos(a), -.26 - .095 * math.sin(a)) for a in (math.pi * i / 8 for i in range(9))]
    p.append(cut_out(guard, .075, green, at=(X, 1.672, 0), turn=(90, 0, 0), r=.012))
    p += [lathe([(0, 0), (.055, 0), (.068, .012), (.068, .17), (.058, .185), (0, .19)], BLACK, at=(X, 1.44, -.325), sides=16), bx(.05, .05, .03, X, 1.50, -.27, STEEL, .004)]
    p += [bx(.07, .05, .003, X, 1.53, .072, ALUMINUM, .001), lathe([(.014, 0), (.012, .01), (0, .011)], RED, at=(X - .03, 1.48, .07), turn=(90, 0, 0), sides=10), lathe([(.03, -.004), (.03, .02), (0, .02)], STEEL, at=(X, 1.385, 0), sides=14)]
    p += [tube([(X - .05, 1.46, -.33), (X - .12, 1.2, -.33), (X - .16, .96, -.31), (X - .32, 1.02, -.325)], .006, RUBBER, smooth=3, sides=5)]
    p += [bx(.16, .03, .09, X, 1.122, .0, OAK + "#c99c66", .003)]
    # Vise, without its sliding jaw
    V, iron = .12, ENAMEL + "#4f5a4e"
    p += [lathe([(0, 0), (.085, 0), (.085, .012), (.07, .02), (.055, .035), (0, .035)], iron, at=(V, BENCH, .20), sides=18), bx(.085, .075, .16, V, .945, .19, iron, .014), loft([[(V + a * .5, b, c) for a, b, c in ring_] for ring_ in ([(-.13, 1.0, .14), (-.13, 1.0, .235), (.13, 1.0, .235), (.13, 1.0, .14)], [(-.14, 1.05, .135), (-.14, 1.05, .24), (.14, 1.05, .24), (.14, 1.05, .135)], [(-.14, 1.095, .17), (-.14, 1.095, .24), (.14, 1.095, .24), (.14, 1.095, .17)])], iron), bx(.13, .022, .006, V, 1.072, .243, STEEL, .001)]
    p += [bx(.042, .042, .20, V, .985, .22, STEEL, .004)] + [lathe([(.012, 0), (.012, .01), (0, .012)], STEEL, at=(V + s * .066, BENCH + .01, .20), sides=6) for s in (-1, 1)]
    # Hot plate and percolator
    H = -.52
    p += [bx(.25, .045, .25, H, BENCH + .008, .02, IVORY, .012), *[lathe([(.01, 0), (.01, .01), (0, .01)], RUBBER, at=(H + a * .1, BENCH, .02 + c * .1), sides=8) for a in (-1, 1) for c in (-1, 1)]]
    p += [lathe([(.098, 0), (.098, .008), (.088, .012), (.088, .008), (0, .008)], STEEL, at=(H, BENCH + .052, .02), sides=22)] + [ring(r, .0038, "#ff6a2a r0.5 g1.4", (H, BENCH + .061, .02), sides=20, round_=5) for r in (.03, .05, .07)]
    p += [lathe([(.017, 0), (.017, .004), (.012, .006), (.011, .018), (0, .02)], BAKELITE, at=(H + .07, BENCH + .03, .145), turn=(90, 0, 0), sides=12), lathe([(.006, 0), (.005, .003), (0, .004)], "#ff5a2a r0.5 g1.5", at=(H - .05, BENCH + .03, .145), turn=(90, 0, 0), sides=8)]
    p += [tube([(H, BENCH + .02, -.10), (H - .02, BENCH + .01, -.2), (H + .1, BENCH + .006, -.3)], .005, RUBBER, smooth=2, sides=5)]
    q = [lathe([(0, 0), (.068, 0), (.073, .006), (.072, .02), (.058, .165), (.060, .17), (.060, .176), (.055, .18), (.053, .196), (.044, .212), (.022, .222), (.018, .226), (0, .226)], ALUMINUM, sides=24, crease=40)]
    q += [limb([(.058, .05, 0), (.085, .075, 0), (.098, .12, 0), (.115, .17, 0), (.128, .185, 0)], [.014, .013, .010, .009, .008], ALUMINUM, 10), tube([(-.056, .158, 0), (-.10, .165, 0), (-.115, .13, 0), (-.105, .06, 0), (-.085, .045, 0)], .0085, BAKELITE, smooth=3, sides=8), bx(.03, .012, .014, -.062, .152, 0, ALUMINUM, .002), ring(.0735, .002, STEEL, (0, .02, 0), sides=22, round_=4)]
    p += place(q, (H, BENCH + .066, .02), (0, 0, 0))
    # A pencil, a rag, a note
    p += [bx(.13, .0008, .17, -.18, BENCH + .0005, .16, PAPER, 0, (0, 14, 0)), limb([(-.27, BENCH + .004, .05), (-.12, BENCH + .004, .10), (-.105, BENCH + .004, .105)], [.0038, .0038, .0006], YELLOW, 6)]
    return shade(p, .07, .5, 16)


def percolator_glass():
    return [lathe([(.017, 0), (.018, .01), (.013, .026), (0, .031)], "#d8d2c0 r0.1 a0.45", sides=14)]


def drill_spindle():
    """Turns about y in hangar_workbench.gd."""
    return shade([lathe([(0, .06), (.021, .06), (.021, -.05), (.027, -.055), (.03, -.075), (.028, -.10), (.017, -.13), (.008, -.137), (0, -.137)], STEEL, sides=16), limb([(0, -.13, 0), (0, -.215, 0), (0, -.225, 0)], [.0045, .0045, .0005], IRON, 6), *[lathe([(.0055, -.145 - i * .011), (.0055, -.15 - i * .011)], STEEL, sides=6) for i in range(6)]], .04, .4, 14)


def drill_levers():
    p = [lathe([(0, -.03), (.03, -.03), (.034, -.02), (.034, .015), (.022, .025), (0, .026)], STEEL, turn=(0, 0, -90), sides=16)]
    for i in range(3):
        a = math.tau * i / 3
        p += [tube([(.008, 0, 0), (.022, math.cos(a) * .165, math.sin(a) * .165)], .0055, STEEL, sides=6), lathe([(0, -.018), (.012, -.013), (.017, 0), (.012, .013), (0, .018)], BAKELITE, at=(.022, math.cos(a) * .17, math.sin(a) * .17), sides=10)]
    return shade(p, .04, .4, 14)


def vise_jaw():
    """The sliding jaw. Its screw is along z at y -0.02."""
    iron = ENAMEL + "#4f5a4e"
    p = [loft([[(-.065, -.05, -.022), (-.065, -.05, .02), (.065, -.05, .02), (.065, -.05, -.022)], [(-.07, 0, -.022), (-.07, 0, .028), (.07, 0, .028), (.07, 0, -.022)], [(-.07, .035, -.022), (-.07, .035, .01), (.07, .035, .01), (.07, .035, -.022)]], iron), bx(.13, .022, .006, 0, .012, -.025, STEEL, .001)]
    p += [lathe([(0, 0), (.026, 0), (.026, .01), (.013, .014), (.013, .10), (.02, .104), (.02, .13), (0, .134)], STEEL, at=(0, -.02, .02), turn=(90, 0, 0), sides=12), bx(.04, .04, .07, 0, -.045, 0, STEEL, .004)]
    return shade(p, .04, .4, 14)


def vise_bar():
    return shade([tube([(-.095, 0, 0), (.095, 0, 0)], .0055, STEEL, sides=8)] + [lathe([(0, -.012), (.009, -.007), (.011, 0), (.009, .007), (0, .012)], STEEL, at=(x, 0, 0), turn=(0, 0, 90), sides=10) for x in (-.1, .1)], .03, .3, 12)


def gas_bottle(paint, x, z, h=1.22):
    p = [lathe([(0, .012), (.085, .012), (.095, 0), (.103, .004), (.108, .02), (.108, h * .80), (.10, h * .87), (.075, h * .94), (.046, h * .97), (.042, h * .975), (.042, h), (0, h)], paint, sides=22, crease=40)]
    p += [lathe([(.02, 0), (.02, .05), (.014, .06), (0, .06)], BRASS, at=(0, h, 0), sides=10), lathe([(0, 0), (.03, .002), (.032, .010), (.028, .018), (0, .02)], BRASS, at=(0, h + .058, 0), sides=10)]
    p += [lathe([(0, 0), (.011, 0), (.011, .05), (.028, .055), (.034, .065), (.034, .095), (.026, .105), (0, .108)], BRASS, at=(0, h + .03, 0), turn=(90, 0, 0), sides=14)]
    for s in (-1, 1):  # Two gauges on the regulator
        g = (s * .042, h + .072, .075)
        p += [lathe([(0, -.012), (.029, -.012), (.03, .006), (.027, .010), (.026, .004), (0, .004)], BRASS, at=g, turn=(90, 0, 0), sides=16), lathe([(.026, 0), (0, .0002)], PAPER, at=(g[0], g[1], g[2] + .0045), turn=(90, 0, 0), sides=14), flat(.002, .018, .0008, g[0], g[1] - .002, g[2] + .0052, INK, (0, 0, s * 35))]
    return place(p, (x, 0, z))


def scrap_bench():
    """The sheet, its tools, the counter's digits and the foil are made in hangar_scrap.gd."""
    p = [bx(2.1, .02, .78, 0, BENCH - .02, 0, STEEL, .004), bx(2.1, .07, .02, 0, BENCH - .085, .378, STEEL, .004), bx(2.1, .07, .02, 0, BENCH - .085, -.378, STEEL, .004)] + [bx(.02, .07, .74, x, BENCH - .085, 0, STEEL, .004) for x in (-1.04, 1.04)]
    for x in (-.99, .99):
        for z in (-.33, .33):  # Angle legs with feet
            sx, sz = math.copysign(1, x), math.copysign(1, z)
            p += [bx(.06, .82, .007, x, .015, z + sz * .03, STONE, .002), bx(.007, .82, .06, x + sx * .03, .015, z, STONE, .002), bx(.09, .012, .09, x, .003, z, STONE, .003), lathe([(.012, 0), (.012, .03), (0, .03)], STEEL, at=(x, 0, z), sides=8)]
        p.append(bx(.03, .04, .60, x, .25, 0, STONE, .003))
    p += [bx(1.96, .02, .66, 0, .28, 0, STONE, .004), bx(1.96, .035, .012, 0, .258, .33, STONE, .003), bx(1.94, .03, .03, 0, .5, -.33, STONE, .003)]
    p += [tube([(-.96, .82, -.33), (.96, .32, -.33)], .006, STEEL, sides=6)]
    # Back panel in three pressed sheets
    for i in range(3):
        x = (i - 1) * .70
        p += [bx(.694, .75, .016, x, BENCH + .04, -.378, STONE, .004), bx(.60, .60, .006, x, BENCH + .115, -.37, ENAMEL + "#9c9a91", .003)] + [lathe([(.007, 0), (.006, .004), (0, .005)], STEEL, at=(x + a * .325, BENCH + .06 + b * .355, -.370), turn=(90, 0, 0), sides=8) for a in (-1, 1) for b in (0, 1, 2)]
    p += [bx(2.12, .025, .07, 0, 1.705, -.36, STEEL, .005)]
    # The clamp at the sheet's left end
    iron = OLIVE
    p += [bx(.09, .016, .30, -.325, BENCH, .02, iron, .004), bx(.05, .112, .26, -.335, BENCH + .014, .02, iron, .01), bx(.075, .024, .30, -.312, 1.055, .02, iron, .006), bx(.06, .006, .28, -.312, 1.048, .02, STEEL, .001)]
    for z in (-.10, .14): p += [lathe([(.011, 0), (.011, .06), (.017, .063), (.017, .078), (0, .08)], STEEL, at=(-.32, 1.075, z), sides=10), tube([(-.36, 1.146, z - .02), (-.28, 1.146, z + .02)], .0045, STEEL, sides=6)]
    # Bins of offcuts
    import random
    dice = random.Random(8)
    for x in (-.8, .78):
        p += folded_bin(.30, .13, .25, x, BENCH + .002, -.155)
        for k in range(9):
            w, d = dice.uniform(.05, .13), dice.uniform(.05, .12)
            piece = sheet((w, d), METAL + "#c3c6d0", parts=(3, 3))
            curl = dice.uniform(-6, 6)
            bend(piece, lambda q: Vector((q.x, q.y + curl * q.x * q.x, q.z)))
            p.append(sharpen(modify(piece, "SOLIDIFY", thickness=.0012), 40))
            piece.matrix_world = Matrix.Translation(game(x + dice.uniform(-.07, .07), BENCH + .03 + k * .013, -.155 + dice.uniform(-.05, .05))) @ turned(dice.uniform(-28, 28), dice.uniform(0, 180), dice.uniform(-28, 28))
    # Gas bottles, chained to a stand
    p += gas_bottle(ENAMEL + "#7a2b22", 1.25, -.2) + gas_bottle(GREEN, 1.49, -.2)
    p += [bx(.54, .02, .30, 1.37, 0, -.2, STONE, .004), bx(.54, .06, .02, 1.37, .55, -.33, STEEL, .004), bx(.54, .04, .012, 1.37, .66, -.085, STEEL, .003)] + [bx(.02, .04, .25, x, .66, -.205, STEEL, .003) for x in (1.11, 1.63)] + [bx(.03, .68, .02, x, .02, -.33, STEEL, .003) for x in (1.11, 1.63)]
    for s, tone in ((-1, "#8c2f26"), (1, "#3c5a44")):  # Hoses, looped over the bench's end
        x0 = 1.37 + s * .12
        p.append(tube([(x0, 1.23, -.08), (x0, 1.10, -.02), (1.18 + s * .015, .80, .02), (1.10 + s * .012, .60, .10), (1.09 + s * .012, .75, .20), (1.075, .955, .22 + s * .012), (.98, .936, .24 + s * .012), (.80, .932, .26 + s * .014)], .0075, tone + DULL, smooth=4, sides=6))
    # The torch lying at their end is hangar_scrap.gd's while it is in use; these are its spare tips.
    p += [bx(.16, .025, .06, .93, BENCH, -.24, BAKELITE, .004)] + [limb([(.87 + i * .03, BENCH + .024, -.24), (.87 + i * .03, BENCH + .05, -.24), (.87 + i * .03, BENCH + .075, -.24)], [.006, .005, .002], BRASS, 6) for i in range(5)]
    # Magnifier lamp on an arm
    p += [lathe([(0, 0), (.075, 0), (.08, .006), (.076, .018), (.03, .028), (.016, .034), (0, .034)], BLACK, at=(-.62, BENCH, -.27), sides=20)]
    p += [tube([(-.62, .95, -.27), (-.62, 1.10, -.27)], .009, STEEL, sides=8), tube([(-.608, 1.10, -.27), (-.548, 1.45, -.30)], .006, STEEL, sides=6), tube([(-.632, 1.10, -.27), (-.572, 1.45, -.30)], .006, STEEL, sides=6), tube([(-.56, 1.45, -.30), (-.36, 1.64, -.17)], .008, STEEL, sides=8)]
    p += [lathe([(0, -.012), (.018, -.012), (.018, .012), (0, .012)], BAKELITE, at=q, turn=(90, 0, 0), sides=10) for q in ((-.62, 1.10, -.27), (-.56, 1.45, -.30), (-.36, 1.64, -.17))]
    p += [lathe([(.092, .004), (.098, 0), (.102, .005), (.09, .035), (.055, .07), (.024, .082), (.02, .11), (0, .112)], SAND, at=(-.33, 1.545, -.145), sides=22), lathe([(.088, .008), (0, .012)], "#fff0d0 r0.5 g1.6", at=(-.33, 1.545, -.145), sides=20), tube([(-.36, 1.64, -.17), (-.335, 1.655, -.15)], .008, STEEL, sides=6)]
    p += [tube([(-.55, .93, -.30), (-.45, .926, -.33), (-.40, 1.0, -.366)], .005, RUBBER, smooth=2, sides=5)]
    # The case of the counter
    p += [bx(.50, .20, .05, 0, 1.40, -.355, SAND, .012), *[lathe([(.006, 0), (.005, .002), (0, .003)], STEEL, at=(x, y, -.305), turn=(90, 0, 0), sides=8) for x in (-.232, .232) for y in (1.418, 1.582)]]
    for row in range(2):
        y = 1.54 - row * .08
        p += [cut_out(rounded(.20, .064, .008, .1195, y, 2), .01, BLACK, at=(0, 0, -.304), r=.002, holes=[rounded(.176, .052, .004, .1195, y, 1)]), flat(.18, .054, .001, .1195, y - .027, -.3055, BLACK), letters(("CUTS MADE", "CUTS FOUND")[row], .017, INK, (-.115, y, -.305), deep=.0006, font="sign")]
    return shade(p, .08, .5, 16)


def chest_body():
    """The crew's tool chest. Its six drawers are `drawer`, moved by hangar_chest.gd."""
    p = [bx(.022, .92, .50, x, .155, -.02, STONE, .006) for x in (-.429, .429)] + [bx(.86, .92, .012, 0, .155, -.262, STONE, .003), bx(.86, .03, .50, 0, .145, -.02, STONE, .004)]
    p += [bx(.84, .008, .02, 0, 1.0 - i * .137 - .0745, .2, STONE, .001) for i in range(5)] + [bx(.84, .055, .02, 0, .172, .222, STONE, .003)]
    p += [bx(.90, .035, .53, 0, 1.074, -.015, STONE, .008), bx(.86, .004, .49, 0, 1.108, -.015, RUBBER, .001)] + [bx(.90, .014, .012, 0, 1.106, z, STONE, .003) for z in (-.274, .244)] + [bx(.012, .014, .52, x, 1.106, -.015, STONE, .003) for x in (-.444, .444)]
    p += [t for x in (-.36, .36) for z in (-.2, .17) for t in caster(x, z, .054, STEEL, 40 if x > 0 else -15)]
    p += [tube([(.444, .80, -.17), (.495, .80, -.17), (.495, .80, .13), (.444, .80, .13)], .010, ALUMINUM, smooth=2, sides=8)] + [lathe([(.02, 0), (.018, .006), (0, .006)], STEEL, at=(.44, .80, z), turn=(0, 0, -90), sides=10) for z in (-.17, .13)]
    # What was left on top: an oil can, tape, a rag-wrapped micrometer case
    p += [lathe([(0, 0), (.05, 0), (.052, .006), (.052, .05), (.02, .085), (.012, .09), (0, .09)], RED, at=(-.28, 1.112, -.1), sides=16), limb([(-.28, 1.20, -.1), (-.24, 1.27, -.1), (-.18, 1.32, -.1)], [.006, .004, .0018], STEEL, 6)]
    p += [lathe([(.026, 0), (.047, 0), (.047, .022), (.026, .022), (.026, 0)], YELLOW, at=(.27, 1.112, -.05), sides=18), bx(.17, .035, .09, -.02, 1.112, -.12, OAK + "#8a5a35", .005, (0, 12, 0))]
    return shade(p, .08, .5, 16)


def drawer():
    """One drawer, its front's middle at the origin and 0.245 forward."""
    p = [bx(.812, .123, .018, 0, -.0615, .243, SAND, .005), bx(.76, .005, .44, 0, -.052, .01, STONE, .001), bx(.76, .075, .004, 0, -.052, -.208, STONE, .001)] + [bx(.004, .075, .44, x, -.052, .01, STONE, .001) for x in (-.38, .38)]
    p += [cut_out([(-.006, 0), (.018, .006), (.018, -.006), (.012, -.008), (.010, 0), (-.006, -.006)], .70, ALUMINUM, at=(.0, .042, .254), turn=(0, -90, 0), r=.0008)]
    p += [bx(.125, .040, .0025, -.31, -.048, .2515, ALUMINUM, .001)] + [bx(.02, .012, .43, x, .0, .01, STEEL, .001) for x in (-.392, .392)]
    return shade(p, .04, .4, 14)


def locker_body():
    """A steel locker 0.44 wide. Its door is `locker_door`."""
    p = [bx(.44, 1.8, .008, 0, .1, -.226, STONE, .002)] + [bx(.012, 1.8, .46, x, .1, 0, STONE, .003) for x in (-.214, .214)] + [bx(.44, .014, .46, 0, y, 0, STONE, .003) for y in (.1, 1.55, 1.886)] + [bx(.42, .10, .43, 0, 0, -.01, BLACK, .003)]
    p += [bx(.018, 1.78, .02, x, .11, .218, STONE, .003) for x in (-.202, .202)] + [bx(.40, .03, .02, 0, y, .218, STONE, .003) for y in (.112, 1.862)]
    p += [tube([(-.205, 1.47, -.04), (.205, 1.47, -.04)], .010, STEEL, sides=8)] + [tube([(x, 1.55, -.10), (x, 1.50, -.10), (x, 1.485, -.075), (x, 1.505, -.055)], .003, STEEL, smooth=1, sides=5) for x in (-.12, .12)]
    return shade(p, .12, .5, 16)


def locker_door():
    """Its left edge is on the hinge. It faces +Z, 0.40 wide and 1.74 tall, by its middle."""
    f = Face((.2, 0, .010), (0, 0, 0))
    p = [bx(.40, 1.74, .018, .2, -.87, 0, STONE, .004)]
    p += louvers(f, .22, 5, .03, 0, .76, STONE) + louvers(f, .22, 5, .03, 0, -.62, STONE)
    p += [f.box(.052, .17, .006, .145, 0, 0, STEEL, .002), f.box(.034, .13, .003, .145, -.005, .006, BLACK, .001), f.box(.018, .07, .022, .145, .03, .006, STEEL, .005), f.round([(.009, 0), (.009, .004), (0, .005)], BRASS, .145, -.06, .007, 10)]
    p += [f.box(.085, .034, .003, 0, .52, 0, ALUMINUM, .001), f.box(.072, .022, .001, 0, .52, .003, PAPER, 0)]
    p += [lathe([(0, -.04), (.007, -.04), (.007, .04), (0, .04)], STEEL, at=(-.001, y, .009), sides=8) for y in (-.7, 0, .7)]
    return shade(p, .04, .5, 14)


def scale():
    """The floor scale. The needle and the dial's print are made in hangar_scale.gd."""
    p = [bx(1.5, .036, 1.5, 0, .004, 0, IRON, .004), bx(1.42, .006, 1.42, 0, .038, 0, STEEL, .001)]
    dots = []
    for i in range(17):  # Raised lozenges, as on a ship's plate
        for j in range(17):
            dots.append(((i - 8) * .083, .0445, (j - 8) * .083))
    for turn, some in ((45, [d for k, d in enumerate(dots) if k % 2]), (-45, [d for k, d in enumerate(dots) if not k % 2])):
        p.append(quads(some, .036, .010, METAL + "#aeb3b4", (-90, turn, 0)))
    for s in (-1, 1): p.append(cut_out([(0, 0), (.09, 0), (0, .038)], 1.5, ENAMEL + "#d9a91a", at=(0, .001, s * .752), turn=(0, 90 * -s, 0), r=.001))
    p.append(cut_out([(0, 0), (.09, 0), (0, .038)], 1.5, ENAMEL + "#d9a91a", at=(.752, .001, 0), r=.001))
    # The column
    p += [bx(.26, .07, .52, -.90, .0, 0, STONE, .012), loft([[(-1.0 + a * w / 2, y, b * d / 2) for a, b in ((-1, -.7), (-.7, -1), (.7, -1), (1, -.7), (1, .7), (.7, 1), (-.7, 1), (-1, .7))] for y, w, d in ((.065, .20, .30), (.10, .18, .27), (.16, .13, .19), (1.10, .11, .15), (1.16, .13, .17))], SAND)]
    p += [bx(.10, .06, .012, -.94, .60, 0, ALUMINUM, .002, (0, 90, 0))]
    f = Face((-.98, 1.36, 0), (0, 90, 0))
    p += [f.round([(0, -.13), (.14, -.13), (.20, -.115), (.222, -.09), (.226, -.02), (.226, .004), (.216, .018), (.186, .022), (.166, .012), (.163, .0025), (.24, -.003), (0, -.003)], SAND, 0, 0, 0, 36)]
    p += [f.round([(.0, 0), (.02, 0), (.02, .012), (0, .014)], ALUMINUM, 0, -.19, .02, 10)]
    p += [tube([(-1.04, .5, -.08), (-1.06, .2, -.12), (-1.0, .03, -.24)], .009, STEEL, smooth=2, sides=6)]
    p += [lathe([(.055, 0), (.05, .02), (0, .024)], ALUMINUM, at=(-1.03, 1.58, 0), sides=14), tube([(-1.03, 1.60, -.02), (-1.03, 1.63, -.02), (-1.03, 1.63, .02), (-1.03, 1.60, .02)], .005, STEEL, sides=6)]
    return shade(p, .08, .45, 16)


def trolley():
    """A steel shop cart. Its upper shelf is at 0.86, where the loose things lie."""
    p = []
    for y in (.35, .82):
        p += [bx(.93, .006, .53, 0, y + .034, 0, STONE, .002)] + [bx(.95, .05, .008, 0, y, s * .27, STONE, .003) for s in (-1, 1)] + [bx(.008, .05, .53, s * .471, y, 0, STONE, .003) for s in (-1, 1)]
        p += [bx(.10, .012, .52, x, y + .02, 0, STONE, .002) for x in (-.25, .25)]
    for x in (-.455, .455):
        for z in (-.255, .255):
            p += [tube([(x, .13, z), (x, .868, z)], .014, STEEL, sides=10), lathe([(.0165, 0), (.0165, .012), (.01, .018), (0, .018)], BLACK, at=(x, .864, z), sides=10)]
            p += caster(x, z, .052, STEEL, 20 if x > 0 else -35)
    p += [tube([(-.455, .74, -.255), (-.53, .84, -.255), (-.58, .95, -.23), (-.58, .95, .23), (-.53, .84, .255), (-.455, .74, .255)], .0115, STEEL, smooth=2, sides=8), tube([(-.58, .95, -.16), (-.58, .95, .16)], .015, RUBBER, sides=10)]
    # On the lower shelf: a meter in its case, a coil of lead and a tray
    p += [bx(.27, .17, .19, -.22, .39, .02, BLACK, .01), tube([(-.29, .56, .02), (-.285, .585, .02), (-.155, .585, .02), (-.15, .56, .02)], .006, LEATHER + "#3a2418", smooth=2, sides=6)]
    f = Face((-.22, .475, .1155), (0, 0, 0))
    p += [f.box(.235, .135, .003, 0, 0, 0, ALUMINUM, .001), f.box(.10, .072, .006, -.045, .022, .003, BAKELITE, .003), f.box(.086, .056, .001, -.045, .024, .009, PAPER, 0), f.box(.0015, .038, .001, -.04, .02, .010, INK, 0)] + [f.round([(.013, 0), (.013, .004), (.009, .006), (.008, .016), (0, .017)], BAKELITE, .055, y, .003, 12) for y in (.03, -.03)] + [f.round([(.006, 0), (.006, .012), (0, .014)], (RED, BAKELITE)[i], -.07 + i * .05, -.045, .003, 8) for i in range(2)]
    p += [ring(.10 - i * .005, .007, RUBBER, (.10, .398 + i * .013, .05), (4 * i, 30 * i, 0), 18, 5) for i in range(4)]
    p += [bx(.26, .004, .20, .30, .861, .08, IRON, .001, (0, 12, 0))]
    return shade(p, .08, .5, 16)


def angle_post(h, x, z, sx, sz, finish=STEEL):
    """A slotted angle, with its corner outward."""
    p = [bx(.036, h, .003, x, 0, z + sz * .016, finish, .001), bx(.003, h, .036, x + sx * .016, 0, z, finish, .001)]
    n = int(h / .075)
    p.append(quads([(x - sx * .004, .05 + i * .075, z + sz * .0182) for i in range(n)], .009, .032, INK, (0, 0 if sz > 0 else 180, 0)))
    p.append(quads([(x + sx * .0182, .05 + i * .075, z - sz * .004) for i in range(n)], .009, .032, INK, (0, 90 * sx, 0)))
    return p


def shelving(w=1.6, h=1.95, d=.5, levels=(.15, .75, 1.35)):
    p = [t for sx in (-1, 1) for sz in (-1, 1) for t in angle_post(h, sx * (w / 2 - .018), sz * (d / 2 - .018), sx, sz)]
    for y in levels:
        p += [bx(w - .008, .004, d - .01, 0, y + .026, 0, STONE, .001)] + [bx(w - .012, .032, .003, 0, y, s * (d / 2 - .006), STONE, .001) for s in (-1, 1)] + [bx(w - .012, .003, .012, 0, y, s * (d / 2 - .012), STONE, .001) for s in (-1, 1)] + [bx(.003, .032, d - .02, s * (w / 2 - .007), y, 0, STONE, .001) for s in (-1, 1)]
        p += [lathe([(.008, 0), (.007, .004), (0, .005)], STEEL, at=(sx * (w / 2 - .026), y + .016, d / 2), turn=(90, 0, 0), sides=6) for sx in (-1, 1)]
    p += [tube([(-w / 2 + .03, .2, -d / 2 + .004), (w / 2 - .03, h - .1, -d / 2 + .004)], .004, STEEL, sides=5), tube([(w / 2 - .03, .2, -d / 2 + .004), (-w / 2 + .03, h - .1, -d / 2 + .004)], .004, STEEL, sides=5)]
    return shade(p, .1, .45, 14)


def hand_wrench():
    """A wrench lying along x, 0.24 long, as it is carried."""
    return shade(place(wrench(.24, 0, .12, 0)[0], (0, .004, 0), (-90, 90, 0)), .03, .3, 12)


THINGS = ({"workbench": workbench, "percolator_glass": percolator_glass, "scrap_bench": scrap_bench, "chest_body": chest_body, "locker_body": locker_body, "scale": scale, "trolley": trolley, "shelving": shelving},
          {"drill_spindle": drill_spindle, "drill_levers": drill_levers, "vise_jaw": vise_jaw, "vise_bar": vise_bar, "drawer": drawer, "hand_wrench": hand_wrench, "locker_door": locker_door})
