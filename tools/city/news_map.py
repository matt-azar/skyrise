#!/usr/bin/env python3
"""Draws the newsroom's wall map of Manhattan, art/pictures/tv_manhattan.png, from
the outlines in data/city. Needs Pillow, numpy and scipy.

The map runs up the avenues, as the city data does: up is uptown.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
WEST, NORTH, EAST, SOUTH = -1900, -1800, 3500, 2450  # metres from the tower
SIZE = (1270, 1000)
PAPER, WATER, LINE = (226, 216, 192), (47, 111, 115), (247, 240, 222)
BLOCK, TALL, COAST = (199, 154, 58), (201, 101, 42), (20, 33, 61)


def main():
    big = (SIZE[0] * 2, SIZE[1] * 2)
    scale = big[0] / (EAST - WEST)

    def spots(flat):
        return [((x / 10 - WEST) * scale, (z / 10 - NORTH) * scale) for x, z in zip(flat[::2], flat[1::2])]

    buildings = json.loads((ROOT / "data/city/buildings.json").read_text())["buildings"]
    streets = json.loads((ROOT / "data/city/streets.json").read_text())["streets"]
    mask = Image.new("L", big)
    draw = ImageDraw.Draw(mask)
    for one in buildings:
        draw.polygon(spots(one[3]), fill=255)
    for one in streets:
        draw.line(spots(one[2]), fill=255, width=6)
    # The island is wherever there are buildings or streets, with the gaps closed.
    land = np.array(mask) > 0
    near = ndimage.distance_transform_edt(~land) < 60
    solid = ndimage.binary_fill_holes(near)
    inner = ndimage.distance_transform_edt(solid) > 52
    names, count = ndimage.label(inner)
    sizes = ndimage.sum(inner, names, range(1, count + 1))
    island = names == 1 + int(np.argmax(sizes))
    smooth = ndimage.gaussian_filter(island.astype(float), 7) > 0.5
    picture = np.zeros((big[1], big[0], 3), np.uint8)
    picture[:] = WATER
    far = ndimage.distance_transform_edt(~smooth)
    for ring in (14, 30, 50):
        picture[(far > ring) & (far < ring + 1.6)] = (88, 146, 146)
    picture[smooth] = PAPER
    picture[(far > 0) & (far < 4)] = COAST
    image = Image.fromarray(picture)
    draw = ImageDraw.Draw(image)
    for one in streets:
        draw.line(spots(one[2]), fill=LINE, width=7)
    for one in buildings:
        middle = spots(one[3])
        x, y = int(np.mean([p[0] for p in middle])), int(np.mean([p[1] for p in middle]))
        if 0 <= x < big[0] and 0 <= y < big[1] and smooth[y, x]:
            draw.polygon(middle, fill=TALL if one[2] > 110 else BLOCK)
    image = image.resize(SIZE, Image.LANCZOS).quantize(48, dither=Image.Dither.NONE)
    out = ROOT / "art/pictures/tv_manhattan.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    image.save(out, optimize=True)
    print(out, out.stat().st_size)


main()
