"""Shapes that the models of the life sciences rooms and of the canteen and interview rooms share.

Every shape takes places as the props' data does: x, the height of its underside, z. See tools/blender/kit.py.
Everything stands on y = 0 and faces +Z.
"""
import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/blender"), str(ROOT / "tools/assets")]
from clay import *
from seat_things import pad, welt
from store_things import flat, mix, dark

E, M, OAK, LEATHER, CLOTH = "lab_life_enamel ", "lab_life_steel ", "lib_model_oak ", "lib_model_leather ", "lib_model_cloth "
IVORY, SAND, STONE = E + "#e8e3d1", E + "#c3ad84", E + "#98968a"
DARK, SHADOW, RUBBER = E + "#2e2f2e", "#1b1a18 r0.95", "#1c1c1c r0.95"
STEEL, ALUMINUM = M + "#a9adad", M + "#cfd1cd"
CHROME, BRASS, BAKELITE = "#c9cccd r0.2 m0.9", "#b8924a r0.35 m0.9", "#17130f r0.35"
LINO, PAPER, GLASS = "#565a4e r0.5", "#e9e2cd r0.95", "glass"
WOOD = OAK + "#b07c4c"


def lathe(outline, finish, at=(0, 0, 0), turn=(0, 0, 0), sides=24, crease=40):
    """A spun shape with no more sides than its size needs."""
    wide = max(r for r, _ in outline)
    most = 6 if wide < .009 else 8 if wide < .02 else 10 if wide < .032 else 12 if wide < .045 else 16 if wide < .09 else 24
    return kit.lathe(outline, finish, at=at, turn=turn, sides=min(sides, most), crease=crease)


def slab(w, h, d, x, y, z, finish, r=.004, steps=1, turn=(0, 0, 0)):
    return box((w, h, d), (x, y, z), finish, r=min(r, min(w, h, d) * .45), steps=steps, turn=turn)


def plain(w, h, d, x, y, z, finish, turn=(0, 0, 0)):
    return box((w, h, d), (x, y, z), finish, turn=turn)


def swell(w, h, d, x, y, z, finish, r=.03, bulge=(0, 0, .0), cuts=3, turn=(0, 0, 0), arc=None):
    """A box pressed from sheet: its edges are round all over and its faces belly out, by `bulge` along each axis."""
    arc = arc or (1 if r < .011 else 2 if r < .025 else 3)
    half = (w / 2, h / 2, d / 2)
    lines = []
    for one in half:
        k = min(r, one * .98)
        edge = [k * (1 - math.sin(math.pi / 2 * i / arc)) for i in range(arc + 1)][::-1]  # From the rim inward.
        inner = [-one + k + (2 * one - 2 * k) * i / cuts for i in range(1, cuts)]
        lines.append([-one + e for e in edge] + inner + [one - e for e in edge[::-1]])
    grid = bmesh.new()
    known = {}

    def dot(p):
        key = tuple(round(v, 6) for v in p)
        if key not in known:
            q = [max(-half[i] + min(r, half[i] * .98), min(half[i] - min(r, half[i] * .98), p[i])) for i in range(3)]
            away = [p[i] - q[i] for i in range(3)]
            long = math.sqrt(sum(a * a for a in away))
            s = [q[i] + (away[i] / long * min(r, min(half) * .98) if long > 1e-9 else 0) for i in range(3)]
            full = [1 - min(1, abs(s[i]) / half[i]) ** 2 for i in range(3)]
            for i in range(3):
                j, k = [n for n in range(3) if n != i]
                s[i] += math.copysign(bulge[i] * full[j] * full[k], s[i]) if abs(s[i]) > half[i] * .5 else 0
            known[key] = grid.verts.new(game(s[0], s[1] + half[1], s[2]))
        return known[key]
    for axis in range(3):
        a, b = [n for n in range(3) if n != axis]
        for side in (-1, 1):
            for i in range(len(lines[a]) - 1):
                for j in range(len(lines[b]) - 1):
                    ring = []
                    for u, v in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                        p = [0, 0, 0]
                        p[axis], p[a], p[b] = side * half[axis], lines[a][u], lines[b][v]
                        ring.append(dot(p))
                    ring = [q for n, q in enumerate(ring) if q not in ring[:n]]
                    if len(ring) > 2 and not grid.faces.get(ring):
                        grid.faces.new(ring)
    bmesh.ops.recalc_face_normals(grid, faces=grid.faces)
    mesh = bpy.data.meshes.new("swell")
    grid.to_mesh(mesh)
    grid.free()
    return kit._add("swell", mesh, finish, (x, y, z), turn)


def facing(outline, x, y, z, finish, sides=20, tip=0, crease=35):
    """A lathe on its side: its foot is on a wall and it points to +Z."""
    return lathe(outline, finish, at=(x, y, z), turn=(90 + tip, 0, 0), sides=sides, crease=crease)


def rod(a, b, radius, finish, sides=8):
    return tube([a, b], radius, finish, sides=sides)


def pull(x, y, z, w=.11, finish=CHROME, out=.028):
    """A bent bar to pull a door or drawer by."""
    return tube([(x - w / 2, y, z), (x - w / 2, y, z + out * .8), (x - w / 2 + .012, y, z + out), (x + w / 2 - .012, y, z + out), (x + w / 2, y, z + out * .8), (x + w / 2, y, z)], .005, finish, sides=6)


def screw(x, y, z, r=.0045, finish=STEEL):
    return facing([(r, 0), (r * .8, .0018), (0, .0022)], x, y, z, finish, 6)


def screws(spots, z, r=.0045):
    return [screw(x, y, z, r) for x, y in spots]


def label(x, y, z, w=.075, h=.032):
    """A card in a steel holder."""
    return [slab(w + .012, h + .012, .004, x, y - .006, z + .001, CHROME, .0015), plain(w, h, .001, x, y, z + .0035, PAPER)]


def door(w, h, x, y, z, finish=SAND, hinge=-1, knob="pull", d=.02):
    """A pressed steel door with a turned-in edge, two hinges and a pull near the top."""
    out = [slab(w, h, d, x, y, z + d / 2, finish, .005, 2)]
    for q in (.12, .88):
        out.append(lathe([(0, 0), (.0055, 0), (.0055, .05), (0, .05)], CHROME, at=(x + hinge * (w / 2 + .001), y + h * q - .025, z + d - .002), sides=6))
    if knob == "pull":
        out.append(pull(x - hinge * (w / 2 - .085) if w > .3 else x, y + h - .065, z + d))
    return out


def drawer(w, h, x, y, z, finish=SAND, card=False, d=.02):
    out = [slab(w, h, d, x, y, z + d / 2, finish, .005, 2)]
    if card:
        out += [*label(x, y + h * .58, z + d), pull(x, y + h * .3, z + d, .09)]
    else:
        out.append(pull(x, y + h * .5, z + d))
    return out


def casework(w, d, h, doors=3, drawers=False, top=LINO, body=IVORY, front=SAND, both=False, hole=None, over=.02, low=.09):
    """A steel laboratory bench: a toe space, a welded body, doors with gaps round them and a banded top.
    `hole` is (x, z, width, depth) of a basin let into it."""
    out = [slab(w - .05, low + .01, d - .13, 0, 0, -.02 if not both else 0, DARK, .003)]
    if hole:
        hx, hz, hw, hd = hole
        out += [slab(w - .012, h - low - .28, d - .012, 0, low, 0, body, .006)]
        for k in (-1, 1):
            out.append(slab(.02, h - low - .04, d, k * (w / 2 - .01), low, 0, body, .005))
            out.append(slab(w, .29, .02, 0, h - .33, k * (d / 2 - .01), body, .004))
    else:
        out += [slab(w, h - low - .035, d, 0, low, 0, body, .006)]
    for side in ((1, -1) if both else (1,)):
        made_ = []
        face = d / 2
        high = h - .05 - low
        each = (w - .03) / doors
        made_.append(plain(w - .024, high - .012, .004, 0, low + .012, face, SHADOW))
        for i in range(doors):
            x = -w / 2 + .015 + each * (i + .5)
            cut = .17 if drawers else 0
            if drawers:
                made_ += drawer(each - .009, cut - .012, x, h - .055 - cut + .004, face, front)
            made_ += door(each - .009, high - cut - .016, x, low + .012, face, front, -1 if i % 2 == 0 else 1)
        if side < 0:
            for one in made_:
                one.matrix_world = turned(0, 180, 0) @ one.matrix_world
        out += made_
    tw, td = w + over * 2, d + over * 2 + .012
    if hole:
        z0, z1 = -td / 2, td / 2
        out += [slab(hx - hw / 2 + tw / 2, .035, td, (hx - hw / 2 - tw / 2) / 2, h - .035, 0, top, .006, 2), slab(tw / 2 - hx - hw / 2, .035, td, (hx + hw / 2 + tw / 2) / 2, h - .035, 0, top, .006, 2)]
        out += [plain(hw + .002, .035, hz - hd / 2 - z0, hx, h - .035, (z0 + hz - hd / 2) / 2, top), plain(hw + .002, .035, z1 - hz - hd / 2, hx, h - .035, (z1 + hz + hd / 2) / 2, top)]
        out += basin(hx, h, hz, hw, hd)
    else:
        out += [slab(tw, .035, td, 0, h - .035, 0, top, .007, 2)]
    out.append(slab(tw + .003, .012, td + .003, 0, h - .034, 0, ALUMINUM, .003))
    return out


def basin(x, y, z, w, d, deep=.19, finish=STEEL):
    """A sink with round corners, a rolled rim and a drain, let into a top at height y."""
    rings = []
    for grow, down, r in ((.014, .001, .045), (.012, -.003, .044), (0, -.0005, .04), (-.004, .008, .038), (-.012, deep - .03, .04), (-.03, deep - .004, .04), (-.06, deep, .03)):
        rings.append([(x + a, y - down, z + b) for a, b in rounded(w + grow * 2, d + grow * 2, r, steps=3)])
    mesh = bpy.data.meshes.new("basin")
    dots = [tuple(game(*p)) for ring in rings for p in ring]
    n = len(rings[0])
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(rings) - 1) for i in range(n)]
    faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
    mesh.from_pydata(dots, [], [f[::-1] for f in faces])
    thing = kit._add("basin", mesh, finish)
    # The inside is what is seen: it must face up and inward.
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    grid.faces.ensure_lookup_table()
    if grid.faces[-1].normal.z < 0:
        bmesh.ops.reverse_faces(grid, faces=grid.faces)
    grid.to_mesh(thing.data)
    grid.free()
    sharpen(thing, 50)
    return [thing, lathe([(.028, 0), (.026, .003), (.012, .002), (0, .0015)], CHROME, at=(x, y - deep + .0005, z), sides=14)]


def castor(x, z, h=.07, turn=20):
    """A small wheel in a fork."""
    r = h * .36
    return [lathe([(0, -.009), (r * .8, -.009), (r, -.005), (r, .005), (r * .8, .009), (0, .009)], RUBBER, at=(x, r, z), turn=(0, turn, 90), sides=12),
            lathe([(0, 0), (.013, 0), (.013, .012), (.008, .014), (.008, h - r * 1.7)], CHROME, at=(x, r * 1.7, z), sides=8),
            *[slab(.003, r * 1.6, .016, x + k * .0115 * math.cos(math.radians(turn)), r * .8, z - k * .0115 * math.sin(math.radians(turn)), CHROME, .001, turn=(0, turn, 0)) for k in (-1, 1)]]


# --- Glassware

def bottle(x, y, z, fill, h=.15, r=.036, stopper="#dfe5e2 r0.2"):
    """A reagent bottle: a square shoulder, a lip, a ground stopper and a label."""
    neck = r * .42
    return [lathe([(0, .002), (r * .9, 0), (r, .004), (r, h * .6), (r * .86, h * .7), (neck, h * .78), (neck, h * .9), (neck * 1.35, h * .91), (neck * 1.35, h * .945), (neck * .8, h * .95)], fill, at=(x, y, z), sides=12),
            lathe([(neck * .8, h * .93), (neck * .85, h * .98), (r * .56, h * 1.02), (r * .6, h * 1.09), (r * .3, h * 1.13), (0, h * 1.135)], stopper, at=(x, y, z), sides=10),
            wrap(x, y + h * .14, z, r + .0007, h * .34, PAPER)]


def wrap(x, y, z, r, h, finish, part=.32, sides=6):
    """A label bent round something, toward +Z."""
    dots, faces = [], []
    for i in range(sides + 1):
        a = (i / sides - .5) * math.tau * part
        for q in (0, h):
            dots.append(tuple(game(x + math.sin(a) * r, y + q, z + math.cos(a) * r)))
    for i in range(sides):
        faces.append((i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1))
    mesh = bpy.data.meshes.new("wrap")
    mesh.from_pydata(dots, [], faces)
    return kit._add("wrap", mesh, finish)


def erlen(x, y, z, r, fill, level=.45):
    """A conical flask with something in it."""
    h = r * 2.35
    side = [(r, r * .1), (r * .3, h * .72)]
    at = lambda t: side[0][0] + (side[1][0] - side[0][0]) * t
    return [lathe([(0, .001), (r * .95, 0), (r, r * .1), (r * .3, h * .72), (r * .27, h * .95), (r * .36, h), (r * .33, h * 1.01)], GLASS, at=(x, y, z), sides=14),
            lathe([(0, .003), (r * .9, .003), (r * .95, r * .1), (at(level) * .95, r * .1 + (h * .72 - r * .1) * level), (0, r * .1 + (h * .72 - r * .1) * level + .0005)], fill, at=(x, y, z), sides=14)]


def globe(x, y, z, r, fill, neck=1.5):
    """A round flask on a ring of cork."""
    arc = [(r * math.sin(a), r - r * math.cos(a)) for a in [math.pi * i / 9 for i in range(1, 8)]]
    return [lathe([(r * .5, 0), (r * .8, 0), (r * .85, r * .15), (r * .7, r * .28), (r * .5, r * .12)], "#a9805a r0.95", at=(x, y, z), sides=14),
            lathe([(0, 0), *arc, (r * .3, r * 2), (r * .28, r * (2 + neck)), (r * .36, r * (2.05 + neck))], GLASS, at=(x, y + r * .06, z), sides=14),
            lathe([(0, .004), *[(a * .94, b * .96 + .003) for a, b in arc if b < r * 1.1], (0, r * .99)], fill, at=(x, y + r * .06, z), sides=14)]


def beaker(x, y, z, r, h, fill=None, level=.6):
    out = [lathe([(0, .001), (r * .92, 0), (r, .005), (r, h * .97), (r * 1.07, h)], GLASS, at=(x, y, z), sides=14)]
    if fill:
        out.append(lathe([(0, .003), (r * .95, .003), (r * .95, h * level), (0, h * level)], fill, at=(x, y, z), sides=14))
    return out


def measure(x, y, z, r, h, fill=None):
    """A graduated cylinder on its wide foot."""
    out = [lathe([(0, 0), (r * 2, 0), (r * 2, .006), (r, .012), (r, h), (r * 1.2, h * 1.01)], GLASS, at=(x, y, z), sides=12)]
    if fill:
        out.append(lathe([(0, .012), (r * .93, .013), (r * .93, h * .5), (0, h * .5)], fill, at=(x, y, z), sides=10))
    return out


def rubble(size, at, finish, seed=0, by=.16, cuts=2, turn=(0, 0, 0)):
    """A worn stone."""
    grid = bmesh.new()
    bmesh.ops.create_icosphere(grid, subdivisions=cuts, radius=.5)
    away = Vector((seed * 3.7, seed * 1.9, seed * 2.3))
    for dot in grid.verts:
        way = dot.co.normalized()
        dot.co *= 1 + by * (noise.noise(way * 1.1 + away) * 1.6 + .5 * noise.noise(way * 2.7 + away))
        dot.co = Vector((dot.co.x * size[0], dot.co.y * size[2], dot.co.z * size[1]))
    mesh = bpy.data.meshes.new("rubble")
    grid.to_mesh(mesh)
    grid.free()
    return kit._add("rubble", mesh, finish, at, turn)


def shift(things, x=0, y=0, z=0, yaw=0):
    """The same things somewhere else."""
    for one in things:
        one.matrix_world = Matrix.Translation(game(x, y, z)) @ turned(0, yaw, 0) @ one.matrix_world
    bpy.context.view_layer.update()
    return things


def finish(things, reach=.09, strength=.55, rays=20):
    """The last step of a model: shades what is shut in. Glass and what glows keep their own color."""
    bpy.context.view_layer.update()
    solid = [t for t in things if not t.data.materials[0].get("own") and t.data.materials[0].name != "glass"]
    shade(solid, reach, strength, rays)
    return things
