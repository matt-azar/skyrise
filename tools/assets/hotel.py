#!/usr/bin/env python3
"""Draws the grand hotel's wallpapers, carpets and checkered marble into art/textures/.

The walls are 4 m tall pictures, one storey, with paneling at the bottom and a
cornice at the top. They line up by themselves because storeys are 4 m apart.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "art" / "textures"
rng = np.random.default_rng(22)


def load(name, size):
    return np.asarray(Image.open(ROOT / name / "color.jpg").convert("RGB").resize((size, size)), np.float32) / 255


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def mix(a, b, t):
    return a + (b - a) * t[..., None]


def soft(x, edge, width):
    return np.clip((edge - x) / width + 0.5, 0, 1)


def noise(size, cells):
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    tiled = np.tile(np.asarray(small), (3, 3))
    big = np.asarray(Image.fromarray(tiled).resize((size * 3, size * 3), Image.BICUBIC), np.float32) / 255
    return big[size:2 * size, size:2 * size]


def save(name, color, height, rough, depth, quality=84):
    """height is in meters times depth, rough from 0 to 1."""
    folder = ROOT / name
    folder.mkdir(exist_ok=True)
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    for id, picture in (("color", color), ("normal", n * 0.5 + 0.5), ("roughness", np.repeat(rough[..., None], 3, -1))):
        Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save(folder / f"{id}.jpg", quality=quality, optimize=True)


def fans(x, y, wide, rings, line):
    """Overlapping deco fans. Returns gold lines and a shade for each fan."""
    tall = wide / 2
    lines = np.zeros_like(x)
    shade = np.zeros_like(x)
    done = np.zeros(x.shape, bool)
    row = np.floor(y / tall)
    # Lower rows cover the ones above them.
    for step in (1, 0, -1):
        r = row + step
        shift = (np.mod(r, 2)) * wide / 2
        cx = (np.floor((x - shift) / wide) + 0.5) * wide + shift
        cy = (r + 1) * tall
        d = np.hypot(x - cx, y - cy)
        inside = (d < wide / 2) & (y <= cy) & ~done
        k = d / (wide / 2) * rings
        ring = np.abs(k - np.round(k)) / rings * wide / 2
        value = np.maximum(soft(ring, line / 2, line * 0.8), 0)
        lines = np.where(inside, value, lines)
        shade = np.where(inside, d / (wide / 2), shade)
        done |= inside
    return lines, shade


def wall(name, size, low, high, wood_paint, panel, paper, rail_color, crown):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) * 4 / size
    up = 4 - y  # Meters above the floor.
    color, height, rough = paper(x, y)
    # Paneling: frames around sunken fields.
    base = wood_paint(x, y)
    px = np.abs(np.mod(x, panel) - panel / 2)
    py = np.abs(up - low / 2 - 0.03)
    edge = np.minimum(panel / 2 - 0.075 - px, (low / 2 - 0.13) - py)
    bevel = np.clip(edge / 0.022, 0, 1)
    inner = np.clip((edge - 0.05) / 0.03, 0, 1)
    shade = 1 - 0.28 * np.exp(-((edge - 0.008) / 0.01) ** 2)
    below = up < low
    color = np.where(below[..., None], base * shade[..., None], color)
    height = np.where(below, -0.010 * bevel + 0.007 * inner, height)
    rough = np.where(below, 0.38, rough)
    for at, tall, out in ((low, 0.055, 0.014), (high, 0.05, 0.014)):
        band = np.abs(up - at) < tall / 2
        round_ = np.sqrt(np.clip(1 - ((up - at) / (tall / 2)) ** 2, 0, 1))
        tint = rail_color(x, y) if callable(rail_color) else rail_color
        color = np.where(band[..., None], tint * (0.72 + 0.28 * round_[..., None]), color)
        height = np.where(band, out * round_, height)
        rough = np.where(band, 0.35, rough)
        under = (up < at - tall / 2) & (up > at - tall / 2 - 0.02)
        color = np.where(under[..., None], color * 0.6, color)
    above = up > high + 0.025
    color = np.where(above[..., None], crown, color)
    height = np.where(above, 0.0, height)
    rough = np.where(above, 0.8, rough)
    save(name, color, height, rough, size / 4 / 2 * 1.4)


def main():
    size = 2048
    walnut = np.tile(load("wood", 1024), (2, 2, 1)) * rgb("7a4a30") * 1.25
    gold = rgb("b9924a")

    def public_paper(x, y):
        lines, shade = fans(x, y, 1 / 3, 6, 0.0045)
        speck = noise(size, 256) * 0.08 + noise(size, 16) * 0.08
        green = mix(np.broadcast_to(rgb("10312b"), (*x.shape, 3)), rgb("1d4a40"), shade)
        return mix(green * (0.92 + speck[..., None]), gold * 0.9, lines * 0.85), lines * 0.0006, 0.75 - 0.4 * lines

    wall("hotel_wall", size, 1.05, 3.32, lambda x, y: walnut, 0.8, public_paper, lambda x, y: walnut * 1.15, rgb("d8cbb0"))

    def room_paper(x, y):
        stripe = soft(np.abs(np.mod(x, 0.25) - 0.125), 0.0625, 0.004)
        a, b = rgb("c9c3a6"), rgb("b7b596")
        ground = mix(np.broadcast_to(a, (*x.shape, 3)), b, stripe)
        # A small diamond flower on each pale stripe.
        fx = np.mod(x + 0.125, 0.25) - 0.125
        fy = np.mod(y + 0.0625 * 0, 0.2) - 0.1
        r = np.abs(fx) * 1.6 + np.abs(fy)
        bud = np.clip(soft(r, 0.026, 0.004) - soft(r, 0.017, 0.004) + soft(r, 0.008, 0.004), 0, 1)
        return mix(ground * (0.95 + 0.08 * noise(size, 32)[..., None]), rgb("5f7a68"), bud), bud * 0.0003, 0.85 - 0.1 * bud

    paint = np.broadcast_to(rgb("d9d2bd"), (size, size, 3)) * (0.97 + 0.04 * noise(size, 64)[..., None])
    wall("hotel_wall_room", size, 0.92, 2.62, lambda x, y: paint, 0.8, room_paper, rgb("d9d2bd"), rgb("e2dcc9"))

    # Checkered marble, 0.6 m tiles with a thin brass line.
    size = 1024
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) * 2.4 / size
    white = load("hotel_marble_white", size).mean(-1, keepdims=True) ** 0.55 * rgb("efe6d3")
    dark = load("marble_black", size) * rgb("7fa294")
    tile = (np.floor(x / 0.6) + np.floor(y / 0.6)) % 2
    tint = 0.94 + 0.12 * np.kron(rng.random((4, 4)), np.ones((size // 4, size // 4)))
    color = np.where(tile[..., None] > 0, white, dark) * tint[..., None]
    joint = np.minimum(np.abs(np.mod(x + 0.3, 0.6) - 0.3), np.abs(np.mod(y + 0.3, 0.6) - 0.3))
    seam = soft(joint, 0.004, 0.003)
    save("hotel_marble", mix(color, gold, seam), -seam * 0.0005, 0.16 + 0.15 * seam + 0.05 * noise(size, 32), size / 2.4 / 2)

    # Gallery and corridor carpet: burgundy with gold fans and a green eye.
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) * 2.0 / size
    lines, shade = fans(x, y, 0.5, 4, 0.013)
    pile = noise(size, 512)
    color = mix(np.broadcast_to(rgb("4a1220"), (*x.shape, 3)), rgb("6d1d2c"), shade)
    color = mix(color, rgb("1c4038"), soft(shade, 0.25, 0.02))
    color = mix(color, rgb("a8894f"), lines * 0.9) * (0.75 + 0.4 * pile[..., None])
    save("hotel_carpet", color, pile * 0.003, 0.92 + 0.08 * pile, size / 2 / 2)

    # Bedroom carpet: dull teal with pin dots.
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) * 1.0 / size
    odd = np.mod(np.floor(y / 0.0625), 2) * 0.0625
    d = np.hypot(np.mod(x + odd, 0.125) - 0.0625, np.mod(y, 0.0625) - 0.03125)
    pile = noise(size, 512)
    color = mix(np.broadcast_to(rgb("27463f"), (*x.shape, 3)), rgb("9a8a5c"), soft(d, 0.007, 0.004)) * (0.75 + 0.45 * pile[..., None])
    save("hotel_carpet_room", color, pile * 0.003, 0.92 + 0.08 * pile, size / 1 / 2)


if __name__ == "__main__":
    main()
