#!/usr/bin/env python3
"""Makes the washing of the rest stop into art/models/reststop_laundry/clothes.glb and hung_shirt.glb.

  ~/.cache/skyrise-tools/blender/bin/python tools/reststop/models/clothes.py [folded piles hung] [--look=FOLDER]

Everything is of the material reststop_laundry_cloth, with its color in the points of the mesh, so a
prop can give a piece another color with a copy of the material. Things stand on y = 0.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
import kit
from kit import *

OUT = "art/models/reststop_laundry/"
LOOK = next((a[7:] for a in sys.argv if a.startswith("--look=")), "")
CLOTH = "reststop_laundry_cloth"
WHITE, TEAL, ORANGE, CREAM, DARK = "#dfe6e4", "#1c8a88", "#d8602c", "#e8e0cc", "#20383c"

SHIRT = [(-.2, 0), (-.07, .015), (-.04, -.02), (.04, -.02), (.07, .015), (.2, 0), (.39, -.19), (.30, -.28), (.19, -.18), (.185, -.62), (-.185, -.62), (-.19, -.18), (-.30, -.28), (-.39, -.19)]
TROUSERS = [(-.2, .3), (.2, .3), (.23, -.4), (.07, -.4), (0, .08), (-.07, -.4), (-.23, -.4)]
TOWEL = [(-.24, -.36), (.24, -.36), (.24, .36), (-.24, .36)]


def color(thing, hexed):
    paint(thing, CLOTH)
    return tint(thing, lambda at, old: material(hexed + " r1")[1])


def fix_uv(thing, scale=.22):
    """Lays the weave on a flat piece before it is folded, so that it follows the cloth."""
    return lay(thing, scale)


# --- Folded things

def ribbon(wide, deep, layers, thick, seed, open_side=0.0):
    """A piece folded over and over: a strip that runs back and forth, `layers` high, as wide as `wide`."""
    gap = thick * .12
    line = [] # The middle of the cloth, as (z, y).
    for i in range(layers):
        y = thick / 2 + i * (thick + gap)
        inset = open_side * (i % 2)
        a, b = -deep / 2 + thick, deep / 2 - thick
        row = [(a + (b - a) * k / 9, y) for k in range(10)]
        row = row if i % 2 == 0 else row[::-1]
        if i == layers - 1:
            row = row[:-1] + [(row[-1][0] * .97 + inset, y)]
        line += row
        if i < layers - 1: # Round the fold.
            z = row[-1][0]
            out = 1 if i % 2 == 0 else -1
            for k in (1, 2, 3):
                t = math.pi * k / 4
                line.append((z + out * math.sin(t) * (thick + gap) * .62, y + (1 - math.cos(t)) / 2 * (thick + gap)))
    left, right = [], []
    for k, (z, y) in enumerate(line):
        a, b = line[max(0, k - 1)], line[min(len(line) - 1, k + 1)]
        dz, dy = b[0] - a[0], b[1] - a[1]
        long = math.hypot(dz, dy) or 1
        half = thick / 2 * (.55 if k in (0, len(line) - 1) else 1)
        left.append((z - dy / long * half, y + dz / long * half))
        right.append((z + dy / long * half, y - dz / long * half))
    outline = left + right[::-1]
    across = 9
    rows = [(-wide / 2 + wide * i / across, 1) for i in range(across + 1)]
    grid = bmesh.new()
    rings = [[grid.verts.new(game(x, y, z)) for z, y in outline] for x, _ in rows]
    n = len(outline)
    for low, high in zip(rings, rings[1:]):
        for i in range(n):
            grid.faces.new([low[i], low[(i + 1) % n], high[(i + 1) % n], high[i]])
    # The ends show the layers.
    half = len(line)
    for ring in (rings[0], rings[-1]):
        for i in range(half - 1):
            grid.faces.new([ring[i], ring[i + 1], ring[n - 2 - i], ring[n - 1 - i]])
    bmesh.ops.recalc_face_normals(grid, faces=grid.faces)
    mesh = bpy.data.meshes.new("fold")
    grid.to_mesh(mesh)
    grid.free()
    thing = kit._add("fold", mesh, CLOTH)
    sharpen(thing, 65)
    return soften(thing, wide, deep, layers * (thick + gap), seed)


def soften(thing, wide, deep, high, seed):
    """Slumps the edges a little and gives the cloth soft waves, all layers together."""
    away = Vector((seed * 3.7, seed * 1.9, 0))
    for dot in thing.data.vertices:
        x, y, z = dot.co.x, dot.co.z, -dot.co.y
        up = y / high
        edge = max(abs(x) / (wide / 2), abs(z) / (deep / 2)) ** 5
        wave = noise.noise(Vector((x / .07, z / .09, 0)) + away)
        side = noise.noise(Vector((z / .05, y / .012, seed)) )
        dot.co.x += side * .0035 * (abs(x) / (wide / 2)) ** 3 + .004 * noise.noise(Vector((z / .1, seed, 0)))
        dot.co.y += .003 * noise.noise(Vector((x / .06, y / .01, seed + 9)))
        dot.co.z = max(0, y + up * (wave * .0022 - edge * .0035))
    return thing


def bump(x, y, z, r, finish):
    return lathe([(r, 0), (r * .92, r * .35), (r * .6, r * .3), (0, r * .22)], finish, (x, y, z), sides=10)


def folded_shirt(hexed, seed, buttons):
    """A shirt folded for a shelf, with its collar at the back."""
    base = color(ribbon(.255, .2, 4, .0062, seed), hexed)
    things = [base]
    top = .0255
    if buttons:
        # The front edge with its buttons, and a collar that stands and falls.
        band = sheet((.026, .145), CLOTH, (0, top + .0012, .011), parts=(3, 12))
        modify(band, "SOLIDIFY", thickness=.0022, offset=1)
        things.append(color(band, hexed))
        dots = [bump(0, top + .0032, z, .0045, "#f4f4ee r0.35") for z in (-.02, .03, .08)]
        for q in (-1, 1):
            # Each half of the collar: a leaf that rises at the neck and lies down to its point.
            leaf = sheet((1, 1), CLOTH, parts=(8, 5))
            def shape(p, q=q):
                u, v = p.x + .5, p.z + .5 # Along the neck, and from the fold to the edge.
                neck = Vector((q * (.006 + .046 * math.sin(u * 1.75)), 0, -.036 - .046 * u))
                neck = Vector((q * .052 * math.sin(math.pi / 2 * min(1, u * 1.25)), 0, -.028 - .05 * u))
                tip = Vector((q * (.034 + .034 * math.sin(math.pi / 2 * u)), 0, .012 - .082 * u ** .8))
                at = neck.lerp(tip, v)
                at.y = top + .0125 * (1 - v) ** 1.6 * (.6 + .4 * u) + .0028
                return at
            bend(leaf, shape)
            modify(leaf, "SOLIDIFY", thickness=.0022, offset=0)
            things.append(color(leaf, hexed))
        stand = lathe([(.05, 0), (.052, .0125), (.047, .0135), (.0455, 0)], CLOTH, (0, top - .001, -.05), sides=20)
        bend(stand, lambda p: Vector((p.x, p.y, p.z * .62)))
        things.append(color(stand, hexed))
        return things + dots
    # A knitted neck band.
    neck = tube([(.055 * math.sin(a), top + .0005 - .0014 * math.cos(a), -.062 + .034 * math.cos(a)) for a in (math.radians(-100 + 20 * i) for i in range(11))], .0042, CLOTH, sides=6)
    return [base, color(neck, hexed)]


def folded_towel(hexed, seed):
    base = color(ribbon(.25, .19, 3, .0085, seed), hexed)
    # A woven band across, near the hem.
    deeper = material(hexed + " r1")[1]
    tint(base, lambda at, old: Vector(old) * (.72 if .055 < at.x < .085 else 1))
    del deeper
    return [base]


def folded_trousers(hexed, seed):
    base = color(ribbon(.265, .185, 3, .0085, seed), hexed)
    seam = tube([(-.125, .0268, .062), (0, .0276, .061), (.125, .0268, .062)], .0011, CLOTH, sides=5)
    band = sheet((.03, .15), CLOTH, (-.112, .0268, 0), parts=(2, 8))
    modify(band, "SOLIDIFY", thickness=.003, offset=1)
    return [base, color(seam, hexed), color(band, hexed)]


# --- Cloth that falls

def garment(outline, hexed, grid_=(26, 26)):
    """A flat piece of cloth of the shape of a garment, lying down."""
    xs, ys = [p[0] for p in outline], [p[1] for p in outline]
    size = (max(xs) - min(xs), max(ys) - min(ys))
    middle = ((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2)
    thing = sheet(size, CLOTH, parts=grid_)
    def inside(x, y):
        hit = False
        for (ax, ay), (bx, by) in zip(outline, outline[1:] + outline[:1]):
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                hit = not hit
        return hit
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    gone = [f for f in grid.faces if not inside(f.calc_center_median().x + middle[0], f.calc_center_median().y + middle[1])]
    bmesh.ops.delete(grid, geom=gone, context="FACES")
    # Pull the steps of the edge onto the outline.
    for dot in grid.verts:
        if dot.is_boundary:
            at = Vector((dot.co.x + middle[0], dot.co.y + middle[1]))
            best = min((_near(at, Vector(a), Vector(b)) for a, b in zip(outline, outline[1:] + outline[:1])), key=lambda p: (p - at).length)
            if (best - at).length < .03:
                dot.co.x, dot.co.y = best.x - middle[0], best.y - middle[1]
    grid.to_mesh(thing.data)
    grid.free()
    lay(thing, .22)
    return color(thing, hexed)


def _near(p, a, b):
    t = max(0, min(1, (p - a).dot(b - a) / (b - a).length_squared))
    return a + (b - a) * t


def scooped(outline, hexed, r, seed, grid_=(30, 30)):
    """A piece pushed together from all sides into loose folds, about `r` around its middle."""
    piece = garment(outline, hexed, grid_)
    away = Vector((seed * 4.1, seed * 2.3, seed))
    turn = seed * 1.3
    for dot in piece.data.vertices:
        x, y = dot.co.x, dot.co.y
        lift = noise.noise(Vector((x / .16, y / .16, 0)) + away) + .3 * noise.noise(Vector((x / .07, y / .07, 3)) + away)
        dot.co = (x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn), .035 + .03 * lift)
    wide = max(math.hypot(d.co.x, d.co.y) for d in piece.data.vertices) + .02
    # A ring that closes in on it, and lets go again.
    ring = turn_in(lathe([(1, 0), (1, .5)], "#888888", sides=40))
    for frame, size_ in ((1, wide), (46, r), (52, r * 1.12)):
        ring.scale = (size_, size_, 1)
        ring.keyframe_insert("scale", frame=frame)
    floor = box((3, .1, 3), (0, -.1, 0), "#888888")
    drape([piece], [ring, floor], 3.0, stiff=2.5, thick=.004)
    bpy.data.objects.remove(ring)
    bpy.data.objects.remove(floor)
    modify(piece, "SMOOTH", factor=.5, iterations=7)
    return piece


def turn_in(dish):
    grid = bmesh.new()
    grid.from_mesh(dish.data)
    grid.faces.ensure_lookup_table()
    if grid.faces[0].normal.dot(grid.faces[0].calc_center_median() * Vector((1, 1, 0))) > 0:
        bmesh.ops.reverse_faces(grid, faces=grid.faces)
    grid.to_mesh(dish.data)
    grid.free()
    return dish


def heap(pieces, r, spread=.03, flat=.7):
    """Scoops pieces up and lays each on the ones before, bent over them. The first one is lowest."""
    done = []
    for i, (outline, hexed, seed) in enumerate(pieces):
        piece = scooped(outline, hexed, r * (1 - .06 * i), seed)
        dx, dy = spread * math.sin(i * 2.4 + 1), spread * math.cos(i * 2.4 + 1)
        for dot in piece.data.vertices:
            dot.co.x += dx
            dot.co.y += dy
        if done:
            trees = [BVHTree.FromPolygons([v.co for v in t.data.vertices], [p.vertices for p in t.data.polygons]) for t in done]
            def under(x, y):
                return max([0] + [hit[0].z for tree in trees if (hit := tree.ray_cast(Vector((x, y, 2)), Vector((0, 0, -1))))[0] is not None])
            step, n = .02, 36
            field = [[under((a - n / 2) * step, (b - n / 2) * step) for b in range(n + 1)] for a in range(n + 1)]
            # The highest point nearby, softened: nothing below can show through.
            ends = lambda k: range(max(0, k - 2), min(n, k + 2) + 1)
            field = [[max(field[c][d] for c in ends(a) for d in ends(b) if (c - a) ** 2 + (d - b) ** 2 < 6) for b in range(n + 1)] for a in range(n + 1)]
            for _ in range(2):
                field = [[(field[a][b] * 2 + field[max(0, a - 1)][b] + field[min(n, a + 1)][b] + field[a][max(0, b - 1)] + field[a][min(n, b + 1)]) / 6 for b in range(n + 1)] for a in range(n + 1)]
            for dot in piece.data.vertices:
                u, v = min(n - .01, max(0, dot.co.x / step + n / 2)), min(n - .01, max(0, dot.co.y / step + n / 2))
                a, b = int(u), int(v)
                s, t = u - a, v - b
                at = (field[a][b] * (1 - s) + field[a + 1][b] * s) * (1 - t) + (field[a][b + 1] * (1 - s) + field[a + 1][b + 1] * s) * t
                dot.co.z = dot.co.z * flat + at + .002
        piece.data.update()
        done.append(piece)
        size([piece])
    return done


def lighten(things, count):
    """Fewer triangles, with the folds kept."""
    for thing in things:
        now = triangles([thing])
        if now > count:
            modify(thing, "DECIMATE", ratio=count / now)
        thing.data.shade_smooth()
    return things


def settle(things):
    low = min((t.matrix_world @ v.co).z for t in things for v in t.data.vertices)
    for t in things:
        t.matrix_world = Matrix.Translation((0, 0, -low)) @ t.matrix_world
    return things


def middle(things):
    """Moves things so that their middle is at the origin."""
    dots = [t.matrix_world @ v.co for t in things for v in t.data.vertices]
    at = Vector([(min(d[i] for d in dots) + max(d[i] for d in dots)) / 2 for i in range(3)])
    print("size", [round(max(d[i] for d in dots) - min(d[i] for d in dots), 3) for i in (0, 2, 1)])
    for t in things:
        t.matrix_world = Matrix.Translation(-at) @ t.matrix_world
    bpy.context.view_layer.update()
    return things


def piles():
    """What tumbles in a drum, the load in two arms, and the heap on the table."""
    nodes = {}
    # Five for the table. The one folded first lies on top.
    names = [(TROUSERS, DARK, 0), (SHIRT, CREAM, 3), (SHIRT, ORANGE, 5), (TOWEL, TEAL, 2), (SHIRT, WHITE, 8)]
    done = settle(heap(names, .20))
    size(done)
    for i, thing in enumerate(done):
        nodes[f"heap_{4 - i}"] = [thing]
    load = settle(heap([(TOWEL, CREAM, 1), (SHIRT, ORANGE, 4), (TOWEL, TEAL, 6), (SHIRT, WHITE, 2)], .165))
    size(load)
    nodes["load"] = load
    for name, pieces in dict(tumble_a=[(SHIRT, WHITE, 3)], tumble_b=[(TOWEL, TEAL, 7), (SHIRT, CREAM, 1)], tumble_c=[(SHIRT, ORANGE, 2), (TROUSERS, DARK, 9)]).items():
        nodes[name] = middle(heap(pieces, .1, .015))
    for name, things in nodes.items():
        lighten(things, 1300 if name.startswith("tumble") else 1100)
    # What lies on a piece shades it too.
    shade([t for name in nodes if name.startswith("heap") for t in nodes[name]], .05, .5)
    for name, things in nodes.items():
        if not name.startswith("heap"):
            shade(things, .05, .55)
    return nodes


def size(things):
    dots = [t.matrix_world @ v.co for t in things for v in t.data.vertices]
    print("size", [(round(min(d[i] for d in dots), 3), round(max(d[i] for d in dots), 3)) for i in (0, 2, 1)])


def folded():
    nodes = {
        "folded_0": folded_shirt(WHITE, 1, True), "folded_1": folded_towel(TEAL, 2), "folded_2": folded_shirt(ORANGE, 3, False),
        "folded_3": folded_shirt(CREAM, 4, True), "folded_4": folded_trousers(DARK, 5),
    }
    for things in nodes.values():
        shade(things, .02, .45)
    return nodes


def hung():
    """A shirt hanging from two pegs at x = -0.15 and 0.15, its shoulders at y = 0. It has a front and a back."""
    front = garment(SHIRT, WHITE, (40, 32))
    grid = bmesh.new()
    grid.from_mesh(front.data)
    # The middle of the outline is the sheet's middle: stand it up with the shoulders at 0.
    ys = [p[1] for p in SHIRT]
    for dot in grid.verts:
        dot.co = Vector((dot.co.x, 0, dot.co.y + (max(ys) + min(ys)) / 2))
    twin = bmesh.ops.duplicate(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:])
    pairs = twin["vert_map"]
    edge, seen = [], set()
    for a in [v for v in list(pairs.keys())]:
        b = pairs[a]
        if a in seen or b in seen:
            continue
        seen |= {a, b}
        x, z = a.co.x, a.co.z
        # Open at the hem, the neck and the cuffs.
        loose = z < -.60 or (abs(x) < .066 and z > -.04) or (abs(x) > .295 and z < -.18 and abs(x) - z > .565)
        if a.is_boundary and not loose:
            edge.append((a, b))
        else:
            a.co.y, b.co.y = -.006, .006
    grid.faces.ensure_lookup_table()
    for a, b in edge:
        b.co = a.co
    bmesh.ops.remove_doubles(grid, verts=[v for pair in edge for v in pair], dist=1e-5)
    bmesh.ops.recalc_face_normals(grid, faces=grid.faces)
    grid.to_mesh(front.data)
    grid.free()
    # A little noise lets it fall in folds.
    for dot in front.data.vertices:
        dot.co.y += .006 * noise.noise(dot.co / .06) + (.02 * math.sin(dot.co.x * 30) * max(0, -dot.co.z - .1))
        if dot.co.z > -.03 and abs(dot.co.x) > .02:
            dot.co.x *= .975
    drape([front], [], 2.5, stiff=5, pinned=lambda p: abs(abs(p.x) - .15) < .022 and p.y > -.03, itself=False)
    modify(front, "SMOOTH", factor=.5, iterations=3)
    size([front])
    things = [front]
    lighten([front], 1500)
    # Buttons on the front, found by looking for the cloth.
    tree = BVHTree.FromPolygons([front.matrix_world @ v.co for v in front.data.vertices], [p.vertices for p in front.data.polygons])
    for k in range(5):
        found = tree.ray_cast(Vector((.0, -1, -.1 - .105 * k)), Vector((0, 1, 0)))
        if found[0] is not None:
            at = found[0]
            things.append(lathe([(.0055, 0), (.005, .0018), (0, .0014)], "#e9e8e0 r0.35", (at.x, at.z, -at.y), (90, 0, 0), 8))
    shade(things, .05, .4)
    return {"hung_shirt": things}


def pictures(nodes):
    if "folded_0" in nodes:
        for i, things in enumerate(nodes.values()):
            for t in things:
                t.matrix_world = Matrix.Translation(game(-.3 + .3 * (i % 3), 0, .3 * (i // 3))) @ t.matrix_world
        look(f"{LOOK}/folded.png", (.1, .5, .85), (0, 0, .12), zoom=45)
        look(f"{LOOK}/folded_near.png", (-.25, .16, .35), (-.3, .01, 0), zoom=45)
        for i, things in enumerate(nodes.values()):
            for t in things:
                t.matrix_world = Matrix.Translation(game(.3 - .3 * (i % 3), .029 * i, -.3 * (i // 3))) @ t.matrix_world
        look(f"{LOOK}/folded_stack.png", (.25, .3, .5), (0, .06, 0), zoom=45)
    elif "load" in nodes:
        for name, eye, to in (("heap", (.3, .5, .7), (0, .06, 0)), ("load", (.3, .4, .5), (0, .06, 0)), ("tumble", (.0, .2, .7), (0, 0, 0))):
            for key, things in nodes.items():
                for t in things:
                    t.hide_render = not key.startswith(name)
                    if key.startswith("tumble") and name == "tumble":
                        t.matrix_world = Matrix.Translation(game({"a": -.22, "b": 0, "c": .22}[key[-1]], 0, 0)) @ t.matrix_world
            look(f"{LOOK}/{name}.png", eye, to)
    else:
        look(f"{LOOK}/hung.png", (.5, 0, 1.3), (0, -.3, 0))


def show_points():
    """Lets look() show the colors of the cloth."""
    made = bpy.data.materials[CLOTH]
    made.use_nodes = True
    dot = made.node_tree.nodes.new("ShaderNodeVertexColor")
    dot.layer_name = "Color"
    shader = made.node_tree.nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = .95
    made.node_tree.links.new(dot.outputs[0], shader.inputs["Base Color"])


if __name__ == "__main__":
    chosen = [a for a in sys.argv[1:] if not a.startswith("--")] or ["folded", "piles", "hung"]
    for what in chosen:
        start()
        nodes = dict(folded=folded, piles=piles, hung=hung)[what]()
        print(what, {k: triangles(v) for k, v in nodes.items()})
        if LOOK:
            show_points()
            pictures(nodes)
        else:
            export(OUT + dict(folded="folded", piles="clothes", hung="hung_shirt")[what] + ".glb", nodes)
