#!/usr/bin/env python3
"""Writes the materials of floor `suburb` to art/materials."""
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "art/materials"


def color(text):
    return "Color(%s, 1)" % ", ".join("%.3f" % (int(text[i:i + 2], 16) / 255) for i in (1, 3, 5))


def shader(name, file, values, textures=None):
    lines = ['[gd_resource type="ShaderMaterial" format=3]', "", f'[ext_resource type="Shader" path="res://game/props/suburb/{file}.gdshader" id="1"]']
    lines += [f'[ext_resource type="Texture2D" path="res://art/textures/{path}" id="{i + 2}"]' for i, path in enumerate((textures or {}).values())]
    lines += ["", "[resource]", f'resource_name = "{name}"', 'shader = ExtResource("1")']
    lines += [f"shader_parameter/{key} = {value}" for key, value in values.items()]
    lines += [f'shader_parameter/{key} = ExtResource("{i + 2}")' for i, key in enumerate(textures or {})]
    (OUT / f"{name}.tres").write_text("\n".join(lines) + "\n")


def tiled(name, folder, tint, scale, maps=("color", "normal", "roughness"), normal=1.0, more=()):
    kinds = {"color": "albedo_texture", "normal": "normal_texture", "roughness": "roughness_texture"}
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', ""]
    lines += [f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/{m}.jpg" id="{i + 1}"]' for i, m in enumerate(maps)]
    lines += ["", "[resource]", f'resource_name = "{name}"', f"albedo_color = {color(tint)}"]
    if "normal" in maps:
        lines += ["normal_enabled = true", f"normal_scale = {normal}"]
    lines += [f'{kinds[m]} = ExtResource("{i + 1}")' for i, m in enumerate(maps)]
    lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", *([] if "roughness" in maps else ["roughness = 0.72"]), "uv1_triplanar = true", "uv1_triplanar_sharpness = 20.0", "uv1_world_triplanar = true", *more]
    (OUT / f"{name}.tres").write_text("\n".join(lines) + "\n")


shader("suburb_ground", "ground", {}, {"turf": "suburb_turf/color.jpg", "turf_normal": "suburb_turf/normal.jpg", "asphalt": "basement_asphalt/color.jpg",
    "asphalt_normal": "basement_asphalt/normal.jpg", "concrete": "basement_concrete/color.jpg"})
shader("suburb_paint_sky", "sky", {}, {"land": "suburb_sky/land.webp", "clouds": "suburb_sky/clouds.webp"})
for name, paint in {"butter": "#e6d596", "mint": "#a3cdb4", "blue": "#a9c0d9", "pink": "#e5b5aa"}.items():
    shader(f"suburb_siding_{name}", "siding", {"paint": color(paint)})
PATTERNS = {
    "wall_sprig": (0, "#efe6cf", "#8fa67c", "#c98a7d", 0.85), "wall_blue": (0, "#dbe5ea", "#8fa9bb", "#d8b15e", 0.85),
    "wall_star": (3, "#c9d6e4", "#f3edd4", "#ffffff", 0.85), "lino": (1, "#ece7d8", "#c9d3c4", "#8c8f86", 0.35),
    "tile": (4, "#dfe9e4", "#b9beb8", "#6fa79a", 0.25), "tile_floor": (1, "#eef0ec", "#7f9c95", "#8c8f86", 0.3),
    "carpet": (5, "#cdb48e", "#94785a", "#ffffff", 0.98), "carpet_up": (5, "#a9bba9", "#73877a", "#ffffff", 0.98), "wall": (6, "#efe7d4", "#ffffff", "#ffffff", 0.9), "wall_hall": (6, "#e6e2da", "#ffffff", "#ffffff", 0.9),
    "ceiling": (6, "#f6f3ea", "#ffffff", "#ffffff", 0.9),
    "beadboard": (2, "#eef0ea", "#ffffff", "#ffffff", 0.6),
}
for name, (kind, ground, figure, accent, rough) in PATTERNS.items():
    shader(f"suburb_{name}", "pattern", {"kind": kind, "ground": color(ground), "figure": color(figure), "accent": color(accent), "roughness": rough})
tiled("suburb_shingle", "suburb_shingle", "#8f8c96", 0.45, normal=1.2)
tiled("suburb_concrete", "basement_concrete", "#c9c5bb", 0.5, normal=0.6)
tiled("suburb_deck", "wood", "#b7b2a6", 0.6, maps=("color", "normal"), normal=0.5)
tiled("suburb_ply", "wood", "#e2c79a", 0.35, maps=("color", "normal"), normal=0.3)
tiled("suburb_stud", "wood", "#efd6a6", 0.8, maps=("color", "normal"), normal=0.5)
tiled("suburb_oak", "wood", "#c69a62", 0.7, maps=("color", "normal"), normal=0.5)


def drawn_on(name, folder, light, scale, normal, rough):
    """A texture laid by the model's own map and multiplied by the color of its points, for tools/suburb/models."""
    (OUT / f"{name}.tres").write_text(f'''[gd_resource type="StandardMaterial3D" format=3]

[ext_resource type="Texture2D" path="res://art/textures/{folder}/color.jpg" id="1"]
[ext_resource type="Texture2D" path="res://art/textures/{folder}/normal.jpg" id="2"]

[resource]
resource_name = "{name}"
vertex_color_use_as_albedo = true
albedo_color = Color({light}, {light}, {light}, 1)
albedo_texture = ExtResource("1")
normal_enabled = true
normal_scale = {normal}
normal_texture = ExtResource("2")
roughness = {rough}
uv1_scale = Vector3({scale}, {scale}, {scale})
''')


drawn_on("suburb_wood", "wood", 0.95, 1.4, 0.5, 0.5)
drawn_on("suburb_fabric", "fabric", 2.4, 2.2, 0.9, 0.95)
