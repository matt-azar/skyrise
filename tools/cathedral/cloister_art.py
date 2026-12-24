#!/usr/bin/env python3
"""Paints the cloister's pictures into art/textures/cathedral_cloister/: the chapter house's floor tiles,
the enamel plates with the names of its seats, and the herbal's pages.

  python3 tools/cathedral/cloister_art.py [FOLDER]

FOLDER holds the herbal's photographs, downloaded from the Metropolitan Museum's open access pages (CC0).
Their addresses are in HERBAL. Without it the pages are left as they are.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/cathedral_cloister"
dice = np.random.default_rng(76)

SEATS = ["The Dean", "The Precentor", "The Chancellor", "The Treasurer", "The Verger, standing", "Archdeacon of Sund", "Archdeacon of the Rocks", "Canon of the Harbor", "Canon of the Outer Harbor", "Canon of Low Water",
         "Canon of High Water", "Canon of the Lamp", "Canon of the Oil", "Canon of the Rope", "The Almoner", "The Cellarer", "The Librarian", "Canon of Goat Hill", "Canon of the Other Hill", "Canon of the Ferry",
         "Canon of the Last Ferry", "Canon of Kelp", "Canon of Herring", "Canon of Salt", "Canon of the North Wind", "The North Wind", "Canon of Peat", "Canon of Geese", "Canon of the Far Farm", "Canon of the Farther Farm",
         "Canon of Fog", "Keeper of the Stove", "Canon Without a Place", "Visitor", "The Bishop, if Lost", "Canon of the Crates", "Canon of the Voyage", "Canon of Manhattan", "The Elevator Man", "The Twelfth Boat"]

HERBAL = [ # Object, picture and the part to keep. www.metmuseum.org/art/collection/search/<object>
    ("343820", 9, (0.045, 0.03, 0.955, 0.975)), ("357167", 0, (0.02, 0.02, 0.98, 0.98)), ("343821", 6, (0.06, 0.03, 0.97, 0.97)), ("343820", 3, (0.06, 0.02, 0.97, 0.97)),
    ("343821", 4, (0.07, 0.03, 0.97, 0.97)), ("343820", 5, (0.06, 0.02, 0.94, 0.97)), ("343821", 1, (0.10, 0.06, 0.97, 0.95)), ("343821", 5, (0.02, 0.03, 0.86, 0.97)),
]


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


# --- Tiles

T, N = 170, 12 # Pixels of a tile while drawing, and tiles across the picture
BODY, SLIP = (122, 58, 38), (214, 180, 122)


def ring(d, x, y, r, w, fill=255): d.ellipse((x - r, y - r, x + r, y + r), outline=fill, width=w)
def disc(d, x, y, r, fill=255): d.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def leaf(d, x, y, a, long, wide, fill=255):
    c, s = math.cos(a), math.sin(a)
    points = [(x + c * long * t - s * wide * math.sin(math.pi * t) * k, y + s * long * t + c * wide * math.sin(math.pi * t) * k) for k, ts in ((1, np.linspace(0, 1, 9)), (-1, np.linspace(1, 0, 9))) for t in ts]
    d.polygon(points, fill=fill)


def stamp(kind):
    """One tile's pattern as a mask, white where the pale clay goes."""
    m = Image.new("L", (T, T), 0)
    d = ImageDraw.Draw(m)
    c = T / 2
    if kind == "quarter": # Four make a ring with leaves inside
        for r, w in ((T * 0.93, 13), (T * 0.72, 6)):
            ring(d, 0, 0, r, w)
        for a in (0.25, 0.785, 1.32):
            leaf(d, 0, 0, a, T * 0.62, 17)
        disc(d, 0, 0, T * 0.12)
        leaf(d, T, T, math.pi * 1.25, T * 0.3, 14)
    elif kind == "boat":
        d.polygon([(28, 100), (142, 100), (124, 128), (48, 128)], fill=255)
        d.polygon([(82, 28), (82, 92), (36, 92)], fill=255)
        d.polygon([(90, 40), (90, 92), (126, 92)], fill=255)
        for k in range(5):
            d.arc((20 + k * 26, 132, 46 + k * 26, 150), 180, 360, fill=255, width=6)
    elif kind == "bell":
        d.polygon([(66, 48), (104, 48), (112, 96), (132, 122), (38, 122), (58, 96)], fill=255)
        disc(d, c, 48, 19); disc(d, c, 132, 11); ring(d, c, 25, 10, 5)
        d.line((42, 112, 128, 112), fill=0, width=4)
    elif kind == "lamp":
        d.polygon([(58, 62), (112, 62), (104, 126), (66, 126)], fill=255)
        d.polygon([(48, 60), (122, 60), (c, 28)], fill=255)
        d.rectangle((54, 128, 116, 140), fill=255)
        leaf(d, c, 116, -math.pi / 2, 46, 11, 0)
        for a in (0.0, math.pi, 0.5, math.pi - 0.5, -0.35, math.pi + 0.35):
            d.line((c + 48 * math.cos(a), 92 + 48 * math.sin(a), c + 66 * math.cos(a), 92 + 66 * math.sin(a)), fill=255, width=6)
    elif kind == "bird":
        leaf(d, 28, 104, -0.5, 104, 24); disc(d, 112, 58, 15); d.polygon([(124, 52), (146, 58), (124, 64)], fill=255)
        leaf(d, 84, 84, math.pi - 0.75, 72, 17, 255); leaf(d, 88, 82, math.pi - 0.75, 52, 9, 0); disc(d, 115, 55, 3, 0)
        for k in range(5):
            d.arc((20 + k * 26, 126, 46 + k * 26, 144), 180, 360, fill=255, width=6)
    elif kind == "star":
        d.polygon([(c + (66 if k % 2 == 0 else 26) * math.cos(k * math.pi / 8), c + (66 if k % 2 == 0 else 26) * math.sin(k * math.pi / 8)) for k in range(16)], fill=255)
        disc(d, c, c, 13, 0)
    elif kind == "waves":
        for row in range(4):
            y = 24 + row * 40
            d.line([(x, y + 11 * math.sin(x / T * 4 * math.pi + row * math.pi)) for x in range(-4, T + 5, 3)], fill=255, width=11, joint="curve")
    elif kind == "rope":
        for k in range(-2, 6):
            leaf(d, k * 42 - 6, 118, -0.72, 92, 13)
        d.line((0, 30, T, 30), fill=255, width=6); d.line((0, T - 30, T, T - 30), fill=255, width=6)
    return m


def tiles():
    size = T * N
    color, high = np.zeros((size, size, 3)), np.zeros((size, size))
    # Panels of six by six, inside bands of rope tiles and plain ones.
    single = ["boat", "bell", "lamp", "bird", "star", "waves"]
    for j in range(N):
        for i in range(N):
            u, v = i % 6, j % 6
            turn, base, slip = 0, np.array(BODY, float), np.array(SLIP, float)
            if u == 0 and v == 0:
                kind = "star"; base = np.array((34, 54, 110.0)) if (i + j) % 12 == 0 else base
            elif u == 0 or v == 0:
                kind, turn = "rope", 90 if u == 0 else 0
            elif u in (1, 5) or v in (1, 5):
                kind = "plain"
                base = np.array((58, 48, 38.0)) if (u + v) % 2 else base * 0.92
            elif u == 3 and v == 3:
                kind = single[(i // 6 + 2 * (j // 6)) % 6]
            elif u == 3 or v == 3:
                kind = single[int(dice.integers(6))] if dice.random() < 0.8 else "waves"
            else:
                kind, turn = "quarter", {(2, 2): 0, (4, 2): 270, (4, 4): 180, (2, 4): 90}[(u, v)]
            mask = np.asarray((stamp(kind) if kind != "plain" else Image.new("L", (T, T))).rotate(turn).filter(ImageFilter.GaussianBlur(1.1)), float) / 255
            worn = dice.uniform(0.62, 0.98)
            grain = np.asarray(Image.fromarray((dice.random((22, 22)) * 255).astype("u1")).resize((T, T), Image.BICUBIC), float) / 255
            fine = dice.normal(0, 0.03, (T, T))
            rub = np.clip(worn + (grain - 0.5) * 0.7, 0, 1) * mask
            tint = dice.uniform(0.82, 1.12)
            tile = (base * tint)[None, None] * (1 - rub[..., None]) + (slip * dice.uniform(0.86, 1.02))[None, None] * rub[..., None]
            tile *= (0.86 + 0.22 * grain + fine)[..., None]
            x = np.minimum(np.arange(T), np.arange(T)[::-1])
            edge = np.minimum(x[None], x[:, None])
            joint = np.clip((edge - 1.5) / 3.5, 0, 1)
            tile = tile * joint[..., None] + np.array((74, 66, 56.0)) * (1 - joint[..., None])
            color[j * T:(j + 1) * T, i * T:(i + 1) * T] = tile
            high[j * T:(j + 1) * T, i * T:(i + 1) * T] = joint * (1 + dice.uniform(-0.1, 0.1)) + 0.10 * grain - 0.04 * rub
    small = (1024, 1024)
    Image.fromarray(color.clip(0, 255).astype("u1")).resize(small, Image.LANCZOS).save(OUT / "tiles.jpg", quality=88)
    h = np.asarray(Image.fromarray(high.astype("f4")).resize(small, Image.BOX))
    dx, dy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 1.6, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 1.6
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype("u1")).save(OUT / "tiles_normal.jpg", quality=88)


def names():
    w, h, k = 400, 100, 2
    page = Image.new("RGB", (w * 5 * k, h * 8 * k))
    d = ImageDraw.Draw(page)
    for i, name in enumerate(SEATS):
        x, y = i % 5 * w * k, i // 5 * h * k
        blue = (20 + int(dice.integers(8)), 42 + int(dice.integers(10)), 98 + int(dice.integers(14)))
        d.rectangle((x, y, x + w * k, y + h * k), fill=blue)
        d.rounded_rectangle((x + 10, y + 10, x + w * k - 11, y + h * k - 11), 22, outline=(196, 156, 74), width=5)
        size = 74
        while (f := font("serif_bold", size)).getlength(name) > w * k - 90:
            size -= 2
        d.text((x + w * k / 2, y + h * k / 2 - 2), name, font=f, fill=(214, 176, 92), anchor="mm")
    page = page.resize((w * 5, h * 8), Image.LANCZOS)
    a = np.asarray(page, float) * (1 + dice.normal(0, 0.02, (h * 8, w * 5, 1)))
    for _ in range(60): # Chips in the enamel
        x, y, r = dice.integers(w * 5), dice.integers(h * 8), dice.uniform(1.5, 4)
        yy, xx = np.ogrid[:h * 8, :w * 5]
        a[(xx - x) ** 2 + (yy - y) ** 2 < r * r] = (52, 46, 42)
    Image.fromarray(a.clip(0, 255).astype("u1")).save(OUT / "names.webp", quality=88)


def herbal(folder):
    w, h = 512, 720
    page = Image.new("RGB", (w * 4, h * 2))
    for i, (thing, number, part) in enumerate(HERBAL):
        photo = Image.open(folder / f"big_{thing}_{number:02d}.jpg").convert("RGB")
        x, y = photo.size
        photo = photo.crop((int(x * part[0]), int(y * part[1]), int(x * part[2]), int(y * part[3]))).resize((w, h), Image.LANCZOS)
        page.paste(photo, (i % 4 * w, i // 4 * h))
    page.save(OUT / "herbal.webp", quality=84)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    tiles()
    names()
    if len(sys.argv) > 1:
        herbal(Path(sys.argv[1]))
