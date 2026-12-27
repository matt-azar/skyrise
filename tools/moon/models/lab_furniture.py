#!/usr/bin/env python3
"""Sculpts the laboratory's benches, cupboards, racks, hood and gantry.

  python3 tools/moon/models/lab_furniture.py [NAME...] [--look]
"""
from lab_kit import *


def fronts(w, n, y, z, drawer=.16, high=.6, seed=0):
    """Drawers over doors along a cabinet, with pulls, hinges, card holders and locks."""
    made, each = [], w / n
    for i in range(n):
        x = -w / 2 + each * (i + .5)
        made += [box((each - .012, drawer, .02), (x, y + high + .012, z), SAGE, .005), box((each - .012, high, .02), (x, y, z), SAGE, .005),
                 pull(.13, (x, y + high + .012 + drawer * .42, z + .01)), pull(.13, (x + (each / 2 - .06) * (1 if i % 2 else -1), y + high - .12, z + .01), (0, 0, 90)),
                 box((.075, .028, .003), (x, y + high + .012 + drawer * .72, z + .01), ALU, .001), box((.064, .019, .001), (x, y + high + .012 + drawer * .72 + .0045, z + .013), CREAM),
                 hinge((x + (each / 2 - .004) * (-1 if i % 2 else 1), y + .1, z + .012), (0, 0, 0 if i % 2 else 180)), hinge((x + (each / 2 - .004) * (-1 if i % 2 else 1), y + high - .1, z + .012), (0, 0, 0 if i % 2 else 180)),
                 lathe([(.009, 0), (.009, .004), (.004, .005), (0, .003)], ALU, (x + each / 2 - .05, y + high + .012 + drawer * .72, z + .01), FRONT, sides=10)]
    return made


def carcass(w, d=.66, top=True, n=None):
    made = [box((w - .06, .1, d - .12), (0, 0, -.03), CHAR), box((w - .004, .76 if top else .55, d - .04), (0, .1, -.02), WHITE, .006)]
    if not top: # Room for a sink
        made += [box((w - .004, .23, .02), (0, .63, .29), WHITE), box((w - .004, .23, .02), (0, .63, -.33), WHITE)] + [box((.02, .23, d - .04), (s * (w / 2 - .012), .63, -.02), WHITE) for s in (-1, 1)]
    made += fronts(w - .03, n or round(w / .6), .118, d / 2 - .035)
    if top:
        made.append(box((w, .042, .71), (0, .858, 0), STONE, .007))
    return made


def spine(w, taps=(), sockets=()):
    """The service trunk at the back of a bench: gas taps, sockets and a raised lip."""
    made = [box((w, .11, .075), (0, .9, -.315), PANEL, .006), box((w, .012, .11), (0, 1.01, -.3), STEEL, .003)]
    for x in taps:
        for i, color in enumerate((ORANGE, SAGE)):
            q = x + i * .07
            made += [lathe([(.017, 0), (.017, .006), (.009, .01), (.009, .04)], ALU, (q, .955, -.277), FRONT, sides=12), valve((q, .955, -.24), (0, 0, 90), color, ALU),
                     tube([(q, .93, -.24), (q, .915, -.215), (q, .915, -.185)], .005, ALU, sides=8)]
    for x in sockets:
        made += [box((.12, .075, .008), (x, .918, -.275), ALU, .003), screws(.12, .075, (x, .955, -.267), .01, .003)]
        for q in (-.027, .027):
            made += [cut_out(circle(.019, sides=16), .004, "#e6dfc8 r0.5", (x + q, .955, -.266), r=.001)] + [box((.003, .011, .002), (x + q + k, .952, -.2642), HOLE) for k in (-.006, .006)]
    return made


def bench_sink():
    """3.2 m, with a steel sink at x -0.7."""
    made = carcass(3.2, top=False)
    made += [box((.63, .042, .71), (-1.285, .858, 0), STONE, .007), box((2.03, .042, .71), (.585, .858, 0), STONE, .007), box((.54, .042, .13), (-.7, .858, .29), STONE, .007), box((.54, .042, .16), (-.7, .858, -.275), STONE, .007)]
    x, z, w, d, deep = -.7, .015, .53, .42, .22
    made.append(cut_out(rounded(w + .05, d + .05, .05), .004, STEEL, (x, .902, z), (90, 0, 0), r=.0015, holes=[rounded(w - .03, d - .03, .05)]))
    made += [box((w, .003, d), (x, .69, z), "moon_metal #8b9194"), lathe([(.03, 0), (.028, .003), (.018, .004), (.016, .001), (0, .001)], ALU, (x, .693, z), sides=16)]
    made += [box((.004, .21, d - .02), (x + s * (w / 2 - .013), .692, z), "moon_metal #8b9194") for s in (-1, 1)] + [box((w - .02, .21, .004), (x, .692, z + s * (d / 2 - .013)), "moon_metal #8b9194") for s in (-1, 1)]
    made += spine(3.2, (-1.4, .2, 1.2), (.75, -.2))
    # A rack of wet flasks and a brush by the sink, a folded towel on a rail below it
    rack = [box((.3, .012, .16), (0, 0, 0), WHITE, .003), box((.3, .3, .012), (0, .0, -.07), WHITE, .003, turn=(-8, 0, 0))]
    for i in range(4):
        for j in range(2):
            rack.append(tube([(-.105 + i * .07, .1 + j * .12, -.075), (-.105 + i * .07, .125 + j * .12, .0)], .004, ALU, sides=6))
    for i, kind in enumerate((0, 1, 0, 2, 1, 0)):
        rack.append(flask(kind, (-.105 + (i % 4) * .07, .12 + (i // 4) * .12, .0), (155, 0, 0), .62))
    made += put(flat(rack), (-1.36, .9, -.12), (0, 8, 0))
    made += [tube([(-.95, .79, .31), (-.95, .79, .345), (-.45, .79, .345), (-.45, .79, .31)], .006, ALU, sides=8)]
    towel = sheet((.3, .62), "moon_canvas #cfd2c4", parts=(10, 24))
    bend(towel, lambda p: Vector((p.x + .004 * math.sin(p.z * 14), (-abs(p.z) + .008 * 0) if abs(p.z) > .012 else 0, .012 * (1 if p.z > 0 else -1) + .006 * math.sin(p.x * 34) * min(1, abs(p.z) * 5))))
    made += [modify(t, "SOLIDIFY", thickness=.004) for t in put([towel], (-.7, .799, .345))]
    return {"Bench": made}, ((.4, 1.9, 2.2), (-.7, .7, 0))


def bench_middle():
    made = carcass(3.2) + spine(3.2, (-1.05, .45), (-.6, 1.25))
    # Along the back: logbooks, a rack of thin sections, a tray of lenses
    made += put(flat([book(i, .04, .25, .19, (i * .043, 0, 0)) for i in (0, 1, 2, 3)] + [book(5, .04, .24, .19, (.19, 0, 0), (0, 0, 12))]), (-.36, .9, -.17))
    return {"Bench": made}, ((.4, 1.9, 2.2), (0, .7, 0))


def bench_east():
    made = carcass(2.6, n=4) + spine(2.6, (-.9, 1.0), (.45,))
    made += put(flat([[lathe([(.0, 0), (.1, 0), (.102, .004), (.102, .042), (.098, .046), (.094, .046), (.094, .02), (0, .02)] if k == 3 else [(0, 0), (.098, 0), (.098, .008), (.102, .01), (.102, .044), (.098, .046), (0, .046)], BRASS if k % 2 else STEEL, (0, k * .046, 0), sides=24)] for k in range(4)] + [label("sieve", .016, (0, .07, 0), wrap=.1035)]), (.98, .9, -.12))
    return {"Bench": made}, ((.4, 1.9, 2.2), (0, .7, 0))


def flask(kind, at, turn=(0, 0, 0), scale=1.0, fill=None):
    """0 conical, 1 beaker, 2 round, 3 cylinder. With what is in it."""
    if kind == 0:
        line = [(0, 0), (.045, 0), (.048, .006), (.02, .09), (.017, .13), (.021, .134), (.018, .134), (.015, .125)]
        body = [(0, .002), (.044, .002), (.036, .035), (0, .035)]
    elif kind == 1:
        line = [(0, 0), (.035, 0), (.038, .004), (.038, .1), (.042, .105), (.036, .1), (.036, .006), (0, .004)]
        body = [(0, .006), (.035, .006), (.035, .05), (0, .05)]
    elif kind == 2:
        line = [(0, 0), (.03, .005), (.05, .03), (.056, .055), (.05, .08), (.028, .102), (.016, .11), (.016, .16), (.02, .163), (.014, .163)]
        body = [(0, .004), (.03, .008), (.048, .03), (.053, .05), (0, .05)]
    else:
        line = [(.034, 0), (.034, .006), (.016, .01), (.016, .24), (.02, .244), (.014, .24), (.014, .012), (0, .012)]
        body = [(0, .013), (.0135, .013), (.0135, .13), (0, .13)]
    made = [lathe(line, GLASS, sides=18)]
    if fill:
        made.append(lathe(body, fill, sides=16))
    return put(made, at, turn, scale)


def shelves():
    """An open cupboard for reagents, 1.7 m, which hangs over the benches. Its underside has a lamp."""
    w, h, d = 1.7, .8, .3
    made = [box((w, .02, d), (0, 0, 0), WHITE, .004), box((w, .02, d), (0, h - .02, 0), WHITE, .004), box((w, h, .012), (0, 0, -d / 2 + .006), PANEL)]
    made += [box((.02, h, d), (s * (w / 2 - .01), 0, 0), WHITE, .004) for s in (-1, 1)] + [box((.014, h - .03, d - .02), (0, .015, 0), WHITE)]
    made += [box((w - .03, .014, d - .02), (0, .4, 0), WHITE, .003)]
    for y in (.06, .46): # Rails so that nothing slides off in a landing
        made += [tube([(-w / 2 + .01, y, d / 2 - .008), (w / 2 - .01, y, d / 2 - .008)], .004, ALU, sides=8)]
    made += [box((w, .035, .02), (0, h - .035, d / 2 - .008), ORANGE, .004)]
    made += [box((1.0, .025, .1), (0, -.025, .03), ALU, .005), box((.96, .004, .07), (0, -.029, .03), LIT)]
    for n, (x, y, what, seed) in enumerate(((-.42, .02, "bottles", 3), (.42, .02, "bottles", 8), (-.42, .414, "tins", 5), (.42, .414, "mixed", 11))):
        made += row(what, .8, .24, (x, y, -.01), seed, .28)
    return {"Shelves": made}, ((.7, .7, 1.7), (0, .4, 0))


def rack(name, loads, seed):
    """Slotted angle, five shelves, 1.1 m wide and 2.1 m high."""
    w, d = 1.1, .4
    made = []
    for x in (-w / 2, w / 2):
        for z in (-d / 2, d / 2):
            sx, sz = -1 if x > 0 else 1, -1 if z > 0 else 1
            made += [box((.035, 2.06, .003), (x + sx * .0175, .02, z), "moon_enamel #7f8683"), box((.003, 2.06, .035), (x, .02, z + sz * .0175), "moon_enamel #7f8683"), box((.045, .02, .045), (x + sx * .012, 0, z + sz * .012), RUBBER, .003)]
            if z > 0:
                made += [box((.007, .018, .001), (x + sx * .018, .08 + k * .066, z + .0021), HOLE) for k in range(30)]
    for k, what in enumerate(loads):
        y = .12 + k * .42
        made += [box((w - .01, .025, d - .01), (0, y, 0), PANEL, .004)] + [bolt((s * (w / 2 - .018), y + .012, d / 2 + .002), r=.006) for s in (-1, 1)]
        made += [tube([(-w / 2, y + .075, d / 2 + .003), (w / 2, y + .075, d / 2 + .003)], .004, ALU, sides=6)]
        if what:
            made += row(what, w - .09, d * .85, (0, y + .025, 0), seed + k, .3)
    return {"Rack": made}, ((1.0, 1.5, 3.0), (0, 1.0, 0))


def rack_books(): return rack("rack_books", ("carton", "books", "books", "mixed", "carton"), 20)
def rack_tins(): return rack("rack_tins", ("carton", "tins", "tins", "bottles", "tins"), 40)


def hood():
    """A fume hood, 1.6 m. The sash is a part of its own: shut, its lower edge is at y 0.96."""
    w, d = 1.6, .8
    made = [box((w - .06, .1, d - .14), (0, 0, -.03), CHAR), box((w, .78, d - .06), (0, .1, -.02), WHITE, .006)] + fronts(w - .03, 3, .118, d / 2 - .055)
    made += [box((w, .045, d + .02), (0, .88, .01), STONE, .008), tube([(-w / 2 + .1, .945, d / 2 - .02), (w / 2 - .1, .945, d / 2 - .02)], .014, STEEL, sides=12)]
    for s in (-1, 1): # Posts with the services on them
        made += [box((.11, 1.4, .1), (s * (w / 2 - .055), .925, d / 2 - .08), WHITE, .008), box((.03, 1.4, d - .12), (s * (w / 2 - .015), .925, -.06), WHITE, .005)]
        for k in range(3):
            y = 1.08 + k * .13
            made += [valve((s * (w / 2 - .055), y, d / 2 - .022), (0, 0, 90), (ORANGE, SAGE, ALU)[k], ALU, 1.15), lathe([(.02, 0), (.02, .005), (.01, .008)], ALU, (s * (w / 2 - .055), y, d / 2 - .03), FRONT, sides=12)]
    x = w / 2 - .055
    made += [box((.075, .15, .008), (x, 1.5, d / 2 - .03), CHAR, .002), toggle((x, 1.61, d / 2 - .022)), jewel((x, 1.56, d / 2 - .022)), label("blower", .013, (x, 1.525, d / 2 - .0215)), gauge("water", .034, (-x, 1.6, d / 2 - .03))]
    made += [box((w - .1, 1.34, .012), (0, .925, -d / 2 + .06), PANEL), box((w - .16, .5, .01), (0, 1.02, -d / 2 + .1), "moon_enamel #d3d6cf", .002), box((w - .16, .5, .01), (0, 1.57, -d / 2 + .115), "moon_enamel #d3d6cf", .002, turn=(6, 0, 0))]
    made += [box((w, .32, .07), (0, 2.005, d / 2 - .055), WHITE, .008), box((w, .05, d - .06), (0, 2.275, -.03), WHITE, .006), box((w - .2, .03, .12), (0, 2.23, .05), LIT), box((w - .22, .06, .02), (0, 1.99, d / 2 - .09), CHAR)]
    made += [box((w - .3, .045, .012), (0, 2.25, d / 2 - .02), ORANGE, .003), label("hood", .06, (-.45, 2.14, d / 2 - .0185)), label("warn_sash", .036, (.36, 2.14, d / 2 - .0185)), screws(w, .3, (0, 2.16, d / 2 - .02), .03, .006)]
    # A still at work: mantle, round flask, slanting condenser, receiver
    b = []
    b += [box((.16, .012, .2), (-.08, 0, -.02), IRON, .003), lathe([(.006, 0), (.006, .62), (0, .625)], STEEL, (-.14, .01, -.07), sides=8)]
    b += [lathe([(0, 0), (.08, 0), (.085, .01), (.085, .07), (.06, .085), (.05, .06), (0, .05)], SAGE, (-.02, .012, 0), sides=22), knob(.012, (-.02, .04, .085)), flask(2, (-.02, .075, 0), fill="#b8622a r0.1")]
    b += [tube([(-.02, .23, 0), (-.02, .3, 0), (.02, .325, 0), (.3, .19, 0)], .008, GLASS, sides=10), lathe([(.01, 0), (.021, .015), (.021, .235), (.01, .25)], GLASS, (.06, .306, 0), (0, 0, -116), sides=14)]
    b += [tube([(-.14, .42, -.07), (-.02, .3, -.02)], .004, STEEL, sides=6), flask(0, (.32, 0, 0), fill="#d9b478 r0.1"), tube([(.3, .19, 0), (.32, .15, 0), (.32, .125, 0)], .007, GLASS, sides=10)]
    b += [hose([(.09, .31, .015), (.12, .42, .02), (.3, .5, -.1), (.42, .45, -.24)], .005, ORANGE.replace("moon_enamel ", "") + " r0.5"), hose([(.25, .22, .015), (.3, .1, .1), (.42, .06, 0), (.45, .1, -.24)], .005, ORANGE.replace("moon_enamel ", "") + " r0.5")]
    b += [flask(1, (-.34, 0, .06), fill="#7f9a72 r0.1"), flask(3, (-.44, 0, -.04), fill="#c9d4d0 r0.1"), flask(0, (-.32, 0, -.1)), bottle("bottle_6", .045, .2, (.48, 0, -.08), turn=-15), bottle("bottle_2", .045, .2, (.56, 0, .02), turn=10)]
    made += put(flat(b), (-.02, .925, -.06))
    sash = [box((w - .23, .03, .025), (0, 0, 0), ALU, .004), box((w - .23, .03, .02), (0, .57, 0), ALU, .004)] + [box((.03, .57, .02), (s * (w / 2 - .13), .015, 0), ALU, .004) for s in (-1, 1)]
    sash += [box((w - .28, .55, .005), (0, .025, 0), GLASS), pull(.5, (0, .015, .012), out=.035, r=.008)]
    return {"Hood": made, "Sash": sash}, ((.9, 1.75, 2.4), (0, 1.25, 0))


def cylinders():
    """Four gas bottles chained to a rail in the corner, with regulators and the lines that go up from them."""
    made = []
    for i, (color, name, r, h) in enumerate((("moon_enamel #6b7174", "argon", .115, 1.32), ("moon_enamel #4f6256", "oxygen", .115, 1.32), ("moon_enamel #7a4a30", "helium", .1, 1.2), ("moon_enamel #2d3031", "n2", .115, 1.32))):
        x, z = -.4 + i * .265, .03 * (i % 2)
        b = [lathe([(0, 0), (r * .92, 0), (r, .02), (r, h - .16), (r * .93, h - .09), (r * .7, h - .035), (.045, h - .008), (.04, h)], color, sides=24), lathe([(.042, h - .01), (.042, h + .03), (.034, h + .034), (.02, h + .036)], STEEL, sides=16)]
        b += [lathe([(.016, 0), (.016, .06), (.011, .064), (.011, .085)], BRASS, (0, h + .03, 0), sides=8), wheel(.032, (0, h + .108, 0), (-90, 0, 0), SAGE, 4)]
        b += [tube([(0, h + .06, .012), (0, h + .06, .07)], .009, BRASS, sides=8), lathe([(.03, 0), (.033, .008), (.033, .03), (.026, .04), (.01, .044), (.01, .06), (.02, .062), (.02, .075), (0, .078)], BRASS, (0, h + .06, .06), FRONT, sides=16)]
        b += [gauge("bottle", .028, (-.052, h + .095, .072), (0, -10, 0), BRASS, 18), gauge("psi", .028, (.052, h + .095, .072), (0, 10, 0), BRASS, 18), tube([(-.03, h + .062, .075), (-.052, h + .068, .075)], .006, BRASS, sides=6), tube([(.03, h + .062, .075), (.052, h + .068, .075)], .006, BRASS, sides=6)]
        b += [label(name, .05, (0, h - .36, 0), wrap=r * 1.01), label("tin_%d" % i, .001, (0, .5, -.05))][:1]
        b += [tube([(0, h + .035, .085), (0, h - .02, .1), (.04, h + .0, .02), (.05, h + .2, -.09), (.05, 2.28, -.16)], .0055, COPPER, smooth=5, sides=6)]
        made += put(flat(b), (x, .0, z))
        # The chain
        for q in range(12):
            a = math.radians(-78 + q * 14.2)
            made.append(lathe([(.0085, -.003), (.0105, 0), (.0085, .003), (.0065, 0), (.0085, -.003)], STEEL, (x + math.sin(a) * (r + .008), .92, z + math.cos(a) * (r + .008)), (90, math.degrees(a), 90 if q % 2 else 0), sides=6))
    made += [box((1.1, .05, .03), (0, .9, -.13), SAGE, .005), box((1.1, .05, .03), (0, .3, -.13), SAGE, .005), box((1.12, .03, .34), (0, -.0, 0), IRON, .004), box((1.08, .08, .05), (0, 2.26, -.16), SAGE, .006)]
    return {"Bottles": made}, ((1.0, 1.7, 2.6), (0, 1.1, 0))


def dry():
    """Dry storage for the older samples: eight glass doors clamped on rubber, with nitrogen behind each."""
    w, d, h = 1.16, .52, 2.12
    made = [box((w - .04, .12, d - .06), (0, 0, -.02), CHAR), box((w, h - .12, .02), (0, .12, -d / 2 + .01), STEEL)]
    made += [box((.03, h - .12, d - .03), (x, .12, 0), STEEL, .004) for x in (-w / 2 + .015, w / 2 - .015)] + [box((.03, h - .3, d - .05), (0, .12, -.01), STEEL)]
    made += [box((w + .006, .1, d - .024), (0, .118, 0), STEEL, .004), box((w + .006, .19, d - .02), (0, h - .19, 0), STEEL, .006)]
    for k in range(4):
        y = .22 + k * .4275
        if k:
            made.append(box((w - .062, .03, d - .05), (0, y - .015, -.01), STEEL))
        for s in (-1, 1):
            x = s * .283
            door = [cut_out(rounded(.53, .41, .03), .022, ALU, (0, 0, .011), r=.004, holes=[rounded(.41, .29, .04)]), cut_out(rounded(.43, .31, .045), .008, RUBBER, (0, 0, .024), r=.002, holes=[rounded(.395, .275, .04)]), box((.41, .29, .004), (0, -.145, .012), GLASS)]
            door += [wing((qx * .235, qy * .13, .02), size=.8) for qx in (-1, 1) for qy in (-1, 1)] + [label(f"tin_{(k * 2 + (s > 0)) % 8}", .032, (0, -.178, .0232))]
            made += put(flat(door), (x, y + .2, d / 2 - .016))
            for i in range(4):
                made += tin(i + k * 3 + (s > 0), .046, .1, (x - .15 + i * .1, y + .031, .0 + .03 * (i % 2)), (i * 37) % 30 - 15)
            if (k + (s > 0)) % 2:
                made += [tin(i + k, .046, .1, (x - .1 + i * .1, y + .13, -.02 + .02 * i), 9 * i) for i in range(2)]
            made.append(box((.5, .015, d - .06), (x, y + .015, -.01), STEEL))
    made += [label("storage", .05, (-.32, h - .095, d / 2 - .008)), gauge("n2", .045, (.12, h - .095, d / 2 - .01)), gauge("celsius", .045, (.25, h - .095, d / 2 - .01)), valve((.42, h - .1, d / 2 + .01), size=1.4), tube([(.45, h - .1, d / 2 + .01), (.53, h - .1, d / 2 + .01), (.545, h - .06, d / 2 - .02), (.545, h + .02, .1), (.545, h + .13, .0)], .008, COPPER, sides=8)]
    return {"Dry": made}, ((1.0, 1.6, 2.8), (0, 1.1, 0))


def stool():
    """Steel tube, a foot ring and a vinyl seat on a screw. The seat is at 0.665."""
    made = []
    for i in range(4):
        a = math.radians(45 + 90 * i)
        c, s = math.cos(a), math.sin(a)
        made += [tube([(c * .235, .012, s * .235), (c * .15, .5, s * .15), (c * .11, .555, s * .11), (c * .03, .565, s * .03)], .011, "moon_enamel #b9bfb8", smooth=4, sides=8), lathe([(.017, 0), (.018, .02), (.013, .03), (.012, .03)], RUBBER, (c * .237, 0, s * .237), sides=10)]
    ring = [(math.cos(math.tau * i / 28) * .2, .22, math.sin(math.tau * i / 28) * .2) for i in range(29)]
    made += [tube(ring, .008, ALU, sides=8, caps=False), lathe([(.03, .54), (.034, .545), (.034, .58), (.014, .585), (.014, .61)], STEEL, sides=14)]
    made += [lathe([(.05, .605), (.165, .61), (.17, .617), (.165, .62)], STEEL, sides=26), lathe([(.16, .616), (.172, .622), (.178, .635), (.175, .65), (.165, .655), (.17, .6585), (.16, .664), (.1, .669), (0, .671)], "moon_vinyl #39423d", sides=26), lathe([(.02, .6695), (.018, .672), (0, .673)], "moon_vinyl #39423d", sides=10)]
    return {"Stool": made}, ((.7, 1.0, 1.1), (0, .35, 0))


def table():
    """The sorting table: a steel top with a lip, two shallow trays, casters and a loaded shelf."""
    w, d = 2.4, 1.0
    made = [box((w, .03, d), (0, .868, 0), STEEL, .008)] + [box((w, .018, .014), (0, .893, s * (d / 2 - .007)), STEEL, .004) for s in (-1, 1)] + [box((.014, .018, d), (s * (w / 2 - .007), .893, 0), STEEL, .004) for s in (-1, 1)]
    made += [box((w - .1, .09, .03), (0, .78, s * (d / 2 - .08)), SAGE, .004) for s in (-1, 1)] + [box((.03, .09, d - .16), (s * (w / 2 - .06), .78, 0), SAGE, .004) for s in (-1, 1)]
    for s in (-1, 1): # The two halves: white enamel trays with rims
        made += [box((1.06, .004, .88), (s * .54, .8975, 0), "moon_enamel #d5d8d0", .001)] + [box((1.08, .014, .01), (s * .54, .8975, q * .44), ALU, .003) for q in (-1, 1)] + [box((.01, .014, .88), (s * .54 + q * .54, .8975, 0), ALU, .003) for q in (-1, 1)]
        made += [label("ruler", .018, (s * .54, .9018, .405), (-90, 0, 0), wide=.5)]
    for x in (-1, 1):
        for z in (-1, 1):
            at = (x * (w / 2 - .08), 0, z * (d / 2 - .09))
            made += [tube([(at[0], .1, at[2]), (at[0], .87, at[2])], .019, STEEL, sides=12), lathe([(.04, 0), (.044, .008), (.044, .03), (.04, .036)], RUBBER, (at[0] - .018, .042, at[2]), (0, 0, -90), sides=18), lathe([(.012, -.002), (.012, .042)], ALU, (at[0] - .018, .042, at[2]), (0, 0, -90), sides=8),
                     box((.052, .05, .012), (at[0], .055, at[2] - .026), IRON, .003), lathe([(.03, 0), (.03, .01), (.02, .016)], IRON, (at[0], .1, at[2]), sides=12)]
    made += [box((w - .16, .02, d - .16), (0, .24, 0), STEEL, .004), carton(.42, .18, .3, (.62, .26, 0), 6), carton(.34, .14, .28, (.2, .26, .1), -9, "tape_f", "#d8d2bf r0.85")]
    made += [box((.42, .2, .3), (-.52, .26, .02), DARK, .02), box((.424, .012, .304), (-.52, .385, .02), ALU, .004), latch((-.62, .39, .176)), latch((-.42, .39, .176)), pull(.14, (-.52, .465, .02), (-90, 0, 0), .03, .007, BLACK)]
    made += [lathe([(0, 0), (.13, 0), (.15, .015), (.165, .1), (.17, .1), (.155, .012), (.135, .006), (0, .006)], WHITE, (-.96, .26, -.05), sides=26)]
    # Tools at the end: tongs in a tray, a brush, a tape, a hand lens
    tray = [box((.2, .006, .3), (0, 0, 0), STEEL, .002)] + [box((.2, .016, .005), (0, 0, s * .15), STEEL, .001) for s in (-1, 1)] + [box((.005, .016, .3), (s * .1, 0, 0), STEEL, .001) for s in (-1, 1)]
    tray += [tube([(-.05, .012, .12), (-.055, .012, 0), (-.045, .012, -.12)], .004, ALU, sides=6), tube([(-.025, .012, .12), (-.02, .012, 0), (-.035, .012, -.12)], .004, ALU, sides=6), tube([(.03, .015, .12), (.03, .015, .0)], .009, ORANGE, sides=8), box((.034, .012, .05), (.03, .008, -.035), BRASS, .003), box((.032, .012, .045), (.03, .008, -.08), CLOTH, .003)]
    made += put(flat(tray), (0, .9015, .1), (0, 0, 0), .0001)[:0]
    return {"Table": made}, ((1.3, 1.9, 2.4), (0, .6, 0))


def case():
    """Under Dr. Calloway's trays: a cabinet of eight deep drawers with cheeks that hold the sloping bed."""
    w = 2.6
    made = [box((w - .08, .08, .5), (0, 0, -.02), CHAR), box((w, .76, .58), (0, .08, 0), WHITE, .008), box((w, .035, .016), (0, .79, .292), ORANGE, .004)]
    for i in range(4):
        for k, y in enumerate((.1, .435)):
            x = -.96 + i * .64
            made += [box((.625, .315, .018), (x, y, .294), SAGE, .005), pull(.16, (x, y + .19, .303)), box((.1, .034, .003), (x, y + .235, .303), ALU, .001), label(f"tin_{(i * 2 + k) % 8}", .001, (x, y, 0)), box((.088, .024, .001), (x, y + .24, .306), CREAM), screws(.6, .29, (x, y + .1575, .303), .02)]
            made = flat(made)
    for s in (-1, 1):
        made += [cut_out([(-.3, 0), (.3, 0), (.3, .06), (-.3, .345)], .028, WHITE, (s * 1.286, .84, 0), (0, -90, 0), r=.004)]
    made += [box((w - .03, .32, .02), (0, .84, -.285), PANEL, .003), box((w - .03, .05, .02), (0, .84, .288), WHITE, .003)]
    # The bed of the trays, with a paper for each name
    bed = [box((2.54, .02, .66), (0, -.04, 0), "#33413a r0.85")] + [box((.012, .05, .62), ((i - 3.5) * .355, -.025, -.01), ALU, .002) for i in range(8)] + [box((2.497, .05, .012), (0, -.025, z - .01), ALU, .002) for z in (-.31, 0, .31)]
    bed += [box((.32, .006, .062), ((i - 3) * .355, -.015, -.165 + .31 * k + .106), CREAM) for i in range(7) for k in range(2)]
    made += put(flat(bed), (0, .99, 0), (25, 0, 0))
    return {"Case": made}, ((1.3, 1.9, 2.6), (0, .8, 0))


def drawers():
    """The sample cabinet's frame, and one drawer to be used twelve times."""
    w, h = 1.4, 1.17
    frame = [box((w - .06, .1, .48), (0, 0, -.02), CHAR), box((w, .035, .56), (0, h - .035, 0), WHITE, .007), box((w, h - .1, .015), (0, .1, -.265), WHITE)] + [box((.026, h - .12, .53), (x, .1, 0), WHITE, .005) for x in (-w / 2 + .013, w / 2 - .013)] + [box((.026, h - .12, .5), (0, .1, -.01), WHITE)]
    # What stands on top: a globe of the Moon's near side would be too much, so trays, a loupe on a stand and a book
    frame += [box((.4, .03, .3), (-.42, h, 0), STEEL, .006), box((.37, .006, .27), (-.42, h + .028, 0), CLOTH)] + [tin(i, .042, .09, (-.55 + (i % 3) * .11, h + .034, -.06 + (i // 3) * .11), i * 13 - 30) for i in range(5)]
    frame += [book(5, .045, .25, .19, (.3, h + .022, .02), (0, 12, 90)), book(3, .04, .25, .19, (.31, h + .067, .02), (0, 4, 90)), lathe([(0, 0), (.06, 0), (.062, .008), (.02, .014), (.008, .02), (.008, .2)], IRON, (.0, h, .02), sides=18), lathe([(.042, -.006), (.046, 0), (.042, .006), (.038, 0), (.042, -.006)], BLACK, (0, h + .22, .05), (70, 0, 0), sides=20), lathe([(0, -.003), (.03, -.001), (.038, 0), (.03, .001), (0, .003)], GLASS, (0, h + .22, .05), (70, 0, 0), sides=16)]
    front = [box((.665, .162, .018), (0, -.081, .268), SAGE, .005), pull(.14, (0, -.035, .277), out=.026), cut_out(rounded(.22, .05, .004), .004, ALU, (0, .03, .279), r=.001, holes=[rounded(.2, .034, .003)]), box((.21, .04, .001), (0, .01, .2772), CREAM), screws(.66, .16, (0, 0, .277), .014)]
    front += [box((.635, .006, .5), (0, -.075, .01), PANEL)] + [box((.006, .095, .5), (s * .315, -.072, .01), ALU, .002) for s in (-1, 1)] + [box((.63, .095, .006), (0, -.072, -.238), ALU, .002)]
    return {"Frame": frame, "Drawer": front}, ((1.0, 1.7, 2.2), (0, .6, 0))


def locker():
    w, h, d = .6, 1.94, .5
    body = [box((w - .03, .08, d - .06), (0, 0, -.02), CHAR), box((w, h - .08, .015), (0, .08, -d / 2 + .008), SAGE)] + [box((.02, h - .08, d - .03), (s * (w / 2 - .01), .08, -.0), SAGE, .004) for s in (-1, 1)]
    body += [box((w, .03, d - .02), (0, h - .03, 0), SAGE, .006), box((w, .03, d - .03), (0, .08, 0), SAGE), box((w - .04, .015, d - .06), (0, 1.52, -.01), SAGE)]
    door = [box((.555, 1.76, .02), (0, -.88, 0), SAGE, .005), louvers(.3, .16, (0, .68, .01), n=6, finish=SAGE), louvers(.3, .16, (0, -.68, .01), n=6, finish=SAGE), pull(.16, (.21, .02, .012), (0, 0, 90), .035, .007), box((.16, .045, .003), (0, .45, .01), ALU, .001), box((.145, .032, .001), (0, .4565, .013), CREAM), lathe([(.011, 0), (.011, .005), (0, .004)], ALU, (.21, -.12, .01), FRONT, sides=12)]
    door += [hinge((-.283, y, .008), (0, 0, 0), .08) for y in (-.7, 0, .7)]
    return {"Body": body, "Door": put(flat(door), (0, 1.01, .245))}, ((.9, 1.5, 2.6), (0, 1, 0))


def oven():
    """A drying oven for samples, 0.7 m wide, on a cabinet. The door is hinged at x -0.31, z 0.3."""
    w, d = .7, .58
    body = [box((w - .06, .1, d - .12), (0, 0, -.03), CHAR), box((w, .56, d), (0, .1, -.01), WHITE, .008)] + fronts(w - .02, 1, .118, d / 2 - .015, high=.36) + [box((w + .02, .03, d + .04), (0, .66, 0), STONE, .006)]
    y = .69
    body += [box((w, .74, .02), (0, y, -d / 2 + .01), SAGE, .004), box((w, .12, d), (0, y, 0), SAGE, .008), box((w, .16, d), (0, y + .58, 0), SAGE, .008)] + [box((.06, .5, d), (s * (w / 2 - .03), y + .1, 0), SAGE, .006) for s in (-1, 1)]
    body += [box((w - .12, .46, .01), (0, y + .12, -d / 2 + .03), STEEL)] + [box((.004, .46, d - .06), (s * (w / 2 - .062), y + .12, .0), STEEL) for s in (-1, 1)] + [box((w - .12, .004, d - .06), (0, q, 0), STEEL) for q in (y + .121, y + .576)]
    for q in (y + .22, y + .4): # Wire shelves with dishes
        body += [tube([(-.29 + i * .0725, q, -.25), (-.29 + i * .0725, q, .25)], .003, ALU, sides=5) for i in range(9)] + [tube([(-.29, q - .004, z), (.29, q - .004, z)], .004, ALU, sides=5) for z in (-.24, .24)]
        body += [lathe([(0, 0), (.05, 0), (.054, .02), (.05, .02), (.047, .012), (0, .014)], ("#8d8a84 r1", "#6f6c67 r1", "#a7a49c r1")[i], (-.18 + i * .17, q + .003, .06 - .1 * (i % 2)), sides=16) for i in range(3)]
    f = d / 2
    body += [box((w - .06, .11, .006), (0, y + .605, f), PANEL, .002), gauge("celsius", .042, (-.22, y + .66, f + .006)), knob(.024, (-.09, y + .665, f + .003), point=-40, ring=True), knob(.024, (.02, y + .665, f + .003), point=20, ring=True), jewel((.11, y + .665, f + .003), "#d2571e"), toggle((.17, y + .665, f + .003)), screws(w - .06, .11, (0, y + .66, f + .003), .012, .0035), label("tape_f", .02, (.24, y + .665, f + .0045))]
    body += [lathe([(.03, 0), (.03, .08), (.05, .085), (.05, .1), (0, .105)], ALU, (.15, y + .74, -.12), sides=20), carton(.3, .16, .24, (-.14, y + .741, -.02), 6, "tape_c")]
    door = [box((.62, .5, .035), (.31, -.25, .02), SAGE, .01, steps=2), box((.56, .44, .01), (.31, -.22, -.002), STEEL, .003), pull(.2, (.56, 0, .038), (0, 0, 90), .045, .008), label("tape_h", .025, (.2, .15, .0385))] + [hinge((-.002, q, .024), (0, 0, 0), .07) for q in (-.17, .17)]
    return {"Body": body, "Door": put(flat(door), (-.31, y + .35, .29))}, ((1.0, 1.7, 2.0), (0, .75, 0))


def gantry():
    """The service frame over the two rows of islands: lamps, gas and power, from x -3.9 to 3.9, 2.4 m between its trusses."""
    made = []
    for z in (-1.2, 1.2):
        for y in (2.36, 2.56):
            made.append(box((7.8, .04, .04), (0, y, z), WHITE, .005))
        n = 20
        for i in range(n):
            x0, x1 = -3.9 + 7.8 * i / n, -3.9 + 7.8 * (i + 1) / n
            made.append(tube([(x0 + .02, 2.39 if i % 2 else 2.57, z), (x1 - .02, 2.57 if i % 2 else 2.39, z)], .009, WHITE, sides=6))
        for x in (-3.6, 0, 3.6):
            made += [tube([(x, 2.6, z), (x, 2.89, z)], .009, STEEL, sides=6), box((.14, .012, .14), (x, 2.888, z), STEEL, .003)] + [bolt((x + a * .045, 2.888, z + b * .045), (180, 0, 0), .007) for a in (-1, 1) for b in (-1, 1)]
        # Three lines along each truss, with clips
        for k, (color, r) in enumerate(((ORANGE, .011), (COPPER, .009), (SAGE, .011))):
            q = z + (.045 if z < 0 else -.045) * 1
            made.append(tube([(-3.9, 2.42 + k * .05, q), (3.9, 2.42 + k * .05, q)], r, color, sides=8))
        made += [box((.03, .17, .012), (x, 2.395, z + (.028 if z < 0 else -.028)), IRON, .002) for x in (-3.2, -1.6, 1.6, 3.2)]
        # Lamps in enamel hoods
        for x in (-2.05, .2, 2.35):
            made += [cut_out([(-.1, 0), (.1, 0), (.05, .07), (-.05, .07)], 1.15, SAGE, (x, 2.24, z), (0, 90, 0), r=.004), box((1.06, .01, .07), (x, 2.246, z), LIT), tube([(x - .4, 2.31, z), (x - .4, 2.37, z)], .006, STEEL, sides=6), tube([(x + .4, 2.31, z), (x + .4, 2.37, z)], .006, STEEL, sides=6)]
    for x in (-3.88, 0, 3.88):
        made += [box((.04, .04, 2.4), (x, 2.36, 0), WHITE, .005), box((.04, .04, 2.4), (x, 2.56, 0), WHITE, .005)]
        made += [tube([(x, 2.39 if i % 2 else 2.57, -1.2 + .6 * i), (x, 2.57 if i % 2 else 2.39, -.6 + .6 * i)], .009, WHITE, sides=6) for i in range(4)]
    # Drops: what the islands below are fed by
    for x, z, y in ((-2.9, -1.2, 1.98), (-1.1, -1.2, 1.98), (1.55, -1.2, 1.3), (1.7, 1.2, .35), (2.95, 1.2, 1.3)):
        for k, color in enumerate((ORANGE, COPPER)):
            made.append(tube([(x + k * .05, 2.4, z), (x + k * .05, y, z)], .009, color, sides=8))
        made += [box((.12, .06, .05), (x + .025, 2.1, z), PANEL, .005), valve((x, 2.05, z + .02), (0, 0, 90), ORANGE, BRASS), valve((x + .05, 2.05, z + .02), (0, 0, 90), SAGE, BRASS)]
    # Power on coiled leads
    for x, z in ((-3.1, 1.2), (.95, -1.2)):
        coil = [(x + math.cos(i * .9) * .028, 2.36 - i * .0052, z + math.sin(i * .9) * .028) for i in range(90)]
        made += [tube(coil, .005, BLACK, sides=5), box((.07, .11, .045), (x, 1.79, z), ORANGE, .008)]
    return {"Gantry": made}, ((3.6, 1.3, 4.2), (0, 2.3, 0))


def board():
    """A frame for the chalkboard, with its ledge, clips and a chart chest's worth of rolled maps beside it."""
    made = [box((2.08, .035, .035), (0, 0, .004), ALU, .006), box((2.08, .035, .035), (0, 1.165, .004), ALU, .006)] + [box((.034, 1.13, .034), (s * 1.022, .035, .004), ALU, .004) for s in (-1, 1)]
    made += [cut_out([(0, 0), (.09, 0), (.09, .022), (.082, .022), (.078, .008), (0, .012)], 2.0, ALU, (0, -.02, .01), (0, -90, 0), r=.001)]
    made += [box((.15, .025, .05), (.7, -.004, .055), "#3a3d3c r0.85", .006), box((.15, .018, .048), (.7, .02, .055), "#b08a5c r0.5", .005)] + [lathe([(0, 0), (.0055, .001), (.006, .08), (0, .081)], c, (x, .003, .06), (0, 7 * i, 90), sides=8) for i, (x, c) in enumerate(((.34, "#efeee6 r0.85"), (.47, "#e9b3a6 r0.85"), (.25, "#efeee6 r0.85")))]
    made += [screw((s * 1.022, y, .022), r=.006) for s in (-1, 1) for y in (.06, .6, 1.14)]
    # Below it, a chest for charts
    chest = [box((1.9, .08, .4), (0, 0, 0), CHAR), box((1.96, .8, .44), (0, .08, 0), WHITE, .007), box((2.0, .03, .47), (0, .88, .0), STONE, .006)]
    for k in range(6):
        y = .1 + k * .128
        chest += [box((1.92, .12, .016), (0, y, .222), SAGE, .004)] + [pull(.12, (s * .55, y + .05, .23), out=.024) for s in (-1, 1)] + [box((.1, .03, .003), (0, y + .045, .23), ALU, .001), box((.088, .02, .001), (0, y + .05, .233), CREAM)]
    chest += [put([lathe([(.0, 0), (.022, 0), (.022, .62), (.014, .62), (.014, .6), (0, .6)], CREAM, turn=(0, 0, 90), sides=12)], (-.2 + i * .02, .932 + (i // 3) * .036, -.12 + (i % 3) * .046), (0, 4 * i - 6, 0)) for i in range(4)]
    chest += [label("page_a", .28, (.42, .9115, .02), (-90, 0, 12)), label("form", .28, (.68, .9118, -.0), (-90, 0, -7))]
    return {"Board": made, "Chest": chest}, ((1.0, 1.4, 2.8), (0, .5, 0))


def sample_bags():
    """A hanging rail for bags, a bag of coated cloth with a ring, and tongs."""
    rail = [box((.7, .06, .014), (0, 1.57, .012), ALU, .005), screws(.7, .06, (0, 1.6, .019), .02, .005)] + [tube([(x, 1.6, .02), (x, 1.585, .075), (x, 1.605, .09)], .007, ORANGE, sides=8) for x in (-.2, .2)]
    bag = [lathe([(0, 0), (.09, .0), (.115, .015), (.126, .06), (.128, .16), (.12, .24), (.118, .25), (.113, .25), (.112, .24)], "moon_canvas #d8d8cb", sides=26)]
    bend(bag[0], lambda p: Vector((p.x * (1 + .035 * math.sin(p.y * 40 + p.x * 20)), p.y - .012 * max(0, 1 - p.y * 8) * abs(math.sin(p.x * 30)), p.z * .62 + .006 * math.sin(p.x * 45 + p.y * 25))))
    rim = [(math.cos(math.tau * i / 26) * .119, .238, math.sin(math.tau * i / 26) * .119 * .62) for i in range(27)]
    bag += [tube(rim, .006, ORANGE, sides=8, caps=False), tube([(-.119, .24, 0), (-.11, .31, 0), (0, .35, 0), (.11, .31, 0), (.119, .24, 0)], .0045, ALU, smooth=5, sides=6), label("tape_e", .03, (0, .1, .0815))]
    tongs = []
    for s in (-1, 1):
        tongs += [tube([(.0, .44, 0), (s * .012, .4, 0), (s * .014, .2, -.04), (s * .03, -.02, -.1), (s * .022, -.07, -.12), (s * .005, -.1, -.13)], .0048, ALU, smooth=4, sides=8), box((.012, .03, .018), (s * .009, -.108, -.13), RUBBER, .003, turn=(15, 0, 0))]
        tongs += [lathe([(.0095, 0), (.0105, .01), (.0105, .1), (.008, .11)], ORANGE, (s * .013, .3, -.012), (-9, 0, 0), sides=10)]
    tongs += [lathe([(.012, -.008), (.012, .008), (0, .008)], STEEL, (0, .435, 0), FRONT, sides=12)]
    return {"Rail": rail, "Bag": bag, "Tongs": put(flat(tongs), (.17, 0, 0))}, ((.5, 1.3, 1.4), (0, .9, 0))


MODELS = {f.__name__: f for f in (bench_sink, bench_middle, bench_east, shelves, rack_books, rack_tins, hood, cylinders, dry, stool, table, case, drawers, locker, oven, gantry, board, sample_bags)}
if __name__ == "__main__":
    main(MODELS, MODELS)
