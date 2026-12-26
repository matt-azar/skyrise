"""Places things from the files that tools/blender/clay.py packs among a prop's boxes.

  from made_things import made, extent
  q += made("coat_white", 0, 1.7, .1, kit="hospital_clothes")
"""
import json
import math
from pathlib import Path

from floor_kit import b

MODELS = {}  # Each kit's named things: the nodes of one thing, and the lowest and highest point of each.


def _nodes(kit):
    """A file with a node for each finish of a thing: `coat` and `coat__2`. See tools/blender/clay.py."""
    if kit not in MODELS:
        folder = Path(__file__).resolve().parents[2] / "art/models" / kit
        path = next(folder.glob(kit + ".gl*[bf]"))
        data = path.read_bytes()
        file = json.loads(data[20:20 + int.from_bytes(data[12:16], "little")] if path.suffix == ".glb" else data)
        found = {}
        for node in file["nodes"]:
            if "mesh" in node:
                spots = file["accessors"][file["meshes"][node["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
                found.setdefault(node["name"].split("__")[0], []).append((node["name"], spots["min"], spots["max"]))
        MODELS[kit] = (f"res://art/models/{kit}/{path.name}", found)
    return MODELS[kit]


def extent(name, kit="hospital_things"):
    """The width, height and depth of a thing."""
    parts = _nodes(kit)[1][name]
    return [max(p[2][i] for p in parts) - min(p[1][i] for p in parts) for i in range(3)]


def made(name, x, y, z, yaw=0, scale=1.0, tip=None, kit="hospital_things"):
    """A made thing among a prop's boxes, with its origin at x, y, z. `tip` leans it, in degrees about x and z.
    The prop shape `model` takes its size from the highest point, and turns about the middle of that."""
    scene, found = _nodes(kit)
    parts = []
    for node, low, high in found[name]:
        tall = high[1] * scale
        wide = max(high[0] - low[0], high[2] - low[2]) * scale
        turn, dx, dy, dz = None, 0, 0, 0
        if tip:
            turn = [tip[0], yaw, tip[1]]
            a, b_, c = (math.radians(q) for q in turn)
            # Where the middle goes when the foot stays: about z, then x, then y.
            ux, uy, uz = -math.sin(c) * tall / 2, math.cos(c) * tall / 2, 0
            uy, uz = uy * math.cos(a), uy * math.sin(a)
            dx, dy, dz = ux * math.cos(b_) + uz * math.sin(b_), uy - tall / 2, uz * math.cos(b_) - ux * math.sin(b_)
        elif yaw:
            turn = [0, yaw, 0]
        parts.append({**b(wide, tall, wide, x + dx, y + dy, z + dz, "none", turn=turn, shape="model", scene=scene, only=node), "size": [round(wide, 5), round(tall, 6), round(wide, 5)]})
    return parts
