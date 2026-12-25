#!/usr/bin/env python3
"""Draws the packs of the rest stop's store on one sheet, art/textures/reststop/goods.png.

  python3 tools/reststop/labels.py && tools/assets/compress.py art/textures/reststop

The places on the sheet are those in tools/reststop/models/goods.py. The names are RestStopThings.KINDS.
"""
import math

from art import OUT, font
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
sheet = Image.new("RGB", (SIZE, SIZE), "#888888")


def fitted(d, text, name, size, wide):
    while d.textlength(text, font=font(name, size)) > wide:
        size -= 2
    return font(name, size)


def mountains(d, box, base, colors, seed):
    x0, y0, x1, y1 = box
    for layer, color in enumerate(colors):
        points = [(x0, y1)]
        for i in range(33):
            x = x0 + (x1 - x0) * i / 32
            t = 2 * math.pi * i / 32 # Joins at the seam of a can.
            points.append((x, base + layer * 16 - 14 * math.sin(2 * t + seed + layer) - 9 * math.sin(5 * t + seed * 2 + layer * 2)))
        d.polygon(points + [(x1, y1)], fill=color)


def can(row, title, ground, band, ink, style):
    """Half a label is drawn twice, so a can shows its name from both sides."""
    im = Image.new("RGB", (512, 256), ground)
    d = ImageDraw.Draw(im)
    if style == "dusk":
        for y in range(256):
            t = y / 255
            d.line([(0, y), (512, y)], fill=tuple(round(a + (b - a) * t ** 1.4) for a, b in zip((58, 20, 32), (150, 52, 40))))
        for x in (128, 384):
            d.ellipse([x - 52, 120, x + 52, 224], fill="#f0a040")
        mountains(d, (0, 170, 512, 256), 196, ("#5a1c28", "#2c0e18"), 1)
    elif style == "aqua":
        for k in range(9): # Waves.
            y = 150 + k * 13
            d.line([(x, y + 5 * math.sin(x / 512 * 2 * math.pi * 8 + k)) for x in range(0, 513, 4)], fill=band, width=max(1, 5 - k // 2))
    elif style == "marker":
        for x in (128, 384): # A map of the state, with its road.
            d.polygon([(x + a, 176 + b) for a, b in ((-84, -52), (22, -56), (30, -44), (62, -46), (84, -20), (78, 22), (88, 44), (60, 58), (-30, 54), (-38, 40), (-84, 44))], fill="#f4f4e8")
            d.line([(x - 84, 196), (x - 40, 186), (x - 8, 160), (x + 34, 168), (x + 80, 150)], fill="#c8421c", width=6, joint="curve")
            d.line([(x - 8, 160), (x - 2, 230)], fill="#6a8a78", width=4)
            d.ellipse([x + 6, 154, x + 22, 170], fill="#0c5a3c")
    else:
        d.rectangle([0, 172, 512, 176], fill=band)
        d.rectangle([0, 184, 512, 186], fill=band)
    d.rectangle([0, 0, 512, 9], fill=band)
    for x in (128, 384):
        words = title.split("\n")
        for i, word in enumerate(words):
            d.text((x, (66 if len(words) == 1 else 40) + i * 48), word, font=fitted(d, word, "round" if style != "plain" else "sign", 58, 218), fill=ink, anchor="mm")
    sheet.paste(im, (0, row * 256))


def bag(x, title, ground, band, ink, seed):
    im = Image.new("RGB", (256, 320), ground)
    d = ImageDraw.Draw(im)
    for k in range(7): # Rays from a low sun.
        a = math.pi * (k + .5) / 7
        d.polygon([(128, 250), (128 + 300 * math.cos(a - .09), 250 - 300 * math.sin(a - .09)), (128 + 300 * math.cos(a + .09), 250 - 300 * math.sin(a + .09))], fill=tuple(min(255, round(c * 1.18)) for c in Image.new("RGB", (1, 1), ground).getpixel((0, 0))))
    d.rounded_rectangle([18, 70, 238, 178], 26, fill=band)
    for i, word in enumerate(title):
        d.text((128, 102 + i * 44), word, font=fitted(d, word, "round", 46, 200), fill=ink, anchor="mm")
    if seed: # Chips.
        for i in range(9):
            cx, cy = 48 + (i % 5) * 40 + 10 * math.sin(i * 3), 226 + (i // 5) * 34 + 8 * math.sin(i * 5)
            d.ellipse([cx - 25, cy - 16, cx + 25, cy + 16], fill="#e8b84c", outline="#b87c20", width=3)
            d.arc([cx - 15, cy - 9, cx + 15, cy + 7], 200, 340, fill="#f6d684", width=3)
    else: # Nuts.
        for i in range(8):
            cx, cy = 50 + (i % 4) * 52 + 8 * math.sin(i * 4), 222 + (i // 4) * 38
            for dx in (-11, 11):
                d.ellipse([cx + dx - 15, cy - 13, cx + dx + 15, cy + 13], fill="#c88a48", outline="#8a5a28", width=2)
    for y in (6, 12, 18, 302, 308, 314): # The pressed ends.
        d.line([(0, y), (256, y)], fill=tuple(round(c * .72) for c in im.getpixel((2, 40))), width=2)
    sheet.paste(im, (x, 0))


def pie():
    im = Image.new("RGB", (384, 320), "#8a1c2c")
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 384, 78], fill="#f6e8d0")
    d.text((192, 40), "NIGHT SHIFT", font=fitted(d, "NIGHT SHIFT", "round", 56, 340), fill="#8a1c2c", anchor="mm")
    d.ellipse([92, 120, 292, 268], fill="#d89a4c", outline="#a8682c", width=8)
    for k in range(-3, 4): # A lattice over the cherries.
        d.line([(192 + k * 32 - 40, 128), (192 + k * 32 + 40, 260)], fill="#f0c078", width=11)
        d.line([(192 + k * 32 + 40, 128), (192 + k * 32 - 40, 260)], fill="#e8b468", width=11)
    ring = Image.new("L", (384, 320), 0)
    ImageDraw.Draw(ring).ellipse([92, 120, 292, 268], fill=255)
    out = Image.new("RGB", (384, 320), "#8a1c2c")
    ImageDraw.Draw(out).rectangle([0, 0, 384, 78], fill="#f6e8d0")
    im = Image.composite(im, Image.composite(im, out, Image.new("L", (384, 320), 0)), ring)
    d = ImageDraw.Draw(im)
    d.text((192, 40), "NIGHT SHIFT", font=fitted(d, "NIGHT SHIFT", "round", 56, 340), fill="#8a1c2c", anchor="mm")
    d.ellipse([88, 116, 296, 272], outline="#c88438", width=9)
    d.text((192, 296), "CHERRY PIE", font=font("round", 34), fill="#f6e8d0", anchor="mm")
    sheet.paste(im, (512, 320))


def gum():
    im = Image.new("RGB", (384, 112), "#1a9490")
    d = ImageDraw.Draw(im)
    d.polygon([(0, 112), (150, 0), (200, 0), (50, 112)], fill="#ffffff")
    d.text((262, 56), "TERN", font=font("round", 70), fill="#ffffff", anchor="mm")
    sheet.paste(im, (512, 640))


if __name__ == "__main__":
    can(0, "Dusk\nCola", "#3a1420", "#f0a040", "#ffd9a0", "dusk")
    can(1, "Turquoise", "#128a88", "#f2f6f4", "#ffffff", "aqua")
    can(2, "Mile Marker", "#0c5a3c", "#f4f4e8", "#f4f4e8", "marker")
    can(3, "PLAIN", "#e8eae6", "#222628", "#222628", "plain")
    bag(512, ("Long Haul", "CHIPS"), "#d8481c", "#fff0c8", "#b8381a", 1)
    bag(768, ("Passing Lane", "PEANUTS"), "#e8b030", "#26323a", "#ffe8b0", 0)
    pie()
    gum()
    d = ImageDraw.Draw(sheet)
    for i, color in enumerate(("#d8481c", "#e8b030", "#8a1c2c", "#1a9490", "#d6dcdc", "#f6e8d0", "#3a1420", "#e8e4d6")): # Plain colors for the backs and ends.
        d.rectangle([512 + i * 64, 768, 575 + i * 64, 831], fill=color)
    sheet.save(OUT / "goods.png")
