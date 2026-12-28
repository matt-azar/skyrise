#!/usr/bin/env python3
"""Draws the wallpapers and the carpet of B11 into art/textures/inferno_b11_*: tools/inferno/b11_papers.py

The gallery's paper has tall plumes on plum, and is stained and split where the wet got behind it.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ART = Path(__file__).resolve().parents[2] / "art/textures"
dice = np.random.default_rng(11)


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def cloud(n, size, seed=0):
    """Soft noise that repeats, from 0 to 1."""
    x = gaussian_filter(np.random.default_rng(seed).normal(size=(n, n)), size, mode="wrap")
    return (x - x.min()) / (x.max() - x.min())


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def write(name, color, height, rough, meters):
    n = len(color)
    folder = ART / name
    Image.fromarray((np.clip(color, 0, 1) * 255).astype("uint8")).save(folder / "color.jpg", quality=88)
    dot = meters / n
    x = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * dot)
    y = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / (2 * dot)
    way = np.dstack([-x, y, np.ones_like(x)])
    way /= np.linalg.norm(way, axis=2, keepdims=True)
    Image.fromarray(((way * .5 + .5) * 255).astype("uint8")).save(folder / "normal.jpg", quality=86)
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype("uint8")).resize((n // 2, n // 2)).save(folder / "roughness.jpg", quality=80)


def plumes(n, meters, wide, high, tall):
    """Rows of tall plumes, each row half a plume along and in front of the one above it. Returns the share of gold and how dark the ground is."""
    y, x = np.mgrid[0:n, 0:n] * meters / n
    y = meters - y
    gold, deep, seen = np.zeros((n, n)), np.zeros((n, n)), np.zeros((n, n), bool)
    row = np.floor(y / high)
    for back in range(int(np.ceil(tall / high)), -1, -1): # The lowest row that reaches here is in front.
        r = row - back
        low = y - r * high
        side = (x + (np.mod(r, 2)) * wide / 2) % wide - wide / 2
        a, c = side / (wide * .5), low / tall
        far = np.sqrt(np.clip(a * a / np.clip(1.02 - .25 * (1 - c), .1, 2) + c * c, 0, 9))
        inside = (far < 1) & ~seen
        seen |= inside
        line = np.zeros((n, n))
        dot = .0022
        for ring, thick in ((.985, 1.5), (.93, .7), (.60, 1.1), (.30, 1.0), (.24, .6)):
            line = np.maximum(line, 1 - step(thick, thick + 1, np.abs(far - ring) * wide * .5 / dot))
        angle = np.arctan2(side * 2.1, np.maximum(low, 1e-4))
        rays = np.abs(((angle / .17 + .5) % 1) - .5) * .17 * np.maximum(np.hypot(side, low), .02)
        band_ = ((far > .30) & (far < .60)) | ((far > .60) & (far < .93))
        line = np.maximum(line, band_ * (1 - step(.5, 1.5, rays / dot)) * .75)
        gold = np.where(inside, line, gold)
        deep = np.where(inside, .35 * far + .5 * step(.6, .93, far) * (np.cos(angle / .17 * 2 * np.pi) * .5 + .5) + .25 * (far < .24), deep)
    return gold, deep


def paper():
    n, m = 2048, 4.0
    gold, deep = plumes(n, m, .4, .4, .74)
    wet = cloud(n, 150, 1) * .6 + cloud(n, 45, 2) * .4
    stain = step(.56, .66, wet)
    tide = np.exp(-((wet - .57) / .012) ** 2)
    fine = cloud(n, 1.4, 3) - .5
    color = rgb("3b2342")[None, None] * (1 - deep[..., None]) + rgb("6d4668")[None, None] * deep[..., None]
    worn = .55 + .45 * step(.3, .55, cloud(n, 9, 4))
    metal = (gold * worn * (1 - .55 * stain))[..., None]
    color = color * (1 - metal) + rgb("a5834f")[None, None] * metal
    color *= (1 + .16 * fine + .12 * (cloud(n, 60, 5) - .5))[..., None]
    color = color * (1 - .34 * stain[..., None]) + stain[..., None] * rgb("6b4a35") * .13
    color = color * (1 - .4 * tide[..., None]) + tide[..., None] * rgb("3a2418") * .3
    seam = np.minimum((np.arange(n) * m / n) % .5, .5 - (np.arange(n) * m / n) % .5)[None]
    color *= (1 - .3 * np.exp(-(seam / .0015) ** 2))[..., None]
    write("inferno_b11_paper", color, gold * .0006 + fine * .0004 + gaussian_filter(stain, 6, mode="wrap") * .0015 * cloud(n, 12, 6) - .0006 * np.exp(-(seam / .002) ** 2), .8 - .38 * gold + .1 * fine, m)


def room():
    """The bedrooms': faded rose with narrow stripes."""
    n, m = 1024, 2.0
    x = np.arange(n)[None] * m / n
    stripe = step(.4, .5, np.abs((x / .125) % 1 - .5) * 2) * np.ones((n, 1))
    line = np.exp(-((np.abs((x / .125) % 1 - .5) * .125 - .031) / .0016) ** 2) * np.ones((n, 1))
    fine = cloud(n, 1.2, 7) - .5
    age = cloud(n, 90, 8)
    color = rgb("b58a86")[None, None] * (1 - stripe[..., None]) + rgb("a27478")[None, None] * stripe[..., None]
    color = color * (1 - .6 * line[..., None]) + rgb("c7a468") * .6 * line[..., None]
    color *= (1 + .12 * fine + .22 * (age - .5))[..., None]
    write("inferno_b11_paper_room", color, line * .0004 + fine * .0004, .82 - .3 * line, m)


def carpet():
    """The hotel's carpet, in wine and violet, and trodden."""
    was = np.asarray(Image.open(ART / "hotel_carpet/color.jpg").convert("RGB"), float) / 255
    n = len(was)
    green = np.clip((was[..., 1] - was[..., 0]) * 6 + .3, 0, 1)
    light = was.mean(2, keepdims=True)
    ground = rgb("3a2c4c") * light / .2
    color = was * np.array([.74, .66, .86]) * (1 - green[..., None]) + ground * green[..., None]
    color = color * (.9 + .25 * cloud(n, 50, 9)[..., None])
    folder = ART / "inferno_b11_carpet"
    Image.fromarray((np.clip(color, 0, 1) * 255).astype("uint8")).save(folder / "color.jpg", quality=88)



def cracks(n, count, long, seed):
    """Thin lines that wander and fork, and repeat at the edges."""
    out = np.zeros((n, n))
    own = np.random.default_rng(seed)
    heads = [(own.uniform(0, n), own.uniform(0, n), own.uniform(0, 6.3), long * own.uniform(.4, 1), 1.0) for _ in range(count)]
    while heads:
        x, y, a, left, strong = heads.pop()
        main = a
        while left > 0:
            out[int(y) % n, int(x) % n] = max(out[int(y) % n, int(x) % n], strong * min(1, left / 60))
            main += own.normal(0, .012)
            a = main + (a - main) * .93 + own.normal(0, .13)
            x += np.cos(a)
            y += np.sin(a)
            left -= 1
            if own.random() < .004 and strong > .4:
                heads.append((x, y, a + own.choice([-1, 1]) * own.uniform(.5, 1.2), left * .6, strong * .7))
    return out


def plaster(name, ground, wet, share, seed, split):
    """A ceiling that water has come through: tide lines round brown islands, and cracks."""
    n, m = 2048, 4.0
    soft = cloud(n, 130, seed) * .62 + cloud(n, 38, seed + 1) * .3 + cloud(n, 10, seed + 2) * .08
    edge = np.quantile(soft, 1 - share)
    stain = step(edge, edge + .10, soft)
    tides = sum(np.exp(-((soft - edge - d) / w) ** 2) * k for d, w, k in ((0, .006, 1), (.035, .004, .6), (.075, .004, .4)))
    fine = cloud(n, 1.3, seed + 3) - .5
    lines = cracks(n, split, 900, seed)
    thin = np.clip(gaussian_filter(lines, .8, mode="wrap") * 2.2, 0, 1)
    color = rgb(ground)[None, None] * (1 + .10 * fine + .22 * (cloud(n, 80, seed + 4) - .5))[..., None]
    brown = rgb(wet)[None, None]
    color = color * (1 - .55 * stain[..., None]) + color * brown * 1.5 * .55 * stain[..., None]
    color = color * (1 - .42 * np.clip(tides, 0, 1)[..., None] * (1 - brown))
    color *= (1 - .6 * thin)[..., None]
    write(name, color, fine * .0012 - gaussian_filter(lines, 1.2, mode="wrap") * .004 + cloud(n, 20, seed + 5) * .004, .86 - .3 * stain, m)


if __name__ == "__main__":
    ART.mkdir(exist_ok=True)
    for name in ("paper", "paper_room", "carpet", "plaster"):
        (ART / f"inferno_b11_{name}").mkdir(exist_ok=True)
    paper()
    room()
    carpet()
    plaster("inferno_b11_plaster", "c3b6b4", "80694f", .14, 21, 12)
