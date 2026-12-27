#!/usr/bin/env python3
"""Makes a free model of the Lunar Roving Vehicle small enough to work with, for rover.py beside this.

  tools/moon/models/rover_source.py NASA_Lunar_Rover.blend

The model is "NASA Lunar Roving Vehicle" by Hameed (OldSchool3D), and its meshes are CC0:
https://blenderartists.org/t/nasa-lunar-rover-scene-file/1610886
Its pictures are not all CC0, so none of them are used. The result, a fifth of its 4.7 million triangles at
real size in the game's axes, goes to ~/.cache/skyrise-models/lunar_rover.blend. Needs about 5 GB of memory.
"""
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix

OUT = Path.home() / ".cache/skyrise-models/lunar_rover.blend"
SCALE, MIDDLE, HUB = 3.36443, .050905, .14453 # Two axles 2.3 m apart, around the origin, and the hubs 0.41 m up.
UNUSED = ("RockCollection", "Wheel - Front Right", "Wheel - Rear Left", "Wheel - Rear Right", "Landing Site Imagery")


def main():
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1], use_scripts=False, load_ui=False)
    fit = Matrix.Scale(SCALE, 4) @ Matrix.Translation((0, -MIDDLE, -(HUB - .41 / SCALE)))
    for one in list(bpy.data.objects):
        if one.type != "MESH" or one.name in UNUSED:
            bpy.data.objects.remove(one)
    for picture in list(bpy.data.images):
        bpy.data.images.remove(picture)
    bpy.data.orphans_purge(do_recursive=True)
    for one in list(bpy.data.objects):
        one.modifiers.clear()
        one.data.transform(fit @ one.matrix_world)
        one.parent, one.matrix_world = None, Matrix.Identity(4)
        grid = bmesh.new()
        grid.from_mesh(one.data)
        bmesh.ops.remove_doubles(grid, verts=grid.verts, dist=2e-5)
        bmesh.ops.dissolve_degenerate(grid, edges=grid.edges, dist=1e-5)
        grid.to_mesh(one.data)
        grid.free()
        count = sum(len(face.vertices) - 2 for face in one.data.polygons)
        if count > 3000:
            fewer = one.modifiers.new("Fewer", "DECIMATE")
            fewer.ratio = max(600 / count, .2)
            sight = bpy.context.evaluated_depsgraph_get()
            mesh = bpy.data.meshes.new_from_object(one.evaluated_get(sight), preserve_all_data_layers=True, depsgraph=sight)
            one.modifiers.clear()
            old, one.data = one.data, mesh
            bpy.data.meshes.remove(old)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT))


if __name__ == "__main__":
    main()
