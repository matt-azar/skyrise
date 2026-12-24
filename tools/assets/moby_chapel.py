#!/usr/bin/env python3
"""Paints the Whaleman's Chapel's pictures: tools/assets/moby_chapel.py [NAME...]

  storm    the large painting behind the pulpit: Ludolf Backhuysen's "Ships in Distress off a
           Rocky Coast", 1667, National Gallery of Art, CC0, with our own isle of sunlight and
           angel's face painted in, as chapter 8 describes it
  tablets  the marble tablets in the walls, on one sheet of 4 by 3
  prints   a wet boot's print, and the white shape in the painting

Writes art/pictures/moby_chapel/. Needs Pillow, numpy and scipy.
"""
import io
import json
import math
import re
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/moby_chapel"
SHIPS = "https://api.nga.gov/iiif/fd08af53-328d-49b2-902e-e4636c6946ce/full/!2400,2400/0/default.jpg"
dice = np.random.default_rng(1851)


def clouds(w, h, size, seed):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w))
    for k in range(5):
        layer = gaussian_filter(rng.normal(size=(h, w)), size / 2 ** k, mode="wrap")
        out += layer / layer.std() * 0.55 ** k
    return (out - out.min()) / (out.max() - out.min())


def angel(size):
    """A face looking down a little to the left out of the light, as a sign painter would do it.
    Returns color and how much of it covers, size by size."""
    s = size * 3
    face = Image.new("RGB", (s, s), (236, 190, 116))
    d = ImageDraw.Draw(face)
    at = lambda x, y, rx, ry: [(x - rx) * s, (y - ry) * s, (x + rx) * s, (y + ry) * s]
    soft = lambda blur: face.filter(ImageFilter.GaussianBlur(blur * s))
    # Hair first, in locks that the light comes through
    for k in range(260):
        a = dice.uniform(-2.9, 2.9)
        r = 0.27 + dice.uniform(-0.02, 0.085)
        x, y = 0.5 + math.sin(a) * r * 0.96, 0.49 - math.cos(a) * r * 1.12
        c = [(184, 120, 52), (214, 154, 74), (152, 92, 40), (240, 196, 112)][dice.integers(4)]
        n = dice.uniform(0.02, 0.05)
        pts = [((x + math.sin(a) * 0.02 * i + math.sin(i * 1.7 + k) * 0.012) * s, (y + n * i * 0.8) * s) for i in range(6)]
        d.line(pts, fill=c, width=int(s * 0.012), joint="curve")
    face = soft(0.004); d = ImageDraw.Draw(face)
    d.ellipse(at(0.5, 0.94, 0.15, 0.24), fill=(214, 160, 108)) # Neck
    d.polygon([(p * s, q * s) for p, q in [(0.31, 0.45), (0.315, 0.35), (0.36, 0.265), (0.44, 0.225), (0.53, 0.225), (0.62, 0.265), (0.675, 0.36), (0.68, 0.47), (0.655, 0.60), (0.60, 0.70), (0.535, 0.76), (0.475, 0.765), (0.41, 0.715), (0.35, 0.62), (0.32, 0.53)]], fill=(240, 202, 154))
    face = soft(0.012)
    a = np.asarray(face).astype(float)
    y, x = np.mgrid[0:s, 0:s] / s
    blob = lambda cx, cy, rx, ry, turn=0.0: np.exp(-(((x - cx) * math.cos(turn) + (y - cy) * math.sin(turn)) / rx) ** 2 - ((-(x - cx) * math.sin(turn) + (y - cy) * math.cos(turn)) / ry) ** 2)
    def tint(mask, color, much):
        nonlocal a
        a = a * (1 - (mask * much)[..., None]) + np.array(color, float) * (mask * much)[..., None]
    shade, light, blush = (150, 92, 62), (255, 238, 206), (222, 128, 92)
    tint(blob(0.69, 0.50, 0.09, 0.26), shade, 0.55); tint(blob(0.55, 0.80, 0.16, 0.05), shade, 0.7) # The far cheek and under the chin
    tint(blob(0.43, 0.33, 0.13, 0.07), light, 0.6); tint(blob(0.375, 0.55, 0.06, 0.06), light, 0.45); tint(blob(0.49, 0.70, 0.035, 0.03), light, 0.35)
    tint(blob(0.38, 0.575, 0.055, 0.04), blush, 0.3); tint(blob(0.60, 0.575, 0.05, 0.04), blush, 0.35)
    for cx, w in ((0.405, 0.062), (0.585, 0.058)): # Lowered lids
        tint(blob(cx, 0.425, w * 0.95, 0.032), shade, 0.55)
        tint(blob(cx, 0.452, w * 0.78, 0.017), (246, 212, 170), 0.75)
        lash = np.abs(y - (0.472 - ((x - cx) / w) ** 2 * 0.016)) < 0.0052
        tint(gaussian_filter((lash & (np.abs(x - cx) < w * 0.85)).astype(float), s * 0.002), (78, 44, 32), 0.9)
        brow = np.abs(y - (0.382 + ((x - cx) / w) ** 2 * 0.018)) < 0.0058
        tint(gaussian_filter((brow & (np.abs(x - cx) < w)).astype(float), s * 0.004), (132, 82, 46), 0.8)
    tint(blob(0.523, 0.50, 0.016, 0.085), shade, 0.42); tint(blob(0.488, 0.52, 0.012, 0.07), light, 0.6) # Nose
    tint(blob(0.495, 0.578, 0.034, 0.013), shade, 0.5); tint(blob(0.487, 0.560, 0.014, 0.012), light, 0.5)
    tint(blob(0.468, 0.584, 0.009, 0.006), (96, 50, 38), 0.8); tint(blob(0.52, 0.584, 0.008, 0.006), (96, 50, 38), 0.8)
    line = 0.652 + ((x - 0.493) / 0.06) ** 2 * -0.008 # Mouth, nearly smiling
    tint(blob(0.493, 0.642, 0.048, 0.011), (190, 88, 72), 0.75); tint(blob(0.493, 0.664, 0.038, 0.012), (212, 112, 92), 0.7)
    tint(gaussian_filter(((np.abs(y - line) < 0.0032) & (np.abs(x - 0.493) < 0.058)).astype(float), s * 0.0018), (110, 46, 40), 0.85)
    tint(blob(0.493, 0.690, 0.035, 0.007), shade, 0.4)
    a *= 0.97 + 0.06 * clouds(s, s, s * 0.01, 5)[..., None]
    cover = np.clip(1.25 - np.hypot((x - 0.5) / 0.36, (y - 0.5) / 0.42) ** 2.6 * 0.95, 0, 1)
    return (np.asarray(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)).astype(float),
            np.asarray(Image.fromarray((cover * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)) / 255.0)


def storm():
    raw = urllib.request.urlopen(urllib.request.Request(SHIPS, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=90).read()
    whole = Image.open(io.BytesIO(raw)).convert("RGB")
    a = np.asarray(whole).astype(float)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    # A gallant ship under no particular flag: the stripes are dulled to one old red.
    for x0, y0, x1, y1 in ((1350, 555, 1485, 625), (1165, 580, 1225, 630), (2170, 1185, 2250, 1235)):
        spot = a[y0:y1, x0:x1]
        gray = spot.mean(2, keepdims=True)
        sky = np.median(np.vstack([spot[:4].reshape(-1, 3), spot[-4:].reshape(-1, 3)]), 0)
        k = gaussian_filter(np.clip((np.abs(spot - sky).sum(2) - 34) / 30, 0, 1), 0.7)[..., None]
        a[y0:y1, x0:x1] = spot * (1 - k) + (np.array([118, 50, 42]) * (0.42 + gray / 250)) * k
    cx, cy, size = 1235.0, 275.0, 292 # The isle of sunlight, high above the scud
    deck = (1130.0, 1050.0)
    ragged = clouds(w, h, 46, 11) - 0.5
    far = np.hypot((x - cx) / 1.45, (y - cy) / 0.92) * (1 + ragged * 0.9)
    isle = np.clip(1.18 - far / 175, 0, 1) ** 0.8
    ring = np.exp(-((far - 172) / 34) ** 2)
    glow = np.exp(-(far / 330) ** 2)
    gold = np.array([255, 238, 190.0]) * (1 - np.clip(far / 230, 0, 1)[..., None]) + np.array([214, 156, 96.0]) * np.clip(far / 230, 0, 1)[..., None]
    a = a + glow[..., None] * np.array([66, 46, 20.0]) * (0.6 + ragged[..., None])
    a = a * (1 - 0.94 * isle[..., None]) + (gold * (1.10 + 0.22 * ragged[..., None])) * 0.94 * isle[..., None]
    a = a + ring[..., None] * np.array([92, 66, 34.0]) * np.clip(0.5 + ragged[..., None] * 2.4, 0, 1) # Lit edges of the cloud
    # Rays, and one that reaches the deck.
    way = np.array(deck) - (cx, cy)
    length = np.hypot(*way)
    along = ((x - cx) * way[0] + (y - cy) * way[1]) / length
    across = ((x - cx) * way[1] - (y - cy) * way[0]) / length
    wide = 44 + np.clip(along, 0, None) * 0.045
    fall = np.clip((along - 120) / 90, 0, 1) * np.clip((length + 10 - along) / 60, 0, 1)
    beam = np.exp(-(across / wide) ** 2 * 1.4) * fall * (0.72 + 0.28 * np.cos(across / wide * 9))
    a = a + beam[..., None] * np.array([84, 68, 36.0]) * (1 - 0.35 * np.clip(along / length, 0, 1))[..., None]
    angle = np.arctan2(x - cx, y - cy)
    rays = (0.5 + 0.5 * np.cos(angle * 17 + 2.2 * np.sin(angle * 3) + ragged * 2)) ** 2 * (0.6 + 0.4 * np.cos(angle * 5 + 1)) * np.exp(-(far / 290) ** 2) * np.clip((far - 70) / 150, 0, 1)
    a = a + rays[..., None] * np.array([46, 36, 19.0])
    spot = np.exp(-((x - deck[0]) / 92) ** 2 - ((y - deck[1]) / 40) ** 2) # "a distinct spot of radiance upon the ship's tossed deck"
    a = a + spot[..., None] * (a * 0.75 + np.array([92, 88, 74.0]))
    color, cover = angel(size)
    # A little tilted, and brushed: every dab takes its color from close by.
    tilt = lambda layer, back: np.asarray(Image.fromarray(np.clip(layer, 0, 255).astype(np.uint8)).rotate(-9, Image.BICUBIC, fillcolor=back)).astype(float)
    color, cover = tilt(color, (240, 200, 130)), tilt(cover * 255, 0) / 255
    yy, xx = np.mgrid[0:size, 0:size]
    dab = lambda seed: ((clouds(size, size, 5, seed) - 0.5) * 7).astype(int)
    color = 0.45 * color + 0.55 * color[np.clip(yy + dab(1), 0, size - 1), np.clip(xx + dab(2), 0, size - 1)]
    color *= 0.95 + 0.1 * clouds(size, size, 4, 3)[..., None]
    top, left = int(cy - size / 2), int(cx - size / 2)
    part = a[top:top + size, left:left + size]
    warm = color * np.array([0.97, 0.96, 0.95]) + np.array([4, 6, 10.0])
    a[top:top + size, left:left + size] = part * (1 - cover[..., None]) + warm * cover[..., None]
    # Hung for years over a stove: a brown varnish, and the canvas showing through.
    a = np.clip(a, 0, 255) / 255
    a = a ** 1.04 * np.array([1.0, 0.965, 0.87]) + np.array([0.012, 0.008, 0.0])
    a *= 1 + 0.02 * (np.sin(x * 2.1) * np.sin(y * 2.1))[..., None]
    picture = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).crop((14, 14, w - 14, h - 14))
    picture.resize((1536, round(1536 * picture.height / picture.width / 4) * 4), Image.LANCZOS).save(OUT / "storm.jpg", quality=90)


# --- The marble tablets ---------------------------------------------------------
# Each line is (words, size, face): c capitals, r roman, i italic (slanted). Sizes are shares of the width.
BOOK = [
    ("talbot", ["SACRED", "TO THE MEMORY", "OF", "*JOHN TALBOT,", "Who, at the age of eighteen, was lost overboard,", "Near the Isle of Desolation, off Patagonia,", "~November 1st, 1836.", "THIS TABLET", "Is erected to his Memory", "BY HIS SISTER."]),
    ("eliza", ["SACRED", "TO THE MEMORY", "OF", "*ROBERT LONG, WILLIS ELLERY,", "*NATHAN COLEMAN, WALTER CANNY,", "*SETH MACY, AND SAMUEL GLEIG,", "Forming one of the boats’ crews", "OF THE SHIP ELIZA", "Who were towed out of sight by a Whale,", "On the Off-shore Ground in the PACIFIC,", "~December 31st, 1839.", "THIS MARBLE", "Is here placed by their surviving", "SHIPMATES."]),
    ("hardy", ["SACRED", "TO THE MEMORY", "OF", "The late", "*CAPTAIN EZEKIEL HARDY,", "Who in the bows of his boat was killed by a", "Sperm Whale on the coast of Japan,", "~August 3d, 1833.", "THIS TABLET", "Is erected to his Memory", "BY HIS WIDOW."]),
]
OURS = [
    ("creed", ["IN MEMORY", "OF", "*ASA CREED, COOPER,", "Forty years at sea, and never wet above the knee,", "Who was drowned in this harbor,", "~April 9th, 1828,", "Rowing ashore for the mail.", "There was none for him.", "THIS TABLET", "Is erected by", "THE POST-MASTER."]),
    ("patience", ["TO THE", "THIRTY-ONE MEN", "OF THE BRIG", "*PATIENCE,", "Which sailed for one year,", "~May 2d, 1822.", "She is not entered as lost.", "She is entered as late.", "THIS STONE", "Is placed by those who still", "SET THE TABLE."]),
    ("boy", ["SACRED", "TO THE MEMORY", "OF", "*A BOY,", "Of the ship Harbinger,", "Whose name was written in the book", "that went down with him.", "~Winter, 1831.", "He could whistle.", "THIS MARBLE", "Is placed by the", "WATCH BELOW."]),
    ("wing", ["SACRED", "TO THE MEMORY", "OF", "*CAPTAIN ABNER WING,", "Who lowered in fair weather,", "with a light heart and a good breakfast,", "On the Coast of Peru,", "~June 20th, 1819.", "“Directly,” he said.", "THIS TABLET", "Is erected by", "HIS SHIP."]),
    ("folger", ["SACRED", "TO THE MEMORY", "OF", "*OBED, PELATIAH AND JOHN,", "Sons of MARTHA STARR,", "Of the ships Union, Union, and Union.", "~1807.   1815.   1829.", "THIS MARBLE", "Was cut with room for a fourth,", "WHO KEEPS A SHOP."]),
    ("hannah", ["IN MEMORY", "OF", "*HANNAH PELL,", "Wife of a whaleman,", "Who never went to sea,", "And waited for it on the hill", "Eleven years and a day.", "~February 4th, 1835.", "THIS STONE", "Is placed by her husband,", "WHO WAS ON HIS WAY."]),
    ("cook", ["SACRED", "TO THE MEMORY", "OF", "*THE COOK", "Of the bark Almira,", "Who went back for the kettle.", "~Off Cape Horn, July 1826.", "THIS TABLET", "Is erected by all hands,", "WHO DRINK COFFEE", "AND THINK OF HIM."]),
    ("blank", ["SACRED", "TO THE MEMORY", "OF", "#", "Who sailed in the ship PEQUOD,", "Christmas, 1841.", "THIS TABLET", "Is cut beforehand, at a fair price,", "BY THE MASON."]),
]
NAMES = [name for name, _ in BOOK + OURS]


def font(id, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{id}.ttf"), int(size))


def carve(sheet, cut, words, kind, middle, y, width, W):
    """Draws one line of letters into the mask, narrowed to fit, and returns its height."""
    size = {"title": 0.092, "big": 0.086, "caps": 0.056, "roman": 0.050, "date": 0.052}[kind] * W
    face = font("serif_bold" if kind in ("title", "big", "caps") else "serif", size)
    space = {"title": 0.10, "big": 0.03, "caps": 0.12, "roman": 0.01, "date": 0.02}[kind] * size
    length = sum(face.getlength(c) for c in words) + space * (len(words) - 1)
    strip = Image.new("L", (int(length) + 40, int(size * 1.6)), 0)
    d, x = ImageDraw.Draw(strip), 20.0
    for c in words:
        d.text((x, size * 0.2), c, font=face, fill=255)
        x += face.getlength(c) + space
    if kind == "date":
        strip = strip.transform(strip.size, Image.AFFINE, (1, 0.2, -0.2 * size * 0.9, 0, 1, 0), Image.BICUBIC)
    if length > width:
        strip = strip.resize((int(strip.width * width / length), int(strip.height * max(width / length, 0.8))), Image.LANCZOS)
    cut.paste(255, (int(middle - strip.width / 2), int(y)), strip)
    return size * 1.32


def tablets():
    W, H = 768, 1024
    book = json.loads((ROOT / "data/moby_dick/book.json").read_text())
    chapter = " ".join(next(c for c in book["chapters"] if c["title"].startswith("CHAPTER 7."))["paragraphs"]).replace("_", "")
    for name, lines in BOOK: # The book's three are the book's words.
        words = " ".join(l.lstrip("*~") for l in lines)
        assert words in chapter, words
    color = np.zeros((H * 3, W * 4, 3))
    for i, (name, lines) in enumerate(BOOK + OURS):
        new = name == "blank"
        vein = np.abs(clouds(W, H, 90, 40 + i) - 0.5)
        vein = np.exp(-(vein / 0.014) ** 2) * clouds(W, H, 60, 80 + i)
        base = np.array([222, 219, 210.0]) if not new else np.array([236, 235, 230.0])
        a = base * (0.93 + 0.10 * clouds(W, H, 120, i)[..., None]) - vein[..., None] * np.array([34, 32, 26.0])
        y, x = np.mgrid[0:H, 0:W].astype(float)
        edge = np.minimum(np.minimum(x, W - 1 - x), np.minimum(y, H - 1 - y))
        if not new: # Lamp smoke and thumbs
            a *= (1 - 0.10 * np.exp(-edge / 90) - 0.10 * (y / H) ** 3)[..., None] * np.array([1, 0.985, 0.95])
        border = (edge < 46).astype(float)
        black = np.array([30, 29, 30.0]) * (0.85 + 0.5 * clouds(W, H, 50, 60 + i)[..., None])
        a = a * (1 - border[..., None]) + black * border[..., None]
        a *= 1 - 0.35 * np.exp(-((edge - 47) / 2.0) ** 2)[..., None]
        cut = Image.new("L", (W, H), 0)
        heights, plan = 0, []
        for j, words in enumerate(lines):
            kind = "big" if words[0] == "*" else "date" if words[0] == "~" else "gap" if words == "#" else "title" if j == 0 else "caps" if words.upper() == words and len(words) > 1 else "roman"
            step = {"title": 0.121, "big": 0.114, "caps": 0.082, "roman": 0.066, "date": 0.074, "gap": 0.20}[kind] * W
            if words.startswith("THIS"):
                step += 0.045 * W; plan.append((None, "rule", 0.045 * W)); heights += 0.045 * W; step -= 0.045 * W
            plan.append((words.lstrip("*~"), kind, step)); heights += step
        top = max((H - heights) / 2 - 6, 62)
        squeeze = min(1.0, (H - 130) / heights)
        for words, kind, step in plan:
            if kind == "rule":
                d = ImageDraw.Draw(cut)
                yy = int(top + step * 0.42 * squeeze)
                d.polygon([(W / 2 - 90, yy), (W / 2, yy - 2), (W / 2 + 90, yy), (W / 2, yy + 2)], fill=230)
            elif kind != "gap":
                carve(None, cut, words, kind, W / 2, top, W - 150, W)
            else:
                print(name, "room for a name at", round((top + step * 0.46) / H, 3))
            top += step * squeeze
        m = np.asarray(cut) / 255.0
        lit = np.roll(np.roll(m, 2, 0), 2, 1) - m # A V-cut edge: dark above, bright below
        a = a * (1 - 0.86 * m[..., None]) + np.array([34, 32, 32.0]) * 0.86 * m[..., None] if not new else a * (1 - 0.42 * m[..., None])
        a += np.clip(lit, 0, 1)[..., None] * 26
        color[(i // 4) * H:(i // 4 + 1) * H, (i % 4) * W:(i % 4 + 1) * W] = a
    rest = np.array([222, 219, 210.0]) * (0.93 + 0.1 * clouds(W, H, 100, 99)[..., None]) # The twelfth is bare stone.
    color[2 * H:, 3 * W:] = rest
    Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).save(OUT / "tablets.jpg", quality=88)
    print(NAMES)


def prints():
    s = 256
    y, x = np.mgrid[0:s, 0:s] / s
    def oval(cx, cy, rx, ry): return np.clip((1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2) * 6, 0, 1)
    sole = np.maximum(oval(0.5, 0.30, 0.20, 0.27), oval(0.485, 0.45, 0.15, 0.2)) * (y < 0.60)
    heel = oval(0.5, 0.80, 0.145, 0.15) * (y > 0.665)
    wet = np.maximum(sole, heel) * np.clip(0.55 + (clouds(s, s, 12, 3) - 0.4) * 1.6, 0, 1)
    a = np.zeros((s, s, 4)); a[..., :3] = (17, 16, 16); a[..., 3] = gaussian_filter(wet, 1.6) * 205
    # Sleet that came in on the boot and has not melted yet.
    slush = gaussian_filter(np.maximum(sole, heel), 5) * np.clip((clouds(s, s, 5, 9) - 0.40) * 5, 0, 1)
    slush = np.clip(slush * 1.3, 0, 1)[..., None]
    a = a * (1 - slush) + np.array([112, 120, 130, 215.0]) * slush
    Image.fromarray(a.astype(np.uint8)).save(OUT / "boot.png")
    # Something white among the breakers: a long back, and the sea going over it.
    w, h = 256, 96
    y, x = np.mgrid[0:h, 0:w].astype(float)
    x, y = x / w, y / h
    back = 0.78 - 0.50 * np.exp(-((x - 0.36) / 0.20) ** 4) * (1 - 0.35 * (x - 0.2)) - 0.26 * np.exp(-((x - 0.62) / 0.2) ** 2)
    inside = np.clip((y - back) * 14, 0, 1) * np.clip((0.86 + 0.05 * np.sin(x * 40) - y) * 9, 0, 1) * np.clip((x - 0.10) * 22, 0, 1) * np.clip((0.9 - x) * 8, 0, 1)
    shade = np.clip((y - back) / 0.55, 0, 1)
    grain = clouds(w, h, 9, 8)
    a = np.zeros((h, w, 4))
    a[..., :3] = np.array([226, 224, 212.0]) * (1 - 0.42 * shade[..., None]) * (0.86 + 0.2 * grain[..., None])
    a[..., 3] = gaussian_filter(inside, 1.0) * 235 * np.clip(0.7 + grain, 0, 1)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "white.png")


OUT.mkdir(parents=True, exist_ok=True)
ALL = {"storm": storm, "tablets": tablets, "prints": prints}
for name in sys.argv[1:] or ALL:
    ALL[name]()
