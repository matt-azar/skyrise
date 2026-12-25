#!/usr/bin/env python3
"""What hangs on the school's walls and ceilings: windows, chalkboards, drinking fountains, clocks, bells with their
loudspeakers, exit signs, dark light fixtures, radiators, map rollers and the film screen.

  blender-python tools/school/models/walls.py [picture.png]

Everything stands where it does in its prop, with the wall at z = 0.
"""
from parts import *

T90 = (90, 0, 0)


def window(w, h, bars, rows):
    made = [frame_round(w + .12, h + .12, h / 2, 0, [(0, 0), (0, .06), (.003, .064), (.018, .066), (.022, .074), (.03, .078), (.052, .078), (.058, .073), (.06, .055), (.066, .05), (.082, .048), (.086, .042), (.087, .012)], CREAM)]
    inner_w, inner_h = w - .054, h - .054
    bar = [(-.017, .012), (-.017, .036), (-.013, .042), (-.007, .05), (.007, .05), (.013, .042), (.017, .036), (.017, .012)]
    for i in range(1, bars):
        x = -w / 2 + w * i / bars
        made.append(skin([[(x + a, y, z) for a, z in bar] for y in (h / 2 - inner_h / 2, h / 2 + inner_h / 2)], CREAM, (0, 0, 1)))
    for i in range(1, rows):
        y = h * i / rows + .02
        made.append(skin([[(x, y + a, z - .0012) for a, z in bar] for x in (-inner_w / 2, inner_w / 2)], CREAM, (0, 0, 1)))
    # The stool, with a round nose, and the apron under it.
    nose = [(0, -.105), (.18, -.105), (.191, -.1), (.196, -.09), (.196, -.075), (.191, -.066), (.18, -.061), (0, -.058)]
    made.append(skin([[(x, y, z) for z, y in nose] for x in (-w / 2 - .12, w / 2 + .12)], CREAM, (0, 0, 1)))
    for s in (-1, 1):
        end = skin([[(s * (w / 2 + .12), y, z) for z, y in nose[:4]], [(s * (w / 2 + .12), y, z) for z, y in nose[:3:-1]]], CREAM, (s, 0, 0))
        made.append(end)
    made.append(box((w + .14, .06, .02), (0, -.165, .01), CREAM, r=.004, steps=1))
    # A lift and a catch on the lower sash.
    for x in ((-w / 4, w / 4) if w > 1.8 else (0,)):
        made += [box((.09, .012, .02), (x, .036, .056), BRASS, r=.004, steps=1), box((.09, .026, .004), (x, .03, .048), BRASS, r=.0015, steps=1)]
    return shade(made, .07, .45, 16)


def chalkboard(w=3.6):
    made = [paint(box((w + .02, 1.22, .02), (0, .94, .01), "#ffffff"), "school_slate")]
    for y, h in ((2.148, .07), (.885, .066)):
        made.append(board_piece((w + .13, h, .036), (0, y, .018)))
    made += [board_piece((.064, 1.2, .034), (s * (w / 2 + .03), .95, .017), "y") for s in (-1, 1)]
    # A strip of cork along the top, with clips for maps.
    made.append(box((w - .1, .034, .003), (0, 2.166, .0355), "#b98a56 r0.9"))
    for x in (-1.1, 0, 1.1):
        made += [box((.03, .05, .004), (x, 2.158, .037), CHROME, r=.0012, steps=1), tube([(x, 2.17, .041), (x, 2.15, .056), (x, 2.162, .064)], .0028, CHROME, sides=6, smooth=2)]
    # The tray, hollowed for the chalk, with a lip.
    tray = [(.03, .89), (.108, .89), (.12, .896), (.126, .908), (.126, .934), (.122, .938), (.116, .936), (.11, .924), (.1, .92), (.036, .92)]
    made.append(wood(skin([[(x, y, z) for z, y in tray] for x in (-w / 2 - .05, w / 2 + .05)], "#ffffff", (0, .4, 1)), OAK, "x"))
    for s in (-1, 1):
        x = s * (w / 2 + .052)
        made.append(board_piece((.012, .056, .1), (x, .886, .077), "z"))
    dust = [flat(w * .9, .04, 0, 0, 0, "#8f8a78 r0.9", (0, 0, 1))]
    move(dust, (0, .9206, .07), (-90, 0, 0))
    made += dust
    for i, color in enumerate(("#f1efe4 r0.9", "#f1efe4 r0.9", "#efd76a r0.9", "#e79a9a r0.9")):
        x, long = w / 2 - .42 + i * .088 + (i % 2) * .008, (.078, .041, .07, .056)[i]
        made.append(lathe([(0, 0), (.0042, 0), (.0055, .0015), (.0055, long - .002), (.0035, long), (0, long)], color, (x, .9262, .068 + .012 * (i % 3)), (0, 12 * (-1) ** i, 90), sides=10))
    return shade(made, .06, .5, 16, plain=[made[0], *dust])


def board_piece(size, at, along="x"):
    return wood(box(size, at, "#ffffff", r=.005, steps=1), OAK, along)


def fountain():
    """Its rim is at y = 0. The prop puts it at the height it needs."""
    z = .19
    steel = "#cfd2d1 r0.3 m0.9"
    apron = loft([ring(.2, .13, .05, -.35, 0, .065, 5), ring(.27, .2, .07, -.33, 0, .1, 5), ring(.37, .3, .08, -.24, 0, .15, 5), ring(.425, .355, .085, -.12, 0, z - .012, 5), ring(.437, .366, .085, -.035, 0, z - .006, 5)], ENAMEL, low=True, crease=60)
    basin = loft([ring(.45, .372, .085, -.04, 0, z, 5), ring(.46, .38, .088, -.034, 0, z, 5), ring(.462, .382, .089, -.012, 0, z, 5), ring(.458, .378, .087, -.003, 0, z, 5), ring(.446, .366, .084, 0, 0, z, 5), ring(.418, .338, .08, -.002, 0, z, 5), ring(.4, .32, .078, -.012, 0, z, 5), ring(.36, .285, .09, -.045, 0, z, 5),
                  ring(.27, .22, .09, -.062, 0, z, 5), ring(.09, .09, .044, -.07, 0, z, 5), ring(.075, .075, .037, -.074, 0, z, 5)], steel, high=True, crease=60)
    made = [apron, basin]
    made += [lathe([(.0045, 0), (0, .0004)], DARK, (math.cos(a) * r, -.0737, z + math.sin(a) * r), sides=6) for r, n in ((.012, 5), (.026, 9)) for a in (math.tau * i / n for i in range(n))]
    # The bubbler: a post, a nozzle that leans over the bowl, and its guard.
    made.append(lathe([(.03, -.03), (.03, -.02), (.025, -.014), (.016, -.01), (.0145, .02), (.0175, .026), (.0175, .034), (.013, .042), (0, .044)], steel, (-.165, 0, .2), sides=18))
    made.append(tube([(-.165, .03, .2), (-.14, .036, .2), (-.112, .034, .2), (-.092, .04, .2)], .0075, steel, sides=8, smooth=2))
    guard = skin([[(-.17 + .085 * u, .056 + .016 * math.sin(math.pi * u) - .01 * abs(v) ** 2 * 2, .2 + v * (.024 - .006 * u)) for v in (-1, -.6, 0, .6, 1)] for u in (0, .25, .5, .75, 1)], steel, (0, 1, 0))
    made.append(modify(guard, "SOLIDIFY", thickness=.002))
    # The plate that keeps the wall dry.
    made.append(box((.52, .98, .005), (0, -.46, .0025), "#d3d7d3 r0.3", r=.0018, steps=1))
    made += [screw((sx * .24, y, .005), CHROME, .0045) for sx in (-1, 1) for y in (-.44, .03, .5)]
    # The trap under it.
    made += [tube([(0, -.33, .1), (0, -.47, .1), (0, -.51, .085), (0, -.5, .06), (0, -.46, .05), (0, -.44, .03), (0, -.44, .004)], .016, CHROME, sides=10, smooth=3)]
    made += [lathe([(.0205, 0), (.0205, .022)], CHROME, (0, y, .1), sides=10) for y in (-.38, -.45)]
    made.append(lathe([(.034, 0), (.034, .003), (.02, .012)], CHROME, (0, -.44, .005), T90, sides=16))
    button = [lathe([(.026, 0), (.026, .004), (.0225, .0065), (.021, .0045), (.0205, .0045)], CHROME, (0, 0, 0), T90, sides=20), lathe([(.0195, .001), (.0195, .011), (.0165, .014), (0, .0152)], CHROME, (0, 0, 0), T90, sides=20)]
    return shade(made, .07, .5, 16), button


def clock():
    rim = [lathe([(0, .041), (.16, .041), (.1605, .05), (.164, .0555), (.169, .0555), (.1735, .05), (.175, .042), (.175, .012), (.171, .003), (.168, 0)], BLACK, (0, 0, 0), T90, sides=40)]
    hands = {}
    for name, long, wide in (("HourHand", .08, .0085), ("MinuteHand", .122, .006)):
        outline = [(-wide * .75, -.02), (wide * .75, -.02), (wide * .6, 0), (wide, long * .55), (wide * .55, long - .004), (0, long), (-wide * .55, long - .004), (-wide, long * .55), (-wide * .6, 0)]
        hands[name] = [cut_out(outline, .0018, BLACK), lathe([(.009, 0), (.009, .001), (.007, .0025), (0, .003)], BLACK, (0, 0, .0006), T90, sides=12)]
    return {"Clock": rim, **hands}


def bell():
    made = [lathe([(.012, .058), (.014, .0585), (.035, .056), (.06, .048), (.076, .035), (.0835, .019), (.0855, .008), (.0835, .0065), (.081, .012), (.07, .028)], CHROME, (0, .135, 0), T90, sides=32)]
    made.append(lathe([(.012, .0575), (.0105, .064), (.006, .0655), (0, .066)], BRASS, (0, .135, 0), T90, sides=6, crease=20))
    made.append(lathe([(.022, 0), (.02, .035), (.02, .05)], STEEL, (0, .135, 0), T90, sides=12))
    made += [box((.1, .1, .042), (0, -.005, .021), STEEL, r=.007), box((.128, .124, .004), (0, -.016, .002), STEEL, r=.0015, steps=1)]
    made += [screw((s * .038, y, .042), CHROME, .0035) for s in (-1, 1) for y in (.008, .082)]
    # The loudspeaker: a wooden box, and slats before its cloth.
    w, h, low = .3, .24, -.27
    for s in (-1, 1):
        made.append(board((.014, h, .092), (s * (w / 2 - .007), low, .046), MAPLE, r=.003, along="y"))
        made.append(board((w - .026, .014, .092), (0, low if s < 0 else low + h - .014, .046), MAPLE, r=.003))
    made.append(box((w - .028, h - .028, .004), (0, low + .014, .06), "#2b2620 r0.9"))
    for i in range(8):
        y = low + .026 + i * .0268
        made.append(wood(skin([[(x, y + a, z) for a, z in ((0, .068), (.002, .079), (.007, .083), (.014, .081), (.017, .07))] for x in (-w / 2 + .014, w / 2 - .014)], "#ffffff", (0, 0, 1)), MAPLE, "x"))
    striker = [lathe([(0, -.009), (.006, -.007), (.009, 0), (.006, .007), (0, .009)], CHROME, (0, 0, 0), T90, sides=12), tube([(0, 0, 0), (-.004, -.05, -.004), (-.045, -.09, -.02)], .0024, CHROME, sides=6, smooth=2)]
    return {"Bell": shade(made, .05, .5, 16), "Striker": striker}


def exit_sign():
    made = [box((.312, .172, .046), (0, -.286, 0), BLACK)]
    for turn in (0, 180):
        made += move([frame_round(.345, .205, 0, 0, [(0, -.0255), (0, .001), (.002, .0045), (.006, .0055), (.013, .0055), (.0155, .003), (.017, -.002)], BLACK)], (0, -.2, .0255 if turn == 0 else -.0255), (0, turn, 0))
    made += [lathe([(.011, -.105), (.011, -.012), (.014, -.01), (.05, -.008), (.056, -.004), (.056, 0)], BLACK, sides=20)]
    return shade(made, .03, .4, 16)


def fixture():
    """A light that is off. It hangs just under the ceiling, 1.2 m by 0.3 m."""
    face = [frame_round(1.2, .3, 0, 0, [(0, 0), (0, .026), (.002, .03), (.016, .03), (.019, .027), (.021, .02)], "#d4d5cc r0.5"), flat(1.16, .262, 0, 0, .021, "#a3a69c r0.3")]
    # Ribs of the plastic.
    face += [skin([[(x, y + a, .0212 + z) for a, z in ((-.004, 0), (0, .0016), (.004, 0))] for x in (-.578, .578)], "#a9aca2 r0.3", (0, 0, 1)) for y in (-.12 + .02 * i for i in range(13))]
    face += [box((.02, .012, .006), (s * .5, -.145, .029), STEEL, r=.002, steps=1) for s in (-1, 1)]
    return shade(move(face, (0, 0, 0), (90, 0, 0)), .03, .3, 12)


def radiator():
    """A cabinet under a window: warm air leaves through the top."""
    paint_ = "#cfd1c4 r0.5"
    w = 2.2
    case = [(.255, .1), (.255, .6), (.252, .628), (.243, .646), (.228, .658), (.21, .66), (0, .66)]
    made = [skin([[(x, y, z) for z, y in case] for x in (-w / 2, w / 2)], paint_, (0, .3, 1))]
    for s in (-1, 1):
        made.append(cut_out([(0, .1), (.255, .1), (.255, .6), (.252, .628), (.243, .646), (.228, .658), (.21, .66), (0, .66)], .003, paint_, (s * w / 2, 0, 0), (0, -90, 0)))
    made += [box((w - .02, .1, .03), (0, 0, .2), "#8f9188 r0.5", r=.003, steps=1), box((w - .04, .09, .01), (0, .02, .02), GAP), box((w, .012, .006), (0, .1, .256), paint_, r=.002, steps=1)]
    # Slots in the top, in three groups, and louvers low on the front.
    for g in range(3):
        cx = (g - 1) * .68
        for i in range(6):
            z = .06 + i * .026
            slot = flat(.6, .012, 0, 0, 0, GAP)
            made += move([slot], (cx, .6604, z), (-90, 0, 0))
            made += [skin([[(x, .6602 + y, z + .006 + a) for a, y in ((0, 0), (.0015, .0022), (.0045, .0022), (.006, 0))] for x in (cx - .302, cx + .302)], paint_, (0, 1, 0))]
        for i in range(4):
            y = .16 + i * .03
            made += [flat(.6, .007, cx, y, .2556, GAP), skin([[(x, y + a, z) for a, z in ((.0135, .2553), (.009, .262), (.0035, .2645), (.003, .2555))] for x in (cx - .302, cx + .302)], paint_, (0, .4, 1))]
    # Seams of the panels, their screws and the valve's little door.
    for x in (-.35, .35):
        made += [flat(.0025, .5, x, .355, .2562, GAP)] + [screw((x + s * .025, y, .2552), CHROME, .0045) for s in (-1, 1) for y in (.13, .57)]
    made += [frame_round(.13, .11, .5, .2553, [(0, 0), (.0012, .0022), (.007, .0022), (.0085, 0)], paint_, .97), lathe([(.012, 0), (.012, .006), (.009, .009), (0, .009)], CHROME, (.99, .5, .2555), T90, sides=14)]
    return shade(made, .05, .45, 12, plain=made[:3])


def roller():
    """Maps on a spring roller: the case, and the bar at a map's foot."""
    w = 1.9
    case = [(-.02, .058), (-.036, .05), (-.044, .036), (-.045, .012), (-.045, .004), (.045, .004), (.045, .07), (.041, .083), (.031, .09), (-.005, .09), (-.014, .087), (-.018, .08)]
    made = [skin([[(x, y, z) for y, z in case] for x in (-w / 2, w / 2)], STEEL, (0, 0, 1))]
    made += [cut_out([(z, y) for y, z in case], .004, BLACK, (s * w / 2, 0, 0), (0, -90, 0)) for s in (-1, 1)]
    made += [box((.03, .13, .006), (s * .7, -.05, .002), STEEL, r=.001, steps=1) for s in (-1, 1)] + [screw((s * .7, .068, .005), CHROME, .004) for s in (-1, 1)]
    bar = [wood(lathe([(0, 0), (.01, 0), (.0125, .004), (.0125, 1.852), (.01, 1.856), (0, 1.856)], "#ffffff", (.928, 0, 0), (0, 0, 90), sides=12), MAPLE, "x")]
    bar += [tube([(-.014, -.012, 0), (-.016, -.034, 0), (0, -.052, 0), (.016, -.034, 0), (.014, -.012, 0)], .0026, BRASS, sides=6, smooth=3), box((.044, .01, .018), (0, -.017, 0), BRASS, r=.003, steps=1)]
    return {"Roller": shade(made, .04, .5, 16), "MapBar": bar}


def screen():
    made = [box((2.1, 1.9, .004), (0, 0, .024), "#efeee6 r0.9")]
    # A black edge, so the picture looks brighter.
    for s in (-1, 1):
        made.append(flat(.035, 1.9, s * 1.0325, .95, .0265, "#1d1e1d r0.9"))
    made += [flat(2.03, .035, 0, y, .0265, "#1d1e1d r0.9") for y in (.0175, 1.86)]
    case = [(math.cos(a) * .04, math.sin(a) * .04) for a in (math.radians(22.5 + 45 * i) for i in range(8))]
    made += [cut_out(case, 2.2, "#c9c7ba r0.5", (0, 1.915, .042), (0, 90, 0), r=.004), *[cut_out([(x * 1.06, y * 1.06) for x, y in case], .012, BLACK, (s * 1.1, 1.915, .042), (0, 90, 0), r=.002) for s in (-1, 1)]]
    made += [lathe([(0, 0), (.011, 0), (.011, 2.12), (0, 2.12)], BLACK, (1.06, -.004, .026), (0, 0, 90), sides=10), tube([(-.02, -.012, .026), (-.022, -.045, .026), (.022, -.045, .026), (.02, -.012, .026)], .003, CHROME, sides=6, smooth=2)]
    return shade(made, .06, .4, 12, plain=made[:1])


if __name__ == "__main__":
    singles("walls", {"window_tall": lambda: window(2.0, 1.7, 3, 2), "window_end": lambda: window(2.4, 1.9, 4, 3), "board": chalkboard, "fountain": lambda: fountain()[0], "radiator": radiator, "screen": screen, "fixture": fixture, "roller": lambda: roller()["Roller"]})
    start()
    _, button = fountain()
    export("art/models/school_walls/small.glb", {"Button": button, **clock(), **bell(), "Exit": exit_sign(), "MapBar": roller()["MapBar"]})
    if len(sys.argv) > 1:
        out = sys.argv[1]
        start()
        basin, button = fountain()
        move(button, (0, -.065, .366))
        move([t for n in clock().values() for t in n], (.7, .1, 0))
        move([t for n in bell().values() for t in n], (.7, -.35, 0))
        move(exit_sign(), (1.15, .2, .1))
        see(out, (.55, .55, 1.5), (.45, -.08, .1), (700, 480), 38)
        start()
        chalkboard()
        move(radiator(), (0, -.05, .8))
        move(window(2.0, 1.7, 3, 2), (3.4, .9, 0))
        see(out.replace(".png", "_b.png"), (2.6, 1.6, 3.0), (1.7, 1.15, 0), (700, 480), 32)
