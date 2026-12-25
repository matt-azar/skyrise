#!/usr/bin/env python3
"""What papers are kept in: the oak drawers of the custody room, the steel cabinets and the open racks.

  blender-python tools/waiting/models/files.py [folder for pictures]
"""
from parts import *

CELL = (.196, .181)
OAK = "#8f6540 r0.5"


def grained(thing, seed=0, along=0):
    """Streaks of a darker brown along x (0) or y (1), in the points of the mesh."""
    def streak(at, color):
        across = at[1 - along] * 90 + seed * 7.7
        return color * (1 + .1 * noise.noise(Vector((across, at[along] * 5, seed))) + .06 * noise.noise(Vector((across * 3.1, at[along] * 9, seed + 4))))
    return tint(thing, streak)


def drawer_front(w=CELL[0] - .008, h=CELL[1] - .008):
    """A small drawer's face: a raised field, a brass holder for a card with a pull under it."""
    made = [frame(w, h, [(0, -.007), (0, .004), (.003, .007), (.011, .007), (.0145, .0048), (.017, .0048), (.022, .0078)], OAK, filled=True)]
    made.append(box((.072, .036, .0012), (0, .0125, .0078), "#e6dcc0 r0.9"))
    made.append(frame(.08, .044, [(0, 0), (0, .0025), (.0015, .0035), (.0045, .0035), (.0055, .002), (.0055, 0)], BRASS, (0, .03, .0076)))
    made += [lathe([(.0022, 0), (.0018, .001), (0, .0014)], BRASS, (s * .0445, .03, .0076), (90, 0, 0), sides=6) for s in (-1, 1)]
    made.append(lathe([(.0125, 0), (.0125, .0015), (.0085, .003), (.0052, .006), (.0052, .012), (.009, .0155), (.0125, .019), (.0125, .0225), (.0085, .0255), (0, .0265)], BRASS, (0, -.028, .0076), (90, 0, 0), sides=12))
    return made


def drawer_box():
    """The rest of an open drawer, behind its face: thin sides joined at the back, and a rod."""
    side = "#a9835a r0.9"
    d, w, h = .27, CELL[0] - .028, .1
    made = [box((w, .005, d), (0, -.074, -.007 - d / 2), side)]
    made += [box((.007, h, d), (s * (w / 2 - .0035), -.074, -.007 - d / 2), side, r=.0012, steps=1) for s in (-1, 1)]
    made += [box((w, h * .92, .007), (0, -.074, -d - .003), side, r=.0012, steps=1), tube([(0, -.052, -.007), (0, -.052, -d)], .0022, BRASS, sides=6)]
    return made


def bank():
    """The case that seventy-two drawers sit in: a plinth, stiles and a cornice."""
    made = [print_board((1.21, 2.19, .385), (0, .09, .195), r=.002)]
    made.append(box((1.2, .1, .37), (0, 0, .195), "#3b3026 r0.5"))
    dark = "#2f2013 r0.9"
    made.append(box((1.18, 2.176, .004), (0, .096, .3865), dark))
    for s in (-1, 1):
        made.append(print_board((.021, 2.21, .41), (s * .6, .08, .205), r=.003))
    for i in range(1, 6): # Rails between the drawers, just behind their faces.
        made.append(box((.006, 2.172, .012), ((i - 3) * CELL[0], .1, .388), OAK))
    for k in range(13):
        made.append(box((1.176, .006, .012), (0, .12 + k * CELL[1] - .02 - .003, .3885), OAK))
    def lap(z0, z1, y0, y1, r=.004):
        return print_board((1.23 + 0, y1 - y0, z1 - z0), (0, y0, (z0 + z1) / 2), r=r)
    made += [lap(0, .414, 2.272, 2.3), print_board((1.222, .022, .41), (0, 2.254, .205), r=.004), print_board((1.225, .03, .416), (0, .075, .208), r=.006)]
    return made


def cabinet():
    """A four-drawer steel cabinet without its drawers: a folded case with a recessed foot and a lock."""
    w, h, d = .46, 1.34, .6
    made = [box((w, h - .05, d - .012), (0, .05, -.006), SAGE, r=.005), box((w - .03, .06, d - .05), (0, 0, -.015), "#3a3c32 r0.5")]
    made.append(box((w - .02, h - .075, .003), (0, .062, d / 2 - .0135), "#1d1e19 r0.9"))
    made.append(frame(w, h - .05, [(0, -.02), (.0, 0), (.0015, .0015), (.012, .0015), (.0135, 0), (.0135, -.012)], SAGE, (0, .05 + (h - .05) / 2, d / 2 - .0015)))
    made += [box((w - .026, .012, .012), (0, y, d / 2 - .0065), SAGE, r=.002, steps=1) for y in (.352, .677, 1.002)]
    made += [lathe([(.009, 0), (.009, .004), (.007, .0055), (0, .0055)], CHROME, (.195, 1.324, d / 2), (90, 0, 0), sides=14), box((.0014, .007, .001), (.195, 1.3205, d / 2 + .0052), HOLE)]
    return made


def cabinet_drawer():
    """One drawer. Its face is around 0 and .3 m tall, and hanging folders stand in it."""
    paint_ = "#878a76 r0.5"
    made = [loft([face(.42, .305, .006, -.009), face(.42, .305, .006, .004), face(.414, .299, .008, .0085), face(.39, .275, .01, .009), face(.384, .269, .01, .0068)], paint_, crease=25)]
    # A cupped pull with a thumb latch beside it, and a holder for the label.
    made.append(loft([[(-.07, -.03, .008), (.07, -.03, .008)], [(-.07, -.026, .024), (.07, -.026, .024)], [(-.069, -.03, .031), (.069, -.03, .031)], [(-.068, -.038, .034), (.068, -.038, .034)], [(-.066, -.047, .032), (.066, -.047, .032)], [(-.065, -.05, .028), (.065, -.05, .028)]], CHROME, close=False))
    made += [loft([[(s * .07, -.03, .008), (s * .07, -.026, .024), (s * .069, -.03, .031), (s * .068, -.038, .034), (s * .066, -.047, .032), (s * .066, -.05, .008)], [(s * .0725, -.03, .008), (s * .0725, -.026, .024), (s * .0715, -.03, .031), (s * .0705, -.038, .034), (s * .0685, -.047, .032), (s * .0685, -.05, .008)]], CHROME) for s in (-1, 1)]
    made.append(box((.128, .03, .0012), (0, -.056, .0068), "#1d1e19 r0.9"))
    made.append(loft([face(.022, .03, .004, .007, .096, -.038, 2), face(.022, .03, .004, .017, .096, -.038, 2), face(.016, .022, .004, .02, .096, -.038, 2)], CHROME))
    made += [box((.17, .05, .001), (0, .035, .0082), "#e6dcc0 r0.9"), frame(.182, .06, [(0, 0), (0, .003), (.002, .0045), (.0065, .0045), (.0075, .003), (.0075, 0)], CHROME, (0, .06, .0068))]
    # The body with its rails, and the folders.
    body = "#4a4c40 r0.5"
    made += [box((.37, .003, .5), (0, -.14, -.26), body)] + [box((.003, .2, .5), (s * .186, -.14, -.26), body) for s in (-1, 1)] + [box((.37, .2, .003), (0, -.14, -.51), body)]
    made += [box((.012, .012, .5), (s * .2, -.05, -.26), CHROME, r=.003, steps=1) for s in (-1, 1)]
    for i in range(26):
        z = -.03 - i * .0178
        color = ("#c9a468 r0.9", "#d3b075 r0.9", "#bd9759 r0.9", "#cfac74 r0.9")[(i * 7) % 4]
        t = -.12 + .06 * ((i * 3) % 5)
        outline = [(-.17, -.13), (.17, -.13), (.17, .07), (t + .036, .07), (t + .031, .083), (t - .031, .083), (t - .036, .07), (-.17, .07)]
        made.append(cut_out(outline, .004 if i % 3 else .008, color, (0, 0, z), (-3 + (i * 5) % 4, 0, 0)))
    return made


def rack():
    """An open rack: slotted angle posts, folded shelves and a brace across the back."""
    w, h, d, sage = 2.6, 2.0, .45, "#7c7f6c r0.5"
    made = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * w / 2, sz * (d / 2 - .002)
            made += [box((.038, h - .012, .0025), (x - sx * .019, .012, z), sage), box((.0025, h - .012, .038), (x, .012, z - sz * .019), sage)]
            made += [box((.007, .02, .0004), (x - sx * .02, .1 + k * .1, z + sz * .0014), HOLE) for k in range(19)]
            made += [box((.0004, .02, .007), (x + sx * .0014, .1 + k * .1, z - sz * .02), HOLE) for k in range(19)]
            made.append(box((.046, .014, .046), (x - sx * .02, 0, z - sz * .02), RUBBER, r=.004, steps=1))
    for i in range(5):
        y = .12 + i * (h - .16) / 4
        lip = [(-d / 2 + .004, y - .02), (-d / 2 + .004, y + .0235), (-d / 2 + .006, y + .025), (d / 2 - .006, y + .025), (d / 2 - .004, y + .0235), (d / 2 - .004, y - .02), (d / 2 - .02, y - .02), (d / 2 - .02, y - .0175), (d / 2 - .0065, y - .0175), (d / 2 - .0065, y + .022), (-d / 2 + .0065, y + .022), (-d / 2 + .0065, y - .02)]
        made.append(loft([[(x, yy, z) for z, yy in lip] for x in (-w / 2 + .003, w / 2 - .003)], sage, crease=20))
        made += [lathe([(.0075, 0), (.0075, .004), (.0055, .0055), (0, .0055)], CHROME, (sx * (w / 2 - .02), y + .002, d / 2), (90, 0, 0), sides=6, crease=20) for sx in (-1, 1)]
    for s in (-1, 1):
        a, b = Vector((-w / 2, .2, -d / 2 - .001 * s)), Vector((w / 2, h - .15, -d / 2 - .001 * s))
        if s < 0:
            a.y, b.y = b.y, a.y
        side = Vector((0, .011, 0))
        made.append(loft([[tuple(a - side), tuple(a + side)], [tuple(b - side), tuple(b + side)]], sage, close=False))
    made += [box((.0025, .022, d - .02), (sx * (w / 2), y, 0), sage) for sx in (-1, 1) for y in (.55, 1.35)]
    return made


if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        bank()
        for k in range(72):
            if k != 26:
                place(drawer_front(), ((k % 6 - 2.5) * CELL[0], .12 + (k // 6) * CELL[1] + CELL[1] / 2 - .02, .405))
        for one in drawer_front() + drawer_box():
            place([one], ((26 % 6 - 2.5) * CELL[0], .12 + (26 // 6) * CELL[1] + CELL[1] / 2 - .02, .575))
        see(folder + "/bank.png", (1.0, 1.6, 2.4), (0, 1.1, .3), (800, 800), 45)
        see(folder + "/bank_near.png", (.2, 1.25, 1.05), (-.05, .95, .45), (700, 500), 45)
        start()
        cabinet()
        for i, y in enumerate((1.17, .845, .52, .195)):
            place(cabinet_drawer(), (0, y, .3 if i != 1 else .62))
        see(folder + "/cabinet.png", (.8, 1.5, 1.9), (0, .8, .2), (700, 800), 45)
        start()
        rack()
        see(folder + "/rack.png", (1.3, 1.6, 2.6), (0, 1, 0), (900, 600), 32)
    start()
    export("drawers", {"bank": bank()}, baked=True)
    start()
    front, body = [grained(t, 3) if i == 0 else t for i, t in enumerate(drawer_front())], drawer_box()
    export("drawers/parts", {"front": front, "body": body})
    start()
    export("cabinet", {"cabinet": cabinet()}, baked=True)
    start()
    export("cabinet/drawer", {"drawer": cabinet_drawer()})
    start()
    export("rack", {"rack": rack()}, baked=True)
