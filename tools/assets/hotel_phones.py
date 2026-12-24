#!/usr/bin/env python3
"""Draws the switchboard's face, the annunciator, dials, clocks and the founder's portrait."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/hotel_phones"
OUT.mkdir(exist_ok=True)
GOLD, CREAM, INK = "#c9a050", "#eadfc0", "#1c1814"
JACKS = [["Desk", "Office", "Kitchen", "Bar", "Dining", "Exchange", "Street"],
         ["Library", "Card Room", "Barber", "Ballroom", "Level 12", "2513", ""],
         ["2401", "2402", "2403", "2404", "2405", "2406", "2407"],
         ["2501", "2502", "2503", "2504", "2505", "2506", "2508"]]


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def center(d, x, y, text, f, fill):
    d.text((x, y), text, font=f, fill=fill, anchor="mm")


def board():
    """1.34 by 0.74 m at 800 dots a meter. Jacks are 0.18 m apart, rows 0.16 m."""
    w, h = 1072, 592
    im = Image.new("RGB", (w, h), "#16110d")
    d = ImageDraw.Draw(im)
    for g in (6, 12):
        d.rectangle([g, g, w - g, h - g], outline=GOLD, width=2)
    for r, row in enumerate(JACKS):
        for c, name in enumerate(row):
            x, y = w / 2 + (c - 3) * 144, h / 2 + (r - 1.5) * 128 # the jack itself
            d.rounded_rectangle([x - 64, y - 58, x + 64, y + 58], 8, outline="#5a4522", width=2)
            d.rounded_rectangle([x - 56, y + 28, x + 56, y + 52], 4, fill=CREAM if name else "#2a221a", outline=GOLD)
            center(d, x, y + 40, name, font("typed", 19), INK)
            d.text((x - 56, y - 54), str(r * 7 + c + 1), font=font("deco", 17), fill=GOLD)
    im.save(OUT / "board.png", optimize=True)


def annunciator():
    """1.1 by 0.86 m at 800 dots a meter: windows 0.14 m apart, rows 0.15 m."""
    w, h = 880, 688
    im = Image.new("RGB", (w, h), "#1b130e")
    d = ImageDraw.Draw(im)
    for g in (8, 14):
        d.rectangle([g, g, w - g, h - g], outline=GOLD, width=3)
    center(d, w / 2, 52, "THE EVENHOLM", font("deco", 44), GOLD)
    for i in range(3):
        d.rectangle([w / 2 - 330 + i * 60, 88 + i * 7, w / 2 + 330 - i * 60, 90 + i * 7], fill=GOLD)
    for r, row in enumerate(JACKS):
        for c, name in enumerate(row):
            x, y = w / 2 + (c - 3) * 112, 178 + r * 120
            d.rectangle([x - 42, y - 34, x + 42, y + 22], fill="#050403", outline=GOLD, width=3)
            center(d, x, y + 40, name, font("deco", 19), CREAM)
    im.save(OUT / "annunciator.png", optimize=True)


def dials():
    big = 768
    # The telephone's number plate and the finger wheel over it.
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = big / 2
    d.ellipse([4, 4, big - 4, big - 4], fill=CREAM)
    wheel = Image.new("RGBA", (big, big), (0, 0, 0, 0)); e = ImageDraw.Draw(wheel)
    e.ellipse([10, 10, big - 10, big - 10], fill="#c29a4a", outline="#6a4e1e", width=8)
    e.ellipse([200, 200, big - 200, big - 200], fill="#a98238", outline="#6a4e1e", width=6)
    e.ellipse([225, 225, big - 225, big - 225], fill=CREAM, outline="#6a4e1e", width=5)
    for i in range(10):
        a = math.radians(55 + 28 * i); x, y = m + 283 * math.cos(a), m - 283 * math.sin(a)
        center(d, x, y, str((i + 1) % 10), font("bold", 84), INK)
        e.ellipse([x - 56, y - 56, x + 56, y + 56], fill="#6a4e1e")
        e.ellipse([x - 50, y - 50, x + 50, y + 50], fill=(0, 0, 0, 0))
    im.resize((256, 256), Image.LANCZOS).save(OUT / "plate.png", optimize=True)
    wheel.resize((256, 256), Image.LANCZOS).save(OUT / "wheel.png", optimize=True)
    # The safe's dial, 0 at the top and numbers rising clockwise.
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([4, 4, big - 4, big - 4], fill="#121110", outline=GOLD, width=10)
    for i in range(100):
        a = math.radians(90 - 3.6 * i); inner = 300 if i % 10 == 0 else 325 if i % 5 == 0 else 340
        d.line([m + inner * math.cos(a), m - inner * math.sin(a), m + 366 * math.cos(a), m - 366 * math.sin(a)], fill=CREAM, width=6 if i % 5 == 0 else 4)
        if i % 10 == 0:
            tile = Image.new("RGBA", (120, 120), (0, 0, 0, 0)); center(ImageDraw.Draw(tile), 60, 60, str(i), font("deco", 58), CREAM)
            tile = tile.rotate(-3.6 * i, Image.BICUBIC); im.alpha_composite(tile, (int(m + 255 * math.cos(a) - 60), int(m - 255 * math.sin(a) - 60)))
    im.resize((512, 512), Image.LANCZOS).save(OUT / "safe.png", optimize=True)
    # Three clocks.
    for name, hour, minute in (("HERE", 7, 42), ("UPSTAIRS", 7, 42), ("2508", 6, 5)):
        im = Image.new("RGBA", (big, big), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.ellipse([4, 4, big - 4, big - 4], fill=CREAM, outline=GOLD, width=26)
        for i in range(12):
            a = math.radians(90 - 30 * i); d.line([m + 270 * math.cos(a), m - 270 * math.sin(a), m + 330 * math.cos(a), m - 330 * math.sin(a)], fill=INK, width=18 if i % 3 == 0 else 8)
        center(d, m, m + 150, name, font("deco", 62), "#7a2a22")
        for turn, long, wide in ((hour + minute / 60, 170, 20), (minute / 5, 270, 12)):
            a = math.radians(90 - 30 * turn); d.line([m - 40 * math.cos(a), m + 40 * math.sin(a), m + long * math.cos(a), m - long * math.sin(a)], fill=INK, width=wide)
        d.ellipse([m - 20, m - 20, m + 20, m + 20], fill=INK)
        im.resize((256, 256), Image.LANCZOS).save(OUT / f"clock_{name.lower()}.png", optimize=True)


def portrait():
    """The founder, painted from behind, looking at his elevator."""
    w, h = 720, 960
    im = Image.new("RGB", (w, h), "#12211d"); d = ImageDraw.Draw(im)
    for i in range(24): # A sunburst over the doors.
        a = math.radians(i * 180 / 23); b = math.radians((i + .5) * 180 / 23)
        d.polygon([(w / 2, 330), (w / 2 + 900 * math.cos(a), 330 - 900 * math.sin(a)), (w / 2 + 900 * math.cos(b), 330 - 900 * math.sin(b))], fill="#22372d")
    d.rectangle([110, 330, w - 110, h], fill="#3a2716")
    for i in range(4):
        d.rectangle([110 + i * 16, 330 + i * 16, w - 110 - i * 16, h], outline="#8a6a30", width=3)
    d.rectangle([190, 410, w - 190, h], fill="#8d6b34")
    for x in (270, 450):
        for i in range(6):
            r = 26 + i * 17; d.arc([x - r, 640 - r, x + r, 640 + r], 180, 360, fill="#c9a050", width=3)
    d.rectangle([352, 410, 368, h], fill="#e9b45c") # Light between the doors.
    d.pieslice([w / 2 - 90, 280, w / 2 + 90, 460], 180, 360, fill="#caa050"); d.line([w / 2, 370, w / 2 + 52, 312], fill=INK, width=7)
    coat = [(120, h), (132, 760), (170, 690), (285, 640), (320, 600), (400, 600), (435, 640), (550, 690), (588, 760), (600, h)]
    d.polygon(coat, fill="#14120f")
    d.polygon([(500, 672), (550, 690), (588, 760), (600, h), (560, h), (548, 770)], fill="#2c241a")
    d.polygon([(296, 628), (424, 628), (404, 590), (316, 590)], fill="#d8cfb8")
    d.rectangle([318, 545, 402, 602], fill="#a3764f")
    d.ellipse([272, 395, 448, 585], fill="#a3764f"); d.ellipse([256, 475, 284, 530], fill="#a3764f"); d.ellipse([436, 475, 464, 530], fill="#b98a5e")
    d.pieslice([266, 385, 454, 610], 175, 365, fill="#6f6a62"); d.polygon([(268, 500), (452, 500), (430, 566), (290, 566)], fill="#6f6a62")
    for i in range(9):
        d.arc([290 + i * 4, 410 + i * 9, 430 - i * 4, 640], 200, 340, fill="#847e74", width=2)
    im = im.filter(ImageFilter.GaussianBlur(1.4))
    x = np.asarray(im, np.float32); rng = np.random.default_rng(3)
    small = Image.fromarray((rng.random((h // 5, w // 14)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC) # Brush strokes.
    x = x * (0.86 + 0.28 * np.asarray(small, np.float32)[..., None] / 255)
    yy, xx = np.mgrid[0:h, 0:w]; x *= (1.12 - 0.55 * (((xx / w - .5) ** 2 + (yy / h - .5) ** 2) * 2))[..., None]
    Image.fromarray(np.clip(x, 0, 255).astype(np.uint8)).save(OUT / "portrait.jpg", quality=86, optimize=True)


board(); annunciator(); dials(); portrait()
