#!/usr/bin/env python3
"""Leaves out the corners of the moon base's models that nobody can see. Run it after the scripts beside it.

  python3 tools/moon/models/lighter.py [FILE.glb...]

Each surface stays within about a millimeter of where it was. Only the things indoors are thinned. Needs gltf-transform
(npm install --global @gltf-transform/cli). A file that was thinned out before hardly changes again.
"""
import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MODELS = ROOT / "art/models"
MOST = {"moon_lab": 0.0012}  # Meters.
WHOLE = {"moon_outside", "moon_lander"}  # Their dust and shade are in the points, and long triangles would smear them.
OTHERS = 0.0008
FEWEST = 6000  # Triangles. Smaller files are left as they are.


def read(path: Path) -> dict:
    data = path.read_bytes()
    return json.loads(data[20:20 + struct.unpack("<I", data[12:16])[0]])


def triangles(gltf: dict) -> int:
    return sum(gltf["accessors"][p.get("indices", p["attributes"]["POSITION"])]["count"] // 3 for m in gltf["meshes"] for p in m["primitives"])


def widest(gltf: dict) -> float:
    boxes = [gltf["accessors"][p["attributes"]["POSITION"]] for m in gltf["meshes"] for p in m["primitives"]]
    return max(max(b - a for a, b in zip(box["min"], box["max"])) for box in boxes)


def main() -> None:
    files = [Path(name).resolve() for name in sys.argv[1:]] or sorted(MODELS.glob("moon_*/*.glb"))
    for path in files:
        if path.parent.name in WHOLE:
            continue
        before = read(path)
        if triangles(before) < FEWEST:
            continue
        error = MOST.get(path.parent.name, OTHERS) / widest(before)
        with tempfile.TemporaryDirectory() as folder:
            new = Path(folder) / "new.glb"
            subprocess.run(["gltf-transform", "simplify", str(path), str(new), "--ratio", "0", "--error", f"{error:.8f}"], check=True, capture_output=True)
            after = read(new)
            same = [n.get("name") for n in before["nodes"]] == [n.get("name") for n in after["nodes"]]
            print(f"{path.relative_to(MODELS)}: {triangles(before)} to {triangles(after)}" + ("" if same else ", left alone: its parts would change"))
            if same and triangles(after) < triangles(before) * 0.93:
                path.write_bytes(new.read_bytes())


main()
