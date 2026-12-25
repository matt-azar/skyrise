#!/usr/bin/env python3
"""Twelve things that somebody left, each made around the middle of its underside.

  blender-python tools/waiting/models/lost.py [folder for pictures]
"""
from parts import *


def along(path, sizes, finish, sides=10, squash=1.0, caps=True):
    """A soft tube through places, as thick at each as its size says, flattened by `squash`."""
    rings = []
    places = [Vector(p) for p in path]
    for k, (at, size) in enumerate(zip(places, sizes)):
        way = (places[min(k + 1, len(places) - 1)] - places[max(k - 1, 0)]).normalized()
        side = way.cross(Vector((0, 1, 0)))
        side = side.normalized() if side.length > .1 else Vector((1, 0, 0))
        up = side.cross(way).normalized()
        rings.append([tuple(at + side * size * math.cos(a) + up * size * squash * math.sin(a)) for a in (math.tau * i / sides for i in range(sides))])
    return loft(rings, finish, caps, caps, 80)


def umbrella():
    """Rolled and strapped, lying on its side, with a crook of cane."""
    green = "#2c4a48 r0.9"
    rings = []
    for k in range(25):
        t = k / 24
        z = .335 - t * .52
        r = .007 + .026 * math.sin(math.pi * min(t * 1.02, 1) ** .62) * (1 - .25 * t) if k else .005
        if k == 24:
            r = .0085
        pinch = .72 if .5 < t < .56 else 1
        rings.append([(r * pinch * (1 + .2 * math.cos(8 * a + 5.5 * t + .5 * math.sin(a))) * math.cos(a), .034 + r * pinch * (1 + .2 * math.cos(8 * a + 5.5 * t + .5 * math.sin(a))) * math.sin(a), z) for a in (math.tau * i / 40 for i in range(40))])
    made = [loft(rings, green, crease=180)]
    made.append(loft([[(x * 1.09, .034 + (y - .034) * 1.09, .047 + dz) for x, y, _ in rings[13]] for dz in (-.008, .008)], "#223a38 r0.9", False, False))
    made.append(ball(.005, (.0, .034 + .024, .047), CHROME, sides=8, rows=5))
    made.append(lathe([(.0055, 0), (.0055, .03), (.0035, .055), (.003, .06), (0, .061)], CHROME, (0, .034, .33), (90, 0, 0), sides=10))
    made.append(lathe([(.0085, 0), (.0105, .003), (.0105, .02), (.009, .024)], BRASS, (0, .034, -.182), (-90, 0, 0), sides=14))
    crook = [(0, .034, -.2), (0, .034, -.31)] + [(.032 - .032 * math.cos(a), .034, -.31 - .036 * math.sin(a)) for a in (math.pi * k / 10 for k in range(1, 11))] + [(.0645, .034, -.296)]
    made.append(along(crook, [.0085] * len(crook), "#7a4e2c r0.3"))
    made.append(ball(.0092, crook[-1], "#6a4326 r0.3", sides=10, rows=6))
    return made


def glove(color, cuff):
    """A knitted glove that lies flat, with ribs at the wrist. The thumb is to the right, palm down."""
    made = []
    palm = [((.0365), .078), ((.0375), .06), ((.039), .04), ((.043), .015), ((.0445), -.01), ((.0435), -.03), (.0405, -.038)]
    rings = []
    for half, z in palm:
        rings.append([(half * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), .0105 + .0098 * math.copysign(abs(math.sin(a)) ** .85, math.sin(a)), z) for a in (math.tau * i / 28 for i in range(28))])
    made.append(loft(rings, color, crease=180))
    for i, (long, lean) in enumerate(((.056, .16), (.07, .06), (.066, -.05), (.052, -.17))):
        x = -.0325 + i * .0215
        way = Vector((-math.sin(lean), 0, -math.cos(lean)))
        start_ = Vector((x, .0102, -.028))
        path = [start_ + way * long * q + Vector((0, .0025 * math.sin(math.pi * q) - .0015 * q, 0)) for q in (0, .25, .5, .75, .9, .98)]
        made.append(along(path, (.0108, .0106, .0102, .0096, .0075, .003), color, 10, .82))
    path = [Vector((.03, .0102, .03)), Vector((.045, .0105, .012)), Vector((.0575, .0105, -.008)), Vector((.0635, .01, -.026)), Vector((.0645, .0098, -.034))]
    made.append(along(path, (.013, .0128, .0112, .0088, .003), color, 10, .8))
    rib = []
    for z, w in ((.072, .0365), (.079, .0345), (.1, .0335), (.12, .035), (.1265, .0362), (.127, .033)):
        rib.append([((w * math.copysign(abs(math.cos(a)) ** .75, math.cos(a))) * (1 + .018 * math.cos(24 * a)), .0105 + .0102 * math.sin(a) * (1 + .1 * math.cos(24 * a)), z) for a in (math.tau * i / 72 for i in range(72))])
    made.append(loft(rib, cuff, False, True, 180))
    for one in made: # The stitches show as fine lines of a darker wool.
        tint(one, lambda at, c: c * (.9 + .1 * math.sin(at.x * 1500)) * (.95 + .05 * math.sin(at.z * 1300)))
    return made


def key():
    """A brass house key, with teeth, on a loop of string with its card."""
    head = [(.0135 * math.cos(a), .0245 + .0125 * math.sin(a)) for a in (math.tau * k / 24 - math.pi / 2 + .32 for k in range(23))]
    teeth = [(-.0042, .0135), (-.0042, .007), (-.0032, .005), (-.0042, .001), (-.0022, -.003), (-.0038, -.007), (-.0016, -.011), (-.0034, -.015), (-.002, -.019), (-.0034, -.023), (0, -.0275), (.0034, -.024), (.0034, .0135)]
    made = [cut_out((teeth[::-1] + head)[::-1] if False else [*head, *teeth], .0022, BRASS, (0, .0016, 0), (-90, 0, 180), r=.0004, holes=[circle(.0036, 0, .031, 12)])]
    made += [box((.0012, .0004, .034), (s * .0014, .0026, .006), "#7a5f2a r0.32 m0.8") for s in (0, 1)]
    made += [tube([(0, .002, -.031), (.006, .0035, -.04), (.02, .002, -.038), (.032, .002, -.03)], .0008, "#d9cfb6 r0.9", sides=5, smooth=3), tube([(0, .001, -.031), (.004, .001, -.043), (.018, .0014, -.043), (.032, .002, -.03)], .0008, "#d9cfb6 r0.9", sides=5, smooth=3)]
    tag = [(-.026, -.015), (.018, -.015), (.026, -.007), (.026, .007), (.018, .015), (-.026, .015)]
    made += place([cut_out([(-x, y) for x, y in tag][::-1], .0008, "#efe7d0 r0.9", (0, .0008, 0), (-90, 0, 0), holes=[circle(.0022, -.019, 0, 10)]), lathe([(.0042, .001), (.0042, .0018), (.0022, .0018)], "#c9743a r0.9", (-.019, 0, 0), sides=12)], (.05, 0, -.018), (0, -32, 0))
    return made


def violin():
    """A violin's case of black cloth, shaped to what goes in it, with a grip, latches and piping."""
    black = "#24201c r0.9"
    def outline(grow=0.0):
        half = [(0, .392), (.055, .388), (.092, .37), (.113, .335), (.118, .295), (.111, .25), (.094, .21), (.0885, .178), (.094, .14), (.1, .105), (.098, .07), (.084, .035), (.066, 0), (.0555, -.05), (.0535, -.15), (.053, -.28), (.05, -.335), (.038, -.362), (.018, -.374), (0, -.376)]
        pts = [(x + (grow if x > .001 else 0), z) for x, z in half]
        return pts + [(-x, z) for x, z in pts[1:-1]][::-1]
    def level(y, inset):
        mid = Vector((0, 0, .0))
        ring_ = outline()
        out = []
        n = len(ring_)
        for i, (x, z) in enumerate(ring_):
            a, b = Vector((*ring_[i - 1], 0)), Vector((*ring_[(i + 1) % n], 0))
            way = (b - a).normalized()
            normal = Vector((way.y, -way.x, 0))
            if normal.dot(Vector((x, z - max(-.3, min(z, .2)), 0))) < 0:
                normal = -normal
            out.append((x - normal.x * inset, y, z - normal.y * inset))
        return out
    made = [loft([level(0, .006), level(.004, .001), level(.01, 0), level(.052, 0), level(.0535, .002), level(.0555, .002), level(.057, 0), level(.084, 0), level(.094, .004), level(.102, .012), level(.107, .024), level(.109, .036)], black, crease=35)]
    for y in (.0545,):
        around = level(y, -.0012)
        made.append(tube(around + around[:1], .0022, "#6a5236 r0.5", sides=5, caps=False))
    for z in (.26, -.06, .13): # Hinges on one side and latches on the other.
        x = {.26: .1135, -.06: .055, .13: .096}[z]
        made += place([loft([face(.026, .036, .004, 0, 0, .0, 2), face(.026, .036, .004, .003, 0, .0, 2), face(.02, .03, .004, .0045, 0, .0, 2)], BRASS), box((.012, .02, .004), (0, -.012, .004), BRASS, r=.0015, steps=1)], (x + .0015, .055, z), (0, 90 + {.26: 14, -.06: 1, .13: -10}[z], 0))
    made.append(along([(.1, .05, .165), (.114, .051, .162), (.128, .052, .14), (.13, .052, .105), (.128, .052, .07), (.114, .051, .048), (.098, .05, .045)], (.005, .006, .0085, .0095, .0085, .006, .005), "#6a4326 r0.5", 10, 1.1))
    return made


def hat():
    """A felt hat with a pinched crown, a ribbon with a bow and a brim that dips."""
    felt = "#6b5a48 r0.9"
    rings = []
    def crown(r, y, dent=0.0, pinch=0.0):
        out = []
        for a in (math.tau * i / 40 for i in range(40)):
            x, z = math.cos(a) * r * .9, math.sin(a) * r * 1.08
            front = max(0, math.sin(a)) ** 3
            x *= 1 - pinch * front * abs(math.cos(a)) * 2.2
            out.append((x, y - dent * (1 - abs(math.cos(a)) ** 1.5) * 1.0 - .012 * pinch * front, z))
        return out
    brim = []
    for r, lift in ((.1405, 0), (.153, 1), (.1555, 1), (.153, 1), (.13, .6), (.105, .1), (.0935, 0)):
        under = len(brim) < 2
        brim.append([(math.cos(a) * r * .94, .016 + lift * (.012 * abs(math.cos(a)) ** 2 - .010 * max(0, math.sin(a)) ** 2) + (0 if under else .0032 if len(brim) > 2 else .0016) + (.002 if r < .095 else 0), math.sin(a) * r * 1.06) for a in (math.tau * i / 40 for i in range(40))])
    rings = brim + [crown(.0905, .03), crown(.0885, .055), crown(.086, .085, .0, .1), crown(.0825, .108, .002, .16), crown(.077, .121, .007, .18), crown(.067, .1255, .016, .16), crown(.05, .1235, .021, .1), crown(.03, .1195, .02, .05), crown(.012, .1175, .018)]
    made = [loft([[(math.cos(a) * r * .9, y, math.sin(a) * r * 1.08) for a in (math.tau * i / 40 for i in range(40))] for r, y in ((.083, .06), (.085, .0165), (.1385, .0155))] , felt, True, False, 180), loft(rings, felt, False, True, 180)]
    band = loft([crown(r, y) for r, y in ((.0935, .0215), (.0945, .022), (.0932, .0465), (.0915, .047))], "#2a2520 r0.5", False, False, 60)
    made.append(band)
    made += place([box((.03, .02, .004), (0, -.01, .0), "#2a2520 r0.5", r=.0018), box((.007, .023, .006), (0, -.0115, .0008), "#38322b r0.5", r=.0018)], (.0842, .0345, 0), (0, 90, 0))
    return made


def page():
    """One typed page that has been folded in three, and lies as such a page does."""
    paper = sheet((.2, .28), PAPER, parts=(10, 30))
    fold = lambda z: .0085 * abs(((z / .0933) + 1.5) % 1 - .5) * 2
    bend(paper, lambda p: Vector((p.x, .001 + .0075 * (1 - abs(1 - 2 * (((p.z + .14) / .0933) % 1))) * .6 + .004 * (p.x / .1) ** 2, p.z)))
    paper.data.shade_smooth()
    made = [paper]
    dice = 7
    for i in range(27):
        z = -.105 + i * .0078
        x, end = -.075, .075 - (.05 if i % 6 == 5 else .004 * ((i * 5) % 4))
        if i % 6 == 5 and i > 20:
            continue
        while x < end:
            dice = (dice * 1103515245 + 12345) % 2 ** 31
            long = min(.004 + (dice >> 8) % 100 / 100 * .011, end - x)
            y = .0018 + .0075 * (1 - abs(1 - 2 * (((z + .14) / .0933) % 1))) * .6 + .004 * ((x + long / 2) / .1) ** 2
            made.append(box((long, .00012, .0019), (x + long / 2, y, z), "#5a544a r0.9"))
            x += long + .0025
    return made


def lunchbox():
    """A child's tin box with a handle, a latch and a band round it."""
    red = "#a8362b r0.3"
    made = [loft([face(.226, .146, .012, -.05, 0, .08), face(.238, .158, .016, -.0465, 0, .08), face(.238, .158, .016, .0465, 0, .08), face(.226, .146, .012, .05, 0, .08), face(.212, .132, .01, .0488, 0, .08)], red, crease=30)]
    made += [tube([(x, y, z) for x, y in rounded(.2395, .1595, .0165, 0, .08)] + [(rounded(.2395, .1595, .0165, 0, .08)[0][0], rounded(.2395, .1595, .0165, 0, .08)[0][1], z)], .0016, "#d9a441 r0.3", sides=5, caps=False) for z in (-.0425, .0425, .0)]
    made.append(frame(.205, .125, [(0, 0), (.0008, .0012), (.004, .0012), (.005, 0)], "#d9a441 r0.3", (0, .08, .0488)))
    made += [box((.206, .011, .0006), (0, .0745 + dy, .0489), c) for dy, c in ((-.016, "#d9a441 r0.3"), (0, "#efe7d0 r0.3"), (.016, "#3c8482 r0.3"))]
    # A wire handle with a grip, and a latch at the front of the lid.
    made.append(tube([(-.048, .16, 0), (-.05, .176, 0), (-.04, .189, 0), (.04, .189, 0), (.05, .176, 0), (.048, .16, 0)], .0024, CHROME, sides=6, smooth=3))
    made.append(lathe([(.0045, -.034), (.0068, -.031), (.0072, 0), (.0068, .031), (.0045, .034)], BLACK, (0, .189, 0), (0, 0, 90), sides=10))
    made += [box((.014, .004, .01), (s * .048, .158, 0), CHROME, r=.0015, steps=1) for s in (-1, 1)]
    made += [loft([ring(.022, .022, .004, .1592, 0, .012, 2), ring(.022, .022, .004, .1625, 0, .012, 2), ring(.018, .018, .003, .1635, 0, .012, 2)], CHROME), tube([(-.007, .164, .004), (-.007, .166, .02), (.007, .166, .02), (.007, .164, .004)], .0012, CHROME, sides=5)]
    return made


def shoe():
    """A man's lace-up, size nine, worn a little: sole, welt, heel, upper, tongue and laces."""
    leather = "#5a3420 r0.3"
    def print_(grow, y, heel=True):
        # The outline of a foot, from the heel at -z to the toe at +z.
        spine = [(-.142, .012, 0), (-.136, .024, 0), (-.12, .031, 0), (-.09, .0325, .001), (-.05, .029, .003), (-.01, .0295, .004), (.03, .036, .003), (.065, .0415, .001), (.095, .039, -.002), (.12, .03, -.005), (.135, .019, -.007), (.142, .008, -.008)]
        right = [(c + w + grow, y, z * (1 + grow * 4)) for z, w, c in spine]
        left = [(c - w - grow, y, z * (1 + grow * 4)) for z, w, c in spine]
        return right + left[::-1]
    lift = lambda ring_, k: [(x, y + k * max(0, z - .06) ** 2 * 1.4 + k * .0, z) for x, y, z in ring_]
    made = [loft([lift(print_(g, y), 1) for g, y in ((.001, .0085), (.0035, .01), (.0035, .0165), (.002, .0185))], "#1f1b18 r0.5", crease=50)]
    heel = [[p for p in print_(g, y)] for g, y in ((-.001, 0), (.0, .001), (.0015, .0145))]
    def back_only(ring_):
        return [(x if z < -.05 else math.copysign(.029, x), y, min(z, -.055)) for x, y, z in ring_]
    made.append(loft([back_only(r) for r in heel], "#1f1b18 r0.5", crease=50))
    def upper(y, grow, high, tuck=1.0):
        """A ring of the upper: `high` is how far its top follows the line of the shoe."""
        out = []
        for x, _, z in print_(grow, 0):
            t = (z + .142) / .284
            top = .088 - .012 * math.sin(math.pi * min(t / .42, 1)) if t < .42 else .088 - (.088 - .042) * ((t - .42) / .58) ** .8
            if t > .9:
                top = .042 - .018 * ((t - .9) / .1) ** 2
            yy = .0175 + (top - .0175) * high
            pull = 1 - (1 - tuck) * (1 if t > .4 else .25 * t / .4)
            out.append((x * pull, yy, z * (1 - (1 - tuck) * .12)))
        return out
    made.append(loft([lift(upper(0, g, h, k), .7) for g, h, k in ((.0015, .0, 1), (.0025, .1, 1), (.0025, .3, .99), (.001, .5, .96), (-.0015, .7, .86), (-.004, .88, .66), (-.0055, .97, .44), (-.007, 1.0, .3))], leather, False, False, 180))
    # The closed front over the toes, and the dark inside.
    vamp = [lift(upper(0, -.007, 1.0, .3), .7), lift(upper(0, -.007, 1.012, 0), .7)]
    n = len(vamp[0])
    dots, faces = [game(*p) for r in vamp for p in r], []
    for i in range(n):
        z = vamp[0][i][2]
        j = (i + 1) % n
        if z > .012 and vamp[0][j][2] > .012 or (i == 11):
            faces.append((i, j, n + j, n + i))
    mesh = bpy.data.meshes.new("vamp")
    mesh.from_pydata(dots, [], faces)
    top = kit._add("vamp", mesh, leather)
    made.append(top)
    inner = [[(x if z < .05 else x * .3, y, min(z, .06)) for x, y, z in upper(0, -.0085, h, k)] for h, k in ((1.0, .3), (.8, .55), (.35, .8), (.1, .8))]
    made.append(loft([lift(r, .7) for r in inner], "#c9a77c r0.9", False, True, 180))
    # The tongue, the facings and five rows of lace.
    tongue = loft([[(-.014, y, z), (0, y + .004, z), (.014, y, z)] for y, z in ((.099, -.03), (.0935, -.012), (.0855, .01), (.0765, .032), (.0675, .054))], "#6a4028 r0.3", close=False)
    made.append(modify(tongue, "SOLIDIFY", thickness=.003))
    for i in range(5):
        z = -.012 + i * .0135
        y = .0945 - i * .0052
        made.append(tube([(-.0155, y - .003, z), (-.008, y + .003, z + .001), (0, y + .0045, z + .002), (.008, y + .003, z + .003), (.0155, y - .003, z + .004)], .0016, "#1f1b18 r0.9", sides=5, smooth=2))
        made += [lathe([(.0022, 0), (.0022, .0008), (.0011, .0008)], BRASS, (s * .0165, y - .004, z + .002), (0, 0, -35 * s), sides=8) for s in (-1, 1)]
    for s in (-1, 1): # A bow that has come loose.
        made.append(tube([(0, .0985, -.012), (s * .012, .104, -.016), (s * .026, .098, -.008), (s * .031, .085, .004), (s * .034, .07, .012)], .0014, "#1f1b18 r0.9", sides=5, smooth=3))
        made.append(tube([(0, .0985, -.012), (s * .014, .106, -.004), (s * .024, .1, .008), (s * .012, .097, .006), (0, .0985, -.01)], .0014, "#1f1b18 r0.9", sides=5, smooth=3))
    return made


def alarm():
    """A wind-up clock with two bells and a hammer, set for a quarter to seven."""
    teal = "#3c8482 r0.3"
    y = .068
    made = [lathe([(0, -.026), (.046, -.026), (.052, -.0225), (.0545, -.016), (.0545, .018), (.0565, .021), (.0565, .0255), (.0535, .0285), (.0495, .0275), (.0485, .023)], teal, (0, y, 0), (90, 0, 0), sides=36, crease=35)]
    made.append(lathe([(.049, .0225), (0, .0225)], "#efe7d0 r0.5", (0, y, 0), (90, 0, 0), sides=36))
    for i in range(60):
        long, wide = (.007, .0022) if i % 15 == 0 else (.0048, .0014) if i % 5 == 0 else (.0024, .0005)
        made += place([box((wide, long, .0004), (0, .0455 - long, .0228), "#2a2520 r0.5")], (0, y, 0), (0, 0, -6 * i))
    for angle, long, wide in ((-202.5, .024, .0036), (-270, .035, .0026)):
        made += place([cut_out([(-wide / 2, -.006), (wide / 2, -.006), (wide * .75, long * .7), (0, long), (-wide * .75, long * .7)], .0006, "#2a2520 r0.5")], (0, y, .0245), (0, 0, angle))
    made.append(lathe([(.0035, .0225), (.0035, .0262), (0, .0268)], BRASS, (0, y, 0), (90, 0, 0), sides=12))
    for s in (-1, 1):
        bell = [lathe([(.0205, 0), (.0215, .0008), (.0205, .008), (.0165, .0145), (.0085, .0185), (0, .0195)], BRASS, sides=24, crease=60), lathe([(.0035, .018), (.0035, .022), (.002, .0235), (0, .0238)], CHROME, sides=10), lathe([(.0022, -.016), (.0022, .002)], CHROME, sides=8)]
        made += place(bell, (s * .03, y + .0575, 0), (0, 0, -26 * s))
        made += place([lathe([(.0045, 0), (.0048, .003), (.0032, .02), (.0032, .034)], CHROME, sides=10)], (s * .0455, 0, .0), (0, 0, 24 * s))
    made += [tube([(0, y + .05, 0), (0, y + .073, 0)], .0014, CHROME, sides=6), lathe([(.0045, -.0065), (.0045, .0065)], CHROME, (0, y + .074, 0), (0, 0, 90), sides=10)]
    made.append(tube([(-.026, y + .078, 0), (-.022, y + .094, 0), (0, y + .1, 0), (.022, y + .094, 0), (.026, y + .078, 0)], .0022, CHROME, sides=6, smooth=4))
    made += [lathe([(.003, 0), (.003, .008), (.0085, .009), (.0085, .0125), (0, .0125)], BRASS, (x, y - .008, -.026), (-90, 0, 0), sides=12) for x in (-.02, .02)]
    return made


def envelope():
    """A sealed letter with its flap underneath a stamp's corner. No address is on it."""
    made = [loft([ring(.219, .109, .001, 0, steps=1), ring(.22, .11, .001, .0012, steps=1), ring(.219, .109, .001, .0022, steps=1), ring(.19, .08, .001, .0036, steps=1)], "#e6dcc0 r0.9", crease=60)]
    made += [cut_out([(-.0115 + (.0007 if i % 2 else 0), .0) for i in range(1)] + [(.0115, 0), (.0115, .028), (-.0115, .028)], .0004, "#efe7d0 r0.9", (.088, .0032, -.02), (-90, 0, 0)), box((.0185, .0004, .0235), (.088, .0034, -.034), "#a8483a r0.9"), box((.01, .0004, .013), (.088, .0037, -.034), "#efe7d0 r0.9")]
    return made


THINGS = {"umbrella": umbrella, "glove_left": lambda: glove("#7a3a2c r0.9", "#6a3226 r0.9"), "glove_other": lambda: glove("#33517a r0.9", "#2b4568 r0.9"), "key": key, "violin": violin, "hat": hat,
          "page": page, "lunchbox": lunchbox, "shoe": shoe, "clock": alarm, "envelope": envelope}

if __name__ == "__main__":
    folder = pictures()
    if folder:
        start()
        spots = {"umbrella": (-.5, .1), "glove_left": (-.35, .2), "glove_other": (-.2, .2), "key": (-.35, .02), "violin": (.0, -.1), "hat": (.3, -.15), "page": (.55, -.1), "lunchbox": (-.3, -.25), "shoe": (.2, .2), "clock": (.36, .2), "envelope": (.55, .2)}
        for name, make in THINGS.items():
            place(make(), (spots[name][0], 0, spots[name][1]))
        see(folder + "/lost.png", (.1, 1.1, 1.0), (.03, 0, 0), (1200, 800), 38)
        see(folder + "/lost_left.png", (-.35, .5, .65), (-.32, 0, .05), (900, 600), 45)
        see(folder + "/lost_right.png", (.35, .4, .75), (.33, .03, .0), (900, 600), 45)
    for name, make in THINGS.items():
        start()
        export("lost/" + name, {name: make()}, dark=(.025, .45))
