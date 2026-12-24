#!/usr/bin/env python3
"""Draws the altar's frontal and the pages of the choir's books, into art/textures/cathedral_choir/.

  python3 tools/cathedral/choir_art.py && python3 tools/assets/compress.py art/textures/cathedral_choir
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/cathedral_choir"
dice = np.random.default_rng(12)
GOLD, PALE, DEEP = (206, 164, 84), (232, 226, 208), (24, 44, 104)


def boat(draw, x, y, s, flip=1, sail=True):
    p = lambda *q: [(x + flip * a * s, y + b * s) for a, b in q]
    draw.polygon(p((-1, -0.12), (-0.72, 0.30), (0.62, 0.30), (1.05, -0.20), (0.6, -0.02), (-0.6, -0.0)), fill=GOLD)
    draw.line(p((-0.95, -0.1), (-0.6, 0.02), (0.6, 0.0), (1.0, -0.17)), fill=(120, 84, 34), width=max(2, int(s * 0.06)))
    if sail:
        draw.line(p((0.05, 0), (0.05, -1.5)), fill=GOLD, width=max(2, int(s * 0.07)))
        draw.polygon(p((0.12, -1.42), (0.95, -0.35), (0.12, -0.28)), fill=PALE)
        draw.polygon(p((-0.02, -1.2), (-0.62, -0.38), (-0.02, -0.28)), fill=(196, 200, 206))


def frontal():
    """2.5 m by 0.92 m: silk of Saint Maren's blue, worked with her boats and her lamp."""
    w, h = 2720, 1000
    y, x = np.mgrid[0:h, 0:w]
    # A damask of waves, only just lighter than the silk
    cell_x, cell_y = 170, 125
    row = (y // cell_y) % 2
    u, v = ((x + row * cell_x / 2) % cell_x) / cell_x * 2 - 1, (y % cell_y) / cell_y
    leaf = np.abs(u) < 0.75 * np.sin(np.pi * v) ** 1.3
    vein = np.abs(np.abs(u) - 0.45 * np.sin(np.pi * v)) < 0.05
    light = 1 + 0.16 * leaf - 0.14 * vein
    cloth = np.stack([light * c for c in (30, 56, 134)], 2)
    im = Image.fromarray(np.clip(cloth, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for k in range(4): # The sea
        base = h - 175 + k * 42
        line = [(q, base + 15 * math.sin(q / w * 2 * math.pi * (13 + k) + k * 1.3)) for q in range(-10, w + 20, 10)]
        d.line(line, fill=[PALE, (120, 146, 196), GOLD, (120, 146, 196)][k], width=[9, 7, 8, 7][k])
    for i in range(12):
        side = -1 if i < 6 else 1
        k = i % 6 if i > 5 else 5 - i
        px = w / 2 + side * (270 + k * 192)
        boat(d, px, h - 245 - 28 * (k % 2) + 14 * math.sin(i * 2.2), 62, -side, i != 10)
    cx, cy = w // 2, 520 # The lamp
    for i in range(32):
        a = 2 * math.pi * i / 32
        r = 250 if i % 2 else 190
        d.line([(cx + 105 * math.cos(a), cy + 105 * math.sin(a)), (cx + r * math.cos(a), cy + r * math.sin(a))], fill=GOLD, width=9 if i % 2 else 5)
    d.ellipse((cx - 100, cy - 100, cx + 100, cy + 100), fill=DEEP, outline=GOLD, width=9)
    d.polygon([(cx, cy - 82), (cx + 27, cy - 25), (cx + 15, cy + 8), (cx - 15, cy + 8), (cx - 27, cy - 25)], fill=(240, 206, 120))
    d.polygon([(cx - 62, cy + 10), (cx + 62, cy + 10), (cx + 36, cy + 48), (cx + 10, cy + 52), (cx + 10, cy + 66), (cx + 36, cy + 78), (cx - 36, cy + 78), (cx - 10, cy + 66), (cx - 10, cy + 52), (cx - 36, cy + 48)], fill=GOLD)
    # Bands of gold along the top and down two sides
    def band(x0, y0, x1, y1):
        d.rectangle((x0, y0, x1, y1), fill=(178, 136, 62))
        along = x1 - x0 > y1 - y0
        for q in range(0, (x1 - x0 if along else y1 - y0), 70):
            c = (x0 + q + 35, (y0 + y1) / 2) if along else ((x0 + x1) / 2, y0 + q + 35)
            d.polygon([(c[0] - 28, c[1]), (c[0], c[1] - 28), (c[0] + 28, c[1]), (c[0], c[1] + 28)], fill=DEEP)
            d.ellipse((c[0] - 8, c[1] - 8, c[0] + 8, c[1] + 8), fill=PALE)
    band(0, 0, w, 96)
    for px in (184, w - 184 - 72): # Between the boats
        band(px, 96, px + 72, h - 40)
    for q in range(0, w, 11): # Fringe
        c = [GOLD, (150, 112, 48), PALE][q // 11 % 3]
        d.line([(q, 96), (q + 2, 150)], fill=c, width=6)
        d.line([(q, h - 40), (q + 2, h)], fill=c, width=6)
    im = im.resize((w // 2, h // 2), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    yy, xx = np.mgrid[0:h // 2, 0:w // 2]
    a *= (1 + 0.035 * np.sin(xx * 2.2) * np.sin(yy * 2.2) + dice.normal(0, 0.03, a.shape[:2]))[..., None]
    a *= (1 + 0.06 * np.sin(xx / 43.0) + 0.03 * np.sin(xx / 17.0 + 1))[..., None] # It hangs in shallow folds.
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(OUT / "frontal.webp", quality=88)


def page():
    """An open book of the Canon: the notes are the ones the choir sings."""
    w, h = 1024, 720
    paper = np.array([222, 209, 176], float) * (1 + dice.normal(0, 0.012, (h, w, 1)))
    gutter = 1 - 0.35 * np.exp(-np.abs(np.arange(w) - w / 2) / 26)
    im = Image.fromarray(np.clip(paper * gutter[None, :, None], 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    ink = (44, 34, 28)
    piece = json.loads((ROOT / "data/cathedral/choir_pieces.json").read_text())["pieces"]["canon"]
    font = ImageFont.truetype(str(ROOT / "art/fonts/serif.ttf"), 19)
    step = {0: 0, 2: 1, 4: 2, 5: 3, 6: 3, 7: 4, 9: 5, 11: 6}
    place = lambda midi: step[midi % 12] + 7 * (midi // 12 - 5)
    for line in range(4):
        x0, y0 = (46 if line < 2 else 548), 90 + (line % 2) * 300
        for staff, (parts, low) in enumerate(((("treble", "alto"), 2), (("tenor", "bass"), -10))):
            y = y0 + staff * 128
            for k in range(5):
                d.line([(x0, y + k * 11), (x0 + 430, y + k * 11)], fill=(120, 98, 78), width=1)
            for part, up in zip(parts, (1, -1)):
                for n in piece["parts"][part]["notes"]:
                    if line * 8 <= n[0] < line * 8 + 8:
                        x = x0 + 40 + (n[0] - line * 8) * 49
                        q = y + 44 - (place(n[2]) - low) * 5.5
                        d.ellipse((x - 7, q - 5, x + 7, q + 5), fill=ink)
                        d.line([(x + 6 * up, q), (x + 6 * up, q - 32 * up)], fill=ink, width=2)
            for bar in (1, 5):
                d.line([(x0 + 15 + bar * 49, y), (x0 + 15 + bar * 49, y + 44)], fill=ink, width=2)
        for beat, word in piece["syllables"]:
            if line * 8 <= beat < line * 8 + 8:
                d.text((x0 + 40 + (beat - line * 8) * 49, y0 + 87), word, fill=ink, font=font, anchor="mm")
        d.line([(x0, y0), (x0, y0 + 172)], fill=ink, width=2)
    d.text((w / 4, 40), "Tallis’s Canon", fill=(125, 29, 42), font=ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), 30), anchor="mm")
    d.arc((700, 610, 860, 660), 190, 350, fill=(60, 66, 130), width=3) # Somebody's pencil: watch!
    d.text((780, 672), "watch!", fill=(60, 66, 130), font=ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 34), anchor="mm")
    im.save(OUT / "page.webp", quality=86)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    frontal()
    page()
