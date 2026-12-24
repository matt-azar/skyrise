#!/usr/bin/env python3
"""Draws the textures of the machine halls: tiled walls, checkered and quarry tile floors,
riveted plate and coal. Writes art/textures/plant_*/ and art/materials/plant_*.tres.

  tools/assets/basement_plant.py && godot --headless --import && tools/assets/compress.py art/textures/plant_*
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, sobel
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
N = 1024
dice = np.random.default_rng(11)


def cloud(sigma, low=0.0, high=1.0):
    x = gaussian_filter(dice.normal(size=(N, N)), sigma, mode="wrap")
    x = (x - x.min()) / (x.max() - x.min())
    return low + (high - low) * x


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def save(name, color, height, rough, strength):
    folder = ROOT / "art/textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    dx, dy = sobel(height, 1, mode="wrap") * strength, sobel(height, 0, mode="wrap") * strength
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    for file, x, quality in (("color", color, 84), ("normal", normal / 2 + .5, 86), ("roughness", np.repeat(rough[..., None], 3, 2), 75)):
        Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)).save(folder / f"{file}.jpg", quality=quality, optimize=True)


def tiles(wide, tall, joint, shift=0.0):
    """For each point: which tile it is on, how far into it (0 at the joint) and a shade for that tile."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    row = (y // tall).astype(int)
    x = (x + row % 2 * shift) % N
    column = (x // wide).astype(int)
    inside = np.minimum(np.minimum(x % wide, wide - x % wide), np.minimum(y % tall, tall - y % tall))
    shade = dice.uniform(size=(row.max() + 1, column.max() + 1))
    return row, column, np.clip((inside - joint) / 3, 0, 1), shade[row, column]


def wall():
    """Four meters of wall: dark green to the hip, black and brass-yellow lines, cream above."""
    t = N / 32  # Eight tiles to a meter.
    row, column, face, shade = tiles(t * 2, t, .8, t)
    color = np.empty((N, N, 3))
    cream, green, black, gold = rgb("#d9cda9"), rgb("#1f4336"), rgb("#141614"), rgb("#a8873c")
    color[:] = cream
    color[row >= 20] = green
    color[(row == 19) | (row == 30) | (row == 31) | (row == 1)] = black
    color[(row == 18) | (row == 2)] = gold
    color[row == 0] = green
    color *= (.9 + .16 * shade)[..., None]
    dirt = cloud(40) * .5 + cloud(9) * .5
    color *= (1.06 - .26 * dirt)[..., None]
    grout = rgb("#6d6551") * .8
    color = color * face[..., None] + grout * (1 - face[..., None])
    save("plant_wall", color, face * 1.0 + cloud(30) * .4, .2 + .5 * (1 - face) + .2 * dirt, .5)


def checker():
    row, column, face, shade = tiles(N / 4, N / 4, 1.2)
    stone = cloud(3) * .4 + cloud(24) * .6
    color = np.where(((row + column) % 2 == 0)[..., None], rgb("#c9bd9b"), rgb("#1b1d1b"))
    color = color * (.82 + .16 * shade + .22 * (stone - .5))[..., None]
    wear = np.clip((cloud(60) - .45) * 2, 0, 1)
    color = color * (1 - .22 * wear[..., None]) + rgb("#5b5340") * .22 * wear[..., None]
    color = color * face[..., None] + rgb("#2c2923") * (1 - face[..., None])
    save("plant_checker", color, face * .8 + stone * .15, .28 + .3 * wear + .4 * (1 - face) + .1 * stone, .45)


def quarry():
    row, column, face, shade = tiles(N / 8, N / 8, 2)
    grain = cloud(1.5) * .4 + cloud(30) * .6
    color = rgb("#74402c") * (.68 + .4 * shade + .4 * (grain - .5))[..., None]
    color = color * face[..., None] + rgb("#2b2622") * (1 - face[..., None])
    save("plant_quarry", color, face * 1.2 + grain * .3, .5 + .2 * grain + .3 * (1 - face), .5)


def rivets():
    """Overlapping plates a meter high and two wide, light, so that a material can color them."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    row = (y // (N / 2)).astype(int)
    x = (x + row * N / 2) % N
    v = y % (N / 2)
    height = np.clip(1 - v / 200, 0, 1) * .5 + np.where(v < 34, 1.2, 0) + np.where(np.minimum(x, N - x) < 26, 1.2, 0)
    heads = np.zeros((N, N))
    for along, across, step in ((x, np.abs(v - 17), 64), (v, np.minimum(np.abs(x - 13), np.abs(x - (N - 13))), 64)):
        d = np.hypot((along % step) - step / 2, across)
        heads = np.maximum(heads, np.sqrt(np.clip(1 - (d / 9) ** 2, 0, 1)))
    height = gaussian_filter(height, .8) + heads * 5
    soot = cloud(36) * .5 + cloud(5) * .5
    streak = gaussian_filter(dice.normal(size=(N, N)), (60, 2), mode="wrap")
    streak = (streak - streak.min()) / (streak.max() - streak.min())
    ring = np.clip(gaussian_filter(heads, 5) * 2 - heads, 0, 1)
    shade = .92 - .25 * soot - .22 * ring - .16 * np.clip(streak - .5, 0, 1) * 2 + .1 * heads
    save("plant_rivet", np.repeat(shade[..., None], 3, 2), height, .35 + .35 * soot + .1 * streak, .35)


def coal():
    points = dice.uniform(0, N, (900, 2))
    around = np.vstack([points + [dx, dy] for dx in (-N, 0, N) for dy in (-N, 0, N)])
    spin = np.tile(dice.normal(size=(900, 2)), (9, 1))
    lift = np.tile(dice.uniform(size=900), 9)
    y, x = np.mgrid[0:N, 0:N]
    at = np.dstack([x, y]).reshape(-1, 2)
    near, which = cKDTree(around).query(at, k=2)
    lean = ((at - around[which[:, 0]]) * spin[which[:, 0]]).sum(1) / 22
    edge = np.clip((near[:, 1] - near[:, 0]) / 7, 0, 1)
    height = ((lift[which[:, 0]] * 2 + lean) * edge).reshape(N, N)
    shade = (.05 + .075 * lift[which[:, 0]]).reshape(N, N) * (.35 + .65 * edge.reshape(N, N))
    save("plant_coal", np.dstack([shade, shade, shade * 1.06]), gaussian_filter(height, .7), .32 + .5 * (1 - edge.reshape(N, N)), 1.2)


def material(name, texture, scale, tint="1, 1, 1", metal=0.0, bump=1.0):
    metallic = f"metallic = {metal}\n" if metal else ""
    (ROOT / f"art/materials/{name}.tres").write_text(f'''[gd_resource type="StandardMaterial3D" format=3]

[ext_resource type="Texture2D" path="res://art/textures/{texture}/color.jpg" id="1"]
[ext_resource type="Texture2D" path="res://art/textures/{texture}/normal.jpg" id="2"]
[ext_resource type="Texture2D" path="res://art/textures/{texture}/roughness.jpg" id="3"]

[resource]
resource_name = "{name}"
albedo_color = Color({tint}, 1)
albedo_texture = ExtResource("1")
{metallic}roughness_texture = ExtResource("3")
normal_enabled = true
normal_scale = {bump}
normal_texture = ExtResource("2")
uv1_scale = Vector3({scale}, {scale}, {scale})
uv1_triplanar = true
uv1_triplanar_sharpness = 8.0
uv1_world_triplanar = true
''')


if __name__ == "__main__":
    for draw in (wall, checker, quarry, rivets, coal):
        draw()
    material("plant_wall", "plant_wall", .25) # Storeys are 4 m apart, so the bands line up with every floor.
    material("plant_checker", "plant_checker", .4167)
    material("plant_quarry", "plant_quarry", .8333)
    material("plant_coal", "plant_coal", .4)
    material("plant_enamel", "plant_rivet", .5, "0.1, 0.25, 0.19", .1)
    material("plant_red", "plant_rivet", .5, "0.5, 0.12, 0.06", .1)
    material("plant_iron", "plant_rivet", .5, "0.17, 0.165, 0.16", .5)
    material("plant_plate", "plant_rivet", .5, "0.4, 0.4, 0.39", .55)
    material("plant_cream", "plant_rivet", .5, "0.78, 0.73, 0.58", 0)
    material("plant_marble", "hotel_marble_white", .35, "0.92, 0.9, 0.84", 0, .4)
