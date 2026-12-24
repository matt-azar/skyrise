#!/usr/bin/env python3
"""Draws the pictures for the Moon's surface around the base on level 69, all our own work.

  pip install numpy scipy pillow; tools/assets/moon_surface.py [NAME...]
  tools/assets/compress.py art/textures/moon_surface/skyline.jpg.import ...   after Godot has imported new ones

prints.png     a boot sole, a small bare foot and the round foot of a stand and a frost angel: red how high, green where
writing.png    words drawn in the dust with a finger, in the same way
skyline.jpg    the painted backdrop of the Earth set: Manhattan on a wet evening
wallpaper.jpg  its wallpaper
shade.png      a soft shadow, for under furniture
tv.jpg         what its television shows. Made from a picture of the set, out/shots/moon_surface_set_film.png
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

R = Path(__file__).resolve().parents[2]
OUT = R / "art/textures/moon_surface"
FONTS = R / "art/fonts"


def pressed(mask, tread, soft=2.0):
    """Height and cover from what was pressed in: a sharp edge, a raised lip, and what the sole left."""
    m = ndimage.gaussian_filter(mask.astype(np.float32), soft)
    far = ndimage.distance_transform_edt(mask < 0.5)
    lip = np.exp(-((far - 7) / 5.0) ** 2) * (mask < 0.5)
    high = 0.5 - 0.42 * m + 0.38 * tread * m + 0.28 * lip
    dice = np.random.default_rng(3)
    high += ndimage.gaussian_filter(dice.standard_normal(mask.shape), 2.5) * 0.12
    cover = np.clip(m * 1.4 + np.exp(-(far / 9.0) ** 2) * 0.8, 0, 1)
    return np.clip(high, 0, 1), cover


def picture(high, cover):
    return Image.fromarray((np.dstack([high, cover, np.zeros_like(high)]) * 255).astype(np.uint8))


def prints():
    size = 256
    cells = []
    y, x = np.mgrid[0:size, 0:size] / size - 0.5 # Toes at the top
    # A boot: a broad sole and a heel, with bars across.
    half = 0.17 + 0.045 * np.cos((y + 0.18) * 5.2) - 0.05 * np.clip(y - 0.05, 0, 1)
    boot = (np.abs(x + 0.02 * np.sin(y * 5)) < half) & (np.hypot(x / 0.92, np.clip(np.abs(y) - 0.24, 0, None)) < 0.215)
    bars = (np.sin(y * 2 * math.pi * 11) > -0.1).astype(np.float32)
    cells.append(pressed(boot, ndimage.gaussian_filter(bars, 1.5)))
    # A small bare foot.
    foot = np.zeros((size, size), bool)
    for cx, cy, rx, ry in ((0.0, 0.29, 0.125, 0.135), (0.045, 0.10, 0.085, 0.2), (0.0, -0.10, 0.17, 0.15),
                           (-0.115, -0.315, 0.062, 0.078), (-0.015, -0.335, 0.043, 0.052), (0.06, -0.31, 0.038, 0.046), (0.122, -0.265, 0.034, 0.042), (0.172, -0.205, 0.03, 0.038)):
        foot |= ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1
    cells.append(pressed(foot, np.zeros((size, size)), 3.0))
    # A round foot, of a stand or a tripod.
    cells.append(pressed(np.hypot(x, y) < 0.36, 0.5 * (np.hypot(x, y) < 0.12), 2.0))
    # A frost angel, lying with her head up: arms and legs swept.
    angel = np.zeros((size, size), bool)
    angel |= np.hypot(x / 0.075, (y + 0.36) / 0.085) < 1
    angel |= (np.abs(x) < 0.085) & (np.abs(y + 0.09) < 0.2)
    r, turn = np.hypot(x, y + 0.24), np.arctan2(np.abs(x), y + 0.24)
    angel |= (r < 0.36) & (r > 0.02) & (turn > 0.75) & (turn < 2.05)
    r, turn = np.hypot(x, y - 0.02), np.arctan2(np.abs(x), y - 0.02)
    angel |= (r < 0.43) & (turn < 0.52) & (turn > 0.07)
    cells.append(pressed(angel, 0.4 * (np.sin(r * 90) > 0.3), 3.0))
    picture(np.hstack([c[0] for c in cells]), np.hstack([c[1] for c in cells])).save(OUT / "prints.png")


def writing():
    """Two pictures, side by side: seven sets of initials, and a hopscotch court."""
    w, h = 1024, 512
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(str(FONTS / "hand.ttf"), 108)
    for i, (text, px, py, turn) in enumerate((("L.B.", 30, 20, 4), ("I.C.", 210, 60, -6), ("E.P.", 360, 10, 7), ("P.S.", 40, 190, -5), ("S.A.", 200, 225, 3), ("T.L.", 360, 180, -9), ("IVY", 175, 370, 2))):
        tile = Image.new("L", (230, 170), 0)
        ImageDraw.Draw(tile).text((20, 12), text, font=font, fill=255, stroke_width=4, stroke_fill=255)
        im.paste(255, (px - 20, py - 10), tile.rotate(turn, resample=Image.BICUBIC))
    d.line([(170, 492), (330, 486)], fill=255, width=9)
    for i, (cx, cy) in enumerate(((0, 0), (0, 1), (-0.5, 2), (0.5, 2), (0, 3), (-0.5, 4), (0.5, 4), (0, 5))):
        s = 78
        x0, y0 = 512 + 256 + (cx - 0.5) * s, 490 - (cy + 1) * s
        d.rectangle([x0, y0, x0 + s, y0 + s], outline=255, width=8)
        d.text((x0 + s / 2, y0 + s / 2), str(i + 1), font=ImageFont.truetype(str(FONTS / "hand.ttf"), 60), fill=255, anchor="mm", stroke_width=2, stroke_fill=255)
    high, cover = pressed(np.asarray(im) > 128, np.zeros((h, w)), 2.0)
    picture(high, cover).save(OUT / "writing.png")


def canvas(im, dice, size=2.2, amount=9):
    """Brush marks and the weave of canvas over a picture."""
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    long = ndimage.gaussian_filter(dice.standard_normal((h, w)), (1.2, 14)) * 30 + ndimage.gaussian_filter(dice.standard_normal((h, w)), (9, 1.4)) * 16
    sx = ndimage.gaussian_filter(dice.standard_normal((h, w)), 5) * 14 * size
    sy = ndimage.gaussian_filter(dice.standard_normal((h, w)), 5) * 14 * size
    yy, xx = np.mgrid[0:h, 0:w]
    a = np.dstack([ndimage.map_coordinates(a[..., c], [yy + sy, xx + sx], order=1, mode="nearest") for c in range(3)])
    weave = (np.sin(xx * 2.1) + np.sin(yy * 2.1)) * 1.3
    return Image.fromarray(np.clip(a + (long * amount / 9 + weave)[..., None], 0, 255).astype(np.uint8))


def skyline():
    dice = np.random.default_rng(1969)
    w, h = 1536, 1024
    y = np.linspace(0, 1, h)[:, None]
    stops = [(0, (32, 40, 78)), (0.35, (78, 72, 118)), (0.58, (196, 118, 112)), (0.72, (242, 176, 112)), (1, (120, 90, 96))]
    sky = np.zeros((h, w, 3), np.float32)
    for c in range(3):
        sky[..., c] = np.interp(y, [s[0] for s in stops], [s[1][c] for s in stops])
    clouds = ndimage.gaussian_filter(dice.standard_normal((h, w)), (12, 90)) * 900
    sky += np.clip(clouds, 0, 40)[..., None] * np.array([1, 0.6, 0.5])
    im = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)

    def tower(x, wide, top, color, windows, steps=()):
        base = h
        boxes = [(x - wide / 2, top, x + wide / 2, base)]
        for k, (part, up) in enumerate(steps):
            boxes.append((x - wide * part / 2, top - up, x + wide * part / 2, top))
        for x0, y0, x1, y1 in boxes:
            d.rectangle([x0, y0, x1, y1], fill=color)
            d.rectangle([x0, y0, x0 + (x1 - x0) * 0.22, y1], fill=tuple(min(int(v * 1.25 + 14), 255) for v in color)) # The west catches the last light
        if windows:
            for wx in np.arange(x - wide / 2 + 6, x + wide / 2 - 7, 11):
                for wy in np.arange(top + 10, base, 17):
                    if dice.random() < windows:
                        warm = [(255, 224, 150), (255, 206, 120), (240, 236, 200), (255, 190, 110)][dice.integers(4)]
                        d.rectangle([wx, wy, wx + 5, wy + 8], fill=warm)

    # Far to near, each row darker.
    for row, (color, low, high, chance, wides) in enumerate((((150, 104, 118), 560, 700, 0.03, (40, 90)), ((104, 78, 104), 520, 740, 0.16, (50, 110)), ((66, 56, 86), 560, 800, 0.30, (60, 130)))):
        x = -30
        while x < w + 40:
            wide = dice.uniform(*wides)
            tone = tuple(int(np.clip(v + dice.uniform(-10, 10), 0, 255)) for v in color)
            top = dice.uniform(low, high)
            steps = [(0.6, dice.uniform(15, 40))] if dice.random() < 0.5 else []
            tower(x + wide / 2, wide - 3, top, tone, chance, steps)
            if row > 0 and dice.random() < 0.35: # A water tank
                d.rectangle([x + wide * 0.4, top - 26, x + wide * 0.4 + 22, top - 6], fill=tone)
                d.polygon([(x + wide * 0.4 - 3, top - 26), (x + wide * 0.4 + 11, top - 38), (x + wide * 0.4 + 25, top - 26)], fill=tone)
            x += wide
        if row == 0: # The two everybody knows, behind the rest
            tower(520, 120, 400, (122, 90, 116), 0.22, [(0.82, 60), (0.6, 130), (0.36, 160)])
            d.polygon([(506, 240), (534, 240), (524, 130), (516, 130)], fill=(140, 100, 118))
            d.line([(520, 130), (520, 62)], fill=(160, 112, 120), width=4)
            tower(1080, 92, 470, (116, 88, 118), 0.2, [(0.8, 60), (0.62, 90)])
            for k in range(7):
                r = 34 * (1 - k / 7) ** 0.8
                d.polygon([(1080 - r, 382 - k * 22), (1080 + r, 382 - k * 22), (1080 + r * 0.55, 356 - k * 22), (1080 - r * 0.55, 356 - k * 22)], fill=(188 - k * 4, 152 - k * 4, 150))
            d.polygon([(1075, 250), (1085, 250), (1080, 120)], fill=(200, 164, 156))
    d.rectangle([0, 940, w, h], fill=(38, 34, 52))
    im = canvas(im.filter(ImageFilter.GaussianBlur(0.8)), dice)
    d = ImageDraw.Draw(im)
    for x in (512, 1024): # Where the canvas was sewn
        d.line([(x, 0), (x, h)], fill=(70, 60, 84), width=2)
    im.resize((1024, 683), Image.LANCZOS).save(OUT / "skyline.jpg", quality=88)


def wallpaper():
    s = 512
    im = Image.new("RGB", (s * 2, s * 2), (203, 196, 160))
    d = ImageDraw.Draw(im)
    for ox in (0, 512, 1024): # Ogees with a flower in each, repeating in 512
        for row in range(-1, 3):
            for shift in (0, 1):
                cx, cy = ox + shift * 256, row * 512 + shift * 256 + 256
                for scale, color in ((1, (176, 160, 104)), (0.86, (214, 206, 170)), (0.5, (190, 122, 62)), (0.36, (214, 206, 170)), (0.2, (126, 132, 74))):
                    pts = [(cx + 128 * scale * math.sin(t) * (0.72 + 0.28 * math.cos(t * 2)), cy - 250 * scale * math.cos(t)) for t in np.linspace(0, math.tau, 60)]
                    d.polygon(pts, fill=color)
    im = im.resize((s, s), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) + ndimage.gaussian_filter(np.random.default_rng(5).standard_normal((s, s)), 1.2, mode="wrap")[..., None] * 9
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "wallpaper.jpg", quality=86)


def shade():
    y, x = np.mgrid[0:64, 0:64] / 31.5 - 1
    d = np.clip(1 - np.maximum(np.abs(x), np.abs(y)) ** 2.2, 0, 1) * np.clip(1.25 - np.hypot(x, y) * 0.9, 0, 1)
    a = np.zeros((64, 64, 4), np.uint8)
    a[..., 3] = np.clip(d * 210, 0, 255)
    Image.fromarray(a).save(OUT / "shade.png")


def tv():
    """The set on its own television, with somebody at the window who isn't there."""
    im = Image.open(R / "out/shots/moon_surface_set_film.png").convert("L")
    w, h = im.size
    im = im.crop(((w - h * 4 // 3) // 2, 0, (w + h * 4 // 3) // 2, h)).resize((512, 384), Image.LANCZOS)
    who = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(who)
    x, y, sill = 322, 146, 188 # The right half of the window
    d.ellipse([x - 13, y - 14, x + 13, y + 13], fill=255)
    d.rounded_rectangle([x - 22, y + 12, x + 22, sill + 30], 9, fill=255)
    who = np.asarray(who.filter(ImageFilter.GaussianBlur(0.9))).astype(np.float32) / 255
    who[sill:] = 0
    who[:, 341:346] *= 0.2 # Behind the glazing bar
    a = np.asarray(im).astype(np.float32)
    a = a * (1 - who) + who * 46
    glass = np.zeros_like(a)
    yy, xx = np.mgrid[0:384, 0:512]
    glass[((xx - x) / 9) ** 2 + ((yy - y) / 7.5) ** 2 < 1] = 1 # And the lamp reflected in the visor
    a = a * (1 - glass * 0.6) + glass * 0.6 * (120 + (xx - x) * 6)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    im.save(OUT / "tv.jpg", quality=84)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or ["prints", "writing", "skyline", "wallpaper", "shade"]:
        globals()[name]()
        print("made", name)
