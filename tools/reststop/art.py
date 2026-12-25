#!/usr/bin/env python3
"""Draws the pictures of the rest stop on levels 72 and 73 into art/textures/reststop.

  python3 tools/reststop/art.py [dusk ...] && tools/assets/compress.py art/textures/reststop
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/reststop"
OUT.mkdir(parents=True, exist_ok=True)
dice = np.random.default_rng(72)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def digits():
    """The number wheel of a pump, 0 to 9 and round again."""
    im = Image.new("RGB", (96, 1280), (18, 20, 20))
    d = ImageDraw.Draw(im)
    for i in range(10):
        d.text((48, i * 128 + 64), str(i), font=font("sign", 104), fill=(232, 236, 230), anchor="mm")
    im.save(OUT / "digits.png")


def curtain():
    """Folds of cloth, lit from behind."""
    x = np.linspace(0, 1, 512)
    folds = 0.62 + 0.25 * np.sin(x * 78) + 0.13 * np.sin(x * 171 + 1.3)
    folds *= 1 - 0.5 * np.exp(-((x - 0.5) / 0.012) ** 2)
    y = np.linspace(0, 1, 384)[:, None]
    a = folds[None, :] * (0.8 + 0.2 * np.sin(y * 3.1)) + dice.normal(0, 0.02, (384, 512))
    Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).convert("RGB").save(OUT / "curtain.png")


def ridge(width, rough, seed):
    r = np.random.default_rng(seed)
    x = np.linspace(0, 1, width)
    y = np.zeros(width)
    for k in range(1, 40):
        y += np.sin(x * k * 2 * math.pi * 0.9 + r.uniform(0, 7)) * r.uniform(0.4, 1) / k ** rough
    return (y - y.min()) / (y.max() - y.min())


def vista():
    """Four layers, one above another: a sky just before dawn, and three ranges."""
    w, h = 1024, 352
    sheet = np.zeros((h * 4, w, 4), "uint8")
    y = np.linspace(0, 1, h)[:, None, None]
    sky = np.array([22, 40, 66]) * (1 - y) ** 1.4 + np.array([236, 150, 92]) * np.clip(y * 2.3 - 0.35, 0, 1) ** 1.6 + np.array([58, 108, 116]) * np.exp(-((y - 0.28) / 0.16) ** 2)
    sky = np.broadcast_to(sky, (h, w, 3)).copy()
    side = np.linspace(-1, 1, w)[None, :, None]
    sky *= 0.8 + 0.3 * np.exp(-((side - 0.3) / 0.5) ** 2)
    for _ in range(70):
        sx, sy = dice.integers(0, w), int(dice.uniform(0, 0.4) * h)
        sky[sy, sx] += 110 * dice.uniform(0.3, 1)
    sheet[:h, :, :3] = np.clip(sky + dice.normal(0, 2, (h, w, 1)), 0, 255)
    sheet[:h, :, 3] = 255
    looks = [((86, 104, 122), 0.34, 0.26, 1.15, 5), ((40, 66, 78), 0.52, 0.18, 1.25, 9), ((12, 26, 30), 0.70, 0.12, 1.4, 4)]
    for i, (color, base, tall, rough, seed) in enumerate(looks):
        line = (base + tall * (1 - ridge(w, rough, seed))) * h
        rows = np.arange(h)[:, None]
        inside = rows > line[None, :]
        depth = np.clip((rows - line[None, :]) / h * 3, 0, 1)
        # Each brush stroke leans down the slope.
        grain = np.asarray(Image.fromarray((dice.uniform(0, 1, (h // 4, w // 16)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)) / 255.0
        shade = 0.85 + 0.3 * grain - 0.25 * depth
        layer = np.clip(np.array(color)[None, None] * shade[..., None], 0, 255)
        if i == 0: # Snow, and the light has found it.
            snow = np.exp(-((rows - line[None, :]) / (24 + 30 * grain)) ** 2) * inside
            layer = layer * (1 - 0.7 * snow[..., None]) + np.array([244, 176, 140]) * 0.7 * snow[..., None]
        sheet[h * (i + 1):h * (i + 2), :, :3] = layer
        sheet[h * (i + 1):h * (i + 2), :, 3] = inside * 255
    Image.fromarray(sheet).save(OUT / "vista.png")


def glow(im, at, size, color, power=2.2):
    a = np.asarray(im).astype(float)
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    d = np.sqrt(((xs - at[0]) / size[0]) ** 2 + ((ys - at[1]) / size[1]) ** 2)
    a += np.array(color)[None, None] * (np.clip(1 - d, 0, 1) ** power)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def postcards():
    """Four views of here, as if printed in 1964: too much turquoise."""
    w, h = 768, 512
    cards = []
    def base(top, low, horizon):
        y = np.linspace(0, 1, h)[:, None, None]
        a = np.where(y < horizon, np.array(top) + (np.array(low) - np.array(top)) * (y / horizon) ** 1.5, 0)
        return Image.fromarray(np.broadcast_to(a, (h, w, 3)).astype("uint8").copy())
    # The pumps.
    im = base((6, 22, 34), (22, 62, 74), 0.62); d = ImageDraw.Draw(im)
    d.rectangle((0, 318, w, h), fill=(30, 36, 40))
    im = glow(im, (400, 330), (420, 150), (170, 190, 180)); d = ImageDraw.Draw(im)
    d.polygon([(110, 140), (690, 140), (660, 182), (140, 182)], fill=(236, 240, 232)); d.rectangle((110, 168, 690, 182), fill=(24, 150, 146))
    for x in (230, 560): d.rectangle((x, 182, x + 16, 360), fill=(220, 226, 220))
    for x in (300, 392, 484): d.rounded_rectangle((x, 250, x + 44, 372), 5, fill=(24, 150, 146)); d.rectangle((x + 7, 260, x + 37, 292), fill=(250, 246, 220))
    d.text((400, 160), "T E R N", font=font("round", 30), fill=(24, 110, 108), anchor="mm")
    cards.append((im, "Fill up at EXIT 72"))
    # The motel.
    im = base((8, 20, 38), (30, 66, 84), 0.7); d = ImageDraw.Draw(im)
    d.rectangle((0, 360, w, h), fill=(34, 38, 40)); d.rectangle((90, 190, 768, 372), fill=(206, 214, 206)); d.rectangle((90, 272, 768, 284), fill=(120, 130, 130))
    for row in (196, 292):
        for i in range(5):
            x = 120 + i * 130
            d.rectangle((x, row, x + 40, row + 76), fill=(20, 142, 138)); d.rectangle((x + 54, row + 12, x + 108, row + 52), fill=(255, 206, 120) if (i + row) % 3 == 0 else (30, 50, 58))
    d.rounded_rectangle((26, 60, 230, 176), 14, fill=(14, 80, 80)); d.text((128, 100), "HALFWAY", font=font("neon", 34), fill=(150, 255, 240), anchor="mm"); d.text((128, 146), "MOTEL", font=font("round", 40), fill=(255, 150, 80), anchor="mm")
    cards.append((im, "You're HALFWAY there!"))
    # The pool.
    im = base((4, 14, 24), (12, 40, 50), 0.4); d = ImageDraw.Draw(im)
    d.rectangle((0, 205, w, h), fill=(120, 128, 126)); d.polygon([(170, 250), (620, 250), (730, 450), (50, 450)], fill=(36, 196, 192))
    im = glow(im, (390, 320), (330, 120), (90, 60, 50)); d = ImageDraw.Draw(im)
    for i in range(16):
        y = 262 + i * 12; d.line([(150 - i * 6 + k * 40, y + 4 * math.sin(k + i)) for k in range(15)], fill=(120, 236, 228), width=2)
    d.ellipse((430, 330, 520, 372), outline=(250, 250, 240), width=16); d.arc((430, 330, 520, 372), 20, 70, fill=(224, 86, 34), width=16); d.arc((430, 330, 520, 372), 200, 250, fill=(224, 86, 34), width=16)
    cards.append((im, "The water's lovely"))
    # The road.
    im = base((10, 16, 30), (110, 80, 66), 0.5); d = ImageDraw.Draw(im)
    d.rectangle((0, 256, w, h), fill=(26, 40, 40)); d.polygon([(376, 256), (392, 256), (690, 512), (80, 512)], fill=(40, 44, 48))
    for i in range(8):
        a, b_ = (i / 8) ** 1.8, ((i + 0.55) / 8) ** 1.8
        d.polygon([(384 - 1 - 6 * a, 256 + 256 * a), (384 + 1 + 6 * a, 256 + 256 * a), (384 + 1 + 6 * b_, 256 + 256 * b_), (384 - 1 - 6 * b_, 256 + 256 * b_)], fill=(228, 170, 50))
    d.rectangle((520, 150, 700, 236), fill=(12, 96, 74)); d.rectangle((520, 150, 700, 236), outline=(230, 236, 230), width=4); d.text((610, 193), "EXIT 72", font=font("sign", 42), fill=(235, 240, 235), anchor="mm")
    cards.append((im, "Miles and miles of it"))
    sheet = Image.new("RGB", (w * 2, h * 2))
    for i, (im, line) in enumerate(cards):
        im = im.filter(ImageFilter.GaussianBlur(0.8)); d = ImageDraw.Draw(im)
        d.text((26, h - 62), line, font=font("script", 58), fill=(20, 24, 26), anchor="lm"); d.text((23, h - 65), line, font=font("script", 58), fill=(250, 244, 224), anchor="lm")
        a = np.asarray(im).astype(float)
        a = np.clip(a * np.array([1.06, 1.0, 0.94]) + 6 + dice.normal(0, 5, (h, w, 1)), 0, 255).astype("uint8")
        im = Image.fromarray(a); d = ImageDraw.Draw(im); d.rectangle((0, 0, w - 1, h - 1), outline=(240, 236, 222), width=14)
        sheet.paste(im, ((i % 2) * w, (i // 2) * h))
    sheet.save(OUT / "postcards.jpg", quality=86)


def road_map():
    """The road map on the store's wall."""
    w, h = 1600, 1000
    im = Image.new("RGB", (w, h), (236, 231, 208)); d = ImageDraw.Draw(im)
    for _ in range(26):
        x, y, r = dice.integers(0, w), dice.integers(0, h), dice.integers(40, 170)
        d.ellipse((x - r, y - r * 0.6, x + r, y + r * 0.6), fill=(214, 224, 196))
    d.line([(k * 40, 760 + 60 * math.sin(k * 0.35) + 25 * math.sin(k * 0.9)) for k in range(42)], fill=(150, 196, 206), width=12)
    middle = np.array([800, 500])
    names = ["Little Ordway", "Greater Ordway", "Marrow Falls", "Pruitt", "Dolan's Gap", "Tern City", "Lower Halfway", "Halfway", "Sill", "Old Sill"]
    routes = ["72", "9", "14", "72", "31", "106", "5", "22", "40"]
    for i in range(9): # Every road goes out to one town.
        a = i * 2 * math.pi / 9 + 0.2; reach = 260 + 110 * math.sin(i * 2.3)
        out = middle + np.array([math.cos(a) * reach * 1.7, math.sin(a) * reach])
        bend = middle + np.array([math.cos(a + 0.7) * reach * 1.5, math.sin(a + 0.7) * reach])
        points = []
        for k in range(81):
            t = k / 80
            p = (1 - t) ** 2 * middle + 2 * (1 - t) * t * bend * 0.5 + 2 * (1 - t) * t * out * 0.5 + t ** 2 * out
            points.append(tuple(p + 9 * np.array([math.sin(k * 0.7 + i), math.cos(k * 0.5 + i * 2)])))
        main = i % 3 == 0
        d.line(points, fill=(120, 50, 40) if main else (150, 140, 124), width=13 if main else 8, joint="curve"); d.line(points, fill=(228, 104, 60) if main else (250, 248, 238), width=8 if main else 4, joint="curve")
        spot = points[80]; d.ellipse((spot[0] - 9, spot[1] - 9, spot[0] + 9, spot[1] + 9), fill=(255, 255, 250), outline=(40, 40, 40), width=3)
        right = spot[0] > 801 or i == 6 # Lower Halfway stands beside the title.
        d.text((spot[0] + (16 if right else -16), spot[1] + (-18 if i == 6 else 4)), names[i], font=font("sign", 26), fill=(40, 46, 50), anchor="lm" if right else "rm"); near = points[34]
        d.text((near[0], near[1] - 20), routes[i], font=font("sign", 20), fill=(20, 110, 108), anchor="mm")
    d.ellipse((740, 440, 860, 560), fill=(20, 138, 134), outline=(255, 255, 250), width=7); d.text((800, 487), "EXIT", font=font("sign", 30), fill=(250, 252, 248), anchor="mm"); d.text((800, 523), "72", font=font("sign", 44), fill=(250, 252, 248), anchor="mm")
    d.text((800, 592), "YOU ARE HERE", font=font("sign", 28), fill=(190, 60, 30), anchor="mm")
    d.rectangle((40, 40, 560, 170), fill=(20, 138, 134)); d.text((66, 82), "TERN ROAD MAP", font=font("round", 50), fill=(255, 250, 230), anchor="lm"); d.text((66, 136), "Main roads and towns", font=font("sign_light", 32), fill=(230, 244, 240), anchor="lm")
    d.text((1560, 960), "Scale: 1 inch to 6 miles", font=font("sign_light", 28), fill=(80, 80, 76), anchor="rm")
    a = np.asarray(im).astype(float) + dice.normal(0, 2.5, (h, w, 1))
    for k in range(1, 6): a[:, w * k // 6 - 2:w * k // 6 + 2] *= 0.93 # Folds.
    a[h // 2 - 2:h // 2 + 2] *= 0.93
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(OUT / "map.jpg", quality=88)


def dusk():
    """The painting over the beds: a low sun behind three ridges, in flat strokes."""
    w, h = 768, 484
    v, u = np.mgrid[0:h, 0:w] / h
    grain = lambda size, seed: _soft(np.random.default_rng(seed).normal(size=(h, w)), size)
    stroke = grain((2, 26), 1) + .6 * grain((1.2, 9), 2)
    mix = lambda a, b, t: np.array(a)[None, None] * (1 - t[..., None]) + np.array(b)[None, None] * t[..., None]
    sky = mix((22, 66, 68), (206, 116, 58), np.clip((v + .035 * stroke) / .60, 0, 1) ** 1.9)
    sun = np.clip((.082 + .004 * stroke - np.hypot(u - .98, v - .385)) * 90, 0, 1)
    out = sky * (1 - sun[..., None]) + np.array((236, 206, 150)) * sun[..., None]
    for low, rough, seed, tone, lit in ((.565, .055, 3, (92, 74, 66), (164, 98, 62)), (.655, .070, 4, (40, 62, 62), (86, 80, 66)), (.775, .050, 5, (18, 42, 42), (30, 62, 58))):
        dice_ = np.random.default_rng(seed)
        x = np.arange(w) / h
        ridge = low + sum(rough / k * np.sin(x * k * dice_.uniform(1.6, 2.6) + dice_.uniform(0, 6)) for k in (1, 2, 4))
        # Flat-topped hills.
        ridge = np.where(ridge < low - rough * .35, low - rough * .35 + (ridge - low + rough * .35) * .15, ridge)
        inside = np.clip((v - ridge[None] + .004 * stroke) * 160, 0, 1)
        color = mix(lit, tone, np.clip((v - ridge[None]) / .10 + .25 * stroke, 0, 1))
        out = out * (1 - inside[..., None]) + color * inside[..., None]
    out *= (1 + .05 * stroke)[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype("uint8")).save(OUT / "dusk.jpg", quality=88)


def _soft(a, size):
    """Blurs by `size` dots down and across, to a spread of 1."""
    for axis, by in enumerate(size):
        reach = np.arange(-int(by * 3) - 1, int(by * 3) + 2)
        weight = np.exp(-(reach / by) ** 2 / 2)
        a = np.apply_along_axis(lambda line: np.convolve(np.pad(line, len(reach) // 2, "wrap"), weight, "valid"), axis, a)
    return a / a.std()


if __name__ == "__main__":
    for made in (digits, curtain, vista, postcards, road_map, dusk):
        if len(sys.argv) < 2 or made.__name__ in sys.argv:
            made()
            print(made.__name__)
