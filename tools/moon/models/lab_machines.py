#!/usr/bin/env python3
"""Sculpts the laboratory's machines. Where one has a script, the parts that move are nodes of their own,
with their origin where the script turns them.

  python3 tools/moon/models/lab_machines.py [NAME...] [--look]
"""
from lab_kit import *
from lab_furniture import flask

KNEE = "moon_enamel #7d8f80"


def pump(at, turn=(0, 0, 0), color=SAGE):
    """A two-stage roughing pump with its motor, 0.5 m long along x."""
    m = [box((.5, .03, .17), (0, 0, 0), IRON, .004), cut_out(rounded(.17, .2, .04), .19, color, (-.12, .135, 0), (0, 90, 0), r=.006), box((.19, .02, .11), (-.12, .235, 0), color, .005)]
    m += [lathe([(.05, 0), (.07, .004), (.075, .02), (.075, .15), (.07, .17), (.04, .19), (0, .19)], IRON, (.02, .135, 0), (0, 0, -90), sides=20)] + [lathe([(.078, 0), (.078, .004), (.07, .005), (.07, -.001)], IRON, (.06 + i * .016, .135, 0), (0, 0, -90), sides=20) for i in range(7)]
    m += [lathe([(.025, 0), (.025, .05), (.034, .052), (.034, .064), (.02, .066)], STEEL, (-.16, .25, 0), sides=16), lathe([(.022, 0), (.022, .03), (.027, .034), (.027, .07), (0, .075)], BRASS, (-.07, .25, .0), sides=12), lathe([(.018, 0), (.018, .004), (.013, .005), (0, .005)], "#c9a040 r0.1", (-.17, .11, .086), FRONT, sides=14)]
    m += [bolt((-.12 + a * .07, .135 + b * .075, .0), (0, 90, 0), .006) for a in () for b in ()] + [box((.07, .05, .05), (.12, .2, 0), IRON, .006), hose([(.12, .24, 0), (.12, .3, .02), (.2, .3, .06), (.26, .1, .1), (.3, .01, .1)], .007, RUBBER)]
    return put(flat(m), at, turn)


def bell():
    """What the glass bell stands on. The plate is at 0.775."""
    m = [lathe([(0, 0), (.33, 0), (.335, .01), (.335, .05), (.3, .06), (.29, .075), (.29, .58), (.3, .6), (.345, .64), (.35, .655), (.35, .69), (0, .69)], WHITE, sides=40), lathe([(.291, .48), (.295, .484), (.295, .515), (.291, .519)], ORANGE, sides=40)]
    m += flange(.36, .255, .045, 16, (0, .69, 0), UPRIGHT, STEEL, .009, 40)
    m += [lathe([(0, .735), (.255, .735), (.262, .739), (.262, .748), (.25, .752), (.25, .766), (.243, .77), (0, .77)], CHAR, sides=36)]
    # Where the hammer lands: a plate with rings turned in it
    m += [lathe([(.17, .7705), (.17, .774), (.13, .775), (.128, .773), (.09, .773), (.088, .775), (.05, .775), (.048, .773), (0, .773)], STEEL, sides=30)]
    m += [box((.36, .3, .028), (0, .21, .286), SAGE, .006), screws(.36, .3, (0, .36, .314), .016), gauge("air_dial", .058, (-.08, .41, .314)), cut_out(rounded(.1, .1, .01), .004, CHAR, (-.08, .29, .316), r=.001), wheel(.032, (-.08, .29, .316)), cut_out(rounded(.09, .13, .01), .004, CHAR, (.09, .375, .316), r=.001), label("bell", .024, (0, .54, .2925), (0, 0, 0))][0:7]
    m += [louvers(.2, .09, (0, .13, .291), n=4, finish=WHITE)]
    for a in (60, 120, 180, 240, 300): # Feed-throughs around the collar, with their cables
        q = math.radians(a)
        m += put(flat([flange(.032, .0, .012, 6, (0, 0, 0), size=.004, sides=16), lathe([(.014, .01), (.014, .035), (.01, .037), (.01, .06)], ORANGE if a % 120 else CREAM, turn=FRONT, sides=12)]), (math.sin(q) * .29, .56, math.cos(q) * .29), (0, a, 0))
    m += [hose([(-.29, .56, -.2), (-.36, .5, -.22), (-.36, .2, -.2), (-.3, .05, -.16)], .009), hose([(0, .56, -.34), (.02, .5, -.4), (.0, .2, -.38), (-.06, .02, -.36)], .009), hose([(.3, .5, -.19), (.37, .4, -.2), (.42, .22, -.1), (.405, .3, -.01), (.4, .37, 0)], .012, "#cf5a22 r0.5")]
    m += [lathe([(.05, 0), (.05, .2), (.045, .21), (0, .21)], STEEL, (.2, .0, -.33), sides=18)]
    # The rig under the top of the glass, which holds what is dropped
    rig = [lathe([(.05, 0), (.05, .006), (.02, .01), (.012, .02)], ALU, (0, 1.985, 0), sides=20), tube([(0, 1.99, 0), (0, 2.15, 0)], .006, STEEL, sides=8), box((.27, .018, .03), (0, 1.966, 0), ALU, .004)]
    for x in (-.09, .1):
        rig += [lathe([(.014, 0), (.015, .003), (.015, .035), (.011, .04)], ORANGE, (x, 1.925, 0), sides=14), lathe([(.0152, .012), (.0165, .014), (.0165, .024), (.0152, .026)], COPPER, (x, 1.925, 0), sides=14)]
    rig += [hose([(-.09, 1.96, -.015), (-.06, 2.03, -.02), (-.01, 2.1, -.004)], .002, BLACK), hose([(.1, 1.96, -.015), (.06, 2.03, -.02), (.01, 2.1, -.004)], .002, BLACK)]
    rig += [lathe([(.05, 2.145), (.055, 2.15), (.055, 2.165), (.03, 2.17), (.03, 2.19), (.02, 2.2), (0, 2.2)], STEEL, sides=20)]
    hammer = [tube([(0, 0, .13), (0, 0, -.06)], .0085, "#b08a5c r0.5", sides=10), lathe([(.0125, 0), (.0135, .01), (.0135, .1), (.011, .115), (.009, .12)], RUBBER, (0, 0, .135), (-90, 0, 0), sides=12)]
    hammer += [box((.038, .028, .03), (.03, -.014, -.085), IRON, .004), box((.03, .02, .024), (.0, -.01, -.085), IRON, .003), cut_out([(-.012, -.011), (-.012, .011), (-.075, .002), (-.075, -.003)], .026, IRON, (0, 0, -.085), (0, 0, 0), r=.002)]
    return {"Base": m, "Rig": rig, "Hammer": put(flat(hammer), (0, .017, .0))}, ((.9, 1.5, 1.8), (0, .85, 0))


def chamber():
    """A thermal vacuum chamber on its pumps, 1.65 m wide. The door is hinged at x -0.72, z 0.36."""
    c, y, R = -.3, 1.2, .37
    m = []
    for x in (-.78, .8): # The frame
        for z in (-.36, .36):
            m += [box((.05, .8, .05), (x, .04, z), WHITE, .005), foot((x, 0, z))]
    m += [box((1.62, .05, .05), (.01, .82, z), WHITE, .005) for z in (-.36, .36)] + [box((.05, .05, .7), (x, .82, 0), WHITE, .005) for x in (-.78, .2, .8)] + [box((1.6, .03, .74), (.01, .12, 0), "moon_enamel #aab0a8", .004)]
    # The vessel lies with its mouth to the front, on two saddles
    m += [lathe([(0, -.42), (.12, -.415), (.24, -.385), (.32, -.33), (R, -.24), (R, .3)], STEEL, (c, y, 0), FRONT, sides=44), lathe([(R - .012, .3), (R - .012, -.2), (.2, -.3), (0, -.32)], IRON, (c, y, 0), FRONT, sides=36)]
    m += flange(R + .075, R - .012, .045, 20, (c, y, .285), FRONT, STEEL, .009, 44)[:1]
    m += [lathe([(R + .002, 0), (R + .02, .003), (R + .02, .022), (R + .002, .025)], STEEL, (c, y, z), FRONT, sides=40) for z in (-.16, .06)]
    m += [cut_out([(-.36, -.38), (.36, -.38), (.36, -.2)] + [(math.sin(t) * (R + .004), -math.cos(t) * (R + .004)) for t in [math.radians(58 - i * 11.6) for i in range(11)]] + [(-.36, -.2)], .05, WHITE, (c, y + .03, z), r=.003) for z in (-.22, .16)]
    # Ports around it
    def port(turn_z, z, r, long, dress):
        q = [lathe([(r * .72, 0), (r * .72, long)], STEEL, (0, R - .02, 0), sides=20), flange(r, r * .5, .02, 8, (0, R - .02 + long, 0), UPRIGHT, STEEL, .006, 24)]
        return put(flat([q, put(flat([dress]), (0, R + long, 0))]), (c, y, z), (0, 0, turn_z))
    ion = [lathe([(.022, .0), (.024, .01), (.024, .05), (.03, .06), (.03, .13), (.02, .15), (0, .155)], GLASS, sides=16), tube([(0, .03, 0), (0, .12, 0)], .002, STEEL, sides=5), tube([(.01 * math.cos(i * 1.3), .06 + i * .004, .01 * math.sin(i * 1.3)) for i in range(15)], .0014, COPPER, sides=5), lathe([(.012, .15), (.012, .18), (0, .18)], CREAM, sides=10)]
    m += port(0, -.08, .07, .09, [lathe([(.06, 0), (.05, .02), (.03, .03), (.03, .09), (.045, .1), (.045, .12), (0, .12)], STEEL, sides=20), wheel(.055, (0, .12, 0), (-90, 0, 0))])
    m += port(38, .1, .055, .07, ion) + port(-42, -.05, .06, .08, [gauge("torr", .055, (0, .05, .0), (0, 0, 42)), lathe([(.02, 0), (.02, .03)], BRASS, sides=10)])
    m += port(-42, .16, .045, .05, [lathe([(.03, 0), (.03, .03), (.024, .034), (.024, .05), (0, .05)], CREAM, sides=16), hose([(0, .04, 0), (.0, .12, .0), (.1, .16, -.1), (.26, .0, -.18)], .009, BLACK)])
    m += port(90, .0, .08, .06, [box((.13, .02, .13), (0, 0, 0), IRON, .004), lathe([(.02, 0), (.02, .02)], IRON, sides=10)][:1])
    # Diffusion pump: a finned can with a water coil, hung below, then the roughing pump
    m += [lathe([(.1, 0), (.12, .003), (.12, .03), (.095, .035), (.095, .3), (.14, .305), (.14, .33), (.13, .34), (.13, .37)], STEEL, (c, .47, -.02), sides=28)]
    m += [tube([(c + math.cos(i * .42) * .102, .52 + i * .0036, -.02 + math.sin(i * .42) * .102) for i in range(62)], .0055, COPPER, sides=6)]
    m += [lathe([(.115, 0), (.12, .01), (.12, .09), (.09, .1), (.09, .13)], ORANGE, (c, .37, -.02), sides=24), box((.17, .012, .17), (c, .355, -.02), IRON, .002)]
    m += pump((-.42, .15, .16)) + [tube([(-.58, .46, .16), (-.58, .6, .12), (-.5, .62, .02), (c - .09, .62, -.02)], .024, STEEL, smooth=5, sides=12)]
    # Nitrogen for the cold trap: a dewar on the shelf
    m += [lathe([(0, 0), (.11, 0), (.13, .02), (.135, .06), (.135, .34), (.12, .4), (.06, .45), (.05, .46), (.05, .52), (.056, .525), (.056, .545), (0, .55)], "moon_enamel #b9bfb8", (.42, .15, -.12), sides=26), label("n2", .035, (.42, .35, -.12), wrap=.1365), tube([(.42, .69, -.12), (.42, .76, -.12), (.3, .78, -.12), (.05, .78, -.1), (c + .1, .78, -.05)], .012, "moon_canvas #dcdcd4", smooth=5, sides=8), pull(.12, (.42, .5, .015), (0, 0, 90), .03, .006)]
    # The control column
    x, w = .53, .52
    m += [box((w, .95, .62), (x, .87, -.04), SAGE, .012), box((w - .05, .88, .012), (x, .905, .272), CHAR, .003)]
    f = .284
    for y0, h in ((.915, .2), (1.125, .19), (1.325, .22), (1.555, .22)):
        m += [box((w - .06, h, .006), (x, y0, .278), PANEL, .002), screws(w - .06, h, (x, y0 + h / 2, f), .012, .0035)]
    m += [gauge("torr", .05, (x - .14, 1.68, f)), gauge("psi", .05, (x, 1.68, f)), gauge("celsius", .05, (x + .14, 1.68, f)), label("chamber", .02, (x, 1.592, f + .001))]
    m += [meter("ion", .13, (x - .13, 1.45, f)), meter("ma", .13, (x + .03, 1.45, f)), label("digits_b", .03, (x + .17, 1.46, f + .001)), jewel((x + .13, 1.41, f), "#e0482a"), jewel((x + .17, 1.41, f), "#5ac070"), jewel((x + .21, 1.41, f), "#d2571e", lit=False), label("vacuum", .013, (x - .05, 1.348, f + .001))]
    m += [knob(.02, (x - .16 + i * .105, 1.235, f), point=-60 + i * 50, ring=True) for i in range(4)]
    m += [toggle((x - .19 + i * .055, 1.05, f), up=i % 3 != 1) for i in range(5)] + [label("rough", .012, (x - .12, 1.0, f + .001)), label("diffusion", .012, (x + .02, 1.0, f + .001)), valve((x + .15, 1.03, f + .005), size=1.6)]
    m += [box((w - .1, .02, .22), (x, .87, .36), WHITE, .006), label("page_b", .2, (x - .04, .8915, .37), (-90, 0, 6)), label("warn_voltage", .03, (x, .845, .3862))]
    m += [hose([(.27, 1.3, -.2), (.2, 1.36, -.22), (.1, 1.32, -.2), (.04, 1.22, -.16)], .012, BLACK), hose([(.27, 1.15, -.24), (.17, 1.12, -.28), (.05, 1.05, -.24), (-.02, 1.0, -.2)], .012, BLACK)]
    m += [box((.44, .012, .4), (c, y - .13, .02), ALU, .003), tube([(c - .2, y + .24, -.1), (c + .2, y + .24, -.1)], .01, LIT, sides=8)]
    door = [lathe([(R + .075, 0), (R + .075, .022), (R + .068, .028), (R - .02, .028), (R - .05, .05), (.22, .085), (.125, .095)], STEEL, turn=FRONT, sides=44), lathe([(.125, .02), (.2, .015), (R - .02, -.0), (R + .06, .0)], IRON, turn=FRONT, sides=36)]
    door += flat([flange(.15, .095, .022, 10, (0, 0, .088), size=.007, sides=28)]) + [lathe([(.1, .1), (.0, .1)], GLASS, turn=FRONT, sides=24), lathe([(.095, .02), (.095, .09)], IRON, turn=FRONT, sides=24)]
    for i in range(8):
        a = math.tau * (i + .5) / 8
        door += wing((math.cos(a) * (R + .052), math.sin(a) * (R + .052), .016))
    door += [pull(.2, (R - .06, 0, .036), (0, 0, 90), .05, .009, ORANGE), box((.12, .07, .03), (-R - .06, .1, .0), STEEL, .005), box((.12, .07, .03), (-R - .06, -.17, .0), STEEL, .005)]
    m += [lathe([(.018, 0), (.018, .5), (0, .505)], IRON, (c - R - .11, y - .25, .345), sides=12)] + [box((.05, .06, .09), (c - R - .1, y + s, .3), WHITE, .005) for s in (.19, -.24)]
    return {"Body": m, "Door": put(flat(door), (R + .115, 0, 0))}, ((1.5, 1.9, 2.6), (0, .95, 0))


def shell(w, d, lines, thick, finish, x=0):
    """Two end plates of a glove box, from its outline of (z, y)."""
    return [cut_out([(-z, y) for z, y in lines], thick, finish, (x + s * (w / 2 - thick / 2), 0, 0), (0, 90, 0), r=.004) for s in (-1, 1)]


def slope(a, b):
    """Middle, length and tilt of a pane between two (z, y)."""
    return ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), math.hypot(a[0] - b[0], a[1] - b[1]), math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))


def cabinet():
    """A stainless cabinet for unopened samples, 2.1 m: a transfer lock and two places to work. The right one, at x 0.66, has its gloves out."""
    x, w = .275, 1.55
    line = [(-.4, .9), (.4, .9), (.4, 1.24), (.1, 1.72), (-.4, 1.72)]
    m = shell(w, .8, line, .03, STEEL, x)
    m += [box((w, .03, .8), (x, .9, 0), STEEL, .004), box((w, .025, .5), (x, 1.7, -.15), STEEL, .004), box((w - .04, .8, .015), (x, .91, -.392), STEEL), box((w - .06, .006, .76), (x, .931, 0), "moon_metal #8f9699"), box((w - .06, .78, .006), (x, .93, -.38), "moon_enamel #d8dbd4")]
    ports = [x + k for k in (-.575, -.195, .195, .575)]
    m += [cut_out(rounded(w, .34, .012), .02, STEEL, (x, 1.075, .392), r=.003, holes=[circle(.083, q - x, -.005, 24) for q in ports])]
    (cz, cy), long, tilt = slope((.4, 1.24), (.1, 1.72))
    pane = [cut_out(rounded(w, long + .02, .012), .02, STEEL, r=.003, holes=[rounded(.68, long - .13, .05, s * .385, 0) for s in (-1, 1)])]
    for s in (-1, 1):
        pane += [cut_out(rounded(.72, long - .09, .06, s * .385, 0), .012, RUBBER, (0, 0, .014), r=.003, holes=[rounded(.66, long - .15, .05, s * .385, 0)]), box((.68, long - .13, .005), (s * .385, -(long - .13) / 2, .002), GLASS)]
        pane += [bolt((s * .385 + a * .115, q * (long / 2 - .035), .018), r=.006) for a in (-2.5, -1.5, -.5, .5, 1.5, 2.5) for q in (-1, 1)] + [bolt((s * .385 + q * .352, b, .018), r=.006) for q in (-1, 1) for b in (-.14, 0, .14)]
    m += put(flat(pane), (x, cy, cz), (tilt, 0, 0))
    for i, q in enumerate(ports):
        m += flat([flange(.115, .083, .03, 8, (q, 1.07, .4), size=.006, sides=28)]) + [lathe([(.092, .03), (.096, .036), (.09, .042), (.083, .036)], RUBBER, (q, 1.07, .4), FRONT, sides=24)]
        if i >= 2: # The rubber of the gloves
            m.append(lathe([(0, .015), (.04, .02), (.075, .034), (.088, .037)], RUBBER, (q, 1.07, .4), FRONT, sides=24))
        if i < 2: # Capped
            m += [lathe([(.1, .032), (.1, .05), (.092, .056), (.05, .06), (0, .06)], ORANGE, (q, 1.07, .4), FRONT, sides=28), pull(.09, (q, 1.07, .458), (0, 0, 20), .025, .006)]
    # The transfer lock, a short tube with a door on its end
    L = -.53
    m += [lathe([(.17, 0), (.17, .3)], STEEL, (L, 1.13, 0), (0, 0, 90), sides=32)] + flat([flange(.2, .16, .022, 12, (L + .025, 1.13, 0), (0, 0, 90), size=.007, sides=32), flange(.205, .16, .025, 12, (L - .28, 1.13, 0), (0, 0, 90), size=.007, sides=32)])
    m += [lathe([(.19, 0), (.19, .02), (.17, .03), (.06, .05), (0, .052)], STEEL, (L - .31, 1.13, 0), (0, 0, 90), sides=32), wheel(.09, (L - .355, 1.13, 0), (0, -90, 0)), box((.05, .05, .1), (L - .32, 1.105, -.22), STEEL, .005)]
    m += [box((.3, .035, .3), (L - .13, .915, 0), WHITE, .005), box((.05, .9, .05), (L - .25, .02, -.12), WHITE, .005), box((.05, .9, .05), (L - .25, .02, .12), WHITE, .005), label("transfer", .024, (L - .13, 1.13, .1715), (0, 0, 0)), gauge("n2", .035, (L - .13, 1.38, .06)), tube([(L - .13, 1.29, .03), (L - .13, 1.38, .04)], .008, BRASS, sides=8)]
    # The frame, and what stands below
    for a in (x - w / 2 + .04, x + w / 2 - .04):
        for z in (-.34, .34):
            m += [box((.05, .86, .05), (a, .04, z), WHITE, .005), foot((a, 0, z))]
    m += [box((w - .06, .05, .03), (x, .84, z), WHITE, .004) for z in (-.34, .34)] + [box((w - .06, .025, .7), (x, .22, 0), "moon_enamel #aab0a8", .004)]
    m += pump((x - .4, .245, .02)) + [tube([(x - .56, .56, .02), (x - .56, .72, .02), (x - .5, .8, -.02), (x - .5, .9, -.05)], .02, STEEL, smooth=5, sides=10)]
    m += [lathe([(0, 0), (.13, 0), (.135, .01), (.135, .36), (.13, .37), (.138, .375), (.138, .4), (0, .405)], "moon_metal #9aa1a4", (x + .12, .245, .0), sides=26), label("waste", .035, (x + .12, .44, 0), wrap=.1365), carton(.3, .22, .3, (x + .5, .245, .02), -5, "tape_f"), carton(.24, .13, .24, (x + .5, .468, .02), 8, "tape_h", "#d8d2bf r0.85")]
    # The lamp box, two filters and the manifold that the gantry feeds
    m += [box((w - .2, .07, .16), (x, 1.725, .0), WHITE, .006), box((w - .3, .006, .1), (x, 1.694, .0), LIT)]
    for a in (x - .5, x + .5):
        m += [lathe([(.03, 0), (.03, .03), (.075, .04), (.08, .05), (.08, .19), (.07, .2), (.03, .205), (0, .205)], ALU, (a, 1.72, -.24), sides=24), lathe([(.081, .06), (.0825, .064), (.0825, .07), (.081, .074)], ORANGE, (a, 1.72, -.24), sides=24)]
    m += [tube([(x - .5, 1.86, -.16), (x - .5, 1.9, -.1), (x + .5, 1.9, -.1), (x + .5, 1.86, -.16)], .011, STEEL, sides=8), tube([(-.05, 1.985, 0), (-.05, 1.9, -.06), (-.05, 1.9, -.1)], .009, "moon_enamel #cf5a22", sides=8), tube([(0, 1.985, 0), (0, 1.84, .02), (0, 1.79, .02)], .009, COPPER, sides=8), valve((x + .3, 1.9, -.1), size=1.3), gauge("n2", .04, (x + .0, 1.86, .03)), gauge("torr", .04, (x + .11, 1.86, .03)), tube([(x + .0, 1.8, .0), (x + .0, 1.86, .02)], .007, BRASS, sides=6), tube([(x + .11, 1.8, .0), (x + .11, 1.86, .02)], .007, BRASS, sides=6)]
    m += [label("cabinet2", .035, (x, 1.265, .399)), label("warn_gloves", .022, (x, .925, .4025)), label("tape_c", .016, (x - .66, .925, .4025))]
    # Inside: tins on a rail, a small balance, a mirror
    for i in range(6):
        m += tin(i, .036, .085, (x - .66 + i * .09, .937, -.27), i * 11 - 25)
    m += [box((.2, .012, .14), (x - .38, .937, .02), STEEL, .003), lathe([(0, 0), (.05, 0), (.06, .012), (.05, .004), (0, .004)], ALU, (x - .38, .975, .02), sides=18), box((.05, .03, .05), (x - .38, .947, .02), WHITE, .003), tube([(x + .1, .945, .1), (x + .22, .945, .02)], .006, ORANGE, sides=6), tube([(x + .13, .945, .13), (x + .26, .945, .07)], .004, ALU, sides=6)]
    m += [tube([(x + a, 1.45, -.36), (x + a, 1.42, -.33), (x + a, 1.28, -.33)], .005, ORANGE if i % 2 else ALU, sides=6) for i, a in enumerate((.3, .36, .42, .48))] + [box((.3, .02, .02), (x + .39, 1.45, -.37), STEEL, .003)]
    # Its back has a door for the lamps and a board with forms
    m += [box((.6, .5, .008), (x - .4, 1.05, -.405), STEEL, .002), screws(.6, .5, (x - .4, 1.3, -.409), .02, .005, (0, 180, 0)), box((.3, .4, .006), (x + .35, 1.1, -.405), CARD), label("form", .27, (x + .35, 1.28, -.4095), (0, 180, 3)), box((.09, .03, .012), (x + .35, 1.45, -.412), ALU, .003), louvers(.3, .1, (x - .4, 1.3, -.41), (0, 180, 0), 4, STEEL)]
    return {"Cabinet": m}, ((1.3, 1.8, 2.5), (0, 1.05, 0))


def plant():
    """The glove box for plants, 1.2 m. Its window is drawn by the script."""
    w = 1.2
    line = [(-.34, .86), (.345, .86), (.345, 1.055), (.125, 1.53), (-.34, 1.53)]
    m = shell(w, .7, line, .03, WHITE)
    m += [box((w, .03, .69), (0, .855, 0), WHITE, .005), box((w, .03, .47), (0, 1.505, -.108), WHITE, .005), box((w - .03, .66, .015), (0, .87, -.332), WHITE), cut_out(rounded(w, .2, .008), .02, WHITE, (0, .965, .336), r=.003, holes=[circle(.088, s * .24, .02, 24) for s in (-1, 1)])]
    (cz, cy), long, tilt = slope((.345, 1.055), (.125, 1.53))
    pane = [cut_out(rounded(w, long + .02, .01), .02, WHITE, r=.003, holes=[rounded(1.04, long - .08, .05)]), cut_out(rounded(1.08, long - .04, .06), .012, RUBBER, (0, 0, .013), r=.003, holes=[rounded(1.02, long - .1, .05)])]
    pane += [bolt((a * .148, q * (long / 2 - .018), .019), r=.006) for a in (-3.5, -2.5, -1.5, -.5, .5, 1.5, 2.5, 3.5) for q in (-1, 1)]
    m += put(flat(pane), (0, cy, cz), (tilt, 0, 0))
    for s in (-1, 1):
        m += flat([flange(.118, .088, .026, 8, (s * .24, .985, .343), size=.006, sides=28, finish=ORANGE)])
        m.append(lathe([(0, .015), (.04, .02), (.075, .034), (.088, .037)], RUBBER, (s * .24, .985, .343), FRONT, sides=24))
        for z in (-.28, .28):
            m += [box((.05, .82, .05), (s * .54, .04, z), STEEL, .005), foot((s * .54, 0, z))]
    m += [box((1.1, .025, .6), (0, .2, 0), "moon_enamel #aab0a8", .004), box((1.06, .05, .03), (0, .8, .28), STEEL, .004), gauge("n2", .036, (.47, 1.0, .346)), box((.8, .06, .13), (0, 1.535, -.1), SAGE, .006), box((.7, .006, .09), (0, 1.499, -.1), LIT)]
    m += [lathe([(.03, 0), (.03, .02), (.065, .03), (.07, .04), (.07, .15), (.06, .16), (0, .165)], ALU, (-.4, 1.53, -.2), sides=22), tube([(.05, 1.985, 0), (.05, 1.7, -.03), (.05, 1.6, -.08)], .009, "moon_enamel #cf5a22", sides=8), tube([(.1, 1.985, 0), (.1, 1.72, -.06), (.24, 1.7, -.14), (.24, 1.6, -.14)], .009, COPPER, sides=8), valve((.24, 1.68, -.14), (0, 0, 90))]
    # A tray to grow in, two bottles of water on the outside
    m += [box((1.1, .05, .012), (0, .888, .27), ALU, .003), box((1.1, .05, .012), (0, .888, -.29), ALU, .003), bottle("bottle_3", .05, .22, (-.53, 1.0, 0))[0] if False else screws(1.1, .16, (0, .955, .346), .03, .005)]
    m += [box((.9, .5, .006), (0, 1.0, -.341), "moon_enamel #c9cec7", .002), screws(.9, .5, (0, 1.25, -.344), .02, .005, (0, 180, 0)), label("page_a", .26, (-.2, 1.28, -.3455), (0, 180, -3)), pull(.12, (.35, 1.25, -.343), (0, 180, 90))]
    return {"Body": m}, ((.9, 1.7, 1.9), (0, 1.0, 0))


def spectrometer():
    """A magnetic sector mass spectrometer on a table frame, 1.75 m: ion source, magnet, collector and its meters."""
    m = []
    for x in (-.82, .82):
        for z in (-.36, .36):
            m += [box((.06, .66, .06), (x, .04, z), SAGE, .006), foot((x, 0, z))]
    m += [box((1.75, .06, .82), (0, .7, 0), SAGE, .01), box((1.66, .008, .74), (0, .76, 0), "moon_metal #8f9699", .002), box((1.62, .03, .7), (0, .14, 0), "moon_enamel #aab0a8", .004)]
    # The magnet: a yoke on its back, two poles with wound coils, and a gap for the tube
    q = [box((.5, .12, .46), (0, 0, 0), KNEE, .01), box((.5, .12, .46), (0, .48, 0), KNEE, .01), box((.488, .588, .13), (0, .006, -.2), KNEE, .008)]
    for y, flip in ((.12, 0), (.48, 180)):
        q += [lathe([(.17, 0), (.19, .003), (.19, .012), (.175, .015), (.175, .085), (.19, .088), (.19, .097), (.12, .1), (.12, .145), (0, .145)], IRON, (0, y, .04), (flip, 0, 0), sides=36), lathe([(.183, .017), (.1855, .022), (.183, .027), (.1855, .032), (.183, .037), (.1855, .042), (.183, .047), (.1855, .052), (.183, .057), (.1855, .062), (.183, .067), (.1855, .072), (.183, .078)], COPPER, (0, y, .04), (flip, 0, 0), sides=36)]
    q += [bolt((a * .2, .54, .23), r=.012) for a in (-1, 1)] + [bolt((a * .2, .06, .23), r=.012) for a in (-1, 1)] + [bolt((a * .19, .6, b), UPRIGHT, .012) for a in (-1, 1) for b in (-.17, .16)] + [label("magnet", .04, (0, .54, .2315)), label("warn_magnet", .024, (0, .06, .2315)), box((.09, .05, .06), (.2, .2, -.1), BLACK, .004)]
    m += put(flat(q), (.05, .768, -.12))
    y = 1.068
    m += [tube([(-.62, y, .3), (-.3, y, .19), (-.1, y, .06), (.0, y, -.04), (.14, y, -.03), (.3, y, .08), (.5, y, .26)], .024, STEEL, smooth=8, sides=14)]
    # The source, with its glass and high voltage
    s = [lathe([(.05, 0), (.05, .1)], STEEL, turn=FRONT, sides=24), flange(.075, .02, .02, 10, (0, 0, .1), size=.006, sides=28), flange(.075, .02, .02, 10, (0, 0, .122), size=.006, sides=28), lathe([(.05, .144), (.055, .15), (.055, .23), (.035, .25), (.03, .3), (0, .305)], GLASS, turn=FRONT, sides=22), lathe([(.02, .15), (.026, .16), (.026, .2), (.012, .205), (.012, .26)], ALU, turn=FRONT, sides=14)]
    s += [tube([(.004 + .02 * math.cos(i * 1.2), .02 * math.sin(i * 1.2), .16 + i * .003) for i in range(18)], .0014, COPPER, sides=5), hose([(0, 0, .3), (-.02, .05, .34), (-.1, .06, .2), (-.12, -.16, .02), (-.06, -.3, -.06)], .008, "#cf5a22 r0.5"), lathe([(.012, .0), (.012, .05), (.02, .053), (.02, .06), (0, .06)], CREAM, (0, .05, .05), sides=12)]
    m += put(flat(s), (-.6, y, .29), (0, -110, 0))
    m += put(flat([lathe([(.04, 0), (.04, .06)], STEEL, turn=FRONT, sides=22), flange(.065, .02, .02, 8, (0, 0, .06), size=.006, sides=26), lathe([(.06, .08), (.06, .16), (.05, .175), (0, .175)], ALU, turn=FRONT, sides=24), lathe([(.01, .175), (.01, .2)], BRASS, turn=FRONT, sides=8), hose([(0, 0, .2), (0, .02, .26), (.12, .0, .22), (.2, -.2, .1)], .006, BLACK)]), (.48, y, .24), (0, 48, 0))
    m += [box((.04, .28, .04), (-.55, .765, .27), STEEL, .004), box((.04, .28, .04), (.47, .765, .23), STEEL, .004), box((.1, .012, .1), (-.55, .765, .27), STEEL, .002), box((.1, .012, .1), (.47, .765, .23), STEEL, .002)]
    # Two small pumps beneath, and an inlet of glass bulbs at the end
    for x in (-.55, .4):
        m += [box((.26, .22, .2), (x, .17, -.05), "moon_enamel #b9bfb8", .008), label("warn_voltage", .026, (x, .3, .0515)), lathe([(.045, 0), (.045, .03), (.03, .035), (.03, .32)], STEEL, (x, .39, -.05), sides=18)]
    m += put(flat([box((.02, .5, .02), (-.15, 0, 0), STEEL), box((.02, .5, .02), (.15, 0, 0), STEEL), box((.32, .02, .02), (0, .48, 0), STEEL), box((.32, .02, .02), (0, .2, 0), STEEL)] + [lathe([(.006, .13), (.012, .12), (.045, .08), (.052, .045), (.04, .01), (0, 0)], GLASS, (a, .26, .01), sides=18) for a in (-.08, .06)] + [tube([(-.08, .39, .01), (-.08, .43, .01), (.12, .43, .01), (.12, .12, .01), (.3, .1, .1)], .006, GLASS, sides=8), tube([(.06, .39, .01), (.06, .43, .01)], .006, GLASS, sides=8), valve((-.01, .43, .015), (0, 0, 0), SAGE, CREAM)]), (-.68, .768, -.24))
    # The electronics at the right
    x, w, f = .7, .34, .1
    m += [box((w, .62, .42), (x, .768, -.12), WHITE, .01)] + [box((w - .03, h, .006), (x, a, f - .012), CHAR if i % 2 else PANEL, .002) for i, (a, h) in enumerate(((.785, .17), (.965, .2), (1.175, .195)))]
    f = .094
    m += [meter("gauss", .12, (x - .075, 1.29, f)), meter("ion", .12, (x + .075, 1.29, f)), label("spectrometer", .017, (x, 1.205, f + .001)), knob(.017, (x - .1, 1.1, f), point=40, ring=True), knob(.017, (x, 1.1, f), point=-70, ring=True), knob(.017, (x + .1, 1.1, f), point=10, ring=True), label("source", .011, (x - .1, 1.0, f + .001)), label("range", .011, (x, 1.0, f + .001)), label("gain", .011, (x + .1, 1.0, f + .001))]
    m += [toggle((x - .1 + i * .05, .88, f), up=i != 2) for i in range(4)] + [jewel((x + .11, .88, f), "#e0482a"), label("power", .012, (x - .02, .83, f + .001)), gauge("volts", .034, (x + .11, .935, f))[0] if False else jewel((x + .11, .92, f), "#5ac070")]
    m += [hose([(x - .1, 1.0, -.33), (x - .16, .95, -.38), (.42, .85, -.38), (.32, .9, -.3)], .012, BLACK), hose([(x, .95, -.33), (x - .04, .88, -.4), (.2, .8, -.4), (0, .86, -.36)], .009, "#cf5a22 r0.5"), box((.2, .015, .28), (-.17, .768, .2), "#7a2f20 r0.5", .003), label("page_b", .25, (-.17, .7845, .2), (-90, 0, 0)), tube([(-.02, 1.3, 0), (-.02, 1.3, 0.001)], .001, STEEL)][:4]
    m += [tube([(0, 1.3, .0), (0, 1.38, -.05), (-.0, 1.38, -.1)], .009, "moon_enamel #cf5a22", sides=8), tube([(.05, 1.3, .0), (.05, 1.385, -.1)], .009, COPPER, sides=8)]
    return {"Spectrometer": m}, ((1.1, 1.8, 2.2), (0, .85, 0))


def reel(r=.13):
    """A tape reel facing +Z, wound two thirds full."""
    disc = [cut_out(circle(r, sides=36), .003, ALU, (0, 0, z), r=.0008, holes=[[(math.cos(t + k * math.tau / 3) * q, math.sin(t + k * math.tau / 3) * q) for t, q in ((-.42, r * .42), (-.44, r * .84), (-.22, r * .86), (0, r * .87), (.22, r * .86), (.44, r * .84), (.42, r * .42), (0, r * .4))] for k in range(3)]) for z in (.004, .02)]
    return disc + [lathe([(0, .006), (r * .74, .006), (r * .74, .018), (0, .018)], "#3a2418 r0.35", turn=FRONT, sides=32), lathe([(r * .26, .0), (r * .26, .026), (r * .2, .03), (r * .08, .03), (r * .07, .04), (0, .04)], BLACK, turn=FRONT, sides=20)]


def racks():
    """Two bays of instruments, 1.2 m wide and 2 m high. The reels, at x -0.42 and -0.16, y 1.62, z 0.3, are turned by the script."""
    m = []
    H, D = 1.98, .56
    for x in (-.3, .3):
        m += [box((.58, .1, D - .08), (x, 0, -.02), CHAR), box((.6, H - .1, D - .04), (x, .1, -.02), SAGE, .01), box((.53, H - .2, .006), (x, .15, D / 2 - .038), HOLE)]
        m += [box((.02, H - .18, .012), (x + s * .255, .14, D / 2 - .035), ALU, .002) for s in (-1, 1)] + [box((.6, .05, .05), (x, H - .05, D / 2 - .06), WHITE, .008)]
    f = D / 2 - .022

    def plate(x, y, h, finish=PANEL): return [box((.5, h - .006, .01), (x, y, f - .01), finish, .003), screws(.5, h, (x, y + h / 2 - .003, f), .012, .0045)]
    a, b = -.3, .3
    m += plate(a, 1.84, .09, SAGE) + plate(b, 1.84, .09, SAGE) + [label("tape_g", .03, (a, 1.885, f + .001)), label("tape_d", .03, (b + .1, 1.885, f + .001))]
    m += plate(a, 1.44, .4, "moon_enamel #c6cbc4") + [label("tape", .016, (a - .13, 1.83 - .012, f + .001)), label("tape2", .016, (a + .13, 1.83 - .012, f + .001))]
    m += plate(a, 1.24, .2, CHAR) + [lathe([(.016, 0), (.016, .03), (.02, .032), (.02, .036), (0, .036)], ALU, (a + q, 1.36, f), FRONT, sides=14) for q in (-.2, -.11, .11, .2)] + [box((.13, .07, .035), (a, 1.31, f), ALU, .006), box((.1, .012, .037), (a, 1.36, f), BLACK, .002)]
    m += [tube([(a - .22, 1.55, f + .015), (a - .216, 1.36, f + .015), (a - .11, 1.343, f + .015), (a + .11, 1.343, f + .015), (a + .216, 1.36, f + .015), (a + .22, 1.55, f + .015)], .0022, "#3a2418 r0.35", sides=4)] + [box((.03, .018, .014), (a - .1 + i * .04, 1.262, f), (CREAM, CREAM, "#cf5a22 r0.5", CREAM, CREAM, BLACK)[i], .003) for i in range(6)]
    m += plate(a, .94, .3) + [box((.3, .24, .02), (a - .06, .97, f - .004), CHAR, .004), label("chart", .22, (a - .06, 1.09, f + .017), wide=.24), lathe([(.012, -.13), (.012, .13)], ALU, (a - .06, 1.2, f + .02), (0, 0, 90), sides=12), lathe([(.012, -.13), (.012, .13)], ALU, (a - .06, .985, f + .02), (0, 0, 90), sides=12), box((.05, .012, .02), (a - .02, 1.12, f + .018), ORANGE, .002), knob(.018, (a + .17, 1.14, f), point=30), knob(.018, (a + .17, 1.07, f), point=-50), toggle((a + .17, 1.0, f)), label("recorder", .013, (a + .155, 1.19, f + .001))]
    m += plate(a, .5, .44) + [louvers(.4, .34, (a, .72, f), n=12)] + plate(a, .16, .34, SAGE) + [pull(.24, (a, .36, f)), label("tape_d", .02, (a + .1, .45, f + .001))]
    m += plate(b, 1.5, .34) + [screen("scope_peaks", .19, (b - .11, 1.69, f - .003)), label("scope", .013, (b - .11, 1.525, f + .001))] + [knob(.014, (b + .08 + (i % 2) * .09, 1.78 - (i // 2) * .085, f), point=i * 47 - 90, ring=True) for i in range(6)] + [label("focus", .009, (b + .08, 1.522, f + .001)), label("gain", .009, (b + .17, 1.522, f + .001))]
    m += plate(b, 1.33, .17, CHAR) + [label("digits_a", .055, (b - .12, 1.425, f + .001)), box((.2, .008, .012), (b - .12, 1.455, f), ALU, .002), box((.2, .008, .012), (b - .12, 1.385, f), ALU, .002), label("counter", .012, (b - .12, 1.36, f + .001)), jewel((b + .05, 1.42, f), "#5ac070"), toggle((b + .1, 1.42, f)), toggle((b + .15, 1.42, f), up=False), toggle((b + .2, 1.42, f))]
    m += plate(b, 1.15, .18) + [meter("counts", .125, (b - .16, 1.245, f)), meter("db", .125, (b, 1.245, f)), meter("ma", .125, (b + .16, 1.245, f)), label("gamma", .012, (b, 1.166, f + .001))]
    m += plate(b, .94, .21, CHAR)
    for i in range(12): # Patch cords
        for k in range(3):
            m.append(lathe([(.007, 0), (.007, .003), (.004, .004), (0, .001)], ALU, (b - .2 + i * .036, .98 + k * .045, f), FRONT, sides=8))
    for i, k, i2, k2, c in ((0, 2, 4, 0, "#cf5a22"), (2, 1, 7, 2, "#d8d5c6"), (5, 2, 10, 0, "#1a1c1d"), (6, 0, 9, 1, "#cf5a22")):
        p, r = (b - .2 + i * .036, .98 + k * .045), (b - .2 + i2 * .036, .98 + k2 * .045)
        m += [tube([(p[0], p[1], f), (p[0], p[1], f + .03), ((p[0] + r[0]) / 2, min(p[1], r[1]) - .05, f + .055), (r[0], r[1], f + .03), (r[0], r[1], f)], .003, c + " r0.5", smooth=5, sides=6)] + [lathe([(.0055, .0), (.006, .02), (.004, .026)], c + " r0.5", (u[0], u[1], f + .002), FRONT, sides=8) for u in (p, r)]
    # A shelf to write on, then blowers
    m += [box((.52, .025, .3), (b, .87, f + .12), WHITE, .007), cut_out([(0, 0), (.24, .0), (0, -.13)], .008, WHITE, (b - .23, .87, f), (0, -90, 0), r=.001), cut_out([(0, 0), (.24, .0), (0, -.13)], .008, WHITE, (b + .23, .87, f), (0, -90, 0), r=.001), label("page_a", .22, (b - .1, .8965, f + .13), (-90, 0, 5)), label("card", .08, (b + .14, .8965, f + .08), (-90, 0, -14)), lathe([(.0035, 0), (.004, .12), (0, .13)], "#cf5a22 r0.5", (b + .08, .899, f + .16), (0, 40, 90), sides=6)]
    m += plate(b, .5, .33) + [louvers(.4, .24, (b, .665, f), n=8)] + plate(b, .16, .34, SAGE) + [pull(.24, (b, .36, f)), gauge("volts", .035, (b + .16, .42, f))]
    m += [tube([(a, H + 0, -.1), (a, 2.18, -.1), (a - .0, 2.26, -.2), (a, 2.27, -.3)], .03, "moon_enamel #b9bfb8", sides=12), tube([(b, H, -.1), (b, 2.18, -.1), (b, 2.26, -.2), (b, 2.27, -.3)], .022, BLACK, sides=10)]
    return {"Racks": m, "Reel": reel()}, ((1.0, 1.5, 2.4), (0, 1.0, 0))


def carousel():
    """A carousel for sample tins: five decks on a column. The rotor turns around the origin."""
    base = [lathe([(0, 0), (.46, 0), (.47, .01), (.47, .05), (.42, .075), (.2, .095), (.14, .11), (.14, .15), (0, .15)], WHITE, sides=40), lathe([(.471, .015), (.474, .018), (.474, .035), (.471, .038)], ORANGE, sides=40)]
    base += [bolt((math.sin(k * math.tau / 6) * .43, .068, math.cos(k * math.tau / 6) * .43), UPRIGHT, .01) for k in range(6)]
    base += [lathe([(.035, 1.8), (.035, 2.3), (.07, 2.32), (.07, 2.335)], STEEL, sides=16), box((.32, .06, .012), (0, .02, .468), DARK, .003), label("carousel", .03, (0, .05, .4755))]
    rotor = [lathe([(.05, .15), (.05, 1.8), (.09, 1.81), (.09, 1.83), (0, 1.84)], STEEL, sides=20)]
    for k in range(5):
        y = .2 + k * .325
        rotor += [lathe([(.05, y), (.45, y), (.455, y + .004), (.455, y + .014), (.45, y + .018), (.05, y + .018)], ALU, sides=40), lathe([(.45, y + .06), (.4545, y + .064), (.45, y + .068), (.4455, y + .064), (.45, y + .06)], ALU, sides=36), lathe([(.05, y - .03), (.08, y - .026), (.12, y)], STEEL, sides=16)]
        rotor += [tube([(math.sin(i * math.tau / 6) * .45, y + .01, math.cos(i * math.tau / 6) * .45), (math.sin(i * math.tau / 6) * .45, y + .064, math.cos(i * math.tau / 6) * .45)], .004, ALU, sides=6) for i in range(6)]
        n = 14
        for i in range(n):
            a = 360 * i / n + k * 11
            if (i * 7 + k * 5) % 11 in (0, 4):
                continue
            high = .15 if (i + k) % 5 == 0 else .11
            rotor += put(flat([tin(i + k, .052, high, (0, 0, 0), sides=12)]), (math.sin(math.radians(a)) * .37, y + .018, math.cos(math.radians(a)) * .37), (0, a, 0))
    rotor += [tube([(math.sin(q) * .3, .2, math.cos(q) * .3), (math.sin(q) * .3, 1.52, math.cos(q) * .3)], .008, STEEL, sides=6) for q in (.5, 2.6, 4.7)]
    rotor += [lathe([(.05, 1.5), (.05, 1.52), (.45, 1.52), (.455, 1.5), (.45, 1.495)][::1], ALU, (0, .33, 0), sides=40)][:0]
    return {"Base": base, "Rotor": rotor}, ((1.0, 1.7, 2.0), (0, .95, 0))


def desk(w=1.5):
    """A sage instrument desk: a rounded top, two pedestals of drawers and a kneehole."""
    m = [box((w, .035, .75), (0, .745, 0), WHITE, .012, steps=2), box((w - .02, .03, .012), (0, .715, .362), ORANGE, .003), box((w - .08, .5, .015), (0, .2, -.3), SAGE, .003)]
    for s in (-1, 1):
        x = s * (w / 2 - .22)
        m += [box((.38, .07, .56), (x, 0, -.02), CHAR), box((.4, .65, .62), (x, .07, -.02), SAGE, .012)] + [box((.375, h, .016), (x, y, .29), PANEL, .005) for y, h in ((.085, .29), (.385, .15), (.545, .15))]
        m += [pull(.13, (x, y, .298), out=.026) for y in (.3, .48, .64)] + [box((.075, .024, .002), (x, y, .298), CREAM) for y in (.33, .505, .665)]
    return m


def seismograph():
    """The desk with the drum's bearings, gears and amplifier. The drum itself is 0.155 m around x at y 1.0, z -0.08."""
    m = desk()
    m += [box((.98, .035, .38), (0, .78, -.08), WHITE, .008), box((.9, .012, .3), (0, .815, -.08), STEEL, .003)]
    for s in (-1, 1): # Bearing blocks
        m += [cut_out([(-.13, 0), (.13, 0), (.12, .04), (.055, .13), (.055, .19), (.04, .235), (0, .25), (-.04, .235), (-.055, .19), (-.055, .13), (-.12, .04)], .035, SAGE, (s * .425, .815, -.08), (0, 90, 0), r=.005), lathe([(.02, 0), (.034, .0), (.034, .012), (.024, .016), (.02, .016)], BRASS, (s * .4425, 1.0, -.08), (0, 0, -90 * s), sides=18)]
        m += [bolt((s * .425, .85, -.08 + q * .1), (0, 90 * s, 0), .008) for q in ()] + [box((.03, .36, .03), (s * .445, .8, .13), WHITE, .006), lathe([(.014, 0), (.016, .003), (.016, .03), (.012, .034)], STEEL, (s * .43, 1.16, .13), (0, 0, 90 * s), sides=12)]
    # The rail, the lead screw beside it, and the gear train on the right
    m += [tube([(-.44, 1.16, .13), (.44, 1.16, .13)], .007, STEEL, sides=10), tube([(-.44, 1.13, .15), (.5, 1.13, .15)], .0055, BRASS, sides=10)]

    def gear(r, n, at, thick=.012):
        line = []
        for i in range(n):
            t = math.tau * i / n
            line += [(math.cos(t + d * math.tau / n) * q, math.sin(t + d * math.tau / n) * q) for d, q in ((0, r * .93), (.2, r), (.45, r), (.65, r * .93))]
        return [cut_out(line, thick, BRASS, at, (0, 90, 0), holes=[circle(r * .2, math.cos(k * math.tau / 5) * r * .55, math.sin(k * math.tau / 5) * r * .55, 12) for k in range(5)]), lathe([(r * .22, -.012), (r * .22, .012), (0, .012)], STEEL, at, (0, 0, -90), sides=12)]
    m += gear(.085, 34, (.475, 1.0, -.08)) + gear(.034, 14, (.475, 1.03, .032)) + gear(.05, 20, (.475, 1.1, .085))[:0]
    m += [box((.14, .11, .12), (.58, .78, -.1), WHITE, .01), lathe([(.045, 0), (.05, .006), (.05, .1), (.04, .11), (.015, .112), (.015, .12)], IRON, (.6, .945, -.1), (0, 0, 90), sides=20), box((.09, .03, .09), (.58, .89, -.1), IRON, .004), tube([(.48, .945, -.1), (.5, .945, -.1)], .008, STEEL, sides=8)]
    # The amplifier on the left
    x = -.62
    m += [box((.22, .3, .3), (x, .78, -.12), SAGE, .012), box((.2, .27, .006), (x, .795, .028), PANEL, .002), meter("db", .12, (x, 1.0, .034)), knob(.016, (x - .05, .89, .034), point=-30), knob(.016, (x + .05, .89, .034), point=60), label("gain", .011, (x - .05, .86, .035)), label("zero", .011, (x + .05, .86, .035)), toggle((x - .05, .825, .034)), jewel((x + .05, .825, .034), "#5ac070"), louvers(.16, .1, (x, 1.0, -.271), (0, 180, 0), 4, SAGE)]
    m += [hose([(x + .11, .85, -.15), (x + .16, .84, -.16), (x + .17, .815, -.18)], .007, BLACK), box((.72, .05, .012), (0, .787, .117), DARK, .003)]
    m += [lathe([(0, 0), (.03, 0), (.032, .003), (.032, .05), (.026, .052), (.02, .06), (0, .062)], "#16204a r0.1", (.42, .78, .24), sides=16), lathe([(.028, .001), (.0325, .0), (.0325, .03), (.028, .03)], CREAM, (.42, .782, .24), sides=16)]
    end = [lathe([(.155, -.007), (.159, -.004), (.159, .004), (.155, .007), (.14, .007), (.137, .003), (.137, -.007)], ALU, sides=40), lathe([(.03, -.007), (.03, .014), (.018, .018), (.018, .075), (0, .075)], STEEL, sides=16)] + [box((.115, .006, .022), (math.cos(k * math.tau / 5) * .083, -.003, math.sin(k * math.tau / 5) * .083), ALU, .002, turn=(0, -math.degrees(k * math.tau / 5), 0)) for k in range(5)]
    pen = [box((.05, .05, .04), (0, -.026, 0), ORANGE, .008), lathe([(.012, 0), (.012, .055), (0, .055)], STEEL, (-.0275, 0, 0), (0, 0, -90), sides=10), screw((0, .01, .02), r=.006), lathe([(.008, 0), (.009, .003), (.009, .012), (0, .013)], ALU, (0, .024, 0), sides=10)]
    return {"Desk": m, "DrumEnd": end, "Pen": pen}, ((.7, 1.6, 1.5), (0, .85, 0))


def receiver():
    """The picture receiver on its desk. The tube is 0.56 by 0.42 around x -0.24, y 1.19, z 0.093."""
    m = desk(1.4)
    m += [box((1.3, .74, .44), (0, .8, -.13), SAGE, .03), box((1.22, .02, .4), (0, .78, -.13), RUBBER, .003)]
    m += [cut_out(rounded(.72, .57, .06), .035, "moon_enamel #2d3031", (-.24, 1.19, .1), r=.008, holes=[rounded(.545, .405, .05)]), cut_out(rounded(.76, .61, .07), .01, ALU, (-.24, 1.19, .092), r=.002, holes=[rounded(.6, .46, .05)])]
    m += [screws(.74, .59, (-.24, 1.19, .097), .014, .005), cut_out(rounded(.36, .6, .02), .008, PANEL, (.41, 1.18, .092), r=.002), screws(.36, .6, (.41, 1.18, .096), .014, .005)]
    m += [knob(.018, (.3 + i * .1, 1.24, .096), point=(30, -50, 12)[i], ring=True) for i in range(3)] + [label("focus", .011, (.3, 1.294, .0965)), label("gain", .011, (.4, 1.294, .0965)), label("range", .011, (.5, 1.294, .0965))]
    m += [lathe([(.026, 0), (.028, .004), (.02, .006), (.02, .022), (.017, .025), (0, .025)], ORANGE, (.42, 1.13, .096), FRONT, sides=18), box((.33, .05, .05), (.41, .985, .085), CHAR, .008), box((.3, .012, .052), (.41, 1.012, .086), HOLE), meter("db", .1, (.35, .925, .096)), toggle((.45, .93, .096)), toggle((.5, .93, .096), up=False), jewel((.545, .93, .096), "#5ac070")]
    m += [lathe([(.05, -.02), (.055, -.01), (.055, .005), (.05, .01)], ALU, (-.24, .86, .09), FRONT, sides=10)][:0] + [louvers(.34, .1, (-.4, 1.4 - .0, -.351), (0, 180, 0), 4, SAGE), louvers(.34, .1, (.3, 1.4, -.351), (0, 180, 0), 4, SAGE)]
    for i in range(9):
        m.append(box((.07, .004, .3), (-.4 + i * .1, 1.5385, -.13), HOLE))
    m += [tube([(-.5, .84, -.35), (-.5, .7, -.36), (-.4, .4, -.34), (-.4, .02, -.34)], .014, BLACK, sides=8)]
    return {"Receiver": m}, ((.7, 1.6, 1.7), (0, .95, 0))


def centrifuge():
    """The lid is hinged at y 0.875, z -0.3, and the rotor turns at y 0.66."""
    m = [lathe([(0, .03), (.3, .03), (.325, .045), (.325, .09), (.3, .11), (.3, .66), (.315, .72), (.34, .76), (.345, .8), (.34, .85), (.325, .868), (.29, .868), (.283, .855), (.28, .6), (0, .6)], WHITE, sides=44), lathe([(.281, .858), (.3, .872), (.31, .872), (.316, .864)], RUBBER, sides=40), lathe([(.301, .15), (.305, .154), (.305, .185), (.301, .189)], ORANGE, sides=44)]
    m += [lathe([(.03, 0), (.034, .01), (.034, .03), (.02, .04)], RUBBER, (math.sin(a) * .26, 0, math.cos(a) * .26), sides=14) for a in (.5, 2.1, 3.7, 5.3)] + [lathe([(.279, .605), (.279, .84)], STEEL, sides=40), lathe([(.06, .6), (.06, .62), (.03, .64), (.02, .68)], STEEL, sides=18)]
    m += [cut_out(rounded(.3, .24, .02), .05, SAGE, (0, .53, .3), r=.006), screws(.3, .24, (0, .53, .325), .016, .005), gauge("rpm_dial", .053, (-.055, .555, .3255)), lathe([(.02, 0), (.022, .003), (.016, .005), (.016, .018), (.013, .021), (0, .021)], ORANGE, (.075, .53, .325), FRONT, sides=16), knob(.014, (.075, .6, .325), point=35), label("centrifuge", .017, (-.0, .45, .3262)), label("warn_lid", .018, (0, .80, .345), wrap=.0)][:7]
    m += [label("warn_lid", .024, (0, .69, 0), wrap=.322), hinge((-.12, .85, -.335), (0, 180, 0), .07), hinge((.12, .85, -.335), (0, 180, 0), .07), louvers(.2, .12, (0, .3, -.302), (0, 180, 0), 5, WHITE), hose([(0, .2, -.3), (0, .1, -.36), (.1, .02, -.4)], .008)]
    lid = [lathe([(0, 0), (.325, 0), (.333, .006), (.333, .02), (.32, .032), (.25, .05), (.1, .058), (0, .058)], WHITE, sides=44), lathe([(0, -.012), (.27, -.012), (.275, -.004), (.275, 0)], IRON, sides=36), lathe([(.07, .057), (.072, .062), (.066, .066), (.055, .066), (.05, .058)], RUBBER, sides=24), lathe([(.05, .06), (0, .06)], GLASS, sides=20), pull(.16, (0, .045, .27), (-90, 0, 0), .035, .008, ORANGE)]
    rotor = [lathe([(.05, -.02), (.06, -.01), (.06, .03), (.04, .06), (.02, .07), (.02, .09), (0, .095)], STEEL, sides=22)]
    for k in range(4):
        q = [box((.03, .024, .16), (0, .02, .1), ALU, .004), box((.012, .03, .06), (-.034, .018, .19), ALU, .003), box((.012, .03, .06), (.034, .018, .19), ALU, .003), lathe([(0, 0), (.022, .008), (.026, .03), (.026, .1), (.031, .102), (.031, .11), (.024, .11)], STEEL, (0, -.055, .185), (22, 0, 0), sides=16), lathe([(.018, .0), (.018, .03), (.02, .033), (0, .035)], ("#cf5a22 r0.5", "#e6dfc8 r0.5", "#4f6256 r0.5", "#cf5a22 r0.5")[k], (0, .048, .144 + .03), (22, 0, 0), sides=12)]
        rotor += put(flat(q), turn=(0, 90 * k, 0))
    return {"Body": m, "Lid": put(flat(lid), (0, 0, .3)), "Rotor": rotor}, ((.7, 1.5, 1.3), (0, .5, 0))


def saw():
    """The blade turns around x at 0.02, 0.29, -0.02. The carriage slides from 0.2, 0.135, 0.13."""
    m = [box((.78, .1, .52), (0, .0, 0), WHITE, .018), cut_out(rounded(.72, .46, .03), .012, STEEL, (0, .106, 0), (90, 0, 0), r=.003), cut_out(rounded(.32, .4, .03), .003, IRON, (.18, .1135, 0), (90, 0, 0), r=.001)] + [lathe([(.02, 0), (.022, .004), (.018, .014)], RUBBER, (a * .33, -.004, b * .2), sides=12) for a in (-1, 1) for b in (-1, 1)]
    m += [cut_out([(-.02, 0), (.17, 0), (.17, .08), (.13, .3), (.09, .34), (.03, .34), (-.02, .26)], .1, WHITE, (-.13, .11, -.09), (0, 90, 0), r=.008), lathe([(.05, 0), (.088, .006), (.092, .02), (.092, .21), (.085, .23), (.05, .24), (0, .24)], SAGE, (-.15, .29, -.02), (0, 0, 90), sides=28), box((.09, .05, .1), (-.27, .36, -.02), SAGE, .006), lathe([(.094, .05), (.096, .054), (.096, .06), (.094, .064)], ORANGE, (-.15, .29, -.02), (0, 0, 90), sides=28)]
    m += [lathe([(.094, a), (.0965, a + .003), (.094, a + .006)], SAGE, (-.15, .29, -.02), (0, 0, 90), sides=28) for a in (.09, .11, .13, .15, .17, .19)] + [tube([(-.14, .29, -.02), (.05, .29, -.02)], .012, STEEL, sides=12), lathe([(.05, 0), (.05, .018), (.03, .022)], STEEL, (-.02, .29, -.02), (0, 0, 90), sides=20)]
    # The guard, a splash screen, the coolant's pipe and the ways
    arc = [(math.cos(t) * .172, math.sin(t) * .172) for t in [math.radians(8 + i * 164 / 18) for i in range(19)]]
    m += [cut_out(arc, .004, ORANGE, (.02 + s * .024, .29, -.02), (0, 90, 0), r=.001) for s in (-1, 1)] + [box((.05, .003, .031), (.02, .29 + math.sin(t) * .171, -.02 - math.cos(t) * .171), ORANGE, turn=(math.degrees(t) - 90, 0, 0)) for t in [math.radians(12 + i * 9.8) for i in range(17)]]
    m += [box((.018, .02, .42), (x, .112, .0), STEEL, .003) for x in (.1, .3)] + [tube([(-.3, .11, -.2), (-.3, .52, -.2), (-.05, .55, -.16), (.0, .5, -.1), (.012, .46, -.07)], .006, COPPER, smooth=5, sides=8), lathe([(.004, 0), (.009, .03), (.009, .045)], BRASS, (.013, .43, -.06), sides=10), valve((-.3, .3, -.2), (0, 0, 90)), box((.006, .3, .4), (.375, .11, 0), GLASS), box((.012, .3, .012), (.375, .11, .2), ALU, .002), box((.012, .3, .012), (.375, .11, -.2), ALU, .002), box((.012, .012, .41), (.375, .41, 0), ALU, .002)]
    m += [box((.24, .07, .012), (.2, .015, .255), CHAR, .003), label("saw", .02, (-.22, .055, .261)), label("tape_a", .016, (-.22, .028, .261)), lathe([(.018, 0), (.018, .004), (.013, .006), (.013, .014), (0, .016)], "#5ac070 r0.5", (.14, .05, .261), FRONT, sides=14), lathe([(.018, 0), (.018, .004), (.016, .006), (.018, .02), (0, .022)], "#c22a1a r0.5", (.19, .05, .261), FRONT, sides=14), knob(.014, (.255, .05, .261), point=-40)]
    m += [hose([(-.38, .05, -.2), (-.42, .03, -.22), (-.43, .01, -.18)], .01)][:0]
    blade = [cut_out(circle(.15, sides=48), .003, STEEL, (0, 0, 0), (0, 90, 0), holes=[circle(.011, math.cos(k * math.tau / 6) * .095, math.sin(k * math.tau / 6) * .095, 12) for k in range(6)]), lathe([(.142, -.0022), (.1505, -.0024), (.1505, .0024), (.142, .0022)], BRASS, turn=(0, 0, 90), sides=48), lathe([(.045, -.008), (.045, .008), (.02, .009), (.02, .02), (0, .02)], IRON, turn=(0, 0, -90), sides=20)]
    car = [box((.27, .022, .21), (0, -.011, 0), IRON, .004), box((.035, .1, .15), (.118, .005, 0), IRON, .006), box((.02, .08, .15), (-.135, .005, 0), IRON, .004)] + [box((.27, .003, .012), (0, .0105, z), HOLE) for z in (-.06, .06)]
    car += [tube([(.06, .06, 0), (.19, .06, 0)], .008, STEEL, sides=10), wheel(.034, (.18, .06, 0), (0, 90, 0), BLACK), lathe([(.02, 0), (.022, .006), (.022, .012), (.01, .016)], RUBBER, (.06, .06, 0), (0, 0, 90), sides=14)]
    return {"Body": m, "Blade": blade, "Carriage": car}, ((.6, .75, 1.0), (0, .2, 0))


def scale():
    """A dial scale. The pan rests at 0, 0.185, 0.03, and the needle turns at 0, 0.25, -0.063."""
    m = [box((.3, .065, .34), (0, .006, 0), WHITE, .018)] + [lathe([(.016, 0), (.018, .003), (.014, .01)], RUBBER, (a * .12, 0, b * .14), sides=12) for a in (-1, 1) for b in (-1, 1)]
    m += [cut_out([(-.13, -.19), (.13, -.19), (.135, .0)] + [(math.cos(t) * .135, .02 + math.sin(t) * .135) for t in [math.radians(i * 15) for i in range(13)]] + [(-.135, .0)], .09, WHITE, (0, .25, -.12), r=.012), gauge("kilograms", .105, (0, .25, -.0765), sides=36)]
    m += [lathe([(.05, .07), (.052, .075), (.045, .085), (.03, .09), (.026, .165), (0, .165)], ALU, (0, 0, .03), sides=22), label("balance", .016, (0, .045, .1712)), knob(.012, (.1, .04, .171)), lathe([(.018, 0), (.018, .004), (.01, .006), (0, .004)], GLASS, (-.1, .0725, .13), sides=14)]
    pan = [lathe([(0, -.018), (.05, -.018), (.055, -.012), (.1, -.006), (.135, .008), (.142, .018), (.14, .021), (.132, .012), (.1, 0), (0, 0)], STEEL, sides=36)]
    return {"Body": m, "Pan": pan}, ((.35, .5, .7), (0, .2, 0))


def recorder():
    """A dictation machine. Its reels turn at x -0.075 and 0.075, y 0.09, z -0.03."""
    m = [box((.34, .075, .26), (0, .004, 0), SAGE, .014), box((.31, .006, .23), (0, .077, 0), ALU, .002), cut_out([(-.13, -.02), (.13, -.02), (.1, .02), (-.1, .02)], .018, CHAR, (0, .092, .045), (-90, 0, 0), r=.003)]
    m += [box((.028, .012, .026), (-.075 + i * .034, .083, .09), (CREAM, CREAM, "#cf5a22 r0.5", CREAM, BLACK)[i], .003) for i in range(5)] + [meter("db", .05, (.115, .078, .09), (-90, 0, 0)), knob(.011, (-.13, .083, .09), (-90, 0, 0)), label("tape_b", .018, (-.11, .045, .1312)), pull(.2, (0, .045, -.13), (0, 180, 0), .03, .007, BLACK)]
    m += [lathe([(.012, 0), (.014, .003), (.014, .06), (.01, .07), (0, .072)], CHAR, (.21, .016, .09), (90, 20, 0), sides=14), lathe([(.0145, .045), (.0145, .066), (.01, .072)], ALU, (.21, .016, .09), (90, 20, 0), sides=14), hose([(.21, .014, .09), (.2, .008, .02), (.24, .006, -.06), (.19, .02, -.1), (.165, .03, -.1)], .003, BLACK)]
    spin = put(flat(reel(.062)), turn=(-90, 0, 0))
    return {"Body": m, "Reel": spin}, ((.3, .4, .5), (0, .04, 0))


def lamp_stand():
    """A jointed lamp. The bulb is at 0, 0.385, 0.11."""
    m = [lathe([(0, 0), (.085, 0), (.09, .006), (.088, .018), (.03, .03), (.014, .036), (.014, .05)], DARK, sides=30), tube([(0, .045, 0), (0, .22, -.09)], .006, STEEL, sides=8), tube([(.012, .22, -.09), (.012, .43, .06)], .005, STEEL, sides=8), tube([(-.012, .22, -.09), (-.012, .43, .06)], .005, STEEL, sides=8)]
    m += [lathe([(.014, -.02), (.014, .02), (0, .021)], ORANGE, (0, .22, -.09), (0, 0, 90), sides=14), lathe([(.012, -.018), (.012, .018), (0, .019)], ORANGE, (0, .43, .06), (0, 0, 90), sides=14), tube([(-.006, .06, -.006), (-.006, .2, -.078)], .0035, "#c9ced0 r0.5", sides=6), tube([(0, .43, .06), (0, .47, .1)], .006, STEEL, sides=8)]
    m += [lathe([(.078, 0), (.076, .004), (.07, .035), (.045, .075), (.024, .09), (.022, .115), (.016, .12), (0, .12)], DARK, (0, .362, .11), sides=30), lathe([(.02, .088), (.043, .073), (.068, .033), (.0755, .002)], "#efeee6 r0.35", (0, .362, .11), sides=26), hose([(0, .02, -.085), (.02, .006, -.12), (.1, .005, -.13), (.16, .02, -.12)], .003, BLACK)]
    return {"Lamp": m}, ((.4, .45, .6), (0, .25, 0))


def glassware():
    """Two groups for the benches: what is being worked on, and what is ready."""
    a = [flask(0, (0, 0, 0)), flask(1, (.12, 0, .03), fill="#b8622a r0.85"), flask(1, (-.11, 0, .04), scale=.85, fill="#8d8a84 r0.85"), flask(3, (.2, 0, -.05), fill="#c9d4d0 r0.1")]
    a += [box((.3, .01, .055), (.02, y, -.1), WHITE, .002) for y in (0, .1)] + [box((.01, .11, .055), (x, 0, -.1), WHITE, .002) for x in (-.13, .17)]
    for i in range(5):
        a += [lathe([(0, 0), (.009, .003), (.01, .01), (.01, .12), (.0115, .123), (.0085, .123)], GLASS, (-.09 + i * .055, .012, -.1), sides=10), lathe([(0, .002), (.0085, .004), (.0085, .03 + .01 * (i % 3)), (0, .031 + .01 * (i % 3))], ("#8d8a84", "#5a5856", "#c8651e", "#8f9a72", "#cfcac0")[i] + " r0.85", (-.09 + i * .055, .012, -.1), sides=10)]
    b = [lathe([(0, 0), (.11, 0), (.112, .003), (.112, .012), (.106, .014), (.104, .006), (0, .006)], STEEL, (.0, 0, 0), sides=26), lathe([(0, 0), (.03, .002), (.05, .02), (.056, .045), (.06, .047), (.05, .047), (.026, .01), (0, .008)], "#ecebe2 r0.35", (-.03, .008, 0), sides=22), lathe([(.004, 0), (.008, .008), (.006, .03), (.004, .09), (.006, .1), (0, .102)], "#ecebe2 r0.35", (-.02, .018, .0), (25, 30, 0), sides=12)]
    b += [flask(0, (.16, 0, -.06), fill="#7f9a72 r0.1"), flask(2, (-.2, .014, -.04)), lathe([(.03, 0), (.036, .004), (.036, .014), (.03, .016)], "#b08a5c r0.85", (-.2, 0, -.04), sides=16), bottle("bottle_4", .036, .15, (.07, 0, -.11), turn=8), bottle("bottle_7", .03, .13, (-.09, 0, -.12), turn=-14)]
    return {"Work": a, "Ready": b}, ((.4, .4, .6), (0, .06, 0))


MODELS = {f.__name__: f for f in (bell, chamber, cabinet, plant, spectrometer, racks, carousel, seismograph, receiver, centrifuge, saw, scale, recorder, lamp_stand, glassware)}
if __name__ == "__main__":
    main(MODELS, MODELS)
