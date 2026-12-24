#!/usr/bin/env python3
"""Draws Cloud Pier's painted boards, striped canvas and starry ceiling into art/textures/ and art/materials/.

  tools/assets/pier.py && tools/assets/compress.py art/textures/pier_beadboard ... after an import
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2] / "art"
SIZE = 1024
rng = np.random.default_rng(35)
Y, X = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def noise(across, down):
    """Soft noise that repeats, with this many cells each way."""
    small = np.tile((rng.random((down, across)) * 255).astype(np.uint8), (3, 3))
    big = np.asarray(Image.fromarray(small).resize((SIZE * 3, SIZE * 3), Image.BICUBIC), np.float32) / 255
    return big[SIZE:2 * SIZE, SIZE:2 * SIZE]


def save(name, color, height=None, depth=3.0):
    folder = ROOT / "textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    pictures = {"color": color}
    if height is not None:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth
        dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
        n = np.stack([-dx, dy, np.ones_like(dx)], -1)
        pictures["normal"] = n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5
    for id, picture in pictures.items():
        Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save(folder / f"{id}.jpg", quality=86)


def material(name, texture, scale, tint=(1, 1, 1), rough=0.7, normal=True, fixed=True):
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', "",
             f'[ext_resource type="Texture2D" path="res://art/textures/{texture}/color.jpg" id="1"]']
    if normal:
        lines.append(f'[ext_resource type="Texture2D" path="res://art/textures/{texture}/normal.jpg" id="2"]')
    lines += ["", "[resource]", f'resource_name = "{name}"', "albedo_color = Color(%s, %s, %s, 1)" % tint,
              'albedo_texture = ExtResource("1")', f"roughness = {rough}"]
    if normal:
        lines += ["normal_enabled = true", 'normal_texture = ExtResource("2")']
    lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0",
              f"uv1_world_triplanar = {str(fixed).lower()}"]
    (ROOT / "materials" / f"{name}.tres").write_text("\n".join(lines) + "\n")


# Narrow upright boards with a bead between them, 2 m across. The paint has come off in
# flakes down to gray wood, and rain has run down it.
COUNT = 20
place = np.minimum((X * COUNT).astype(int), COUNT - 1)
at = (X * COUNT) % 1
groove = np.exp(-((at - 0.04) / 0.03) ** 2) + np.exp(-((at - 0.14) / 0.03) ** 2)
grain = noise(300, 9) * 0.6 + noise(420, 24) * 0.4
own = rng.random(COUNT)[place] # Some boards have fared worse.
flakes = noise(9, 7) * 0.4 + noise(34, 15) * 0.33 + noise(130, 34) * 0.27 + own * 0.12
bare = np.clip((flakes - 0.65) * 26, 0, 1)
lip = np.clip((flakes - 0.61) * 26, 0, 1) - bare # Lifted paint around each flake.
streaks = np.clip(noise(70, 3) * 0.6 + noise(24, 2) * 0.4 - 0.5, 0, 1) * 1.5
board = 0.94 + 0.06 * own
paint = np.repeat((board * (0.93 + 0.08 * grain) * (1 - 0.45 * np.clip(groove, 0, 1)) + 0.05 * lip)[..., None], 3, -1)
paint *= 1 - streaks[..., None] * (1 - rgb("8f7452"))
wood = rgb("958a7b") * (0.7 + 0.45 * grain[..., None]) * (1 - 0.5 * np.clip(groove, 0, 1))[..., None]
save("pier_beadboard", paint * (1 - bare[..., None]) + wood * bare[..., None], -groove - 0.35 * bare + 0.2 * lip + 0.1 * grain, 2.5)
for name, tint in {"cream": (0.93, 0.85, 0.69), "teal": (0.33, 0.58, 0.55), "coral": (0.82, 0.38, 0.31), "butter": (0.93, 0.74, 0.42), "navy": (0.2, 0.27, 0.42)}.items():
    material(f"pier_wall_{name}", "pier_beadboard", 0.5, tint, 0.72)

# Boardwalk planks, bleached gray by the weather and stained.
deck = np.asarray(Image.open(ROOT / "textures/greenhouse_deck/color.jpg").convert("RGB").resize((SIZE, SIZE)), np.float32) / 255
light = deck.mean(-1, keepdims=True)
light = light / light.mean()
stain = np.clip((noise(5, 5) * 0.6 + noise(19, 19) * 0.4 - 0.52) * 4, 0, 1)[..., None]
bleached = rgb("9c8c78") * light ** 1.1 * 0.75 + deck * 0.3
save("pier_boards", bleached * (1 - 0.2 * stain))
(ROOT / "textures/pier_boards/normal.jpg").write_bytes((ROOT / "textures/greenhouse_deck/normal.jpg").read_bytes())

# Rust over what is left of cream paint, for ironwork.
eaten = np.clip((noise(8, 8) * 0.45 + noise(40, 40) * 0.35 + noise(150, 150) * 0.2 - 0.55) * 12, 0, 1)[..., None]
rust = (rgb("6e3a22") * (1 - noise(30, 30)[..., None]) + rgb("a35a2c") * noise(30, 30)[..., None]) * (0.75 + 0.4 * noise(200, 200)[..., None])
save("pier_rust", rgb("e6e0d2") * (0.92 + 0.08 * noise(20, 20)[..., None]) * (1 - eaten) + rust * eaten, eaten[..., 0] * -0.4, 2.0)
for name, tint in {"cream": (0.93, 0.85, 0.69), "teal": (0.33, 0.58, 0.55), "coral": (0.82, 0.38, 0.31), "iron": (0.45, 0.45, 0.47)}.items():
    material(f"pier_iron_{name}", "pier_rust", 0.8, tint, 0.68)
    material(f"pier_car_{name}", "pier_rust", 1.1, tint, 0.62, fixed=False) # For parts that move, or the rust would slide over them.

# Sun-bleached awning canvas, four stripes to the meter.
weave = 0.96 + 0.04 * np.sin(X * 2 * np.pi * 256) * np.sin(Y * 2 * np.pi * 256)
faded = (0.8 + 0.2 * noise(6, 6)) * (1 - 0.28 * np.clip((noise(11, 5) - 0.5) * 2, 0, 1)) # Bleached, and stained by rain
stripe = np.clip((np.abs(((X * 4) % 1) - 0.5) - 0.25) * 120 + 0.5, 0, 1)[..., None]
for name, code in {"red": "b8392f", "teal": "2c7873", "navy": "24365e"}.items():
    save(f"pier_canvas_{name}", ((rgb(code) * 0.88 + 0.07) * (1 - stripe) + rgb("f0e4c8") * stripe) * (weave * faded)[..., None])
    material(f"pier_canvas_{name}", f"pier_canvas_{name}", 1.0, rough=0.92, normal=False)

# A night sky painted on the ceiling: gold stars by hand, 4 m across.
sky = rgb("1c2f58") * (0.82 + 0.3 * noise(5, 5) + 0.1 * noise(60, 60))[..., None]
ring = noise(4, 4) * 0.7 + noise(13, 13) * 0.3 # Leaks dry with a brown edge, and plaster shows where the paint let go.
sky = sky * (1 - 0.3 * np.clip((ring - 0.56) * 9, 0, 1))[..., None] + rgb("5a4630") * 0.16 * np.exp(-((ring - 0.57) / 0.016) ** 2)[..., None]
layer = Image.new("L", (SIZE * 2, SIZE * 2))
pen = ImageDraw.Draw(layer)
for i in range(46):
    x, y, r, turn = *rng.uniform(60, SIZE * 2 - 60, 2), rng.choice([9, 9, 12, 16, 30]), rng.uniform(0, 1.2)
    pen.polygon([(x + np.cos(turn + k * np.pi / 5) * r * (1 if k % 2 == 0 else 0.42), y + np.sin(turn + k * np.pi / 5) * r * (1 if k % 2 == 0 else 0.42)) for k in range(10)], fill=235)
stars = np.asarray(layer.resize((SIZE, SIZE), Image.LANCZOS), np.float32)[..., None] / 255
save("pier_sky", sky * (1 - stars) + rgb("e0b455") * stars)
gone = np.clip((noise(6, 6) * 0.5 + noise(23, 23) * 0.3 + noise(90, 90) * 0.2 - 0.71) * 26, 0, 1)[..., None]
sky = np.asarray(Image.open(ROOT / "textures/pier_sky/color.jpg"), np.float32) / 255
save("pier_sky", sky * (1 - gone) + rgb("8d8577") * (0.8 + 0.2 * noise(40, 40)[..., None]) * gone)
material("pier_sky", "pier_sky", 0.25, rough=0.95, normal=False)
material("pier_boards", "pier_boards", 0.62, rough=0.82)
material("pier_boards_dark", "pier_boards", 0.62, (0.5, 0.45, 0.45), 0.8)
