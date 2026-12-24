#!/usr/bin/env python3
"""Draws the dust on the dark room's floor, art/textures/white_room_attempts/dust.png.

People have walked in it from both doors to the slab. Nobody has walked back.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
WIDE, DEEP = 11.7, 4.74 # Meters. The middle of the picture is at (-14, -12.5) on the plan.
SIZE = (1792, round(1792 * DEEP / WIDE))
SCALE = SIZE[0] / WIDE
dice = np.random.default_rng(21)


def clouds(cells):
    grid = dice.uniform(0, 255, (max(2, round(cells * DEEP / WIDE)), cells)).astype(np.uint8)
    return np.asarray(Image.fromarray(grid).resize(SIZE, Image.BICUBIC), float) / 255


def foot(sheet, x, z, way, long, side, press):
    """One shoe's print, pointing along `way`."""
    tile = Image.new("L", (96, 96))
    pen = ImageDraw.Draw(tile)
    k = long * SCALE / 60
    at = lambda u, v, a, b: [48 + (u - a) * k, 48 + (v - b) * k, 48 + (u + a) * k, 48 + (v + b) * k]
    pen.ellipse(at(1.5 * side, -13, 9.5, 17), fill=press)
    pen.ellipse(at(-0.5 * side, 21, 7, 9), fill=press)
    pen.rectangle(at(1.5 * side, 5, 5.0, 9), fill=round(press * 0.55))
    for i in range(-5, 6): # Worn soles still have a few lines.
        pen.line([48 - 12 * k, 48 + (i * 5 - 9) * k, 48 + 12 * k, 48 + (i * 5 - 9) * k], fill=round(press * 0.6), width=1)
    tile = tile.filter(ImageFilter.GaussianBlur(0.8)).rotate(math.degrees(-way), Image.BICUBIC)
    px, pz = (x + 14 + WIDE / 2) * SCALE, (z + 12.5 + DEEP / 2) * SCALE
    spot = (round(px - 48), round(pz - 48))
    sheet.paste(Image.new("L", tile.size, 255), spot, tile)


def walk(sheet, path, long, stride, press):
    points = np.array(path, float)
    steps = np.hypot(*np.diff(points, axis=0).T)
    whole = np.concatenate([[0], np.cumsum(steps)])
    at, side = 0.15, 1
    while at < whole[-1]:
        x, z = (np.interp(at, whole, points[:, i]) for i in (0, 1))
        x2, z2 = (np.interp(at + 0.12, whole, points[:, i]) for i in (0, 1))
        x1, z1 = (np.interp(at - 0.12, whole, points[:, i]) for i in (0, 1))
        way = math.atan2(x2 - x1, -(z2 - z1)) # 0 is north.
        off = 0.085 * side + dice.normal(0, 0.012)
        foot(sheet, x + math.cos(way) * off, z + math.sin(way) * off, way + side * 0.1 + dice.normal(0, 0.05), long, side, press)
        at += stride * dice.uniform(0.9, 1.1)
        side = -side
    for one in (-1, 1): # And there they stopped.
        foot(sheet, points[-1][0] + one * 0.1, points[-1][1], one * 0.12, long, one, press)


def main():
    trod = Image.new("L", SIZE)
    office, three = (-8.2, -12.5), (-18, -10.1)
    for x, bend, long, stride, press in ((-13.75, 0.2, 0.29, 0.62, 235), (-13.95, -0.25, 0.26, 0.55, 205), (-13.6, 0.0, 0.31, 0.68, 150), (-14.1, 0.35, 0.28, 0.5, 120)):
        walk(trod, [office, (-9.2, -12.5 + bend * 0.3), (-11.4, -12.65 + bend), (-13.1, -12.95 + bend * 0.4), (x, -13.5)], long, stride, press)
    for x, bend, long, stride, press in ((-14.3, 0.2, 0.28, 0.6, 225), (-14.15, -0.2, 0.3, 0.64, 170), (-14.42, 0.05, 0.24, 0.48, 190)):
        walk(trod, [three, (-17.8 + bend, -11.0), (-16.4 + bend, -12.1), (-14.9, -13.1), (x, -13.5)], long, stride, press)
    prints = np.asarray(trod, float) / 255
    worn = np.asarray(trod.filter(ImageFilter.GaussianBlur(16)), float) / 255
    dust = 0.5 + 0.3 * clouds(24) + 0.2 * clouds(90)
    grain = dice.normal(0, 0.03, SIZE[::-1])
    alpha = np.clip((dust * 0.8 + grain) * (1 - 0.9 * prints) * (1 - 0.55 * np.minimum(worn * 1.4, 1)), 0, 1)
    sheet = np.dstack([np.full(alpha.shape, 210), np.round(alpha * 40) / 40 * 255]).astype(np.uint8)
    folder = ROOT / "art/textures/white_room_attempts"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet, "LA").save(folder / "dust.png", optimize=True)


if __name__ == "__main__":
    main()
