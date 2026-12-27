#!/usr/bin/env python3
"""Fits the scans of the cloister and the sacristy to their places, after tools/assets/find_model.py has fetched them.

  python3 tools/cathedral/cloister_finds.py

Our Lady stands in a garden, so her wood becomes weathered limestone. The chasuble's picture becomes a map:
red is how light the cloth is and green is where the gold bands and cross lie, and
game/props/cathedral/cloister_vestment.gdshader gives it the color of the day. Pictures sharper than anyone
can see are made smaller. Run it once after fetching: it works on what find_model.py wrote.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

MODELS = Path(__file__).resolve().parents[2] / "art/models"


def folder(name): return MODELS / f"cathedral_cloister_{name}"


def shrink(name, picture, size, quality=84):
    path = folder(name) / picture
    image = Image.open(path)
    if image.width > size:
        image.convert("RGB").resize((size, size), Image.LANCZOS).save(path, quality=quality)


def arrays(name):
    """The points, texture places and triangles of a model with one mesh of one finish."""
    path = folder(name) / f"cathedral_cloister_{name}.gltf"
    data = json.loads(path.read_text())
    raw = (path.parent / data["buffers"][0]["uri"]).read_bytes()
    def read(i):
        a = data["accessors"][i]
        v = data["bufferViews"][a["bufferView"]]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(raw, kind, a["count"] * wide, start).reshape(-1, wide)
    p = data["meshes"][0]["primitives"][0]
    return read(p["attributes"]["POSITION"]), read(p["attributes"]["NORMAL"]), read(p["attributes"]["TEXCOORD_0"]), read(p["indices"]).reshape(-1, 3)


def unfolded(name, size):
    """Where each dot of a model's picture lies on the model, and which way it faces."""
    at, normal, uv, faces = arrays(name)
    out, seen = np.zeros((size, size, 6)), np.zeros((size, size), bool)
    values = np.concatenate([at, normal], 1)
    for f in faces:
        p = uv[f] * size - 0.5
        x0, y0 = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int) + 2, size)
        x, y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        (ax, ay), (bx, by), (cx, cy) = p
        d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(d) < 1e-9:
            continue
        a = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d
        b = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d
        hit = (a > -0.02) & (b > -0.02) & (a + b < 1.02)
        out[y[hit], x[hit]] = np.stack([a, b, 1 - a - b], -1)[hit] @ values[f]
        seen[y[hit], x[hit]] = True
    return out, seen


def mary():
    path = folder("mary") / "Image_0.jpg"
    image = Image.open(path).convert("RGB")
    a = np.asarray(image, float) / 255
    light = a @ [0.3, 0.55, 0.15]
    wide = np.asarray(Image.fromarray((light * 255).astype("u1")).filter(ImageFilter.GaussianBlur(50)), float) / 255
    fine = light - wide
    at, seen = unfolded("mary", a.shape[0])
    stone = 0.60 + 0.42 * (wide - wide[seen].mean()) + 0.85 * fine
    hollow = np.clip(-fine * 5, 0, 1) # Dirt and lichen gather in the folds and on what faces up
    dice = np.random.default_rng(7)
    patch = np.asarray(Image.fromarray((dice.random((26, 26)) * 255).astype("u1")).resize(a.shape[1::-1], Image.BICUBIC), float) / 255
    color = np.clip(stone, 0.2, 0.95)[..., None] * np.array([1.0, 0.95, 0.85])
    green = np.clip(hollow * 0.5 + np.clip(at[..., 4], 0, 1) * 0.35 * (patch > 0.55) + np.clip(0.16 - at[..., 1], 0, 0.16) * 2.5, 0, 0.6)[..., None]
    color = color * (1 - green) + np.array([0.33, 0.35, 0.26]) * (0.5 + stone[..., None] * 0.6) * green
    color *= (0.92 + 0.14 * patch)[..., None]
    base = at[..., 1] < 0.125 # The museum's black stand
    color[base & seen] = (np.array([0.55, 0.52, 0.46]) * (0.85 + 0.25 * patch[..., None]))[base & seen]
    Image.fromarray((color.clip(0, 1) * 255).astype("u1")).save(path, quality=86)
    shrink("mary", "Image_1.jpg", 512); shrink("mary", "Image_1.001.jpg", 256)


def chasuble():
    path = folder("chasuble") / "Image_0.jpg"
    a = np.asarray(Image.open(path).convert("RGB"), float) / 255
    light = a @ [0.35, 0.5, 0.15]
    wide = np.asarray(Image.fromarray((light * 255).astype("u1")).filter(ImageFilter.GaussianBlur(24)), float) / 255
    at, seen = unfolded("chasuble", a.shape[0])
    inside = (light < 0.22) | ((at[..., 2] * at[..., 5] < -0.01) & (at[..., 1] < 0.93))
    cloth = np.clip(0.62 + (light - wide) * 1.9 + (wide - 0.45) * 0.35, 0.05, 1)
    cloth[inside] = 0.30 + (light - wide)[inside]
    x, y, nz = at[..., 0], at[..., 1], at[..., 5]
    # One band down the front, and a cross on the back.
    def bar(distance, half): return np.clip((half - np.abs(distance)) / 0.0015, 0, 1), np.abs(distance) / half
    band, near = bar(x, 0.052)
    arm, near2 = bar(y - 0.80, 0.052)
    arm = arm * (nz < 0) * (np.abs(x) < 0.235)
    gold = np.maximum(band, arm) * ~inside * seen
    # Its weave: a braid at both edges and small lozenges between.
    along = np.where(arm > band, x, y)
    across = np.where(arm > band, near2, near)
    crossing = (arm > 0) & (band > 0)
    weave = np.where((across > 0.80) & ~crossing, 0.58, np.where((across > 0.70) & ~crossing, 1.0, 0.80 + 0.2 * np.sign(np.cos(along * 150) + np.cos(across * 0.052 * 150 * 1.6) - 0.2)))
    cloth = cloth * (1 - gold) + weave * (0.85 + (light - wide) * 0.8) * gold
    Image.fromarray(np.stack([cloth.clip(0, 1) * 255, gold * 255, inside * 255.0], -1).astype("u1")).save(path, quality=88)
    shrink("chasuble", "Image_1.jpg", 128); shrink("chasuble", "Image_2.jpg", 512)


if __name__ == "__main__":
    mary()
    chasuble()
    for picture in ("Image_0.jpg", "Image_3.jpg"):
        shrink("crucifix", picture, 768)
    for picture in ("Image_1.jpg", "Image_2-Image_1.001.jpg", "Image_4.jpg", "Image_6-Image_4.001.jpg"):
        shrink("crucifix", picture, 256)
    shrink("crucifix", "Image_5.jpg", 512)
