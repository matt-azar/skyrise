"""Shapes that the thirteenth floor's models share, on top of tools/blender/kit.py."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import *

LYING = (-90, 0, 0) # Turns a thing made facing the front so that it faces up. Its top is then at the back.


def mesh_of(dots, faces, finish, at=(0, 0, 0), turn=(0, 0, 0), crease=35):
    mesh = bpy.data.meshes.new("made")
    mesh.from_pydata([game(*d) for d in dots], [], faces)
    thing = kit_add(mesh, finish, at, turn)
    tidy(thing)
    return sharpen(thing, crease)


def kit_add(mesh, finish, at, turn):
    import kit
    return kit._add("made", mesh, finish, at, turn)


def pressed(size, profile, finish, at=(0, 0, 0), turn=(0, 0, 0), r=.01, steps=3, crease=35, open_back=False):
    """A plate with round corners facing the front, from rings of (inset, height). For covers, keys, cases and dials."""
    if min(size) > .04: # So that the shade at the edge of its face stays there.
        profile = [*profile, (profile[-1][0] + min(size) * .08, profile[-1][1])]
    dots, faces, rings = [], [], []
    for inset, high in profile:
        w, h = size[0] - 2 * inset, size[1] - 2 * inset
        ring = rounded(w, h, min(max(r - inset, .0004), w / 2 - 1e-5, h / 2 - 1e-5), steps=steps)
        rings.append(range(len(dots), len(dots) + len(ring)))
        dots += [(x, y, high) for x, y in ring]
    n = len(rings[0])
    for low, high in zip(rings, rings[1:]):
        faces += [(low[i], low[(i + 1) % n], high[(i + 1) % n], high[i]) for i in range(n)]
    faces.append(tuple(rings[-1]))
    if not open_back:
        faces.append(tuple(reversed(rings[0])))
    return mesh_of(dots, faces, finish, at, turn, crease)


def pan(size, how, finish, thick, at=(0, 0, 0), turn=(0, 0, 0), r=.03, parts=(12, 8)):
    """Bent sheet metal or board with round corners, facing the front. `how(x, y, edge)` gives its height, with the way to the nearest edge."""
    w, h = size
    dots, faces = [], []
    for j in range(parts[1] + 1):
        for i in range(parts[0] + 1):
            x, y = (i / parts[0] - .5) * w, (j / parts[1] - .5) * h
            dx, dy = abs(x) - (w / 2 - r), abs(y) - (h / 2 - r)
            if dx > 0 and dy > 0:
                pull = max(dx, dy) / math.hypot(dx, dy)
                x = math.copysign(w / 2 - r + dx * pull, x)
                y = math.copysign(h / 2 - r + dy * pull, y)
                edge = r - max(dx, dy)
            else:
                edge = min(w / 2 - abs(x), h / 2 - abs(y))
            dots.append((x, y, how(x, y, edge)))
    wide = parts[0] + 1
    faces = [(j * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i) for j in range(parts[1]) for i in range(parts[0])]
    mesh = bpy.data.meshes.new("pan")
    mesh.from_pydata([game(*d) for d in dots], [], faces)
    thing = kit_add(mesh, finish, at, turn)
    modify(thing, "SOLIDIFY", thickness=thick, offset=-1)
    return sharpen(thing, 50)


def cushion(size, finish, at=(0, 0, 0), turn=(0, 0, 0), r=.05, puff=.02, parts=8, sag=None):
    """A stuffed block. Its faces swell by `puff`, and `at` is the middle of its underside."""
    grid = bmesh.new()
    bmesh.ops.create_cube(grid, size=2)
    bmesh.ops.subdivide_edges(grid, edges=grid.edges, cuts=parts - 1, use_grid_fill=True)
    half = Vector((size[0] / 2, size[2] / 2, size[1] / 2))
    for dot in grid.verts:
        u = dot.co.copy()
        place = Vector([u[i] * half[i] for i in range(3)])
        inner = Vector([max(-half[i] + r, min(half[i] - r, place[i])) for i in range(3)])
        out = place - inner
        if out.length > 1e-6:
            place = inner + out.normalized() * min(r, max(abs(c) for c in out))
        swell = Vector((0, 0, 0))
        for i in range(3):
            if abs(u[i]) > .999:
                j, k = [n for n in range(3) if n != i]
                swell[i] += math.copysign(puff * max(0, (1 - u[j] ** 2) * (1 - u[k] ** 2)) ** .5, u[i])
        dot.co = place + swell + Vector((0, 0, half.z))
    mesh = bpy.data.meshes.new("cushion")
    grid.to_mesh(mesh)
    grid.free()
    thing = kit_add(mesh, finish, at, turn)
    return sharpen(thing, 80)


def casing(width, height, profile, finish, at=(0, 0, 0), turn=(0, 0, 0), closed=False, crease=25):
    """A moulding round an opening, mitred at the corners. The profile is a loop of (out, front).
    Open ones stand on the ground, as round a door. Closed ones go all the way round 0, 0, as on a picture."""
    n = len(profile)
    if closed:
        ways = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        dots = [(sx * (width / 2 + o), sy * (height / 2 + o), z) for sx, sy in ways for o, z in profile]
    else:
        dots = [(sx * (width / 2 + o), (height + o) if top else 0, z) for sx, top in ((-1, 0), (-1, 1), (1, 1), (1, 0)) for o, z in profile]
    faces = []
    for k in range(4 if closed else 3):
        a, b = k * n, ((k + 1) % 4) * n
        faces += [(a + i, a + (i + 1) % n, b + (i + 1) % n, b + i) for i in range(n)]
    if not closed:
        faces += [tuple(range(n)), tuple(range(3 * n, 4 * n))]
    return mesh_of(dots, faces, finish, at, turn, crease)


def screw(at, finish="#8d8a7c r0.4 m0.2", size=.0032, slot=0, turn=(0, 0, 0)):
    """A slotted screw head facing the front."""
    head = lathe([(0, .0012), (size * .7, .0011), (size, .0004), (size, 0)], finish, at, (90 + turn[0], turn[1], turn[2]), sides=10)
    line = box((size * 1.7, size * .28, .0003), (at[0], at[1], at[2] + .00105), "#1d1a14 " + finish.split(" ", 1)[1], turn=(0, 0, slot))
    return [head, line]


def facing(outline, finish, at=(0, 0, 0), sides=32, crease=35):
    """An outline of (radius, front) spun around the axis that points to the front."""
    return lathe(outline, finish, at, (90, 0, 0), sides=sides, crease=crease)


def speckle(things, by=.03, size=.05):
    """Color that is not quite even, as on anything old."""
    for thing in things:
        tint(thing, lambda at, c: c * (1 + by * noise.noise(Vector((at.x, at.y, at.z)) / size)))
    return things
