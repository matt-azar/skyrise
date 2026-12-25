#!/usr/bin/env python3
"""One of the eight windows: the counter with the clerk's desk behind it, and the parts that move.

  blender-python tools/waiting/models/counter.py [folder for pictures]

The hall is toward +z. Modules stand 4 m apart and meet, so the front, the kick and the top run to both ends.
"""
from parts import *

ALUMINUM = CHROME


def run(profile, finish, half=2.0):
    """A profile of (forward, up) drawn out along x."""
    return loft([[(-half, y, z) for z, y in profile], [(half, y, z) for z, y in profile]], finish, crease=25)


def pedestal(x, z):
    """Three drawers under the clerk's desk, that face the clerk."""
    made = [box((.36, .5, .48), (x, .2, z + .01), SAGE, r=.005, steps=1)]
    for y, h in ((.21, .22), (.435, .125), (.565, .125)):
        made.append(box((.342, h - .008, .016), (x, y, z - .238), SAGE, r=.004))
        made.append(box((.12, .02, .003), (x, y + h * .62 - .004, z - .2475), HOLE))
        made.append(tube([(x - .062, y + h * .62 + .004, z - .246), (x - .056, y + h * .62 + .004, z - .262), (x + .056, y + h * .62 + .004, z - .262), (x + .062, y + h * .62 + .004, z - .246)], .0042, ALUMINUM, sides=6, smooth=2))
    made += [lathe([(.012, 0), (.012, .004), (.009, .0055), (0, .0055)], ALUMINUM, (x + .13, .665, z - .246), (-90, 0, 0), sides=10)]
    return made


def counter():
    made = []
    # The front is five faced boards with a dark gap between them, over a kick of rubber.
    wide = .8
    for i in range(5):
        made.append(print_board((wide - .008, .865, .022), (-1.6 + i * wide, .115, .294), r=.003))
    made += [box((4.0, .9, .012), (0, .1, .277), HOLE), box((4.0, .1, .012), (0, 0, .235), RUBBER)]
    made.append(run([(.241, .092), (.246, .098), (.283, .1), (.3, .1), (.3075, .104), (.3085, .112), (.3035, .1145), (.283, .1145), (.283, .108), (.241, .108)], ALUMINUM)) # A trim that turns under.
    # The top: a round nose with a ribbed metal strip let into it.
    nose = [(.0, .995)] + [(.42 + .021 * math.sin(a), 1.0175 - .0225 * math.cos(a)) for a in (math.pi * k / 8 for k in range(9))] + [(.0, 1.04)]
    made.append(run(nose, CREAM))
    made.append(run([(.4395, 1.007), (.4435, 1.009), (.4445, 1.0115), (.4425, 1.0135), (.4425, 1.0145), (.4449, 1.0165), (.4449, 1.0185), (.4425, 1.0205), (.4425, 1.0215), (.4445, 1.0235), (.4435, 1.026), (.4395, 1.028)], ALUMINUM))
    for side in (-1, 1): # The ends, seen only at the first window and the last.
        made.append(print_board((.02, .9, .27), (side * 1.99, .1, .15), r=.001))
    # A frame around the opening, with the shutter's rails in its sides.
    for side in (-1, 1):
        jamb = [(side * (.765 + a), z) for a, z in ((0, .074), (0, .064), (.004, .06), (.052, .06), (.055, .063), (.055, .127), (.052, .13), (.004, .13), (0, .126), (0, .098), (.012, .098), (.012, .074))]
        made.append(loft([[(x, y, z) for x, z in jamb] for y in (1.038, 2.2)], ALUMINUM, crease=25))
        made += [t for y in (1.12, 1.62, 2.1) for t in screw((side * .7925, y, .13), ALUMINUM, .005, slot=y * 90)]
        made.append(loft([ring(.075, .09, .006, 1.04, side * .7925, .095, 2), ring(.075, .09, .006, 1.044, side * .7925, .095, 2), ring(.06, .075, .006, 1.05, side * .7925, .095, 2)], ALUMINUM))
    made.append(box((1.53, .006, .05), (0, 1.04, .085), STEEL, r=.002, steps=1))
    # The housing that the shutter rolls up into, with a cap at each end.
    roll = [(.01, 2.2), (.092, 2.2), (.104, 2.206), (.11, 2.218), (.11, 2.31), (.104, 2.35), (.088, 2.38), (.062, 2.398), (.03, 2.404), (.01, 2.404)]
    made.append(run(roll, "#8f8877 r0.5", .82))
    for side in (-1, 1):
        made.append(loft([[(side * x, 2.302 + (y - 2.302) * s, .01 + (z - .01) * s) for z, y in roll] for x, s in ((.82, 1.03), (.832, 1.03), (.835, 1.0))], "#837c6c r0.5", crease=25))
    made.append(box((1.6, .004, .02), (0, 2.2005, .085), HOLE))
    # Screens for a little privacy, cut round at the front, in brackets.
    for side in (-1, 1):
        corner = [(.41 - .09 + .09 * math.cos(a), 1.55 + .11 * math.sin(a)) for a in (math.pi / 2 * k / 6 for k in range(7))]
        outline = [(.07, 1.052), (.41, 1.052)] + corner + [(.07, 1.66)]
        made.append(cut_out([(-z, y) for z, y in outline][::-1], .03, WOOD, (side * .98, 0, 0), (0, 90, 0), r=.004))
        edge = [(z, y) for z, y in ((.41, 1.052), *corner, (.07, 1.66))]
        made.append(tube([(side * .98, y, z) for z, y in edge], .0075, "#3b3026 r0.3", sides=6))
        for z in (.13, .34):
            made.append(box((.05, .026, .045), (side * .98, 1.04, z), ALUMINUM, r=.003))
            made += screw((side * 1.005, 1.053, z), ALUMINUM, .0035, (0, 0, -90 * side))
    # The slot that papers pass through, sunk in a plate with a lip.
    made.append(frame(.46, .32, [(0, 0), (.003, .003), (.02, .0035), (.024, .0015), (.034, .0008)], ALUMINUM, (0, 1.04, .22), (-90, 0, 0), True))
    made += [t for x in (-.217, .217) for z in (.075, .365) for t in screw((x, 1.0432, z), ALUMINUM, .0035, (0, 0, 0), x * 200)]
    # The clerk's side: a desk with a soft edge, on steel ends, with drawers.
    desk = [(-.11, .72)] + [(-.712 - .0165 * math.sin(a), .7375 - .0175 * math.cos(a)) for a in (math.pi * k / 6 for k in range(7))] + [(-.11, .755)]
    made.append(loft([[(x, y, z) for z, y in desk[::-1]] for x in (-.85, .85)], PUTTY, crease=25))
    for side in (-1, 1):
        made.append(loft([[(side * .83 + w * k, y, z) for k, z in ((-.5, -.14), (.5, -.14), (.5, -.66 + d), (-.5, -.66 + d))] for y, w, d in ((.03, .036, 0), (.69, .036, 0), (.72, .036, 0))], STEEL, crease=25))
        made.append(box((.05, .03, .56), (side * .83, 0, -.4), RUBBER, r=.004, steps=1))
    made += [box((1.62, .32, .012), (0, .38, -.15), STEEL, r=.002, steps=1), box((1.62, .05, .02), (0, .665, -.68), STEEL, r=.003, steps=1)]
    made += pedestal(.62, -.41)
    # Under the counter, on that side: the back of the wall's sill.
    return made


def talk():
    """The box to speak through: a foot, a leaning face with holes round a ring, and a button."""
    grey = "#7c7f6c r0.5"
    body = loft([face(.128, .2, .022, -.03, 0, .115), face(.134, .206, .024, -.024, 0, .115), face(.134, .206, .024, .022, 0, .115), face(.126, .198, .022, .031, 0, .115), face(.118, .19, .02, .033, 0, .115)], grey)
    foot = loft([ring(.15, .1, .02, 0), ring(.15, .1, .02, .006), ring(.13, .08, .018, .013), ring(.1, .05, .015, .02)], grey)
    made = [body, foot]
    made.append(lathe([(.049, 0), (.049, .003), (.046, .005), (.0435, .003), (.0435, .0004), (0, .0004)], BLACK, (0, .148, .0325), (90, 0, 0), sides=28))
    for r, n in ((.0, 1), (.0125, 6), (.0245, 12), (.036, 18)):
        for k in range(n):
            a = math.tau * k / n
            made.append(lathe([(.0036, .0008), (.0022, .0018), (0, .0018)], "#6b675d r0.5", (r * math.cos(a), .148 + r * math.sin(a), .0325), (90, 0, 0), sides=6))
    made.append(lathe([(.021, 0), (.021, .003), (.018, .005), (.0165, .003)], CHROME, (0, .058, .0325), (90, 0, 0), sides=20))
    made.append(lathe([(.016, 0), (.016, .008), (.0135, .0105), (0, .0112)], ORANGE, (0, .058, .0325), (90, 0, 0), sides=20))
    made += [t for x in (-.052, .052) for t in screw((x, .03, .0325), CHROME, .0032, slot=x * 400)]
    return made


def tray():
    """A dished tray of polished steel, with a bent lip to pull it by."""
    dish = pan((.35, .004, .23), .02, .012, (0, -.002, 0), CHROME)
    lip = loft([[(-k, y, z), (k, y, z)] for k, y, z in ((.06, .002, .118), (.06, .0045, .132), (.058, .004, .147), (.055, -.0005, .154), (.054, -.007, .154))], STEEL, close=False)
    return [dish, lip]


def stamp():
    """An office stamp on a stand: the clerk pulls the arm, and the head comes down."""
    base = loft([ring(.12, .17, .014, 0, 0, 0, 3), ring(.126, .176, .016, .004, 0, 0, 3), ring(.126, .176, .016, .012, 0, 0, 3), ring(.108, .158, .012, .022, 0, 0, 3)], BLACK)
    plate = box((.07, .003, .075), (0, .0215, .025), CHROME, r=.001, steps=1)
    post = [lathe([(.021, .02), (.021, .03), (.012, .036), (.0095, .05), (.0095, .185), (.0075, .192), (0, .193)], CHROME, (0, 0, -.05), sides=14)]
    head = [box((.058, .014, .058), (0, -.047, .02), RED, r=.004), box((.05, .004, .05), (0, -.0505, .02), RUBBER), loft([ring(.05, .05, .012, -.034, 0, .02, 3), ring(.036, .036, .012, -.02, 0, .02, 3), ring(.03, .03, .012, .002, 0, .02, 3)], BLACK),
            loft([face(.03, .024, .008, .03, 0, -.006, 3), face(.03, .024, .008, -.03, 0, -.006, 3), face(.034, .03, .012, -.05, 0, -.008, 3), face(.026, .026, .01, -.066, 0, -.008, 3)], CHROME)]
    head.append(lathe([(.01, 0), (.008, .012), (.0085, .03), (.0145, .05), (.0165, .064), (.013, .076), (0, .081)], BLACK, (0, .0, .02), sides=14))
    return [base, plate, *post], head


def lever():
    """The shutter's handle: a cast box with a slot, and a bar with a red grip."""
    made = [loft([face(.05, .29, .008, .0, 0, 0, 2), face(.05, .29, .008, -.022, 0, 0, 2), face(.04, .28, .008, -.03, 0, 0, 2)], STEEL), box((.012, .17, .002), (0, -.085, -.0305), HOLE)]
    made.append(tube([(0, .02, -.02), (0, .05, -.05), (0, .062, -.066)], .006, CHROME, sides=8))
    made.append(place(lathe([(.0085, 0), (.0115, .004), (.0125, .03), (.0115, .052), (.0075, .06), (0, .061)], RED, sides=12), (0, .055, -.058), (-50, 0, 0))[0])
    made += [t for y in (-.125, .125) for t in screw((0, y, -.03), CHROME, .004, (-90, 0, 0), y * 300)]
    return made


def sign():
    """The lit number over the window: a case of two halves on a bracket. The front is a part of its own, because it lights."""
    case = [loft([face(.35, .29, .03, -.06), face(.36, .3, .034, -.054), face(.36, .3, .034, .04), face(.352, .292, .032, .05), face(.335, .275, .026, .0505), face(.332, .272, .025, .047)], "#4a443a r0.5", high=False),
            tube([(-.18, 0, -.002), (.18, 0, -.002)], .002, HOLE, sides=4)]
    case += [box((.05, .05, .03), (0, -.025, -.088), STEEL, r=.004)]
    front = loft([face(.334, .274, .026, .046), face(.33, .27, .025, .053), face(.31, .25, .02, .059), face(.27, .21, .015, .0615)], "#e9dfc2 r0.5")
    return case, [front]


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        made = counter()
        place(talk(), (.66, 1.05, .3))
        place(tray(), (0, 1.052, .24))
        base, head = stamp()
        place(base, (.42, .755, -.3))
        place(head, (.42, .905, -.3))
        place(lever(), (-.72, 1.35, -.1))
        case, front = sign()
        place(case + front, (0, 2.4, .2))
        see(folder + "/counter.png", (1.3, 1.75, 2.4), (.0, 1.2, .2), (900, 700), 32)
        see(folder + "/counter_near.png", (.35, 1.5, 1.1), (.35, 1.1, .25), (900, 600), 40)
        see(folder + "/counter_back.png", (-.6, 1.6, -2.0), (.1, .8, -.2), (900, 700), 35)
        see(folder + "/counter_sign.png", (.5, 1.8, 1.4), (0, 2.25, .1), (700, 500), 45)
    start()
    export("counter", {"counter": counter()}, baked=True)
    start()
    base, head = stamp()
    case, front = sign()
    export("counter/parts", {"talk": talk(), "tray": tray(), "stamp": base, "stamp_head": head, "lever": lever(), "sign": case, "sign_front": front})
