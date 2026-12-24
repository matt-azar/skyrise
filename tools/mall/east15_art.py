#!/usr/bin/env python3
"""Paints the box art, posters and patterns of the toy store and the candy shop on level 15.

Writes art/textures/mall_east15/. Everything on them is invented.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_east15"
S = 3  # Painted this many times larger, then shrunk.
PLUM, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK = "#4a2246", "#eaa888", "#f4e3cc", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24"
RED, BLUE, GREEN, WHITE, SKY, BROWN = "#d8443c", "#3a5fb0", "#5aa860", "#fbf6ea", "#8fd0e0", "#8a5a3c"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


class Pen:
    """Draws in a square of 100 by 100 laid over part of a picture."""

    def __init__(self, picture, x, y, size):
        self.d, self.x, self.y, self.k = ImageDraw.Draw(picture), x, y, size / 100.0

    def p(self, *points):
        return [(self.x + a * self.k, self.y + b * self.k) for a, b in points]

    def poly(self, color, *points):
        self.d.polygon(self.p(*points), fill=color)

    def oval(self, color, cx, cy, rx, ry=None):
        ry = rx if ry is None else ry
        self.d.ellipse(self.p((cx - rx, cy - ry), (cx + rx, cy + ry)), fill=color)

    def box(self, color, x0, y0, x1, y1, r=0):
        self.d.rounded_rectangle(self.p((x0, y0), (x1, y1)), r * self.k, fill=color)

    def line(self, color, wide, *points):
        self.d.line(self.p(*points), fill=color, width=max(1, int(wide * self.k)), joint="curve")
        for a, b in points:
            self.oval(color, a, b, wide / 2)

    def arc(self, color, wide, cx, cy, r, a0, a1):
        self.d.arc(self.p((cx - r, cy - r), (cx + r, cy + r)), a0, a1, fill=color, width=max(1, int(wide * self.k)))

    def eyes(self, x0, x1, y, r=3.5, ink=DARK):
        for x in (x0, x1):
            self.oval(ink, x, y, r)
            self.oval(WHITE, x + r * .3, y - r * .35, r * .35)


def rocket(p, a, b):
    p.poly(AMBER, (40, 78), (50, 100), (60, 78)); p.poly(b, (34, 60), (18, 84), (38, 76)); p.poly(b, (66, 60), (82, 84), (62, 76))
    p.oval(a, 50, 44, 18, 40); p.box(a, 34, 50, 66, 78, 4); p.oval(WHITE, 50, 38, 9); p.oval(SKY, 50, 38, 6)
def bear(p, a, b):
    for x in (26, 74): p.oval(a, x, 24, 13); p.oval(b, x, 24, 7)
    p.oval(a, 50, 86, 34, 24); p.oval(a, 50, 45, 32, 30); p.oval(b, 50, 56, 14, 11); p.eyes(38, 62, 40); p.oval(DARK, 50, 51, 5, 3.5)
def robot(p, a, b):
    p.line(b, 3, (50, 8), (50, 20)); p.oval(RED, 50, 7, 4); p.box(a, 28, 18, 72, 48, 6); p.box(DARK, 34, 25, 66, 38, 5)
    for x in (42, 58): p.oval(CYAN, x, 31.5, 4)
    p.box(b, 24, 52, 76, 84, 5); p.box(a, 34, 58, 66, 70, 2)
    for x in (39, 50, 61): p.oval(AMBER, x, 77, 3)
    p.line(a, 7, (22, 57), (10, 68), (14, 80)); p.line(a, 7, (78, 57), (90, 68), (86, 80)); p.box(a, 32, 85, 46, 98, 3); p.box(a, 54, 85, 68, 98, 3)
def train(p, a, b):
    p.box(a, 14, 44, 62, 70, 4); p.box(b, 58, 24, 88, 72, 3); p.box(SKY, 64, 31, 82, 46, 2); p.poly(DARK, (20, 22), (38, 22), (34, 44), (24, 44))
    p.box(DARK, 8, 70, 92, 76, 2)
    for x, r in ((24, 10), (46, 10), (74, 13)): p.oval(DARK, x, 80, r); p.oval(AMBER, x, 80, r * .55)
    for i, (x, y) in enumerate(((30, 14), (42, 7), (57, 4))): p.oval(WHITE, x, y, 6 + i * 2)
def duck(p, a, b):
    p.oval(a, 46, 66, 36, 24); p.poly(a, (70, 62), (96, 44), (84, 74)); p.oval(a, 32, 36, 20); p.poly(b, (14, 34), (-2, 42), (15, 46)); p.eyes(27, 27, 32); p.oval(b, 54, 64, 16, 10)
def castle(p, a, b):
    p.box(a, 20, 46, 80, 94); 
    for x in (12, 68): p.box(a, x, 28, x + 20, 94); p.poly(b, (x - 4, 29), (x + 10, 4), (x + 24, 29)); p.box(DARK, x + 7, 40, x + 13, 54, 3)
    for x in range(34, 66, 11): p.box(a, x, 38, x + 7, 48)
    p.oval(DARK, 50, 72, 10); p.box(DARK, 40, 72, 60, 94)
def whale(p, a, b):
    p.oval(a, 46, 60, 40, 25); p.poly(a, (78, 58), (98, 30), (84, 40), (74, 28), (70, 50)); p.oval(b, 42, 70, 30, 13); p.line(DARK, 2.5, (18, 54), (24, 57), (30, 54))
    p.line(SKY, 4, (44, 36), (44, 20), (34, 12)); p.line(SKY, 4, (44, 20), (54, 12))
def sub(p, a, b):
    p.box(a, 38, 22, 60, 48, 5); p.line(b, 5, (52, 24), (52, 8), (66, 8)); p.oval(a, 48, 60, 40, 22); p.box(b, 84, 44, 92, 76, 3)
    for x in (28, 48, 68): p.oval(WHITE, x, 60, 8); p.oval(SKY, x, 60, 5.5)
def moon(p, a, b):
    p.oval(a, 50, 50, 40); p.oval(b, 34, 36, 9); p.oval(b, 62, 62, 12); p.oval(b, 64, 30, 5); p.oval(b, 32, 68, 5); p.line(DARK, 2.5, (40, 47), (46, 49)); p.line(DARK, 2.5, (56, 47), (62, 45))
def teapot(p, a, b):
    p.arc(a, 8, 84, 54, 16, 250, 110); p.poly(a, (28, 56), (0, 30), (8, 28), (30, 44)); p.oval(a, 52, 58, 34, 27); p.oval(b, 52, 32, 22, 6); p.oval(b, 52, 24, 5); p.box(b, 34, 82, 70, 88, 2)
    for i in range(3): p.oval(b, 36 + i * 16, 58, 5)
def dice(p, a, b):
    p.poly(a, (50, 6), (90, 26), (50, 48), (10, 26)); p.poly(b, (10, 28), (49, 50), (49, 96), (10, 72)); p.poly(WHITE, (90, 28), (51, 50), (51, 96), (90, 72))
    p.oval(DARK, 50, 27, 6, 3.5)
    for x, y in ((22, 48), (38, 78)): p.oval(WHITE, x, y, 4, 5)
    for x, y in ((62, 58), (70, 66), (79, 76)): p.oval(DARK, x, y, 3.5, 5)
def door(p, a, b):
    p.box(b, 22, 4, 78, 98, 2); p.box(a, 28, 10, 72, 98); 
    for y in (18, 56): p.box(b, 35, y, 65, y + 30, 2)
    p.oval(AMBER, 67, 54, 3.5)
def stairs(p, a, b):
    for i in range(6): p.box(a if i % 2 else b, 8 + i * 14, 82 - i * 13, 22 + i * 14, 96)
    p.line(RED, 6, (12, 60), (78, 2)); p.poly(RED, (90, -8), (84, 14), (68, -4))
def octopus(p, a, b):
    for i in range(6):
        x = 14 + i * 14.4; p.line(a, 9, (50, 50), (x, 72), (x + (6 if i % 2 else -6), 92))
    p.oval(a, 50, 38, 30, 32); p.eyes(40, 60, 44, 5); p.line(DARK, 2.5, (45, 56), (50, 59), (55, 56)); p.oval(b, 36, 22, 5); p.oval(b, 62, 18, 4)
def lighthouse(p, a, b):
    p.poly(AMBER, (50, 24), (100, 4), (100, 44)); p.poly(AMBER, (50, 24), (0, 4), (0, 44)); p.poly(WHITE, (36, 34), (64, 34), (72, 90), (28, 90))
    for y in (44, 66): p.poly(a, (35 - (y - 34) * .14, y), (65 + (y - 34) * .14, y), (66 + (y - 34) * .16, y + 11), (34 - (y - 34) * .16, y + 11))
    p.box(DARK, 38, 14, 62, 34, 2); p.oval(WHITE, 50, 24, 7); p.poly(b, (34, 15), (50, 2), (66, 15)); p.oval(BLUE, 50, 96, 46, 9)
def pigeon(p, a, b):
    p.oval(a, 50, 62, 32, 22); p.poly(a, (74, 56), (100, 74), (74, 76)); p.oval(b, 28, 44, 13, 20); p.oval(a, 27, 26, 13); p.poly(AMBER, (15, 26), (4, 31), (15, 33)); p.eyes(24, 24, 24, 3)
    p.line(RED, 3, (44, 82), (44, 97)); p.line(RED, 3, (58, 82), (58, 97)); p.box(DARK, 14, 6, 40, 14, 1); p.box(DARK, 19, -10, 35, 8, 1)
def sock(p, a, b):
    p.poly(a, (30, 4), (62, 4), (62, 52), (30, 58)); p.oval(a, 47, 60, 19, 20); p.oval(a, 76, 74, 20, 15); p.poly(a, (45, 42), (62, 52), (78, 60), (74, 88), (46, 80)); p.box(b, 28, 2, 64, 16, 2)
    for y in (24, 36): p.box(b, 30, y, 62, y + 5)
    p.oval(b, 86, 76, 10, 12)
def golf(p, a, b):
    p.oval(a, 50, 96, 60, 34); p.line(WHITE, 3, (58, 78), (58, 14)); p.poly(RED, (58, 12), (88, 23), (58, 34)); p.oval(DARK, 58, 79, 10, 3.5); p.oval(WHITE, 24, 70, 7)
    for x, y in ((16, 14), (34, 30), (84, 52)): p.oval(WHITE, x, y, 2)
def snake(p, a, b):
    p.line(a, 14, (14, 86), (50, 88), (82, 78), (60, 62), (26, 56), (30, 36), (62, 34)); p.oval(a, 70, 30, 15, 12); p.eyes(68, 78, 26, 3); p.line(RED, 2.5, (84, 34), (95, 37))
    for x, y in ((30, 87), (58, 86), (72, 70), (44, 59), (28, 46)): p.oval(b, x, y, 4)
def coin(p, a, b):
    for i in range(5): p.oval(b, 30, 88 - i * 9, 22, 8); p.oval(a, 30, 85 - i * 9, 22, 8)
    p.oval(b, 70, 50, 27); p.oval(a, 70, 50, 22); p.line(b, 6, (70, 36), (70, 64))
def cloud(p, a, b):
    for x, y, r in ((26, 54, 18), (48, 42, 24), (72, 52, 20)): p.oval(a, x, y, r)
    p.box(a, 14, 50, 88, 70, 10)
    for x in (30, 50, 70): p.line(b, 4, (x, 78), (x - 6, 92))
def yeti(p, a, b):
    p.oval(a, 50, 58, 38, 42)
    for i in range(12): p.poly(a, (14 + i * 6, 88), (20 + i * 6, 100), (26 + i * 6, 88))
    p.oval(b, 50, 42, 22, 17); p.eyes(42, 58, 38, 4); p.box(DARK, 38, 48, 62, 56, 4)
    for x in (43, 53): p.box(WHITE, x, 48, x + 5, 52)
def dino(p, a, b):
    p.oval(a, 46, 62, 28, 20); p.line(a, 16, (64, 56), (76, 28)); p.oval(a, 80, 22, 16, 11); p.line(a, 11, (24, 64), (4, 80)); p.box(a, 30, 70, 40, 96, 3); p.box(a, 54, 70, 64, 96, 3); p.eyes(80, 80, 18, 3)
    for i in range(4): p.poly(b, (26 + i * 11, 48 - i * 2), (32 + i * 11, 34 - i * 2), (38 + i * 11, 46 - i * 2))
    for i in range(3): p.poly(WHITE, (82 + i * 4, 27), (84 + i * 4, 32), (86 + i * 4, 27))
def goo(p, a, b):
    p.box(WHITE, 26, 14, 74, 60, 5); p.box(b, 22, 6, 78, 18, 4); p.box(a, 30, 28, 70, 60)
    for x, y in ((24, 82), (42, 94), (60, 86), (78, 78)): p.line(a, 15, (x, 58), (x, y))
    p.box(a, 17, 50, 85, 68, 8); p.eyes(44, 58, 42, 4)
def top(p, a, b):
    p.box(b, 46, 4, 54, 34, 3); p.oval(a, 50, 44, 38, 14); p.poly(b, (12, 46), (88, 46), (54, 92), (46, 92)); p.poly(AMBER, (20, 56), (80, 56), (72, 66), (28, 66)); p.arc(WHITE, 3, 50, 88, 42, 20, 60); p.arc(WHITE, 3, 50, 88, 42, 120, 160)
def keys(p, a, b):
    p.box(a, 4, 30, 96, 84, 5)
    for i in range(7): p.box(WHITE, 9 + i * 12, 46, 19.5 + i * 12, 80, 1.5)
    for i in (0, 1, 3, 4, 5): p.box(DARK, 16.5 + i * 12, 46, 24 + i * 12, 65, 1)
    p.line(b, 3, (30, 24), (30, 6), (44, 2), (44, 20)); p.oval(b, 26, 24, 6, 4.5); p.oval(b, 40, 20, 6, 4.5)
def kite(p, a, b):
    p.poly(a, (56, 2), (56, 42), (28, 34)); p.poly(b, (56, 2), (84, 28), (56, 42)); p.poly(b, (28, 34), (56, 42), (44, 76)); p.poly(a, (84, 28), (56, 42), (44, 76)); p.line(WHITE, 2.5, (44, 76), (34, 84), (44, 92), (30, 99))
def bubble(p, a, b):
    for x, y, r in ((30, 60, 24), (66, 36, 28), (74, 78, 15), (28, 20, 12)): p.oval(a, x, y, r); p.oval(b, x, y, r * .86); p.oval(WHITE, x - r * .4, y - r * .4, r * .2)
def car(p, a, b):
    p.poly(a, (24, 48), (36, 28), (66, 28), (78, 48)); p.box(a, 6, 46, 94, 70, 8); p.poly(SKY, (32, 47), (40, 34), (49, 34), (49, 47)); p.poly(SKY, (53, 47), (53, 34), (63, 34), (71, 47)); p.box(b, 6, 55, 94, 60)
    for x in (26, 74): p.oval(DARK, x, 72, 12); p.oval(WHITE, x, 72, 5)
def volcano(p, a, b):
    p.poly(a, (36, 40), (64, 40), (96, 96), (4, 96)); p.poly(b, (36, 40), (64, 40), (72, 56), (60, 50), (52, 68), (42, 50), (30, 54))
    for x, y in ((50, 26), (34, 16), (68, 14), (50, 6)): p.oval(b, x, y, 6)
def lock(p, a, b):
    p.arc(b, 9, 50, 38, 24, 180, 360); p.box(b, 25.5, 36, 34.5, 52); p.box(b, 65.5, 36, 74.5, 52); p.box(a, 16, 48, 84, 96, 8); p.oval(DARK, 50, 66, 8); p.poly(DARK, (47, 68), (53, 68), (57, 86), (43, 86))
def cans(p, a, b):
    p.arc(WHITE, 2.5, 50, 10, 46, 30, 150)
    for x, t in ((2, a), (66, b)): p.box(t, x, 40, x + 32, 88, 3); p.box(WHITE, x, 52, x + 32, 74); p.oval(DARK, x + 16, 63, 6); p.box(CREAM, x, 38, x + 32, 44, 2)
def scope(p, a, b):
    p.line(b, 5, (50, 56), (28, 98)); p.line(b, 5, (50, 56), (72, 98)); p.line(b, 5, (50, 56), (50, 96)); p.line(a, 18, (26, 62), (60, 40)); p.line(b, 24, (66, 36), (84, 24))
    for x, y in ((16, 12), (40, 6), (92, 62)): p.oval(WHITE, x, y, 2.5)
def mayor(p, a, b):
    p.box(DARK, 32, 0, 68, 24, 2); p.box(DARK, 22, 22, 78, 28, 2); p.oval("#f0c8a0", 50, 42, 21); p.eyes(43, 57, 40, 3); p.line(BROWN, 5, (40, 50), (50, 47), (60, 50)); p.oval(a, 50, 90, 38, 30); p.line(AMBER, 7, (28, 72), (68, 98)); p.oval(AMBER, 44, 84, 7)
def lift(p, a, b):
    p.box(b, 14, 2, 86, 98, 3); p.box(a, 22, 20, 49, 98); p.box(a, 51, 20, 78, 98); p.box(DARK, 34, 6, 66, 16, 2); p.poly(AMBER, (42, 13), (50, 7), (58, 13)); p.oval(PINK, 50, 70, 16); p.eyes(45, 55, 67, 3)
def shush(p, a, b):
    p.oval("#f0c8a0", 50, 48, 38); p.eyes(36, 64, 40, 4); p.oval(RED, 50, 66, 8, 5); p.box("#e0b088", 45, 54, 55, 100, 5); p.poly(a, (12, 40), (20, 4), (80, 4), (88, 40), (70, 22), (30, 22))


def fit(text, name, size, wide):
    f = font(name, size)
    while f.getlength(text) > wide and size > 8:
        size -= 1
        f = font(name, size)
    return f


def lettered(d, x, y, text, name, size, wide, fill, edge=None, anchor="mm", thick=0.09):
    f = fit(text, name, size, wide)
    d.text((x, y), text, font=f, fill=fill, anchor=anchor, stroke_width=int(f.size * thick) if edge else 0, stroke_fill=edge)
    return f.size


def backdrop(d, w, h, a, b, kind, x=0.5, y=0.6):
    d.rectangle((0, 0, w, h), fill=a)
    if kind == "rays":
        for i in range(0, 24, 2):
            t = math.tau / 24
            d.polygon([(w * x, h * y)] + [(w * x + math.cos(i * t + e) * w * 2, h * y + math.sin(i * t + e) * w * 2) for e in (0, t)], fill=b)
    elif kind == "dots":
        n = w / 11
        for i in range(13):
            for j in range(int(h / n) + 2):
                cx, cy = (i + (j % 2) * .5) * n, j * n
                d.ellipse((cx - n * .2, cy - n * .2, cx + n * .2, cy + n * .2), fill=b)
    elif kind == "rings":
        for r in range(9, 0, -1):
            q = r * w * .11
            d.ellipse((w * x - q, h * y - q, w * x + q, h * y + q), fill=b if r % 2 else a)
    elif kind == "stripes":
        for i in range(-12, 16, 2):
            q = w / 10
            d.polygon([(i * q, 0), ((i + 1) * q, 0), ((i + 1) * q + h, h), (i * q + h, h)], fill=b)
    elif kind == "land":
        d.rectangle((0, h * .72, w, h), fill=b)
    elif kind == "night":
        dice_ = random.Random(3)
        for _ in range(70):
            cx, cy, r = dice_.random() * w, dice_.random() * h, w * .004 * (1 + dice_.random())
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=WHITE)
        d.ellipse((-w * .3, h * .82, w * 1.3, h * 1.6), fill=b)


# Title, small print, backdrop, its colors, icon, its colors, title color, edge color.
GAMES = [
    ("DON'T WAKE THE JANITOR", "Ages 6 to 106", "stripes", "#2c4a78", "#345689", door, (CORAL, BROWN), AMBER, DARK),
    ("ESCALATOR!", "It goes up. It goes down.", "rays", TEAL, "#2a9c96", stairs, (CREAM, CORAL), WHITE, PLUM),
    ("LOST SOCK", "The search continues", "dots", PINK, "#e48ab0", sock, (WHITE, BLUE), WHITE, PLUM),
    ("MERGER", "For 2 to 6 rivals", "rings", "#2e5a3a", "#386a46", coin, (AMBER, "#c08020"), AMBER, "#16301e"),
    ("PIGEON TYCOON", "Corner the crumb market", "rays", SKY, "#a8dce8", pigeon, ("#7c8494", "#5a9a8a"), WHITE, BLUE),
    ("WHOSE TURN IS IT?", "Nobody is sure", "stripes", AMBER, "#f4be60", dice, (RED, TEAL), PLUM, WHITE),
    ("HOTEL PANIC", "Every room is Room 9", "dots", "#7a2a3c", "#8a3a4c", castle, (CREAM, RED), AMBER, DARK),
    ("GUESS MY FLOOR", "Hint: it isn't that one", "rings", PLUM, "#5e2f59", lift, ("#c8ccd4", AMBER), CYAN, DARK),
    ("OCTOPUS TAG", "You are it. And it. And it.", "rings", "#1c6a88", "#24809f", octopus, (CORAL, WHITE), WHITE, "#0e3a4c"),
    ("THE QUIET GAME", "Still in progress", "stripes", "#d8d2c4", "#e2ddd0", shush, (BROWN, RED), "#8a8478", None),
    ("MOON GOLF", "One hole. Very far.", "night", "#1a1c40", "#b8b4c0", golf, ("#d8d4dc", WHITE), AMBER, DARK),
    ("TEAPOT TEMPEST", "Pour responsibly", "rays", "#5e78a8", "#6e88b8", teapot, (WHITE, PINK), WHITE, PLUM),
    ("SNAKES", "Ladders sold separately", "dots", "#6aa050", "#7ab060", snake, (AMBER, RED), WHITE, "#2a4a1e"),
    ("KEEPER OF THE LIGHT", "For 1 player", "night", "#142a4a", "#1c3c60", lighthouse, (RED, DARK), WHITE, "#0a1628"),
    ("LEMONADE DISPUTE", "A game of small claims", "rays", "#f0d050", "#f6dc70", mayor, (GREEN, AMBER), RED, WHITE),
    ("1000 PIECES OF SKY", "Actual pieces may vary", "land", SKY, "#9adae8", cloud, (WHITE, SKY), WHITE, BLUE),
]
TOYS = [
    ("ROBO-BUTLER", "He tidies. He judges.", "rays", RED, "#e45a50", robot, ("#c8ccd4", "#8a94a8"), AMBER, DARK),
    ("COMET CADET", "Helmet included. Space extra.", "night", "#201c50", PLUM, rocket, (WHITE, RED), CYAN, DARK),
    ("MY FIRST ELEVATOR", "Ding!", "stripes", CORAL, "#f0b498", lift, ("#d4d8e0", TEAL), PLUM, WHITE),
    ("TICKLE YETI", "He started it", "dots", "#5a9ac8", "#6caad4", yeti, (WHITE, SKY), WHITE, BLUE),
    ("DEEP BOB", "Dives when he feels like it", "rings", "#12607c", "#1a7490", sub, (AMBER, RED), WHITE, DARK),
    ("DINO DENTIST", "Say aah. Carefully.", "rays", GREEN, "#6cb872", dino, (AMBER, RED), WHITE, "#1e4a24"),
    ("GLOW GOO", "Do not name it", "rings", "#33204a", "#432c5e", goo, ("#a0e850", PINK), "#b8f070", DARK),
    ("GRAND TOP", "Balances for a living", "stripes", TEAL, "#2a9a94", top, (PINK, RED), AMBER, DARK),
    ("TINY GRAND", "88 keys, 80 missing", "dots", AMBER, "#f4be60", keys, (RED, PLUM), WHITE, PLUM),
    ("KITE NO. 9", "Eight got away", "land", SKY, GREEN, kite, (RED, AMBER), WHITE, BLUE),
    ("LITTLE MAYOR", "Cut ribbons. Dodge questions.", "rays", BLUE, "#4a6fc0", mayor, (DARK, RED), WHITE, DARK),
    ("BUBBLE BARON", "An empire of nothing", "dots", PINK, "#e080ac", bubble, (CYAN, "#c0f0ec"), WHITE, PLUM),
    ("SLEEPY WHALE", "Snores in real time", "rings", "#2a4a80", "#34588f", whale, (SKY, WHITE), WHITE, DARK),
    ("TIN RACER", "Goes until the wall", "stripes", AMBER, "#e8a030", car, (RED, WHITE), WHITE, RED),
    ("POCKET VOLCANO", "Not for pockets", "rays", "#38283c", "#483450", volcano, (BROWN, "#f07030"), AMBER, DARK),
    ("JUNIOR LOCKSMITH", "Ages 8 and out", "dots", "#4a7a70", "#588a80", lock, (AMBER, "#c8ccd4"), WHITE, DARK),
    ("CASTLE IN A BOX", "Moat not included", "land", CORAL, GREEN, castle, ("#c8c0d0", PLUM), WHITE, PLUM),
    ("TALKING CANS", "Batteries never needed", "rays", "#d8d0b8", "#e6dfca", cans, (RED, BLUE), RED, WHITE),
    ("STAR SCOPE", "See things that are over", "night", "#101a3a", "#2a3a5a", scope, (PINK, "#b0b8c8"), WHITE, DARK),
    ("ROLL-ALONG DUCK", "Follows. Only follows.", "rings", CYAN, "#78e8e0", duck, (AMBER, "#e07830"), WHITE, TEAL),
]


def game(w, h, spec):
    title, small, kind, a, b, icon, tints, ink, edge = spec
    pic = Image.new("RGB", (w * S, h * S))
    d = ImageDraw.Draw(pic)
    W, H = w * S, h * S
    front = int(H * .82)
    backdrop(d, W, front, a, b, kind, .5, .62)
    icon(Pen(pic, W * .27, front * .33, front * .56), *tints)
    lettered(d, W / 2, front * .17, title, "round", front * .24, W * .9, ink, edge)
    d.rectangle((0, front * .9, W, front), fill=a)
    lettered(d, W / 2, front * .95, small, "sign", front * .068, W * .9, "#8a8478" if ink == "#8a8478" else PLUM if a in (SKY, AMBER, "#f0d050") else WHITE)
    d.rectangle((0, front, W, H), fill=a)  # The side that shows in a stack.
    lettered(d, W * .06, (front + H) / 2, title, "round", (H - front) * .62, W * .7, ink, edge, "lm")
    icon(Pen(pic, W * .84, front + (H - front) * .1, (H - front) * .8), *tints)
    return pic.resize((w, h), Image.LANCZOS)


def toy(w, h, spec):
    title, small, kind, a, b, icon, tints, ink, edge = spec
    W, H = w * S, h * S
    pic = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(pic)
    backdrop(d, W, H, a, b, kind, .5, .6)
    icon(Pen(pic, W * .14, H * .32, W * .72), *tints)
    words = title.split(" ")
    if len(title) > 11 and len(words) > 1:
        cut = min(range(1, len(words)), key=lambda i: abs(len(" ".join(words[:i])) - len(" ".join(words[i:]))))
        for i, part in enumerate((" ".join(words[:cut]), " ".join(words[cut:]))):
            lettered(d, W / 2, H * (.09 + .12 * i), part, "round", H * .13, W * .88, ink, edge)
    else:
        lettered(d, W / 2, H * .14, title, "round", H * .17, W * .88, ink, edge)
    d.rectangle((0, H * .93, W, H), fill=DARK)
    lettered(d, W / 2, H * .965, small, "sign", H * .045, W * .9, WHITE)
    d.rectangle((0, 0, W - 1, H - 1), outline=a, width=S * 3)
    return pic.resize((w, h), Image.LANCZOS)


def candy_wrap(p, a, b):
    p.poly(b, (26, 50), (2, 28), (2, 72)); p.poly(b, (74, 50), (98, 28), (98, 72)); p.oval(a, 50, 50, 29); p.arc(b, 6, 50, 50, 20, 200, 330); p.arc(b, 6, 50, 50, 11, 20, 150)
def pop(p, a, b):
    p.line(WHITE, 5, (50, 60), (50, 120)); p.oval(a, 50, 36, 36)
    pts = [(50 + math.cos(t * .3) * t * .8, 36 + math.sin(t * .3) * t * .8) for t in range(1, 43)]
    p.line(b, 6, *pts)
def stopper(p, a, b):
    for r, c in ((44, a), (35, WHITE), (27, b), (19, AMBER), (11, WHITE), (5, RED)): p.oval(c, 50, 50, r)
def mint(p, a, b):
    for i in range(3): p.arc(b, 2.5, 50, 50, 34 + i * 8, 300, 60)
    for i in range(3): p.arc(b, 2.5, 50, 50, 34 + i * 8, 120, 240)
    p.oval(a, 50, 50, 24); p.oval(b, 50, 50, 9)
def taffy(p, a, b):
    p.line(a, 11, (12, 26), (30, 70), (50, 30), (70, 70), (88, 26)); p.line(b, 4, (12, 26), (30, 70), (50, 30), (70, 70), (88, 26))
    for x, y in ((12, 26), (50, 30), (88, 26), (30, 70), (70, 70)): p.oval("#b8bcc8", x, y, 5)
def spectrum(p, a, b):
    for i, c in enumerate((RED, "#f07830", AMBER, GREEN, TEAL, BLUE, PINK)): p.arc(c, 7, 50, 78, 74 - i * 8, 180, 360)
    p.oval(WHITE, 16, 82, 12); p.oval(WHITE, 84, 82, 12)


POSTERS = [
    (["TUMBLEWICK'S"], "Toys and games since Tuesday", "rays", AMBER, "#f6c058", top, (PINK, RED), PLUM, WHITE),
    (["THE WIND-UP", "DERBY"], "Six runners. One table. No oats.", "stripes", TEAL, "#2a9a94", duck, (AMBER, RED), WHITE, DARK),
    (["COMET CADET"], "New episodes when he gets back", "night", "#201c50", "#7a4a8a", rocket, (WHITE, RED), CYAN, DARK),
    (["PLEASE", "TOUCH"], "Everything. We insist.", "dots", CORAL, "#f0b8a0", bear, (BROWN, CREAM), WHITE, PLUM),
    (["ROBO-BUTLER"], "He has seen your room", "rays", RED, "#e45a50", robot, ("#c8ccd4", "#8a94a8"), AMBER, DARK),
    (["LOST CHILDREN"], "will be given a drum", "rings", SKY, "#a6dcea", lighthouse, (RED, PLUM), WHITE, BLUE),
    (["GUMPTION"], "Pick & mix, by the ounce", "rays", PINK, "#e684ae", pop, (WHITE, RED), WHITE, PLUM),
    (["SOUR", "TREMORS"], "Hold on to something", "stripes", "#a8c838", "#b8d850", volcano, ("#5a7a20", AMBER), WHITE, "#304a10"),
    (["EAT YOUR", "COLORS"], "A balanced rainbow", "land", CREAM, SKY, spectrum, (RED, BLUE), PINK, None),
    (["ECHO MINTS"], "mints    mints    mints", "rings", "#1f8a86", "#2a9a94", mint, (WHITE, "#a8f0e8"), WHITE, "#0e4a48"),
    (["THE LAST", "GOBSTOPPER"], "Begun 1961. Still going.", "night", PLUM, "#2a1228", stopper, (PINK, TEAL), AMBER, DARK),
    (["IT'S A PULL"], "Fresh taffy, eventually", "dots", CORAL, "#f0b8a0", taffy, (PINK, WHITE), PLUM, WHITE),
]


def poster(w, h, spec):
    lines, small, kind, a, b, icon, tints, ink, edge = spec
    W, H = w * S, h * S
    pic = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(pic)
    backdrop(d, W, H, a, b, kind, .5, .58)
    icon(Pen(pic, W * .15, H * .33, W * .7), *tints)
    for i, line in enumerate(lines):
        lettered(d, W / 2, H * (.13 if len(lines) == 1 else .09 + .115 * i), line, "round", H * .135, W * .88, ink, edge)
    d.rectangle((0, H * .885, W, H * .95), fill=PLUM if edge != PLUM else TEAL)
    lettered(d, W / 2, H * .917, small, "bold", H * .042, W * .88, CREAM)
    d.rectangle((0, 0, W - 1, H - 1), outline=CREAM, width=S * 7)
    return pic.resize((w, h), Image.LANCZOS)


def sheet(name, cells, across, w, h, paint, size=(1024, 1024)):
    pic = Image.new("RGB", size)
    for i, spec in enumerate(cells):
        pic.paste(paint(w, h, spec), (i % across * w, i // across * h))
    pic.save(OUT / f"{name}.webp", quality=88, method=6)


def confetti(size, ground, tints, count, seed, scale=1.0):
    """A pattern that repeats without a seam, in the manner of 1988."""
    dice_ = random.Random(seed)
    W = size * S
    pic = Image.new("RGB", (W, W), ground)
    spots = []
    while len(spots) < count:
        x, y = dice_.random(), dice_.random()
        if all(min(abs(x - a), 1 - abs(x - a)) ** 2 + min(abs(y - b), 1 - abs(y - b)) ** 2 > .62 / count for a, b in spots):
            spots.append((x, y))
    for i, (x, y) in enumerate(spots):
        c, turn, r = tints[i % len(tints)], dice_.random() * math.tau, .032 * scale * (.8 + .5 * dice_.random())
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                d = ImageDraw.Draw(pic)
                cx, cy, q = (x + ox) * W, (y + oy) * W, r * W
                at = lambda u, v: (cx + q * (u * math.cos(turn) - v * math.sin(turn)), cy + q * (u * math.sin(turn) + v * math.cos(turn)))
                kind = i % 5
                if kind == 0:
                    d.polygon([at(-1, .8), at(1, .8), at(0, -1)], fill=c)
                elif kind == 1:
                    d.ellipse((cx - q * .7, cy - q * .7, cx + q * .7, cy + q * .7), fill=c)
                elif kind == 2:
                    pts = [at(-1.8 + k * .9, .55 * (-1) ** k) for k in range(5)]
                    d.line(pts, fill=c, width=int(q * .36), joint="curve")
                elif kind == 3:
                    d.polygon([at(-1.3, -.25), at(1.3, -.25), at(1.3, .25), at(-1.3, .25)], fill=c)
                else:
                    d.arc((cx - q, cy - q, cx + q, cy + q), math.degrees(turn), math.degrees(turn) + 200, fill=c, width=int(q * .42))
    return pic.resize((size, size), Image.LANCZOS)


def checker(size, a, b, n=4):
    pic = Image.new("RGB", (size, size), a)
    d = ImageDraw.Draw(pic)
    q = size // n
    dice_ = random.Random(5)
    for i in range(n):
        for j in range(n):
            base = Image.new("RGB", (1, 1), a if (i + j) % 2 else b).getpixel((0, 0))
            k = 1 + dice_.uniform(-.025, .025)
            d.rectangle((i * q, j * q, i * q + q, j * q + q), fill=tuple(int(min(255, v * k)) for v in base))
            d.rectangle((i * q, j * q, i * q + q, j * q + q), outline=tuple(int(v * .86) for v in base))
    return pic


def stripes(size, a, b, thin):
    pic = Image.new("RGB", (size, size), a)
    d = ImageDraw.Draw(pic)
    q = size // 4
    for i in range(0, 4, 2):
        d.rectangle((i * q, 0, i * q + q, size), fill=b)
        d.rectangle((i * q + q + q // 2 - 3, 0, i * q + q + q // 2 + 3, size), fill=thin)
    return pic


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet("games", GAMES, 4, 256, 256, game)
    sheet("toys", TOYS, 5, 204, 256, toy)
    sheet("posters_toys", POSTERS[:6], 3, 341, 512, poster)
    sheet("posters_candy", POSTERS[6:], 3, 341, 512, poster)
    confetti(1024, "#ead9c0", [TEAL, PINK, AMBER, PLUM, CORAL, "#3a5fb0"], 46, 4).save(OUT / "floor_toys.webp", quality=86, method=6)
    confetti(512, "#1c7a78", ["#2a9490", "#17686a", "#3aa6a0"], 24, 9, 1.4).save(OUT / "wall_toys.webp", quality=86, method=6)
    checker(512, "#f3e2d2", "#dc8fa8").save(OUT / "floor_candy.webp", quality=90, method=6)
    stripes(512, "#f6e6d8", "#eba9ba", "#d86c9c").save(OUT / "wall_candy.webp", quality=90, method=6)
