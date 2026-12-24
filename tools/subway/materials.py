#!/usr/bin/env python3
"""Writes the abandoned subway's materials to art/materials/. Change them here."""
from pathlib import Path

R = Path(__file__).resolve().parents[2]


def write(name, folder, color, scale, world=True, rough=None, bump=1.0, rough_part="roughness", metal=0.0, channel=0):
    parts = [f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/{p}.jpg" id="{i}"]' for i, p in ((1, "color"), (2, "normal"))]
    lines = ["[resource]", f'resource_name = "{name}"', f"albedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)", 'albedo_texture = ExtResource("1")']
    if rough is None:
        parts.append(f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/{rough_part}.jpg" id="3"]')
        lines += ['roughness_texture = ExtResource("3")', f"roughness_texture_channel = {channel}"]
    else:
        lines.append(f"roughness = {rough}")
    if metal:
        lines.append(f"metallic = {metal}")
    lines += ["normal_enabled = true", f"normal_scale = {bump}", 'normal_texture = ExtResource("2")',
              f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0"]
    if world:
        lines.append("uv1_world_triplanar = true")
    (R / f"art/materials/{name}.tres").write_text("\n".join(['[gd_resource type="StandardMaterial3D" format=3]', "", *parts, "", *lines]) + "\n")


TILE = 1 / 1.2
write("subway_cream", "subway_tile", (0.93, 0.86, 0.7), TILE)
write("subway_oxblood", "subway_tile", (0.3, 0.06, 0.055), TILE)
write("subway_grimy", "subway_tile", (0.42, 0.39, 0.33), TILE)
write("subway_vault", "subway_vault", (0.92, 0.84, 0.67), TILE)
write("subway_hex", "subway_hex", (0.86, 0.83, 0.76), 1 / 0.8)
write("subway_platform", "basement_concrete", (0.5, 0.47, 0.42), 0.4, bump=1.2)
write("subway_brick", "basement_brick", (0.5, 0.4, 0.34), 0.6)
write("subway_ballast", "greenhouse_gravel", (0.32, 0.29, 0.26), 0.55, bump=1.3)
write("subway_cobble", "subway_cobble", (0.62, 0.6, 0.58), 0.4, rough_part="arm", channel=1)
write("subway_planks", "subway_planks", (0.6, 0.5, 0.42), 0.5, rough_part="arm", channel=1)
write("subway_oak", "wood", (0.5, 0.3, 0.15), 0.9, rough=0.36, bump=0.6)
# On things that move, so the pattern must move with them.
write("subway_rattan", "subway_rattan", (0.95, 0.85, 0.62), 1 / 0.3, world=False)
write("subway_varnish", "wood", (0.42, 0.17, 0.08), 1.2, world=False, rough=0.24, bump=0.5)
write("subway_slats", "subway_planks", (0.5, 0.36, 0.26), 0.8, world=False, rough_part="arm", channel=1)
