#!/usr/bin/env python3
"""Fetches CC0 3D scans from the Smithsonian and records each in docs/assets.csv.

  tools/assets/scan.py NAME PACKAGE [--faces=N] [--tex=N] [--high] [--turn=X,Y,Z] [--size=M] [--color=#rrggbb]

NAME becomes art/models/NAME/. PACKAGE is the id after "3d_package:". The model is put with its
underside at the origin. --faces thins it out, --tex caps its pictures, --high starts from sharper
ones, --turn turns it (degrees about x, then y, then z), --size makes its longest side that many
meters, and --color tints a scan that has no color of its own.

Only packages marked CC0 in the Smithsonian's open access data may be used. Needs numpy, Pillow and
gltf-transform (npm install @gltf-transform/cli), found on PATH or through GLTF_TRANSFORM.
"""
import csv
import json
import math
import os
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SITE = "https://3d-api.si.edu/content/document/3d_package:"
TOOL = os.environ.get("GLTF_TRANSFORM", "gltf-transform")


def get(url):
    return urllib.request.urlopen(url, timeout=120).read()


def pick(document, want_high):
    """The web model to start from: its file and the author's title."""
    best = {}
    for model in document["models"]:
        for made in model["derivatives"]:
            for asset in made["assets"]:
                if made["usage"] == "Web3D" and asset["uri"].endswith(".glb"):
                    best.setdefault(made["quality"], []).append(asset["uri"])
    for quality in (["High", "Medium", "Low"] if want_high else ["Low", "Medium", "High"]) + ["AR", "Thumb"]:
        if quality in best:
            return best[quality]
    raise SystemExit("no web model")


def turn_matrix(degrees):
    result = np.eye(3)
    for axis, angle in enumerate(degrees):
        a, b = [(1, 2), (2, 0), (0, 1)][axis]
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        step = np.eye(3)
        step[a, a], step[a, b], step[b, a], step[b, b] = c, -s, s, c
        result = step @ result
    return result


def node_matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    turn = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    result = np.eye(4)
    result[:3, :3] = turn * np.array(node.get("scale", [1, 1, 1]))
    result[:3, 3] = node.get("translation", [0, 0, 0])
    return result


def settle(folder, name, turn, size, color):
    """Applies every transform to the points, and drops what the game does not use."""
    path = folder / f"{name}.gltf"
    data = json.loads(path.read_text())
    buffers = [bytearray((folder / b["uri"]).read_bytes()) for b in data["buffers"]]

    def view(index):
        accessor = data["accessors"][index]
        assert accessor["componentType"] == 5126, "points must be plain floats"
        where = data["bufferViews"][accessor["bufferView"]]
        stride = where.get("byteStride", 12) // 4
        start = where.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        flat = np.frombuffer(buffers[where["buffer"]], np.float32,
                             count=(accessor["count"] - 1) * stride + 3, offset=start)
        return np.lib.stride_tricks.as_strided(flat, (accessor["count"], 3), (stride * 4, 12 // 3))

    placed = {}

    def walk(index, above):
        node = data["nodes"][index]
        here = above @ node_matrix(node)
        if "mesh" in node:
            for primitive in data["meshes"][node["mesh"]]["primitives"]:
                placed[primitive["attributes"]["POSITION"]] = (here, primitive["attributes"].get("NORMAL"))
        for child in node.get("children", []):
            walk(child, here)

    base = np.eye(4)
    base[:3, :3] = turn_matrix(turn)
    for root in data["scenes"][data.get("scene", 0)]["nodes"]:
        walk(root, base)
    points = {i: view(i) @ m[:3, :3].T + m[:3, 3] for i, (m, _) in placed.items()}
    low = np.min([p.min(0) for p in points.values()], 0)
    high = np.max([p.max(0) for p in points.values()], 0)
    longest = float((high - low).max())
    scale = size / longest if size else (0.001 if longest > 60 else 1.0) # Some are in millimeters.
    middle = np.array([(low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2])
    for i, (matrix, normal) in placed.items():
        moved = ((points[i] - middle) * scale).astype(np.float32)
        view(i)[:] = moved
        data["accessors"][i]["min"] = moved.min(0).tolist()
        data["accessors"][i]["max"] = moved.max(0).tolist()
        if normal is not None:
            turned = view(normal) @ matrix[:3, :3].T
            view(normal)[:] = turned / np.maximum(np.linalg.norm(turned, axis=1, keepdims=True), 1e-9)
    meshes = [{"mesh": i, "name": f"{name}_{i}" if i else name} for i in range(len(data["meshes"]))]
    data["nodes"] = meshes
    data["scenes"] = [{"nodes": list(range(len(meshes)))}]
    for material in data.get("materials", []):
        material["doubleSided"] = False
        pbr = material.setdefault("pbrMetallicRoughness", {})
        pbr["metallicFactor"] = 0
        pbr.setdefault("roughnessFactor", 0.8)
        if color:
            pbr["baseColorFactor"] = [(int(color[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)] + [1]
    for buffer, raw in zip(data["buffers"], buffers):
        (folder / buffer["uri"]).write_bytes(raw)
    path.write_text(json.dumps(data, separators=(",", ":")))
    return (high - low) * scale


def fetch(name, package, faces, tex, want_high, turn, size, color):
    document = json.loads(get(SITE + package + "/document.json"))
    title = next((m["collection"].get("title") or m["collection"].get("titles", {}).get("EN") or ""
                  for m in document.get("metas", []) if "collection" in m), "") or name
    folder = ROOT / "art" / "models" / name
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.iterdir():
        if old.is_file() and old.suffix != ".import":
            old.unlink()
    files = pick(document, want_high)
    if len(files) > 1:
        print(name, "has several parts, using the first of", files)
    with tempfile.TemporaryDirectory() as work:
        raw, plain, thin = (Path(work) / f"{n}.glb" for n in ("raw", "plain", "thin"))
        raw.write_bytes(get(SITE + package + "/" + urllib.request.quote(files[0])))

        def run(*words):
            subprocess.run([TOOL, *map(str, words)], check=True, stdout=subprocess.DEVNULL)

        run("copy", raw, plain) # Unpacks the points.
        if faces:
            run("weld", plain, thin)
            count = sum(json_count(thin))
            run("simplify", thin, plain, "--ratio", min(1.0, faces / count), "--error", 0.01)
        run("copy", plain, folder / f"{name}.gltf")
    for picture in [*folder.glob("*.png"), *folder.glob("*.jpg"), *folder.glob("*.jpeg")]:
        image = Image.open(picture).convert("RGB")
        image.thumbnail((tex, tex))
        image.save(picture.with_suffix(".jpg"), quality=82, optimize=True)
        if picture.suffix != ".jpg":
            picture.unlink()
            text = folder / f"{name}.gltf"
            text.write_text(text.read_text().replace(picture.name, picture.with_suffix(".jpg").name)
                            .replace("image/png", "image/jpeg"))
    extent = settle(folder, name, turn, size, color)
    table = ROOT / "docs" / "assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    rows[f"art/models/{name}/"] = {
        "path": f"art/models/{name}/", "description": title.strip(), "author": "Smithsonian Institution",
        "source": f"https://3d.si.edu/object/3d/{package}", "licence": "CC0"}
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())
    total = sum(p.stat().st_size for p in folder.iterdir() if p.suffix != ".import") // 1024
    print(f"{name}: {title.strip()}, {extent.round(3).tolist()} m, {total} KB")


def json_count(path):
    """How many triangles each part of a .glb has."""
    raw = path.read_bytes()
    data = json.loads(raw[20:20 + int.from_bytes(raw[12:16], "little")])
    return [data["accessors"][p["indices"]]["count"] // 3 for m in data["meshes"] for p in m["primitives"]]


if __name__ == "__main__":
    plain = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[1:] if a.startswith("--"))
    if len(plain) != 2:
        raise SystemExit(__doc__)
    fetch(plain[0], plain[1], int(options.get("faces", 0)), int(options.get("tex", 1024)), "high" in options,
          [float(v) for v in options.get("turn", "0,0,0").split(",")], float(options.get("size", 0)),
          options.get("color", ""))
