#!/usr/bin/env python3
"""Draws the paper of the Desert Comet's back rooms: the notes and marker of the cage, the
photo file of known cheats and the book of tricks. Everybody in it is invented. Needs Pillow.

  tools/casino/back_cards.py && tools/assets/compress.py art/textures/casino_back
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino_back"
FINE = 2
CORAL, GOLD, CREAM, TURQUOISE, TEAL, NIGHT, INK = "#c8452f", "#b8862e", "#ecdcb6", "#2fa39b", "#12595c", "#0f1830", "#2a211a"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size * FINE))


class Sheet:
    def __init__(self, w, h, ground):
        self.w, self.h = w, h
        self.image = Image.new("RGB", (w * FINE, h * FINE), ground)
        self.draw = ImageDraw.Draw(self.image)

    def s(self, points):
        return [(x * FINE, y * FINE) for x, y in points]

    def poly(self, points, fill):
        self.draw.polygon(self.s(points), fill=fill)

    def oval(self, x, y, rx, ry, fill=None, line=None, width=2):
        self.draw.ellipse([(x - rx) * FINE, (y - ry) * FINE, (x + rx) * FINE, (y + ry) * FINE], fill=fill, outline=line, width=width * FINE)

    def box(self, x, y, w, h, fill=None, line=None, width=2, r=0):
        self.draw.rounded_rectangle([x * FINE, y * FINE, (x + w) * FINE, (y + h) * FINE], r * FINE, fill=fill, outline=line, width=width * FINE)

    def line(self, points, fill, width=2):
        self.draw.line(self.s(points), fill=fill, width=int(width * FINE), joint="curve")

    def text(self, x, y, words, name, size, fill, anchor="mm"):
        self.draw.text((x * FINE, y * FINE), words, font=font(name, size), fill=fill, anchor=anchor)

    def wrap(self, x, y, words, name, size, fill, width, gap=1.25):
        face, row = font(name, size), ""
        for word in words.split():
            if face.getlength(row + " " + word) > width * FINE and row:
                self.text(x, y, row, name, size, fill, "lm")
                y, row = y + size * gap, word
            else:
                row = (row + " " + word).strip()
        self.text(x, y, row, name, size, fill, "lm")
        return y + size * gap

    def star(self, x, y, r, fill, points=8, waist=0.16):
        self.poly([(x + math.sin(math.pi * i / points) * q, y - math.cos(math.pi * i / points) * q) for i in range(points * 2)
                   for q in [r * (1 if i % 4 == 0 else 0.58) if i % 2 == 0 else r * waist]], fill)

    def done(self):
        return self.image.resize((self.w, self.h), Image.LANCZOS)


def aged(image, amount=9, seed=1):
    random.seed(seed)
    grain = Image.effect_noise(image.size, amount).convert("RGB")
    image = ImageChops.add(image, grain, 1, -128)
    blot = Image.new("L", image.size, 0)
    d = ImageDraw.Draw(blot)
    w, h = image.size
    for _ in range(26):
        x, y, r = random.uniform(0, w), random.choice([0, h]) + random.gauss(0, 20), random.uniform(20, 90)
        d.ellipse([x - r, y - r, x + r, y + r], fill=random.randint(10, 34))
    return Image.composite(Image.new("RGB", image.size, "#8a6a3c"), image, blot.filter(ImageFilter.GaussianBlur(24)))


# --- Money

def rosette(p, x, y, r, color, petals=9):
    for k in range(4):
        q = r * (1 - k * 0.17)
        p.line([(x + math.cos(a) * q * (1 + 0.13 * math.sin(petals * a + k)), y + math.sin(a) * q * (1 + 0.13 * math.sin(petals * a + k)))
                for a in [math.tau * i / 180 for i in range(181)]], color, 1.4)


def note(value, words, tint, dark):
    p = Sheet(1024, 436, "#f0e6c8")
    for i in range(38): # Fine waves across the ground.
        p.line([(x, 14 + i * 11.4 + 5 * math.sin(x / 38 + i * 0.6)) for x in range(20, 1010, 8)], tint, 0.8)
    p.box(16, 16, 992, 404, line=dark, width=5, r=10)
    p.box(28, 28, 968, 380, line=dark, width=1, r=6)
    for x in range(44, 990, 16):
        if abs(x - 512) > 190:
            p.oval(x, 40, 3, 3, dark)
        if abs(x - 512) > 130:
            p.oval(x, 396, 3, 3, dark)
    for x, y in ((110, 108), (914, 328), (914, 108), (110, 328)):
        rosette(p, x, y, 60, dark)
        p.oval(x, y, 40, 34, "#f0e6c8")
        p.text(x, y, value, "deco", 44 if len(value) < 3 else 38, dark)
    p.oval(512, 222, 152, 134, NIGHT, dark, 5)
    # A comet over the desert.
    random.seed(int(value))
    for _ in range(70):
        a, q = random.uniform(0, math.tau), random.uniform(0, 1) ** 0.5
        p.oval(512 + math.cos(a) * 140 * q, 212 + math.sin(a) * 128 * q, 1.1, 1.1, CREAM)
    for i in range(9):
        p.line([(560, 160), (400 + i * 6, 208 + i * 9)], ["#c9a65a", CREAM][i % 2], 1.6)
    p.star(562, 158, 42, "#f6e3a8")
    p.poly([(512 + 146 * math.cos(a), 222 + 128 * math.sin(a)) for a in [math.pi * i / 40 for i in range(4, 37)]], "#6b3a2a")
    p.poly([(400, 268), (446, 236), (470, 236), (500, 268)], "#8a4a32")
    p.poly([(540, 272), (572, 246), (606, 246), (630, 272)], "#8a4a32")
    p.oval(512, 222, 152, 134, None, dark, 5)
    p.text(512, 56, "THE DESERT COMET", "deco", 30, dark)
    p.text(256, 206, words, "script", 34, dark)
    p.text(256, 244, "COMET DOLLARS", "sign", 24, dark)
    p.text(774, 190, "Good for nothing,", "script", 22, dark)
    p.text(774, 218, "and honored everywhere", "script", 22, dark)
    p.text(774, 246, "within these walls", "script", 22, dark)
    p.text(256, 292, "F. Toll", "hand", 46, "#1f3f6b")
    p.text(256, 324, "CASHIER", "sign_light", 14, dark)
    p.text(768, 288, "DC 0401 %s 62" % value.rjust(3, "0"), "typed", 24, CORAL)
    p.text(512, 382, "PAYABLE UPON ITS RETURN", "sign", 18, dark)
    return aged(p.done(), 7, int(value))


def marker():
    p = Sheet(1024, 436, "#f3ecd6")
    p.box(20, 20, 984, 396, line=TEAL, width=4)
    p.star(100, 96, 56, CORAL)
    p.text(180, 78, "MARKER", "deco", 58, TEAL, "lm")
    p.text(182, 122, "The Desert Comet, the cage", "serif", 24, INK, "lm")
    p.text(980, 80, "200 CHIPS", "typed", 38, CORAL, "rm")
    y = p.wrap(60, 196, "I owe the house two hundred. The house is in no hurry, and neither am I.", "serif", 32, INK, 880)
    p.line([(60, 334), (470, 334)], INK, 1.5)
    p.text(60, 356, "THE PLAYER", "sign_light", 16, INK, "lm")
    p.text(80, 308, "you, evidently", "hand", 46, "#1f3f6b", "lm")
    p.line([(560, 334), (960, 334)], INK, 1.5)
    p.text(560, 356, "FOR THE HOUSE", "sign_light", 16, INK, "lm")
    p.text(580, 308, "F. Toll", "hand", 46, "#1f3f6b", "lm")
    p.text(60, 392, "Interest: none that he would admit to.", "serif_italic", 20, INK, "lm")
    return aged(p.done(), 6, 8)


# --- The photo file. Portraits are cut from flat shapes, as if from colored paper.

def face(p, x, y, spec):
    skin, shade, hair, coat = spec["skin"], spec["shade"], spec["hair"], spec["coat"]
    p.box(x - 92, y - 118, 184, 236, spec.get("wall", "#a9a18c"))
    for i in range(1, 6): # Height marks.
        p.line([(x - 92, y - 118 + i * 40), (x - 76, y - 118 + i * 40)], "#6d6654", 2)
    if spec.get("long"):
        p.poly([(x - 58, y - 40), (x - 66, y + 62), (x + 66, y + 62), (x + 58, y - 40), (x, y - 92)], hair)
    p.poly([(x - 92, y + 118), (x - 78, y + 74), (x - 22, y + 52), (x + 22, y + 52), (x + 78, y + 74), (x + 92, y + 118)], coat)
    p.poly([(x - 20, y + 30), (x + 20, y + 30), (x + 23, y + 62), (x, y + 84), (x - 23, y + 62)], shade)
    if spec.get("tie"):
        p.poly([(x - 9, y + 80), (x + 9, y + 80), (x + 13, y + 118), (x - 13, y + 118)], spec["tie"])
    wide = spec.get("wide", 45)
    p.poly([(x + math.cos(a) * wide * (1 if math.sin(a) < 0 else spec.get("jaw", 0.92)), y - 16 + math.sin(a) * 60) for a in [math.tau * i / 48 for i in range(48)]], skin)
    p.poly([(x + math.cos(a) * wide * 0.98, y - 16 + math.sin(a) * 59) for a in [-math.pi / 2 + math.pi * i / 24 for i in range(25)]] + [(x + 10, y + 42), (x + 16, y - 74)], shade)
    p.oval(x - wide, y - 12, 7, 13, skin)
    p.oval(x + wide, y - 12, 7, 13, shade)
    for side in (-1, 1):
        p.oval(x + side * 18, y - 20, 7, 4.5, "#f4ecd8")
        p.oval(x + side * 18 + spec.get("look", 0), y - 20, 3.6, 4.2, INK)
        p.line([(x + side * 9, y - 32 + spec.get("brow", 0)), (x + side * 28, y - 34)], hair, 4)
    p.poly([(x - 2, y - 20), (x + 10, y + 8), (x - 5, y + 8)], spec.get("nose", shade))
    p.line([(x - 14, y + 23 + spec.get("smile", 0)), (x, y + 26), (x + 15, y + 23 - spec.get("smile", 0) * 0.4)], spec.get("lips", "#7a3a30"), 5 if spec.get("lips") else 3)
    top = spec["top"]
    if top == "bald":
        for side in (-1, 1):
            p.poly([(x + side * wide, y - 44), (x + side * (wide + 9), y - 20), (x + side * (wide + 2), y + 2), (x + side * (wide - 7), y - 20)], hair)
    elif top == "slick":
        p.poly([(x - wide - 3, y - 26), (x - wide + 2, y - 66), (x - 20, y - 88), (x + 24, y - 88), (x + wide, y - 62), (x + wide + 3, y - 26), (x + wide - 8, y - 48), (x - 14, y - 60), (x - wide + 8, y - 44)], hair)
    elif top == "fedora":
        p.oval(x, y - 56, 78, 15, coat)
        p.poly([(x - 46, y - 58), (x - 40, y - 104), (x - 8, y - 96), (x + 36, y - 108), (x + 46, y - 58)], coat)
        p.poly([(x - 46, y - 58), (x - 45, y - 70), (x + 45, y - 70), (x + 46, y - 58)], spec.get("band", CORAL))
    elif top == "wave":
        p.poly([(x - wide - 8, y + 4), (x - wide - 14, y - 40), (x - 34, y - 90), (x + 14, y - 98), (x + 50, y - 78), (x + wide + 14, y - 36), (x + wide + 8, y + 4), (x + wide - 4, y - 40), (x + 6, y - 58), (x - wide + 4, y - 30)], hair)
    elif top == "bun":
        p.oval(x, y - 94, 26, 22, hair)
        p.poly([(x - wide - 4, y - 18), (x - wide + 2, y - 62), (x, y - 86), (x + wide - 2, y - 62), (x + wide + 4, y - 18), (x + 24, y - 54), (x - 24, y - 54)], hair)
    if spec.get("glasses"):
        for side in (-1, 1):
            p.oval(x + side * 18, y - 20, 14, 12, None, INK, 3)
        p.line([(x - 4, y - 20), (x + 4, y - 20)], INK, 3)
    if spec.get("moustache"):
        p.poly([(x - 24, y + 20), (x, y + 11), (x + 24, y + 20), (x, y + 17)], hair)
    if spec.get("pearls"):
        for i in range(9):
            a = math.pi * (0.12 + 0.095 * i)
            p.oval(x + math.cos(a) * 36, y + 44 + math.sin(a) * 34, 5, 5, "#f7f1e2")


FILE = [
    dict(name="ORRIN TULL", alias='"Professor"', does="Marks cards", tell="A smudge of blue on the backs, after he has had a look at them.", leaves="Leaves: a tin of peppermints", item="tin", note="Washes his hands more than he should.",
         look=dict(skin="#d9ab86", shade="#b98663", hair="#8b8577", coat="#4b4438", tie="#1f5f8a", top="bald", glasses=True, brow=-2)),
    dict(name="MABEL FRANE", alias='"The Duchess"', does="Bets late", tell="Chips go down after the cards are up, or the dice are still.", leaves="Leaves: one long glove", item="glove", note="Has never once been sorry.",
         look=dict(skin="#e3b896", shade="#c48f6c", hair="#8e2f20", coat="#1b4f52", top="wave", pearls=True, lips="#b8322a", look=4, smile=2, wide=42)),
    dict(name="WES TEAGUE", alias='"Buttons"', does="Palms chips", tell="A neighbor's bet gets one shorter. His own row gets one longer.", leaves="Leaves: a bag of peanuts", item="peanuts", note="Lovely manners. Count your rings.",
         look=dict(skin="#a8714a", shade="#875536", hair="#231a14", coat="#7a6a3c", band="#2a211a", top="fedora", moustache=True, look=-4, smile=3)),
    dict(name="DEKE HALLORAN", alias='"Sixes"', does="Loads dice", tell="One die of his two comes up six. Every throw, all night.", leaves="Leaves: a rabbit's foot", item="foot", note="The rabbit was not consulted.",
         look=dict(skin="#e0a988", shade="#bd7f60", hair="#b5702c", coat="#8a2f2a", tie=GOLD, top="slick", smile=4, wide=49, jaw=1.0, brow=3)),
    dict(name="LOU PELT", alias="No alias", does="Nothing", tell="Watched for a month. He is only lucky, and loud about it.", leaves="Leaves: a cigar", item="cigar", note="Clean. Stop writing him up.  L.Q.",
         look=dict(skin="#dba27c", shade="#b97d58", hair="#4a3a2c", coat="#39465e", tie=CORAL, top="slick", moustache=True, wide=52, jaw=1.04, smile=3)),
    dict(name="OPAL REYES", alias="No alias", does="Nothing", tell="Knits between hands. We checked the knitting.", leaves="Leaves: a ball of yarn", item="yarn", note="Clean. The scarf fits, thank you.  L.Q.",
         look=dict(skin="#b87f57", shade="#96623f", hair="#d8d2c2", coat="#6b3f63", top="bun", glasses=True, smile=2, wide=42)),
    dict(name="IVY", alias="No other name given", does="Nothing", tell="Every table, one night. We ran the film eleven times. She was only good.", leaves="Leaves: everything but one chip", item="", note="Not a cheat. Kept here so nobody else files her.  G.M.", look=None),
]


def file_card(one):
    p = Sheet(512, 384, "#e9dfc4")
    p.box(8, 8, 496, 368, line="#8d8064", width=2, r=6)
    p.line([(20, 58), (492, 58)], CORAL, 2)
    p.text(24, 36, one["name"], "typed", 27, INK, "lm")
    p.text(488, 38, one["alias"], "typed", 16, INK, "rm")
    if one["look"]:
        face(p, 118, 190, one["look"])
    else:
        p.box(26, 72, 184, 236, "#d9cdae", "#b3a582", 2) # Only the corners of a photograph.
        for x, y, a, b in ((26, 72, 1, 1), (210, 72, -1, 1), (26, 308, 1, -1), (210, 308, -1, -1)):
            p.poly([(x, y), (x + 26 * a, y), (x, y + 26 * b)], INK)
        p.text(118, 190, "did not take", "hand", 34, "#1f3f6b")
    p.text(228, 84, one["does"].upper(), "sign", 23, CORAL if one["does"] != "Nothing" else TEAL, "lm")
    y = p.wrap(228, 116, one["tell"], "typed", 16, INK, 258)
    p.wrap(228, max(y + 12, 226), one["leaves"], "typed", 17, TEAL, 258)
    p.wrap(26, 332, one["note"], "hand", 30, "#1f3f6b", 460, 0.8)
    return aged(p.done(), 6, len(one["name"]))


# --- The book of tricks

def chip(p, x, y, color, r=17):
    p.oval(x, y, r, r, color, INK, 2)
    for i in range(6):
        a = math.tau * i / 6
        p.line([(x + math.cos(a) * r * 0.72, y + math.sin(a) * r * 0.72), (x + math.cos(a) * r * 0.94, y + math.sin(a) * r * 0.94)], CREAM, 5)


def back(p, x, y, daub=False):
    p.box(x - 32, y - 45, 64, 90, "#f4ecd8", INK, 2, 6)
    p.box(x - 26, y - 39, 52, 78, "#8e2630", r=3)
    for i in range(-2, 3):
        p.line([(x - 24, y + i * 15 - 10), (x + 24, y + i * 15 + 10)], "#c98a7a", 1.5)
    if daub:
        for i in range(5):
            p.oval(x + 19 + i % 2 * 3, y - 34 + i * 2, 8 - i * 0.7, 6, "#2a6fc0")


def die(p, x, y, n, r=26):
    p.box(x - r, y - r, r * 2, r * 2, "#c8362c", INK, 2, 8)
    for a, b in {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}[n]:
        p.oval(x + a * r * 0.52, y + b * r * 0.52, 5, 5, "#fff6e0")


def arrow(p, a, b_, color="#1f3f6b"):
    p.line([a, b_], color, 4)
    way = math.atan2(b_[1] - a[1], b_[0] - a[0])
    p.poly([b_, (b_[0] - 16 * math.cos(way - 0.45), b_[1] - 16 * math.sin(way - 0.45)), (b_[0] - 16 * math.cos(way + 0.45), b_[1] - 16 * math.sin(way + 0.45))], color)


def trick(title, words, when, draw):
    p = Sheet(512, 384, "#efe6cd")
    p.box(8, 8, 496, 368, line=TEAL, width=3, r=4)
    p.text(26, 42, title, "deco", 32, TEAL, "lm")
    p.box(26, 70, 460, 150, "#1f6a4c", INK, 2, 6)
    draw(p)
    y = p.wrap(28, 250, words, "serif", 23, INK, 456, 1.2)
    p.wrap(28, max(y + 6, 334), when, "hand", 31, "#1f3f6b", 456, 0.8)
    return aged(p.done(), 6, len(title))


def cover():
    p = Sheet(512, 384, "#5e1c22")
    p.box(18, 18, 476, 348, line="#c9a45a", width=3, r=6)
    p.star(256, 118, 66, "#c9a45a")
    p.text(256, 226, "THE BOOK OF TRICKS", "deco", 36, "#e6c98a")
    p.text(256, 270, "for the use of the Eye", "script", 32, "#e6c98a")
    p.text(256, 330, "PROPERTY OF L. QUILL. SHE KNOWS HOW MANY PAGES.", "sign_light", 14, "#e6c98a")
    return aged(p.done(), 8, 3)


def tricks():
    def daub(p):
        for i, x in enumerate((130, 210, 330, 410)):
            back(p, x, 145, i > 1)
        arrow(p, (462, 90), (440, 108), CREAM)

    def late(p):
        for i in range(3):
            chip(p, 80 + i * 26, 172, CORAL)
        p.text(106, 100, "BEFORE", "sign", 18, CREAM)
        for i in range(5):
            chip(p, 320 + i * 26, 172, CORAL)
        p.text(372, 100, "AFTER", "sign", 18, CREAM)
        arrow(p, (180, 172), (280, 172), CREAM)

    def palm(p):
        for i in range(3):
            p.oval(90 + i * 30, 130, 17, 17, None if i == 2 else GOLD, INK, 2)
        for i in range(6):
            chip(p, 290 + i * 28, 186, "#2fa39b" if i < 5 else GOLD)
        arrow(p, (170, 134), (410, 170), CREAM)

    def load(p):
        for i, (a, b_) in enumerate(((6, 2), (6, 4), (1, 6))):
            die(p, 84 + i * 150, 146, a)
            die(p, 146 + i * 150, 146, b_)

    def clean(p):
        for i, c in enumerate((CORAL, GOLD, TURQUOISE)):
            for j in range(3):
                chip(p, 90 + i * 150 + j * 26, 150, c)

    return [cover(),
            trick("1  Marked cards", "Backs are alike until somebody makes one different. Look at a corner, while the cards are still face down.", "Nobody looks at the back of a card. So do.", daub),
            trick("2  The late bet", "Count the bet when it goes down. Count it again once the cards are up. It should not have grown.", "It is always just two more.", late),
            trick("3  The palmed chip", "One seat's bet shrinks and another seat's row grows. Accuse the row that grew.", "It goes while the cards lie still.", palm),
            trick("4  The loaded die", "A fair pair changes its mind. One of these won't. Watch the same pair for three throws.", "Six is a number. It is not a habit.", load),
            trick("5  All square", "Often there is nothing wrong. A known face can have an honest night. Say so, and mean it.", "The hardest call in the house.  L.Q.", clean)]


def atlas(cards, across, name):
    w, h = cards[0].size
    down = math.ceil(len(cards) / across)
    sheet = Image.new("RGB", (w * across, h * down), "#2a211a")
    for i, card in enumerate(cards):
        sheet.paste(card, (i % across * w, i // across * h))
    sheet.save(OUT / f"{name}.jpg", quality=88)
    print(name, sheet.size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    atlas([file_card(one) for one in FILE], 4, "file")
    atlas(tricks(), 4, "tricks")
    atlas([note("25", "Twenty-Five", "#c9dcc8", "#1d5a45"), note("100", "One Hundred", "#e6cfc0", "#7c2a22"), marker(), note("5", "Five", "#c5d6dc", "#1c4f68")], 1, "money")
