#!/usr/bin/env python3
"""What pupils and teachers sit at: the classroom desk and its chair in three colors, the teacher's desk, the
cafeteria table that folds, plain tables, a lab stool and a wall bench.

  blender-python tools/school/models/desks.py [picture.png]

Sizes follow game/props/school/desks.gd, folding_table.gd and tools/floors/school.py.
"""
from parts import *

SHELLS = ("#c4703a r0.5", "#3f7f78 r0.5", "#c79a3a r0.5")
TOP, CUSHION = .7, .43


def glide(x, z, r=.016, y=0.0):
    return lathe([(0, y), (r, y), (r + .001, y + .004), (r * .92, y + .02), (r * .8, y + .024)], BLACK, (x, 0, z), sides=10)


def slab(w, d, y, thick, corner, tone=MAPLE, band="#7a5a3a r0.5", along="x", edge=.003):
    """A table top: veneer or laminate with a band around its edge."""
    made = []
    top = box((w, thick, d), (0, y - thick, 0), "#ffffff")
    bpy.data.objects.remove(top)
    outline = lambda g: ring(w - 2 * g, d - 2 * g, corner, 0, steps=4)
    rise = [(edge, 0), (0, edge), (0, thick - edge), (edge * .4, thick - edge * .3)]
    made.append(loft([[(px, y - thick + u, pz) for px, _, pz in outline(o)] for o, u in rise], band, low=True))
    face = loft([[(px, y - edge * .3, pz) for px, _, pz in outline(edge * .4)], [(px, y, pz) for px, _, pz in outline(edge * 1.3)]], "#ffffff", high=True)
    made.append(wood(face, tone, along) if isinstance(tone, tuple) else paint(face, tone))
    return made


def desk():
    made = slab(.6, .45, TOP, .02, .035)
    # A groove for pencils.
    made.append(wood(box((.3, .0008, .013), (0, TOP - .0003, -.19), "#ffffff", r=.0003, steps=1), (.45, .36, .28), "x"))
    # The book box, open toward the chair, with rolled edges.
    w, d = .26, .185
    section = [(-w, TOP - .021), (-w, TOP - .118), (-w + .012, TOP - .13), (w - .012, TOP - .13), (w, TOP - .118), (w, TOP - .021)]
    out = skin([[(x, y, z) for x, y in section] for z in (-d, d)], STEEL)
    modify(out, "SOLIDIFY", thickness=.0025, offset=1)
    made += [out, box((2 * w - .004, .1, .003), (0, TOP - .125, -d), STEEL)]
    made.append(tube([(x, y, d) for x, y in section], .0042, STEEL, sides=6))
    for side in (-1, 1):
        for deep in (-1, 1):
            made.append(tube([(side * .235, TOP - .03, deep * .165), (side * .262, .02, deep * .2)], .0125, CHROME, sides=9))
            made.append(glide(side * .2625, deep * .2005))
        made.append(tube([(side * .2585, .1, -.196), (side * .2585, .1, .196)], .0085, CHROME, sides=7))
    return shade(made, .1, .55, 16)


def shell(color, wide=.4):
    """A chair molded in one piece, with its back wrapped around."""
    line = [(.212, .398, .8), (.206, .414, .92), (.19, .425, .97), (.14, .429, 1), (.06, .424, 1), (-.03, .419, 1), (-.1, .421, .99), (-.148, .432, .97), (-.18, .458, .94), (-.2, .5, .93), (-.214, .56, .95), (-.226, .63, .97), (-.238, .7, .95), (-.246, .745, .88), (-.249, .764, .74)]
    rows = []
    for i, (z, y, part) in enumerate(line):
        row = []
        back = min(1, max(0, (y - .45) / .15))
        for k in range(9):
            u = -1 + k / 4
            x = math.copysign(abs(u) ** .92, u) * wide / 2 * part
            curl = u * u
            row.append((x, y + (1 - back) * (.012 * curl * curl - .006 * (1 - curl)), z + back * (.034 * curl - .01)))
        rows.append(row)
    thing = skin(rows, color, (0, 1, .5))
    modify(thing, "SOLIDIFY", thickness=.0085, offset=-1)
    return bevel(thing, .003, 1, 60)


def chair(color):
    body = shell(color)
    made = [body]
    for side in (-1, 1):
        x = side * .165
        made.append(tube([(side * .205, .018, .2), (x + side * .004, .37, .15), (x, .403, .125), (x, .403, -.09), (x, .412, -.135), (side * .16, .47, -.202), (side * .158, .62, -.232)], .0095, CHROME, sides=8, smooth=2))
        made.append(tube([(x, .398, -.06), (side * .172, .36, -.11), (side * .205, .018, -.205)], .0095, CHROME, sides=8, smooth=2))
        made += [glide(side * .2055, z, .0125) for z in (.2, -.205)]
        made += [lathe([(.0055, 0), (.0045, .002), (0, .0027)], CHROME, (side * .15, .433, z), sides=7) for z in (.1, -.07)]
        made.append(lathe([(.0055, 0), (.0045, .002), (0, .0027)], CHROME, (side * .154, .6, -.1965), (82, 0, 0), sides=7))
    made += [tube([(-.165, .398, z), (.165, .398, z)], .008, CHROME, sides=7) for z in (.09, -.075)]
    return shade(made, .09, .5, 16)


def drawer(w, h, y, x, z, d=.42):
    """A steel drawer. Its own node starts at its place in the desk."""
    made = [box((w, h, .02), (x, y, z - .01), STEEL, r=.004)]
    made.append(frame_round(.13, .036, y + h * .62, z, [(0, 0), (.0012, .0022), (.004, .0026), (.007, .001), (.01, -.008)], CHROME, x, True))
    made += [box((.004, h - .05, d), (x + s * (w / 2 - .02), y + .015, z - d / 2 - .02), STEEL) for s in (-1, 1)]
    made += [box((w - .04, .003, d), (x, y + .015, z - d / 2 - .02), STEEL), box((w - .04, h - .05, .003), (x, y + .015, z - d - .02), STEEL)]
    return shade(made, .05, .5, 16)


def teacher():
    """A steel desk with a wooden top. The knees go in at -z, and three drawers are beside them."""
    made = slab(1.5, .75, .76, .034, .02)
    made += [box((1.42, .022, .67), (0, .704, 0), STEEL, r=.003, steps=1)]
    made.append(box((1.0, .42, .015), (-.21, .28, .315), STEEL, r=.004, steps=1))
    made.append(frame_round(.86, .3, .49, .3225, [(0, 0), (.004, .003), (.01, .003), (.014, 0)], STEEL, -.21))
    # The drawers' case, open at -z, and the leg across from it.
    made += [box((.014, .6, .66), (x, .105, 0), STEEL, r=.002, steps=1) for x in (.315, .705)]
    made += [box((.39, .6, .014), (.51, .105, .322), STEEL), box((.39, .012, .64), (.51, .105, 0), STEEL), box((.39, .02, .02), (.51, .686, -.316), STEEL)]
    made.append(box((.03, .6, .66), (-.695, .105, 0), STEEL, r=.004, steps=1))
    for x, wide in ((.51, .4), (-.695, .04)):
        made.append(box((wide, .022, .67), (x, .086, 0), STEEL, r=.003, steps=1))
        for px in ((x - .16, x + .16) if wide > .1 else (x,)):
            for z in (-.28, .28):
                made += [lathe([(.012, .025), (.017, .07), (.017, .09)], CHROME, (px, 0, z), sides=10), glide(px, z, .017)]
    whole = shade(made, .14, .5, 16)
    fronts = {}
    for i, (y, h) in enumerate(((.525, .155), (.36, .155), (.125, .225))):
        one = drawer(.366, h, 0, 0, 0)
        fronts[f"Drawer{i + 1}"] = move(one, (0, 0, 0), (0, 180, 0))
    return {"TeacherDesk": whole, **fronts}


def folding():
    """Half of a cafeteria table with its benches, hinged at x = 0 and reaching toward +x, and the frame in the middle."""
    top, w, d = [], 1.05, .72
    for thing in slab(w, d, .015, .03, .03, "#d9d3bd r0.3", "#7f4a2a r0.5"):
        top.append(thing)
    move(top, (w / 2, 0, 0))
    top.append(box((w - .1, .03, .5), (w / 2, -.045, 0), STEEL, r=.004, steps=1))
    y0 = -.72
    for way in (-1, 1):
        seat = slab(w - .06, .27, y0 + .435, .03, .04, SHELLS[1], SHELLS[1], edge=.008)
        top += move(seat, (w / 2, 0, way * .62))
        for x in (.22, .84):
            top.append(tube([(x, -.03, way * .22), (x, -.1, way * .3), (x, y0 + .12, way * .4), (x, y0 + .07, way * .5), (x, y0 + .12, way * .6), (x, y0 + .4, way * .62)], .0135, CHROME, sides=8, smooth=2))
            top.append(box((.03, .006, .2), (x, y0 + .4, way * .62), CHROME, r=.002, steps=1))
        top.append(tube([(.22, y0 + .086, way * .53), (.84, y0 + .086, way * .53)], .011, CHROME, sides=7))
        top.append(tube([(.84, y0 + .085, way * .5), (.84, y0 + .02, way * .5)], .011, CHROME, sides=7))
        top.append(glide(.84, way * .5, .018, y0))
    half = shade(top, .12, .5, 12)
    frame = []
    for way in (-1, 1):
        z = way * .3
        frame += [box((.045, .6, .03), (0, .09, z), CHROME, r=.005, steps=1), box((.3, .035, .045), (0, .075, z), CHROME, r=.006, steps=1), box((.11, .05, .05), (0, .655, z), STEEL, r=.006, steps=1)]
        for s in (-1, 1):
            x = s * .115
            frame += [lathe([(0, -.011), (.036, -.011), (.04, -.007), (.04, .007), (.036, .011), (0, .011)], RUBBER, (x, .04, z), (90, 0, 0), sides=18),
                      lathe([(0, -.013), (.02, -.013), (.02, .013), (0, .013)], STEEL, (x, .04, z), (90, 0, 0), sides=12),
                      box((.034, .045, .004), (x, .036, z - .017), CHROME, r=.001, steps=1), box((.034, .045, .004), (x, .036, z + .017), CHROME, r=.001, steps=1)]
    frame.append(tube([(0, .2, -.3), (0, .2, .3)], .014, CHROME, sides=8))
    frame += [tube([(0, .67, -.3), (0, .67, .3)], .01, CHROME, sides=8)]
    return {"Half": half, "Base": shade(frame, .08, .5, 16)}


def table(w, d, h, tone, band, wooden=False):
    made = slab(w, d, h, .032, .03, tone, band)
    x, z = w / 2 - .07, d / 2 - .07
    for s in (-1, 1):
        parts = [box((2 * x, .07, .02), (0, h - .102, s * z), STEEL, r=.003, steps=1), box((.02, .07, 2 * z), (s * x, h - .102, 0), STEEL, r=.003, steps=1)]
        if wooden:
            parts = [wood(p, MAPLE) for p in parts]
        made += parts
        for t in (-1, 1):
            if wooden:
                leg = board((.055, h - .035, .055), (s * x, .012, t * z), MAPLE, r=.005)
                bend(leg, lambda p: Vector((p.x * (.72 + .28 * min(1, p.y / (h * .7))), p.y, p.z * (.72 + .28 * min(1, p.y / (h * .7))))))
                made += [leg, box((.036, .012, .036), (s * x, 0, t * z), BLACK, r=.002, steps=1)]
            else:
                made += [tube([(s * x, h - .035, t * z), (s * x, .02, t * z)], .0165, CHROME, sides=12), glide(s * x, t * z, .0195)]
                made.append(box((.07, .004, .07), (s * x, h - .037, t * z), STEEL))
        if wooden:
            made.append(board((.03, .04, 2 * z - .04), (s * x, .15, 0), MAPLE, r=.004))
    if wooden:
        made.append(board((2 * x, .04, .03), (0, .15, 0), MAPLE, r=.004))
    return shade(made, .12, .5, 16)


def stool():
    made = [wood(lathe([(0, .566), (.15, .566), (.168, .572), (.172, .584), (.168, .595), (.15, .6), (.09, .596), (0, .593)], "#ffffff", sides=28), MAPLE, "x")]
    made.append(lathe([(.1, .558), (.1, .567)], STEEL, sides=16))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        c, s = math.cos(a), math.sin(a)
        made += [tube([(c * .115, .56, s * .115), (c * .195, .02, s * .195)], .0115, CHROME, sides=8), glide(c * .1955, s * .1955, .014)]
    made.append(tube([(math.cos(math.tau * i / 20) * .168, .21, math.sin(math.tau * i / 20) * .168) for i in range(21)], .0075, CHROME, sides=6, caps=False))
    return shade(made, .08, .5, 16)


def bench():
    made = []
    for i, z in enumerate((-.121, 0, .121)):
        made.append(board((1.8, .034, .112), (0, .406, z), (MAPLE[0] * (1 - .05 * i), MAPLE[1] * (1 - .05 * i), MAPLE[2] * (1 - .05 * i)), r=.007))
    for x in (-.72, .72):
        made += [tube([(x, .405, -.14), (x, .39, -.14), (x, .05, -.15), (x, .012, -.13), (x, .012, .13), (x, .05, .15), (x, .39, .14), (x, .405, .14)], .016, STEEL, sides=8, smooth=2), box((.05, .006, .32), (x, .401, 0), STEEL, r=.002, steps=1)]
        made += [lathe([(.007, 0), (.006, .0025), (0, .0035)], CHROME, (x, .439, z), sides=8) for z in (-.121, 0, .121)]
    made.append(tube([(-.72, .12, 0), (.72, .12, 0)], .011, STEEL, sides=7))
    made += [tube([(x, .12, -.152), (x, .12, .152)], .011, STEEL, sides=7) for x in (-.72, .72)]
    return shade(made, .1, .5, 16)


if __name__ == "__main__":
    start()
    whole = teacher()
    del whole["TeacherDesk"]
    export("art/models/school_desks/desks.glb", {"Desk": desk(), "ChairOrange": chair(SHELLS[0]), "ChairTeal": chair(SHELLS[1]), "ChairYellow": chair(SHELLS[2]), **folding(), **whole})
    singles("desks", {"teacher": lambda: teacher()["TeacherDesk"], "table": lambda: table(1.6, .8, .72, "#d9d3bd r0.3", "#7f4a2a r0.5"), "table_low": lambda: table(1.3, .8, .56, MAPLE, TEAL), "table_lab": lambda: table(2.4, .8, .88, "#1f2222 r0.3", "#1f2222 r0.3", True), "stool": stool, "bench": bench})
    if len(sys.argv) > 1:
        start()
        desk()
        move(chair(SHELLS[0]), (0, 0, .46), (0, 180, 0))
        move(chair(SHELLS[1]), (.8, 0, .2), (0, 40, 0))
        whole = teacher()
        for i, y in enumerate((.525, .36, .125)):
            move(whole[f"Drawer{i + 1}"], (.51, y, -.32))
        for n in whole.values():
            move(n, (0, 0, -1.5))
        see(sys.argv[1], (1.3, 1.4, 2.0), (.3, .45, 0), (640, 480), 40)
        see(sys.argv[1].replace(".png", "_t.png"), (1.6, 1.3, -3.4), (.1, .4, -1.5), (640, 480), 45)
        start()
        parts_ = folding()
        move(folding()["Half"], (0, .72, 0), (0, 180, 0))
        move(parts_["Half"], (.03, .72, 0))
        move(stool(), (1.6, 0, .4))
        move(bench(), (0, 0, 1.6))
        see(sys.argv[1].replace(".png", "_f.png"), (2.2, 1.7, 2.9), (.3, .35, .3), (640, 480), 38)
