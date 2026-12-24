#!/usr/bin/env python3
"""Draws the Merrow House's tarot cards, spirit board, magic lantern slides, sheet music and rugs.

  tools/assets/haunted_parlor.py [cards] [board] [slides] [sheets] [rugs]

Everything is drawn here from lines and shapes, for Skyrise. The pictures go to
art/textures/haunted_parlor/. The sheet music is engraved from the score in
tools/audio/haunted_parlor.py, so the notes on the strips are the ones they play.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/haunted_parlor"
PAPER, INK, PLUM, GOLD, SAGE, NIGHT, BLOOD, PALE = "#e6d8b6", "#1f1816", "#5d2543", "#a9822f", "#53684f", "#1f2a40", "#8a2f28", "#f4ecd6"
FINE = 3 # Everything is drawn this many times larger and then made smaller.
dice = random.Random(13)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size))


class Page:
    """A drawing in units of its own, `wide` across."""

    def __init__(self, width, height, wide, paper):
        self.k = width * FINE / wide
        self.size = (width, height)
        self.image = Image.new("RGB", (width * FINE, height * FINE), paper)
        self.pen = ImageDraw.Draw(self.image)

    def at(self, points):
        return [(x * self.k, y * self.k) for x, y in points]

    def poly(self, points, fill=None, line=INK, w=0.8):
        points = self.at(points)
        if fill:
            self.pen.polygon(points, fill=fill)
        if line:
            self.pen.line(points + points[:2], fill=line, width=max(1, round(w * self.k)), joint="curve")

    def line(self, points, w=0.8, color=INK):
        self.pen.line(self.at(points), fill=color, width=max(1, round(w * self.k)), joint="curve")
        r = w * self.k / 2
        for x, y in self.at([points[0], points[-1]]):
            self.pen.ellipse([x - r, y - r, x + r, y + r], fill=color)

    def oval(self, x, y, rx, ry=None, fill=None, line=INK, w=0.8, turn=0):
        self.poly([rot(rx * math.cos(a), (ry or rx) * math.sin(a), turn, x, y) for a in [math.tau * i / 48 for i in range(48)]], fill, line, w)

    def box(self, a, b, c, d, fill=None, line=INK, w=0.8):
        self.poly([(a, b), (c, b), (c, d), (a, d)], fill, line, w)

    def hatch(self, points, angle=45, gap=1.6, w=0.35, color=INK):
        """Fills an outline with an engraver's parallel lines."""
        mask, lines = Image.new("L", self.image.size), Image.new("L", self.image.size)
        ImageDraw.Draw(mask).polygon(self.at(points), fill=255)
        pen, reach = ImageDraw.Draw(lines), math.hypot(*self.image.size)
        c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        mx, my = self.image.size[0] / 2, self.image.size[1] / 2
        away = -reach / 2
        while away < reach / 2:
            pen.line([mx - s * away - c * reach, my + c * away - s * reach, mx - s * away + c * reach, my + c * away + s * reach], fill=255, width=max(1, round(w * self.k)))
            away += gap * self.k
        self.image.paste(color, mask=ImageChops.multiply(mask, lines))

    def text(self, words, x, y, size, name="serif_bold", color=INK, anchor="mm"):
        self.pen.text((x * self.k, y * self.k), words, fill=color, font=font(name, size * self.k), anchor=anchor)

    def done(self):
        return self.image.resize(self.size, Image.LANCZOS)


def rot(x, y, turn, ox=0.0, oy=0.0):
    a = math.radians(turn)
    return ox + x * math.cos(a) - y * math.sin(a), oy + x * math.sin(a) + y * math.cos(a)


def curve(*p, n=16):
    """A smooth line through points."""
    p = [p[0], *p, p[-1]]
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for i in range(n):
            t = i / n
            out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out + [p[-1]]


def mirror(points, x):
    return points + [(2 * x - a, b) for a, b in reversed(points)]


# --- Things many drawings share

def rays(c, x, y, near, far, count, color=GOLD, w=0.7, start=0.0):
    for i in range(count):
        a = math.tau * (i + start) / count
        r = far if i % 2 == 0 else (near + far) / 2
        c.line([(x + near * math.cos(a), y + near * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))], w, color)


def star(c, x, y, r, points=8, fill=GOLD, line=INK, thin=0.34, turn=-90):
    c.poly([rot((r if i % 2 == 0 else r * thin), 0, turn + 180 * i / points, x, y) for i in range(points * 2)], fill, line, 0.5)


def moth(c, x, y, s, wing=PALE, spot=PLUM, turn=0):
    r = lambda pts: [rot(a * s, b * s, turn, x, y) for a, b in pts]
    for k in (-1, 1):
        low = r([(k * a, b) for a, b in curve((0, 2), (6, 5), (9, 12), (5, 16), (1, 9))])
        up = r([(k * a, b) for a, b in curve((0, -3), (8, -10), (19, -11), (16, 0), (8, 5), (0, 4))])
        for wing_part in (low, up):
            c.poly(wing_part, wing, INK, 0.7)
            c.hatch(wing_part, 90 + k * 25, 1.5, 0.22)
        for a, b, q in ((11, -4, 2.6), (6, 9.5, 1.7)):
            px, py = rot(k * a * s, b * s, turn, x, y)
            c.oval(px, py, q * s, fill=spot, w=0.5)
            c.oval(px, py, q * s * 0.4, fill=PALE, line=None)
        c.line(r([(k * a, b) for a, b in curve((0.6, -6), (4, -12), (8, -13))]), 0.5)
    c.poly(r(curve((0, -7), (1.8, -4), (1.6, 6), (0, 12), (-1.6, 6), (-1.8, -4), (0, -7))), INK)


def lily(c, x, y, s, turn=0, fill=PALE):
    r = lambda pts: [rot(a * s, b * s, turn, x, y) for a, b in pts]
    c.line(r(curve((0, 0), (0.6, 14), (-0.6, 30))), 1.0 * s, SAGE)
    for k in (-1, 1):
        c.poly(r(curve((0, 14 + 3 * k), (k * 5, 10), (k * 9, 13), (k * 4, 17), (0, 20 + 3 * k))), SAGE, INK, 0.5)
        c.poly(r(curve((0, 2), (k * 4, -2), (k * 8, -10), (k * 12, -11), (k * 7, -2), (k * 2, 3), (0, 3))), fill, INK, 0.6)
    petal = r(curve((0, 3), (-4, -4), (0, -15), (4, -4), (0, 3)))
    c.poly(petal, fill, INK, 0.6)
    c.hatch(petal, turn + 90, 1.3, 0.2)
    for k in (-1, 0, 1):
        c.line(r([(0, 0), (k * 2, -8)]), 0.4, GOLD)


def person(c, x, y, h, kind="coat", cloth=INK, face=PALE, hat=None, turn=0):
    """A figure standing on y, h tall. Kinds: coat, skirt."""
    r = lambda pts: [rot(a * h, b * h, turn, x, y) for a, b in pts]
    if kind == "skirt":
        body = r(mirror(curve((-0.05, -0.8), (-0.11, -0.72), (-0.065, -0.56), (-0.14, -0.32), (-0.23, 0)), 0))
    else:
        body = r(mirror(curve((-0.05, -0.81), (-0.13, -0.75), (-0.1, -0.5), (-0.13, -0.18)), 0))
        for k in (-1, 1):
            c.poly(r([(k * 0.1, -0.2), (k * 0.015, -0.2), (k * 0.03, 0), (k * 0.12, 0)]), INK, INK, 0.3)
    c.poly(body, cloth, INK, 0.7)
    c.hatch(body, 78 + turn, 1.4, 0.28, PALE if cloth in (INK, NIGHT, PLUM) else INK)
    c.poly(r([(-0.03, -0.84), (0.03, -0.84), (0.035, -0.77), (-0.035, -0.77)]), face, INK, 0.5)
    hx, hy = rot(0, -0.9 * h, turn, x, y)
    c.oval(hx, hy, 0.06 * h, 0.078 * h, face, w=0.7, turn=turn)
    if hat == "top":
        c.poly(r([(-0.12, -0.94), (0.12, -0.94), (0.12, -0.96), (0.075, -0.965), (0.08, -1.14), (-0.08, -1.14), (-0.075, -0.965), (-0.12, -0.96)]), INK)
        c.line(r([(-0.075, -0.985), (0.075, -0.985)]), 0.02 * h, PLUM)
    elif hat == "bowler":
        c.poly(r(curve((-0.11, -0.94), (-0.075, -0.955), (-0.05, -1.04), (0.05, -1.04), (0.075, -0.955), (0.11, -0.94))), INK)
    elif hat == "bun":
        c.oval(*rot(0, -0.985 * h, turn, x, y), 0.075 * h, 0.042 * h, INK)
        c.oval(*rot(0, -1.03 * h, turn, x, y), 0.03 * h, fill=INK)
    elif hat == "cook":
        c.poly(r(curve((-0.07, -0.95), (-0.12, -1.04), (-0.05, -1.1), (0.02, -1.11), (0.11, -1.05), (0.07, -0.95))), PALE, INK, 0.6)


def moon(c, x, y, r, face=True, fill=PALE):
    pts = [rot(r, 0, a, x, y) for a in range(60, 301, 8)] + [(x + r * 0.42 + rot(r * 0.88, 0, a)[0], y + rot(r * 0.88, 0, a)[1]) for a in range(262, 97, -8)]
    c.poly(pts, fill, INK, 0.7)
    c.hatch(pts, 30, 1.7, 0.22)
    if face:
        c.line(curve((x - r * 0.62, y - r * 0.12), (x - r * 0.5, y - r * 0.22), (x - r * 0.38, y - r * 0.12)), 0.6)
        c.line(curve((x - r * 0.66, y + r * 0.34), (x - r * 0.52, y + r * 0.42), (x - r * 0.36, y + r * 0.36)), 0.6)


def house(c, x, y, s, wall=PLUM, lit=GOLD):
    c.box(x - 14 * s, y - 20 * s, x + 14 * s, y, wall)
    c.hatch([(x - 14 * s, y - 20 * s), (x + 14 * s, y - 20 * s), (x + 14 * s, y), (x - 14 * s, y)], 0, 1.5, 0.25, PALE)
    c.poly([(x - 17 * s, y - 20 * s), (x - 11 * s, y - 32 * s), (x + 11 * s, y - 32 * s), (x + 17 * s, y - 20 * s)], INK)
    c.box(x + 5 * s, y - 38 * s, x + 9 * s, y - 31 * s, wall)
    c.poly([(x - 5 * s, y - 24 * s), (x, y - 33 * s), (x + 5 * s, y - 24 * s)], wall)
    c.oval(x, y - 27 * s, 1.6 * s, fill=lit)
    for a in (-9, 9):
        c.box(x + (a - 2.4) * s, y - 16 * s, x + (a + 2.4) * s, y - 8 * s, lit)
        c.line([(x + a * s, y - 16 * s), (x + a * s, y - 8 * s)], 0.5)
    c.box(x - 3 * s, y - 11 * s, x + 3 * s, y, INK, PALE, 0.5)


def candle(c, x, y, h, lit=True, wax=PALE):
    c.box(x - 1.8, y - h, x + 1.8, y, wax)
    if lit:
        c.poly(curve((x, y - h - 9), (x + 2.2, y - h - 4), (x, y - h - 1), (x - 2.2, y - h - 4), (x, y - h - 9)), GOLD, INK, 0.5)


def ground(c, y, mat=SAGE):
    c.box(10, y, 90, 150, mat, None)
    c.hatch([(10, y), (90, y), (90, 150), (10, 150)], 4, 1.9, 0.3)
    c.line([(10, y), (90, y)], 0.8)


def sky(c, mat, low=150):
    c.box(10, 22, 90, low, mat, None)


def curtain(c, mat=PLUM):
    for k in (-1, 1):
        x = 50 + 40 * k
        fold = [(x, 22), (x - 30 * k, 22)] + curve((x - 30 * k, 22), (x - 20 * k, 55), (x - 7 * k, 78), (x - 13 * k, 150)) + [(x, 150)]
        c.poly(fold, mat, INK, 0.8)
        c.hatch(fold, 90 + 9 * k, 2.6, 0.5)
        c.line([(x, 80), (x - 9 * k, 76)], 2.2, GOLD)


# --- The cards. Each has 80 by 128 units to fill, from (10, 22) to (90, 150).

def lodger(c):
    sky(c, "#c9b98f"); ground(c, 128)
    c.box(52, 40, 84, 128, PLUM); c.box(56, 45, 80, 128, NIGHT); star(c, 68, 58, 4, 4); star(c, 74, 70, 2, 4); star(c, 62, 74, 2, 4)
    c.poly([(48, 128), (88, 128), (90, 134), (46, 134)], "#8d7a58")
    person(c, 34, 136, 66, "skirt", SAGE, hat="bun", turn=4)
    c.line([(42, 90), (48, 102)], 1.6); c.box(42, 102, 57, 113, "#8a5a34"); c.line([(46, 102), (47, 98), (52, 98), (53, 102)], 0.9)
    c.poly([(20, 92), (32, 86), (35, 92), (23, 98)], PALE); [c.line([(22 + i, 94 - i * 0.5 + j * 1.4), (32 + i * 0.3, 89 - i * 0.5 + j * 1.4)], 0.25) for i in (0, 1) for j in range(3)]


def medium(c):
    sky(c, "#cdbf98"); curtain(c); c.oval(50, 40, 9, fill=GOLD, w=0.6); rays(c, 50, 40, 10, 17, 24)
    person(c, 50, 118, 62, "skirt", INK, hat="bun")
    c.line([(43, 74), (33, 82), (31, 96)], 2.6); c.line([(57, 74), (67, 82), (69, 96)], 2.6)
    top = [(16, 104), (84, 104), (78, 112), (22, 112)]
    c.poly(top, "#6b4327"); c.box(26, 112, 74, 150, PLUM); c.hatch([(26, 112), (74, 112), (74, 150), (26, 150)], 90, 2.4, 0.5)
    c.poly(curve((50, 98), (57, 103), (50, 110), (43, 103), (50, 98)), PALE); c.oval(50, 103, 1.7, fill=INK)
    candle(c, 24, 104, 10); candle(c, 76, 104, 10)
    c.poly([(60, 150), (72, 150), (72, 146), (66, 145), (64, 138), (60, 138)], INK, PALE, 0.5)


def widow(c):
    sky(c, NIGHT); ground(c, 134, "#6c6a5c")
    for x, mat, letter in ((22, INK, "M"), (78, PALE, "M")):
        c.box(x - 6, 40, x + 6, 134, mat); c.box(x - 8, 35, x + 8, 41, GOLD); c.box(x - 8, 130, x + 8, 137, GOLD); c.text(letter, x, 80, 9, "deco", PALE if mat == INK else INK)
    person(c, 50, 142, 84, "skirt", "#2b2230", hat="bun")
    veil = mirror(curve((50, 54), (41, 60), (36, 84), (33, 112)), 50)
    c.hatch(veil, 45, 1.3, 0.25, PALE); c.hatch(veil, -45, 1.3, 0.25, PALE); c.line(veil[: len(veil) // 2], 0.6, PALE); c.line(veil[len(veil) // 2:], 0.6, PALE)
    moon(c, 50, 38, 7); lily(c, 50, 100, 0.8)


def cook(c):
    sky(c, "#d8b476"); ground(c, 132, "#7b5a3c")
    c.box(14, 46, 86, 49, "#6b4327")
    for i, x in enumerate((22, 34, 66, 78)): c.line([(x, 49), (x, 54)], 0.6); c.oval(x, 59, 5, 5.5, ("#a86a3a", "#8d8a80")[i % 2]); c.hatch([(x - 5, 54), (x + 5, 54), (x + 5, 64), (x - 5, 64)], 50, 1.4, 0.2)
    person(c, 50, 142, 78, "skirt", "#7d3f4a", hat="cook"); c.poly(mirror(curve((44, 92), (40, 112), (38, 138)), 50), PALE, INK, 0.6)
    c.line([(56, 84), (68, 94)], 2.4); c.line([(68, 74), (69, 112)], 1.2); c.poly(curve((60, 108), (62, 124), (69, 128), (76, 124), (78, 108)) + [(60, 108)], INK); c.line([(60, 108), (78, 108)], 1.4, GOLD)
    for x in (64, 69, 74): c.line(curve((x, 104), (x + 2, 98), (x - 2, 92), (x, 86)), 0.6, PALE)


def landlady(c):
    sky(c, "#b9a878"); ground(c, 136, PLUM)
    c.poly([(26, 136), (26, 50), (34, 42), (50, 36), (66, 42), (74, 50), (74, 136)], "#6b4327"); c.poly([(31, 100), (31, 53), (50, 42), (69, 53), (69, 100)], PLUM); c.hatch([(31, 100), (31, 53), (50, 42), (69, 53), (69, 100)], 45, 3, 0.4); c.hatch([(31, 100), (31, 53), (50, 42), (69, 53), (69, 100)], -45, 3, 0.4)
    person(c, 50, 140, 76, "skirt", INK, hat="bun")
    for x in (24, 68): c.box(x, 98, x + 8, 136, "#8a5a34")
    c.line([(43, 86), (31, 97)], 2.6); c.line([(57, 86), (68, 90)], 2.6)
    c.oval(70, 76, 5, w=1.8, line=GOLD); c.line([(70, 81), (70, 102)], 2, GOLD); c.line([(70, 100), (76, 100)], 2, GOLD); c.line([(70, 95), (75, 95)], 2, GOLD)


def undertaker(c):
    sky(c, "#aeb39a"); ground(c, 126)
    c.poly([(58, 60), (68, 54), (80, 60), (84, 122), (62, 122)], "#6b4327"); c.poly([(61, 62), (68, 58), (77, 62), (80, 118), (65, 118)], None, GOLD, 0.6); c.oval(70, 78, 2.2, fill=GOLD)
    person(c, 36, 142, 84, "coat", INK, hat="top")
    c.poly([(33, 76), (36, 92), (39, 76)], PALE); c.poly([(35, 78), (36, 88), (37, 78)], PLUM, None)
    c.line([(28, 84), (24, 100), (31, 108)], 2.8); c.line([(44, 84), (53, 92), (62, 88)], 2.8)
    tape = curve((62, 88), (60, 104), (48, 112), (31, 108)); c.line(tape, 2.2, GOLD); [c.line([p, (p[0], p[1] + 1.2)], 0.4) for p in tape[::4]]


def candles(c):
    sky(c, NIGHT); ground(c, 120, "#6b4327")
    for x, lean in ((38, 6), (62, -6)):
        c.poly([rot(a, b, lean, x, 120) for a, b in ((-4.5, 0), (4.5, 0), (4.5, -46), (-4.5, -42))], PALE); c.hatch([rot(a, b, lean, x, 120) for a, b in ((0, 0), (4.5, 0), (4.5, -46), (0, -44))], 90, 1.3, 0.25)
        c.oval(x, 121, 11, 3, GOLD)
    c.poly(curve((50, 42), (58, 56), (55, 68), (50, 73), (45, 68), (42, 56), (50, 42)), GOLD); c.poly(curve((50, 54), (53, 62), (50, 70), (47, 62), (50, 54)), PALE, None)
    rays(c, 50, 58, 17, 30, 28, GOLD, 0.5); moth(c, 26, 48, 0.55, turn=30); moth(c, 74, 48, 0.55, turn=-30)
    c.line(curve((40, 121), (46, 132), (54, 132), (60, 121)), 1.2, BLOOD); c.poly(curve((50, 130), (56, 126), (57, 131), (50, 138), (43, 131), (44, 126), (50, 130)), BLOOD)


def hearse(c):
    sky(c, "#9da394"); ground(c, 122, "#6c6a5c"); moon(c, 74, 38, 8)
    c.box(24, 62, 68, 98, INK); c.box(29, 68, 63, 92, "#8fa3a0"); c.poly([(33, 90), (36, 82), (56, 82), (59, 90)], "#6b4327"); c.line([(46, 68), (46, 92)], 0.7)
    c.poly([(20, 62), (24, 56), (68, 56), (72, 62)], INK)
    for x in (26, 38, 54, 66): c.line([(x, 56), (x, 52)], 0.9); c.poly(curve((x, 41), (x + 4, 48), (x, 53), (x - 4, 48), (x, 41)), INK)
    c.poly([(68, 98), (68, 84), (80, 84), (80, 98)], INK); person(c, 76, 88, 34, "coat", INK, hat="top")
    for x in (32, 64):
        c.oval(x, 112, 13, line=INK, w=1.8); c.oval(x, 112, 2.6, fill=GOLD); [c.line([(x, 112), rot(12, 0, a, x, 112)], 0.7) for a in range(0, 360, 30)]
    c.line([(80, 98), (90, 104)], 1.4); c.line(curve((10, 128), (40, 131), (90, 127)), 0.7); c.line(curve((10, 134), (50, 138), (90, 133)), 0.7)


def cat(c):
    sky(c, "#caa24f"); ground(c, 124, INK)
    for r in (34, 30): c.oval(50, 74, r, fill=PALE if r == 34 else "#e2c67e", w=0.6)
    c.poly(curve((38, 126), (32, 104), (38, 86), (40, 74), (38, 58), (43, 63), (50, 64), (57, 63), (62, 58), (60, 74), (62, 86), (68, 104), (62, 126)) + [(38, 126)], INK)
    c.line(curve((64, 122), (80, 124), (82, 108), (76, 102)), 4)
    for x in (45, 55): c.oval(x, 71, 2.8, 2.2, GOLD); c.line([(x, 69.4), (x, 72.6)], 0.8)
    c.poly([(48.6, 76), (51.4, 76), (50, 78)], BLOOD)
    for k in (-1, 1): [c.line([(50 + 3 * k, 77), (50 + 17 * k, 74 + 3 * j)], 0.3, PALE) for j in range(3)]
    c.line(curve((41, 84), (50, 88), (59, 84)), 1.6, PLUM); c.oval(50, 89, 1.8, fill=GOLD); c.box(34, 128, 66, 146, "#8a5a34", PALE, 0.4); c.text("NO", 50, 137, 9, "deco", PALE)


def lamplighter(c):
    sky(c, NIGHT); ground(c, 132, "#58584e")
    for x, y in ((22, 34), (36, 28), (62, 30), (80, 50), (18, 62)): star(c, x, y, 1.8, 4, PALE, None)
    c.box(70, 66, 73, 132, INK); c.poly([(64, 66), (66, 48), (77, 48), (79, 66)], GOLD); c.poly([(63, 48), (71.5, 40), (80, 48)], INK); rays(c, 71.5, 57, 10, 18, 20, GOLD, 0.5)
    person(c, 38, 142, 74, "coat", SAGE, hat="bowler", turn=3); c.line([(46, 88), (56, 84)], 2.6); c.line([(44, 120), (66, 58)], 1.0, "#c9b98f"); c.oval(66, 57, 1.6, fill=BLOOD)


def elevator(c):
    sky(c, "#b9a878"); c.box(18, 72, 82, 150, "#6b4327"); c.box(24, 78, 76, 150, INK); c.poly([(42, 78), (58, 78), (58, 150), (42, 150)], GOLD); c.hatch([(42, 78), (58, 78), (58, 150), (42, 150)], 90, 3, 0.4)
    for a, b in ((24, 42), (58, 76)): c.box(a, 78, b, 150, "#8d7a58"); c.line([((a + b) / 2, 96), ((a + b) / 2, 134)], 0.8); star(c, (a + b) / 2, 88, 4, 6)
    c.poly([(50 + 32 * math.cos(math.radians(t)), 68 + 32 * math.sin(math.radians(t))) for t in range(180, 361, 6)], PALE)
    for i, word in enumerate(("0", "13", "65", "66", "67", "68", "?")):
        a = math.radians(192 + i * 26); c.text(word, 50 + 25 * math.cos(a), 68 + 25 * math.sin(a), 5.6, "deco", BLOOD if word == "?" else INK)
    c.line([(50, 67), (50 + 20 * math.cos(math.radians(322)), 67 + 20 * math.sin(math.radians(322)))], 1.8, PLUM); c.oval(50, 67, 3, fill=GOLD)
    person(c, 50, 146, 44, "skirt", NIGHT, hat="bun")


def bill(c):
    sky(c, "#c2b48e"); ground(c, 138, "#6b4327")
    c.box(48.6, 44, 51.4, 134, GOLD); c.oval(50, 41, 3.4, fill=GOLD); c.poly([(38, 138), (62, 138), (56, 130), (44, 130)], GOLD)
    c.line([(20, 62), (80, 50)], 2.4, GOLD)
    for x, y in ((20, 62), (80, 50)):
        c.line([(x, y), (x - 9, y + 26)], 0.5); c.line([(x, y), (x + 9, y + 26)], 0.5); c.poly(curve((x - 11, y + 26), (x - 6, y + 33), (x + 6, y + 33), (x + 11, y + 26)) + [(x - 11, y + 26)], GOLD)
    c.poly(curve((20, 87), (28, 78), (26, 74), (20, 77), (14, 74), (12, 78), (20, 87)), BLOOD)
    c.box(73, 58, 87, 76, PALE); [c.line([(75, 61 + 3 * i), (85 - (i % 3) * 2, 61 + 3 * i)], 0.4) for i in range(5)]
    c.poly([(32, 100), (68, 97), (69, 126), (33, 129)], PALE); c.text("TO ONE LIFE,", 50.5, 107, 4.4); c.text("USED", 50.5, 113, 4.4); c.text("PAID", 53, 121, 7, "bold", BLOOD)


def hanged_coat(c):
    sky(c, "#a8a07e"); c.box(10, 30, 90, 37, "#6b4327"); c.line(curve((50, 37), (50, 44), (55, 46), (54, 51), (49, 51)), 1.6, GOLD)
    coat = mirror(curve((50, 122), (44, 124), (32, 118), (27, 90), (26, 66), (36, 52)), 50)
    c.poly(coat, PLUM); c.hatch(coat, 84, 1.8, 0.35)
    for k in (-1, 1): c.poly([(50 + a * k, b) for a, b in ((18, 114), (25, 110), (33, 140), (26, 143))], PLUM); c.poly([(50 + a * k, b) for a, b in ((0, 100), (6, 122), (0, 124))], "#3c1830")
    [c.oval(50, 62 + 9 * i, 1.4, fill=GOLD, w=0.4) for i in range(4)]
    c.poly([(40, 141), (60, 141), (58, 131), (42, 131)], INK); c.box(35, 141, 65, 144, INK); c.oval(26, 145, 4, 2, PALE); c.oval(74, 145, 4, 2, PALE)


def moth_card(c):
    sky(c, "#2a2233"); lily(c, 50, 112, 1.35); lily(c, 28, 124, 0.9, -14); lily(c, 72, 124, 0.9, 14)
    c.oval(50, 62, 33, fill="#d9c58e"); rays(c, 50, 62, 34, 40, 40, GOLD, 0.5); moth(c, 50, 61, 1.45)
    c.oval(50, 48.5, 3.4, 4, PALE, w=0.5); [c.oval(50 + 1.4 * k, 48.4, 0.9, fill=INK, line=None) for k in (-1, 1)]; [c.line([(49 + i, 50.8), (49 + i, 52)], 0.3) for i in range(3)]


def tonic(c):
    sky(c, "#c9b98f"); ground(c, 130, "#6b4327")
    bottle = [(-7, 0), (-7, -24), (-2.6, -31), (-2.6, -40), (2.6, -40), (2.6, -31), (7, -24), (7, 0)]
    for x, y, turn, mat, word in ((28, 84, 58, SAGE, "BEFORE"), (70, 134, 0, PLUM, "AFTER")):
        pts = [rot(a * 1.15, b * 1.15, turn, x, y) for a, b in bottle]; c.poly(pts, mat); c.hatch(pts, turn + 90, 1.8, 0.3)
        c.poly([rot(a * 1.15, b * 1.15, turn, x, y) for a, b in ((-6, -5), (6, -5), (6, -19), (-6, -19))], PALE, INK, 0.5); tx, ty = rot(0, -13.8, turn, x, y)
        if not turn: c.text(word, tx, ty, 3.3)
    c.line(curve((67, 60), (71, 68), (70.5, 78), (70, 90)), 2.2, "#d9b25a"); rays(c, 70, 84, 5, 9, 10, PALE, 0.4)
    c.text("SHAKE WELL.", 50, 38, 6.4, "deco"); c.text("DO NOT WONDER.", 50, 46, 6.4, "deco"); person(c, 30, 140, 40, "coat", INK, hat="bowler")


def developer(c):
    sky(c, "#7d2f28"); ground(c, 126, INK)
    for x, w, h in ((14, 10, 58), (25, 9, 74), (66, 10, 80), (78, 10, 62)): c.box(x, 126 - h, x + w, 126, NIGHT, PALE, 0.4); [c.box(x + 2 + 3.4 * i, 130 - h + 7 * j, x + 3.6 + 3.4 * i, 133 - h + 7 * j, GOLD, None) for i in range(2) for j in range(int(h / 8))]
    person(c, 50, 142, 92, "coat", INK, hat="bowler"); [c.poly([(50 + a * k, b) for a, b in ((3, 47), (9, 45), (8, 38), (5.5, 43))], BLOOD) for k in (-1, 1)]
    c.line([(42, 78), (32, 92)], 3); c.line([(58, 78), (68, 90)], 3); c.poly([(58, 94), (80, 84), (83, 90), (61, 100)], "#b9d0dc"); c.oval(81.5, 87, 1.4, 3.4, PALE, turn=-24)
    house(c, 26, 104, 0.42); c.line(curve((46, 82), (50, 88), (54, 82)), 1, GOLD); c.line(curve((57, 138), (70, 146), (78, 138)), 1.2, BLOOD); c.poly([(76, 139), (81, 132), (82, 140)], BLOOD)


def tower(c):
    sky(c, NIGHT); ground(c, 138, "#58584e")
    c.box(24, 30, 76, 138, "#8f8b7c"); c.hatch([(24, 30), (76, 30), (76, 138), (24, 138)], 90, 4, 0.4)
    for j in range(9):
        for i in range(6): c.box(27.4 + 8 * i, 34 + 11.5 * j, 31.6 + 8 * i, 41 + 11.5 * j, GOLD if (i * 5 + j * 3) % 7 == 0 else INK, None)
    c.box(30, 72, 70, 116, INK); house(c, 50, 116, 1.12)
    bolt = [(80, 24), (70, 50), (76, 50), (64, 74), (84, 44), (77, 44), (86, 24)]; c.poly(bolt, GOLD)
    person(c, 16, 142, 26, "coat", INK, hat="bowler", turn=-30); person(c, 86, 142, 26, "coat", INK, hat="bowler", turn=24)


def star_card(c):
    sky(c, "#1b2a48"); star(c, 50, 54, 22, 8); star(c, 50, 54, 9, 8, PALE)
    for x, y in ((20, 32), (80, 32), (17, 60), (83, 62), (26, 82), (74, 82), (50, 90)): star(c, x, y, 4, 6, PALE)
    c.box(28, 98, 72, 150, "#6b4327"); c.box(32, 102, 68, 150, "#30466e"); c.line([(50, 102), (50, 150)], 1.2); c.line([(32, 126), (68, 126)], 1.2)
    person(c, 41, 150, 34, "skirt", INK, hat="bun"); candle(c, 60, 150, 9); [star(c, x, y, 1.3, 4, PALE, None) for x, y in ((37, 108), (57, 112), (63, 118))]


def moon_card(c):
    sky(c, "#26324c"); moon(c, 55, 52, 22); ground(c, 122, INK); house(c, 50, 124, 0.8, INK)
    for x, k in ((22, 1), (80, -1)):
        c.poly([(x + a * k, 140 - b) for a, b in curve((-7, 0), (-7, 12), (-2, 18), (2, 27), (5, 23), (8, 21), (4, 17), (4, 0))] + [(x - 7 * k, 140)], "#7c7868"); c.poly([(x + a * k, 140 - b) for a, b in ((0, 23), (-1, 29), (3, 26))], "#7c7868")
    for x, y in ((24, 78), (38, 88), (66, 86), (78, 76)): c.poly(curve((x, y), (x + 2, y + 5), (x, y + 7), (x - 2, y + 5), (x, y)), GOLD, INK, 0.4)


def electric(c):
    sky(c, "#d9b25a"); c.oval(50, 66, 23, fill=PALE); rays(c, 50, 66, 26, 42, 32, BLOOD, 0.9)
    c.poly([(41, 86), (59, 86), (57, 102), (43, 102)], "#8d8a80"); [c.line([(42, 89 + 3.6 * i), (58, 91 + 3.6 * i)], 0.7) for i in range(4)]
    c.line([(45, 86), (43, 70)], 0.7); c.line([(55, 86), (57, 70)], 0.7); c.line([(43 + 1.75 * i, 70 - 5 * (i % 2)) for i in range(9)], 0.8, BLOOD)
    [c.oval(50 + 8 * k, 56, 1.4, fill=INK) for k in (-1, 1)]; c.line(curve((44, 78), (50, 81), (56, 78)), 0.8)
    ground(c, 128, SAGE)
    for x in (24, 40, 60, 76): lily(c, x, 116, 0.75, (x - 50) * 0.4)


def dinner_bell(c):
    sky(c, "#a9a27f"); ground(c, 120, SAGE); c.line([(18, 28), (82, 28)], 3, "#6b4327"); c.line([(50, 28), (50, 36)], 1.6)
    bell = mirror(curve((50, 34), (42, 38), (39, 58), (30, 72)), 50); c.poly(bell, GOLD); c.hatch(bell, 80, 1.8, 0.3); c.oval(50, 75, 4, fill=INK); c.line([(50, 78), (50, 100)], 0.8)
    [c.line([rot(26 + 5 * j, 0, a + (180 if k < 0 else 0), 50, 58) for a in range(-22, 23, 6)], 0.6) for j in range(3) for k in (-1, 1)]
    for x, h in ((24, 26), (50, 30), (76, 26)):
        c.poly([(x - 11, 140), (x - 11, 126), (x + 11, 126), (x + 11, 140)], INK); person(c, x, 138, h, "coat" if x != 50 else "skirt", PALE, hat="top" if x == 24 else "bun"); c.box(x - 11, 134, x + 11, 146, "#6b4327")
        c.line([(x - 3, 134 - h * 0.62), (x - 9, 134 - h)], 1.2)


def house_card(c):
    sky(c, "#30304a"); c.oval(50, 86, 37, 52, "#c9b98f", w=0.8)
    for i in range(34):
        a = math.tau * i / 34; x, y = 50 + 37 * math.cos(a), 86 + 52 * math.sin(a); c.poly([rot(p, q, math.degrees(a) + 60, x, y) for p, q in curve((-5, 0), (0, 2.4), (5, 0), (0, -2.4), (-5, 0), n=6)], SAGE, INK, 0.4)
    house(c, 50, 118, 1.3); c.line([(24, 118), (76, 118)], 1)
    for i in range(7): candle(c, 32 + 6 * i, 130 + 3 * math.sin(i / 6 * math.pi), 6)
    moth(c, 50, 54, 0.6); star(c, 19, 32, 5, 6); star(c, 81, 32, 5, 6); star(c, 19, 141, 5, 6); star(c, 81, 141, 5, 6)


CARDS = [("0", "THE LODGER", lodger), ("I", "THE MEDIUM", medium), ("II", "THE WIDOW", widow), ("III", "THE COOK", cook), ("IV", "THE LANDLADY", landlady),
    ("V", "THE UNDERTAKER", undertaker), ("VI", "THE CANDLES", candles), ("VII", "THE HEARSE", hearse), ("VIII", "THE CAT", cat), ("IX", "THE LAMPLIGHTER", lamplighter),
    ("X", "THE ELEVATOR", elevator), ("XI", "THE BILL", bill), ("XII", "THE HANGED COAT", hanged_coat), ("XIII", "THE MOTH", moth_card), ("XIV", "THE TONIC", tonic),
    ("XV", "THE DEVELOPER", developer), ("XVI", "THE TOWER", tower), ("XVII", "THE STAR", star_card), ("XVIII", "THE MOON", moon_card),
    ("XIX", "THE ELECTRIC LIGHT", electric), ("XX", "THE DINNER BELL", dinner_bell), ("XXI", "THE HOUSE", house_card)]


def aged(image, strength=10):
    """A little grain and yellowing toward the edges."""
    grain = Image.effect_noise(image.size, strength).convert("L")
    spots = Image.effect_noise((max(image.size[0] // 24, 2), max(image.size[1] // 24, 2)), 60).resize(image.size, Image.BICUBIC).convert("L")
    image = ImageChops.multiply(image, Image.merge("RGB", [grain.point(lambda v: min(255, 236 + (v - 128) // 2))] * 3))
    return ImageChops.multiply(image, Image.merge("RGB", [spots.point(lambda v, k=k: min(255, 250 - k + (v - 128) // 12)) for k in (0, 4, 12)]))


def cards():
    wide, tall, across = 256, 448, 6
    sheet = Image.new("RGB", (wide * across, tall * 4), PAPER)
    for i in range(24):
        c = Page(wide, tall, 100, PAPER)
        if i < 22:
            number, name, draw = CARDS[i]
            draw(c)
            c.box(0, 0, 100, 22, PAPER, None); c.box(0, 150, 100, 176, PAPER, None); c.box(0, 0, 10, 175, PAPER, None); c.box(90, 0, 101, 175, PAPER, None)
            c.box(10, 22, 90, 150, None, INK, 1.2); c.box(5, 5, 95, 170, None, INK, 0.9); c.box(6.8, 6.8, 93.2, 168.2, None, PLUM, 0.4)
            c.text(number, 50, 14.4, 8.5); c.text(name, 50, 159.5, min(8.6, 104 / len(name)), "deco")
            for x in (13, 87):
                star(c, x, 14, 3, 4, PLUM); star(c, x, 159.5, 2.6, 4, PLUM) if len(name) < 13 else None
        else: # The back: moths in a lattice.
            c.box(0, 0, 101, 176, "#3a1a30", None)
            for k in range(-20, 24):
                c.line([(k * 12, 0), (k * 12 + 175, 175)], 0.4, GOLD); c.line([(k * 12, 0), (k * 12 - 175, 175)], 0.4, GOLD)
            for j in range(15):
                for k in range(9): star(c, k * 12 + 6 * (j % 2), j * 12 + 6, 1.4, 4, GOLD, None)
            c.oval(50, 87.5, 31, 42, "#3a1a30", GOLD, 0.9); c.oval(50, 87.5, 28.5, 39.5, None, GOLD, 0.4); moth(c, 50, 70, 1.15, "#cbb27a", "#3a1a30"); lily(c, 50, 98, 0.75)
            c.box(4, 4, 96, 171, None, GOLD, 1); c.box(0, 0, 100, 175, None, PAPER, 5)
        sheet.paste(c.done(), (i % across * wide, i // across * tall))
    aged(sheet).save(OUT / "cards.jpg", quality=88)


# --- The spirit board. data/haunted_parlor.json holds where its letters are.

BOARD = (0.62, 0.42) # Meters.


def board_places():
    """Where every sign is, from the board's middle, in meters: x right, y down."""
    places = {}
    for row, (letters, up) in enumerate((("ABCDEFGHIJKLM", 0.028), ("NOPQRSTUVWXYZ", 0.092))):
        for i, letter in enumerate(letters):
            a = (i - 6) / 6
            places[letter] = (a * 0.242, up - 0.062 * math.cos(a * 1.25) - 0.018)
    for i, digit in enumerate("1234567890"):
        places[digit] = ((i - 4.5) * 0.042, 0.124)
    places.update({"YES": (-0.225, -0.148), "NO": (0.225, -0.148), "GOODBYE": (0.0, 0.17)})
    return places


def board():
    width = 1536
    c = Page(width, round(width * BOARD[1] / BOARD[0]), BOARD[0], "#a87b45")
    w, h = BOARD
    k = 0.001
    for i in range(420): # The grain.
        y = dice.uniform(-0.02, h + 0.02)
        bend = dice.uniform(-0.012, 0.012)
        c.line(curve((0, y), (w * 0.3, y + bend), (w * 0.7, y - bend), (w, y + bend / 2)), dice.uniform(0.2, 0.8) * k, dice.choice(["#8a6134", "#946a3a", "#b88a52", "#b2844c"]))
    ink, gilt = "#1d130c", "#d2ae62"
    for d, thick, mat in ((0.008, 3 * k, ink), (0.0135, 1 * k, gilt), (0.017, 1 * k, ink)):
        c.box(d, d, w - d, h - d, None, mat, thick)
    mid = lambda p: (p[0] + w / 2, p[1] + h / 2)
    for sign, spot in board_places().items():
        x, y = mid(spot)
        if len(sign) == 1:
            size = 0.041 if sign.isalpha() else 0.032
            c.text(sign, x + 0.0012, y + 0.0014, size, "serif_bold", "#7a532b"); c.text(sign, x, y, size, "serif_bold", ink)
        else:
            c.text(sign, x, y, 0.036 if sign == "GOODBYE" else 0.042, "deco", ink)
    s = Shrunk(c, k)
    moon(s, 160, 66, 21, True, "#e8d9ae")
    s.oval(462, 64, 15, fill="#e8d9ae"); rays(s, 462, 64, 18, 27, 20, ink, 1.3)
    s.line(curve((454, 62), (457, 59), (460, 62)), 1); s.line(curve((465, 62), (468, 59), (471, 62)), 1); s.line(curve((456, 70), (462, 73), (468, 70)), 1)
    moth(s, 310, 62, 2.0, "#d8c08a", "#5d2543")
    for x, turn in ((46, -20), (574, 20)):
        lily(s, x, 330, 1.7, turn, "#e8d9ae")
    s.line(curve((196, 106), (250, 114), (310, 110)), 1.2); s.line(curve((310, 110), (370, 114), (424, 106)), 1.2)
    s.text("MERROW & DAUGHTER", 310, 22.5, 9, "deco")
    aged(c.done(), 8).save(OUT / "board.jpg", quality=90)


class Shrunk:
    """Draws on a page with smaller units."""

    def __init__(self, page, k):
        self.page, self.k = page, k

    def poly(self, pts, fill=None, line=INK, w=0.8): self.page.poly([(x * self.k, y * self.k) for x, y in pts], fill, line, w * self.k)
    def line(self, pts, w=0.8, color=INK): self.page.line([(x * self.k, y * self.k) for x, y in pts], w * self.k, color)
    def oval(self, x, y, rx, ry=None, fill=None, line=INK, w=0.8, turn=0): self.page.oval(x * self.k, y * self.k, rx * self.k, (ry or rx) * self.k, fill, line, w * self.k, turn)
    def hatch(self, pts, angle=45, gap=1.6, w=0.35, color=INK): self.page.hatch([(x * self.k, y * self.k) for x, y in pts], angle, gap * self.k, w * self.k, color)
    def text(self, words, x, y, size, name="serif_bold", color=INK): self.page.text(words, x * self.k, y * self.k, size * self.k, name, color)


# --- Magic lantern slides: six pictures, each with a second state that its lever shows.

def slide(which, moved):
    c = Page(512, 512, 100, "#000000")
    if which == 0: # The moth that opens.
        rays(c, 50, 50, 20, 44, 40, "#6a4a1a", 0.6)
        if moved:
            moth(c, 50, 50, 2.1, "#e8d49a", "#a03050"); [c.oval(50 + k * 23, 42, 2.6, fill="#f8f0d8", line=None) for k in (-1, 1)]
        else:
            c.poly(curve((50, 16), (63, 34), (60, 62), (50, 82), (40, 62), (37, 34), (50, 16)), "#7d6a42"); c.hatch(curve((50, 16), (63, 34), (60, 62), (50, 82), (40, 62), (37, 34), (50, 16)), 20, 2.4, 0.5); c.line([(50, 4), (50, 17)], 0.7, "#a08a5a")
    elif which == 1: # A gentleman takes off his head.
        c.oval(50, 50, 46, fill="#16284a", line=None); c.oval(50, 88, 40, 8, "#2c4038", None)
        person(c, 50, 92, 76, "coat", "#20140f", "#20140f"); c.oval(50, 24, 9, 11, "#16284a", None); c.poly([(46, 30), (54, 30), (55, 34), (45, 34)], "#e8d9b8")
        x, y = (71, 58) if moved else (50, 22)
        c.line([(58, 42), (66, 52), (71, 64)] if moved else [(58, 42), (66, 54), (62, 64)], 4, "#20140f"); c.line([(42, 42), (34, 54), (38, 64)], 4, "#20140f")
        c.oval(x, y, 5.4, 7, "#f0dcb4"); [c.oval(x + 2 * k, y - 1, 0.8, fill=INK, line=None) for k in (-1, 1)]; c.line(curve((x - 2.4, y + 3), (x, y + (4.6 if moved else 3)), (x + 2.4, y + 3)), 0.6); c.box(x - 5, y - 14, x + 5, y - 5.5, INK, "#6a5a4a", 0.4); c.box(x - 8, y - 6.4, x + 8, y - 5, INK, "#6a5a4a", 0.4)
    elif which == 2: # The house, and then the tower round it.
        c.oval(50, 50, 46, fill="#1a2c50" if not moved else "#301a2c", line=None); [star(c, x, y, 1.6, 4, "#f4ecd6", None) for x, y in ((24, 28), (70, 20), (82, 40), (36, 16), (18, 46))]
        if moved:
            c.box(26, 8, 74, 90, "#4a5260"); [c.box(29 + 7.6 * i, 12 + 8.6 * j, 33 + 7.6 * i, 17 + 8.6 * j, "#f0c060" if (i * 3 + j) % 4 == 0 else "#141820", None) for i in range(6) for j in range(9)]; c.box(33, 48, 67, 90, "#0a0a10")
        house(c, 50, 90, 1.0, "#7a3050", "#ffd070")
    elif which == 3: # A lady in a mirror.
        c.oval(50, 50, 44, fill="#2c1c18", line=None); c.oval(50, 48, 26, 36, "#c08a40"); c.oval(50, 48, 22, 32, "#20403c" if moved else "#5a8078")
        if moved:
            person(c, 50, 82, 66, "skirt", "#e4efe4", "#f4fbf4", hat=None); [c.oval(50 + 2 * k, 22, 1.1, 1.6, INK, None) for k in (-1, 1)]; c.hatch(mirror(curve((50, 14), (41, 24), (36, 60), (34, 82)), 50), 90, 2, 0.35, "#a8c8bc")
        else:
            [c.line([(38 + 8 * i, 40), (50 + 8 * i, 22)], 1.4, "#8fb0a8") for i in range(2)]
        person(c, 26, 94, 60, "skirt", "#6a2038", "#e8c8a0", hat="bun")
    elif which == 4: # The ship.
        up = 6 if moved else 0
        c.oval(50, 50, 46, fill="#101c38" if moved else "#486a80", line=None); moon(c, 72, 26, 8)
        c.poly([rot(a, b, 9 if moved else -5, 50, 60 - up) for a, b in curve((-24, -6), (-18, 8), (16, 8), (26, -8))], "#4a2c1a")
        for m in (-10, 6):
            c.line([rot(m, y, 9 if moved else -5, 50, 60 - up) for y in (0, -40)], 1.2, "#c0a070"); c.poly([rot(m + a, b, 9 if moved else -5, 50, 60 - up) for a, b in curve((-8, -36), (3, -30), (4, -16), (-8, -8))], "#d8e8e0" if moved else "#e8d8b0", INK, 0.5)
        for j in range(5): c.line(curve(*[(8 + 12 * i, 72 + 5 * j + (3 if (i + j + moved) % 2 else -2)) for i in range(8)]), 1.6, "#7fb0b8" if not moved else "#3f6a90")
        if moved: [c.oval(50 + 9 * k, 44, 1.6, 2.4, "#a8ffd8", None) for k in (-2, -1, 0, 1)]
    else: # Good night.
        c.oval(50, 50, 44, fill="#241a38", line=None); moon(c, 58, 44, 24, not moved)
        if moved: c.line(curve((43, 41), (46, 44), (49, 41)), 0.8); c.oval(45, 54, 2, 3, INK)
        c.text("GOOD NIGHT", 50, 78, 10, "deco", "#f4dca0"); c.text("mind the stairs" if moved else "", 50, 87, 7, "script", "#f4dca0")
    image = c.done()
    round_ = Image.new("L", image.size); ImageDraw.Draw(round_).ellipse([12, 12, 500, 500], fill=255)
    return ImageChops.multiply(image, Image.merge("RGB", [round_.filter(ImageFilter.GaussianBlur(5))] * 3))


def slides():
    sheet = Image.new("RGB", (512 * 4, 512 * 3))
    for i in range(12):
        sheet.paste(slide(i // 2, i % 2 == 1), (i % 4 * 512, i // 4 * 512))
    sheet.save(OUT / "slides.jpg", quality=88)


# --- Sheet music

def engrave(c, bars, x0, x1, y, gap, first=False, last=False, color=INK, number=0):
    """One system of piano music: two staves, notes for `bars` of the waltz."""
    from importlib import util
    spec = util.spec_from_file_location("score", ROOT / "tools/audio/haunted_parlor.py"); sys.path.insert(0, str(ROOT / "tools/audio"))
    score = util.module_from_spec(spec); spec.loader.exec_module(score)
    low = y + 9.5 * gap
    step = lambda name: "CDEFGAB".index(name[0]) + 7 * int(name[-1])
    for top in (y, low):
        for i in range(5): c.line([(x0, top + i * gap), (x1, top + i * gap)], 0.09 * gap, color)
    c.line([(x0, y), (x0, low + 4 * gap)], 0.16 * gap, color)
    c.line(curve((x0 - 0.5 * gap, y), (x0 - 1.1 * gap, y + 3 * gap), (x0 - 0.8 * gap, y + 6 * gap), (x0 - 1.5 * gap, y + 6.7 * gap), (x0 - 0.8 * gap, y + 7.5 * gap), (x0 - 1.1 * gap, y + 10.4 * gap), (x0 - 0.5 * gap, y + 13.5 * gap)), 0.3 * gap, color)
    # Clefs, as lines a pen would make.
    g = lambda *p: [(x0 + (1.6 + a) * gap, y + b * gap) for a, b in p]
    c.line(curve(*g((-0.2, 3.2), (0.4, 2.6), (0.9, 3.2), (0.3, 4.0), (-0.8, 3.4), (-0.7, 2.2), (0.3, 1.0), (0.6, -0.3), (0.2, -1.1), (-0.1, 0.0), (0.4, 4.8), (0, 5.6), (-0.5, 5.1))), 0.17 * gap, color)
    f = lambda *p: [(x0 + (1.5 + a) * gap, low + b * gap) for a, b in p]
    c.oval(*f((-0.5, 1.1))[0], 0.32 * gap, fill=color, line=None); c.line(curve(*f((-0.5, 1.1), (-0.1, 0.1), (0.6, 0.4), (0.7, 1.5), (-0.5, 3.2))), 0.2 * gap, color); [c.oval(*f((1.2, b))[0], 0.15 * gap, fill=color, line=None) for b in (0.6, 1.4)]
    left = x0 + 3.4 * gap
    if first:
        for top in (y, low): c.text("3", left + 0.6 * gap, top + 1 * gap, 2.6 * gap, "serif_bold", color); c.text("4", left + 0.6 * gap, top + 3 * gap, 2.6 * gap, "serif_bold", color)
        left += 1.8 * gap
    if number: c.text(str(number), x0, y - 1.6 * gap, 1.5 * gap, "serif", color)
    wide = (x1 - left) / len(bars)

    def head(x, name, long, top, middle):
        """`middle` is the step of the staff's middle line."""
        at = top + 2 * gap - (step(name) - middle) * gap / 2
        for i in range(-12, 13): # Ledger lines.
            line = top + i * gap
            if (i < 0 and at <= line + 0.01) or (i > 4 and at >= line - 0.01): c.line([(x - 0.95 * gap, line), (x + 0.95 * gap, line)], 0.09 * gap, color)
        c.oval(x, at, 0.62 * gap, 0.44 * gap, color if long < 2 else None, color, 0.16 * gap, -18)
        if "#" in name: [c.line([(x - 1.35 * gap + d, at - 0.7 * gap), (x - 1.35 * gap + d, at + 0.7 * gap)], 0.08 * gap, color) for d in (0, 0.3 * gap)]; [c.line([(x - 1.6 * gap, at + d + 0.1 * gap), (x - 0.8 * gap, at + d - 0.12 * gap)], 0.17 * gap, color) for d in (-0.25 * gap, 0.25 * gap)]
        if long == 3: c.oval(x + 1.05 * gap, at - 0.2 * gap, 0.14 * gap, fill=color, line=None)
        return at

    def chord(x, names, long, top, middle):
        spots = [head(x, n, long, top, middle) for n in names]
        up = sum(spots) / len(spots) > top + 2 * gap
        if long < 4:
            sx = x + (0.56 if up else -0.56) * gap
            c.line([(sx, max(spots) if up else min(spots)), (sx, (min(spots) - 3.2 * gap) if up else (max(spots) + 3.2 * gap))], 0.12 * gap, color)

    for i, bar in enumerate(bars):
        a = left + wide * i
        for at, long, names in score.words(score.TUNE[bar]):
            x = a + wide * (0.12 + at / 3 * 0.86)
            if names: chord(x, names, long, y, step("B4"))
            else: c.line([(x, y + 1 * gap), (x + 0.4 * gap, y + 1.7 * gap), (x, y + 2.2 * gap), (x + 0.4 * gap, y + 3 * gap)], 0.25 * gap, color)
        if score.UNDER[bar] == "stop": chord(a + wide * 0.12, ["E2"], 1, low, step("D3"))
        else:
            deep, high = score.CHORDS[score.UNDER[bar]]
            chord(a + wide * 0.12, deep.split("+"), 1 if high else 3, low, step("D3"))
            for turn in (1, 2) if high else (): chord(a + wide * (0.12 + turn / 3 * 0.86), high.split("+"), 1, low, step("D3"))
        end = a + wide
        for top in (y, low): c.line([(end, top), (end, top + 4 * gap)], 0.1 * gap, color)
    if last: [c.line([(x1 - d, top), (x1 - d, top + 4 * gap)], w * gap, color) for top in (y, low) for d, w in ((0, 0.45), (0.7 * gap, 0.1))]


def sheets():
    # The waltz's three whole pages: a title and 40 bars.
    page = 0
    sheet = Image.new("RGB", (640 * 3, 832), "#e9dfc4")
    lines = [list(range(i, min(i + 4, 40))) for i in range(0, 40, 4)]
    for n, rows in enumerate((lines[:3], lines[3:7], lines[7:])):
        c = Page(640, 832, 100, "#e9dfc4")
        y = 32 if n == 0 else 14
        if n == 0: c.text("Waltz for an Empty House", 50, 11, 7, "script", "#2a1c3c"); c.text("O. Garance", 90, 20, 3, "serif", "#2a1c3c", "rm"); c.text("Not too slowly, and not alone", 10, 24, 2.8, "serif", "#2a1c3c", "lm")
        for row in rows:
            engrave(c, row, 9, 94, y, 1.12, first=row[0] == 0, color="#22182c", number=row[0] + 1)
            y += 30 if n else 31
        if n == 2: c.line(curve((10, 104), (30, 107), (48, 103), (70, 108), (92, 104)), 0.35, "#8a7a5a"); c.text("the last page is somewhere here. I know it is.", 50, 115, 5.4, "hand", "#3c3470")
        c.text(str(n + 1), 50, 126, 3, "serif")
        sheet.paste(c.done(), (n * 640, 0))
    aged(sheet, 8).save(OUT / "waltz.jpg", quality=88)
    # The last page, torn in six. One system on each strip, stacked in order.
    wide, tall = 1200, 240
    strips = Image.new("RGBA", (wide, tall * 6))
    marks = ["getting louder", "", "looking back", "softer", "slower", "fine."]
    for n in range(6):
        c = Page(wide, tall, 100, "#e9dfc4")
        engrave(c, [40 + 2 * n, 41 + 2 * n], 7, 95, 5.0, 0.78, last=n == 5, color="#22182c")
        c.text(marks[n], 84, 17.2, 2.0, "script", "#3c3470")
        image = aged(c.done(), 8).convert("RGBA")
        mask = Image.new("L", (wide, tall))
        jag = random.Random(40 + n)
        edge = lambda y: [(x, y + jag.uniform(-7, 7)) for x in range(0, wide + 1, 24)]
        ImageDraw.Draw(mask).polygon(edge(9) + edge(tall - 9)[::-1], fill=255)
        image.putalpha(mask)
        strips.paste(image, (0, n * tall))
    strips.save(OUT / "strips.webp", quality=88)


# --- Rugs

def rugs():
    """Three worn rugs: moths in the middle, lilies round the edge."""
    for name, wide, deep, field, edge, thread in (("seance", 340, 300, "#43203a", "#1d2a28", "#a98f5e"), ("music", 360, 260, "#1f2b46", "#40202c", "#9c8a66"), ("players", 390, 200, "#4a2430", "#1e2738", "#a08a5a")):
        c = Page(1024, round(1024 * deep / wide), wide, edge)
        dim = "#6d5a48"
        c.box(0, 0, wide, deep, edge, None)
        c.box(4, 4, wide - 4, deep - 4, None, thread, 1.6); c.box(34, 34, wide - 34, deep - 34, field, thread, 2.2); c.box(39, 39, wide - 39, deep - 39, None, dim, 0.9)
        nx, ny = round((wide - 38) / 34), round((deep - 38) / 34)
        for i in range(nx + 1): # The border: lilies nodding inward, buds between.
            x = 19 + (wide - 38) * i / nx
            for y, turn in ((22, 180), (deep - 22, 0)):
                if 0 < i < nx: lily(c, x, y, 0.62, turn, "#c2ae84")
                if i < nx: star(c, x + (wide - 38) / nx / 2, y + (-3 if turn else 3), 3.4, 4, thread, None)
        for j in range(1, ny):
            y = 19 + (deep - 38) * j / ny
            for x, turn in ((22, 90), (wide - 22, -90)): lily(c, x, y, 0.62, turn, "#c2ae84")
        for x in (19, wide - 19):
            for y in (19, deep - 19): star(c, x, y, 11, 8, thread, None); star(c, x, y, 5, 8, field, None)
        for j in range(int(deep / 17)): # The field: a lattice of small stars and stems.
            for i in range(int(wide / 24)):
                x, y = 48 + i * 24 + 12 * (j % 2), 48 + j * 17
                if x < wide - 46 and y < deep - 46: star(c, x, y, 2.1, 4, dim, None)
        mx, my, r = wide / 2, deep / 2, deep * 0.27
        c.oval(mx, my, r * 1.3, r, edge, thread, 2.2); c.oval(mx, my, r * 1.2, r * 0.91, None, dim, 1)
        for i in range(12):
            a = math.tau * i / 12
            lily(c, mx + r * 1.02 * math.cos(a), my + r * 0.76 * math.sin(a), r / 130, math.degrees(math.atan2(math.sin(a) * 0.76, math.cos(a) * 1.02)) + 90, "#b8a378")
        moth(c, mx, my, r / 34, "#c6b081", "#6a2a3c")
        for k in (-1, 1): moth(c, mx + k * (wide / 2 - 62 if deep < 250 else r * 1.3 + 26), my, 0.9, "#b09a70", "#6a2a3c", 90 * k)
        image = c.done()
        weave = Image.new("L", image.size)
        weave.putdata([232 + (22 if (x + y * 2) % 4 < 2 else 0) - (10 if y % 3 == 0 else 0) for y in range(image.size[1]) for x in range(image.size[0])])
        worn = Image.effect_noise((40, 30), 70).resize(image.size, Image.BICUBIC).convert("L").point(lambda v: max(0, min(110, (v - 128) * 2)))
        image = Image.composite(Image.new("RGB", image.size, "#5c4d42"), image, worn)
        aged(ImageChops.multiply(image, Image.merge("RGB", [weave] * 3)), 14).save(OUT / f"rug_{name}.jpg", quality=86)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or ["cards", "board", "slides", "sheets", "rugs"]:
        globals()[name]()
        print("drew", name)
