"""The hangar's tow tractor: a low steel slab on four fat tires, as airfields had in the 1950s."""
from hangar_shapes import *

DASH = Face((0, 1.002, -.008), (-25, 180, 0))  # As in hangar_tractor.gd
FRONT, REAR = .80, -.80
R_FRONT, R_REAR = .32, .36


def fender(r, zc, yc, x, wide, start=4, end=176):
    n = 11
    turn = [math.radians(start + (end - start) * i / n) for i in range(n + 1)]
    outline = [(r * math.cos(a), r * math.sin(a)) for a in turn] + [((r - .014) * math.cos(a), (r - .014) * math.sin(a)) for a in reversed(turn)]
    out = [cut_out(outline, wide, SAND, at=(x, yc, zc), turn=(0, 90, 0), r=.004)]
    # A rolled edge outside
    edge = x + math.copysign(wide / 2 - .004, x)
    out.append(tube([(edge, yc + (r - .006) * math.sin(a), zc - (r - .006) * math.cos(a)) for a in turn], .009, SAND, sides=6))
    return out


def tractor():
    p = [bx(.8, .18, 2.36, 0, .27, 0, SAND, .02), bx(.78, .02, .5, 0, .445, -.12, BLACK, .004)]
    # Hood: a loft from the cowl to the rounded nose
    p.append(loft([hoop(z, w, .44, y, r) for z, w, y, r in ((.10, .70, 1.02, .11), (.13, .72, 1.035, .125), (.5, .69, 1.03, .13), (1.0, .65, 1.0, .13), (1.10, .635, .985, .125), (1.165, .60, .96, .11), (1.195, .55, .925, .09))], SAND))
    p.append(loft([hoop(.17, .70, .84, 1.035, .12), hoop(.10, .64, .85, 1.075, .10), hoop(.03, .55, .88, 1.098, .055)], SAND))
    p.append(tube([(0, 1.036, .16), (0, 1.032, .5), (0, 1.002, 1.0), (0, .985, 1.1), (0, .95, 1.172)], .008, SAND, sides=6))
    for x in (-1, 1):
        for i in range(7):  # Louvers
            z = .34 + i * .062
            half = .3605 - (z - .13) * .0405
            p += [flat(.004, .2, .022, x * half, .62, z, BLACK, (0, 0, 0)), bx(.018, .21, .012, x * half, .615, z + .016, SAND, .004, (0, -x * 24, 0))]
        p.append(flat(.005, .006, .92, x * .3405, .565, .6, BLACK, (0, -x * 2.3, 0)))  # The seam the hood opens on
        for z in (.3, .92):
            p += [bx(.014, .06, .026, x * (.355 - (z - .3) * .04), .54, z, STEEL, .003), bx(.012, .02, .034, x * (.363 - (z - .3) * .04), .575, z, STEEL, .003)]
    p += [lathe([(.036, 0), (.036, .018), (.028, .026), (0, .028)], STEEL, at=(0, .992, 1.04), sides=14), lathe([(.03, 0), (.03, .012), (.024, .02), (0, .021)], STEEL, at=(.12, 1.024, .52), sides=12)]
    # Grille
    p += [flat(.47, .40, .01, 0, .485, 1.193, BLACK), cut_out(rounded(.53, .47, .085, 0, .685), .034, SAND, at=(0, 0, 1.206), r=.007, holes=[rounded(.44, .38, .055, 0, .685)])]
    p += [bx(.013, .38, .022, (i - 5) * .04, .495, 1.206, ALUMINUM, .004) for i in range(11)] + [bx(.45, .016, .02, 0, y, 1.216, ALUMINUM, .004) for y in (.6, .76)]
    p += [bx(.15, .036, .008, 0, .868, 1.222, BLACK, .002)]
    # Front end: a steel slab with a rubber strip, a towing pin and hazard stripes
    p += [bx(1.26, .20, .05, 0, .27, 1.255, IRON, .012), bx(1.12, .06, .035, 0, .30, 1.295, RUBBER, .012), bx(1.22, .05, .004, 0, .395, 1.281, "lab_hangar_hazard", 0), bx(.7, .1, .08, 0, .30, 1.2, BLACK)]
    p += [bx(.11, .018, .08, 0, y, 1.325, STEEL, .004) for y in (.29, .37)] + [lathe([(.012, 0), (.012, .15), (.02, .155), (.02, .17), (0, .172)], STEEL, at=(0, .26, 1.34), sides=10)]
    # Fenders and the body between them
    for x in (-1, 1):
        p += fender(R_FRONT + .055, FRONT, R_FRONT, x * .475, .32) + fender(R_REAR + .055, REAR, R_REAR, x * .515, .25)
        p += [bx(.24, .014, .80, x * .512, .315, 0, SAND, .004), bx(.012, .05, .80, x * .626, .285, 0, SAND, .004)]  # The step
        p += [flat(.17, .003, .012, x * .53, .329, -.33 + k * .066, IRON) for k in range(11)]
        for z in (.40, -.40): p.append(bx(.21, .12, .012, x * .525, .28, z, SAND, .004))
        p += [bx(.018, .16, .44, x * .405, .36, .02, STONE, .006), *[lathe([(.008, 0), (.008, .005), (0, .006)], STEEL, at=(x * .414, y, z), turn=(0, 0, -90 * x), sides=6) for y in (.385, .495) for z in (-.17, .21)]]  # Battery cover
        # Headlamps in guards
        X, Y, Z = x * .46, .87, .93
        p += [lathe([(.05, 0), (.05, .008), (.018, .014), (.016, .10), (0, .10)], BLACK, at=(X, .69, Z - .13 + .13), sides=12)]
        p += [lathe([(0, 0), (.03, .003), (.062, .025), (.082, .065), (.087, .10), (.093, .102), (.095, .112), (.090, .118), (.078, .118), (.074, .10), (0, .10)], BLACK, at=(X, Y, Z - .02), turn=(90, 0, 0), sides=20)]
        p.append(ring(.098, .0055, STEEL, (X, Y, Z + .128), (90, 0, 0), 18, 6))
        for k in (-1, 0, 1):
            h = math.sqrt(.098 ** 2 - (.045 * k) ** 2)
            p.append(tube([(X + .045 * k, Y - h, Z + .128), (X + .045 * k, Y - h * .6, Z + .146), (X + .045 * k, Y + h * .6, Z + .146), (X + .045 * k, Y + h, Z + .128)], .0045, STEEL, sides=6))
        for a in (45, 135, 225, 315):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            p.append(tube([(X + .092 * c, Y + .092 * s, Z + .07), (X + .099 * c, Y + .099 * s, Z + .128)], .0045, STEEL, sides=5))
        # Tail lamps
        p += [bx(.06, .06, .03, x * .34, .50, -1.232, BLACK, .008), lathe([(.022, 0), (.02, .012), (0, .016)], "#8c1f18 r0.3", at=(x * .34, .53, -1.247), turn=(-90, 0, 0), sides=12)]
        # Wheels
        p += tire(R_FRONT, .18, .19, (x * .52, R_FRONT, FRONT), (0, 0, -90 * x)) + tire(R_REAR, .2, .2, (x * .525, R_REAR, REAR), (0, 0, -90 * x))
    p += [tube([(-.45, r, z), (.45, r, z)], .045, IRON, sides=10) for r, z in ((R_FRONT, FRONT), (R_REAR, REAR))]
    # Seat on its box, and the ballast deck behind it
    p += [bx(.78, .19, .80, 0, .44, -.79, SAND, .02), bx(.62, .012, .15, 0, .629, -1.1, SAND, .004), tube([(-.07, .64, -1.1), (-.07, .665, -1.1), (.07, .665, -1.1), (.07, .64, -1.1)], .006, STEEL, sides=6)]
    p += [bx(.44, .03, .40, 0, .63, -.62, BLACK, .006), pad((.48, .10, .46), (0, .658, -.62), LEATHER + "#6b4630", .018, .035, front=.012), *place([welt(.468, .448, .70, LEATHER + "#3a2418", .05)], (0, 0, -.62))]
    p += [pad((.48, .34, .085), (0, .80, -.885), LEATHER + "#6b4630", .018, .034, (-9, 0, 0), .03)]
    p += [tube([(x, .64, -.80), (x, .72, -.90), (x, .84, -.925), (x, 1.02, -.955)], .012, BLACK, smooth=2, sides=8) for x in (-.13, .13)]
    # Dash, column, pedals and levers
    p += [DASH.box(.53, .20, .03, 0, .002, -.032, BLACK, .012), DASH.bezel(.062, -.11, 0, ALUMINUM), DASH.bezel(.062, .02, 0, ALUMINUM)]
    p += [DASH.screw(x, y) for x in (-.24, .24) for y in (-.075, .08)] + [DASH.round([(.018, 0), (.018, .003), (0, .003)], ALUMINUM, .13, y) for y in (-.045, .035)]
    p += [tube([(0, .45, .11), (0, .84, -.055), (0, 1.045, -.16)], .019, BLACK, smooth=2), lathe([(.045, 0), (.035, .03), (.02, .04), (0, .04)], BLACK, at=(0, .452, .09), turn=(-22, 0, 0), sides=14)]
    for x, wide in ((-.17, .08), (.13, .08), (.24, .055)):
        p += [bx(wide, .012, .10, x, .535, -.035, RUBBER, .004, (38, 0, 0)), tube([(x, .53, -.02), (x, .50, .05), (x, .56, .10)], .008, STEEL, sides=6)]
    p += [tube([(.29, .45, -.2), (.29, .66, -.24), (.27, .84, -.25)], .009, STEEL, smooth=2, sides=8), lathe([(0, 0), (.016, .006), (.022, .022), (.016, .038), (0, .043)], BAKELITE, at=(.27, .83, -.25), sides=12), lathe([(.045, 0), (.03, .025), (.014, .04), (0, .04)], RUBBER, at=(.29, .455, -.2), sides=12)]
    p += [bx(.012, .36, .03, -.31, .45, -.17, STEEL, .003, (-20, 0, 0)), tube([(-.31, .75, -.285), (-.31, .88, -.33)], .014, BAKELITE, sides=8)]
    # Exhaust stack
    p += [tube([(.31, .74, .5), (.40, .74, .5), (.42, .78, .5), (.42, 1.0, .5)], .021, IRON, smooth=3, sides=10), lathe([(0, 0), (.03, .005), (.05, .03), (.05, .24), (.03, .265), (.021, .27), (.021, .42), (.016, .42), (.016, .30), (0, .30)], IRON, at=(.42, .95, .5), sides=16)]
    p += [lathe([(.027, 0), (.027, .004), (0, .005)], IRON, at=(.42, 1.385, .487), turn=(-38, 0, 0), sides=12), bx(.012, .02, .02, .42, 1.355, .472, IRON, .002)]
    # Tow hitch
    p += [bx(.46, .24, .03, 0, .29, -1.215, IRON, .006), bx(.80, .05, .03, 0, .585, -1.195, SAND, .006)] + [lathe([(.012, 0), (.012, .008), (0, .01)], STEEL, at=(x, y, -1.23), turn=(-90, 0, 0), sides=6) for x in (-.19, .19) for y in (.33, .49)]
    p += [cut_out([(-.09, 0), (.09, 0), (.06, .13), (-.06, .13)], .02, STEEL, at=(0, y, -1.22), turn=(-90, 0, 0), r=.003) for y in (.36, .45)]
    p += [lathe([(.015, 0), (.015, .19), (.024, .195), (.024, .205), (0, .207)], STEEL, at=(0, .32, -1.30), sides=10), ring(.03, .005, STEEL, (0, .555, -1.30), (90, 0, 0), 12, 5)]
    return shade(p, .13, .55, 20)


def steering():
    """The steering wheel, facing +Z, for its middle to turn about."""
    out = [ring(.19, .0125, BAKELITE, (0, 0, 0), (90, 0, 0), 28, 8)]
    for i in range(3):
        a = math.tau * i / 3
        out.append(tube([(math.sin(a) * .02, math.cos(a) * .02, -.018), (math.sin(a) * .11, math.cos(a) * .11, -.016), (math.sin(a) * .185, math.cos(a) * .185, 0)], .007, STEEL, smooth=2, sides=6))
    out += [lathe([(0, -.04), (.024, -.04), (.036, -.02), (.036, -.008), (.028, .004), (0, .006)], BAKELITE, turn=(90, 0, 0), sides=18), lathe([(.018, 0), (.016, .008), (0, .01)], STEEL, at=(0, 0, .004), turn=(90, 0, 0), sides=14)]
    return shade(out, .05, .4, 16)
