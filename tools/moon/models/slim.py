"""Takes the places on a texture out of the shell's models. Their materials are laid by where a point is, so nothing reads them.

python3 tools/moon/models/slim.py"""
import json
import struct
from pathlib import Path

FOLDER = Path(__file__).resolve().parents[3] / "art/models/moon_shell"


def slim(path):
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    plan = json.loads(data[20:20 + size])
    body = data[28 + size:]
    for mesh in plan["meshes"]:
        for part in mesh["primitives"]:
            for name in [n for n in part["attributes"] if n.startswith("TEXCOORD")]:
                del part["attributes"][name]
    used = sorted({n for m in plan["meshes"] for p in m["primitives"] for n in [*p["attributes"].values(), p["indices"]]})
    accessors, views, packed = [], [], b""
    for n in used:
        accessor = plan["accessors"][n]
        view = dict(plan["bufferViews"][accessor["bufferView"]])
        start = view.get("byteOffset", 0)
        packed += b"\0" * (-len(packed) % 4)
        piece = body[start:start + view["byteLength"]]
        view["byteOffset"] = len(packed)
        packed += piece
        accessors.append({**accessor, "bufferView": len(views)})
        views.append(view)
    packed += b"\0" * (-len(packed) % 4)
    place = {n: i for i, n in enumerate(used)}
    for mesh in plan["meshes"]:
        for part in mesh["primitives"]:
            part["indices"] = place[part["indices"]]
            part["attributes"] = {k: place[v] for k, v in part["attributes"].items()}
    plan.update(accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(packed)}])
    words = json.dumps(plan, separators=(",", ":")).encode()
    words += b" " * (-len(words) % 4)
    whole = struct.pack("<I", len(words)) + b"JSON" + words + struct.pack("<I", len(packed)) + b"BIN\0" + packed
    path.write_bytes(b"glTF" + struct.pack("<II", 2, 12 + len(whole)) + whole)


if __name__ == "__main__":
    for path in sorted(FOLDER.glob("*.glb")):
        before = path.stat().st_size
        slim(path)
        print(f"{path.name}: {before // 1024} to {path.stat().st_size // 1024} KB")
