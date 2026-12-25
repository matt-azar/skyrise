#!/usr/bin/env python3
"""Draws the Desert Comet's carpets, ceiling and wallpaper, which repeat without a seam, and
writes their materials. Needs Pillow.

  tools/casino/surfaces.py && tools/assets/compress.py art/textures/casino
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino"
SIZE, FINE = 1024, 2
CORAL, TANGERINE, GOLD, CREAM = "#c8452f", "#dd7a2c", "#d9a441", "#ecdcb6"
TURQUOISE, TEAL, NIGHT, PLUM = "#2fa39b", "#12595c", "#0f1830", "#3a1730"


class Tile:
    """A square picture whose shapes come round again past each edge."""

    def __init__(self, ground, width=SIZE, height=SIZE):
        self.size = (width, height)
        self.image = Image.new("RGB", (width * FINE, height * FINE), ground)
        self.draw = ImageDraw.Draw(self.image)

    def shape(self, x, y, points, color, turn=0.0):
        c, s = math.cos(turn), math.sin(turn)
        turned = [(x + a * c - b * s, y + a * s + b * c) for a, b in points]
        for dx in (-self.size[0], 0, self.size[0]):
            for dy in (-self.size[1], 0, self.size[1]):
                self.draw.polygon([((a + dx) * FINE, (b + dy) * FINE) for a, b in turned], fill=color)

    def disc(self, x, y, radius, color):
        self.shape(x, y, [(math.cos(math.tau * i / 40) * radius, math.sin(math.tau * i / 40) * radius) for i in range(40)], color)

    def star(self, x, y, radius, color, points=8, waist=0.16, turn=0.0):
        self.shape(x, y, [(math.cos(math.pi * i / points) * r, math.sin(math.pi * i / points) * r) for i in range(points * 2)
                          for r in [radius * (1 if i % 4 == 0 else 0.58) if i % 2 == 0 else radius * waist]], color, turn)

    def comet(self, x, y, long, turn, head, tail):
        """A round head and three streaks behind it."""
        for off, share, color in ((0, 1, tail[0]), (-0.075, 0.72, tail[1]), (0.075, 0.6, tail[2])):
            self.shape(x, y, [(0, off * long - 0.04 * long), (0, off * long + 0.04 * long), (-long * share, off * long * 1.9)], color, turn)
        self.star(x, y, long * 0.17, head, 8, 0.45, turn)

    def save(self, name):
        self.image.resize(self.size, Image.LANCZOS).save(OUT / f"{name}.jpg", quality=90)


def places(count, apart, seed):
    dice, spots = random.Random(seed), []
    for _ in range(count):
        spot = (dice.random() * SIZE, dice.random() * SIZE)
        if all(math.hypot(*(min(abs(a - b), SIZE - abs(a - b)) for a, b in zip(spot, other))) > apart for other in spots):
            spots.append(spot)
    return dice, spots


def carpet(name, ground, colors, heads, seed):
    tile = Tile(ground)
    dice, spots = places(9000, 168, seed)
    for i, (x, y) in enumerate(spots):
        if i % 3 == 0:
            tile.star(x, y, 70, colors[i % len(colors)], turn=dice.random())
            tile.disc(x, y, 11, heads[i % len(heads)])
        else:
            picks = dice.sample(colors, 3)
            tile.comet(x, y, 150, dice.random() * math.tau, heads[i % len(heads)], picks)
    dice, small = places(5000, 62, seed + 1)
    for x, y in small:
        if all(math.hypot(x - a, y - b) > 88 for a, b in spots):
            tile.disc(x, y, 5, dice.choice(heads))
    tile.save(name)


def ceiling():
    tile = Tile(NIGHT)
    dice, spots = places(9000, 120, 62)
    for x, y in spots:
        tile.star(x, y, dice.choice((13, 18, 34)), dice.choice(("#8d7038", "#6d6a72", "#a58644")), 4, 0.12)
    tile.save("ceiling")


def paper():
    """Walls: tall diamonds with a starburst at each crossing."""
    tile = Tile("#1d6f6e")
    for i in range(4):
        for j in range(2):
            x, y = 128 + i * 256, 256 + j * 512
            for ox, oy in ((0, 0), (128, 256)):
                tile.shape(x + ox, y + oy, [(0, -236), (112, 0), (0, 236), (-112, 0)], "#237e7a")
                tile.shape(x + ox, y + oy, [(0, -205), (96, 0), (0, 205), (-96, 0)], "#1d6f6e")
                tile.star(x + ox, y + oy, 56, "#c9a356", 8, 0.1)
    tile.save("paper")


def felt():
    """Loose fibers, for table tops. Gray, so the material gives the color."""
    dice = random.Random(7)
    image = Image.new("L", (512, 512), 215)
    draw = ImageDraw.Draw(image)
    for _ in range(26000):
        x, y, turn = dice.random() * 512, dice.random() * 512, dice.random() * math.tau
        draw.line([x, y, x + math.cos(turn) * 7, y + math.sin(turn) * 7], fill=dice.randrange(188, 240))
    image.convert("RGB").save(OUT / "felt.jpg", quality=88)


def material(name, texture, scale, roughness, normal=False, color=(1, 1, 1), glow=0.0):
    lines = ['[gd_resource type="StandardMaterial3D" format=3]', "", f'[ext_resource type="Texture2D" path="res://art/textures/casino/{texture}.jpg" id="1"]']
    if normal:
        lines.append('[ext_resource type="Texture2D" path="res://art/textures/carpet/normal.jpg" id="2"]')
    lines += ["", "[resource]", f'resource_name = "{name}"', 'albedo_texture = ExtResource("1")', f"albedo_color = Color({color[0]}, {color[1]}, {color[2]}, 1)", f"roughness = {roughness}"]
    if glow:
        lines += ["emission_enabled = true", "emission = Color(0, 0, 0, 1)", 'emission_texture = ExtResource("1")', f"emission_energy_multiplier = {glow}"]
    if normal:
        lines += ["normal_enabled = true", 'normal_texture = ExtResource("2")', "normal_scale = 0.6"]
    lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true", "uv1_triplanar_sharpness = 8.0", "uv1_world_triplanar = true"]
    (ROOT / f"art/materials/{name}.tres").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    carpet("carpet_red", "#571425", [CORAL, TANGERINE, GOLD, PLUM], [CREAM, GOLD], 61)
    carpet("carpet_teal", "#0d3b42", [TURQUOISE, TEAL, GOLD, "#1c7a78"], [CREAM, CORAL], 64)
    ceiling()
    paper()
    felt()
    material("casino_carpet", "carpet_red", 0.42, 1.0, True, glow=0.04)
    material("casino_carpet_teal", "carpet_teal", 0.42, 1.0, True, glow=0.04)
    material("casino_ceiling", "ceiling", 0.4, 0.95, glow=0.12)
    material("casino_paper", "paper", 0.8, 0.7)
    for name, color in (("green", (0.08, 0.36, 0.24)), ("teal", (0.06, 0.38, 0.4)), ("red", (0.58, 0.1, 0.1)), ("night", (0.1, 0.13, 0.3))):
        material(f"casino_felt_{name}", "felt", 2.5, 1.0, color=color)
