#!/usr/bin/env python3
"""The fittings of the rest stop's store and its machines. Run with Blender's Python: [DIR to draw into] [names]."""
from parts import *

FORMICA = "#12605e r0.35 m0.2"
CASE = "#c4ccce r0.35 m0.2"
MOLD = "#8a908c r0.55"
GLASS = "#8fa8a8 r0.05 a0.06"


def _top(wide, deep, y, tall, color):
    """A counter's top with a rolled front and a ribbed metal edge."""
    out = [box((wide, tall, deep), (0, y, 0), color, r=.010, steps=2)]
    out += [ring(rounded(wide, deep, .012, steps=1), [(-.001, y + .008), (.004, y + .010), (.004, y + .018), (.002, y + .020), (.002, y + .024), (.004, y + .026), (.004, y + .034), (-.001, y + .036)], CHROME)]
    return out


def counter():
    out = _top(2.82, .69, .92, .048, FORMICA)
    out += [box((2.76, .10, .56), (0, 0, 0), BLACK), box((2.79, .82, .60), (0, .10, 0), WHITE)]
    for q in (1, -1): # Panels between bright strips, an orange band, and a rubber kick strip.
        turn, z = (0, 0 if q > 0 else 180, 0), .300 * q
        for i in range(4):
            out += [panel(.672, .425, .010, WHITE, (-1.0425 + i * .695, .325, z), turn, .006, .003, 1), panel(.672, .210, .010, WHITE, (-1.0425 + i * .695, .795, z), turn, .006, .003, 1)]
        out += [box((.012, .80, .014), (-1.39 + i * .695, .11, z), STEEL, r=.003, steps=1) for i in range(5)]
        out += [profile([(.300, .550), (.311, .553), (.314, .565), (.314, .655), (.311, .667), (.300, .670)], 2.79, ORANGE, turn=turn)]
        out += [profile([(.300, y), (.316, y + .003), (.316, y + .011), (.300, y + .014)], 2.79, CHROME, turn=turn) for y in (.541, .665)]
    for q in (1, -1):
        out += [box((.012, .80, .58), (q * 1.395, .11, 0), WHITE, r=.003, steps=1), box((.014, .120, .604), (q * 1.396, .55, 0), ORANGE, r=.004, steps=1)]
    return {"Counter": shade(out, reach=.08, strength=.5, rays=8)}


def coffee_counter():
    out = _top(2.82, .67, .88, .038, CREAM)
    out += [box((2.80, .10, .02), (0, .918, -.325), CREAM, r=.006, steps=1)] # Against the wall.
    out += [box((2.76, .10, .54), (0, 0, -.02), BLACK), box((2.79, .78, .59), (0, .10, -.01), DEEP)]
    for i in range(4):
        x = -1.0425 + i * .695
        out += [panel(.672, .555, .016, "#0f6a68 r0.35 m0.2", (x, .395, .288), corner=.006, r=.004, steps=1), panel(.672, .165, .016, "#0f6a68 r0.35 m0.2", (x, .775, .288), corner=.006, r=.004, steps=1)]
        out += [tube([(x - .05, .775, .295), (x - .05, .775, .322), (x + .05, .775, .322), (x + .05, .775, .295)], .005, CHROME, sides=6)]
        side = .29 if i % 2 == 0 else -.29
        out += [tube([(x + side, .57, .295), (x + side, .57, .322), (x + side, .47, .322), (x + side, .47, .295)], .005, CHROME, sides=6)]
        out += [box((.010, .05, .006), (x - math.copysign(.338, side), y, .294), STEEL) for y in (.16, .60)]
    return {"Counter": shade(out, reach=.08, strength=.5, rays=8)}


def till():
    """An electronic register of about 1976. The drawer's front hangs from (0, .055, 0) by itself."""
    shell, cream = "#8f958f r0.55", "#b4b9b0 r0.55"
    out = [box((.42, .108, .405), (0, 0, -.006), shell, r=.010, steps=2)]
    out += [frame(.40, .102, .008, .006, "#5c625e r0.55", (0, .055, .197), corner=.008, r=0, steps=1)]
    # The body slopes up to the display.
    side = [(-.195, .108), (.190, .108), (.192, .125), (.060, .182), (.030, .190), (.010, .235), (-.150, .250), (-.190, .235)]
    out += [bevel(profile(side, .405, cream, closed=True, smooth=20), .006, 1)]
    # The keyboard, in a dark well that leans back.
    tilt = math.degrees(math.atan2(.057, .132))
    slope = lambda t, up=0: (.182 + .057 * -t + up * math.cos(math.radians(tilt)), .060 + .132 * t + up * math.sin(math.radians(tilt)))
    y, z = slope(.5, .001)
    out += [box((.345, .006, .112), (-.010, y - .003, z), "#1c2123 r0.55", r=.002, turn=(tilt, 0, 0), steps=1)]
    keys = {(3, 0): ORANGE, (3, 1): ORANGE, (3, 2): "#2f6f9a r0.35 m0.2", (4, 0): "#c9b23c r0.35 m0.2"}
    for row in range(4):
        y, z = slope(.17 + row * .22, .004)
        for i in range(8):
            if i in (4,):
                continue
            col = i if i < 4 else i - 1
            tone = "#d9d6c8 r0.55" if i < 4 else (ORANGE.replace("r0.35 m0.2", "r0.55") if i == 7 else "#6d8a88 r0.55")
            if i == 7 and row in (2, 3) and row == 3:
                continue
            out += [box((.027, .011, .021 if not (i == 7 and row == 2) else .050), (-.158 + i * .043, y, z + (.0145 if i == 7 and row == 2 else 0)), tone, r=.003, turn=(tilt, 0, 0), steps=1)]
    # A printer with its strip of paper, and the lock.
    out += [box((.085, .030, .10), (.135, .238, -.085), shell, r=.006, steps=1), box((.060, .004, .010), (.135, .267, -.080), BLACK)]
    paper = sheet((.048, .075), "#ece9dc r0.55", (.135, .2705, -.080), parts=(2, 10))
    out += [bend(paper, lambda at: Vector((at.x, (at.z + .0375) * (1.0 - (at.z + .0375) * 3.0), -((at.z + .0375) ** 2) * 7.0)))]
    out += [lathe([(.012, 0), (.012, .006), (.009, .008), (0, .008)], CHROME, (.175, .150, .137), (tilt, 0, 0), sides=14)]
    # The display stands on a neck and can be read from both sides.
    out += [box((.10, .06, .05), (0, .238, -.055), shell, r=.006, steps=1), box((.315, .105, .075), (0, .288, -.032), shell, r=.012, steps=2)]
    out += [panel(.285, .078, .004, "#0a1210 r0.35 m0.2", (0, .340, .0055), corner=.006, r=0, steps=1), frame(.295, .088, .006, .006, "#4e5450 r0.55", (0, .340, .0065), corner=.009, r=0, steps=2)]
    out += [panel(.285, .078, .004, "#0a1210 r0.35 m0.2", (0, .340, -.070), corner=.006, r=0, steps=1)]
    out += [box((.02, .012, .02), (sx * .19, -.004, sz * .17), BLACK) for sx in (-1, 1) for sz in (-1, 1)]
    shade(out, reach=.04, strength=.5, rays=10)
    # Around (0, .055, 0): a front with a lip, and the tray with its coins and notes.
    drawer = [panel(.386, .090, .014, "#3a4143 r0.55", (0, 0, .206), corner=.006, r=.003, steps=1), lathe([(.010, 0), (.010, .004), (0, .005)], CHROME, (.14, .012, .213), (90, 0, 0), sides=12)]
    drawer += [box((.35, .004, .34), (0, -.036, .025), BLACK)] + [box((.004, .055, .34), (x, -.036, .025), BLACK) for x in (-.175, -.105, -.035, .035, .105, .175)] + [box((.35, .045, .004), (0, -.036, z), BLACK) for z in (-.145, .115)]
    drawer += [box((.060, .012, .15), (x, -.030, .02), tone, r=.002, steps=1) for x, tone in ((-.14, "#8fa088 r0.55"), (-.07, "#97a68c r0.55"), (0, "#88987f r0.55"), (.07, "#93a389 r0.55"))]
    drawer += [lathe([(.022, 0), (.022, .010), (0, .012)], tone, (x, -.031, .155), sides=12) for x, tone in ((-.14, DULL), (-.07, DULL), (0, DULL), (.07, "#9a5c34 r0.35 m0.8"))]
    return {"Till": out, "Drawer": drawer}


def cctv():
    """A small monitor. Its picture is .36 by .27 around (0, .21, .182)."""
    shell = "#b9b7a8 r0.55"
    out = [bevel(profile([(.150, .022), (.150, .400), (-.02, .400), (-.165, .350), (-.170, .075), (-.10, .022)], .45, shell, closed=True, smooth=20), .012, 2)]
    out += [cut_out(rounded(.462, .388, .024, steps=3), .052, shell, (0, .211, .164), r=.006, holes=[rounded(.352, .264, .034, 0, -.001, steps=4)])]
    out += [frame(.372, .284, .011, .012, "#1a1d1d r0.55", (0, .210, .1865), corner=.042, r=.003, steps=4)]
    out += [box((.36, .272, .004), (0, .074, .160), BLACK)]
    for i, x in enumerate((.05, .09, .13)):
        out += [lathe([(.012, 0), (.012, .004), (.0085, .006), (.0075, .016), (0, .017)], DARK, (x, .043, .190), (90, 0, 0), sides=12)]
    out += [lathe([(.011, 0), (.011, .010), (0, .011)], CHROME, (.175, .043, .190), (90, 0, 0), sides=12), box((.05, .010, .003), (-.165, .038, .1895), CHROME)]
    out += [box((.30, .004, .010), (0, .4005 - max(0, i - 2) * .0, .05 - i * .024), BLACK) for i in range(3)] # Slits on top.
    out += [box((.006, .20, .010), (q * .226, .13, -.10 + i * .022), BLACK) for q in (-1, 1) for i in range(6)]
    out += [box((.05, .024, .05), (sx * .17, 0, sz * .11), BLACK, r=.006, steps=1) for sx in (-1, 1) for sz in (-1, 1)]
    out += [tube([(.12, .10, -.165), (.12, .05, -.20), (.13, .006, -.23), (.20, .006, -.29)], .004, BLACK, sides=6, smooth=3)]
    return {"Monitor": shade(out, reach=.04, strength=.45, rays=10)}


def shelf():
    """An island of shelves, open to both sides. The tops of the shelves are at .22, .58 and .94."""
    out = [box((2.16, .14, .70), (0, 0, 0), "#4a5254 r0.55"), box((2.20, .055, .77), (0, .105, 0), CASE, r=.004, steps=1)]
    back = "#dfe4e0 r0.35 m0.2"
    out += [box((2.16, 1.24, .020), (0, .16, 0), back)]
    for q in (1, -1): # Rows of holes, as dark dots.
        for y in (.36, .46, .72, .82, 1.08, 1.18, 1.28):
            out += [profile([(.0106 * q, y), (.0106 * q, y + .006)], 2.10, "#aeb6b2 r0.35 m0.2")]
    for x in (-1.09, 0, 1.09): # Slotted uprights with feet.
        out += [box((.030, 1.40, .050), (x, .03, 0), CASE, r=.004, steps=1)]
        for q in (1, -1):
            out += [box((.006, .012, .002), (x, .30 + k * .075, q * .0252), BLACK) for k in range(14)]
    for x in (-1.09, 1.09):
        for q in (1, -1):
            out += [solid([(x + d, y, q * z) for d in (-.008, .008) for z, y in ((.02, .10), (.385, .10), (.385, .165), (.02, .22))], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], CASE)]
    out += [box((2.22, .030, .070), (0, 1.405, 0), "#12807e r0.35 m0.2", r=.008, steps=1)]
    for y in (.22, .58, .94):
        for q in (1, -1):
            turn = (0, 0 if q > 0 else 180, 0)
            # A pressed tray with a rail for prices along its front.
            out += [box((2.17, .018, .345), (0, y - .0185, q * .195), CASE, r=.003, steps=1)]
            out += [profile([(.366, y - .040), (.372, y - .042), (.374, y - .038), (.374, y - .006), (.371, y + .004), (.366, y + .006)], 2.17, "#12807e r0.35 m0.2", turn=turn)]
            out += [profile([(.3745, y - .033), (.3765, y - .032), (.3765, y - .008), (.3745, y - .007)], 2.15, "#d5d8cc r0.35 m0.2", turn=turn)]
            if y > .3:
                for x in (-1.075, -.012, .012, 1.075):
                    out += [solid([(x + d, yy, q * z) for d in (-.0025, .0025) for z, yy in ((.02, y - .10), (.02, y - .019), (.34, y - .019), (.34, y - .032))], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], CASE)]
    return {"Shelf": shade(out, reach=.12, strength=.55, rays=8)}


def cooler():
    """The wall of drinks. Its shelves are at .30, .68, 1.06 and 1.44. A `Door` turns around its left edge."""
    out = [box((2.50, .13, .60), (0, 0, -.02), BLACK), box((2.50, .045, .66), (0, .115, 0), STEEL, r=.006, steps=1)]
    out += [box((2.10, .006, .004), (0, .030 + i * .018, .281), "#2a3032 r0.55") for i in range(5)]
    out += [box((.055, 2.05, .655), (q * 1.2225, .155, 0), CASE, r=.006, steps=1) for q in (-1, 1)]
    out += [box((2.40, 1.80, .02), (0, .16, -.315), "#e6eeec r0.35 m0.2"), box((2.40, .02, .60), (0, 1.955, 0), "#e6eeec r0.35 m0.2"), box((2.40, .012, .58), (0, .155, 0), "#c2cbca r0.35 m0.2")]
    # Ribs down the inner walls, and the posts that the doors shut against.
    out += [box((.010, 1.78, .012), (q * 1.190, .165, -.26 + i * .07), "#cdd6d5 r0.35 m0.2") for q in (-1, 1) for i in range(7)]
    for x in (-.4, .4):
        out += [box((.036, 1.80, .050), (x, .16, .275), STEEL, r=.005, steps=1), box((.022, 1.76, .006), (x, .18, .302), BLACK)]
    out += [box((2.40, .040, .05), (0, .158, .275), STEEL, r=.004, steps=1), box((2.40, .040, .05), (0, 1.935, .275), STEEL, r=.004, steps=1)]
    # Wire shelves: bars across, carried by three rods.
    for y in (.30, .68, 1.06, 1.44):
        for x0 in (-.8, 0, .8):
            out += [box((.004, .004, .40), (x0 - .36 + i * .048, y - .0045, .02), "#cfd6d6 r0.35 m0.8") for i in range(16)]
        out += [box((2.36, .007, .007), (0, y - .012, z), "#cfd6d6 r0.35 m0.8") for z in (-.17, .02, .215)]
        out += [box((2.36, .022, .004), (0, y - .016, .220), WHITE)] # Where the prices go.
    # The lit header, rounded forward.
    head = [profile([(.300, 1.975), (.335, 1.985), (.348, 2.02), (.350, 2.09), (.346, 2.16), (.330, 2.195), (.300, 2.205)], 2.46, "#129490 r0.4 g0.4")]
    out += [box((2.50, .035, .66), (0, 2.180, -.005), CASE, r=.006, steps=1), box((2.50, .030, .66), (0, 1.965, -.005), STEEL, r=.006, steps=1)]
    out += [box((.024, .235, .690), (q * 1.243, 1.970, .012), STEEL, r=.006, steps=1) for q in (-1, 1)]
    light = [lathe([(.013, 0), (.013, 2.30)], "#f2fbff r0.4 g3", (1.15, 1.925, .225), (0, 0, 90), sides=8)]
    out += [box((.03, .035, .035), (q * 1.165, 1.908, .225), WHITE, r=.004, steps=1) for q in (-1, 1)]
    shade(out, reach=.07, strength=.4, rays=8)
    # A door, from its hinge at x = 0 and around its middle: .76 wide, 1.76 tall.
    door = [frame(.760, 1.76, .046, .036, "#c3cbcc r0.35 m0.8", (.38, 0, 0), corner=.012, r=.004, steps=2)]
    door += [frame(.672, 1.672, .010, .030, BLACK, (.38, 0, 0), corner=.006, r=0, steps=1), frame(.735, 1.735, .018, .012, "#3a4142 r0.55", (.38, 0, -.022), corner=.010, r=0, steps=1)]
    door += [limb([(.722, .23, .018), (.722, .23, .046), (.722, .20, .058), (.722, -.20, .058), (.722, -.23, .046), (.722, -.23, .018)], [.010, .010, .011, .011, .010, .010], "#20262a r0.55", sides=8, flat=1.2)]
    door += [lathe([(.010, 0), (.010, .05)], DULL, (.004, y, .010), sides=8) for y in (-.86, .81)]
    return {"Case": out + head + light, "Door": door, "Pane": [box((.665, 1.665, .008), (.38, -.8325, 0), GLASS)]}


def coffee():
    """A brewer with two plates. The jugs stand at (-.13, .2, .06) and (.13, .2, .06)."""
    out = [box((.60, .058, .37), (0, .006, -.005), STEEL, r=.008, steps=2)]
    out += [box((.03, .012, .03), (x, -.004, z), BLACK) for x in (-.26, .26) for z in (-.15, .15)]
    for x in (-.13, .13): # Hot plates with rims.
        out += [lathe([(.098, .060), (.098, .072), (.092, .078), (0, .078)], DARK, (x, 0, .06), sides=24)]
    # The jugs' heat shields raise them to .2, as cans do on a stand.
        out += [lathe([(.080, .078), (.078, .188), (.086, .196), (.086, .199), (0, .199)], STEEL, (x, 0, .06), sides=24)]
    out += [box((.60, .545, .125), (0, .055, -.1975), STEEL, r=.012, steps=2)]
    out += [bevel(profile([(-.150, .470), (.080, .470), (.095, .485), (.095, .560), (.075, .592), (-.150, .600)], .60, STEEL, closed=True, smooth=20), .006, 1)]
    out += [box((.585, .060, .010), (0, .497, .092), "#8a4a20 r0.55", r=.003, steps=1)] # Wood grain, as they had.
    for x in (-.13, .13): # The baskets that hold the grounds.
        out += [lathe([(.012, .372), (.030, .380), (.066, .400), (.074, .415), (.076, .468)], BLACK, (x, 0, .035), sides=20), limb([(x, .435, .10), (x, .432, .145), (x, .425, .165)], [.013, .012, .009], BLACK, sides=8, flat=1.5)]
        out += [box((.026, .018, .010), (x + .07, .515, .096), BLACK, r=.003, steps=1), lathe([(.010, 0), (.010, .005), (0, .006)], "#d8d2c0 r0.35 m0.2", (x - .11, .526, .097), (90, 0, 0), sides=12)]
    lamp = [lathe([(.008, 0), (.007, .004), (0, .006)], "#ff6a28 r0.4 g3", (-.20, .526, .097), (90, 0, 0), sides=10)]
    out += [box((.44, .006, .16), (0, .600, -.06), DULL, r=.002, steps=1)]
    shade(out, reach=.06, strength=.5, rays=10)
    nodes = {"Brewer": out + lamp}
    for name, tone in (("Black", "#181a1a r0.55"), ("Orange", "#d8661c r0.55")):
        glass = lathe([(0, .002), (.060, 0), (.072, .006), (.080, .030), (.078, .060), (.062, .092), (.052, .106), (.052, .122), (.057, .132)], "#c8dce0 r0.05 a0.25", sides=24)
        for v in glass.data.vertices: # A lip to pour from, on the far side from the handle.
            if v.co.z > .118 and v.co.y > .02:
                v.co.y += (v.co.y - .02) * .55
        drink = lathe([(0, .004), (.060, .004), (.070, .010), (.0775, .032), (.076, .046), (0, .0465)], "#1c0c06 r0.35 m0.2", sides=20)
        rest = [lathe([(.0535, .098), (.0575, .100), (.0575, .122), (.0535, .124)], tone, sides=20), lathe([(.050, .124), (.050, .134), (.030, .139), (0, .140)], tone, sides=20), lathe([(.010, .139), (.012, .146), (.009, .152), (0, .153)], tone, sides=10)]
        rest += [limb([(0, .112, .055), (0, .122, .090), (0, .116, .112), (0, .086, .121), (0, .046, .114), (0, .026, .100)], [.009, .0105, .0105, .0105, .0095, .006], tone, sides=8, flat=1.35)]
        nodes["Jug" + name] = [drink] + rest + [glass]
    return nodes


def cup():
    """A paper cup, and a stack of them upside down is `Stack`."""
    def one(at=(0, 0, 0), turn=(0, 0, 0), inside=True):
        made = [lathe([(.024, .004), (.0255, 0), (.0275, .002), (.0315, .040), (.0355, .083), (.0375, .0835), (.0378, .0862), (.0355, .0870)] + ([(.0342, .083), (.0262, .008), (0, .007)] if inside else []), "#e6ece8 r0.55", at, turn, sides=20)]
        def band(place, c):
            y = place.y - at[1] if inside else at[1] - place.y
            return Vector(kit._linear("#128a88")) if .030 < y < .060 else c
        return made, band
    whole, band = one()
    # The printed band, wrapped just outside the paper.
    wrap = [lathe([(.0307, .030), (.0338, .062)], "#128a88 r0.55", sides=20), lathe([(.0341, .065), (.0345, .069)], "#c8561c r0.55", sides=20)]
    stack = []
    for i in range(9):
        stack += [lathe([(.0378, .0), (.0378, .003), (.0358, .004), (.0350, .013)], "#e6ece8 r0.55", (0, i * .013, 0), sides=20)]
    stack += [lathe([(.0350, .117), (.0275, .198), (.0255, .200), (.024, .196), (0, .196)], "#e6ece8 r0.55", sides=20), lathe([(.0345, .131), (.0312, .163)], "#128a88 r0.55", sides=20)]
    return {"Cup": whole + wrap, "Coffee": [lathe([(.0325, 0), (0, .0005)], "#1c0c06 r0.35 m0.2", sides=20)], "Stack": stack}


def roller():
    """A grill of rollers, whose axles are at y = .2 from z = -.16 to .16. roller.gd turns them."""
    out = [box((.66, .118, .44), (0, .006, 0), STEEL, r=.010, steps=2)] + [box((.04, .012, .04), (x, -.004, z), BLACK) for x in (-.28, .28) for z in (-.17, .17)]
    for x in (-.315, .315): # The cheeks that hold the rollers, curved toward the front.
        out += [cut_out([(-.215, .11), (.215, .11), (.215, .25), (.195, .30), (.08, .60), (.05, .625), (-.19, .625), (-.215, .60)], .022, STEEL, (x, 0, 0), (0, -90, 0), .003)]
    out += [box((.61, .010, .40), (0, .123, 0), "#5a3a26 r0.55")] # The drip tray, which has seen use.
    out += [panel(.20, .055, .008, DARK, (-.17, .066, .221), corner=.006, r=.002, steps=1)]
    for x in (-.215, -.125):
        out += [lathe([(.016, 0), (.016, .004), (.012, .006), (.011, .018), (0, .019)], BLACK, (x, .066, .224), (90, 0, 0), sides=14), box((.002, .010, .002), (x, .068, .2435), "#e8ece8 r0.55")]
    out += [box((.16, .008, .014), (.17, .062, .226), CHROME, r=.002, steps=1)] # The tray's pull.
    glow = [lathe([(.005, 0), (.004, .003), (0, .004)], "#ff6a28 r0.4 g3", (-.17, .083, .225), (90, 0, 0), sides=8)]
    out += [bevel(profile([(-.215, .600), (.060, .600), (.078, .612), (.075, .636), (.050, .648), (-.215, .648)], .66, "#c8561c r0.35 m0.2", closed=True, smooth=20), .004, 1)]
    glow += [lathe([(.006, 0), (.006, .56)], "#ffd090 r0.4 g3", (.28, .585, .03), (0, 0, 90), sides=8)]
    out += [box((.60, .012, .040), (0, .590, .03), STEEL)]
    glass = [solid([(x, y, z) for x in (-.300, .300) for z, y in ((.198, .300), (.140, .450), (.084, .598))], [(0, 1, 4, 3), (1, 2, 5, 4)], GLASS), box((.60, .335, .005), (0, .265, -.212), GLASS)]
    out += [tube([(-.30, .300, .198), (.30, .300, .198)], .005, CHROME, sides=6)]
    shade(out, reach=.06, strength=.5, rays=10)
    # One roller, along x around its middle, with a seam to show it turning.
    bar = [lathe([(0, -.280), (.0045, -.280), (.0045, -.272), (.0135, -.271), (.0145, -.268), (.0145, .268), (.0135, .271), (.0045, .272), (.0045, .280), (0, .280)], "#c4c9c9 r0.35 m0.8", turn=(0, 0, 90), sides=12)]
    bar += [box((.50, .0006, .0025), (0, .0141, 0), "#6e6258 r0.35 m0.8")]
    return {"Grill": out + glow, "Glass": glass, "Bar": bar}


def postcards():
    """A wire rack against the wall. The cards stand at y = 1.42, 1.25, 1.06 and .89, .18 apart."""
    wire = "#b4bcbd r0.35 m0.8"
    out = [lathe([(.20, 0), (.20, .010), (.19, .018), (.03, .034), (.022, .05), (.016, .07), (.016, 1.62), (.020, 1.625), (.020, 1.64), (0, 1.648)], DARK, (0, 0, -.02), sides=20)]
    out += [tube([(x, .70, .020), (x, 1.50, .020)], .003, wire, sides=5) for x in (-.187, 0, .187)]
    out += [tube([(-.187, y, .020), (.187, y, .020)], .003, wire, sides=5) for y in (.70, 1.17, 1.50)]
    out += [tube([(-.10, y, -.004), (.10, y, -.004)], .005, wire, sides=5) for y in (.80, 1.36)]
    for y in (1.42, 1.25, 1.06, .89):
        for x in (-.09, .09): # A pocket: bent feet, a floor and a lip.
            for dx in (-.055, .055):
                out += [tube([(x + dx, y + .062, .024), (x + dx, y - .056, .026), (x + dx, y - .056, .068), (x + dx, y - .028, .072)], .0018, wire, sides=4)]
            out += [tube([(x - .076, y - .028, .072), (x + .076, y - .028, .072)], .0018, wire, sides=4), tube([(x - .076, y - .056, .050), (x + .076, y - .056, .050)], .0018, wire, sides=4)]
    out += [panel(.40, .115, .010, "#12807e r0.35 m0.2", (0, 1.585, .012), corner=.020, r=.003), frame(.385, .100, .005, .003, CREAM, (0, 1.585, .018), corner=.015, r=0)]
    return {"Rack": out}


def ledge():
    out = [board((.62, .028, .32), (0, .932, 0), "#8a5f3a", 2, r=.006)]
    out += [box((.62, .055, .016), (0, .905, -.150), DULL, r=.003, steps=1)]
    for x in (-.24, .24):
        out += [cut_out([(-.155, .72), (-.135, .72), (-.128, .80), (.09, .915), (.10, .932), (-.155, .932)], .012, DULL, (x, 0, 0), (0, -90, 0), .002)]
    out += screws([(x, .742, -.142) for x in (-.24, .24)], radius=.005)
    out += [lathe([(.009, 0), (.009, .008), (.006, .014), (0, .015)], CHROME, (.2, .960, -.06), sides=10)]
    return {"Ledge": shade(out, reach=.05, strength=.5, rays=10)}


def staff_door():
    """A steel door in a steel frame, hung on the left, with a lever and a closer."""
    paint_, frame_ = "#7c8a88 r0.35 m0.2", "#c5cbc8 r0.35 m0.2"
    out = [box((.93, 2.085, .044), (0, .008, .000), paint_, r=.003, steps=1)]
    for q in (-1, 1):
        out += [box((.055, 2.16, .085), (q * .4945, 0, .002), frame_, r=.004, steps=1), box((.014, 2.10, .020), (q * .463, 0, .034), frame_)]
    out += [box((1.044, .06, .085), (0, 2.10, .002), frame_, r=.004, steps=1), box((.93, .014, .020), (0, 2.092, .034), frame_)]
    out += [panel(.86, .23, .003, STEEL, (0, .135, .0235), corner=.006, r=.001, steps=1)] + screws([(x, y, .025) for x in (-.40, 0, .40) for y in (.045, .225)], radius=.004)
    out += [lathe([(.027, 0), (.027, .006), (.023, .010), (.010, .011), (.010, .034)], CHROME, (.390, 1.01, .022), (90, 0, 0), sides=18)]
    out += [limb([(.390, 1.01, .052), (.375, 1.01, .056), (.330, 1.010, .056), (.275, 1.005, .053)], [.0095, .0100, .0085, .0075], CHROME, sides=10)]
    out += [lathe([(.020, 0), (.020, .010), (.016, .013), (0, .013)], CHROME, (.390, 1.16, .022), (90, 0, 0), sides=16), box((.0025, .011, .003), (.390, 1.1545, .034), BLACK)]
    out += [lathe([(.0075, 0), (.0075, .10)], DULL, (-.468, y, .034), sides=8) for y in (.22, 1.00, 1.80)]
    out += [box((.24, .055, .045), (-.26, 1.99, .022), DULL, r=.006, steps=1), box((.24, .008, .018), (-.05, 2.045, .050), DULL, r=.002, steps=1, turn=(0, 14, 0))]
    out += [panel(.36, .110, .004, "#3f4c4a r0.35 m0.2", (0, 1.635, .024), corner=.008, r=.001, steps=1)]
    return {"Door": shade(out, reach=.05, strength=.5, rays=10)}


def ice():
    """The ice machine: works above, a bin below behind a lid that hangs from (0, 1.0, .36)."""
    skin = "#b4bdbf r0.35 m0.8"
    out = [box((.06, .05, .06), (x, 0, z), BLACK) for x in (-.34, .34) for z in (-.30, .30)]
    out += [box((.80, .555, .70), (0, .045, -.015), skin, r=.014, steps=2), box((.80, .42, .30), (0, .59, -.215), skin), box((.80, .715, .725), (0, 1.0, -.0025), skin, r=.014, steps=2)]
    for q in (-1, 1): # Cheeks of the bin, sloped at the front.
        out += [cut_out([(-.36, .58), (.335, .58), (.335, .66), (.355, 1.01), (-.36, 1.01)], .030, skin, (q * .385, 0, 0), (0, -90, 0), .004)]
    out += [box((.74, .012, .42), (0, .595, .135), "#dfe8e8 r0.35 m0.2"), box((.74, .40, .010), (0, .60, -.062), "#dfe8e8 r0.35 m0.2")]
    out += [box((.76, .030, .025), (0, .588, .338), "#3a4244 r0.55", r=.006, steps=1)]
    # The front above: a lit panel in a bright frame, louvers below it.
    glow = [panel(.68, .29, .010, "#129490 r0.4 g0.7", (0, 1.435, .362), corner=.02, r=.004)]
    out += [frame(.72, .33, .018, .022, CHROME, (0, 1.435, .362), corner=.03, r=.004)]
    out += [box((.60, .010, .012), (0, 1.045 + i * .026, .360), "#4e585a r0.55", turn=(-28, 0, 0)) for i in range(8)] + [frame(.64, .235, .010, .008, DULL, (0, 1.142, .361), corner=.008, r=0, steps=1)]
    out += [box((.006, .52, .60), (q * .4, .06, 0), DULL) for q in ()]
    out += screws([(sx * .375, y, .3605) for sx in (-1, 1) for y in (1.03, 1.68)], radius=.006)
    out += [panel(.42, .34, .004, "#a2abad r0.35 m0.8", (q * .4005, .32, 0), (0, 90, 0), corner=.02, r=.001) for q in (-1, 1)]
    shade(out, reach=.10, strength=.5, rays=10)
    lid = [panel(.735, .405, .028, skin, (0, -.2025, 0), corner=.014, r=.006), panel(.66, .33, .006, "#a2abad r0.35 m0.8", (0, -.2025, .013), corner=.02, r=.002)]
    lid += [limb([(-.19, -.345, .014), (-.19, -.350, .045), (-.17, -.352, .052), (.17, -.352, .052), (.19, -.350, .045), (.19, -.345, .014)], [.010] * 6, "#1a1d1e r0.55", sides=8)]
    lid += [lathe([(.010, 0), (.010, .09)], DULL, (x, .004, -.006), (0, 0, -90), sides=8) for x in (-.33, .24)]
    dice = __import__("random").Random(3)
    cubes = []
    for i in range(64): # Hollow-ended cubes in a slope.
        x, z = -.335 + .67 * dice.random(), -.03 + .33 * dice.random()
        cubes += [box((.034, .034, .034), (x, .60 + (.11 * (.30 - z) / .33) * dice.uniform(.5, 1.0) + .012 * dice.random(), z), "#d8f0f2 r0.05 a0.55", r=.006, turn=(dice.uniform(0, 90), dice.uniform(0, 90), dice.uniform(0, 90)), steps=1)]
    heap = sheet((.70, .37), "#cfe4e6 r0.35 m0.2", (0, .625, .135), parts=(16, 9))
    bend(heap, lambda at: at + Vector((0, .060 * (.185 - at.z) / .37, 0)))
    rumple(heap, .030, .045)
    return {"Machine": out + glow, "Lid": lid, "Ice": [heap] + cubes}


def vending():
    """The can machine. Its four buttons are at x = -.17, y = 1.42 down to .94, z = .40."""
    red = "#c8561c r0.35 m0.2"
    out = [box((.05, .06, .05), (x, 0, z), BLACK) for x in (-.40, .40) for z in (-.32, .32)] + [box((.86, .05, .66), (0, .02, 0), BLACK)]
    out += [box((.94, 1.775, .74), (0, .045, -.01), red, r=.022, steps=2)]
    # The front: a door with a rounded edge that stands out from the case.
    out += [cut_out(rounded(.925, 1.755, .035, steps=3), .024, red, (0, .925, .366), r=.006)]
    out += [frame(.90, 1.70, .012, .006, CHROME, (0, .925, .3785), corner=.03, r=.002)]
    glow = [panel(.83, .185, .012, "#f0f4ec r0.4 g1.2", (0, 1.665, .380), corner=.018, r=.003)]
    out += [frame(.855, .210, .012, .018, CHROME, (0, 1.665, .381), corner=.026, r=.003)]
    # A dark field for the buttons, each in its own frame.
    out += [panel(.50, .70, .010, DARK, (-.17, 1.18, .379), corner=.016, r=.002)]
    out += [frame(.462, .152, .010, .020, CHROME, (-.17, 1.42 - i * .16, .388), corner=.014, r=.002, steps=2) for i in range(4)]
    # The works for coins: slot, return, a keyed lock and a plate.
    out += [panel(.20, .52, .010, STEEL, (.28, 1.20, .380), corner=.012, r=.002), panel(.075, .085, .012, CHROME, (.28, 1.375, .384), corner=.010, r=.003), box((.004, .034, .003), (.28, 1.355, .3895), BLACK)]
    out += [lathe([(.016, 0), (.016, .010), (.012, .014), (0, .014)], CHROME, (.28, 1.27, .384), (90, 0, 0), sides=16)]
    out += [frame(.11, .085, .009, .018, CHROME, (.28, 1.03, .386), corner=.010, r=.002, steps=2), panel(.094, .068, .004, BLACK, (.28, 1.03, .3835), corner=.005, r=0, steps=1)]
    out += [lathe([(.017, 0), (.017, .008), (.010, .011), (0, .009)], CHROME, (.40, .80, .378), (90, 0, 0), sides=16)]
    # Where the can comes out: a deep mouth with a rolled lip.
    out += [frame(.54, .22, .022, .034, STEEL, (-.10, .425, .384), corner=.022, r=.004), panel(.50, .18, .004, BLACK, (-.10, .425, .380), corner=.01, r=0, steps=1)]
    out += [solid([(-.10 + x, y, z) for x in (-.245, .245) for z, y in ((.3825, .335), (.398, .340), (.402, .365), (.392, .385))], [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6)], STEEL)]
    out += [box((.80, .008, .006), (0, .145 + i * .020, .3785), "#7a3010 r0.55") for i in range(6)] # Air for the motor.
    return {"Machine": shade(out, reach=.06, strength=.45, rays=8) + glow}


VIEWS = {
    "counter": [((1.8, 1.5, 1.8), (0, .5, 0), 40)], "coffee_counter": [((1.8, 1.5, 1.8), (0, .5, 0), 40)], "till": [((.5, .6, .7), (0, .16, 0), 45)], "cctv": [((.4, .45, .8), (0, .2, 0), 45)],
    "shelf": [((1.4, 1.5, 1.8), (0, .65, 0), 40)], "cooler": [((1.6, 1.6, 3.2), (0, 1.1, 0), 40)], "coffee": [((.5, .7, 1.0), (0, .28, 0), 45)], "cup": [((.12, .16, .24), (0, .06, 0), 45)],
    "roller": [((.5, .8, .9), (0, .3, 0), 42)], "postcards": [((.5, 1.4, 1.0), (0, 1.1, 0), 40)], "ledge": [((.5, 1.3, .9), (0, .9, 0), 45)], "staff_door": [((.8, 1.5, 2.4), (0, 1.05, 0), 38)], "ice": [((1.0, 1.5, 2.2), (0, .85, 0), 40)], "vending": [((1.0, 1.4, 2.3), (0, .92, 0), 40)],
}
LOOSE = ("cup",)

if __name__ == "__main__":
    run({n: (globals()[n], n not in LOOSE) for n in VIEWS}, VIEWS)
