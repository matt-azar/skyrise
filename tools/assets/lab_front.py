#!/usr/bin/env python3
"""Draws the front office's and passages' signs, dials, charts and cards on one sheet.

  tools/assets/lab_front.py

Writes art/textures/lab_front/sheet.png and where each picture is on it to
data/secret_lab/front_sheet.json: {"name": [x, y, width, height in parts of the sheet,
width and height in meters]}. LabFrontKit.picture("name") shows one. Needs Pillow.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIDE, SHRINK = 2048, 0.9 # Lower SHRINK when the sheet is full
IVORY, DARK, PAPER, INK, PEN = "#e9e4d3", "#26282a", "#e8dfc6", "#2b2722", "#2d3d6e"
MAGENTA, YELLOW, ALUMINUM, RED = "#a81f6b", "#e0b01c", "#b9bcbd", "#8f3328"
# The colored lines on the floor, as in tools/floors/lab_front.py
LINES = {"signals": "#5b7387", "files": "#77756b", "hangar": "#a86a3c", "physics": "#93463c", "life": "#667a48", "canteen": "#a98a3e"}
made = {}
dice = random.Random(5)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


class Page:
    """A picture `wide` by `high` meters, drawn at twice its size on the sheet."""

    def __init__(self, name, wide, high, dots, ground=IVORY, border=None):
        self.name, self.wide, self.high = name, wide, high
        dots *= SHRINK
        self.w, self.h = round(wide * dots) * 2, round(high * dots) * 2
        self.image = Image.new("RGB", (self.w, self.h), ground)
        self.draw = ImageDraw.Draw(self.image)
        if border:
            m = round(min(self.w, self.h, 400) * 0.04)
            self.draw.rounded_rectangle([m, m, self.w - m, self.h - m], m * 1.4, outline=border, width=max(2, m // 3))
        made[name] = self

    def text(self, words, x, y, size, color=DARK, face="sign", anchor="mm", wide=None):
        """`x`, `y` and `size` are parts of the height, except x, a part of the width."""
        size *= self.h
        while wide and self.draw.textlength(words, font(face, size)) > wide * self.w:
            size *= 0.97
        self.draw.text((x * self.w, y * self.h), words, fill=color, font=font(face, size), anchor=anchor)

    def line(self, x0, y0, x1, y1, color=DARK, width=0.006):
        self.draw.line([x0 * self.w, y0 * self.h, x1 * self.w, y1 * self.h], fill=color, width=max(1, round(width * self.h)))

    def rect(self, x0, y0, x1, y1, color, outline=None, width=0.004):
        self.draw.rectangle([x0 * self.w, y0 * self.h, x1 * self.w, y1 * self.h], fill=color, outline=outline, width=max(1, round(width * self.h)))

    def age(self, amount=10):
        """Paper that has hung in an office."""
        shade = Image.effect_noise((self.w // 24 + 1, self.h // 24 + 1), 40).resize((self.w, self.h), Image.BICUBIC)
        fine = Image.effect_noise((self.w, self.h), 14)
        dark = Image.new("RGB", (self.w, self.h), "#8d7748")
        mask = Image.blend(shade, fine, 0.4).point(lambda v: max(0, min(255, int((v - 110) * amount / 24))))
        self.image.paste(Image.composite(dark, self.image, mask))
        self.draw = ImageDraw.Draw(self.image)
        return self


def screws(page, inset=0.12):
    for x in (inset * page.h, page.w - inset * page.h):
        r = page.h * 0.045
        page.draw.ellipse([x - r, page.h / 2 - r, x + r, page.h / 2 + r], fill="#a9a797", outline="#6d6a5e")
        page.draw.line([x - r * 0.7, page.h / 2 - r * 0.5, x + r * 0.7, page.h / 2 + r * 0.5], fill="#4c4a42", width=3)


def door(name, number, words, color):
    page = Page(name, 0.62, 0.14, 950, IVORY, "#8b8672")
    page.rect(0.0, 0.0, 0.17, 1.0, color)
    page.text(number, 0.085, 0.5, 0.56, IVORY)
    page.text(words, 0.57, 0.5, 0.42, wide=0.72)


for spec in (("door_hangar", "1", "HANGAR", LINES["hangar"]), ("door_signals", "2", "SIGNALS", LINES["signals"]), ("door_physics", "3", "PHYSICS", LINES["physics"]),
             ("door_life", "4", "LIFE SCIENCES", LINES["life"]), ("door_canteen", "5", "CANTEEN", LINES["canteen"]), ("door_airlock", "0", "WAY OUT", "#4c4a42")):
    door(*spec)

page = Page("office", 1.2, 0.34, 640, "#e6e0cc", "#7c755f")
for r, w in ((0.36, 0.018), (0.31, 0.007)):
    c = page.h / 2
    page.draw.ellipse([c * 1.05 - r * page.h, c - r * page.h, c * 1.05 + r * page.h, c + r * page.h], outline=DARK, width=round(w * page.h))
c = page.h / 2 / page.w * 1.05
page.line(c, 0.3, c, 0.68, width=0.02)
page.line(c - 0.055, 0.36, c + 0.055, 0.36, width=0.018)
page.line(c - 0.03, 0.68, c + 0.03, 0.68, width=0.025)
for side in (-1, 1):
    x = c + side * 0.052
    page.line(x, 0.36, x - 0.018, 0.52)
    page.line(x, 0.36, x + 0.018, 0.52)
    page.draw.chord([(x - 0.022) * page.w, 0.46 * page.h, (x + 0.022) * page.w, 0.58 * page.h], 0, 180, fill=DARK)
page.text("WEIGHTS AND MEASURES", 0.615, 0.38, 0.215, wide=0.68)
page.text("ANNEX   ·   PUBLIC COUNTER   ·   PLEASE RING", 0.615, 0.67, 0.115, face="sign_light", wide=0.68)

# A calendar for November 1962. They went home on the sixteenth, a Friday.
page = Page("calendar", 0.3, 0.42, 900, "#efe9d8")
page.rect(0, 0, 1, 0.2, "#6d6a4d")
page.text("NOVEMBER", 0.5, 0.075, 0.075, "#efe9d8")
page.text("1962", 0.5, 0.15, 0.055, "#efe9d8", "sign_light")
for i, day in enumerate("SMTWTFS"):
    page.text(day, 0.09 + i * 0.137, 0.245, 0.035, "#6d6a4d")
for day in range(1, 31):
    cell = day + 3 # The first was a Thursday.
    x, y = 0.09 + cell % 7 * 0.137, 0.32 + cell // 7 * 0.125
    page.rect(x - 0.066, y - 0.055, x + 0.066, y + 0.065, None, "#b8b09a", 0.002)
    page.text(str(day), x, y, 0.045, RED if cell % 7 == 0 else INK)
    if day <= 16:
        page.line(x - 0.05, y + 0.045 + dice.uniform(-0.01, 0.01), x + 0.05, y - 0.04 + dice.uniform(-0.01, 0.01), PEN, 0.005)
page.text("Dust weights", 0.5, 0.95, 0.045, PEN, "hand")
page.age()

page = Page("equivalents", 0.86, 0.54, 800, PAPER)
page.text("TABLE OF EQUIVALENTS", 0.5, 0.085, 0.085, INK, "serif_bold")
page.line(0.05, 0.15, 0.95, 0.15, INK)
columns = ((("LENGTH", ""), ("3 barleycorns", "1 inch"), ("4 inches", "1 hand"), ("12 inches", "1 foot"), ("3 feet", "1 yard"), ("5½ yards", "1 rod"), ("40 rods", "1 furlong"), ("8 furlongs", "1 mile")),
           (("MEASURE", ""), ("4 gills", "1 pint"), ("2 pints", "1 quart"), ("4 quarts", "1 gallon"), ("2 gallons", "1 peck"), ("4 pecks", "1 bushel"), ("31½ gallons", "1 barrel"), ("2 barrels", "1 hogshead")),
           (("WEIGHT", ""), ("27 11/32 grains", "1 dram"), ("16 drams", "1 ounce"), ("16 ounces", "1 pound"), ("14 pounds", "1 stone"), ("453.592 grams", "1 pound"), ("100 pounds", "1 hundredweight"), ("20 of those", "1 ton")))
for i, rows in enumerate(columns):
    x = 0.05 + i * 0.31
    for j, (left, right) in enumerate(rows):
        y = 0.23 + j * 0.087
        page.text(left, x, y, 0.05 if j == 0 else 0.042, RED if j == 0 else INK, "serif_bold" if j == 0 else "serif", "lm", 0.15)
        page.text(right, x + 0.285, y, 0.042, INK, "serif", "rm", 0.125)
        if j:
            page.line(x, y + 0.042, x + 0.285, y + 0.042, "#b5a88a", 0.002)
page.text("Form 118.  Correct to the edition of 1959.  Memorize where possible.", 0.5, 0.945, 0.034, INK, "typed")
page.age()

page = Page("scale", 0.1, 0.045, 3000, "#efe9d8")
pivot = 0.36 / 0.045 # The pointer turns this many plate heights above.
for i in range(-10, 11):
    a = math.radians(i * 0.62)
    long = 0.34 if i % 5 == 0 else 0.2
    x = lambda r: 0.5 + math.sin(a) * r * page.h / page.w
    y = lambda r: math.cos(a) * r - pivot + 0.86
    page.line(x(pivot), y(pivot), x(pivot - long), y(pivot - long), INK, 0.02 if i % 5 == 0 else 0.012)
    if i % 5 == 0:
        page.text(str(abs(i)), x(pivot - 0.5), y(pivot - 0.5), 0.2, INK, "serif_bold")

page = Page("dial", 0.11, 0.11, 2300, "#17130f")
page.draw.ellipse([4, 4, page.w - 4, page.h - 4], fill="#efe9d8")
letters = ("ABC", "DEF", "GHI", "JKL", "MNO", "PRS", "TUV", "WXY")
for i in range(10):
    a = math.radians(-60 + i * 30) # 1 at the upper right, 0 at the lower right.
    x, y = 0.5 + 0.385 * math.cos(math.radians(60 + i * 27)), 0.5 - 0.385 * math.sin(math.radians(60 + i * 27))
    page.text(str((i + 1) % 10), x, y + 0.012, 0.095, INK, "sign")
    if 1 <= i <= 8:
        page.text(letters[i - 1], x, y - 0.055, 0.042, RED, "sign")

page = Page("directory", 0.17, 0.2, 1800, PAPER)
page.text("INTERNAL LINE", 0.5, 0.07, 0.07, INK, "sign")
for i, (number, who) in enumerate((("1", "Col. Tull"), ("2", "Dr. Vail, Physics"), ("3", "Dr. Halasz, Signals"), ("4", "Dr. Okafor, Life Sci."), ("5", "P. Rourke, Hangar"),
                                   ("6", "E. Crane, Front Off."), ("7", "Sgt. Dell, Canteen"), ("8", "The Time"), ("0", "Announcements"))):
    y = 0.17 + i * 0.083
    page.text(number, 0.1, y, 0.066, RED, "typed", "lm")
    page.text(who, 0.23, y, 0.052, INK, "typed", "lm", 0.72)
page.text("9  not in service", 0.1, 0.935, 0.045, PEN, "hand", "lm")
page.age()

page = Page("alarm", 0.3, 0.12, 1300, YELLOW, MAGENTA)
page.text("TEST ALARM", 0.5, 0.36, 0.34, MAGENTA)
page.text("PULL TO TEST.  THIS IS ONLY A TEST.", 0.5, 0.7, 0.13, MAGENTA, wide=0.82)

page = Page("shower", 0.4, 0.56, 760, IVORY, "#8b8672")
page.text("AIR AND LIGHT", 0.5, 0.11, 0.085, MAGENTA, wide=0.8)
for i, words in enumerate(("Stand on the grate.", "Press the button.", "Turn around when asked.", "Or do not. We cannot", "make you.", "Step off. You are clean.")):
    y = 0.24 + i * 0.1
    page.text(words, 0.21, y, 0.05, face="sign_light", anchor="lm", wide=0.7)
    if i != 4:
        page.text("12344 5"[i] if i < 4 else "5", 0.1, y, 0.07, MAGENTA, anchor="lm")
page.line(0.08, 0.85, 0.92, 0.85, "#8b8672", 0.004)
page.text("It tickles. Dr. Okafor has tried it.", 0.5, 0.905, 0.034, PEN, "hand", wide=0.82)

page = Page("come_in", 0.56, 0.17, 900, IVORY, "#8b8672")
page.text("PLEASE COME IN", 0.5, 0.42, 0.42, wide=0.8)
page.text("Mind the step. There is no step.", 0.5, 0.76, 0.15, face="sign_light", wide=0.8)

page = Page("behind", 0.5, 0.15, 900, IVORY, "#8b8672")
page.text("PLEASE CLOSE THE CABINET", 0.5, 0.4, 0.28, wide=0.86)
page.text("It does not close.   E. C.", 0.5, 0.74, 0.17, PEN, "hand")

page = Page("line_unused", 0.46, 0.12, 900, IVORY, "#8b8672")
page.text("THIS LINE IS NOT IN USE", 0.5, 0.5, 0.33, wide=0.86)


def trefoil(page, cx, cy, r, color):
    box = lambda k: [(cx - k * r) * page.h, (cy - k * r) * page.h, (cx + k * r) * page.h, (cy + k * r) * page.h]
    ground = page.image.getpixel((3, 3))
    for a in (-120, 0, 120):
        page.draw.pieslice(box(1.0), a + 60, a + 120, fill=color)
    page.draw.ellipse(box(0.3), fill=ground)
    page.draw.ellipse(box(0.2), fill=color)


page = Page("trefoil", 0.24, 0.3, 700, YELLOW)
trefoil(page, 0.4, 0.38, 0.3, MAGENTA)
page.text("CAUTION", 0.5, 0.79, 0.12, MAGENTA)
page.text("PROBABLY FINE", 0.5, 0.91, 0.07, MAGENTA)

page = Page("stripes", 0.6, 0.06, 420, YELLOW)
for i in range(-2, 24):
    x = i * page.h * 0.9
    page.draw.polygon([(x, page.h), (x + page.h * 0.45, page.h), (x + page.h * 1.45, 0), (x + page.h, 0)], fill=MAGENTA)

page = Page("days", 1.0, 0.52, 640, IVORY, "#8b8672")
page.text("THIS ANNEX HAS GONE", 0.5, 0.17, 0.13, wide=0.86)
page.text("DAYS WITHOUT A VISITOR", 0.5, 0.73, 0.13, wide=0.86)
page.text("Changed daily by P. Rourke.  Do not help him.", 0.5, 0.88, 0.055, "#5b574c", "sign_light")

page = Page("card", 0.105, 0.068, 3600, "#efe7cf")
page.rect(0, 0, 1, 0.17, MAGENTA)
page.text("CLEARANCE", 0.04, 0.09, 0.12, "#efe7cf", anchor="lm")
page.text("ANNEX  51", 0.96, 0.09, 0.1, "#efe7cf", "sign_light", "rm")
page.rect(0.04, 0.24, 0.24, 0.62, "#cfc6ac", "#6d6a5e", 0.006)
page.text("NO", 0.14, 0.34, 0.07, "#6d6a5e")
page.text("PHOTOGRAPH", 0.14, 0.43, 0.045, "#6d6a5e")
page.text("AVAILABLE", 0.14, 0.51, 0.045, "#6d6a5e")
for i, (left, right) in enumerate((("NAME", "Not given"), ("HOME", "Not given"), ("HEIGHT", "Varies"), ("GOOD UNTIL", "Whenever"))):
    page.text(left, 0.28, 0.27 + i * 0.105, 0.05, "#6d6a5e", "sign_light", "lm")
    page.text(right, 0.5, 0.27 + i * 0.105, 0.075, INK, "typed", "lm")
for i in range(8):
    x = 0.04 + i * 0.1165
    page.rect(x, 0.72, x + 0.104, 0.94, "#f6f0dc", "#8b8672", 0.005)

SHORT = {"weights": "Front office", "field": "Hangar", "flight": "The Article", "spin": "Physics", "signal": "Signals", "life": "Life sciences", "film": "Briefing", "interview": "Interview"}
page = Page("board", 0.78, 0.92, 780, IVORY, "#8b8672")
page.text("CLEARANCES", 0.5, 0.075, 0.066, wide=0.8)
page.text("Lamps light as each room is satisfied.", 0.5, 0.127, 0.027, "#5b574c", "sign_light")
for i, words in enumerate(SHORT.values()):
    y = 0.2 + i * 0.077
    page.line(0.08, y + 0.038, 0.92, y + 0.038, "#c3bca6", 0.0015)
    page.text(str(i + 1), 0.12, y, 0.034, MAGENTA)
    page.text(words.upper(), 0.17, y, 0.034, anchor="lm")
page.text("CARD", 0.24, 0.86, 0.03)
page.text("CLEARED", 0.77, 0.945, 0.024)

page = Page("do_not", 0.3, 0.13, 1100, IVORY, "#8b8672")
page.text("PLEASE DO NOT", 0.5, 0.33, 0.27, wide=0.82)
page.text("PRESS THIS BUTTON", 0.5, 0.67, 0.27, wide=0.82)

page = Page("chairs", 0.62, 0.36, 760, PAPER)
page.text("CHAIRS, ASSORTED (3)", 0.5, 0.17, 0.13, INK, "typed", wide=0.86)
for i, words in enumerate(("We did not know the size.", "Please try them. Take as long as you like.", "A record is kept of which one.")):
    page.text(words, 0.5, 0.37 + i * 0.13, 0.085, INK, "typed", wide=0.88)
page.text("J. Okafor", 0.72, 0.84, 0.14, PEN, "hand")
page.age()

page = Page("clock", 0.3, 0.3, 850, "#efe9d8")
page.draw.ellipse([4, 4, page.w - 4, page.h - 4], outline=INK, width=6)
for i in range(60):
    a = math.radians(i * 6)
    r = 0.4 if i % 5 == 0 else 0.44
    page.line(0.5 + math.sin(a) * r, 0.5 - math.cos(a) * r, 0.5 + math.sin(a) * 0.47, 0.5 - math.cos(a) * 0.47, INK, 0.014 if i % 5 == 0 else 0.005)
for i in range(1, 13):
    a = math.radians(i * 30)
    page.text(str(i), 0.5 + math.sin(a) * 0.33, 0.5 - math.cos(a) * 0.33, 0.11, INK, "sign")

page = Page("yardstick", 0.9144, 0.034, 2000, "#d9b777")
for i in range(36 * 8 + 1):
    x = i / 288
    long = 0.62 if i % 8 == 0 else (0.42 if i % 4 == 0 else (0.3 if i % 2 == 0 else 0.18))
    page.line(x, 0, x, long, INK, 0.04)
    if i % 8 == 0 and 0 < i < 288:
        page.text(str(i // 8), x + 0.004, 0.8, 0.34, INK, "serif_bold")

page = Page("geiger", 0.07, 0.05, 2600, "#efe9d8")
for i in range(21):
    a = math.radians(-50 + i * 5)
    r = 0.62 if i % 5 else 0.55
    k = page.h / page.w
    page.line(0.5 + math.sin(a) * r * k, 0.92 - math.cos(a) * r, 0.5 + math.sin(a) * 0.7 * k, 0.92 - math.cos(a) * 0.7, RED if i > 15 else INK, 0.018 if i % 5 == 0 else 0.009)
for i, words in enumerate(("0", "1", "2", "3", "!")):
    a = math.radians(-50 + i * 25)
    page.text(words, 0.5 + math.sin(a) * 0.45 * page.h / page.w, 0.92 - math.cos(a) * 0.45, 0.12, RED if i == 4 else INK)
page.text("COUNTS", 0.5, 0.74, 0.09, INK, "sign_light")

page = Page("address", 0.36, 0.34, 1100, "#d9d3bf", "#8b8672")
page.text("PUBLIC ADDRESS", 0.5, 0.13, 0.095, wide=0.8)
for i, words in enumerate(("CHIME", "SPEAK", "MUSIC", "REPEAT")):
    page.text(words, 0.2 + i * 0.2, 0.68, 0.05, wide=0.18)
page.text("Nobody is listening. Speak clearly.", 0.5, 0.88, 0.048, "#5b574c", "sign_light", wide=0.84)

page = Page("mail", 0.9, 0.09, 800, IVORY, "#8b8672")
page.text("STAFF MAIL.  PLEASE DO NOT READ THE STAFF'S MAIL.", 0.5, 0.5, 0.36, wide=0.92)

page = Page("standard_weights", 0.24, 0.032, 2000, "#b9995a")
page.text("BRASS WEIGHTS  ·  CLASS C  ·  1 g to 500 g", 0.5, 0.52, 0.5, INK, "serif_bold", wide=0.94)

page = Page("standards", 0.8, 0.07, 900, "#d9d3bf", "#8b8672")
page.text("STANDARDS OF CAPACITY", 0.5, 0.5, 0.5, INK, "serif_bold", wide=0.8)

# A plan of the floor, with the lines
page = Page("plan", 1.2, 0.98, 760, "#ece6d2", "#8b8672")
page.text("GENERAL PLAN OF THE ANNEX", 0.5, 0.07, 0.05, wide=0.86)
scale, left, top = 0.0208, 0.084, 0.11
X = lambda x: left + (x + 20) * scale
Y = lambda z: top + (z + 15) * scale * page.w / page.h
for x0, z0, x1, z1, words, color in (
        (-20, -15, 4, -2.2, "HANGAR", LINES["hangar"]), (4, -8, 20, -2.2, "PHYSICS", LINES["physics"]), (4, -15, 12.5, -8, "CENTRIFUGE", LINES["physics"]), (12.5, -15, 20, -8, "TEST CELL", LINES["physics"]),
        (-20, 1.3, -9.5, 9.3, "SIGNALS", LINES["signals"]), (-20, 9.3, -9.5, 15, "CRATES", LINES["files"]), (-9.5, 7.3, -1.5, 15, "BRIEFING", LINES["files"]),
        (-1.5, 7.3, 4.5, 10.3, "OBSERVATION", LINES["files"]), (-1.5, 10.3, 4.5, 15, "INTERVIEW", LINES["files"]), (4.5, 7.3, 9, 15, "COL. TULL", LINES["files"]),
        (4.5, 1.3, 9, 7.3, "CANTEEN", LINES["canteen"]), (9, 1.3, 20, 9, "LIFE SCIENCES", LINES["life"]), (9, 9, 20, 15, "SPECIMENS", LINES["life"]),
        (-9.5, 1.3, -4.5, 7.3, "AIRLOCK", "#8d8b80"), (-4.5, 1.3, 4.5, 7.3, "FRONT OFFICE", "#8d8b80"), (-20, -2.2, -2, 1.3, "", None), (2, -2.2, 20, 1.3, "", None)):
    soft = tuple(int(int(color[i:i + 2], 16) * 0.35 + 0.65 * v) for i, v in ((1, 236), (3, 230), (5, 210))) if color else "#f6f1e2"
    page.rect(X(x0), Y(z0), X(x1), Y(z1), soft, INK, 0.0035)
    if words:
        page.text(words, X(-0.5 if words == "HANGAR" else (x0 + x1) / 2), Y((z0 + z1) / 2), 0.024 if x1 - x0 > 6 else 0.017, INK, wide=(min(x1 - x0, 8)) * scale * 0.88)
page.rect(X(-2), Y(-2.2), X(2), Y(1.3), "#8d8b80", INK, 0.0035)
page.text("ELEVATOR", X(0), Y(-0.45), 0.016, IVORY)
r = 4.8 * scale
page.draw.ellipse([(X(-9) - r) * page.w, Y(-8.6) * page.h - r * page.w, (X(-9) + r) * page.w, Y(-8.6) * page.h + r * page.w], fill="#f6f1e2", outline=MAGENTA, width=5)
page.text("THE ARTICLE", X(-9), Y(-8.6), 0.018, MAGENTA)
x, y = X(-9.0) * page.w, Y(0.3) * page.h
page.draw.ellipse([x - 11, y - 11, x + 11, y + 11], fill=MAGENTA)
page.text("YOU ARE HERE", X(-9.0) + 0.018, Y(0.3), 0.02, MAGENTA, anchor="lm")
for i, (key, words) in enumerate((("hangar", "Hangar"), ("signals", "Signals"), ("files", "Crates, Briefing"), ("physics", "Physics"), ("canteen", "Canteen"), ("life", "Life Sciences"))):
    x = 0.084 + i % 3 * 0.29
    y = 0.908 + i // 3 * 0.038
    page.rect(x, y - 0.007, x + 0.05, y + 0.007, LINES[key])
    page.text(words, x + 0.062, y, 0.025, face="sign_light", anchor="lm")


def main():
    sheet = Image.new("RGB", (SIDE, SIDE), IVORY)
    places, tops = {}, [4] * SIDE # How far down each column of the sheet is taken.
    for page in sorted(made.values(), key=lambda p: -p.h * p.w):
        w, h = page.w // 2, page.h // 2
        y, x = min((max(tops[x:x + w + 8]), x) for x in range(4, SIDE - w - 8, 4))
        assert y + h + 4 <= SIDE, "the sheet is full at " + page.name
        tops[x:x + w + 8] = [y + h + 8] * (w + 8)
        small = page.image.resize((w, h), Image.LANCZOS)
        # A rim of the same color keeps neighbors out when it is seen from afar.
        sheet.paste(small.resize((w + 6, h + 6)), (x - 3, y - 3))
        sheet.paste(small, (x, y))
        places[page.name] = [round(x / SIDE, 6), round(y / SIDE, 6), round(w / SIDE, 6), round(h / SIDE, 6), page.wide, page.high]
    print("used", max(tops), "of", SIDE)
    folder = ROOT / "art/textures/lab_front"
    folder.mkdir(parents=True, exist_ok=True)
    sheet.save(folder / "sheet.png", optimize=True)
    target = ROOT / "data/secret_lab/front_sheet.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("{\n" + ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in sorted(places.items())) + "\n}\n")


main()
