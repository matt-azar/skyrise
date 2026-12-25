#!/usr/bin/env python3
"""Makes the grand library's floor, wall, carpet and stack textures, and all its shared materials.

  tools/assets/grand_library_shell.py

Writes art/textures/lib_{floor,stone,carpet,glass}/ and art/materials/lib_*.tres. Needs numpy and Pillow.
The two marbles and the plaster under them are textures already in the repository, all CC0.
"""
import csv
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
TEX = ROOT / "art/textures"
N = 1024
rng = np.random.default_rng(1911)


def load(name, size=N): return np.asarray(Image.open(TEX / name).convert("RGB").resize((size, size), Image.LANCZOS), np.float32) / 255
def grey(a): return a.mean(2, keepdims=True)
def flat(a): # Evens out broad shading and keeps the grain
    g = grey(a); return g / g.mean()


def normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength; dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(dx)], 2); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * .5 + .5


def save(folder, color, height, rough, strength=3.0):
    d = TEX / folder; d.mkdir(parents=True, exist_ok=True)
    for name, a in (("color", color), ("normal", normal(height, strength)), ("roughness", np.repeat(rough[..., None], 3, 2))):
        Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(d / f"{name}.jpg", quality=86)


def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
def mask(draw):
    im = Image.new("L", (N * 2, N * 2)); draw(ImageDraw.Draw(im)); return np.asarray(im.resize((N, N), Image.LANCZOS), np.float32) / 255


# Marble floor: large cream squares set corner to corner with small slate-blue ones. One picture is 1.6 m, two squares.
marble = flat(load("hotel_marble_cream/color.jpg")); dark = flat(load("marble_black/color.jpg")) if (TEX / "marble_black/color.jpg").exists() else marble
def cabochons(d):
    r = 210
    for x in (0, N, 2 * N):
        for y in (0, N, 2 * N): d.polygon([(x - r, y), (x, y - r), (x + r, y), (x, y + r)], fill=255)
def joints(d):
    for x in (0, N, 2 * N): d.line([(x, 0), (x, 2 * N)], fill=255, width=7); d.line([(0, x), (2 * N, x)], fill=255, width=7)
cab, line = mask(cabochons)[..., None], mask(joints)[..., None]
rim = np.clip(cab * 4 * (1 - cab), 0, 1); line = np.maximum(line * (1 - cab), rim)
quarter = np.ones((N, N, 1), np.float32)
for i in range(2):
    for j in range(2): quarter[i * 512:(i + 1) * 512, j * 512:(j + 1) * 512] = [.97, 1.02, 1.03, .96][i * 2 + j]
color = rgb("d6cbb4") * marble ** 1.3 * quarter * (1 - cab) + rgb("3a4a63") * marble ** 2.2 * cab
save("lib_floor", color * (1 - .45 * line), 1 - line[..., 0], .3 + .3 * line[..., 0] + .1 * (1 - marble[..., 0]), 1.2)

# Limestone walls in courses. One picture is 2.4 m: four courses of 0.6 m, blocks 1.2 m long.
stone = flat(load("plaster/color.jpg")); fine = flat(load("travertine/color.jpg"))
def courses(d):
    for r in range(4):
        y = r * 512; d.line([(0, y), (2 * N, y)], fill=255, width=11); d.line([(0, 2 * N), (2 * N, 2 * N)], fill=255, width=11)
        for x in (0, N, 2 * N): d.line([(x + (r % 2) * 512, y), (x + (r % 2) * 512, y + 512)], fill=255, width=11)
gap = mask(courses)[..., None]
tone = np.ones((N, N, 1), np.float32)
for r in range(4):
    for k in range(2): tone[r * 256:(r + 1) * 256] = np.where((((np.arange(N) - (r % 2) * 256) // 512) % 2 == k)[None, :, None], 1 + rng.uniform(-.035, .035), tone[r * 256:(r + 1) * 256])
soft = np.asarray(Image.fromarray((gap[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), np.float32) / 255
color = rgb("d8ccb2") * stone ** 1.5 * (.75 + .25 * fine) * tone * (1 - .32 * soft[..., None])
save("lib_stone", color, 1 - soft, .82 + .1 * soft, 2.0)

# Carpet: lapis with a small gold lantern-star in every lozenge. One picture is 1.0 m.
def lozenges(d):
    s = 512
    for i in range(-1, 5):
        for j in range(-1, 5):
            x, y = i * s, j * s
            d.line([(x, y), (x + s, y + s)], fill=255, width=9); d.line([(x + s, y), (x, y + s)], fill=255, width=9)
def stars(d):
    s = 512
    for i in range(5):
        for j in range(5):
            for ox, oy in ((0, 256), (256, 0)):
                x, y = i * s + ox, j * s + oy
                for a, b in ((74, 17), (17, 74)): d.polygon([(x - a, y), (x, y - b), (x + a, y), (x, y + b)], fill=255)
                d.ellipse([x - 24, y - 24, x + 24, y + 24], fill=255)
loz, star = mask(lozenges)[..., None], mask(stars)[..., None]
yy, xx = np.mgrid[0:N, 0:N]
weave = (.5 + .5 * np.sin(xx * 2 * np.pi / 8) * np.sin(yy * 2 * np.pi / 8)) * .6 + .4 * rng.random((N, N))
color = rgb("22355c") * (1 - loz) + rgb("38507e") * loz; color = color * (1 - star) + rgb("a98a4e") * star
save("lib_carpet", color * (.72 + .45 * weave[..., None]), weave, .96 + 0 * weave, 1.5)

# Floor of the stacks: thick glass lenses in an iron frame. One picture is 0.5 m, 5 by 5 lenses.
def lenses(d):
    s = 2 * N / 5
    for i in range(5):
        for j in range(5): d.rounded_rectangle([i * s + 26, j * s + 26, (i + 1) * s - 26, (j + 1) * s - 26], 46, fill=255)
lens = mask(lenses); inner = np.asarray(Image.fromarray((lens * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
grain = flat(load("metal/color.jpg")) if (TEX / "metal/color.jpg").exists() else stone
glass = rgb("8fae9f") * (.72 + .42 * inner[..., None]) * (.94 + .12 * rng.random((5, 5)).repeat(205, 0).repeat(205, 1)[:N, :N, None])
color = rgb("3f5a50") * grain * (1 - lens[..., None]) + glass * lens[..., None]
save("lib_glass", color, inner, .55 - .33 * lens, 3.0)

HEAD = '[gd_resource type="StandardMaterial3D" format=3]\n\n'
def material(name, folder, scale, tint=(1, 1, 1), rough=None, bump=.6, world=True, metal=None):
    arm = (TEX / folder / "arm.jpg").exists(); third = "arm" if arm else "roughness"
    for suffix, fixed in (("", True), ("_loose", False)) if world else (("", False),):
        t = HEAD + "".join(f'[ext_resource type="Texture2D" path="res://art/textures/{folder}/{f}.jpg" id="{i + 1}"]\n' for i, f in enumerate(("color", "normal", third)))
        t += f'\n[resource]\nresource_name = "{name}{suffix}"\nalbedo_color = Color({tint[0]}, {tint[1]}, {tint[2]}, 1)\nalbedo_texture = ExtResource("1")\n'
        t += (f"roughness = {rough}\n" if rough else "") + (f"metallic = {metal}\n" if metal else "")
        t += f'normal_enabled = true\nnormal_scale = {bump}\nnormal_texture = ExtResource("2")\nroughness_texture = ExtResource("3")\nroughness_texture_channel = {1 if arm else 0}\n'
        t += f"uv1_scale = Vector3({scale}, {scale}, {scale})\nuv1_triplanar = true\nuv1_triplanar_sharpness = 8.0\n" + ("uv1_world_triplanar = true\n" if fixed else "")
        (ROOT / f"art/materials/{name}{suffix}.tres").write_text(t)
material("lib_floor", "lib_floor", .625)
material("lib_stone", "lib_stone", .4167)
material("lib_carpet", "lib_carpet", 1.0, bump=.4)
material("lib_glass", "lib_glass", 2.0)
material("lib_oak", "lib_oak", .8, (1.0, .86, .66), .75)
material("lib_oak_dark", "lib_oak", .8, (.58, .43, .31), .75)
material("lib_parquet", "lib_parquet", .5, (.86, .84, .8), .8)
material("lib_brick", "lib_brick", .5, (.72, .62, .56))
material("lib_plaster", "plaster", .4, (1.0, .95, .84))
material("lib_leather", "lib_leather", 1.5, (.55, .75, 1.0)) # Repainted blue below
material("lib_iron", "metal", 1.0, (.36, .5, .44), .8)
material("lib_brass", "metal", 1.5, (.82, .62, .3), .5, .2, metal=.85)
for suffix in ("", "_loose"): # Lapis leather keeps only the hide's grain
    p = ROOT / f"art/materials/lib_leather{suffix}.tres"
    t = p.read_text().replace('albedo_color = Color(0.55, 0.75, 1.0, 1)\nalbedo_texture = ExtResource("1")\n', "albedo_color = Color(0.085, 0.14, 0.27, 1)\n").replace('[ext_resource type="Texture2D" path="res://art/textures/lib_leather/color.jpg" id="1"]\n', "")
    p.write_text(t)
(TEX / "lib_leather/color.jpg").unlink(missing_ok=True)

table = ROOT / "docs/assets.csv" # Lines are only added, because some paths have more than one
have = table.read_text()
with table.open("a", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    for name, what in (("floor", "Cream and slate marble floor"), ("stone", "Limestone courses"), ("carpet", "Lapis carpet with gold stars"), ("glass", "Glass lenses in an iron floor")):
        if f"art/textures/lib_{name}/" not in have:
            w.writerow([f"art/textures/lib_{name}/", what + " (tools/assets/grand_library_shell.py)", "Made for Skyrise", "Skyrise", "Own work"])
