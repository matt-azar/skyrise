#!/usr/bin/env python3
"""Paints the Pequod's textures: wood grain, planking, rope, sailcloth and the canvas sky over her.

  tools/assets/moby_ship.py [name ...]

Writes art/textures/moby_ship/. Needs numpy, scipy and Pillow. All of them tile, but for the sky,
which covers the whole ceiling (40 by 13.7 m) once. Afterwards: tools/assets/compress.py art/textures/moby_ship
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates

FONT = Path(__file__).resolve().parents[2] / "art/fonts/serif_bold.ttf"
OUT = Path(__file__).resolve().parents[2] / "art/textures/moby_ship"


def noise(shape, scale, seed, octaves=4, fall=0.5):
    """Smooth tiling noise from 0 to 1. scale is the size of a blob in pixels, one number or (down, across)."""
    rng = np.random.default_rng(seed)
    down, across = scale if isinstance(scale, tuple) else (scale, scale)
    out = np.zeros(shape)
    for i in range(octaves):
        out += fall ** i * _unit(gaussian_filter(rng.standard_normal(shape), (down / 2 ** i, across / 2 ** i), mode="wrap"))
    return np.clip(0.5 + _unit(out) * 0.2, 0, 1)


def _unit(a):
    return (a - a.mean()) / (a.std() + 1e-9)


def mix(a, b, t):
    t = np.asarray(t)[..., None] if np.ndim(t) == 2 else t
    return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t


def rgb(color):
    return np.array([int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def save(name, picture, quality=90):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / f"{name}.jpg", quality=quality)


def save_normal(name, height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    save(name, n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5, 92)


def fibers(shape, seed, bend=22):
    """Wood grain that runs along the picture's width."""
    warp = (noise(shape, (90, 160), seed, 3) - 0.5) * bend
    fine = gaussian_filter(np.random.default_rng(seed + 1).standard_normal(shape), (0.9, 60), mode="wrap")
    broad = gaussian_filter(np.random.default_rng(seed + 2).standard_normal(shape), (5, 170), mode="wrap")
    y, x = np.mgrid[0:shape[0], 0:shape[1]].astype(float)
    grain = _unit(fine) * 0.5 + _unit(broad) * 0.5
    return map_coordinates(grain, [y + warp, x], order=1, mode="grid-wrap")


def grain():
    """Bare weathered wood, pale enough to be tinted. 1 m along by 0.5 m across."""
    shape = (512, 1024)
    g = fibers(shape, 3)
    checks = gaussian_filter(np.random.default_rng(9).standard_normal(shape), (0.8, 40), mode="wrap")
    checks = np.clip((_unit(checks) - 2.1) * 1.2, 0, 1) # Cracks along the grain.
    stain = noise(shape, 60, 12)
    tone = np.clip(0.80 + g * 0.075 + (stain - 0.5) * 0.18, 0, 1)
    picture = tone[..., None] * mix(rgb("f4eee4"), rgb("e6d9c4"), stain) * (1 - 0.6 * checks[..., None])
    save("grain", picture)
    save_normal("grain_normal", gaussian_filter(g * 0.06 - checks * 0.7, 0.7, mode="wrap"), 2.2)


def planks():
    """Planking, 8 planks of 0.16 m across by 4 m along, with pitched seams and trenails. Pale, to be tinted."""
    shape = (1024, 2048)
    wide = shape[0] // 8
    rng = np.random.default_rng(21)
    picture = np.zeros((*shape, 3))
    height = np.zeros(shape)
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    for i in range(8):
        rows = slice(i * wide, (i + 1) * wide)
        butt = (rng.integers(0, 4) * 512 + 256 * (i % 2) + 90) % shape[1]
        along = np.roll(np.arange(shape[1]), butt)
        for half in range(2): # Two lengths of plank to a row.
            part = (along // 1024) == half
            g = fibers((wide, shape[1]), 100 + i * 7 + half)
            tone = 0.77 + rng.uniform(-0.09, 0.07) + g * 0.07
            tint = mix(rgb("f1ece2"), rgb("d9c8ac"), rng.uniform(0, 1))
            row = tone[..., None] * tint
            picture[rows][:, part] = row[:, part]
            height[rows][:, part] = (g * 0.05 + rng.uniform(-0.1, 0.1))[:, part]
        inside = np.minimum(y[rows] - i * wide, (i + 1) * wide - 1 - y[rows])
        ends = np.minimum((x[rows] - butt) % 1024, 1023 - (x[rows] - butt) % 1024)
        wander = gaussian_filter1d(rng.standard_normal(shape[1]), 40, mode="wrap")
        seam = np.clip(1.0 - (np.minimum(inside, ends * 1.0) - 2.6 - wander * 6) / 1.6, 0, 1)
        worn = np.clip(1.0 - inside / 16, 0, 1) ** 2 * 0.16
        picture[rows] *= (1 - worn)[..., None]
        picture[rows] = mix(picture[rows], rgb("1d1a17"), seam * 0.92)
        height[rows] += -seam * 0.8 - np.clip(1 - inside / 9, 0, 1) ** 2 * 0.35
        for k in range(8): # Trenails and nail heads, two to a beam.
            for across in (0.27, 0.73):
                cx, cy = (k * 256 + 128 + rng.uniform(-6, 6)), i * wide + across * wide + rng.uniform(-3, 3)
                far = np.hypot(x[rows] - cx, y[rows] - cy)
                nail = np.clip(6.5 - far, 0, 1)
                ring = np.clip(2 - np.abs(far - 6.5), 0, 1)
                picture[rows] = mix(picture[rows], rgb("7d6a50"), nail * 0.6)
                picture[rows] = mix(picture[rows], rgb("2c2620"), ring * 0.55)
    dirt = noise(shape, 110, 30)
    salt = np.clip((noise(shape, (30, 90), 31) - 0.62) * 3, 0, 1)
    picture *= (0.78 + 0.34 * dirt)[..., None]
    picture = mix(picture, rgb("d8d6cf"), salt * 0.35)
    save("planks", picture, 88)
    save_normal("planks_normal", gaussian_filter(height, 0.8, mode="wrap"), 2.0)


def rope():
    """Three-strand hemp. Across the picture is once around, down it is along the rope."""
    y, x = np.mgrid[0:256, 0:128].astype(float)
    turn = (x / 128 * 3 + y / 256 * 6) % 1.0
    strand = np.sin(turn * np.pi)
    yarn = 0.5 + 0.5 * np.sin((x / 128 * 3 - y / 256 * 30) * 2 * np.pi)
    height = np.sqrt(strand) + yarn * 0.08
    shade = 0.36 + 0.6 * np.sqrt(strand) + (yarn - 0.5) * 0.1 + (noise((256, 128), 5, 5) - 0.5) * 0.2
    save("rope", shade[..., None] * rgb("efe3cc"))
    save_normal("rope_normal", height, 1.6)


def sail():
    """Old sailcloth, 4 m square: cloths 0.6 m wide sewn together, patched, stained and salted."""
    size = 1024
    y, x = np.mgrid[0:size, 0:size].astype(float)
    rng = np.random.default_rng(44)
    weave = rng.standard_normal((size, size))
    weave = _unit(gaussian_filter(weave, (0.6, 5), mode="wrap")) + _unit(gaussian_filter(rng.standard_normal((size, size)), (5, 0.6), mode="wrap"))
    tone = 0.84 + weave * 0.012
    cloth = 7
    column = (x / size * cloth).astype(int)
    tones = rng.uniform(-0.045, 0.04, cloth)
    tone += tones[column]
    picture = tone[..., None] * mix(rgb("f3e8cf"), rgb("e3d3b2"), noise((size, size), 130, 45))
    height = weave * 0.03
    edge = np.minimum((x / size * cloth) % 1, 1 - (x / size * cloth) % 1) * size / cloth
    seam = np.clip(4.5 - edge, 0, 1)
    stitch = np.clip(1.3 - np.abs(edge - 4), 0, 1) * ((y % 9) < 5)
    picture = mix(picture, picture * 0.8, seam)
    height += seam * 0.5
    for _ in range(9): # Patches, each darned in its own way.
        w, h = rng.uniform(40, 150), rng.uniform(40, 130)
        cx, cy = rng.uniform(90, size - 90), rng.uniform(90, size - 90)
        lean = rng.uniform(-0.12, 0.12)
        dx, dy = (x - cx) + (y - cy) * lean, (y - cy) - (x - cx) * lean
        inside = np.clip(np.minimum(w / 2 - np.abs(dx), h / 2 - np.abs(dy)), -2, 30)
        on = np.clip(inside, 0, 1)
        tint = mix(rgb("f6edd8"), rgb("b9a581"), rng.uniform(0, 1))
        picture = mix(picture, tint * (0.80 + weave[..., None] * 0.02), on * 0.75)
        sewn = np.clip(1.4 - np.abs(inside - 5), 0, 1) * (((dx + dy) % 9) < 5)
        stitch = np.maximum(stitch, sewn)
        height += on * 0.5
    picture = mix(picture, rgb("6d5a3e"), stitch * 0.6)
    mildew = np.clip((noise((size, size), 24, 46) - 0.6) * 3, 0, 1) * np.clip((noise((size, size), 120, 47) - 0.45) * 3, 0, 1)
    rust = np.clip((noise((size, size), (90, 14), 48) - 0.68) * 3, 0, 1)
    picture = mix(picture, rgb("83806c"), mildew * 0.4)
    picture = mix(picture, rgb("a97a4a"), rust * 0.28)
    save("sail", picture)
    save_normal("sail_normal", gaussian_filter(height, 0.7, mode="wrap"), 1.3)


def sky():
    """A snow sky at dusk, painted on canvas in long strips, as a panorama theater would. x is east, down is south."""
    w, h = 3072, 1052
    y, x = np.mgrid[0:h, 0:w] / np.array([h, w]).reshape(2, 1, 1)
    # The light is going in the west (left), and Manhattan's glow comes up along the south (bottom).
    base = mix(rgb("33455f"), rgb("16233a"), np.clip(x * 1.25, 0, 1))
    base = mix(base, rgb("4d5f77"), np.clip((y - 0.45) / 0.55, 0, 1) ** 1.6 * 0.75)
    west = np.exp(-((x + 0.02) / 0.24) ** 2) * np.exp(-((y - 0.75) / 0.45) ** 2)
    base = mix(base, rgb("a58a80"), west * 0.55)
    warp = noise((h, w), 120, 60, 3)
    billow = noise((h, w), (46, 120), 61, 6, 0.62)
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    billow = map_coordinates(billow, [yy + (warp - 0.5) * 220, xx + (warp - 0.5) * 150], order=1, mode="grid-wrap")
    cover = np.clip((billow - 0.40) * 3.0, 0, 1)
    lit = np.clip(0.5 + _unit(gaussian_filter(billow, 5) - np.roll(gaussian_filter(billow, 5), (-16, 12), (0, 1))) * 0.24, 0, 1)
    cloud = mix(rgb("29374d"), rgb("7f8da1"), lit)
    cloud = mix(cloud, rgb("c09a88"), np.clip(west * 1.2, 0, 1) * lit * 0.6)
    picture = mix(base, cloud, cover * 0.8)
    brush = _unit(gaussian_filter(np.random.default_rng(62).standard_normal((h, w)), (1.2, 16))) # Strokes of a wide brush.
    picture *= (1 + brush * 0.022)[..., None]
    rng = np.random.default_rng(64)
    clear = 1 - gaussian_filter(cover, 3)
    for _ in range(420):
        sx, sy = rng.integers(8, w - 8), rng.integers(8, h - 8)
        if clear[sy, sx] < 0.55:
            continue
        r = rng.uniform(0.7, 1.7) * (1.7 if rng.random() < 0.06 else 1)
        yy, xx = np.mgrid[sy - 7:sy + 8, sx - 7:sx + 8]
        dot = np.clip(r + 0.5 - np.hypot(xx - sx, yy - sy), 0, 1) * rng.uniform(0.45, 0.95) * clear[sy, sx]
        picture[sy - 7:sy + 8, sx - 7:sx + 8] = mix(picture[sy - 7:sy + 8, sx - 7:sx + 8], rgb("e9e6da"), dot)
    # The canvas itself: seams every 3 m, a few puckers and water stains.
    strip = w * 3.0 / 40
    away = np.abs((x * w + strip / 2) % strip - strip / 2)
    pucker = gaussian_filter1d(np.random.default_rng(63).standard_normal((h, 1)), 9, axis=0) * 6
    picture *= (1 - 0.20 * np.exp(-(away / 1.8) ** 2) + 0.05 * np.exp(-((away - 5) / 4) ** 2))[..., None]
    picture *= (1 + 0.10 * _unit(np.tile(pucker, (1, w))) * np.exp(-(away / 30) ** 2) * 0.5)[..., None]
    stain = noise((h, w), 70, 66)
    ring = np.exp(-((stain - 0.72) / 0.012) ** 2)
    picture *= (1 - ring * 0.05)[..., None]
    save("sky", picture, 90)


def ripples():
    """Small waves for the basin, 4 m square, as a normal map."""
    size = 512
    h = sum(noise((size, size), s, 70 + s, 3) * w for s, w in ((26, 1.0), (11, 0.35)))
    save_normal("ripples", h, 9.0)


def card():
    """The compass card: thirty-two points, a fleur-de-lis at north, inked by hand on old paper."""
    from PIL import ImageDraw, ImageFont
    size = 1536
    im = Image.new("RGB", (size, size), "#d9cba6")
    d = ImageDraw.Draw(im)
    c = size / 2
    ink, red = "#241d17", "#6e2a22"

    def at(a, r):
        return c + math.sin(math.radians(a)) * r, c - math.cos(math.radians(a)) * r

    for r, w in ((750, 10), (700, 4), (560, 4), (190, 4)):
        d.ellipse([c - r, c - r, c + r, c + r], outline=ink, width=w)
    for i in range(128):
        a = i * 360 / 128
        d.line([at(a, 700), at(a, 750 if i % 4 else 736)], fill=ink, width=9 if i % 4 == 0 else 4)
    # Rhumbs from the smallest to the greatest
    for count, off, r, w in ((16, 0.5, 430, 4.4), (8, 0.5, 540, 6), (4, 0.5, 600, 9), (4, 0, 690, 12)):
        for i in range(count):
            a = (i + off) * 360 / count
            for s, fill in ((-1, ink), (1, "#cdbd94")):
                d.polygon([(c, c), at(a + s * w, r * 0.34), at(a, r)], fill=fill, outline=ink)
    serif = lambda s: ImageFont.truetype(str(FONT), s)
    names = ["N", "N b E", "NNE", "NE b N", "NE", "NE b E", "ENE", "E b N", "E", "E b S", "ESE", "SE b E", "SE", "SE b S", "SSE", "S b E",
             "S", "S b W", "SSW", "SW b S", "SW", "SW b W", "WSW", "W b S", "W", "W b N", "WNW", "NW b W", "NW", "NW b N", "NNW", "N b W"]
    for i, name in enumerate(names):
        if i == 0:
            continue
        f = serif(112 if i % 8 == 0 else 74 if i % 4 == 0 else 46 if i % 2 == 0 else 30)
        box = d.textbbox((0, 0), name, font=f)
        w, h = box[2] - box[0] + 12, box[3] - box[1] + 12
        t = Image.new("L", (w, h))
        ImageDraw.Draw(t).text((6 - box[0], 6 - box[1]), name, font=f, fill=255)
        t = t.rotate(-i * 11.25, expand=True, resample=Image.BICUBIC)
        x, y = at(i * 11.25, 628)
        if i % 8 == 0:
            d.ellipse([x - 58, y - 58, x + 58, y + 58], fill="#d9cba6")
        im.paste(ink, (int(x - t.width / 2), int(y - t.height / 2)), t)
    # North's lily
    x, y = c, c - 628
    d.ellipse([x - 62, y - 66, x + 62, y + 66], fill="#d9cba6")
    d.polygon([(x, y - 74), (x + 20, y - 30), (x + 12, y + 22), (x - 12, y + 22), (x - 20, y - 30)], fill=red)
    for s in (-1, 1):
        d.chord([x + s * 34 - 28, y - 44, x + s * 34 + 28, y + 22], 0, 360, fill=red)
        d.ellipse([x + s * 44 - 22, y - 26, x + s * 44 + 22, y + 26], fill="#d9cba6")
    d.rectangle([x - 40, y + 18, x + 40, y + 30], fill=red)
    d.polygon([(x - 12, y + 30), (x + 12, y + 30), (x, y + 62)], fill=red)
    a = np.asarray(im.resize((768, 768), Image.LANCZOS)) / 255
    age = noise((768, 768), 70, 81)
    a = a * (0.86 + 0.22 * age)[..., None]
    fox = np.clip((noise((768, 768), 9, 82) - 0.78) * 5, 0, 1)
    save("card", mix(a, rgb("8a6a3e"), fox * 0.5), 90)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["grain", "planks", "rope", "sail", "sky", "ripples", "card"]:
        globals()[name]()
