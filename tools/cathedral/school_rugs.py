"""Draws the woven rugs of the song school and the chained library.

    python3 tools/cathedral/school_rugs.py     (needs numpy and Pillow)

It writes runner.jpg (three times as long as wide) and carpet.jpg into art/textures/cathedral_school_rugs/.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/cathedral_school_rugs"
WINE, NAVY, GOLD, CREAM, GREEN = "#5c2125", "#22305a", "#b2935a", "#cdbd98", "#4d5a41"


def quatrefoil(d, x, y, r, fill):
    k = r * .5
    for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
        d.ellipse((x + dx - k, y + dy - k, x + dx + k, y + dy + k), fill=fill)
    d.rectangle((x - k, y - k, x + k, y + k), fill=fill)


def flower(d, x, y, r, petals, heart):
    for i in range(8):
        a = i * np.pi / 4
        px, py = x + np.cos(a) * r * .62, y + np.sin(a) * r * .62
        d.ellipse((px - r * .34, py - r * .34, px + r * .34, py + r * .34), fill=petals)
    d.ellipse((x - r * .36, y - r * .36, x + r * .36, y + r * .36), fill=heart)


def vine(d, a, b, across, swing, n, lines, leaves):
    """A waving stem from a to b along one axis, with a leaf in each bend. across(u, v) turns it."""
    dots = [across(a + (b - a) * t, np.sin(t * n * np.pi) * swing) for t in np.linspace(0, 1, n * 12)]
    d.line(dots, fill=lines, width=4)
    for i in range(n):
        t = (i + .5) / n
        u, v = a + (b - a) * t, (-1) ** i * -swing * .45
        x, y = across(u, v)
        flower(d, x, y, swing * .62, leaves[i % len(leaves)], lines)


def rug(name, wide, high, field, border, cells):
    s = 2
    image = Image.new("RGB", (wide * s, high * s), border)
    d = ImageDraw.Draw(image)
    W, H, band = wide * s, high * s, int(high * s * (.16 if wide > high * 2 else .13))
    for at, tone in ((0, CREAM), (8, border), (18, GOLD), (24, border), (band - 16, GOLD), (band - 10, CREAM), (band - 5, field)):
        d.rectangle((at, at, W - at - 1, H - at - 1), fill=tone)
    m, swing = band / 2 + 4, band * .22
    leaves = [GOLD, CREAM, WINE if border != WINE else GREEN]
    long, tall = round((W - 2 * band) / (band * .72)), round((H - 2 * band) / (band * .72))
    for flip in (0, 1):
        vine(d, band, W - band, lambda u, v: (u, (H - m if flip else m) + v), swing, long, GOLD, leaves)
        vine(d, band, H - band, lambda u, v: ((W - m if flip else m) + v, u), swing, tall, GOLD, leaves)
        for x in (m, W - m):
            quatrefoil(d, x, H - m if flip else m, band * .30, CREAM)
            quatrefoil(d, x, H - m if flip else m, band * .22, border)
    # The field: an ogee lattice with a flower in each
    nx, ny = cells
    cw, ch = (W - 2 * band) / nx, (H - 2 * band) / ny
    inner = Image.new("RGB", (W, H), field)
    q = ImageDraw.Draw(inner)
    for i in range(-1, nx * 2 + 2):
        for j in range(-1, ny * 2 + 2):
            if (i + j) % 2:
                continue
            x, y = band + (i + 1) * cw / 2, band + (j + 1) * ch / 2
            for side in (-1, 1): # An ogee, which fits its neighbors exactly
                q.line([(x + u * cw / 2, y + side * ch / 4 * (1 + np.cos(np.pi * u))) for u in np.linspace(-1, 1, 40)], fill=GOLD, width=5)
            r = min(cw, ch) * .19
            quatrefoil(q, x, y, r * 1.35, border if (i // 2 + j) % 2 else GREEN)
            flower(q, x, y, r, CREAM, WINE)
            for a in range(4):
                b = a * np.pi / 2
                px, py = x + np.cos(b) * r * 1.65, y + np.sin(b) * r * 1.65
                q.ellipse((px - r * .16, py - r * .16, px + r * .16, py + r * .16), fill=GOLD)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rectangle((band, band, W - band, H - band), fill=255)
    image.paste(inner, (0, 0), mask)
    image = image.resize((wide, high), Image.LANCZOS).filter(ImageFilter.GaussianBlur(.6))
    # Knots, uneven dye in bands across, and wear along the middle
    rng = np.random.default_rng(7)
    a = np.asarray(image, float) / 255
    y, x = np.mgrid[0:high, 0:wide]
    knots = .90 + .07 * ((x // 2 + y // 2) % 2) + rng.normal(0, .035, (high, wide))
    dye = np.interp(np.arange(wide), np.linspace(0, wide, 40), rng.normal(1, .05, 40))[None, :]
    cloud = np.asarray(Image.fromarray((rng.random((9, 9 * wide // high)) * 255).astype("uint8")).resize((wide, high), Image.BICUBIC), float) / 255
    worn = np.exp(-((y / high - .5) / .22) ** 2) * cloud * .28
    grey = a.mean(axis=2, keepdims=True) * .6 + .22
    a = (a * (1 - worn[..., None]) + grey * np.array([1.05, 1, .9]) * worn[..., None]) * (knots * dye)[..., None]
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(OUT / f"{name}.jpg", quality=88)


rug("runner", 1536, 512, NAVY, WINE, (9, 2))
rug("carpet", 1024, 736, WINE, NAVY, (5, 4))
