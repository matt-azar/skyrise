#!/usr/bin/env python3
"""Makes art/models/moby_bottles/, the bottles of the Spouter Inn, from Poly Haven's wine_bottles_01.

  tools/assets/moby_bottles.py

The four bottles keep their shapes. Their insides, which dark glass hides, are left out, and every
bottle gets dusty dark glass, a wax seal and a label of the 1840s, all on one picture, so that a
full shelf costs little to draw. Needs numpy, Pillow and gltf-transform (npm install
@gltf-transform/cli), found on PATH or through GLTF_TRANSFORM.
"""
import json
import math
import os
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FROM = ROOT / "art/models/wine_bottles_01"
TO = ROOT / "art/models/moby_bottles"
TOOL = os.environ.get("GLTF_TRANSFORM", "gltf-transform")
SIDE = 1024
GLASS = {"black": "#141a14", "green": "#26331f", "brown": "#3a2210", "amber": "#5a3412", "aqua": "#4f6660"} # Strips across the picture
WAX = {"red": "#5e1d16", "dark": "#211a16", "yellow": "#8a6a34"}
GLASS_HIGH, WAX_HIGH = 80, 36
LABELS = [("RUM", "OLD JAMAICA"), ("GIN", "HOLLANDS"), ("PORTER", "NEW BEDFORD"), ("BRANDY", "COGNAC"),
          ("MADEIRA", "TWICE ROUND THE CAPE"), ("PEPPERMINT", "CORDIAL"), ("BITTERS", "FOR THE STOMACH"), ("MOLASSES", "AND GIN")]
# Name: Poly Haven's bottle, how wide and tall beside it, glass, wax, label (or None), how high the label sits.
BOTTLES = {
    "rum": ("burgundy", 1.12, 0.86, "brown", "red", 0, 0.30), "molasses": ("champagne", 1.05, 0.84, "black", "dark", 7, 0.28),
    "peppermint": ("alsace", 1.0, 0.8, "aqua", "yellow", 5, 0.26), "gin": ("bordeaux", 1.08, 0.88, "green", "yellow", 1, 0.32),
    "brandy": ("bordeaux", 1.2, 0.8, "amber", "dark", 3, 0.32), "porter": ("champagne", 0.95, 0.72, "black", "red", 2, 0.28),
    "madeira": ("burgundy", 1.25, 0.76, "green", "dark", 4, 0.28), "bitters": ("alsace", 0.85, 0.62, "amber", "red", 6, 0.26),
    "plain": ("champagne", 1.3, 0.74, "green", "dark", None, 0), "tall": ("burgundy", 1.0, 0.95, "black", "yellow", None, 0),
}


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)], float)


def cloud(dice, high, wide, grain):
    """Soft blotches from 0 to 1, which join at the sides."""
    small = dice.random((max(2, high // grain), wide // grain))
    small = np.concatenate([small, small[:, :1]], 1)
    big = Image.fromarray((small * 255).astype(np.uint8)).resize((wide, high), Image.BICUBIC)
    return np.asarray(big, float) / 255


def paint():
    dice = np.random.default_rng(1851)
    color, rough = np.zeros((SIDE, SIDE, 3)), np.full((SIDE, SIDE), 0.9)
    top = 0
    for tone in GLASS.values(): # Dust lies on the shoulder and in the damp, and hands wipe it off.
        up = np.linspace(1, 0, GLASS_HIGH)[:, None]
        dust = np.clip(cloud(dice, GLASS_HIGH, SIDE, 24) * 0.8 + cloud(dice, GLASS_HIGH, SIDE, 6) * 0.5 - 0.45, 0, 1)
        dust = dust * (0.35 + 0.65 * np.exp(-((up - 0.62) / 0.12) ** 2)) + 0.25 * np.clip(0.12 - up, 0, 1) / 0.12
        color[top:top + GLASS_HIGH] = rgb(tone) * (1 - 0.45 * dust[..., None]) + rgb("#8d8270") * 0.45 * dust[..., None]
        rough[top:top + GLASS_HIGH] = 0.12 + 0.55 * np.clip(dust * 1.4, 0, 1)
        top += GLASS_HIGH
    for tone in WAX.values():
        runs = cloud(dice, WAX_HIGH, SIDE, 12) * 0.5 + 0.75
        color[top:top + WAX_HIGH] = rgb(tone) * runs[..., None]
        rough[top:top + WAX_HIGH] = 0.55
        top += WAX_HIGH
    for i, (name, under) in enumerate(LABELS):
        color[512 + i // 4 * 256:768 + i // 4 * 256, i % 4 * 256:i % 4 * 256 + 256] = label(dice, name, under)
    return Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)), rough


def label(dice, name, under):
    page = Image.new("L", (512, 512), 0)
    pen = ImageDraw.Draw(page)
    pen.rectangle([22, 22, 489, 489], outline=255, width=7)
    pen.rectangle([38, 38, 473, 473], outline=255, width=2)

    def line(text, y, size, font, wide=390):
        face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), size)
        while face.getlength(text) > wide:
            size -= 2
            face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), size)
        pen.text((256, y), text, 255, face, anchor="mm")
    line("SPOUTER INN", 92, 40, "serif")
    pen.line([110, 128, 402, 128], 255, 3)
    line(name, 236, 150, "serif_bold")
    line(under, 340, 44, "serif_italic")
    pen.line([110, 386, 402, 386], 255, 3)
    line("P. COFFIN", 428, 40, "serif")
    ink = np.asarray(page.resize((256, 256), Image.LANCZOS), float) / 255
    ink *= 0.55 + 0.45 * cloud(dice, 256, 256, 16)
    stain = np.clip(cloud(dice, 256, 256, 64) * 0.7 + cloud(dice, 256, 256, 16) * 0.4 - 0.35, 0, 1)
    edge = np.minimum.outer(np.minimum(np.arange(256), 255 - np.arange(256)), np.full(256, 999))
    edge = np.minimum(edge, edge.T)
    stain = np.clip(stain + 0.5 * np.clip(1 - edge / 18, 0, 1), 0, 1)[..., None]
    paper = rgb("#c9b88f") * (1 - stain) + rgb("#7c5f3a") * stain
    return paper * (1 - 0.85 * ink[..., None]) + rgb("#241a12") * 0.85 * ink[..., None]


def strip(name):
    """Where a strip of glass or wax starts and ends down the picture."""
    if name in GLASS:
        top, high = list(GLASS).index(name) * GLASS_HIGH, GLASS_HIGH
    else:
        top, high = len(GLASS) * GLASS_HIGH + list(WAX).index(name) * WAX_HIGH, WAX_HIGH
    return (top + 4) / SIDE, (top + high - 4) / SIDE


class Source:
    def __init__(self):
        self.data = json.loads((FROM / "wine_bottles_01.gltf").read_text())
        self.bytes = (FROM / "wine_bottles_01.bin").read_bytes()

    def values(self, index):
        accessor = self.data["accessors"][index]
        view = self.data["bufferViews"][accessor["bufferView"]]
        kind = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[accessor["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[accessor["type"]]
        return np.frombuffer(self.bytes, kind, accessor["count"] * wide, view.get("byteOffset", 0) + accessor.get("byteOffset", 0)).reshape(-1, wide)

    def parts(self, bottle):
        """The glass and the seal, as places, normals and triangles."""
        node = next(n for n in self.data["nodes"] if n.get("name") == "wine_bottles_01_" + bottle)
        for piece in self.data["meshes"][node["mesh"]]["primitives"]:
            name = self.data["materials"][piece["material"]]["name"]
            if "glass" in name or "seal" in name:
                a = piece["attributes"]
                yield "glass" if "glass" in name else "seal", self.values(a["POSITION"]).astype(float), self.values(a["NORMAL"]).astype(float), self.values(piece["indices"]).reshape(-1, 3).astype(int)


def outside(at, normal, faces):
    """Leaves out the inner wall of the glass."""
    around = np.hypot(at[:, 0], at[:, 2])
    out = at[:, 0] * normal[:, 0] + at[:, 2] * normal[:, 2]
    band = np.round(at[:, 1] / 0.006).astype(int)
    widest = np.zeros(band.max() + 3)
    np.maximum.at(widest, band, around)
    near = np.maximum(np.maximum(widest[band], widest[band + 1]), widest[np.maximum(band - 1, 0)])
    good = ((out > -1e-4) & (around > near * 0.6)) | ((normal[:, 1] < -0.5) & (at[:, 1] < 0.01))
    return faces[good[faces].sum(1) >= 2]


def wrap(at, normal, faces, top, low, high):
    """Winds a strip of the picture round, and doubles the points at the seam."""
    corners = faces.reshape(-1)
    points, normals = at[corners], normal[corners]
    u = np.arctan2(points[:, 0], points[:, 2]) / math.tau + 0.5
    each = u.reshape(-1, 3)
    each = np.where(each < each.max(1, keepdims=True) - 0.5, each + 1, each)
    up = np.clip((points[:, 1] - low) / (high - low), 0, 1)
    uv = np.stack([each.reshape(-1), top[1] + (top[0] - top[1]) * up], 1)
    return points, normals, uv


def sticker(at, faces, cell, foot, size):
    """A label that follows the glass."""
    used = at[np.unique(faces)]
    around = np.hypot(used[:, 0], used[:, 2])
    radius = around[used[:, 1] < foot + size].max() + 0.0006
    half, steps = size / 2 / radius, 10
    points, normals, uv = [], [], []
    for i in range(steps):
        for u, v in ((0, 0), (1, 0), (1, 1), (0, 0), (1, 1), (0, 1)):
            across = (i + u) / steps
            turn = (across - 0.5) * 2 * half
            points.append([math.sin(turn) * radius, foot + v * size, math.cos(turn) * radius])
            normals.append([math.sin(turn), 0, math.cos(turn)])
            uv.append([(cell % 4 + 0.01 + across * 0.98) / 4, 0.5 + (cell // 4 + 0.99 - v * 0.98) / 4])
    return np.array(points), np.array(normals), np.array(uv)


def main():
    TO.mkdir(exist_ok=True)
    picture, rough = paint()
    source = Source()
    blob, accessors, views, meshes, nodes = bytearray(), [], [], [], []

    def add(values, kind):
        values = values.astype("<f4")
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": values.nbytes})
        accessors.append({"bufferView": len(views) - 1, "componentType": 5126, "count": len(values), "type": kind,
                          **({"min": values.min(0).tolist(), "max": values.max(0).tolist()} if kind == "VEC3" else {})})
        blob.extend(values.tobytes())
        return len(accessors) - 1
    for name, (bottle, wide, tall, glass, wax, cell, foot) in BOTTLES.items():
        found = []
        for what, at, normal, faces in source.parts(bottle):
            if what == "seal":
                at = at * [1.06, 1, 1.06] # Clear of the glass inside it
            at, normal = at * [wide, tall, wide], normal / [wide, tall, wide]
            normal /= np.linalg.norm(normal, axis=1, keepdims=True)
            if what == "glass":
                faces = outside(at, normal, faces)
                if cell is not None:
                    found.append(sticker(at, faces, cell, at[:, 1].max() * foot - 0.03, 0.062))
                found.append(wrap(at, normal, faces, strip(glass), 0, at[:, 1].max()))
            else:
                found.append(wrap(at, normal, faces, strip(wax), at[:, 1].min(), at[:, 1].max()))
        points, normals, uv = (np.concatenate(each) for each in zip(*found))
        meshes.append({"name": name, "primitives": [{"attributes": {"POSITION": add(points, "VEC3"), "NORMAL": add(normals, "VEC3"), "TEXCOORD_0": add(uv, "VEC2")}, "material": 0}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1, "translation": [len(nodes) * 0.15, 0, 0]})
    with tempfile.TemporaryDirectory() as folder:
        folder = Path(folder)
        picture.save(folder / "bottles_diff.png")
        flat = np.zeros((SIDE, SIDE, 3), np.uint8)
        flat[..., 0], flat[..., 1] = 255, np.clip(rough * 255, 0, 255)
        Image.fromarray(flat).save(folder / "bottles_arm.png")
        (folder / "a.bin").write_bytes(blob)
        (folder / "a.gltf").write_text(json.dumps({
            "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views,
            "buffers": [{"uri": "a.bin", "byteLength": len(blob)}], "images": [{"uri": "bottles_diff.png"}, {"uri": "bottles_arm.png"}], "samplers": [{"wrapS": 10497, "wrapT": 33071}],
            "textures": [{"source": 0, "sampler": 0}, {"source": 1, "sampler": 0}],
            "materials": [{"name": "bottles", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1}, "metallicFactor": 0}}]}))
        for step in (["weld", "a.gltf", "b.glb"], ["simplify", "b.glb", "c.glb", "--ratio", "0.2", "--error", "0.004"]):
            subprocess.run([TOOL, *step], cwd=folder, check=True, stdout=subprocess.DEVNULL)
        subprocess.run([TOOL, "copy", str(folder / "c.glb"), str(TO / "moby_bottles.gltf")], check=True, stdout=subprocess.DEVNULL)
    text = (TO / "moby_bottles.gltf").read_text()
    for made, name in (("baseColor_1.png", "bottles_diff.png"), ("metallicRoughness_1.png", "bottles_arm.png")):
        (TO / made).replace(TO / name)
        text = text.replace(made, name)
    (TO / "moby_bottles.gltf").write_text(text)
    data = json.loads(text)
    for mesh in data["meshes"]:
        print(mesh["name"], sum(data["accessors"][p["indices"]]["count"] // 3 for p in mesh["primitives"]), "triangles")
    print(*sorted(p.name for p in TO.iterdir()))


if __name__ == "__main__":
    main()
