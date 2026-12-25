#!/usr/bin/env python3
"""Draws what is printed in the hospital's night room: tools/hospital/night.py

It writes art/textures/hospital_night/: the face of the switchboard (board_1, board_2), its key shelf,
the call board, the radio's dial and the locker plates (panels), and a pack of cards
(cards_1, cards_2). The places in `panels` are repeated in HospitalNight.PANELS.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures" / "hospital_night"
CREAM, PAPER, INK, COBALT, OXBLOOD, BRASS = "#ece4cf", "#efe6cb", "#26221e", "#17307f", "#6e1c16", "#b58a3e"
S = 2  # Drawn twice as large, then made smaller.


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), int(size * S))


class Sheet:
    def __init__(self, w, h, color):
        self.image = Image.new("RGB", (w * S, h * S), color)
        self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, w, h, fill, r=0, line=None, width=1):
        self.draw.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], r * S, fill, line, int(width * S))

    def disc(self, x, y, r, fill, line=None, width=1):
        self.draw.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill, line, int(width * S))

    def text(self, x, y, words, name, size, color, wide=None, anchor="mm"):
        f = font(name, size)
        while wide and f.getlength(words) > wide * S:
            size -= .5
            f = font(name, size)
        self.draw.text((x * S, y * S), words, color, f, anchor)

    def poly(self, points, fill):
        self.draw.polygon([(x * S, y * S) for x, y in points], fill)

    def save(self, name):
        w, h = self.image.size
        self.image.resize((w // S, h // S), Image.LANCZOS).save(OUT / f"{name}.webp", quality=92)


def board():
    """1.3 by 0.64 m of switchboard, in a left and a right half."""
    names = json.loads((ROOT / "data/hospital/night_calls.json").read_text())["jacks"]
    k = 1024 / .65  # Dots for each meter.
    long = Sheet(2048, 1008, "#2a211b")
    long.box(6, 6, 2036, 996, None, 10, BRASS, 2)
    for i, (_, name) in enumerate(names):
        x, y = 1024 + (i % 9 - 4) * .1375 * k, 504 + (i // 9 - 1) * .19 * k
        long.box(x - 98, y - 128, 196, 262, "#342a22", 12, "#1a1410", 3)
        long.disc(x, y - 78, 26, "#120e0b", "#8a7a5a", 5)
        long.disc(x, y, 30, "#8a6c34")
        long.disc(x, y, 23, "#cda75a")
        long.disc(x, y, 13, "#090706")
        city = i < 4
        long.box(x - 90, y + 52, 180, 56, "#dfe4ee" if city else PAPER, 4)
        long.box(x - 90, y + 52, 180, 9, COBALT if city else OXBLOOD if name.startswith("BED") else BRASS, 3)
        long.text(x, y + 85, name, "sign", 30, INK, 166)
    small = long.image.resize((2048, 1008), Image.LANCZOS)
    # Side by side would be 2048 across, so each half is its own file.
    small.crop((0, 0, 1024, 1008)).save(OUT / "board_1.webp", quality=92)
    small.crop((1024, 0, 2048, 1008)).save(OUT / "board_2.webp", quality=92)


STAFF = ["CASS", "P. DUNLEAVY", "W. PIKE", "A. LINDQVIST", "W. BELL", "O. VALE", "DR. AMSEL", "DR. FARROW"]


def panels():
    sheet = Sheet(1024, 1024, "#2a211b")
    # The key shelf: 1.3 by 0.26 m, at 0, 0, 1024, 205.
    sheet.box(3, 3, 1018, 199, "#3a2d22", 6, BRASS, 1.5)
    k = 1024 / 1.3
    for i in range(4):
        x = 512 + (i - 1.5) * .24 * k
        sheet.box(x - 82, 12, 164, 181, "#30251c", 8, "#1a1410", 2)
        sheet.text(x, 100, "RING", "sign", 13, "#d8c48a")
        sheet.text(x, 178, "TALK", "sign", 13, "#d8c48a")
        sheet.text(x - 62, 178, str(i + 1), "sign", 17, "#ece4cf")
    x = 512 + .57 * k
    sheet.box(x - 46, 60, 92, 133, OXBLOOD, 8, BRASS, 2)
    sheet.text(x, 174, "PAGE", "sign", 17, CREAM)
    x = 512 - .57 * k
    sheet.box(x - 46, 60, 92, 133, "#30251c", 8, BRASS, 2)
    sheet.text(x, 86, "HALE", "sign", 17, "#d8c48a")
    sheet.text(x, 106, "MEMORIAL", "sign", 11, "#d8c48a")
    sheet.text(x, 160, "39", "sign", 30, "#d8c48a")
    # The call board: 0.96 by 0.5 m, at 0, 210, 1024, 533.
    sheet.box(0, 210, 1024, 533, CREAM, 0)
    sheet.box(10, 220, 1004, 513, COBALT, 14)
    sheet.box(18, 228, 988, 497, None, 10, CREAM, 2.5)
    sheet.text(512, 268, "WARD CALLS", "sign", 44, CREAM)
    for i in range(10):
        x, y = 512 + (i % 5 - 2) * 192, 395 + (i // 5) * 200
        sheet.disc(x, y, 47, "#0c1c50", CREAM, 3)
        sheet.text(x, y + 80, f"BED {i + 1}", "sign", 32, CREAM)
    # The radio's dial: 0.4 by 0.11 m, at 0, 750, 512, 141.
    sheet.box(0, 750, 512, 141, "#f0d494", 0)
    sheet.box(8, 758, 496, 125, None, 8, "#6a3a1a", 2)
    for i in range(41):
        x = 36 + i * 11
        sheet.box(x, 808, 1.6, 20 if i % 5 == 0 else 11, "#3a2010")
    for i, n in enumerate((55, 60, 70, 80, 100, 120, 140, 160)):
        sheet.text(48 + i * 60, 792, str(n), "sign", 19, "#3a2010")
    for x, name in ((82, "BALLROOM"), (196, "THE QUIET HOUR"), (318, "LULLABIES"), (436, "DANCE BAND")):
        sheet.text(x, 852, name, "sign", 13, OXBLOOD)
    # Locker plates: 0.24 by 0.06 m, two columns from 512, 750, each 256 by 64.
    for i, name in enumerate(STAFF):
        x, y = 512 + (i % 2) * 256, 750 + (i // 2) * 66
        sheet.box(x, y, 256, 64, CREAM, 0)
        sheet.box(x + 5, y + 5, 246, 54, None, 5, COBALT, 2.5)
        sheet.text(x + 128, y + 33, name, "sign", 32, COBALT, 226)
    sheet.save("panels")


# A pack of cards ------------------------------------------------------------------

def suit(sheet, which, x, y, r, color=None):
    """Hearts, diamonds, clubs, spades, about 2r across."""
    color = color or (OXBLOOD if which < 2 else COBALT)
    if which == 0:
        pts = []
        for i in range(60):
            t = math.tau * i / 60
            pts.append((x + r * math.sin(t) ** 3, y - r * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15))
        sheet.poly(pts, color)
    elif which == 1:
        sheet.poly([(x, y - r * 1.1), (x + r * .8, y), (x, y + r * 1.1), (x - r * .8, y)], color)
    elif which == 2:
        for a, b in ((0, -.5), (-.5, .2), (.5, .2)):
            sheet.disc(x + a * r, y + b * r, r * .46, color)
        sheet.poly([(x - r * .12, y), (x + r * .12, y), (x + r * .32, y + r), (x - r * .32, y + r)], color)
    else:
        pts = []
        for i in range(60):
            t = math.tau * i / 60
            pts.append((x + r * .95 * math.sin(t) ** 3, y - r * .15 + r * .85 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 15))
        sheet.poly(pts, color)
        sheet.poly([(x - r * .1, y), (x + r * .1, y), (x + r * .32, y + r), (x - r * .32, y + r)], color)


W, HIGH = 146, 204
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]


def court(sheet, x, y, rank, which):
    """The jack is an orderly, the queen a matron and the king a consultant with a head mirror."""
    main, other = (OXBLOOD, COBALT) if which < 2 else (COBALT, OXBLOOD)
    sheet.box(x + 34, y + 24, 78, 156, "#f7f0dc", 3, main, 1.5)
    cx = x + 73
    sheet.poly([(cx - 34, y + 178), (cx - 26, y + 128), (cx, y + 114), (cx + 26, y + 128), (cx + 34, y + 178)], main)
    sheet.poly([(cx - 11, y + 119), (cx + 11, y + 119), (cx, y + 150)], "#f7f0dc")
    sheet.box(cx - 7, y + 104, 14, 18, "#e2b78e", 3)
    sheet.disc(cx, y + 88, 20, "#e9c09a")
    for side in (-1, 1):
        sheet.box(cx + side * 8 - 4, y + 88, 8, 2, INK, 1)  # All three have their eyes shut.
    sheet.box(cx - 4, y + 98, 8, 1.6, "#a04838", 1)
    if rank == 10:
        sheet.draw.pieslice([(cx - 22) * S, (y + 62) * S, (cx + 22) * S, (y + 104) * S], 180, 360, other)
        sheet.box(cx - 25, y + 80, 34, 5, other, 2)
        sheet.box(cx + 27, y + 60, 3, 116, BRASS, 1)
        sheet.box(cx + 21, y + 44, 15, 20, "#d8cba8", 4)
    elif rank == 11:
        sheet.draw.pieslice([(cx - 24) * S, (y + 62) * S, (cx + 24) * S, (y + 114) * S], 180, 360, "#5a3a22")
        sheet.poly([(cx - 24, y + 70), (cx - 17, y + 48), (cx + 17, y + 48), (cx + 24, y + 70)], "#ffffff")
        sheet.box(cx - 21, y + 62, 42, 5, main, 0)
        sheet.box(cx + 10, y + 128, 9, 13, "#ffffff", 1, INK, 1)
    else:
        sheet.draw.pieslice([(cx - 21) * S, (y + 66) * S, (cx + 21) * S, (y + 108) * S], 180, 360, "#b8b4aa")
        sheet.box(cx - 21, y + 74, 42, 4, INK, 0)
        sheet.disc(cx + 4, y + 66, 11, "#dfe6ee", "#8a8f98", 2)
        sheet.disc(cx + 4, y + 66, 3, INK)
        sheet.poly([(cx - 14, y + 96), (cx + 14, y + 96), (cx, y + 124)], "#b8b4aa")
        for side in (-1, 1):
            sheet.disc(cx + side * 8, y + 88, 6.5, None, BRASS, 1.5)
    suit(sheet, which, x + 46, y + 38, 8)
    suit(sheet, which, x + 100, y + 166, 8, "#f7f0dc")


SPOTS = {1: [(0, 0)], 2: [(0, -1), (0, 1)], 3: [(0, -1), (0, 0), (0, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)]}
SPOTS[5] = SPOTS[4] + [(0, 0)]
SPOTS[6] = SPOTS[4] + [(-1, 0), (1, 0)]
SPOTS[7] = SPOTS[6] + [(0, -.5)]
SPOTS[8] = SPOTS[7] + [(0, .5)]
SPOTS[9] = [(a, b) for a in (-1, 1) for b in (-1, -.34, .34, 1)] + [(0, 0)]
SPOTS[10] = SPOTS[9][:8] + [(0, -.67), (0, .67)]


def cards():
    for half in range(2):
        sheet = Sheet(1024, 832, "#efe8d4")
        for n in range(26):
            card = half * 26 + n
            which, rank = card // 13, card % 13
            x, y = n % 7 * W, n // 7 * (HIGH + 4)
            sheet.box(x + 2, y + 2, W - 4, HIGH - 4, "#f4eedd", 8, "#c8bda0", 1)
            color = OXBLOOD if which < 2 else COBALT
            sheet.text(x + 19, y + 24, RANKS[rank], "serif_bold", 32, color, 28)
            suit(sheet, which, x + 19, y + 50, 9)
            sheet.text(x + W - 19, y + HIGH - 22, RANKS[rank], "serif_bold", 32, color, 28)
            suit(sheet, which, x + W - 19, y + HIGH - 50, 9)
            if rank >= 10:
                court(sheet, x, y, rank, which)
            else:
                for a, b in SPOTS[rank + 1]:
                    suit(sheet, which, x + W / 2 + a * 23, y + HIGH / 2 + b * 66, 30 if rank == 0 else 13)
        if half == 1:  # The back, last of all.
            x, y = 6 * W, 3 * (HIGH + 4)
            sheet.box(x + 2, y + 2, W - 4, HIGH - 4, "#f4eedd", 8, "#c8bda0", 1)
            sheet.box(x + 10, y + 10, W - 20, HIGH - 20, COBALT, 4)
            sheet.box(x + 15, y + 15, W - 30, HIGH - 30, None, 3, "#e9dfc4", 1.5)
            for i in range(6):
                for j in range(9):
                    suit(sheet, 1, x + 28 + i * 18, y + 30 + j * 18, 4.5, "#8fa2dc")
            sheet.disc(x + W / 2, y + HIGH / 2, 27, COBALT, "#e9dfc4", 2)
            sheet.box(x + W / 2 - 5, y + HIGH / 2 - 16, 10, 32, "#e9dfc4")
            sheet.box(x + W / 2 - 16, y + HIGH / 2 - 5, 32, 10, "#e9dfc4")
        sheet.save(f"cards_{half + 1}")


OUT.mkdir(parents=True, exist_ok=True)
board()
panels()
cards()
