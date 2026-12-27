#!/usr/bin/env python3
"""The machines of the works: air, water, power and the bench.

  python3 tools/moon/models/suits_works.py [--look] [NAME ...]

It writes art/models/moon_works/NAME.glb. Each stands where its prop in tools/floors/moon_suits.py does,
and what moves is added by the prop's script, so the places of dials and switches are in both.
"""
from suits_kit import *

V = Vector


def name_strip(w, h, x, y, z, finish=DARK): return [panel(w, h, .006, finish, (x, y, z), corner=.008, r=.0012)] + heads(w, h, x, y, z + .003, .012, r=.0035)


def step_ring(x, y, z): return [lathe([(0, 0), (.034, 0), (.034, .005), (.031, .007), (0, .007)], ORANGE, (x, y, z - .004), FRONT, sides=24)]


# --- Power

def board():
    """The breakers. The main switch stands in the middle, six circuits beside it."""
    out = [cab(2.1, 1.60, .150, 0, .63, .077, WHITE, .012), cab(2.02, .60, .12, 0, .035, .062, DARK, .010), box((2.06, .035, .13), (0, 0, .066), GUN, r=.004, steps=1)]
    out += [panel(2.02, 1.42, .018, SAGE, (0, 1.435, .1615), corner=.012, r=.003)] + heads(2.02, 1.42, 0, 1.435, .1705, .022, more=3)
    # Seams between the three plates, and the strip with its name
    out += [box((.003, 1.42, .0015), (x, .725, .1705), RUBBER, r=0) for x in (-.415,)] + [box((1.60, .003, .0015), (.205, 1.47, .1705), RUBBER, r=0)]
    out += [panel(1.98, .095, .004, DARK, (0, 2.15, .168), corner=.006, r=.001)]
    # A slab of slate with the clips of the knife switch
    out += [panel(.46, .80, .018, BLACK, (-.68, 1.26, .175), corner=.008, r=.003)] + hexes([(-.68 + sx * .20, 1.26 + sy * .37, .184) for sx in (-1, 1) for sy in (-1, 1)], .009, .007, BRASS)
    for x in (-.77, -.59):
        for y in (1.015, 1.40):
            out += [box((.050, .085, .008), (x, y - .0425, .188), COPPER, r=.002, steps=1)] + [box((.007, .062, .034), (x + q * .017, y - .031, .204), COPPER, r=.0015, steps=1) for q in (-1, 1)]
            out += hexes([(x, y + q * .034, .192) for q in (-1, 1)], .007, .005, BRASS)
        out += [box((.026, .10, .005), (x, .885, .187), COPPER, r=.001, steps=1), box((.026, .16, .005), (x, 1.44, .187), COPPER, r=.001, steps=1)]
    out += [lathe([(0, 0), (.020, 0), (.020, .004), (.016, .006), (.016, .055), (.020, .057), (.020, .061), (0, .061)], CREAM, (x, .925, .185 + .012), (0, 0, 90), sides=14) for x in (-.65,)] # A cartridge fuse
    # Breakers: molded bodies with a slot, arc vents, terminals
    for i in range(6):
        x = -.26 + .228 * i
        out += [panel(.150, .335, .004, PALE, (x, 1.13, .1715), corner=.006, r=.001), box((.118, .30, .024), (x, .98, .1735), BLACK, r=.006), panel(.044, .125, .002, RUBBER, (x, 1.13, .1965), corner=.004, r=0)]
        out += [box((.090, .003, .002), (x, 1.215 + .009 * k, .1965), RUBBER, r=0) for k in range(4)]
        out += hexes([(x + sx * .040, y, .1970) for sx in (-1, 1) for y in (1.000, 1.262)], .0055, .003, BRASS)
        out += [panel(.165, .040, .004, CREAM, (x, .920, .1725), corner=.003, r=.0008)]
    out += dial(0, 1.76, .1712, .13, green=(.42, .62)) + dial(.36, 1.76, .1712, .13) + dial(.72, 1.76, .1712, .13)
    # Small lamps and test switches in the corner, between the meters
    for k in range(5):
        out += lamp_(-.86 + .082 * k, 1.985, .1705, ("#d9a43a r0.3 g0.5", "#cfd8cf r0.3 g0.4", "#5f9f6a r0.3 g0.5")[k % 3], .0075)
        out += toggle(-.86 + .082 * k, 1.925, .1705, k != 2)
    out += step_ring(-.86, 1.78, .172) + step_ring(-.26, 1.42, .172)
    out += [panel(.36, .40, .012, DARK, (x, .335, .128), corner=.010, r=.002) for x in (-.76, -.38, 0, .38, .76)]
    for x in (-.76, -.38, 0, .38, .76):
        out += heads(.36, .40, x, .335, .134, .014, r=.004) + louvers(.26, .10, x, .235, .134, DARK, 5)
    # Conduits leave the top for the ceiling's run
    for k, x in enumerate((-.90, -.84, -.60, .50, .56, .62, .90)):
        out += [rod(.0125, (x, 2.22, .075), (x, 2.262, .075), ALU, 12), collar((x, 2.236, .075), (0, 1, 0), .0125, STEEL, .02, .5)]
    return {"Body": out}


def cell():
    """Two fuel cells on their sides in a frame, with what feeds and cools them."""
    out = [box((2.1, .10, .64), (0, 0, .345), DARK, r=.012), box((2.02, .012, .56), (0, .10, .345), GUN, r=.003, steps=1)]
    for sx in (-1, 1):
        for z in (.065, .615):
            out += [box((.055, 1.76, .055), (sx * 1.0, .10, z), ALU, r=.006, steps=1), box((.09, .008, .09), (sx * 1.0, .112, z), STEEL, r=.002, steps=1)]
            out += hexes([(sx * 1.0 + a * .034, .120, z + c * .034) for a, c in ((-1, -1), (1, 1))], .006, .005, STEEL, (0, 0, 0))
        out += [box((.045, .045, .50), (sx * 1.0, y, .34), ALU, r=.005, steps=1) for y in (.67, 1.27)]
    out += [box((2.06, .045, .60), (0, 1.86, .34), ALU, r=.008)] + [box((1.95, .040, .040), (0, y, .065), ALU, r=.005, steps=1) for y in (.67, 1.27)]
    for n, y in enumerate((.42, .98)):
        # The can: two flanged halves, a stack of plates between them, and tie rods
        half = [(.0, 0), (.06, .003), (.12, .018), (.165, .045), (.195, .085), (.205, .13), (.205, .50), (.236, .502), (.236, .522), (.0, .522)]
        for q in (-1, 1):
            one = lathe(half, WHITE, (q * -.75 if q < 0 else -.75, y, .32), (0, 0, -90), sides=32) if False else lathe(half, WHITE, sides=32)
            one.matrix_world = Matrix.Translation(game(q * .75, y, .32)) @ turned(0, 0, 90 if q > 0 else -90)
            out.append(one)
        for k in range(15):
            x = -.217 + .031 * k
            plate = lathe([(0, -.0115), (.220, -.0115), (.224, -.009), (.224, .009), (.220, .0115), (0, .0115)], (GUN, STEEL)[k % 2] if k not in (0, 14) else ALU, sides=32)
            plate.matrix_world = Matrix.Translation(game(x, y, .32)) @ turned(0, 0, 90)
            out.append(plate)
        for a in [math.tau * i / 8 + .39 for i in range(8)]:
            py, pz = y + math.sin(a) * .222, .32 + math.cos(a) * .222
            out.append(rod(.0065, (-.262, py, pz), (.262, py, pz), STEEL, 8))
            out += [lathe([(0, 0), (.0125, 0), (.0125, .010), (0, .010)], ALU, (q * .250, py, pz), (0, 0, -90 * q), sides=6, crease=20) for q in (-1, 1)]
        out += [collar((q * .62, y, .32), (1, 0, 0), .2055, ALU, .032, .02, 32) for q in (-1, 1)] # Straps to its cradle
        for q in (-1, 1):
            out += [box((.040, .10, .30), (q * .62, y - .245, .32), DARK, r=.006, steps=1), box((.03, .03, .02), (q * .62, y - .015, .532), STEEL, r=.003, steps=1)]
        # Bus bars and their cables
        out += [box((.36, .010, .030), (0, y + .232, .43), COPPER, r=.002, steps=1)] + hexes([(-.15 + .1 * k, y + .242, .43) for k in range(4)], .008, .008, BRASS, (0, 0, 0))
        out += cable([(.15, y + .25, .43), (.22, y + .30, .46), (.55, y + .27, .50), (.86, y + .20, .46), (.93, y + .05, .30), (.955, y - .1, .10)], .010, V_ + "#8a2f1c", 8)
        out += cable([(-.15, y + .25, .43), (-.24, y + .30, .46), (-.55, y + .27, .48), (-.86, y + .18, .44), (-.955, y - .1, .10)], .010, WIRE, 8)
        # Coolant loops at both ends
        for q, tone in ((-1, SAGE), (1, ORANGE)):
            x = q * .75
            out += pipe([(x + q * .0, y, .32), (x + q * .09, y, .32), (x + q * .09, y + .27, .32), (x + q * .09, y + .27, .13)], .017, tone, .05, 12)
            out += [lathe([(.055, 0), (.055, .012), (.030, .016), (.030, .03), (0, .03)], STEEL, (x + q * -.004, y, .32), (0, 0, -90 * q), sides=16)]
    out += pipe([(-.84, .60, .13), (-.84, 1.36, .13), (-.84, 1.36, .20), (-.70, 1.36, .20), (-.70, 1.90, .20)], .020, SAGE, .05, 12) + pipe([(.84, .60, .13), (.84, 1.36, .13), (.84, 1.36, .20), (.70, 1.36, .20), (.70, 1.90, .20)], .020, ORANGE, .05, 12)
    # Gas lines up to the two valves, behind the panel
    out += pipe([(-.72, 1.50, .60), (-.72, 1.50, .45), (-.60, 1.50, .45), (-.60, 1.27, .42), (-.30, 1.25, .40)], .012, BRASS, .035, 10) + pipe([(-.45, 1.50, .60), (-.45, 1.50, .50), (-.20, 1.34, .46), (.10, 1.26, .42)], .012, BRASS, .035, 10)
    # The panel
    out += [box((2.0, .40, .022), (0, 1.36, .642), PALE, r=.006), panel(.58, .30, .004, SAGE, (-.665, 1.545, .6545), corner=.012, r=.001)]
    out += heads(2.0, .40, 0, 1.56, .653, .020, more=3)
    out += dial(0, 1.60, .6562, .085, green=(.45, .7)) + dial(.24, 1.60, .6562, .085) + dial(-.24, 1.60, .6562, .085)
    out += step_ring(-.9, 1.66, .657) + step_ring(.40, 1.45, .657) + [lathe([(.044, 0), (.060, 0), (.060, .006), (.054, .012), (.044, .012)], ALU, (.52, 1.47, .653), FRONT, sides=28)]
    for k in range(4):
        out += lamp_(.66 + .075 * k, 1.665, .653, ("#5f9f6a r0.3 g0.5", "#d9a43a r0.3 g0.4")[k % 2], .0085) + toggle(.66 + .075 * k, 1.585, .653, k != 3)
    out += [panel(.28, .13, .005, DARK, (.772, 1.465, .654), corner=.008, r=.001)] + [box((.030, .075, .012), (.68 + .062 * k, 1.428, .655), BLACK, r=.003, steps=1) for k in range(4)]
    # A strip that says what comes out, and the jar the water drips into
    out += [box((.62, .050, .014), (-.3, 1.240, .602), BLACK, r=.003, steps=1)] + rods_down((-.55, -.05), 1.29, 1.37, .60)
    out += pipe([(.75, .66, .43), (.75, .36, .43), (.75, .36, .655), (.75, .262, .655)], .011, STEEL, .03, 10) + valve((.75, .50, .43), (0, 1, 0), .012, top=(0, 0, 1), size=1.0)
    out += [lathe([(.048, 0), (.052, .003), (.052, .155), (.046, .175), (.046, .19)], GLASS, (.75, .115, .62), sides=24), lathe([(.056, 0), (.056, .012), (.049, .014)], STEEL, (.75, .112, .62), sides=24)]
    return {"Body": out}


def rods_down(xs, low, high, z): return [rod(.006, (x, low, z), (x, high, z), STEEL, 8) for x in xs]


def pump():
    """A hand pump for the coolant: a cast body with its lever, a drum it draws from, and a gauge on the wall."""
    out = [lathe([(0, 0), (.175, 0), (.175, .012), (.165, .018), (.115, .024), (.088, .045), (.080, .08), (.080, .30), (.094, .305), (.094, .345), (.080, .35), (.078, .58), (.098, .60), (.102, .615), (.102, .665), (.094, .675), (.060, .70), (.040, .735), (.034, .76), (0, .76)], SAGE, (0, 0, .34), sides=32)]
    out += bolts([(math.cos(a) * .143, .017, .34 + math.sin(a) * .143) for a in [math.tau * i / 6 for i in range(6)]], STEEL, .012, .012)
    out += hexes([(math.cos(a) * .080, .675, .34 + math.sin(a) * .080) for a in [math.tau * i / 6 + .3 for i in range(6)]], .008, .008, STEEL, (0, 0, 0))
    out += [collar((0, .325, .34), (0, 1, 0), .0945, ORANGE, .030, .03, 32)]
    for k in range(4): # Ribs on the foot
        a = math.tau * k / 4 + .8
        out += [solid([(math.cos(a) * r - math.sin(a) * s, y, .34 + math.sin(a) * r + math.cos(a) * s) for s in (-.006, .006) for r, y in ((.078, .02), (.150, .02), (.078, .15))], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], SAGE)]
    # The bracket that the lever turns on
    out += [box((.012, .20, .045), (-.105 + .032 * k, .70, .318 + .0), SAGE, r=.003, steps=1) for k in (0, 1)] + [rod(.008, (-.118, .88, .34), (-.062, .88, .34), STEEL, 10)]
    # In from the drum, out to the wall
    out += pipe([(.08, .16, .34), (.16, .16, .34), (.16, .16, .12), (.30, .16, .12)], .017, STEEL, .04, 12, "")
    out += pipe([(0, .53, .27), (0, .53, .10), (0, .70, .06), (0, 2.18, .06), (-.10, 2.305, .06), (-1.12, 2.305, .06)], .022, ORANGE, .06, 14, joints=(.40,))
    out += valve((0, .92, .06), (0, 1, 0), .020, size=.9) + clip((0, 1.08, .06), .022, .058) + clip((0, 1.98, .06), .022, .058)
    out += [box((.36, .34, .040), (0, 1.20, .078), PALE, r=.012)] + heads(.36, .34, 0, 1.37, .098, .016) + dial(0, 1.38, .1013, .12, green=(.665, .98)) + step_ring(-.14, 1.23, .102)
    # The drum
    drum = [(0, .004), (.125, .004), (.132, 0), (.135, .006), (.131, .012), (.130, .13), (.134, .136), (.134, .148), (.130, .154), (.130, .28), (.134, .286), (.134, .298), (.130, .304), (.131, .425), (.135, .431), (.132, .438), (.125, .432), (0, .430)]
    out += [lathe(drum, YELLOW, (.36, 0, .22), sides=32), lathe([(0, 0), (.026, 0), (.026, .012), (0, .014)], STEEL, (.42, .430, .24), sides=16), lathe([(.1305, .17), (.1312, .17), (.1312, .265), (.1305, .265)], CREAM, (.36, 0, .22), sides=32)]
    out += hose([(.30, .43, .20), (.30, .50, .19), (.27, .52, .15), (.27, .40, .10), (.29, .20, .10), (.30, .16, .12)], .013, HOSE, .009, 10)
    return {"Body": out}


def battery():
    out = [box((1.6, .07, .46), (0, .035, .25), DARK, r=.008), *feet(1.45, .34, 0, .25, .04), box((1.6, .035, .46), (0, .635, .25), ALU, r=.006)]
    for x in (-.785, .785):
        for z in (.045, .455):
            out += [box((.030, .60, .030), (x, .10, z), ALU, r=.003, steps=1)]
        out += [box((.026, .026, .40), (x, .36, .25), ALU, r=.003, steps=1), solid([(x - .003, .11, .06), (x + .003, .11, .06), (x + .003, .13, .06), (x - .003, .13, .06), (x - .003, .60, .44), (x + .003, .60, .44), (x + .003, .62, .44), (x - .003, .62, .44)], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], ALU)]
    out += [rod(.007, (-.77, .205, .462), (.77, .205, .462), STEEL, 8)]
    for i in range(8):
        x = -.63 + .18 * i
        out += [box((.152, .335, .345), (x, .108, .255), BLACK, r=.010), box((.158, .034, .352), (x, .432, .255), SAGE, r=.008)]
        out += [box((.006, .28, .004), (x + k * .024, .125, .4275), BLACK, r=.0015, steps=1) for k in (-3, 3)]
        out += [lathe([(0, 0), (.019, 0), (.019, .010), (.013, .014), (0, .014)], RUBBER, (x + k * .042, .466, .20), sides=12) for k in (-1, 0, 1)]
        out += [lathe([(0, 0), (.015, 0), (.013, .022), (0, .022)], M_ + "#8a8d90", (x + q * .044, .466, .345), sides=14) for q in (-1, 1)] + [box((.032, .016, .034), (x + q * .044, .474, .345), BRASS, r=.003, steps=1) for q in (-1, 1)]
        out += [panel(.10, .115, .002, CREAM, (x, .285, .4305), corner=.004, r=0), box((.10, .018, .0022), (x, .232, .4305), ORANGE, r=0)]
        if i < 7:
            out += cable([(x + .044, .486, .345), (x + .06, .515, .347), (x + .12, .515, .347), (x + .136, .486, .345)], .0085, V_ + "#8a2f1c", 8)
    out += cable([(-.674, .486, .345), (-.72, .53, .33), (-.75, .60, .20), (-.70, .72, .08), (-.60, 1.10, .035), (-.60, 1.60, .035)], .0095, WIRE, 8)
    out += cable([(.674, .486, .345), (.72, .54, .33), (.755, .60, .20), (.72, .76, .10), (.665, .84, .09)], .0095, V_ + "#8a2f1c", 8)
    # The tester, and beside it a hydrometer in its stand and a jug of acid
    out += [box((.62, .34, .112), (.35, .67, .122), WHITE, r=.012), panel(.58, .30, .004, SAGE, (.35, .84, .180), corner=.010, r=.001)] + heads(.58, .30, .35, .84, .182, .014) + dial(.18, .86, .1832, .10)
    out += [lathe([(0, 0), (.080, 0), (.080, .005), (.077, .007), (0, .007)], ALU, (.48, .86, .181), FRONT, sides=32)] + grip(.35, .985, .10, .16, BLACK)
    jug = lathe([(0, 0), (.070, 0), (.078, .010), (.080, .14), (.070, .175), (.030, .20), (.026, .235), (0, .235)], E_ + "#7a4a2a", (-.42, .67, .22), sides=24)
    out += [jug, lathe([(0, 0), (.021, 0), (.021, .03), (0, .034)], CREAM, (-.42, .90, .22), sides=14), lathe([(.0806, .05), (.0812, .05), (.0812, .12), (.0806, .12)], CREAM, (-.42, .67, .22), sides=24)]
    out += [box((.10, .02, .10), (-.16, .67, .2), DARK, r=.004, steps=1), rod(.004, (-.19, .69, .18), (-.19, .96, .18), STEEL), lathe([(0, 0), (.012, .004), (.012, .15), (.009, .16), (.009, .19)], GLASS, (-.15, .70, .2), sides=14), lathe([(0, 0), (.010, 0), (.022, .02), (.024, .045), (.016, .065), (0, .068)], V_ + "#8a2f1c", (-.15, .885, .2), sides=14)]
    out += [box((.24, .10, .16), (-.67, .67, .24), M_ + "#66706a", r=.006, steps=1), box((.246, .012, .166), (-.67, .77, .24), M_ + "#66706a", r=.004, steps=1)]
    return {"Body": out}


# --- Water

def water():
    """Three columns over a cabinet: waste, filtered and distilled. The tap is where the last one ends."""
    out = [box((1.8, .70, .48), (0, .06, .26), WHITE, r=.012), box((1.72, .06, .42), (0, 0, .24), GUN, r=.003, steps=1), box((1.84, .022, .53), (0, .760, .270), ALU, r=.008)]
    for i, x in enumerate((-.58, 0, .58)):
        out += leaf(.555, .60, x, .40, .500, PALE, .014, hinge=0, pull=ORANGE)
        out += label(.13, .045, x - .17, .64, .5155)
    # The back plate, with the pipes of the works on it
    out += [box((1.8, 1.33, .030), (0, .782, .025), SAGE, r=.008)] + heads(1.8, 1.33, 0, 1.447, .040, .022, more=3)
    for i, x in enumerate((-.66, -.26, .14)):
        foot = [(0, 0), (.150, 0), (.150, .014), (.128, .018), (.128, .034), (.146, .038), (.146, .052), (.121, .056), (.121, .062)]
        out += [lathe(foot, STEEL, (x, .780, .24), sides=32), lathe([(q[0], .062 - q[1]) for q in reversed(foot)], STEEL, (x, 1.838, .24), sides=32)]
        out += [lathe([(.1175, 0), (.1175, 1.0)], GLASS, (x, .840, .24), sides=32, crease=80)]
        for a in [math.tau * k / 4 + .785 for k in range(4)]:
            px, pz = x + math.cos(a) * .137, .24 + math.sin(a) * .137
            out += [rod(.0055, (px, .80, pz), (px, 1.88, pz), ALU, 8)] + bolts([(px, 1.895, pz)], BRASS, .010, .010)
        out += [lathe([(.040, 0), (.040, .02), (.024, .026), (.024, .04), (0, .04)], BRASS, (x, 1.898, .24), sides=16)]
        # A gauge glass and a drain cock on each
        out += [box((.012, .62, .003), (x + .150, 1.02, .042), CREAM, r=0)] + [box((.008 if k % 5 else .012, .002, .001), (x + .150, 1.03 + .03 * k, .0455), BLACK, r=0) for k in range(20)]
        if i < 2:
            out += pipe([(x, 1.93, .24), (x, 2.01, .24), (x + .20, 2.01, .24), (x + .20, 2.01, .085), (x + .20, .86, .085), (x + .20, .86, .20), (x + .27, .86, .235)], .0145, STEEL, .04, 12) + valve((x + .20, 1.62, .085), (0, 1, 0), .013, top=(0, 0, 1), size=1.0, hand=(ORANGE, YELLOW)[i])
            out += clip((x + .20, 1.30, .085), .0145, .045) + clip((x + .20, 1.86, .085), .0145, .045)
    out += pipe([(.14, 1.93, .24), (.14, 2.01, .24), (.36, 2.01, .24), (.36, 2.01, .08), (.62, 2.01, .08), (.62, 1.30, .08), (.62, 1.30, .125)], .0145, STEEL, .04, 12) + clip((.62, 1.75, .08), .0145, .040) + clip((.62, 1.50, .08), .0145, .040)
    # In at the first column, from the main overhead
    out += pipe([(-.80, 2.18, .06), (-.80, 1.98, .06), (-.80, 1.98, .24), (-.70, 1.93, .24)], .0145, STEEL, .04, 12) + valve((-.80, 2.09, .06), (0, 1, 0), .013, size=1.0)
    # The sink with its grille, and the cup holder
    out += [ring([(.62 + a, .32 + c) for a, c in rounded(.36, .30, .03, steps=4)], [(-.022, .771), (-.018, .792), (.0, .796), (.012, .790), (.013, .782)], STEEL), panel(.33, .27, .004, GUN, (.62, .776, .32), (90, 0, 0), .02, 0)]
    out += [rod(.0028, (.475, .793, .20 + .026 * i), (.765, .793, .20 + .026 * i), STEEL, 6) for i in range(10)]
    out += [lathe([(.036, 0), (.043, .0), (.0445, .004), (.0445, .336), (.0465, .340), (.0465, .348), (.041, .350), (.041, .010)], ALU, (.84, 1.20, .12), sides=28), box((.034, .07, .06), (.84, 1.32, .05), STEEL, r=.004, steps=1), panel(.012, .26, .002, RUBBER, (.84, 1.37, .1645), corner=.005, r=0)]
    out += [lathe([(.012, 0), (.022, 0), (.022, .006), (.013, .009)], ALU, (.62, 1.30, .042), FRONT, sides=18)]
    return {"Body": out}


# --- Air

def scrubber():
    """Takes out what everybody breathes out."""
    out = [box((1.4, 1.93, .44), (0, .06, .235), WHITE, r=.018, steps=3), box((1.32, .06, .38), (0, 0, .23), GUN, r=.003, steps=1)]
    out += name_strip(1.32, .105, 0, 1.905, .4712 - .003 + .003)
    out += [panel(1.32, .64, .014, SAGE, (0, 1.24, .4605), corner=.012, r=.003)] + heads(1.32, .64, 0, 1.24, .4675, .020, more=2)
    for x in (-.36, .06):
        # The mouth of each bed: a flanged throat with a hinge and three dogs
        out += [lathe([(.150, -.02), (.150, .006), (.158, .014), (.176, .015), (.200, .012), (.203, .006), (.203, 0)], ALU, (x, 1.23, .4675), FRONT, sides=40), lathe([(0, 0), (.151, 0)], RUBBER, (x, 1.23, .4680), FRONT, sides=32)]
        out += hexes([(x + math.cos(a) * .188, 1.23 + math.sin(a) * .188, .480) for a in [math.tau * k / 12 for k in range(12)]], .0065, .005, STEEL)
        for a in (.52, 2.62, 4.71):
            dog = box((.05, .020, .014), (0, -.010, 0), ORANGE, r=.004, steps=1)
            dog.matrix_world = Matrix.Translation(game(x + math.cos(a) * .213, 1.23 + math.sin(a) * .213, .478)) @ turned(0, 0, math.degrees(a)) @ dog.matrix_world
            out.append(dog)
    out += dial(.45, 1.27, .4712, .12, green=(0, .4))
    out += [box((.17, .06, .004), (.45, 1.045, .4675), CREAM, r=0)]
    for k in range(4):
        out += toggle(.36 + .06 * k, 1.49, .4675, k != 1) + lamp_(.36 + .06 * k, 1.525, .4675, "#5f9f6a r0.3 g0.5" if k != 1 else "#d9a43a r0.3 g0.3", .007)
    out += louvers(1.22, .20, 0, 1.705, .455, PALE, 8)
    # The rack for new cartridges: a deep shelf with a rail
    out += [frame(.60, .56, .022, .014, PALE, (-.36, .40, .462), corner=.012, r=.003), panel(.555, .515, .002, RUBBER, (-.36, .40, .456), corner=.008, r=0), box((.54, .014, .10), (-.36, .205, .50), ALU, r=.003, steps=1), rod(.005, (-.62, .262, .548), (-.10, .262, .548), ORANGE, 8)]
    out += [rod(.005, (x, .215, .548), (x, .262, .548), ORANGE, 8) for x in (-.62, -.36, -.10)] + [box((.52, .10, .004), (-.36, .515, .468), PALE, r=0)]
    # The bin
    out += leaf(.52, .60, .36, .40, .455, PALE, .016, hinge=0, pull=None) + [panel(.38, .11, .008, BLACK, (.36, .565, .4745), corner=.012, r=.002), box((.36, .030, .02), (.36, .47, .472), ALU, r=.005, steps=1)]
    # Air in and out at the top, under the ceiling's edge
    for x, tone in ((-.45, SAGE), (.45, SAGE)):
        out += [lathe([(.075, 0), (.105, 0), (.105, .012), (.078, .016), (.075, .05)], STEEL, (x, 1.985, .22), sides=28)] + bolts([(x + math.cos(a) * .092, 1.996, .22 + math.sin(a) * .092) for a in [math.tau * k / 8 for k in range(8)]], ALU, .007, .006)
    out += pipe([(-.45, 2.03, .22), (-.45, 2.16, .22), (.45, 2.16, .22), (.45, 2.03, .22)], .070, SAGE, .11, 24, rings=False) + flange((0, 2.16, .22), (1, 0, 0), .070, STEEL, 28, 8)
    out += pipe([(.29, 2.18, .06), (.29, 1.99, .06)], .018, SAGE, .05)
    return {"Body": out}


def oxygen():
    out = [box((1.9, .06, .44), (0, .02, .25), DARK, r=.008), *feet(1.75, .3, 0, .25, .03), box((1.9, .58, .026), (0, 1.46, .024), PALE, r=.006)] + heads(1.9, .58, 0, 1.75, .037, .022, more=3)
    for sx in (-1, 1):
        out += [box((.05, 1.42, .05), (sx * .945, .06, z), DARK, r=.005, steps=1) for z in (.055, .445)] + [box((.04, .04, .36), (sx * .945, y, .25), DARK, r=.004, steps=1) for y in (.60, 1.42)]
    for y in (.45, 1.05):
        out += [box((1.9, .050, .010), (0, y, .452), ALU, r=.002, steps=1), box((1.9, .05, .02), (0, y, .06), DARK, r=.003, steps=1)]
    for i in range(5):
        x = -.74 + .37 * i
        out += bottle(.150, 1.34, x, .085, .25, SAGE if i != 3 else E_ + "#dcdccf", 30, None if i != 3 else SAGE)
        # A saddle for each, a chain across, and a collar with a tag
        for y in (.45, 1.05):
            out += [tube([(x + .158 * math.sin(a), y + .025, .25 + .158 * math.cos(a)) for a in [-1.35 + 2.7 * k / 10 for k in range(11)]], .0055, WEB, sides=6)]
            out += [box((.030, .034, .012), (x, y + .008, .408), STEEL, r=.002, steps=1)]
        out += [lathe([(0, 0), (.021, 0), (.021, .018), (.016, .022), (.016, .060), (.020, .062), (.020, .072), (.008, .074), (.008, .092), (0, .092)], BRASS, (x, 1.415, .25), sides=16)]
        out += placed(wheel(0, 0, 0, .040, ORANGE, (0, 0, 0)), (x, 1.503, .25), (0, 1, 0))
        out += pipe([(x, 1.455, .235), (x, 1.455, .165), (x + .05, 1.455, .165), (x + .05, 1.60, .165), (x + .05, 1.60, .10)], .0075, COPPER, .03, 8, rings=False) + [lathe([(0, 0), (.013, 0), (.013, .018), (0, .018)], BRASS, (x, 1.455, .218), FRONT, sides=6, crease=20), lathe([(0, 0), (.013, 0), (.013, .02), (0, .02)], BRASS, (x + .05, 1.60, .115), FRONT, sides=6, crease=20)]
        out += [box((.055, .09, .002), (x - .03, .72, .402), CREAM, r=0, turn=(0, 0, 4)), box((.055, .012, .0025), (x - .03, .795, .402), ORANGE, r=0, turn=(0, 0, 4))]
    # The header they all feed, with its regulator
    out += pipe([(-.80, 1.60, .10), (.80, 1.60, .10)], .018, BRASS, .05, 14) + [lathe([(0, 0), (.022, 0), (.022, .02), (0, .024)], BRASS, (q * .80, 1.60, .10), (0, 0, -90 * q), sides=6, crease=20) for q in (-1, 1)]
    for x in (-.86, -.12, .24):
        out += clip((min(.75, max(-.75, x)), 1.60, .10), .018, .062)
    out += [lathe([(0, 0), (.052, 0), (.058, .010), (.058, .022), (.050, .03), (.034, .05), (.030, .085), (.012, .09), (.012, .115), (0, .115)], BRASS, (-.18, 1.72, .10), FRONT, sides=24), rod(.011, (-.18, 1.61, .10), (-.18, 1.69, .10), BRASS)] + pipe([(-.18, 1.77, .11), (-.18, 1.95, .11), (-.18, 1.95, .06), (-.18, 2.10, .06)], .013, BRASS, .035, 10)
    out += dial(-.55, 1.83, .0412, .12, green=(.35, 1.0))
    # The flow meter
    out += [box((.105, .43, .030), (.62, 1.615, .050), WHITE, r=.006, steps=1), lathe([(.018, 0), (.020, .34)], GLASS, (.62, 1.660, .085), sides=18, crease=80)]
    out += [lathe([(0, 0), (.024, 0), (.024, .022), (.018, .028), (.018, .034), (0, .034)], BRASS, (.62, y, .085), t, sides=16) for y, t in ((1.630, (0, 0, 0)), (2.032, (180, 0, 0)))]
    out += [box((.018 if i % 2 == 0 else .010, .0022, .0012), (.655, 1.69 + .03 * i, .0652), BLACK, r=0) for i in range(11)]
    out += pipe([(.62, 2.02, .085), (.62, 2.10, .085), (.62, 2.10, .06)], .010, BRASS, .03, 10)
    return {"Body": out}


def air():
    """The air plant: a slow fan under glass in the middle of the room."""
    base = [(0, 0), (.62, 0), (.62, .022), (.605, .030), (.575, .034), (.560, .060), (.555, .10), (.555, .44), (.572, .444), (.572, .456), (.555, .460), (.555, .72), (.565, .76), (.598, .78), (.605, .79), (.605, .815), (.594, .825), (.594, .832), (.605, .842), (.605, .862), (.590, .868), (.0, .868)]
    out = [lathe(base, SAGE, sides=56)] + bolts([(math.cos(a) * .592, .026, math.sin(a) * .592) for a in [math.tau * k / 12 for k in range(12)]], STEEL, .013, .012)
    out += [lathe([(.5735, .4435), (.5775, .445), (.5775, .455), (.5735, .4565)], ORANGE, sides=56)]
    for k in range(20): # Bolts of the big flange
        a = math.tau * k / 20 + .1
        out += bolts([(math.cos(a) * .582, .868, math.sin(a) * .582)], ALU, .009, .009)
    top = [(0, 1.80), (.605, 1.80), (.605, 1.822), (.594, 1.828), (.594, 1.834), (.605, 1.840), (.605, 1.862), (.575, 1.872), (.565, 1.90), (.545, 1.955), (.500, 2.03), (.430, 2.10), (.360, 2.150), (.322, 2.20), (.305, 2.26), (.302, 2.33), (.330, 2.332), (.334, 2.338), (.334, 2.352), (.330, 2.358), (.302, 2.360), (.302, 2.88), (0, 2.88)]
    out += [lathe(top, SAGE, sides=56)]
    for k in range(20):
        a = math.tau * k / 20 + .1
        out += [lathe([(0, 0), (.009, 0), (.009, -.009), (0, -.009)], ALU, (math.cos(a) * .582, 1.80, math.sin(a) * .582), sides=6, crease=20)]
    for a in [math.radians(q) for q in (45, 135, 225, 315)]:
        x, z = math.cos(a) * .565, math.sin(a) * .565
        out += [rod(.019, (x, .86, z), (x, 1.81, z), ALU, 14), collar((x, .885, z), (0, 1, 0), .019, STEEL, .03, .45), collar((x, 1.78, z), (0, 1, 0), .019, STEEL, .03, .45)]
    glass = [lathe([(.530, 0), (.530, .93)], GLASS, (0, .868, 0), sides=48, crease=80)]
    out += [lathe([(.522, 0), (.542, 0), (.542, .016), (.522, .016)], RUBBER, (0, y, 0), sides=48) for y in (.868, 1.784)]
    # Air comes in low, through grilles between ribs, and there is a door to the motor
    for k, a in enumerate((90, 180, 270)):
        unit = [panel(.42, .27, .010, SAGE, (0, .24, .5585), corner=.014, r=.002)] + louvers(.36, .20, 0, .24, .563, SAGE, 7) + heads(.42, .27, 0, .24, .5635, .014)
        out += moved(unit, (0, 0, 0), (0, a, 0))
    door_ = [panel(.46, .285, .014, PALE, (0, .24, .560), corner=.016, r=.003)] + heads(.46, .285, 0, .24, .567, .018, more=1) + grip(.17, .24, .567, .10, ORANGE, True) + dial(-.10, .26, .567, .055, 7) + [box((.09, .03, .004), (-.10, .135, .567), CREAM, r=0)]
    out += door_ + [box((.36, .10, .014), (0, .59, .551), BLACK, r=.003, steps=1)]
    out += [collar((0, y, 0), (0, 1, 0), .305, ALU, .022, .02, 48) for y in (2.42, 2.70)]
    for a in (0, 90, 180, 270): # The mouths the ribbons blow from
        unit = [solid([(-.18, 2.47, .28), (.18, 2.47, .28), (.18, 2.61, .28), (-.18, 2.61, .28), (-.17, 2.49, .380), (.17, 2.49, .380), (.17, 2.59, .380), (-.17, 2.59, .380)], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], WHITE), frame(.375, .125, .014, .010, ALU, (0, 2.54, .378), corner=.008, r=.002)]
        out += moved(unit, (0, 0, 0), (0, a, 0))
    # The motor's feed and a condensate drain
    out += pipe([(.30, .56, -.45), (.30, .56, -.70), (.30, .05, -.70), (.30, .05, -.95)], .020, STEEL, .06, 12)
    return {"Body": out, "Glass": glass}


# --- The middle of the room: the skid with the pumps, and the racks

def skid():
    """Two pumps and the station's hot water tank on one frame. Seen from both aisles. 1.10 wide, 1.60 long."""
    out = [box((1.10, .10, .07), (0, .02, z), DARK, r=.006, steps=1) for z in (-.76, 0, .76)] + [box((.07, .10, 1.60), (sx * .515, .02, 0), DARK, r=.006, steps=1) for sx in (-1, 1)] + feet(.96, 1.44, 0, 0, .03)
    out += [box((1.04, .006, 1.52), (0, .112, 0), GUN, r=0)]
    for sx in (-1, 1):
        for z in (-.76, .76):
            out += [box((.05, 1.30, .05), (sx * .515, .11, z), DARK, r=.005, steps=1)]
        out += [box((.045, .045, 1.52), (sx * .515, 1.38, 0), DARK, r=.005, steps=1), box((.045, .05, 1.52), (sx * .515, .70, 0), DARK, r=.005, steps=1)]
    out += [box((1.04, .05, .06), (0, .70, z), DARK, r=.005, steps=1) for z in (-.45, .45)]
    # The tank in its blanket, lying on two saddles
    tank = quilt(.285, 1.10, 0, 0, 0, C_ + "#dcdad0", rows=6, around=12)
    turn = Matrix.Translation(game(0, 1.065, -.55)) @ turned(90, 0, 0)
    for t in tank:
        t.matrix_world = turn @ t.matrix_world
    bpy.context.view_layer.update()
    out += tank
    for z in (-.45, .45):
        out += [cut_out([(-.26, 0), (.26, 0), (.26, .10)] + [(.292 * math.sin(a), .315 - .292 * math.cos(a)) for a in [1.0 - 2.0 * k / 10 for k in range(11)]] + [(-.26, .10)], .05, DARK, (0, .75, z), r=.004)]
    for q in (-1, 1): # Its ends: a bolted cover and a gauge, and nozzles
        z = q * .66
        out += placed([lathe([(0, 0), (.13, 0), (.13, .016), (0, .018)], STEEL, sides=28)] + bolts([(math.cos(a) * .108, .017, math.sin(a) * .108) for a in [math.tau * k / 8 for k in range(8)]], ALU, .010, .010), (0, 1.065, z), (0, 0, q))
    out += moved(dial(0, 0, 0, .055, 9), (0, 1.065, .682))
    out += moved(dial(0, 0, 0, .055, 9), (0, 1.065, -.682), (0, 180, 0))
    # A pump and its motor toward each aisle
    for q in (-1, 1):
        x = q * .27
        out += [box((.30, .05, .86), (x, .115, .0), WHITE, r=.006, steps=1)] + motor(x, .325, -.20 * q, .115, .30, SAGE, "z" if q < 0 else "-z")
        way = q
        out += [rod(.014, (x, .325, way * -.02), (x, .325, way * .14), STEEL), lathe([(.03, -.03), (.05, -.028), (.05, .028), (.03, .03)], ORANGE, (x, .325, way * .035), (90, 0, 0), sides=20)]
        volute = lathe([(0, -.055), (.07, -.055), (.085, -.045), (.125, -.040), (.145, -.022), (.150, 0), (.145, .022), (.125, .040), (.085, .045), (.05, .055), (.05, .085), (.075, .086), (.075, .10), (0, .10)], GUN if q < 0 else SAGE, (x, .325, way * .20), (90 * way, 0, 0), sides=32)
        out += [volute, box((.18, .16, .06), (x, .16, way * .20), GUN if q < 0 else SAGE, r=.006, steps=1)]
        out += hexes([(x + math.cos(a) * .108, .325 + math.sin(a) * .108, way * .240) for a in [math.tau * k / 10 for k in range(10)]], .007, .006 * 1, STEEL, (90 * way, 0, 0))
        # Suction from the end, delivery up and out
        out += pipe([(x, .325, way * .30), (x, .325, way * .58), (x, .62, way * .58), (x * .3, .62, way * .58), (x * .3, .80, way * .58)], .030, SAGE if q > 0 else ORANGE, .08, 16, "a")
        out += valve((x, .325, way * .46), (0, 0, 1), .028, SAGE if q > 0 else ORANGE, (q, 0, 0), .75)
        out += pipe([(x + q * .11, .36, way * .20), (x + q * .11, .56, way * .20), (x + q * .185, .60, way * .20), (x + q * .185, 1.52, way * .20), (x + q * .185, 1.52, way * .05), (0, 1.52, way * .05), (0, 1.40, way * .05)] if q > 0 else [(x + q * .11, .36, way * .20), (x + q * .11, .56, way * .20), (x + q * .185, .60, way * .20), (x + q * .185, 1.90, way * .20)], .024, ORANGE if q > 0 else SAGE, .06, 14)
        out += valve((x + q * .185, .92, way * .20), (0, 1, 0), .023, ORANGE if q > 0 else SAGE, (q, 0, 0), .75)
        # A gauge board on the frame, facing the aisle
        unit = [box((.52, .27, .018), (0, -.135, 0), PALE, r=.005)] + heads(.52, .27, 0, 0, .009, .014) + dial(-.15, .015, .010, .068, green=(.4, .7)) + dial(.03, .015, .010, .068, green=(.4, .7)) + [box((.10, .024, .003), (d, -.095, .009), CREAM, r=0) for d in (-.15, .03)]
        unit += lamp_(.15, .07, .009, "#5f9f6a r0.3 g0.6", .010) + lamp_(.20, .07, .009, "#d9a43a r0.3 g0.3", .010) + [lathe([(0, 0), (.022, 0), (.022, .006), (.017, .008), (.017, .018), (0, .02)], c, (px, -.01, .009), FRONT, sides=18) for px, c in ((.15, RED), (.205, SAGE))]
        out += moved(unit, (q * .545, .55 if False else 1.0, -.45 * q), (0, 90 * q, 0)) if False else moved(unit, (q * .548, .545, -.36 * q), (0, 90 * q, 0))
        out += cable([(q * .53, .42, -.36 * q), (q * .50, .30, -.36 * q), (q * .40, .20, -.30 * q), (x + q * .06, .40, -.20 * q)], .008, WIRE, 8)
    out += pipe([(-.12, 1.35, -.25), (-.12, 1.62, -.25), (-.12, 1.62, -.10), (-.12, 1.90, -.10)], .020, ORANGE, .06, 12) + [collar((-.12, 1.36, -.25), (0, 1, 0), .02, STEEL, .03, .8)]
    return {"Body": out}


RACK_HIGH = 1.95

def plain_lamp(x, y, z, finish, r):
    """A jewel lamp where there are many."""
    return [lathe([(r * 1.5, 0), (r * 1.4, .005), (r, .006)], ALU, (x, y, z), FRONT, sides=8), lathe([(r, .005), (r * .6, .011), (0, .013)], finish, (x, y, z), FRONT, sides=8)]


def racks():
    """Cabinets back to back: the station's electrics toward the east aisle, and canisters toward the west. 1.06 deep, 1.56 long."""
    out = []
    bay = .505
    # East: three bays of instruments, on +X
    for n in range(3):
        unit = [box((bay, RACK_HIGH - .07, .50), (0, .07, -.02), WHITE, r=.010), box((bay - .03, .07, .44), (0, 0, -.02), GUN, r=.003, steps=1), frame(bay - .012, RACK_HIGH - .09, .022, .008, ALU, (0, 1.01, .232), corner=.010, r=.002)]
        z, y = .236, .13
        rows = [[(.40, "vent"), (.18, "jacks"), (.22, "dials"), (.13, "switches"), (.22, "scope"), (.13, "lamps"), (.18, "vent"), (.24, "drawer")],
                [(.24, "drawer"), (.24, "drawer"), (.22, "vent"), (.18, "switches"), (.22, "dials"), (.22, "dials"), (.13, "lamps"), (.24, "vent")],
                [(.36, "vent"), (.24, "reel"), (.13, "jacks"), (.13, "switches"), (.22, "dials"), (.13, "knobs"), (.18, "lamps"), (.31, "vent")]][n]
        scale = (RACK_HIGH - .20) / sum(h for h, _ in rows)
        for h, what in rows:
            h *= scale
            m = y + h / 2
            w = bay - .060
            tone = {"vent": SAGE, "drawer": PALE, "scope": PALE, "reel": PALE}.get(what, SAGE)
            unit += [box((w, h - .006, .006), (0, m - h / 2 + .003, z), tone, r=.0015, steps=1)] + heads(w, h - .006, 0, m, z + .003, .011, r=.0042)
            t = z + .003
            if what == "vent":
                unit += louvers(w - .07, h - .06, 0, m, t, tone, max(3, int(h / .032)))
            elif what == "jacks":
                unit += [lathe([(.0035, .003), (.0065, .004), (.0065, 0)], BRASS, (-.17 + .031 * k, m + .028 - .030 * j, t), FRONT, sides=6) for k in range(12) for j in range(3)]
                unit += cable([(-.10, m + .03, t + .004), (-.10, m + .02, t + .05), (-.03, m - .06, t + .06), (.05, m - .02, t + .05), (.053, m, t + .004)], .0035, V_ + "#a5381f", 6)
                unit += cable([(.02, m + .03, t + .004), (.03, m, t + .045), (.09, m - .07, t + .05), (.145, m - .05, t + .04), (.146, m - .03, t + .004)], .0035, V_ + "#c9b67e", 6)
            elif what == "dials":
                unit += dial(-.115, m + .012, t, .066, green=(.3, .6)) + dial(.045, m + .012, t, .066)
                unit += [rod(.0016, (-.115, m + .012, t + .0105), (-.115 - .030, m + .056, t + .0105), RED, 6), rod(.0016, (.045, m + .012, t + .0105), (.045 + .018, m + .064, t + .0105), RED, 6)]
                unit += knob(.165, m + .05, t, .015, BLACK, 40) + knob(.165, m - .02, t, .015, BLACK, -60)
            elif what == "switches":
                for k in range(8):
                    unit += toggle(-.168 + .048 * k, m, t, (k * 5 + n) % 3 > 0) + [box((.030, .010, .0015), (-.168 + .048 * k, m - .034, t), CREAM, r=0)]
            elif what == "lamps":
                for k in range(16):
                    unit += plain_lamp(-.175 + .050 * (k % 8), m + .018 - .036 * (k // 8), t, ("#5f9f6a r0.3 g0.7", "#d9a43a r0.3 g0.7", E_ + "#c9d2c9", E_ + "#4b7a54")[(k * 7 + n) % 4], .0072)
            elif what == "knobs":
                for k in range(5):
                    unit += knob(-.15 + .075 * k, m, t, .017, BLACK, 50 - 37 * k)
            elif what == "scope":
                unit += [lathe([(.050, .001), (.050, .012), (.056, .018), (.064, .016), (.068, 0)], ALU, (-.08, m, t), FRONT, sides=28), lathe([(0, .008), (.030, .0068), (.050, .003)], "#16301f r0.15 g0.0", (-.08, m, t), FRONT, sides=24)]
                unit += [box((.082, .0014, .0004), (-.08, m - .0007, t + .0085), "#8fe0a0 r0.4 g1.4", r=0)]
                for k in range(4):
                    unit += knob(.06 + .06 * (k % 2), m + .035 - .065 * (k // 2), t, .015, BLACK, 70 * k)
            elif what == "reel":
                for sx in (-1, 1):
                    unit += [lathe([(0, .012), (.082, .012), (.084, .014), (.082, .016), (.03, .016), (.03, .020), (0, .020)], ALU, (sx * .092, m + .012, t), FRONT, sides=32), lathe([(.03, .003), (.062 if sx < 0 else .045, .003), (.062 if sx < 0 else .045, .011), (.03, .011)], V_ + "#4a2c1c", (sx * .092, m + .012, t), FRONT, sides=28)]
                    unit += [disc(.012, .0012, sx * .092 + math.cos(a) * .055, m + .012 + math.sin(a) * .055, t + .0155, V_ + "#4a2c1c", 12) for a in (.5, 2.6, 4.7)]
                unit += [box((.10, .024, .022), (0, m - .095, t), GUN, r=.003, steps=1)]
            elif what == "drawer":
                unit += grip(0, m + .03, t, .14, ORANGE) + label(.10, .032, 0, m + .085, t)
            y += h
        out += moved(unit, (.265, 0, (1 - n) * .520), (0, 90, 0))
    # West: a frame of canisters, three wide and five high, each with a handle, and a manifold up the middle
    w = 1.56
    unit = [box((w, .10, .50), (0, .0, -.02), DARK, r=.008), box((w, .05, .50), (0, RACK_HIGH - .05, -.02), ALU, r=.006)] + [box((.040, RACK_HIGH - .14, .48), (x, .095, -.02), PALE, r=.005, steps=1) for x in (-.76, -.255, .255, .76)]
    unit += [box((w - .06, RACK_HIGH - .15, .02), (0, .10, -.24), DARK, r=0)]
    for j in range(5):
        y = .285 + .335 * j
        unit += [box((w - .07, .018, .44), (0, y - .165, -.02), PALE, r=.003, steps=1)]
        for i in range(3):
            x = (i - 1) * .508
            if (i, j) == (2, 1): # One is out for a change. Its mouth shows.
                unit += [lathe([(.05, .02), (.095, .02), (.10, .01), (.10, 0)], ALU, (x, y, -.21), FRONT, sides=24), lathe([(0, .004), (.05, .004)], RUBBER, (x, y, -.21), FRONT, sides=16)]
                continue
            c = [(.138, .004), (.142, .030), (.136, .05), (.136, .33), (.139, .336), (.139, .35), (.134, .36), (.060, .368), (.055, .380), (0, .382)]
            unit += [lathe(c, (WHITE, WHITE, SAGE)[(i + j) % 3 if j != 3 else 0], (x, y, -.17), FRONT, sides=16)]
            unit += [collar((x, y, .10), (0, 0, 1), .1365, ORANGE if j != 3 else YELLOW, .022, .012, 20)] + grip(x, y, .205, .11, BLACK)
    for i in (0, 1): # Header pipes between the columns
        x = -.255 + .51 * i
        unit += pipe([(x, .12, .235), (x, RACK_HIGH + .06, .235)], .020, SAGE if i == 0 else ORANGE, .05, 14)
        for j in range(5):
            y = .285 + .335 * j
            if j == 3 - i:
                unit += valve((x, y, .235), (0, 1, 0), .019, SAGE if i == 0 else ORANGE, (0, 0, 1), .55, BLACK)
            for q in (-1, 1):
                unit += pipe([(x, y + .09, .235), (x + q * .085, y + .09, .235), (x + q * .13, y + .06, .19)], .0085, STEEL, .03, 8, rings=False)
    out += moved(unit, (-.275, 0, 0), (0, -90, 0))
    # The ends: a panel with a door
    for q in (-1, 1):
        end = [box((1.04, RACK_HIGH - .02, .018), (0, .0, 0), WHITE, r=.004, steps=1)] + leaf(.44, 1.10, -.26, 1.05, .009, PALE) + leaf(.44, 1.10, .26, 1.05, .009, PALE, hinge=1) + louvers(.80, .16, 0, .24, .009, WHITE, 6)
        out += moved(end, (0, 0, q * .790), (0, 0 if q > 0 else 180, 0))
    return {"Body": out}


# --- Overhead

def runs(west):
    """The mains along a long wall, 9.7 m, in brackets, with a drop to each machine. They hang under the curve of the ceiling."""
    long, out = 9.7, []
    mains = ((SAGE, .032, .060), (STEEL, .019, .125), (BRASS, .014, .170)) if west else ((ORANGE, .032, .060), (SAGE, .026, .130), (STEEL, .017, .185))
    y = 2.300
    for k, (tone, r, z) in enumerate(mains):
        level = y - (0 if k == 0 else .006)
        out += pipe([(-long / 2 + .06 * k, level, z), (long / 2 - .06 * k, level, z)], r, tone, .06, 16, rings=False)
        for q in (-1, 1):
            e = q * (long / 2 - .06 * k)
            out += placed([lathe([(r, -.02), (r * 1.5, -.018), (r * 1.5, .012), (r * 1.1, .018), (0, .02)], STEEL, sides=16)], (e, level, z), (q, 0, 0))
        for n in range(4):
            x = -long / 2 + .7 + (long - 1.4) * n / 3 + .11 * k
            out += flange((x, level, z), (1, 0, 0), r, STEEL if k else tone, 18)
    for n in range(8): # Brackets
        x = -long / 2 + .32 + (long - .64) * n / 7
        out += [box((.036, .10, .006), (x, y - .075, .003), ALU, r=.001, steps=1), box((.036, .006, .225), (x, y - .048, .115), ALU, r=.001, steps=1), solid([(x - .003, y - .12, .006), (x + .003, y - .12, .006), (x + .003, y - .048, .006), (x - .003, y - .048, .006), (x - .003, y - .048, .20), (x + .003, y - .048, .20)], [(0, 1, 2, 3), (0, 4, 5, 1), (0, 3, 4), (1, 5, 2), (3, 2, 5, 4)], ALU)]
        for tone, r, z in mains:
            out += [tube([(x, y - .045, z - r - .004), (x, y, z - r - .004), (x, y + r * .8, z - r * .6), (x, y + r + .003, z), (x, y + r * .8, z + r * .6), (x, y, z + r + .004), (x, y - .045, z + r + .004)], .0032, STEEL, sides=6)]
    def drop(x, k, low, way=None):
        """A tee in main k, with a pipe down to `low`."""
        tone, r, z = mains[k]
        level = y - (0 if k == 0 else .006)
        done = [collar((x, level, z), (1, 0, 0), r, STEEL, r * 3.4, .18)] + pipe([(x, level, z), (x, low, z)] if way is None else [(x, level, z), (x, (level + low) / 2, z), (x + way[0], (level + low) / 2, way[1]), (x + way[0], low, way[1])], r * .62, tone, .035, 12)
        return done + [collar((x, level - r - .012, z), (0, 1, 0), r * .62, STEEL, .02, .4)]
    if west: # Water at x -1.66, the scrubber at .29, oxygen at 2.44
        out += drop(-1.66 - .80, 1, 2.15, (0, .060)) + drop(.29 + .29, 0, 2.02) + drop(2.44 - .18, 2, 2.08, (0, .060)) + drop(2.44 + .62, 2, 2.10, (0, .060))
        out += drop(4.10, 0, 1.84, (.46, .89)) + drop(4.35, 1, 1.84, (.21, .31)) # Both tanks in the corner
    else: # The board at -2.39, the cell at 2.26
        out += drop(2.26 - .70, 1, 1.90, (0, .20)) + drop(2.26 + .70, 0, 1.90, (0, .20))
        out += cable([(-3.30, 2.262, .075), (-3.30, 2.275, .10), (-3.2, 2.262, .23), (-1.2, 2.262, .235), (1.1, 2.262, .235), (1.4, 2.25, .23), (1.45, 1.90, .18)], .012, WIRE, 8)
        out += cable([(-1.77, 2.262, .075), (-1.77, 2.27, .11), (-1.65, 2.255, .245), (1.0, 2.255, .25), (1.32, 2.24, .24), (1.36, 1.90, .18)], .012, V_ + "#8a2f1c", 8)
    return {"Body": out}


def overhead():
    """Ducts, pipes and a cable tray under the ceiling, from the machines in the middle to both walls. The origin is the air plant's place on the floor."""
    out = []
    # A round duct north and south of the plant's head, with registers
    for q in (-1, 1):
        far = 2.95 if q < 0 else 2.60
        duct = pipe([(0, 2.72, q * .28), (0, 2.72, q * far)], .150, ALU, .2, 28, rings=False)
        out += duct + [collar((0, 2.72, q * z), (0, 0, 1), .150, STEEL, .022, .05, 28) for z in (.36, 1.0, 1.65, 2.3)] + placed([lathe([(0, 0), (.150, 0), (.156, -.012), (.156, .0), (.150, .014), (0, .016)], ALU, sides=28)], (0, 2.72, q * far), (0, 0, q))
        for z in (.95, 2.05): # A strap to the ceiling
            out += [tube([(math.cos(a) * .156, 2.72 + math.sin(a) * .156, q * z + .10) for a in [math.pi * k / 10 + math.pi for k in range(11)]], .006, STEEL, sides=6)] + [rod(.005, (sx * .156, 2.72, q * z + .10), (sx * .156, 2.895, q * z + .10), STEEL, 6) for sx in (-1, 1)]
        for sx in (-1, 1):
            unit = [solid([(-.15, -.07, 0), (.15, -.07, 0), (.15, .07, 0), (-.15, .07, 0), (-.17, -.085, .12), (.17, -.085, .12), (.17, .085, .12), (-.17, .085, .12)], [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], ALU), frame(.36, .19, .014, .010, PALE, (0, 0, .122), corner=.008, r=.002)] + louvers(.32, .15, 0, 0, .120, PALE, 6)
            out += moved(unit, (sx * .10, 2.70, q * 1.45), (0, 90 * sx, 0))
    # Water and coolant from the skid to the walls, over the aisles. The skid stands 2.25 south
    s_ = 2.25
    out += pipe([(-.455, 1.88, s_ - .20), (-.455, 2.50, s_ - .20), (-2.30, 2.50, s_ - .20), (-2.60, 2.294, s_ - .20), (-2.795, 2.294, s_ - .20)], .020, STEEL, .07, 12, joints=(.45,))
    out += pipe([(-.12, 1.88, s_ - .10), (-.12, 2.42, s_ - .10), (2.30, 2.42, s_ - .10), (2.60, 2.300, s_ - .10), (2.86, 2.300, s_ - .10)], .020, ORANGE, .07, 12, joints=(.5,))
    # Air from the canisters. The racks stand 1.80 north
    n = -1.80
    for i, tone in enumerate((SAGE, ORANGE)):
        z = n + (.255 - .51 * i) * -1
        out += pipe([(-.51, RACK_HIGH + .04, z), (-.51, 2.44 - .08 * i, z), (-.51, 2.44 - .08 * i, -.62 - .12 * i), (-.30, 2.44 - .08 * i, -.24)], .020, tone, .07, 12)
    out += pipe([(-.51, 2.44, n - .1), (-2.30, 2.44, n - .1), (-2.60, 2.300, n - .1), (-2.86, 2.300, n - .1)], .020, SAGE, .07, 12, joints=(.4,))
    # A tray of cables from the racks to the breaker board
    for a, c in (((.27, n), (2.45, n)),):
        z = c[1] - .35
        for q in (-1, 1):
            out += [box((2.25, .045, .006), (1.36, 2.33, z + q * .14), ALU, r=.001, steps=1)]
        out += [box((.022, .006, .28), (.32 + .16 * k, 2.332, z), ALU, r=0) for k in range(14)] + [rod(.005, (x, 2.35, z + q * .15), (x, 2.895, z + q * .15), STEEL, 6) for x in (.5, 1.9) for q in (-1, 1)]
        for k in range(7):
            w = (k * 37 % 11 - 5) * .001
            out += cable([(.24 + .02 * k, 1.94, z + .10 - .034 * k), (.24 + .02 * k, 2.28, z + .10 - .034 * k), (.34, 2.348, z + .10 - .034 * k), (1.0, 2.347, z + .10 - .034 * k + w * 6), (1.9, 2.347, z + .10 - .034 * k - w * 6), (2.52, 2.347, z + .10 - .034 * k), (2.72, 2.30, z + .10 - .030 * k), (2.80, 2.24, z + .10 - .030 * k)], .0075 + .001 * (k % 3), (WIRE, V_ + "#6d7770", V_ + "#8a2f1c", WIRE)[k % 4], 6)
    return {"Body": out}


# --- By the walls

def tanks():
    """Hydrogen and nitrogen, in stitched blankets, with frost valves. 1.15 wide."""
    out = [box((1.16, .06, .60), (0, .0, .33), DARK, r=.008)]
    for i, x in enumerate((-.29, .29)):
        out += quilt(.245, 1.25, x, .30, .33, (C_ + "#dcdad0", C_ + "#d6cfae")[i], rows=6, around=10, deep=.011)
        for k in range(3):
            a = math.tau * k / 3 + .5
            out += [rod(.018, (x + math.cos(a) * .17, .06, .33 + math.sin(a) * .17), (x + math.cos(a) * .17, .28, .33 + math.sin(a) * .17), STEEL, 10)]
        tone = (ORANGE, SAGE)[i]
        out += [lathe([(.05, 0), (.05, .03), (.034, .036), (.034, .07), (0, .07)], STEEL, (x, 1.635, .33), sides=20)] + pipe([(x, 1.69, .33), (x, 1.86, .33), (x, 1.86, .10), (x, 2.20, .10)] if False else [(x, 1.69, .33), (x, 1.84, .33)], .017, tone, .06, 12) + valve((x, 1.78, .33), (0, 1, 0), .016, BRASS, (0, 0, 1), 1.0, tone)
        out += [box((.17, .10, .004), (x, .96, .588), CREAM, r=.001, steps=1), box((.17, .018, .005), (x, 1.045, .588), tone, r=0)]
        out += moved(dial(0, 0, 0, .042, 7), (x, 1.42, .592)) + [box((.10, .10, .02), (x, 1.37, .574), STEEL, r=.004, steps=1)]
        out += pipe([(x, .22, .33), (x, .16, .33), (x, .16, .61)], .013, STEEL, .04, 10) + valve((x, .16, .54), (0, 0, 1), .012, BRASS, (0, 1, 0), .9, tone)
    return {"Body": out}


def chest():
    """A tool chest on wheels, with a tray of small parts on it. 0.95 wide."""
    out = [box((.95, .76, .44), (0, .11, .24), RED if False else SAGE, r=.010), box((.97, .020, .46), (0, .870, .24), RUBBER, r=.004, steps=1), box((.90, .03, .40), (0, .085, .24), GUN, r=.003, steps=1)]
    for sx in (-1, 1):
        for z in (.09, .39):
            out += [lathe([(0, -.016), (.036, -.016), (.040, -.012), (.040, .012), (.036, .016), (0, .016)], RUBBER, (sx * .40, .040, z), (0, 0, 90), sides=20), box((.05, .035, .03), (sx * .40, .06, z), STEEL, r=.002, steps=1)]
    y = .14
    for h, cols in ((.20, 1), (.16, 1), (.115, 2), (.115, 2), (.09, 3)):
        w = .91 / cols
        for c in range(cols):
            x = -.455 + w * (c + .5)
            out += [panel(w - .010, h - .010, .014, SAGE, (x, y + h / 2, .464), corner=.006, r=.003), panel(w - .002, h - .002, .002, RUBBER, (x, y + h / 2, .4595), corner=.008, r=0)]
            out += grip(x, y + h * .66, .471, min(.34, w * .55), ALU, r=.005, out_=.022) + [box((.07, .022, .002), (x + (w * .32 if cols < 3 else 0), y + h * .26, .471), CREAM, r=0)]
        y += h
    # On top: a steel tray, a drill case, a coil of hose
    out += [box((.36, .006, .24), (-.24, .892, .22), STEEL, r=0)] + [box(size, at, STEEL, r=.002, steps=1) for size, at in (((.36, .035, .006), (-.24, .892, .10)), ((.36, .035, .006), (-.24, .892, .34)), ((.006, .035, .24), (-.42, .892, .22)), ((.006, .035, .24), (-.06, .892, .22)))]
    out += hexes([(-.38 + .055 * (k % 6) + .01 * (k * 7 % 3), .900, .15 + .06 * (k // 6) + .008 * (k % 2)) for k in range(16)], .011, .012, BRASS, (0, 25, 0))
    out += [tube([(.22 + (.115 + .003 * (k % 3)) * math.cos(k * .42), .905 + .0009 * k, .23 + (.115 + .003 * (k % 3)) * math.sin(k * .42)) for k in range(60)], .010, V_ + "#8a2f1c", sides=8)]
    return {"Body": out}


def workbench():
    top = [box((2.3, .045, .72), (0, .865, .38), "airport_oak #b08a5c", r=.008)]
    for t in top:
        wood(t, "#a98253", 2, 1.0)
    out = [box((2.3, .030, .012), (0, .872, .742), ALU, r=.003, steps=1), box((2.24, .05, .05), (0, .815, .69), DARK, r=.005, steps=1), box((2.24, .05, .05), (0, .815, .08), DARK, r=.005, steps=1)]
    for x in (-1.1, -.02 if False else .47, 1.1):
        out += [box((.05, .82, .05), (x, .0, z), DARK, r=.005, steps=1) for z in (.08, .69)] + [box((.04, .04, .58), (x, .20, .38), DARK, r=.004, steps=1), box((.07, .008, .07), (x, 0, .69), STEEL, r=.001, steps=1)]
    out += [box((1.55, .022, .56), (-.31, .235, .37), DARK, r=.004, steps=1), box((.54, .615, .60), (.78, .225, .375), SAGE, r=.008)]
    # On the shelf below: crates, a coil of cable, a toolbox, a spare motor
    out += motor(-.80, .392, .38, .10, .26, SAGE)
    out += [box((.36, .19, .26), (-.32, .258, .36), E_ + "#7f3a24", r=.008), box((.37, .012, .27), (-.32, .40, .36), E_ + "#6e301d", r=.004, steps=1)] + grip(-.32, .458, .36, .13, STEEL) + [box((.03, .035, .008), (-.32 + q * .11, .385, .492), STEEL, r=.002, steps=1) for q in (-1, 1)]
    out += [tube([(.12 + .125 * math.cos(k * .5), .268 + .0014 * k, .37 + .125 * math.sin(k * .5)) for k in range(90)], .011, WIRE, sides=8)]
    # At the back: jars of small parts, a radio of parts, a roll of solder, a tray
    for i in range(5):
        x = -1.02 + .078 * i
        out += [lathe([(0, 0), (.033, 0), (.035, .004), (.035, .068), (.028, .078)], "#dfe8e2 r0.08 a0.3", (x, .910, .12), sides=20), lathe([(0, 0), (.031, 0), (.031, .010), (0, .012)], SAGE, (x, .985, .12), sides=20)]
        out += hexes([(x + .017 * math.cos(k * 2.4) * (k % 3) / 2, .914 + .006 * (k // 3), .12 + .017 * math.sin(k * 2.4) * (k % 3) / 2) for k in range(10 + 3 * (i * 3 % 4))], .0065, .005, (BRASS, STEEL, ORANGE, BLACK, ALU)[i], (0, 0, 0))
    # What is being mended: a brass plate on feet, standing up
    out += [box((.62, .022, .24), (-.1, .910, .34), E_ + "#5c3d28", r=.006), panel(.60, .36, .012, BRASS, (-.1, 1.110, .260), corner=.022, r=.002)] + screws([(-.1 + sx * .275, 1.110 + sy * .155, .266) for sx in (-1, 1) for sy in (-1, 1)], STEEL, .007)
    out += [box((.026, .05, .040), (-.1 + sx * .22, .930, .275), BRASS, r=.003, steps=1) for sx in (-1, 1)]
    # The vise's body
    v = -.95
    out += [box((.16, .018, .17), (v, .910, .56), DARK, r=.004, steps=1), lathe([(0, 0), (.055, 0), (.055, .012), (.040, .018), (.040, .028), (0, .028)], DARK, (v, .926, .56), sides=20), box((.10, .05, .16), (v, .945, .55), DARK, r=.008, steps=1), box((.13, .055, .030), (v, .985, .628), DARK, r=.004, steps=1), box((.126, .020, .010), (v, 1.018, .642), STEEL, r=.001, steps=1), box((.06, .012, .07), (v, 1.0, .50), DARK, r=.003, steps=1)]
    # A soldering iron on its stand, pliers, a rag
    out += [box((.13, .008, .07), (.62, .910, .52), STEEL, r=.002, steps=1), limb([(.60, .955, .52), (.70, .985, .52)], [.004, .004], STEEL, 8), limb([(.70, .985, .52), (.715, .990, .52), (.80, 1.015, .52), (.82, 1.02, .52)], [.008, .011, .012, .006], ORANGE, 12)] + [tube([(.645 + .012 * math.cos(k * 1.1) * 0 + .0022 * k, .965 + .0007 * k + .016 * math.cos(k * 1.1), .52 + .016 * math.sin(k * 1.1)) for k in range(30)], .0016, STEEL, sides=5)]
    out += cable([(.82, 1.02, .52), (.90, .99, .50), (.98, .92, .40), (1.05, .916, .20), (1.09, .92, .05)], .004, WIRE, 6)
    return {"Body": out, "Top": top}


def pegboard():
    """A board with a painted shadow behind each tool. The last shadow has nothing over it. 1.55 wide, from y 0."""
    back = [box((1.55, .62, .014), (0, 0, .012), SAGE, r=.003, steps=1), frame(1.55, .62, .020, .024, ALU, (0, .31, .012), corner=.006, r=.003)]
    holes = [(-.72 + .048 * i, .055 + .048 * j) for i in range(31) for j in range(11)]
    back.append(_quads([(x, y, .0193, .0065) for x, y in holes], E_ + "#3c4a42"))
    shade_ = E_ + "#46564c"
    tools, z = [], .034

    def add(outline, x, y, deep, finish, turn=0, r=.0015, holes_=(), at=None):
        a = math.radians(turn)
        spin = lambda p: (x + p[0] * math.cos(a) - p[1] * math.sin(a), y + p[0] * math.sin(a) + p[1] * math.cos(a))
        tools.append(cut_out([spin(p) for p in outline], deep, finish, (0, 0, at or z), r=r, holes=[[spin(p) for p in h] for h in holes_]))
        back.append(cut_out([spin((p[0] * 1.10, p[1] * 1.03 + (.002 if p[1] > 0 else -.002))) for p in outline], .0012, shade_, (.007, -.008, .0200), r=0))

    def spanner(l):
        k = .013 + l * .035
        out = []
        for a in [math.radians(q) for q in range(-60, 241, 30)]: # The ring end below
            out.append((k * math.cos(-a + math.pi) * 1.0, -l / 2 + k * math.sin(-a + math.pi) * 1.0))
        jaw = [(-k * .45, l / 2 - k), (-k * 1.15, l / 2), (-k * 1.0, l / 2 + k * .8), (-k * .5, l / 2 + k * 1.05), (-k * .5, l / 2 + k * .15), (0, l / 2 - k * .15), (k * .5, l / 2 + k * .15), (k * .5, l / 2 + k * 1.05), (k * 1.0, l / 2 + k * .8), (k * 1.15, l / 2), (k * .45, l / 2 - k)]
        ring_ = [(k * math.sin(a), -l / 2 - k * math.cos(a)) for a in [math.radians(q) for q in range(150, -151, -30)]]
        return jaw + ring_, [[(k * .55 * math.cos(math.tau * q / 6), -l / 2 + k * .55 * math.sin(math.tau * q / 6)) for q in range(6)]]
    for i, l in enumerate((.29, .255, .22, .185, .155)):
        o, h = spanner(l)
        add(o, -.70 + .070 * i, .53 - l / 2, .007, ALU, holes_=h)
        tools += [rod(.003, (-.70 + .070 * i, .505, .018), (-.70 + .070 * i, .505, .045), STEEL, 6)]
    for i, tone in enumerate((ORANGE, YELLOW, ORANGE, BLACK)): # Screwdrivers
        x, l = -.33 + .062 * i, .12 + .028 * (i % 3)
        tools += [lathe([(0, 0), (.009, .003), (.0125, .015), (.0115, .035), (.0135, .060), (.0130, .085), (.007, .098), (.006, .10)], tone, (x, .43, z), (180, 0, 0), sides=10) if False else lathe([(.005, 0), (.0115, .006), (.0135, .030), (.0115, .058), (.0128, .080), (.009, .094), (0, .097)], tone, (x, .43, z), sides=10), rod(.0032, (x, .43 - l, z), (x, .435, z), ALU, 8), box((.008, .012, .002), (x, .43 - l - .010, z), ALU, r=0)]
        back.append(cut_out([(x - .015, .43), (x + .015, .43), (x + .015, .53), (x - .015, .53)], .0012, shade_, (.007, -.008, .0200)))
        back.append(cut_out([(x - .005, .42 - l), (x + .005, .42 - l), (x + .005, .432), (x - .005, .432)], .0012, shade_, (.007, -.008, .0200)))
    # A hammer
    x = .02
    tools += [limb([(x, .17, z), (x, .30, z), (x, .47, z)], [.0135, .0095, .0085], E_ + "#a98253", 10, .8), limb([(x - .058, .478, z), (x - .030, .478, z), (x + .012, .478, z), (x + .028, .478, z), (x + .046, .478, z), (x + .056, .478, z)], [.006, .012, .013, .010, .0155, .0150], GUN, 12)]
    back.append(cut_out([(x - .062, .462), (x - .014, .462), (x - .014, .165), (x + .014, .165), (x + .014, .462), (x + .062, .462), (x + .062, .500), (x - .062, .500)], .0012, shade_, (.007, -.008, .0200)))
    # Two pairs of pliers and a pair of snips
    for x, tone, nose in ((.14, V_ + "#a5381f", .065), (.24, V_ + "#a5381f", .035), (.34, V_ + "#c89a34", .085)):
        for q in (-1, 1):
            tools.append(limb([(x + q * .008, .37, z), (x + q * .020, .33, z), (x + q * .026, .27, z), (x + q * .018, .205, z)], [.006, .0072, .0072, .0055], tone, 8))
            tools.append(solid([(x + q * a, .37 + b, z + c) for a, b in ((0, 0), (.014, .005), (.012, .030), (.0035, .030 + nose), (0, .030 + nose)) for c in (-.005, .005)], [(0, 2, 4, 6, 8), (1, 9, 7, 5, 3), (0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (6, 7, 9, 8), (8, 9, 1, 0)], GUN))
        tools += [lathe([(0, 0), (.009, 0), (.009, .003), (0, .004)], STEEL, (x, .383, z + .004), FRONT, sides=12)]
        back.append(cut_out([(x - .034, .195), (x + .034, .195), (x + .034, .33), (x + .016, .40), (x + .008, .405 + nose), (x - .008, .405 + nose), (x - .016, .40), (x - .034, .33)], .0012, shade_, (.007, -.008, .0200)))
    # A hacksaw, and a try square below
    saw = [(-.20, .10), (-.185, .10), (-.185, .155), (.10, .155), (.10, .10), (.115, .10), (.115, .168), (-.20, .168)]
    add(saw, -.45, 0, .008, STEEL)
    tools += [box((.30, .014, .0016), (-.4925, .098, z), GUN, r=0), limb([(-.335, .105, z), (-.31, .115, z), (-.27, .085, z), (-.262, .055, z)], [.008, .012, .013, .010], ORANGE, 10, 1.0)]
    # A roll of tape, a coil of wire and a pair of goggles on pegs
    for x, y, r, tone in ((.50, .47, .050, BLACK), (.50, .34, .042, C_ + "#d8d4c4")):
        tools += [lathe([(r * .55, -.012), (r, -.012), (r, .012), (r * .55, .012), (r * .55, -.012)], tone, (x, y, .044), FRONT, sides=28), rod(.004, (x, y + r * .5, .018), (x, y + r * .5, .07), STEEL, 6)]
    tools += [tube([(.18 + .055 * math.cos(k * .5), .11 + .055 * math.sin(k * .5), .028 + .0005 * k) for k in range(50)], .003, COPPER, sides=5), rod(.004, (.18, .16, .018), (.18, .16, .07), STEEL, 6)]
    # The last shape has nothing over it: an adjustable wrench, the largest
    o, h = spanner(.27)
    back.append(cut_out([(.68 + p[0] * 1.15, .35 + p[1]) for p in o], .0012, shade_, (0, 0, .0200)))
    tools += [rod(.003, (.68, .46, .018), (.68, .46, .045), STEEL, 6)]
    return {"Body": back + tools}


def _quads(list_, finish):
    """Small dark holes: squares of (x, y, z, size) that face +Z."""
    points, faces = [], []
    for x, y, z, s_ in list_:
        k = len(points)
        h = s_ / 2
        points += [(x - h, y - h, z), (x + h, y - h, z), (x + h, y + h, z), (x - h, y + h, z)]
        faces.append((k, k + 1, k + 2, k + 3))
    return solid(points, faces, finish, close=False)


def stool():
    cushion = lathe([(0, .006), (.12, .006), (.166, .010), (.176, .022), (.178, .038), (.170, .056), (.150, .066), (.10, .070), (.02, .066), (0, .064)], SEAT, (0, .55, 0), sides=36, crease=70)
    out = [cushion, tube([(.1765 * math.cos(math.tau * k / 36), .5745, .1765 * math.sin(math.tau * k / 36)) for k in range(37)], .0035, LEATHER if False else SEAT, sides=6), lathe([(0, .0), (.018, 0), (.016, .003), (0, .004)], SEAT, (0, .614, 0), sides=12)]
    out += [lathe([(0, 0), (.155, 0), (.158, .004), (.158, .012), (0, .012)], ALU, (0, .543, 0), sides=32), lathe([(.024, .20), (.024, .47), (.036, .475), (.05, .54), (0, .54)], ALU, sides=20), lathe([(.030, .08), (.030, .33), (.034, .332), (.034, .345), (.026, .348)], STEEL, sides=20)]
    for k in range(5):
        a = .3 + math.tau * k / 5
        s_, c = math.sin(a), math.cos(a)
        out += [limb([(.02 * s_, .115, .02 * c), (.10 * s_, .105, .10 * c), (.20 * s_, .060, .20 * c), (.255 * s_, .040, .255 * c)], [.020, .018, .014, .013], ALU, 10, .8), lathe([(0, 0), (.020, 0), (.020, .018), (.013, .03), (0, .03)], RUBBER, (.250 * s_, 0, .250 * c), sides=14)]
    out += [tube([(.165 * math.cos(math.tau * k / 32), .235, .165 * math.sin(math.tau * k / 32)) for k in range(33)], .009, ALU, sides=10)] + [rod(.006, (0, .235, 0), (.165 * math.cos(a), .235, .165 * math.sin(a)), ALU, 8) for a in (.3, 2.4, 4.5)]
    return {"Body": out}


SIGHTS = lambda *a: list(a)
MODELS = {
    "board": (board, [((.9, 1.7, 2.6), (0, 1.15, .1), 32), ((-.4, 1.5, 1.0), (-.55, 1.35, .17), 35)]),
    "cell": (cell, [((1.0, 1.5, 2.5), (0, .95, .3), 32), ((-.5, 1.5, 1.5), (-.3, 1.0, .4), 35)]),
    "pump": (pump, [((.9, 1.4, 1.9), (0, 1.0, .2), 32)]),
    "battery": (battery, [((.6, 1.4, 1.7), (0, .5, .25), 35)]),
    "water": (water, [((.8, 1.5, 2.4), (0, 1.1, .2), 32)]),
    "scrubber": (scrubber, [((.8, 1.5, 2.3), (0, 1.1, .3), 32)]),
    "oxygen": (oxygen, [((.8, 1.5, 2.4), (0, 1.1, .2), 32)]),
    "air": (air, [((1.5, 1.6, 3.0), (0, 1.4, 0), 32)]),
    "skid": (skid, [((2.2, 1.5, 1.6), (0, .8, 0), 32), ((-2.2, 1.5, -.9), (0, .8, 0), 32)]),
    "racks": (racks, [((2.2, 1.5, 1.6), (0, 1, 0), 30), ((-2.2, 1.5, 1.4), (0, 1, 0), 30)]),
    "runs_west": (lambda: runs(True), [((1.0, 1.7, 2.5), (.3, 2.2, 0), 28)]),
    "runs_east": (lambda: runs(False), [((1.0, 1.7, 2.5), (.3, 2.2, 0), 28)]),
    "overhead": (overhead, [((2.9, 1.0, 4.5), (0, 2.4, 0), 24)]),
    "tanks": (tanks, [((.6, 1.5, 2.6), (0, .95, .3), 34)]),
    "chest": (chest, [((.6, 1.4, 1.7), (0, .5, .2), 34)]),
    "workbench": (workbench, [((.6, 1.6, 2.2), (0, .7, .3), 32)]),
    "pegboard": (pegboard, [((.2, .5, 1.5), (0, .3, 0), 34)]),
    "stool": (stool, [((.6, .9, 1.0), (0, .3, 0), 40)]),
}

if __name__ == "__main__":
    make(MODELS, "moon_works")
