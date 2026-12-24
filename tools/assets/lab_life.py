#!/usr/bin/env python3
"""Draws the pictures of the secret lab's life sciences rooms, into art/textures/lab_life/.

  tools/assets/lab_life.py            Everything
  tools/assets/lab_life.py mural      One picture

skin      Where Specimen 9's light spots are (red), when each one lights (green), and mottling (blue)
mural     The painted lake around the habitat, east wall first, then the south wall
slides    Eight microscope slides, four across
films     Eight X-ray films, four across
labels    Twelve food labels and four seed packets, four across
facts     The chart of what is known about Specimen 9
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_life"
dice = np.random.default_rng(9)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def cloud(w, h, size, wrap=False):
    """Soft noise from 0 to 1 with lumps about `size` pixels across."""
    x = gaussian_filter(dice.standard_normal((h, w)), size, mode="wrap" if wrap else "reflect")
    return (x - x.min()) / (x.max() - x.min())


def layered(w, h, size, wrap=False):
    return (cloud(w, h, size, wrap) * 0.5 + cloud(w, h, size / 2.3, wrap) * 0.3 + cloud(w, h, size / 5.5, wrap) * 0.2)


def image(array):
    return Image.fromarray(np.clip(array, 0, 255).astype(np.uint8))


def mix(a, c, t):
    t = np.asarray(t)[..., None] if np.ndim(t) else t
    return np.asarray(a, float) * (1 - t) + np.asarray(c, float) * t


def save(picture, name, **k):
    OUT.mkdir(parents=True, exist_ok=True)
    picture.save(OUT / name, **k)
    print("drew", name, picture.size)


def skin():
    w, h = 1024, 512
    spots, when = np.zeros((h, w)), np.zeros((h, w))
    y, x = np.mgrid[0:h, 0:w]
    made = []
    # u 0.5 is the front (the face), 0 and 1 the back. v 0 is the crown.
    for row, (v, n, r) in enumerate(((0.13, 5, 5), (0.2, 9, 5), (0.3, 11, 6), (0.4, 14, 7), (0.5, 15, 8), (0.6, 14, 7), (0.7, 11, 6), (0.8, 7, 5))):
        for i in range(n):
            u = (i + 0.5 * (row % 2) + dice.uniform(-0.18, 0.18)) / n
            if abs(u - 0.5) < 0.24 and v < 0.75: # Not over the face and chest.
                continue
            made.append((u % 1, v + dice.uniform(-0.018, 0.018), r * dice.uniform(0.6, 1.2)))
    for k in range(5): # A little constellation on each cheek
        for side in (-1, 1):
            made.append((0.5 + side * (0.15 + 0.018 * k), 0.36 + 0.035 * abs(k - 2), 2.6))
    for u, v, r in made:
        dx = np.abs(x / w - u)
        dx = np.minimum(dx, 1 - dx) * w * 0.75
        far = np.hypot(dx, y - v * h)
        spots = np.maximum(spots, np.clip((r + 1.5 - far) / 3, 0, 1) + 0.28 * np.exp(-(far / (r * 1.9)) ** 2))
        when = np.where(far < r * 3, (u * 7.3 + v * 3.1) % 1, when)
    grain = layered(w, h, 34, True)
    save(image(np.dstack([spots * 255, when * 255, grain * 255])), "skin.png")


def mural():
    """A lake in the Catskills at dusk, in flat theatrical paint."""
    w, h = 2048, 512
    y, x = np.mgrid[0:h, 0:w]
    v = y / h
    sky = mix(rgb("52658a"), rgb("e3b48c"), np.clip(v / 0.5, 0, 1) ** 1.25)
    sky = mix(sky, rgb("f3d7a6"), np.exp(-(((x - 1330) / 420) ** 2 + ((v - 0.5) / 0.16) ** 2)) * 0.8)
    streak = gaussian_filter(dice.standard_normal((h, w)), (5, 90))
    streak = (streak - streak.min()) / (streak.max() - streak.min())
    sky = mix(sky, rgb("f0c9a8"), np.clip((streak - 0.52) * 5, 0, 1) * 0.55 * np.clip(1 - np.abs(v - 0.27) / 0.24, 0, 1))
    art = sky
    far = np.hypot(x - 560, y - 92)
    art = mix(art, rgb("f4e8cd"), np.clip(27 - far, 0, 1))
    art = mix(art, rgb("e0cfae"), np.clip(27 - far, 0, 1) * (np.hypot(x - 551, y - 86) < 8) * 0.6)
    stars = ImageDraw.Draw(over := Image.new("L", (w, h), 0))
    for _ in range(70):
        sx, sy = dice.integers(0, w), int(dice.uniform(0, 0.24) * h)
        stars.ellipse([sx, sy, sx + 2, sy + 2], fill=int(dice.uniform(80, 230)))
    art = mix(art, rgb("fff3d8"), np.asarray(over) / 255)
    line = lambda base, rough, size, seed: base - rough * np.interp(np.arange(w), np.linspace(0, w, size), np.random.default_rng(seed).uniform(0, 1, size)) - 5 * gaussian_filter(np.random.default_rng(seed + 9).standard_normal(w), 9) * 3
    smooth = lambda q, s: gaussian_filter(q, s)
    shore = int(h * 0.60)
    for base, rough, n, seed, color, blur in ((0.56, 0.20, 9, 3, "8f8fa0", 60), (0.585, 0.17, 12, 5, "6d7a86", 40), (0.60, 0.13, 15, 8, "4d6468", 26)):
        top = smooth(line(base * h, rough * h, n, seed), blur)
        shade = mix(np.array(rgb(color)), np.array(rgb("e3b48c")), np.clip((y - top) / 110, 0, 1) * 0.35)
        art = np.where((y > top)[..., None], shade, art)
    # Water, holding the sky upside down
    flip = art[np.clip(2 * shore - y, 0, h - 1), x]
    wobble = np.sin(y * 0.55 + np.sin(x * 0.012) * 3) * (y - shore) * 0.05
    flip = flip[y, np.clip(x + wobble.astype(int), 0, w - 1)]
    water = mix(flip * 0.86, rgb("3f5566"), np.clip((y - shore) / (h * 0.4), 0, 1) * 0.6)
    water = mix(water, rgb("f3dcb4"), (np.sin(y * 1.3 + 2 * np.sin(x * 0.02)) > 0.93) * np.exp(-((x - 1330) / 230) ** 2) * 0.5)
    art = np.where((y > shore)[..., None], water, art)
    picture = image(art)
    d = ImageDraw.Draw(picture)

    def pine(px, foot, tall, color):
        for k in range(int(tall / 5)):
            t = k / (tall / 5)
            half = tall * 0.21 * t ** 0.85 + 1
            yy = foot - tall * (1 - t)
            for side in (-1, 1):
                reach = half * dice.uniform(0.65, 1.1)
                d.polygon([(px, yy - 5), (px + side * reach, yy + 6), (px + side * reach * 0.5, yy + 5), (px, yy + 4)], fill=color)
        d.rectangle([px - 1, foot - 6, px + 1, foot + 6], fill=(48, 42, 44))

    for _ in range(150): # The far shore's trees
        px = dice.integers(0, w)
        pine(px, shore + 1, dice.uniform(12, 30), rgb("3b5254"))
    d.rectangle([0, shore - 1, w, shore + 1], fill=rgb("344a4c"))
    for px, tall in ((40, 300), (110, 210), (165, 260), (250, 150), (820, 290), (890, 340), (960, 230), (1015, 180), (1690, 170), (1760, 240), (1850, 330), (1930, 270), (2005, 360)):
        pine(px, h * 0.86 + dice.uniform(-8, 14), tall, rgb(["22383a", "1d3034", "2a4240"][tall % 3]))
    # The near bank, higher at the ends
    top = h * 0.86 - 26 * np.exp(-((np.arange(w) - 900) / 260) ** 2) - 30 * np.exp(-((np.arange(w) - 60) / 240) ** 2) - 34 * np.exp(-((np.arange(w) - 1960) / 260) ** 2) + smooth(np.random.default_rng(4).standard_normal(w), 12) * 14
    bank = np.asarray(picture).astype(float)
    grass = mix(rgb("33473a"), rgb("1e2f2a"), np.clip((y - top) / 60, 0, 1))
    bank = np.where((y > top)[..., None], grass, bank)
    picture = image(bank)
    d = ImageDraw.Draw(picture)
    for _ in range(2600):
        px = dice.integers(0, w)
        foot = top[px] + dice.uniform(0, 60)
        tall = dice.uniform(5, 17)
        d.line([px, foot, px + dice.uniform(-5, 5), foot - tall], fill=rgb(["3f5743", "2b4034", "56694a", "24382f"][dice.integers(0, 4)]))
    # A rowing boat, a dock and one lit window across the water
    d.polygon([(1180, 366), (1262, 366), (1250, 380), (1192, 380)], fill=rgb("5c3b34"))
    d.line([1180, 366, 1262, 366], fill=rgb("caa07a"), width=2)
    d.rectangle([1500, shore - 14, 1530, shore], fill=rgb("3c3434"))
    d.polygon([(1494, shore - 13), (1515, shore - 27), (1536, shore - 13)], fill=rgb("2d2a30"))
    d.rectangle([1511, shore - 10, 1519, shore - 3], fill=rgb("ffd27a"))
    d.line([1515, shore + 3, 1515, shore + 40], fill=rgb("d9b27c"), width=2)
    for _ in range(46): # Fireflies, added later by Sgt. Dell
        px, py = dice.integers(0, w), int(dice.uniform(0.66, 0.92) * h)
        d.ellipse([px - 1, py - 1, px + 2, py + 2], fill=rgb("f6e08a"))
    d.text((1880, 484), "A. Dell '58", font=font("hand", 26), fill=rgb("8fa08a"))
    brush = (layered(w, h, 7) - 0.5) * 30 + (np.asarray(picture.convert("L").filter(ImageFilter.GaussianBlur(1))) * 0)
    save(image(np.asarray(picture).astype(float) + brush[..., None]), "mural.webp", quality=88)


S = 512


def disc(d, cx, cy, r, **k):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], **k)


def slide_freckle():
    art = mix(rgb("2a2433"), rgb("4a4058"), layered(S, S, 40))
    y, x = np.mgrid[0:S, 0:S]
    points = dice.uniform(0, S, (150, 2))
    near = np.full((S, S), 1e9)
    next_ = np.full((S, S), 1e9)
    for px, py in points:
        far = np.hypot(x - px, y - py)
        next_ = np.where(far < near, near, np.minimum(next_, far))
        near = np.minimum(near, far)
    art = mix(art, rgb("6b5f7e"), np.clip(1.6 - (next_ - near) / 1.6, 0, 1) * 0.8)
    for px, py in points[::3]:
        far = np.hypot(x - px, y - py)
        art = mix(art, rgb("cdbcff"), np.exp(-(far / 9) ** 2))
        art = mix(art, rgb("ffffff"), np.exp(-(far / 3) ** 2))
    return image(art)


def slide_dust():
    """Every grain is the same grain."""
    art = image(mix(rgb("dcd8c6"), rgb("c8c4b0"), layered(S, S, 60)))
    d = ImageDraw.Draw(art)
    for _ in range(46):
        cx, cy, turn = dice.uniform(0, S), dice.uniform(0, S), dice.uniform(0, 6)
        for r, color in ((17, "5d5a66"), (13, "8a8696"), (7, "4a4655"), (3, "c4b6f0")):
            d.polygon([(cx + r * np.cos(turn + k * np.pi / 3.5), cy + r * np.sin(turn + k * np.pi / 3.5)) for k in range(7)], fill=rgb(color))
    return art


def slide_pie():
    art = mix(rgb("e8c98a"), rgb("b07c3a"), layered(S, S, 18))
    y, x = np.mgrid[0:S, 0:S]
    for _ in range(26):
        cx, cy, r = dice.uniform(0, S), dice.uniform(0, S), dice.uniform(18, 48)
        far = np.hypot(x - cx, (y - cy) * dice.uniform(0.7, 1.4))
        art = mix(art, rgb("f7e9c0"), np.clip((r - far) / 5, 0, 1) * 0.55)
        art = mix(art, rgb("8a5a28"), np.clip(1 - np.abs(far - r) / 2.4, 0, 1) * 0.6)
    return image(art)


def slide_water():
    art = image(mix(rgb("b9cfc4"), rgb("d8e2d2"), layered(S, S, 70)))
    d = ImageDraw.Draw(art, "RGBA")
    for _ in range(90):
        cx, cy, r = dice.uniform(0, S), dice.uniform(0, S), dice.uniform(1.5, 5)
        disc(d, cx, cy, r, outline=(70, 100, 92, 160), fill=(150, 180, 165, 90))
    for _ in range(12): # Diatoms
        cx, cy, turn, long = dice.uniform(30, S - 30), dice.uniform(30, S - 30), dice.uniform(0, 3), dice.uniform(18, 34)
        ax, ay = np.cos(turn), np.sin(turn)
        edge = [(cx + ax * long * t - ay * long * 0.24 * s * (1 - t * t), cy + ay * long * t + ax * long * 0.24 * s * (1 - t * t)) for s, ts in ((1, np.linspace(-1, 1, 14)), (-1, np.linspace(1, -1, 14))) for t in ts]
        d.polygon(edge, fill=(166, 150, 70, 150), outline=(90, 84, 40, 255))
        for t in np.linspace(-0.8, 0.8, 9):
            q = long * 0.2 * (1 - t * t)
            d.line([cx + ax * long * t - ay * q, cy + ay * long * t + ax * q, cx + ax * long * t + ay * q, cy + ay * long * t - ax * q], fill=(90, 84, 40, 200))
    # Very small, off to one side: three legs, a dome, and a hatch that is open.
    cx, cy = 372, 148
    for q in (-6, 0, 6):
        d.line([cx + q * 0.6, cy + 2, cx + q, cy + 8], fill=(60, 60, 74, 255))
    d.ellipse([cx - 12, cy - 3, cx + 12, cy + 4], fill=(110, 110, 128, 255), outline=(60, 60, 74, 255))
    d.ellipse([cx - 5, cy - 7, cx + 5, cy + 1], fill=(200, 188, 246, 255), outline=(60, 60, 74, 255))
    return art


def slide_moss():
    art = image(mix(rgb("cfe0ae"), rgb("dfe8c4"), layered(S, S, 50)))
    d = ImageDraw.Draw(art, "RGBA")
    for row in range(-1, 9):
        for i in range(-1, 6):
            cx, cy = i * 104 + (row % 2) * 52 + dice.uniform(-4, 4), row * 62 + dice.uniform(-3, 3)
            hexagon = [(cx - 50, cy), (cx - 30, cy - 29), (cx + 30, cy - 29), (cx + 50, cy), (cx + 30, cy + 29), (cx - 30, cy + 29)]
            d.polygon(hexagon, fill=(150, 190, 90, 120), outline=(70, 110, 48, 255))
            for _ in range(13):
                a, r = dice.uniform(0, 6.3), dice.uniform(8, 1 + 21)
                disc(d, cx + np.cos(a) * r * 1.5, cy + np.sin(a) * r, dice.uniform(3, 5.5), fill=(64, 130, 44, 235))
    return art


def slide_thread():
    """Cloth from the Article's seat. The weave closes on itself."""
    y, x = np.mgrid[0:S, 0:S].astype(float) - S / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    one, two = np.sin(r * 0.16 + a * 6), np.sin(r * 0.16 - a * 6)
    art = mix(rgb("5e5870"), rgb("b4acc8"), np.clip(one * 0.5 + 0.5, 0, 1))
    over = np.sin(a * 6) * np.cos(r * 0.16) > 0
    art = np.where(over[..., None], mix(rgb("3e3a50"), rgb("d9d3e6"), np.clip(two * 0.5 + 0.5, 0, 1)), art)
    art *= (0.9 + 0.2 * np.sin(r * 1.1 + a * 30))[..., None]
    art = mix(art, rgb("d6c8ff"), np.exp(-(r / 16) ** 2))
    return image(art)


def slide_snow():
    art = image(mix(rgb("33465a"), rgb("4a6076"), layered(S, S, 90)))
    d = ImageDraw.Draw(art, "RGBA")
    for cx, cy, r, n in ((150, 170, 92, 6), (356, 120, 70, 6), (330, 356, 104, 6), (118, 392, 66, 5)):
        for k in range(n):
            a = k * 2 * np.pi / n + cx
            c, s_ = np.cos(a), np.sin(a)
            d.line([cx, cy, cx + c * r, cy + s_ * r], fill=(226, 238, 248, 240), width=5)
            for t in (0.35, 0.55, 0.75, 0.9):
                for side in (-1, 1):
                    e = a + side * 1.05
                    long = r * (0.42 - 0.3 * abs(t - 0.5))
                    d.line([cx + c * r * t, cy + s_ * r * t, cx + c * r * t + np.cos(e) * long, cy + s_ * r * t + np.sin(e) * long], fill=(214, 230, 244, 220), width=3)
        disc(d, cx, cy, r * 0.13, fill=(238, 246, 252, 255))
    return art.filter(ImageFilter.GaussianBlur(0.7))


def slide_blank():
    art = image(mix(rgb("e4e2d6"), rgb("dcdacc"), layered(S, S, 120)))
    d = ImageDraw.Draw(art)
    d.text((348, 330), "still nothing. J.O.", font=font("hand", 15), fill=rgb("6a6e8c"))
    d.text((350, 346), "you looked, though.", font=font("hand", 13), fill=rgb("8a7ab0"))
    return art


def slides():
    sheet = Image.new("RGB", (4 * S, 2 * S))
    for i, make in enumerate((slide_freckle, slide_dust, slide_pie, slide_water, slide_moss, slide_thread, slide_snow, slide_blank)):
        sheet.paste(make(), (i % 4 * S, i // 4 * S))
    save(sheet, "slides.webp", quality=88)


FW, FH = 384, 480


def film(paint, number, words):
    """A film is dark where nothing stopped the ray. `paint` draws in layers that add up."""
    dense = np.zeros((FH, FW))

    def add(draw, amount, blur=0.8):
        nonlocal dense
        layer = Image.new("L", (FW, FH), 0)
        draw(ImageDraw.Draw(layer))
        dense = dense + gaussian_filter(np.asarray(layer) / 255.0, blur) * amount

    paint(add)
    glow = 1 - np.exp(-dense)
    grain = dice.normal(0, 0.012, (FH, FW)) + (layered(FW, FH, 60) - 0.5) * 0.05
    art = mix(rgb("0a1218"), rgb("dbe8ee"), np.clip(glow + 0.05 + grain, 0, 1))
    picture = image(art)
    d = ImageDraw.Draw(picture)
    d.text((14, FH - 40), f"ANNEX  L.S. {number}", font=font("typed", 17), fill=rgb("c8d6dc"))
    d.text((14, FH - 22), words, font=font("typed", 14), fill=rgb("9fb0b8"))
    d.text((FW - 30, 10), "R", font=font("bold", 24), fill=rgb("dfeaf0"))
    return picture


def film_lunch(add):
    add(lambda d: d.rounded_rectangle([60, 150, 324, 330], 18, outline=255, width=7), 1.0)
    add(lambda d: d.rounded_rectangle([60, 150, 324, 330], 18, fill=255), 0.18)
    add(lambda d: d.arc([150, 112, 234, 190], 180, 360, fill=255, width=8), 1.2)
    add(lambda d: d.rounded_rectangle([84, 180, 150, 312], 12, fill=255), 0.5) # Flask
    add(lambda d: d.rectangle([92, 172, 142, 184], fill=255), 1.0)
    add(lambda d: d.polygon([(172, 300), (250, 300), (250, 232)], fill=255), 0.35, 2)
    add(lambda d: disc(d, 284, 270, 26, fill=255), 0.35, 3) # An apple
    add(lambda d: [disc(d, 284 + q, 272, 3, fill=255) for q in (-4, 4)], 0.7)
    add(lambda d: d.rounded_rectangle([188, 196, 236, 212], 6, fill=255), 0.9)


def film_boxes(add):
    for k in range(9): # A box in a box
        g = 14 + k * 19
        add(lambda d: d.rectangle([20 + g, 70 + g, 364 - g, 414 - g], outline=255, width=3), 0.5 + 0.06 * k)
    add(lambda d: disc(d, 192, 242, 5, fill=255), 3.0, 2)


def film_nine(add):
    add(lambda d: d.ellipse([72, 150, 312, 362], fill=255), 0.3, 12)
    for k in range(40): # No bones: a coil of small lights
        a, r = k * 0.42, 6 + k * 2.1
        add(lambda d: disc(d, 192 + np.cos(a) * r, 262 + np.sin(a) * r * 0.8, 2.4 + (k % 3) * 0.8, fill=255), 1.5, 1.4)
    for bx, by, r in ((150, 312, 13), (236, 306, 10), (196, 330, 11)): # Buttons, sewn-on kind
        add(lambda d: disc(d, bx, by, r, fill=255), 1.1)
        add(lambda d: [disc(d, bx + q, by + p, 1.7, fill=255) for q in (-3, 3) for p in (-3, 3)], -0.9, 0.5)


def film_hand(add):
    fingers = ((104, 250, 70, 178), (140, 214, 122, 112), (180, 204, 176, 88), (220, 212, 230, 106), (252, 236, 282, 150))
    palm = [(110, 260), (150, 214), (250, 224), (272, 300), (250, 420), (140, 420)]
    add(lambda d: d.polygon(palm, fill=255), 0.28, 8)
    for x0, y0, x1, y1 in fingers:
        add(lambda d: d.line([x0, y0, x1, y1], fill=255, width=40), 0.26, 7)
        for t0, t1 in ((-0.75, -0.08), (0.0, 0.42), (0.5, 0.78), (0.85, 1.04)):
            a = np.array([x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0])
            c = np.array([x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1])
            if t0 < 0:
                a = np.array([192 + (x0 - 192) * 0.55, 372])
            add(lambda d: d.line([*a, *c], fill=255, width=11), 0.75, 1.6)
            add(lambda d: [disc(d, *q, 8, fill=255) for q in (a, c)], 0.35, 1.6)
    add(lambda d: [disc(d, 192 + dx, 398 + dy, 13, fill=255) for dx, dy in ((-30, 0), (-8, -6), (16, -4), (36, 4), (-18, 18), (6, 18), (28, 20))], 0.6, 2)
    add(lambda d: d.ellipse([196, 26, 340, 128], fill=255), 0.55, 3) # And what the hand is holding
    add(lambda d: d.ellipse([246, 60, 290, 92], fill=255), -0.5, 3)


def film_suitcase(add):
    add(lambda d: d.rounded_rectangle([34, 130, 350, 350], 14, outline=255, width=6), 0.9)
    add(lambda d: d.rounded_rectangle([34, 130, 350, 350], 14, fill=255), 0.14)
    add(lambda d: d.arc([150, 96, 234, 164], 180, 360, fill=255, width=9), 1.0)
    add(lambda d: [d.rectangle([q, 126, q + 24, 146], fill=255) for q in (80, 280)], 1.4)
    add(lambda d: d.polygon([(60, 330), (60, 200), (100, 176), (176, 176), (214, 200), (214, 330)], fill=255), 0.22, 3) # A folded shirt
    add(lambda d: [disc(d, 137, q, 4, fill=255) for q in range(196, 330, 26)], 0.9)
    add(lambda d: disc(d, 284, 240, 32, outline=255, width=5), 1.1) # An alarm clock
    add(lambda d: [disc(d, 284 + q, 206, 10, fill=255) for q in (-20, 20)], 0.9)
    add(lambda d: d.line([284, 240, 284, 218], fill=255, width=3), 1.2)
    add(lambda d: d.line([284, 240, 300, 246], fill=255, width=3), 1.2)
    add(lambda d: d.line([240, 316, 330, 316], fill=255, width=6), 0.9) # A toothbrush
    add(lambda d: d.rectangle([240, 306, 262, 316], fill=255), 0.6)


def film_pear(add):
    pear = [(192 + np.sin(a) * (92 - 34 * np.cos(a)), 262 - np.cos(a) * 128) for a in np.linspace(0, 2 * np.pi, 60)]
    add(lambda d: d.polygon(pear, fill=255), 0.35, 5)
    add(lambda d: d.line([192, 134, 206, 92], fill=255, width=7), 0.8, 1)
    add(lambda d: d.ellipse([130, 280, 254, 316], fill=255), 1.0, 1) # Exactly where the core should be
    add(lambda d: d.ellipse([162, 258, 222, 304], fill=255), 0.6, 1)
    add(lambda d: [d.line([192 + q * 0.6, 306, 192 + q, 338], fill=255, width=4) for q in (-46, 0, 46)], 1.0, 1)


def film_seed(add):
    add(lambda d: d.ellipse([110, 130, 274, 376], fill=255), 0.4, 4)
    add(lambda d: d.ellipse([110, 130, 274, 376], outline=255, width=7), 0.7, 1.4)
    for k in range(5): # Folded leaves, and between them something looking out
        add(lambda d: d.arc([134 + k * 9, 170 + k * 15, 250 - k * 9, 350 - k * 4], 200, 520, fill=255, width=4), 0.55, 1.2)
    add(lambda d: disc(d, 192, 282, 15, fill=255), 1.3, 1.6)
    add(lambda d: disc(d, 192, 282, 6, fill=255), -1.3, 1)


def film_nothing(add):
    add(lambda d: d.text((70, 214), "NOTHING IN BOX", font=font("typed", 27), fill=255), 0.0)
    for k in range(4):
        add(lambda d: d.rectangle([90 + k, 130 + k, 294 - k, 350 - k], outline=255, width=2), 0.25)
    y, x = [(150, 200, 220)], 0
    add(lambda d: [disc(d, q, 226, 13, fill=255) for q in (146, 192, 238)], 0.13, 5) # Unless you stand back


def films():
    sheet = Image.new("RGB", (4 * FW, 2 * FH))
    for i, (paint, number, words) in enumerate(((film_lunch, "3-01", "LUNCH, SGT. DELL"), (film_boxes, "3-07", "BOX FROM THE ARTICLE"), (film_nine, "3-12", "NO. 9, ASLEEP. NO BONES. 3 BUTTONS"), (film_hand, "3-15", "HAND, SGT. DELL. WOULD NOT LET GO"),
            (film_suitcase, "3-19", "SUITCASE, FOUND PACKED"), (film_pear, "3-22", "PEAR, CANTEEN"), (film_seed, "3-26", "SEED, PACKET 4"), (film_nothing, "3-30", "EMPTY BOX. EMPTY. CHECKED"))):
        sheet.paste(film(paint, number, words), (i % 4 * FW, i // 4 * FH))
    save(sheet, "films.webp", quality=88)


LW, LH = 320, 256
FOODS = [ # Name, line below, maker, paper, band, ink, kind of picture
    ("PEACHES", "in their own light syrup", "Sun Porch", "f0c25a", "b5482c", "fff4dc", "round"),
    ("CUSTARD", "just add patience", "Aunt Dot's", "f4df9a", "3f6a86", "fdf6df", "bowl"),
    ("MUSTARD", "strong", "Old Sergeant", "d9a51e", "3a2a1a", "f8e9b8", "drop"),
    ("SALTINES", "listen to that snap", "Quiet Harbor", "eae2cc", "2f5a78", "f6f1e2", "square"),
    ("WALNUTS", "shelled, loudly", "Knock & Sons", "c8a274", "4a2f1e", "f7e8cc", "round"),
    ("BRAN FLAKES", "for the regular", "Morning Annex", "d8c39a", "8a3b2a", "fbf2dc", "flake"),
    ("BEETS", "sliced, red", "Deep Row", "d9b9b4", "7a1f36", "f9e6e0", "round"),
    ("SPINACH", "chopped", "Plain Dealer", "b9c79a", "2f5236", "f1f5df", "leaf"),
    ("MARSHMALLOWS", "soft, silent", "Cloud Pier", "ece9ea", "4a7f94", "fff7f6", "square"),
    ("COFFEE", "drip grind", "Night Desk", "7a5a40", "2a1c14", "f0dcc0", "drop"),
    ("PICKLES", "sour, crisp", "Colonel's Choice", "a8b56a", "36481f", "f2f3d4", "leaf"),
    ("CHALK", "blackboard, 12 sticks", "Schoolmaster", "dfe3e0", "44525a", "f4f6f4", "stick"),
]
SEEDS = [("PACKET 1", "Sunflower.", "Turns to the sun.", "e8b83a"), ("PACKET 2", "Sweet pea.", "Climbs.", "c98aa6"), ("PACKET 3", "From the ramp.", "Please label.", "9fb48a"), ("PACKET 4", "From the seat.", "Turns to something.", "a99ad0")]


def fitted(name, text, wide, size):
    while font(name, size).getlength(text) > wide:
        size -= 1
    return font(name, size)


def labels():
    sheet = Image.new("RGB", (4 * LW, 4 * LH), rgb("e8dfc8"))
    for i, (name, line, maker, paper, band, ink, kind) in enumerate(FOODS):
        card = Image.new("RGB", (LW, LH), rgb(paper))
        d = ImageDraw.Draw(card)
        deep = tuple(int(q * 0.8) for q in rgb(paper))
        for k in range(6): # The picture of what is inside
            cx, cy = 24 + (k % 6) * 54 + (k // 6) * 27, 27
            if kind == "round":
                disc(d, cx, cy, 19, fill=deep); disc(d, cx - 4, cy - 4, 10, fill=rgb(paper))
            elif kind == "square":
                d.rounded_rectangle([cx - 17, cy - 15, cx + 17, cy + 15], 4, fill=deep); [disc(d, cx + q, cy + p, 2, fill=rgb(paper)) for q in (-8, 0, 8) for p in (-6, 6)]
            elif kind == "leaf":
                d.polygon([(cx - 20, cy), (cx, cy - 13), (cx + 20, cy), (cx, cy + 13)], fill=deep); d.line([cx - 18, cy, cx + 18, cy], fill=rgb(paper), width=2)
            elif kind == "stick":
                d.rounded_rectangle([cx - 4, cy - 17, cx + 5, cy + 17], 3, fill=deep)
            elif kind == "flake":
                d.ellipse([cx - 18, cy - 10, cx + 18, cy + 11], fill=deep); d.arc([cx - 12, cy - 7, cx + 12, cy + 9], 200, 330, fill=rgb(paper), width=3)
            else:
                d.polygon([(cx, cy - 18), (cx + 12, cy + 4), (cx, cy + 15), (cx - 12, cy + 4)], fill=deep)
        d.rectangle([0, 104, LW, 186], fill=rgb(band))
        d.rectangle([0, 109, LW, 111], fill=rgb(ink)); d.rectangle([0, 179, LW, 181], fill=rgb(ink))
        d.text((LW / 2, 145), name, font=fitted("bold", name, LW - 26, 52), fill=rgb(ink), anchor="mm")
        d.text((LW / 2, 74), maker, font=fitted("script", maker, LW - 40, 38), fill=rgb(band), anchor="mm")
        d.text((LW / 2, 206), line, font=fitted("serif_italic", line, LW - 30, 24), fill=rgb(band), anchor="mm")
        d.text((LW / 2, 236), "NET WT. AS WEIGHED UPSTAIRS", font=font("sign_light", 14), fill=rgb(band), anchor="mm")
        sheet.paste(card, (i % 4 * LW, i // 4 * LH))
    for i, (name, what, more, color) in enumerate(SEEDS):
        card = Image.new("RGB", (LW, LH), rgb("e6dcc0"))
        d = ImageDraw.Draw(card)
        d.rectangle([12, 12, LW - 12, LH - 12], outline=rgb("6a5a44"), width=3)
        for k in range(9):
            a = k * 2 * np.pi / 9
            d.ellipse([LW / 2 + np.cos(a) * 34 - 15, 92 + np.sin(a) * 34 - 15, LW / 2 + np.cos(a) * 34 + 15, 92 + np.sin(a) * 34 + 15], fill=rgb(color))
        disc(d, LW / 2, 92, 20, fill=rgb("4a3a2a"))
        d.text((LW / 2, 32), name, font=font("typed", 24), fill=rgb("3a3026"), anchor="mm")
        d.text((LW / 2, 176), what, font=font("hand", 38), fill=rgb("26304a"), anchor="mm")
        d.text((LW / 2, 216), more, font=font("hand", 32), fill=rgb("26304a"), anchor="mm")
        sheet.paste(card, (i * LW, 3 * LH))
    save(sheet, "labels.webp", quality=88)


def facts():
    """The wall chart: what is known about Specimen 9, drawn by Dr. Okafor."""
    w, h = 1024, 1280
    art = image(mix(rgb("ebe2c8"), rgb("ddd2b4"), layered(w, h, 120)))
    d = ImageDraw.Draw(art)
    ink, soft = rgb("33404e"), rgb("7a8488")
    d.rectangle([28, 28, w - 28, h - 28], outline=ink, width=4)
    d.text((w / 2, 92), "SPECIMEN 9", font=font("sign", 78), fill=ink, anchor="mm")
    d.text((w / 2, 154), "What we know. It is not much, and it is all nice.", font=font("hand", 44), fill=ink, anchor="mm")
    d.line([90, 196, w - 90, 196], fill=ink, width=3)
    body = [(350, 960), (330, 860), (350, 760), (420, 680), (470, 610), (480, 540), (510, 470), (580, 432), (650, 440), (706, 490), (716, 560), (694, 630), (690, 700), (720, 790), (744, 880), (752, 960)]
    curve = np.array(body, float)
    fine = np.array([zoom(curve[:, 0], 8, order=3), zoom(curve[:, 1], 8, order=3)]).T
    d.polygon([tuple(q) for q in fine], fill=rgb("a59db4"))
    inside, chest = Image.new("L", (w, h), 0), Image.new("L", (w, h), 0)
    ImageDraw.Draw(inside).polygon([tuple(q) for q in fine], fill=255)
    ImageDraw.Draw(chest).ellipse([566, 610, 900, 1300], fill=255)
    art.paste(rgb("e9d6b6"), mask=Image.fromarray(np.minimum(np.asarray(inside), np.asarray(chest))))
    d.line([tuple(q) for q in fine], fill=ink, width=6, joint="curve")
    for k in range(9):
        cx = 372 + k * 47
        d.pieslice([cx - 27, 930, cx + 27, 988], 0, 180, fill=rgb("d3a08a"), outline=ink, width=4)
    for ex, ey, r in ((602, 540, 20), (644, 520, 23), (686, 545, 19)):
        disc(d, ex, ey, r, fill=rgb("1b1620")); disc(d, ex - 6, ey - 7, 6, fill=rgb("ffffff"))
    for turn, base in ((-1, (560, 440)), (1, (610, 430))): # Fronds, one curled and one open
        points = [(base[0] + turn * 24 * t, base[1] - 150 * t) for t in np.linspace(0, 1, 12)]
        if turn < 0:
            end = points[-1]
            points += [(end[0] - 26 + np.cos(a) * 34 * (1 - a / 9), end[1] - np.sin(a) * 34 * (1 - a / 9)) for a in np.linspace(0, 7, 30)]
        else:
            points += [(points[-1][0] + 60 * t, points[-1][1] - 70 * t) for t in np.linspace(0.1, 1, 8)]
            for (px, py) in points[3:]:
                d.line([px, py, px + 34, py + 12], fill=rgb("8a7fb0"), width=7); d.line([px, py, px - 30, py + 4], fill=rgb("8a7fb0"), width=7)
        d.line(points, fill=ink, width=8, joint="curve")
    tail = [(350 - 130 * t, 930 + 26 * np.sin(t * 3) - 60 * t) for t in np.linspace(0, 1, 14)]
    d.line(tail, fill=ink, width=12, joint="curve")
    d.ellipse([176, 838, 236, 892], fill=rgb("cdbcff"), outline=ink, width=4)
    for sx, sy in ((400, 800), (440, 740), (390, 880), (460, 830), (500, 700), (450, 900), (520, 780), (510, 880), (540, 620)):
        disc(d, sx, sy, 10, fill=rgb("efe8ff"), outline=rgb("8a7fb0"), width=2)
    notes = [((70, 300), (548, 330), "Fronds. Curled: shy.\nOpen: interested."), ((760, 430), (712, 520), "Eyes, 3.\nBlink left\nto right."), ((70, 560), (452, 720), "Lights. It says\nthings with these.\nWe say them back."),
             ((770, 700), (736, 800), "Chest. Hums\nwhen pleased."), ((70, 1030), (206, 900), "Tail. Lit end\ngoes on first."), ((560, 1050), (560, 990), "Eats by sitting on it.\nNo mouth. Do not worry.")]
    for (tx, ty), end, text in notes:
        d.multiline_text((tx, ty), text, font=font("hand", 38), fill=rgb("26305a"), spacing=2)
        box = d.multiline_textbbox((tx, ty), text, font=font("hand", 38), spacing=2)
        d.line([((box[0] + box[2]) / 2 if ty > 1000 else (box[2] + 8 if end[0] > tx else box[0] - 8)), box[1] - 6 if ty > 1000 else (box[1] + box[3]) / 2, *end], fill=soft, width=3)
    d.line([90, 1176, w - 90, 1176], fill=ink, width=3)
    d.text((w / 2, 1214), "Bones: none.   Harm done: none.   Buttons taken: 41.", font=font("typed", 30), fill=ink, anchor="mm")
    save(art, "facts.webp", quality=88)


if __name__ == "__main__":
    for make in (skin, mural, slides, films, labels, facts):
        if len(sys.argv) == 1 or make.__name__ in sys.argv[1:]:
            make()
