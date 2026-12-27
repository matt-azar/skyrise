"""Shapes broken blocks of rock, concrete and marble for falls and holes in walls.

    python3 tools/assets/broken_stone.py          # writes art/models/broken_stone/
    python3 tools/assets/broken_stone.py --look   # draws them to out/look/broken_stone.jpg

Four blocks, a to d, in three materials each: `rock_a`, `concrete_a`, `marble_a`. `stored(..., kit="broken_stone")`
in tools/floors/made_things.py stretches them to any size. Each stands on y = 0 and is 1 m each way.
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *
import bmesh

MATERIALS = {"rock": "basement_rock", "concrete": "basement_concrete", "marble": "hotel_marble_cream"}


def broken(seed, finish):
    """A block with corners struck off at random, and faces that are not quite flat."""
    chance = random.Random(seed)
    mesh = bpy.data.meshes.new("stone")
    work = bmesh.new()
    bmesh.ops.create_cube(work, size=1.0)
    for _ in range(8):
        way = Vector([chance.gauss(0, 1) for _ in range(3)]).normalized()
        reach = sum(abs(c) for c in way) / 2
        cut = bmesh.ops.bisect_plane(work, geom=[*work.verts, *work.edges, *work.faces], plane_co=way * reach * chance.uniform(.6, .84), plane_no=way, clear_outer=True)
        rim = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if rim:
            bmesh.ops.edgeloop_fill(work, edges=rim)
    bmesh.ops.triangulate(work, faces=work.faces[:])
    long = [e for e in work.edges if e.calc_length() > .55]
    bmesh.ops.subdivide_edges(work, edges=long, cuts=1, use_grid_fill=True)
    for v in work.verts:
        v.co += Vector([chance.uniform(-.022, .022) for _ in range(3)])
    low, high = [[f(v.co[i] for v in work.verts) for i in range(3)] for f in (min, max)]
    for v in work.verts:
        for i in range(3):
            v.co[i] = (v.co[i] - low[i]) / (high[i] - low[i]) - (0 if i == 2 else .5)
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    work.to_mesh(mesh)
    work.free()
    thing = kit._add("stone", mesh, finish, smooth=False)
    return [bevel(thing, .012, 1, 38)]


if __name__ == "__main__":
    start()
    made = {f"{kind}_{letter}": broken(47 + i, name) for kind, name in MATERIALS.items() for i, letter in enumerate("abcd")}
    print({name: triangles(things) for name, things in made.items()})
    if "--look" in sys.argv:
        sheet_of(made, ROOT / "out/look/broken_stone.jpg")
    else:
        pack("art/models/broken_stone", made, "Broken blocks of rock, concrete and marble", "tools/assets/broken_stone.py")
