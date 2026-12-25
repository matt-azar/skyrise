#!/usr/bin/env python3
"""What hangs on the walls or stands against them: clock, telephones, radiator, television, boards and boxes.

  blender-python tools/waiting/models/wall.py [folder for pictures]
"""
from parts import *


def clock():
    """A dished face under a rim of dark plastic, with a mark for each minute."""
    rim = [lathe([(.15, .0), (.176, .0), (.18, .005), (.18, .036), (.1775, .046), (.171, .053), (.164, .055), (.159, .052), (.157, .044), (.1565, .037)], "#3b3026 r0.3", turn=(90, 0, 0), sides=48, crease=40)]
    dial = [lathe([(.158, .0385), (.15, .0415), (.135, .043), (0, .0435)], "#ece6d2 r0.5", turn=(90, 0, 0), sides=48)]
    for i in range(60):
        a = math.tau * i / 60
        long, wide = (.02, .0055) if i % 15 == 0 else (.014, .0038) if i % 5 == 0 else (.006, .0012)
        far = .148
        dial.append(place(box((wide, long, .0012), (0, far - long, .0425), "#2a2520 r0.5"), (0, 0, 0), (0, 0, -math.degrees(a)))[0])
    def hand(points, finish):
        return [cut_out(points, .0014, finish), lathe([(.0095, -.0007), (.0095, .0012), (0, .0014)], finish, turn=(90, 0, 0), sides=14)]
    hour = hand([(-.0042, -.018), (.0042, -.018), (.0058, .055), (0, .082), (-.0058, .055)], "#2a2520 r0.5")
    minute = hand([(-.0034, -.022), (.0034, -.022), (.0042, .1), (0, .131), (-.0042, .1)], "#2a2520 r0.5")
    second = hand([(-.0032, -.036), (.0032, -.036), (.0026, -.012), (.0009, 0), (.0006, .138), (-.0006, .138), (-.0009, 0), (-.0026, -.012)], "#b8452e r0.5")
    return rim, dial, hour, minute, second


def booth():
    """The board behind a wall telephone, with two short screens and a shelf."""
    made = [print_board((.5, .75, .02), (0, 0, .01))]
    for s in (-1, 1):
        corner = [(.28 - .06 + .06 * math.cos(a), .69 + .06 * math.sin(a)) for a in (math.pi / 2 * k / 5 for k in range(6))]
        low = [(.28 - .06 + .06 * math.cos(a), .06 + .06 * math.sin(a)) for a in (math.pi / 2 * k / 5 - math.pi / 2 for k in range(6))]
        outline = [(0, 0), *low, *corner, (0, .75)]
        made.append(cut_out([(-z, y) for z, y in outline][::-1], .028, WOOD, (s * .262, 0, 0), (0, 90, 0), r=.004))
        made.append(tube([(s * .262, y, z) for z, y in outline], .0065, "#3b3026 r0.3", sides=6))
    made.append(loft([[(x, .06, .02), (x, .06, .235), (x, .064, .245), (x, .076, .2475), (x, .088, .245), (x, .09, .235), (x, .09, .02)] for x in (-.247, .247)], CREAM, crease=30))
    made.append(tube([(-.2, .06, .03), (-.2, .058, .12), (-.2, .058, .2)], .006, STEEL, sides=6))
    made.append(tube([(.2, .06, .03), (.2, .058, .12), (.2, .058, .2)], .006, STEEL, sides=6))
    return made


def telephone():
    """A push-button wall set, with its cradle at the left and a window for the number."""
    shell_ = "#c2b48f r0.3"
    x, y = 0, .45
    made = [loft([face(.225, .295, .02, .02, x, y), face(.23, .3, .022, .026, x, y), face(.23, .3, .022, .066, x, y), face(.224, .294, .02, .08, x, y), face(.212, .282, .016, .0885, x, y), face(.206, .276, .014, .0905, x, y)], shell_, crease=30)]
    made.append(frame(.13, .148, [(0, 0), (.0012, .0014), (.004, .0014), (.0055, .0002)], "#a99c78 r0.3", (0, .427, .0903), filled=True))
    keys = []
    for i in range(12):
        kx, ky = (i % 3 - 1) * .036, .475 - (i // 3) * .033
        keys.append(loft([face(.0285, .0245, .004, .0895, kx, ky, 2), face(.028, .024, .004, .097, kx, ky, 2), face(.026, .022, .0045, .1, kx, ky, 2), face(.022, .018, .004, .1007, kx, ky, 2)], IVORY))
    made += keys
    made.append(frame(.06, .02, [(0, 0), (.002, .0025), (.004, .0025), (.005, .0008)], CHROME, (0, .535, .0905), filled=True))
    # The hook that the handset hangs on.
    made.append(loft([face(.06, .07, .012, .02, -.155, .5, 3), face(.06, .07, .012, .038, -.155, .5, 3), face(.05, .06, .01, .046, -.155, .5, 3)], shell_))
    made += [loft([face(.012, .026, .004, .04, -.155 + s * .0245, .505, 2), face(.012, .026, .004, .075, -.155 + s * .0245, .508, 2), face(.011, .036, .004, .088, -.155 + s * .0245, .515, 2), face(.008, .032, .003, .091, -.155 + s * .0245, .515, 2)], shell_) for s in (-1, 1)]
    made.append(loft([face(.022, .012, .003, .04, -.155, .515, 2), face(.022, .012, .003, .062, -.155, .513, 2), face(.018, .008, .002, .065, -.155, .513, 2)], CHROME))
    made.append(lathe([(.0065, 0), (.0065, .012), (.005, .016)], BLACK, (-.06, .302, .055), (180, 0, 0), sides=10)) # Where the cord goes in.
    made += [t for s in (-1, 1) for t in screw((s * .085, .325, .0905), CHROME, .004, slot=s * 35)]
    return made


def handset():
    """The part that is lifted: its foot is at 0 and its ear at the top, both facing the wall."""
    dark = "#2a2520 r0.3"
    grip = [((.021, .016), .0, .032), ((.028, .02), .012, .0335), ((.03, .022), .045, .036), ((.027, .02), .1, .039), ((.03, .022), .155, .036), ((.028, .02), .188, .0335), ((.021, .016), .2, .032)]
    made = [loft([[(px, y, z + pz) for px, pz in rounded(w, d, min(w, d) * .42, 0, 0, 3)] for (w, d), y, z in grip], dark, crease=70)]
    for y in (.021, .179):
        cup = lathe([(.012, .036), (.02, .032), (.0255, .024), (.027, .014), (.027, .002), (.0245, -.003), (.021, -.004), (.02, -.0025), (0, -.001)], dark, (0, y, .004), (90, 0, 0), sides=22, crease=40)
        made.append(cup)
        for r, n in ((0, 1), (.0055, 6), (.0115, 12)):
            made += [lathe([(.0014, .0), (0, .0002)], HOLE, (r * math.cos(math.tau * k / n), y + r * math.sin(math.tau * k / n), .0028), (-90, 0, 0), sides=5) for k in range(n)]
    made.append(lathe([(.0055, 0), (.005, .012), (.0035, .016)], dark, (0, .0, .03), (180, 0, 0), sides=10))
    return made


def radiator():
    """Thirteen cast sections on feet, three columns deep, with nipples between them and a pipe to the valve."""
    iron = "#cfc5ad r0.5"
    made = []
    for i in range(13):
        x = -.54 + i * .09
        high, low = .7, .1 if i not in (0, 12) else .1
        loop = [(low + .02, .055), (low + .045, .05), (high - .06, .05), (high - .025, .06), (high - .006, .085), (high, .12), (high - .006, .155), (high - .025, .18), (high - .06, .19), (low + .045, .19), (low + .02, .185), (low + .002, .16), (low, .12), (low + .002, .08)]
        outer = [(z - .12, y) for y, z in loop]
        holes = [[(z + dx, y) for dx, y in ((-.007, .2), (.007, .2), (.0095, .215), (.0095, .59), (.007, .605), (-.007, .605), (-.0095, .59), (-.0095, .215))] for z in (-.024, .024)]
        made.append(cut_out(outer, .046, iron, (x, 0, .12), (0, 90, 0), r=.012, holes=holes))
        if i < 12:
            made += [lathe([(.021, -.026), (.021, .026)], iron, (x + .045, y, .12), (0, 0, 90), sides=8) for y in (.155, .645)]
        if i in (0, 12):
            for z in (.075, .165):
                made.append(loft([ring(.03, .026, .008, 0, x, z, 2), ring(.034, .03, .008, .006, x, z, 2), ring(.022, .02, .007, .03, x, z, 2), ring(.026, .024, .008, .12, x, z, 2)], iron))
    made.append(lathe([(.02, 0), (.02, .008), (.012, .01), (.012, .02), (0, .021)], BRASS, (-.565, .645, .12), (0, 0, 90), sides=6, crease=20))
    # The valve: a pipe up from the floor, a brass body with a nut and a gland.
    made += [tube([(.62, 0, .12), (.62, .15, .12)], .0125, "#8f8877 r0.32 m0.8", sides=10), lathe([(.03, 0), (.03, .003), (.016, .009), (.0135, .009)], CHROME, (.62, 0, .12), sides=16)]
    made += [ball(.026, (.62, .17, .12), BRASS, (1, 1.1, 1), 12, 6), lathe([(.018, 0), (.018, .02)], BRASS, (.62, .125, .12), sides=6, crease=20), lathe([(.018, 0), (.018, .024)], BRASS, (.6, .17, .12), (0, 0, 90), sides=6, crease=20)]
    made += [lathe([(.012, 0), (.012, .01), (.015, .01), (.015, .024), (.006, .026), (.006, .05)], BRASS, (.638, .17, .12), (0, 0, -90), sides=8, crease=25)]
    return made


def valve_wheel():
    """The wheel at the end of its stem, that turns about x."""
    red = "#a63c28 r0.3"
    r = .034
    around = [(0, r * math.cos(a), r * math.sin(a)) for a in (math.tau * k / 20 for k in range(21))]
    made = [tube(around, .0055, red, sides=6, caps=False), lathe([(.0095, -.006), (.0095, .008), (.005, .011), (0, .0115)], BRASS, (0, 0, 0), (0, 0, -90), sides=8)]
    made += [tube([(0, 0, 0), (.003, r * .5 * math.cos(a), r * .5 * math.sin(a)), (0, r * math.cos(a), r * math.sin(a))], .004, red, sides=5) for a in (math.tau * k / 4 for k in range(4))]
    return made


def television():
    """A set of its time in a printed-wood case, on a bracket. The picture goes at (-.08, .28, .512)."""
    made = []
    w, h = .72, .54
    case = [face(.5, .36, .03, .055, 0, .27), face(.52, .38, .03, .06, 0, .27), face(.56, .42, .03, .15, 0, .27), face(w - .02, h - .02, .02, .19, 0, .28), face(w, h, .024, .2, 0, .28), face(w, h, .024, .49, 0, .28), face(w - .008, h - .008, .02, .498, 0, .28)]
    made.append(loft(case[3:], WOOD, True, False, 30))
    made.append(loft(case[:4], "#2a2520 r0.5", True, False, 30))
    for k in range(9):
        made += [box((.16, .008, .004), (s * .12, .14 + k * .022, .053), HOLE) for s in (-1, 1)]
    # A rim, then the dark mask that leans in to the glass.
    made.append(cut_out(rounded(w - .004, h - .004, .022, 0, .28), .016, WOOD, (0, 0, .497), r=.004, holes=[rounded(w - .036, h - .036, .012, 0, .28)]))
    mask, hole = rounded(.545, h - .034, .016, -.075, .28, 5), rounded(.468, .35, .045, -.08, .28, 5)
    made.append(loft([[(x, y, .5) for x, y in mask], [(x, y, .5075) for x, y in rounded(.54, h - .04, .016, -.075, .28, 5)], [(x, y, .5135) for x, y in rounded(.5, .384, .055, -.08, .28, 5)], [(x, y, .5145) for x, y in rounded(.482, .366, .05, -.08, .28, 5)], [(x, y, .5095) for x, y in hole]], "#1c1916 r0.3", False, False, 30))
    # The strip of dials: brushed metal, two knobs with skirts, three small ones and the speaker.
    x = .265
    made.append(frame(.13, h - .044, [(0, 0), (.0015, .0035), (.006, .0035), (.0075, .002)], "#8d8674 r0.32 m0.8", (x, .28, .5015), filled=True))
    for y, r in ((.45, .032), (.355, .032)):
        made.append(lathe([(r * 1.2, 0), (r * 1.2, .002), (r * 1.12, .004), (r, .0045), (r, .006), (r * .82, .022), (r * .74, .025), (r * .3, .0245), (0, .024)], BLACK, (x, y, .5035), (90, 0, 0), sides=24, crease=35))
        made += [place(box((.0012, .005, .001), (0, r * 1.05, .5075), IVORY), (x, y, 0), (0, 0, a * 30))[0] for a in range(12)]
        made.append(box((.003, r * .7, .004), (x, y + r * .1, .5265), IVORY, r=.001, steps=1))
    for k in range(3):
        made.append(lathe([(.0095, 0), (.0095, .008), (.008, .0105), (0, .011)], CHROME, (x - .034 + k * .034, .285, .5035), (90, 0, 0), sides=14))
    made += [box((.098, .0045, .003), (x, .1 + k * .0115, .5025), HOLE) for k in range(13)]
    # The bracket: a wall plate, two arms and a shelf with a lip.
    made += [box((.14, .8, .006), (0, -.03, .003), STEEL, r=.002, steps=1), box((.05, .74, .035), (0, .0, .02), STEEL, r=.004)]
    for s in (-1, 1):
        made.append(box((.03, .025, .43), (s * .2, -.022, .26), STEEL, r=.004))
        made.append(tube([(s * .012, -.02, .03), (s * .2, -.012, .12), (s * .2, -.012, .46)], .011, STEEL, sides=8))
        made += [t for y in (.72, -.0) for t in screw((s * .05, y, .006), CHROME, .008, slot=s * 50 + y * 90)]
        made += [lathe([(.014, 0), (.016, .003), (.016, .009)], RUBBER, (s * .27, .002, z), sides=10) for z in (.24, .45)]
    made += [box((.6, .004, .04), (0, .001, z), STEEL, r=.001, steps=1) for z in (.24, .45)]
    made.append(tube([(0, .7, .02), (0, .68, .1), (0, .5, .13), (0, .4, .06)], .0045, RUBBER, sides=6, smooth=4))
    return made


def pull():
    """The cord with a wooden drop, hung from its top."""
    return [tube([(0, 0, 0), (0, -.415, 0)], .0022, "#d9cfb6 r0.9", sides=5), lathe([(0, -.445), (.007, -.443), (.0115, -.434), (.0125, -.424), (.0095, -.413), (.0045, -.404), (.004, -.4), (0, -.399)], ORANGE, sides=14)]


def suggestions():
    """A box with a hinged lid, a brass slot and a lock, under a pin board."""
    made = [print_board((.308, .285, .152), (0, 0, .08), r=.004), print_board((.326, .02, .168), (0, .284, .083), r=.005)]
    made.append(frame(.24, .05, [(0, 0), (.0025, .0025), (.009, .0025), (.014, .001)], BRASS, (0, .304, .1), (-90, 0, 0), False))
    made.append(box((.213, .001, .024), (0, .3045, .1), HOLE))
    made += [t for s in (-1, 1) for t in screw((s * .1155, .3062, .1), BRASS, .003, (0, 0, 0), s * 25)]
    made += [lathe([(.004, -.028), (.004, .028)], BRASS, (s * .1, .286, .001), (0, 0, 90), sides=8) for s in (-1, 1)]
    made += [loft([face(.034, .044, .006, .155, 0, .272, 3), face(.034, .044, .006, .1585, 0, .272, 3), face(.03, .04, .005, .16, 0, .272, 3)], BRASS), lathe([(.007, 0), (.007, .002), (.0055, .003), (0, .003)], BRASS, (0, .272, .16), (90, 0, 0), sides=14), box((.0016, .007, .001), (0, .2685, .1628), HOLE)]
    made += board(.62, .46, 0, .65)
    return made


def board(w, h, x, y):
    """Cork in a wooden frame, with a pin or two that nobody has used."""
    made = [box((w - .03, h - .03, .008), (x, y - h / 2 + .015, .006), "school_cork")]
    made.append(frame(w, h, [(0, 0), (0, .013), (.003, .0165), (.014, .0165), (.02, .013), (.022, .0098)], WOOD, (x, y, 0)))
    return made


def notice_board():
    made = [box((1.82, .97, .01), (0, .04, .025), "school_cork")]
    made.append(frame(1.9, 1.05, [(0, 0), (0, .027), (.004, .031), (.03, .035), (.042, .035), (.048, .0305), (.05, .0298)], WOOD, (0, .525, 0)))
    return made


def leaflets():
    """A rack with two sloped rows, each behind a clear strip."""
    made = [print_board((.92, 1.0, .02), (0, .72, .012))]
    clear = "#dfe9e4 r0.1 a0.28"
    for y, z in ((.73, .0), (1.19, -.035)):
        made.append(box((.9, .014, .23 + 2 * z), (0, y, .13 + z), "#8a6644 r0.5", r=.003, steps=1))
        made.append(box((.9, .1, .004), (0, y + .012, .243 + 2 * z), clear, r=.001, steps=1))
        made += [box((.012, .02, .012), (x, y + .012, .239 + 2 * z), CHROME, r=.002, steps=1) for x in (-.44, -.147, .147, .44)]
        made += [box((.003, .16, .2 + 2 * z), (x, y + .012, .13 + z), clear, steps=1) for x in (-.15, .15)]
    for s in (-1, 1):
        outline = [(.0, .72), (.24, .72), (.25, .73), (.25, .84), (.235, .87), (.18, 1.14), (.18, 1.3), (.165, 1.33), (.06, 1.7), (.045, 1.72), (0, 1.72)]
        made.append(cut_out([(-z, y) for z, y in outline][::-1], .02, WOOD, (s * .465, 0, 0), (0, 90, 0), r=.003))
    return made


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        rim, dial, hour, minute, second = clock()
        for k, hand in enumerate((hour, minute, second)):
            place(hand, (0, 0, .047 + .002 * k), (0, 0, -50 - 95 * k))
        see(folder + "/clock.png", (.25, .15, .8), (0, 0, 0), (500, 500), 60)
        start()
        booth(), telephone()
        place(handset(), (-.155, .36, .075))
        see(folder + "/phone.png", (.35, .75, 1.0), (0, .4, .05), (600, 600), 50)
        see(folder + "/phone_near.png", (-.3, .55, .4), (-.06, .44, .08), (600, 600), 50)
        start()
        radiator()
        place(valve_wheel(), (.67, .17, .12))
        see(folder + "/radiator.png", (.9, .9, 1.4), (.1, .35, .1), (800, 600), 45)
        start()
        television()
        place(pull(), (.26, .02, .5))
        see(folder + "/tv.png", (.5, .0, 1.7), (0, .2, .3), (700, 600), 50)
        start()
        suggestions()
        place(leaflets(), (1.0, -1.12, 0))
        see(folder + "/boards.png", (.7, .75, 1.6), (.45, .25, 0), (900, 600), 35)
    start()
    rim, dial, hour, minute, second = clock()
    export("clock", {"clock": rim + dial})
    start()
    rim, dial, hour, minute, second = clock()
    for one in rim + dial:
        bpy.data.objects.remove(one)
    export("clock/hands", {"hour": hour, "minute": minute, "second": second}, dark=None)
    start()
    export("phone", {"booth": booth() + telephone()})
    start()
    export("phone/handset", {"handset": handset()})
    start()
    export("radiator", {"radiator": radiator()})
    start()
    export("radiator/wheel", {"wheel": valve_wheel()})
    for name, make in (("television", television), ("suggestions", suggestions), ("board", notice_board), ("leaflets", leaflets)):
        start()
        export(name, {name: make()})
    start()
    export("television/pull", {"pull": pull()})
