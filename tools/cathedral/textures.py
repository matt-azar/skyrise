#!/usr/bin/env python3
"""Makes the cathedral's shared stone from CC0 textures, and its materials.

  python3 tools/assets/get.py cathedral_ashlar=ph:sandstone_blocks_08 cathedral_checker=ph:floor_tiles_06 cathedral_crypt=ph:white_sandstone_blocks_02
  python3 tools/cathedral/textures.py     Turns the yellow sandstone into pale limestone, and draws plain dressed stone

Needs numpy, Pillow and scipy. The first command gives the ashlar its own color again, so run both, once.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
TEXTURES, MATERIALS = ROOT / "art/textures", ROOT / "art/materials"
LIMESTONE = np.array([0.735, 0.69, 0.615])
rng = np.random.default_rng(1391)


def fbm(size, first=4, octaves=6):
    """Noise that tiles, about 0 with a spread of 1."""
    out = np.zeros((size, size))
    for i in range(octaves):
        n = first * 2 ** i
        grid = rng.standard_normal((n, n))
        grid = np.pad(grid, 2, mode="wrap")
        big = zoom(grid, size / n, order=3)
        cut = round(2 * size / n)
        out += big[cut:cut + size, cut:cut + size] / 1.7 ** i
    return (out - out.mean()) / out.std()


def save(a, path, quality=86):
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype("uint8")).save(path, quality=quality)


def ashlar():
    path = TEXTURES / "cathedral_ashlar/color.jpg"
    a = np.asarray(Image.open(path).convert("RGB")) / 255.0
    if a[..., 2].mean() / a[..., 0].mean() > 0.78:
        return # Done already.
    light = a.mean(2)
    light = light / light.mean()
    tone = (a / light[..., None] / a.mean((0, 1)) - 1) * 0.35 + 1 # A little of each block's own color.
    stain = 1 + 0.03 * fbm(a.shape[0])[..., None]
    save(LIMESTONE * (1 + (light[..., None] - 1) * 1.35) * tone * stain, path)


def carved():
    size = 512
    cloud, grain = fbm(size, 3), rng.standard_normal((size, size))
    pits = gaussian_filter(rng.standard_normal((size, size)), 1.2, mode="wrap")
    pits = np.clip(-pits / pits.std() - 2.1, 0, 1)
    light = 1 + 0.035 * cloud + 0.018 * grain - 0.16 * pits
    warm = 1 + 0.015 * fbm(size, 2, 3)[..., None] * np.array([1, 0, -1.4])
    save(LIMESTONE * 1.03 * light[..., None] * warm, TEXTURES / "cathedral_carved/color.jpg")


def material(name, texture, scale, world=True, tint=(1, 1, 1), rough=None, normal=1.0, metal=0.0):
    folder = f"res://art/textures/{texture}"
    has = lambda file: (TEXTURES / texture / file).exists()
    maps = [("color.jpg", ["albedo_texture = ExtResource(\"{0}\")"])]
    if has("normal.jpg"):
        maps.append(("normal.jpg", ["normal_enabled = true", f"normal_scale = {normal}", "normal_texture = ExtResource(\"{0}\")"]))
    if rough is None:
        maps.append(("arm.jpg", ["roughness_texture = ExtResource(\"{0}\")", "roughness_texture_channel = 1"]) if has("arm.jpg") else ("roughness.jpg", ["roughness_texture = ExtResource(\"{0}\")"]))
    text = ["[gd_resource type=\"StandardMaterial3D\" format=3]", ""]
    text += [f'[ext_resource type="Texture2D" path="{folder}/{file}" id="{i + 1}"]' for i, (file, _) in enumerate(maps)]
    text += ["", "[resource]", f'resource_name = "{name}"', f"albedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)"]
    for i, (_, lines) in enumerate(maps):
        text += [q.format(i + 1) for q in lines]
    if rough is not None:
        text.append(f"roughness = {rough}")
    if metal:
        text.append(f"metallic = {metal}")
    text += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0", f"uv1_world_triplanar = {'true' if world else 'false'}"]
    (MATERIALS / f"{name}.tres").write_text("\n".join(text) + "\n")


ashlar()
carved()
for name, texture, scale, tint, k in (
    ("cathedral_ashlar", "cathedral_ashlar", 0.42, (1, 1, 1), {"normal": 0.8}),
    ("cathedral_carved", "cathedral_carved", 0.5, (1, 1, 1), {"rough": 0.88}),
    ("cathedral_web", "cathedral_ashlar", 0.8, (1.0, 0.985, 0.95), {"normal": 0.4}),
    ("cathedral_crypt", "cathedral_crypt", 0.5, (0.78, 0.76, 0.73), {}),
    ("cathedral_checker", "cathedral_checker", 0.42, (0.86, 0.85, 0.84), {}),
    ("cathedral_flags", "cathedral_ashlar", 0.6, (0.62, 0.63, 0.65), {"normal": 1.0}),
    ("cathedral_oak", "moby_timber", 0.6, (1.0, 0.72, 0.5), {}),
    ("cathedral_boards", "moby_timber", 0.45, (1.0, 0.86, 0.7), {}),
    ("cathedral_plaster", "plaster", 0.5, (0.93, 0.9, 0.83), {}),
    ("cathedral_cobalt", "velvet", 1.4, (0.05, 0.1, 0.34), {"rough": 0.9}),
):
    if not (TEXTURES / texture / "color.jpg").exists():
        print("no texture", texture)
        continue
    material(name, texture, scale, tint=tint, **k)
    if name in ("cathedral_carved", "cathedral_oak", "cathedral_cobalt", "cathedral_ashlar"):
        material(name + "_loose", texture, scale * 1.3, world=False, tint=tint, **k)
