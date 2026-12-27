#!/usr/bin/env python3
"""The carved parts of the chamber under the footings, and what the six years leave there.

  ~/.cache/skyrise-tools/blender/bin/python tools/deep/chamber_models.py [slab panel cab table things] [--look]

slab.glb     The stone door. Its dates are filled with lime until their stones are cleaned: fill_1609 and so on.
panel.glb    The panel in the stone cab: button_1609, date_1609 (which glows) and so on, and the worn button.
cab.glb      Paneling, rail, floor and the lamp of the cab.
table.glb    The round table with a place for each year.
things.glb   One thing from each year, and the tower.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from kit import *

YEARS = ["1609", "1664", "1791", "1846", "1931", "2091"]
FOLDER = "art/models/deep_chamber/"
STONE, PALE, WORN, SUNK = "deep_carved #d8c49c", "deep_carved #e6d6b2", "deep_carved #f2e8cc", "deep_carved #a8946c"
DARK, LIME = "#2a2117 r0.9", "#c9bd9c r0.95"
FONT = str(ROOT / "art/fonts/serif_bold.ttf")


def letters(text, high, x=0.0, y=0.0, turn=0.0, spread=1.08):
    """The outlines of a word, `high` tall, its middle at x, y."""
    curve = bpy.data.curves.new("word", "FONT"); curve.body = text; curve.font = bpy.data.fonts.load(FONT, check_existing=True); curve.align_x = "CENTER"; curve.space_character = spread; curve.size = 1; curve.resolution_u = 3
    thing = bpy.data.objects.new("word", curve); bpy.context.collection.objects.link(thing); bpy.context.view_layer.update()
    shape = thing.to_curve(bpy.context.evaluated_depsgraph_get()); loops = []
    for line in shape.splines:
        dots = line.bezier_points; n = len(dots); loop = []
        for i in range(n):
            a, b = dots[i], dots[(i + 1) % n]; straight = a.handle_right_type in ("VECTOR",) and b.handle_left_type in ("VECTOR",)
            for k in range(1 if straight else 3):
                t = k / 3; loop.append(((1 - t) ** 3 * a.co + 3 * (1 - t) ** 2 * t * a.handle_right + 3 * (1 - t) * t * t * b.handle_left + t ** 3 * b.co)[:2])
        kept = [p for i, p in enumerate(loop) if math.dist(p, loop[i - 1]) > 1e-4]; loops.append(kept)
    thing.to_curve_clear(); bpy.data.objects.remove(thing)
    ys = [p[1] for l in loops for p in l]; xs = [p[0] for l in loops for p in l]; size = high / (max(ys) - min(ys)); mx, my = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2; c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return [[(x + ((px - mx) * c - (py - my) * s) * size, y + ((px - mx) * s + (py - my) * c) * size) for px, py in l] for l in loops]


def wide(loops): xs = [p[0] for l in loops for p in l]; return max(xs) - min(xs)


def engraved(outline, depth, finish, at, words, turn=(0, 0, 0)):
    """A plate with words cut right through it. `at` is the middle of its front face."""
    made = cut_out(outline, depth, finish, (at[0], at[1], at[2] - depth / 2), turn, 0.0, words); made["flat"] = True; return made


def frame(w, h, band, deep, finish, x, y, z, r=.004):
    """A raised border around x, y. Its back lies at z."""
    return cut_out(rounded(w, h, .012, x, y, 2), deep, finish, (0, 0, z + deep / 2), r=r, holes=[rounded(w - band * 2, h - band * 2, .008, x, y, 2)])


def dim(things, reach, strength, rays):
    """shade(), but not for plates with words, whose long thin triangles would show."""
    shade([t for t in things if not t.get("flat")], reach, strength, rays)


def worn(things, by=.0025, size=.06, tint_by=.16):
    """Rubs shapes a little out of true and stains them unevenly."""
    for i, t in enumerate(things):
        t.get("flat") or tint(t, lambda p, c, i=i: c * (1 - tint_by / 2 + tint_by * (noise.noise(p * 9 + Vector((i, 0, 0))) + noise.noise(p * 3.1))))
    return things


# --- The slab

def tower_relief(z, high=1.42, foot=-.62, broad=.40):
    """The tower itself, stepping in, in low relief."""
    out = []; tiers = ((1.0, .46, .030), (.76, .28, .026), (.50, .17, .022), (.24, .09, .018)); y = foot
    for share, part, deep in tiers:
        w, h = broad * share, high * part; out.append(box((w, h, deep), (0, y, z + deep / 2 - .004), STONE, .006)); n = max(2, round(w / .05))
        for i in range(n + 1): out.append(box((.013, h + .012, deep + .012), (-w / 2 + w * i / n, y, z + deep / 2), PALE, .004))
        for k in range(int(h / .052)):
            for i in range(n): out.append(box((w / n * .42, .026, .006), (-w / 2 + w * (i + .5) / n, y + .018 + k * .052, z + deep - .0025), "#4d3f2a r0.9", 0))
        out.append(box((w + .03, .02, deep + .016), (0, y + h - .01, z + deep / 2), PALE, .005)); y += h
    out.append(lathe([(.03, 0), (.022, .05), (.006, .09), (0, .13)], PALE, (0, y, z + .004), sides=6))
    out.append(box((broad * 1.5, .035, .05), (0, foot - .035, z + .018), PALE, .006)); return out


def slab_face(front):
    """One side, facing +z at `front`. Returns its still parts and the lime in each date."""
    out, fill = [], {}
    out += [frame(1.2, 2.2, .085, .05, STONE, 0, 0, front - .05, .008), frame(1.03, 2.03, .035, .034, PALE, 0, 0, front - .05, .01), frame(.96, 1.96, .02, .02, STONE, 0, 0, front - .05, .007)]
    out += tower_relief(front - .052)
    for i, year in enumerate(YEARS):
        x, y = (-.335 if i < 3 else .335), .62 - (i % 3) * .43; words = letters(year, .066, x, y)
        out += [engraved(rounded(.28, .17, .02, x, y, 3), .02, PALE, (0, 0, front - .022), words), box((.26, .15, .006), (x, y - .075, front - .043), DARK), frame(.31, .20, .018, .036, STONE, x, y, front - .05, .006)]
        fill[year] = [cut_out(l, .015, LIME, (0, 0, front - .0325)) for l in outer(words)]
    for i in range(15): out.append(box((.026, .20, .022), (-.413 + i * .059, -.93, front - .042), STONE, .009))  # Fluting at the foot and a frieze over the head.
    out += [box((.96, .05, .03), (0, -.70, front - .04), PALE, .012), box((.96, .03, .024), (0, .86, front - .042), PALE, .01)]
    for i in range(13): out.append(box((.045, .045, .02), (-.408 + i * .068, .905, front - .042), PALE, .007, (0, 0, 45)))
    return out, fill


def outer(loops):
    """Words as separate shapes, each figure with its own holes, for cut_out. Holes stay open enough to be seen."""
    inside = lambda p, l: sum((a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0] for a, b in zip(l, l[1:] + l[:1])) % 2
    return [l for l in loops if not any(inside(l[0], k) for k in loops if k is not l)]


def slab():
    body = [box((1.2, 2.2, .12), (0, -1.1, 0), SUNK)]; a, fill = slab_face(.11); b, spare = slab_face(.11)
    for t in [t for l in spare.values() for t in l]: bpy.data.objects.remove(t)
    for t in b: t.matrix_world = turned(0, 180, 0) @ t.matrix_world
    bpy.context.view_layer.update(); still = body + a + b; dim(still, .05, .75, 16); worn(still); nodes = {"slab": still}
    for y in YEARS: nodes["fill_" + y] = fill[y]
    return export(FOLDER + "slab.glb", nodes)


# --- The panel. It is made facing +z, with the middle of its back at the origin.

PLATE = (.42, 1.22)
ROW = .152


def panel():
    rows = ["2091", "worn", "1931", "1846", "1791", "1664", "1609"]; words, holes, nodes, still = [], [], {}, []; top = ROW * 3; glow = {}
    for i, year in enumerate(rows):
        y = top - i * ROW
        if year == "worn": holes.append(circle(.056, 0, y, 40)); continue
        w = letters(year, .056, .062, y); words += w; holes.append(circle(.044, -.125, y, 36)); glow[year] = [box((wide(w) + .03, .085, .004), (.062, y - .0425, .0535), "#fff1d2 r0.6 g1")]
    still.append(engraved(rounded(*PLATE, .03, steps=5), .03, PALE, (0, 0, .06), words + holes)); still.append(cut_out(rounded(*PLATE, .03, steps=5), .024, STONE, (0, 0, .012)))
    still += [frame(PLATE[0] + .07, PLATE[1] + .07, .045, .068, STONE, 0, 0, 0, .012), frame(PLATE[0] + .012, PLATE[1] + .012, .014, .068, PALE, 0, 0, 0, .004)]
    ring = lambda x, y, r: lathe([(r + .014, 0), (r + .012, .006), (r + .004, .009), (r - .002, .004), (r - .003, -.03)], STONE, (x, y, .060), (90, 0, 0), 36)
    knob = lambda x, y, r, finish: lathe([(r, 0), (r, .036), (r * .93, .044), (r * .80, .047), (r * .70, .0445), (r * .35, .041), (0, .040)], finish, (x, y, .024), (90, 0, 0), 32)
    for i, year in enumerate(rows):
        y = top - i * ROW
        if year == "worn": still.append(ring(0, y, .056)); nodes["button_worn"] = [knob(0, y, .052, "#efe6cf r0.22")]; continue
        still.append(ring(-.125, y, .044)); nodes["button_" + year] = [knob(-.125, y, .040, WORN)]
    for y in (.565, -.565): still.append(box((.30, .010, .012), (0, y - .005, .064), STONE, .004))
    for s in (-1, 1): still.append(lathe([(.016, 0), (.016, .006), (.009, .012), (0, .013)], STONE, (0, s * .588, .06), (90, 0, 0), 12))
    dim(still, .05, .8, 20); worn(still, tint_by=.12); [shade(v, .02, .3) for k, v in nodes.items()]; nodes["panel"] = still
    for y, t in glow.items(): nodes["date_" + y] = t
    export(FOLDER + "panel.glb", nodes)


# --- The cab: 2.4 m wide, from z = -1.3 to 0.95, 2.6 m high

def cab():
    W, B, F, H = 1.2, -1.3, .95, 2.6; out = []; lamp = []
    def side(length, place, turn, panels, skip=()):
        """Paneling along one wall, made at z = 0 facing +z and then carried to its place."""
        made = [box((length, .17, .05), (0, 0, .025), STONE, .008), box((length, .035, .066), (0, .17, .033), PALE, .012), box((length, .05, .045), (0, .80, .0225), STONE, .008), box((length, .10, .06), (0, 2.44, .03), STONE, .01), box((length, .05, .10), (0, 2.54, .05), PALE, .018)]
        w = length / panels
        for i in range(panels):
            x = -length / 2 + w * (i + .5); made += [frame(w - .10, .50, .03, .03, PALE, x, .505, 0, .01), box((w - .24, .36, .022), (x, .325, .011), STONE, .01)]
            if i not in skip: made += [frame(w - .10, 1.18, .03, .03, PALE, x, 1.62, 0, .01), frame(w - .18, 1.10, .012, .018, STONE, x, 1.62, 0, .005)]
        for t in made: t.matrix_world = Matrix.Translation(game(*place)) @ turned(0, turn, 0) @ t.matrix_world
        return made
    out += side(2.4, (0, 0, B), 0, 3) + side(F - B, (-W, 0, (F + B) / 2), 90, 3) + side(F - B, (W, 0, (F + B) / 2), -90, 3, (2,))
    for x, z, a in ((-W + .05, B + .05, 0), (W - .05, B + .05, 0)): out.append(lathe([(.075, 0), (.075, .16), (.05, .19), (.045, .24), (.045, 2.34), (.06, 2.38), (.075, 2.44), (.075, 2.6)], PALE, (x, 0, z), sides=20))
    rail = lambda path: tube(path, .026, WORN, sides=14)
    out += [rail([(-1.02, .93, B + .115), (1.02, .93, B + .115)]), rail([(-W + .115, .93, B + .16), (-W + .115, .93, F - .10)]), rail([(W - .115, .93, B + .16), (W - .115, .93, .02)])]
    def hold(x, z, turn): t = [box((.05, .10, .022), (0, .86, .011), STONE, .006), box((.030, .034, .09), (0, .888, .05), STONE, .008), lathe([(.031, -.02), (.034, 0), (.031, .02)], PALE, (0, .93, .115), (0, 0, 90), 14)]; [setattr(q, "matrix_world", Matrix.Translation(game(x, 0, z)) @ turned(0, turn, 0) @ q.matrix_world) for q in t]; return t
    for x in (-.95, 0, .95): out += hold(x, B, 0)
    for z in (-1.05, -.2, .75): out += hold(-W, z, 90)
    for z in (-1.05, -.05): out += hold(W, z, -90)
    out += [cut_out(rounded(2.38, 2.23, .02, 0, 0, 2), .012, STONE, (0, .006, (F + B) / 2), (-90, 0, 0), 0, [circle(.62, 0, 0, 48)]), lathe([(0, .004), (.40, .004), (.41, .008), (.46, .008), (.47, .004), (.60, .004), (.62, .012)], SUNK, (0, 0, (F + B) / 2), sides=48)]
    for i in range(12): out.append(box((.11, .005, .055), (.53 * math.cos(math.tau * i / 12), .004, (F + B) / 2 + .53 * math.sin(math.tau * i / 12)), PALE, .002, (0, -360 * i / 12, 0)))
    mid = (0, H, (F + B) / 2); out += [lathe([(.40, 0), (.42, -.05), (.47, -.065), (.52, -.05), (.54, -.02), (.60, -.012), (.62, 0)], PALE, mid, sides=48)]
    for i in range(8): a = math.tau * (i + .5) / 8; out.append(box((.30, .02, .05), (.80 * math.cos(a), H - .02, (F + B) / 2 + .80 * math.sin(a)), STONE, .006, (0, -math.degrees(a), 0)))
    lamp.append(lathe([(0, -.052), (.14, -.05), (.28, -.038), (.37, -.018), (.405, 0)], "#f4dfb4 r0.5 g1", mid, sides=40))
    shade(out, .10, .75, 18); worn(out, tint_by=.14); export(FOLDER + "cab.glb", {"cab": out, "lamp": lamp})


# --- The table

RIM = .92


def table():
    out = []; words = []; holes = []; glow = {}
    for i, year in enumerate(YEARS):
        a = math.radians(210 - i * 60); x, y = .60 * math.cos(a), .60 * math.sin(a); holes.append(circle(.155, x, y, 36)); words += letters(year, .052, .845 * math.cos(a), .845 * math.sin(a), math.degrees(a) + 90, 1.12)
        out.append(cut_out(circle(.158, sides=36), .004, SUNK, (x, .824, -y), (-90, 0, 0))); out.append(lathe([(.156, .0), (.160, .007), (.170, .008), (.176, .0)], PALE, (x, .8605, -y), sides=36))
    holes.append(circle(.17, 0, 0, 6)); top = cut_out(circle(RIM, sides=96), .034, STONE, (0, .8435, 0), (-90, 0, 0), 0, words + holes); top["flat"] = True; out.append(top)
    out += [lathe([(0, .815), (RIM - .02, .815), (RIM - .02, .828)], DARK, sides=48), cut_out(circle(.172, 0, 0, 6), .004, SUNK, (0, .8235, 0), (-90, 0, 0)), lathe([(.30, .70), (.55, .745), (.80, .775), (.90, .785), (.935, .80), (.945, .825), (.935, .85), (RIM - .001, .8605)], PALE, sides=96, crease=30)]
    out += [lathe([(.72, 0), (.72, .07), (.69, .09), (.66, .10), (.66, .15), (.60, .175), (.50, .20), (.42, .25), (.36, .30)], STONE, sides=64), lathe([(.33, .29), (.35, .30), (.35, .31), (.30, .34), (.29, .40), (.29, .60), (.31, .65), (.37, .68), (.40, .70), (.40, .715), (.30, .72)], SUNK, sides=48)]
    for i in range(24): a = math.tau * i / 24; out.append(lathe([(.030, .335), (.027, .36), (.026, .60), (.030, .64)], STONE, (.285 * math.cos(a), 0, .285 * math.sin(a)), sides=8))
    dim(out, .09, .75, 18); worn(out, tint_by=.14); export(FOLDER + "table.glb", {"table": out})


# --- What the years leave

def surface(high, r, finish, rows=26, sides=64):
    """A disk bent by `high(share out, angle)`, which gives its radius share and height."""
    dots, faces = [(0, 0, high(0, 0)[1])], []
    for i in range(1, rows + 1):
        for k in range(sides): a = math.tau * k / sides; s, h = high(i / rows, a); dots.append((r * s * math.cos(a), r * s * math.sin(a), h))
    at = lambda i, k: 1 + (i - 1) * sides + k % sides
    for k in range(sides): faces.append((0, at(1, k), at(1, k + 1)))
    for i in range(1, rows):
        for k in range(sides): faces.append((at(i, k), at(i + 1, k), at(i + 1, k + 1), at(i, k + 1)))
    mesh = bpy.data.meshes.new("surface"); mesh.from_pydata(dots, [], faces)
    from kit import _add
    return _add("surface", mesh, finish)


def shell():
    long = lambda a: 1 + .34 * max(0, math.cos(a)) ** 1.5 - .10 * abs(math.sin(a)) + .035 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 4)))
    cup = lambda s, a: (s * long(a), .017 * s ** 2.4 + .0035 * noise.noise(Vector((s * 2 * math.cos(a), s * 2 * math.sin(a), 2))) + .003)
    def rough(s, a): x = cup(s, a); step = (s * 9 + .8 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, 1)))) % 1; return x[0] * (1.012 + .012 * step), x[1] - .0065 * (1 - s ** 6) - .0028 * step + .0028 * noise.noise(Vector((s * 9 * math.cos(a), s * 9 * math.sin(a), 7)))
    inside, outside = surface(cup, .058, "#e9e4d8 r0.16"), surface(rough, .058, "#7d766a r0.95")
    tint(inside, lambda p, c: c * (.93 + .09 * noise.noise(p * 40)) * (1 if (p.x - .018) ** 2 + (p.z + .008) ** 2 > .011 ** 2 else .42) + Vector((.05, 0, .09)) * (1 if (p.x - .018) ** 2 + (p.z + .008) ** 2 < .011 ** 2 else 0) + Vector((.02, .0, .05)) * max(0, noise.noise(p * 22)))
    tint(outside, lambda p, c: c * (.75 + .5 * noise.noise(p * 90 + Vector((3, 0, 0))) + .35)); return [inside, outside]


def pipe():
    clay = "#ded6c4 r0.55"; stem = tube([(-.17, .012, 0), (-.08, .0095, 0), (0, .010, 0), (.055, .012, 0)], .0042, clay, sides=10, smooth=4); modify(stem, "SIMPLE_DEFORM", deform_method="TAPER", factor=0)
    bowl = lathe([(.0045, -.004), (.0068, 0), (.0092, .010), (.0112, .022), (.0110, .032), (.0096, .040), (.0084, .0405), (.0082, .036), (.0085, .022), (.005, .010), (0, .008)], clay, (.060, .012, 0), (0, 0, -16), 24); heel = lathe([(.0036, 0), (.004, .006)], clay, (.0585, .003, 0), sides=10)
    dark = lathe([(0, 0), (.0082, 0)], "#1c1712 r0.95", (.0675, .046, 0), (0, 0, -16), 18); band = lathe([(.0100, 0), (.0104, .0012), (.0100, .0024)], "#c4bba6 r0.6", (.0682, .0425, 0), (0, 0, -16), 24)
    ts = [stem, bowl, heel, dark, band]
    for t in ts[:3]: tint(t, lambda p, c: c * (.92 + .14 * noise.noise(p * 60)) * (.62 if p.x > .058 and p.y > .046 else 1))
    return ts


def spyglass():
    """Lies along z, its large end at the front."""
    brass, leather = "#c59a50 r0.34 m0.45", "#3a2016 r0.62"; o = []
    outline = [((.0245, 0), (.0265, .001), (.0265, .010), (.0245, .012)), None]
    def bar(r, z0, z1, finish): return lathe([(r, 0), (r, z1 - z0)], finish, (0, .0275, z0), (90, 0, 0), 40)
    def band(r, z, w=.008): return lathe([(r - .0015, 0), (r + .0012, .0012), (r + .0012, w - .0012), (r - .0015, w)], brass, (0, .0275, z), (90, 0, 0), 40)
    o += [bar(.0235, -.01, .150, leather), band(.0250, .142, .020), band(.0245, -.012, .010), bar(.0205, -.085, -.01, brass), band(.0212, -.092, .008), bar(.0172, -.155, -.09, brass), band(.0180, -.163, .009), lathe([(0, 0), (.0085, 0), (.0125, .0025), (.0165, .0025), (.0172, .006)], "#1a1410 r0.5", (0, .0275, -.166), (90, 0, 0), 32)]
    o.append(lathe([(0, .0035), (.012, .003), (.021, 0)], "#27343a r0.05 m0.2", (0, .0275, .156), (90, 0, 0), 32)); o.append(lathe([(.021, -.004), (.0225, .004), (.0245, .005)], brass, (0, .0275, .157), (90, 0, 0), 40))
    for k in range(16): a = math.tau * k / 16; o.append(tube([(.0237 * math.cos(a), .0275 + .0237 * math.sin(a), .0), (.0237 * math.cos(a), .0275 + .0237 * math.sin(a), .14)], .0004, "#5a3626 r0.7", sides=4)) if k == 12 else None
    for t in o: tint(t, lambda p, c: c * (.88 + .22 * noise.noise(p * 45)))
    return o


def harmonica():
    steel, wood = "#b4b6b2 r0.32 m0.45", "#8a4f30 r0.55"; o = [box((.100, .0075, .026), (0, .006, 0), wood, .0012)]
    for s, y in ((1, .0135), (-1, 0)):
        o.append(box((.102, .0008, .027), (0, .0135 if s > 0 else .0052, 0), "#b08c4c r0.3 m0.45"))
        o.append(cut_out([(-.0125, 0), (.0125, 0), (.0118, .003), (.0085, .0055), (0, .0066), (-.0085, .0055), (-.0118, .003)], .094, steel, (0, .0143 if s > 0 else .0052, 0), (0 if s > 0 else 180, 90, 0), .0006))
        for e in (-1, 1): o += [lathe([(.0016, 0), (.0016, .0006), (.0008, .0012), (0, .0013)], "#c9b070 r0.3 m0.9", (e * .0485, .0142 if s > 0 else .0052, 0), (0 if s > 0 else 180, 0, 0), 10)]
    for i in range(10): o.append(box((.0056, .0046, .0006), (-.0405 + i * .009, .0074, .0131), "#120d0a r0.9"))
    for r in (.0295, .0275): o.append(cut_out(rounded(r * 2.6, .0125, .006, 0, 0), .0003, "#8b8e8b r0.35 m0.45", (0, .0210 - (.0275 - r) * .02, 0), (-90, 0, 0), 0, [rounded(r * 2.6 - .0012, .0113, .0054, 0, 0)]))
    return o


def jar():
    """A sealed jar with a fern growing in it. The glass is a node of its own."""
    glass = [lathe([(0, .002), (.040, .002), (.046, .006), (.048, .014), (.048, .105), (.045, .118), (.036, .128), (.034, .132), (.034, .146), (.036, .148), (.036, .151), (.033, .152)], "#dfeee8 r0.04 a0.16", sides=40)]
    o = [lathe([(0, .0045), (.040, .0045), (.0445, .009), (.0455, .016), (.045, .030), (.030, .035), (0, .037)], "#2b2017 r0.98", sides=32), lathe([(0, .135), (.031, .134), (.033, .150), (.037, .153), (.036, .163), (0, .165)], "#a9825a r0.9", sides=28), tube([(.0365 * math.cos(math.tau * i / 20), .150, .0365 * math.sin(math.tau * i / 20)) for i in range(21)], .0011, "#8f9490 r0.3 m0.9", sides=6)]
    rumple(o[0], .004, .012)
    import random; d = random.Random(2091)
    for i in range(11):
        a, lean, long = math.tau * i / 11 + d.uniform(-.2, .2), d.uniform(.25, .95), d.uniform(.050, .078); n = 13; path = []
        for k in range(n + 1): s = k / n; out = min(lean * long * (s * .55 + .45 * s * s), .036); path.append(Vector((out * math.cos(a), .034 + long * (s - .33 * lean * s * s), out * math.sin(a))))
        green = d.choice(("#3f6b2a", "#55832f", "#2f5a28")) + " r0.6"; o.append(tube([tuple(p) for p in path], .00045, "#5a6b34 r0.7", sides=4)); mesh = bpy.data.meshes.new("leaf"); v, f = [], []
        for k in range(2, n + 1):
            p, along = path[k], (path[k] - path[k - 1]).normalized(); side = Vector((-math.sin(a), 0, math.cos(a))); w = .0125 * math.sin(math.pi * min(1, .16 + k / n * .84)) ** .8 + .001
            for s in (-1, 1): i0 = len(v); tip = p + side * s * w + along * .004 - Vector((0, w * .25, 0)); v += [game(*(p - along * .0012)), game(*(p + side * s * w * .5 + along * .0036)), game(*tip), game(*(p + side * s * w * .55 - along * .0014))]; f.append((i0, i0 + 1, i0 + 2, i0 + 3)); f.append((i0 + 3, i0 + 2, i0 + 1, i0))
        mesh.from_pydata(v, [], f); from kit import _add; o.append(_add("leaf", mesh, green, smooth=False))
    for i in range(5): o.append(lathe([(0, 0), (.003, .0008), (.0035, .0025), (0, .004)], "#8a8378 r0.8", (d.uniform(-.025, .025), .035, d.uniform(-.025, .025)), sides=7))
    return o, glass


def tower():
    """The tower in bronze, standing in the middle of the table. It turns."""
    bronze, bright, o = "#96683a r0.42 m0.4", "#c79a56 r0.32 m0.45", []; y = .02; o.append(lathe([(0, 0), (.150, 0), (.156, .006), (.150, .014), (.135, .020), (0, .020)], bronze, sides=6))
    for w, d, h in ((.150, .112, .20), (.118, .088, .13), (.080, .060, .085), (.042, .034, .05)):
        o.append(box((w, h, d), (0, y, 0), bronze, .0015)); nx, nz = round(w / .0125), round(d / .0125)
        for i in range(nx + 1):
            for s in (-1, 1): o.append(box((.0036, h + .004, .0036), (-w / 2 + w * i / nx, y, s * d / 2), bright if i in (0, nx) else bronze, .0008))
        for i in range(1, nz):
            for s in (-1, 1): o.append(box((.0036, h + .004, .0036), (s * w / 2, y, -d / 2 + d * i / nz), bronze, .0008))
        for k in range(int(h / .0125)): o += [box((w - .001, .0035, d + .0022), (0, y + .004 + k * .0125, 0), "#3a291a r0.6 m0.3")]; o += [box((w + .0022, .0035, d - .001), (0, y + .004 + k * .0125, 0), "#3a291a r0.6 m0.3")]
        o.append(box((w + .008, .005, d + .008), (0, y + h - .002, 0), bright, .0012)); y += h
    o.append(lathe([(.008, 0), (.006, .014), (.002, .022), (.0012, .055), (0, .056)], bright, (0, y, 0), sides=12)); return o


def things():
    j, glass = jar(); nodes = {"shell": shell(), "pipe": pipe(), "spyglass": spyglass(), "harmonica": harmonica(), "jar": j, "tower": tower()}
    for n, t in nodes.items(): shade(t, .02 if n != "tower" else .015, .55, 14) if n != "jar" else None
    nodes["jar_glass"] = glass; export(FOLDER + "things.glb", nodes)


if __name__ == "__main__":
    wanted = [a for a in sys.argv[1:] if not a.startswith("--")] or ["slab", "panel", "cab", "table", "things"]
    for name in wanted: start(); globals()[name]()
    if "--look" in sys.argv:
        views = {"slab": ((.5, .35, 2.6), (0, 0, 0), 40), "panel": ((-.35, .15, 1.2), (0, 0, 0), 40), "cab": ((.6, 1.7, 2.4), (0, 1.2, -1), 26), "table": ((0, 2.0, 1.9), (0, .7, 0), 42), "things": ((.12, .22, .34), (0, .04, 0), 40)}
        a, b, z = views[wanted[-1]]; look(f"/tmp/chamber_{wanted[-1]}.png", a, b, (900, 900), z)
