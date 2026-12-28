#!/usr/bin/env python3
"""The school's machines and teaching things: the overhead projector, the filmstrip projector with its record
player, the ditto machine, the floor polisher, the hamster's tank, the volcano, the globe's stand, the metronome,
the principal's microphone and the date stamp.

  blender-python tools/school/models/machines.py [picture.png]

Everything stands where it does in its prop, whose script adds what moves.
"""
from parts import *

T90 = (90, 0, 0)
GREY = "#6f7a78 r0.5"
MIST = "#5d6b68 r0.5"


def shut(rings, finish, **how):
    return loft(rings, finish, low=True, high=True, **how)


def foot(x, z, r=.012, h=.01):
    return lathe([(0, 0), (r * .85, 0), (r, .002), (r, h)], RUBBER, (x, 0, z), sides=10)


def grille(w, n, step, x, y, z, turn=0):
    """Dark slots in a side, one above the other."""
    return move([flat(w, step * .42, 0, i * step, 0, GAP) for i in range(n)], (x, y, z), (0, turn, 0))


def overhead():
    made = [shut([ring(.34, .34, .02, .01), ring(.36, .36, .028, .02), ring(.36, .36, .028, .165), ring(.352, .352, .026, .188), ring(.335, .335, .02, .2)], GREY)]
    made += [foot(sx * .14, sz * .14, .014, .012) for sx in (-1, 1) for sz in (-1, 1)]
    # The stage: a black frame around bright glass.
    made.append(box((.32, .046, .32), (0, .198, 0), BLACK, r=.006))
    made += move([frame_round(.318, .318, 0, 0, [(0, -.002), (.001, .006), (.004, .009), (.016, .009), (.019, .006), (.02, .002)], BLACK)], (0, .2435, 0), (-90, 0, 0))
    made.append(box((.282, .012, .282), (0, .246, 0), "#e8e6da r0.3"))
    for s, turn in ((1, 0), (-1, 180), (1, 90), (-1, -90)):
        a = math.radians(turn)
        made += grille(.2, 5, .013, math.sin(a) * .1806, .06, math.cos(a) * .1806, turn)
    made += [box((.03, .014, .012), (-.1, .168, .183), BLACK, r=.003, steps=1), box((.013, .017, .008), (-.1, .167, .19), "#b8332a r0.3", r=.002, steps=1)]
    # The post, its rack, and the arm with the focus wheel.
    made += [tube([(.17, .1, -.17), (.17, .74, -.17)], .0125, CHROME, sides=12), lathe([(0, 0), (.0145, 0), (.0145, .012), (.01, .018), (0, .018)], BLACK, (.17, .735, -.17), sides=12)]
    made.append(box((.05, .09, .05), (.165, .13, -.165), GREY, r=.008))
    made += [box((.0045, .5, .004), (.17, .2, -.1565), CHROME)]
    made.append(box((.046, .075, .05), (.17, .625, -.168), GREY, r=.01))
    made += [lathe([(.006, 0), (.006, .014), (.0215, .015), (.023, .018), (.023, .03), (.021, .033), (0, .033)], BLACK, (.192, .662, -.168), (0, 0, -90), sides=16)]
    made += [tube([(.165, .662, -.165), (.09, .668, -.09), (.03, .664, -.03)], .016, GREY, sides=10, smooth=3)]
    # The head: a lens below and a mirror above.
    made.append(shut([ring(.1, .11, .02, .622), ring(.125, .135, .03, .632), ring(.13, .14, .032, .66), ring(.13, .14, .032, .695), ring(.12, .13, .03, .708)], GREY))
    made += [lathe([(.036, .62), (.052, .615), (.054, .608), (.054, .585), (.05, .58), (.044, .582), (.042, .592), (0, .598)], BLACK, sides=28)]
    made += [lathe([(.0415, .589), (.03, .5845), (.015, .582), (0, .5812)], "#8fa0a6 r0.05 m0.9", sides=20)]
    for s in (-1, 1):
        made.append(cut_out([(-.055, .7), (.055, .7), (.03, .79), (-.035, .77)], .004, GREY, (s * .066, 0, 0), (0, 90, 0), r=.001))
    made += move([box((.13, .006, .15), (0, -.003, 0), BLACK, r=.002, steps=1)], (0, .752, -.012), (38, 0, 0))
    made += move([flat(.122, .142, 0, 0, 0, "#dfe6e8 r0.03 m1", (0, 0, 1))], (0, .7495, -.0095), (128, 0, 0))
    # The cord, tied up at the back.
    made.append(tube([(-.1, .05, -.18), (-.1, .045, -.2), (-.08, .008, -.215), (.02, .006, -.21), (.05, .006, -.225), (.0, .006, -.232), (-.06, .006, -.225)], .0038, BLACK, sides=6, smooth=3))
    return shade(made, .06, .5, 14)


def filmstrip():
    # The record player: a covered case, a deck, a rest for the arm, knobs and a loudspeaker.
    x0 = -.27
    made = [shut([ring(.33, .35, .02, .008, x0), ring(.34, .36, .026, .012, x0), ring(.34, .36, .026, .058, x0)], "#7a4a34 r0.5"), shut([ring(.342, .362, .027, .058, x0), ring(.342, .362, .027, .064, x0)], CHROME)]
    made.append(shut([ring(.334, .354, .024, .064, x0), ring(.334, .354, .024, .083, x0), ring(.328, .348, .022, .0885, x0), ring(.318, .338, .02, .09, x0)], "#d9ccab r0.5"))
    made += [foot(x0 + sx * .13, sz * .14) for sx in (-1, 1) for sz in (-1, 1)]
    made.append(lathe([(.134, .0895), (.134, .0915), (.13, .093), (.128, .0915)], CHROME, (x0, 0, .02), sides=32))
    made += [lathe([(.021, 0), (.021, .004), (.016, .007)], CHROME, (-.115, .0895, -.08), sides=16)]
    made += [box((.007, .032, .009), (-.127, .089, .1), CHROME, r=.002, steps=1), box((.013, .006, .009), (-.127, .119, .1), BLACK, r=.002, steps=1)]
    made += [lathe([(.0145, 0), (.0145, .003), (.012, .0045), (.0115, .015), (.0095, .017), (0, .017)], BLACK, (x, .0895, .155), sides=14) for x in (-.415, -.375)]
    made += grille(.12, 5, .007, x0 + .04, .016, .1806)
    for s in (-1, 1):
        made += [box((.03, .026, .004), (x0 + s * .12, .05, .181), CHROME, r=.0015, steps=1), box((.014, .012, .005), (x0 + s * .12, .056, .1835), CHROME, r=.002, steps=1)]
    # The projector: a cast body with a nose, a lamp house with slots, and the strip in its gate.
    px = .19
    made.append(shut([ring(.15, .25, .02, .014, px, .02), ring(.165, .27, .028, .018, px, .02), ring(.165, .27, .028, .042, px, .02), ring(.15, .25, .022, .048, px, .02)], BLACK))
    made += [foot(px + sx * .06, .02 + sz * .1) for sx in (-1, 1) for sz in (-1, 1)]
    made.append(shut([ring(.17, .29, .035, .046, px, .02), ring(.18, .3, .042, .056, px, .02), ring(.18, .3, .044, .15, px, .02), ring(.168, .286, .045, .176, px, .02), ring(.14, .25, .045, .189, px, .02), ring(.12, .22, .04, .191, px, .02)], MIST))
    made += [lathe([(.05, 0), (.05, .012), (.046, .016), (.036, .017), (.034, .02), (.034, .045), (.0305, .047), (.0305, .05), (.034, .052), (.034, .07), (.0315, .074), (.0285, .074), (.0275, .066), (0, .064)], CHROME, (px, .14, -.13), (-90, 0, 0), sides=28)]
    made += [lathe([(.0272, 0), (.02, .0035), (0, .005)], "#fff1cf r0.1 g0.6", (px, .14, -.1945), (-90, 0, 0), sides=20)]
    made += [lathe([(.0345, .0), (.0362, .001), (.0362, .006), (.0345, .007)], BLACK, (px, .14, -.13 - k), (-90, 0, 0), sides=24) for k in (.022, .031, .056)]
    made.append(shut([ring(.082, .1, .035, .185, px, .06), ring(.086, .104, .038, .195, px, .06), ring(.086, .104, .038, .25, px, .06), ring(.07, .088, .032, .262, px, .06)], STEEL))
    made += [flat(.05, .004, px, .202 + i * .009, .1126, GAP) for i in range(5)]
    for s in (-1, 1):
        made += grille(.13, 6, .011, px + s * .0904, .07, .06, 90 * s)
    made += [box((.03, .06, .02), (px, .186, -.055), BLACK, r=.004, steps=1), box((.036, .1, .0006), (px, .19, -.0415), "#5a3a22 r0.3")]
    made += [lathe([(0, -.019), (.0225, -.019), (.0225, .019), (0, .019)], "#5a3a22 r0.3", (px, .312, -.0415), (0, 0, 90), sides=18), lathe([(0, -.0205), (.006, -.0205), (.006, .0205), (0, .0205)], CHROME, (px, .312, -.0415), (0, 0, 90), sides=8)]
    made += [box((.003, .04, .012), (px + s * .0225, .282, -.0415), CHROME, r=.001, steps=1) for s in (-1, 1)]
    made += [box((.004, .1, .012), (px + s * .021, .19, -.0415), CHROME, r=.001, steps=1) for s in (-1, 1)]
    made += [lathe([(.012, 0), (.012, .004), (.007, .008)], CHROME, (px + .09, .16, .06), (0, 0, -90), sides=14)]
    made.append(tube([(-.1, .03, -.14), (-.04, .008, -.16), (.03, .006, -.13), (.085, .02, -.09), (.105, .03, -.08)], .0032, BLACK, sides=6, smooth=3))
    platter = [lathe([(0, 0), (.118, 0), (.1255, .002), (.1255, .01), (.123, .012), (0, .012)], CHROME, sides=36), lathe([(.1255, .0035), (.127, .005), (.127, .007), (.1255, .0085)], BLACK, sides=36)]
    platter.append(lathe([(.12, .012), (.1205, .0135), (.119, .0152), (.114, .0147), (.09, .0149), (.066, .0146), (.046, .0147), (.0455, .0152)], "#101011 r0.3", sides=40))
    platter += [lathe([(.0425, .0151), (.0425, .0156), (.004, .0156)], "#b8602e r0.5", sides=28), lathe([(.0036, .0156), (.003, .023), (0, .0235)], CHROME, sides=8), box((.04, .0004, .009), (0, .0156, .021), "#efe3c4 r0.5"), box((.026, .0004, .004), (0, .0156, -.024), "#efe3c4 r0.5")]
    arm = [lathe([(.0165, -.044), (.0165, -.016), (.012, -.012), (.012, .006), (.0085, .01), (0, .0105)], CHROME, sides=16), tube([(0, 0, -.026), (0, .003, .02), (0, .004, .1), (-.006, .001, .135), (-.02, -.004, .158)], .0042, CHROME, sides=8, smooth=3)]
    arm += [lathe([(0, -.012), (.0095, -.012), (.0105, -.009), (.0105, .009), (.0095, .012), (0, .012)], BLACK, (0, 0, -.034), T90, sides=12)]
    arm += move([box((.015, .0085, .036), (0, -.0045, 0), BLACK, r=.003, steps=1), tube([(.0075, 0, .008), (.0135, .004, .014), (.018, .008, .016)], .0013, CHROME, sides=5), box((.002, .008, .002), (0, -.012, .01), CHROME)], (-.027, -.007, .172), (0, -40, 0))
    n, rim = 24, []
    for r, z in ((.0145, 0), (.024, .001), (.026, .004), (.026, .024), (.0235, .0275), (.0, .0275)):
        rim.append([(math.cos(math.tau * i / n) * r * (.95 if i % 2 and r > .025 else 1), math.sin(math.tau * i / n) * r * (.95 if i % 2 and r > .025 else 1), z) for i in range(n + 1)])
    knob = move([skin(rim, BLACK, (0, 0, 1)), box((.003, .018, .0006), (0, .002, .0275), "#d8d2c2 r0.5")], (-.012, 0, 0), (0, 90, 0))
    return {"Film": shade(made, .06, .5, 14), "Platter": shade(platter, .02, .3, 10), "Arm": shade(arm, .02, .4, 12), "Knob": knob}


def ditto():
    made = [shut([ring(.33, .39, .025, .01), ring(.345, .405, .032, .018), ring(.345, .405, .032, .05), ring(.32, .38, .03, .064)], MIST)]
    made += [foot(sx * .13, sz * .16) for sx in (-1, 1) for sz in (-1, 1)]
    side = [(-.1, .05), (.1, .05), (.085, .16), (.055, .245), (.02, .268), (-.02, .268), (-.055, .245), (-.085, .16)]
    made += [cut_out(side, .024, MIST, (0, 0, z), r=.004) for z in (-.153, .153)]
    made += [lathe([(.02, 0), (.02, .004), (.012, .007), (0, .007)], CHROME, (0, .2, -.165), (-90, 0, 0), sides=16), tube([(-.07, .235, -.15), (-.07, .235, .15)], .007, CHROME, sides=8), tube([(.072, .11, -.15), (.072, .11, .15)], .013, RUBBER, sides=12)]
    # The tank of fluid with its cap and gauge.
    made += [box((.05, .055, .26), (-.052, .062, 0), BLACK, r=.012), lathe([(.014, 0), (.014, .012), (.01, .015), (0, .015)], CHROME, (-.055, .117, -.09), sides=14), box((.004, .03, .1), (-.078, .074, .03), "#8a74b0 r0.3")]
    # Trays of bent steel, with guides.
    out = [(.13, .062), (.16, .034), (.2, .029), (.462, .029), (.47, .034), (.474, .078), (.47, .08)]
    made.append(modify(skin([[(x, y, z) for x, y in out] for z in (-.15, .15)], STEEL, (0, 1, 0)), "SOLIDIFY", thickness=.002))
    made += [box((.14, .034, .003), (.34, .031, s * .143), STEEL, r=.001, steps=1) for s in (-1, 1)]
    feed = [box((.27, .0025, .29), (0, 0, 0), STEEL, r=.001, steps=1), *[box((.27, .018, .0025), (0, .002, s * .118), STEEL, r=.001, steps=1) for s in (-1, 1)]]
    paper = [box((.215, .003, .222), (.01 + .0012 * (i % 3), .0028 + i * .0031, .0015 * ((i * 7) % 3 - 1)), "#f4f1ea r0.9") for i in range(6)]
    made += move(feed + paper, (-.3, .13, 0), (0, 0, -20))
    made.append(tube([(-.4, .16, -.1), (-.4, .02, -.1), (-.4, .008, 0), (-.4, .02, .1), (-.4, .16, .1)], .004, CHROME, sides=6, smooth=2))
    drum = [lathe([(.0, -.13), (.09, -.13), (.095, -.127), (.095, .127), (.09, .13), (0, .13)], CHROME, (0, 0, 0), T90, sides=36), box((.03, .004, .245), (0, .0935, 0), STEEL, r=.0015, steps=1)]
    drum.append(skin([[(math.sin(a) * .0962, math.cos(a) * .0962, z) for a in (math.radians(12 + 22 * i) for i in range(12))] for z in (-.11, .11)], "#8a74b0 r0.9"))
    if sum(f.normal.dot(f.center) for f in drum[-1].data.polygons) < 0:
        drum[-1].data.flip_normals()
    crank = [lathe([(0, -.006), (.014, -.006), (.014, .008), (.009, .011), (0, .011)], CHROME, (0, 0, 0), T90, sides=14), cut_out([(-.011, -.008), (.011, -.008), (.008, .108), (-.008, .108)], .006, STEEL, r=.0015)]
    crank += [lathe([(.004, 0), (.004, .012)], CHROME, (0, .1, 0), T90, sides=8), wood(lathe([(0, .01), (.009, .01), (.0115, .018), (.0135, .036), (.0125, .056), (.0095, .068), (0, .071)], "#ffffff", (0, .1, 0), T90, sides=14), MAPLE, "z")]
    return {"Ditto": shade(made, .06, .5, 14), "Drum": shade(drum, .02, .3, 10), "Crank": crank}


def polisher():
    z = .12
    made = [lathe([(.232, .038), (.238, .036), (.256, .05), (.262, .062), (.262, .085), (.256, .098)], RUBBER, (0, 0, z), sides=36)]
    made.append(lathe([(.255, .09), (.25, .118), (.225, .145), (.18, .16), (.125, .166), (.0, .168)], CHROME, (0, 0, z), sides=36))
    made.append(lathe([(.122, .162), (.126, .17), (.126, .3), (.121, .318), (.105, .335), (.07, .345), (0, .348)], "#b5542c r0.3", (0, 0, z), sides=28))
    made += [lathe([(.1265, y), (.1285, y + .002), (.1285, y + .008), (.1265, y + .01)], CHROME, (0, 0, z), sides=28) for y in (.176, .298)]
    for i in range(14): # Vents around the motor.
        a = math.tau * i / 14
        made += move([flat(.012, .05, 0, 0, .1267, GAP)], (0, .245, z), (0, math.degrees(a) + 8, 0))
    made += [lathe([(.012, 0), (.012, .005), (.008, .008), (0, .008)], CHROME, (0, .346, z), sides=12), box((.09, .045, .004), (0, .2, z + .1255), CHROME, r=.0015, steps=1)]
    # The yoke, the handle in two tubes, and the wheels behind.
    made += [box((.03, .1, .07), (s * .075, .15, -.01), STEEL, r=.006, steps=1) for s in (-1, 1)] + [tube([(-.095, .205, -.02), (.095, .205, -.02)], .012, CHROME, sides=10)]
    made += [tube([(0, .2, -.02), (0, .6, -.28)], .021, CHROME, sides=12), tube([(0, .58, -.267), (0, 1.0, -.53)], .0165, CHROME, sides=12), lathe([(.0245, -.018), (.0245, .018)], BLACK, (0, .6, -.28), (-33, 0, 0), sides=14)]
    made += [lathe([(.004, 0), (.004, .022), (.012, .024), (.012, .034), (0, .036)], BLACK, (.02, .6, -.28), (0, 0, -90), sides=10)]
    for s in (-1, 1):
        made += [lathe([(0, -.018), (.042, -.018), (.05, -.012), (.05, .012), (.042, .018), (0, .018)], RUBBER, (s * .15, .05, -.14), (0, 0, 90), sides=20), lathe([(0, -.0195), (.024, -.0195), (.024, .0195), (0, .0195)], CHROME, (s * .15, .05, -.14), (0, 0, 90), sides=14)]
        made += [tube([(s * .08, .17, -.03), (s * .115, .1, -.1), (s * .115, .05, -.14), (s * .15, .05, -.14)], .009, CHROME, sides=8, smooth=2)]
    head = [shut([ring(.1, .06, .015, 0), ring(.11, .072, .02, .01), ring(.11, .072, .02, .075), ring(.09, .055, .018, .09)], BLACK), box((.028, .016, .01), (0, .036, .034), "#b8332a r0.3", r=.003, steps=1)]
    made += move(head, (0, .97, -.53), (32, 0, 0))
    made.append(tube([(-.2, .995, -.7), (-.2, 1.0, -.655), (-.175, 1.02, -.56), (-.12, 1.02, -.54), (.12, 1.02, -.54), (.175, 1.02, -.56), (.2, 1.0, -.655), (.2, .995, -.7)], .0125, CHROME, sides=10, smooth=3))
    for s in (-1, 1):
        made.append(lathe([(.0125, -.003), (.019, 0), (.0175, .012), (.019, .024), (.0175, .036), (.019, .048), (.0175, .06), (.0185, .078), (.012, .086), (0, .087)], RUBBER, (s * .2, .998, -.655), (-97, 0, 0), sides=12))
        made.append(tube([(s * .19, .978, -.6), (s * .185, .965, -.66), (s * .187, .968, -.715)], .0045, CHROME, sides=6, smooth=2))
        made.append(tube([(0, .8, -.4), (s * .035, .81, -.42), (s * .035, .83, -.43)], .004, CHROME, sides=6, smooth=2))
    # The cord, wound around its two hooks.
    for k in range(3):
        r = .034 + k * .004
        made.append(tube([(math.cos(a) * r, .79 + math.sin(a) * .1, -.425 - .063 * math.sin(a) + k * .007 - .03) for a in (math.tau * i / 16 for i in range(17))], .0045, "#c8923a r0.5", sides=6))
    brush = [lathe([(0, .004), (.21, .004), (.226, .01), (.228, .03), (.222, .052), (0, .056)], "#cfc4a4 r0.9", sides=36)]
    rumple(brush[0], .004, .02, 5)
    for i in range(3):
        brush += move([box((.018, .05, .425), (0, .0045, 0), "#8a7c5c r0.9", r=.003, steps=1)], (0, 0, 0), (0, 60 * i, 0))
    return {"Polisher": shade(made, .07, .5, 14), "Brush": brush}


def habitat():
    made = [box((.7, .014, .4), (0, 0, 0), BLACK, r=.004)]
    made += [frame for low in (.012, .395) for frame in [loft([ring(.7, .4, .012, low), ring(.7, .4, .012, low + .02), ring(.69, .39, .01, low + .022), ring(.684, .384, .008, low + .02), ring(.684, .384, .008, low)], BLACK)]]
    made += [box((.011, .385, .011), (sx * .3445, .012, sz * .1945), BLACK, r=.002, steps=1) for sx in (-1, 1) for sz in (-1, 1)]
    # Shavings, heaped a little toward the corners.
    bed = sheet((.682, .382), "#c9a56a r0.9", (0, 0, 0), parts=(34, 20))
    bend(bed, lambda p: Vector((p.x, .052 + .012 * abs(p.x / .34) ** 3 + .008 * abs(p.z / .19) ** 3 + .0055 * noise.noise(Vector((p.x * 55, p.z * 55, 1))) + .004 * noise.noise(Vector((p.x * 130, p.z * 130, 4))) - .008 * math.exp(-((p.x + .2) ** 2 + (p.z - .1) ** 2) / .006), p.z)))
    tint(bed, lambda p, c: c * (.88 + .3 * noise.noise(Vector((p.x * 90, p.z * 90, 2)))))
    made.append(bed)
    for i in range(46): # Loose curls of wood.
        a, b_ = (i * .618) % 1, (i * .381 + .2) % 1
        x, z = (a - .5) * .62, (b_ - .5) * .33
        made += move([skin([[(.011 * math.cos(t), .004 * math.sin(t), w) for t in (0, .8, 1.6, 2.4)] for w in (-.004, .004)], ("#d9bb84 r0.9", "#e3c994 r0.9", "#b98f55 r0.9")[i % 3], (0, 1, 0))], (x, .056 + .002 * (i % 4), z), ((i * 37) % 40 - 20, i * 77, (i * 53) % 50 - 25))
    made.append(lathe([(0, .0), (.038, 0), (.045, .006), (.046, .018), (.0435, .021), (.0405, .019), (.038, .009), (0, .008)], "#b23a2c r0.3", (-.2, .05, .1), sides=24))
    # His house: a box of thin wood with a round door and a roof that overhangs.
    hut = [wood(cut_out([(-.08, 0), (.08, 0), (.08, .085), (0, .108), (-.08, .085)], .008, "#ffffff", (0, 0, .061), holes=[circle(.027, .0, .034, 18)[::-1]]), OAK, "x"), wood(cut_out([(-.08, 0), (.08, 0), (.08, .085), (0, .108), (-.08, .085)], .008, "#ffffff", (0, 0, -.061)), OAK, "x")]
    hut += [board((.008, .085, .115), (s * .076, 0, 0), OAK, r=0, along="z") for s in (-1, 1)] + [box((.14, .08, .002), (0, .002, -.05), GAP)]
    hut += [wood(move([box((.1, .007, .155), (0, 0, 0), "#ffffff", r=.0015, steps=1)], (s * .0445, .093, 0), (0, 0, -s * 16))[0], (.7, .5, .34), "z") for s in (-1, 1)]
    made += move(hut, (-.22, .05, -.1))
    # The wheel's stand, and a water bottle on the glass.
    made += [tube([(.13, .054, -.052), (.17, .17, -.052), (.21, .054, -.052)], .0035, CHROME, sides=6), tube([(.115, .056, -.052), (.225, .056, -.052)], .0035, CHROME, sides=6), lathe([(0, -.052), (.005, -.052), (.005, .0), (0, .0)], CHROME, (.17, .17, 0), T90, sides=8)]
    made += [lathe([(.0, 0), (.02, .0), (.0235, .004), (.0235, .02), (.02, .022)], "#3a6f9c r0.3", (.31, .2, .13), sides=16), lathe([(.005, 0), (.005, -.022)], CHROME, (.31, .2, .13), sides=8), tube([(.31, .182, .13), (.302, .166, .124), (.285, .152, .112)], .004, CHROME, sides=6, smooth=2)]
    water = [lathe([(.0225, .222), (.0225, .3), (.02, .312), (0, .315)], "#bcd8dc r0.05 a0.45", (.31, 0, .13), sides=16)]
    # Glass, and a lid of mesh.
    glass = [box((.68, .385, .003), (0, .014, s * .1955), "#d5e6e0 r0.04 a0.1") for s in (-1, 1)] + [box((.003, .385, .384), (s * .345, .014, 0), "#d5e6e0 r0.04 a0.1") for s in (-1, 1)]
    mesh_ = [flat(.67, .0012, 0, z, 0, STEEL) for z in (-.18 + .012 * i for i in range(31))]
    mesh_ += [flat(.0012, .37, x, 0, 0, STEEL) for x in (-.33 + .012 * i for i in range(56))]
    made += move(mesh_, (0, .418, 0), (-90, 0, 0))
    made += [loft([ring(.692, .392, .01, .415), ring(.692, .392, .01, .4235), ring(.668, .368, .006, .4235), ring(.668, .368, .006, .415)], STEEL)]
    return shade(made, .06, .55, 14, plain=[bed]) + water + glass


def volcano():
    made = [board((.6, .018, .6), (0, 0, 0), OAK, r=.003)]
    ground = sheet((.59, .59), "#7d9a5a r0.9", (0, .0, 0), parts=(20, 20))
    bend(ground, lambda p: Vector((p.x, .0245 + .004 * noise.noise(Vector((p.x * 14, p.z * 14, 3))) + .0025 * noise.noise(Vector((p.x * 60, p.z * 60, 1))), p.z)))
    tint(ground, lambda p, c: c * (.9 + .35 * noise.noise(Vector((p.x * 40, p.z * 40, 7)))))
    made.append(ground)
    # Papier-mache, painted by hand: ridges run down from the rim.
    outline = [(.245, .016), (.225, .034), (.198, .062), (.168, .098), (.14, .138), (.115, .18), (.094, .222), (.077, .262), (.066, .296), (.06, .322), (.056, .333), (.048, .336), (.041, .33), (.034, .31), (0, .306)]
    hill = lathe(outline, "#6b4a32 r0.9", sides=44, crease=80)

    def ridged(p):
        a, r = math.atan2(p.z, p.x), math.hypot(p.x, p.z)
        low = max(0, min(1, (.335 - p.y) / .3))
        way = Vector((math.cos(a), math.sin(a), 0))
        push = (.02 * noise.noise(way * 2.6 + Vector((0, 0, p.y * 2))) + .012 * noise.noise(way * 6 + Vector((0, 0, p.y * 6)))) * (.25 + low) if p.y < .33 else .004 * noise.noise(way * 5)
        r = r * (1 + push / max(r, .05)) if r > .001 else 0
        return Vector((math.cos(a) * r, p.y + .006 * noise.noise(way * 7) * (p.y > .3), math.sin(a) * r))
    bend(hill, ridged)

    def painted(p, c):
        a = math.atan2(p.z, p.x)
        run = noise.noise(Vector((math.cos(a) * 2.3, math.sin(a) * 2.3, 5.0)))
        reach = .20 - .28 * max(0, run) - .03 * noise.noise(Vector((p.x * 30, p.y * 30, p.z * 30)))
        if p.y > reach + .09:
            return Vector(kit._linear("#b0382b" if math.hypot(p.x, p.z) > .052 else "#4a1a14"))
        shade_ = .85 + .5 * noise.noise(Vector((p.x * 22, p.y * 22, p.z * 22)))
        green = max(0, min(1, (.07 - p.y) / .05))
        return (c.lerp(Vector(kit._linear("#6d8250")), green)) * shade_
    tint(hill, painted)
    made.append(hill)
    # Trees of torn sponge, clumped on forked matchsticks.
    for i, (x, z, s) in enumerate(((.24, .2, 1), (-.25, .13, .85), (.2, -.245, .95), (.265, .155, .7), (-.23, -.23, .9), (-.2, .24, .75))):
        made.append(lathe([(.004, 0), (.0022, .032 * s)], "#8a6a42 r0.9", (x, .018, z), sides=5))
        heart = Vector((x, .018 + .044 * s, z))
        for k in range(7):
            turn = k * 2.4 + i
            out, up = (0 if k == 0 else .019 * s if k < 5 else .011 * s), (.014 * s if k == 0 else (-.005 + .002 * (k % 3)) * s if k < 5 else .008 * s)
            middle = heart + Vector((math.cos(turn) * out, up, math.sin(turn) * out))
            r = (.0135 - .0012 * (k % 3)) * s
            if 0 < k < 4:
                made.append(tube([(x, .018 + .022 * s, z), tuple(middle)], .0011, "#8a6a42 r0.9", sides=4))
            clump = lathe([(0, -r), (r * .75, -r * .65), (r, 0), (r * .75, r * .65), (0, r)], ("#4f7a3f r0.95", "#5d8a42 r0.95", "#426b39 r0.95")[(i + k) % 3], tuple(middle), (0, k * 50, 0), sides=7, crease=180)
            rumple(clump, r * .4, r * .55, i * 11 + k)
            tint(clump, lambda p, c: c * (.85 + .7 * noise.noise(p * 190)))
            made.append(clump)
    # Vinegar in a bottle and a box of soda.
    made += [lathe([(0, .124), (.0135, .124), (.0145, .121), (.0145, .107), (.0135, .105)], "#b23a2c r0.5", (-.42, 0, .1), sides=16), lathe([(.0288, .03), (.0288, .072)], "#efe6cc r0.5", (-.42, 0, .1), sides=24), lathe([(.029, .058), (.029, .066)], "#b23a2c r0.5", (-.42, 0, .1), sides=24)]
    made += [box((.09, .12, .05), (-.42, 0, -.06), "#d8733a r0.9", r=.0015, steps=1), box((.0905, .035, .0505), (-.42, .044, -.06), "#efe6cc r0.9", r=.0015, steps=1), box((.03, .0012, .05), (-.392, .12, -.06), "#efe6cc r0.9")]
    bottle = [lathe([(0, 0), (.025, 0), (.028, .003), (.028, .074), (.024, .088), (.013, .1), (.012, .108)], "#dfe9e4 r0.08 a0.4", (-.42, 0, .1), sides=24)]
    return shade(made, .05, .5, 14, plain=[ground]) + bottle


def globe_stand():
    made = [wood(lathe([(0, 0), (.096, 0), (.1, .004), (.099, .011), (.09, .017), (.07, .02), (.05, .025), (.032, .034), (.022, .044), (0, .044)], "#ffffff", sides=36), OAK, "x")]
    made.append(lathe([(.016, .043), (.016, .047), (.009, .052), (.0075, .062), (.011, .068), (.011, .074), (.007, .078), (.007, .088)], BRASS, sides=18))
    # The half ring that holds the poles, with marks for the degrees.
    ring_, r = [], .1775
    start_, end = math.radians(66.5 + 2), math.radians(-113.5 - 2)
    n = 40
    for k in range(n + 1):
        a = start_ + (end - start_) * k / n
        c, s = math.cos(a), math.sin(a)
        ring_.append([(c * (r + o), .27 + s * (r + o), z) for o, z in ((-.002, -.0055), (-.002, .0055), (.002, .0055), (.002, -.0055), (-.002, -.0055))])
    band = skin(ring_, BRASS)
    tidy(band)
    made.append(band)
    for k in range(1, 18):
        a = start_ + (end - start_) * k / 18
        c, s = math.cos(a), math.sin(a)
        long = .0075 if k % 3 == 0 else .004
        made += move([flat(.0008, long, 0, 0, 0, DARK, (0, 0, 1))], (c * r, .27 + s * r, .0057), (0, 0, math.degrees(a)))
    for a, way in ((math.radians(66.5), 1), (math.radians(-113.5), 1)):
        made += [lathe([(0, -.012), (.0045, -.012), (.0045, .004), (.0065, .006), (.0065, .01), (.003, .014), (0, .0145)], BRASS, (math.cos(a) * .176, .27 + math.sin(a) * .176, 0), (0, 0, math.degrees(a) - 90), sides=10)]
    return shade(made, .04, .4, 14)


def metronome():
    rings = lambda y, w, d: [(x, y, z) for x, z in ((w, d), (-w, d), (-w, -d), (w, -d))]
    made = [board((.126, .016, .098), (0, .006, 0), WALNUT, r=.004)]
    body = loft([rings(.02, .056, .042), rings(.215, .03, .024)], "#ffffff", low=True, high=True, crease=20)
    made.append(wood(bevel(body, .003, 2), WALNUT, "y"))
    cap = loft([rings(.213, .031, .025), rings(.218, .0325, .0265), rings(.222, .0315, .0255), rings(.236, .011, .009), rings(.238, 0.008, .006)], "#ffffff", low=True, high=True, crease=20)
    made.append(wood(cap, WALNUT, "x"))
    # The open front: a pale scale in a sunk panel that leans with the body.
    lean = math.degrees(math.atan2(.018, .195))
    front = [cut_out([(-.042, .03), (.042, .03), (.0225, .19), (-.0225, .19)], .002, BLACK), cut_out([(-.0095, .04), (.0095, .04), (.0095, .184), (-.0095, .184)], .001, "#e9dfc2 r0.5", (0, 0, .0014))]
    front += [flat(.006 if i % 3 else .011, .0009, (.0045 if i % 2 else -.0045) if i % 3 else 0, .05 + i * .0075, .0022, "#1d1e1d r0.5") for i in range(18)]
    made += move(front, (0, .018, .0432), (-lean, 0, 0))
    made += [lathe([(0, 0), (.007, 0), (.008, .003), (.008, .006)], BLACK, (sx * .05, 0, sz * .037), sides=10) for sx in (-1, 1) for sz in (-1, 1)]
    made += [lathe([(.004, 0), (.004, .012)], BRASS, (.05, .06, 0), (0, 0, -82), sides=8), box((.0035, .018, .026), (.0645, .053, 0), BRASS, r=.0015, steps=1)]
    arm = [tube([(0, 0, 0), (0, .165, 0)], .0014, CHROME, sides=6), lathe([(0, -.0025), (.0055, -.0025), (.0055, .0025), (0, .0025)], BRASS, (0, 0, 0), T90, sides=10), cut_out([(-.011, .102), (.011, .102), (.0075, .122), (-.0075, .122)], .006, BRASS, r=.0015)]
    return {"Metronome": shade(made, .03, .4, 14, plain=[made[1]]), "MetronomeArm": arm}


def microphone():
    made = [lathe([(0, 0), (.072, 0), (.0755, .004), (.0755, .012), (.07, .022), (.055, .028), (.02, .031), (0, .031)], STEEL, sides=32)]
    made += [lathe([(.0765, .001), (.0775, .003), (.0765, .006)], RUBBER, sides=32), lathe([(.018, .03), (.018, .036), (.0125, .042)], CHROME, sides=18)]
    neck = [(0, .036, 0), (0, .16, 0), (0, .24, .02), (0, .272, .055)]
    made.append(tube(neck, .0062, CHROME, sides=10, smooth=5))
    # The coils of the gooseneck.
    made += [lathe([(.0062, -.0018), (.0077, 0), (.0062, .0018)], CHROME, (0, .044 + i * .0062, 0), sides=10) for i in range(18)]
    head = [lathe([(.0085, -.03), (.012, -.028), (.0225, -.016), (.0225, .001)], "#3a3d3c r0.5", sides=20), lathe([(.0225, 0), (.0245, .002), (.0245, .007), (.0225, .009)], CHROME, sides=20), lathe([(.0232, .008), (.0268, .018), (.0268, .032), (.0215, .045), (.012, .052), (0, .054)], STEEL, sides=20, crease=80)]
    head += [lathe([(r, y), (r + .0009, y + .0009), (r, y + .0018)], "#3a3d3c r0.5", sides=16) for r, y in ((.0248, .012), (.0266, .018), (.027, .024), (.0268, .03), (.0246, .036), (.0215, .042))]
    made += move(head, (0, .28, .062), (62, 0, 0))
    # The bar to press, and the ring of its light.
    made += move([box((.056, .012, .026), (0, 0, 0), BLACK, r=.005), lathe([(.009, 0), (.009, .002), (.0065, .0045)], CHROME, (0, .012, 0), sides=14)], (.046, .024, .036), (12, 0, 0))
    made.append(tube([(-.02, .012, -.07), (-.04, .006, -.1), (-.1, .004, -.13), (-.16, .004, -.11), (-.2, .004, -.15)], .0028, BLACK, sides=6, smooth=3))
    return shade(made, .035, .4, 14)


def stamp():
    made = [wood(lathe([(0, .022), (.012, .022), (.0105, .03), (.0075, .044), (.0085, .058), (.0145, .07), (.0185, .083), (.0175, .095), (.0105, .104), (0, .106)], "#ffffff", sides=20), OAK, "y")]
    made += [box((.062, .008, .03), (0, .016, 0), CHROME, r=.002, steps=1), *[box((.003, .02, .026), (s * .0285, .002, 0), CHROME, r=.001, steps=1) for s in (-1, 1)], box((.05, .003, .022), (0, 0, 0), RUBBER)]
    for i in range(4): # Bands of rubber numbers on their wheels.
        made += [lathe([(0, -.0048), (.0085, -.0048), (.0085, .0048), (0, .0048)], RUBBER, (-.018 + i * .012, .0105, 0), (0, 0, 90), sides=14), lathe([(0, -.0058), (.0095, -.0058), (.0095, -.005), (0, -.005)], CHROME, (-.018 + i * .012, .0105, 0), (0, 0, 90), sides=14)]
    pad = [box((.112, .012, .082), (0, 0, 0), "#2b2924 r0.3", r=.004), box((.094, .004, .064), (0, .0105, 0), "#4a2f6b r0.9", r=.0015, steps=1)]
    lid = move([box((.112, .007, .082), (0, 0, .041), "#2b2924 r0.3", r=.003, steps=1)], (0, .012, -.042), (-100, 0, 0))
    return {"Stamp": shade(made, .02, .4, 12), "Pad": shade(pad + lid, .03, .4, 12)}


if __name__ == "__main__":
    def all_():
        moving = {**filmstrip(), **ditto(), **metronome(), **polisher(), **stamp()}
        return {name: moving[name] for name in ("Platter", "Arm", "Knob", "Drum", "Crank", "MetronomeArm", "Polisher", "Brush", "Stamp", "Pad")}
    start()
    export("art/models/school_machines/machines.glb", all_())
    singles("machines", {"overhead": overhead, "film": lambda: filmstrip()["Film"], "ditto": lambda: ditto()["Ditto"], "habitat": habitat, "volcano": volcano, "globe_stand": globe_stand, "metronome": lambda: metronome()["Metronome"], "microphone": microphone}, baked=False)
    if len(sys.argv) > 1:
        out = sys.argv[1]
        start()
        overhead()
        f = filmstrip()
        move(f["Platter"], (-.27, .09, .02))
        move(f["Arm"], (-.115, .135, -.08))
        move(f["Knob"], (.31, .16, .06))
        move([t for n in f.values() for t in n], (.85, 0, 0))
        d = ditto()
        move(d["Drum"], (0, .2, 0))
        move(d["Crank"], (0, .2, .17))
        move([t for n in d.values() for t in n], (1.75, 0, 0))
        see(out, (.9, 1.0, 2.3), (.88, .22, 0), (760, 420), 36)
        start()
        habitat()
        move(volcano(), (.9, 0, 0))
        move(globe_stand(), (1.45, 0, 0))
        m = metronome()
        move(m["MetronomeArm"], (0, .05, .052))
        move([t for n in m.values() for t in n], (1.7, 0, .1))
        move(microphone(), (1.95, 0, 0))
        s = stamp()
        move([t for n in s.values() for t in n], (2.15, 0, .1))
        see(out.replace(".png", "_b.png"), (.95, .8, 2.4), (.95, .16, 0), (760, 420), 36)
        start()
        p = polisher()
        move(p["Brush"], (0, 0, .12))
        see(out.replace(".png", "_c.png"), (1.3, 1.1, 1.4), (0, .5, -.2), (480, 480), 36)
