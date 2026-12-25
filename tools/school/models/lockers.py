#!/usr/bin/env python3
"""The lockers of Harrow Pond Elementary: a bank of six without its doors, one door, and the dial of a lock.

  blender-python tools/school/models/lockers.py [picture.png]

A bank is 2.4 m wide and repeats without a seam, which the North Hall counts on. A door's hinge is at x = 0, its foot
at y = 0 and its middle at z = 0. Places of things are in game/props/school/lockers.gd.
"""
from parts import *

W, H, T = .384, 1.68, .018
FOOT, FRONT = .12, .185
CUP = (W - .06, .86) # The middle of the latch.
LOCK = (.27, 1.02)
INNER, SHADE = "#1f4b40 r0.5", "#173a31 r0.5"


def louver(y, wide=.2, side=1):
    """A slot pressed out of the sheet, open below."""
    x, z = W / 2, side * T / 2
    rows = []
    for px, full in ((-wide / 2, 0), (-wide / 2 + .009, 1), (wide / 2 - .009, 1), (wide / 2, 0)):
        rows.append([(x + px, y + .0155, z), (x + px, y + .0105, z + side * .0042 * full), (x + px, y + .001 + .006 * (1 - full), z + side * .0066 * full + side * .0002)])
    return [skin(rows, OCHRE, (0, .5, side)), flat(wide - .012, .0055, x, y, z + side * .0006, GAP, (0, 0, side))]


def door():
    face = cut_out([(0, 0), (W, 0), (W, H), (0, H)], T, OCHRE, r=.0028, holes=[rounded(.0585, .1465, .006, *CUP, steps=2)[::-1]])
    made = [face]
    for low in (.13, H - .27):
        for i in range(6):
            made += louver(low + i * .026)
    # The latch: a cup sunk in the sheet, and the lift in it.
    made.append(frame_round(.072, .16, CUP[1], T / 2, [(0, .0002), (.0008, .0022), (.0045, .003), (.0075, .001), (.011, -.012), (.016, -.0155)], CHROME, CUP[0], True))
    lift = box((.021, .092, .0055), (CUP[0], CUP[1] - .044, .0075), CHROME, r=.002, steps=1)
    cut_across(lift, 3)
    bend(lift, lambda p: Vector((p.x * (1 + .25 * max(0, 1 - p.y / .05)), p.y, p.z + .012 * max(0, 1 - p.y / .06) ** 2)))
    made += [lift, box((.03, .016, .012), (CUP[0], CUP[1] + .041, .001), CHROME, r=.003, steps=1)]
    made += [screw((CUP[0], CUP[1] + s * .0755, T / 2 + .0022), CHROME, .0032) for s in (-1, 1)]
    # The lock built into the door.
    x, y = LOCK
    made.append(lathe([(.031, 0), (.0312, .003), (.029, .0055), (.0262, .006), (.0255, .0045), (.0245, .0045)], CHROME, (x, y, T / 2), (90, 0, 0), sides=20))
    made.append(lathe([(.0247, .0035), (.024, .0075), (.0225, .0088), (.0135, .009), (.0128, .0105), (.0122, .0185), (.0105, .0205), (0, .021)], "#17181a r0.3", (x, y, T / 2), (90, 0, 0), sides=16))
    for i in range(20):
        a = math.tau * i / 20
        long = .0042 if i % 5 == 0 else .0024
        made.append(move([flat(.0007, long, 0, .0212 - long / 2, 0, "#e8e6dc r0.3")], (x, y, T / 2 + .0091), (0, 0, -math.degrees(a)))[0])
    made.append(box((.0016, .007, .0008), (x, y + .003, T / 2 + .0206), "#e8e6dc r0.3"))
    made.append(box((.0026, .005, .003), (x, y + .0262, T / 2 + .004), "#b8261a r0.3"))
    # Hinges, and the stiffener inside.
    for up in (.16, H / 2, H - .16):
        made.append(lathe([(0, 0), (.0042, 0), (.0042, .058), (0, .058)], OCHRE, (-.001, up - .029, T / 2 - .001), sides=7))
    made.append(box((.075, H - .24, .008), (W / 2, .12, -T / 2 - .004), OCHRE, r=.003, steps=1))
    made.append(box((.07, .17, .02), (CUP[0], CUP[1] - .085, -T / 2 - .01), INNER, r=.003, steps=1))
    return shade(made, .025, .55, plain=[face])


def frame():
    made = [box((2.4, .11, .31), (0, 0, -.025), "#26302c r0.5"), box((2.4, 1.79, .006), (0, .115, -.177), INNER), box((2.4, .008, .34), (0, .112, -.005), INNER)]
    top = [(-.18, 1.9), (-.18, 1.95), (.176, 1.95), (.183, 1.947), (.186, 1.94), (.186, 1.905), (.183, 1.9), (.19, 1.896), (.19, 1.815), (.186, 1.81), (.17, 1.81), (.17, 1.896), (-.18, 1.896)]
    made.append(skin([[(x, y, z) for z, y in top] for x in (-1.2, 1.2)], TEAL, (0, 1, .4)))
    made.append(skin([[(x, y, z) for z, y in ((.17, .138), (.182, .138), (.186, .134), (.186, .109), (.182, .105), (.15, .105))] for x in (-1.2, 1.2)], TEAL, (0, .2, 1)))
    for i in range(7):
        x = -1.2 + i * .4
        wide = .017 if 0 < i < 6 else .0085
        x = max(-1.2 + wide / 2, min(1.2 - wide / 2, x))
        made.append(box((.0025, 1.79, .345), (x, .115, -.007), INNER))
        half = wide / 2
        made.append(skin([[(x - half, y, .166), (x - half, y, .182), (x - half + .002, y, .1845), (x + half - .002, y, .1845), (x + half, y, .182), (x + half, y, .166)] for y in (.13, 1.815)], TEAL, (0, 0, 1)))
    for i in range(6):
        x = -1 + i * .4
        # A shelf with a lip, the peg rail under it and a frame for the number.
        made.append(skin([[(x + s * .197, y, z) for z, y in ((-.174, 1.468), (.148, 1.468), (.152, 1.464), (.152, 1.45))] for s in (-1, 1)], INNER, (0, 1, .3)))
        made.append(flat(.39, .32, 0, 0, 0, INNER))
        move([made[-1]], (x, 1.455, -.012), (90, 0, 0))
        for s in (-1, 1):
            made.append(tube([(x + s * .09, 1.4, -.174), (x + s * .09, 1.385, -.15), (x + s * .09, 1.365, -.14), (x + s * .09, 1.375, -.125)], .003, CHROME, sides=5, smooth=2))
        made.append(frame_round(.094, .046, FOOT + H + .055, .1899, [(0, 0), (.0006, .0022), (.003, .0026), (.0045, .0006)], CHROME, x))
        made.append(flat(.086, .038, x, FOOT + H + .055, .1904, "#23211c r0.5"))
    for s in (-1, 1): # The ends, which show where a row stops.
        made.append(skin([[(s * 1.2, y, z) for z in (-.18, .17)] for y in (.11, 1.9)], TEAL, (s, 0, 0)))
    return shade(made, .09, .5, 16)


def dial():
    """A lock's dial as big as it looks from close by. It turns around z."""
    made = [lathe([(0, 0), (.05, 0), (.0505, .002), (.0495, .005), (.047, .0063), (.0275, .0066), (.0265, .0085), (.0262, .0095)], "#17181a r0.3", (0, 0, -.0005), (90, 0, 0), sides=48)]
    n = 40
    rim = [[(math.cos(math.tau * i / n) * r * (.965 if i % 2 else 1), math.sin(math.tau * i / n) * r * (.965 if i % 2 else 1), z) for i in range(n + 1)] for r, z in ((.0262, .0085), (.0255, .026), (.0235, .0285))]
    made.append(skin(rim, "#17181a r0.3", (0, 0, 1)))
    made.append(lathe([(.0238, .0278), (.02, .0298), (0, .0302)], CHROME, (0, 0, 0), (90, 0, 0), sides=28))
    return shade(made, .02, .5)


if __name__ == "__main__":
    start()
    export("art/models/school_lockers/lockers.glb", {"Door": door(), "Dial": dial()})
    singles("lockers", {"frame": frame})
    if len(sys.argv) > 1:
        start()
        frame()
        move(door(), (-1.2 + .008, FOOT, FRONT))
        move(door(), (-.8 + .008, FOOT, FRONT))
        move(door(), (-.4 + .008, FOOT, FRONT), (0, -100, 0))
        see(sys.argv[1], (-.3, 1.5, 1.9), (-.5, 1.05, 0), (800, 800), 35)
        see(sys.argv[1].replace(".png", "_near.png"), (-.85, 1.15, .7), (-.93, 1.05, .19), (800, 700), 50)
