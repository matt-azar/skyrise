"""Shapes the furniture and equipment of the secret lab's life sciences rooms.

    ~/.cache/skyrise-tools/blender/bin/python tools/secret_lab/life_models.py            # writes art/models/lab_life/
    ... life_models.py --look out/look.jpg tent mirror                                   # draws those named

tools/floors/lab_life.py puts them among the props' boxes, and the scripts in game/props/secret_lab/life_*.gd
take the parts that move. Sizes there and here must agree.
"""
from room_kit import *

CANVAS, ROPE = CLOTH + "#807c58", "#d8ceb0 r0.95"
LIQUIDS = ("#b98a3a r0.2", "#5f8f8a r0.2", "#7a4a34 r0.2", "#c9d3cf r0.2", "#8a9a4c r0.2", "#3f5f7a r0.2")
MAGENTA, YELLOW = "#a81f6b r0.5", "#e0b01c r0.5"
ACID = "#d5d2c4 r0.35"  # Pressed stone, for wet benches


# --- Next door: Specimen 9's things

def tent():
    """A pup tent, half of a regulation pair: the canvas sags between its poles and is pegged through loops."""
    w, h, d = 1.06, .86, 1.25
    out = []
    n, m = 10, 8
    for k in (-1, 1):  # A side, from the ridge to the ground.
        for inside in (0, 1):
            dots = []
            for i in range(n + 1):
                for j in range(m + 1):
                    u, v = i / n, j / m * 2 - 1
                    sag = math.sin(math.pi * u) * (1 - .55 * v * v) * .035 + .012 * math.sin(math.pi * u) * math.cos(v * 9)
                    ridge = -.022 * (1 - v * v)
                    x = k * (w / 2 * u - sag * .85 - inside * .005)
                    y = h * (1 - u) + ridge * (1 - u) - sag * .5 - inside * .004
                    peg = .022 * abs(math.sin(math.pi * 2 * (v + 1) / 2)) if i == n else 0
                    dots.append(tuple(game(x - k * peg * .4, max(y, .004) + peg, v * d / 2)))
            faces = [(a, a + 1, a + m + 2, a + m + 1) for i in range(n) for j in range(m) for a in [i * (m + 1) + j]]
            if (k > 0) == (inside == 1):
                faces = [f[::-1] for f in faces]
            mesh = bpy.data.meshes.new("side")
            mesh.from_pydata(dots, [], faces)
            out.append(kit._add("side", mesh, CANVAS if not inside else CLOTH + "#6b6848"))
        # The seam down its middle, and the loops with their pegs.
        out.append(tube([(k * (w / 2 * u - math.sin(math.pi * u) * .043 + .003), h * (1 - u) - .022 * (1 - u) - math.sin(math.pi * u) * .022 + .003, 0) for u in [i / 8 for i in range(9)]], .0035, CLOTH + "#5f5c40", sides=4))
        for z in (-d / 2 + .02, 0, d / 2 - .02):
            out.append(tube([(k * w / 2, .012, z - .014), (k * (w / 2 + .035), .014, z), (k * w / 2, .012, z + .014)], .0035, ROPE, sides=5))
            out.append(tube([(k * (w / 2 + .024), 0, z), (k * (w / 2 + .05), .085, z)], .008, WOOD, sides=6))
        # Flaps, rolled back and tied.
        roll = tube([(k * (.045 + .43 * u), h * (1 - u) * .97 - .015, d / 2 + .022 + .012 * math.sin(u * 9)) for u in [i / 7 for i in range(8)]], .03, CANVAS, sides=9)
        bend(roll, lambda p: p)
        out.append(roll)
        for u in (.3, .68):
            out.append(tube([(k * (.045 + .43 * u) + .034 * math.cos(a) * k, h * (1 - u) * .97 - .015 + .02 * math.cos(a), d / 2 + .022 + .036 * math.sin(a)) for a in [i * math.tau / 8 for i in range(9)]], .004, ROPE, sides=4))
    back = cut_out([(-w / 2, .004), (w / 2, .004), (.028, h - .05), (0, h - .02), (-.028, h - .05)], .006, CANVAS, at=(0, 0, -d / 2 + .02))
    modify(back, "SUBSURF", levels=2, render_levels=2, subdivision_type="SIMPLE")
    rumple(back, .014, .25, 3)
    modify(back, "DECIMATE", ratio=.3)
    out.append(back)
    for z in (d / 2 - .035, -d / 2 + .05):
        out += [lathe([(.014, 0), (.014, h - .02), (.009, h - .015), (.006, h + .04), (0, h + .045)], WOOD, at=(0, 0, z), sides=9), lathe([(.0155, h * .5), (.0165, h * .5 + .004), (.0165, h * .5 + .07), (.0155, h * .5 + .074)], BRASS, at=(0, 0, z), sides=9)]
    for z in (-1, 1):
        zz = d / 2 - .035 if z > 0 else -d / 2 + .05
        out += [tube([(0, h + .025, zz), (0, .03, z * (d / 2 + .34))], .0035, ROPE, sides=5), tube([(0, 0, z * (d / 2 + .33)), (0, .09, z * (d / 2 + .37))], .008, WOOD, sides=6),
                slab(.018, .05, .008, 0, h * .55, z * (d / 2 + .33 - .3 * .5), WOOD, .002, turn=(z * -30, 0, 0))]
    # A ground sheet, and what it is keeping: a tennis ball, a pencil and a tin.
    sheet_ = cut_out(rounded(w - .1, d - .06, .03), .006, CLOTH + "#4f4d38", at=(0, .016, 0), turn=(90, 0, 0))
    out += [sheet_, lathe([(0, 0), *[(.034 * math.sin(math.pi * i / 8), .034 - .034 * math.cos(math.pi * i / 8)) for i in range(1, 8)], (0, .068)], "#d9b93a r0.95", at=(.33, .02, -.4), sides=12),
            tube([(-.4, .026, -.4), (-.25, .026, -.31)], .0042, "#e0b43a r0.5", sides=6), lathe([(0, 0), (.028, 0), (.028, .05), (.03, .052), (.026, .052), (.025, .008), (0, .006)], CHROME, at=(-.36, .02, -.12), sides=14)]
    return finish(out, .16, .5)


def mirror():
    """A steel mirror in an oak frame on a cheval stand. The glass is x 0, y 0.62, z 0.021."""
    out = [cut_out(rounded(.66, 1.02, .03, 0, .62), .034, WOOD, r=.006, holes=[rounded(.545, .905, .012, 0, .62)[::-1]]), plain(.6, .96, .006, 0, .14, -.004, STEEL)]
    out[1].location.y += .008
    out.append(cut_out(rounded(.556, .916, .012, 0, .62), .008, CHROME, at=(0, 0, .014), holes=[rounded(.54, .9, .008, 0, .62)[::-1]]))
    for k in (-1, 1):  # Posts, feet and the screws it tilts on.
        out += [lathe([(.02, .03), (.02, .06), (.013, .075), (.016, .1), (.016, .55), (.02, .57), (.02, .67), (.014, .69), (.012, .72), (.018, .74), (.018, .76), (0, .775)], WOOD, at=(k * .365, 0, -.004), sides=12)]
        foot = cut_out([(-.19, 0), (-.155, 0), (-.13, .014), (.13, .014), (.155, 0), (.19, 0), (.188, .018), (.12, .034), (.05, .05), (-.05, .05), (-.12, .034), (-.188, .018)], .036, WOOD, at=(k * .365, 0, -.004), turn=(0, 90, 0), r=.004)
        out += [foot, lathe([(.006, -.02), (.006, .012), (.017, .014), (.017, .026), (0, .03)], BRASS, at=(k * .378, .62, -.004), turn=(0, 0, k * -90), sides=10)]
    out.append(slab(.71, .035, .022, 0, .045, -.004, WOOD, .005))
    return finish(out)


def hatch():
    """The pass in the habitat's glass: a steel shelf on both sides, rails and a guard with the sign on it."""
    out = []
    for z, w, d in ((.27, .42, .36), (-.43, .36, .38)):  # The shelf outside, then inside.
        out += [slab(w, .022, d, 0, .092, z, ALUMINUM, .005, 2)]
        for k in (-1, 1):
            out += [cut_out([(-d / 2 + .01, 0), (d / 2 - .04, 0), (d / 2 - .01, .092), (-d / 2 + .01, .092)], .012, IVORY, at=(k * (w / 2 - .03), 0, z), turn=(0, -90, 0), r=.002)]
        out += [slab(w - .07, .02, .012, 0, .03, z - d * .3, IVORY, .003)]
    out += [slab(.42, .016, .02, 0, .114, .443, YELLOW, .003)]
    for x in (-.115, .115):  # Runners the tray slides on.
        out += [cut_out([(-.008, 0), (.008, 0), (.008, .003), (.0025, .004), (.0025, .012), (-.0025, .012), (-.0025, .004), (-.008, .003)], .98, STEEL, at=(x, .112, -.09))]
    # Two arms carry the plate with the words.
    for x in (-.17, .17):
        out.append(tube([(x, .1, .03), (x, .42, .03), (x, .66, .036)], .008, CHROME, sides=8))
    out += [slab(.38, .13, .006, 0, .535, .044, ALUMINUM, .003), *screws([(x, y) for x in (-.175, .175) for y in (.55, .65)], .05)]
    return finish(out)


def stove():
    """The bench where Specimen 9's food is made, with a marble slab, a board, a knife, a jar of spoons and a tile back."""
    out = casework(2.0, .6, .9, 4, True, low=.09)
    out += [slab(2.04, .1, .022, 0, .9, -.305, ALUMINUM, .005)]
    out += [slab(.36, .02, .26, .15, .9, .08, WOOD, .006, 2), facing([(.012, 0), (.012, .021)], .3, .9, .18, "#1c1510 r0.95", 8)]
    out[-1].matrix_world = Matrix.Translation(game(.3, .9195, .16))
    blade = cut_out([(-.085, 0), (.09, 0), (.09, .024), (-.06, .024)], .0022, CHROME, at=(.17, .9215, .1), turn=(90, 20, 0))
    out += [blade, slab(.105, .013, .02, .29, .9205, .05, "#3a241a r0.5", .005, 2, turn=(0, 20, 0))]
    out += [lathe([(0, 0), (.045, 0), (.05, .006), (.052, .1), (.048, .17), (.052, .186), (.047, .188), (.044, .17), (.046, .02), (0, .018)], "#cfc7ae r0.35", at=(.36, .9, -.16), sides=20)]
    out.append(lathe([(.0505, .05), (.0525, .052), (.0525, .072), (.0505, .074)], "#31506b r0.35", at=(.36, .9, -.16), sides=20))
    for i, (a, way, kind) in enumerate(((0, .25, 0), (1.6, .2, 1), (2.9, .24, 0), (4.4, .2, 2))):
        x, z = .36 + math.cos(a) * .02, -.16 + math.sin(a) * .02
        tx, tz = .36 + math.cos(a) * .055, -.16 + math.sin(a) * .055
        top = .9 + .17 + way * .5
        out.append(tube([(x, .93, z), (tx, top, tz)], .0055 if kind != 1 else .004, WOOD if kind != 1 else CHROME, sides=6))
        head = lathe([(0, 0), (.012, .008), (.019, .03), (.017, .05), (0, .06)], WOOD if kind != 1 else CHROME, at=(tx, top - .008, tz), sides=8)
        bend(head, lambda p: Vector((p.x, p.y, p.z * .4)))
        out.append(head)
    # Something to dry a dish with.
    towel = sheet((.2, .56), CLOTH + "#d9d2bd", parts=(8, 22))
    def hang(p):
        t = p.z / .56 + .5
        x = p.x + .006 * math.sin(p.x * 60 + t * 3)
        if t < .5:
            return Vector((x, .64 + .28 * (t * 2) - .28 + .02, .352 + .006 * math.sin(p.x * 40)))
        return Vector((x, .66 - .26 * ((t - .5) * 2), .336))
    bend(towel, hang)
    modify(towel, "SOLIDIFY", thickness=.004)
    shift([towel], .72)
    out += [towel, rod((.58, .66, .345), (.86, .66, .345), .006, CHROME), *[rod((x, .66, .31), (x, .66, .345), .005, CHROME, 6) for x in (.58, .86)]]
    return finish(out)


def hotplate():
    """A single burner: a pressed enamel case on rubber feet. Its middle is the plate's, 0.055 below the ring."""
    out = [swell(.34, .075, .32, 0, .0095, 0, IVORY, .018, cuts=2), slab(.34, .012, .32, 0, .007, 0, CHROME, .004)]
    out += [lathe([(.105, 0), (.112, .001), (.112, .005), (.1, .007), (.02, .003), (0, .003)], CHROME, at=(0, .0835, 0), sides=26)]
    out += [lathe([(0, 0), (.013, 0), (.013, .01), (0, .01)], RUBBER, at=(x, -.0005, z), sides=8) for x in (-.13, .13) for z in (-.12, .12)]
    out += [slab(.002, .006, .1, k * .1705, .035 + i * .013, 0, SHADOW, .0005) for k in (-1, 1) for i in range(3)]
    out += [facing([(.03, 0), (.03, .002), (0, .0022)], .09, .045, .16, STEEL, 18), tube([(-.1, .03, -.16), (-.12, .02, -.22), (-.2, .006, -.24), (-.3, .006, -.2)], .0045, RUBBER, sides=6, smooth=3)]
    return finish(out)


def pail():
    """A galvanized bucket with a rolled rim and a bail."""
    out = [lathe([(0, .006), (.09, .006), (.093, 0), (.098, .002), (.104, .05), (.106, .053), (.108, .05), (.122, .2), (.127, .202), (.127, .208), (.121, .209), (.118, .2), (.093, .014), (0, .012)], M + "#b4b8b7", sides=22)]
    for k in (-1, 1):
        out += [slab(.004, .03, .034, k * .121, .165, 0, STEEL, .001), facing([(0, 0), (.005, 0), (.004, .003), (0, .004)], k * .121, .18, .008, STEEL, 6)]
    out.append(tube([(.13 * math.cos(a), .185 - .1 * math.sin(a) * .28, .13 * math.sin(a)) for a in [math.pi * i / 12 for i in range(13)]], .003, CHROME, sides=5))
    return finish(out)


def pantry():
    """Open steel shelving with a bin for flour, a crate of bottles below and lipped shelves."""
    out = [slab(1.5, 1.86, .02, 0, 0, -.19, SAND, .003)]
    for k in (-1, 1):
        out += [slab(.032, 1.86, .4, k * .734, 0, 0, IVORY, .006, 2)]
    for y in (.08, .62, 1.036, 1.436, 1.836):
        out += [slab(1.44, .02, .375, 0, y + .002, .0, IVORY, .004), slab(1.44, .034, .012, 0, y - .012, .188, IVORY, .003)]
        out += [slab(1.436, .012, .002, 0, y - .001, .1945, ALUMINUM, .0005)] if .1 < y < 1.8 else []
    out.append(slab(1.44, .08, .02, 0, 0, .15, DARK, .003))
    # A bottle crate.
    x0 = -.5
    for k in (-1, 1):
        out += [slab(.36, .058, .014, x0, .106 + j * .072, k * .14, WOOD, .003) for j in range(3)] + [slab(.014, .2, .27, x0 + k * .173, .106, 0, WOOD, .003)]
    out.append(slab(.34, .012, .27, x0, .106, 0, WOOD, .002))
    for i in range(3):
        for j in range(2):
            out += [lathe([(0, 0), (.034, 0), (.036, .006), (.036, .12), (.016, .17), (.014, .2), (.018, .203), (.018, .215), (0, .217)], "#dfe3d8 r0.2" if (i + j) % 3 else "#6b7f4c r0.2", at=(x0 - .105 + i * .105, .118, -.06 + j * .12), sides=10)]
    # A tin of flour with a clamped lid.
    out += [lathe([(0, 0), (.145, 0), (.148, .004), (.148, .02), (.144, .024), (.144, .25), (.148, .254), (.148, .262), (.151, .264), (.151, .292), (.146, .297), (.03, .303), (0, .303)], E + "#cbb98c", at=(-.12, .104, .01), sides=26),
            tube([(-.17, .404, .01), (-.165, .43, .01), (-.075, .43, .01), (-.07, .404, .01)], .006, CHROME, sides=6), wrap(-.12, .17, .01, .1455, .1, PAPER, .22, 8)]
    # The plate the name is on.
    out += [slab(.52, .12, .006, 0, 1.866, .17, ALUMINUM, .003), *[slab(.02, .05, .012, x, 1.85, .163, STEEL, .002) for x in (-.2, .2)]]
    return finish(out)


def tape_stand():
    """A tubular trolley for the tape recorder, with a wire rack of tapes on its lower shelf."""
    out = []
    for y in (.24, .86):
        out += [cut_out(rounded(.62, .46, .03, 0, 0), .018, SAND, at=(0, y + .02, 0), turn=(90, 0, 0), r=.004), cut_out(rounded(.625, .465, .032), .008, CHROME, at=(0, y + .02, 0), turn=(90, 0, 0))]
    for k in (-1, 1):  # Each end is one bent tube.
        out.append(tube([(k * .29, .06, .2), (k * .29, .88, .2), (k * .29, .925, .17), (k * .29, .93, .12), (k * .29, .93, -.12), (k * .29, .925, -.17), (k * .29, .88, -.2), (k * .29, .06, -.2)], .0115, CHROME, sides=8, smooth=2))
        out += [one for z in (-.2, .2) for one in castor(k * .29, z, .075, 25 * k)]
    for i, tone in enumerate(("8a3b2a", "c9bd9e", "31506b", "c9bd9e", "6d6c4c", "8a3b2a", "c9bd9e")):
        out += [slab(.02, .185, .185, -.2 + i * .0235, .272, 0, "#%s r0.8" % tone, .002, turn=(0, 0, -2 if i > 4 else 0)), plain(.012, .06, .001, -.2 + i * .0235, .34, .093, PAPER)]
    for z in (-.05, .05):
        out.append(tube([(-.215, .262, z), (-.215, .33, z), (-.215, .262, z), (-.03, .262, z), (-.03, .33, z)], .0022, CHROME, sides=4))
    # A folded cloth to keep the dust off.
    out += [swell(.2, .035, .3, .15, .264, 0, CLOTH + "#6f7f78", .016, (0, .004, 0), 2), swell(.19, .03, .29, .15, .296, .003, CLOTH + "#6f7f78", .014, (0, .004, 0), 2)]
    return finish(out)


def tape_recorder():
    """A portable reel-to-reel in a cloth-covered case, its lid off. The reels stand at y 0.09, x -0.105 and 0.105, z -0.035."""
    out = [swell(.47, .062, .37, 0, 0, 0, LEATHER + "#54614a", .012, cuts=1), cut_out(rounded(.44, .34, .012), .012, ALUMINUM, at=(0, .064, 0), turn=(90, 0, 0), r=.003)]
    for x in (-.225, .225):
        for z in (-.175, .175):
            out.append(swell(.024, .03, .024, x, .034, z, CHROME, .008, cuts=1))
    out += [cut_out(rounded(.13, .05, .01), .02, DARK, at=(0, .08, .09), turn=(90, 0, 0), r=.004), slab(.1, .002, .006, 0, .0905, .078, CHROME, .0005)]
    for x in (-.075, .075):
        out.append(lathe([(0, 0), (.006, 0), (.006, .014), (.008, .015), (.008, .018), (0, .019)], CHROME, at=(x, .07, .082), sides=8))
    out += [swell(.024, .014, .034, -.17 + i * .03, .07, .135, "#e6e0cc r0.35" if i else "#b8452f r0.35", .005, cuts=1) for i in range(4)]
    out += [lathe([(0, 0), (.021, 0), (.021, .004), (.014, .006), (.013, .018), (0, .019)], BAKELITE, at=(x, .07, .135), sides=14) for x in (.12, .175)]
    out.append(tube([(-.19, .084, -.03), (-.075, .084, .09), (0, .084, .105), (.075, .084, .09), (.19, .084, -.03)], .0014, "#4a3428 r0.35", sides=4))
    out += [tube([(-.07, .03, .19), (-.065, .03, .215), (.065, .03, .215), (.07, .03, .19)], .008, LEATHER + "#3c2a1e", sides=7), facing([(0, 0), (.024, 0), (.024, .003), (0, .004)], .15, .032, .185, "#3a3a34 r0.95", 16)]
    return finish(out)


def chimes():
    """The stand of the tuned bars: two trestles, a stretcher, a cross-bar to rest a mallet and felted rails.
    The bars hang at y 0.86."""
    out = []
    for k in (-1, 1):
        x = k * .33
        for z in (-1, 1):
            out.append(tube([(x, 0, z * .17), (x, .42, z * .03), (x, .8, z * .028)], .0135, WOOD, sides=8))
            out.append(lathe([(0, 0), (.017, 0), (.017, .014), (.013, .018)], RUBBER, at=(x, 0, z * .17), sides=8))
        out += [slab(.026, .045, .09, x, .4, 0, WOOD, .005), slab(.028, .06, .37, x, .785, 0, WOOD, .008, 2), slab(.022, .03, .22, x, .14, 0, WOOD, .004)]
    out += [tube([(-.33, .155, 0), (.33, .155, 0)], .0115, WOOD, sides=8)]
    for z in (-1, 1):
        rail = cut_out([(-.33, 0), (.33, 0), (.33, .026), (-.33, .026)], .022, WOOD, at=(0, .805, 0), r=.003)
        bend(rail, lambda p, z=z: Vector((p.x, p.y, p.z + z * (.105 - .11 * (p.x + .33) * .35))))
        out += [rail]
        out.append(tube([(-.32, .836, z * .105), (.32, .836, z * (.105 - .11 * .65 * .35))], .006, CLOTH + "#7a2f2a", sides=6))
    out += [slab(.7, .05, .014, 0, .8, .172, "#d8cfb4 r0.5", .003), *screws([(-.335, .825), (.335, .825)], .179, .005)]
    for i in range(6):  # A post on each side of every bar.
        x = (i - 2.5) * .105
        for z in (-1, 1):
            out.append(lathe([(.003, 0), (.003, .03), (0, .032)], CHROME, at=(x + .04, .826, z * .1), sides=5))
    return finish(out)


def specimen_drawers():
    """The cabinet of flat drawers: an oak top on a steel case with runners. The drawers come from the script."""
    out = [slab(1.36, .034, .5, 0, 1.106, 0, WOOD, .009, 2), slab(1.3, .985, .018, 0, .12, -.2, SAND, .003), slab(1.26, .1, .38, 0, 0, -.02, DARK, .004), slab(1.316, .118, .43, 0, .1, -.003, SAND, .006, 2), slab(1.316, .022, .43, 0, 1.084, -.003, SAND, .004)]
    for x in (-.647, -.2165, .2165, .647):
        out.append(slab(.022, .88, .43, x, .21, -.003, SAND, .003))
    for i in range(4):
        out.append(slab(1.28, .012, .4, 0, .973 - .105 - i * .21, -.012, SAND, .002))
    # A bell jar over some moss, and a globe on a stand.
    out += [lathe([(0, 0), (.13, 0), (.137, .008), (.137, .016), (.125, .026), (.115, .026), (.113, .02), (0, .02)], WOOD, at=(-.4, 1.14, 0), sides=26)]
    for i, (x, z, q) in enumerate(((0, 0, .13), (.045, .03, .08), (-.05, .02, .09), (.0, -.05, .09), (-.02, .055, .06))):
        out.append(rubble((q, q * .55, q), (-.4 + x, 1.166 + q * .1, z), "greenhouse_moss", i, .3, 2))
    out.append(lathe([(.112, 0), (.114, .004), (.112, .15), (.1, .19), (.075, .222), (.04, .243), (.012, .25), (.011, .262), (.017, .272), (.012, .284), (0, .287)], GLASS, at=(-.4, 1.164, 0), sides=22))
    out += [lathe([(0, 0), (.08, 0), (.083, .006), (.07, .016), (.022, .026), (.012, .04), (.016, .05), (.011, .062), (.011, .07)], WOOD, at=(.42, 1.14, 0), sides=20)]
    out += [tube([(.42 + math.sin(a) * .135, 1.34 - math.cos(a) * .135, 0) for a in [math.radians(-10 + i * 20) for i in range(10)]], .004, BRASS, sides=6)]
    return finish(out)


def world():
    """The globe itself, with land painted on its points."""
    ball = lathe([(0, 0), *[(.12 * math.sin(math.pi * i / 16), .12 - .12 * math.cos(math.pi * i / 16)) for i in range(1, 16)], (0, .24)], "#7f98a0 r0.35", sides=30)
    sharpen(ball, 180)
    land, dry = Vector(kit._linear("#a99a68")), Vector(kit._linear("#c4b88e"))
    def how(p, c):
        way = (p - Vector((0, .12, 0))).normalized()
        n = noise.noise(way * 1.7 + Vector((4, 2, 9))) + .4 * noise.noise(way * 4.1)
        return land.lerp(dry, min(1, max(0, n * 2))) if n > .1 or abs(way.y) > .94 else c
    tint(ball, how)
    ball.matrix_world = turned(0, 0, 23) @ ball.matrix_world
    ball.matrix_world = Matrix.Translation(game(.047, .012, 0)) @ ball.matrix_world
    way = Vector((-math.sin(math.radians(23)), math.cos(math.radians(23)), 0))
    return finish([ball] + [rod(tuple(Vector((0, .122, 0)) + way * k * .118), tuple(Vector((0, .122, 0)) + way * k * .137), .0045, BRASS, 7) for k in (-1, 1)], .01, .1)


def pebbles():
    """The pond: a rim of stones no two alike, dark water between them, lily pads and a flower. Its middle is the origin."""
    push = random.Random(9)
    out = [lathe([(.6, .004), (.52, .01), (.5, .0095), (0, .0095)], "#14231f r0.2", sides=26)]
    for i in range(23):
        a = i / 23 * math.tau + push.uniform(-.05, .05)
        r, q = .565 + push.uniform(-.03, .03), push.uniform(.11, .2)
        out.append(rubble((q * 1.2, q * .55, q * .85), (math.cos(a) * r, .012, math.sin(a) * r), push.choice(["#7d7a70 r0.95", "#6a695f r0.95", "#8f897a r0.95", "#5e5f5a r0.95", "#948a78 r0.95"]), i, .2, 2, (push.uniform(-12, 12), math.degrees(-a) + push.uniform(-40, 40), push.uniform(-12, 12))))
    for i in range(12):  # Smaller ones that rolled off.
        a, r, q = push.uniform(0, math.tau), push.uniform(.66, .78), push.uniform(.03, .065)
        out.append(rubble((q * 1.3, q * .7, q), (math.cos(a) * r, .012, math.sin(a) * r), push.choice(["#8f897a r0.95", "#6a695f r0.95"]), 40 + i, .2, 1))
    for x, z, q, a in ((-.2, -.12, .085, .4), (.15, .22, .1, 2.2), (.23, -.2, .06, 4), (-.05, .3, .055, 5.2)):  # Pads with a notch.
        ring = [(0, 0)] + [(q * math.cos(a + .25 + t * 5.8 / 13), q * math.sin(a + .25 + t * 5.8 / 13)) for t in range(14)]
        pad_ = cut_out(ring, .003, "#4d7040 r0.5", at=(x, .0125, z), turn=(90, 0, 0))
        tint(pad_, lambda p, c, x=x, z=z, q=q: c * (.75 + .5 * min(1, math.hypot(p.x - x, p.z - z) / q)))
        out.append(pad_)
    for ring, (n, r, up) in enumerate(((8, .05, .3), (6, .034, .85))):
        for i in range(n):
            a = i / n * math.tau + ring * .4
            leaf = cut_out([(0, 0), (.012, .4 * r), (.011, .75 * r), (0, r), (-.011, .75 * r), (-.012, .4 * r)], .0015, "#e6d3dc r0.5", turn=(90 - math.degrees(up), math.degrees(a), 0), at=(.15, .017, .22))
            out.append(leaf)
    out.append(lathe([(0, 0), (.01, .004), (.008, .016), (0, .018)], "#e0b43a r0.95", at=(.15, .02, .22), sides=8))
    return finish(out, .07, .6)


SAND_SPOTS = [(-2.5, -.03, .48), (-2.05, -.1, .48), (-1.6, -.22, .52), (-1.0, -.3, .6), (-.3, -.32, .7), (.4, -.15, .6), (.95, .2, .5), (1.35, .6, .42), (-2.35, -.9, .45), (.45, -.95, .62)]


def path():
    """The sand Specimen 9 walks on, trodden into one patch with a thin uneven edge. Its places are those of the enclosure."""
    step = .09

    def away(x, z):
        near = -.1 * math.log(sum(math.exp(-(math.hypot(x - a, z - b) - r) / .1) for a, b, r in SAND_SPOTS))
        return near + .05 + .07 * noise.noise(Vector((x * 2.3, z * 2.3, 4))) + .025 * noise.noise(Vector((x * 9, z * 9, 1)))
    cells = {(i, j) for i in range(-34, 24) for j in range(-22, 14) if away((i + .5) * step, (j + .5) * step) < 0}
    dots, faces, known = [], [], {}
    for i, j in sorted(cells):
        ring = []
        for u, v in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)):
            if (u, v) not in known:
                x, z = u * step, v * step
                rim = any((u - a, v - b) not in cells for a in (0, 1) for b in (0, 1))
                if rim:
                    for _ in range(6):
                        d = away(x, z)
                        gx, gz = (away(x + .01, z) - d) / .01, (away(x, z + .01) - d) / .01
                        long = max(gx * gx + gz * gz, .2)
                        x, z = x - d * gx / long, z - d * gz / long
                known[(u, v)] = len(dots)
                dots.append(tuple(game(x, -.004 if rim else .006 + .006 * noise.noise(Vector((x * 3, z * 3, 0))), z)))
            ring.append(known[(u, v)])
        faces.append(ring)
    mesh = bpy.data.meshes.new("path")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("path", mesh, "greenhouse_sand")
    if thing.data.polygons[0].normal.z < 0:
        thing.data.flip_normals()
    return [thing]


def boulder(w, h, d, seed):
    """A rock half in the ground, with moss where rain would stand."""
    stone = rubble((w, h * 1.5, d), (0, h * .28, 0), "lab_life_rock #b9b2a4", seed, .3, 3)
    moss, dust = Vector(kit._linear("#6f8a45")), Vector(kit._linear("#8f8674"))
    bpy.context.view_layer.update()
    def how(p, c):
        up = p.y / h
        n = noise.noise(p * 9 + Vector((seed, 0, 0)))
        return c.lerp(moss, min(1, max(0, (up - .55) * 3 + n * 1.3))) if up > .3 else c.lerp(dust, .5) * (.55 + up)
    tint(stone, how)
    return finish([stone], .12, .4)


def log():
    """A fallen trunk, 1.15 m along x, with bark, a sawn end and shelves of fungus."""
    n, m = 18, 16
    dots, faces = [], []
    for i in range(n + 1):
        x = (i / n - .5) * 1.15
        for j in range(m):
            a = j / m * math.tau
            r = .105 + .014 * math.sin(i * .7) + .009 * noise.noise(Vector((x * 3, math.cos(a) * 2, math.sin(a) * 2))) * 2 + .008 * (j % 2) * (1 if 0 < i < n else .5)
            dots.append(tuple(game(x, .1 + r * math.sin(a), r * math.cos(a))))
    for i in range(n):
        for j in range(m):
            k = (j + 1) % m
            faces.append((i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j))
    mesh = bpy.data.meshes.new("log")
    mesh.from_pydata(dots, [], faces)
    trunk = kit._add("log", mesh, "#64503c r0.95")
    tidy(trunk)
    tint(trunk, lambda p, c: c * (.7 + .6 * (.5 + .5 * noise.noise(Vector((p.x * 5, p.y * 40, p.z * 40))))) if noise.noise(p * 7) < .25 or p.y < .13 else Vector(kit._linear("#5c7038")))
    out = [trunk]
    for k in (-1, 1):
        for r, tone in ((.105, "#b8935f"), (.07, "#a37c4a"), (.066, "#bd9a68"), (.034, "#a37c4a"), (.03, "#c4a270")):
            out.append(lathe([(r, 0), (0, .001)], tone + " r0.95", at=(k * (.573 + (.105 - r) * .02), .1, 0), turn=(0, 0, -90 * k), sides=16))
    for x, y, a, q in ((-.2, .12, 25, .06), (-.13, .15, 40, .045), (-.27, .16, 45, .04), (.25, .13, 30, .055)):
        cap = lathe([(0, 0), (q * .7, .001), (q, .006), (q * .8, .014), (0, .02)], "#c9a06a r0.95", at=(x, y, .095), sides=10)
        tint(cap, lambda p, c, x=x, q=q, y=y: c * (.6 + .6 * min(1, math.hypot(p.x - x, p.z - .095) / q)))
        out.append(cap)
    out.append(tube([(.05, .17, .03), (.09, .26, .05), (.1, .31, .09)], .018, "#5a4634 r0.95", sides=7))
    return finish(out, .1, .4)


# --- The laboratory

def island():
    """The bench in the middle, open to both sides, with gas and air cocks down its middle."""
    out = casework(3.0, .8, .92, 5, True, both=True)
    for x in (-1.2, -.25, .85):  # Double cocks on a post.
        if x == -1.2 or True:
            z = .02 if x != .85 else .02
            out += [lathe([(.024, 0), (.024, .005), (.011, .009), (.011, .06), (.015, .064), (.015, .082), (0, .086)], CHROME, at=(x, .92, z), sides=12)]
            for k in (-1, 1):
                out += [tube([(x, .993, z), (x, .993, z + k * .032), (x, .985, z + k * .06)], .006, CHROME, sides=7), tube([(x, .985, z + k * .056), (x, .974, z + k * .078)], .0045, CHROME, sides=6), slab(.034, .007, .009, x, 1.0, z + k * .032, "#b8452f r0.35" if x < 0 else "#e0b01c r0.5", .002)]
    # Drip cup at one end, and a strip of outlets under the shelf
    out += [slab(2.0, .055, .05, .25, .92, -.27, ALUMINUM, .006, 2)]
    for i in range(5):
        out += [slab(.05, .034, .003, -.55 + i * .4, .93, -.244, BAKELITE, .001)] + [plain(.004, .009, .001, -.55 + i * .4 + k * .008, .943, -.2422, "#77736a r0.5") for k in (-1, 1)]
    return finish(out)


def reagents():
    """The shelves over the middle bench: two of plate glass between steel posts, with rails, bottles and flasks.
    Their tops are at y 0.425 and 0.725 above the bench."""
    out = []
    for x in (-1.08, 0, 1.08):
        out += [slab(.036, .74, .036, x, 0, 0, ALUMINUM, .006, 2), slab(.07, .012, .16, x, 0, 0, ALUMINUM, .004)]
        for y in (.375, .675):
            out.append(cut_out([(-.1, .025), (.1, .025), (.1, .012), (.018, -.03), (-.018, -.03), (-.1, .012)], .012, ALUMINUM, at=(x, y, 0), turn=(0, 90, 0), r=.002))
        out.append(lathe([(0, 0), (.02, 0), (.02, .006), (0, .012)], ALUMINUM, at=(x, .74, 0), sides=12))
    for y in (.4, .7):
        out.append(slab(2.2, .022, .22, 0, y, 0, WOOD, .005, 2))
        for k in (-1, 1):
            out.append(rod((-1.08, y + .062, k * .105), (1.08, y + .062, k * .105), .0045, CHROME, 6))
            out += [rod((x, y + .02, k * .105), (x, y + .062, k * .105), .004, CHROME, 5) for x in (-1.08, -.36, .36, 1.08)]
    push = random.Random(5)
    x = -1.0
    for i in range(10):
        r = push.choice([.03, .036, .042])
        x += r
        out += bottle(x, .422, push.uniform(-.02, .02), LIQUIDS[i % 6] if i % 4 else "#6b3d1c r0.2", push.uniform(.13, .18), r, "#dfe5e2 r0.2" if i % 3 else BAKELITE)
        x += r + .012
    for i, (r, k) in enumerate(((.055, 0), (.042, 1), (.05, 0), (.04, 2), (.045, 0), (.05, 3), (.05, 1))):
        x = .13 + i * .135
        if k == 0:
            out += erlen(x, .422, 0, r, LIQUIDS[(i * 2 + 1) % 6], .35 + .1 * (i % 3))
        elif k == 1:
            out += globe(x, .422, 0, r, LIQUIDS[(i + 3) % 6])
        elif k == 2:
            out += measure(x, .422, .01, .02, .2, LIQUIDS[i % 6])
        else:
            out += beaker(x, .422, 0, r, .12, LIQUIDS[1], .5)
    return finish(out, .07)


def tube_rack():
    """Twelve test tubes in a wooden rack."""
    out = [cut_out(rounded(.3, .07, .006), .012, WOOD, at=(0, y, 0), turn=(90, 0, 0), r=.002) for y in (.012, .086)] + [slab(.012, .1, .07, k * .148, 0, 0, WOOD, .003) for k in (-1, 1)]
    for i in range(7):
        x = -.111 + i * .037
        out += [lathe([(0, .018), (.006, .021), (.0085, .029), (.0085, .135), (.0105, .137), (.0105, .14), (.008, .14)], GLASS, at=(x, 0, 0), sides=8), lathe([(0, .02), (.0055, .023), (.0078, .031), (.0078, .06 + .012 * (i % 4)), (0, .06 + .012 * (i % 4))], LIQUIDS[(i * 5 + 2) % 6], at=(x, 0, 0), sides=8)]
    return finish(out, .05)


def pencils():
    out = [lathe([(0, .002), (.036, 0), (.038, .004), (.038, .09), (.04, .092), (.035, .092), (.034, .006), (0, .006)], "#c9d2cc r0.35", sides=16)]
    for i, (a, tone) in enumerate(((.3, "e0b43a"), (1.7, "b8452f"), (3.1, "e0b43a"), (4.6, "31506b"))):
        x, z = math.cos(a), math.sin(a)
        out += [tube([(-x * .012, .008, -z * .012), (x * .034, .15, z * .034)], .0042, "#%s r0.5" % tone, sides=6), tube([(x * .034, .15, z * .034), (x * .0375, .16, z * .0375)], .003, "#d9b98a r0.95", sides=5)]
    return finish(out, .05)


def wet_bench():
    """The second bench: open below for stools on one side, with a balance in its case, glassware drying and slides."""
    out = casework(2.4, .8, .92, 4, True, both=True, front=E + "#c3ad84")
    # A pegboard for drying glass, upright down the middle, dripping into a trough.
    out += [slab(1.0, .62, .02, -.55, .98, 0, IVORY, .006, 2), slab(1.04, .05, .16, -.55, .92, 0, ALUMINUM, .006, 2)]
    for k in (-1, 1):
        for i in range(6):
            for j in range(3):
                x, y = -.55 - .4 + i * .16, 1.13 + j * .17
                out.append(tube([(x, y, k * .008), (x, y + .035, k * .1)], .0045, WOOD, sides=6))
                if (i * 7 + j * 5 + (k > 0) * 3) % 4 != 1:
                    kind = (i + j * 2) % 3
                    r = .036 + .006 * ((i + j) % 2)
                    body = [(r, r * .1), (r * .3, r * 1.7), (r * .28, r * 2.2), (r * .34, r * 2.3)] if kind == 0 else ([(r * .8, .004), (r * .8, r * 2), (r * .86, r * 2.05)] if kind == 1 else [(r * .7, r * .3), (r, r), (r * .7, r * 1.7), (r * .26, r * 2), (r * .26, r * 2.9), (r * .34, r * 2.95)])
                    glass = lathe([(0, 0), (body[0][0] * .9, 0), *body], GLASS, sides=12)
                    top = body[-1][1]
                    # Upside down on its peg.
                    glass.matrix_world = Matrix.Translation(game(x, y + .036 + .002, k * .1)) @ turned(k * 20, 0, 0) @ Matrix.Translation(game(0, 0, 0)) @ turned(180, 0, 0) @ Matrix.Translation(game(0, -top * .25 - r * 1.2, 0))
                    out.append(glass)
    return finish(out, .07)


def balance():
    """A chemist's balance in a glazed mahogany case, 0.44 wide."""
    out = [slab(.46, .05, .27, 0, .012, 0, OAK + "#8a4a2c", .008, 2), slab(.46, .024, .27, 0, .44, 0, OAK + "#8a4a2c", .008, 2)]
    out += [lathe([(0, 0), (.014, 0), (.016, .012), (0, .012)], BRASS, at=(x, 0, z), sides=10) for x in (-.19, .19) for z in (-.1, .1)]
    out += [slab(.02, .38, .02, x, .061, z, OAK + "#8a4a2c", .004) for x in (-.21, .21) for z in (-.115, .115)]
    out += [plain(.4, .376, .003, 0, .063, k * .118, GLASS) for k in (-1, 1)] + [plain(.003, .376, .21, k * .212, .063, 0, GLASS) for k in (-1, 1)]
    out += [slab(.38, .008, .2, 0, .062, 0, "#1d1d1d r0.35", .002), lathe([(.02, 0), (.02, .006), (.009, .012), (.008, .25), (.012, .256), (0, .262)], BRASS, at=(0, .07, 0), sides=12)]
    beam = cut_out([(-.15, -.004), (-.02, -.012), (.02, -.012), (.15, -.004), (.15, .004), (.02, .02), (-.02, .02), (-.15, .004)], .006, BRASS, at=(0, .335, .008), holes=[[(-.1, 0), (-.03, .008), (-.03, -.004)], [(.1, 0), (.03, -.004), (.03, .008)]])
    out += [beam, tube([(0, .33, .012), (0, .13, .014)], .0012, BRASS, sides=4), slab(.07, .024, .003, 0, .11, .016, PAPER, .001)]
    for k in (-1, 1):
        x = k * .148
        out += [tube([(x, .335, .008), (x - .034, .15, .008)], .0009, BRASS, sides=3), tube([(x, .335, .008), (x + .034, .15, .008)], .0009, BRASS, sides=3), lathe([(0, 0), (.03, .001), (.04, .006), (.041, .008), (.03, .004), (0, .003)], BRASS, at=(x, .144, .008), sides=16)]
    out += [lathe([(0, 0), (.008, 0), (.008, .016), (.004, .018), (.006, .024), (0, .026)], BRASS, at=(.148, .148, .008), sides=9)]
    out += [facing([(0, 0), (.014, 0), (.016, .008), (.012, .018), (0, .02)], 0, .037, .135, BRASS, 14)]
    # Its weights, in a block.
    out += [slab(.13, .022, .06, .33, 0, .06, OAK + "#8a4a2c", .004)] + [lathe([(0, 0), (.0055 + i * .0014, 0), (.0055 + i * .0014, .01 + i * .003), (.003, .013 + i * .003), (.004, .018 + i * .003), (0, .02 + i * .003)], BRASS, at=(.28 + i * .025, .022, .06), sides=9) for i in range(5)]
    return finish(out, .06)


def slides():
    """A little cabinet of slide trays, some pulled out, and a wash bottle beside it."""
    out = [slab(.24, .2, .22, 0, 0, 0, WOOD, .006, 2)]
    for i in range(6):
        out += [slab(.21, .025, .012, 0, .018 + i * .0285, .112 + (.03 if i == 3 else 0), OAK + "#8e5f38", .003), lathe([(0, 0), (.005, 0), (.007, .008), (0, .011)], BRASS, at=(0, .03 + i * .0285, .118 + (.03 if i == 3 else 0)), turn=(90, 0, 0), sides=8), plain(.05, .012, .001, -.065, .024 + i * .0285, .1185 + (.03 if i == 3 else 0), PAPER)]
    out += globe(.24, 0, .02, .045, "#c9d3cf r0.2", 1.2)
    out += [tube([(.24, .1, .02), (.24, .2, .02), (.27, .215, .02), (.31, .17, .02)], .0035, "#dfe5e2 r0.2", sides=6), lathe([(.017, 0), (.015, .016), (0, .017)], "#7a4a34 r0.95", at=(.24, .145, .02), sides=10)]
    return finish(out, .06)


def burette():
    """A ring stand with a burette over a flask."""
    out = [slab(.16, .014, .24, 0, 0, 0, E + "#2e2f2e", .005, 2), rod((0, .014, -.08), (0, .72, -.08), .005, CHROME)]
    out += [slab(.026, .024, .024, 0, .5, -.08, CHROME, .004), rod((0, .512, -.08), (0, .512, .01), .0045, CHROME, 6), lathe([(.013, 0), (.0145, .003), (.0145, .016), (.013, .018)], CHROME, at=(0, .503, .02), sides=12)]
    out += [lathe([(0, .19), (.003, .19), (.003, .25), (.0095, .27), (.0095, .7), (.011, .702)], GLASS, at=(0, 0, .02), sides=10), lathe([(0, .272), (.0082, .272), (.0082, .6), (0, .6)], "#8a4a6a r0.2", at=(0, 0, .02), sides=8), slab(.03, .006, .006, 0, .24, .02, "#dfe5e2 r0.2", .001)]
    return finish(out + erlen(0, .014, .02, .042, "#e3c8d4 r0.2", .3), .05)


def glove_box():
    """The cabinet with the leaning window. The ports are at x -0.27 and 0.27, y 1.19 and the floor inside at y 0.985."""
    out = casework(1.3, .62, .92, 3)
    enamel = IVORY
    side = [(.34, 0), (-.335, 0), (-.335, .405), (-.085, .86), (.34, .86)]  # Front to the left, seen from +X.
    for k in (-1, 1):
        out.append(cut_out(side, .035, enamel, at=(k * .612, .965, 0), turn=(0, 90, 0), r=.006))
    out += [slab(1.24, .03, .66, 0, .955, .003, STEEL, .005), slab(1.2, .84, .02, 0, .97, -.325, enamel, .004), plain(1.18, .8, .004, 0, .99, -.313, "#dcd8c8 r0.5"), slab(1.215, .024, .43, 0, 1.802, -.127, enamel, .006, 2)]
    # The front plate, cut for the ports.
    out.append(cut_out(rounded(1.2, .42, .012, 0, .195), .02, enamel, at=(0, .98, .326), r=.003, holes=[circle(.088, k * .27, .21, 26)[::-1] for k in (-1, 1)]))
    for k in (-1, 1):
        x = k * .27
        out += [facing([(.086, -.006), (.086, .02), (.092, .024), (.118, .024), (.124, .018), (.124, .004), (.13, 0)], x, 1.19, .336, ALUMINUM, 28), facing([(.085, -.02), (.0875, .021), (.084, .024), (.081, .02)], x, 1.19, .336, RUBBER, 28)]
        for i in range(8):
            a = math.tau * (i + .5) / 8
            out.append(facing([(.0075, 0), (.0075, .005), (.004, .006), (.004, .011), (0, .012)], x + math.cos(a) * .106, 1.19 + math.sin(a) * .106, .359, CHROME, 6, crease=20))
    lean = math.degrees(math.atan2(.25, .455))
    long = math.hypot(.25, .455)
    mid = (0, .97 + .405 + .455 / 2, .335 - .125)
    # A gasket and a frame screwed over the window.
    frame = cut_out(rounded(1.2, long, .02), .016, ALUMINUM, r=.003, holes=[rounded(1.1, long - .09, .02)[::-1]])
    rubber = cut_out(rounded(1.124, long - .066, .024), .02, RUBBER, holes=[rounded(1.094, long - .096, .02)[::-1]])
    pane = plain(1.12, long - .07, .004, 0, -(long - .07) / 2, -.004, GLASS)
    dots = [screw(x, y, .008, .005, CHROME) for x in [-.57 + i * .19 for i in range(7)] for y in (-long / 2 + .022, long / 2 - .022)] + [screw(k * .576, 0, .008, .005, CHROME) for k in (-1, 1)]
    for one in [frame, rubber, pane, *dots]:
        one.matrix_world = Matrix.Translation(game(*mid)) @ turned(-lean, 0, 0) @ one.matrix_world
    out += [frame, rubber, pane, *dots]
    out += [plain(1.0, .008, .09, 0, 1.79, -.13, "lab_life_glow"), slab(1.04, .014, .13, 0, 1.79, -.13, ALUMINUM, .003)]
    out[-1].location.z += .006
    # On the roof: the air duct with its bands, a filter and a gauge.
    out += [tube([(.42, 1.826, -.16), (.42, 1.95, -.16), (.42, 2.2, -.16), (.42, 2.4, -.2), (.42, 2.55, -.28), (.42, 2.75, -.29), (.42, 3.0, -.29)], .05, ALUMINUM, sides=14, smooth=2)]
    out += [lathe([(.07, 0), (.072, .008), (.056, .014), (.052, .05), (.056, .052), (.056, .062), (.051, .064)], STEEL, at=(.42, 1.822, -.16), sides=18), lathe([(.051, 0), (.056, .002), (.056, .014), (.051, .016)], STEEL, at=(.42, 2.14, -.16), sides=16)]
    out += [lathe([(0, 0), (.085, 0), (.09, .006), (.09, .1), (.084, .112), (.03, .116), (.03, .14), (0, .142)], E + "#98968a", at=(-.36, 1.822, -.14), sides=20)] + [lathe([(.0905, 0), (.0925, .002), (.0925, .008), (.0905, .01)], STEEL, at=(-.36, 1.836 + i * .022, -.14), sides=20) for i in range(4)]
    out += [tube([(-.33, 1.96, -.14), (-.2, 1.97, -.14), (-.06, 1.93, -.14), (-.05, 1.822, -.14)], .009, STEEL, sides=7, smooth=2)]
    # A gauge on the front, a valve each side and the warning band
    out += [facing([(.04, 0), (.04, .02), (.036, .024), (.034, .018), (0, .018)], 0, 1.27, .336, CHROME, 20), facing([(0, 0), (.034, 0)][::-1], 0, 1.27, .3546, PAPER, 18), slab(.0018, .024, .001, .005, 1.268, .3555, "#a03028 r0.5", .0004, turn=(0, 0, -30))]
    out += [facing([(0, 0), (.008, 0), (.008, .016), (.02, .018), (.02, .026), (0, .028)], k * .09, 1.12, .336, "#b8452f r0.35", 12) for k in (-1, 1)]
    out += [plain(1.2, .026, .002, 0, .988, .3365, MAGENTA), plain(1.2, .008, .002, 0, 1.016, .3365, YELLOW)]
    # Inside: a cushion, a scale and a dish.
    out += [swell(.2, .024, .2, 0, .986, -.04, CLOTH + "#3f4a54", .011, (0, .004, 0), 2), slab(.3, .003, .028, .32, .987, .09, "#e0c98a r0.5", .001, turn=(0, 12, 0)), lathe([(0, 0), (.03, 0), (.036, .012), (.037, .016), (.033, .013), (.028, .004), (0, .003)], CHROME, at=(-.4, .986, -.14), sides=16)]
    return finish(out)


def xray():
    """A row of three view boxes on the wall, over a rack of films. The panels are at y 1.26 to 1.78, z 0.1."""
    out = [cut_out(rounded(1.46, .68, .03, 0, 1.52), .085, IVORY, at=(0, 0, .0545), r=.008), slab(1.36, .575, .003, 0, 1.2325, .0975, SHADOW, .001)]
    out += [cut_out(rounded(1.38, .6, .02, 0, 1.52), .01, ALUMINUM, at=(0, 0, .101), r=.003, holes=[rounded(1.31, .53, .012, 0, 1.52)[::-1]])]
    out += [slab(.2, .006, .05, x, 1.861, .05, SHADOW, .001) for x in (-.4, 0, .4)] + screws([(x, y) for x in (-.7, .7) for y in (1.22, 1.52, 1.82)], .098)
    out += [slab(.075, .11, .055, .77, 1.34, .029, STEEL, .008, 2), slab(.014, .03, .02, .77, 1.388, .06, BAKELITE, .003, turn=(-20, 0, 0)), rod((.77, 1.45, .02), (.77, 3.46, .02), .0095, ALUMINUM), *[slab(.045, .018, .016, .77, y, .016, STEEL, .003) for y in (1.7, 2.4, 3.1)]]
    out += [cut_out([(-.2, 0), (-.03, 0), (-.03, .18), (-.045, .18), (-.045, .015), (-.185, .015), (-.185, .09), (-.2, .09)], 1.36, SAND, at=(0, .72, 0), turn=(0, 90, 0), r=.002)]
    out += [cut_out([(-.2, 0), (-.03, 0), (-.03, .18), (-.2, .09)], .012, SAND, at=(k * .674, .72, 0), turn=(0, 90, 0), r=.002) for k in (-1, 1)]
    out += [slab(.004, .11, .14, -.6 + i * .15, .735, .115, ALUMINUM, .0015) for i in range(9)]
    out += [cut_out([(-.19, .72), (-.03, .72), (-.03, .52)], .02, STEEL, at=(x, 0, 0), turn=(0, 90, 0), r=.003) for x in (-.5, .5)]
    return finish(out)


def garden():
    """The potting bench under its lamps. The top is at y 0.9 and the pots' packets hang on the back."""
    out = []
    for i in range(4):
        out.append(slab(3.0, .036, .168, 0, .862, -.256 + i * .171, WOOD if i % 2 else OAK + "#a5724a", .004))
    out += [slab(3.02, .075, .022, 0, .862, k * .345, OAK + "#96653c", .004) for k in (-1, 1)] + [slab(.022, .075, .67, k * 1.5, .862, 0, OAK + "#96653c", .004) for k in (-1, 1)]
    for x in (-1.42, 0, 1.42):
        for z in (-.28, .28):
            out += [slab(.05, .86, .05, x, .004, z, STEEL, .006), slab(.07, .006, .07, x, 0, z, STEEL, .002)]
        out += [slab(.03, .04, .56, x, .26, 0, STEEL, .004), slab(.03, .04, .56, x, .815, 0, STEEL, .004)]
    for i in range(5):  # Slats below
        out.append(slab(2.9, .018, .095, 0, .3, -.23 + i * .115, OAK + "#a5724a", .003))
    for x in (-1.42, 1.42):
        out += [tube([(x, .9, -.31), (x, 1.9, -.31), (x, 1.98, -.28), (x, 2.0, -.2), (x, 2.0, .16)], .014, STEEL, sides=8, smooth=2)]
    out += [rod((-1.42, 1.5, -.31), (1.42, 1.5, -.31), .009, STEEL), rod((-1.42, 2.0, .0), (1.42, 2.0, .0), .009, STEEL)]
    for x in (-.69, .69):  # Lamps in pressed reflectors on chains
        out.append(cut_out([(-.15, 0), (-.145, -.004), (-.06, .055), (.06, .055), (.145, -.004), (.15, 0), (.065, .062), (-.065, .062)], 1.3, IVORY, at=(x, 1.9, .06), turn=(0, 90, 0)))
        out += [cut_out([(-.15, 0), (-.06, .06), (.06, .06), (.15, 0)], .006, IVORY, at=(x + k * .652, 1.9, .06), turn=(0, 90, 0)) for k in (-1, 1)] + [slab(1.1, .03, .08, x, 1.958, .06, IVORY, .006)]
        out += [lathe([(0, 0), (.016, 0), (.016, 1.22), (0, 1.22)], "lab_life_glow", at=(x + .61, 1.915, .06 + dz), turn=(0, 0, 90), sides=10) for dz in (-.055, .055)]
        out += [slab(.02, .04, .15, x + k * .625, 1.9, .06, "#e6e0cc r0.5", .004) for k in (-1, 1)]
        out += [rod((x + k * .4, 1.985, .03), (x + k * .4, 2.01, .0), .003, CHROME, 5) for k in (-1, 1)]
    # The board with the packets, spare pots and a trowel
    out += [slab(.74, .17, .014, -.96, 1.34, -.325, WOOD, .004), slab(.72, .012, .05, -.96, 1.35, -.3, WOOD, .003), slab(.72, .024, .006, -.96, 1.35, -.276, WOOD, .002)]
    out += [slab(.03, .2, .012, x, 1.32, -.338, STEEL, .002) for x in (-1.25, -.67)]
    for x, n in ((.42, 5), (.7, 3)):
        for i in range(n):
            out.append(lathe([(0, .004), (.055, 0), (.064, .003), (.086, .115), (.094, .117), (.097, .145), (.09, .147), (.086, .12), (.08, .1)], "#a8644a r0.95", at=(x + .004 * (i % 2), .318 + i * .032, .02), turn=(0, i * 37, 0), sides=18))
    out += shift([cut_out([(-.028, 0), (.028, 0), (.03, .06), (.018, .115), (0, .135), (-.018, .115), (-.03, .06)], .002, STEEL, turn=(80, 0, 0), at=(0, .01, 0)), tube([(0, .012, 0), (0, .03, -.03), (0, .03, -.06)], .005, STEEL, sides=6), lathe([(0, 0), (.012, .004), (.014, .05), (.01, .1), (0, .105)], WOOD, at=(0, .03, -.05), turn=(-90, 0, 0), sides=10)], 1.2, .9, -.16, 60)
    return finish(out)


def pot():
    """A clay pot on its saucer, with a name stake. The earth is at y 0.128."""
    out = [lathe([(0, .008), (.06, .006), (.066, .01), (.085, .112), (.093, .114), (.097, .118), (.098, .142), (.095, .146), (.089, .146), (.0865, .13), (.0855, .11)], "#a8644a r0.95", sides=22),
           lathe([(0, 0), (.088, 0), (.092, .003), (.107, .016), (.105, .019), (.1, .017), (.088, .007), (0, .006)], "#9c5c44 r0.95", sides=22), plain(.05, .035, .0015, 0, .055, .0795, PAPER, turn=(10, 0, 0))]
    tint(out[0], lambda p, c: c.lerp(Vector(kit._linear("#cdb8a0")), max(0, noise.noise(p * 22) * .8)) if p.y < .1 else c)
    return finish(out, .05)


def watering_can():
    """An enameled can with a long spout and a brass rose. It holds water at -x."""
    tin = E + "#34566f"
    out = [lathe([(0, .004), (.072, 0), (.078, .003), (.08, .008), (.077, .014), (.075, .13), (.078, .134), (.076, .138), (.07, .14), (.066, .138), (.064, .12), (0, .11)], tin, sides=22)]
    hood = cut_out([(-.075, 0), (0, 0), (.02, .035), (0, .05), (-.04, .04), (-.07, .015)][::1], .005, tin, at=(0, .137, 0), turn=(0, 0, 0))
    out += [tube([(-.066, .03, 0), (-.105, .06, 0), (-.145, .12, 0), (-.185, .2, 0)], .0105, tin, sides=9, smooth=3), lathe([(.01, 0), (.013, .004), (.032, .034), (.033, .038), (0, .046)], BRASS, at=(-.183, .195, 0), turn=(0, 0, 38), sides=16)]
    bpy.data.objects.remove(hood)
    out += [cut_out([(0, -.0755), (.03, -.069), (.055, -.052), (.072, -.02), (.0755, 0), (.072, .02), (.055, .052), (.03, .069), (0, .0755), (-.01, .07), (-.01, -.07)][::1], .003, tin, at=(0, .137, 0), turn=(90, 0, 0))]
    out += [tube([(.074, .03, 0), (.115, .045, 0), (.128, .09, 0), (.105, .15, 0), (.07, .135, 0)], .007, tin, sides=8, smooth=3), tube([(.05, .137, 0), (.045, .21, 0), (-.01, .235, 0), (-.055, .2, 0), (-.066, .135, 0)], .0065, tin, sides=8, smooth=3), rod((-.07, .1, 0), (-.128, .1, 0), .003, tin, 5)]
    return finish(out, .06)


def wash():
    """A sink bench with a deep steel basin, a soap dish and a stone splashback. The basin is at x 0, z 0.03."""
    out = casework(1.7, .56, .86, 3, top=ACID, hole=(0, .05, .5, .32))
    out += [slab(1.74, .64, .016, 0, .86, -.288, ACID, .005, 2), slab(1.74, .014, .024, 0, 1.5, -.286, ALUMINUM, .004)]
    # A nail brush, a cake of soap, and a rack of beakers left to dry
    out += [cut_out(rounded(.12, .08, .02), .014, "#e4e0d4 r0.35", at=(-.42, .867, .05), turn=(90, 0, 0), r=.004), swell(.075, .022, .05, -.42, .873, .05, "#d9c88a r0.5", .01, cuts=1), swell(.09, .022, .042, .4, .872, .02, WOOD, .008, cuts=1), slab(.08, .014, .034, .4, .86, .02, "#d8cfa8 r0.95", .003)]
    for i, (x, z, r) in enumerate(((.62, -.1, .036), (.72, -.08, .042), (.64, .06, .03), (.74, .07, .034))):
        out += [lathe([(r * 1.06, 0), (r, .003), (r, r * 2.3), (r * .9, r * 2.4), (0, r * 2.4)], GLASS, at=(x, .866, z), sides=14)]
    out.append(cut_out(rounded(.26, .3, .02), .006, "#8f9a90 r0.95", at=(.68, .863, -.01), turn=(90, 0, 0)))
    return finish(out)


def soap():
    """A wall dispenser: a globe of green soap under an enamel bracket. Its middle is the prop's SOAP."""
    out = [swell(.1, .12, .085, 0, .02, -.002, IVORY, .016, cuts=1), slab(.12, .2, .012, 0, -.02, -.045, CHROME, .005, 2)]
    out += [lathe([(0, -.082), (.02, -.08), (.036, -.062), (.041, -.036), (.036, -.01), (.024, .008), (.022, .024)], "#7f9a5a r0.2", at=(0, 0, .005), sides=18), lathe([(.024, .006), (.027, .008), (.027, .022), (.024, .024)], CHROME, at=(0, 0, .005), sides=16)]
    return finish(out, .05)


def towels():
    """A towel cabinet of enameled steel with a slot in its foot. Its middle is the prop's TOWELS."""
    out = [swell(.29, .33, .125, 0, -.105, 0, IVORY, .018, cuts=2), slab(.29, .012, .003, 0, .16, .0625, SHADOW, .001), slab(.21, .026, .02, 0, -.106, .05, CHROME, .005, 2), slab(.18, .008, .004, 0, -.1, .0605, SHADOW, .001)]
    out += [facing([(0, 0), (.01, 0), (.01, .004), (0, .005)], 0, .195, .0625, CHROME, 12), slab(.0015, .009, .001, 0, .1905, .067, SHADOW, .0004)]
    return finish(out, .05)


def cupboard():
    """A wall cupboard, 0.6 wide, with a shelf, bottles, towels and a tin. Its door comes from the script."""
    out = [slab(.018, .62, .315, k * .291, 0, 0, IVORY, .004) for k in (-1, 1)] + [slab(.566, .018, .311, 0, y, 0, IVORY, .003) for y in (.002, .6)]
    out += [slab(.57, .59, .008, 0, .014, -.152, E + "#d8d2bd", .001), slab(.562, .012, .28, 0, .3, -.01, IVORY, .003)]
    for i, (r, h, m) in enumerate(((.036, .17, "#c9d3cf r0.2"), (.034, .15, "#6b3d1c r0.2"), (.04, .19, "#7a4a34 r0.2"), (.032, .14, "#8a9a4c r0.2"), (.036, .17, "#6b3d1c r0.2"))):
        out += bottle(-.2 + i * .1, .019, -.04 + .03 * (i % 2), m, h, r)
    for i in range(4):
        out.append(swell(.2, .046, .17, -.13 + .004 * (i % 2), .312 + i * .046, -.03, CLOTH + "#e2dece", .02, (0, .003, 0), 1))
    out += [lathe([(0, 0), (.06, 0), (.06, .09), (.063, .092), (.063, .112), (.02, .118), (.008, .118), (.008, .13), (.014, .135), (0, .14)], CHROME, at=(.12, .312, -.02), sides=20), lathe([(0, 0), (.04, 0), (.04, .07), (.041, .072), (0, .074)], "#b8452f r0.5", at=(.22, .312, .02), sides=16)]
    return finish(out, .07)


def cupboard_door():
    """Its door, hung at the left: x 0 to 0.58."""
    out = [slab(.58, .6, .02, .29, 0, 0, IVORY, .006, 2), slab(.46, .48, .004, .29, .06, .011, IVORY, .002), slab(.018, .1, .014, .535, .22, .018, CHROME, .005, 2), slab(.03, .13, .003, .535, .205, .0115, CHROME, .001)]
    return finish(out, .05)


def tanks():
    """A bench of three glass tanks in steel frames under hooded lamps, with an air pump and a net."""
    out = casework(1.9, .44, .9, 4)
    out += [slab(1.86, .05, .4, 0, .9, 0, STEEL, .006, 2)]
    for i in range(3):
        x = (i - 1) * .6
        out += [plain(.53, .384, .38, x, .974, -.006, "#22302c r0.35"), slab(.56, .03, .424, x, .952, 0, STEEL, .004), slab(.56, .026, .424, x, 1.352, 0, STEEL, .004)]
        out += [slab(.02, .4, .02, x + k * .27, .966, q * .202, STEEL, .004) for k in (-1, 1) for q in (-1, 1)]
        out += [cut_out([(-.12, 0), (.12, 0), (.11, .035), (.07, .058), (-.07, .058), (-.11, .035)], .54, IVORY, at=(x, 1.378, .02), turn=(0, 90, 0), r=.003), plain(.44, .003, .08, x, 1.376, .05, "lab_life_glow")]
        out += [lathe([(0, 0), (.009, 0), (.011, .012), (0, .016)], BAKELITE, at=(x + .2, 1.434, .03), sides=10)]
        out.append(tube([(x + .1, 1.436, -.02), (x + .1, 1.45, -.1), (x + .12, 1.4, -.2), (x + .12, 1.0, -.215)], .004, RUBBER, sides=5, smooth=2))
    out += [swell(.15, .075, .1, -.62, 1.437, -.02, E + "#66724f", .014, cuts=1), *[slab(.1, .003, .002, -.62, 1.46 + j * .012, .031, SHADOW, .0005) for j in range(3)], tube([(-.55, 1.47, -.02), (-.48, 1.49, -.03), (-.42, 1.46, -.1), (-.4, 1.36, -.19), (-.4, 1.05, -.19)], .0035, "#d8d0ba r0.5", sides=6, smooth=3)]
    # A net hung at the end
    out += [tube([(.985, .7, .06), (.985, .42, .06)], .004, WOOD, sides=6), tube([(.985, .42 - .05 + .05 * math.cos(a), .06 + .045 * math.sin(a)) for a in [math.tau * i / 12 for i in range(13)]], .002, CHROME, sides=4), slab(.004, .03, .03, .973, .69, .06, CHROME, .001)]
    return finish(out)


def incubator():
    """An egg incubator on its cabinet: a double door frame, dials on a panel, vents on the roof. The rack is at y 1.08."""
    out = [slab(.68, .1, .5, 0, 0, -.02, DARK, .004), slab(.72, .7, .55, 0, .09, 0, IVORY, .008, 2), plain(.69, .67, .003, 0, .105, .275, SHADOW), *door(.68, .66, 0, .11, .275), slab(.76, .035, .6, 0, .79, 0, ALUMINUM, .008, 2)]
    out += [slab(.73, .64, .03, 0, .832, -.26, IVORY, .005)] + [slab(.034, .64, .53, k * .348, .832, -.004, IVORY, .006, 2) for k in (-1, 1)] + [swell(.73, .06, .55, 0, 1.44, 0, IVORY, .02, (0, .004, 0), 2)]
    out += [slab(.7, .1, .032, 0, 1.362, .247, IVORY, .005, 2), slab(.7, .07, .032, 0, .832, .247, IVORY, .005, 2), slab(.6, .07, .003, 0, 1.377, .264, ALUMINUM, .001), *screws([(k * .288, y) for k in (-1, 1) for y in (1.386, 1.438)], .2655, .0035)]
    out += [plain(.66, .008, .5, 0, .842, 0, "#d8cfb4 r0.95"), plain(.66, .55, .003, 0, .85, -.243, "#e6e0ce r0.5")]
    out += [slab(.016, .5, .02, k * .322, .87, .245, RUBBER, .003) for k in (-1, 1)]
    # Dial, pilot, thermostat
    out += [facing([(.042, 0), (.042, .01), (.038, .013), (.036, .008), (0, .008)], -.2, 1.412, .265, CHROME, 22), facing([(.036, 0), (0, .0002)], -.2, 1.412, .2735, PAPER, 18), slab(.0022, .028, .001, -.194, 1.414, .2742, "#b8452f r0.5", .0004, turn=(0, 0, -25))]
    out += [plain(.0012, .005, .0008, -.2 + math.sin(a) * .03, 1.4095 + math.cos(a) * .03, .2742, "#33404e r0.5", turn=(0, 0, -math.degrees(a))) for a in [math.radians(-120 + i * 30) for i in range(9)]]
    out += [facing([(.011, 0), (.011, .006), (.008, .007)], .02, 1.412, .265, CHROME, 12), facing([(.008, 0), (.006, .006), (0, .009)], .02, 1.412, .268, "#ffb347 r0.2", 10), facing([(.03, 0), (.03, .003), (.02, .005), (.018, .018), (0, .02)], .2, 1.412, .265, BAKELITE, 16), slab(.002, .013, .001, .2, 1.414, .2855, PAPER, .0003)]
    for x in (-.2, .2):  # Vents with sliding caps
        out += [lathe([(.04, 0), (.04, .012), (.034, .014), (.034, .034), (.04, .036), (.04, .042), (.012, .05), (0, .05)], CHROME, at=(x, 1.503, -.08), sides=16)]
    out += [lathe([(.004, 0), (.004, .12), (.007, .122), (.007, .13), (0, .134)], "#dfe5e2 r0.2", at=(0, 1.5, .06), sides=7)]
    # The bearing of the crank
    out += [lathe([(.026, 0), (.026, .006), (.016, .01), (.013, .02), (0, .02)], CHROME, at=(.366, 1.05, .1), turn=(0, 0, -90), sides=14)]
    return finish(out)


def incubator_door():
    """Its glazed door, hung at x 0: 0.62 wide, around y 0."""
    out = [cut_out(rounded(.635, .5, .016, .31, -.005), .026, IVORY, r=.005, holes=[rounded(.5, .365, .02, .31, -.005)[::-1]]), cut_out(rounded(.516, .381, .022, .31, -.005), .03, RUBBER, holes=[rounded(.492, .357, .016, .31, -.005)[::-1]]), plain(.51, .375, .003, .31, -.1925, -.001, GLASS)]
    out += [slab(.05, .034, .012, .585, -.02, .017, CHROME, .004, 2), slab(.016, .1, .014, .598, -.055, .028, CHROME, .005, 2)] + [lathe([(0, 0), (.007, 0), (.007, .06), (0, .06)], CHROME, at=(-.006, y - .03, .012), sides=8) for y in (-.17, .16)]
    return finish(out, .05)


def lab_desk():
    """Dr. Okafor's steel desk: a banded linoleum top, a modesty panel, a pedestal for the drawers and a pencil drawer."""
    out = [cut_out(rounded(1.62, .74, .03), .034, LINO, at=(0, .741, 0), turn=(90, 0, 0), r=.006), cut_out(rounded(1.628, .748, .034), .014, ALUMINUM, at=(0, .741, 0), turn=(90, 0, 0), r=.002)]
    out += [slab(.45, .6, .62, .52, .12, -.01, IVORY, .007, 2), plain(.42, .58, .003, .52, .13, .3, SHADOW), slab(.41, .1, .56, .52, 0, -.01, DARK, .004)]
    out += [slab(.04, .61, .62, -.75, .11, -.01, IVORY, .007, 2), *[lathe([(0, 0), (.018, 0), (.018, .01), (.01, .014), (.01, .12)], CHROME, at=(-.75, 0, z), sides=10) for z in (-.28, .26)], slab(1.05, .4, .018, -.22, .31, -.29, IVORY, .004), slab(1.05, .022, .03, -.22, .3, -.285, IVORY, .004)]
    out += [slab(1.03, .1, .56, -.215, .622, -.02, E + "#d8d2bd", .004), *drawer(.86, .075, -.22, .634, .26, SAND)]
    # A blotter with leather corners, a letter tray and papers
    out += [slab(.54, .005, .37, -.08, .758, .12, "#4f6a58 r0.95", .001)] + [cut_out([(0, 0), (.06, 0), (0, .06)], .003, LEATHER + "#5a3626", at=(-.08 + kx * .272, .7645, .12 + kz * .187), turn=(90, {(-1, -1): 0, (1, -1): -90, (1, 1): 180, (-1, 1): 90}[(kx, kz)], 0)) for kx in (-1, 1) for kz in (-1, 1)]
    out += [slab(.3, .012, .22, .3, .758, .18, WOOD, .004), *[slab(.3, .035, .008, .3, .768, .18 + k * .106, WOOD, .002) for k in (-1, 1)], slab(.008, .035, .21, .446, .768, .18, WOOD, .002)] + [slab(.215, .004, .28, .29 + .002 * math.sin(i * 2), .77 + i * .0055, .18, PAPER, .0008, turn=(0, 90 + math.sin(i * 1.7) * 1.5, 0)) for i in range(6)]
    # A photograph in a frame, a mug, and an inkstand
    shot = [cut_out(rounded(.16, .2, .006, 0, .1), .012, WOOD, r=.003, holes=[rounded(.126, .165, .002, 0, .1)[::-1]]), plain(.13, .17, .002, 0, .015, -.002, "#b0a78e r0.5"), slab(.05, .13, .004, 0, .02, -.035, WOOD, .001, turn=(-18, 0, 0))]
    egg = lathe([(0, 0), (.032, .004), (.036, .025), (.026, .055), (.019, .075), (0, .085)], "#5c5566 r0.5", sides=12)
    bend(egg, lambda p: Vector((p.x, p.y, p.z * .06)))
    egg.matrix_world = Matrix.Translation(game(0, .045, .0))
    horns = [tube([(k * .008, .12, .001), (k * .02, .155, .001), (k * .03, .162, .001)], .0016, "#5c5566 r0.5", sides=4) for k in (-1, 1)]
    for one in [*shot, egg, *horns]:
        one.matrix_world = Matrix.Translation(game(-.22, .758, -.25)) @ turned(-14, 12, 0) @ one.matrix_world
    out += [*shot, egg, *horns]
    out += [lathe([(0, 0), (.036, 0), (.04, .005), (.0405, .09), (.043, .093), (.039, .094), (.036, .09), (.035, .012), (0, .01)], "#31506b r0.2", at=(.1, .758, -.2), sides=18), lathe([(0, .07), (.0365, .07)][::-1], "#2a160c r0.2", at=(.1, .758, -.2), sides=14), tube([(.139, .778, -.2), (.165, .788, -.2), (.167, .82, -.2), (.139, .835, -.2)], .0055, "#31506b r0.2", sides=7, smooth=2)]
    return finish(out)


def desk_lamp():
    """The foot and the bent arm of the desk lamp, to where its shade hangs at (0.1, 0.36, 0.08)."""
    green = E + "#5f6d49"
    out = [lathe([(0, 0), (.085, 0), (.089, .004), (.088, .012), (.07, .022), (.02, .028), (.013, .036), (0, .036)], green, sides=26), tube([(0, .03, 0), (-.012, .15, -.008), (-.004, .27, .004), (.035, .355, .035), (.08, .385, .064), (.097, .38, .078)], .0065, BRASS, sides=8, smooth=3), lathe([(0, 0), (.006, 0), (.008, .008), (0, .012)], BRASS, at=(.045, .02, .045), sides=9)]
    return finish(out, .05)


def lamp_shade():
    out = [lathe([(.092, -.062), (.094, -.058), (.088, -.044), (.07, .0), (.05, .026), (.03, .038), (.024, .04), (.022, .058), (0, .062)], E + "#5f6d49", sides=26), lathe([(.0905, -.061), (.086, -.044), (.068, -.002), (.048, .022), (0, .03)][::-1], "#f0ead8 r0.5", sides=22)]
    return finish(out, .05, .3)


def dictation():
    """A belt dictating machine: a sloped case, a grille, a microphone on its hook. The drum lies at y 0.088, x -0.03, z -0.03."""
    out = [swell(.27, .07, .21, 0, .004, 0, E + "#98968a", .016, cuts=2), slab(.24, .005, .18, 0, .073, 0, DARK, .002)]
    out += [slab(.014, .028, .05, x, .076, -.03, CHROME, .004) for x in (-.102, .042)] + [slab(.05, .012, .07, .087, .075, -.045, CHROME, .004, 2)]
    out += [slab(.004, .0035, .06, .068 + i * .009, .0775, .05, E + "#98968a", .001) for i in range(6)]
    out += [swell(.024, .014, .032, -.07 + i * .03, .075, .06, "#e6e0cc r0.35" if i else "#b8452f r0.35", .005, cuts=1) for i in range(4)]
    out += [lathe([(0, 0), (.012, 0), (.012, .01), (0, .01)], RUBBER, at=(x, -.004, z), sides=8) for x in (-.11, .11) for z in (-.08, .08)]
    out += [swell(.035, .022, .075, .165, 0, .04, BAKELITE, .009, cuts=1), tube([(.165, .012, .0), (.17, .01, -.06), (.15, .008, -.12), (.1, .012, -.13), (.08, .02, -.1)], .003, RUBBER, sides=5, smooth=3), facing([(.011, 0), (.011, .002), (0, .003)], .165, .011, .077, CHROME, 10)]
    return finish(out, .05)


def bin_():
    """A step-less waste bin of enameled steel with a hood and a swinging flap."""
    out = [swell(.4, .78, .4, 0, .02, 0, SAND, .03, (.004, 0, .004), 2), slab(.38, .03, .38, 0, 0, 0, RUBBER, .008, 2), slab(.41, .022, .41, 0, .788, 0, CHROME, .008, 2), swell(.405, .38, .405, 0, .8, 0, IVORY, .06, (0, .012, 0), 2)]
    out += [cut_out(rounded(.394, .214, .02, 0, 1.0), .012, CHROME, at=(0, 0, .2), r=.004, holes=[rounded(.37, .19, .014, 0, 1.0)[::-1]])]
    return finish(out)


def stool():
    """A laboratory stool: a padded seat on a screw post, a foot ring and four splayed legs. The seat is at y 0.67."""
    out = [lathe([(0, .6), (.16, .6), (.17, .606), (.176, .618), (.178, .642), (.172, .66), (.15, .671), (.08, .675), (0, .676)], LEATHER + "#4a4e44", sides=24), lathe([(.172, .602), (.181, .606), (.182, .616), (.177, .62)], CHROME, sides=24)]
    out += [lathe([(0, .34), (.013, .34), (.013, .5), (.034, .52), (.04, .585), (.1, .6), (0, .6)], CHROME, sides=12), lathe([(.026, .37), (.03, .372), (.03, .47), (.026, .475)], STEEL, sides=12)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        x, z = math.cos(a), math.sin(a)
        out += [tube([(x * .022, .46, z * .022), (x * .075, .44, z * .075), (x * .12, .35, z * .12), (x * .205, .012, z * .205)], .0115, CHROME, sides=8, smooth=2), lathe([(0, 0), (.016, 0), (.016, .02), (.012, .024)], RUBBER, at=(x * .206, 0, z * .206), sides=8)]
    r = .153
    out.append(tube([(math.cos(a) * r, .22, math.sin(a) * r) for a in [math.tau * i / 20 for i in range(21)]], .0095, CHROME, sides=7))
    return finish(out)


def sun_stand():
    """The heat lamp's cast foot and telescoping pole, up to its joint at y 1.72."""
    out = [lathe([(0, 0), (.19, 0), (.198, .006), (.196, .016), (.16, .03), (.05, .044), (.03, .06), (.024, .08), (0, .08)], E + "#98968a", at=(0, .01, 0), sides=28), rod((0, .08, 0), (0, 1.04, 0), .0165, CHROME, 12), rod((0, 1.0, 0), (0, 1.66, 0), .011, CHROME, 10)]
    out += [lathe([(.0165, 0), (.024, .004), (.024, .05), (.016, .056), (.012, .06)], BAKELITE, at=(0, 1.0, 0), sides=12), tube([(.02, 1.03, 0), (.045, 1.03, 0)], .005, BAKELITE, sides=6), lathe([(0, -.008), (.016, -.008), (.018, 0), (.016, .008), (0, .008)], BAKELITE, at=(.05, 1.03, 0), turn=(0, 0, -90), sides=10)]
    out += [lathe([(.011, 0), (.02, .006), (.022, .04), (.016, .06), (0, .064)], CHROME, at=(0, 1.64, 0), sides=12), tube([(.02, .05, -.03), (.06, .02, -.12), (.03, .02, -.24), (.06, .02, -.34)], .005, RUBBER, sides=6, smooth=3)]
    return finish(out)


def sun_head():
    """Its spun reflector, opening downward, with cooling slots and a yoke."""
    out = [lathe([(.192, -.056), (.202, -.06), (.207, -.054), (.204, -.046), (.185, -.016), (.155, .025), (.11, .06), (.065, .08), (.058, .086), (.055, .14), (.045, .152), (0, .156)], IVORY, sides=32), lathe([(0, .072), (.06, .068), (.108, .052), (.15, .018), (.181, -.022), (.196, -.056)], CHROME, sides=28)]
    out += [slab(.006, .034, .014, math.cos(a) * .056, .096, math.sin(a) * .056, SHADOW, .002, turn=(0, -math.degrees(a), 0)) for a in [math.tau * i / 10 for i in range(10)]]
    out += [tube([(k * .05, .115, 0), (k * .09, .1, 0), (k * .09, .03, 0)], .005, CHROME, sides=6) for k in ()]
    return finish(out, .06)


def scale():
    """A doctor's beam scale and a stand for its beam at y 1.43. The platform is at z 0.36."""
    en = E + "#dcd7c6"
    out = [swell(.43, .062, .58, 0, .012, .37, en, .02, cuts=2), slab(.37, .006, .37, 0, .073, .45, RUBBER, .002)] + [slab(.35, .003, .008, 0, .078, .29 + i * .032, "#2c2c2d r0.95", .001) for i in range(11)]
    out += [lathe([(0, 0), (.02, 0), (.02, .008), (.012, .016), (.012, .026), (0, .026)], RUBBER, at=(x, 0, z), sides=10) for x in (-.17, .17) for z in (.14, .6)]
    out += [swell(.095, 1.32, .062, 0, .06, .115, en, .02, cuts=1), swell(.13, .05, .09, 0, .07, .115, en, .016, cuts=1), swell(.16, .07, .075, 0, 1.345, .12, en, .018, cuts=1), slab(.024, .82, .014, 0, 1.4, .12, ALUMINUM, .003), slab(.034, .03, .024, 0, 2.2, .12, ALUMINUM, .004)]
    out += [slab(.022, .13, .02, k * .245, 1.37, .165, CHROME, .004) for k in (-1, 1)] + [slab(.53, .022, .018, 0, 1.352, .162, CHROME, .004)]
    # The board for heights
    out += [slab(.36, 2.42, .014, -.44, .32, .019, WOOD, .004, 2), slab(.335, 2.35, .004, -.44, .355, .028, "#e9e2cb r0.95", .001), *screws([(-.44 + k * .15, y) for k in (-1, 1) for y in (.335, 2.725)], .026, .006)]
    return finish(out)


def shower():
    """The emergency shower and eye wash: yellow pipe with flanges and elbows, a drench head, a bowl with two jets."""
    y = E + "#dfae1e"
    pipe = lambda path, r=.019, s=2: tube(path, r, y, sides=10, smooth=s)
    out = [pipe([(.12, 0, .06), (.12, 2.26, .06)], s=0), pipe([(.12, 2.24, .06), (.12, 2.36, .06), (.11, 2.38, .08), (.0, 2.38, .3), (-.005, 2.38, .48), (0, 2.36, .5), (0, 2.27, .5)], s=3), lathe([(.05, 0), (.055, .003), (.055, .01), (.026, .016), (.024, .03)], y, at=(.12, 0, .06), sides=16)]
    for h in (.55, .86, 2.2):
        out.append(lathe([(.02, -.022), (.026, -.02), (.026, .02), (.02, .022)], y, at=(.12, h, .06), sides=12))
    for h in (.35, 1.5):  # Clamps to the wall
        out += [slab(.075, .024, .006, .12, h, .008, STEEL, .002), slab(.05, .022, .075, .12, h + .001, .04, STEEL, .006)]
    out += [lathe([(0, 0), (.112, 0), (.12, .006), (.12, .014), (.1, .03), (.045, .055), (.026, .075), (.024, .1)], y, at=(0, 2.175, .5), sides=26), lathe([(.105, 0), (0, -.003)][::1], STEEL, at=(0, 2.176, .5), sides=22)]
    for r, n in ((.03, 6), (.06, 11), (.09, 16)):
        out += [lathe([(.003, 0), (0, -.0008)], SHADOW, at=(math.cos(math.tau * i / n) * r, 2.1732, .5 + math.sin(math.tau * i / n) * r), sides=5) for i in range(n)]
    out += [lathe([(0, 0), (.02, 0), (.02, .05), (0, .05)], CHROME, at=(.09, 2.38, .13), turn=(0, 0, 90), sides=10), tube([(.1, 2.38, .16), (.16, 2.375, .22), (.22, 2.35, .4)], .006, CHROME, sides=6)]
    # The bowl
    out += [pipe([(.12, .55, .06), (.05, .55, .09), (0, .56, .17), (0, .62, .22), (0, .86, .22)], .017, 3), lathe([(.018, 0), (.05, .004), (.12, .03), (.155, .07), (.168, .11), (.175, .113), (.172, .12), (.163, .117), (.148, .075), (.112, .04), (.045, .018), (0, .014)], "#dfe3df r0.35", at=(0, .85, .22), sides=28)]
    for k in (-1, 1):
        out += [tube([(k * .02, .87, .22), (k * .06, .9, .22), (k * .072, .985, .225)], .009, CHROME, sides=8, smooth=2), lathe([(0, 0), (.03, 0), (.034, .006), (.034, .016), (.028, .022), (0, .024)], "#3f7a4c r0.5", at=(k * .072, .985, .225), sides=14)]
    out += [slab(.09, .1, .008, .215, .86, .24, "#dfae1e r0.5", .003, 2, turn=(-20, 0, 0)), tube([(.05, .87, .22), (.17, .88, .235)], .007, CHROME, sides=6)]
    # The drain
    out += [cut_out(rounded(.82, .82, .03), .008, STEEL, at=(0, .006, .5), turn=(90, 0, 0), holes=[rounded(.72, .026, .008, 0, -.31 + i * .062, 2)[::-1] for i in range(11)]), plain(.74, .002, .74, 0, .0015, .5, "#1c1c1a r0.95")]
    out += [slab(.32, .22, .006, -.32, 1.64, .032, ALUMINUM, .003), slab(.3, .2, .004, -.32, 1.65, .036, "#3f7a4c r0.5", .001)]
    return finish(out)


def bookcase():
    """An open steel bookcase with adjustable shelves and a brim on each. The books stand on y 0.102 and every 0.42 above."""
    out = [slab(1.2, 1.75, .014, 0, 0, -.152, SAND, .002)] + [slab(.024, 1.75, .32, k * .59, 0, 0, IVORY, .005, 2) for k in (-1, 1)]
    for y in (.08, .5, .92, 1.34, 1.728):
        out += [slab(1.158, .018, .305, 0, y + .004, 0, IVORY, .003), slab(1.158, .03, .008, 0, y - .008, .152, IVORY, .003)]
    out.append(slab(1.158, .078, .014, 0, 0, .13, DARK, .002))
    out += [slab(.003, 1.55, .012, k * .577, .1, z, ALUMINUM, .001) for k in (-1, 1) for z in (.1,)]
    return finish(out)


def burner():
    """A gas burner under a tripod with gauze, and its hose. The gauze is at y 0.174."""
    out = [lathe([(0, 0), (.044, 0), (.047, .003), (.046, .009), (.016, .018), (.0095, .024), (.0095, .04), (.013, .042), (.013, .054), (.0095, .056), (.0095, .09), (.011, .092), (.011, .097), (.008, .097)], CHROME, sides=18), tube([(0, .02, 0), (-.03, .02, 0)], .005, BRASS, sides=7)]
    out.append(tube([(-.028, .02, 0), (-.07, .014, .005), (-.13, .008, -.03), (-.2, .008, -.06), (-.32, .012, -.07), (-.46, .02, -.065), (-.5, .054, -.06)], .0065, "#a8553a r0.95", sides=7, smooth=3))
    ring = [(math.cos(math.tau * i / 14) * .058, .168, math.sin(math.tau * i / 14) * .058) for i in range(15)]
    out += [tube(ring, .0035, "#2a2c2c r0.5 m0.6", sides=5)]
    for i in range(3):
        a = math.tau * i / 3 + .5
        out.append(tube([(math.cos(a) * .058, .168, math.sin(a) * .058), (math.cos(a) * .088, 0, math.sin(a) * .088)], .0038, "#2a2c2c r0.5 m0.6", sides=5))
    out += [plain(.13, .0016, .13, 0, .172, 0, "#6a6c6a r0.5 m0.6", turn=(0, 20, 0)), lathe([(.035, 0), (0, .0008)], "#d8d6cc r0.95", at=(0, .1738, 0), sides=14)]
    return finish(out, .05)


def centrifuge():
    """The pot of a small centrifuge, with a dial. Open above; its head turns at y 0.07."""
    out = [lathe([(0, .012), (.122, .012), (.128, .018), (.13, .03), (.128, .1), (.13, .104), (.13, .114), (.124, .12), (.108, .12), (.104, .114), (.102, .05), (0, .046)], E + "#98968a", sides=28), lathe([(.1305, 0), (.133, .002), (.133, .008), (.1305, .01)], CHROME, at=(0, .092, 0), sides=28)]
    out += [lathe([(0, 0), (.014, 0), (.016, .014), (0, .014)], RUBBER, at=(math.cos(a) * .095, 0, math.sin(a) * .095), sides=8) for a in (.5, 2.6, 4.7)]
    out += [facing([(.024, 0), (.024, .004), (.014, .006), (.013, .018), (0, .02)], 0, .058, .126, BAKELITE, 14), plain(.0018, .01, .001, 0, .062, .1465, PAPER)]
    return finish(out, .05)


def centrifuge_lid():
    out = [lathe([(.124, 0), (.127, .003), (.125, .01), (.11, .022), (.06, .034), (0, .036)], E + "#98968a", sides=28), lathe([(.008, .034), (.007, .042), (.016, .048), (.016, .056), (0, .062)], BAKELITE, sides=12)]
    return finish(out, .05)


MODELS = {n: f for n, f in {
    "tent": tent, "mirror": mirror, "hatch": hatch, "stove": stove, "hotplate": hotplate, "pail": pail, "pantry": pantry, "tape_stand": tape_stand, "tape_recorder": tape_recorder, "chimes": chimes,
    "drawers": specimen_drawers, "world": world, "pond": pebbles, "log": log, "path": path, "rock_a": lambda: boulder(.62, .42, .5, 3), "rock_b": lambda: boulder(.42, .3, .4, 8), "island": island, "reagents": reagents, "tube_rack": tube_rack, "pencils": pencils, "wet_bench": wet_bench, "balance": balance, "slides": slides, "burette": burette,
    "glove_box": glove_box, "xray": xray, "garden": garden, "pot": pot, "watering_can": watering_can, "wash": wash, "soap": soap, "towels": towels, "cupboard": cupboard, "cupboard_door": cupboard_door, "tanks": tanks,
    "incubator": incubator, "incubator_door": incubator_door, "desk": lab_desk, "desk_lamp": desk_lamp, "lamp_shade": lamp_shade, "dictation": dictation, "bin": bin_, "stool": stool, "sun_stand": sun_stand, "sun_head": sun_head,
    "scale": scale, "shower": shower, "bookcase": bookcase, "burner": burner, "centrifuge": centrifuge, "centrifuge_lid": centrifuge_lid}.items()}


def run(models, folder, about, maker, words):
    start()
    looks = "--look" in words
    chosen = [w for w in words if not w.startswith("--") and not w.endswith(".jpg")]
    made_ = {}
    for name, make in models.items():
        if not chosen or name in chosen:
            made_[name] = make()
            print(name, triangles(made_[name]), flush=True)
    print("all", sum(triangles(t) for t in made_.values()))
    if looks:
        sheet_of(made_, next(w for w in words if w.endswith(".jpg")), 5, 420)
    else:
        pack(folder, made_, about, maker)


if __name__ == "__main__":
    run(MODELS, "art/models/lab_life", "Benches, equipment and glassware of the secret lab's life sciences rooms", "tools/secret_lab/life_models.py", sys.argv[1:])
