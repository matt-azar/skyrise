#!/usr/bin/env python3
"""Sculpts what the laboratory has outdoors: Prospector 4, the instruments, the tool cart and the golf tee.

  python3 tools/moon/models/lab_outside.py [NAME...] [--look]
"""
from lab_kit import *

GOLD, SILVER = "moon_lab_foil_gold", "moon_lab_foil_silver"
TUBE = "moon_metal #c9cdce"


def wrapped(size, at, finish=GOLD, turn=(0, 0, 0), seed=1, r=.02):
    """A box in loose foil, taped at its seams."""
    b = box(size, (0, 0, 0), finish, r, steps=2)
    modify(b, "SUBSURF", subdivision_type="SIMPLE", levels=2, render_levels=2)
    rumple(b, .012, .11, seed)
    b.data.shade_smooth()
    tape = [box((.02, size[1] * .9, .001), (s * size[0] * .36, size[1] * .05, size[2] / 2 + .006), "#c9cdd0 r0.35") for s in (-1, 1)]
    return put([lay(b)] + tape, at, turn)


def pad(at, r=.2):
    return put([lathe([(0, 0), (r * .7, 0), (r, .055), (r * 1.02, .06), (r * 1.02, .1), (r * .96, .112), (r * .5, .13), (0, .135)], TUBE, sides=26), lathe([(r * 1.025, .062), (r * 1.03, .066), (r * 1.03, .094), (r * 1.025, .098)], SILVER, sides=26), lathe([(.035, .12), (.04, .16), (.02, .19), (0, .195)], IRON, sides=12)], at)


def probe():
    """Prospector 4, after the automatic landers of the time: a frame of tubes on three legs. The camera's parts turn,
    and stand by themselves: Head around its foot, Eye around the lens, which looks along -Z."""
    m = []
    legs = [math.tau * i / 3 for i in range(3)]
    corner = [(.95 * math.sin(a), .95 * math.cos(a)) for a in legs]

    def bar(a, b, r=.016, f=TUBE): return tube([a, b], r, f, sides=8)
    for i, (x, z) in enumerate(corner):
        n = corner[(i + 1) % 3]
        u, w = (x * .5, .38, z * .5), (n[0] * .5, .38, n[1] * .5)
        mid = ((x + n[0]) / 2, .62, (z + n[1]) / 2)
        m += [bar((x, .62, z), (n[0], .62, n[1]), .02), bar((x, .62, z), (0, 1.32, 0), .018), bar(u, w), bar((x, .62, z), u), bar(mid, u, .013), bar(mid, w, .013), bar(mid, (0, 1.32, 0), .013), bar(mid, (x * .45, 1.0, z * .45), .01)]
        for p, q in (((x, .62, z), .034), (mid, .026), (u, .03)):
            m.append(lathe([(0, -q), (q * .8, -q * .6), (q, 0), (q * .8, q * .6), (0, q)], IRON, p, sides=12))
        # The leg folds at the frame. Its shock absorber is telescopic
        foot_at = (x * 1.95, .1, z * 1.95)
        m += [bar((x, .62, z), foot_at, .022), bar((x * 1.02, .57, z * 1.02), (x * 1.86, .15, z * 1.86), .009)]
        top, low = (x * .98, .92, z * .98), (x * 1.5, .37, z * 1.5)
        half = tuple((a + b) / 2 for a, b in zip(top, low))
        m += [bar((x, .62, z), top, .015), bar(top, half, .026, "moon_enamel #cf5a22"), bar(half, low, .015, STEEL)] + pad((x * 2.0, -.05, z * 2.0))
        for s in (-1, 1):
            m.append(bar((x * .9 + s * z * .16, .62, z * .9 - s * x * .16), (x * 1.5, .36, z * 1.5), .011))
        # Crushed blocks and a small steering engine under each corner
        m += [lathe([(0, 0), (.1, 0), (.105, .01), (.105, .17), (.09, .19), (0, .19)], SILVER, (x * .62, .17, z * .62), sides=20)]
        a = math.atan2(x, z) + math.radians(38)
        ex, ez = math.sin(a) * .72, math.cos(a) * .72
        m += [lathe([(.075, 0), (.077, .002), (.05, .07), (.028, .12), (.02, .14), (.03, .16), (.03, .22), (0, .225)], IRON, (ex, .28, ez), sides=20), lathe([(.071, .002), (.045, .07), (0, .1)], HOLE, (ex, .28, ez), sides=18), bar((ex, .5, ez), (ex, .62, ez), .012)]
        # Propellant tanks, two to a side, in blankets
        for s in (-.17, .17):
            tx, tz = mid[0] * 1.02 + s * math.cos(math.atan2(mid[0], mid[2])) , mid[2] * 1.02 - s * math.sin(math.atan2(mid[0], mid[2]))
            ball = lathe([(0, -.12), (.06, -.105), (.105, -.06), (.12, 0), (.105, .06), (.06, .105), (0, .12)], SILVER if i != 1 else GOLD, (tx, .5, tz), sides=22)
            m += [lay(rumple(ball, .006, .06, i + 3)), bar((tx, .62, tz), (tx, .66, tz), .02)]
    # The two electronics boxes, with bright shutters on top
    for s, size in ((1, (.46, .44, .34)), (-1, (.42, .36, .32))):
        b = wrapped(size, (0, 0, 0), GOLD, seed=5 + s) + [box((size[0] - .06, .03, size[2] - .05), (0, size[1], 0), WHITE, .006)] + [box((.05, .004, size[2] - .09), (-size[0] / 2 + .07 + i * .064, size[1] + .03, 0), SILVER, .001, turn=(0, 0, 8)) for i in range(6 if s > 0 else 5)]
        b += [screws(size[0] * .8, .1, (0, .1, size[2] / 2 + .012), .01, .006)]
        for k in range(3):
            b += [lathe([(.02, 0), (.02, .02), (.013, .024), (.013, .04)], STEEL, (-.1 + k * .08, size[1] * .35, size[2] / 2), FRONT, sides=10), hose([(-.1 + k * .08, size[1] * .35, size[2] / 2 + .03), (-.1 + k * .08, .02, size[2] / 2 + .09), (-.1 + k * .05, -.03, 0)], .008, ("#e6dfc8 r0.5", "#cf5a22 r0.5", "#1a1c1d r0.5")[k])]
        m += put(flat(b), (s * .46, .62 if s > 0 else .64, .26 if s > 0 else .24), (0, s * 60, 0))
    # A helium ball, the empty throat of the big engine, wires along the frame
    m += [lay(rumple(lathe([(0, 0), (.09, .02), (.16, .07), (.2, .14), (.21, .21), (.2, .28), (.16, .35), (.09, .4), (0, .42)], SILVER, (0, .42, -.42), sides=26), .008, .07, 9)), lathe([(.03, .41), (.03, .45), (.015, .46), (.015, .5)], BRASS, (0, .42, -.42), sides=10)]
    m += [hose([(corner[0][0] * .9, .645, corner[0][1] * .9), (corner[1][0] * .1 + .2, .66, .5), (corner[1][0] * .9, .645, corner[1][1] * .9)], .008, "#e6dfc8 r0.5"), hose([(.0, .5, .5), (.1, .66, .2), (.03, 1.1, .04), (.05, 1.6, .02)], .009, "#1a1c1d r0.5"), hose([(.44, .9, .5), (.46, 1.0, .8), (.44, 1.1, .93), (.45, 1.36, .95)], .009, "#1a1c1d r0.5")]
    # The mast, a wing of solar cells and the flat aerial
    m += [tube([(0, 1.1, 0), (0, 2.95, 0)], .024, TUBE, sides=12)] + [lathe([(.04, 0), (.042, .004), (.042, .05), (.036, .056)], IRON, (0, y, 0), sides=14) for y in (1.3, 2.25, 2.86)] + [box((.1, .09, .12), (0, 2.55, 0), WHITE, .01), box((.08, .1, .08), (0, 2.88, 0), WHITE, .01)]
    wing_of = [box((1.08, .022, .86), (0, 0, 0), ALU, .004)] + [label("cells", .83, (0, .0232, 0), (-90, 0, 0), wide=1.05)] + [box((1.06, .03, .02), (0, -.028, z), ALU, .003) for z in (-.25, .25)] + [box((.02, .03, .82), (x, -.028, 0), ALU, .003) for x in (-.35, .35)]
    m += put(wing_of, (0, 2.98, 0), (0, 20, 34))
    plate = [box((.028, .86, .86), (0, -.43, 0), WHITE, .005), label("slots", .83, (.0148, 0, 0), (0, 90, 0), wide=.83)] + [box((.03, .03, .8), (-.025, y, 0), ALU, .003) for y in (-.25, .25)]
    m += put(plate, (.18, 2.35, 0), (0, 20, 0)) + [bar((0, 2.58, 0), (.16, 2.52, -.04), .012), bar((0, 2.3, 0), (.16, 2.2, -.04), .012)]
    for s in (-1, 1): # Whip aerials on booms
        m += [bar((s * .5, 1.0, -.3), (s * 1.3, 1.5, -.8), .011), bar((s * .62, .62, -.3), (s * .9, 1.25, -.55), .008), lathe([(0, 0), (.045, .004), (.05, .02), (.05, .3), (.02, .38), (.01, .4), (0, .4)], WHITE, (s * 1.3, 1.44, -.8), sides=18), lathe([(.051, .06), (.053, .064), (.053, .09), (.051, .094)], ORANGE, (s * 1.3, 1.44, -.8), sides=18)]
    # A scoop on lazy tongs, which has dug two trenches' worth
    q = []
    for i in range(6):
        a, b = (i * .12, .06 if i % 2 else -.06), ((i + 1) * .12, -.06 if i % 2 else .06)
        for f, z in ((1, .006), (-1, -.006)):
            q.append(tube([(a[0], a[1] * f, z), (b[0], b[1] * f, z)], .006, ALU, sides=6))
        q.append(lathe([(.009, -.012), (.009, .012), (0, .013)], STEEL, (a[0] + .06, 0, 0), FRONT, sides=8))
    q += [box((.12, .05, .06), (.78, -.03, 0), "moon_enamel #cf5a22", .006), cut_out([(0, 0), (.09, .0), (.12, -.05), (.02, -.05)], .055, IRON, (.82, -.01, 0), r=.002)]
    m += put(flat(q), (-.2, .74, .62), (0, -112, -26)) + [box((.12, .14, .1), (-.2, .62, .6), WHITE, .01)]
    m += [bar((.4, .75, .72), (.46, 1.12, .93), .014), bar((.62, .64, .66), (.47, 1.12, .94), .012), bar((.2, .66, .85), (.45, 1.12, .95), .012), tube([(.46, 1.08, .96), (.46, 1.41, .98)], .022, TUBE, sides=12), lathe([(0, 0), (.07, 0), (.08, .008), (.08, .055), (.06, .065), (0, .065)], WHITE, (.46, 1.41, .98), sides=26)]
    m += [bolt((.46 + math.sin(k) * .068, 1.463, .98 + math.cos(k) * .068), UPRIGHT, .005) for k in (.4, 1.5, 2.6, 3.7, 4.8, 5.8)]
    head = [lathe([(0, 0), (.07, 0), (.078, .008), (.078, .1), (.066, .115), (.05, .12), (0, .12)], WHITE, (0, -.025, 0), sides=28), lathe([(.0785, .02), (.08, .024), (.08, .04), (.0785, .044)], ORANGE, (0, -.025, 0), sides=28), box((.28, .02, .08), (0, .075, 0), ALU, .006)]
    for s in (-1, 1):
        head += [box((.02, .17, .085), (s * .128, .08, 0), ALU, .007), lathe([(.026, 0), (.028, .003), (.028, .014), (.02, .018), (0, .018)], STEEL, (s * .136, .19, 0), (0, 0, -90 * s), sides=16)]
    head += [hose([(.05, .06, .06), (.09, .1, .1), (.08, .17, .12)], .006, BLACK)]
    eye = [box((.21, .18, .22), (0, -.09, .025), WHITE, .028, steps=3), lathe([(.062, -.02), (.068, -.02), (.07, .0), (.076, .004), (.076, .085), (.08, .09), (.08, .105), (.066, .105), (.062, .08)], CHAR, (0, 0, -.08), (-90, 0, 0), sides=32), box((.19, .15, .006), (0, -.075, .136), PANEL, .002), screws(.19, .15, (0, 0, .139), .012, .005)]
    eye += [cut_out([(-.115, 0), (.115, 0), (.1, .16), (-.1, .16)], .005, ORANGE, (0, .098, -.0), (-86, 0, 0), r=.001), box((.004, .1, .15), (.107, -.05, -.06), ORANGE, .001), box((.004, .1, .15), (-.107, -.05, -.06), ORANGE, .001), lathe([(.02, 0), (.02, .02), (.013, .024), (.013, .04)], STEEL, (.05, -.04, .137), FRONT, sides=12)]
    # A lens has depth: rings, then glass
    lens = [lathe([(.06, 0), (.045, -.03), (.043, -.045), (0, -.045)], HOLE, (0, 0, -.12), (-90, 0, 0), sides=28), lathe([(.045, -.03), (.04, -.018), (.02, -.01), (0, -.008)], "#141c20 r0.05", (0, 0, -.12), (-90, 0, 0), sides=28)]
    return {"Probe": m, "Head": head, "Eye": flat(eye) + lens}, ((2.6, 1.9, 3.6), (0, 1.2, 0))


def central():
    """The central station: a plinth in foil under a sunshade, a helical aerial on gimbals and a small generator beside it."""
    m = wrapped((.66, .42, .48), (0, .1, 0), GOLD, seed=3) + [box((.74, .025, .56), (0, .075, 0), ALU, .005), box((.78, .02, .6), (0, .6, 0), WHITE, .005)]
    m += [tube([(a * .33, .1, b * .24), (a * .33, .6, b * .24)], .011, TUBE, sides=8) for a in (-1, 1) for b in (-1, 1)] + [lathe([(.05, 0), (.055, .01), (.05, .03), (.014, .035), (.014, .08)], ALU, (a * .3, 0, b * .22), sides=16) for a in (-1, 1) for b in (-1, 1)]
    m += [box((.42, .24, .008), (0, .27, .254), WHITE, .003), screws(.42, .24, (0, .39, .259), .016, .006), box((.05, .006, .48), (-.2, .62, 0), SILVER), box((.05, .006, .48), (0.0, .62, 0), SILVER)]
    for k in range(5): # Plugs with their ribbons
        m += [lathe([(.024, 0), (.024, .03), (.017, .035), (.017, .06)], (STEEL, ORANGE, STEEL, STEEL, ORANGE)[k], (-.16 + k * .08, .19, .245), FRONT, sides=12), tube([(-.16 + k * .08, .19, .3), (-.17 + k * .085, .12, .36), (-.2 + k * .1, .012, .46)], .009, "#cf5a22 r0.5", smooth=4, sides=6)]
    m += [tube([(.2, .62, -.1), (.2, 1.5, -.1)], .018, TUBE, sides=10)] + put(flat([lathe([(0, 0), (.05, 0), (.05, .04), (.03, .05), (.03, .1)], ALU, sides=16), lathe([(0, .1), (.13, .1), (.135, .106), (.13, .112), (0, .112)], WHITE, sides=28), tube([(math.cos(i * .5) * .045, .13 + i * .0052, math.sin(i * .5) * .045) for i in range(100)], .005, COPPER, sides=5), tube([(0, .11, 0), (0, .67, 0)], .007, WHITE, sides=8), lathe([(.05, .65), (.05, .66), (0, .662)], WHITE, sides=16)]), (.2, 1.5, -.1), (34, 0, -14))
    m += [lathe([(.05, 0), (.052, .003), (.052, .012), (0, .013)], WHITE, (-.22, .626, .12), sides=20), lathe([(.004, 0), (.003, .08), (0, .081)], ORANGE, (-.22, .636, .12), sides=6)]
    # The generator: eight fins around a warm core, on a pallet
    g = [box((.5, .02, .5), (0, .04, 0), ALU, .004), lathe([(.09, .06), (.1, .07), (.1, .46), (.07, .5), (.03, .51), (0, .51)], IRON, sides=20)] + [foot((a * .2, 0, b * .2)) for a in (-1, 1) for b in (-1, 1)]
    for k in range(8):
        a = math.tau * k / 8
        g.append(cut_out([(.09, .08), (.24, .1), (.24, .42), (.09, .47)], .006, IRON, (0, 0, 0), (0, math.degrees(a), 0), r=.001))
    g += [tube([(.0, .1, .12), (-.1, .03, .3), (-.35, .012, .2), (-.75, .012, .3)], .011, "#cf5a22 r0.5", smooth=5, sides=6)]
    m += put(flat(g), (1.05, 0, -.2), (0, 15, 0))
    return {"Central": m}, ((1.6, 1.5, 2.2), (.3, .7, 0))


def seismometer():
    skirt = sheet((1.7, 1.7), SILVER, parts=(26, 26))
    dice = random.Random(3)

    def fall(p):
        r, a = math.hypot(p.x, p.z), math.atan2(p.z, p.x)
        q = max(abs(p.x), abs(p.z))
        k = q / r if r > 1e-6 else 1 # A round sheet
        r = r * k
        x, z = math.cos(a) * r, math.sin(a) * r
        rise = .05 * max(0, 1 - (r / .3) ** 2) + .02 + .014 * math.sin(a * 9 + r * 6) * min(1, r / .3) + (.03 * math.sin(a * 5 + 1) if r > .7 else 0) * (r - .7) * 6
        return Vector((x, max(.004, rise), z))
    bend(skirt, fall)
    rumple(skirt, .012, .09, 2)
    skirt.data.shade_smooth()
    lay(skirt)
    can = lathe([(.2, .02), (.21, .04), (.21, .1), (.206, .11), (.21, .12), (.21, .28), (.2, .31), (.16, .345), (.06, .37), (0, .372)], SILVER, sides=32)
    modify(can, "SUBSURF", subdivision_type="SIMPLE", levels=1, render_levels=1)
    m = [skirt, lay(rumple(can, .005, .05, 4)), lathe([(.212, .19), (.217, .194), (.217, .222), (.212, .226)], ORANGE, sides=32)]
    m += [lathe([(.05, .365), (.055, .37), (.055, .385), (.048, .392), (0, .392)], ALU, sides=20), lathe([(.03, .392), (.03, .394), (0, .394)], "#b9d08a r0.1", sides=16), pull(.12, (0, .37, -.09), (-90, 0, 0), .035, .006), tube([(.09, .35, .05), (.09, .52, .05)], .004, ORANGE, sides=6)]
    m += [label("sage_seis", .035, (0, .275, 0), wrap=.2145), tube([(.2, .07, 0), (.3, .05, .02), (.6, .02, .05), (.9, .012, .02)], .012, "#cf5a22 r0.5", smooth=5, sides=6)]
    return {"Seismometer": m}, ((.9, 1.0, 1.3), (0, .15, 0))


def thumper():
    """The drop tower. The weight's origin is its middle; it hangs from y 0.24 to 2.7."""
    m = [box((.72, .035, .72), (0, 0, 0), IRON, .008), box((.46, .03, .36), (0, .035, 0), STEEL, .006)] + [bolt((a * .3, .035, b * .3), UPRIGHT, .014) for a in (-1, 1) for b in (-1, 1)]
    for a in (.5236, 2.618, 4.712):
        s, c = math.sin(a), math.cos(a)
        m += [tube([(.62 * s, .03, .62 * c), (.06 * s, 3.08, .06 * c)], .022, TUBE, sides=10), lathe([(0, 0), (.09, 0), (.1, .012), (.095, .025), (.03, .035), (.03, .06), (0, .06)], ALU, (.62 * s, 0, .62 * c), sides=20)]
        for y in (.9, 1.8):
            k, b = 1 - y / 3.3, a + math.tau / 3
            m.append(tube([(.62 * s * k, y, .62 * c * k), (.62 * math.sin(b) * k, y, .62 * math.cos(b) * k)], .009, TUBE, sides=6))
    m += [box((.24, .1, .24), (0, 3.06, 0), ORANGE, .014), box((.05, .1, .02), (0, 2.96, .06), STEEL, .003), box((.05, .1, .02), (0, 2.96, -.06), STEEL, .003), lathe([(.03, -.014), (.05, -.012), (.042, 0), (.05, .012), (.03, .014)], BRASS, (0, 3.0, 0), FRONT, sides=20)]
    for z in (-.15, .15):
        m += [box((.03, 2.98, .018), (0, .06, z), STEEL, .003), box((.012, 2.98, .012), (0, .06, z * .92), IRON)]
        for y in (.9, 1.8, 2.7):
            m.append(box((.09, .025, .03), (0, y, z * 1.12), IRON, .003))
    # The winch at the foot of one leg, and its rope
    m += put(flat([box((.16, .02, .2), (0, 0, 0), IRON, .003), cut_out(circle(.06, sides=20), .01, STEEL, (0, .08, .06)), cut_out(circle(.06, sides=20), .01, STEEL, (0, .08, -.06)), lathe([(.04, -.055), (.04, .055)], "#d8d5c6 r0.85", (0, .08, 0), FRONT, sides=16), box((.1, .12, .08), (.09, .01, 0), "moon_enamel #cf5a22", .008)]), (.38, .035, -.2), (0, 60, 0))
    m += [tube([(.38, .12, -.2), (.04, 3.0, -.03)], .004, "#d8d5c6 r0.85", sides=5), tube([(.33, .05, -.15), (.6, .02, .2), (.95, .03, .55), (.95, .2, .68)], .01, "#cf5a22 r0.5", smooth=5, sides=6)]
    # The switch on its post
    m += [tube([(.95, .02, .7), (.95, .92, .7)], .022, TUBE, sides=12), lathe([(0, 0), (.12, 0), (.13, .012), (.12, .025), (.03, .03), (.03, .05)], ALU, (.95, 0, .7), sides=22), box((.25, .2, .1), (.95, .9, .7), ORANGE, .016), box((.21, .16, .005), (.95, .92, .75), WHITE, .002), screws(.21, .16, (.95, 1.0, .7525), .014, .005), lathe([(.034, 0), (.036, .004), (.036, .012), (.028, .014)], IRON, (.95, .985, .752), FRONT, sides=20), lathe([(.027, .008), (.029, .012), (.029, .024), (.024, .029), (0, .031)], "#c22a1a r0.35", (.95, .985, .752), FRONT, sides=20)]
    w = [box((.34, .1, .22), (0, -.17, 0), IRON, .014), box((.34, .1, .22), (0, -.065, 0), IRON, .014), box((.34, .1, .22), (0, .04, 0), ORANGE, .014), box((.1, .012, .1), (0, .14, 0), STEEL, .002), lathe([(.02, .15), (.02, .19)], STEEL, sides=10), lathe([(.026, -.008), (.034, 0), (.026, .008), (.02, 0), (.026, -.008)], STEEL, (0, .21, 0), FRONT, sides=16)]
    w += [bolt((a * .13, .14, b * .07), UPRIGHT, .012) for a in (-1, 1) for b in (-1, 1)] + [box((.05, .26, .03), (0, -.15, z), BRASS, .003) for z in (-.115, .115)]
    return {"Tower": m, "Weight": w}, ((2.0, 1.8, 4.2), (.1, 1.5, 0))


def cart():
    """A two-wheeled cart for field tools. Bags stand on its deck, at y 0.72."""
    m = []
    for s in (-1, 1):
        m += [tube([(s * .38, .02, .2), (s * .38, .7, .2), (s * .38, .72, .16), (s * .38, .72, -.2), (s * .38, 1.0, -.27), (s * .36, 1.04, -.28), (0, 1.04, -.28)], .013, TUBE, smooth=4, sides=8), tube([(s * .38, .3, .2), (s * .38, .3, -.2), (s * .38, .72, -.2)], .011, TUBE, smooth=3, sides=8), lathe([(.03, 0), (.032, .01), (.02, .02), (.013, .02)], RUBBER, (s * .38, 0, .2), sides=12)]
        # A wheel with a soft tire
        m += put(flat([lathe([(.1, -.045), (.14, -.05), (.168, -.034), (.175, 0), (.168, .034), (.14, .05), (.1, .045)], "#8b8c88 r0.85", sides=32), lathe([(.03, -.03), (.03, .03), (.1, .044), (.104, 0), (.1, -.044), (.03, -.03)], ALU, sides=24), lathe([(.02, .02), (.02, .045), (0, .046)], IRON, sides=10)]), (s * .46, .175, -.2), (0, 0, 90))
    m += [tube([(-.46, .175, -.2), (.46, .175, -.2)], .011, STEEL, sides=8), box((.78, .012, .42), (0, .7, 0), ALU, .004), box((.76, .012, .4), (0, .29, 0), ALU, .004), tube([(-.1, 1.04, -.28), (.1, 1.04, -.28)], .019, ORANGE, sides=12)]
    m += [tube([(-.38, .8, .2), (.38, .8, .2)], .008, TUBE, sides=8)] + [tube([(s * .38, .7, .2), (s * .38, .8, .2)], .008, TUBE, sides=8) for s in (-1, 1)]
    # A cloth pocket along the front, with flaps, and rolled bags in it
    for k in range(3):
        b = box((.23, .19, .07), ((k - 1) * .245, .33, .185), "moon_canvas #d3d2c4", .02, steps=2)
        modify(b, "SUBSURF", subdivision_type="SIMPLE", levels=2, render_levels=2)
        m += [rumple(b, .008, .06, k), box((.225, .06, .012), ((k - 1) * .245, .47, .222), "moon_canvas #c3c2b3", .005, turn=(6, 0, 0)), lathe([(.007, 0), (.008, .002), (.005, .005), (0, .005)], BRASS, ((k - 1) * .245, .49, .232), FRONT, sides=8)]
    # Tools in clips behind: hammer, scoop, core tubes, a color scale
    m += [tube([(-.3, .32, -.12), (-.3, 1.12, -.16)], .011, ALU, sides=8), box((.12, .03, .03), (-.3, 1.12, -.16), IRON, .004), tube([(-.18, .32, -.12), (-.18, 1.05, -.15)], .01, ALU, sides=8), cut_out([(-.05, 0), (.05, 0), (.04, .11), (-.04, .11)], .03, ALU, (-.18, 1.04, -.155), r=.004)]
    m += [lathe([(.018, 0), (.02, .004), (.02, .34), (.017, .345), (.017, .36), (0, .36)], (WHITE, ORANGE, WHITE, WHITE)[k], (.06 + k * .07, .305, -.12), sides=14) for k in range(4)] + [box((.3, .05, .06), (.165, .5, -.12), DARK, .004)]
    m += [box((.2, .11, .14), (.2, .302, .06), WHITE, .008), pull(.09, (.2, .412, .06), (-90, 0, 0), .025, .005), lathe([(0, 0), (.05, 0), (.05, .1), (.052, .104), (.052, .12), (0, .121)], ALU, (-.14, .302, .05), sides=16), lathe([(0, 0), (.05, 0), (.05, .1), (.052, .104), (.052, .12), (0, .121)], ALU, (-.02, .302, .06), sides=16)]
    return {"Cart": m}, ((1.2, 1.3, 1.8), (0, .55, 0))


def golf():
    """The tee. The club hangs from its hands, which are its origin, 1.1 m down to the ball."""
    m = [box((1.5, .03, 1.5), (0, 0, 0), ALU, .006)] + [box((1.52, .035, .03), (0, .003, s * .745), "moon_enamel #8b8f88", .005) for s in (-1, 1)] + [box((.03, .035, 1.46), (s * .745, .003, 0), "moon_enamel #8b8f88", .005) for s in (-1, 1)]
    turf = box((1.44, .014, 1.44), (0, .028, 0), "moon_canvas #3f7a3a", .003)
    m += [turf, bolt((.7, .036, .7), UPRIGHT, .01), bolt((-.7, .036, .7), UPRIGHT, .01), bolt((.7, .036, -.7), UPRIGHT, .01), bolt((-.7, .036, -.7), UPRIGHT, .01), lathe([(.012, .042), (.012, .058), (.018, .064), (.016, .066), (.01, .06), (0, .058)], ORANGE, (.32, 0, -.1), sides=12)]
    # A rack for clubs, made from pipe
    for z in (.12, -.52):
        m += [tube([(1.02, .01, z), (1.1, .01, z)], .012, TUBE, sides=8), tube([(1.06, 0, z), (1.06, .88, z)], .014, TUBE, sides=8), lathe([(0, 0), (.06, 0), (.062, .008), (.02, .014)], ALU, (1.06, 0, z), sides=16)]
    m += [box((.09, .02, .74), (1.075, .88, -.2), ORANGE, .005)] + [cut_out(rounded(.05, .03, .012), .024, RUBBER, (1.118, .892, z), (0, 90, 0), r=.004) for z in (.0, -.2, -.4)] + [box((.05, .03, .7), (1.09, .05, -.2), "moon_enamel #8b8f88", .005)]
    # A bucket of balls, made from a sample pail
    m += [lathe([(0, .003), (.105, .003), (.11, .01), (.138, .235), (.144, .24), (.146, .25), (.138, .25), (.133, .235), (.105, .014), (0, .012)], STEEL, (1.0, 0, -.78), sides=30), tube([(1.0 - .142, .235, -.78), (1.0 - .13, .3, -.71), (1.0, .33, -.66), (1.0 + .13, .3, -.71), (1.0 + .142, .235, -.78)], .004, STEEL, smooth=5, sides=6), label("tape_f", .03, (1.0, .13, -.78), wrap=.1275)]
    dice = random.Random(2)
    for k in range(17):
        a, r = k * 2.4, .1 * math.sqrt((k % 9 + .3) / 9)
        m.append(lathe([(0, -.036), (.025, -.026), (.036, 0), (.025, .026), (0, .036)], "#efeee6 r0.35", (1.0 + math.cos(a) * r, .2 + .035 * (k // 9), -.78 + math.sin(a) * r), sides=10))
    # The sign: a hatch cover on two poles, painted by hand
    for x in (-1.24, -2.16):
        m += [tube([(x, 0, -.9), (x, 1.6, -.9)], .016, TUBE, sides=8), lathe([(.017, 1.6), (.02, 1.605), (.016, 1.62), (0, 1.625)], ORANGE, (x, 0, -.9), sides=12), tube([(x, .9, -.91), (x, .01, -1.35)], .009, TUBE, sides=6), lathe([(0, 0), (.05, 0), (.05, .008), (0, .01)], ALU, (x, 0, -.9), sides=14), lathe([(0, 0), (.05, 0), (.05, .008), (0, .01)], ALU, (x, 0, -1.35), sides=14)]
    m += [cut_out(rounded(1.0, .74, .07), .02, WHITE, (-1.7, 1.22, -.872), r=.004), cut_out(rounded(1.0, .13, .05), .004, ORANGE, (-1.7, 1.505, -.8595), r=.001)] + [bolt((-1.7 + a * .46, 1.22 + b * .32, -.862), r=.011) for a in (-1, 1) for b in (-1, 0)]
    club = [lathe([(.0, 0), (.0125, .002), (.0135, .01), (.0135, .03), (.012, .12), (.0105, .27), (.009, .275)], RUBBER, (0, .12, 0), (180, 0, 0), sides=12), tube([(0, -.15, 0), (0, -1.0, 0)], .0062, STEEL, sides=8)] + [lathe([(.0064, 0), (.0072, .003), (.0064, .006)], STEEL, (0, -.25 - k * .11, 0), sides=8) for k in range(6)]
    # A sampling scoop where the iron's head would be, bent flat and bolted to the shaft
    club += [box((.028, .11, .022), (0, -1.09, 0), ORANGE, .004), bolt((0, -1.01, .011), r=.005), bolt((0, -1.06, .011), r=.005)]
    blade = [cut_out([(-.02, -.045), (.07, -.05), (.092, -.03), (.09, .03), (.075, .042), (.0, .012), (-.02, .0)], .007, ALU, (0, 0, 0), r=.002), cut_out([(-.02, -.05), (.075, -.05), (.09, -.045), (.075, -.03), (-.02, -.035)], .02, ALU, (0, .0, .008), r=.003)] + [box((.06, .0012, .001), (.035, -.03 + k * .009, -.0038), HOLE) for k in range(5)]
    club += put(blade, (.0, -1.09, 0), (20, 0, 0))
    # A flag, held out by a rod, with the folds it was packed in
    pole = [lathe([(.014, 0), (.014, 1.3), (.0115, 1.305), (.0115, 2.6), (.016, 2.605), (.016, 2.62), (0, 2.625)], CREAM.replace("0.85", "0.5"), sides=10), tube([(0, 2.58, 0), (.7, 2.58, 0)], .006, ALU, sides=6), lathe([(.02, 1.29), (.02, 1.32), (.014, 1.325)], ORANGE, sides=10)]
    cloth = sheet((.68, .42), "moon_canvas #d2571e", parts=(24, 14))
    put([cloth], (.36, 2.36, 0), (90, 0, 0))
    cloth.data.transform(cloth.matrix_world)
    cloth.matrix_world = Matrix.Identity(4)
    bend(cloth, lambda p: Vector((p.x, p.y - .012 * math.sin(p.x * 9), .014 * math.sin(p.x * 17 + p.y * 3) * min(1, (2.58 - p.y) * 5) + .008 * abs(math.sin(p.x * 14)))))
    pole += [modify(cloth, "SOLIDIFY", thickness=.003), lathe([(.165, .004), (.2, .0), (.215, .012), (.205, .028), (.175, .03), (.165, .012)], ALU, sides=30), lathe([(.166, .008), (0, .006)], HOLE, sides=24)]
    return {"Tee": m, "Club": club, "Flag": pole}, ((2.6, 1.7, 3.4), (-.2, .6, -.2))


MODELS = {f.__name__: f for f in (probe, central, seismometer, thumper, cart, golf)}
if __name__ == "__main__":
    main(MODELS, MODELS)
