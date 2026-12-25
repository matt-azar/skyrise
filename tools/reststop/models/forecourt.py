#!/usr/bin/env python3
"""What stands on the rest stop's forecourt. Run with Blender's Python: [DIR to draw into] [names]."""
from parts import *

GLOW = "#eef8ff r0.4 g3.4"


def canopy():
    """Stands at y = 0 between the pumps. The two faces that carry the name are flat, at z = 2.6 and -2.6."""
    steel, island = [], []
    edge = rounded(11.5, 5.2, .30, steps=5)
    field = lambda *section: section
    steel += [ring(edge, field((-.16, 4.352), (-.05, 4.345), (0, 4.36), (.012, 4.375), (.012, 4.40), (-.004, 4.405)), CHROME)]
    steel += [ring(edge, field((-.004, 4.405), (.014, 4.41), (.020, 4.43), (.020, 4.475), (.014, 4.495), (-.004, 4.50)), "#129490 r0.4 g0.5")]
    steel += [ring(edge, field((-.004, 4.50), (-.004, 4.875)), WHITE)]
    steel += [ring(edge, field((-.004, 4.875), (.014, 4.88), (.018, 4.895), (.018, 4.925), (.014, 4.94), (-.004, 4.945)), "#c8561c r0.4 g0.35")]
    steel += [ring(edge, field((-.004, 4.945), (.012, 4.95), (.012, 4.985), (0, 4.995), (-.16, 4.995), (-.18, 4.90)), WHITE)]
    # Seams between the sheets of the fascia.
    steel += [box((.006, .37, .003), (x, 4.503, q * 2.5965), "#9aa3a1 r0.35 m0.2") for x in (-4.6, -1.55, 1.55, 4.6) for q in (1, -1)]
    # The ceiling is folded sheet: flat pans with a rib between.
    pan = []
    for i in range(28):
        x = -5.6 + i * .4
        pan += [(x, 4.362), (x + .345, 4.362), (x + .355, 4.342), (x + .39, 4.342)]
    pan.append((5.6, 4.362))
    steel += [profile(pan, 5.0, "#b9c2c3 r0.55", turn=(0, 90, 0), smooth=10)]
    steel += [solid([(x, 4.93, z) for x, z in rounded(11.3, 5.0, .25, steps=3)], [tuple(range(16))], DULL, close=False)]
    # Three long lights on each side, in frames that hang a little lower.
    glow = []
    for x in (-3.3, 0, 3.3):
        for z in (-1.1, 1.1):
            steel += [ring([(x + a, z + c) for a, c in rounded(3.08, .42, .05, steps=2)], [(-.040, 4.298), (-.032, 4.288), (.0, 4.288), (.012, 4.30), (.012, 4.36)], WHITE)]
            glow += [box((3.0, .03, .34), (x, 4.296, z), GLOW, r=.012, steps=1)]
            steel += [box((.02, .022, .36), (x + d, 4.286, z), WHITE) for d in (-.75, 0, .75)]
    # The columns: square tube with round corners, a plate at the foot and a sleeve against bumpers.
    for x in (-3.5, 3.5):
        steel += [cut_out(rounded(.28, .28, .05, steps=3), 4.2, WHITE, (x, 2.25, 0), (90, 0, 0))]
        steel += [cut_out(rounded(.44, .44, .06, steps=2), .02, STEEL, (x, .16, 0), (90, 0, 0), .004)]
        steel += bolts([(x + a, .17, c) for a in (-.17, .17) for c in (-.17, .17)], radius=.016, height=.016)
        steel += [ring([(x + a, c) for a, c in rounded(.28, .28, .05, steps=3)], [(0, .17), (.022, .175), (.026, .19), (.026, .72), (.022, .74), (0, .75)], ORANGE)]
        steel += [ring([(x + a, c) for a, c in rounded(.28, .28, .05, steps=3)], [(0, 4.18), (.05, 4.21), (.06, 4.25), (.06, 4.345)], WHITE)]
        steel += [tube([(x + .10, .75, .158), (x + .10, 4.2, .158)], .012, STEEL, sides=6)]
        steel += [box((.05, .012, .03), (x + .10, y, .150), STEEL) for y in (1.4, 2.6, 3.8)]
    # The island: concrete behind a rolled steel edge.
    curb = rounded(8.2, 1.1, .22, steps=5)
    island += [solid([(x, .148, z) for x, z in curb], [tuple(reversed(range(len(curb))))], CONCRETE, close=False)]
    island += [ring(curb, [(-.06, .1485), (-.045, .154), (-.022, .152), (-.004, .138), (.002, .115), (.002, -.02)], "#b28f26 r0.35 m0.2")]
    # Yellow that shoes and tires have rubbed.
    tint(island[-1], lambda at, color: color * (.62 + .38 * min(1, max(0, .5 + 1.4 * noise.noise(at * 2.3)))))
    island += [box((8.0, .004, .010), (0, .146, z), "#5a5f60 r0.55") for z in (0,)]
    shade(steel, reach=.10, strength=.4, rays=8)
    return {"Canopy": steel + glow, "Island": island}


def neon():
    """The motel's sign. The tubes are made by neon.gd, 0.2 in front of the middle on both sides."""
    out = []
    for w, h, y, face, corner in ((3.1, 1.72, 6.38, "#0b3636 r0.55", .16), (2.2, .62, 5.01, "#10181a r0.55", .12)):
        out += [cut_out(rounded(w, h, corner, 0, y, steps=5), .27, face)]
        for q in (1, -1): # A raised edge, and a bead inside it.
            out += [frame(w + .05, h + .05, .035, .05, STEEL, (0, y, q * .150), (0, 0, 0), corner + .02, .006, 5)]
            out += [frame(w - .10, h - .10, .010, .012, TEAL if h > 1 else ORANGE, (0, y, q * .137), (0, 0, 0), corner - .02, 0, 4)]
            out += screws([(sx * (w / 2 - .03), y + sy * (h / 2 - .16), q * .176) for sx in (-1, 1) for sy in (-1, 0, 1)], radius=.010, turn=(90 * q, 0, 0))
    # A box for the transformer, and the pipe between the two signs.
    out += [box((.86, .20, .20), (0, 5.31, 0), DARK, r=.012, steps=1)]
    out += [box((.60, .010, .206), (0, 5.36 + i * .03, 0), BLACK) for i in range(4)]
    # The poles, capped, on plates bolted to the footing.
    for x in (-1.25, 1.25):
        out += [lathe([(.060, .16), (.060, 7.32), (.068, 7.325), (.068, 7.36), (.045, 7.385), (0, 7.395)], STEEL, (x, 0, 0), sides=16)]
        out += [lathe([(.085, .16), (.062, .24)], STEEL, (x, 0, 0), sides=16), cut_out(rounded(.30, .30, .02, steps=1), .018, DULL, (x, .169, 0), (90, 0, 0))]
        out += bolts([(x + a, .176, c) for a in (-.11, .11) for c in (-.11, .11)], radius=.015, height=.018)
        for y in (4.76, 5.26, 5.70, 7.06): # Straps round the poles.
            out += [lathe([(.060, 0), (.070, .003), (.070, .040), (.060, .043)], DULL, (x, y, 0), sides=12)]
    out += [tube([(-1.25, 4.62, 0), (1.25, 4.62, 0)], .028, STEEL, sides=8)]
    out += [limb([(-1.17, .5, .05), (-1.17, 4.4, .05), (-1.05, 4.66, .05), (-.75, 4.72, .05)], [.013] * 4, DULL, sides=6), box((.16, .24, .09), (-1.14, 1.3, .085), DULL, r=.008, steps=1), box((.17, .010, .095), (-1.14, 1.53, .085), DULL)]
    foot = [box((2.9, .18, .5), (0, -.02, 0), CONCRETE, r=.02, steps=1)]
    return {"Frame": shade(out, reach=.08, strength=.45, rays=8) + foot}


def lamp_post():
    """A road lamp with a cobra's head, over (0, 4.96, .95)."""
    out = [lathe([(.125, .30), (.125, .32), (.095, .335), (.082, .36), (.075, .42), (.072, .9), (.060, 3.0), (.048, 4.98), (.052, 5.0), (.052, 5.05), (.03, 5.075), (0, 5.08)], STEEL, sides=16)]
    out += bolts([(.105 * math.cos(a), .32, .105 * math.sin(a)) for a in (.785, 2.356, 3.927, 5.498)], radius=.014, height=.018)
    out += [cut_out(rounded(.085, .16, .02, steps=2), .012, DULL, (0, .72, .072), (0, 0, 0), .003)] + screws([(0, .775, .079), (0, .665, .079)])
    out += [tube([(0, 4.86, .03), (0, 5.02, .22), (0, 5.075, .45), (0, 5.08, .72)], .026, STEEL, sides=10, smooth=5)]
    out += [lathe([(.062, 0), (.066, .01), (.066, .09), (.062, .10)], DULL, (0, 4.86, 0), sides=14)]
    # The head: a long shell that swells over the bulb.
    shape = [(.66, .034, .034, 5.078), (.74, .044, .042, 5.078), (.82, .095, .060, 5.072), (.92, .138, .078, 5.068), (1.03, .148, .082, 5.064), (1.13, .130, .070, 5.058), (1.20, .080, .044, 5.050), (1.225, .02, .012, 5.044)]
    points, faces = [], []
    n = 14
    for z, w, up, y in shape:
        for k in range(n):
            a = math.pi * k / (n - 1)
            points.append((w * math.cos(a), y + up * math.sin(a), z))
        points += [(-w * .94, y - .035 * min(1, w / .1), z), (w * .94, y - .035 * min(1, w / .1), z)]
    m = n + 2
    faces = [(i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k) for i in range(len(shape) - 1) for k in range(m)]
    faces += [tuple(range(m)), tuple(range(len(points) - m, len(points)))]
    out += [solid(points, faces, "#59605f r0.35 m0.8", smooth=45)]
    glow = [lathe([(0, -.075), (.055, -.068), (.095, -.045), (.112, -.012), (.115, 0)], "#ffb060 r0.4 g6", (0, 5.028, .985), sides=20)]
    out += [lathe([(.128, -.004), (.128, .010), (.112, .012)], DULL, (0, 5.024, .985), sides=20)]
    foot = [lathe([(.17, -.05), (.17, .28), (.155, .30), (0, .30)], CONCRETE, sides=20)]
    return {"Post": shade(out, reach=.08, strength=.4, rays=8) + foot + glow}


def booth():
    """The telephone booth. Its door is two leaves of `Leaf`, folded by booth_door.gd."""
    out, glass = [], []
    base = [box((1.02, .06, 1.02), (0, 0, 0), CONCRETE, r=.012, steps=1)]
    floor = [box((.92, .008, .92), (0, .058, 0), "#3a4244 r0.55")]
    floor += [box((.90, .003, .012), (0, .066, z), "#262c2e r0.55") for z in [-.42 + i * .07 for i in range(13)]]
    # Posts of folded aluminum, with a groove down two faces.
    for x in (-.475, .475):
        for z in (-.475, .475):
            out += [cut_out(rounded(.056, .056, .010, steps=1), 2.21, STEEL, (x, 1.165, z), (90, 0, 0))]
            sx, sz = math.copysign(.0285, x), math.copysign(.0285, z)
            out += [box((.004, 2.15, .010), (x + sx, .09, z), DARK), box((.010, 2.15, .004), (x, .09, z + sz), DARK)]
    def side(at, turn):
        """One wall: a painted panel below, glass in a rubber edge, and bars between."""
        made = [box((.90, .05, .036), (0, .07, 0), STEEL, r=.004, steps=1), box((.90, .045, .036), (0, .69, 0), STEEL, r=.004, steps=1), box((.90, .055, .036), (0, 2.195, 0), STEEL, r=.004, steps=1)]
        made += [box((.90, .035, .032), (0, 1.44, 0), STEEL, r=.004, steps=1)]
        made += [box((.90, .57, .014), (0, .12, 0), TEAL)]
        made += [frame(.80, .47, .012, .020, DEEP, (0, .405, 0), corner=.03, r=0, steps=2)]
        for low, high in ((.735, 1.44), (1.475, 2.195)):
            made += [frame(.90, high - low, .010, .020, BLACK, (0, (low + high) / 2, 0), corner=.004, r=0, steps=1)]
        moved(made, at, turn)
        glass.extend(moved([box((.89, .70, .006), (0, .735, 0), "#8fa8a8 r0.05 a0.07"), box((.89, .715, .006), (0, 1.478, 0), "#8fa8a8 r0.05 a0.07")], at, turn))
        return made
    out += side((0, 0, -.475), (0, 0, 0)) + side((-.475, 0, 0), (0, 90, 0)) + side((.475, 0, 0), (0, 90, 0))
    out += [box((.90, .05, .036), (0, 2.20, .475), STEEL, r=.004, steps=1)]
    # The roof: a lit band between two lips, and a cap that sheds rain.
    edge = rounded(1.02, 1.02, .06, steps=3)
    out += [ring(edge, [(-.06, 2.25), (.015, 2.25), (.025, 2.262), (.025, 2.335), (.015, 2.35), (-.012, 2.352)], STEEL)]
    lit = [ring(edge, [(-.012, 2.352), (-.004, 2.36), (-.004, 2.525), (-.012, 2.533)], "#dff0ee r0.4 g1.1")]
    out += [box((.012, .175, .012), (x, 2.355, z), STEEL) for x in (-.49, .49) for z in (-.49, .49)]
    out += [ring(edge, [(-.012, 2.533), (.020, 2.535), (.030, 2.548), (.030, 2.572), (.016, 2.588), (-.20, 2.612), (-.45, 2.620), (-.51, 2.621)], TEAL)]
    out += [box((.94, .015, .94), (0, 2.246, 0), "#c9d2d0 r0.55")]
    lit += [lathe([(0, -.030), (.11, -.028), (.17, -.014), (.18, 0)], "#e8f6f4 r0.4 g2.2", (0, 2.244, 0), sides=24)]
    out += [lathe([(.178, 0), (.195, -.006), (.20, 0)], CHROME, (0, 2.244, 0), sides=24)]
    # The shelf for the book, on a bent bracket.
    out += [box((.35, .020, .34), (.28, .935, -.27), STEEL, r=.008, steps=1), box((.35, .045, .008), (.28, .912, -.104), STEEL, r=.003, steps=1)]
    out += [limb([(.38, .73, -.44), (.38, .82, -.40), (.38, .925, -.22)], [.010] * 3, DULL, sides=6)]
    # The rail the door runs in.
    out += [box((.88, .016, .04), (0, .062, .462), STEEL, r=.003, steps=1)]
    shade(out + floor, reach=.08, strength=.45, rays=8)
    # A leaf is .42 wide with its hinge at x = 0, and stands from .08 to 2.08.
    w = .42
    leaf = [box((.030, 2.0, .026), (x, .08, 0), STEEL, r=.005, steps=1) for x in (.015, w - .015)]
    leaf += [box((w - .05, h, .022), (w / 2, y, 0), STEEL, r=.003, steps=1) for y, h in ((.08, .06), (.70, .05), (2.02, .06))]
    leaf += [box((w - .05, .57, .010), (w / 2, .135, 0), TEAL), frame(w - .13, .47, .010, .016, DEEP, (w / 2, .415, 0), corner=.02, r=0, steps=1)]
    leaf += [frame(w - .056, 1.27, .008, .016, BLACK, (w / 2, 1.385, 0), corner=.004, r=0, steps=1)]
    leaf += [lathe([(.011, 0), (.011, .07)], DULL, (0, y, .008), sides=8) for y in (.25, 1.05, 1.85)]
    leaf += [tube([(w - .055, .98, .012), (w - .055, .98, .045), (w - .055, 1.16, .045), (w - .055, 1.16, .012)], .006, CHROME, sides=6)]
    pane = [box((w - .06, 1.26, .005), (w / 2, .755, 0), "#8fa8a8 r0.05 a0.07")]
    return {"Booth": out + floor + base + lit, "Glass": glass, "Leaf": leaf + pane}


def payphone():
    """Hangs at z = -.08. payphone.gd puts numbers on the keys and words in the window."""
    out = [panel(.44, .66, .012, STEEL, (0, 1.33, -.070), corner=.03, r=.003)]
    out += [frame(.42, .64, .006, .004, DULL, (0, 1.33, -.063), corner=.026, r=0)]
    # The case: a money box below and the works above, with a lip between.
    out += [box((.31, .205, .165), (0, 1.015, .010), "#1b2123 r0.35 m0.2", r=.018, steps=2)]
    out += [box((.33, .403, .185), (0, 1.210, .022), "#1b2123 r0.35 m0.2", r=.022, steps=2)]
    out += [panel(.290, .365, .012, STEEL, (0, 1.4115, .114), corner=.018, r=.004)] # The face plate above.
    # The face plate stands behind the keys, which car the script's numbers at z = .1375.
    out += [panel(.135, .160, .010, "#0c0f10 r0.35 m0.2", (.057, 1.303, .116), corner=.012, r=.002)]
    for i in range(12):
        out += [box((.029, .027, .014), (.02 + (i % 3) * .036, 1.3415 - (i // 3) * .034, .1295), "#cdd4d4 r0.35 m0.2", r=.0045, steps=2)]
    # The window, the slot for quarters and its funnel, and the button that gives them back.
    out += [frame(.150, .052, .008, .018, CHROME, (.056, 1.420, .122), corner=.010, r=.003), panel(.138, .040, .006, "#120a06 r0.35 m0.2", (.056, 1.420, .122), corner=.006, r=0)]
    out += [panel(.075, .062, .010, CHROME, (.095, 1.512, .120), corner=.010, r=.003), box((.032, .004, .006), (.095, 1.510, .1245), BLACK), box((.004, .030, .012), (.112, 1.497, .1245), CHROME, r=.0015, steps=1)]
    out += [lathe([(.012, 0), (.012, .008), (.009, .011), (0, .012)], CHROME, (.030, 1.512, .118), (90, 0, 0), sides=14)]
    # The cradle: a cup below, two horns above that the handset hangs between.
    out += [box((.066, .024, .040), (-.108, 1.450, .116), CHROME, r=.007, steps=1)]
    for x in (-.153, -.107):
        out += [limb([(x, 1.386, .108), (x, 1.386, .132), (x, 1.398, .150), (x, 1.410, .152)], [.0075, .0070, .0065, .005], CHROME, sides=8)]
    out += [box((.064, .030, .020), (-.13, 1.172, .108), CHROME, r=.008, steps=1), limb([(-.13, 1.182, .116), (-.13, 1.176, .146), (-.13, 1.190, .160)], [.024, .023, .020], CHROME, sides=10, flat=1.0)]
    # The box for returned coins, with its hinged door, and the lock on the vault.
    out += [frame(.100, .080, .010, .022, CHROME, (.075, 1.085, .096), corner=.012, r=.003), panel(.082, .062, .008, STEEL, (.075, 1.085, .094), corner=.008, r=0), box((.05, .010, .010), (.075, 1.056, .098), CHROME, r=.003, steps=1)]
    out += [lathe([(.018, 0), (.018, .006), (.013, .010), (0, .010)], CHROME, (-.045, 1.085, .092), (90, 0, 0), sides=16), box((.003, .010, .003), (-.045, 1.080, .101), BLACK)]
    out += [lathe([(.012, 0), (.014, .004), (.010, .018), (.008, .020)], STEEL, (-.12, 1.100, .092), (90, 0, 0), sides=10)] # Where the cord comes out.
    out += screws([(sx * .20, 1.33 + sy * .305, -.062) for sx in (-1, 1) for sy in (-1, 1)], radius=.007)
    shade(out, reach=.04, strength=.5, rays=12)
    # The handset, upright around its middle, with its ear and mouth to the wall.
    black = "#0e1213 r0.35 m0.2"
    hand = [limb([(0, -.095, .008), (0, -.078, .020), (0, -.045, .030), (0, 0, .033), (0, .045, .030), (0, .078, .020), (0, .095, .008)], [.017, .0165, .0145, .0140, .0145, .0165, .017], black, sides=12, flat=1.15)]
    for y, tilt in ((.085, -72), (-.085, -108)):
        hand += [lathe([(.012, -.014), (.023, -.010), (.0265, .004), (.0265, .018), (.024, .021), (.021, .019), (0, .017)], black, (0, y, .008), (tilt, 0, 0), sides=18)]
    hand += [lathe([(.007, 0), (.009, .003), (.009, .016), (.006, .020)], CHROME, (0, -.118, .008), sides=10)]
    shade(hand, reach=.03, strength=.5, rays=12)
    return {"Phone": out, "Handset": hand}


def mailbox():
    """The flap's place is (0, 1.17, .215), hinged at its top."""
    blue = "#0e6e6c r0.35 m0.2"
    dark = "#0a5553 r0.35 m0.2"
    side = [(-.205, .30), (.205, .30), (.205, 1.165)] + [(.205 * math.cos(a), 1.165 + .165 * math.sin(a)) for a in [math.pi * i / 14 for i in range(1, 14)]] + [(-.205, 1.165)]
    out = [profile(side, .42, blue, closed=True, smooth=30)]
    for x in (-.2175, .2175): # The ends overlap the round shell with a rolled edge.
        grown = [(z * 1.045, .315 + (y - .315) * 1.012) for z, y in side]
        out += [profile(grown, .022, blue, (x, 0, 0), closed=True, smooth=30)]
    out += [box((.445, .035, .420), (0, .292, 0), dark, r=.008, steps=1)]
    # The collection door, with a hinge below it and a lock.
    out += [frame(.360, .52, .006, .004, "#073f3e r0.55", (0, .66, .2045), corner=.016, r=0, steps=2), panel(.344, .504, .008, blue, (0, .66, .205), corner=.014, r=.003, steps=2)]
    out += [lathe([(.009, 0), (.009, .30)], dark, (-.15, .398, .209), (0, 0, -90), sides=8), lathe([(.016, 0), (.016, .008), (.012, .012), (0, .012)], CHROME, (.13, .645, .208), (90, 0, 0), sides=14)]
    out += [frame(.20, .10, .005, .005, STEEL, (0, .748, .2115), corner=.008, r=0, steps=1)]
    # A hood over the mouth.
    out += [solid([(x, y, z) for x in (-.19, .19) for y, z in ((1.178, .205), (1.196, .236), (1.202, .230), (1.215, .195))], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (0, 3, 2, 1), (4, 5, 6, 7)], blue)]
    out += [frame(.385, .150, .010, .010, dark, (0, 1.107, .207), corner=.012, r=0, steps=2), panel(.366, .131, .004, BLACK, (0, 1.107, .2055), corner=.008, r=0, steps=1)]
    # Four legs of folded steel, bolted to the ground.
    for x in (-.185, .185):
        for z in (-.165, .165):
            sx, sz = math.copysign(1, x), math.copysign(1, z)
            out += [box((.045, .30, .006), (x, 0, z + sz * .020), blue), box((.006, .30, .045), (x + sx * .020, 0, z), blue), box((.075, .008, .075), (x, 0, z), dark)]
            out += bolts([(x - sx * .010, .008, z - sz * .010)], radius=.010)
    shade(out, reach=.07, strength=.5, rays=10)
    flap = [panel(.352, .122, .010, blue, (0, -.064, .003), corner=.010, r=.003, steps=2), lathe([(.007, 0), (.007, .33)], dark, (-.165, -.004, .002), (0, 0, -90), sides=8)]
    flap += [tube([(-.09, -.094, .007), (-.09, -.098, .034), (.09, -.098, .034), (.09, -.094, .007)], .0075, CHROME, sides=8, smooth=3)]
    return {"Box": out, "Flap": flap}


def picnic_table():
    """Planks on two trestles. The places of the tops and seats are those the props' data makes solid."""
    out = []
    tones = ["#8a6038", "#7f5732", "#93683e", "#86592f", "#8d643c"]
    for i in range(5):
        out += [board((1.9 - .012 * (i % 2), .042, .148), (.004 * (i % 3), .728, -.312 + i * .156), tones[i], i)]
    for q in (-1, 1):
        for k in range(2):
            out += [board((1.9 - .010 * k, .042, .138), (0, .438, q * (.608 + k * .146)), tones[(k + q + 3) % 5], 7 + k + q)]
    for n, x in enumerate((-.7, .7)):
        out += [board((.045, .092, 1.60), (x, .345, 0), "#6e4a2a", 11 + n), board((.045, .092, .74), (x, .635, 0), "#6e4a2a", 13 + n)]
        for q in (-1, 1): # Legs on the outer face of the beams.
            lean = math.degrees(math.atan2(.46, .70))
            leg = board((.042, .86, .092), (x + math.copysign(.044, x), -.03, q * .475), "#6a4628", 15 + n * 2 + q, turn=(-q * lean, 0, 0))
            # Cut the feet level with the ground.
            for v in leg.data.vertices:
                world = leg.matrix_world @ v.co
                if world.z < .004:
                    world.z = 0
                    v.co = leg.matrix_world.inverted() @ world
            out += [leg]
            out += bolts([(x + math.copysign(.065, x), y, q * z) for y, z in ((.400, .455), (.668, .285))], DULL, radius=.012, height=.010, turn=(0, 0, -90 if x > 0 else 90))
    out += [board((1.36, .042, .088), (0, .55, 0), "#6a4628", 21)]
    for x in (-.7, .7): # Heads of the bolts through the planks.
        out += screws([(x, .7700, -.312 + i * .156 + d) for i in range(5) for d in (-.035, .035)], DULL, .007, (0, 0, 0))
        out += screws([(x, .4800, q * (.608 + k * .146)) for q in (-1, 1) for k in range(2)], DULL, .008, (0, 0, 0))
    return {"Table": shade(out, reach=.10, strength=.5, rays=10)}


def guardrail():
    """Two meters of road rail that join end to end. It faces +Z."""
    wave = [(.0, .755), (.012, .762), (.020, .752), (.028, .735), (.075, .712), (.083, .700), (.083, .680), (.075, .668), (.020, .630), (.012, .618), (.012, .592), (.020, .580), (.075, .542), (.083, .530), (.083, .510), (.075, .498), (.028, .475), (.020, .458), (.012, .448), (.0, .455)]
    zinc = "#8f999b r0.35 m0.8"
    out = [profile([(z + .012, y) for z, y in wave], 2.0, zinc, smooth=50)]
    out += [profile([(z + .0155, y) for z, y in wave[2:-2]], .32, zinc, smooth=50)] # The lap.
    out += bolts([(x, y, .101) for x in (-.11, .11) for y in (.695, .515)] + [(0, .605, .030)], zinc, .013, .010, (90, 0, 0))
    # The post is an I of rolled steel, with a block between it and the rail.
    out += [box((.10, .76, .008), (0, 0, z), "#5d6769 r0.35 m0.8") for z in (-.150, -.045)] + [box((.007, .76, .10), (0, 0, -.0975), "#5d6769 r0.35 m0.8")]
    out += [wood(box((.13, .33, .056), (0, .44, -.012), "#ffffff", r=.004, steps=1), "#5a4a3a", 3, along=3)]
    out += [panel(.075, .095, .006, "#4a5254 r0.55", (0, .605, .046), corner=.008, r=0, steps=1), panel(.058, .070, .006, "#ff8a30 r0.3 g0.8", (0, .605, .050), corner=.006, r=0, steps=1)]
    return {"Rail": shade(out, reach=.08, strength=.45, rays=8)}


def wheel_stop():
    out = [profile([(-.080, -.02), (.080, -.02), (.080, .035), (.055, .112), (.045, .12), (-.045, .12), (-.055, .112), (-.080, .035)], 1.66, CONCRETE, closed=True, smooth=20)]
    out += [lathe([(.016, 0), (.016, .008), (0, .009)], "#6a4a38 r0.55", (x, .118, 0), sides=8) for x in (-.6, .6)]
    out += [box((.10, .003, .070), (x, .1195, 0), "#c9a43c r0.55") for x in (-.76, .76)]
    return {"Stop": out}


def post():
    """Holds up the gallery: a square post with a plate at both ends."""
    out = [cut_out(rounded(.09, .09, .010, steps=1), 3.74, WHITE, (0, 1.875, 0), (90, 0, 0))]
    out += [box((.17, .012, .17), (0, 0, 0), DULL, r=.003, steps=1), box((.20, .012, .20), (0, 3.735, 0), WHITE), box((.116, .16, .116), (0, .012, 0), "#b9c1bf r0.35 m0.2", r=.006, steps=1)]
    out += bolts([(a, .012, c) for a in (-.068, .068) for c in (-.068, .068)], radius=.009, height=.010)
    for q in (1, -1): # Brackets along the beam.
        out += [solid([(q * x, y, z) for z in (-.008, .008) for x, y in ((.045, 3.50), (.045, 3.735), (.22, 3.735))], [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], WHITE)]
    return {"Post": shade(out, reach=.06, strength=.4, rays=8)}


def planter():
    """A cast trough of box shrubs, clipped round."""
    out = [ring(rounded(1.02, .28, .04, steps=2), [(-.02, .0), (.0, .0), (.008, .03), (.022, .24), (.036, .25), (.040, .262), (.040, .310), (.034, .318), (-.004, .320), (-.012, .310), (-.012, .27)], CONCRETE)]
    soil = sheet((1.02, .28), "#1c1812 r0.8", (0, .285, 0), parts=(10, 4))
    out += [rumple(soil, .03, .07)]
    dice = __import__("random").Random(5)
    points, faces, greens = [], [], []
    core = []
    for i in range(4):
        cx, cy, cz = -.36 + .24 * i, .40 + .02 * (i % 2), .008 * (-1) ** i
        rx, ry, rz = .150, .150 + .012 * (i % 2), .140
        core += [lathe([(0, -ry * .85), (rx * .6, -ry * .6), (rx * .80, 0), (rx * .69, ry * .40), (rx * .40, ry * .69), (0, ry * .80)], "#2c4c34 r0.8", (cx, cy, cz), sides=10)]
        for k in range(300):
            z = 1 - 2 * (k + .5) / 300
            a = k * 2.399963
            out_ = Vector((math.cos(a) * math.sqrt(1 - z * z), z, math.sin(a) * math.sqrt(1 - z * z)))
            if out_.y < -.75:
                continue
            swell = 1 + .10 * noise.noise(out_ * 2.2 + Vector((i * 9, 0, 0))) + dice.uniform(-.13, .03)
            at = Vector((cx + out_.x * rx * swell, cy + out_.y * ry * swell, cz + out_.z * rz * swell))
            tip = (out_ + Vector((dice.uniform(-.8, .8), dice.uniform(-.3, .9), dice.uniform(-.8, .8)))).normalized()
            wide = tip.cross(out_ + Vector((.01, .02, .03))).normalized()
            if wide.cross(tip).dot(out_) < 0:  # Only one side of a leaf is drawn.
                wide = -wide
            long, half = dice.uniform(.028, .044), dice.uniform(.011, .016)
            first = len(points)
            points += [at, at + tip * long * .5 + wide * half, at + tip * long, at + tip * long * .5 - wide * half]
            faces += [(first, first + 1, first + 2, first + 3)]
            greens.append(dice.uniform(.55, 1.25) * (.55 + .45 * max(0, out_.y + .4)))
    leaves = solid(points, faces, "#4a7a4e r0.55", smooth=180, close=False)
    layer = leaves.data.color_attributes["Color"]
    for face, shade_ in zip(leaves.data.polygons, greens):
        for c in face.loop_indices:
            base = layer.data[c].color
            layer.data[c].color = (base[0] * shade_ * (1.15 if shade_ > 1 else 1), base[1] * shade_, base[2] * shade_, 1)
    return {"Planter": out + core + [leaves]}


def wall_lamp():
    """A light beside a door: a jar of ribbed glass in a cast collar."""
    out = [panel(.125, .175, .014, DARK, (0, .080, .004), corner=.022, r=.004), limb([(0, .150, .005), (0, .175, .035), (0, .180, .075), (0, .168, .100)], [.016, .015, .015, .018], DARK, sides=10)]
    out += [lathe([(.062, .118), (.066, .122), (.064, .140), (.046, .160), (.022, .172), (0, .174)], DARK, (0, 0, .100), sides=20)]
    out += screws([(0, .012, .010), (0, .100, .010)], radius=.006)
    glass = [lathe([(0, -.020), (.030, -.018), (.056, -.004), (.068, .030), (.070, .070), (.062, .105), (.054, .122)], "#ffe2b0 r0.4 g2.4", (0, 0, .100), sides=20)]
    out += [tube([(.074 * math.cos(a), .120, .100 + .074 * math.sin(a)), (.080 * math.cos(a), .050, .100 + .080 * math.sin(a)), (.060 * math.cos(a), -.018, .100 + .060 * math.sin(a)), (0, -.032, .100)], .0035, DARK, sides=5, smooth=2) for a in (0, math.pi / 2, math.pi, -math.pi / 2)]
    out += [lathe([(.078, .062), (.084, .062), (.084, .069), (.078, .069), (.078, .062)], DARK, (0, 0, .100), sides=20)]
    return {"Lamp": out + glass}


def bollard():
    """A low light on the grass."""
    out = [lathe([(.075, 0), (.075, .015), (.055, .022), (.052, .54), (.060, .548), (.060, .558)], DARK, sides=18)]
    out += [lathe([(.046, .558), (.048, .64)], "#ffd8a0 r0.4 g2", sides=18)]
    out += [lathe([(.050, y), (.064, y - .004), (.064, y), (.050, y + .004)], DARK, sides=18) for y in (.578, .598, .618)]
    out += [lathe([(.050, .636), (.068, .638), (.068, .652), (.060, .672), (.035, .690), (0, .696)], DARK, sides=18)]
    out += bolts([(.064 * math.cos(a), .015, .064 * math.sin(a)) for a in (.8, 2.9, 5.0)], radius=.006, height=.006)
    return {"Light": out}


VIEWS = {
    "canopy": [((9, 2.2, 8), (0, 3.6, 0), 32), ((5.4, .8, 1.8), (3.0, .3, 0), 40), ((2, 1.7, 2.4), (3.4, 4.3, 0), 30)], "neon": [((3.5, 4, 7), (0, 5.2, 0), 45), ((2.6, 1.3, 2), (1.1, .3, 0), 45)],
    "lamp_post": [((1.6, 4.4, 2.2), (0, 5.0, .6), 55), ((1, .9, 1), (0, .5, 0), 40)], "booth": [((1.8, 1.7, 2.6), (0, 1.35, 0), 36), ((.3, 1.6, .7), (.1, 1.2, -.4), 24)], "payphone": [((.25, 1.5, .75), (0, 1.32, 0), 40), ((.5, 1.4, .3), (0, 1.3, .05), 40)],
    "mailbox": [((.9, 1.5, 1.5), (0, .7, 0), 38), ((.3, 1.3, .7), (0, 1.0, .1), 38)], "picnic_table": [((1.6, 1.5, 2.0), (0, .45, 0), 40), ((.9, 1.1, .9), (.5, .6, .2), 40)], "guardrail": [((1.0, 1.1, 1.6), (0, .5, 0), 40), ((-1, .9, -1), (0, .5, 0), 40)],
    "wheel_stop": [((1, .7, 1), (0, .05, 0), 45)], "post": [((.6, .6, .6), (0, .1, 0), 40), ((.8, 3.2, .8), (0, 3.6, 0), 40)], "planter": [((.7, .9, 1.0), (0, .3, 0), 40), ((.2, .6, .5), (.1, .4, 0), 40)], "wall_lamp": [((.3, .25, .5), (0, .07, .05), 45)], "bollard": [((.4, .8, .5), (0, .5, 0), 45)],
}

if __name__ == "__main__":
    still = {n: (globals()[n], True) for n in VIEWS}
    run(still, VIEWS)
