#!/usr/bin/env python3
"""Paints what B17 needs, in art/textures/inferno_b17/.

  tools/inferno/b17_art.py

peel.png   a plan of the ceiling: red how far it is to where the gilding has come off, green the light of the coves on
           it, blue the light of the desk lamps at the height of a desk
way.png    the same plan: from which side the coves light it, in red (x) and green (z)
door.png   the glass of a door, with its lettering
paper.png  what lies on every desk
peel.png and way.png are measures, not pictures: their import settings stay uncompressed, with mipmaps.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import b17_plan as plan

OUT = ROOT / "art/textures/inferno_b17"
WEST, NORTH, WIDE = -19.0, -6.0, 38.0 # The square that the plans cover.
font = lambda name, size: ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def soft(n, scale, seed):
    """Smooth noise, 0 to 1, in blobs of about `scale` dots."""
    r = np.random.default_rng(seed).random((int(n / scale) + 4,) * 2)
    big = ndimage.zoom(r, scale, order=3)[int(scale):int(scale) + n, int(scale):int(scale) + n]
    return big


def grid(n):
    c = (np.arange(n) + .5) / n * WIDE
    return np.meshgrid(c + WEST, c + NORTH)


def peel(n=1024):
    x, z = grid(n)
    m = n / WIDE
    cloud = soft(n, 2.6 * m, 171) * .55 + soft(n, 1.1 * m, 172) * .30 + soft(n, .35 * m, 173) * .15
    cloud = (np.argsort(np.argsort(cloud, axis=None)) / cloud.size).reshape(cloud.shape) # Even shares, so that `much` is a share.
    east = np.clip((x + 9) / 22, 0, 1)
    south = np.clip((z - 10) / 14, 0, 1)
    much = .10 + .30 * south * (1 - east) + .52 * east
    much = np.where(x > 8, np.maximum(much, .62), much)
    much = np.where((x > 7.6) & (z < 1.6), 1.2, much) # The board room has lost all of it.
    much *= np.clip((np.hypot(x + 9, z - 9) - 2.5) / 8, 0, 1) # Hardly any where the player arrives.
    gone = cloud < much
    sdf = (ndimage.distance_transform_edt(gone) - ndimage.distance_transform_edt(~gone)) / m
    return np.clip(sdf / 2 + .5, 0, 1)


def coves(n=512):
    x, z = grid(n)
    dice = np.random.default_rng(9)
    lines = [(r, plan.TOP, 1.0) for r in plan.runs()]
    lines += [((-17.7, 1.6, -17.7, 28.7), plan.LEDGE, .55), ((17.7, 1.6, 17.7, 28.7), plan.LEDGE, .55), ((-17.7, 28.7, 17.7, 28.7), plan.LEDGE, .55), ((-7.8, 1.7, 7.8, 1.7), plan.LEDGE, .8), ((-17.7, 1.6, -8, 1.6), plan.LEDGE, .55)]
    total, wx, wz = np.zeros_like(x), np.zeros_like(x), np.zeros_like(x)
    for (x0, z0, x1, z1), y, power in lines:
        long = math.hypot(x1 - x0, z1 - z0)
        count = max(1, round(long / .3))
        for i in range(count):
            t = (i + .5) / count
            tube = int(t * long / 1.2) # Some of the tubes are out, more of them in the east.
            sx, sz = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
            own = np.random.default_rng(int(abs(x0 * 37 + z0 * 91 + x1 * 13)) * 100 + tube).random()
            out = own < (.10 if sx < 3 else .30)
            if (sx > 6 and sz > 17.5): # The way on is the best lit.
                out = False
            if out:
                continue
            b = power * (1.5 if sx > 6 and sz > 17.5 else 1.0) * long / count
            dx, dz, up = sx - x, sz - z, max(plan.HIGH - .2 - y, .55)
            q = dx * dx + dz * dz + up * up
            light = b * up / q ** 1.5
            total += light
            wx += light * dx / np.sqrt(q)
            wz += light * dz / np.sqrt(q)
    low = np.zeros_like(x)
    for lx, lz in plan.lamps():
        d2 = (x - lx) ** 2 + (z - lz) ** 2
        low += .16 / (.16 + d2) ** 1.0 * np.exp(-d2 / 3.0)
    return total, wx / np.maximum(total, 1e-6), wz / np.maximum(total, 1e-6), low


def door():
    """0.62 x 1.0 m of sandblasted glass."""
    w, h = 620, 1000
    a = np.full((h, w, 3), (176, 182, 170), float)
    dice = np.random.default_rng(4)
    a += ndimage.gaussian_filter(dice.normal(0, 1, (h, w)), 1.2)[..., None] * 9 + ndimage.gaussian_filter(dice.normal(0, 1, (h, w)), 60)[..., None] * 700
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for size, y, text in ((74, 330, "VICE"), (74, 418, "PRESIDENT")):
        for dx, dy, ink in ((3, 3, "#8f9488"), (0, 0, "#15130f")):
            d.text((w / 2 + dx, y + dy), text, font=font("deco", size), fill=ink, anchor="mm")
        d.text((w / 2 - 1, y - 1), text, font=font("deco", size), fill="#8a6a2c", anchor="mm", stroke_width=0)
        d.text((w / 2, y), text, font=font("deco", size), fill=None or "#a07c36", anchor="mm", stroke_width=2, stroke_fill="#15130f")
    d.rectangle([26, 26, w - 27, h - 27], outline="#8f9488", width=5)
    im.save(OUT / "door.png")


LETTER = ["Memorandum", "", "To the directors", "From the Vice President", "", "The figures for the third quarter are", "attached. They agree with the figures for", "the second quarter.", "", "Please sign both copies and return them", "to this office by noon."]


def paper():
    """Two sheets side by side on one picture: the letter and a page of figures."""
    s = 2
    im = Image.new("RGB", (1024 * s // 2 * 2, 724 * s), "#d9d2bd")
    w = im.width // 2
    d = ImageDraw.Draw(im)
    typed = font("typed", 19 * s)
    for i, line in enumerate(LETTER):
        d.text((56 * s, (74 + i * 31) * s), line, font=font("serif_bold", 26 * s) if i == 0 else typed, fill="#26231f")
    d.line([(280 * s, 600 * s), (470 * s, 600 * s)], fill="#26231f", width=s)
    d.text((292 * s, 556 * s), "R. V. Hale", font=font("script", 34 * s), fill="#1b2747")
    d.rectangle([w, 0, im.width, im.height], fill="#d3ccb4")
    dice = np.random.default_rng(2)
    d.text((w + 50 * s, 40 * s), "Third quarter", font=font("serif_bold", 24 * s), fill="#26231f")
    for r in range(22):
        y = (92 + r * 26) * s
        d.line([(w + 40 * s, y + 21 * s), (im.width - 40 * s, y + 21 * s)], fill="#a9b3a6", width=1)
        for c in range(4): # The columns are all alike.
            np_ = np.random.default_rng(r)
            d.text((w + (150 + 105 * c) * s, y), f"{np_.integers(100, 9999):,}", font=font("typed", 16 * s), fill="#26231f" if r != 21 else "#7a1d17", anchor="ra")
    for c in range(4):
        d.line([(w + (158 + 105 * c) * s, 80 * s), (w + (158 + 105 * c) * s, 672 * s)], fill="#b08a84", width=s)
    im.save(OUT / "paper.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    total, wx, wz, low = coves()
    big = lambda a: np.asarray(Image.fromarray(a.astype(np.float32)).resize((1024, 1024), Image.BICUBIC))
    print("coves up to", total.max(), "middle", np.median(total[total > .1]))
    light = np.sqrt(np.clip(total / 2.4, 0, 1)) # A root, so that the dark steps are fine enough.
    red = peel()
    Image.fromarray((np.stack([red, np.clip(big(light), 0, 1), np.clip(big(np.sqrt(np.clip(low, 0, 1))), 0, 1)], -1) * 255 + .5).astype(np.uint8)).save(OUT / "peel.png")
    Image.fromarray((np.clip(np.stack([wx * .5 + .5, wz * .5 + .5, wx * 0], -1), 0, 1) * 255 + .5).astype(np.uint8)).save(OUT / "way.png")
    door()
    paper()
