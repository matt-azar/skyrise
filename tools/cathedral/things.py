#!/usr/bin/env python3
"""Sculpts the cathedral's seats, cushions, bread, hives and other small things, with Blender.

  tools/cathedral/things.py [NAME ...]

Each function is one file in art/models/cathedral_things/. The shapes come from tools/library/parts.py, and
tools/blender/kit.py says what to install.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "library"))
from parts import *
import things as library

OUT = "art/models/cathedral_things/"
OAK, DARK, PALE, CLOTH = "cathedral_model_oak #ffffff", "cathedral_model_oak #8f8078", "cathedral_model_oak #ffe9cf", "lib_model_cloth "
COBALT, GOLD, WINE, LINEN = "#3a57a6", "#cdb173", "#7d2c39", "#e2dccb"
RUSH = "lib_model_cloth #b79a5e"


def write(file, nodes, reach=.1, strength=.55):
    for made in nodes.values():
        outward(made)
        shade(made, reach, strength)
    export(OUT + file + ".glb", nodes)


def bench_pads():
    """Pads for benches and seats: what they are called says where they go."""
    library.OUT = OUT
    for name, wide, deep, high, sits, buttons in (("nave_bench", 1.62, .31, .042, 2, False), ("nave_chair", .43, .385, .055, 1, False), ("transept_bench", 1.74, .36, .048, 3, True), ("organ_settle", 1.6, .36, .036, 3, True),
            ("glass_settle", .5, .36, .04, 1, False), ("clerk_chair", .43, .39, .05, 1, False), ("carrel", .37, .265, .04, 1, False),
            ("bells_long", 2.14, .33, .034, 4, True), ("bells_short", 1.14, .33, .034, 2, True)):
        start()
        library.bench_pad("pad_" + name, wide, deep, high, CLOTH + COBALT, CLOTH + GOLD, sits, buttons, True)


def kneeling_pads():
    """Fat pads to kneel on, with two hollows. 0.56 and 0.5 wide."""
    for name, wide, deep, high in (("crypt", .55, .3, .085), ("transept", .5, .3, .115), ("nave", .49, .245, .065)):
        start()
        us = [math.sin((i / 16 - .5) * math.pi * .94) / math.sin(.47 * math.pi) for i in range(17)]
        vs = [math.sin((i / 10 - .5) * math.pi * .94) / math.sin(.47 * math.pi) for i in range(11)]
        def top(u, v):
            full = max(0, (1 - abs(u) ** 9) * (1 - abs(v) ** 7)) ** .5
            y = high * (.45 + .55 * full)
            for s in (-1, 1): # Where knees go
                y -= high * .3 * math.exp(-((u - s * .42) / .24) ** 2 - ((v + .05) / .5) ** 2)
            return [u * wide / 2, y + .003 * noise.noise(Vector((u * 6, v * 4, high * 50))), v * deep / 2]
        made = [surface([[top(u, v) for u in us] for v in reversed(vs)], CLOTH + COBALT, crease=80)]
        ring = [(u, 1) for u in us] + [(1, v) for v in reversed(vs)][1:] + [(u, -1) for u in reversed(us)][1:] + [(-1, v) for v in vs][1:-1]
        def side(u, v, h, out):
            p = top(u, v)
            return [p[0] + (out if u == 1 else -out if u == -1 else 0), p[1] * h, p[2] + (out if v == 1 else -out if v == -1 else 0)]
        made.append(surface([[side(u, v, h, o) for u, v in ring] for h, o in ((0, -.004), (.15, .001), (.55, .006), (1, 0))], CLOTH + COBALT, closed=True, crease=80))
        made.append(tube([side(u, v, 1, .002) for u, v in [*ring, ring[0]]], .0045, CLOTH + GOLD, sides=5, caps=False))
        write("kneeling_pad_" + name, {"Pad": cloudy(made, .16, .08, 3)}, .05, .55)


def hassock():
    """A kneeler stitched with a boat, 0.3 by 0.22 and 0.1 high. Hung is the same standing on its edge, its picture to -Z."""
    nodes = {}
    for hung in (False, True):
        us, vs = [-1, -.95, -.7, .7, .95, 1], [-1, -.93, -.6, .6, .93, 1]
        def top(u, v):
            full = max(0, (1 - u ** 12) * (1 - v ** 10)) ** .5
            return [u * .15, .072 + .026 * full, v * .11]
        made = [surface([[top(u, v) for u in us] for v in reversed(vs)], CLOTH + COBALT, crease=80)]
        ring = [(u, 1) for u in us] + [(1, v) for v in reversed(vs)][1:] + [(u, -1) for u in reversed(us)][1:] + [(-1, v) for v in vs][1:-1]
        side = lambda h, o: [[top(u, v)[0] + (o if u == 1 else -o if u == -1 else 0), h, top(u, v)[2] + (o if v == 1 else -o if v == -1 else 0)] for u, v in ring]
        made.append(surface([side(0, -.006), side(.012, 0), side(.03, .003)], CLOTH + COBALT, closed=True, crease=80))
        made.append(surface([side(.03, .003), side(.042, .0035)], CLOTH + GOLD, closed=True, crease=80))
        made.append(surface([side(.042, .003), side(.072, 0)], CLOTH + COBALT, closed=True, crease=80))
        if not hung: # Its cord, too fine to see on a pew's back
            made.append(tube([side(.072, .001)[i % len(ring)] for i in range(len(ring) + 1)], .003, CLOTH + GOLD, sides=4, caps=False))
        flat = lambda places, color: panel([[x, .0995 if abs(x) < .1 else .098, z] for x, z in places], CLOTH + color)
        made.append(flat([(-.085, .02), (-.05, .055), (.05, .055), (.085, .02), (.045, .03), (-.045, .03)], "#e0cf9c")) # The hull
        made.append(flat([(-.004, .024), (.004, .024), (.004, -.07), (-.004, -.07)], "#e0cf9c"))
        made.append(flat([(.01, .016), (.058, .012), (.01, -.062)], "#e8e2d2"))
        made.append(flat([(-.01, .016), (-.01, -.045), (-.044, .012)], "#e8e2d2"))
        for z in (.07, .08):
            made.append(flat([(-.09, z), (.09, z), (.09, z - .004), (-.09, z - .004)], "#8fa6d6"))
        for thing in made[4 if hung else 5:]: # Facing up
            if thing.data.polygons[0].normal.z < 0:
                thing.data.flip_normals()
        if hung:
            move(made, (0, .11, .05), (90, 180, 0))
        nodes["Hung" if hung else "Hassock"] = made
    write("hassock", nodes, .03, .5)


def three_legs(file, high, color=None, oak=OAK, legs=3, wide=.172):
    """A plain stool that someone turned by hand: a thick seat, three or four splayed legs and a stretcher."""
    wood = high - (.026 if color else 0)
    top = [(0, wood - .042), (wide * .8, wood - .042), (wide * .97, wood - .034), (wide, wood - .02), (wide * .985, wood - .006), (wide * .93, wood)] + ([(0, wood)] if color else [(wide * .8, wood), (wide * .45, wood - .006), (0, wood - .008)])
    made = [lathe(top, oak, sides=26, crease=50)]
    places = []
    for i in range(legs):
        a = math.tau * (i + .3) / legs
        c, s = math.cos(a), math.sin(a)
        made.append(leg([.095 * c, wood - .03, .095 * s], [.17 * c, 0, .17 * s], oak, .0175, 9, ((0, .75), (.05, .9), (.3, 1.05), (.35, .8), (.39, 1.12), (.43, .8), (.7, 1.0), (1, .8))))
        k = .36
        places.append([(.17 - .075 * k) * c, wood * k, (.17 - .075 * k) * s])
    if legs == 3: # One bar between two legs and one from its middle
        a, b_, c = [Vector(p) for p in places]
        made.append(tube([a, b_], .0085, oak, sides=7))
        made.append(tube([(a + b_) / 2, c], .0085, oak, sides=7))
    else:
        made += [tube([places[i], places[(i + 1) % legs]], .0085, oak, sides=7) for i in range(legs)]
    if color:
        made += pad(wide - .012, .034, CLOTH + color, CLOTH + GOLD, (0, wood - .004, 0), 26, [(0, 0)], CLOTH + GOLD, seed=5)
    write(file, {"Stool": made}, .1, .6)


def stools():
    """Stools about the building, by where they stand. The number in each is how high it is to sit on."""
    for file, high, color, oak, legs in (("stool_plain", .478, None, OAK, 3), ("stool_cobalt", .52, COBALT, OAK, 3), ("stool_bench", .605, None, PALE, 4), ("stool_glass", .632, None, DARK, 4), ("stool_wine", .505, WINE, OAK, 4)):
        start()
        three_legs(file, high, color, oak, legs)


def rush_seat(wide_front, wide_back, deep, y, sag=.012):
    """Rushes twisted into cords and woven in from the four corners. Its middle is at 0."""
    made = []
    def edge(t, k): # Around, from the middle (k = 0) out
        corners = [(-wide_front / 2, deep / 2), (wide_front / 2, deep / 2), (wide_back / 2, -deep / 2), (-wide_back / 2, -deep / 2)]
        i = int(t) % 4; f = t - int(t)
        x = corners[i][0] + (corners[(i + 1) % 4][0] - corners[i][0]) * f; z = corners[i][1] + (corners[(i + 1) % 4][1] - corners[i][1]) * f
        return x * k, z * k
    rows, n = [], 11
    for j in range(n * 2 + 1):
        k = 1 - j / (n * 2) * .97
        high = y - sag * (1 - k ** 2) * 1.6 + (.0042 if j % 2 else -.001)
        rows.append([[*(lambda p: (p[0], high, p[1]))(edge(i / 4, k))] for i in range(16)])
    made.append(surface(list(reversed(rows)), RUSH, closed=True, crease=80))
    under = [[[0, y - .03, 0]] * 16, [[p[0], y - .03, p[2]] for p in rows[0]], [[p[0] * 1.02, y - .02, p[2] * 1.02] for p in rows[0]], [[p[0] * 1.02, y - .006, p[2] * 1.02] for p in rows[0]], rows[0]]
    made.append(surface([*under], RUSH, closed=True, crease=80, caps=False))
    for t in made: # Greener here, browner there
        tint(t, lambda p, c: c * (1 + .22 * noise.noise(Vector((p.x / .02, p.z / .02, 3)))) * (.72 if abs(abs(p.x) / (wide_front / 2) - abs(p.z) / (deep / 2)) < .045 and abs(p.x) < wide_front * .49 else 1))
    return made


def ladder_chair(file, oak, shelf=False, light=False):
    """A turned chair with a ladder back and a rush seat 0.465 up, facing +Z. `shelf` is for the next row's hymnal."""
    sides = 7 if light else 10
    made = []
    for s in (-1, 1):
        made.append(leg([s * .19, .47, .162], [s * .19, 0, .162], oak, .018, sides, ((0, .8), (.06, .95), (.3, 1.05), (.52, 1.05), (.55, .85), (.6, 1.1), (.93, 1.05), (.98, .9), (1, .55))))
        back = [[s * .185, 0, -.17], [s * .185, .25, -.172], [s * .185, .46, -.178], [s * .186, .7, -.196], [s * .187, .88, -.216]]
        made.append(tube(back, .017, oak, sides=sides))
        made.append(lathe([(0, 0), (.0145, 0), (.011, .008), (.018, .022), (.019, .034), (.012, .045), (0, .05)], oak, at=(s * .187, .876, -.2155), turn=(-6, 0, 0), sides=sides))
        for y in (.15, .275):
            made.append(tube([[s * .19, y, -.17], [s * .19, y, .16]], .0088, oak, sides=6))
    for y, z in ((.2, .162), (.31, .162), (.2, -.172)):
        made.append(tube([[-.19, y, z], [.19, y, z]], .0088, oak, sides=6))
    for i in range(3):
        y, z = .60 + .115 * i, -.187 - .013 * i
        # Bowed slats with an arched top
        rows = []
        for x in [(-1 + k / 5) * .183 for k in range(11)]:
            t = x / .183
            zz = z - .018 * (1 - t * t)
            low, high_ = y - .004 * (1 - t * t), y + .052 + .02 * (1 - t * t)
            rows.append([[x, low, zz - .004], [x, high_, zz - .009], [x, high_, zz - .001], [x, low, zz + .004]])
        made.append(surface(rows, oak, closed=True, crease=40, caps=True))
    if shelf:
        made += [box((.3, .016, .1), (0, .752, -.262), oak, r=.004, steps=1), box((.3, .05, .01), (0, .764, -.308), oak, r=.003, steps=1)]
        made += [box((.012, .05, .1), (s * .144, .705, -.262), oak, r=.003, steps=1) for s in (-1, 1)]
    made += rush_seat(.41, .37, .36, .458)
    write(file, {"Chair": made}, .1, .6)


def chairs():
    """The transept's rows of chairs, and the same with nothing on its back for the school, the workshops and the roof."""
    ladder_chair("chair_row", OAK, True, True)
    start()
    ladder_chair("chair_oak", OAK)
    start()
    ladder_chair("chair_dark", DARK)


def crust(p, top, seed): # Darker where it caught, dusted with flour above
    dark, mid, pale = Vector(kit._linear("#6e3d1a")), Vector(kit._linear("#a76c34")), Vector(kit._linear("#e6d5b0"))
    n = noise.noise(Vector((p.x / .03 + seed, p.y / .02, p.z / .03))) + .5 * noise.noise(Vector((p.x / .008, p.y / .008 + seed, p.z / .008)))
    c = mid.lerp(dark, max(0, min(1, .45 - p.y / top * .4 + n * .6)))
    return c.lerp(pale, max(0, min(.75, (p.y / top - .72) * 2.2 + n * .7)))


def round_loaf(radius, high, cuts, seed=1, sides=26, raw=False, long=1.0):
    """A loaf with slashes across its top. `cuts` are (x, z, length, degrees), in parts of the radius."""
    rows = []
    rings = [(0, 1), (.1, .997), (.2, .985), (.29, .968), (.38, .94), (.47, .902), (.56, .853), (.65, .785), (.74, .695), (.83, .56), (.91, .4), (.97, .24), (1.0, .12), (.97, .03), (.86, 0), (0, 0)]
    slash = []
    for x, z, l, d in cuts:
        a = math.radians(d); slash.append(((x - l / 2 * math.cos(a), z - l / 2 * math.sin(a)), (x + l / 2 * math.cos(a), z + l / 2 * math.sin(a))))
    for r, y in rings:
        ring = []
        for i in range(sides):
            a = math.tau * i / sides
            wob = 1 + .045 * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, y)))
            x, z = r * wob * math.cos(a), r * wob * math.sin(a)
            groove = max([pleat(x, z, p, q, .05) for p, q in slash] + [0])
            lip = max([pleat(x, z, p, q, .15) for p, q in slash] + [0]) - groove
            ring.append([x * radius * long, high * (y - (.17 if not raw else .05) * groove + .07 * lip) + (.0015 * noise.noise(Vector((x * 9, z * 9, seed))) if y else 0), z * radius])
        rows.append(ring)
    thing = surface(list(reversed(rows)), "#a76c34 r0.85" if not raw else "#dccaa2 r0.9", closed=True, crease=80, caps=False)
    if raw:
        tint(thing, lambda p, c: c * (1 + .08 * noise.noise(p / .02)))
    else:
        pale = Vector(kit._linear("#dcb67c"))
        def color(p, c):
            x, z = p.x / radius / long, p.z / radius
            groove = max([pleat(x, z, a, b, .055) for a, b in slash] + [0]) if p.y > high * .5 else 0
            return crust(p, high, seed).lerp(pale, min(1, groove * 1.3))
        tint(thing, color)
    return thing


def loaves():
    """Bread: Cob with a cross, Farmhouse long and slashed, Bun for the dole, and Dough before baking."""
    cross = [(0, 0, 1.25, 25), (0, 0, 1.25, 115)]
    write("loaves", {"Cob": [round_loaf(.105, .115, cross, 3, 40)], "Farmhouse": [round_loaf(.085, .105, [(-.5, 0, .9, 62), (0, 0, .95, 62), (.5, 0, .9, 62)], 7, 40, long=1.45)],
                     "Bun": [round_loaf(.075, .075, [(0, 0, 1.2, 30)], 5, 24)], "Dough": [round_loaf(.075, .035, [], 9, 18, True)]}, .03, .4)


def skeps():
    """Two straw hives, coiled of rope and bound with split bramble, at x -0.34 and 0.32. They stand at 0."""
    made = []
    for s, (cx, k) in enumerate(((-.34, 1.0), (.32, .88))):
        outline = [(.183, 0), (.192, .05), (.197, .1), (.197, .15), (.19, .2), (.176, .25), (.153, .3), (.12, .342), (.078, .374), (.03, .392)]
        def across(y):
            for (r0, y0), (r1, y1) in zip(outline, outline[1:]):
                if y <= y1: return r0 + (r1 - r0) * (y - y0) / (y1 - y0)
            return .02
        rows, turns, sides = [], 15, 18
        for j in range(turns * 3 + 1): # Each round of the rope bulges.
            y = .39 * j / (turns * 3)
            bulge = (.0, .0075, .0065)[j % 3]
            rows.append([[cx + (across(y) + bulge + .002 * noise.noise(Vector((i, j * .3, s)))) * k * math.cos(math.tau * i / sides), (y + .026 * i / sides * 0) * k, (across(y) + bulge) * k * math.sin(math.tau * i / sides)] for i in range(sides)])
        hive = surface(rows, CLOTH + "#c79c50", closed=True, crease=80)
        def straw(p, c):
            a = math.atan2(p.z, p.x - cx)
            t = (p.y / k / .39 * turns) % 1
            bind = .72 if (a / math.tau * 24 + int(p.y / k / .39 * turns) * .5) % 1 < .25 else 1
            return c * (1 + .2 * noise.noise(Vector((a * 14, p.y / .004, s * 7)))) * bind * (.55 if t < .12 else 1)
        tint(hive, straw)
        made.append(hive)
        made.append(tube([[cx + .028 * k * math.cos(a), .392 * k + .012 * abs(math.sin(a)), .028 * k * math.sin(a)] for a in [math.tau * i / 12 for i in range(13)]], .011 * k, CLOTH + "#a87f3c", sides=7, caps=False))
        made.append(lathe([(0, .385), (.03, .387), (.022, .405), (0, .41)], CLOTH + "#a87f3c", at=(cx, 0, 0), sides=12))
        arch = [(-.042, 0), (.042, 0), (.042, .014), (.034, .03), (.018, .04), (0, .043), (-.018, .04), (-.034, .03), (-.042, .014)] # Where bees go in
        made.append(cut_out(arch, .03, "#17110b r0.95", at=(cx, .001, .186 * k), r=0))
        made.append(tube([[cx + x * 1.08, y * 1.05, .2 * k + .003] for x, y in arch[1:] + arch[:1]], .006, CLOTH + "#b88d45", sides=6, caps=False))
        made.append(box((.2, .012, .15), (cx, -.012, .2), PALE, r=.003))
    write("skeps", {"Skeps": made}, .06, .6)


def crown_cushions():
    """Three cushions for crowns, with tassels, at x -0.52, 0 and 0.52. Each is 0.075 high in the middle."""
    made = []
    for i, (x, color) in enumerate(((-.52, WINE), (0, COBALT), (.52, WINE))):
        made += pillow((.38, .088, .38), CLOTH + color, CLOTH + GOLD, (x, 0, 0), (4, -3, 6)[i], 10, .3, None, i + 31, .14)
        for sx in (-1, 1):
            for sz in (-1, 1): # A knot and its threads
                a = math.radians((4, -3, 6)[i])
                px, pz = sx * .188, sz * .188
                at = (x + px * math.cos(a) + pz * math.sin(a), .0, -px * math.sin(a) + pz * math.cos(a))
                made.append(lathe([(0, .044), (.009, .04), (.011, .034), (.007, .028), (.012, .022), (.015, .002), (0, .003)], CLOTH + GOLD, at=at, sides=9, crease=70))
    write("crown_cushions", {"Cushions": cloudy(made, .12, .07, 5)}, .06, .6)


def cat_cushion():
    """The nave cat's round cushion, warm and hollow, with gray hairs. 0.54 across and 0.12 high."""
    made = pad(.262, .12, CLOTH + COBALT, CLOTH + GOLD, (0, 0, 0), 34, [(0, 0)] + [(.1 * math.cos(math.radians(d)), .1 * math.sin(math.radians(d))) for d in range(20, 380, 72)], None, .42, 6)
    pick = random.Random(3)
    spots = []
    for face in made[0].data.vertices:
        spots.append(face.co.copy())
    for i in range(30):
        v = spots[pick.randrange(len(spots))]
        x, y, z = v.x, v.z, -v.y
        if math.hypot(x, z) > .2 or y < .04: continue
        b = pick.uniform(0, 6.28)
        made.append(tube([[x, y + .001, z], [x + .014 * math.cos(b), y + .004, z + .014 * math.sin(b)], [x + .026 * math.cos(b + .5), y + .003, z + .026 * math.sin(b + .5)]], .0006, "#b9b7b2 r0.9", sides=4, caps=False))
    write("cat_cushion", {"Cushion": cloudy(made, .14, .08, 2)}, .06, .55)


def hammock_things():
    """What is in the hammock: a pillow at the head and a blanket over the feet. The hooks are at 0."""
    made = pillow((.4, .13, .3), CLOTH + COBALT, CLOTH + GOLD, parts=11, boxed=.3, seed=41)
    move(made, (0, 0, 0), (0, 90, 0))
    move(made, (-.74, -.34, 0), (0, 0, -26))
    def lies(x, z): # On the canvas of roof_hammock.gd
        t = x / 1.05
        wide = .42 * (1 - t * t) ** .35 + .02
        s = max(-1.1, min(1.1, z / wide))
        return -.72 * (1 - t * t) - .08 * abs(t) + .22 * s * s * (1 - t * t)
    rows = []
    for j in range(21):
        u = j / 20
        row = []
        for i in range(19):
            v = i / 18 * 2 - 1
            x = -.06 + .86 * u + .03 * noise.noise(Vector((v * 2, 1, 4)))
            z = v * (.3 + .04 * noise.noise(Vector((u * 3, 2, 8))))
            fold = .03 * abs(noise.noise(Vector((u * 5, v * 3, 2)))) + .018 * math.exp(-((u - .06) / .05) ** 2)
            row.append([x, lies(x, z) + .02 + fold, z])
        rows.append(row)
    blanket = surface(list(reversed(rows)), CLOTH + "#8c3038", crease=80)
    if sum(f.normal.z for f in blanket.data.polygons) < 0: blanket.data.flip_normals()
    modify(blanket, "SOLIDIFY", thickness=.008, offset=1)
    paint(blanket, CLOTH + "#8c3038")
    band = Vector(kit._linear("#d9c99c"))
    tint(blanket, lambda p, c: band if .0 < p.x < .03 or .06 < p.x < .075 or .7 < p.x < .73 else c)
    write("hammock_things", {"Bedding": cloudy([*made, blanket], .12, .08, 1)}, .08, .5)


def folded_cope():
    """A cope folded in three, 1.6 wide and 0.66 deep, with its gold bands: the cloth's color comes from the game. Its bottom is at 0."""
    layers = []
    for n, (y, inset) in enumerate(((0, 0), (.026, .012), (.05, .005))):
        rows = []
        for j in range(9):
            v = j / 8 * 2 - 1
            row = []
            for i in range(25):
                u = i / 24 * 2 - 1
                wave = .006 * noise.noise(Vector((u * 5 + n, v * 2, n))) * (1 - abs(v) ** 6)
                row.append([u * (.8 - inset), y + .012 + .012 * (max(0, 1 - v ** 8) ** .5) + wave, v * (.33 - inset)])
            rows.append(row)
        top = surface(list(reversed(rows)), CLOTH + "#ffffff", crease=80)
        edge = rows[0] + [r[-1] for r in rows[1:]] + rows[-1][-2::-1] + [r[0] for r in rows[-2:0:-1]]
        layers += [top, surface([[[p[0], y + .001, p[2]] for p in edge], [[p[0] * 1.004, (p[1] + y) / 2, p[2] * 1.012] for p in edge], edge], CLOTH + "#ffffff", closed=True, crease=80)]
    gold = []
    for x in (-.35, .35):
        lines = [[[x + s * .08, .074 + .0125 * (max(0, 1 - v ** 8) ** .5) + .0045 + .006 * noise.noise(Vector(((x + s * .08) / .8 * 5 + 2, v * 2, 2))) * (1 - abs(v) ** 6), v * .3265] for s in (-1, -.8, 0, .8, 1)] for v in [1 - k / 5 for k in range(11)]]
        gold.append(surface(lines, CLOTH + "#c79f45", crease=80))
        tint(gold[-1], lambda p, c: c * (1.25 if abs(abs(p.x) - .35) > .06 or (p.z / .06) % 1 < .3 else .8))
        gold.append(surface([lines[0], [[p[0], .004, p[2] + .012] for p in lines[0]]], CLOTH + "#c79f45", crease=80))
    write("folded_cope", {"Cloth": layers, "Bands": gold}, .03, .5)


def linen():
    """Five altar cloths folded and piled up, 0.42 by 0.3, a red stitch at each corner. 0.07 high."""
    made = []
    pick = random.Random(4)
    y = 0
    for i in range(5):
        w, d, t = .41 - pick.uniform(0, .02), .29 - pick.uniform(0, .02), .0135
        one = [box((w, t * .5, d), (0, 0, 0), CLOTH + ("#e9e4d6" if i % 2 else LINEN), r=.003, steps=1), box((w - .006, t * .5, d - .004), (.002, t * .5, -.002), CLOTH + ("#e9e4d6" if i % 2 else LINEN), r=.003, steps=1)]
        one.append(tube([[-w / 2 + .01, t * .5, d / 2 - .001], [w / 2 - .01, t * .5, d / 2 - .001]], .003, CLOTH + "#d5cfbd", sides=6))
        made += move(one, (pick.uniform(-.006, .006), y, pick.uniform(-.006, .006)), (0, pick.uniform(-3, 3), 0))
        y += t + .0006
    for a, b_ in ((-.01, 0), (0, -.01)):
        made.append(box((.004 + abs(b_) * 1.6, .001, .004 + abs(a) * 1.6), (.16, y, .1), CLOTH + "#a52f35"))
    write("linen", {"Linen": made}, .02, .5)


def sack():
    """A sack of flour lying on its side along X, tied at the end. 0.5 long, 0.2 high."""
    rows = []
    for j, (x, r) in enumerate(((-.25, .02), (-.245, .07), (-.22, .1), (-.15, .118), (-.05, .122), (.05, .118), (.13, .1), (.175, .062), (.19, .03), (.2, .022), (.215, .034), (.245, .052), (.25, .05))):
        ring = []
        for i in range(22):
            a = math.tau * i / 22
            gather = 1 + (.16 * math.cos(a * 8) if x > .1 else .03 * math.cos(a * 5 + x * 20)) + .1 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, x * 8)))
            z, y = r * 1.12 * gather * math.cos(a), .1 + r * .82 * gather * math.sin(a)
            ring.append([x, max(0, y if x < .17 else y - .02), z])
        rows.append(ring)
    made = [surface(rows, CLOTH + "#cfc09c", closed=True, crease=80, caps=True)]
    made.append(tube([[.193, .08 + .028 * math.sin(a), .032 * math.cos(a)] for a in [math.tau * i / 12 for i in range(13)]], .005, "#8d7448 r0.95", sides=6, caps=False))
    stripe = Vector(kit._linear("#5a6f9e"))
    tint(made[0], lambda p, c: stripe if abs(p.x + .06) < .006 or abs(p.x + .035) < .003 or abs(p.x + .085) < .003 else c * (1 + .14 * noise.noise(p / .04)))
    write("sack", {"Sack": made}, .05, .6)


def kettle_blue():
    """The library's kettle in cobalt enamel."""
    library.OUT = OUT
    library.kettle("#1f3f94 r0.25", "kettle_blue")


def crate(w, h, d, x, y, z, color, turn, seed):
    """A packing case of boards nailed to battens."""
    wood = "cathedral_model_deal "
    pick = random.Random(seed)
    shade_ = lambda: wood + "#%02x%02x%02x" % tuple(max(0, min(255, round(int(color[i:i + 2], 16) * k))) for k in [pick.uniform(.84, 1.08)] for i in (1, 3, 5))
    made = [box((w - .06, h - .04, d - .06), (0, .02, 0), wood + "#2a2019")]
    rows = max(3, round(h / .15)); each = h / rows
    for i in range(rows):
        for s in (-1, 1):
            made.append(box((w - .036 - pick.uniform(0, .006), each - .006, .018), (pick.uniform(-.002, .002), i * each + .003, s * (d / 2 - .029)), shade_(), r=0))
            made.append(box((.018, each - .006, d - .05), (s * (w / 2 - .029), i * each + .003, 0), shade_(), r=0))
    lids = max(3, round(d / .16)); deep = (d - .01) / lids
    for i in range(lids):
        made.append(box((w - .012 - pick.uniform(0, .008), .018, deep - .006), (0, h - .02 + pick.uniform(0, .0015), -d / 2 + .005 + (i + .5) * deep), shade_()))
    for sx in (-1, 1):
        for sz in (-1, 1):
            made.append(box((.085, h - .022, .02), (sx * (w / 2 - .05), 0, sz * (d / 2 - .01)), shade_(), r=.003, steps=1))
            made.append(box((.02, h - .022, .08), (sx * (w / 2 - .01), 0, sz * (d / 2 - .064)), shade_(), r=.003, steps=1))
    spots = [((sx * (w / 2 - .05) + o * .02, (i + .5) * each, sz * d / 2), (0, 0, sz)) for sx in (-1, 1) for sz in (-1, 1) for i in range(rows) for o in ((-1) ** i,)]
    spots += [((sx * w / 2, (i + .5) * each, sz * (d / 2 - .064)), (sx, 0, 0)) for sx in (-1, 1) for sz in (-1, 1) for i in range(rows)]
    spots += [((sx * (w / 2 - .06), h - .001, -d / 2 + (i + .5) * deep), (0, 1, 0)) for sx in (-1, 1) for i in range(lids)]
    made.append(nails(spots, wood + "#1c1a1a", .006, 5))
    return move(made, (x, y, z), (0, turn, 0))


DEALS = ("#c9a67a", "#ab8a62", "#d8b88c")


def crates():
    """The crypt's stacks of packing cases and the one to sit on. The numbers are those that cathedral_crypt.py gives as solid."""
    stacks = {"A": ((1.2, .7, .8, -.62, 0, 0, 0, 0), (1.1, .62, .74, .66, 0, .03, 1, 3), (1.15, .66, .76, -.56, .7, -.02, 2, -3), (.8, .55, .66, .56, .62, 0, 0, 6), (.74, .5, .6, -.5, 1.36, 0, 1, 5)),
              "B": ((1.3, .8, .8, 0, 0, 0, 1, 0), (1.0, .6, .7, -.1, .8, 0, 0, 4), (.7, .5, .6, .1, 1.4, 0, 2, -7)),
              "C": ((.95, .62, .7, -.5, 0, 0, 2, 2), (1.0, .7, .74, .55, 0, 0, 0, 0), (1.05, .6, .7, .0, .7, 0, 1, -4)), "Seat": ((.6, .45, .5, 0, 0, 0, 2, 0),),
              "Pipes": ((.96, .6, .71, 0, 0, 0, 1, 0), (.81, .5, .61, .06, .6, .02, 0, 6), (.76, .75, .71, -.95, 0, .05, 1, -4))}
    write("crates", {name: [t for i, (w, h, d, x, y, z, c, turn) in enumerate(cases) for t in crate(w, h, d, x, y, z, DEALS[c], turn, i * 7 + len(name) + ord(name[0]))] for name, cases in stacks.items()}, .08, .6)


def honesty():
    """Dried honesty and grasses in a stone jar: papery seed cases like coins, on thin branching stems. 0.58 high."""
    pick = random.Random(14)
    made = [lathe([(0, 0), (.046, 0), (.05, .004), (.068, .035), (.079, .075), (.08, .11), (.07, .15), (.052, .176), (.05, .188), (.056, .198), (.053, .202), (.046, .196), (.043, .17), (0, .168)], "#8f8778 r0.8", sides=20, crease=60)]
    tint(made[0], lambda p, c: c * (1 + .12 * noise.noise(p / .03)) * (.8 if .1 < p.y < .112 or .118 < p.y < .121 else 1))
    def coin(at, face, size, color):
        at, face = Vector(at), Vector(face).normalized()
        a = face.orthogonal().normalized(); c = face.cross(a)
        rim = [at + a * math.cos(math.tau * k / 9) * size + c * math.sin(math.tau * k / 9) * size * 1.25 for k in range(9)]
        mesh = bpy.data.meshes.new("coin")
        mesh.from_pydata([tuple(game(*q)) for q in [*rim, at + face * .0022, at - face * .0022]], [], [[k, (k + 1) % 9, 9] for k in range(9)] + [[(k + 1) % 9, k, 10] for k in range(9)])
        made.append(kit._add("coin", mesh, color))
    for i in range(12):
        a, out = i * 2.4 + pick.uniform(-.3, .3), .05 + .018 * (i % 5)
        tall = .44 + .035 * (i % 4)
        stem = lambda t: Vector((math.cos(a) * out * (.12 + 1.5 * t * t), .17 + (tall - .17) * t, math.sin(a) * out * (.12 + 1.5 * t * t)))
        made.append(tube([stem(t) for t in (0, .35, .7, 1)], .0013, "#8a8052 r0.9", sides=4, caps=False))
        if i % 4 == 3: # A plume of grass
            for k in range(9):
                p = stem(.72 + .034 * k); b_ = k * 2.4
                made.append(lathe([(0, 0), (.0034, .008), (.003, .02), (0, .036)], "#bfa56c r0.9", at=p, turn=(math.sin(b_) * 24, 0, -math.cos(b_) * 24), sides=5))
            continue
        for k in range(7):
            t = .56 + .07 * k
            p, b_ = stem(t), k * 2.2 + i
            q = p + Vector((math.cos(b_), .55, math.sin(b_))) * (.034 - .003 * k)
            made.append(tube([p, q], .0008, "#8a8052 r0.9", sides=3, caps=False))
            coin(q + Vector((0, .013, 0)), (math.cos(b_ + 1.3), pick.uniform(-.3, .3), math.sin(b_ + 1.3)), pick.uniform(.0115, .0155), pick.choice(("#e4dcc4 r0.5", "#d9d0b4 r0.5", "#ece6d6 r0.5", "#c9b8b4 r0.5")))
    write("honesty", {"Honesty": made}, .05, .5)


def mop():
    """A string mop leaning over an iron bucket of gray water. The bucket is at z 0.2 and the mop at x 0.3."""
    tin = "#6c6d6c r0.45 m0.7"
    made = [lathe([(0, .012), (.1, .012), (.102, 0), (.108, 0), (.111, .012), (.122, .09), (.1255, .095), (.1245, .102), (.139, .225), (.144, .23), (.146, .238), (.142, .244), (.136, .24), (.105, .02), (0, .018)], tin, sides=26, crease=40, at=(0, 0, .2)),
            lathe([(0, .172), (.129, .17), (.13, .165)], "#20282a r0.08", at=(0, 0, .2), sides=26)]
    for s in (-1, 1):
        made.append(box((.006, .035, .024), (s * .14, .205, .2), tin, r=.002, steps=1))
    made.append(tube([[-.142, .23, .2], [-.13, .31, .215], [-.08, .385, .235], [0, .41, .24], [.08, .385, .235], [.13, .31, .215], [.142, .23, .2]], .0036, "#3a3b3c r0.5 m0.7", sides=7, smooth=3))
    made.append(tube([[.3, .1, .14], [.3, 1.45, .0]], .0135, "#a98557 r0.6", sides=9))
    made.append(lathe([(0, .0), (.02, 0), (.026, .02), (.022, .07), (.015, .08), (0, .08)], tin, at=(.3, .1, .14), turn=(-6, 0, 0), sides=12))
    pick = random.Random(2)
    for i in range(46): # Cotton cords, fanned over the floor
        a = math.tau * i / 46 * 5
        far = pick.uniform(.09, .16)
        c, s_ = math.cos(a), math.sin(a)
        made.append(tube([[.3 + .012 * c, .13, .137 + .012 * s_], [.3 + .045 * c, .105 + pick.uniform(0, .02), .14 + .045 * s_], [.3 + far * .7 * c, .035 + pick.uniform(0, .025), .14 + far * .6 * s_], [.3 + far * c, .008, .14 + far * .8 * s_]], pick.uniform(.0045, .006), CLOTH + pick.choice(("#cfc7b4", "#bdb5a2", "#d9d2c0")), sides=5))
    write("mop", {"Mop": made}, .05, .6)


def rubble():
    """Four broken stones, about 0.98 by 0.45."""
    made = []
    pick = random.Random(12)
    for (w, h, d), at, turn in (((.36, .2, .3), (-.3, 0, 0), (0, 20, 0)), ((.28, .24, .24), (.08, 0, .1), (0, -30, 4)), ((.22, .14, .2), (.35, 0, -.06), (0, 50, 0)), ((.26, .16, .2), (-.12, .195, .02), (5, 70, 3)), ((.07, .05, .06), (.24, 0, .19), (0, 10, 0)), ((.05, .035, .05), (-.06, 0, .21), (0, 40, 0))):
        grid = bmesh.new()
        for i in range(30 if w > .1 else 11): # Points near a block's corners and faces, and what fits round them
            p = [pick.choice((-1, 1)) * pick.uniform(.55, 1) if pick.random() < .8 else pick.uniform(-1, 1) for _ in range(3)]
            grid.verts.new(game(p[0] * w / 2, (p[1] + 1) * h / 2 if p[1] > -.5 else 0, p[2] * d / 2))
        hull = bmesh.ops.convex_hull(grid, input=grid.verts)
        bmesh.ops.delete(grid, geom=[v for v in hull["geom_interior"] if isinstance(v, bmesh.types.BMVert)], context="VERTS")
        mesh = bpy.data.meshes.new("stone")
        grid.to_mesh(mesh)
        grid.free()
        stone = kit._add("stone", mesh, "cathedral_carved_loose", smooth=False)
        bevel(stone, .006, 1, 25)
        made += move([stone], at, turn)
    write("rubble", {"Rubble": made}, .05, .5)


def main():
    known = {k: v for k, v in globals().items() if callable(v) and getattr(v, "__module__", "") == "__main__" and v.__doc__ and k not in ("crate", "three_legs", "rush_seat", "ladder_chair", "round_loaf")}
    for name in sys.argv[1:] or known:
        start()
        known[name]()


if __name__ == "__main__":
    main()
