#!/usr/bin/env python3
"""Small things children leave behind, as big as SchoolThings expects them, and the coats in the lost and found.

  blender-python tools/school/models/things.py [picture.png]

Each stands or lies at the origin. SchoolThings adds the pictures on the lunchbox, the book and the pass.
"""
from parts import *

T90 = (90, 0, 0)
RED, WOOL = "#b23a2c r0.9", "#efe6d0"


def lunchbox():
    made = [box((.23, .168, .098), (0, .002, 0), "#b23a2c r0.3", r=.016, steps=3)]
    made.append(tube([(sx * (.115 - o), y, 0) for sx, o, y in ((-1, .016, .0018), (1, .016, .0018), (1, 0, .02), (1, 0, .152), (1, .016, .1702), (-1, .016, .1702), (-1, 0, .152), (-1, 0, .02), (-1, .016, .0018))], .0022, CHROME, sides=6, smooth=0, caps=False))
    for s in (-1, 1):
        made += [box((.02, .03, .003), (s * .07, .142, .0492), CHROME, r=.001, steps=1), box((.014, .012, .004), (s * .07, .147, .0512), CHROME, r=.0015, steps=1), box((.022, .008, .024), (s * .052, .168, 0), CHROME, r=.002, steps=1)]
    made.append(tube([(-.052, .172, 0), (-.052, .192, 0), (-.036, .203, 0), (.036, .203, 0), (.052, .192, 0), (.052, .172, 0)], .0052, BLACK, sides=8, smooth=3))
    made.append(frame_round(.186, .128, .085, .0485, [(0, 0), (.0015, .0014), (.004, .0014), (.0055, 0)], "#b23a2c r0.3"))
    return shade(made, .03, .4, 14, plain=[made[0]])


def mirror():
    made = [cut_out(rounded(.13, .17, .02, 0, .085), .0085, "#d98aa0 r0.3", r=.002), cut_out(rounded(.106, .146, .01, 0, .085), .001, "#dfe6e8 r0.03 m1", (0, 0, .0043))]
    made.append(frame_round(.112, .152, .085, .0043, [(0, 0), (.001, .0016), (.003, .0016), (.0045, 0)], "#d98aa0 r0.3"))
    return made


def crumple(size, folds, seed, color, sharp=1.0):
    """A sheet of paper crushed to a ball."""
    grid = bmesh.new()
    bmesh.ops.create_icosphere(grid, subdivisions=3, radius=.5)
    mesh = bpy.data.meshes.new("paper")
    grid.to_mesh(mesh)
    grid.free()
    thing = kit._add("paper", mesh, color, smooth=False)
    for v in mesh.vertices:
        p = v.co.normalized()
        # Distances to a few planes give flat facets and hard folds.
        cell = noise.voronoi(p * folds + Vector((seed, 0, 0)))[0]
        v.co = p * (.30 + .24 * cell[0] + .10 * (cell[1] - cell[0])) * sharp
    spans = [max(v.co[k] for v in mesh.vertices) - min(v.co[k] for v in mesh.vertices) for k in range(3)]
    low = min(v.co.z / spans[2] * size[1] for v in mesh.vertices)
    for v in mesh.vertices:
        v.co = Vector((v.co.x / spans[0] * size[0], v.co.y / spans[1] * size[2], v.co.z / spans[2] * size[1] - low))
    mesh.update()
    return thing


def nest():
    """Shreds of paper, wound in a ring by something small."""
    made = []
    for i in range(58):
        a = i * 2.399
        r = .055 + .035 * ((i * 7) % 5) / 5
        y = .006 + (i % 7) * .0075
        long, wide = .05 + .03 * ((i * 3) % 4) / 4, .0065 + .002 * (i % 3)
        rows = []
        for k in range(5):
            t = a + (k - 2) * long / 4 / r
            out = r * (1 + .12 * math.sin(i * 1.7 + k * 1.3))
            lift = y + .006 * math.sin(i * 2.3 + k * 1.9)
            tilt = .6 * math.sin(i * 1.1 + k * .5)
            rows.append([(math.cos(t) * (out + s * wide * math.cos(tilt)), lift + s * wide * math.sin(tilt), math.sin(t) * (out + s * wide * math.cos(tilt))) for s in (-.5, .5)])
        strip = skin(rows, "#ece6d2 r0.9" if i % 3 else "#cfd6dc r0.9", (0, 1, 0))
        made.append(modify(strip, "SOLIDIFY", thickness=.0005))
    return shade(made, .02, .6, 14)


def shoe(s, big):
    """A canvas sneaker, lofted from its heel to its toe."""
    stations = [(-.116, .02, .058), (-.112, .029, .066), (-.095, .0335, .073), (-.06, .034, .072), (-.03, .0325, .066), (.0, .0345, .058), (.03, .0385, .052), (.06, .0405, .046), (.09, .036, .038), (.11, .0245, .03), (.1175, .01, .022)]
    upper = []
    for z, w, h in stations:
        row = []
        for i in range(9):
            a = math.pi * i / 8
            row.append((-math.cos(a) * w * (1 if abs(math.cos(a)) > .5 else .96), .016 + (h - .016) * math.sin(a) ** .72, z))
        upper.append(row)
    body = skin(upper, "#3a5f86 r0.9", (0, 1, 0))
    # The opening: points near the ankle sink in.
    bend(body, lambda p: Vector((p.x, p.y - max(0, 1 - math.hypot(p.x / .024, (p.z + .066) / .04)) * .05, p.z)))
    sole = []
    for y, o in ((0, -.003), (.002, 0), (.016, .0015), (.019, 0), (.02, -.004)):
        path = [(w + .003 + o, z) for z, w, _ in stations]
        path = [(x, z * (1 + (o + .003) * 6)) for x, z in path]
        sole.append([(x, y, z) for x, z in path] + [(-x, y, z) for x, z in path[::-1]])
    made = [body, loft(sole, "#efeadb r0.5", low=True, crease=50)]
    toe = skin([[(x * 1.03, y * 1.0 + .0008, z + .0008) for x, y, z in row] for row in upper[7:]], "#efeadb r0.5", (0, 1, .5))
    tongue = skin([[(-.013, .05 + .025 * t + .0, .012 - .055 * t), (0, .056 + .028 * t, .012 - .055 * t), (.013, .05 + .025 * t, .012 - .055 * t)] for t in (0, .5, 1, 1.25)], "#e6e0cf r0.9", (0, 1, .4))
    made += [toe, modify(tongue, "SOLIDIFY", thickness=.003)]
    for i in range(5): # Laces, crossed, and a bow.
        z = .036 - i * .0125
        y = .0545 + i * .0048
        made.append(tube([(-.0165, y - .004, z), (0, y + .002, z - .003), (.0165, y - .004, z - .006)], .0021, "#efeadb r0.9", sides=5, smooth=2))
        made += [lathe([(.0028, 0), (.0024, .001), (.0012, .0004)], CHROME, (e * .0205, y - .0045, z - .003), (0, 0, -e * 42), sides=8) for e in (-1, 1)]
    for e in (-1, 1):
        made += [tube([(0, .077, -.02), (e * .02, .082, -.012), (e * .034, .07, -.004), (e * .022, .073, -.016), (0, .077, -.02)], .0019, "#efeadb r0.9", sides=5, smooth=3), tube([(0, .077, -.02), (e * .012, .072, .004), (e * .026, .058, .018)], .0017, "#efeadb r0.9", sides=5, smooth=3)]
    made.append(box((.0018, .028, .016), (0, .034, -.1175), "#efeadb r0.9", r=.0008, steps=1))
    for one in made:
        one.data.transform(Matrix.Scale(big, 4))
    return move(made, (s * .055, 0, 0), (0, s * 7, 0))


def apple():
    flesh = lathe([(0, .012), (.006, .006), (.014, .0015), (.021, .002), (.031, .013), (.0365, .03), (.0375, .043), (.034, .056), (.025, .0645), (.015, .0655), (.007, .0615), (0, .0555)], "#a8322a r0.3", sides=24, crease=180)
    bite = [Vector((.0, .04, .047)), Vector((.017, .046, .043)), Vector((-.015, .035, .044))]
    modify(flesh, "SUBSURF", levels=1)

    def bitten(p):
        for c in bite:
            away = p - c
            if away.length < .021:
                p = c + away.normalized() * .021
        return p
    before = [v.co.copy() for v in flesh.data.vertices]
    bend(flesh, bitten)
    moved = {i for i, v in enumerate(flesh.data.vertices) if (v.co - before[i]).length > 1e-5}
    layer = flesh.data.color_attributes["Color"]
    pale, brown = kit._linear("#e8d3a0"), kit._linear("#c79a5c")
    for corner in flesh.data.loops:
        p = flesh.data.vertices[corner.vertex_index].co
        if corner.vertex_index in moved:
            c = Vector(pale).lerp(Vector(brown), .5 + .5 * noise.noise(p * 120))
        else:
            t = max(0, noise.noise(Vector((p.x * 40, p.y * 40, p.z * 12))) + .15)
            c = Vector(kit._linear("#a8322a")).lerp(Vector(kit._linear("#c98a3a")), min(1, t * 1.2 + max(0, (p.z - .055) * 30)))
        layer.data[corner.index].color = (*c, 1)
    flesh.data.set_sharp_from_angle(angle=math.radians(60))
    stem = tube([(0, .057, 0), (.001, .068, 0), (.006, .081, .001)], .0015, "#4a3320 r0.9", sides=6, smooth=2)
    leaf = skin([[(.006 + .012 * t, .075 + .006 * math.sin(t * 2.4), (s * .0055 * math.sin(math.pi * min(1, t * .5 + .05)))) for s in (-1, 0, 1)] for t in (0, .5, 1, 1.5, 1.9)], "#5d7a3a r0.5", (0, 1, 0))
    return [flesh, stem]


def mitten(side):
    """Knitted: ribs around the cuff and rows of stitches over the hand."""
    outline = [(-.036, .034), (-.04, .0), (-.042, -.03), (-.037, -.055), (-.022, -.072), (0, -.078), (.022, -.072), (.037, -.055), (.042, -.03), (.04, .0), (.036, .034)]
    hand = loft([[(x * k, y, z * (k if z < 0 else 1)) for x, z in outline] for y, k in ((.0, .86), (.004, .97), (.011, 1), (.018, .97), (.022, .86))], "#ffffff", low=True, high=True, crease=180)
    thumb = loft([ring(.017, .038, .008, .003), ring(.025, .05, .012, .007), ring(.025, .05, .012, .014), ring(.017, .038, .008, .019)], "#ffffff", low=True, high=True, crease=180)
    move([thumb], (-side * .047, 0, -.008), (0, side * 32, 0))
    for thing in (hand, thumb):
        modify(thing, "SUBSURF", levels=1)
        rumple(thing, .0022, .02, 4)
        cloth(thing, "#b23a2c")
    cuff = []
    n = 44
    for y, k in ((.032, .92), (.034, 1.0), (.05, 1.02), (.072, 1.0), (.078, .95), (.079, .8)):
        cuff.append([(math.cos(math.tau * i / n) * .036 * k * (1 + (.035 if i % 2 else -.02)), .0125 + math.sin(math.tau * i / n) * .012 * k * (1 + (.09 if i % 2 else -.05)), y) for i in range(n)])
    band = cloth(loft(cuff, "#ffffff", low=True, high=True, crease=70), WOOL)
    return shade([hand, thumb, band], .02, .5, 14)


def umbrella():
    n = 32
    rows = []
    for y, r, deep in ((.028, .0035, 0), (.05, .008, .1), (.12, .019, .3), (.2, .027, .4), (.29, .032, .42), (.36, .03, .35), (.405, .021, .2), (.424, .0095, .05), (.428, .006, 0)):
        rows.append([(math.cos(a := math.tau * i / n + y * 2.6) * r * (1 + deep * (.5 if i % 4 == 0 else -.35 if i % 4 == 2 else .05)), y, math.sin(a) * r * (1 + deep * (.5 if i % 4 == 0 else -.35 if i % 4 == 2 else .05))) for i in range(n)])
    made = [loft(rows, "#e0b040 r0.3", crease=50)]
    made += [lathe([(0, 0), (.0025, .002), (.0035, .03)], CHROME, sides=8), tube([(0, .42, 0), (0, .455, 0)], .0045, CHROME, sides=8)]
    made += [tube([(0, .45, 0), (0, .52, 0), (.004, .541, 0), (.026, .552, 0), (.048, .541, 0), (.053, .52, 0), (.051, .508, 0)], .0068, WOOD_, sides=9, smooth=3), lathe([(.0075, -.004), (.0085, 0), (.0075, .004)], BRASS, (0, .456, 0), sides=10)]
    made += [lathe([(.031, -.007), (.033, -.007), (.033, .007), (.031, .007)], "#c89a34 r0.5", (0, .24, 0), sides=16), lathe([(.006, 0), (.0045, .002), (0, .0026)], CHROME, (0, .24, .033), T90, sides=10)]
    return shade(made, .015, .6, 14)


WOOD_ = "#5a3a22 r0.3"


def book():
    made = []
    for y in (.0, .0245):
        made.append(cut_out(rounded(.18, .22, .003, 0, 0, 2), .0026, "#3f6555 r0.5", (0, y + .0013, 0), (-90, 0, 0), r=.0006))
    arc = [(-.088, .0003), (-.0925, .003), (-.0945, .0135), (-.0925, .024), (-.088, .0268)]
    spine = skin([[(x, y, z) for x, y in arc] for z in (-.11, .11)], "#3f6555 r0.5", (-1, 0, 0))
    made.append(spine)
    made += [skin([[(x * 1.012 - .0004, y, z) for x, y in arc] for z in (z0, z0 + .003)], "#c9b98a r0.5", (-1, 0, 0)) for z0 in (-.08, -.074, .071, .077)]
    pages = box((.17, .0216, .212), (-.0015, .0028, 0), "#efe8d6 r0.9")
    made.append(pages)
    made += [box((.1702, .0003, .2122), (-.0015, .0045 + i * .0022, 0), "#d8cfb8 r0.9") for i in range(9)]
    return shade(made, .02, .4, 12)


def jar():
    glass = [lathe([(0, 0), (.038, 0), (.042, .003), (.0425, .008), (.0425, .092), (.04, .102), (.0365, .108), (.0365, .124)], "#cfe0dc r0.05 a0.25", sides=28)]
    lid = [lathe([(.0385, .112), (.0395, .113), (.0395, .126), (.0375, .1285), (.032, .1285), (.0305, .1275), (0, .1275)], "#c8b04a r0.3 m0.9", sides=32)]
    lid += [lathe([(.0025, 0), (0, .0002)], DARK, (math.cos(a) * r, .1277, math.sin(a) * r), sides=6) for r, n in ((0, 1), (.014, 5), (.024, 7)) for a in (math.tau * i / n for i in range(n))]
    inside = [tube([(-.022, .004, 0), (-.004, .05, .006), (.008, .072, .004), (.026, .1, 0)], .0028, "#6b4a2c r0.9", sides=6, smooth=3), tube([(-.002, .055, .006), (-.014, .074, .012), (-.018, .09, .01)], .0017, "#6b4a2c r0.9", sides=5, smooth=2)]
    for i, (x, y, z, t) in enumerate(((-.016, .088, .01, 40), (-.02, .078, .016, 160), (.02, .092, .006, -30))):
        leaf_ = skin([[(s * .0065 * math.sin(math.pi * (k + .4) / 4.6), .002 * math.sin(k * 1.3), .02 * k / 4) for s in (-1, 0, 1)] for k in range(5)], "#7d8a4a r0.9", (0, 1, 0))
        inside += move([modify(leaf_, "SOLIDIFY", thickness=.0006)], (x, y, z), (20, t, 10))
    return lid + inside + glass


def ruler():
    made = [wood(cut_out([(-.015, 0), (.015, 0), (.015, .0026), (-.0125, .004), (-.015, .0012)], .305, "#ffffff"), PALE, "z")]
    for i in range(25):
        long = .0095 if i % 2 == 0 else .0055
        made += move([flat(long, .0006, 0, 0, 0, "#2b2924 r0.5", (0, 0, 1))], (-.0095 + (.0095 - long) / -2, .0041 - .0, -.1452 + i * .0121), (-90, 0, 0))
    made.append(box((.0012, .0035, .305), (-.0142, .0008, 0), CHROME))
    made += [lathe([(.0025, .0), (0, .0001)], DARK, (.007, .0036, z), sides=8) for z in (-.146, .146)]
    return made


def hanger():
    w = "#a9aca8 r0.3 m0.9"
    return [tube([(0, .02, 0), (.13, -.052, 0), (.142, -.062, 0), (.13, -.068, 0), (-.13, -.068, 0), (-.142, -.062, 0), (-.13, -.052, 0), (0, .02, 0)], .0015, w, sides=6, smooth=3),
            tube([(0, .018, 0), (0, .046, 0), (.004, .053, 0), (.0165, .062, 0), (.014, .081, 0), (0, .085, 0), (-.0145, .078, 0), (-.0155, .068, 0)], .0015, w, sides=6, smooth=3),
            *[tube([(math.cos(a) * .0028, .022 + i * .0021, math.sin(a) * .0028) for i, a in enumerate(math.tau * k / 6 for k in range(12))], .0013, w, sides=5)]]


def pencil():
    made = [lathe([(.0044, 0), (.0044, .112)], "#e0a92e r0.3", (0, .004, .058), (-90, 0, 0), sides=6, crease=20)]
    made += [lathe([(.0043, 0), (.0014, .0125)], "#dcb98a r0.9", (0, .004, -.054), (-90, 0, 0), sides=12), lathe([(.0014, 0), (0, .005)], "#2b2a2c r0.5", (0, .004, -.0665), (-90, 0, 0), sides=8)]
    made += [lathe([(.0043, 0), (.0046, .001), (.0042, .003), (.0046, .005), (.0042, .007), (.0046, .009), (.0043, .011)], BRASS, (0, .004, .058), T90, sides=12), lathe([(.004, 0), (.004, .009), (.003, .0115), (0, .012)], "#d98aa0 r0.9", (0, .004, .068), T90, sides=12)]
    return made


def sock():
    """Lying flat, with its heel and toe, and ribs around its top."""
    path = [((0, -.07), (1, 0), .031), ((0, -.04), (1, 0), .032), ((0, .0), (1, .0), .031), ((.004, .04), (.95, .1), .031), ((.018, .068), (.7, .55), .034), ((.045, .082), (.25, .95), .032), ((.07, .082), (.05, 1), .031), ((.088, .081), (0, 1), .022), ((.094, .081), (0, 1), .008)]
    rows = []
    n = 14
    for (x, z), (nx, nz), w in path:
        rows.append([(x + nx * w * math.cos(a), .0095 + .0085 * math.sin(a) * (1 if w > .02 else .6), z + nz * w * math.cos(a)) for a in (math.tau * i / n for i in range(n))])
    body = loft(rows, "#ffffff", low=True, high=True, crease=180)
    modify(body, "SUBSURF", levels=1)
    rumple(body, .003, .025, 2)
    lay(body)
    cloth(body, "#ecebe4")
    stripe = Vector(kit._linear("#b23a2c"))
    tint(body, lambda p, c: stripe if -.062 < p.z < -.05 or -.045 < p.z < -.04 else c)
    return shade([body], .02, .4, 14)


def whistle():
    made = [lathe([(0, -.009), (.0125, -.009), (.0135, -.0078), (.0135, .0078), (.0125, .009), (0, .009)], CHROME, (0, .0135, 0), (0, 0, 90), sides=28)]
    made += [box((.0165, .0085, .034), (0, .0182, .02), CHROME, r=.0018), box((.011, .0035, .002), (0, .0205, .0362), DARK), box((.0125, .004, .005), (0, .0243, .009), DARK), lathe([(0, 0), (.0045, .002), (.0045, .005), (0, .0075)], "#b98a56 r0.9", (0, .0235, .0085), sides=10)]
    made.append(tube([(math.cos(a) * .006 , .0135 + .0, -.0165 + math.sin(a) * .006) for a in (math.tau * i / 14 for i in range(15))], .0009, CHROME, sides=5))
    made.append(tube([(-.004, .0135, -.02), (-.014, .003, -.03), (-.03, .0022, -.018), (-.026, .0022, .012), (-.018, .0022, .024), (-.036, .0022, .022), (-.04, .0022, -.008), (-.026, .0022, -.036), (0, .003, -.032), (.003, .0135, -.0215)], .0018, "#2f5f86 r0.9", sides=6, smooth=3))
    return made


def glasses():
    frame_ = "#5b3a28 r0.3"
    made = []
    for s in (-1, 1):
        lens = [(s * .028 + math.cos(a) * .0205, .02 + math.sin(a) * .0175, 0) for a in (math.tau * i / 24 for i in range(25))]
        made.append(tube(lens, .0017, frame_, sides=6))
        made += [box((.006, .0045, .003), (s * .05, .0225, -.001), frame_, r=.001, steps=1), tube([(s * .052, .0245, -.001), (s * .0525, .0245, -.075), (s * .052, .018, -.098), (s * .051, .01, -.106)], .0013, frame_, sides=6, smooth=3)]
        made.append(tube([(s * .0095, .012, -.001), (s * .0075, .009, -.005)], .001, CHROME, sides=5))
    made.append(tube([(-.0085, .025, 0), (0, .0285, .001), (.0085, .025, 0)], .0016, frame_, sides=6, smooth=3))
    made += [cut_out([(s * .028 + math.cos(a) * .0198, .02 + math.sin(a) * .0168) for a in (math.tau * i / 20 for i in range(20))], .0008, "#dfe9ea r0.05 a0.16") for s in (-1, 1)]
    return made


def tooth():
    made = [box((.09, .0016, .06), (0, 0, 0), "#f0e8d0 r0.9", r=.0005, steps=1)]
    flap = skin([[(-.044, .0019, -.029), (.044, .0019, -.029)], [(-.003, .0034, .006), (.003, .0034, .006)]], "#e8dfc4 r0.9", (0, 1, 0))
    made += [flap]
    t = lathe([(0, .0085), (.0025, .0075), (.0042, .0085), (.005, .006), (.0044, .003), (.003, 0), (0, .0004)], "#fbf6e6 r0.3", (.01, .0035, .012), (0, 0, 28), sides=12, crease=180)
    return made + [t]


def carton():
    """A half pint of milk with its gable folded and stapled."""
    w, h = .031, .085
    made = [box((2 * w, h, 2 * w), (0, 0, 0), "#eef0ea r0.5", r=.0012, steps=1)]
    ridge = .0275
    made.append(skin([[(-w, h, w), (w, h, w)], [(-w, h + ridge, .0016), (w, h + ridge, .0016)], [(-w, h + .042, .0014), (w, h + .042, .0014)], [(-w, h + .042, -.0014), (w, h + .042, -.0014)], [(-w, h + ridge, -.0016), (w, h + ridge, -.0016)], [(-w, h, -w), (w, h, -w)]], "#eef0ea r0.5", (0, 1, 0)))
    for s in (-1, 1): # The ends fold inward.
        made.append(skin([[(s * w, h, -w), (s * w, h, 0), (s * w, h, w)], [(s * w * .98, h + ridge * .98, -.0012), (s * (w - .02), h + ridge * .62, 0), (s * w * .98, h + ridge * .98, .0012)]], "#dfe2da r0.5", (s, .2, 0)))
    made += [box((2 * w + .0006, .03, 2 * w + .0006), (0, .015, 0), "#3a6f9c r0.5", r=.0014, steps=1), box((2 * w + .0008, .0035, 2 * w + .0008), (0, .049, 0), "#b8332a r0.5", r=.0014, steps=1)]
    made += [box((.0135, .0011, .0036), (0, h + .035, 0), CHROME)]
    for z in (1, -1):
        blob = lathe([(.0125, 0), (0, .0001)], "#eef0ea r0.5", (0, .03, z * (w + .0004)), (90 * z, 0, 0), sides=18)
        made.append(blob)
    return shade(made, .02, .3, 10)


def eraser():
    made = [board((.14, .0135, .05), (0, .0215, 0), (.78, .6, .42), r=.003)]
    for i in range(7): # Strips of felt, grey with chalk.
        x = -.0588 + i * .0196
        strip = box((.0186, .022, .047), (x, 0, 0), "#4a4846 r0.9", r=.002, steps=1)
        chalk = Vector(kit._linear("#a9a69c"))
        tint(strip, lambda p, c: c.lerp(chalk, max(0, 1 - p.y / .012) * .75))
        made.append(strip)
    return shade(made, .02, .4, 12)


def recorder():
    ivory = "#e8dcb8 r0.3"
    made = [lathe([(.0045, .0), (.0085, 0), (.0118, .005), (.0118, .012), (.0092, .017), (.0085, .02), (.0098, .19), (.0125, .196), (.0142, .2), (.0142, .226), (.0125, .232), (.0118, .236), (.0125, .27), (.0125, .288), (.0105, .302)], ivory, sides=20, crease=40)]
    made.append(loft([[(math.cos(a) * r, y, math.sin(a) * r * d + o) for a in (math.tau * i / 20 for i in range(20))] for y, r, d, o in ((.3, .0106, 1, 0), (.31, .0098, .85, -.001), (.322, .0086, .5, -.0035), (.3245, .0078, .42, -.004))], ivory, high=True))
    made += [lathe([(.0144, y), (.0148, y + .0008), (.0144, y + .0016)], "#c9b98a r0.3", sides=20) for y in (.203, .221)]
    for i in range(7):
        y = .04 + i * .0225
        made.append(lathe([(.0036, 0), (.0033, .0004), (.0028, -.0004), (0, -.0006)], "#3a2a18 r0.9", (0, y, .0091 + y * .004), T90, sides=10))
    made += [box((.008, .009, .004), (0, .262, .0105), "#3a2a18 r0.9"), box((.0085, .012, .004), (0, .249, .0098), ivory, turn=(-14, 0, 0))]
    return made


def hall_pass():
    """A wooden paddle on a loop of string. A picture goes on its face."""
    made = [wood(cut_out([(-.0165, 0), (.0165, 0), (.0195, .02), (.0165, .06), (.0165, .108), (.03, .1165), (.055, .1165), (.065, .1265), (.065, .2345), (.055, .2445), (-.055, .2445), (-.065, .2345), (-.065, .1265), (-.055, .1165), (-.03, .1165), (-.0165, .108), (-.0165, .06), (-.0195, .02)], .0135, "#ffffff", r=.0028, holes=[circle(.0045, 0, .234, 12)[::-1]]), OAK, "y")]
    made.append(tube([(.0, .234, 0), (.002, .239, .009), (.005, .252, .007), (.0, .262, 0), (-.005, .252, -.007), (-.002, .239, -.009), (0, .234, 0)], .0012, "#d8cfb4 r0.9", sides=5, smooth=3))
    return made


def coats():
    """What is in the box: coats and a scarf, dropped in and left."""
    walls = [box((.62, .5, .02), (0, 0, s * .2), "#ffffff") for s in (-1, 1)] + [box((.02, .5, .42), (s * .3, 0, 0), "#ffffff") for s in (-1, 1)]
    bed = box((.6, .2, .4), (0, .0, 0), "#ffffff")
    lumps = [box((.2, .1, .15), (-.13, .18, .04), "#ffffff", r=.04, steps=3), box((.17, .13, .2), (.12, .18, -.05), "#ffffff", r=.04, steps=3)]
    made = []
    for i, (color, x, z, y, turn, size) in enumerate((("#2f5f86", -.05, .02, .42, (12, 30, 0), (.52, .46)), ("#c8923a", .11, -.03, .50, (-10, 75, 8), (.42, .4)), ("#b23a2c", -.12, .03, .58, (8, 140, -12), (.4, .36)))):
        coat = sheet(size, "#ffffff", (x, y, z), turn, parts=(30, 28))
        rumple(coat, .03, .09, i)
        drape([coat], walls + [bed] + lumps + made, 1.6, stiff=1.2, thick=.006)
        for thing in walls + [bed] + lumps + made:
            thing.modifiers.clear()
        lay(coat)
        made.append(cloth(coat, color))
    for thing in made: # Nothing hangs over the sign on the front.
        there = thing.matrix_world
        for dot in thing.data.vertices:
            at = there @ dot.co # Blender's axes: the front is -y and up is z.
            if at.y < -.19 and at.z < .275 and at.x < -.17:
                dot.co = there.inverted() @ Vector((at.x, at.y, .275 - (.275 - at.z) * .15))
            elif at.y < -.195 and at.x >= -.17:
                dot.co = there.inverted() @ Vector((at.x, -.195, at.z))
    for thing in made:
        modify(thing, "SOLIDIFY", thickness=.005, offset=1)
        thing.data.shade_smooth()
    # A scarf over the edge, with a fringe.
    scarf = skin([[(x, y + .004 * math.sin(k * 1.3 + x * 40), z) for x in (.168 + .012 * i + .008 * math.sin(k * .8) for i in range(9))] for k, (y, z) in enumerate(((.33, .05), (.335, .09), (.33, .13), (.325, .17), (.322, .195), (.318, .212), (.3, .221), (.26, .223), (.22, .224), (.18, .223), (.15, .224)))], "#ffffff", (0, .5, 1))
    modify(scarf, "SOLIDIFY", thickness=.006)
    lay(scarf)
    cloth(scarf, "#3f6555")
    pale = Vector(kit._linear("#c9b98a"))
    tint(scarf, lambda p, c: pale if int(p.y * 60) % 4 == 0 and p.z > .2 else c)
    made.append(scarf)
    made += [tube([(.166 + i * .0085, .153, .224), (.165 + i * .0088, .128, .225)], .0016, "#3f6555 r0.9", sides=4) for i in range(13)]
    for thing in walls + [bed] + lumps:
        bpy.data.objects.remove(thing)
    # The box itself: cardboard, with its flaps turned out and a strip of tape.
    card, inner = "#b88c52 r0.9", "#a97f48 r0.9"
    for s in (-1, 1):
        made += [box((.6, .3, .008), (0, 0, s * .204), card, r=.002, steps=1), box((.008, .3, .4), (s * .296, 0, 0), card, r=.002, steps=1)]
        made += move([box((.004, .15, .39), (0, 0, 0), inner, r=.001, steps=1)], (s * .299, .296, 0), (0, 0, -s * 152))
    made += move([box((.59, .13, .004), (0, 0, 0), inner, r=.001, steps=1)], (0, .297, -.206), (-158, 0, 0))
    made += [box((.6, .01, .4), (0, 0, 0), card), box((.05, .16, .001), (0, .0, .2082), "#cdb27c r0.3")]
    return shade(made, .08, .55, 14)


def cushion():
    made = [cloth(pillow((.42, .1, .42), (0, .002, 0), "#ffffff", .32, seam=True), "#3a6f9c")]
    edge = ring(.408, .408, .07, .05, steps=5)
    made.append(tube(edge + edge[:1], .0045, "#2c567a r0.9", sides=6, caps=False))
    made += [lathe([(0, 0), (.011, .001), (.012, .004), (.008, .0075), (0, .009)], "#2c567a r0.9", (0, .0935, 0), sides=12)]
    return shade(made, .05, .4, 12)


ALL = {"Lunchbox": lunchbox, "Mirror": mirror, "Paper": lambda: [crumple((.085, .062, .08), 2.6, 1.0, "#ece6d2 r0.9")], "Nest": nest, "Sneakers": lambda: shade(shoe(-1, 1.0) + shoe(1, .8), .02, .4, 12), "Apple": apple,
       "Mitten": lambda: mitten(1), "MittenLeft": lambda: mitten(-1), "Umbrella": umbrella, "Book": book, "Jar": jar, "Ruler": ruler, "Hanger": hanger, "Pencil": pencil, "Sock": sock, "Whistle": whistle, "Glasses": glasses,
       "Tooth": tooth, "Milk": carton, "Eraser": eraser, "Recorder": recorder, "Pass": hall_pass, "Coats": coats}


if __name__ == "__main__":
    start()
    export("art/models/school_things/things.glb", {name: make() for name, make in ALL.items()})
    singles("things", {"cushion": cushion})
    if len(sys.argv) > 1:
        start()
        x = 0
        for i, name in enumerate(n for n in ALL if n not in ("Coats", "Umbrella", "Recorder", "Pass", "Hanger")):
            move(ALL[name](), ((i % 6) * .27, 0, (i // 6) * .27))
        see(sys.argv[1], (.67, 1.0, 1.35), (.67, 0, .27), (800, 520), 40)
        start()
        move(coats(), (0, 0, 0))
        move(cushion(), (.7, 0, 0))
        for i, name in enumerate(("Umbrella", "Recorder", "Pass", "Hanger")):
            move(ALL[name](), (1.05 + i * .2, .1, 0))
        see(sys.argv[1].replace(".png", "_b.png"), (.75, 1.0, 1.9), (.7, .2, 0), (800, 480), 38)
