#!/usr/bin/env python3
"""Draws the surfaces of the moon base's inside and writes its materials.

  python3 tools/moon/shell.py && tools/assets/compress.py art/textures/moon_shell

  art/textures/moon_shell/grain.png    Four plain patterns for the shaders: orange peel, clouds, scuffs and streaks
  .../wear.png                         Where three years of boots have gone, over the whole plan
  .../<finish>_normal.png, _rough.png, _color.jpg   Enamel, metal, vinyl and canvas for things
  art/materials/moon_*.tres            Walls, floors and ceilings (the shaders beside them), and the finishes

The shaders find their room by where they are, so nothing needs its own copy. The rooms are also in
moon_base.py, and ROOMS in moon_shell.gdshaderinc must match.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moon_shell"
MATERIALS = ROOT / "art/materials"
N = 512
rng = np.random.default_rng(69)


def noise(low, high, stretch=(1, 1), n=N):
    """Tiling noise with waves from `low` to `high` to a tile, from 0 to 1."""
    fy, fx = np.meshgrid(np.fft.fftfreq(n) * n * stretch[1], np.fft.fftfreq(n) * n * stretch[0], indexing="ij")
    f = np.hypot(fx, fy)
    band = np.exp(-(f / high) ** 2) * (1 - np.exp(-(f / low) ** 2)) / np.maximum(f, 1) ** 0.8
    made = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * band).real
    made = (made - made.mean()) / made.std()
    return np.clip(made / 5 + 0.5, 0, 1)


def scratches(count, long, wide=1, n=N, spread=np.pi):
    """Fine lines in every direction, tiling."""
    big = Image.new("L", (n * 3, n * 3))
    pen = ImageDraw.Draw(big)
    for _ in range(count):
        x, y = rng.uniform(0, n, 2)
        a, l, c = rng.uniform(-spread / 2, spread / 2), rng.uniform(0.2, 1) * long, int(rng.uniform(60, 255))
        for i in range(3):
            for j in range(3):
                pen.line([x + i * n, y + j * n, x + i * n + np.cos(a) * l, y + j * n + np.sin(a) * l], fill=c, width=wide)
    return np.asarray(big.filter(ImageFilter.GaussianBlur(0.6)).crop((n, n, 2 * n, 2 * n))) / 255.0


def normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def save(name, picture, **k):
    made = Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8))
    made.save(OUT / name, **k)


def textures():
    OUT.mkdir(parents=True, exist_ok=True)
    peel, cloud = noise(24, 80), noise(1, 7)
    scuff = scratches(260, 70)
    streak = noise(3, 60, (3.5, 0.6))
    save("grain.png", np.dstack([peel, cloud, scuff, streak]))

    smudge = np.clip((noise(1.5, 12) - 0.52) * 4, 0, 1)
    fine = scratches(420, 40)
    chips = np.clip((noise(8, 40) - 0.83) * 20, 0, 1)
    save("enamel_normal.png", normal(peel * 0.5 + noise(2, 6) * 2.0 - fine * 0.12 - chips * 0.4, 1.6))
    save("enamel_rough.png", np.clip(0.80 + smudge * 0.22 + fine * 0.2 - peel * 0.08, 0, 1)) # Times the material's own
    save("enamel_color.jpg", np.dstack([np.clip(1 - smudge * f - fine * 0.035 - chips * 0.05, 0, 1) for f in (0.018, 0.022, 0.034)]), quality=88)
    brushed = noise(10, 240, (0.05, 1))
    save("metal_normal.png", normal(brushed * 0.35 + noise(1.5, 5) * 1.6 - fine * 0.15, 1.6))
    save("metal_rough.png", np.clip(0.62 + brushed * 0.3 + smudge * 0.25 + fine * 0.1, 0, 1))
    save("metal_color.jpg", np.dstack([np.clip(0.86 + brushed * 0.18 - smudge * f + fine * 0.08, 0, 1) for f in (0.07, 0.07, 0.08)]), quality=88)
    pores = np.abs(noise(14, 60) - 0.5) # Creases between pebbles
    leather = 1 - np.exp(-(pores / 0.05) ** 2)
    save("vinyl_normal.png", normal(leather * 0.7 + noise(2, 7) * 1.2, 1.4))
    save("vinyl_rough.png", np.clip(0.95 - leather * 0.2 + smudge * 0.1, 0, 1))
    y, x = np.mgrid[0:N, 0:N] * (2 * np.pi * 64 / N)
    weave = np.where((np.floor(x / np.pi) + np.floor(y / np.pi)) % 2 == 0, np.abs(np.sin(x)), np.abs(np.sin(y)))
    save("canvas_normal.png", normal(weave * 0.8 + noise(2, 9) * 2.5, 1.3))
    save("canvas_color.jpg", np.dstack([np.clip(0.82 + weave * 0.18 - smudge * 0.03, 0, 1)] * 3), quality=85)


# The plan: x -18.3 to 18.3 and z -12.3 to 10.8, 25 dots a meter.
WEST, NORTH_END, WIDE, DEEP, DOTS = -18.3, -12.3, 36.6, 23.1, 24
LANES = [ # Where people walk: points on the plan, and how worn
    ([(0, 1.3), (0, 10.5)], 1.0), ([(-5, 1.5), (-5, -4.6)], 0.9), ([(5, 1.5), (5, -4.6)], 0.9), ([(0, 2.4), (-3.4, 2.6), (-5, 2.0)], 0.8), ([(0, 2.4), (3.4, 2.6), (5, 2.0)], 0.8),
    ([(-5, 0.1), (-7.5, 0.3), (-12, 0.6), (-15.6, 1.2), (-16.6, 2.6), (-16.6, 5.4)], 0.95), ([(-12, 0.6), (-12, -2.2)], 0.8), ([(-5, -2.4), (-8, -2.6), (-12, -3.0), (-16, -5.5)], 0.75), ([(-8, -2.7), (-9.5, -6.0), (-9.6, -8.6), (-14.8, -8.7)], 0.7),
    ([(5, 0.1), (8, 0.6), (14.5, 0.8), (15.2, 2.0)], 0.9), ([(9, 0.6), (9, -2.4)], 0.8), ([(15, 0.8), (15, -3.0)], 0.8), ([(8, 0.6), (8.2, 4.8), (14.8, 5.0)], 0.7), ([(5, -2.4), (7.6, -2.6), (10.6, -3.0), (10.8, -6.0), (13.4, -6)], 0.9), ([(7.6, -2.6), (7.5, -9.6), (10.6, -9.6), (10.7, -6)], 0.9),
    ([(-5, -4.6), (-4.2, -6.4), (-3.4, -10.4), (3.9, -10.4), (4.2, -6.4), (5, -4.6)], 0.85), ([(-3.4, -5.6), (3.9, -5.6)], 0.6), ([(13.4, -6), (13.6, -3.6), (16.4, -3.6), (16.7, -8.4), (13.6, -8.6), (13.4, -6)], 0.6),
]


def wear():
    size = (round(WIDE * DOTS), round(DEEP * DOTS))
    total = np.zeros(size[::-1])
    for path, how in LANES:
        layer = Image.new("L", size)
        ImageDraw.Draw(layer).line([((x - WEST) * DOTS, (z - NORTH_END) * DOTS) for x, z in path], fill=255, width=round(0.75 * DOTS), joint="curve")
        total = np.maximum(total, np.asarray(layer.filter(ImageFilter.GaussianBlur(0.22 * DOTS))) / 255.0 * how)
    dust = Image.new("L", size) # Gray dust from outside, thickest in the airlock
    pen = ImageDraw.Draw(dust)
    pen.rectangle([(-1.6 - WEST) * DOTS, (7.1 - NORTH_END) * DOTS, (1.6 - WEST) * DOTS, (10.6 - NORTH_END) * DOTS], fill=255)
    pen.ellipse([(-1.3 - WEST) * DOTS, (5.0 - NORTH_END) * DOTS, (1.3 - WEST) * DOTS, (7.6 - NORTH_END) * DOTS], fill=170)
    pen.ellipse([(1.4 - WEST) * DOTS, (6.0 - NORTH_END) * DOTS, (3.4 - WEST) * DOTS, (7.0 - NORTH_END) * DOTS], fill=120)
    dusty = np.asarray(dust.filter(ImageFilter.GaussianBlur(0.35 * DOTS))) / 255.0
    made = np.dstack([total, dusty, np.zeros_like(total)])
    Image.fromarray((np.clip(made, 0, 1) * 255).astype(np.uint8)).save(OUT / "wear.png")


# --- Materials

def color(hexed):
    return "Color(%s, 1)" % ", ".join("%.3f" % (int(hexed[i:i + 2], 16) / 255) for i in (1, 3, 5))


def finish(name, tone, kind, rough, metal=0.0, bumps=0.6, tile=0.55, points=False, picture=True):
    """A finish for things, laid by where on the thing it is. `points` takes the color from the mesh's points too."""
    files = [f"{kind}_color.jpg"] * picture + [f"{kind}_normal.png"] + ([f"{kind}_rough.png"] if (OUT / f"{kind}_rough.png").exists() else [])
    head = "\n".join(f'[ext_resource type="Texture2D" path="res://art/textures/moon_shell/{f}" id="{i + 1}"]' for i, f in enumerate(files))
    ids = {f.split("_")[1].split(".")[0]: i + 1 for i, f in enumerate(files)}
    lines = [f'resource_name = "{name}"', f"albedo_color = {color(tone)}"]
    if points:
        lines.append("vertex_color_use_as_albedo = true")
    if "color" in ids:
        lines.append(f'albedo_texture = ExtResource("{ids["color"]}")')
    lines += [f"metallic = {metal}", f"roughness = {rough}"]
    if "rough" in ids:
        lines += [f'roughness_texture = ExtResource("{ids["rough"]}")', "roughness_texture_channel = 0"]
    lines += ["normal_enabled = true", f"normal_scale = {bumps}", f'normal_texture = ExtResource("{ids["normal"]}")']
    s = round(1 / tile, 3)
    lines += [f"uv1_scale = Vector3({s}, {s}, {s})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 6.0"]
    (MATERIALS / f"{name}.tres").write_text(f"[gd_resource type=\"StandardMaterial3D\" format=3]\n\n{head}\n\n[resource]\n" + "\n".join(lines) + "\n")


def surface(name, shader, pictures=(), **values):
    every = {"grain": "moon_shell/grain.png", "wear": "moon_shell/wear.png", **dict(pictures)}
    head = [f'[ext_resource type="Shader" path="res://art/materials/{shader}.gdshader" id="s"]'] + [f'[ext_resource type="Texture2D" path="res://art/textures/{p}" id="{k}"]' for k, p in every.items()]
    lines = [f'resource_name = "{name}"', 'shader = ExtResource("s")'] + [f'shader_parameter/{k} = ExtResource("{k}")' for k in every] + [f"shader_parameter/{k} = {v}" for k, v in values.items()]
    (MATERIALS / f"{name}.tres").write_text("[gd_resource type=\"ShaderMaterial\" format=3]\n\n" + "\n".join(head) + "\n\n[resource]\n" + "\n".join(lines) + "\n")


def materials():
    surface("moon_wall", "moon_wall", {"walnut": "bowling_walnut/color.jpg"})
    surface("moon_ceiling", "moon_ceiling")
    surface("moon_cove", "moon_cove")
    surface("moon_tile", "moon_floor", kind=0)
    surface("moon_deck", "moon_floor", {"relief": "basement_plate/normal.jpg"}, kind=1)
    surface("moon_carpet", "moon_floor", {"relief": "carpet/normal.jpg"}, kind=2)
    surface("moon_cork", "moon_floor", {"picture": "school_cork/color.jpg"}, kind=3)
    surface("moon_rubber_floor", "moon_floor", kind=4)
    surface("moon_grating", "moon_floor", kind=5)
    # Things. "moon_enamel", "moon_metal", "moon_vinyl" and "moon_canvas" take a color in the sculpting kit: "moon_enamel #dfe2dc".
    for kind, rough, metal, bumps, tile in (("enamel", 0.5, 0.0, 0.16, 0.6), ("metal", 0.50, 0.55, 0.3, 0.4), ("vinyl", 0.62, 0.0, 0.8, 0.22), ("canvas", 0.95, 0.0, 0.8, 0.12)):
        finish(f"moon_{kind}", "#ffffff", kind, rough, metal, bumps, tile, points=True, picture=kind != "vinyl")
    for name, tone in (("white", "#dfe2dc"), ("panel", "#e9ebe5"), ("sage", "#8fa392"), ("dark", "#4f6256"), ("orange", "#d2571e"), ("black", "#1b1d1e")):
        finish(f"moon_enamel_{name}", tone, "enamel", 0.5 if name != "black" else 0.6, 0.0, 0.16, 0.6)
    finish("moon_aluminum", "#c4c9cb", "metal", 0.52, 0.55, 0.3, 0.4)
    finish("moon_steel", "#8f969a", "metal", 0.55, 0.55, 0.35, 0.4)
    finish("moon_brass", "#b8955a", "metal", 0.5, 0.8, 0.5, 0.4)
    finish("moon_gasket", "#1c1e1e", "vinyl", 0.9, 0.0, 0.5, 0.2, picture=False)
    finish("moon_seat_orange", "#c4521f", "vinyl", 0.62, 0.0, 0.8, 0.22, picture=False)
    finish("moon_blanket", "#d9d6c8", "canvas", 0.95, 0.0, 0.8, 0.12)


if __name__ == "__main__":
    textures()
    wear()
    materials()
