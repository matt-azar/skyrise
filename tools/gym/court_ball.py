#!/usr/bin/env python3
"""Draws the basketball's skin: art/textures/gym_court/ball.jpg and ball_normal.png.

  tools/gym/court_ball.py && python3 tools/assets/compress.py art/textures/gym_court
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/gym_court"
W, H = 2048, 1024
dice = np.random.default_rng(64)

# Godot's SphereMesh: u runs once around, v from the top to the bottom.
u, v = np.meshgrid((np.arange(W) + 0.5) / W, (np.arange(H) + 0.5) / H)
turn, down = u * 2 * np.pi, v * np.pi
x, y, z = np.sin(down) * np.sin(turn), np.cos(down), np.sin(down) * np.cos(turn)


def seam(distance, wide=0.021):
    return np.clip((wide - np.abs(distance)) / 0.008 + 0.5, 0, 1)


# Two great circles, and two ovals that bow away from one of them.
bow = np.sqrt(np.maximum(1 - x * x, 0))
oval = np.abs(x) - (0.56 + 0.24 * (z * z - y * y) / np.maximum(bow, 1e-6) ** 2 * bow)
seams = np.maximum.reduce([seam(np.arcsin(np.clip(y, -1, 1))), seam(np.arcsin(np.clip(x, -1, 1))), seam(oval / 1.15)])

# Pebbles, evenly spaced however near the pole.
pebbles = np.zeros((H, W))
rows = 150
for row in range(rows):
    lat = np.pi * (row + 0.5) / rows
    count = max(3, int(2 * rows * np.sin(lat)))
    top, end = int(max(0, (row - 1) / rows * H)), int(min(H, (row + 2) / rows * H))
    ph = (u[top:end] * count + 0.5 * (row % 2) + 0.13 * row) % 1 - 0.5
    pebbles[top:end] = np.maximum(pebbles[top:end], np.clip(1 - np.hypot(ph * 2.2, (v[top:end] * rows - row - 0.5) * 1.15) ** 2, 0, 1))

cloud = Image.fromarray((dice.uniform(0, 1, (32, 64)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC)
cloud = np.asarray(cloud) / 255.0
skin = np.array([196, 96, 42])[None, None] * (0.86 + 0.16 * cloud + 0.1 * pebbles)[..., None]

ink = Image.new("L", (W, H), 0)
draw = ImageDraw.Draw(ink)
name = ImageFont.truetype(str(ROOT / "art/fonts/round.ttf"), 92)
small = ImageFont.truetype(str(ROOT / "art/fonts/bold.ttf"), 34)
for middle in (W * 0.25, W * 0.75):
    draw.text((middle, H * 0.385), "LAPWING", font=name, fill=255, anchor="mm")
    draw.text((middle, H * 0.45), "ATHLETIC CLUB", font=small, fill=255, anchor="mm")
ink = np.asarray(ink.filter(ImageFilter.GaussianBlur(0.8))) / 255.0 * (0.8 + 0.2 * pebbles)
color = skin * (1 - ink[..., None] * 0.85) + np.array([30, 22, 20]) * ink[..., None] * 0.85
color = color * (1 - seams[..., None]) + np.array([26, 22, 21]) * seams[..., None]
OUT.mkdir(parents=True, exist_ok=True)
Image.fromarray(np.clip(color, 0, 255).astype("uint8")).resize((1024, 512), Image.LANCZOS).save(OUT / "ball.jpg", quality=90)

high = (pebbles * (1 - seams) * 1.5 - seams * 7)

dx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) / np.maximum(np.sin(down), 0.12) / 2
dy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) / 2
n = np.dstack([-dx, dy, np.ones_like(high) * 1.4])
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255).astype("uint8")).resize((1024, 512), Image.LANCZOS).save(OUT / "ball_normal.png")
