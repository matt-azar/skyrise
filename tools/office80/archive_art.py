#!/usr/bin/env python3
"""Draws the picture that everything on the 1986 archive's shelves shares: box
fronts, typed labels, number tickets, ledger spines and folder edges.

Needs Pillow and numpy. Run it from the repository's top folder. The places of the
pieces are repeated in game/props/office80/archive_goods.gd.
"""
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 2048
OUT = "art/textures/office80_archive/goods.jpg"
random.seed(26)
dice = np.random.default_rng(26)
sheet = Image.new("RGB", (SIZE, SIZE), "#ffffff")


def font(name, size):
    return ImageFont.truetype(f"art/fonts/{name}.ttf", size)


def grain(w, h, color, rough=9, fibre=6, blotch=10):
    """Card or cloth: fine specks, long fibres and slow stains."""
    base = np.array(Image.new("RGB", (1, 1), color))[0, 0].astype(float)
    x = np.ones((h, w, 1)) * base
    x += dice.normal(0, rough, (h, w, 1))
    x += np.repeat(dice.normal(0, fibre, (h, 1, 1)), w, 1)
    slow = Image.fromarray((dice.uniform(0, 255, (h // 32 + 2, w // 32 + 2))).astype("uint8")).resize((w, h), Image.BICUBIC)
    x += (np.array(slow)[:, :, None] / 255.0 - 0.5) * 2 * blotch
    return Image.fromarray(x.clip(0, 255).astype("uint8"))


def shade(im, edge=0.35, reach=0.07):
    """Darkens the rim, as if handled and dusty."""
    w, h = im.size
    gx = np.minimum(np.arange(w), np.arange(w)[::-1]) / (w * reach)
    gy = np.minimum(np.arange(h), np.arange(h)[::-1]) / (h * reach)
    near = np.minimum(gx[None, :].clip(0, 1), gy[:, None].clip(0, 1))
    return Image.fromarray((np.array(im) * (1 - edge * (1 - near))[:, :, None]).clip(0, 255).astype("uint8"))


def put(im, x, y):
    sheet.paste(im, (x, y))


def box_front(color, ink, printed):
    im = grain(512, 416, color)
    d = ImageDraw.Draw(im)
    # Hand hole.
    d.rounded_rectangle((186, 92, 326, 140), 24, fill="#1a130d")
    d.rounded_rectangle((186, 88, 326, 136), 24, outline=ink, width=3)
    if printed:
        d.text((256, 40), "VESPER MUTUAL", font=font("bold", 44), fill=ink, anchor="mm")
        for i, word in enumerate(["CONTENTS", "FROM", "TO", "DESTROY"]):
            y = 350 + (i // 2) * 36
            x = 28 + (i % 2) * 236
            d.text((x, y), word, font=font("sign", 19), fill=ink, anchor="ls")
            d.line((x + 92, y, x + 212, y), fill=ink, width=2)
        d.text((x + 150, y - 3), "NO", font=font("hand", 40), fill="#26304a", anchor="ms")
    else:
        d.line((0, 402, 512, 402), fill=ink, width=3)
    for _ in range(5): # Scuffs.
        x, y = random.randrange(500), random.randrange(400)
        d.line((x, y, x + random.randrange(-40, 40), y + random.randrange(-12, 12)), fill="#cdb592", width=1)
    return shade(im)


put(box_front("#a98558", "#4a3524", True), 0, 0)
put(box_front("#c9bfa6", "#59402e", True), 512, 0)
put(box_front("#957248", "#3f2d1e", False), 1024, 0)
put(box_front("#7c8272", "#2f3a30", True), 1536, 0)

SUBJECTS = [
    ("CLOSED CLAIMS", "A - F", "1958-61"), ("CLOSED CLAIMS", "G - M", "1961-63"), ("GLASS, BROKEN", "", "1966"),
    ("GLASS, NOT BROKEN", "", "1966"), ("WATER", "", "1971"), ("WATER, OTHER", "", "1971-72"), ("DOGS", "", "1949-80"),
    ("HATS", "", "1938-44"), ("LIFE, LAPSED", "N - R", "1970"), ("LIFE, RESUMED", "", "1970"), ("FIRE", "SMALL", "1964"),
    ("FIRE", "MEDIUM", "1964"), ("PIANOS", "", "1952-77"), ("SURVEYS", "LEVELS 1-26", "1931"), ("STAIRS", "", "1959"),
    ("ACTS OF GOD", "MISC.", "1955"), ("ACTS, OTHER", "", "1955"), ("PREMIUMS", "S - Z", "1983"), ("CORRESPONDENCE", "UNANSWERED", "1967"),
    ("CORRESPONDENCE", "ANSWERED TWICE", "1968"), ("MARINE", "", "1946-50"), ("LIVESTOCK", "", "1951"), ("KEYS", "", "UNDATED"),
    ("DUPLICATES", "", "1974"), ("DUPLICATES", "", "1974"), ("EVIDENCE", "SOFT", "1969"), ("WEDDINGS", "", "1957-60"),
    ("AWNINGS", "", "1948"), ("BOATS", "INLAND", "1962"), ("REINSURANCE", "", "1975-79"), ("WITNESSES", "E - K", "1973"), ("LOST, FOUND", "", "1976"),
]
for i, (what, more, year) in enumerate(SUBJECTS):
    im = grain(256, 128, random.choice(["#e8dfc6", "#ddd2b4", "#ece6d4", "#d8cba8"]), 5, 2, 9)
    d = ImageDraw.Draw(im)
    d.rectangle((5, 5, 250, 122), outline="#8c3b2c", width=3)
    d.text((128, 23), "RECORDS DIVISION", font=font("sign", 13), fill="#8c3b2c", anchor="mm")
    size = 32 if len(what) < 12 else 25
    d.text((128 + random.randrange(-6, 7), 55), what, font=font("typed", size if len(what) < 15 else 21), fill="#2a2622", anchor="mm")
    d.text((22, 98), more, font=font("typed", 19 if len(more) < 11 else 14), fill="#3a342c", anchor="lm")
    d.text((236, 98), year, font=font("typed", 21), fill="#3a342c", anchor="rm")
    put(im, (i % 8) * 256, 416 + (i // 8) * 128)

for n in range(15):
    im = grain(128, 96, "#e9e1c9", 4, 2, 6)
    d = ImageDraw.Draw(im)
    d.rectangle((3, 3, 124, 92), outline="#6b6455", width=2)
    d.text((64, 52), str(n + 1), font=font("bold", 86), fill="#7a2a22", anchor="mm")
    put(im, n * 128, 928)

SPINES = ["#5c1f1c", "#26382c", "#2b2a2c", "#6b4a26", "#5c1f1c", "#24304a", "#26382c", "#7a2f22",
          "#3a2a20", "#28292b", "#64502e", "#472026", "#8a8c86", "#a7503a", "#33524f", "#5a5a58"]
for i, color in enumerate(SPINES):
    im = grain(128, 512, color, 7, 2, 9)
    d = ImageDraw.Draw(im)
    if i < 12: # Bound ledgers: bands, gilt and a paper label.
        gilt = "#b99a55"
        for y in (34, 46, 150, 330, 430, 474):
            d.line((0, y, 128, y), fill=gilt, width=3 if y in (34, 474) else 2)
        for y in (92, 380):
            d.rectangle((0, y, 128, y + 14), fill="#1d1613")
        d.rectangle((14, 176, 114, 306), fill="#d9ceb0", outline="#6b5a3a", width=2)
        d.text((64, 206), random.choice(["LEDGER", "RECEIPTS", "LOSSES", "CLAIMS", "CASH"]), font=font("serif_bold", 18), fill="#2a2622", anchor="mm")
        d.text((64, 244), str(1931 + i * 4), font=font("typed", 32), fill="#2a2622", anchor="mm")
        d.text((64, 282), "VOL. " + str(random.randrange(1, 19)), font=font("typed", 18), fill="#2a2622", anchor="mm")
    else: # Lever arch files with a finger hole.
        d.rectangle((16, 60, 112, 300), fill="#e4dcc4", outline="#5a5348", width=2)
        d.text((64, 120), str(random.randrange(100, 999)), font=font("typed", 38), fill="#2a2622", anchor="mm")
        d.text((64, 190), random.choice(["Misc.", "Paid", "Pending", "see Ivy"]), font=font("hand", 40), fill="#26304a", anchor="mm")
        d.ellipse((40, 390, 88, 438), fill="#0f0e0d", outline="#a8a8a4", width=6)
    # Round the back.
    across = 1 - 0.55 * np.abs(np.linspace(-1, 1, 128)) ** 3
    put(Image.fromarray((np.array(im) * across[None, :, None]).astype("uint8")), i * 128, 1024)


def folders(tied):
    """The front of a pile of folders lying flat."""
    im = Image.new("RGB", (512, 256), "#5e4a30")
    d = ImageDraw.Draw(im)
    y = 255
    while y > 0:
        deep = random.randrange(4, 15)
        color = random.choice(["#cdb27c", "#c4a56c", "#d8c294", "#b99a62", "#c9b384", "#a9a98c", "#c08a6a"])
        d.rectangle((0, y - deep, 512, y), fill=color)
        for line in range(y - deep + 2, y - 1, 2):
            if random.random() < 0.6:
                a = random.randrange(0, 60)
                d.line((a, line, 512 - random.randrange(0, 60), line), fill="#ece6d4")
        d.line((0, y - deep, 512, y - deep), fill="#6d5636")
        if deep > 9 and random.random() < 0.6:
            x = random.randrange(20, 380)
            d.rounded_rectangle((x, y - deep - 5, x + 96, y - 1), 4, fill=color, outline="#6d5636")
            d.text((x + 48, y - deep / 2 - 3), random.choice(["ABEL", "26-41", "PAID", "VOSS", "17-B", "OPEN", "IVY", "PELL"]), font=font("typed", 11), fill="#2a2622", anchor="mm")
        y -= deep
    if tied:
        for x in (150, 162):
            d.line((x, 0, x - 3, 256), fill="#8d2f28", width=7)
        d.ellipse((138, 96, 176, 120), outline="#8d2f28", width=7)
        d.line((157, 116, 128, 168), fill="#8d2f28", width=6)
        d.line((157, 116, 184, 176), fill="#8d2f28", width=6)
    im = Image.fromarray((np.array(im).astype(float) + dice.normal(0, 5, (256, 512, 1))).clip(0, 255).astype("uint8"))
    return shade(im.filter(ImageFilter.GaussianBlur(0.6)), 0.3, 0.05)


for i in range(4):
    put(folders(i % 2 == 0), i * 512, 1536)

# Archive cases of grey board with a pull ring, 1792 to 2048.
for i, color in enumerate(["#8f8f88", "#7f867c", "#9a917e", "#86807a"]):
    im = grain(128, 256, color, 5, 2, 7)
    d = ImageDraw.Draw(im)
    d.rectangle((18, 26, 110, 116), fill="#e4dcc4", outline="#5a5348", width=2)
    for j, line in enumerate([str(1931 + random.randrange(50)), random.choice(["Deeds", "Plans", "Photos", "Wills"])]):
        d.text((64, 50 + j * 36), line, font=font(["typed", "hand"][j], [24, 32][j]), fill="#2a2622", anchor="mm")
    d.ellipse((46, 160, 82, 196), outline="#4c4a44", width=7)
    put(shade(im, 0.4, 0.1), i * 128, 1792)
put(shade(grain(256, 256, "#e6e0d2", 7, 7, 8), 0.12), 512, 1792) # Plain card, to be tinted.
pages = grain(256, 256, "#d8cca8", 5, 26, 6) # Page edges, lines across.
put(pages, 768, 1792)
put(grain(256, 256, "#e8e6e0", 12, 3, 6), 1024, 1792) # Cloth, to be tinted.
white = Image.new("RGB", (256, 256), "#ffffff")
put(white, 1280, 1792)
sheet.save(OUT, quality=88)
