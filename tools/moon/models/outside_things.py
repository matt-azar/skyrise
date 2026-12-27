#!/usr/bin/env python3
"""Sculpts what stands about outside the moon base, one by one. outside_yard.py also places them.

  python3 tools/moon/models/outside_things.py       Writes art/models/moon_outside/things.glb and rocks.glb

Each function returns the corners of one thing, standing at 0, with its front to +Z.
"""
from outside_kit import *
from mathutils import noise as clouds, Vector

BOLT = None


def bolt():
    global BOLT
    if BOLT is None: BOLT = arrays([lathe([(.012, 0), (.009, .009), (0, .010)], STEEL, turn=(90, 0, 0), sides=6)])
    return BOLT


def chair(webbing, other):
    """A folding chair of aluminum tube and woven webbing, 0.45 high at the front."""
    pipe, out = "#b9bec0 r0.28 m0.9", []
    for s in (-1, 1):
        x = s * .27
        out += [tube(smooth([(x, .012, .25), (x, .22, .03), (x, .43, -.18), (x, .47, -.22), (x * .99, .70, -.29), (x * .97, .90, -.355)], 4), .0125, pipe, sides=8)]
        out += [tube(smooth([(x * 1.09, .012, -.28), (x * 1.09, .22, -.03), (x * 1.09, .41, .20), (x * 1.08, .455, .245)], 4), .0125, pipe, sides=8)]
        out += [tube(smooth([(x * 1.03, .60, -.262), (x * 1.06, .635, -.18), (x * 1.08, .64, .12), (x * 1.09, .62, .20), (x * 1.09, .52, .235), (x * 1.09, .44, .24)], 4), .0105, pipe, sides=8)]
        out += [box((.048, .018, .31), (x * 1.07, .643, -.03), "#d9dad2 r0.55", r=.008)]
        out += [lathe([(0, 0), (.012, 0), (.012, .008), (0, .01)], STEEL, (x * 1.06 + s * .012, .225, .015), (0, 0, -90 * s), sides=8)]
        out += [lathe([(0, 0), (.017, 0), (.017, .02), (.013, .024), (0, .024)], RUBBER, p, sides=8) for p in ((x, 0, .255), (x * 1.09, 0, -.285))]
    for y, z, w in ((.45, .247, .29), (.445, -.205, .27), (.90, -.355, .262), (.05, .215, .27), (.05, -.24, .294)): out += [tube([(-w, y, z), (w, y, z)], .0115, pipe, sides=8)]

    def strap(path, wide, across, tone):
        """A flat band along a path. `across` is the way of its width."""
        mesh = bpy.data.meshes.new("strap")
        a = np.asarray(across, float) * wide / 2
        dots = [q for p in path for q in (np.asarray(p) - a, np.asarray(p) + a)]
        faces = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(path) - 1)]
        mesh.from_pydata([game(*p) for p in dots], [], faces)
        thing = kit._add("strap", mesh, tone)
        return modify(thing, "SOLIDIFY", thickness=.0024, offset=0)
    n = 6
    seat = lambda t, lift=0: (.452 - .05 * math.sin(math.pi * t) + lift, .247 - .452 * t)  # y, z from the front to the back
    back = lambda t, lift=0: (.455 + .445 * t + lift * .3, -.215 - .14 * t + .035 * -math.sin(math.pi * t) + lift)
    for i in range(n):
        x = -.22 + .088 * i
        for way in (seat, back):
            path = [(x, *way(t, .0046 * math.cos(math.pi * (t * 5 + i)))) for t in np.linspace(0, 1, 16)]
            out += [strap(path, .070, (1, 0, 0), webbing if i % 2 == 0 else other)]
    for k in range(5):
        t = (k + .5) / 5
        for way in (seat, back):
            y, z = way(t); y1, z1 = way(t + .01)
            along = np.array([0, y1 - y, z1 - z]); along /= np.linalg.norm(along)
            path = []
            for x in np.linspace(-.272, .272, 14):
                lift = -.0046 * math.cos(math.pi * (t * 5 + (x + .22) / .088))
                path.append((x, *way(t, lift)))
            out += [strap(path, .072, along, webbing if k % 2 else other)]
    return arrays(out)


def cloth(rows, tones, thick=.004):
    """A cloth through rows of places, each square of it painted by tones(row, column)."""
    shape, by = np.asarray(rows, float), {}
    for r in range(shape.shape[0] - 1):
        for c in range(shape.shape[1] - 1): by.setdefault(tones(r, c), []).append((r, c))
    out = []
    for tone, cells in by.items():
        mesh, dots, faces = bpy.data.meshes.new("cloth"), [], []
        for r, c in cells:
            k = len(dots); dots += [game(*shape[p]) for p in ((r, c), (r, c + 1), (r + 1, c + 1), (r + 1, c))]; faces.append((k, k + 1, k + 2, k + 3))
        mesh.from_pydata(dots, [], faces)
        thing = kit._add("cloth", mesh, tone)
        modify(thing, "WELD", merge_threshold=.0004)
        out.append(modify(thing, "SOLIDIFY", thickness=thick, offset=0) if thick else thing)
    return out


def chair_blanket():
    """A wool blanket thrown over a chair's back, hanging lower behind."""
    path = smooth([(.0, .56, -.225), (.0, .72, -.262), (0, .86, -.315), (0, .918, -.345), (0, .915, -.378), (0, .84, -.388), (0, .66, -.392), (0, .50, -.40)], 4)
    rows = []
    for i, (_, y, z) in enumerate(path):
        t = i / (len(path) - 1)
        loose = abs(t - .45) * 2
        rows.append([(x * (1 + .03 * loose), y - .018 * loose * (1 + math.sin(x * 9)) , z + (-1 if t > .45 else 1) * (.004 + .012 * loose * (1 + math.sin(x * 26 + i * .25)))) for x in np.linspace(-.27, .27, 26)])
    n = len(path) - 1
    return arrays(cloth(rows, lambda r, c: "#c9c2ae r0.95" if r in (2, 3, n - 3, n - 4) else "#55604f r0.95", .009))


def blanket():
    """A checked picnic blanket, 1.6 by 1.5 m, not quite flat."""
    wave = lambda x, z: .010 + .007 * (1 + math.sin(x * 7 + z * 4)) * (.4 + .6 * abs(math.sin(z * 3.1 + 1))) + .010 * max(0, math.sin(x * 3 - z * 11)) ** 6
    rows = [[(x + .012 * math.sin(z * 9), wave(x, z), z + .014 * math.sin(x * 8)) for x in np.linspace(-.8, .8, 33)] for z in np.linspace(-.74, .74, 33)]
    colors = ["#a03c28 r0.95", "#bd6d56 r0.95", "#d5cfbd r0.95"]
    laid = arrays(cloth(rows, lambda r, c: colors[(r // 4 % 2) + (c // 4 % 2)], 0))
    # One smooth sheet, seen from above only: the squares are apart, so their edges would show.
    h, x, z = .004, laid[:, 0], laid[:, 2]
    high = np.vectorize(wave)
    up = np.stack([(high(x - h, z) - high(x + h, z)) / (2 * h), np.ones(len(x)), (high(x, z - h) - high(x, z + h)) / (2 * h)], 1)
    laid[:, 3:6] = up / np.linalg.norm(up, axis=1)[:, None]
    return laid


def radio():
    """A portable receiver with a grille, a lit scale, two knobs and a drawn-out aerial."""
    out = [box((.34, .20, .10), (0, 0, 0), SAGE, r=.018), box((.316, .176, .006), (0, .012, .048), CREAM, r=.005), box((.15, .136, .004), (-.072, .032, .053), DARK, r=.003)]
    out += [box((.142, .0055, .006), (-.072, .042 + .0118 * k, .055), "#b9bec0 r0.3 m0.9", r=.001) for k in range(11)]
    out += [box((.12, .046, .004), (.088, .122, .053), "#e8d9a8 r0.3 g0.12", r=.002), box((.128, .054, .003), (.088, .118, .0522), STEEL, r=.001), box((.0016, .038, .002), (.108, .126, .0575), ORANGE)]
    out += [box((.0012, .010, .0012), (.036 + .008 * k, .150, .0574), DARK) for k in range(14)]
    for x in (.055, .123): out += [lathe([(0, 0), (.021, 0), (.021, .003), (.0165, .006), (.0155, .02), (.013, .022), (0, .022)], DARK, (x, .072, .054), (90, 0, 0), sides=24), box((.002, .012, .002), (x, .078, .0755), "#d9dad2 r0.5")]
    out += [tube(smooth([(-.15, .185, 0), (-.148, .235, 0), (-.12, .252, 0), (.12, .252, 0), (.148, .235, 0), (.15, .185, 0)], 4), .008, "#33383a r0.6", sides=10)]
    out += [tube([(.15, .19, -.025), (.20, .36, -.033)], .0042, STEEL, sides=8), tube([(.20, .36, -.033), (.255, .55, -.042)], .0030, STEEL, sides=8), tube([(.255, .55, -.042), (.32, .77, -.052)], .0020, STEEL, sides=6), lathe([(0, -.004), (.004, 0), (0, .004)], STEEL, (.32, .772, -.052), sides=8)]
    out += [box((.03, .008, .10), (x, -.004, 0), RUBBER) for x in (-.13, .13)] + [box((.05, .008, .012), (-.13, .198, .02), GRAY, r=.002)]
    return arrays(out)


def director():
    """The folding chair of a film crew: beech and black canvas."""
    wood, canvas, out = "#a87b45 r0.5", "#24282b r0.95", []
    for z in (-.185, .185):
        for s in (-1, 1):
            out += [box((.022, .66, .034), (0, -.33, 0), wood, r=.004, turn=(0, 0, 0))]
            turn = s * math.degrees(math.atan2(.53, .44))
            thing = out.pop(); out += [cut_out([(-.27 * s - .012, .02), (-.27 * s + .012, .02), (.27 * s + .012, .455), (.27 * s - .012, .455)][::s], .020, wood, (0, 0, z + .011 * s), r=.004)]
        out += [lathe([(0, -.03), (.011, -.03), (.011, .03), (0, .03)], STEEL, (0, .238, z), (90, 0, 0), sides=10)]
    for x in (-.29, .29):
        out += [box((.034, .032, .47), (x, 0, 0), wood, r=.006), box((.030, .030, .46), (x * .94, .445, 0), wood, r=.006), box((.028, .52, .034), (x, .45, -.19), wood, r=.005), box((.028, .21, .034), (x, .45, .19), wood, r=.005), box((.056, .020, .46), (x, .655, 0), wood, r=.008)]
        out += [lathe([(0, 0), (.009, 0), (.007, .005), (0, .006)], STEEL, (x + math.copysign(.014, x), y, z), (0, 0, -90 if x > 0 else 90), sides=10) for y in (.52, .62) for z in (-.19, .19)]
    sag = lambda x: .475 - .035 * (1 - (x / .28) ** 2)
    out += cloth([[(x, sag(x) + (.012 if abs(x) > .26 else 0), z) for x in np.linspace(-.28, .28, 15)] for z in np.linspace(-.2, .2, 5)], lambda r, c: canvas)
    out += cloth([[(x, y, -.212 - .022 * (1 - (x / .30) ** 2) if abs(x) < .31 else -.19) for x in np.linspace(-.305, .305, 17)] for y in np.linspace(.76, .945, 5)], lambda r, c: canvas)
    out += [box((.036, .19, .042), (x, .757, -.19), canvas, r=.006) for x in (-.29, .29)]
    return darken(arrays(out), .1, .5, 12)


def marker():
    """A pointing board on a pole. +X is where it points."""
    out = [tube([(0, -.25, 0), (0, 1.52, 0)], .021, "#c3c6bf r0.45", sides=12), lathe([(0, 0), (.024, 0), (.024, .012), (.014, .02), (0, .022)], ORANGE, (0, 1.52, 0), sides=12)]
    out += [lathe([(.0215, y), (.0235, y + .002), (.0235, y + .058), (.0215, y + .06)], ORANGE, sides=12) for y in (.96, 1.06)]
    out += [cut_out([(-.38, -.09), (.35, -.09), (.47, 0), (.35, .09), (-.38, .09)], .014, ORANGE, (.10, 1.32, .032), r=.003)]
    out += [cut_out([(-.36, -.07), (-.36, -.078), (.34, -.078), (.34, -.07)], .003, "#d9dad2 r0.6", (.10, 1.32, .0395)), cut_out([(-.36, .078), (-.36, .07), (.34, .07), (.34, .078)], .003, "#d9dad2 r0.6", (.10, 1.32, .0395))]
    out += [cut_out([(-.38, -.09), (.35, -.09), (.47, 0), (.35, .09), (-.38, .09)], .014, ORANGE, (.10, 1.32, -.032), r=.003)]
    out += [box((.06, .03, .07), (0, y, 0), GRAY, r=.004) for y in (1.25, 1.36)]
    # A foot of three fins, and a lamp-battery box, half buried
    out += [box((.012, .10, .16), (.09 * math.sin(a), -.04, .09 * math.cos(a)), GRAY, r=.003, turn=(0, math.degrees(a), 0)) for a in (0, 2.094, 4.189)]
    return arrays(out)


def flag():
    """A small pennant on a wire, held out by a wire."""
    mesh = bpy.data.meshes.new("flag")
    dots = [(x * .235, .67 + y * .15, .008 * math.sin(x * 7 + y) * x) for y in (0, .5, 1) for x in np.linspace(0, 1, 7)]
    mesh.from_pydata([game(*p) for p in dots], [], [(r * 7 + i, r * 7 + i + 1, (r + 1) * 7 + i + 1, (r + 1) * 7 + i) for r in range(2) for i in range(6)])
    cloth = modify(kit._add("flag", mesh, "#e2601f r0.8"), "SOLIDIFY", thickness=.003, offset=0)
    return arrays([cloth, tube([(0, -.15, 0), (0, .83, 0), (.01, .84, 0), (.245, .825, 0)], .0045, "#c6cacb r0.35 m0.8", sides=5), box((.05, .004, .05), (0, .0, 0), GRAY)])


def path_lamp():
    """A low lamp beside a path: a hooded glass in a ring of bars, on a pipe."""
    out = [lathe([(0, 0), (.09, 0), (.09, .012), (.04, .03), (.026, .06), (.022, .30), (.0, .30)], GRAY, sides=16), lathe([(.03, .30), (.052, .31), (.052, .345), (.045, .35), (.0, .35)], DARK, sides=16),
           lathe([(.036, .35), (.040, .37), (.038, .415), (.0, .43)], "#ffcf8a r0.3 g2.6", sides=14), lathe([(.02, .43), (.085, .425), (.088, .43), (.05, .468), (.0, .478)], ORANGE, sides=18)]
    out += [tube([(.048 * math.cos(a), .345, .048 * math.sin(a)), (.05 * math.cos(a), .43, .05 * math.sin(a))], .0035, STEEL, sides=5) for a in np.arange(4) * math.tau / 4 + .4]
    return arrays(out)


def pad_lamp():
    """One of a landing pad's: a heavy glass in a cage, on a stake with a wide foot, its cable leading off."""
    out = [lathe([(0, 0), (.15, 0), (.155, .008), (.14, .022), (.05, .04), (.03, .07), (.02, .08), (.02, .36), (0, .36)], GRAY, sides=20), lathe([(.03, .34), (.075, .345), (.08, .355), (.08, .40), (.07, .41), (0, .41)], ORANGE, sides=20),
           lathe([(.056, .41), (.060, .43), (.058, .49), (.040, .535), (.0, .55)], "#ffb868 r0.25 g3.2", sides=18), lathe([(.076, .468), (.081, .472), (.081, .478), (.076, .482)], STEEL, sides=20)]
    out += [tube(smooth([(.074 * math.cos(a), .40, .074 * math.sin(a)), (.079 * math.cos(a), .475, .079 * math.sin(a)), (.055 * math.cos(a), .55, .055 * math.sin(a)), (0, .575, 0)], 4), .0045, STEEL, sides=5) for a in np.arange(6) * math.tau / 6]
    out += [box((.06, .07, .05), (0, .20, .035), SAGE_DARK, r=.008), tube(smooth([(0, .21, .05), (0, .12, .12), (.04, .015, .22), (.12, .012, .40), (.02, .012, .60)], 5), .008, RUBBER, sides=6)]
    rows = arrays(out)
    return np.concatenate([rows, *[move(bolt(), (.12 * math.cos(a), .022, .12 * math.sin(a)), pitch=-90) for a in np.arange(4) * math.tau / 4]])


def bag(seed=0):
    """A sandbag that others have lain on."""
    grid = bmesh.new()
    bmesh.ops.create_cube(grid, size=1)
    bmesh.ops.subdivide_edges(grid, edges=grid.edges[:], cuts=5, use_grid_fill=True)
    for dot in grid.verts:
        x, z, y = dot.co.x * 2, -dot.co.y * 2, dot.co.z * 2
        fat = (1 - abs(x) ** 3.5 * .75) * (1 - abs(z) ** 3 * .65)
        px, pz = x * .31 * (1 - .10 * abs(z) ** 3), z * .175 * (1 - .22 * abs(x) ** 4)
        py = .095 * y * (.22 + .78 * fat) + .012 * clouds.noise(Vector((px * 9 + seed, py_ := y, pz * 9)))
        if abs(x) > .7: py += .008 * math.sin(pz * 90) * (abs(x) - .7) / .3
        dot.co = game(px, py + .095, pz)
    mesh = bpy.data.meshes.new("bag"); grid.to_mesh(mesh); grid.free()
    thing = sharpen(kit._add("bag", mesh, CLOTH), 70)
    return arrays([thing, box((.006, .03, .29), (.313, .08, 0), "#8f8a7a r0.95"), box((.004, .012, .26), (.318, .088, 0), "#c4bfae r0.9")])


def crate(size, tone, stripe=ORANGE, straps=2):
    """A transport case: ribbed sides, corner castings, latches and handles."""
    w, h, d = size
    e = .035
    body = arrays([box((w - .02, h - .02, d - .02), (0, .01, 0), tone, r=.01)]) # Not darkened: it only has corners, which are all shut in.
    out = []
    for x in (-1, 1):
        for z in (-1, 1): out += [box((e, h, e), (x * (w - e) / 2, 0, z * (d - e) / 2), GRAY)]
        out += [box((w - .02, e, e), (0, y, x * (d - e) / 2), GRAY) for y in (0, h - e)] + [box((e, e, d - .02), (x * (w - e) / 2, y, 0), GRAY) for y in (0, h - e)]
        for z in (-1, 1): out += [box((e + .022, .05, e + .022), (x * (w - e) / 2, y, z * (d - e) / 2), STEEL) for y in (-.004, h - .046)]
    for i in range(1, straps + 1): # Pressed ribs
        x = -w / 2 + w * i / (straps + 1)
        out += [box((.05, h - .10, d + .006), (x, .05, 0), tone, r=.006)]
    out += [box((w - .08, .045, d + .002), (0, h * .60, 0), stripe)]
    out += [box((w + .002, .008, d + .002), (0, h * .80, 0), DARK)]
    for x in (-w * .3, w * .3): out += [box((.05, .085, .018), (x, h * .80 - .045, d / 2 + .004), STEEL), box((.03, .03, .012), (x, h * .80 + .012, d / 2 + .012), STEEL)]
    for x in (-1, 1): out += [tube([(x * w / 2, h * .5, -.09), (x * (w / 2 + .04), h * .5, -.09), (x * (w / 2 + .04), h * .5, .09), (x * w / 2, h * .5, .09)], .009, RUBBER, sides=6), box((.008, .09, .24), (x * (w / 2 + .001), h * .5 - .045, 0), GRAY)]
    return np.concatenate([darken(arrays(out), .05, .5, 12, body), body])


def pallet(w=1.3, d=1.0):
    out = [box((w, .02, .10), (0, .11, -d / 2 + .05 + (d - .10) * i / 6), "#9da2a2 r0.5 m0.6") for i in range(7)] + [box((.06, .09, d), (x, .02, 0), GRAY) for x in (-w / 2 + .06, 0, w / 2 - .06)] + [box((.16, .02, d + .1), (x, .0, 0), GRAY) for x in (-w / 2 + .06, w / 2 - .06)]
    return arrays(out)


def reel(tone, r=.42, wide=.5):
    """Cable on a drum, on its rim, in a cradle. Its axle runs along X."""
    out = []
    for s in (-1, 1):
        out += [cut_out(circle(r, sides=28), .018, GRAY, (s * wide / 2, r + .10, 0), (0, 90, 0), holes=[circle(.06, sides=8), *[circle(.055, .24 * math.cos(a), .24 * math.sin(a), 8) for a in np.arange(5) * math.tau / 5]])]
        out += [tube([(s * (wide / 2 + .06), .02, -.32), (s * (wide / 2 + .06), r + .10, 0), (s * (wide / 2 + .06), .02, .32)], .016, ORANGE, sides=8), box((.10, .015, .80), (s * (wide / 2 + .06), 0, 0), GRAY, r=.005)]
    out += [tube([(-wide / 2 - .1, r + .10, 0), (wide / 2 + .1, r + .10, 0)], .022, STEEL, sides=12), tube([(-wide / 2 - .06, .03, -.30), (wide / 2 + .06, .03, -.30)], .012, GRAY, sides=6), tube([(-wide / 2 - .06, .03, .30), (wide / 2 + .06, .03, .30)], .012, GRAY, sides=6)]
    turns = 12
    outline = [(.15, -wide / 2 + .01)]
    for i in range(turns): # Its side is a row of round turns
        y = -wide / 2 + .02 + (wide - .04) * (i + .5) / turns
        outline += [(r - .10 + .014 * math.cos(a), y + (wide - .04) / turns / 2 * math.sin(a)) for a in (-1.5, 0, 1.5)]
    outline += [(.15, wide / 2 - .01)]
    out += [lathe(outline, tone, (0, r + .10, 0), (0, 0, 90), sides=24, crease=80)]
    out += [tube(smooth([(.05, r + .10, r - .09), (.06, .25, r + .02), (.08, .012, r + .15), (.3, .012, r + .4), (.1, .012, r + .7)], 5), .013, tone, sides=6)]
    return arrays(out)


def bottles(count=5, tone=SAGE):
    """Gas bottles standing in a rack."""
    one = [lathe([(0, 0), (.105, 0), (.11, .01), (.11, 1.12), (.10, 1.20), (.06, 1.27), (.03, 1.30), (.03, 1.34), (.022, 1.35), (.022, 1.40), (0, 1.41)], tone, sides=12), lathe([(.111, .98), (.112, .98), (.112, 1.06), (.111, 1.06)], ORANGE, sides=12), box((.05, .035, .035), (0, 1.35, .03), STEEL), lathe([(0, 0), (.028, 0), (.03, .008), (.0, .012)], ORANGE, (0, 1.41, 0), sides=10)]
    one = arrays(one)
    w = count * .25
    rack = [box((w + .10, .05, .30), (0, .0, 0), GRAY)] + [box((w + .10, .04, .02), (0, y, z), GRAY) for y in (.45, .95) for z in (-.14, .14)] + [box((.04, 1.05, .04), (x, .03, z), GRAY) for x in (-w / 2 - .03, w / 2 + .03) for z in (-.14, .14)] + [box((.02, .04, .28), (x, y, 0), GRAY) for x in (-w / 2 - .03, w / 2 + .03) for y in (.45, .95)]
    return np.concatenate([arrays(rack), *[move(one, (-w / 2 + .125 + .25 * i, .05, 0), yaw=70 * i) for i in range(count)]])


def drum(tone, lying=False):
    """A fuel drum with two rolling hoops."""
    outline = [(0, .02), (.27, .02), (.285, .0), (.292, .012), (.286, .03), (.282, .27), (.296, .29), (.296, .305), (.282, .325), (.282, .55), (.296, .57), (.296, .585), (.282, .605), (.286, .845), (.292, .863), (.285, .875), (.27, .855), (0, .855)]
    rows = arrays([lathe(outline, tone, sides=28), lathe([(0, 0), (.035, 0), (.035, .018), (0, .02)], STEEL, (.16, .855, 0), sides=10), lathe([(0, 0), (.02, 0), (.02, .015), (0, .016)], STEEL, (-.17, .855, .02), sides=8)])
    return move(rows, (0, .296, 0), pitch=90) if lying else rows


def load(w=1.5, h=.75, d=1.0):
    """Goods under a cover that is tied down."""
    cloth = sheet((w + 1.5, d + 1.5), "#8c9079 r0.95", (0, h + .25, 0), parts=(48, 40))
    under = [box((w * .55, h, d * .9), (-w * .2, 0, 0), GRAY), box((w * .38, h * .72, d * .85), (w * .29, 0, .02), GRAY), box((9, .02, 9), (0, -.02, 0), GRAY)]
    drape([cloth], under, seconds=2.4, stiff=1.2, thick=.012)
    for one in under: bpy.data.objects.remove(one)
    modify(cloth, "DECIMATE", ratio=.3); cloth.data.shade_smooth(); modify(cloth, "SOLIDIFY", thickness=.006, offset=1)
    out = [cloth]
    for x in (-w * .28, w * .12): out += [tube(smooth([(x, .02, d / 2 + .22), (x, h * .5, d / 2 + .07), (x, h + .02, d / 2 - .04), (x, h + .04, 0), (x, h + .02, -d / 2 + .04), (x, h * .5, -d / 2 - .07), (x, .02, -d / 2 - .22)], 5), .009, ORANGE, sides=6)]
    return arrays(out)


def sled():
    """A sled to pull loads on, with its rope."""
    out = [box((.72, .018, .10), (0, .20, -.50 + .125 * i), "#9da2a2 r0.5 m0.6") for i in range(9)]
    for x in (-.32, .32):
        out += [tube(smooth([(x, .035, -.62), (x, .02, -.4), (x, .02, .45), (x, .05, .62), (x, .18, .78), (x, .30, .80)], 5), .018, ALUMINUM, sides=8), box((.05, .012, 1.05), (x, .0, -.05), STEEL, r=.004)]
        out += [tube([(x, .03, z), (x, .21, z)], .012, ALUMINUM, sides=6) for z in (-.45, 0, .45)] + [box((.03, .03, 1.1), (x, .175, -.02), GRAY, r=.005)]
    out += [tube([(-.32, .30, .80), (.32, .30, .80)], .014, ORANGE, sides=8), tube(smooth([(-.32, .28, .80), (-.2, .10, 1.0), (0, .012, 1.25), (.25, .012, 1.45), (.5, .012, 1.3), (.45, .012, 1.0), (.32, .28, .80)], 6), .008, CLOTH, sides=5)]
    return arrays(out)


def scoop():
    """A long shovel."""
    blade = bpy.data.meshes.new("blade")
    dots = [(x * .11, -.02 - .26 * y, .03 * (x * x) + .02 * y * y) for y in np.linspace(0, 1, 5) for x in np.linspace(-1, 1, 5)]
    blade.from_pydata([game(*p) for p in dots], [], [(r * 5 + i, r * 5 + i + 1, (r + 1) * 5 + i + 1, (r + 1) * 5 + i) for r in range(4) for i in range(4)])
    out = [modify(kit._add("blade", blade, STEEL), "SOLIDIFY", thickness=.003, offset=0), tube([(0, -.06, .01), (0, 1.15, 0)], .013, ALUMINUM, sides=8), tube([(-.06, 1.24, 0), (0, 1.15, 0), (.06, 1.24, 0), (-.06, 1.24, 0)], .010, ORANGE, sides=6)]
    return move(arrays(out), (0, .27, 0))


def wheel():
    """A spare wheel for the rover, lying flat: wire mesh on a dished hub."""
    out = [lathe([(.11, .0), (.12, .0), (.15, .05), (.15, .17), (.12, .21), (.11, .21)], ALUMINUM, sides=24), lathe([(0, .09), (.11, .07), (.11, .13), (.05, .15), (0, .15)], GRAY, sides=20)]
    out += [tube([(r * math.cos(a), y, r * math.sin(a)) for a in np.linspace(0, math.tau, 37)], .009, "#a9aeae r0.4 m0.85", sides=5) for r, y in ((.36, .0), (.395, .055), (.40, .105), (.395, .155), (.36, .21))]
    out += [tube([(.36 * math.cos(a), 0, .36 * math.sin(a)), (.40 * math.cos(a + s * .09), .105, .40 * math.sin(a + s * .09)), (.36 * math.cos(a + s * .18), .21, .36 * math.sin(a + s * .18))], .0045, "#a9aeae r0.4 m0.85", sides=4, caps=False) for a in np.arange(26) * math.tau / 26 for s in (-1, 1)]
    out += [tube([(.14 * math.cos(a), .10, .14 * math.sin(a)), (.37 * math.cos(a), .10, .37 * math.sin(a))], .012, ALUMINUM, sides=6) for a in np.arange(8) * math.tau / 8]
    out += [box((.13, .012, .05), (.385 * math.cos(a), .10, .385 * math.sin(a)), ORANGE, turn=(90, -math.degrees(a) + 90, 0)) for a in np.arange(12) * math.tau / 12]
    return arrays(out)


def junction(label=False):
    """A cable box on short legs."""
    out = [box((.52, .38, .24), (0, .22, 0), "#a9ada7 r0.5", r=.018), box((.46, .32, .014), (0, .25, .122), WHITE, r=.006), box((.03, .08, .03), (.18, .37, .135), ORANGE, r=.006), box((.56, .02, .30), (0, .60, .01), GRAY, r=.006)]
    out += [tube([(x, .24, z), (x * 1.2, 0, z * 1.5)], .014, ALUMINUM, sides=6) for x in (-.2, .2) for z in (-.09, .09)] + [box((.10, .01, .10), (x * 1.2, 0, z * 1.5), GRAY) for x in (-.2, .2) for z in (-.09, .09)]
    out += [lathe([(0, 0), (.022, 0), (.022, .05), (0, .05)], STEEL, (x, .20, .0), (180, 0, 0), sides=10) for x in (-.15, -.05, .05, .15)]
    rows = arrays(out)
    return np.concatenate([rows, *[move(bolt(), (x, y, .129)) for x in (-.21, .21) for y in (.27, .55)]])


def hatch():
    """An iron ring in the ground with a hinged lid, and the lid's wheel apart."""
    iron, brass = "#4a4540 r0.6 m0.6", "#a8843c r0.35 m0.9"
    ring_ = [lathe([(.61, -.2), (.84, -.2), (.84, .03), (.82, .045), (.82, .09), (.80, .12), (.75, .145), (.67, .15), (.635, .145), (.62, .12), (.61, .10)], iron, sides=56)]
    ring_ += [box((.10, .10, .32), (x, .10, -.70), iron, r=.018) for x in (-.21, .21)] + [lathe([(0, -.27), (.028, -.27), (.028, .27), (0, .27)], STEEL, (0, .19, -.80), (0, 0, 90), sides=14)]
    for i in range(16):
        a = math.tau * (i + .5) / 16
        ring_ += [lathe([(.031, 0), (.027, .022), (.012, .028), (0, .029)], brass, (math.sin(a) * .735, .143, math.cos(a) * .735), sides=6)]
    lid = [lathe([(0, -.05), (.60, -.05), (.60, .10), (.585, .125), (.555, .135), (.52, .135), (.50, .15), (.42, .175), (.22, .197), (0, .203)], iron, sides=56), lathe([(.445, .17), (.45, .182), (.43, .188), (.425, .178)], iron, sides=56)]
    for i in range(6):
        a = math.tau * i / 6
        lid += [box((.035, .02, .19), (math.sin(a) * .33, .172, math.cos(a) * .33), iron, r=.006, turn=(5, math.degrees(a), 0))]
    lid += [lathe([(0, 0), (.055, 0), (.055, .02), (.035, .03), (.03, .07), (0, .07)], brass, (0, .20, -.06), sides=20)]
    wheel_ = [tube([(math.sin(a) * .19, 0, math.cos(a) * .19) for a in np.linspace(0, math.tau, 37)], .0155, brass, sides=10)] + [tube(smooth([(0, -.012, 0), (math.sin(a) * .09, -.018, math.cos(a) * .09), (math.sin(a) * .19, 0, math.cos(a) * .19)], 4), .011, brass, sides=8) for a in np.arange(5) * math.tau / 5]
    wheel_ += [lathe([(0, -.05), (.03, -.05), (.034, .0), (.028, .022), (0, .026)], brass, sides=16)]
    return arrays(ring_), arrays(lid), arrays(wheel_)


def wrench():
    """A double-ended spanner with a band of orange tape."""
    jaw = lambda s: cut_out([(s * .085, -.012), (s * .10, -.026), (s * .122, -.030), (s * .142, -.022), (s * .146, -.012), (s * .122, -.012), (s * .115, 0), (s * .122, .012), (s * .146, .012), (s * .142, .022), (s * .122, .030), (s * .10, .026), (s * .085, .012)][::s], .013, STEEL, (0, .009, 0), (90, 0, 0), r=.002)
    out = [jaw(1), jaw(-1), cut_out(rounded(.19, .024, .008), .009, STEEL, (0, .009, 0), (90, 0, 0), r=.002), cut_out(rounded(.05, .027, .006), .0115, ORANGE, (.03, .009, 0), (90, 0, 0), r=.002)]
    return arrays(out)


# --- Rocks

def rock(seed, fine=3, flat=.75, cuts=12, keep=1.0):
    """A block broken from bedrock: planes knocked off, pits, and edges rounded by a long rain of dust. A meter across."""
    grid = bmesh.new()
    bmesh.ops.create_icosphere(grid, subdivisions=fine, radius=.5)
    dice = np.random.default_rng(seed)
    planes = []
    for _ in range(cuts):
        n = dice.normal(size=3) * (1, .8, 1); planes.append((n / np.linalg.norm(n), dice.uniform(.24, .43)))
    pits = [(q / np.linalg.norm(q), dice.uniform(.05, .15)) for q in dice.normal(size=(7, 3))]
    away = Vector((seed * 3.7, seed * 1.3, seed * 9.1))
    stretch = np.array([dice.uniform(.85, 1.2), dice.uniform(flat * .85, flat * 1.1), dice.uniform(.75, 1.0)])
    for dot in grid.verts:
        p = np.array([dot.co.x, dot.co.z, -dot.co.y])
        for n, far in planes:
            over = p @ n - far
            if over > -.03: p = p - n * (over + .03 - .03 * math.exp(-(over + .03) / .03) if over + .03 > 0 else 0) # A little round at the edge
        way = p / max(np.linalg.norm(p), 1e-6)
        for q, wide in pits:
            d = np.linalg.norm(way - q) / wide
            if d < 1: p = p - way * .035 * (1 - d * d)
        v = Vector(p)
        p = p + way * (.050 * clouds.noise(v * 3.1 + away) + .028 * clouds.noise(v * 7.3 + away) + .014 * (1 - 2 * abs(clouds.noise(v * 11 + away))))
        dot.co = game(*(p * stretch))
    mesh = bpy.data.meshes.new("rock"); grid.to_mesh(mesh); grid.free()
    thing = kit._add("rock", mesh, "#8a857b r1")
    if keep < 1: modify(thing, "DECIMATE", ratio=keep)
    sharpen(thing, 38)
    return arrays([thing])


def cairn():
    """Stones piled up by hand, flat ones lowest."""
    dice, out = np.random.default_rng(1204), []
    shapes = [rock(60 + i, 4, .55, keep=.12) for i in range(5)]
    y = 0.0
    for row in range(6):
        count = [6, 5, 4, 3, 2, 1][row]
        for i in range(count):
            a = math.tau * i / count + row * .7
            r = (.34, .28, .21, .14, .08, 0)[row]
            size = dice.uniform(.34, .42) * (1 - .08 * row)
            one = move(shapes[dice.integers(5)], (math.sin(a) * r, y + size * .24, math.cos(a) * r), dice.uniform(0, 360), size, dice.uniform(-9, 9), dice.uniform(-9, 9))
            one[:, 6:9] *= dice.uniform(.72, 1.08)
            out.append(one)
        y += .165 - .008 * row
    return np.concatenate(out)


def main():
    start()
    file = File()
    file.add("ChairGreen", chair("#3f6f5a r0.8", "#d9d4c2 r0.8")); file.add("ChairOrange", chair("#c4501c r0.8", "#d9d4c2 r0.8"))
    file.add("Marker", marker()); file.add("Flag", flag()); file.add("PathLamp", path_lamp()); file.add("PadLamp", pad_lamp()); file.add("Bag", bag())
    ring_, lid, wheel_ = hatch()
    file.add("HatchRing", ring_); file.add("HatchLid", lid); file.add("HatchWheel", wheel_); file.add("Wrench", wrench()); file.add("Cairn", cairn())
    file.add("ChairBlanket", chair("#3f6f5a r0.8", "#d9d4c2 r0.8"), chair_blanket()); file.add("Blanket", blanket()); file.add("Radio", radio()); file.add("Director", director())
    for node in ("ChairGreen", "ChairBlanket", "ChairOrange", "Marker", "PathLamp", "PadLamp", "HatchRing", "HatchLid", "Cairn"): file.shade(node, .12, .6)
    file.save("art/models/moon_outside/things.glb")
    rocks = File()
    for i in range(4): rocks.add(f"Rock{i + 1}", rock(11 + i, 4, (.8, .6, .75, .9)[i], keep=.3)); rocks.add(f"Boulder{i + 1}", rock(11 + i, 5, (.8, .6, .75, .9)[i], keep=.3))
    for i in range(3): rocks.add(f"Stone{i + 1}", rock(31 + i, 3, .65, 7, .25))
    rocks.save("art/models/moon_outside/rocks.glb", lods=True)


if __name__ == "__main__":
    main()
