#!/usr/bin/env python3
"""Paints the pictures of B13 in art/textures/inferno_b13/: the face of the great wheel, the cloth of a
roulette table and the strips of the slot machines' reels.

  tools/inferno/b13_art.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/inferno_b13"
dice = np.random.default_rng(13)
font = lambda name, size: ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
GOLD, OLD_GOLD, IVORY, INK = "#b98a3e", "#7d5a26", "#cdbb93", "#15110d"


def worn(im, much=.35, scale=1):
    """Age: soft stains, craquelure and dirt."""
    w, h = im.size
    soft = np.zeros((h, w))
    for size, part in ((160, .5), (40, .3), (9, .2)):
        small = dice.random((h // size + 2, w // size + 2)) * 255
        soft += np.asarray(Image.fromarray(small.astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255 * part
    grain = dice.normal(0, .035, (h, w))
    a = np.asarray(im, float) / 255 * (1 - much + much * 1.7 * soft + grain)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def wheel():
    """Eight places of the wheel side by side. The rim is at the top."""
    s = 2
    w, h = 1024 * s, 512 * s
    im = Image.new("RGB", (w, h), INK)
    d = ImageDraw.Draw(im)
    step = w // 8
    grounds = ["#5c1614", "#b9a679", "#102a20", "#16110e", "#5c1614", "#b9a679", "#102a20", "#8a6426"]
    for i, (value, ground) in enumerate(zip(("1", "5", "1", "10", "2", "1", "20", "40"), grounds)):
        x = i * step
        light = ground in ("#b9a679", "#8a6426")
        ink = INK if light else GOLD
        d.rectangle([x, 0, x + step, h], fill=ground)
        m = 15 * s
        d.rectangle([x + m, m, x + step - m, h - m], outline=ink, width=3 * s)
        d.rectangle([x + m + 7 * s, m + 7 * s, x + step - m - 7 * s, h - m - 7 * s], outline=ink, width=s)
        c = x + step / 2
        size = 128 if len(value) == 1 else 76
        d.text((c, 185 * s), value, font=font("deco", size * s), fill=ink, anchor="mm")
        for k in range(-3, 4): # A fan under the number.
            a = k * .24
            d.polygon([(c, 440 * s), (c + math.sin(a - .06) * 84 * s, 440 * s - math.cos(a - .06) * 84 * s), (c + math.sin(a + .06) * 84 * s, 440 * s - math.cos(a + .06) * 84 * s)], fill=ink)
        d.ellipse([c - 16 * s, 424 * s, c + 16 * s, 456 * s], fill=ink)
        for y in (60, 292):
            d.regular_polygon((c, y * s, 14 * s), 4, fill=ink)
        d.rectangle([x - 5 * s, 0, x + 5 * s, h], fill=OLD_GOLD)
    d.rectangle([w - 5 * s, 0, w, h], fill=OLD_GOLD)
    return worn(im.resize((1024, 512), Image.LANCZOS), .4)


def cloth():
    """A French table: numbers in three columns, with the even chances on both sides. Its right end is left for the wheel."""
    s = 2
    w, h = 1024 * s, 448 * s
    im = Image.new("RGB", (w, h), "#12382a")
    d = ImageDraw.Draw(im)
    line = lambda *p, **k: d.line(*p, fill="#b9a568", width=3 * s, **k)
    box = lambda x0, y0, x1, y1, **k: d.rectangle([x0 * s, y0 * s, x1 * s, y1 * s], outline="#b9a568", width=3 * s, **k)
    red = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}
    x0, y0, cw, ch = 150, 124, 42, 66
    box(x0 - 46, y0, x0, y0 + 3 * ch)
    d.text(((x0 - 23) * s, (y0 + 1.5 * ch) * s), "0", font=font("serif_bold", 34 * s), fill="#c9b983", anchor="mm")
    for i in range(36):
        x, y = x0 + (i // 3) * cw, y0 + (2 - i % 3) * ch
        box(x, y, x + cw, y + ch)
        n = i + 1
        t = Image.new("L", (cw * s, ch * s), 0)
        ImageDraw.Draw(t).text((cw * s / 2, ch * s / 2), str(n), font=font("serif_bold", 27 * s), fill=255, anchor="mm")
        im.paste("#a5342a" if n in red else "#0b0a09", (int(x * s), int(y * s)), t)
    for k in range(3):
        box(x0 + 12 * cw, y0 + k * ch, x0 + 12 * cw + 46, y0 + (k + 1) * ch)
    for side, y in ((0, y0 - 70), (1, y0 + 3 * ch)):
        for k, word in enumerate((("MANQUE", "IMPAIR", "R"), ("PASSE", "PAIR", "N"))[side]):
            box(x0 + k * 4 * cw, y, x0 + (k + 1) * 4 * cw, y + 70)
            cx, cy = (x0 + (k + .5) * 4 * cw) * s, (y + 35) * s
            if len(word) == 1:
                d.polygon([(cx - 60 * s, cy), (cx, cy - 26 * s), (cx + 60 * s, cy), (cx, cy + 26 * s)], fill="#8e2a22" if word == "R" else "#0b0a09", outline="#b9a568")
            else:
                d.text((cx, cy), word, font=font("serif_bold", 30 * s), fill="#c9b983", anchor="mm")
    return worn(im.resize((1024, 448), Image.LANCZOS), .3)


def reels():
    """One strip of ten pictures, which goes around a reel."""
    s = 4
    im = Image.new("RGB", (64 * s, 640 * s), "#d8ccb0")
    d = ImageDraw.Draw(im)
    for i, what in enumerate(("cherry", "bell", "plum", "bar", "orange", "cherry", "lemon", "plum", "bell", "orange")):
        c, y = 32 * s, (i * 64 + 32) * s
        r = 20 * s
        if what == "cherry":
            for dx in (-9, 9):
                d.line([(c + dx * s, y + 6 * s), (c + 4 * s, y - 20 * s)], fill="#33522a", width=2 * s)
                d.ellipse([c + dx * s - 10 * s, y - 2 * s, c + dx * s + 10 * s, y + 18 * s], fill="#a81f22")
                d.ellipse([c + dx * s - 6 * s, y + 2 * s, c + dx * s - 1 * s, y + 7 * s], fill="#d9807a")
        elif what == "bell":
            d.pieslice([c - 14 * s, y - 20 * s, c + 14 * s, y + 8 * s], 180, 360, fill="#c08a26")
            d.polygon([(c - 14 * s, y - 7 * s), (c + 14 * s, y - 7 * s), (c + 21 * s, y + 13 * s), (c - 21 * s, y + 13 * s)], fill="#c08a26")
            d.ellipse([c - 5 * s, y + 10 * s, c + 5 * s, y + 20 * s], fill="#6d4a16")
        elif what == "bar":
            d.rounded_rectangle([c - 27 * s, y - 13 * s, c + 27 * s, y + 13 * s], 3 * s, fill="#15110d")
            d.text((c, y), "BAR", font=font("bold", 21 * s), fill="#d8ccb0", anchor="mm")
        else:
            tone = {"plum": "#4c2a5e", "orange": "#c8661c", "lemon": "#d0a81e"}[what]
            d.ellipse([c - r * (1.15 if what == "lemon" else 1), y - r * (.8 if what == "lemon" else 1), c + r * (1.15 if what == "lemon" else 1), y + r * (.8 if what == "lemon" else 1)], fill=tone)
            d.ellipse([c - r * .55, y - r * .6, c - r * .1, y - r * .2], fill="#efe3c8")
            d.polygon([(c, y - r), (c + 12 * s, y - r - 5 * s), (c + 5 * s, y - r + 5 * s)], fill="#3c5c2a")
    return worn(im.resize((64, 640), Image.LANCZOS), .15)


def floor():
    """2.4 m of polished stone: black and green marble with stars and lines of brass let into it."""
    s = 2
    n = 1024 * s
    marble = Image.open(ROOT / "art/textures/marble_black/color.jpg").convert("RGB")
    wide = marble.resize((n * 3 // 4, n * 3 // 4))
    tiled = Image.new("RGB", (n, n))
    for x in (0, n * 3 // 4):
        for y in (0, n * 3 // 4):
            tiled.paste(wide, (x, y))
    gray = np.asarray(tiled.convert("L"), float)[..., None] / 255
    paint = lambda dark, light: Image.fromarray((np.clip(np.array(dark) + (np.array(light) - dark) * np.clip(gray * 1.9, 0, 1) ** .8, 0, 1) * 255).astype(np.uint8))
    black, green, cream, brass = paint((.030, .028, .026), (.20, .19, .17)), paint((.014, .042, .034), (.085, .15, .125)), paint((.20, .16, .10), (.42, .36, .26)), paint((.34, .22, .09), (.52, .37, .17))
    m = lambda: Image.new("L", (n, n), 0)
    h = n / 2
    a = m(); d = ImageDraw.Draw(a) # Black squares in green, on edge.
    d.polygon([(h, 0), (n, h), (h, n), (0, h)], fill=255)
    im = Image.composite(black, green, a)
    b = m(); d = ImageDraw.Draw(b)
    w = 7 * s
    d.line([(h, 0), (n, h), (h, n), (0, h), (h, 0)], fill=255, width=w)
    for k in (.80, .74):
        e = h * k
        d.line([(h, h - e), (h + e, h), (h, h + e), (h - e, h), (h, h - e)], fill=255, width=3 * s)
    c = m(); e = ImageDraw.Draw(c)
    for x, y, r in ((h, h, .34), (0, 0, .17), (n, 0, .17), (0, n, .17), (n, n, .17)):
        for i in range(16):
            t = math.tau * i / 16
            long_ = r * h * (1 if i % 2 == 0 else .62)
            half = .085 if i % 2 == 0 else .06
            (e if i % 2 == 0 else d).polygon([(x + math.cos(t) * long_, y + math.sin(t) * long_), (x + math.cos(t + half * 2) * r * h * .3, y + math.sin(t + half * 2) * r * h * .3), (x, y), (x + math.cos(t - half * 2) * r * h * .3, y + math.sin(t - half * 2) * r * h * .3)], fill=255)
        d.ellipse([x - r * h * 1.12, y - r * h * 1.12, x + r * h * 1.12, y + r * h * 1.12], outline=255, width=4 * s)
        d.ellipse([x - r * h * .16, y - r * h * .16, x + r * h * .16, y + r * h * .16], fill=255)
    im = Image.composite(cream, im, c)
    im = Image.composite(brass, im, b)
    return worn(im.resize((1024, 1024), Image.LANCZOS), .22)


OUT.mkdir(parents=True, exist_ok=True)
for make in (wheel, cloth, reels, floor):
    make().save(OUT / f"{make.__name__}.jpg", quality=90, subsampling=0)
