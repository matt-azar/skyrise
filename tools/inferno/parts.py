"""What the model scripts of B13 and B15 share, on top of tools/blender/kit.py. Places are the game's: +y is up."""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/blender")]
import kit
import bpy
import bmesh
from mathutils import Matrix, Vector


def mesh(dots, faces, finish, uvs=None, colors=None, smooth=False):
    """A thing from places in the game's axes and faces that go around anticlockwise seen from outside."""
    made = bpy.data.meshes.new("mesh")
    made.from_pydata([(x, -z, y) for x, y, z in dots], [], faces)
    thing = kit._add("mesh", made, finish, smooth=smooth)
    if uvs is not None: # One for each point.
        layer = made.uv_layers.new(name="UVMap")
        for corner in made.loops:
            u, v = uvs[corner.vertex_index]
            layer.data[corner.index].uv = (u, 1 - v)
    if colors is not None:
        layer = made.color_attributes["Color"]
        for corner in made.loops:
            layer.data[corner.index].color = (*colors[corner.vertex_index], 1)
    return thing


def move(things, at=(0, 0, 0), yaw=0.0, turn=None, scale=None):
    """Turns things around the origin and then moves them. `scale` stretches first, on the game's axes."""
    things = things if isinstance(things, list) else [things]
    way = Matrix.Translation(kit.game(*at)) @ kit.turned(*(turn or (0, yaw, 0)))
    if scale:
        way = way @ Matrix.Diagonal((scale[0], scale[2], scale[1], 1))
    for thing in things:
        thing.matrix_world = way @ thing.matrix_world
    bpy.context.view_layer.update()
    return things


def copy(things, *a, **k):
    """The same things again, moved."""
    made = []
    for thing in things if isinstance(things, list) else [things]:
        other = thing.copy()
        other.data = thing.data.copy()
        bpy.context.collection.objects.link(other)
        made.append(other)
    bpy.context.view_layer.update()
    return move(made, *a, **k)


def keep(thing, point, normal):
    """Cuts a thing by a plane and keeps the side that `normal` points to."""
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    grid.transform(thing.matrix_world)
    bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=kit.game(*point), plane_no=kit.game(*normal), clear_inner=True)
    grid.transform(thing.matrix_world.inverted())
    grid.to_mesh(thing.data)
    grid.free()
    return thing


def beam(outline, length, finish, at=(0, 0, 0), yaw=0.0, r=0.0):
    """A molding: an outline of (out, up) drawn along x for `length`, with its middle at `at`. Out is +z before turning."""
    n = len(outline)
    dots = [(x, y, z) for x in (-length / 2, length / 2) for z, y in outline]
    faces = [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)] + [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    thing = mesh(dots, faces, finish)
    kit.tidy(thing)
    move(thing, at, yaw)
    return thing


def block(x0, y0, z0, x1, y1, z1, finish, r=0.0, steps=1):
    """A box between two corners."""
    return kit.box((x1 - x0, y1 - y0, z1 - z0), ((x0 + x1) / 2, y0, (z0 + z1) / 2), finish, r, steps=steps)


def soup(boxes, finish):
    """Many plain boxes as one thing, quickly: (x0, y0, z0, x1, y1, z1), or with a seventh number to narrow the +z face by, a chamfer."""
    dots, faces = [], []
    for one in boxes:
        x0, y0, z0, x1, y1, z1 = one[:6]
        c = one[6] if len(one) > 6 else 0
        n = len(dots)
        dots += [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0 + c, y0 + c, z1), (x1 - c, y0 + c, z1), (x1 - c, y1 - c, z1), (x0 + c, y1 - c, z1)]
        faces += [[n + i for i in f] for f in ((4, 5, 6, 7), (1, 0, 3, 2), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))]
    return mesh(dots, faces, finish)


def fast(dots, tris, finish, uvs, colors):
    """A large mesh from arrays: points, triangles, and a place in the picture and a color for each point."""
    import numpy as np
    dots, tris = np.asarray(dots, np.float32), np.asarray(tris, np.int32)
    made = bpy.data.meshes.new("fast")
    made.vertices.add(len(dots))
    made.vertices.foreach_set("co", np.stack([dots[:, 0], -dots[:, 2], dots[:, 1]], -1).ravel())
    made.loops.add(tris.size)
    made.loops.foreach_set("vertex_index", tris.ravel())
    made.polygons.add(len(tris))
    made.polygons.foreach_set("loop_start", np.arange(0, tris.size, 3, dtype=np.int32))
    made.update(calc_edges=True)
    thing = bpy.data.objects.new("fast", made)
    bpy.context.collection.objects.link(thing)
    paint, _ = kit.material(finish)
    made.materials.append(paint)
    layer = made.uv_layers.new(name="UVMap")
    uv = np.asarray(uvs, np.float32)[tris.ravel()]
    layer.data.foreach_set("uv", np.stack([uv[:, 0], 1 - uv[:, 1]], -1).ravel())
    ink = made.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    c = np.ones((tris.size, 4), np.float32)
    c[:, :3] = np.asarray(colors, np.float32)[tris.ravel()]
    ink.data.foreach_set("color", c.ravel())
    bpy.context.view_layer.update()
    return thing
