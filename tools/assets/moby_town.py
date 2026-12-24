#!/usr/bin/env python3
"""Paints the signs, chart and pictures of the Moby Dick floor's wharf, lane, chowder house and counting house.

  tools/assets/moby_town.py

It packs them in art/textures/moby_town/prints.webp and writes where each one is to
data/moby_dick/town_prints.json. MobyTownPrint shows one. The land on the chart comes from
art/textures/museum_earth (NASA, public domain).
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_town"
dice = np.random.default_rng(1851)
SS = 2 # Drawn twice as large, then made smaller.


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size * SS))


def noise(w, h, cell, stretch=1.0):
    small = dice.uniform(0, 255, (max(2, int(h / cell)), max(2, int(w / cell / stretch)))).astype(np.uint8)
    return np.asarray(Image.fromarray(small).resize((w, h), Image.BICUBIC), dtype=np.float32) / 255


class Board:
    """A picture drawn at twice its size."""
    def __init__(self, w, h, ground):
        self.w, self.h = w, h
        self.im = Image.new("RGB", (w * SS, h * SS), ground)
        self.d = ImageDraw.Draw(self.im)

    def text(self, x, y, words, face, size, fill, anchor="mm", spread=0):
        f = font(face, size)
        if not spread:
            self.d.text((x * SS, y * SS), words, font=f, fill=fill, anchor=anchor)
            return
        widths = [f.getlength(c) + spread * SS for c in words]
        at = x * SS - (sum(widths) - spread * SS) / 2
        for c, wide in zip(words, widths):
            self.d.text((at, y * SS), c, font=f, fill=fill, anchor="lm")
            at += wide

    def poly(self, points, fill): self.d.polygon([(x * SS, y * SS) for x, y in points], fill=fill)
    def line(self, points, fill, width=1.0): self.d.line([(x * SS, y * SS) for x, y in points], fill=fill, width=max(1, int(width * SS)), joint="curve")
    def oval(self, x, y, rx, ry, fill=None, outline=None, width=1.0): self.d.ellipse([(x - rx) * SS, (y - ry) * SS, (x + rx) * SS, (y + ry) * SS], fill=fill, outline=outline, width=max(1, int(width * SS)))
    def frame(self, inset, fill, width): self.d.rectangle([inset * SS, inset * SS, (self.w - inset) * SS, (self.h - inset) * SS], outline=fill, width=int(width * SS))

    def blend(self, layer, how): self.im = Image.composite(layer, self.im, how); self.d = ImageDraw.Draw(self.im)

    def done(self, wear=0.5, planks=0, wood=(74, 58, 44), grain=0.16, stretch=14):
        """Weathers it: grain along the boards, paint lost to the wood below, gaps between planks."""
        im = self.im.resize((self.w, self.h), Image.LANCZOS)
        a = np.asarray(im, dtype=np.float32)
        fine = noise(self.w, self.h, 1.6, stretch) * 0.6 + noise(self.w, self.h, 5, stretch) * 0.4
        lost = noise(self.w, self.h, 34) * 0.45 + noise(self.w, self.h, 9, 3) * 0.3 + fine * 0.25
        rim = np.minimum.reduce([np.arange(self.w)[None, :].repeat(self.h, 0), np.arange(self.h)[:, None].repeat(self.w, 1),
            np.arange(self.w)[::-1][None, :].repeat(self.h, 0), np.arange(self.h)[::-1][:, None].repeat(self.w, 1)]).astype(np.float32)
        lost += np.clip(1 - rim / 16, 0, 1) * 0.14
        bare = np.clip((lost - (0.86 - wear * 0.34)) * 9, 0, 1)[..., None]
        a = a * (1 - bare) + np.array(wood, dtype=np.float32) * (0.75 + fine[..., None] * 0.6) * bare
        a *= 1 - grain + fine[..., None] * grain * 2
        for i in range(1, planks):
            y = int(self.h * i / planks)
            a[y - 1:y + 1] *= 0.3
        a *= (0.86 + 0.14 * np.clip(rim / 24, 0, 1))[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def spouter():
    """The swinging sign: a tall straight jet of misty spray."""
    b = Board(480, 600, "#1a2430")
    h, w = b.im.size[::-1]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / SS
    up = np.clip((452 - y) / 372, 0, 1)
    middle = 240 + np.sin(up * 5) * 4
    wide = 13 + 15 * up + np.clip(up - 0.72, 0, 1) ** 1.4 * 420
    mist = np.exp(-((x - middle) / wide) ** 2) * (up > 0) * np.clip((1 - up) * 7, 0, 1)
    mist *= 0.62 + 0.6 * noise(w, h, 22) * noise(w, h, 60) * 2
    b.blend(Image.new("RGB", (w, h), "#cfd4cd"), Image.fromarray(np.clip(mist * 235, 0, 255).astype(np.uint8)))
    for i in range(7): # The sea, and the least hump of a back
        level = 446 + i * 9
        b.line([(30 + k * 6, level + math.sin(k * 0.55 + i * 2.1) * 2.6) for k in range(71)], ["#55675f", "#3c4c4a"][i % 2], 1.6)
    b.poly([(168, 456), (190, 446), (224, 440), (262, 441), (298, 449), (320, 457)], "#0d1218")
    b.text(240, 527, "The Spouter Inn:—", "serif_bold", 47, "#d3cdb8")
    b.text(240, 571, "Peter Coffin.", "serif_bold", 47, "#d3cdb8")
    b.d.line([(30 * SS, 493 * SS), (450 * SS, 493 * SS)], fill="#8b8570", width=3)
    b.frame(10, "#8b8570", 3)
    return b.done(0.62)


def counting():
    b = Board(960, 210, "#1c211f")
    b.text(480, 74, "PELEG & BILDAD", "serif_bold", 88, "#c9ae6a", spread=6)
    b.text(480, 158, "Owners and Agents of the Ship PEQUOD, for the Pacific Ocean", "serif_bold", 28, "#b9b39c")
    b.frame(9, "#c9ae6a", 3)
    return b.done(0.38)


def chapel():
    b = Board(800, 110, "#dcd8c8")
    b.text(400, 57, "WHALEMAN’S CHAPEL", "serif_bold", 53, "#20242a", spread=5)
    return b.done(0.42)


def outfits():
    b = Board(960, 130, "#33403f")
    b.text(480, 66, "SEAMEN’S OUTFITS · SLOPS · SEA CHESTS", "serif_bold", 35, "#cfc4a0", spread=2)
    b.frame(7, "#9c8f66", 2.4)
    return b.done(0.45)


def try_pots():
    b = Board(560, 130, "#111110")
    b.text(280, 70, "TRY POTS", "serif_bold", 80, "#b7ab8c", spread=5)
    return b.done(0.5)


def sword_fish():
    b = Board(560, 230, "#5a1f1a")
    b.text(280, 172, "SWORD-FISH INN", "serif_bold", 47, "#d9c591", spread=2)
    b.poly([(60, 78), (228, 73), (300, 48), (372, 60), (420, 74), (480, 44), (470, 80), (490, 116), (424, 90), (350, 104), (280, 96), (228, 84)], "#cbbf9a")
    b.poly([(300, 50), (318, 22), (346, 56)], "#cbbf9a")
    b.oval(262, 72, 4, 4, "#241512")
    b.line([(238, 87), (268, 86)], "#241512", 2)
    b.frame(8, "#d9c591", 3)
    return b.done(0.4)


def fingers():
    """Boards of the finger post. The points are cut from the board itself."""
    out = {}
    for id, words, ground in (("to_ship", "THE SHIP", "#22282c"), ("to_inn", "SPOUTER-INN", "#22282c"), ("to_pots", "TRY POTS", "#22282c"), ("to_chapel", "CHAPEL", "#22282c")):
        b = Board(384, 80, ground)
        b.text(192, 42, words, "serif_bold", 50, "#d3cdb8", spread=2)
        out[id] = b.done(0.45)
    return out


def rule():
    b = Board(560, 150, "#2a2521")
    b.text(280, 52, "NO HARPOONS", "serif_bold", 60, "#cdbf97", spread=2)
    b.text(280, 111, "IN THE BEDROOMS", "serif_bold", 40, "#cdbf97", spread=2)
    b.frame(6, "#8a7c58", 2)
    return b.done(0.36)


def slate():
    b = Board(400, 300, "#23282a")
    chalk = "#c3c5bd"
    b.text(200, 52, "To-night", "hand", 58, chalk)
    b.text(200, 128, "CLAM", "hand", 92, chalk)
    b.text(200, 180, "or", "hand", 46, chalk)
    b.text(200, 238, "COD", "hand", 92, chalk)
    return b.done(0.3, wood=(48, 54, 56), stretch=1.5)


def ticket():
    b = Board(360, 250, "#cdbf98")
    b.text(180, 42, "FOR THE COUNTRY GENTLEMAN", "serif_bold", 18, "#2b241c")
    b.text(180, 92, "STRAPS", "serif_bold", 50, "#6e2a22")
    b.text(180, 126, "to canvas trowsers", "serif", 27, "#2b241c")
    b.text(180, 166, "BELL-BUTTONS", "serif_bold", 34, "#6e2a22")
    b.text(180, 196, "to waistcoats", "serif", 27, "#2b241c")
    b.text(180, 228, "No returns after the first gale.", "serif", 21, "#2b241c")
    return b.done(0.12, grain=0.05, stretch=1)


def finger_hand():
    """Elijah's chalk: a massive forefinger levelled at the ship."""
    b = Board(640, 300, "#1c1916")
    chalk = "#b9bbb2"
    b.line([(40, 232), (190, 232), (232, 246), (300, 250), (342, 236), (356, 214), (350, 196), (590, 190), (612, 174), (606, 156), (586, 148), (344, 142),
            (318, 118), (286, 100), (262, 98), (258, 114), (286, 142), (240, 126), (200, 116), (40, 116)], chalk, 7)
    for y in (172, 196, 220): b.line([(352, y - 8), (300, y - 4), (290, y + 6)], chalk, 5)
    b.line([(586, 150), (580, 168), (592, 186)], chalk, 3)
    b.line([(40, 104), (40, 244)], chalk, 8)
    for i in range(26): # Shading, hard and quick
        x = 60 + i * 8
        b.line([(x, 228), (x + 22, 202 + (i % 3) * 5)], "#8d8f88", 2)
    h, w = b.im.size[::-1]
    rubbed = Image.fromarray(np.clip((noise(w, h, 3) * 1.5 - 0.35) * 255, 0, 255).astype(np.uint8))
    b.blend(Image.new("RGB", (w, h), "#1c1916"), Image.fromarray(np.clip((noise(w, h, 3.5) - 0.58) * 900, 0, 255).astype(np.uint8)))
    return b.done(0.25, wood=(30, 26, 22))


def cow():
    """Hosea's brindled cow on the beach, each foot in a cod's head. By someone who had seen it."""
    b = Board(640, 470, "#8f9a98")
    for i in range(170):
        t = i / 170
        b.line([(0, i), (640, i)], tuple(int(p + (q - p) * t) for p, q in zip((104, 118, 124), (178, 172, 150))), 1.2)
    b.poly([(0, 170), (640, 166), (640, 262), (0, 270)], "#45605f")
    for i in range(9):
        b.line([(k * 20, 180 + i * 10 + math.sin(k * 0.8 + i) * 1.6) for k in range(33)], ["#5f7b78", "#38504f"][i % 2], 1.6)
    b.poly([(0, 258), (200, 268), (420, 254), (640, 262), (640, 470), (0, 470)], "#b09a70")
    for i in range(420):
        x, y = dice.uniform(0, 640), dice.uniform(272, 470)
        b.oval(x, y, 1.6, 1, ["#9b8459", "#c4b088"][i % 2])
    # A boat, and a far sail
    b.poly([(452, 262), (600, 254), (586, 286), (470, 290)], "#39434a")
    b.line([(452, 262), (600, 254)], "#d0c7a8", 4)
    b.poly([(120, 168), (120, 134), (146, 162)], "#cfc9b4"); b.poly([(108, 168), (150, 168), (144, 175), (114, 175)], "#2b2a28")
    hide, dark, horn = "#7c5433", "#33231a", "#cfc3a0"
    for x, far in ((226, True), (398, True), (196, False), (372, False)): # Legs, then the heads they stand in
        tone = "#54371f" if far else hide
        top = 322 if far else 330
        b.poly([(x, top), (x + 34, top), (x + 25, 404), (x + 8, 404)], tone)
    b.poly([(172, 236), (210, 218), (300, 226), (388, 214), (432, 226), (442, 268), (436, 332), (396, 350), (300, 360), (206, 346), (174, 316), (164, 272)], hide)
    for i in range(38): # Brindling
        x = 180 + i * 6.7 + dice.uniform(-2, 2)
        b.line([(x, 232 + dice.uniform(0, 24)), (x - 7, 274), (x + dice.uniform(-8, 6), 318 + dice.uniform(0, 22))], dark if i % 3 else "#a87a4c", 3.6)
    b.poly([(424, 226), (470, 178), (512, 182), (506, 226), (452, 292), (430, 284)], hide) # Neck
    b.poly([(480, 164), (522, 164), (560, 222), (556, 246), (530, 250), (486, 210)], hide) # Head
    b.poly([(532, 224), (560, 220), (560, 246), (534, 252)], "#caa58c")
    b.oval(512, 190, 6, 5, "#16100c"); b.oval(513, 188.5, 1.6, 1.4, "#e8e0cc"); b.oval(548, 233, 2.4, 2, "#5b3b30")
    b.poly([(488, 168), (456, 172), (446, 188), (478, 186)], "#5c3c24")
    b.line([(490, 164), (478, 142), (490, 124)], horn, 7); b.line([(516, 164), (530, 144), (520, 126)], horn, 7)
    b.line([(172, 246), (148, 272), (150, 330), (142, 356)], dark, 5); b.poly([(134, 350), (152, 352), (148, 386), (136, 384)], dark)
    b.poly([(318, 352), (368, 350), (360, 376), (330, 378)], "#c99e86")
    for x, far in ((226, True), (398, True), (196, False), (372, False)): # A cod's decapitated head for each shoe
        y = 414 if far else 424
        s = 0.86 if far else 1
        skin = "#6f7a66" if far else "#89937a"
        b.poly([(x - 14 * s, y - 24 * s), (x + 44 * s, y - 28 * s), (x + 74 * s, y - 2 * s), (x + 66 * s, y + 6 * s), (x + 78 * s, y + 13 * s), (x + 30 * s, y + 24 * s), (x - 14 * s, y + 18 * s)], skin)
        b.poly([(x - 14 * s, y + 6 * s), (x + 58 * s, y + 10 * s), (x + 30 * s, y + 24 * s), (x - 14 * s, y + 18 * s)], "#c9c6ae")
        b.line([(x + 34 * s, y + 5 * s), (x + 72 * s, y + 5 * s)], "#3a3f34", 2.4)
        b.oval(x + 42 * s, y - 12 * s, 7 * s, 7 * s, "#d8cf9e"); b.oval(x + 43 * s, y - 12 * s, 3.6 * s, 3.6 * s, "#14130f")
        b.line([(x - 2 * s, y - 24 * s), (x + 8 * s, y - 4 * s), (x - 2 * s, y + 16 * s)], "#55604c", 2.6)
        for k in range(8): b.oval(x + dice.uniform(6, 34) * s, y - dice.uniform(4, 22) * s, 1.7, 1.7, "#59634d")
    b.text(16, 452, "Our Bess. H. Hussey pinx.", "script", 21, "#4a3a26", anchor="lm")
    return b.done(0.1, wood=(90, 74, 56), grain=0.07, stretch=2)


def land():
    """A map of the land, 1 where it is, from pole to pole and from 180 W to 180 E."""
    a = np.asarray(Image.open(ROOT / "art/textures/museum_earth/color.jpg").convert("RGB").resize((2048, 1024), Image.LANCZOS), dtype=np.float32)
    r, g, blue = a[..., 0], a[..., 1], a[..., 2]
    dry = ((r > blue * 0.86) | (g > blue * 1.02) | (a.min(axis=2) > 150)).astype(np.uint8) * 255
    return Image.fromarray(dry).filter(ImageFilter.MedianFilter(5))


def chart():
    """The Pacific, with the Line across the middle and the seasons a whaleman would know."""
    dry = land()
    turned = Image.new("L", (2048, 1024)) # Put 160 W in the middle.
    shift = int((180 - 160 + 180) / 360 * 2048) - 1024
    turned = ImageChops.offset(dry, -(int((-160 + 180) / 360 * 2048) - 1024), 0)
    W, H = 900, 640 # 160 degrees wide would lose Asia: take 220 by 130.
    left, top = 1024 - int(110 / 360 * 2048), int((90 - 62) / 180 * 1024)
    cut = turned.crop((left, top, left + int(220 / 360 * 2048), top + int(130 / 180 * 1024))).resize((W * SS, H * SS), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 128 else 0)
    b = Board(W, H, "#cdbf98")
    b.blend(Image.new("RGB", cut.size, "#b8a578"), cut)
    edge = ImageChops.difference(cut.filter(ImageFilter.MaxFilter(5)), cut)
    b.blend(Image.new("RGB", cut.size, "#3b3022"), edge)
    ripple = ImageChops.difference(cut.filter(ImageFilter.MaxFilter(17)), cut.filter(ImageFilter.MaxFilter(15)))
    b.blend(Image.new("RGB", cut.size, "#8c7c58"), ripple)
    def at(lon, lat): return ((lon + 160 + (360 if lon + 160 < -110 else 0) - (360 if lon + 160 > 110 else 0) + 110) / 220 * W, (62 - lat) / 130 * H)
    for k in range(-100, 111, 20): b.line([((k + 110) / 220 * W, 0), ((k + 110) / 220 * W, H)], "#a8976c", 0.8)
    for lat in range(-60, 61, 20): b.line([(0, at(-160, lat)[1]), (W, at(-160, lat)[1])], "#a8976c", 0.8)
    line_y = at(-160, 0)[1]
    b.line([(0, line_y), (W, line_y)], "#6e2a22", 2.6)
    b.text(590, line_y + 14, "THE LINE", "serif_bold", 19, "#6e2a22", spread=5)
    b.text(520, 215, "PACIFIC OCEAN", "serif_bold", 34, "#3b3022", spread=9)
    for words, lon, lat in (("Sperm whales, Nov. to Feb.", -128, 8), ("Japan ground, June", 158, 31), ("Off shore ground", -108, -14), ("Kingsmills", 178, -9), ("Here be nobody", -168, -52)):
        x, y = at(lon, lat); b.text(x, y, words, "script", 20, "#3b3022")
    route = [(-67, -56), (-80, -52), (-84, -34), (-92, -12), (-112, -2), (-150, 1), (-176, 3), (165, 12), (152, 26), (160, 14), (174, 2)]
    pts = [at(*p) for p in route]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 9))
        for i in range(n):
            t = i / n
            b.line([(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), (x0 + (x1 - x0) * (t + 0.55 / n), y0 + (y1 - y0) * (t + 0.55 / n))], "#1f2a44", 2)
    x, y = pts[-1]
    b.oval(x, y, 9, 9, outline="#1f2a44", width=2); b.text(x + 15, y + 17, "?", "hand", 32, "#1f2a44")
    cx, cy = 590, 510 # A rose
    for i in range(16):
        a = i * math.pi / 8
        r = 48 if i % 4 == 0 else 34 if i % 2 == 0 else 20
        tip = (cx + math.sin(a) * r, cy - math.cos(a) * r)
        for side, tone in ((1, "#3b3022"), (-1, "#cdbf98")):
            s = (cx + math.sin(a + side * 0.39) * 8, cy - math.cos(a + side * 0.39) * 8)
            b.poly([(cx, cy), tip, s], tone); b.line([(cx, cy), tip, s], "#3b3022", 0.8)
    b.text(cx, cy - 62, "N", "serif_bold", 22, "#3b3022")
    b.frame(5, "#3b3022", 2); b.frame(11, "#3b3022", 1)
    return b.done(0.06, grain=0.05, stretch=1)


def nantucket():
    b = Board(420, 320, "#cdbf98")
    shape = [(92, 196), (70, 186), (84, 178), (110, 184), (142, 176), (176, 178), (186, 164), (204, 150), (232, 140), (262, 126), (286, 104), (302, 82), (308, 86), (300, 108), (304, 136), (322, 160), (328, 188),
             (312, 210), (272, 222), (226, 228), (176, 226), (132, 214), (108, 206)]
    for grow, tone in ((9, "#a39165"), (5, "#a39165")): b.line(shape + shape[:2], tone, grow * 2)
    b.line(shape + shape[:2], "#cdbf98", 9)
    b.poly(shape, "#b8a578"); b.line(shape + shape[:2], "#3b3022", 2)
    b.poly([(214, 150), (238, 158), (270, 140), (266, 128), (236, 140)], "#cdbf98")
    b.text(222, 192, "NANTUCKET", "serif_bold", 24, "#3b3022", spread=3)
    b.text(210, 44, "“Take out your map and look at it.”", "script", 23, "#3b3022")
    b.text(210, 286, "one lighthouse · one tree, imported", "script", 21, "#3b3022")
    b.frame(6, "#3b3022", 1.6)
    return b.done(0.06, grain=0.05, stretch=1)


def organ():
    """The front of the barrel organ: a ship, and what she doesn't see."""
    b = Board(480, 300, "#2f4a4c")
    for i in range(130): b.line([(0, i), (480, i)], tuple(int(p + (q - p) * i / 130) for p, q in zip((38, 52, 70), (170, 128, 84))), 1.2)
    b.poly([(0, 128), (480, 128), (480, 300), (0, 300)], "#24403f")
    for i in range(16): b.line([(k * 16, 138 + i * 10 + math.sin(k * 0.9 + i * 1.7) * 3) for k in range(31)], ["#3f625d", "#1b3230"][i % 2], 2)
    b.poly([(150, 118), (286, 114), (272, 140), (166, 142)], "#17130f"); b.line([(150, 118), (286, 114)], "#c9b98e", 3)
    for x, s in ((180, 0.9), (216, 1.1), (250, 0.9)):
        b.line([(x, 118), (x, 118 - 92 * s)], "#17130f", 3)
        for k in range(3): b.poly([(x - 17 * s + k * 3, 112 - k * 28 * s), (x + 17 * s - k * 3, 112 - k * 28 * s), (x + 14 * s - k * 3, 90 - k * 28 * s), (x - 14 * s + k * 3, 90 - k * 28 * s)], "#d3c6a2")
    b.poly([(120, 226), (150, 196), (220, 180), (320, 182), (380, 198), (424, 184), (452, 164), (446, 190), (462, 214), (430, 208), (384, 222), (300, 238), (190, 244), (136, 242)], "#cfc8b2")
    b.line([(124, 232), (180, 230), (214, 236)], "#5e5a4c", 2.4); b.oval(214, 214, 3.4, 3, "#17130f")
    b.frame(6, "#c9ae6a", 4)
    return b.done(0.24, grain=0.08)


SHIPS = ["Goney", "Town-Ho", "Jeroboam", "Jungfrau", "Rose-Bud", "Samuel Enderby", "Bachelor", "Rachel", "Delight", "Pequod"]


def labels():
    out = {}
    for i, name in enumerate(SHIPS):
        b = Board(236, 60, "#cdbf98")
        b.text(118, 32, name, "serif_bold", 30 if len(name) > 10 else 36, "#2b241c")
        b.frame(3, "#2b241c", 1.4)
        out[f"bag_{i}"] = b.done(0.1, grain=0.06, stretch=1)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pictures = {f.__name__: f() for f in (chart, spouter, counting, chapel, outfits, try_pots, sword_fish, rule, slate, ticket, finger_hand, cow, nantucket, organ)}
    pictures.update(fingers()); pictures.update(labels())
    side, gap = 2048, 4
    sheet = Image.new("RGB", (side, side), "#3a332a")
    x = y = row = 0
    places = {}
    for name, im in sorted(pictures.items(), key=lambda q: -q[1].height):
        if x + im.width + gap > side: x, y, row = 0, y + row + gap, 0
        sheet.paste(im, (x, y)); places[name] = [x, y, im.width, im.height]
        x += im.width + gap; row = max(row, im.height)
    assert y + row <= side, y + row
    sheet.save(OUT / "prints.webp", quality=88, method=6)
    (ROOT / "data/moby_dick/town_prints.json").write_text(json.dumps({"side": side, "prints": places}, indent=1) + "\n")
    print(y + row, len(places))


main()
