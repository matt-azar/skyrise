#!/usr/bin/env python3
"""Writes the Moby Dick floor's shared materials, art/materials/moby_*.tres.

  tools/assets/moby.py

Their textures come from Poly Haven through tools/assets/get.py. A texture is fixed to the world,
so on anything that moves it would slide: use the same name with _loose there.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2] / "art/materials"
# Name, texture, tiles per meter, tint
MATERIALS = [
    ("moby_deck", "moby_deck", 0.5, (0.72, 0.72, 0.72)), # Holystoned pine: decks, masts, boats' floors
    ("moby_hull", "moby_timber", 0.4, (0.2, 0.2, 0.21)), # Tarred planks outside the ship, iron-dark
    ("moby_timber", "moby_timber", 0.45, (1.0, 0.93, 0.85)), # Oak planks inside the ship, along X on floors
    ("moby_wharf", "moby_timber", 0.4, (0.85, 0.92, 1.0)), # Planks bleached by salt: the wharf and stairs
    ("moby_beam", "moby_timber", 0.8, (0.5, 0.42, 0.35)), # Beams, posts and furniture
    ("moby_board", "moby_board", 0.5, (1.05, 0.98, 0.9)), # Upright boards: the inn, the chowder house
    ("moby_siding", "moby_siding", 0.5, (1.3, 1.55, 1.75)), # Gray weathered siding on house fronts
    ("moby_white", "moby_white", 0.5, (0.86, 0.83, 0.73)), # White paneling: the chapel, Ahab's cabin
    ("moby_cobble", "moby_cobble", 0.45, (0.55, 0.58, 0.62)), # The town's street
    ("moby_snow", "moby_snow", 0.4, (0.85, 0.9, 1.0)),
    ("moby_plaster", "moby_plaster", 0.4, (0.9, 0.87, 0.8)), # Old whitewash
    ("moby_brick", "deep_brick", 0.5, (0.8, 0.76, 0.76)), # Hearths, the try-works, the forge
    ("moby_sand", "moby_sand", 0.35, (1.5, 1.65, 1.8)), # The sea floor
    ("moby_rock", "moby_rock", 0.35, (1.2, 1.3, 1.4)),
    ("moby_canvas", "moby_canvas", 0.8, (0.86, 0.8, 0.68)), # Sails, hammocks, bedding
]
for name, texture, scale, tint in MATERIALS:
    for loose in (False, True):
        id = name + ("_loose" if loose else "")
        (ROOT / f"{id}.tres").write_text(f"""[gd_resource type="StandardMaterial3D" format=3]

[ext_resource type="Texture2D" path="res://art/textures/{texture}/color.jpg" id="1"]
[ext_resource type="Texture2D" path="res://art/textures/{texture}/normal.jpg" id="2"]
[ext_resource type="Texture2D" path="res://art/textures/{texture}/arm.jpg" id="3"]

[resource]
resource_name = "{id}"
albedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)
albedo_texture = ExtResource("1")
roughness_texture = ExtResource("3")
roughness_texture_channel = 1
normal_enabled = true
normal_texture = ExtResource("2")
uv1_scale = Vector3({scale}, {scale}, {scale})
uv1_triplanar = true
uv1_triplanar_sharpness = 8.0
uv1_world_triplanar = {str(not loose).lower()}
""")
