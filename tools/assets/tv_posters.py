#!/usr/bin/env python3
"""Draws art/textures/tv_posters.png: six posters for Vesper's shows, three to a
row. Needs Pillow."""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
NAVY, ORANGE, MUSTARD, TEAL, CREAM, INK, RUST = "#14213d", "#d06a28", "#c79a3a", "#2f6f73", "#e8dcc0", "#0f1013", "#7a2f22"
W, H, UP = 340, 480, 2
random.seed(4)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * UP)


class Sheet:
    def __init__(self, color):
        self.im = Image.new("RGB", (W * UP, H * UP), color)
        self.d = ImageDraw.Draw(self.im)

    def box(self, x0, y0, x1, y1, c):
        self.d.rectangle([v * UP for v in (x0, y0, x1, y1)], fill=c)

    def dot(self, x, y, r, c):
        self.d.ellipse([v * UP for v in (x - r, y - r, x + r, y + r)], fill=c)

    def shape(self, points, c):
        self.d.polygon([(x * UP, y * UP) for x, y in points], fill=c)

    def text(self, words, y, size, c, name="round"):
        while self.d.textlength(words, font=font(name, size)) > (W - 36) * UP:
            size -= 1
        self.d.text((W / 2 * UP, y * UP), words, c, font=font(name, size), anchor="mm")

    def foot(self, line, c=CREAM):
        self.text(line, H - 40, 15, c, "sign")
        self.text("VESPER TELEVISION  45", H - 18, 11, c, "sign")


def keeper():
    s = Sheet(TEAL)
    s.dot(170, 150, 120, MUSTARD)
    s.shape([(170, 118), (340, 40), (340, 170)], "#e8c870")
    s.shape([(140, 340), (152, 130), (188, 130), (200, 340)], CREAM)
    for y in (180, 250):
        s.shape([(149 - (y - 180) * .06, y), (191 + (y - 180) * .06, y), (193 + (y - 180) * .06, y + 34), (147 - (y - 180) * .06, y + 34)], ORANGE)
    s.box(148, 108, 192, 130, INK); s.dot(170, 119, 9, "#fff0b0"); s.shape([(144, 108), (170, 84), (196, 108)], ORANGE)
    for i, c in enumerate((NAVY, "#1c3050", NAVY)):
        for x in range(-20, 380, 40):
            s.dot(x + i * 20, 352 + i * 22, 24, c)
        s.box(0, 352 + i * 22, W, 480, c)
    s.text("THE KEEPER", 390, 42, CREAM); s.foot("He keeps the light. Something keeps him.")
    return s


def room():
    s = Sheet(ORANGE)
    for i in range(12):
        s.d.pieslice([(170 - 330) * UP, (190 - 330) * UP, (170 + 330) * UP, (190 + 330) * UP], i * 30, i * 30 + 15, fill=MUSTARD)
    for i, c in enumerate((NAVY, CREAM, TEAL, INK)):
        s.box(80 + i * 16, 70 + i * 20, 260 - i * 16, 330 - i * 4, c)
    s.dot(196, 230, 5, MUSTARD)
    s.box(0, 345, W, H, NAVY); s.text("NAME THAT ROOM", 384, 36, CREAM); s.foot("You are in it now.")
    return s


def button():
    s = Sheet(MUSTARD)
    s.dot(170, 190, 134, CREAM)
    for x, c, h in ((112, "#e8d0a8", RUST), (228, "#b8c8a0", NAVY)):
        s.shape([(x - 56, 345), (x - 22, 220), (x + 22, 220), (x + 56, 345)], h)
        for k in range(9):
            s.dot(x - 44 + k * 11, 140 - abs(4 - k) * -5, 13, INK if c == "#e8d0a8" else "#d8d0c0")
        s.dot(x, 182, 46, c)
        for e in (-17, 17):
            s.dot(x + e, 176, 11, INK)
            for a, b in ((-3, -3), (3, -3), (-3, 3), (3, 3)):
                s.dot(x + e + a, 176 + b, 1.6, "#9a98a0")
        s.box(x - 13, 200, x + 13, 207, RUST)
    s.box(0, 340, W, H, RUST); s.text("THE BUTTON HOUR", 382, 36, CREAM); s.foot("Twelve episodes. Or so.")
    return s


def orbit():
    s = Sheet(NAVY)
    for _ in range(90):
        s.dot(random.randrange(W), random.randrange(330), random.choice((.7, 1, 1.6)), CREAM)
    s.dot(330, 370, 190, RUST); s.dot(330, 370, 170, ORANGE)
    s.shape([(40, 190), (120, 150), (210, 150), (290, 190), (210, 214), (120, 214)], CREAM)
    s.shape([(120, 150), (140, 118), (190, 118), (210, 150)], TEAL)
    for x in range(80, 270, 24):
        s.dot(x, 188, 5, MUSTARD)
    s.shape([(130, 214), (200, 214), (250, 340), (80, 340)], "#24365a")
    s.box(0, 345, W, H, INK); s.text("ORBIT NINE", 384, 44, CREAM); s.foot("The other eight are fine.")
    return s


def last():
    s = Sheet("#4a3a5e")
    for i, c in enumerate(("#1a2446", "#4a3a5e", "#8a4e54", "#c86e3c", "#e8a050")):
        s.box(0, i * 72, W, i * 72 + 74, c)
    s.dot(170, 344, 60, ORANGE)
    s.shape([(110, 400), (122, 60), (218, 60), (230, 400)], INK); s.box(167, 20, 173, 60, INK)
    for r in range(24):
        for k in range(6):
            s.box(130 + k * 14, 72 + r * 12, 138 + k * 14, 78 + r * 12, "#ffd890" if (r, k) == (3, 3) else "#1c2030")
    s.box(0, 346, W, H, INK); s.text("LAST FLOOR", 384, 44, ORANGE); s.foot("Going up?")
    return s


def evening():
    s = Sheet(CREAM)
    s.box(0, 0, W, 210, NAVY); s.dot(170, 190, 86, ORANGE); s.box(0, 210, W, 320, CREAM)
    for i, c in enumerate((ORANGE, MUSTARD, TEAL)):
        s.box(0, 232 + i * 30, W, 254 + i * 30, c)
    s.text("EVENING", 345, 50, NAVY); s.text("EDITION", 392, 50, NAVY); s.foot("Tonight at six. It is nearly six.", NAVY)
    return s


sheet = Image.new("RGB", (W * 3, H * 2))
for i, make in enumerate((keeper, room, button, orbit, last, evening)):
    sheet.paste(make().im.resize((W, H), Image.LANCZOS), (i % 3 * W, i // 3 * H))
sheet.quantize(96).save(ROOT / "art/textures/tv_posters.png", optimize=True)
