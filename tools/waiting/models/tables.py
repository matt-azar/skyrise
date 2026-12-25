#!/usr/bin/env python3
"""Tables and what is on them: stamps, pens, trays, lamps, the coffee urn, the card file and the machines of the clerks.

  blender-python tools/waiting/models/tables.py [folder for pictures]
"""
from parts import *


def table(w, d, h, top, edge="#3b3026 r0.3"):
    """A faced top with a rubber edge, on a frame of square tube with feet."""
    made = [box((w - .012, .03, d - .012), (0, h - .0305, 0), top, r=.0015, steps=1)]
    lip = loft([ring(w - .014, d - .014, .02, h - .032, steps=3), ring(w - .002, d - .002, .022, h - .03, steps=3), ring(w, d, .022, h - .025, steps=3), ring(w, d, .022, h - .009, steps=3), ring(w - .002, d - .002, .022, h - .004, steps=3), ring(w - .012, d - .012, .02, h - .0015, steps=3)], edge, False, False)
    made.append(lip)
    x, z = w / 2 - .055, d / 2 - .055
    for i in (-1, 1):
        for j in (-1, 1):
            made.append(box((.03, h - .045, .03), (i * x, .012, j * z), STEEL, r=.004))
            made.append(lathe([(.013, 0), (.017, .002), (.017, .008), (.011, .014)], RUBBER, (i * x, 0, j * z), sides=10))
    made += [box((2 * x, .04, .02), (0, h - .072, j * z), STEEL, r=.003, steps=1) for j in (-1, 1)]
    made += [box((.02, .04, 2 * z), (i * x, h - .072, 0), STEEL, r=.003, steps=1) for i in (-1, 1)]
    return made


def drawers(x, z, h, deep=.6, wide=.4, front=-1):
    """A steel pedestal under a desk with its drawers toward `front`."""
    made = [box((wide, h - .1, deep - .03), (x, .05, z - front * .015), SAGE, r=.004, steps=1), box((wide - .04, .05, deep - .08), (x, 0, z), HOLE)]
    y = .058
    for tall in ((h - .1) * .46, (h - .1) * .26, (h - .1) * .26):
        zf = z + front * (deep / 2 - .008)
        made.append(box((wide - .012, tall - .006, .018), (x, y, zf), SAGE, r=.004))
        made.append(box((.11, .02, .002), (x, y + tall * .62, zf + front * .0092), HOLE))
        made.append(tube([(x - .056, y + tall * .62 + .008, zf + front * .008), (x - .05, y + tall * .62 + .008, zf + front * .026), (x + .05, y + tall * .62 + .008, zf + front * .026), (x + .056, y + tall * .62 + .008, zf + front * .008)], .0042, CHROME, sides=6, smooth=2))
        y += tall
    return made


def ledge():
    """A high shelf to write at, with a divider along its middle and a bar for a foot."""
    made = [box((1.69, .028, .608), (0, 1.041, 0), CREAM, r=.0015, steps=1)]
    made.append(loft([ring(1.69, .61, .03, 1.0385, steps=3), ring(1.698, .618, .032, 1.041, steps=3), ring(1.7, .62, .032, 1.046, steps=3), ring(1.7, .62, .032, 1.064, steps=3), ring(1.698, .618, .032, 1.068, steps=3), ring(1.686, .606, .03, 1.0695, steps=3)], "#3b3026 r0.3", False, False))
    made.append(print_board((1.64, .2, .024), (0, 1.069, 0), r=.004))
    made.append(box((1.648, .012, .03), (0, 1.266, 0), "#3b3026 r0.3", r=.004))
    for s in (-1, 1):
        made.append(print_board((.05, 1.02, .38), (s * .7, .02, 0), r=.004))
        made += [box((.075, .03, .43), (s * .7, 0, 0), RUBBER, r=.006), box((.09, .012, .44), (s * .7, 1.028, 0), STEEL, r=.002, steps=1)]
        made.append(lathe([(.034, 0), (.034, .004), (.027, .008), (.022, .008)], CHROME, (s * .675, .325, 0), (0, 0, 90 * s), sides=18))
    made.append(tube([(-.67, .325, 0), (.67, .325, 0)], .021, CHROME, sides=14, caps=False))
    # The chain runs from a plate on the divider.
    made += [lathe([(.012, 0), (.012, .003), (.006, .006), (.004, .012), (0, .013)], CHROME, (0, 1.1, .012), (90, 0, 0), sides=12)]
    path = [(0, 1.098, .024), (.004, 1.08, .03), (.02, 1.0725, .045), (.045, 1.0715, .08), (.085, 1.0715, .1), (.11, 1.0715, .07), (.13, 1.0715, .035), (.17, 1.0715, .035), (.2, 1.0715, .06), (.209, 1.075, .082)]
    curve = [Vector(p) for p in path]
    beads = []
    step = .0062
    along, left = 0, 0.0
    for a, b in zip(curve, curve[1:]):
        long = (b - a).length
        while left < long:
            beads.append(a + (b - a) * (left / long))
            left += step
        left -= long
    made += [ball(.0024, tuple(p), CHROME, sides=5, rows=3) for p in beads]
    return made


def pen():
    """A counter pen lying along z, its point at +z."""
    return [lathe([(0, -.066), (.0024, -.065), (.0032, -.062), (.0046, -.058), (.0048, -.02), (.0046, .02), (.0052, .03), (.0052, .045), (.0036, .056), (.0016, .063), (.0005, .067), (0, .067)], BLACK, turn=(90, 0, 0), sides=12, crease=40),
            lathe([(.005, -.021), (.0054, -.02), (.0054, -.016), (.005, -.015)], CHROME, turn=(90, 0, 0), sides=12)]


def ink_pad(color):
    """An open tin with a cloth pad; its underside is at 0."""
    made = [loft([ring(.096, .071, .008, 0, steps=3), ring(.1, .075, .01, .002, steps=3), ring(.1, .075, .01, .0165, steps=3), ring(.0985, .0735, .009, .018, steps=3), ring(.094, .069, .008, .018, steps=3), ring(.093, .068, .008, .0135, steps=3)], "#4a4238 r0.32 m0.8", True, False)]
    pad = loft([ring(.093, .068, .008, .013, steps=3), ring(.091, .066, .008, .0185, steps=3), ring(.082, .057, .007, .0208, steps=3), ring(.06, .036, .005, .0214, steps=3)], color, False, True)
    return made + [pad]


def rubber_stamp():
    """A turned handle in a block, with its rubber at 0."""
    made = [box((.066, .0035, .032), (0, 0, 0), RUBBER, r=.0008, steps=1), box((.07, .0175, .036), (0, .003, 0), "#6a4326 r0.5", r=.0035)]
    made.append(lathe([(.0125, .02), (.0125, .023), (.0085, .026), (.0072, .034), (.0078, .046), (.0115, .058), (.0162, .071), (.0172, .081), (.0145, .092), (.0085, .0985), (0, .1)], "#8a3a22 r0.3", sides=18, crease=50))
    made.append(ball(.0022, (0, .0135, .0182), BRASS, (1, 1, .5), 8, 4))
    return made


def stamp_rack():
    """A wooden rail with a step, with room for five."""
    outline = [(-.03, 0), (.034, 0), (.034, .036), (.03, .046), (.026, .05), (-.026, .05), (-.03, .046)]
    made = [loft([[(x, y, z) for z, y in outline] for x in (-.35, .31)], WOOD, crease=25)]
    made += [box((.1, .02, .0025), (-.28 + i * .13, .013, .0345), "#2a2520 r0.5", r=.0008, steps=1) for i in range(5)]
    return made


def urn_body():
    """The urn alone, with its foot at 0: a dent-proof drum with bands, a lid, two handles, a sight glass and a tap."""
    steel = "#b5b0a4 r0.32 m0.8"
    made = [lathe([(.1, .012), (.128, .014), (.134, .02), (.134, .034), (.128, .04), (.128, .045), (.138, .05), (.14, .056), (.14, .066), (.137, .07), (.137, .365), (.14, .369), (.14, .39), (.137, .394), (.143, .399), (.1445, .405), (.1445, .413), (.14, .418), (.122, .432), (.09, .445), (.05, .4545), (.028, .457), (.022, .46), (.02, .466)], steel, sides=40, crease=28)]
    made.append(lathe([(.02, .463), (.013, .47), (.0125, .478), (.02, .486), (.0245, .495), (.023, .504), (.014, .51), (0, .511)], BLACK, sides=18))
    made += [lathe([(.01, 0), (.013, .002), (.013, .012), (.009, .016)], RUBBER, (.115 * math.cos(a), 0, .115 * math.sin(a)), sides=10) for a in (math.tau * (k + .5) / 4 for k in range(4))]
    for s in (-1, 1):
        made += [box((.012, .03, .03), (s * .138, .315, 0), steel, r=.003), tube([(s * .138, .33, 0), (s * .168, .332, 0), (s * .176, .345, 0)], .005, steel, sides=8, smooth=3), tube([(s * .178, .338, -.045), (s * .18, .342, 0), (s * .178, .338, .045)], .0095, BLACK, sides=8, smooth=2)]
    # The glass that shows how much is left, in a guard.
    a = math.radians(38)
    out = Vector((math.sin(a), 0, math.cos(a)))
    spot = out * .151
    made += [lathe([(.0045, .1), (.0045, .34)], "#4a2814 r0.3", (spot.x, 0, spot.z), sides=8), lathe([(.0065, .1), (.0065, .34)], "#dfe9e4 r0.1 a0.25", (spot.x, 0, spot.z), sides=10)]
    for y in (.09, .335):
        made.append(lathe([(.009, 0), (.009, .016), (.006, .019)], steel, (spot.x, y, spot.z), sides=8))
        made.append(tube([tuple(out * .13 + Vector((0, y + .008, 0))), tuple(spot + Vector((0, y + .008, 0)))], .005, steel, sides=6))
    # The tap: a body from the drum, a spout down and a black lever.
    made += [lathe([(.022, 0), (.022, .004), (.012, .007), (.012, .075)], steel, (0, .098, .134), (90, 0, 0), sides=16), lathe([(.0085, .078), (.0095, .08), (.0115, .088), (.0135, .1), (.0135, .116), (.01, .121), (.006, .123)], steel, (0, 0, .215), sides=16)]
    made += place([lathe([(.0045, 0), (.0045, .01), (.008, .014), (.0095, .03), (.0085, .045), (0, .048)], BLACK, sides=10)], (0, .121, .215), (28, 0, 0))
    return made


def urn():
    made = table(1.2, .55, .8, CREAM)
    made += place(urn_body(), (-.2, .8, -.05), size=1.0)
    # A drip tray with a grid.
    made.append(place(loft([ring(.19, .13, .012, 0), ring(.2, .14, .014, .003), ring(.2, .14, .014, .014), ring(.19, .13, .012, .014), ring(.188, .128, .012, .009)], CHROME, True, True), (-.2, .8005, .165))[0])
    made += [box((.18, .0025, .004), (-.2, .8105, .11 + .012 * k), HOLE) for k in range(10)]
    return made


def cup():
    """A cup of waxed paper with a rolled lip."""
    return [lathe([(0, .004), (.0225, .004), (.0235, 0), (.0245, 0), (.0335, .078), (.0352, .0785), (.0362, .0803), (.0352, .0822), (.0335, .0818), (.0325, .079), (.0228, .008), (0, .0075)], "#ebe4d2 r0.5", sides=20, crease=50),
            lathe([(.02895, .036), (.0305, .049)], "#c9743a r0.5", sides=20), lathe([(.03085, .0515), (.0312, .0545)], "#3c8482 r0.5", sides=20)]


def lamp():
    """A desk lamp's foot and stem; and a shade of its own, because it lights."""
    foot = [lathe([(0, 0), (.078, 0), (.081, .003), (.081, .009), (.077, .014), (.055, .021), (.03, .026), (.018, .032), (.014, .042), (.009, .05), (.007, .06), (.007, .19), (.0105, .194), (.0105, .2), (.007, .204), (.007, .3), (.0165, .304), (.0165, .345), (.012, .35)], CHROME, sides=28, crease=30)]
    foot += [ball(.022, (0, .368, 0), "#f4ead0 r0.5", (1, 1.25, 1), 12, 8), tube([(.012, .33, .0), (.028, .326, .0), (.03, .31, 0), (.03, .235, 0)], .0011, BRASS, sides=4), ball(.0045, (.03, .231, 0), BRASS, sides=8, rows=5)]
    foot += [tube([(.0, .36, 0), (.05, .405, 0)], .0016, CHROME, sides=4), tube([(.0, .36, 0), (-.025, .405, .043)], .0016, CHROME, sides=4), tube([(.0, .36, 0), (-.025, .405, -.043)], .0016, CHROME, sides=4)]
    foot.append(tube([(0, .008, -.075), (0, .004, -.1), (.02, .004, -.14), (.06, .004, -.17)], .003, "#3b3026 r0.9", sides=6, smooth=3))
    outline = [(.047, .413), (.0505, .4185), (.0535, .4205), (.0555, .418), (.0575, .411), (.111, .298), (.1145, .292), (.1165, .2885), (.1145, .285), (.111, .2875), (.106, .296), (.053, .408)]
    shade_ = lathe(outline, "#ffffff r0.9", sides=36, crease=50)
    def pleat(p):
        r = math.hypot(p.x, p.z)
        if .297 < p.y < .412 and r > .01:
            wave = 1 + .012 * math.cos(math.atan2(p.z, p.x) * 18)
            return Vector((p.x * wave, p.y, p.z * wave))
        return p
    bend(shade_, pleat)
    return foot, [shade_]


def trays():
    """Two trays of bent wire, with paper in both."""
    made = []
    for y in (.006, .096):
        w, d = .13, .17
        loop = [(px, y + .028, pz) for px, pz in rounded(2 * w, 2 * d, .02, 0, 0, 3)]
        low = [(px, y, pz) for px, pz in rounded(2 * w - .012, 2 * d - .012, .016, 0, 0, 3)]
        made += [tube(loop + loop[:1], .0024, CHROME, sides=5, caps=False), tube(low + low[:1], .002, CHROME, sides=5, caps=False)]
        made += [tube([(-w, y + .028, z), (-w + .007, y, z), (w - .007, y, z), (w, y + .028, z)], .0014, CHROME, sides=4) for z in (-.14 + .035 * k for k in range(9))]
    made += [tube([(sx * .131, 0, z), (sx * .131, .124, z)], .0026, CHROME, sides=5) for sx in (-1, 1) for z in (-.13, .13)]
    pile = [(0, 0, 0, "#e4dac2 r0.9")]
    for i in range(6):
        made.append(box((.21, .0075, .29), (.002 * ((i * 7) % 3 - 1), .009 + i * .0079, .003 * ((i * 5) % 3 - 1)), ("#e4dac2 r0.9", "#ece4cf r0.9", "#d9c79c r0.9")[(i * 2) % 3], turn=(0, (i * 37) % 5 - 2, 0)))
    made += [box((.215, .012, .3), (.004, .099, .006), "#c9a468 r0.9", r=.001, steps=1, turn=(0, 3, 0)), box((.21, .004, .29), (-.004, .1115, 0), "#ece4cf r0.9", turn=(0, -2, 0)), box((.021, .003, .012), (-.05, .1152, -.13), CHROME, r=.001, steps=1, turn=(0, -2, 0))]
    return made


def pencils():
    """A leather cup with three pencils in it."""
    made = [lathe([(0, .004), (.034, .004), (.036, 0), (.0385, .003), (.039, .092), (.038, .0985), (.0365, .1), (.035, .0985), (.034, .09), (.033, .02), (0, .02)], "#7a4a30 r0.5", sides=24, crease=50), lathe([(.0393, .008), (.0393, .0105)], "#c9a06a r0.5", sides=24), lathe([(.0394, .0875), (.0394, .09)], "#c9a06a r0.5", sides=24)]
    for x, z, a, c, color in ((.01, .012, 8, -7, "#d29a2f r0.3"), (-.014, 0, -5, 9, "#2f5250 r0.3"), (0, -.014, -9, -3, "#a8362b r0.3")):
        tip = a > 0
        one = [lathe([(0, 0), (.0036, 0), (.0036, .148), (.0036, .1481)], color, sides=6, crease=20)]
        if tip: # One stands point up.
            one += [lathe([(.0036, .148), (.0014, .162)], "#dcb98a r0.9", sides=6, crease=70), lathe([(.0014, .162), (.0, .168)], "#2a2622 r0.5", sides=6)]
        else:
            one += [lathe([(.0038, .147), (.0039, .149), (.0038, .151), (.0039, .153), (.0038, .158)], BRASS, sides=10), lathe([(.0036, .158), (.0036, .166), (.0028, .1685), (0, .169)], "#d98a86 r0.9", sides=10)]
        made += place(one, (x, .02, z), (a, 0, c))
    return made


def rolodex():
    """The stand of a card file, and the wheel of cards that turns in it, about x."""
    stand = [loft([ring(.165, .13, .016, 0), ring(.17, .136, .018, .004), ring(.17, .136, .018, .012), ring(.158, .124, .014, .019)], BLACK)]
    for s in (-1, 1):
        outline = [(-.028, .012), (.028, .012), (.02, .03), (.011, .075), (.0095, .086), (.005, .0925), (0, .094), (-.005, .0925), (-.0095, .086), (-.011, .075), (-.02, .03)]
        stand.append(cut_out(outline, .008, BLACK, (s * .076, 0, 0), (0, 90, 0), r=.0018))
        stand.append(lathe([(.006, 0), (.006, .006), (.0165, .009), (.0185, .012), (.0185, .023), (.0165, .026), (.006, .0265), (0, .026)], BLACK, (s * .079, .08, 0), (0, 0, -90 * s), sides=20))
        stand += [box((.013, .0016, .0016), (s * .0965, .08 + .0185 * math.cos(q), .0185 * math.sin(q)), "#4a4238 r0.3", turn=(math.degrees(q), 0, 0)) for q in (math.tau * k / 16 for k in range(16))]
    wheel = [lathe([(.014, -.062), (.0165, -.06), (.0165, -.05), (.012, -.048), (.012, .048), (.0165, .05), (.0165, .06), (.014, .062)], BLACK, turn=(0, 0, 90), sides=20)]
    tabs = ("#c9743a r0.9", "#3c8482 r0.9", "#d9a441 r0.9", "#e2d6ba r0.9")
    for i in range(46):
        if i in (0, 1, 2, 45, 44):
            continue
        a = math.tau * i / 46
        w = .055
        card = [(-w, .015), (-.024, .015), (-.022, .02), (.022, .02), (.024, .015), (w, .015), (w, .071), (w - .004, .075), (-w + .004, .075), (-w, .071)]
        if i % 5 == 0:
            t = -.045 + .0225 * ((i // 5) % 4)
            card[7:9] = [(w - .004, .075), (t + .022, .075), (t + .02, .0815), (t, .0815), (t - .002, .075), (-w + .004, .075)] if t > -.04 else [(w - .004, .075), (-.023, .075), (-.025, .0815), (-.045, .0815), (-.047, .075), (-w + .004, .075)]
        color = tabs[(i // 5) % 4] if i % 5 == 0 else ("#ece4cf r0.9" if i % 2 else "#e2d8c0 r0.9")
        wheel.append(place(cut_out(card, .0006, color), (0, 0, 0), (math.degrees(a), 0, 0))[0])
    return stand, wheel


def console():
    """The desk that calls the numbers: a low case with a sloped back that holds two lit windows."""
    made = table(1.6, .7, .74, PUTTY)
    side = [(.2, .741), (.2, .772), (.196, .781), (.188, .786), (.1, .79), (-.05, .79), (-.105, .794), (-.128, .806), (-.1325, .82), (-.1325, .89), (-.137, .897), (-.145, .9), (-.176, .9), (-.184, .896), (-.187, .888), (-.187, .741)]
    made.append(loft([[(s * .31, y, z) for z, y in side] for s in (-1, 1)], SAGE, crease=28))
    for s in (-1, 1): # Cheeks that stand a little proud.
        big = [(z * 1.0 + (.003 if z > 0 else -.003), y + (.003 if y > .75 else 0)) for z, y in side]
        made.append(loft([[(s * x, y, z) for z, y in big] for x in (.309, .318)] + [[(s * .321, .815 + (y - .815) * .96, z * .98) for z, y in big]], "#5f6252 r0.5", crease=28))
    for x, w in ((-.12, .25), (.16, .11)):
        made.append(frame(w + .012, .096, [(0, 0), (.0015, .004), (.007, .004), (.0095, .0015)], CHROME, (x, .8375, -.1325), filled=False))
        made.append(box((w, .08, .002), (x, .797, -.1325), "#120d08 r0.3"))
    made.append(frame(.575, .056, [(0, 0), (.001, .0015), (.003, .0015), (.004, .0003)], "#5f6252 r0.5", (0, .7902, .1), (-90, 0, 0), True))
    def key(x, z, w, d, h, finish, base=.7905):
        return loft([ring(w, d, .004, base, x, z, 3), ring(w - .001, d - .001, .005, base + h * .7, x, z, 3), ring(w - .006, d - .006, .005, base + h, x, z, 3), ring(w - .014, d - .014, .004, base + h + .0002, x, z, 3)], finish)
    made += [key(-.245 + i * .07, .1, .05, .04, .0195, IVORY) for i in range(8)]
    made += [key(-.05 + i * .1, .01, .06, .05, .0218, (ORANGE, TEAL)[i]) for i in range(2)]
    made.append(loft([ring(.132, .092, .014, .79, .2, .01), ring(.132, .092, .014, .7935, .2, .01), ring(.124, .084, .012, .795, .2, .01)], CHROME))
    made.append(key(.2, .01, .12, .08, .0265, RED))
    made += [t for s in (-1, 1) for z in (.17, -.03) for t in screw((s * .292, .7885, z), CHROME, .003, (0, 0, 0), s * z * 900)]
    made.append(tube([(.1, .76, -.185), (.1, .755, -.215), (.16, .7435, -.25), (.24, .7435, -.33)], .0042, RUBBER, sides=6, smooth=4))
    return made


def eyes():
    """A machine for testing sight: a cast foot, a round column with a height wheel, and a head to lean into."""
    grey = "#7c7f6c r0.3"
    made = table(.9, .6, .86, CREAM)
    made.append(loft([ring(.2, .26, .03, .86, 0, .02), ring(.206, .266, .032, .866, 0, .02), ring(.206, .266, .032, .88, 0, .02), ring(.17, .22, .03, .897, 0, .015), ring(.12, .15, .035, .915, 0, .005), ring(.1, .115, .04, .95, 0, 0), ring(.094, .11, .042, 1.08, 0, 0), ring(.12, .14, .045, 1.125, 0, .005), ring(.16, .18, .045, 1.14, 0, .01)], grey, crease=45))
    made += [lathe([(.008, 0), (.008, .012), (.026, .015), (.028, .018), (.028, .03), (.026, .033), (0, .034)], BLACK, (s * .045, 1.03, 0), (0, 0, -90 * s), sides=20) for s in (-1, 1)]
    head = [face(.2, .1, .035, -.115, 0, 1.22, 5), face(.25, .125, .045, -.105, 0, 1.22, 5), face(.3, .148, .055, -.07, 0, 1.22, 5), face(.335, .16, .06, -.02, 0, 1.22, 5), face(.34, .163, .06, .06, 0, 1.22, 5), face(.32, .15, .055, .108, 0, 1.22, 5), face(.29, .13, .05, .13, 0, 1.22, 5), face(.26, .11, .045, .1375, 0, 1.22, 5)]
    made.append(loft(head, grey, crease=50))
    made.append(tube([(x * 1.003, y, .02) for x, y in rounded(.341, .163, .06, 0, 1.22, 5)] + [(.341 / 2, 1.22 + .0215, .02)], .0016, BLACK, sides=4, caps=False))
    for s in (-1, 1): # Eyepieces with soft cups.
        made.append(lathe([(.0265, 0), (.0265, .012), (.0235, .014), (.0235, .02), (.0285, .023), (.031, .034), (.0325, .0425), (.0305, .0435), (.0265, .036), (.018, .024), (.018, .012)], BLACK, (s * .05, 1.21, .133), (90, 0, 0), sides=24, crease=45))
        made.append(lathe([(.019, .0), (0, .0025)], "#1c2a30 r0.3", (s * .05, 1.21, .1475), (90, 0, 0), sides=18))
        made.append(lathe([(.01, 0), (.01, .01), (.021, .012), (.0225, .015), (.0225, .025), (.02, .028), (0, .0285)], BLACK, (s * .168, 1.21, .02), (0, 0, -90 * s), sides=20))
    made.append(tube([(-.09, 1.285, .13), (-.06, 1.295, .152), (0, 1.298, .16), (.06, 1.295, .152), (.09, 1.285, .13)], .0115, "#3b3026 r0.5", sides=8, smooth=4)) # A brow rest.
    made.append(frame(.09, .022, [(0, 0), (.001, .001), (.002, .001), (.0025, .0002)], CHROME, (0, .908, .115), (-35, 0, 0), True))
    return made


def beads_table():
    """The play table that the wires stand on: round legs, a rim, and a plate where each wire ends."""
    made = [loft([ring(.94, .64, .05, .405), ring(.95, .65, .055, .41), ring(.95, .65, .055, .441), ring(.944, .644, .052, .4475), ring(.93, .63, .046, .45)], "#c69a5e r0.5")]
    for x in (-.38, .38):
        for z in (-.24, .24):
            made.append(lathe([(.017, 0), (.0215, .003), (.0215, .02), (.019, .024), (.024, .2), (.0265, .36), (.0265, .385), (.031, .388), (.031, .405)], TEAL, (x, 0, z), sides=18, crease=35))
    made += [box((.7, .035, .02), (0, .372, z), "#a87f4a r0.5", r=.004, steps=1) for z in (-.24, .24)] + [box((.02, .035, .42), (x, .372, 0), "#a87f4a r0.5", r=.004, steps=1) for x in (-.38, .38)]
    ends = [(-.36, -.18), (.36, -.08), (-.33, .02), (.32, .08), (-.36, .2), (.35, .2)]
    made += [lathe([(.013, 0), (.013, .002), (.0075, .006), (.0045, .0065)], ("#b8452e r0.3", "#2f6f6c r0.3", "#d9a441 r0.3")[i // 2], (x, .45, z), sides=14) for i, (x, z) in enumerate(ends)]
    return made


def camera():
    """A studio camera on its column: a painted case, a hood, a big lens with rings and a flash over it."""
    grey = "#7c7f6c r0.5"
    made = [lathe([(0, 0), (.196, 0), (.2, .004), (.2, .014), (.194, .02), (.16, .031), (.1, .044), (.06, .054), (.045, .066), (.034, .08), (.034, .7), (.043, .704), (.043, .73), (.034, .735), (.026, .74), (.026, 1.235), (.04, 1.24), (.04, 1.262), (.06, 1.27), (.075, 1.29), (.075, 1.3)], CHROME, sides=32, crease=30)]
    made.append(tube([(.034, .717, 0), (.075, .717, 0)], .006, CHROME, sides=8))
    made.append(lathe([(.009, 0), (.013, .004), (.013, .022), (.009, .026), (0, .0265)], BLACK, (.07, .717, 0), (0, 0, -90), sides=12))
    made.append(loft([face(.27, .21, .02, -.15, 0, 1.42), face(.292, .232, .024, -.145, 0, 1.42), face(.3, .24, .026, -.13, 0, 1.42), face(.3, .24, .026, .135, 0, 1.42), face(.292, .232, .024, .147, 0, 1.42), face(.28, .22, .02, .15, 0, 1.42)], grey))
    made += [tube([(s * .15, y, z) for z, y in ((-.11, 1.335), (.11, 1.335), (.11, 1.505), (-.11, 1.505), (-.11, 1.335))], .0022, "#5f6252 r0.5", sides=4) for s in (-1, 1)]
    made.append(tube([(-.153, 1.47, -.06), (-.175, 1.475, -.06), (-.175, 1.475, .06), (-.153, 1.47, .06)], .0065, BLACK, sides=8, smooth=3))
    # The lens, at the height that the photographs are taken from.
    made.append(lathe([(.075, 0), (.075, .006), (.066, .009), (.058, .011), (.058, .03), (.061, .032), (.061, .046), (.058, .048), (.054, .05), (.054, .062), (.059, .064), (.059, .078), (.055, .082), (.049, .082), (.046, .076), (.042, .06)], BLACK, (0, 1.42, .148), (90, 0, 0), sides=36, crease=30))
    made += [place(box((.004, .014, .003), (0, .0585, .187), "#4a4238 r0.3", r=.0008, steps=1), (0, 1.42, 0), (0, 0, k * 15))[0] for k in range(24)]
    made.append(lathe([(.0445, .058), (.034, .068), (.02, .0735), (0, .0755)], "#26324a r0.3", (0, 1.42, .148), (90, 0, 0), sides=28))
    made.append(lathe([(.0165, 0), (.0165, .003), (.0135, .006), (.0135, .003)], CHROME, (.09, 1.49, .15), (90, 0, 0), sides=16))
    # The flash, a dish behind ribbed glass, and the card on it.
    made.append(loft([face(.22, .1, .02, .03, 0, 1.62), face(.25, .13, .022, .05, 0, 1.62), face(.258, .138, .024, .058, 0, 1.62), face(.258, .138, .024, .088, 0, 1.62), face(.25, .13, .02, .096, 0, 1.62)], BLACK))
    made.append(box((.24, .12, .012), (0, 1.56, .0985), "#f2ecd8 r0.3 g0.2", r=.004))
    made += [lathe([(.014, 0), (.014, .03)], CHROME, (0, 1.54, .04), sides=12)]
    return made


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        ledge()
        place(pen(), (.24, 1.0757, .14), (0, 28, 0))
        see(folder + "/ledge.png", (.8, 1.7, 1.3), (.1, .9, 0), (700, 600), 45)
        see(folder + "/ledge_near.png", (.3, 1.3, .5), (.12, 1.07, .05), (600, 400), 50)
        start()
        table(1.5, .75, .96, CREAM)
        place(stamp_rack(), (0, .96, -.16))
        for i in range(5):
            place(rubber_stamp(), (-.28 + i * .13, 1.01, -.16))
        for x, z, c in ((.42, .06, "#7a2a22 r0.9"), (.54, .06, "#22386a r0.9"), (.48, .2, "#2f5230 r0.9")):
            place(ink_pad(c), (x, .96, z))
        see(folder + "/stamps.png", (.5, 1.5, .8), (.05, .98, 0), (700, 500), 45)
        start()
        urn()
        place(cup(), (.2, .8, .02))
        see(folder + "/urn.png", (.45, 1.35, 1.2), (-.05, .95, 0), (700, 600), 50)
        start()
        foot, top = lamp()
        place(trays(), (.35, 0, 0))
        place(pencils(), (.12, 0, .1))
        stand, wheel = rolodex()
        place(stand, (.7, 0, 0))
        place(wheel, (.7, .08, 0))
        see(folder + "/small.png", (.5, .45, .95), (.33, .12, 0), (900, 600), 40)
        start()
        console()
        place(eyes(), (1.6, 0, 0))
        see(folder + "/machines.png", (1.1, 1.7, 1.6), (.8, .95, 0), (900, 600), 35)
        see(folder + "/console_near.png", (0, 1.2, .42), (0, .81, -.02), (700, 500), 40)
        start()
        beads_table()
        place(camera(), (1.3, 0, 0))
        see(folder + "/camera.png", (1.75, 1.7, 1.2), (1.2, 1.3, 0), (700, 600), 50)
    for name, make in {"ledge": ledge, "stamp_table": lambda: table(1.5, .75, .96, CREAM) + [print_board((1.44, .055, .016), (0, .9595, -.35), r=.003)] + place(stamp_rack(), (0, .96, -.16)) + place(ink_pad("#7a2a22 r0.9"), (.42, .96, .06)) + place(ink_pad("#22386a r0.9"), (.54, .96, .06)) + place(ink_pad("#2f5230 r0.9"), (.48, .96, .2)),
                       "low_table": lambda: table(1.1, .6, .42, WOOD), "urn": urn, "trays": trays, "pencils": pencils, "console": console, "eyes": eyes, "beads": beads_table, "camera": camera,
                       "desk": lambda: table(1.5, .75, .75, PUTTY) + drawers(.5, 0, .73, .6)}.items():
        start()
        export(name, {name: make()})
    start()
    export("ledge/pen", {"pen": pen()}, dark=None)
    start()
    export("stamp_table/stamp", {"stamp": rubber_stamp()})
    start()
    export("urn/cup", {"cup": cup()}, dark=None)
    start()
    foot, top = lamp()
    export("lamp", {"foot": foot})
    start()
    foot, top = lamp()
    for one in foot:
        bpy.data.objects.remove(one)
    export("lamp/shade", {"shade": top}, dark=None)
    start()
    stand, wheel = rolodex()
    export("rolodex", {"stand": stand, "wheel": wheel})
