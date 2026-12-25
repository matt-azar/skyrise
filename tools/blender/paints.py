#!/usr/bin/env python3
"""Puts right the colors of a model file that kit.py exported. `export` does this by itself.

  python3 tools/blender/paints.py art/models/reststop_pump/pump.glb ...

Godot does not notice the colors in the points of a mesh's first part. A finish that only comes first
then draws as plain white. So the file gets one more mesh, `Paints`, that no node shows and that uses
every finish in a later place. It shares the points of the others, so it weighs nothing. Blender's own
base color for the shared finishes is 80% gray and darkens every paint, so those become white.
Doing it twice changes nothing.
"""
import json
import struct
import sys
from pathlib import Path

PAINTS = "Paints"


def right_paints(path):
    """Returns whether the file changed."""
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    model, rest = json.loads(data[20:20 + size]), data[20 + size:]
    if not model.get("materials") or model["meshes"][-1]["name"] == PAINTS:
        return False
    for one in model["materials"]:
        if one["name"].startswith("finish_"):
            one.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = [1, 1, 1, 1]
    parts = {part["material"]: part for mesh in model["meshes"] for part in mesh["primitives"] if "COLOR_0" in part["attributes"]}
    model["meshes"].append({"name": PAINTS, "primitives": [*list(parts.values())[:1], *parts.values()]})
    text = json.dumps(model, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<4sIIII", b"glTF", 2, 20 + len(text) + len(rest), len(text), 0x4E4F534A) + text + rest)
    return True


if __name__ == "__main__":
    for name in sys.argv[1:]:
        print(name, "changed" if right_paints(name) else "was already right")
