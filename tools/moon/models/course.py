#!/usr/bin/env python3
"""Makes what stands along the rover's course and where she is parked: art/models/moon_rover/course.glb.

  python3 tools/moon/models/course.py

  Flag      one of a gate's two, its foot at the origin. The cloth points along +X, and TALL in rover_course.gd is its height
  Lamp      what is lit on the next gate's flags, and Cage around it
  Arrow     a board with a chevron for the outside of a bend. It is read from +Z and points along -X. Its mirror is Arrow2
  Arch      the start and finish: a sign over the first gate. Mast is one of its two, and Foot stands on the ground under it
  Board     the chalkboard and the box that calls the rover back, on +X
  Mat       one plank of pierced metal, 3 m along Z
  Charger   the post with the charging cable on its hook, read from +Z. Hose is the cable hung up, Plugged the plug alone
"""
from rover_kit import *

TALL = 2.05
HALF = 3.6 # As in rover_course.gd, and so is SIGN, the height of the start's sign.
SIGN = 4.6
SIGNAL, PALE, INK = ("#f0561a", 0), ("#eceadf", 0), ("#15181a", 0)
CLOTH = ("#f05a1c", 0)


def cloth(points_across, points_down, shape, look, thick=.0016):
    """A sheet given by `shape(u, v)`, seen from both sides."""
    dots = [shape(i / (points_across - 1), j / (points_down - 1)) for j in range(points_down) for i in range(points_across)]
    n = points_across
    faces = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(points_down - 1) for i in range(n - 1)]
    made = solid(dots, faces, "#808080", smooth=50, close=False)
    modify(made, "SOLIDIFY", thickness=thick, offset=0)
    return c(sharpen(made, 50), look, WEB)


def flag():
    out = [c(tube([(0, -.30, 0), (0, .12, 0)], .013, "#808080", sides=10), ALLOY)]
    # A spring at the foot, so that it comes up again when it is run over.
    coil = [(.017 * math.cos(a), .10 + a / math.tau * .013, .017 * math.sin(a)) for a in np.arange(0, math.tau * 7, math.tau / 9)]
    out.append(c(tube(coil, .0038, "#808080", sides=5), BRIGHT))
    out.append(c(tube([(0, .19, 0), (0, TALL, 0)], .0115, "#808080", sides=10), PALE))
    out += [c(tube([(0, y, 0), (0, y + .22, 0)], .0125, "#808080", sides=10), SIGNAL) for y in (.42, .86)]
    out += [c(lathe([(.017, 0), (.019, .004), (.019, .026), (.017, .030)], "#808080", (0, y, 0), sides=14), ALLOY) for y in (.175, TALL - .025, TALL - .60)]
    out.append(c(tube([(.0, TALL - .012, 0), (.93, TALL - .012, 0)], .005, "#808080", sides=6), ALLOY))
    out.append(c(lathe([(0, 0), (.008, .002), (.008, .010), (0, .013)], "#808080", (.93, TALL - .012, 0), (0, 0, -90), sides=8), ORANGE))
    # The cloth, with the folds it was packed in. Nothing blows here, so a wire holds it out.
    def hang(u, v):
        fold = .013 * math.sin(u * math.pi * 6) + .006 * math.sin(v * math.pi * 4 + u * 3) + .010 * v * math.sin(u * 9 + 1)
        return (.014 + u * .90, TALL - .014 - v * (.56 + .012 * math.sin(u * 7)) , fold * min(1, u * 8))
    out.append(cloth(22, 10, hang, CLOTH))
    return finish(out, dust=(.5, .12, .0), reach=.05, strength=.45, rays=10)


def lamp():
    glass = lathe([(0, -.045), (.030, -.038), (.044, -.015), (.046, .012), (.036, .036), (.016, .049), (0, .052)], "#ffd98a r0.3 g6", (0, TALL + .085, 0), sides=20)
    cage = [c(lathe([(.020, -.075), (.034, -.068), (.036, -.048), (.030, -.040)], "#808080", (0, TALL + .085, 0), sides=18), ALLOY)]
    for i in range(4):
        a = math.tau * i / 4
        x, z = math.cos(a), math.sin(a)
        cage.append(c(tube([(x * .035, TALL + .03, z * .035), (x * .056, TALL + .065, z * .056), (x * .058, TALL + .10, z * .058), (x * .036, TALL + .142, z * .036), (0, TALL + .152, 0)], .003, "#808080", sides=6), ALLOY))
    return [glass], cage


def arrow(hand):
    """A board of 1.2 by 0.6 m with two chevrons, on legs with feet."""
    wide, high, mid = 1.30, .66, .95
    out = [c(panel(wide, high, .014, "#808080", (0, mid, 0), corner=.05, r=.003), SIGNAL)]
    for k in range(3):
        x = hand * (.36 - k * .36)
        tip, arm, bar = -.17 * hand, .23, .13 * hand
        out.append(c(cut_out([(x + tip, 0), (x + tip + arm * hand, arm), (x + tip + arm * hand + bar, arm), (x + tip + bar, 0), (x + tip + arm * hand + bar, -arm), (x + tip + arm * hand, -arm)], .004, "#808080", (0, mid, .008)), INK))
    out += [c(frame(wide + .012, high + .012, .018, .026, "#808080", (0, mid, 0), corner=.055, r=.004), ALLOY)]
    for k in (-1, 1):
        out.append(c(tube([(k * .45, 1.18, -.025), (k * .45, .02, -.025)], .016, "#808080", sides=10), ALLOY))
        out.append(c(tube([(k * .45, .92, -.03), (k * .45, .02, -.52)], .011, "#808080", sides=8), ALLOY))
        for z in (-.025, -.52):
            out.append(c(lathe([(.075, 0), (.080, .006), (.060, .012), (.022, .020), (.020, .045)], "#808080", (k * .45, -.005, z), sides=18), ALLOY))
        out += c(bolts([(k * .45, y, .008) for y in (.72, 1.18)], radius=.010, height=.007, turn=(90, 0, 0)), ALLOY)
        out.append(c(box((.05, .03, .03), (k * .45, .905, -.028), "#808080", r=.004), ORANGE))
    return finish(out, dust=(.5, .08, .0), reach=.06, strength=.4, rays=10)


def arch():
    """The start's sign over the gate, checkered at both ends, one of its masts, and the foot of a mast with its guys.
    The ground slopes there, so the masts reach far down and each foot is put on the dust by itself."""
    out, mast, foot = [], [], []
    reach, top, low = HALF + .55, SIGN + .60, -1.35
    x, side = 0, 1
    if True:
        # A mast of three tubes laced together, on a foot plate, with guys to stakes.
        legs = [(x + .13 * math.cos(a), .13 * math.sin(a)) for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)]
        for a, b in legs:
            mast.append(c(tube([(a, low, b), (a, top, b)], .016, "#808080", sides=8), PALE))
        rungs = 19
        for i in range(rungs):
            y0, y1 = low + i * (top - .05 - low) / rungs, low + (i + 1) * (top - .05 - low) / rungs
            for k in range(3):
                p, q = legs[k], legs[(k + 1) % 3]
                if i % 2:
                    p, q = q, p
                mast.append(c(tube([(p[0], y0, p[1]), (q[0], y1, q[1])], .0065, "#808080", sides=5), ALLOY))
        foot.append(c(lathe([(.30, .0), (.30, .012), (.18, .020), (.16, .035), (0, .035)], "#808080", (x, -.01, 0), sides=28), ALLOY))
        for z in (-1.5, 1.5):
            foot.append(c(tube([(x, 3.0, 0), (x + side * .75, -.05, z)], .004, "#808080", sides=5), BRUSHED))
            foot.append(c(lathe([(.008, -.05), (.016, 0), (.016, .05), (.026, .055), (.026, .075), (0, .08)], "#808080", (x + side * .75, 0, z), sides=10), ORANGE))
            foot.append(c(tube([(x + side * .66, .32, z * .88), (x + side * .71, .12, z * .94)], .011, "#808080", sides=8), SIGNAL)) # Seen before it is walked into.
        foot.append(c(tube([(x, 1.0, .152), (x, 2.0, .152)], .021, "#808080", sides=8), SIGNAL))
    # The board, on two stringers.
    wide, high, mid = reach * 2 - .34, .80, SIGN
    out.append(c(panel(wide, high, .030, "#808080", (0, mid, 0), corner=.04, r=.005), PALE))
    out.append(c(frame(wide + .02, high + .02, .025, .045, "#808080", (0, mid, 0), corner=.05, r=.006), ALLOY))
    for z in (-1, 1):
        turn = (0, 0 if z > 0 else 180, 0)
        for y in (mid + .315, mid - .315):
            out.append(c(panel(wide - .08, .085, .004, "#808080", (0, y, z * .0165), turn, corner=.004, r=0), SIGNAL))
        for side in (-1, 1): # Checkers, four across and four down.
            for i in range(5):
                for j in range(4):
                    if (i + j) % 2 == 0:
                        out.append(c(panel(.125, .125, .004, "#808080", (side * (wide / 2 - .14 - i * .125), mid - .1875 + j * .125, z * .0165), turn, corner=.001, r=0, steps=1), INK))
        out += c(bolts([(side * (wide / 2 - .05), y, z * .016) for side in (-1, 1) for y in (mid - .24, mid + .24)], radius=.014, height=.008, turn=(90 * z, 0, 0)), ALLOY)
    for y in (mid - .43, mid + .43):
        out.append(c(tube([(-reach, y, 0), (reach, y, 0)], .020, "#808080", sides=8), ALLOY))
    finish(mast, dust=(.5, .2, .03), reach=.05, strength=.4, rays=8)
    finish(foot, dust=(.6, .3, .03), reach=.05, strength=.4, rays=8)
    return finish(out, dust=(0, 0, .03), reach=.08, strength=.4, rays=8), mast, foot


def board():
    """A chalkboard on legs, and the box that calls the rover back on a post beside it. The writing is the game's."""
    alloy, slate = ("#a9adac", .75), ("#2f3a34", 0)
    out = [c(box((1.91, 1.17, .034), (0, .915, 0), "#808080"), slate)]
    out.append(c(frame(2.02, 1.27, .055, .062, "#808080", (0, 1.5, 0), corner=.03, r=.008), alloy))
    out.append(c(panel(1.93, 1.18, .004, "#808080", (0, 1.5, -.019), corner=.01, r=0), ("#8f9495", .5)))
    out += c(screws([(x, y, .031) for x in (-.98, -.33, .33, .98) for y in (.893, 2.107)] + [(x, 1.5, .031) for x in (-.98, .98)], radius=.007), BRIGHT)
    # A shade over it, against the low sun, and a ledge for the chalk.
    out.append(c(profile([(-.03, 2.125), (.15, 2.175), (.158, 2.170), (.156, 2.162), (-.02, 2.110)], 2.06, "#808080", closed=True), ("#e6e7df", 0)))
    out.append(c(profile([(.03, .885), (.032, .862), (.115, .862), (.120, .885), (.114, .886), (.110, .869), (.037, .869)], 1.94, "#808080", closed=True), alloy))
    for x, long, look, spin in ((.50, .085, ("#f1efe4", 0), 0), (.62, .055, ("#e79a5a", 0), 25), (.71, .030, ("#f1efe4", 0), -40)):
        out.append(c(lathe([(.005, -long / 2), (.0055, -long / 2 + .002), (.0055, long / 2 - .004), (.0035, long / 2)], "#808080", (x, .875, .075), (0, spin, 90), sides=10), look))
    out += [c(box((.15, .018, .055), (-.60, .869, .075), "#808080", r=.004), ("#c9c4b4", 0)), c(box((.15, .026, .055), (-.60, .887, .075), "#808080", r=.007), ("#5c3d28", 0))]
    out.append(c(cloth(9, 6, lambda u, v: (-.36 + u * .17, .872 + .004 * math.sin(u * 9 + v * 4), .05 + v * .075 if v < .7 else .1025 + (v - .7) * .02), ("#d8d5c8", 0), .003), ("#d8d5c8", 0), WEB))
    for k in (-1, 1): # Legs: two in front, struts behind, each on a pad.
        out.append(c(tube([(k * .93, 2.05, -.052), (k * .93, .0, -.052)], .024, "#808080", sides=14), alloy))
        out.append(c(tube([(k * .93, 1.62, -.07), (k * .93, .0, -.86)], .017, "#808080", sides=12), alloy))
        out.append(c(tube([(k * .93, .55, -.06), (k * .93, .55, -.585)], .011, "#808080", sides=10), alloy))
        for y in (1.62, .55):
            out.append(c(box((.052, .06, .06), (k * .93, y - .03, -.055), "#808080", r=.008), ORANGE))
        for z in (-.052, -.86):
            out.append(c(lathe([(.10, .0), (.105, .008), (.080, .016), (.034, .026), (.031, .070), (.026, .074)], "#808080", (k * .93, -.01, z), sides=24), alloy))
        out += c(bolts([(k * .93, y, .032) for y in (1.0, 1.95)], radius=.011, height=.007, turn=(90, 0, 0)), BRIGHT)
    out.append(c(tube([(-.93, .60, -.57), (.93, .60, -.57)], .010, "#808080", sides=8), alloy))
    # The box: a case with a door, a hood, a guard around its button, a gland for the wire below and a whip on top.
    x, enamel = 1.45, ("#dfe2dc", 0)
    out.append(c(tube([(x, .95, -.02), (x, .0, -.02)], .030, "#808080", sides=16), alloy))
    out.append(c(lathe([(.17, .0), (.17, .012), (.09, .022), (.042, .034), (.040, .10), (.031, .105)], "#808080", (x, -.01, -.02), sides=28), alloy))
    out += c(bolts([(x + .13 * math.cos(a), .004, -.02 + .13 * math.sin(a)) for a in (.78, 2.35, 3.93, 5.5)], radius=.012, height=.010), BRIGHT)
    out.append(c(bevel(box((.34, .42, .13), (x, .91, -.005), "#808080", r=.022, steps=3), .003), enamel))
    out.append(c(panel(.305, .385, .014, "#808080", (x, 1.12, .064), corner=.018, r=.005), enamel))
    out.append(c(profile([(.06, 1.338), (.118, 1.352), (.122, 1.347), (.06, 1.328)], .36, "#808080", (x, 0, 0), closed=True), ("#4f6256", 0)))
    out.append(c(panel(.26, .115, .006, "#808080", (x, 1.222, .072), corner=.008, r=.002), INK))
    for y in (1.0, 1.24):
        out.append(c(lathe([(.008, -.022), (.008, .022)], "#808080", (x - .166, y, .058), sides=10), alloy))
    out.append(c(lathe([(.014, 0), (.014, .006), (.009, .009), (0, .009)], "#808080", (x + .132, 1.12, .071), (90, 0, 0), sides=16), alloy))
    out.append(c(lathe([(.052, 0), (.066, 0), (.066, .020), (.062, .026), (.055, .026), (.052, .020)], "#808080", (x, 1.07, .070), (90, 0, 0), sides=32), alloy))
    out.append(c(lathe([(.017, 0), (.026, 0), (.026, .006), (.020, .010), (.017, .008)], "#808080", (x + .1, 1.0, .071), (90, 0, 0), sides=20), alloy))
    out += c(screws([(x + i * .138, 1.12 + j * .176, .071) for i in (-1, 1) for j in (-1, 1)], radius=.0055), BRIGHT)
    out.append(c(lathe([(.020, 0), (.020, .02), (.012, .028), (.006, .07), (0, .07)], "#808080", (x + .10, 1.325, -.03), sides=14), INK))
    out.append(c(limb([(x + .10, 1.38, -.03), (x + .102, 1.75, -.032), (x + .112, 2.15, -.04)], [.0045, .0035, .0022], "#808080", sides=6), INK))
    out.append(c(lathe([(0, 0), (.006, .004), (.006, .008), (0, .012)], "#808080", (x + .112, 2.145, -.04), sides=8), ORANGE))
    out.append(cable([(x - .08, .915, -.01), (x - .08, .78, -.01), (x - .05, .55, -.055), (x - .046, .30, -.055), (x - .10, .03, -.10), (x - .40, .012, -.20), (x - .60, .012, -.52), (x - .52, .02, -.84)], .009, RUBBER, sides=8))
    return finish(out, dust=(.6, .18, .02), reach=.08, strength=.45, rays=12)


def mat():
    """Pierced plank: rows of holes with pressed rims, three ribs and hooks along the edge."""
    wide, long, thick = .40, 3.0, .006
    holes = [circle(.034, x, y, 8) for y in np.arange(-long / 2 + .11, long / 2 - .05, .1735) for x in (-.105, .105)]
    out = [c(cut_out(rounded(wide, long, .02, steps=2), thick, "#808080", (0, .012, 0), (-90, 0, 0), 0, holes), ("#7f8482", .5))]
    for hole in holes:
        x, y = np.mean([p[0] for p in hole]), np.mean([p[1] for p in hole])
        out.append(c(lathe([(.034, .009), (.036, .017), (.041, .017), (.045, .0145)], "#808080", (x, 0, -y), sides=8), ("#8a8f8d", .5)))
    for x in (-.185, 0, .185):
        out.append(c(profile([(-.014, .0145), (-.007, .024), (.007, .024), (.014, .0145)], long - .06, "#808080", (x, 0, 0), (0, 90, 0)), ("#7f8482", .5)))
    for y in np.arange(-long / 2 + .2, long / 2, .35):
        out.append(c(box((.024, .006, .06), (wide / 2 + .006, .012, y), "#808080"), ("#7f8482", .5)))
    return finish(out, dust=(.42, .3, .3), reach=.05, strength=.5, rays=8)


def charger():
    """A post with a meter, a switch and a hook for the cable."""
    enamel, sage = ("#dfe2dc", 0), ("#8fa392", 0)
    out = [c(lathe([(.24, .0), (.24, .014), (.14, .026), (.12, .05), (0, .05)], "#808080", (0, -.01, 0), sides=32), ALLOY)]
    out += c(bolts([(.19 * math.cos(a), .004, .19 * math.sin(a)) for a in (.78, 2.35, 3.93, 5.5)], radius=.014, height=.012), BRIGHT)
    out.append(c(bevel(box((.24, .80, .18), (0, .03, 0), "#808080", r=.03, steps=3), .003), sage))
    out.append(c(bevel(box((.36, .46, .24), (0, .82, 0), "#808080", r=.035, steps=3), .003), enamel))
    out.append(c(panel(.31, .40, .012, "#808080", (0, 1.05, .119), corner=.02, r=.004), enamel))
    out.append(c(profile([(.10, 1.292), (.19, 1.31), (.195, 1.304), (.10, 1.28)], .38, "#808080", closed=True), ("#4f6256", 0)))
    out.append(c(panel(.18, .52, .008, "#808080", (0, .42, .090), corner=.015, r=.003), ("#9fb0a1", 0)))
    out += [c(box((.11, .006, .006), (0, .24 + i * .02, .093), "#808080"), INK) for i in range(6)]
    out += c(screws([(i * .075, .42 + j * .235, .094) for i in (-1, 1) for j in (-1, 1)] + [(i * .138, 1.05 + j * .183, .125) for i in (-1, 1) for j in (-1, 1)], radius=.0055), BRIGHT)
    # The meter's face and needle, its bezel, and a lamp's collar.
    out.append(c(lathe([(0, 0), (.058, 0)], "#808080", (-.055, 1.13, .127), (90, 0, 0), sides=28), PALE))
    out.append(c(lathe([(.056, 0), (.068, 0), (.068, .012), (.063, .018), (.058, .016), (.056, .004)], "#808080", (-.055, 1.13, .125), (90, 0, 0), sides=36), BRIGHT))
    for i in range(9):
        a = math.radians(-60 + i * 15)
        out.append(c(box((.0022, .011 if i % 4 else .016, .001), (-.055 + .046 * math.sin(a) - .0, 1.128 + .041 * math.cos(a), .1275), "#808080", turn=(0, 0, -math.degrees(a))), INK if i < 7 else ORANGE))
    out.append(c(lathe([(.013, 0), (.022, 0), (.022, .006), (.017, .010), (.013, .008)], "#808080", (.085, 1.17, .125), (90, 0, 0), sides=20), ALLOY))
    out.append(c(lathe([(.030, 0), (.030, .010), (.022, .014), (0, .014)], "#808080", (.085, 1.08, .125), (90, 0, 0), sides=24), INK))
    out.append(c(box((.014, .052, .016), (.085, 1.054, .137), "#808080", r=.004), ORANGE))
    out.append(c(panel(.26, .055, .005, "#808080", (0, .935, .126), corner=.006, r=.0015), INK)) # For its words
    # The hook on the side, and the cable's gland under the case.
    out.append(c(tube([(.17, 1.00, 0), (.215, 1.00, 0), (.235, 1.01, 0), (.30, 1.01, 0), (.318, 1.03, 0), (.318, 1.07, 0)], .013, "#808080", sides=10), ALLOY))
    out.append(c(lathe([(.03, 0), (.03, .006), (.018, .010)], "#808080", (.178, 1.00, 0), (0, 0, -90), sides=18), ALLOY))
    out.append(c(lathe([(.026, -.05), (.026, -.02), (.034, -.016), (.034, .005)], "#808080", (.13, .82, .0), sides=18), INK))
    # The cable hung in loops, and one with its plug alone, which is held by a clip.
    loop = [(.13, .79, 0), (.13, .72, .0), (.17, .60, .02)]
    for i in range(4):
        r, z = .235 + .02 * (i % 2), -.036 + i * .022
        steps = 12
        for k in range(steps):
            a = math.pi + math.tau * (k + .5) / steps
            loop.append((.262 + r * .62 * math.sin(a) * (-1), .79 + r * -math.cos(a) * 1.0, z + k * .0018))
    loop += [(.30, 1.03, .06), (.36, .90, .075), (.345, .72, .075)]
    hose = [cable(loop, .013, ORANGE, sides=8, smooth=3)]
    def head(at, turn=(0, 0, 0)):
        made = [lathe([(.013, -.16), (.017, -.15), (.017, -.13), (.024, -.12), (.028, -.10), (.028, -.03), (.024, -.025)], "#808080", sides=18), lathe([(.024, -.03), (.034, -.03), (.034, -.005), (.030, .0), (0, .0)], "#808080", sides=24)]
        made += [lathe([(.004, 0), (.004, .02), (0, .022)], "#808080", (.014 * math.cos(a), 0, .014 * math.sin(a)), sides=8) for a in (0, 2.1, 4.2)]
        c(made[:1], RUBBER), c(made[1:2], ORANGE), c(made[2:], ("#c8a050", 1))
        return moved(made, at, turn)
    hose += head((.345, .565, .075), (180, 0, 0))
    finish(out, dust=(.62, .28, .08), reach=.08, strength=.5, rays=12)
    finish(hose, dust=(.4, .15, .08), reach=.05, strength=.5, rays=10)
    return out, hose, finish(head((0, 0, 0)), dust=(.1, .1, .1), reach=.03)


def main():
    start()
    nodes = {"Flag": flag(), "Arrow": arrow(1), "Arrow2": arrow(-1), "Board": board(), "Mat": mat()}
    nodes["Arch"], nodes["Mast"], nodes["Foot"] = arch()
    nodes["Lamp"], cage = lamp()
    nodes["Cage"] = finish(cage, dust=(0, 0, 0))
    nodes["Charger"], nodes["Hose"], nodes["Plugged"] = charger()
    for things in nodes.values():
        for t in things:
            t.data.validate()
            if not t.data.uv_layers:
                lay(t, .05) if WEB in [m.name for m in t.data.materials] else smear(t)
    export("art/models/moon_rover/course.glb", nodes)


if __name__ == "__main__":
    main()
