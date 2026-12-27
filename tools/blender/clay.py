"""Joins the two sculptors: soft things from tools/assets/soft_toys.py become things of kit.py.

    from clay import *             # also everything in kit.py
    t = Toy((-1, 0, -1), (1, 1, 1), .03)
    t.clay.egg((0, .5, 0), (.8, .5, .8))
    t.skin("a03020", 400, .95)
    pack("art/models/some_things", {"stone": soft(t.out)}, "Stones")

A Toy is modeled ten times too large and faces +Z. `pack` writes one file in which every node has one
finish, because the prop shape `model` takes only one. A thing of two finishes becomes `lamp` and `lamp__2`.
"""
import csv
import io
import json
import struct
import sys
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "assets")]
import soft_toys as toys
from soft_toys import Toy, turned as leaning, tone, curve
import kit
from kit import *

FINISHES = (.2, .35, .5, .75, .95)


def soft(mesh, at=(0, 0, 0), turn=(0, 0, 0), scale=1.0, dark=.42, rough=None, most=0):
    """The things of a sculptor's mesh, one for each finish. Their colors keep the shade of the folds.
    `rough` gives all of it one finish, so that a coat and its buttons draw as one.
    `most` is how many triangles each finish may have."""
    p, n, c, u, f = mesh.all()
    lit = np.where(c[:, :3] <= .04045, c[:, :3] / 12.92, ((np.clip(c[:, :3], 0, 1) + .055) / 1.055) ** 2.4)
    lit = lit * (dark + (1 - dark) * np.clip(u[:, :1], 0, 1))
    kind = c[f[:, 0], 3] if rough is None else np.full(len(f), rough)
    made = []
    for one in np.unique(kind.round(2)):
        mine = f[np.abs(kind - one) < .006]
        used, mine = np.unique(mine, return_inverse=True)
        mine = mine.reshape(-1, 3)
        metal = one >= 2
        finish = min(FINISHES, key=lambda r: abs(r - (one - 2 if metal else one)))
        spots = p[used] / toys.BIG * scale
        data = bpy.data.meshes.new("soft")
        data.from_pydata([tuple(game(*s)) for s in spots], [], [tuple(int(i) for i in t) for t in mine])
        thing = kit._add("soft", data, "#ffffff r%.2f%s" % (finish, " m0.9" if metal else ""), at, turn)
        layer = thing.data.color_attributes["Color"]
        shades = lit[used]
        for corner in thing.data.loops:
            layer.data[corner.index].color = (*shades[corner.vertex_index], 1)
        if most and triangles([thing]) > most:
            modify(thing, "DECIMATE", ratio=most / triangles([thing]))
        made.append(thing)
    return made


def drop_uvs(path, plain=False):
    """Takes the texture coordinates out of a file, which nothing here uses. `plain` leaves those of real materials."""
    data = Path(path).read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    model, rest = json.loads(data[20:20 + size]), data[20 + size + 8:]
    for mesh in model["meshes"]:
        for part in mesh["primitives"]:
            if not plain or model["materials"][part["material"]]["name"].startswith("finish_"):
                part["attributes"].pop("TEXCOORD_0", None)
    used = sorted({a for m in model["meshes"] for p in m["primitives"] for a in [*p["attributes"].values(), p["indices"]]})
    accessors, views, blob = [], [], b""
    for old in used:
        one = model["accessors"][old]
        view = model["bufferViews"][one["bufferView"]]
        start = view.get("byteOffset", 0)
        blob += b"\0" * (-len(blob) % 4)
        views.append({**view, "byteOffset": len(blob)})
        blob += rest[start:start + view["byteLength"]]
        accessors.append({**one, "bufferView": len(views) - 1})
    place = {old: new for new, old in enumerate(used)}
    for mesh in model["meshes"]:
        for part in mesh["primitives"]:
            part["attributes"] = {k: place[v] for k, v in part["attributes"].items()}
            part["indices"] = place[part["indices"]]
    blob += b"\0" * (-len(blob) % 4)
    model["accessors"], model["bufferViews"], model["buffers"] = accessors, views, [{"byteLength": len(blob)}]
    text = json.dumps(model, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(blob), len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


def pack(folder, nodes, description, maker):
    """Writes every named list of things into one file, a node for each finish, and records it."""
    split = {}
    for name, things in nodes.items():
        kinds = {}
        for thing in things:
            kinds.setdefault(thing.data.materials[0].name, []).append(thing)
        for i, group in enumerate(kinds.values()):
            split[name if i == 0 else f"{name}__{i + 1}"] = group
    name = Path(folder).name
    path = ROOT / folder / f"{name}.glb"
    export(f"{folder}/{name}.glb", split)
    drop_uvs(path)
    table = ROOT / "docs/assets.csv"
    line = io.StringIO()
    csv.writer(line, lineterminator="\n").writerow([f"{folder}/", f"{description}, made by {maker}", "Made for Skyrise", "Skyrise", "Own work"])
    lines = [l for l in table.read_text(encoding="utf-8").splitlines(keepends=True) if not l.startswith(f"{folder}/,")]
    table.write_text("".join(lines) + line.getvalue(), encoding="utf-8")
    print(f"{path.name}: {path.stat().st_size // 1024} KB")


def sheet_of(nodes, out, columns=6, size=300):
    """Draws every thing alone, on one picture."""
    from PIL import Image, ImageDraw
    every = [t for t in bpy.context.scene.objects if t.type == "MESH"]
    shots = []
    for name, things in nodes.items():
        for t in every:
            t.hide_render = t not in things
        spots = [t.matrix_world @ v.co for t in things for v in t.data.vertices]
        low, high = (Vector([pick(s[i] for s in spots) for i in range(3)]) for pick in (min, max))
        mid, far = (low + high) / 2, (high - low).length
        middle = (mid.x, mid.z, -mid.y)
        look("/tmp/clay_look.png", (middle[0] + far * .62, middle[1] + far * .65, middle[2] + far * 1.3), middle, (size, size), 45)
        shot = Image.open("/tmp/clay_look.png").convert("RGB")
        span = high - low
        ImageDraw.Draw(shot).text((4, 4), f"{name} {span.x:.2f}x{span.z:.2f}x{span.y:.2f} {triangles(things)}t", "black")
        shots.append(shot)
    sheet = Image.new("RGB", (columns * size, -(-len(shots) // columns) * size))
    for i, shot in enumerate(shots):
        sheet.paste(shot, (i % columns * size, i // columns * size))
    sheet.save(out, quality=88)
