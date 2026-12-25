#!/usr/bin/env python3
"""Draws the wallpaper, carpet, ceiling tiles and stains of the thirteenth floor.

  tools/assets/yellow_textures.py

Everything repeats without a seam. The pictures hold plain numbers, not colors: the
shader in game/props/yellow/surface.gdshader does the coloring and lays the stains
over them at other scales, so nothing is seen to repeat.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = Path(__file__).resolve().parents[2] / "art" / "textures" / "yellow"
dice = np.random.default_rng(13)


def unit(x):
    return (x - x.min()) / (x.max() - x.min() + 1e-9)


def even(x):
    """Spreads the values so each is as common as any other."""
    flat = np.argsort(np.argsort(x.ravel())) / (x.size - 1)
    return flat.reshape(x.shape)


def clouds(size, low, high, fall=1.6):
    """Smooth noise that repeats, from waves between `low` and `high` per tile."""
    fx, fy = np.meshgrid(np.fft.fftfreq(size) * size, np.fft.fftfreq(size) * size)
    far = np.hypot(fx, fy)
    strength = np.where((far >= low) & (far <= high), 1 / np.maximum(far, 1) ** fall, 0)
    waves = strength * np.exp(2j * np.pi * dice.random((size, size)))
    return unit(np.fft.ifft2(waves).real)


def soft(x, sigma):
    return gaussian_filter(x, sigma, mode="wrap")


def save(name, *channels):
    OUT.mkdir(parents=True, exist_ok=True)
    data = np.stack([np.clip(c, 0, 1) * 255 for c in channels], -1).astype(np.uint8)
    Image.fromarray(data).save(OUT / f"{name}.webp", quality=92, method=6)


# Wallpaper: one roll, 0.6 m wide. Red is the print, green the emboss, blue the paper.

def leaf(draw, x, y, long, wide, turn, scale):
    """A pointed leaf growing from (x, y). Turn 0 points up."""
    points = []
    steps = 24
    for side in (1, -1):
        for i in range(steps + 1):
            along = i / steps if side == 1 else 1 - i / steps
            out = side * wide * np.sin(np.pi * along ** 0.75) * 0.5
            c, s = np.cos(turn), np.sin(turn)
            points.append(((x + out * c + along * long * s) * scale, (y + out * s - along * long * c) * scale))
    draw.polygon(points, fill=255)


def hollow(size, *shape):
    mask = Image.new("L", size, 0)
    leaf(ImageDraw.Draw(mask), *shape)
    return mask


def damask(cell_w, cell_h, scale):
    """One motif in the middle of a cell, in millimetres."""
    image = Image.new("L", (round(cell_w * scale), round(cell_h * scale)), 0)
    draw = ImageDraw.Draw(image)
    cx, cy = cell_w / 2, cell_h / 2
    def ring(x, y, r, wide, fill=255):
        draw.ellipse([(x - r) * scale, (y - r) * scale, (x + r) * scale, (y + r) * scale], outline=fill, width=round(wide * scale))
    for side in (1, -1): # A pair of long leaves folding round a closed bud.
        leaf(draw, cx + side * 5, cy + 26, 58, 17, side * 0.52, scale)
    for side in (1, -1): # The same again in shadow, so each leaf has a hollow.
        image.paste(0, mask=hollow(image.size, cx + side * 8.5, cy + 17, 38, 7, side * 0.54, scale))
    image.paste(0, mask=hollow(image.size, cx, cy + 24, 66, 25, 0, scale))
    leaf(draw, cx, cy + 18, 54, 18, 0, scale)
    image.paste(0, mask=hollow(image.size, cx, cy + 9, 32, 6, 0, scale))
    for side in (1, -1): # Curls and a foot below.
        ring(cx + side * 12, cy + 33, 7, 2.4)
        ring(cx + side * 27, cy + 27, 4.4, 2.0)
    leaf(draw, cx, cy + 28, 27, 9, np.pi, scale)
    draw.ellipse([(cx - 2.6) * scale, (cy - 52) * scale, (cx + 2.6) * scale, (cy - 46.8) * scale], fill=255)
    return np.asarray(image, float) / 255


def wallpaper():
    size = 1024
    fine = 2
    scale = size * fine / 600
    big = size * fine
    motif = damask(100, 150, scale)
    print_ = np.zeros((big, big))
    # Stripes 100 mm wide, every other one plain, and motifs that step down by half.
    for column in range(3):
        for row in range(4):
            y0 = round((row * 150 + (75 if column % 2 else 0)) * scale)
            x0 = round((column * 200) * scale)
            rows = (np.arange(motif.shape[0]) + y0) % big
            print_[np.ix_(rows, np.arange(motif.shape[1]) + x0)] = np.maximum(print_[np.ix_(rows, np.arange(motif.shape[1]) + x0)], motif)
    x = (np.arange(big) + 0.5) / scale
    band = (np.mod(x, 200) < 100).astype(float)
    edge = np.minimum.reduce([np.abs(np.mod(x - e + 100, 200) - 100) for e in (0, 100)])
    pin = np.exp(-((edge - 4.5) / 0.55) ** 2)
    stripe = np.tile(band, (big, 1))
    pins = np.tile(pin, (big, 1))
    shrink = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS), float) / 255
    motif_small, stripe_small, pin_small = shrink(print_), shrink(stripe), shrink(pins)
    fibre = unit(gaussian_filter(dice.random((size, size)), (3.0, 0.6), mode="wrap") + 0.6 * soft(dice.random((size, size)), 0.8))
    worn = 0.72 + 0.28 * even(clouds(size, 3, 60, 1.2))
    tone = 0.36 + 0.13 * stripe_small + 0.36 * motif_small * worn + 0.24 * pin_small * worn
    height = 0.45 + 0.35 * soft(motif_small, 1.2) + 0.1 * soft(stripe_small, 1.5) + 0.12 * (fibre - 0.5)
    save("wallpaper", tone, height, fibre)
    # The same print in color, a piece 0.34 by 0.25 m, for the sample book.
    dark, pale = np.array([178, 153, 74]), np.array([230, 209, 133])
    piece = (dark + (pale - dark) * tone[: round(size * 0.25 / 0.6), : round(size * 0.34 / 0.6), None]).astype(np.uint8)
    Image.fromarray(piece).save(OUT / "sample.webp", quality=90)


# Carpet: 1 m of cut loop. Red is the color of the pile, green its height, blue odd threads.

def carpet():
    size = 1024
    loops = 168
    step = size / loops
    y, x = np.mgrid[0:size, 0:size].astype(float)
    wobble = 1.1 * (clouds(size, 10, 60, 0.6) - 0.5), 1.1 * (clouds(size, 10, 60, 0.6) - 0.5)
    row = np.floor(y / step)
    u = np.mod(x / step + wobble[0] + 0.5 * np.mod(row, 2), 1) - 0.5
    v = np.mod(y / step + wobble[1], 1) - 0.5
    loop = np.clip(1 - 2.2 * np.hypot(u, v * 1.15), 0, 1) ** 0.6
    column = np.floor(np.mod(x / step + 0.5 * np.mod(row, 2), loops)).astype(int)
    per = dice.random((loops, loops))
    each = per[row.astype(int) % loops, column % loops]
    fleck = (each > 0.9) * 1.0 - (each < 0.09) * 1.0
    fuzz = unit(soft(dice.random((size, size)), 0.7))
    tone = 0.5 + 0.16 * (each - 0.5) + 0.2 * (fuzz - 0.5) + 0.1 * (even(clouds(size, 5, 40, 1.0)) - 0.5)
    save("carpet", tone, soft(loop * (0.75 + 0.25 * each) + 0.2 * fuzz, 0.5), 0.5 + 0.5 * soft(fleck * loop, 0.6))


# Ceiling: 1.2 m of mineral fibre without its grid. Red is the face, green the holes.

def ceiling():
    size = 1024
    image = Image.new("L", (size * 2, size * 2), 0)
    draw = ImageDraw.Draw(image)
    for _ in range(1500): # Fissures: short, crooked worm tracks.
        x, y = dice.random(2) * size * 2
        turn = dice.normal(0, 0.55)
        wide = dice.uniform(2.0, 6.5)
        points = [(x, y)]
        for _ in range(dice.integers(2, 9)):
            turn += dice.normal(0, 0.5)
            x, y = x + np.cos(turn) * 9, y + np.sin(turn) * 9
            points.append((x, y))
        for dx in (-size * 2, 0, size * 2):
            for dy in (-size * 2, 0, size * 2):
                moved = [(px + dx, py + dy) for px, py in points]
                draw.line(moved, fill=255, width=round(wide), joint="curve")
    for _ in range(9000): # Pinholes.
        x, y = dice.random(2) * size * 2
        r = dice.uniform(1.0, 2.6)
        draw.ellipse([x - r, y - r, x + r, y + r], fill=int(dice.uniform(120, 255)))
    holes = np.asarray(image.resize((size, size), Image.LANCZOS), float) / 255
    grain = unit(soft(dice.random((size, size)), 1.1))
    face = 0.72 + 0.14 * (grain - 0.5) + 0.1 * (even(clouds(size, 4, 50, 1.1)) - 0.5) - 0.42 * holes
    save("ceiling", face, 0.7 + 0.15 * (grain - 0.5) - 0.6 * soft(holes, 0.8), grain)


# Stains: red is slow clouds, green the same with pushed edges, blue fine blotches.

def stains():
    size = 1024
    slow = even(clouds(size, 1, 14, 1.9))
    bend = clouds(size, 2, 20, 1.5), clouds(size, 2, 20, 1.5)
    y, x = np.mgrid[0:size, 0:size].astype(float)
    pushed = map_coordinates(even(clouds(size, 2, 40, 1.7)), [y + 160 * (bend[0] - 0.5), x + 160 * (bend[1] - 0.5)], order=1, mode="wrap")
    save("stains", slow, pushed, even(clouds(size, 10, 200, 1.3)))


# The rug of the quiet room, 2.6 by 1.9 m, in its own colors.

def rug():
    wide, high = 1024, 748
    mm = 2600 / wide
    y, x = np.mgrid[0:high, 0:wide] + 0.5
    edge = np.minimum.reduce([x, wide - x, y, high - y]) * mm # How far from the hem.
    wobble = 5 * (np.asarray(Image.fromarray((clouds(1024, 4, 60, 1.0) * 255).astype(np.uint8)).crop((0, 0, wide, high)), float) / 255 - 0.5)
    edge = edge + wobble
    brown, deep, rust, tan = (np.array(c, float) for c in ((122, 93, 58), (92, 66, 40), (138, 74, 44), (176, 146, 94)))
    out = np.tile(brown, (high, wide, 1))
    def lay(mask, color, most=1.0):
        out[:] = out + (color - out) * (np.clip(mask, 0, 1) * most)[..., None]
    # The field: a small diamond in every 130 mm, with a dot between.
    cx, cy = np.abs(np.mod(x * mm - 1300 + 65, 130) - 65), np.abs(np.mod(y * mm - 950 + 65, 130) - 65)
    ring = cx + cy
    lay(np.exp(-((ring - 40) / 4.5) ** 2), tan, 0.42)
    lay(np.exp(-((ring - 24) / 5) ** 2), deep, 0.5)
    lay(ring < 9, rust, 0.8)
    dx, dy = 65 - cx, 65 - cy
    lay(dx + dy < 12, tan, 0.42)
    # Borders, from the inside out.
    lay(edge < 262, deep)
    lay(edge < 250, rust)
    along = np.where(np.minimum(x, wide - x) < np.minimum(y, high - y), y - high / 2, x - wide / 2) * mm
    step = np.abs(np.mod(along, 90) - 45)
    lay((edge < 235) & (edge > 165) & (np.abs(edge - 200) < step * 0.72), deep, 0.75)
    lay((np.abs(edge - 200) < 7) & (step < 9), tan, 0.6)
    lay(edge < 150, tan, 0.75)
    lay(edge < 140, deep)
    lay(edge < 128, brown)
    lay(edge < 16, deep, 0.8)
    # Wool: every row of knots took the dye a little differently.
    rows = 1 + 0.10 * (gaussian_filter(dice.random((high, wide)), (0.6, 14)) - 0.5) * 4 + 0.16 * (dice.random((high, wide)) - 0.5)
    out = np.clip(gaussian_filter(out, (0.6, 0.6, 0)) * rows[..., None], 0, 255)
    Image.fromarray(out.astype(np.uint8)).save(OUT / "rug.webp", quality=88, method=6)


if __name__ == "__main__":
    rug()
    wallpaper()
    carpet()
    ceiling()
    stains()
