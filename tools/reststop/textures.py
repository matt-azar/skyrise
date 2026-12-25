#!/usr/bin/env python3
"""Draws the rest stop's painted block, wall paneling, bath tile, mat and corduroy, with their bumps.

  python3 tools/reststop/textures.py [block paneling tile coir pile]

They go to art/textures/reststop_<name>/. The paneling is cut from the walnut in
art/textures/reststop_walnut. Every texture repeats without a seam. Needs numpy, scipy and Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures"


def noise(shape, size, seed, stretch=1.0):
    """Soft noise of about `size` dots that repeats, from -1 to 1. `stretch` pulls it upright."""
    got = gaussian_filter(np.random.default_rng(seed).normal(size=shape), (size * stretch, size), mode="wrap")
    return got / np.abs(got).max()


def step(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def normal(height, dots_a_meter):
    """Bumps from a height in meters."""
    down, across = [(np.roll(height, -1, a) - np.roll(height, 1, a)) / 2 * dots_a_meter for a in (0, 1)]
    n = np.dstack([-across, down, np.ones_like(height)])
    return n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5


def save(name, kind, picture):
    folder = OUT / f"reststop_{name}"
    folder.mkdir(exist_ok=True)
    if picture.ndim == 2:
        picture = np.dstack([picture] * 3)
    Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8)).save(folder / f"{kind}.jpg", quality=88, optimize=True)


def block():
    """Concrete block under many coats of paint: 16 by 8 inch faces, 1.6256 m to a side."""
    n, side = 1024, 1.6256
    v, u = np.mgrid[0:n, 0:n] / n * side
    u += .0012 * noise((n, n), 30, 1)
    v += .0012 * noise((n, n), 30, 2)
    row = np.floor(v / .2032).astype(int)
    u = u + (row % 2) * .2032
    wide, high = u % .4064, v % .2032
    edge = np.minimum(np.minimum(wide, .4064 - wide), np.minimum(high, .2032 - high))
    face = step(edge, .002, .0085)
    which = (np.floor(u / .4064).astype(int) % 4) * 17 + row
    lean = np.random.default_rng(5).normal(size=(200, 3))[which]
    height = .0022 * face + face * (.0003 * lean[..., 0] + .0010 * lean[..., 1] * (wide - .2) + .0014 * lean[..., 2] * (high - .1))
    grit = noise((n, n), 1.6, 3)
    pits = step(noise((n, n), 2.6, 4), .42, .7) * face
    height += face * .00028 * grit + .00010 * noise((n, n), 9, 6) - .0009 * pits
    save("block", "normal", normal(height, n / side))
    dirt = 1 - .05 * step(-noise((n, n), 60, 7), .1, .9) - .13 * (1 - face) - .16 * pits + .012 * lean[..., 0] * face
    save("block", "color", dirt[..., None] * np.array([.94, .955, .94]))


def paneling():
    """A printed walnut sheet with grooves at odd widths: 1.2192 m wide and 1.8 m high."""
    wide, high, side = 832, 1024, 1.2192
    wood = np.asarray(Image.open(OUT / "reststop_walnut/color.jpg").convert("RGB")) / 255.0
    edges = np.array([0, 4, 12, 18, 28, 32, 40, 48]) * .0254
    x = np.arange(wide) / wide * side
    out, height = np.zeros((high, wide, 3)), np.zeros((high, wide))
    dice = np.random.default_rng(8)
    for low, top in zip(edges, edges[1:]):
        columns = np.where((x >= low) & (x < top))[0]
        away, drop, bright = dice.integers(0, wood.shape[1]), dice.integers(0, high), dice.uniform(.86, 1.1)
        source = (away + ((x[columns] - low) / 1.8 * wood.shape[1]).astype(int)) % wood.shape[1]
        plank = np.roll(wood, drop, 0)[:, source]
        out[:, columns] = plank * bright
    gap = np.min([np.abs(((x - e + side / 2) % side) - side / 2) for e in edges], axis=0)
    groove = step(gap, .0016, .0036)
    grain = out.mean(2)
    # Darker and redder than the photograph, with the grain drawn harder.
    out = ((grain / grain.mean()) ** 1.7)[..., None] * np.array([.44, .27, .15])
    save("paneling", "color", out * (.22 + .78 * groove)[None, :, None])
    height = .0016 * groove[None, :] + .00035 * (grain - grain.mean())
    save("paneling", "normal", normal(np.broadcast_to(height, (high, wide)), wide / side))


def tile():
    """Glazed 4 1/4 inch wall tile, eight to a side: 0.88 m."""
    n, side = 1024, .88
    v, u = np.mgrid[0:n, 0:n] / n * side
    across, up = u % .11, v % .11
    edge = np.minimum(np.minimum(across, .11 - across), np.minimum(up, .11 - up))
    face = step(edge, .0011, .0034)
    which = np.floor(u / .11).astype(int) * 8 + np.floor(v / .11).astype(int)
    lean = np.random.default_rng(11).normal(size=(64, 3))[which]
    height = .0014 * face + face * (.0026 * lean[..., 0] * (across - .055) + .0026 * lean[..., 1] * (up - .055) + .00008 * noise((n, n), 14, 12))
    save("tile", "normal", normal(height, n / side))
    grout = np.array([.60, .61, .58])
    glaze = np.array([.93, .95, .93]) * (1 + .014 * lean[..., 2])[..., None]
    save("tile", "color", grout * (1 - face[..., None]) * (1 + .1 * noise((n, n), 20, 13))[..., None] + glaze * face[..., None])
    save("tile", "roughness", .8 - .66 * face)


def coir():
    """The cut ends of a coir mat, a quarter meter to a side."""
    n, side = 512, .25
    tufts = noise((n, n), 1.3, 21) * .75 + noise((n, n), 3.2, 22) * .5 + noise((n, n), 22, 23) * .12
    tufts = (tufts - tufts.min()) / (tufts.max() - tufts.min())
    save("coir", "normal", normal(.0065 * tufts, n / side))
    lone = np.random.default_rng(24).uniform(.8, 1.2, (n, n))
    lone = gaussian_filter(lone, .7, mode="wrap")
    shade = (.12 + 1.05 * step(tufts, .18, .85)) * lone
    save("coir", "color", shade[..., None] * np.array([.64, .47, .29]) * (1 + .1 * noise((n, n), 3, 25))[..., None])


def pile():
    """Looped upholstery cloth with a woven slub, a fifth of a meter to a side. Colored by its material."""
    n, side = 512, .2
    v, u = np.mgrid[0:n, 0:n] / n
    u = u + .0022 * noise((n, n), 7, 31)
    v = v + .0022 * noise((n, n), 7, 32)
    count = 64
    over = np.sin(np.pi * 2 * count / 2 * u) * np.sin(np.pi * 2 * count / 2 * v)
    loops = np.abs(np.sin(np.pi * count * u)) * step(over, -.2, .4) + np.abs(np.sin(np.pi * count * v)) * step(-over, -.2, .4)
    loops *= 1 + .25 * noise((n, n), 3, 33, 6) + .25 * noise((n, n), 2, 34)
    save("pile", "normal", normal(.0011 * loops, n / side))
    save("pile", "color", (.6 + .36 * np.clip(loops, 0, 1.2) + .07 * noise((n, n), 3, 35, 8))[..., None] * np.ones(3))


for one in sys.argv[1:] or ["block", "paneling", "tile", "coir", "pile"]:
    globals()[one]()
    print("drew", one)
