#!/usr/bin/env python3
"""The school's cases and larger things: bookcases and a book for their shelves, the trophy case and its trophies,
the counter, the cart, the cot, the milk cooler, the easel, the risers, the music stand and the master clock.

  blender-python tools/school/models/furniture.py [picture.png]

Sizes follow the props in tools/floors/school.py. A book fills a cube of one meter and is shrunk to size by its script.
"""
from parts import *

T90 = (90, 0, 0)


def bookcase(w, levels, h, d=.36):
    made = []
    for s in (-1, 1):
        made.append(board((.03, h - .03, d), (s * (w / 2 + .015), 0, 0), MAPLE, r=.004, along="y"))
    made.append(board((w + .1, .032, d + .02), (0, h - .032, .002), MAPLE, r=.007))
    made.append(board((w + .002, h - .05, .012), (0, .03, -d / 2 + .008), (.7, .6, .5), r=0, along="y"))
    made.append(board((w, .075, .018), (0, .0, d / 2 - .045), (.62, .52, .42), r=.002))
    for y in levels:
        made.append(board((w, .022, d - .03), (0, y - .022, -.002), MAPLE, r=.004))
    return shade(made, .13, .55, 16)


def book():
    """Its spine faces +z. The spine has bands, and a plain label."""
    marks = [(0, .74), (.68, .74), (.6801, 1), (.86, 1), (.8601, .74), (1, .74)]
    cover = []
    arc = [(-.5, .41), (0, .5), (.5, .41)]
    spine = skin([[(x, y, z) for x, z in arc] for y, _ in marks], "#ffffff r0.5", (0, 0, 1))
    layer = spine.data.color_attributes["Color"]
    n = len(arc)
    for face in spine.data.polygons:
        row = min(v for v in face.vertices) // n
        tone = min(marks[row][1], marks[row + 1][1])
        for i in face.loop_indices:
            layer.data[i].color = (tone, tone, tone, 1)
    for s in (-1, 1):
        side = flat(.9, 1, 0, .5, 0, "#dcdcdc r0.5", (0, 0, 1))
        cover += move([side], (s * .5, 0, -.05), (0, 90 * s, 0))
    pages = [skin([[(x, .965, z) for x in (-.42, .42)] for z in (-.46, .45)], "#e9e0c8 r0.9", (0, 1, 0))]
    for s in (-1, 1): # The cover stands a little above the pages.
        cover.append(skin([[(s * .5, 1, z), (s * .42, 1, z)] for z in (-.5, .4)], "#dcdcdc r0.5", (0, 1, 0)))
    cover.append(skin([[(x, 1, z) for x, z in arc], [(x * .84, 1, z - .05) for x, z in arc]], "#dcdcdc r0.5", (0, 1, 0)))
    return {"Cover": [spine, *cover], "Pages": pages}


def trophy_case():
    w = 2.4
    made = [board((w - .04, .06, .4), (0, 0, -.01), (.5, .42, .34), r=.002), board((w, .36, .45), (0, .06, 0), MAPLE, r=.004)]
    for i in range(3):
        made.append(wood(frame_round(.72, .27, .24, .225, [(0, 0), (.002, .006), (.012, .008), (.03, .008), (.036, .002)], "#ffffff", -.78 + i * .78), MAPLE, "x"))
    made += [board((w + .04, .028, .49), (0, .418, .004), MAPLE, r=.008), board((w, .1, .46), (0, 2.0, 0), MAPLE, r=.006), board((w + .04, .022, .5), (0, 2.08, 0), MAPLE, r=.007)]
    made += [board((.05, 1.56, .46), (s * 1.175, .446, 0), MAPLE, r=.005, along="y") for s in (-1, 1)]
    felt = cloth(box((2.3, 1.56, .01), (0, .443, -.214), "#ffffff"), "#3a5a4e")
    made.append(felt)
    # Tracks for two panes that slide, with finger cups, and a lock between them.
    for y in (.446, 1.984):
        made += [box((2.3, .014, .003), (0, y, z), CHROME) for z in (.2, .2125, .225)] + [box((2.3, .003, .028), (0, y if y < 1 else y + .012, .2125), CHROME)]
    for s in (-1, 1):
        z = .2185 if s > 0 else .206
        made.append(lathe([(.014, 0), (.014, .0015), (.0115, .002), (.01, -.001), (0, -.001)], CHROME, (s * .98, 1.2, z + .0025), T90, sides=16))
        made.append(box((.012, 1.52, .008), (-s * .012, .46, z), CHROME, r=.002, steps=1))
    made += [box((.026, .04, .012), (0, 1.18, .228), CHROME, r=.004, steps=1), lathe([(.007, 0), (.007, .003), (0, .003)], BRASS, (0, 1.2, .24), T90, sides=12)]
    glass = []
    for y in (.97, 1.44):
        glass.append(box((2.28, .008, .36), (0, y - .008, -.02), "#cfe0dc r0.06 a0.3"))
        made += [box((.03, .012, .02), (s * 1.135, y - .02, z), CHROME, r=.003, steps=1) for s in (-1, 1) for z in (-.15, .1)]
    glass += [box((1.16, 1.535, .005), (s * .565, .45, .2185 if s > 0 else .206), "#d5e6e0 r0.05 a0.08") for s in (-1, 1)]
    shade([m for m in made if m is not felt] + [felt], .12, .5, 14)
    return made + glass


GOLD = "#d9ae4c r0.3 m0.9"


def base(big=.13):
    made = [board((big, .03, .1), (0, 0, 0), WALNUT, r=.005), board((big * .84, .042, .08), (0, .028, 0), WALNUT, r=.004)]
    made += [box((.078, .028, .0015), (0, .034, .0402), GOLD, r=.0005, steps=1)]
    return made


def trophies():
    cup = base()
    cup.append(lathe([(.034, .069), (.034, .073), (.028, .077), (.014, .086), (.0085, .1), (.008, .122), (.012, .126), (.012, .131), (.008, .135), (.0085, .147), (.02, .156), (.04, .172), (.0525, .195), (.0575, .22), (.061, .25), (.0665, .274), (.068, .28), (.0665, .2815), (.063, .278), (.056, .25), (.052, .22), (.046, .196), (0, .17)], GOLD, sides=32, crease=50))
    for s in (-1, 1):
        cup.append(tube([(s * .058, .262, 0), (s * .078, .274, 0), (s * .1, .262, 0), (s * .1, .23, 0), (s * .082, .205, 0), (s * .062, .192, 0), (s * .046, .188, 0)], .0042, GOLD, sides=7, smooth=3))
    column = base()
    column += [lathe([(.036, .069), (.036, .076), (.031, .082), (.026, .086)], GOLD, sides=20), lathe([(.026, .086), (.026, .262)], "#2f5f86 r0.3", sides=8, crease=20), lathe([(.026, .26), (.032, .266), (.036, .274), (.036, .28), (0, .283)], GOLD, sides=20)]
    column += [lathe([(.0262, y), (.0275, y + .002), (.0262, y + .004)], GOLD, sides=16) for y in (.09, .256)]
    column.append(lathe([(0, .283), (.01, .284), (.007, .29), (.009, .294), (.0205, .3), (.0265, .3105), (.0265, .3205), (.0205, .331), (.0105, .336), (0, .3375)], GOLD, sides=20, crease=70))
    walker = base()
    # Somebody walking, blown up from a stick figure.
    dots = [(0, .185, 0), (0, .235, .002), (0, .262, .004), (0, .275, .004), (0, .293, .008), (.014, .18, 0), (.026, .13, .004), (.016, .082, -.008), (.03, .0785, -.006), (-.014, .18, 0), (-.022, .128, 0), (-.042, .088, 0), (-.03, .079, 0),
            (0, .252, .02), (-.022, .222, .028), (-.004, .202, .034), (0, .252, -.02), (.024, .218, -.026), (.046, .214, -.024)]
    joints = [(0, 1), (1, 2), (2, 3), (3, 4), (0, 5), (5, 6), (6, 7), (7, 8), (0, 9), (9, 10), (10, 11), (11, 12), (2, 13), (13, 14), (14, 15), (2, 16), (16, 17), (17, 18)]
    thick = [.017, .019, .017, .0085, .0145, .014, .0098, .0062, .005, .014, .0098, .0062, .005, .009, .0066, .0045, .009, .0066, .0045]
    mesh = bpy.data.meshes.new("walker")
    mesh.from_pydata([game(*d) for d in dots], joints, [])
    figure = bpy.data.objects.new("walker", mesh)
    bpy.context.collection.objects.link(figure)
    change = figure.modifiers.new("Skin", "SKIN")
    for v, r in zip(mesh.skin_vertices[0].data, thick):
        v.radius = (r, r)
    mesh.skin_vertices[0].data[0].use_root = True
    figure.modifiers.new("Round", "SUBSURF").levels = 1
    bpy.context.view_layer.update()
    done = bpy.data.meshes.new_from_object(figure.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(figure)
    figure = kit._add("walker", done, GOLD)
    figure.data.shade_smooth()
    walker += [figure, lathe([(.045, .069), (.045, .074), (.04, .079), (0, .08)], GOLD, sides=20)]
    return {"Cup": shade(cup, .03, .4, 16), "Column": shade(column, .03, .4, 16), "Walker": shade(walker, .02, .4, 16)}


def counter():
    made = [box((2.94, .1, .44), (0, 0, 0), "#1d1e1d r0.5"), board((3.0, .8, .49), (0, .1, 0), MAPLE, r=.003)]
    for turn, z in ((0, .245), (180, -.245)):
        for i in range(4):
            made += move([wood(frame_round(.74, .8, 0, 0, [(0, 0), (.001, .012), (.004, .0145), (.066, .0145), (.07, .012), (.074, .001)], "#ffffff"), MAPLE, "y")], ((i - 1.5) * .7485, .5, z), (0, turn, 0))
    for s in (-1, 1):
        made += move([wood(frame_round(.488, .8, 0, 0, [(0, 0), (.001, .012), (.004, .0145), (.066, .0145), (.07, .012), (.074, .001)], "#ffffff"), MAPLE, "y")], (s * 1.5, .5, 0), (0, 90 * s, 0))
    outline = lambda g: ring(3.1 - 2 * g, .6 - 2 * g, .03, 0, steps=4)
    made.append(loft([[(x, .9 + u, z) for x, _, z in outline(o)] for o, u in ((.02, 0), (.004, 0), (0, .004), (0, .034), (.002, .039), (.006, .04))], CREAM, low=True, high=True))
    return shade(made, .1, .5, 14)


def cart(h=.75, w=.62, d=.5):
    made = []
    for y in (.25, h - .025):
        tray = [(-d / 2, .03), (-d / 2 + .002, .006), (-d / 2 + .008, 0), (d / 2 - .008, 0), (d / 2 - .002, .006), (d / 2, .03)]
        if y > .5: # The top's lip turns down, so that things stand flat on it.
            made.append(loft([ring(w - .002, d - .002, .02, h - .03), ring(w, d, .021, h - .026), ring(w, d, .021, h - .004), ring(w - .003, d - .003, .02, h - .001), ring(w - .01, d - .01, .018, h)], STEEL, low=True, high=True))
        else:
            made.append(loft([ring(w - .01, d - .01, .018, y), ring(w, d, .02, y + .004), ring(w, d, .02, y + .04), ring(w - .005, d - .005, .018, y + .04), ring(w - .006, d - .006, .018, y + .006)], STEEL, low=True, high=True))
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (w / 2 - .018), sz * (d / 2 - .018)
            made += [tube([(x, .1, z), (x, h - .02, z)], .0125, CHROME, sides=9), lathe([(.02, .098), (.02, .104), (.013, .112)], CHROME, (x, 0, z), sides=10)]
            made += [box((.034, .008, .044), (x, .088, z + .006), CHROME, r=.002, steps=1), *[box((.003, .055, .03), (x + k * .0155, .034, z + .01), CHROME, r=.001, steps=1) for k in (-1, 1)]]
            made.append(lathe([(0, -.012), (.028, -.012), (.0315, -.008), (.0315, .008), (.028, .012), (0, .012)], RUBBER, (x, .0315, z + .013), (0, 0, 90), sides=16))
        made.append(tube([(sx * (w / 2 - .018), h - .1, -d / 2 + .018), (sx * (w / 2 + .03), h - .09, -d / 2 + .05), (sx * (w / 2 + .03), h - .09, d / 2 - .05), (sx * (w / 2 - .018), h - .1, d / 2 - .018)], .009, CHROME, sides=8, smooth=3))
    return shade(made, .08, .5, 14)


def cot():
    made = []
    for s in (-1, 1):
        made.append(tube([(s * .345, .345, -.93), (s * .345, .345, .93)], .017, CHROME, sides=9))
        for e in (-1, 1):
            made += [tube([(s * .345, .345, e * .8), (s * .33, .02, e * .86)], .0135, CHROME, sides=9), lathe([(0, 0), (.018, 0), (.0185, .006), (.0165, .03), (.0135, .034)], BLACK, (s * .33, 0, e * .861), sides=10)]
        made.append(tube([(s * .334, .12, -.848), (s * .334, .12, .848)], .009, CHROME, sides=7))
    for e in (-1, 1):
        made += [tube([(-.345, .345, e * .93), (.345, .345, e * .93)], .017, CHROME, sides=9), tube([(-.333, .12, e * .848), (.333, .12, e * .848)], .009, CHROME, sides=7)]
    # A vinyl pad with piping round its edges.
    pad = box((.69, .085, 1.86), (0, .345, 0), "#a9b9b4 r0.5", r=.028, steps=3)
    made.append(pad)
    for y in (.371, .405):
        loop = ring(.698, 1.868, .035, y, steps=4)
        made.append(tube(loop + loop[:1], .0042, "#93a59f r0.5", sides=6, caps=False))
    # The paper that is changed for every child, a little creased.
    paper = sheet((.56, 1.84), "#f3f1ea r0.9", (0, .4335, 0), parts=(8, 30))
    bend(paper, lambda p: Vector((p.x, .0014 * math.sin(p.z * 41 + 3 * math.sin(p.x * 9)) + .0012 * math.sin(p.x * 60 + p.z * 13), p.z)))
    made.append(paper)
    made.append(cloth(pillow((.48, .1, .32), (0, .432, -.72), "#ffffff", .35), "#d8d4c8"))
    # A blanket, folded back.
    blanket = sheet((.80, 1.08), "#ffffff", (0, .446, .33), parts=(28, 30))

    def lie(p):
        over = max(0, abs(p.x) - .335)
        x = math.copysign(min(abs(p.x), .335) + min(over, .02) * .9, p.x) if over else p.x
        wave = .0035 * math.sin(p.x * 17 + 2 * math.sin(p.z * 5)) + .003 * math.sin(p.z * 23 + p.x * 6)
        return Vector((x + math.copysign(.006 * math.sin(p.z * 19), p.x) * min(1, over / .03), wave - max(0, over - .012) * 1.0, p.z))
    bend(blanket, lie)
    modify(blanket, "SOLIDIFY", thickness=.007, offset=1)
    made.append(cloth(blanket, "#7fa79d"))
    roll = box((.735, .022, .17), (0, .448, -.13), "#ffffff", r=.01, steps=3)
    rumple(cut_across(roll, 9, "x"), .006, .12, 3)
    made.append(cloth(roll, "#a3c3ba"))
    return shade(made, .08, .5, 16)


def cooler():
    """A chest of milk. The left half's lid is a node of its own, which slides."""
    paint_ = ENAMEL
    outer = [ring(1.12, .58, .05, .03), ring(1.18, .64, .06, .045), ring(1.2, .66, .062, .07), ring(1.2, .66, .062, .86), ring(1.196, .656, .06, .872), ring(1.18, .64, .055, .876), ring(1.12, .58, .03, .876), ring(1.11, .57, .028, .868), ring(1.1, .56, .03, .715), ring(1.08, .54, .04, .7)]
    made = [loft(outer, paint_, low=True, high=True, crease=50)]
    for s in (-1, 1):
        made.append(box((1.17, .013, .012), (0, .874, s * .318), CHROME, r=.003, steps=1))
        made.append(box((1.17, .024, .006), (0, .874, s * .327), CHROME, r=.002, steps=1))
        made += [lathe([(.02, 0), (.024, .004), (.024, .02), (.016, .034)], BLACK, (s * .5, 0, z), sides=12) for z in (-.24, .24)]
    # A stripe of the dairy's blue, and the grille of the works.
    made.append(loft([ring(1.2036, .6636, .064, y) for y in (.4, .57)], "#3a6f9c r0.3"))
    made.append(box((1.0, .008, .004), (0, .66, .331), CHROME, r=.0015, steps=1))
    made += [flat(.34, .0055, .34, .12 + i * .016, .3306, GAP) for i in range(8)]
    made += [skin([[(x, .1235 + i * .016 + a, z) for a, z in ((.007, .3302), (.0035, .336), (.0005, .3365), (0, .3302))] for x in (.168, .512)], paint_, (0, .3, 1)) for i in range(8)]
    made += [box((.09, .05, .004), (-.43, .13, .3305), CHROME, r=.0015, steps=1), lathe([(.013, 0), (.0125, .012), (.01, .014), (0, .014)], BLACK, (-.43, .155, .334), T90, sides=14)]
    fixed = move(lid_(), (.29, .889, 0))
    # The other lid slides over this one, on runners.
    made += [box((.6, .032, .016), (-.29, .874, s * .284), CHROME, r=.003, steps=1) for s in (-1, 1)] + [box((.014, .032, .58), (-.588, .874, 0), CHROME, r=.003, steps=1)]
    shade(made + fixed, .09, .45, 14, plain=[made[0]])
    lid = lid_()
    lid += [box((.13, .008, .034), (.2, .015, 0), BLACK, r=.003, steps=1), tube([(.145, .02, 0), (.15, .044, 0), (.25, .044, 0), (.255, .02, 0)], .0065, BLACK, sides=8, smooth=3)]
    return {"Cooler": made + fixed, "Lid": shade(lid, .03, .4, 14)}


def lid_():
    return [loft([ring(.572, .55, .02, -.014), ring(.58, .56, .022, -.011), ring(.58, .56, .022, .008), ring(.574, .554, .02, .0135), ring(.55, .53, .02, .0145), ring(.52, .5, .02, .0125)], "#aeb6b6 r0.3", low=True, high=True)]


def rug():
    """A round rug for stories, woven in rings, with a bound edge."""
    made = [lathe([(1.5, 0), (1.508, .004), (1.505, .0105), (1.494, .0125), (1.485, .0115)], "#2f625c r0.9", sides=72)]
    bands = [(1.486, 1.15, "#3f7f78"), (1.15, .75, "#c79a3a"), (.75, .35, "#a8452f"), (.35, 0, "#e6dfc8")]
    for outer, inner, color in bands:
        rows = [[(math.cos(math.tau * i / 72) * r, .0115 + (.0012 if 0 < k < 4 else 0), -math.sin(math.tau * i / 72) * r) for i in range(73)] for k, r in enumerate(outer + (max(inner, .002) - outer) * f for f in (0, .03, .5, .97, 1))]
        ring_ = cloth(skin(rows, "#ffffff", (0, 1, 0)), color)
        made.append(ring_)
    return made


def easel():
    made = [board((.76, .98, .013), (0, .72, 0), OAK, r=.003, along="y")]
    made += [board((.036, 1.8, .026), (s * .36, .012, -.022), MAPLE, r=.004, along="y") for s in (-1, 1)]
    made += [board((.76, .036, .02), (0, y, -.02), MAPLE, r=.004) for y in (.5, 1.72)]
    back = board((.036, 1.74, .026), (0, 0, 0), MAPLE, r=.004, along="y")
    made += move([back], (0, .012, -.44), (14, 0, 0))
    made += [box((.05, .012, .034), p, RUBBER, r=.003, steps=1) for p in ((-.36, 0, -.022), (.36, 0, -.022), (0, 0, -.437))]
    made.append(tube([(.02, .62, -.03), (.025, .56, -.16), (.02, .6, -.29)], .0025, "#c9c2a8 r0.9", sides=5, smooth=3))
    made += [lathe([(.012, 0), (.012, .006), (.006, .009), (0, .009)], CHROME, (s * .2, 1.655, .0065), T90, sides=12) for s in (-1, 1)] + [box((.05, .05, .006), (s * .2, 1.64, .008), CHROME, r=.002, steps=1) for s in (-1, 1)]
    # The tray, with holes that hold the pots.
    made += [board((.8, .014, .12), (0, .7, .1), MAPLE, r=.003), board((.8, .04, .01), (0, .7, .163), MAPLE, r=.003), board((.8, .04, .01), (0, .7, .037), MAPLE, r=.003)]
    for i, color in enumerate(("#b8332a", "#e3b02e", "#2f5f9c", "#3f7f4a", "#26231f", "#f6f1e2")):
        x = -.3 + i * .12
        pot = lathe([(0, 0), (.023, 0), (.0255, .003), (.028, .06), (.0295, .0625), (.0295, .067), (.0275, .069), (.0262, .067), (.0245, .046), (0, .046)], ENAMEL, (x, .714, .1), sides=18)
        inside = lathe([(.0262, .0635), (.012, .064), (0, .0638)], color + " r0.3", (x, .714, .1), sides=18)
        drip = [lathe([(0, 0), (.004, .002), (.0045, .008), (.002, .02), (0, .022)], color + " r0.3", (x + .0288 * math.sin(i * 2.1), .744 + .004 * (i % 3), .1 + .0288 * math.cos(i * 2.1)), sides=6)] if i % 2 == 0 else []
        made += [pot, inside, *drip]
        if i in (1, 4):
            brush = [lathe([(.0018, 0), (.0042, .004), (.0046, .02), (.0032, .024)], color + " r0.9", sides=8), lathe([(.0036, .022), (.0038, .045)], CHROME, sides=8), lathe([(.0036, .045), (.0045, .07), (.0028, .2), (.0015, .214), (0, .215)], "#c9975a r0.5", sides=8)]
            made += move(brush, (x + .006, .758, .1), (-9, 0, 11 if i == 1 else -13))
    return shade(made, .07, .5, 16)


def risers():
    """Three steps of a choir's risers, 6.4 m long."""
    made, w = [], 6.4
    for i in range(3):
        h, z = .38 + .32 * i, -.8 * i
        for k in range(4): # Four sections, bolted together.
            x = (k - 1.5) * w / 4
            deck = board((w / 4 - .004, .026, .8), (x, h - .026, z), (MAPLE[0] * (1 - .03 * (k % 2)), MAPLE[1] * (1 - .03 * (k % 2)), MAPLE[2]), r=.003)
            face = board((w / 4 - .004, .27 if i else .33, .02), (x, h - .026 - (.27 if i else .33), z + .375), (.8, .7, .6), r=.002)
            made += [deck, face]
        # A nosing with three grooves.
        nose = [(z + .33, h + .0012), (z + .334, h + .003), (z + .348, h + .003), (z + .349, h + .0012), (z + .352, h + .0012), (z + .353, h + .003), (z + .366, h + .003), (z + .367, h + .0012), (z + .37, h + .0012), (z + .371, h + .003), (z + .394, h + .003), (z + .402, h - .001), (z + .404, h - .008), (z + .404, h - .032), (z + .4, h - .034)]
        made.append(skin([[(x, b, a) for a, b in nose] for x in (-w / 2, w / 2)], TEAL, (0, 1, 1)))
        for s in (-1, 1):
            made.append(board((.02, h - .03, .78), (s * (w / 2 - .012), .0, z), (.8, .7, .6), r=.002, along="z"))
    made.append(box((w - .03, .04, .02), (0, 0, .372), "#1d1e1d r0.5"))
    made.append(board((w, .98, .015), (0, .02, -1.99), (.8, .7, .6), r=0))
    return shade(made, .14, .5, 12)


def stand():
    """A music stand of black steel."""
    made = [lathe([(.011, .2), (.011, .62), (.0145, .625), (.0145, .66), (.011, .665), (.008, .67), (.008, 1.06)], BLACK, sides=12)]
    for i in range(3):
        a = math.radians(90 + 120 * i)
        c, s = math.cos(a), math.sin(a)
        made += [tube([(c * .01, .3, s * .01), (c * .09, .2, s * .09), (c * .215, .02, s * .215)], .0065, BLACK, sides=8, smooth=2), lathe([(0, 0), (.0105, 0), (.0105, .018), (.008, .024)], RUBBER, (c * .216, 0, s * .216), sides=10)]
    made += [lathe([(.016, .28), (.016, .32)], BLACK, sides=12), tube([(.012, .645, 0), (.034, .645, 0)], .004, CHROME, sides=6), lathe([(0, 0), (.011, .002), (.011, .009), (0, .011)], BLACK, (.044, .645, 0), (0, 0, 90), sides=8, crease=20)]
    desk_ = [box((.5, .32, .002), (0, 0, 0), BLACK, r=.0008, steps=1), box((.5, .0025, .055), (0, 0, .0275), BLACK, r=.001, steps=1), box((.5, .014, .0022), (0, 0, .055), BLACK, r=.001, steps=1)]
    desk_ += [box((.0025, .32, .012), (s * .25, 0, .005), BLACK, r=.001, steps=1) for s in (-1, 1)] + [box((.5, .0025, .012), (0, .318, .005), BLACK, r=.001, steps=1), box((.07, .09, .02), (0, .1, -.012), BLACK, r=.004, steps=1)]
    made += move(desk_, (0, .98, .034), (-20, 0, 0))
    return shade(made, .05, .4, 14)


def master():
    """The clock that runs the building, in its wooden case. The peg row is at y = 1.12 and the dial at y = 1.62."""
    made = [board((.88, 1.3, .1), (0, .82, .05), MAPLE, r=.002, along="y")]
    made.append(wood(frame_round(.92, 1.34, 1.47, 0, [(0, 0), (0, .112), (.004, .118), (.012, .12), (.042, .12), (.047, .117), (.052, .108), (.055, .1)], "#ffffff"), OAK, "y"))
    crown = [(0, 2.12), (.128, 2.12), (.134, 2.128), (.136, 2.14), (.146, 2.152), (.15, 2.158), (.15, 2.17), (.146, 2.175), (0, 2.175)]
    made.append(wood(skin([[(x, y, z) for z, y in crown] for x in (-.5, .5)], "#ffffff", (0, .3, 1)), OAK, "x"))
    made += [wood(cut_out(crown, .004, "#ffffff", (s * .5, 0, 0), (0, -90, 0)), OAK, "z") for s in (-1, 1)]
    made.append(wood(skin([[(x, y, z) for z, y in ((0, .775), (.11, .775), (.13, .79), (.132, .8), (.125, .808), (0, .808))] for x in (-.48, .48)], "#ffffff", (0, -.2, 1)), OAK, "x"))
    # The board of times: dark, with a brass row of holes for the pegs, and a slot for the card.
    made += [box((.8, .37, .02), (0, .935, .104), "#1d2a25 r0.5", r=.003, steps=1), frame_round(.82, .39, 1.12, .1, [(0, 0), (.001, .026), (.004, .029), (.008, .029), (.011, .025)], BRASS)]
    made.append(box((.76, .03, .003), (0, 1.105, .1235), BRASS, r=.001, steps=1))
    made += [lathe([(.0065, 0), (0, .0002)], DARK, (-.33 + i * .06, 1.12, .1267), T90, sides=10) for i in range(12)]
    made.append(frame_round(.5, .062, .985, .124, [(0, 0), (.001, .002), (.004, .0025), (.006, .0008)], BRASS))
    made += [screw((s * .388, y, .124), BRASS, .005) for s in (-1, 1) for y in (.955, 1.285)]
    # The dial's ring.
    made.append(lathe([(.221, .02), (.224, .034), (.232, .04), (.242, .038), (.249, .028), (.252, .014), (.256, .004), (.256, 0)], BRASS, (0, 1.62, .1), T90, sides=48))
    made.append(lathe([(.222, .0235), (0, .0235)], "#1c1a17 r0.5", (0, 1.62, .1), T90, sides=32))
    peg = [lathe([(.0045, -.012), (.0045, .012)], BRASS, (0, 0, 0), T90, sides=8), lathe([(0, .01), (.0085, .01), (.0095, .013), (.0095, .032), (.0065, .036), (.0062, .04), (.0085, .045), (.0075, .05), (0, .0515)], "#c22a1c r0.3", (0, 0, 0), T90, sides=14)]
    return {"Master": shade(made, .07, .5, 16, plain=made[:1]), "Peg": peg}


if __name__ == "__main__":
    singles("furniture", {"bookcase": lambda: bookcase(1.6, [.1, .45, .8], 1.18), "trophy_case": trophy_case, "counter": counter, "cot": cot, "risers": risers, "cooler": lambda: cooler()["Cooler"], "master": lambda: master()["Master"],
                          "easel": easel, "cart": cart, "music_stand": stand, "rug": rug})
    start()
    chest, case = cooler(), master()
    export("art/models/school_furniture/small.glb", {"Lid": chest["Lid"], "Peg": case["Peg"], **book(), **trophies()})
    if len(sys.argv) > 1:
        out = sys.argv[1]
        start()
        trophy_case()
        for i, n in enumerate(trophies().values()):
            move(n, (-.3 + i * .3, .97, -.02))
        move(cooler()["Cooler"], (2.2, 0, 0))
        move(cot(), (3.6, 0, .4))
        see(out, (2.4, 1.9, 4.6), (1.7, .75, 0), (760, 420), 38)
        for i, n in enumerate(trophies().values()):
            move(n, (0, 0, 10 + i * 0))
        start()
        move(easel(), (0, 0, 0), (0, 25, 0))
        move([t for n in master().values() for t in n], (1.1, 0, -.3))
        move(stand(), (1.9, 0, .1), (0, -20, 0))
        move(cart(), (2.7, 0, 0), (0, 30, 0))
        see(out.replace(".png", "_b.png"), (1.5, 1.6, 3.8), (1.35, 1.0, 0), (760, 420), 38)
