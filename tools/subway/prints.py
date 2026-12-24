#!/usr/bin/env python3
"""Draws the abandoned subway's mosaics, posters, car cards and line map.

  tools/subway/prints.py

It writes art/textures/subway_prints/sheet.webp, and data/basement_subway/prints.json with
the place and shape of each picture. Every name and brand is invented.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = Path(__file__).resolve().parents[2]
dice = np.random.default_rng(1911)
CREAM, OX, GOLD, GREEN, BLUE, INK = (232, 220, 188), (96, 24, 22), (196, 150, 66), (44, 84, 62), (58, 70, 138), (34, 28, 26)
VIOLET, SEA, NIGHT = (104, 86, 164), (74, 128, 132), (24, 32, 52)


def font(name, size):
    return ImageFont.truetype(str(R / f"art/fonts/{name}.ttf"), size)


def fit(draw, text, name, wide, high):
    size = high
    while size > 6 and draw.textlength(text, font=font(name, size)) > wide:
        size -= 1
    return font(name, size)


def center(draw, y, text, face, fill, x, spacing=0):
    if spacing:
        total = sum(draw.textlength(c, font=face) + spacing for c in text) - spacing
        at = x - total / 2
        for c in text:
            draw.text((at, y), c, font=face, fill=fill)
            at += draw.textlength(c, font=face) + spacing
    else:
        draw.text((x - draw.textlength(text, font=face) / 2, y), text, font=face, fill=fill)


# Mosaics are drawn one dot for each stone, then every dot becomes a stone.

def stones(small, size=8, lost=0.0, dirt=0.0):
    a = np.asarray(small.convert("RGB")).astype(float)
    h, w, _ = a.shape
    a = a * dice.normal(1.0, 0.075, (h, w, 1)) + dice.normal(0, 5, (h, w, 3))
    gone = dice.random((h, w)) < lost
    if lost:
        y, x = np.mgrid[0:h, 0:w]
        for _ in range(int(lost * 90)):
            cx, cy, r = dice.uniform(0, w), dice.uniform(0, h), dice.uniform(2, h * 0.22)
            gone |= (np.hypot((x - cx) / 1.4, y - cy) + dice.normal(0, 1.2, (h, w))) < r
    a[gone] = (92, 84, 74)
    big = np.kron(a, np.ones((size, size, 1)))
    y, x = np.mgrid[0:h * size, 0:w * size]
    edge = np.minimum(np.minimum(x % size, size - 1 - x % size), np.minimum(y % size, size - 1 - y % size))
    joint = (edge < 1) & ~np.kron(gone, np.ones((size, size))).astype(bool)
    big[joint] = big[joint] * 0.35 + 45
    big *= 1 - dirt * (0.5 + 0.5 * np.kron(dice.random((h // 8 + 1, w // 8 + 1)), np.ones((8 * size, 8 * size)))[:h * size, :w * size, None])
    return Image.fromarray(np.clip(big, 0, 255).astype(np.uint8))


def larkspur(draw, x, y, r):
    """A stem of blue flowers."""
    draw.line([(x, y - r), (x, y + r * 1.3)], fill=GREEN, width=max(1, int(r / 9)))
    for i in range(7):
        t = i / 6
        yy, rr = y - r + t * r * 1.55, r * (0.12 + 0.2 * t)
        for side in (-1, 1):
            xx = x + side * rr * (0.9 if i % 2 else 0.6)
            draw.ellipse([xx - rr, yy - rr * 0.8, xx + rr, yy + rr * 0.8], fill=VIOLET if i % 2 else BLUE)
            draw.ellipse([xx - rr * 0.3, yy - rr * 0.3, xx + rr * 0.3, yy + rr * 0.3], fill=CREAM)
    for side in (-1, 1):
        draw.polygon([(x, y + r * 1.2), (x + side * r * 0.75, y + r * 0.72), (x + side * r * 0.45, y + r * 1.12)], fill=GREEN)


def name_mosaic(text, field, border, w=256, h=64, lost=0.0, dirt=0.0, flower=True):
    im = Image.new("RGB", (w, h), border)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, w - 4, h - 4], fill=CREAM)
    d.rectangle([5, 5, w - 6, h - 6], fill=GOLD)
    d.rectangle([6, 6, w - 7, h - 7], fill=field)
    for x in range(9, w - 9, 6): # A dotted inner line.
        for y in (8, h - 9):
            d.point([(x, y), (x + 1, y)], fill=GOLD)
    if flower:
        for x in (22, w - 23):
            d.rectangle([x - 11, 11, x + 11, h - 12], fill=CREAM)
            larkspur(d, x, 29, 14)
    face = fit(d, text, "serif_bold", w - (78 if flower else 28), int(h * 0.62))
    box = d.textbbox((0, 0), text, font=face)
    d.fontmode = "1"
    d.text((w / 2 - (box[0] + box[2]) / 2, h / 2 - (box[1] + box[3]) / 2), text, font=face, fill=CREAM)
    return stones(im, 8, lost, dirt)


def tablet(text, w=160, h=28):
    im = Image.new("RGB", (w, h), OX)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 2, w - 3, h - 3], fill=GOLD)
    d.rectangle([3, 3, w - 4, h - 4], fill=(38, 48, 88))
    d.fontmode = "1"
    arrow = 0
    if text[0] == "<" or text[-1] == ">":
        arrow, text = (-1 if text[0] == "<" else 1), text.strip("<>")
    face = fit(d, text, "serif_bold", w - (44 if arrow else 16), 20)
    box = d.textbbox((0, 0), text, font=face)
    shift = -arrow * 11
    d.text((w / 2 + shift - (box[0] + box[2]) / 2, h / 2 - (box[1] + box[3]) / 2), text, font=face, fill=CREAM)
    if arrow:
        x = w / 2 + arrow * (w / 2 - 15)
        d.line([(x - 8, h / 2), (x + 8, h / 2)], fill=CREAM, width=2)
        d.polygon([(x + arrow * 9, h / 2), (x + arrow * 3, h / 2 - 6), (x + arrow * 3, h / 2 + 6)], fill=CREAM)
    return stones(im, 6)


def flower_panel():
    im = Image.new("RGB", (128, 128), OX)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 124, 124], fill=GOLD)
    d.rectangle([5, 5, 122, 122], fill=CREAM)
    for i in range(12): # A fan of light behind the flowers.
        a = math.radians(180 + i * 180 / 12)
        c = math.radians(180 + (i + 0.5) * 180 / 12)
        d.polygon([(64, 112), (64 + 150 * math.cos(a), 112 + 150 * math.sin(a)), (64 + 150 * math.cos(c), 112 + 150 * math.sin(c))], fill=(216, 196, 146))
    d.rectangle([0, 0, 127, 4], fill=OX); d.rectangle([0, 123, 127, 127], fill=OX); d.rectangle([0, 0, 4, 127], fill=OX); d.rectangle([123, 0, 127, 127], fill=OX)
    larkspur(d, 36, 60, 34)
    larkspur(d, 92, 60, 34)
    larkspur(d, 64, 56, 40)
    d.rectangle([5, 106, 122, 122], fill=(38, 48, 88))
    d.fontmode = "1"
    center(d, 106, "1904", font("serif_bold", 15), CREAM, 64)
    return stones(im, 8)


# Paper

def aged(im, amount=0.12, seed=0):
    a = np.asarray(im.convert("RGB")).astype(float)
    pick = np.random.default_rng(seed + 5)
    h, w, _ = a.shape
    blot = Image.fromarray((pick.random((h // 40 + 2, w // 40 + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    blot = np.asarray(blot).astype(float)[..., None] / 255
    grain = pick.normal(0, 4, (h, w, 1))
    y, x = np.mgrid[0:h, 0:w]
    rim = np.clip(1 - np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / 60, 0, 1)[..., None]
    a = a * (1 - amount * blot - amount * 1.2 * rim ** 2 * np.array([0.6, 1.0, 1.5])) + grain
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.5))


def poster(paper, border):
    im = Image.new("RGB", (512, 768), paper)
    d = ImageDraw.Draw(im)
    d.rectangle([14, 14, 497, 753], outline=border, width=5)
    d.rectangle([24, 24, 487, 743], outline=border, width=2)
    return im, d


def shade(d, points, light, dark, split):
    d.polygon(points, fill=light)
    d.polygon(split, fill=dark)


def biscuits():
    im, d = poster((236, 214, 160), OX)
    center(d, 44, "HALCYON", fit(d, "HALCYON", "deco", 430, 96), OX, 256)
    center(d, 142, "BISCUITS", font("serif_bold", 60), INK, 256)
    for i, (x, y) in enumerate(((150, 520), (256, 540), (362, 520), (200, 450), (312, 450), (256, 385))):
        d.ellipse([x - 76, y - 62, x + 76, y + 90], fill=(150, 92, 44))
        d.ellipse([x - 76, y - 76, x + 76, y + 76], fill=(208, 150, 78))
        d.ellipse([x - 60, y - 60, x + 60, y + 60], outline=(168, 108, 52), width=4)
        for k in range(9):
            a = math.tau * k / 9 + i
            d.ellipse([x + 38 * math.cos(a) - 4, y + 38 * math.sin(a) - 4, x + 38 * math.cos(a) + 4, y + 38 * math.sin(a) + 4], fill=(140, 86, 40))
    center(d, 646, "They keep.", font("script", 62), OX, 256)
    return aged(im, 0.16, 1)


def tonic():
    im, d = poster((44, 84, 72), (226, 206, 150))
    paper = (238, 226, 188)
    center(d, 46, "DR. MARROW'S", fit(d, "DR. MARROW'S", "serif_bold", 420, 60), paper, 256)
    center(d, 112, "NERVE TONIC", fit(d, "NERVE TONIC", "bold", 430, 74), GOLD, 256)
    d.rounded_rectangle([176, 286, 336, 610], 26, fill=(120, 58, 26))
    d.rounded_rectangle([186, 296, 214, 600], 12, fill=(176, 98, 48))
    d.rectangle([226, 214, 286, 292], fill=(120, 58, 26))
    d.rectangle([220, 196, 292, 224], fill=(196, 160, 104))
    d.rectangle([176, 380, 336, 540], fill=paper)
    center(d, 392, "FOR", font("serif", 26), INK, 256)
    center(d, 424, "NOISES", font("serif_bold", 38), OX, 256)
    center(d, 474, "UNDER THE", font("serif", 24), INK, 256)
    center(d, 502, "FLOOR", font("serif_bold", 30), OX, 256)
    center(d, 628, "One spoonful, standing.", fit(d, "One spoonful, standing.", "script", 420, 42), paper, 256)
    center(d, 700, "AT ALL DRUGGISTS   25 CENTS", font("serif", 22), GOLD, 256)
    return aged(im, 0.2, 2)


def seaside():
    im, d = poster((228, 214, 176), NIGHT)
    d.rectangle([30, 30, 481, 330], fill=(232, 184, 108))
    d.ellipse([190, 170, 322, 302], fill=(246, 226, 160))
    d.rectangle([30, 262, 481, 520], fill=SEA)
    for i in range(11):
        y = 276 + i * 22
        for k in range(12):
            x = 34 + (k * 44 + i * 23) % 430
            d.arc([x, y, x + 36, y + 14], 180, 360, fill=(214, 222, 200) if i < 5 else (120, 168, 166), width=3)
    d.polygon([(30, 520), (30, 452), (200, 430), (330, 470), (481, 440), (481, 520)], fill=(210, 178, 118))
    for x, h in ((330, 150), (372, 200), (414, 130)): # Bathing towers.
        d.rectangle([x, 446 - h, x + 34, 448], fill=OX)
        d.polygon([(x - 6, 446 - h), (x + 40, 446 - h), (x + 17, 410 - h)], fill=CREAM)
        d.rectangle([x + 12, 460 - h, x + 22, 480 - h], fill=GOLD)
    d.rectangle([30, 520, 481, 737], fill=NIGHT)
    center(d, 532, "HARBOR END", fit(d, "HARBOR END", "deco", 420, 80), CREAM, 256)
    center(d, 622, "Sea air at the end of the line", fit(d, "Sea air at the end of the line", "script", 420, 40), GOLD, 256)
    center(d, 688, "NINE MINUTES   ONE TICKET", font("serif_bold", 24), CREAM, 256)
    return aged(im, 0.12, 3)


def vaudeville():
    im, d = poster((120, 26, 24), GOLD)
    for i in range(24):
        a, c = math.tau * i / 24, math.tau * (i + 0.5) / 24
        d.polygon([(256, 400), (256 + 600 * math.cos(a), 400 + 600 * math.sin(a)), (256 + 600 * math.cos(c), 400 + 600 * math.sin(c))], fill=(150, 44, 34))
    d.rectangle([0, 0, 511, 26], fill=(86, 18, 18)); d.rectangle([0, 742, 511, 767], fill=(86, 18, 18)); d.rectangle([0, 0, 24, 767], fill=(86, 18, 18)); d.rectangle([487, 0, 511, 767], fill=(86, 18, 18))
    center(d, 40, "THE COMET", fit(d, "THE COMET", "deco", 420, 96), GOLD, 256)
    center(d, 142, "TWICE NIGHTLY", font("serif_bold", 34), CREAM, 256)
    d.ellipse([136, 210, 376, 450], fill=GOLD)
    d.ellipse([148, 222, 364, 438], fill=NIGHT)
    d.polygon([(214, 330), (298, 330), (318, 446), (194, 446)], fill=CREAM) # A figure with no head under a top hat.
    d.rectangle([222, 236, 290, 290], fill=INK)
    d.rectangle([204, 288, 308, 298], fill=INK)
    d.polygon([(256, 334), (226, 322), (226, 350)], fill=OX); d.polygon([(256, 334), (286, 322), (286, 350)], fill=OX)
    lines = [("PROFESSOR ABSENT", 44, GOLD), ("whom nobody has seen", 30, CREAM), ("THE SEVEN SMALL WALTERS", 36, GOLD), ("A HORSE THAT WAITS", 40, GOLD), ("and the popular intermission", 28, CREAM)]
    y = 476
    for text, size, tint in lines:
        center(d, y, text, fit(d, text, "serif_bold" if tint == GOLD else "serif", 420, size), tint, 256)
        y += size + 14
    return aged(im, 0.16, 4)


def hats():
    im, d = poster((226, 216, 194), (70, 52, 44))
    center(d, 44, "QUILL & SABLE", fit(d, "QUILL & SABLE", "serif_bold", 430, 70), INK, 256)
    center(d, 124, "HATTERS BELOW THE STREET", font("serif", 26), OX, 256)
    d.rounded_rectangle([146, 212, 366, 420], 34, fill=INK)
    d.rectangle([146, 356, 366, 396], fill=OX)
    d.ellipse([86, 384, 426, 458], fill=INK)
    d.ellipse([130, 392, 382, 432], fill=(66, 54, 50))
    d.rectangle([160, 224, 178, 350], fill=(74, 62, 58))
    center(d, 500, "It rains", font("script", 66), OX, 256)
    center(d, 572, "down here too.", font("script", 66), OX, 256)
    center(d, 690, "NORTH PASSAGE, SECOND DOOR", font("serif", 24), INK, 256)
    return aged(im, 0.18, 5)


def wicks():
    im, d = poster((24, 28, 40), GOLD)
    for r in range(200, 0, -8):
        k = 1 - r / 200
        d.ellipse([256 - r, 350 - r, 256 + r, 350 + r], fill=(int(24 + 220 * k), int(28 + 160 * k), int(40 + 60 * k)))
    d.polygon([(256, 250), (290, 350), (272, 400), (240, 400), (222, 350)], fill=(255, 244, 206))
    d.rectangle([248, 396, 264, 430], fill=INK)
    d.rounded_rectangle([186, 424, 326, 520], 20, fill=(150, 104, 44))
    d.rounded_rectangle([166, 512, 346, 548], 10, fill=(118, 80, 34))
    center(d, 48, "EVERLAST", fit(d, "EVERLAST", "deco", 420, 92), CREAM, 256)
    center(d, 590, "WICKS & LAMP OIL", fit(d, "WICKS & LAMP OIL", "serif_bold", 430, 50), GOLD, 256)
    center(d, 656, "Filled once.", font("script", 56), CREAM, 256)
    return aged(im, 0.1, 6)


def rink():
    im, d = poster((190, 206, 206), (38, 60, 92))
    d.ellipse([60, 420, 452, 640], fill=(228, 236, 232))
    d.ellipse([60, 420, 452, 640], outline=(38, 60, 92), width=5)
    for x, y, s_ in ((180, 420, 1.0), (330, 440, 0.85), (258, 380, 0.65)):
        h = 130 * s_
        d.polygon([(x, y), (x - 34 * s_, y + h), (x + 34 * s_, y + h)], fill=OX if s_ > 0.9 else (38, 60, 92))
        d.ellipse([x - 17 * s_, y - 34 * s_, x + 17 * s_, y], fill=(222, 190, 160))
        d.line([(x - 40 * s_, y + 40 * s_), (x + 40 * s_, y + 26 * s_)], fill=INK, width=int(9 * s_))
    for i in range(30):
        x, y = dice.uniform(40, 470), dice.uniform(180, 370)
        d.regular_polygon((x, y, dice.uniform(2, 6)), 4, fill=(250, 250, 240))
    center(d, 44, "LUNA RINK", fit(d, "LUNA RINK", "deco", 420, 96), (38, 60, 92), 256)
    center(d, 140, "REAL ICE ALL SUMMER", font("serif_bold", 34), OX, 256)
    center(d, 664, "Skaters are asked to count themselves", fit(d, "Skaters are asked to count themselves", "script", 430, 40), INK, 256)
    return aged(im, 0.15, 7)


def gloves():
    im = Image.new("RGB", (512, 768), (226, 214, 180))
    d = ImageDraw.Draw(im)
    center(d, 50, "FOUND", font("bold", 130), INK, 256)
    d.line([(50, 206), (462, 206)], fill=INK, width=4)
    center(d, 222, "GLOVES", fit(d, "GLOVES", "bold", 420, 110), OX, 256)
    center(d, 350, "All of them left hands.", font("serif", 40), INK, 256)
    for i, text in enumerate(("Owners may apply at the", "Parcel Office, where there", "are five pegs.")):
        center(d, 430 + i * 48, text, font("serif", 36), INK, 256)
    center(d, 610, "THE STATIONMASTER", font("serif_bold", 34), INK, 256)
    center(d, 672, "Kindly do not send right hands.", font("serif", 28), OX, 256)
    return aged(im, 0.22, 8)


def line_map():
    im = Image.new("RGB", (1024, 512), (236, 230, 210))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, 1013, 501], outline=(38, 48, 88), width=10)
    d.rectangle([10, 10, 1013, 96], fill=(38, 48, 88))
    center(d, 22, "THE LARKSPUR & HARBOR LINE", fit(d, "THE LARKSPUR & HARBOR LINE", "serif_bold", 900, 58), CREAM, 512)
    d.polygon([(620, 96), (700, 180), (680, 300), (760, 400), (740, 496), (1008, 496), (1008, 96)], fill=(186, 206, 200))
    route = [(110, 220), (430, 220), (520, 300), (900, 300)]
    d.line(route, fill=OX, width=16, joint="curve")
    d.line([(900, 300), (960, 300)], fill=(200, 176, 150), width=6)
    face = font("serif_bold", 34)
    for x, y, name, note, dy in ((150, 220, "Larkspur Place", "the Tower", 24), (640, 300, "Tallow Street", "does not stop", -96), (880, 300, "Harbor End", "all change", 24)):
        d.ellipse([x - 20, y - 20, x + 20, y + 20], fill=CREAM, outline=INK, width=6)
        center(d, y + dy, name, face, INK, x)
        center(d, y + dy + 38, note, font("serif", 26), OX, x)
    d.ellipse([948, 288, 972, 312], outline=(160, 140, 120), width=3) # A stop with no name.
    center(d, 430, "One track. One car. Please have patience.", font("script", 36), INK, 400)
    return aged(im, 0.12, 9)


def card(paper, ink, big, small, face="serif_bold", art=None):
    im = Image.new("RGB", (768, 256), paper)
    d = ImageDraw.Draw(im)
    d.rectangle([8, 8, 759, 247], outline=ink, width=4)
    x = 384
    if art:
        art(d)
        x = 480
    center(d, 58, big, fit(d, big, face, 700 if not art else 500, 84), ink, x)
    center(d, 160, small, fit(d, small, "serif", 700 if not art else 500, 40), ink, x)
    return aged(im, 0.16, len(big))


def star_dial(): # Painted sky for the terminus dome.
    im = Image.new("RGB", (1024, 1024), (28, 44, 82))
    d = ImageDraw.Draw(im)
    for i in range(420):
        r, a = 500 * math.sqrt(dice.random()), dice.uniform(0, math.tau)
        x, y, z = 512 + r * math.cos(a), 512 + r * math.sin(a), dice.choice([1, 1, 1, 2, 2, 3])
        d.ellipse([x - z, y - z, x + z, y + z], fill=(226, 206, 150))
    shapes = [[(0, 0), (60, -30), (120, -20), (170, 30), (240, 20), (260, 90), (190, 100), (170, 30)], [(0, 0), (40, 70), (110, 90), (60, 150), (90, 230)], [(0, 0), (70, 10), (90, -70), (20, -90), (0, 0), (-50, 80)],
              [(0, 0), (50, 60), (20, 130), (100, 170), (180, 130), (150, 50), (50, 60)], [(0, 0), (90, 20), (180, 0), (250, 50)]]
    for (ox, oy), line in zip(((190, 300), (640, 200), (300, 640), (620, 620), (380, 460)), shapes):
        pts = [(ox + x, oy + y) for x, y in line]
        d.line(pts, fill=(150, 140, 120), width=2)
        for x, y in pts:
            d.regular_polygon((x, y, 9), 4, fill=(240, 216, 150))
    d.ellipse([4, 4, 1019, 1019], outline=GOLD, width=14)
    return aged(im, 0.12, 10)


def cat(d):
    d.ellipse([70, 90, 190, 220], fill=INK); d.ellipse([92, 44, 168, 116], fill=INK)
    d.polygon([(96, 70), (100, 24), (126, 52)], fill=INK); d.polygon([(164, 70), (160, 24), (134, 52)], fill=INK)
    d.ellipse([108, 70, 122, 84], fill=GOLD); d.ellipse([138, 70, 152, 84], fill=GOLD)


def soap(d):
    d.rounded_rectangle([50, 90, 210, 180], 30, fill=(186, 120, 110)); d.rounded_rectangle([66, 104, 194, 166], 22, outline=CREAM, width=4)


PICTURES = {
    "name_home": (name_mosaic("LARKSPUR PLACE", (38, 48, 88), OX), 3.2), "name_ghost": (name_mosaic("TALLOW STREET", (52, 58, 52), (60, 52, 40), lost=0.12, dirt=0.45, flower=False), 3.0),
    "name_far": (name_mosaic("HARBOR END", (30, 78, 92), OX, flower=False), 3.0), "flowers": (flower_panel(), 1.6),
    **{k: (tablet(t, w), w * 0.0125) for k, t, w in (("to_trains", "TO TRAINS", 150), ("tickets", "TICKETS", 120), ("waiting", "<WAITING ROOM", 200), ("carriages", "CARRIAGES>", 180), ("parcels", "PARCELS", 120),
                                                    ("barber", "BARBER", 120), ("lanterns", "LANTERNS", 130), ("bridge", "OVER THE BRIDGE>", 210), ("workshop", "<WORKSHOP", 160), ("tunnel", "ON FOOT TO HARBOR END>", 280), ("street", "<STREET", 130), ("dispatcher", "DISPATCHER", 160), ("map_room", "LINE MAP>", 150), ("signals", "SIGNAL TOWER", 180), ("way_out", "WAY OUT", 120), ("washroom", "WASHROOM", 150))},
    **{k: (f(), 0.86) for k, f in (("biscuits", biscuits), ("tonic", tonic), ("seaside", seaside), ("vaudeville", vaudeville), ("hats", hats), ("wicks", wicks), ("rink", rink), ("gloves", gloves))},
    "line_map": (line_map(), 2.6), "stars": (star_dial(), 7.0),
    "card_cat": (card((214, 190, 130), INK, "MOUSER'S MILK", "For the cat that rides alone.", art=cat), 0.8), "card_soap": (card((170, 196, 184), (28, 52, 48), "PEARLINE SOAP", "Clean hands leave nothing behind.", art=soap), 0.8),
    "card_seat": (card((226, 216, 190), OX, "GIVE UP YOUR SEAT", "if asked for it by name."), 0.8), "card_spit": (card((236, 230, 214), INK, "SPITTING IS FORBIDDEN", "So is counting the lamps aloud.", "bold"), 0.8),
    "card_ink": (card((38, 48, 88), CREAM, "PERMANENT INK", "Ask anyone who has tried."), 0.8), "card_hall": (card((120, 30, 26), (240, 220, 170), "THE COMET TONIGHT", "Last car waits for the last act.", "deco"), 0.8),
}


def pack():
    """Fits everything on one sheet, the largest first, each into the tightest space left."""
    wide, high = 4096, 3904
    space, places = [(0, 0, wide, high)], {}
    for name in sorted(PICTURES, key=lambda k: -PICTURES[k][0].height * PICTURES[k][0].width):
        w, h = PICTURES[name][0].width + 8, PICTURES[name][0].height + 8
        x, y, sw, sh = min((q for q in space if q[2] >= w and q[3] >= h), key=lambda q: min(q[2] - w, q[3] - h))
        space.remove((x, y, sw, sh))
        places[name] = (x, y)
        if sw - w > sh - h:
            space += [(x + w, y, sw - w, sh), (x, y + h, w, sh - h)]
        else:
            space += [(x, y + h, sw, sh - h), (x + w, y, sw - w, h)]
    sheet = Image.new("RGB", (wide, high), (60, 54, 48))
    info = {}
    for name, (x, y) in places.items():
        im, across = PICTURES[name]
        sheet.paste(im, (x, y))
        info[name] = {"dots": [x, y, im.width, im.height], "across": across}
    folder = R / "art/textures/subway_prints"
    folder.mkdir(parents=True, exist_ok=True)
    sheet.save(folder / "sheet.webp", quality=86, method=6)
    data = R / "data/basement_subway"
    data.mkdir(parents=True, exist_ok=True)
    lines = [f'    "{k}": {json.dumps(v)}' for k, v in info.items()]
    (data / "prints.json").write_text('{\n  "size": [%d, %d],\n  "prints": {\n%s\n  }\n}\n' % (wide, high, ",\n".join(lines)))
    print(wide, high, (folder / "sheet.webp").stat().st_size // 1024, "KB")


pack()
