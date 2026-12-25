#!/usr/bin/env python3
"""Faces a fetched scan forward, drops its mount and cuts off its head, so that a script can turn it.

    tools/assets/scan_parts.py            All of them
    tools/assets/scan_parts.py raven      One

Run it once after find_model.py fetch. It reads the model from art/models and writes it again with the parts Body and Head. Head has its origin in the neck, and its
y axis runs along the neck. A model that already has a Body is left alone. Needs bpy.
"""
import json
import logging
import math
import re
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
TO_GAME = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))
# turn: degrees about y so that it faces +z. origin: what becomes 0, 0, 0 after turning. drop: takes away
# what is lower, after turning. neck: a point on the cut and the way the neck runs, after both.
SCANS = {
    "raven_scan": {"turn": -46.6, "origin": [-0.078, 0, 0.136], "size": 0.9, "tint": 0.55, "neck": [[0.075, 0.425, 0.04], [0, 0.62, 0.78]]},
    "barn_owl_scan": {"turn": -52, "origin": [0.0, 0.1, 0.075], "size": 0.95, "drop": 0.1},
    "dove_scan": {"turn": 108, "origin": [0, 0, 0], "size": 1.0, "drop": 0.021, "neck": [[0.0, 0.158, 0.085], [0, 0.95, 0.3]]},
}


def main() -> None:
    logging.disable(logging.CRITICAL)
    for name, how in SCANS.items():
        if len(sys.argv) < 2 or any(part in name for part in sys.argv[1:]):
            split(name, how)


def split(name: str, how: dict) -> None:
    path = ROOT / f"art/models/{name}/{name}.gltf"
    if any(node.get("name") == "Body" for node in json.loads(path.read_text())["nodes"]):
        print(name, "has its parts already")
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    whole = next(thing for thing in bpy.context.scene.objects if thing.type == "MESH")
    move = Matrix.Scale(how["size"], 4) @ Matrix.Translation(-Vector(how["origin"])) @ Matrix.Rotation(math.radians(how["turn"]), 4, "Y")
    whole.data.transform(move @ TO_GAME @ whole.matrix_world)
    whole.matrix_world = Matrix.Identity(4)
    whole.parent = None
    edit = bmesh.new()
    edit.from_mesh(whole.data)
    bmesh.ops.remove_doubles(edit, verts=edit.verts, dist=1e-5)
    if "drop" in how:
        low = Vector((0, (how["drop"] - how["origin"][1]) * how["size"], 0))
        bmesh.ops.bisect_plane(edit, geom=[*edit.verts, *edit.edges, *edit.faces], plane_co=low, plane_no=(0, 1, 0), clear_inner=True)
    whole.name = "Body"
    if "neck" not in how:
        edit.to_mesh(whole.data)
        write(name, path, how, {whole: Matrix.Identity(4)})
        return
    at, way = Vector(how["neck"][0]), Vector(how["neck"][1]).normalized()
    head = edit.copy()
    for part, keep in ((head, "above"), (edit, "below")):
        cut = bmesh.ops.bisect_plane(part, geom=[*part.verts, *part.edges, *part.faces], plane_co=at, plane_no=way,
                                     clear_inner=keep == "above", clear_outer=keep == "below")
        rim = [e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and e.is_boundary]
        lids = bmesh.ops.holes_fill(part, edges=rim, sides=0)["faces"] # Closed, for when the head turns.
        lay = part.loops.layers.uv.active
        for corner in (corner for lid in lids for corner in lid.loops):
            corner[lay].uv = next(other[lay].uv for other in corner.vert.link_loops if other.face not in lids)
    head_mesh = whole.data.copy()
    head.to_mesh(head_mesh)
    edit.to_mesh(whole.data)
    top = bpy.data.objects.new("Head", head_mesh)
    bpy.context.scene.collection.objects.link(top)
    frame = Matrix.Translation(at) @ Vector((0, 1, 0)).rotation_difference(way).to_matrix().to_4x4()
    head_mesh.transform(frame.inverted())
    write(name, path, how, {whole: Matrix.Identity(4), top: frame})


def write(name: str, path: Path, how: dict, parts: dict) -> None:
    back = TO_GAME.inverted()
    for thing, where in parts.items():
        thing.data.transform(back)
        thing.data.shade_smooth()
        thing.data.set_sharp_from_angle(angle=math.radians(75))
        thing.matrix_world = back @ where @ TO_GAME
    for thing in list(bpy.context.scene.objects):
        if thing not in parts:
            bpy.data.objects.remove(thing)
    old = json.loads(path.read_text())
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLTF_SEPARATE", export_animations=False, export_materials="PLACEHOLDER")
    # The surfaces are kept as they were, with their pictures.
    new = json.loads(path.read_text())
    for part in ("materials", "textures", "images", "samplers"):
        new[part] = old[part]
    new.pop("extensionsUsed", None)
    for surface in new["materials"]:
        surface.pop("extensions", None) # An older way to say how it shines, with a picture Godot doesn't read.
        if "tint" in how:
            surface["pbrMetallicRoughness"]["baseColorFactor"] = [how["tint"]] * 3 + [1]
    for shape in (shape for part in new["meshes"] for shape in part["primitives"]):
        shape["material"] = 0
    text = json.dumps(new["materials"])
    for i, picture in enumerate(new["images"]):
        if not any(new["textures"][number]["source"] == i for number in map(int, re.findall(r'"index": (\d+)', text))):
            (path.parent / picture["uri"]).unlink()
            picture["uri"] = next(other["uri"] for other in new["images"] if other is not picture)
    path.write_text(json.dumps(new, separators=(",", ":")))
    print(name, [len(thing.data.polygons) for thing in parts])


main()
