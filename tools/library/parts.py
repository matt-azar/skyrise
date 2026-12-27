"""Shapes that several of the library's and the cathedral's models use, on top of tools/blender/kit.py.

Places are the game's, in meters: +Y is up and +Z is the front.
"""
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from kit import *
import kit


def surface(rows, finish, closed=False, crease=60, caps=False):
    """A skin over rows of places. `closed` joins each row's last place to its first. Each row must have as many."""
    n = len(rows[0])
    dots = [tuple(game(*p)) for row in rows for p in row]
    faces = []
    for j in range(len(rows) - 1):
        for i in range(n if closed else n - 1):
            k = (i + 1) % n
            faces.append([j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i])
    if caps:
        faces += [list(range(n)), list(range((len(rows) - 1) * n, len(rows) * n))]
    mesh = bpy.data.meshes.new("surface")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("surface", mesh, finish)
    if closed and caps:
        tidy(thing)
    return sharpen(thing, crease)


def panel(places, finish):
    """One flat face with these corners."""
    mesh = bpy.data.meshes.new("panel")
    mesh.from_pydata([tuple(game(*p)) for p in places], [], [list(range(len(places)))])
    return kit._add("panel", mesh, finish, smooth=False)


def sweep(path, wide, thick, finish, side=(1, 0, 0), chamfer=.25, crease=35):
    """A squared bar with its corners taken off, along `path`. `wide` is its size along `side` and `thick` across it.
    Both can be lists, one value for each place."""
    path = [Vector(p) for p in path]
    many = len(path)
    wide = wide if isinstance(wide, (list, tuple)) else [wide] * many
    thick = thick if isinstance(thick, (list, tuple)) else [thick] * many
    rows = []
    for i, at in enumerate(path):
        ahead = (path[min(i + 1, many - 1)] - path[max(i - 1, 0)]).normalized()
        a = Vector(side)
        a = (a - ahead * a.dot(ahead)).normalized()
        c = ahead.cross(a)
        w, t = wide[i] / 2, thick[i] / 2
        k = min(w, t) * chamfer * 2
        ring = [(w, t - k), (w - k, t), (k - w, t), (-w, t - k), (-w, k - t), (k - w, -t), (w - k, -t), (w, k - t)]
        rows.append([at + a * x + c * y for x, y in ring])
    return surface(rows, finish, closed=True, crease=crease, caps=True)


def curve(points, steps=4):
    """More places between these, on a smooth line through them."""
    points = [Vector(p) for p in points]
    line = []
    for i in range(len(points) - 1):
        a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for step in range(steps):
            t = step / steps
            line.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return line + [points[-1]]


def leg(top, foot, finish, thick=.02, sides=10, turns=((0, .55), (.05, .7), (.3, 1.0), (.55, .75), (.62, 1.05), (.67, .7), (.8, .95), (1, .6))):
    """A turned leg from `foot` up to `top`, which may lean. `turns` are how far up and how thick, of `thick`."""
    top, foot = Vector(top), Vector(foot)
    ahead = (top - foot).normalized()
    a = ahead.cross(Vector((0, 0, 1)) if abs(ahead.z) < .9 else Vector((1, 0, 0))).normalized()
    c = ahead.cross(a)
    rows = [[foot + (top - foot) * t + (a * math.cos(math.tau * i / sides) + c * math.sin(math.tau * i / sides)) * thick * r for i in range(sides)] for t, r in turns]
    return surface(rows, finish, closed=True, crease=50, caps=True)


def nails(places, finish="#b8924a r0.35 m0.8", size=.006, sides=6):
    """Round brass heads. Each place is a point and the way out of the leather."""
    made = []
    for at, out in places:
        at, out = Vector(at), Vector(out).normalized()
        a = out.orthogonal().normalized()
        c = out.cross(a)
        ring = [at + (a * math.cos(math.tau * i / sides) + c * math.sin(math.tau * i / sides)) * size for i in range(sides)]
        dots = [tuple(game(*p)) for p in [*ring, at + out * size * .7]]
        mesh = bpy.data.meshes.new("nail")
        mesh.from_pydata(dots, [], [[i, (i + 1) % sides, sides] for i in range(sides)])
        made.append(kit._add("nail", mesh, finish))
    whole = join(made)
    return whole


def dip(x, y, tufts, wide=.03, deep=1.0):
    """How far buttons at `tufts` pull a stuffed surface in, from 0 to 1, with the pleats between them."""
    pull = 0.0
    for i, (a, b) in enumerate(tufts):
        pull = max(pull, math.exp(-((x - a) ** 2 + (y - b) ** 2) / wide ** 2))
    return pull * deep


def pleat(x, y, a, b, wide=.008):
    """How near a point is to the fold from a to b, from 0 to 1."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.exp(-((x - a[0] - dx * t) ** 2 + (y - a[1] - dy * t) ** 2) / wide ** 2)


def pillow(size, finish, edge, at=(0, 0, 0), yaw=0, parts=14, boxed=.4, tuft=None, seed=1, sag=0.0):
    """A square stuffed cushion lying down, with a cord sewn round its edge. `boxed` from 0 to 1 is how upright its sides are,
    and `tuft` is the color of a button in the middle."""
    wide, high, deep = size
    power = .5 - .3 * boxed
    lumps = random.Random(seed)
    away = lumps.uniform(0, 9)

    def shape(u, v, up):
        pinch = 1 - .045 * (1 - (abs(u) * abs(v)) ** .7) * max(abs(u), abs(v)) ** 4 # The corners stand out a little.
        x, z = u * wide / 2 * pinch, v * deep / 2 * pinch
        full = max(0, (1 - u ** 4) * (1 - v ** 4)) ** power
        near = max(abs(u), abs(v))
        along = v if abs(u) > abs(v) else u
        gather = .06 * math.sin(along * 21 + away + u * 3) * math.exp(-((near - .86) / .12) ** 2) + .035 * math.sin(along * 34 + away * 2) * math.exp(-((near - .93) / .06) ** 2)
        lump = .05 * noise.noise(Vector((u * 1.7 + away, v * 1.7, up)))
        full = full * (1 + gather + lump)
        if tuft and up > 0:
            r = math.hypot(u, v)
            ways = math.atan2(v, u)
            full *= 1 - .42 * math.exp(-(r / .13) ** 2) - .07 * math.exp(-(r / .4) ** 2) * (.5 + .5 * math.cos(ways * 7 + away))
        full -= sag * (1 - u * u) * (1 - v * v) if up > 0 else 0
        y = high * .46 + (high * .54 * full if up > 0 else -high * .46 * min(1, full * 1.15))
        return [x, max(0, y), z]

    # Closer rows at the edge, where it curves.
    steps = [math.sin((i / parts - .5) * math.pi * .94) / math.sin(.47 * math.pi) for i in range(parts + 1)]
    made = [surface([[shape(u, v, 1) for u in steps] for v in reversed(steps)], finish, crease=80),
            surface([[shape(u, v, -1) for u in steps] for v in steps], finish, crease=80)]
    ring = [shape(u, 1, 1) for u in steps] + [shape(1, v, 1) for v in reversed(steps)][1:] + [shape(u, -1, 1) for u in reversed(steps)][1:] + [shape(-1, v, 1) for v in steps][1:-1]
    cord = []
    for i, p in enumerate(ring):
        before, after = Vector(ring[i - 1]), Vector(ring[(i + 1) % len(ring)])
        out = (after - before).cross(Vector((0, 1, 0))).normalized()
        cord.append([Vector(p) + (out * math.cos(a) + Vector((0, 1, 0)) * math.sin(a)) * .0055 for a in (0, math.pi / 2, math.pi, math.pi * 1.5)])
    made.append(surface([*cord, cord[0]], edge, closed=True, crease=80))
    if tuft:
        top = shape(0, 0, 1)
        made.append(lathe([(0, 0), (.015, .001), (.016, .005), (.01, .009), (0, .01)], tuft, at=(0, top[1] - .003, 0), sides=10))
    return move(made, at, (0, yaw, 0))


def pad(radius, high, finish, edge, at=(0, 0, 0), sides=28, tufts=(), button=None, dish=0.0, seed=1):
    """A round stuffed seat with a cord round its middle."""
    away = seed * 2.7
    rings = [0, .18, .36, .54, .7, .82, .91, .97, 1.0]

    def shape(r, a, up):
        full = (1 - r ** 5) ** .5
        x, z = r * radius * math.cos(a), r * radius * math.sin(a)
        full *= 1 + .05 * math.sin(a * 17 + away) * math.exp(-((r - .88) / .09) ** 2) + .03 * noise.noise(Vector((x / .06 + away, z / .06, 0)))
        if up > 0:
            full -= .45 * dip(x, z, tufts, .022) + dish * (1 - r * r)
            return [x, high * .4 + high * .6 * full, z]
        return [x, high * .4 * (1 - min(1, full * 1.3)), z]

    turns = [math.tau * i / sides for i in range(sides)]
    made = [surface([[shape(r, a, 1) for a in turns] for r in reversed(rings)], finish, closed=True, crease=80),
            surface([[shape(r, a, -1) for a in turns] for r in rings], finish, closed=True, crease=80)]
    made.append(tube([[radius * math.cos(a), high * .4, radius * math.sin(a)] for a in [*turns, 0]], .0045, edge, sides=4, caps=False))
    if button:
        for x, z in tufts:
            r = math.hypot(x, z) / radius
            made.append(lathe([(0, 0), (.009, .001), (.0095, .004), (.005, .007), (0, .0075)], button, at=(x, shape(r, math.atan2(z, x), 1)[1] - .001, z), sides=8))
    return move(made, at)


def move(things, at=(0, 0, 0), turn=(0, 0, 0)):
    """Turns things around the floor's middle, then moves them."""
    where = Matrix.Translation(game(*at)) @ turned(*turn)
    things = things if isinstance(things, list) else [things]
    for thing in things:
        thing.matrix_world = where @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def book(wide, high, thick, cover, at=(0, 0, 0), yaw=0, hubs=0, gilt="#b08c46 r0.6", paper="#d9cda8 r0.95", tilt=0):
    """A closed book lying on its back cover. Its spine is at -X and `high` runs along Z."""
    t = thick
    made = [box((wide - .004, t * .1, high), (.002, 0, 0), cover, r=min(.0012, t * .05), steps=1), box((wide - .004, t * .1, high), (.002, t * .9, 0), cover, r=min(.0012, t * .05), steps=1)]
    fore = []
    for z in (-high / 2 + .003, high / 2 - .003): # The pages, hollow at the front edge
        fore.append([[-wide / 2 + .004, t * .09, z], *[[wide / 2 - .005 - .004 * math.sin(math.pi * k / 4), t * (.09 + .82 * k / 4), z] for k in range(5)], [-wide / 2 + .004, t * .91, z]])
    made.append(surface(fore, paper, closed=True, crease=30, caps=True))
    back = []
    spots = [-high / 2, high / 2] if not hubs else sorted([-high / 2, high / 2] + [(-.5 + (k + 1) / (hubs + 1)) * high + d for k in range(hubs) for d in (-.004, -.0015, .0015, .004)])
    for i, z in enumerate(spots): # The round spine, with raised bands
        out = 1.35 if hubs and i % 4 in (2, 3) and 0 < i < len(spots) - 1 else 1.0
        bow = min(.009, t * .3) * out
        back.append([[-wide / 2 + .004 - bow * math.sin(math.pi * k / 5) - (.0 if 0 < k < 5 else -.004), t * k / 5, z] for k in range(6)])
    made.append(surface(back, cover, crease=50, closed=True, caps=True))
    if gilt:
        for z in ((-.36, .36) if hubs else (-.38, -.35, .3, .38)):
            bow = min(.009, t * .3)
            made.append(surface([[[-wide / 2 + .0035 - bow * math.sin(math.pi * k / 5) - .0004, t * k / 5, z * high + d] for k in range(1, 5)] for d in (-.0012, .0012)], gilt))
    return move(made, at, (0, yaw, tilt))


def log(long, thick, at, turn=(0, 0, 0), seed=1, split=True, bark="#4a3a2c r0.95", wood="#a5845a r0.95"):
    """A piece of firewood along Z. A split one is a wedge with bark on its round side."""
    pick = random.Random(seed)
    away = pick.uniform(0, 50)
    ring = [(math.cos(a), math.sin(a), True) for a in [math.pi * (.12 + .76 * k / 6) for k in range(7)]] if split else [(math.cos(math.tau * k / 9), math.sin(math.tau * k / 9), True) for k in range(9)]
    if split:
        ring = [(x, y - .35, b) for x, y, b in ring] + [(-.12, -.62, False), (.1, -.66, False)]
    rows = []
    for j in range(5):
        z = (j / 4 - .5) * long
        rows.append([[thick / 2 * x * (1 + .16 * noise.noise(Vector((x * 2 + away, y * 2, z / .09)))), thick / 2 * y * (1 + .16 * noise.noise(Vector((x * 2, y * 2 + away, z / .09)))), z + (.006 * noise.noise(Vector((x * 3, y * 3, away))) if j in (0, 4) else 0)] for x, y, _ in ring])
    thing = surface(rows, bark, closed=True, crease=35, caps=True)
    pale = Vector(kit._linear(wood))
    for face in thing.data.polygons: # What the axe opened is pale.
        n = face.normal
        ends = abs(n.y) > .8
        opened = split and sum(thing.data.vertices[v].co.z for v in face.vertices) / len(face.vertices) < -.05 * thick
        if ends or opened:
            for i in face.loop_indices:
                p = thing.data.vertices[thing.data.loops[i].vertex_index].co
                k = 1 - .25 * abs(noise.noise(Vector((p.x / .004, p.z / .02 + away, p.y / .1))))
                thing.data.color_attributes["Color"].data[i].color = (*(pale * k), 1)
    return move([thing], at, turn)


def rag(wide, high, finish, at=(0, 0, 0), seed=1, rim=None, parts=(12, 26), tilt=0):
    """A crumpled cloth lying in a heap `wide` across. `rim` is (radius, height): what sticks out past it hangs down outside."""
    away = Vector((seed * 5.1, seed * 2.3, seed * 7.7))
    rows = []
    for j in range(parts[0], -1, -1):
        r = max(.001, j / parts[0])
        row = []
        for i in range(parts[1]):
            a = math.tau * i / parts[1]
            reach = wide / 2 * (1 + .28 * math.cos(4 * a + seed) * .5 + .3 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, seed))))
            x, z = r * reach * math.cos(a), r * reach * math.sin(a)
            p = Vector((x, 0, z))
            fold = abs(noise.noise(p / (wide * .2) + away)) * 1.5 + .5 * abs(noise.noise(p / (wide * .09) + away * 2))
            y = high * ((1 - r ** 3) * .75 + (fold - .35) * (1 - .5 * r ** 4))
            p = Vector((x * (1 + .1 * fold), y + tilt * x, z * (1 + .1 * fold))) + Vector(at)
            if rim:
                far = math.hypot(p.x, p.z)
                if far > rim[0]:
                    over = far - rim[0]
                    k = (rim[0] + .008 + .008 * fold) / far
                    p = Vector((p.x * k, rim[1] - over * 1.1 + .01 * fold, p.z * k))
                else:
                    p.y = max(p.y, rim[1] + .004 - (rim[0] - far) * .9) if far > rim[0] * .8 and r > .5 else p.y
            row.append(p)
        rows.append(row)
    thing = surface(rows, finish, closed=True, crease=80)
    modify(thing, "SOLIDIFY", thickness=.003, offset=0)
    paint(thing, finish)
    return sharpen(thing, 80)


def outward(things):
    """Turns over each skin that shows its back to the outside, which the game would not draw."""
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    dots, faces = [], []
    for thing in things:
        first = len(dots)
        dots += [thing.matrix_world @ v.co for v in thing.data.vertices]
        faces += [[first + i for i in f.vertices] for f in thing.data.polygons]
    whole = BVHTree.FromPolygons(dots, faces)
    ways = []
    for i in range(20):
        z = 1 - 2 * (i + .5) / 20
        ways.append(Vector((math.cos(i * 2.4) * math.sqrt(1 - z * z), math.sin(i * 2.4) * math.sqrt(1 - z * z), z)))
    for thing in things:
        spin = thing.matrix_world.to_3x3()
        front = back = 0.0
        for f in list(thing.data.polygons)[::max(1, len(thing.data.polygons) // 60)]:
            n, at = (spin @ f.normal).normalized(), thing.matrix_world @ f.center
            for way in ways:
                k = way.dot(n)
                if abs(k) > .2 and whole.ray_cast(at + n * math.copysign(1e-4, k), way)[0] is None:
                    if k > 0: front += f.area
                    else: back += f.area
        if back > front * 1.5:
            thing.data.flip_normals()
    return things


def cloudy(things, by=.12, size=.05, seed=0):
    """Fades and darkens a color here and there, as use does."""
    away = Vector((seed * 3.1, seed * 5.3, seed * 1.7))
    for thing in things:
        tint(thing, lambda at, c: c * (1 + by * noise.noise(at / size + away)))
    return things
