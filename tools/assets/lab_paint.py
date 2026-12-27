#!/usr/bin/env python3
"""Paints the secret lab's plain finishes: enamel on steel, brushed metal and black crackle.

  python3 tools/assets/lab_paint.py

Writes art/textures/lab_paint/ and the materials art/materials/lab_*.tres that use it. Each picture is gray and
repeats, so one of them serves every color. A material without `model` in its name lies by itself on any shape.
`lab_model_*` are for models from tools/blender/kit.py: those take their color from the points of the mesh.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_paint"
SIZE = 1024
rng = np.random.default_rng(51)


def cloud(*blur):
    """Soft noise between -1 and 1 that repeats."""
    made = gaussian_filter(rng.standard_normal((SIZE, SIZE)), blur if len(blur) > 1 else blur[0], mode="wrap")
    return np.clip(made / made.std() / 2.5, -1, 1)


def strokes(count, length, width, lean=np.pi, soft=0.6):
    """Thin marks that run over the edges, from 0 to 1."""
    sheet = Image.new("L", (SIZE * 3, SIZE * 3))
    pen = ImageDraw.Draw(sheet)
    for _ in range(count):
        x, y = rng.uniform(0, SIZE, 2)
        way, far = rng.uniform(-lean / 2, lean / 2), length * rng.uniform(0.3, 1)
        bend = rng.uniform(-0.15, 0.15)
        points = [(x + far * t * np.cos(way + bend * t), y + far * t * np.sin(way + bend * t)) for t in np.linspace(0, 1, 6)]
        for i in range(3):
            for j in range(3):
                pen.line([(a + i * SIZE, b + j * SIZE) for a, b in points], fill=int(rng.uniform(90, 255)), width=width)
    made = np.asarray(sheet, float)[SIZE:SIZE * 2, SIZE:SIZE * 2] / 255
    return gaussian_filter(made, soft, mode="wrap")


def chips(share, blur, grain):
    """Small ragged spots where the paint is gone, from 0 to 1."""
    field = cloud(blur) + grain * cloud(2)
    return np.clip((field - np.quantile(field, 1 - share)) * 14, 0, 1)


def normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    return (n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5) * 255


def save(name, gray, height, strength):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(gray * 255, 0, 255).astype(np.uint8)).convert("RGB").save(OUT / f"{name}_color.jpg", quality=90)
    Image.fromarray(np.clip(normal(height, strength), 0, 255).astype(np.uint8)).save(OUT / f"{name}_normal.jpg", quality=92)


def enamel():
    """Paint sprayed on steel and wiped for ten years: orange peel, faint runs, rubbed patches, a few scratches and chips."""
    chipped = chips(0.0005, 5, 0.3)
    scratch = strokes(46, 150, 1)
    scuffs = gaussian_filter(strokes(90, 70, 3, lean=0.7), 2.5, mode="wrap")
    gray = 0.955 + 0.022 * cloud(90) + 0.014 * cloud(26) + 0.012 * cloud(60, 7) - 0.10 * scuffs - 0.13 * scratch
    gray = gray * (1 - 0.3 * chipped)
    height = 0.5 * cloud(4) + 0.5 * cloud(70) * 6 - 1.6 * scratch - 3.0 * gaussian_filter(chipped, 1, mode="wrap")
    save("enamel", gray, height, 0.11)


def brushed():
    """Metal drawn through a sander: fine lines along x, with a few stains."""
    lines = 0.6 * cloud(0.7, 60) + 0.4 * cloud(1.6, 160)
    scratch = strokes(40, 120, 1)
    gray = 0.88 + 0.075 * lines + 0.05 * cloud(70) - 0.05 * chips(0.02, 14, 0.2) + 0.08 * scratch
    save("brushed", gray, lines + 0.8 * scratch, 0.10)


def crackle():
    """Black paint baked until it wrinkled, as on instrument cases."""
    a, b = cloud(3.2), cloud(3.2)
    ridges = 1 - np.minimum(np.abs(a), np.abs(b)) * 3.2
    ridges = gaussian_filter(np.clip(ridges, 0, 1), 0.8, mode="wrap")
    rub = np.clip(cloud(80) - 0.1, 0, 1)
    save("crackle", 0.80 + 0.16 * ridges * (0.6 + rub) + 0.05 * cloud(50), ridges, 0.55)


def material(name, picture, rough, metal=0.0, color=None, bump=1.6, scale=1.0):
    """`color` is None for a model's, whose points hold it."""
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', "",
             f'[ext_resource type="Texture2D" path="res://art/textures/lab_paint/{picture}_color.jpg" id="1"]',
             f'[ext_resource type="Texture2D" path="res://art/textures/lab_paint/{picture}_normal.jpg" id="2"]', "",
             "[resource]", f'resource_name = "{name}"']
    if color is None:
        lines.append("vertex_color_use_as_albedo = true")
    else:
        lines.append("albedo_color = Color(%.4g, %.4g, %.4g, 1)" % tuple(int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)))
    lines += ['albedo_texture = ExtResource("1")', f"metallic = {metal}", f"roughness = {rough}", "normal_enabled = true",
              f"normal_scale = {bump}", 'normal_texture = ExtResource("2")', f"uv1_scale = Vector3({scale}, {scale}, {scale})"]
    if color is not None:
        lines += ["uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0"]
    (ROOT / f"art/materials/{name}.tres").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    enamel()
    brushed()
    crackle()
    material("lab_ivory", "enamel", 0.45, color="#e8e3d1")
    material("lab_sand", "enamel", 0.42, color="#bda880")
    material("lab_door", "enamel", 0.45, color="#aaa38d")
    material("lab_stone", "enamel", 0.5, color="#94928a")
    material("lab_aluminum", "brushed", 0.36, 0.85, "#c8cbcc")
    material("lab_steel", "brushed", 0.42, 0.8, "#8c9193")
    material("lab_black", "crackle", 0.6, color="#2e3032", scale=3.0)
    material("lab_model_enamel", "enamel", 0.42)
    material("lab_model_steel", "brushed", 0.38, 0.85)
    material("lab_model_crackle", "crackle", 0.6, scale=3.0)
