#!/usr/bin/env python3
"""Paints the cloister's pictures into art/textures/cathedral_cloister/: the chapter house's floor tiles and the
plates with the names of its seats. Given photographs, it also packs the woodcuts of the apostles, the three
engravings of the sacristy and the pages of the Book of Hours.

  python3 tools/cathedral/cloister_art.py [FOLDER]

FOLDER holds photographs of works in the public domain, from the Cleveland Museum of Art and the Art Institute
of Chicago (both CC0), named as in APOSTLES, PRINTS and HOURS. Their addresses are in docs/assets.csv.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/cathedral_cloister"
dice = np.random.default_rng(76)

SEATS = ["The Dean", "The Precentor", "The Chancellor", "The Treasurer", "The Verger", "Archdeacon of the City", "Archdeacon of the River", "Canon of Saint Andrew", "Canon of Saint James", "Canon of Saint John",
         "Canon of Saint Philip", "Canon of Saint Bartholomew", "Canon of Saint Thomas", "Canon of Saint Matthew", "The Almoner", "The Librarian", "Canon Theologian", "Canon of Saint Mark", "Canon of Saint Luke", "Canon of Saint Paul",
         "Canon of Saint Stephen", "Canon of Saint Barnabas", "Canon of Saint Timothy", "Canon of Saint Titus", "Canon of Saint Clement", "Canon of Saint Cecilia", "Canon of Saint Agnes", "Canon of Saint Martin", "Canon of Saint Nicholas", "Canon of All Saints",
         "The Subdean", "The Succentor", "The Sacristan", "The Organist", "The Choirmaster", "The Bishop", "The Clerk of Works", "The Registrar", "The Chapter Clerk", "Visitor"]

# Cranach's Christ and the twelve apostles, printed at Wittenberg in 1563. Cleveland 2017.277.1 and .3 to .14.
APOSTLES = ["a03", "a04", "a05", "a06", "a07", "a08", "a01", "a09", "a10", "a11", "a12", "a13", "a14"]
# Schongauer: The Annunciation, The Nativity and The Censer. Art Institute of Chicago.
PRINTS = ["aic62567", "aic82190", "aic86268"]
# The Hours of Queen Isabella the Catholic, about 1500. Cleveland 1963.256, folios 14v to 258r.
HOURS = ["14.b", "15.a", "126.b", "127.a", "131.b", "132.a", "257.b", "258.a"]


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


# --- Tiles

T, N = 170, 12 # Pixels of a tile while drawing, and tiles across the picture
BODY, SLIP = (108, 56, 40), (200, 172, 126)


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
    elif kind == "keys": # Saint Peter's, crossed
        one = Image.new("L", (T, T), 0)
        k = ImageDraw.Draw(one)
        k.rectangle((c - 6, 34, c + 6, 128), fill=255)
        ring(k, c, 136, 19, 10); disc(k, c, 116, 10)
        k.rectangle((c, 26, c + 32, 56), fill=255); k.rectangle((c + 14, 38, c + 34, 44), fill=0)
        one = one.rotate(38, center=(c, c + 4))
        other = one.transpose(Image.FLIP_LEFT_RIGHT)
        m.paste(255, mask=one); m.paste(0, mask=other.filter(ImageFilter.MaxFilter(9))); m.paste(255, mask=other)
    elif kind == "cross": # With widening arms, in a ring
        for a in range(4):
            q = a * math.pi / 2
            turned_ = lambda x, y: (c + x * math.cos(q) - y * math.sin(q), c + x * math.sin(q) + y * math.cos(q))
            d.polygon([turned_(6, -7), turned_(50, -26), turned_(50, 26), turned_(6, 7)], fill=255)
        disc(d, c, c, 10); ring(d, c, c, 68, 7)
    elif kind == "lily":
        leaf(d, c, 128, -math.pi / 2, 104, 21)
        for s in (-1, 1):
            d.line([(c + s * (10 + 40 * math.sin(t_ * 2.5)), 112 - 74 * t_) for t_ in np.linspace(0, 1, 14)], fill=255, width=17, joint="curve")
            disc(d, c + s * 40, 48, 13)
        d.rectangle((c - 38, 104, c + 38, 116), fill=255); leaf(d, c, 112, math.pi / 2, 38, 15)
        for s in (-1, 1):
            leaf(d, c, 112, math.pi / 2 - s * 0.75, 38, 9)
    elif kind == "dove": # Flying down, with a halo
        disc(d, c, 46, 14); ring(d, c, 46, 29, 6)
        leaf(d, c, 46, math.pi / 2, 92, 17)
        for s in (-1, 1):
            for k in range(4):
                leaf(d, c + s * 6, 76, (0.12 + 0.24 * k) if s > 0 else math.pi - (0.12 + 0.24 * k), 68 - k * 8, 9)
        for k in (-0.35, 0, 0.35):
            leaf(d, c, 118, math.pi / 2 + k, 38, 7)
    elif kind == "star":
        d.polygon([(c + (66 if k % 2 == 0 else 26) * math.cos(k * math.pi / 8), c + (66 if k % 2 == 0 else 26) * math.sin(k * math.pi / 8)) for k in range(16)], fill=255)
        disc(d, c, c, 13, 0)
    elif kind == "fish":
        for y, s in ((56, 1), (114, -1)):
            x0, x1 = (24, 118) if s > 0 else (146, 52)
            leaf(d, x0, y, 0 if s > 0 else math.pi, 104, 23); leaf(d, x0 + s * 12, y, 0 if s > 0 else math.pi, 82, 13, 0)
            d.polygon([(x1 - s * 4, y), (x1 + s * 30, y - 23), (x1 + s * 20, y), (x1 + s * 30, y + 23)], fill=255); disc(d, x0 + s * 22, y - 3, 5)
    elif kind == "rope":
        for k in range(-2, 6):
            leaf(d, k * 42 - 6, 118, -0.72, 92, 13)
        d.line((0, 30, T, 30), fill=255, width=6); d.line((0, T - 30, T, T - 30), fill=255, width=6)
    return m


def tiles():
    size = T * N
    color, high = np.zeros((size, size, 3)), np.zeros((size, size))
    # Panels of six by six, inside bands of rope tiles and plain ones.
    single = ["keys", "cross", "lily", "dove", "star", "fish"]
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
                kind = single[int(dice.integers(6))] if dice.random() < 0.8 else "cross"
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


def fitted(photo, w, h, margin, paper=(222, 212, 188), ragged=False):
    """A print on its mount. `ragged` clears the photograph's gray ground from round a torn edge."""
    photo = photo.convert("RGB")
    if ragged:
        photo.thumbnail((1200, 1600))
        for at in ((2, 2), (photo.width - 3, 2), (2, photo.height - 3), (photo.width - 3, photo.height - 3), (2, photo.height // 2), (photo.width - 3, photo.height // 2)):
            if max(photo.getpixel(at)) - min(photo.getpixel(at)) < 14:
                ImageDraw.floodfill(photo, at, paper, thresh=26)
    k = min((w - 2 * margin) / photo.width, (h - 2 * margin) / photo.height)
    photo = photo.resize((round(photo.width * k), round(photo.height * k)), Image.LANCZOS)
    page = Image.new("RGB", (w, h), paper)
    page.paste(photo, ((w - photo.width) // 2, (h - photo.height) // 2))
    return page


def sheets(folder):
    page = Image.new("RGB", (292 * 7, 512 * 2), (222, 212, 188))
    for i, name in enumerate(APOSTLES):
        page.paste(fitted(Image.open(folder / f"{name}.jpg"), 292, 512, 14, ragged=True), (i % 7 * 292, i // 7 * 512))
    page.save(OUT / "apostles.webp", quality=84)
    page = Image.new("RGB", (512 * 3, 720))
    for i, name in enumerate(PRINTS):
        page.paste(fitted(Image.open(folder / f"{name}.jpg"), 512, 720, 26), (i * 512, 0))
    page.save(OUT / "prints.webp", quality=80)
    page = Image.new("RGB", (512 * 4, 720 * 2))
    for i, name in enumerate(HOURS):
        photo = Image.open(folder / f"{name}.jpg").convert("RGB")
        x, y = photo.size
        page.paste(photo.crop((int(x * 0.02), int(y * 0.015), int(x * 0.98), int(y * 0.94))).resize((512, 720), Image.LANCZOS), (i % 4 * 512, i // 4 * 720))
    page.save(OUT / "hours.webp", quality=82)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    tiles()
    names()
    if len(sys.argv) > 1:
        sheets(Path(sys.argv[1]))
