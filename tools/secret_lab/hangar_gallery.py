"""The control gallery over the hangar's floor: its steel, desks, cabinets, tables and instruments,
and the plotting table that stands under it."""
from hangar_shapes import *
from hangar_benches import shelving

DESKS = (-2.07, -.69, .69, 2.07)


def console():
    """Four desks. Their prints, needles, lamps and knobs are made in hangar_console.gd on the same two planes."""
    p = []
    shape = [(.27, 0), (.27, .085), (.325, .10), (.325, .745), (.338, .758), (.338, .7745), (.0238, .9015), (.0325, .8935), (-.012, 1.0985), (-.05, 1.115), (-.30, 1.115), (-.31, 1.105), (-.31, 0)]
    for i, x in enumerate(DESKS):
        p.append(cut_out([(-a, b) for a, b in shape], 1.34, SAND, at=(x, 0, 0), turn=(0, 90, 0)))
        slope, fascia, front = Face((x, .84, .1815), (-68, 0, 0)), Face((x, .9975, .0115), (-12.4, 0, 0)), Face((x, .42, .325), (0, 0, 0))
        # Trim round both planes, and the padded edge where wrists rest
        p += [slope.box(1.30, .008, .007, 0, y, -.003, ALUMINUM, .002) for y in (-.164, .164)] + [slope.box(.008, .33, .007, s * .646, 0, -.003, ALUMINUM, .002) for s in (-1, 1)]
        p += [fascia.box(1.30, .006, .006, 0, y, -.002, ALUMINUM, .002) for y in (-.103, .102)] + [fascia.box(.006, .205, .006, s * .646, 0, -.002, ALUMINUM, .002) for s in (-1, 1)]
        p.append(tube([(x - .66, .762, .342), (x + .66, .762, .342)], .017, RUBBER, sides=10))
        # Two doors below, with handles and louvers
        for s in (-1, 1):
            p += [front.box(.625, .575, .012, s * .325, -.015, .0, IVORY, .004), front.box(.012, .11, .016, s * .055, .06, .012, STEEL, .004), front.box(.03, .14, .003, s * .055, .06, .012, BLACK, .001)]
            p += louvers(Face((x + s * .325, .42, .337), (0, 0, 0)), .34, 6, .028, .04 * s, -.10, IVORY)
            p += [front.screw(s * .325 + a * .295, -.015 + b * .27) if (a, b) != (-s, 0) else front.screw(s * .325 + a * .295, .27) for a, b in ((-1, -1), (-1, 1), (1, -1), (1, 1))]
        p += [bx(1.32, .02, .30, x, 1.1135, -.17, STONE, .004)]
        p += [bx(.18, .10, .02, x + .3, .2, -.318, STEEL, .004)]
        rings = {0: ((-.46, .08), (0, .085), (.46, .08)), 1: ((.02, .085), (.4, .08)), 2: ((-.44, .08),), 3: ((0, .09),)}[i]
        p += [fascia.bezel(r, a, 0, BLACK, .10, .010) for a, r in rings]
    # The tuning desk's scope sits in a hood
    f = Face((DESKS[2], .9975, .0115), (-12.4, 0, 0))
    p += [cut_out(rounded(.336, .198, .03, steps=3), .024, BLACK, at=f.put(0, 0, .012), turn=(-12.4, 0, 0), r=.003, holes=[rounded(.29, .158, .022, steps=3)])]
    for x in (-2.76, -1.38, 0, 1.38, 2.76):
        cheek = [(-.345, .02), (-.345, .782), (-.332, .798), (-.040, .916), (.004, 1.112), (.016, 1.126), (.045, 1.132), (.305, 1.132), (.318, 1.12), (.318, .02)]
        p.append(cut_out(cheek, .036, STONE, at=(x, 0, 0), turn=(0, 90, 0), r=.004))
        p.append(bx(.036, .02, .60, x, 0, 0, BLACK, .003))
    # A reading lamp at one end, and a clip of papers
    p += [bx(.15, .02, .10, -2.45, 1.1335, -.18, BLACK, .006), tube([(-2.45, 1.15, -.18), (-2.45, 1.38, -.18), (-2.42, 1.44, -.14), (-2.36, 1.45, -.06)], .008, BRASS, smooth=3, sides=8), cut_out([(.045 * math.cos(a), .045 * math.sin(a)) for a in (math.pi * i / 8 for i in range(9))], .26, GREEN, at=(-2.35, 1.435, -.04), turn=(0, 0, 0), r=.004)]
    return shade(p, .08, .5, 16)


def cabinet(x, w, h, d, hollow=False):
    """A tall cabinet's shell, its front frame standing round what is let into it."""
    p = [bx(w - .012, .07, d - .04, x, 0, 0, BLACK, .004)]
    if hollow:
        p += [bx(w, h, .012, x, .07, -d / 2 + .006, IVORY, .003), bx(w, .02, d, x, h + .05, 0, IVORY, .006), bx(w, .02, d, x, .07, 0, IVORY, .004)] + [bx(.016, h, d, x + s * (w / 2 - .008), .07, 0, IVORY, .004) for s in (-1, 1)]
    else:
        p.append(bx(w, h, d, x, .07, 0, IVORY, .010))
    p += [t for sx in (-1, 1) for t in (ring(.02, .005, STEEL, (x + sx * (w / 2 - .07), h + .092, 0), (90, 90, 0), 12, 6), lathe([(.02, 0), (.018, .008), (0, .01)], STEEL, at=(x + sx * (w / 2 - .07), h + .069, 0), sides=10))]
    return p


def racks():
    """Three cabinets. The middle one is the rectifier: its door is `rack_door`, its tubes are `rectifier_tubes`."""
    d, h = .56, 1.98
    front = d / 2
    p = cabinet(-.7, .69, h, d) + cabinet(.7, .69, h, d) + cabinet(0, .69, h, d, True)
    for x in (-.7, .7):
        f = Face((x, 0, front), (0, 0, 0))
        plates = [(1.62, .24), (1.36, .24)] if x > 0 else [(1.62, .24), (1.36, .24)]
        for y, high in plates:
            p += [f.box(.60, high, .006, 0, y, 0, ALUMINUM if x < 0 and y < 1.5 else STONE, .002)] + [f.round([(.008, .006), (.007, .010), (0, .011)], STEEL, a * .28, y + b * (high / 2 - .025), 0, 8) for a in (-1, 1) for b in (-1, 1)]
            p += [tube([(x + a * .245 * 1.12, y - .05, front + .006), (x + a * .245 * 1.12, y - .045, front + .04), (x + a * .245 * 1.12, y + .045, front + .04), (x + a * .245 * 1.12, y + .05, front + .006)], .005, STEEL, smooth=1, sides=6) for a in (-1, 1)]
        if x < 0:  # Under the meters: rheostats and fuses
            for a in (-.15, .0, .15):
                p += [f.round([(.036, .006), (.036, .010), (.024, .013), (.022, .036), (0, .038)], BAKELITE, a, 1.39, 0, 16), f.box(.003, .02, .002, a, 1.408, .037, PAPER, 0), f.box(.05, .012, .001, a, 1.335, .006, PAPER, 0)]
            p += [f.round([(.013, .006), (.013, .018), (.009, .022), (0, .022)], BAKELITE, -.15 + k * .06, 1.285, 0, 10) for k in range(6)]
        p += [f.bezel(.068, x_, 1.62, BLACK, .08, .009) for x_ in ((-.16, 0, .16) if x < 0 else ())]
        # A door below with louvers, over a kick plate
        p += [f.box(.60, .98, .010, 0, .70, 0, IVORY, .004), *louvers(Face((x, 0, front + .010), (0, 0, 0)), .40, 9, .034, 0, 1.07, IVORY), *louvers(Face((x, 0, front + .010), (0, 0, 0)), .40, 9, .034, 0, .56, IVORY)]
        p += [f.box(.034, .15, .006, .255, .72, .010, STEEL, .002), f.box(.016, .10, .020, .255, .72, .016, STEEL, .005)] + [lathe([(0, -.035), (.007, -.035), (.007, .035), (0, .035)], STEEL, at=(x - .305, y, front + .006), sides=8) for y in (.32, 1.08)]
        p += [f.box(.60, .14, .005, 0, 1.895, 0, STONE, .002)] + [f.box(.46, .010, .002, 0, 1.86 + k * .024, .005, BLACK, 0) for k in range(4)]
    f = Face((0, 0, front), (0, 0, 0))
    p += [f.box(.60, .11, .005, 0, 1.955, 0, STONE, .002)] + [bx(.655, .012, .50, 0, y, -.01, STEEL, .003) for y in (.60, 1.10)]
    p += [lathe([(.05, 0), (.05, .012), (.036, .02), (.036, .032), (0, .032)], BAKELITE, at=(-.18 + k % 3 * .18, .612 + k // 3 * .5, .06), sides=14) for k in range(6)]
    # A transformer below and chokes above, with their leads
    p += [bx(.34, .30, .26, 0, .12, -.05, BLACK, .012), *[bx(.36, .035, .28, 0, y, -.05, STEEL, .004) for y in (.14, .37)], *[lathe([(.03, 0), *[(r, .012 + i * .012) for i in range(6) for r in ((.032,) if i % 2 else (.022,))], (.012, .09), (0, .09)], ENAMEL + "#e9e2cf", at=(a, .42, -.05), sides=12, crease=60) for a in (-.1, 0, .1)]]
    p += [bx(.18, .16, .14, a, 1.62, -.12, BLACK, .01) for a in (-.16, .16)] + [bx(.655, .012, .30, 0, 1.60, -.11, STEEL, .003)]
    p += [tube([(-.1 + k * .1, .50, -.05), (-.17 + k * .17, .56, .12), (-.18 + k * .18, .615, .06)], .005, RED, smooth=2, sides=5) for k in range(3)] + [tube([(-.18 + k * .18, .88, .06), (-.2 + k * .2, .98, .16), (-.18 + k * .18, 1.11, .06)], .005, RED, smooth=2, sides=5) for k in range(3)]
    # Cables up to the tray over the gallery
    for x in (-.8, -.6, -.1, .1, .6, .8):
        p += [lathe([(.05, 0), (.05, .012), (.036, .02), (.034, .045), (0, .045)], STEEL, at=(x, 2.068, -.12), sides=12), tube([(x, 2.08, -.12), (x, 2.5, -.12), (x, 2.80, -.15), (x, 2.93, -.15)], .026, RUBBER, smooth=2, sides=8)]
    p += [bx(1.8, .03, .035, 0, y, -.18, STEEL, .003) for y in (2.45,)]
    return shade(p, .1, .5, 16)


def rack_door():
    """Hinged on its left edge, 1.7 tall. Its middle is 0.31 from the hinge."""
    f = Face((.31, 0, .010), (0, 0, 0))
    p = [bx(.62, 1.70, .020, .31, -.85, 0, IVORY, .005)] + louvers(f, .42, 9, .036, 0, .72, IVORY) + louvers(f, .42, 9, .036, 0, -.44, IVORY)
    p += [f.box(.037, .17, .006, .255, .0, 0, STEEL, .002), f.box(.017, .11, .022, .255, .0, .006, STEEL, .005)]
    p += [f.box(.40, .145, .0022, 0, .165, 0, YELLOW, .001), f.text("6000 VOLTS", .036, 0, .19, MAGENTA, .0032), f.text("OPEN BREAKER FIRST", .02, 0, .127, MAGENTA, .0032)] + [f.round([(.006, .002), (.005, .005), (0, .006)], STEEL, a * .187, .165 + b * .058, 0, 6) for a in (-1, 1) for b in (-1, 1)]
    p += [lathe([(0, -.05), (.008, -.05), (.008, .05), (0, .05)], STEEL, at=(-.001, y, .008), sides=8) for y in (-.68, 0, .68)]
    p += [bx(.56, 1.6, .004, .31, -.80, -.012, SAND, .001)]
    return shade(p, .04, .5, 14)


def rectifier_tubes():
    """Six mercury tubes on their sockets, glowing or dark by hangar_racks.gd's paint."""
    glass = "#6a5a44 r0.1"
    p = []
    for k in range(6):
        p.append(lathe([(0, 0), (.024, 0), (.028, .012), (.05, .045), (.058, .085), (.054, .125), (.036, .16), (.022, .185), (.020, .235), (.010, .25), (0, .252)], glass, at=(-.18 + k % 3 * .18, .644 + k // 3 * .5, .06), sides=16, crease=60))
    return p


def table():
    """The gallery's table, a linoleum top on a steel frame, with a drawer rail and what lies on it."""
    p = [bx(1.5, .028, .62, 0, .732, 0, "lib_model_oak #8f8a72", .008), bx(1.504, .022, .624, 0, .735, 0, ALUMINUM, .004), bx(1.42, .085, .54, 0, .645, 0, STONE, .005)]
    for x in (-.70, .70):
        for z in (-.26, .26): p += [bx(.036, .70, .036, x, .03, z, STONE, .006), lathe([(.02, 0), (.02, .02), (.010, .024), (.010, .035), (0, .035)], STEEL, at=(x, 0, z), sides=10)]
        p.append(bx(.024, .03, .50, x, .16, 0, STONE, .004))
    p += [bx(1.40, .03, .024, 0, .16, -.26, STONE, .004)]
    # A pencil cup, a slide rule in its case, a desk lamp
    p += [lathe([(0, 0), (.034, 0), (.036, .006), (.036, .09), (.033, .092), (.031, .088), (.031, .01), (0, .01)], BLACK, at=(-.62, .76, -.18), sides=16)] + [limb([(-.62 + a * .3, .772, -.18 + b * .3), (-.62 + a, .92, -.18 + b), (-.62 + a * 1.1, .935, -.18 + b * 1.1)], [.0037, .0037, .0006], t, 6) for a, b, t in ((.02, .015, YELLOW), (-.022, .008, RED), (.004, -.024, YELLOW), (-.012, -.018, GREEN))]
    p += [bx(.29, .018, .05, -.52, .76, .20, LEATHER + "#4a2f1e", .006, (0, -8, 0)), bx(.27, .006, .034, -.522, .778, .20, PAPER, .001, (0, -8, 0))]
    p += [lathe([(0, 0), (.085, 0), (.09, .006), (.085, .016), (.03, .026), (.014, .034), (0, .034)], BLACK, at=(.30, .76, -.21), sides=20), tube([(.30, .79, -.21), (.30, 1.0, -.21), (.28, 1.11, -.19), (.20, 1.15, -.12)], .008, BRASS, smooth=3, sides=8), lathe([(.10, 0), (.104, .003), (.09, .035), (.055, .07), (.024, .085), (.022, .11), (0, .112)], ENAMEL + "#35513f", at=(.165, 1.065, -.08), turn=(-14, 0, -16), sides=22), lathe([(.03, .012), (.035, .04), (.02, .07), (0, .07)], "#fff0d0 r0.5 g1.4", at=(.165, 1.065, -.08), turn=(-14, 0, -16), sides=12)]
    return shade(p, .08, .5, 16)


def bookcase():
    """A steel bookcase for the binders, 1.0 wide."""
    p = [bx(.022, 1.9, .30, x, 0, 0, STONE, .005) for x in (-.5, .5)] + [bx(.98, 1.88, .008, 0, .01, -.145, STONE, .002), bx(1.0, .022, .30, 0, 1.885, 0, STONE, .005), bx(.98, .08, .27, 0, 0, -.005, BLACK, .003)]
    for y in (.08, .48, .88, 1.28): p += [bx(.976, .014, .28, 0, y + .006, -.002, STONE, .003), bx(.976, .026, .010, 0, y - .004, .138, STONE, .003), bx(.10, .02, .001, -.38, y - .001, .1435, PAPER, 0)]
    return shade(p, .14, .5, 16)


def binder(tone, high=.31, wide=.06, deep=.24):
    """A ring binder, its spine to +Z."""
    q = ENAMEL + tone
    p = [bx(wide, high, .004, 0, 0, deep / 2 - .002, q, .0018)] + [bx(.003, high, deep, s * (wide / 2 - .0015), 0, 0, q, .001) for s in (-1, 1)] + [bx(wide - .010, high - .014, deep - .02, 0, .006, -.006, PAPER, 0)]
    p += [bx(wide * .62, .085, .0008, 0, high * .55, deep / 2 + .0002, PAPER, 0), ring(.010, .0022, STEEL, (0, .05, deep / 2 + .0015), (90, 0, 0), 10, 4)] + [flat(wide * (.42 - k * .06), .004, .0004, 0, high * .55 + .06 - k * .017, deep / 2 + .0008, INK) for k in range(3)]
    return shade(p, .02, .4, 12)


def plot():
    """The plotting table: a drawing board on two iron frames, over the recorder's cabinet. The map, the pen and
    its bar are made in hangar_plot.gd, whose board leans back 38 degrees round (0, 1, 0.02)."""
    f = Face((0, 1.0, .02), (-38, 0, 0))
    wood = OAK + "#c08e56"
    p = [f.box(1.90, 1.46, .024, 0, 0, -.026, OAK + "#d8b27c", .002)]
    p += [f.box(1.99, .055, .05, 0, y, -.030, wood, .006) for y in (-.755, .755)] + [f.box(.055, 1.46, .05, x, 0, -.030, wood, .006) for x in (-.967, .967)]
    p += [f.box(1.90, .07, .03, 0, y, -.056, wood, .004) for y in (-.45, .45)] + [f.box(1.94, .012, .014, 0, y, .020, STEEL, .003) for y in (-.745, .745)]  # The rails the bar runs on
    p += [f.round([(.012, .0), (.011, .004), (0, .005)], BRASS, a * .967, b * .7, .020, 10) for a in (-1, 1) for b in (-1, 0, 1)]
    for x in (-.74, .74):
        low, high = f.put(x, -.60, -.06), f.put(x, .55, -.06)
        p += [bx(.07, .035, .98, x, 0, -.02, IRON, .008), bx(.10, .012, .10, x, .0, .42, IRON, .003), bx(.10, .012, .10, x, .0, -.46, IRON, .003)]
        p += [limb([(x, .03, -.36), (x, .5, -.40), (x, high[1] - .02, high[2])], [.028, .022, .02], IRON, 10), limb([(x, .03, .36), (x, .26, .36), (x, low[1] - .0, low[2])], [.028, .022, .02], IRON, 10), tube([(x, .70, -.395), (x, .50, .22)], .012, IRON, sides=8)]
        p += [lathe([(0, -.03), (.04, -.03), (.044, -.02), (.044, .02), (.04, .03), (0, .03)], IRON, at=q, turn=(0, 0, 90), sides=14) for q in (tuple(high), tuple(low))]
    p += [tube([(-.74, .10, -.36), (.74, .10, -.36)], .014, IRON, sides=8), tube([(-.74, .10, .30), (.74, .10, .30)], .014, IRON, sides=8)]
    # The recorder's cabinet, and its cable to the pen's motor
    p += [bx(.62, .44, .42, -.28, .06, -.14, STONE, .016), bx(.54, .04, .36, -.28, .02, -.14, BLACK, .004)]
    g = Face((-.28, .28, .07), (0, 0, 0))
    p += [g.box(.54, .36, .006, 0, 0, 0, SAND, .003), *louvers(Face((-.28, .28, .076), (0, 0, 0)), .30, 5, .034, -.06, -.02, SAND), g.bezel(.036, .19, .08, BLACK, .14, .014), g.round([(.034, .007), (0, .008)], PAPER, .19, .08, 0, 16), g.round([(.014, .006), (.014, .010), (.010, .012), (.009, .022), (0, .024)], BAKELITE, .19, -.03, 0, 12), g.round([(.014, .006), (.014, .010), (.010, .012), (.009, .022), (0, .024)], BAKELITE, .19, -.10, 0, 12)] + [g.screw(a * .255, b * .165, .006) for a in (-1, 1) for b in (-1, 1)]
    p += [tube([(-.05, .42, -.30), (.10, .46, -.36), (.30, .40, -.38), (.50, .75, -.42), (.55, 1.30, -.40)], .010, RUBBER, smooth=4, sides=8)]
    # The control rail in front of the board, with its lever's quadrant
    p += [bx(1.62, .11, .14, 0, .355, .53, SAND, .014), bx(1.56, .006, .10, 0, .463, .53, STONE, .002)] + [bx(.05, .20, .03, x, .24, .47, IRON, .004) for x in (-.74, .74)]
    p += [bx(.26, .008, .11, .62, .467, .53, BLACK, .003)] + [cut_out([(.055 * math.cos(a), .055 * math.sin(a)) for a in (math.pi * i / 10 for i in range(11))], .006, STEEL, at=(.62 + s * .018, .473, .53), turn=(0, 90, 0)) for s in (-1, 1)]
    p += [tube([(.62, .478, .53), (.62, .565, .578)], .007, STEEL, sides=8), lathe([(0, -.022), (.016, -.016), (.022, 0), (.016, .016), (0, .022)], MAGENTA, at=(.62, .578, .585), sides=14)]
    for k, tone in enumerate(("#ffb347 r0.5 g2", "#4a3412 r0.3", "#ffb347 r0.5 g2")): p += [lathe([(.016, 0), (.016, .004), (.011, .005), (0, .005)], ALUMINUM, at=(-.60 + k * .12, .468, .53), sides=12), lathe([(.010, 0), (.009, .008), (0, .012)], tone, at=(-.60 + k * .12, .472, .53), sides=10)]
    return shade(p, .1, .5, 16)


def button_box():
    """The sloping case for the three door buttons, by the middle of its face. hangar_door_box.gd prints it."""
    f = Face((0, 0, 0), (0, 0, 0))
    p = [bx(.46, .44, .10, 0, -.22, -.052, SAND, .016), bx(.476, .456, .012, 0, -.228, -.030, SAND, .005)]
    p += [cut_out(rounded(.448, .428, .022, steps=3), .012, ALUMINUM, at=(0, 0, .001), r=.002, holes=[rounded(.424, .404, .012, steps=2)])]
    for i in range(3):
        x = -.13 + i * .13
        p.append(f.round([(.044, .003), (.044, .007), (.036, .012), (.034, .018), (.028, .018), (.028, .004), (.044, .003)], ALUMINUM, x, -.005, 0, 20))
    return shade(p, .04, .4, 14)


def button_cap():
    """Printed white, so that hangar_door_box.gd can paint it. It stands out to +Z."""
    return [lathe([(.0265, -.012), (.0265, .006), (.024, .011), (.016, .013), (0, .0135)], "#ffffff r0.35", turn=(90, 0, 0), sides=18)]


def post():
    """A pedestal for the button box on the gallery's edge."""
    p = [bx(.30, .012, .26, 0, 0, 0, STONE, .003), bx(.13, .02, .11, 0, .012, 0, STONE, .005), bx(.10, .84, .08, 0, .012, 0, STONE, .012), bx(.24, .02, .16, 0, .84, -.01, STONE, .004, (0, 0, 0))]
    p += [lathe([(.012, 0), (.012, .010), (0, .011)], STEEL, at=(x, .012, z), sides=6) for x in (-.12, .12) for z in (-.10, .10)] + [bx(.07, .30, .004, 0, .30, .040, STONE, .002)] + [lathe([(.005, 0), (.004, .002), (0, .003)], STEEL, at=(0, y, .044), turn=(90, 0, 0), sides=6) for y in (.32, .58)]
    p += [tube([(0, .06, -.04), (0, .05, -.12), (-.1, .012, -.16), (-.3, .010, -.16)], .010, RUBBER, smooth=3, sides=6)]
    return shade(p, .08, .5, 14)


def transit_stand():
    """The tripod and the yoke. The telescope turns at 1.42, by hangar_transit.gd."""
    wood = OAK + "#c8965a"
    p = []
    for i in range(3):
        a = .4 + math.tau * i / 3
        s, c = math.sin(a), math.cos(a)
        side = Vector((c, 0, -s)) * .018
        top, mid, low = Vector((s * .07, 1.17, c * .07)), Vector((s * .20, .52, c * .20)), Vector((s * .295, .06, c * .295))
        p += [tube([tuple(top + side * k), tuple(mid + side * k * .8)], .009, wood, sides=6) for k in (-1, 1)]
        p += [tube([tuple(mid + (top - mid) * .12), tuple(low)], .012, wood, sides=8), limb([tuple(low + (mid - low) * .08), tuple(low), (s * .312, .004, c * .312)], [.015, .013, .002], BRASS, 8)]
        p += [lathe([(0, -.026), (.015, -.026), (.015, .026), (0, .026)], BRASS, at=tuple(mid), turn=(0, math.degrees(a), 90), sides=8), lathe([(0, -.03), (.013, -.03), (.013, .03), (0, .03)], BRASS, at=tuple(top), turn=(0, math.degrees(a), 90), sides=8)]
    p += [lathe([(0, 1.155), (.055, 1.155), (.085, 1.17), (.088, 1.19), (.088, 1.20), (.04, 1.205), (.04, 1.225), (.066, 1.23), (.068, 1.25), (.05, 1.258), (0, 1.258)], BRASS, sides=24)] + [lathe([(.012, 0), (.012, .02), (0, .02)], BRASS, at=(math.sin(a) * .06, 1.205, math.cos(a) * .06), sides=10) for a in (0, math.tau / 4, math.tau / 2, math.tau * .75)]
    p += [cut_out([(-.032, 0), (.032, 0), (.012, .10), (.012, .165), (-.012, .165), (-.012, .10)], .008, BRASS, at=(x, 1.255, 0), turn=(0, 90, 0), r=.0015) for x in (-.052, .052)] + [bx(.112, .012, .064, 0, 1.250, 0, BRASS, .003)]
    p += [lathe([(0, 0), (.006, 0), (.006, .05), (0, .05)], "#dfe8c0 r0.3", at=(-.025, 1.268, .022), turn=(0, 0, -90), sides=8)]
    return shade(p, .04, .4, 14)


def telescope():
    """The transit's telescope: it looks along -Z."""
    p = [lathe([(.012, .150), (.017, .150), (.021, .144), (.021, .128), (.015, .120), (.014, .06), (.021, .05), (.021, -.05), (.0165, -.06), (.018, -.13), (.026, -.14), (.028, -.19), (.0245, -.19), (.0225, -.15), (0, -.15)], BRASS, turn=(90, 0, 0), sides=22, crease=40)]
    p += [lathe([(0, 0), (.012, 0)], "#0d1216 r0.1", at=(0, 0, .149), turn=(90, 0, 0), sides=12), lathe([(0, -.056), (.010, -.056), (.010, .056), (0, .056)], BRASS, turn=(0, 0, 90), sides=10), lathe([(0, 0), (.048, 0), (.05, .002), (.05, .006), (.036, .007), (.034, .004), (0, .004)], BRASS, at=(-.062, 0, 0), turn=(0, 0, -90), sides=28), lathe([(0, 0), (.014, 0), (.015, .01), (0, .012)], BRASS, at=(.056, 0, 0), turn=(0, 0, -90), sides=12), lathe([(0, 0), (.009, 0), (.009, .014), (0, .015)], BRASS, at=(0, .019, .03), sides=10)]
    return shade(p, .03, .3, 14)


def recorder():
    """A reel-to-reel recorder. The reels stand at +-0.1, 0.105 up and -0.03, and turn in hangar_tape.gd."""
    p = [bx(.44, .078, .36, 0, .006, 0, LEATHER + "#7a6a55", .012), bx(.446, .008, .366, 0, .05, 0, BRASS, .002), bx(.42, .008, .34, 0, .083, 0, ALUMINUM, .003)]
    p += [bx(.40, .006, .085, 0, .090, .118, BLACK, .002), bx(.13, .02, .04, 0, .091, .050, BLACK, .006), bx(.10, .012, .012, 0, .111, .050, ALUMINUM, .003)]
    p += [lathe([(.006, 0), (.006, .016), (0, .017)], STEEL, at=(x, .091, .052), sides=10) for x in (-.115, .115)] + [lathe([(.017, 0), (.016, .004), (.011, .006), (.010, .018), (0, .019)], IVORY, at=(x, .096, .118), sides=16) for x in (-.16, -.11, .11, .16)] + [bx(.026, .008, .026, x, .096, .118, IVORY, .002) for x in (-.055, .055)]
    p += [tube([(-.155, .108, -.03), (-.115, .108, .052), (-.05, .108, .066), (.05, .108, .066), (.115, .108, .052), (.17, .108, -.03)], .0018, "#3a2218 r0.3", sides=4)]
    p += [bx(.02, .016, .014, x, .03, .184, BRASS, .003) for x in (-.15, .15)] + [tube([(-.06, .04, .183), (-.05, .04, .202), (.05, .04, .202), (.06, .04, .183)], .006, LEATHER + "#3a2418", smooth=2, sides=6)]
    p += [lathe([(.012, 0), (.012, .006), (0, .006)], RUBBER, at=(x, 0, z), sides=8) for x in (-.18, .18) for z in (-.14, .14)]
    p += [tube([(.10, .04, -.18), (.12, .012, -.23), (.20, .007, -.20), (.30, .007, -.17)], .004, RUBBER, smooth=2, sides=5)]
    return shade(p, .03, .4, 14)


def reel(r):
    """A spool with `r` of tape on it, under a flange with three windows."""
    holes = []
    for k in range(3):
        a0 = math.tau * k / 3
        arc = [a0 + math.radians(q) for q in (-42, -21, 0, 21, 42)]
        holes.append([(.076 * math.cos(a), .076 * math.sin(a)) for a in arc] + [(.036 * math.cos(a), .036 * math.sin(a)) for a in reversed(arc)])
    p = [lathe([(0, -.006), (r, -.006), (r, .004), (0, .004)], "#4a2f22 r0.35", sides=26), cut_out(circle(.088, sides=30), .0018, ALUMINUM, at=(0, .0068, 0), turn=(-90, 0, 0), holes=holes), lathe([(0, -.0075), (.088, -.0075), (.088, -.006), (0, -.006)], ALUMINUM, sides=26)]
    return p + [lathe([(.024, .0077), (.022, .011), (.008, .013), (.008, .018), (0, .019)], IVORY, sides=16)]


def steelwork():
    """What holds the gallery up: columns, an edge beam and brackets, by the plan's x and z round (2.08, -9.5).
    The gallery's floor is at 3.0 and its slab is 0.3 thick."""
    paint, top = ENAMEL + "#7f8078", 2.695
    p = []

    def beam(x0, z0, x1, z1, h=.20, w=.11, y=top):
        long, mid = math.hypot(x1 - x0, z1 - z0), ((x0 + x1) / 2, (z0 + z1) / 2)
        turn = (0, 0 if z0 == z1 else 90, 0)
        return [bx(long, .012, w, mid[0], y - .012, mid[1], paint, .003, turn), bx(long, .012, w, mid[0], y - h, mid[1], paint, .003, turn), flat(long, h - .02, .008, mid[0], y - h + .01, mid[1], paint, turn)]
    X, zs = -1.70, (3.72, .52, -3.72)
    p += beam(X, 3.80, X, -3.85) + beam(-1.70, 3.72, 1.86, 3.72, .16) + beam(-1.70, -3.72, 1.86, -3.72, .16) + [t for z, far in ((1.7, 1.86), (-.6, -.08), (-2.3, -.08)) for t in beam(-1.65, z, far, z, .12, .08)]  # The porch has the rest
    for z in zs:
        p += [bx(.14, top - .22, .012, X, .012, z + s * .066, paint, .003) for s in (-1, 1)] + [flat(.009, top - .22, .13, X, .012, z, paint)]
        p += [bx(.26, .014, .26, X, 0, z, paint, .003), bx(.18, .012, .18, X, top - .212, z, paint, .003)] + [lathe([(.014, 0), (.014, .012), (.008, .014), (.008, .03), (0, .03)], STEEL, at=(X + a * .10, .014, z + b * .10), sides=6) for a in (-1, 1) for b in (-1, 1)]
        for s in (-1, 1):  # Knee braces along the edge
            if abs(z + s * .5) < 3.8: p.append(bx(.06, .62, .012, X, top - .62, z + s * .28, paint, .003, (s * 38, 0, 0)))
        p += [bx(.146, .62, .002, X, .16, z + s * .0735, "lab_hangar_hazard", 0) for s in (-1, 1)]
        p += [bx(.012, .20, .20, 1.86, top - .20, q, paint, .003) for q in (z,) if abs(q) > 1]
    return shade(p, .14, .5, 14)


THINGS = ({"console": console, "racks": racks, "table": table, "bookcase": bookcase, "plot": plot, "post": post, "transit_stand": transit_stand, "recorder": recorder, "steelwork": steelwork,
           **{f"binder_{name}": (lambda t=tone, h=high, w=wide: binder(t, h, w)) for name, tone, high, wide in (("gray", "#8d8d86", .31, .06), ("blue", "#4b5864", .31, .075), ("brown", "#5d4a3a", .30, .05), ("green", "#5d6a4c", .31, .065))}},
          {"rack_door": rack_door, "rectifier_tubes": rectifier_tubes, "button_box": button_box, "button_cap": button_cap, "telescope": telescope, "reel_small": lambda: reel(.055), "reel_large": lambda: reel(.07)})
