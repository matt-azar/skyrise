#!/usr/bin/env python3
"""Draws the 1980s office's posters, wall calendar and desk photos.

Every brand, slogan and place is invented, and only the fonts in art/fonts are used.
Run it from anywhere. It needs pillow and numpy.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import calendar
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/office80_posters"
SCALE = 2
CREAM, INK, RUST, GOLD, TEAL, BROWN = "#efe3c6", "#2a1c14", "#b5562a", "#c79a34", "#2f6a66", "#4a2f1c"
dice = random.Random(1986)


class Sheet:
    """A drawing in its own units, drawn large and then shrunk so that edges are smooth."""

    def __init__(self, w, h, paper=CREAM):
        self.w, self.h = w, h
        self.image = Image.new("RGB", (w * SCALE, h * SCALE), paper)
        self.pen = ImageDraw.Draw(self.image)

    def _all(self, points):
        return [(x * SCALE, y * SCALE) for x, y in points]

    def shape(self, points, fill):
        self.pen.polygon(self._all(points), fill=fill)

    def rect(self, x, y, w, h, fill, radius=0):
        self.pen.rounded_rectangle([x * SCALE, y * SCALE, (x + w) * SCALE, (y + h) * SCALE], radius * SCALE, fill=fill)

    def disc(self, x, y, rx, fill, ry=None):
        ry = ry or rx
        self.pen.ellipse([(x - rx) * SCALE, (y - ry) * SCALE, (x + rx) * SCALE, (y + ry) * SCALE], fill=fill)

    def line(self, points, fill, width):
        self.pen.line(self._all(points), fill=fill, width=int(width * SCALE), joint="curve")
        for x, y in (points[0], points[-1]):
            self.disc(x, y, width / 2, fill)

    def arc(self, x, y, r, start, end, fill, width):
        self.line([(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a)))
                   for a in np.linspace(start, end, 40)], fill, width)

    def fade(self, y0, y1, top, bottom):
        a, b = (np.array(Image.new("RGB", (1, 1), c).getpixel((0, 0)), float) for c in (top, bottom))
        rows = np.linspace(0, 1, int((y1 - y0) * SCALE))[:, None, None]
        band = np.broadcast_to(a + (b - a) * rows, (len(rows), self.w * SCALE, 3))
        self.image.paste(Image.fromarray(band.astype(np.uint8)), (0, int(y0 * SCALE)))

    def text(self, words, y, size, font="bold", fill=INK, x=None, anchor="mm", wide=0.88):
        """Centered unless given x. Shrinks to fit the sheet."""
        x = self.w / 2 if x is None else x
        for line in words.split("\n"):
            face = ImageFont.truetype(ROOT / f"art/fonts/{font}.ttf", int(size * SCALE))
            room = self.w * wide * SCALE
            if face.getlength(line) > room:
                face = ImageFont.truetype(ROOT / f"art/fonts/{font}.ttf", int(size * SCALE * room / face.getlength(line)))
            self.pen.text((x * SCALE, y * SCALE), line, font=face, fill=fill, anchor=anchor)
            y += size * 1.2

    def save(self, name, wear=5.0):
        small = self.image.resize((self.w, self.h), Image.LANCZOS)
        grain = np.random.default_rng(len(name)).normal(0, wear, (self.h, self.w, 1))
        aged = np.asarray(small, float) * np.array([1.0, 0.985, 0.94]) + grain
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray(aged.clip(0, 255).astype(np.uint8)).save(OUT / f"{name}.webp", quality=86)


def star(s, x, y, r, fill):
    s.shape([(x + (r if i % 2 == 0 else r * 0.2) * math.sin(i * math.pi / 4) * (1 if i % 4 == 0 else 0.72),
              y - (r if i % 2 == 0 else r * 0.2) * math.cos(i * math.pi / 4) * (1.25 if i % 4 == 0 else 0.72)) for i in range(8)], fill)


def person(s, x, y, size, fill):
    """A plain standing figure, y at the feet."""
    s.disc(x, y - size * 0.9, size * 0.1, fill)
    s.rect(x - size * 0.13, y - size * 0.77, size * 0.26, size * 0.42, fill, size * 0.08)
    s.rect(x - size * 0.11, y - size * 0.5, size * 0.1, size * 0.5, fill, size * 0.03)
    s.rect(x + size * 0.01, y - size * 0.5, size * 0.1, size * 0.5, fill, size * 0.03)


def moral(name, word, line, paint):
    """A picture on black over one large word: the kind sold in airline catalogs."""
    s = Sheet(640, 860, "#15120f")
    paint(s)
    s.rect(0, 0, 640, 40, "#15120f")
    s.rect(0, 580, 640, 280, "#15120f")
    s.rect(0, 0, 40, 860, "#15120f")
    s.rect(600, 0, 40, 860, "#15120f")
    s.text(" ".join(word), 655, 52, "serif", "#efe3c6", wide=0.84)
    s.rect(270, 700, 100, 2, GOLD)
    s.text(line, 738, 23, "serif", "#cbbd9c")
    s.save(name, 3.0)


def patience(s):
    s.fade(40, 400, "#26304f", "#e08a4a")
    s.disc(430, 372, 46, "#ffdf9a")
    s.fade(400, 580, "#8a4a3c", "#1b1c2c")
    for i in range(16):
        s.rect(430 - 60 + dice.randint(-14, 14), 408 + i * 10, dice.randint(50, 120), 2.5, "#f3b572")
    s.shape([(180, 440), (300, 440), (280, 462), (200, 462)], "#120d10")
    s.rect(236, 384, 3, 58, "#120d10")
    person(s, 222, 446, 44, "#120d10")
    s.line([(228, 414), (330, 378)], "#120d10", 2)
    s.line([(330, 378), (340, 452)], "#50404a", 0.8)


def diligence(s):
    s.fade(40, 580, "#0d1530", "#51618a")
    for _ in range(90):
        s.disc(dice.randint(45, 595), dice.randint(45, 330), dice.choice([0.7, 1, 1.5]), "#dfe6ff")
    s.shape([(170, 580), (170, 130), (470, 130), (470, 580)], "#0b0e1a")
    for row in range(10):
        for column in range(6):
            s.rect(190 + column * 45, 155 + row * 43, 30, 27, "#ffd98a" if (row, column) == (3, 4) else "#1a2136")
    person(s, 385, 311, 23, "#3a2614")


def teamwork(s):
    s.fade(40, 580, "#e9c98c", "#b06a3c")
    for i, c in enumerate(["#a7623f", "#7d4433", "#4f2c29"]):
        s.shape([(0, 420 + i * 50), *[(x, 390 + i * 50 + 26 * math.sin(x / 70 + i * 2)) for x in range(0, 660, 10)], (640, 600), (0, 600)], c)
    # Five carry the cabinet, and there are six shadows.
    s.rect(130, 316, 380, 74, "#2a1c18", 5)
    for i in range(3):
        s.rect(140 + i * 124, 326, 112, 54, "#46302a", 3)
        s.rect(181 + i * 124, 350, 30, 5, GOLD)
    for i in range(5):
        x = 165 + i * 78
        person(s, x, 506, 116, "#1c1214")
        s.line([(x - 13, 424), (x - 16, 388)], "#1c1214", 9)
        s.line([(x + 13, 424), (x + 16, 388)], "#1c1214", 9)
    for i in range(6):
        s.disc(150 + i * 78, 512, 30, "#2f1a1a", 5)


def almost_friday():
    s = Sheet(640, 900, "#e7b04a")
    s.disc(320, 390, 250, "#f3d58c")
    s.line([(-10, 250), (200, 225), (430, 238), (650, 205)], BROWN, 26)
    s.line([(470, 235), (560, 160)], BROWN, 11)
    for x, y in ((560, 158), (586, 178), (90, 226), (60, 262)):
        s.disc(x, y, 24, TEAL, 11)
    fur, dark = "#6a4a3a", "#3f2a22"
    s.line([(330, 610), (375, 690), (330, 740), (365, 775)], fur, 22)
    s.disc(320, 520, 82, fur, 128)
    s.disc(320, 545, 48, "#cfae8c", 88)
    for x in (-1, 1):
        s.line([(320 + x * 46, 450), (320 + x * 72, 320), (320 + x * 66, 228)], fur, 36)
        s.disc(320 + x * 66, 222, 25, "#cfae8c", 17)
        s.line([(320 + x * 40, 610), (320 + x * 56, 678)], fur, 40)
        s.disc(320 + x * 58, 690, 26, "#cfae8c", 16)
        s.shape([(320 + x * 76, 372), (320 + x * 80, 280), (320 + x * 14, 332)], fur)
        s.shape([(320 + x * 66, 350), (320 + x * 70, 304), (320 + x * 34, 334)], "#c98f7c")
    s.disc(320, 390, 86, fur, 72)
    for x in (-1, 1):
        s.disc(320 + x * 34, 380, 21, "#f4ecc0")
        s.disc(320 + x * 34, 377, 11, "#17100d", 15)
        s.disc(320 + x * 38, 371, 3.5, "#ffffff")
        for k in (-7, 3, 13):
            s.line([(320 + x * 28, 414 + k / 3), (320 + x * 112, 408 + k)], CREAM, 1.3)
        s.arc(320 + x * 12, 420, 12, 10, 170, dark, 3)
        s.rect(320 + x * 58 - 3, 335, 6, 24, dark, 3)
    s.shape([(310, 404), (330, 404), (320, 415)], "#d98a78")
    s.text("ALMOST FRIDAY", 828, 66, "round", BROWN)
    s.save("almost_friday")


def lift():
    s = Sheet(640, 900, TEAL)
    s.rect(24, 24, 592, 852, CREAM, 10)
    s.text("LIFT WITH\nYOUR LEGS", 92, 74, "bold", INK)
    s.rect(60, 236, 520, 230, "#d8a08a", 8)
    s.rect(60, 486, 520, 230, "#a9c3a8", 8)

    def worker(x, y, points, box):
        s.rect(*box, "#a97842", 3)
        s.rect(box[0] + box[2] / 2 - 6, box[1], 12, box[3], "#d9b981")
        s.line([(x + a, y + b) for a, b in points[:4]], INK, 25)
        s.line([(x + a, y + b) for a, b in points[4:7]], INK, 17)
        s.disc(x + points[7][0], y + points[7][1], 22, INK)
    worker(250, 440, [(-10, 0), (0, -58), (-10, -116), (75, -128), (75, -128), (98, -86), (104, -50), (112, -142)], (315, 376, 88, 66))
    worker(245, 690, [(-10, 0), (45, -50), (-28, -72), (-5, -140), (-5, -130), (40, -98), (78, -80), (6, -178)], (300, 610, 88, 66))
    for k in (-1, 1):
        s.line([(500 - 32, 300 - 32 * k), (500 + 32, 300 + 32 * k)], "#a32a1c", 12)
    s.line([(465, 560), (490, 590), (540, 525)], "#1e6b43", 12)
    s.text("Not with your back.\nNot after 6 PM. Not alone.", 770, 34, "sign", INK)
    s.text("BUILDING SERVICES   FORM 118", 855, 17, "sign", TEAL)
    s.save("lift")


def hatch():
    s = Sheet(640, 900, GOLD)
    s.text("CLOSE\nTHE HATCH", 96, 92, "bold", INK)
    s.rect(205, 255, 230, 520, INK, 115)
    s.rect(217, 267, 206, 496, "#dfe5d8", 103)
    s.rect(250, 390, 140, 260, RUST, 26)
    s.rect(238, 380, 164, 34, INK, 12)
    s.rect(238, 626, 164, 34, INK, 12)
    s.rect(268, 432, 104, 176, CREAM, 6)
    for i in range(6):
        s.rect(280, 452 + i * 24, 80 - (i % 3) * 14, 6, BROWN)
    for x in (120, 520):
        for i in range(3):
            y = 660 - i * 120
            s.shape([(x - 34, y), (x, y - 44), (x + 34, y), (x + 14, y), (x + 14, y + 40), (x - 14, y + 40), (x - 14, y)], TEAL)
    s.text("An open tube breathes in.", 838, 40, "sign", INK)
    s.save("hatch")


def no_drinks():
    s = Sheet(640, 640, "#e9ebe4")
    s.rect(18, 18, 604, 604, "#a32a1c", 14)
    s.rect(32, 32, 576, 576, "#f2efe2", 8)
    s.disc(320, 262, 178, "#a32a1c")
    s.disc(320, 262, 144, "#f2efe2")
    s.arc(396, 262, 32, -90, 90, INK, 14)
    s.shape([(240, 200), (400, 200), (386, 336), (254, 336)], INK)
    for x in (285, 320, 355):
        s.line([(x + 7 * math.sin(k / 3), 182 - k * 4) for k in range(13)], INK, 6)
    s.line([(208, 150), (432, 374)], "#a32a1c", 32)
    s.text("NO DRINKS NEAR\nTHE COMPUTER", 490, 48, "bold", INK)
    s.text("It remembers the last one.", 592, 24, "sign", "#a32a1c")
    s.save("no_drinks")


def resting():
    s = Sheet(640, 900, "#28352f")
    s.disc(470, 170, 74, "#f0e2ae")
    s.disc(440, 152, 66, "#28352f")
    for i in range(6):
        star(s, 80 + i * 62, 120 + (i * 97) % 150, 9 + i % 3 * 4, "#f0e2ae")
    for row in range(3):
        y = 360 + row * 130
        s.rect(50, y + 98, 540, 12, "#7e8b72")
        for column in range(4):
            x = 62 + column * 132
            c = ["#b98a55", "#8f9a86", "#a56a44"][(row + column) % 3]
            s.rect(x, y + 10, 118, 88, c, 4)
            s.rect(x - 4, y + 2, 126, 20, c, 4)
            s.rect(x + 22, y + 36, 74, 48, CREAM, 3)
            opened = (row, column) == (1, 2)
            for eye in (44, 74):
                if opened:
                    s.disc(x + eye, y + 55, 8, INK)
                    s.disc(x + eye + 2, y + 52, 2.4, "#ffffff")
                else:
                    s.arc(x + eye, y + 51, 8, 20, 160, INK, 3)
            s.arc(x + 59, y + 68, 5, 20, 160, INK, 2.5)
    s.text("QUIET, PLEASE", 802, 66, "serif_bold", "#f0e2ae")
    s.text("Put them back where they were sleeping.", 856, 25, "serif", "#cfd3b8")
    s.save("resting")


def evening_star():
    s = Sheet(640, 900, "#1d2b46")
    s.fade(0, 640, "#141d38", "#d9824a")
    star(s, 455, 160, 74, "#fff0c0")
    s.disc(100, 700, 390, "#2b3a33", 170)
    s.disc(560, 720, 380, "#1e2b27", 150)
    s.shape([(180, 560), (180, 460), (260, 400), (340, 460), (340, 560)], "#15120f")
    s.rect(300, 402, 18, 46, "#15120f")
    for x, y in ((202, 480), (285, 480), (202, 520)):
        s.rect(x, y, 26, 26, "#ffd27a")
    s.rect(272, 512, 26, 48, "#3b281c")
    s.rect(0, 660, 640, 240, CREAM)
    for i, c in enumerate((RUST, GOLD, TEAL)):
        s.rect(0, 648 + i * 11, 640, 11, c)
    s.text("Someone is up.", 730, 62, "script", BROWN)
    s.text("VESPER MUTUAL", 798, 44, "bold", INK)
    s.text("Household, fire and life since 1871", 846, 24, "serif", BROWN)
    s.save("evening_star")


def tubes():
    """A map of the message tubes, drawn like a subway map."""
    s = Sheet(900, 640, "#f0ead8")
    s.text("VESPER MUTUAL MESSAGE TUBES", 48, 38, "bold", INK)
    lines = [(RUST, [(110, 180), (320, 180), (420, 280), (420, 430), (560, 430)]),
             (TEAL, [(110, 330), (270, 330), (320, 280), (590, 280), (700, 170), (800, 170)]),
             (GOLD, [(210, 500), (420, 500), (560, 430), (700, 430), (790, 340)])]
    for c, path in lines:
        s.line(path, c, 15)
    s.line([(790, 340), (830, 410), (830, 520)], "#a9a08c", 5)
    for x, y, letter, name in ((110, 180, "A", "Reception"), (110, 330, "B", "Typing"), (420, 280, "C", "Brandt"), (800, 170, "D", "Computers"),
                               (560, 430, "E", "Workroom"), (210, 500, "F", "Reading room")):
        s.disc(x, y, 25, INK)
        s.disc(x, y, 19, "#f0ead8")
        s.text(letter, y, 26, "bold", INK, x)
        s.text(name, y + 42, 22, "sign", INK, x)
    s.disc(830, 520, 14, "#a9a08c")
    s.text("Not in service", 552, 20, "sign", "#8b826e", 815)
    s.text("Average trip: 9 seconds.  Longest trip: still going.", 608, 22, "sign", BROWN)
    s.save("tubes")


def palm_night():
    s = Sheet(640, 900, "#f2a65a")
    s.fade(0, 560, "#3a2a5c", "#f2a65a")
    s.disc(320, 430, 150, "#ffd36e")
    for i in range(7):
        s.rect(150, 440 + i * 20, 340, 3 + i * 1.6, "#e88a55")
    s.fade(560, 700, "#2b6f78", "#153f4c")
    for x, y, h, lean in ((120, 720, 430, 50), (520, 740, 350, -40)):
        top = (x + lean, y - h)
        s.line([(x, y), (x + lean * 0.35, y - h * 0.55), top], "#1b1216", 15)
        for k in range(8):
            a = math.radians(-200 + k * 32)
            tip = (top[0] + 130 * math.cos(a), top[1] + 74 * math.sin(a) + 46)
            middle = (top[0] + 72 * math.cos(a), top[1] + 74 * math.sin(a) - 6)
            s.shape([top, (middle[0], middle[1] - 10), tip, (middle[0], middle[1] + 14)], "#1b1216")
    s.rect(0, 700, 640, 200, "#1b1216")
    s.text("San Telmo", 770, 92, "script", "#ffd36e")
    s.text("FLY THERE TONIGHT.  WAKE UP THERE ALREADY.", 846, 25, "sign", CREAM)
    s.save("san_telmo")


def staff():
    """Clerks of the month for 1986. October has a name and no face."""
    s = Sheet(900, 640, "#4a2f1c")
    s.text("CLERK OF THE MONTH", 52, 46, "bold", "#e8c987")
    s.text("1986", 96, 28, "serif", "#e8c987")
    months = [("JANUARY", "I. Okafor"), ("FEBRUARY", "L. Dorsey"), ("MARCH", "M. Sloan"), ("APRIL", "W. Pruitt"), ("MAY", "I. Okafor"),
              ("JUNE", "A. Reyes"), ("JULY", "L. Dorsey"), ("AUGUST", "I. Okafor"), ("SEPTEMBER", "Ivy"), ("OCTOBER", "Ivy")]
    skins, hairs = ["#8a5a3c", "#e0b48e", "#d8a67e", "#e6bf9c"], ["#1d1410", "#6b4422", "#8a8078", "#3b2618"]
    look = {"I. Okafor": 0, "L. Dorsey": 1, "M. Sloan": 2, "W. Pruitt": 3, "A. Reyes": 1}
    for i, (month, who) in enumerate(months):
        x, y = 60 + i % 5 * 160, 130 + i // 5 * 240
        s.rect(x, y, 140, 220, "#b08a44", 3)
        s.rect(x + 8, y + 8, 124, 146, "#93a5a6")
        if who != "Ivy":
            k = look[who]
            s.shape([(x + 22, y + 154), (x + 34, y + 116), (x + 106, y + 116), (x + 118, y + 154)], [RUST, TEAL, GOLD, BROWN][k])
            s.rect(x + 60, y + 92, 20, 32, skins[k])
            s.disc(x + 70, y + 66, 35, hairs[k], 38 + (12 if k in (0, 2) else 0))
            s.disc(x + 70, y + 76, 24, skins[k], 30)
            s.rect(x + 46, y + 40, 48, 16, hairs[k], 8)
            for side in (-1, 1):
                s.disc(x + 70 + side * 10, y + 74, 2.6, INK)
            s.arc(x + 70, y + 86, 9, 25, 155, "#6a2a1c", 2.4)
        elif month == "SEPTEMBER":  # The chair, a moment too late.
            s.rect(x + 42, y + 62, 56, 58, BROWN, 8)
            s.rect(x + 36, y + 122, 68, 14, RUST, 5)
            s.rect(x + 67, y + 136, 6, 18, INK)
        else:
            s.rect(x + 8, y + 8, 124, 146, "#d9d4c4")
        s.text(month, y + 174, 16, "bold", INK, x + 70)
        s.text(who, y + 200, 20, "typed", INK, x + 70)
    s.save("staff", 3.0)


def months():
    """The wall calendar. It is well filled in, for a month nobody has reached."""
    notes = {10: {3: "payday", 17: "payday", 13: "holiday", 22: "tubes cleaned", 31: "party?"},
             11: {3: "Ivy starts", 10: "Ivy starts", 17: "Ivy starts", 24: "Ivy starts", 27: "holiday"}, 12: {}}
    for month in (10, 11, 12):
        s = Sheet(600, 860, "#f4ecd8")
        if month == 10:
            s.fade(0, 360, "#dfae62", "#c8703a")
            for i in range(9):
                x = 40 + i * 66
                s.rect(x - 5, 190, 10, 150, BROWN)
                s.disc(x, 180 + i % 3 * 22, 46, [RUST, GOLD, "#8f3a20"][i % 3], 66)
        elif month == 11:
            s.fade(0, 360, "#8b97a0", "#c9c3b0")
            for i in range(7):
                x = 50 + i * 84
                s.line([(x, 350), (x + 4, 190)], BROWN, 8)
                for k in (-1, 1):
                    s.line([(x + 3, 250), (x + 38 * k, 180)], BROWN, 4)
                    s.line([(x + 4, 215), (x + 24 * k, 140)], BROWN, 3)
        else:
            s.fade(0, 360, "#e4e6e4", "#f4f3ec")
        s.rect(0, 330, 600, 30, "#6d5a34" if month < 12 else "#ffffff")
        s.text(f"{calendar.month_name[month].upper()} 1986", 404, 46, "serif_bold", INK)
        for d, name in enumerate("SMTWTFS"):
            s.text(name, 448, 20, "bold", RUST, 60 + d * 80)
        for w, week in enumerate(calendar.Calendar(6).monthdayscalendar(1986, month)):
            for d, day in enumerate(week):
                x, y = 22 + d * 80, 466 + w * 62
                s.rect(x, y, 77, 59, "#e6dabd")
                if day and month < 12:
                    s.text(str(day), y + 14, 19, "serif", INK, x + 16)
                    if day in notes[month]:
                        s.text(notes[month][day], y + 41, 19, "hand", "#25408f", x + 38, wide=0.12)
                if month == 10 and 0 < day < 17:
                    s.line([(x + 12, y + 50), (x + 66, y + 10)], "#a83a28", 2.4)
        s.save(f"month_{month}", 3.0)


def photos():
    """Small pictures for desks, in the colors of old prints."""
    def finish(s, name):
        s.image = s.image.filter(ImageFilter.GaussianBlur(1.6))
        s.save(name, 6.0)
    s = Sheet(300, 220)
    s.fade(0, 110, "#a9c4c8", "#e8dcb8")
    s.fade(110, 150, "#5f8f92", "#86a99c")
    s.rect(0, 150, 300, 70, "#dcc08c")
    for x, h, c in ((110, 84, RUST), (150, 92, TEAL), (186, 54, GOLD)):
        person(s, x, 200, h, c)
        s.disc(x, 200 - h * 0.9, h * 0.1, "#d8a67e")
    finish(s, "photo_beach")
    s = Sheet(300, 220, "#7c9a62")
    s.fade(0, 90, "#b9cfd0", "#dfe0c0")
    s.disc(150, 150, 58, "#8a5a34", 42)
    s.disc(212, 104, 30, "#8a5a34", 27)
    s.disc(236, 112, 17, "#a8794e", 12)
    s.disc(250, 108, 6, INK)
    s.disc(196, 112, 12, "#5d3a20", 24)
    s.disc(218, 97, 3.6, INK)
    for x in (112, 134, 172, 194):
        s.rect(x, 165, 14, 44, "#8a5a34", 5)
    s.line([(96, 138), (66, 96)], "#8a5a34", 11)
    finish(s, "photo_dog")
    # The office party. Everybody has turned toward the empty place at the end.
    s = Sheet(300, 220, "#b98f58")
    s.rect(0, 150, 300, 70, "#6a3f24")
    for i, c in enumerate((RUST, TEAL, GOLD, BROWN, "#8c9a78")):
        person(s, 38 + i * 38, 196, 96 - i % 2 * 8, c)
        s.disc(38 + i * 38 + 1, 196 - (96 - i % 2 * 8) * 0.9, 9.5, "#d8a67e")
        s.disc(38 + i * 38 - 3, 196 - (96 - i % 2 * 8) * 0.94, 9, "#3b2618")
    s.rect(232, 154, 46, 7, "#efe3c6")
    s.rect(240, 140, 30, 14, "#f0d8d0", 3)
    finish(s, "photo_party")


if __name__ == "__main__":
    moral("patience", "PATIENCE", "It will be with you shortly.", patience)
    moral("diligence", "DILIGENCE", "Someone always stays to finish.", diligence)
    moral("teamwork", "TEAMWORK", "Many hands. Count them.", teamwork)
    for draw in (almost_friday, lift, hatch, no_drinks, resting, evening_star, tubes, palm_night, staff, months, photos):
        draw()
