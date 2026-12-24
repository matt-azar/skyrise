#!/usr/bin/env python3
"""Draws the radio station's posters and stickers into art/textures/radio_prints.webp.

  tools/floors/radio/prints.py

Needs Pillow. Twelve posters of 512 by 720 stand four to a row. The strip below
them holds eight stickers of 256 by 128. game/props/radio/decor.gd shows them.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "art/textures/radio_prints.webp"
S = 2 # Drawn larger, then shrunk, for smooth edges.
W, H = 512, 720
CREAM, ORANGE, RUST, AMBER, TEAL, BROWN, NIGHT = "#efe2c4", "#cf6a30", "#a8431f", "#e9a84a", "#1f4f50", "#2c1a12", "#15263a"


def font(name, points):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(points * S))


class Sheet:
    """A page measured in final pixels."""

    def __init__(self, paper, wide=W, tall=H):
        self.wide, self.tall = wide, tall
        self.image = Image.new("RGB", (wide * S, tall * S), paper)
        self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, w, h, color, radius=0):
        self.draw.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], radius * S, fill=color)

    def disc(self, x, y, r, color, ry=None):
        ry = ry or r
        self.draw.ellipse([(x - r) * S, (y - ry) * S, (x + r) * S, (y + ry) * S], fill=color)

    def ring(self, x, y, r, width, color):
        self.draw.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], outline=color, width=int(width * S))

    def shape(self, points, color):
        self.draw.polygon([(x * S, y * S) for x, y in points], fill=color)

    def line(self, points, color, width):
        self.draw.line([(x * S, y * S) for x, y in points], fill=color, width=int(width * S), joint="curve")

    def text(self, words, y, name, points, color, x=None, anchor="mm", fit=None):
        """One line, centered unless x is given, shrunk to fit the page."""
        fit = fit or self.wide - 56
        while font(name, points).getlength(words) / S > fit:
            points -= 1
        self.draw.text(((self.wide / 2 if x is None else x) * S, y * S), words, color, font(name, points), anchor=anchor)


def skyline(s, base, color, seed, low=60, high=190):
    dice, x = random.Random(seed), 0
    while x < W:
        w, h = dice.randint(34, 74), dice.randint(low, high)
        s.box(x, base - h, w, h + 4, color)
        x += w


def quartet():
    s = Sheet(NIGHT)
    for i, c in enumerate(["#1d3a52", "#27506a", "#e08a3c", "#f0b060", "#f0e2c0"]):
        s.disc(256, 330, 230 - i * 42, c)
    s.box(0, 330, W, 390, NIGHT)
    for i in range(9):
        s.box(90 + i * 7, 352 + i * 13, 332 - i * 14, 5, ["#e08a3c", "#c47838"][i % 2])
    s.text("BLUE HOUR, STANDING", 66, "round", 44, "#f0e2c0")
    s.text("The Ansel Pryor Quartet", 520, "script", 50, "#f0e2c0")
    s.text("LIVE IN THE HALFLIGHT STUDIO", 582, "sign", 30, "#e08a3c")
    s.text("ONE NIGHT ONLY, NIGHTLY", 622, "sign", 26, "#f0e2c0")
    s.text("Five players. Four stools.", 668, "serif", 22, "#9fb3bf")
    return s


def islanders():
    s = Sheet("#0f4f4a")
    s.disc(256, 268, 150, "#f3d9a4")
    for side in (-1, 1):
        s.shape([(256, 300), (256 + side * 40, 210), (256 + side * 190, 130), (256 + side * 205, 230), (256 + side * 120, 312)], "#e4572e")
        s.shape([(256, 305), (256 + side * 110, 325), (256 + side * 140, 400), (256 + side * 60, 420)], "#c03f1e")
        s.disc(256 + side * 140, 215, 24, "#f3d9a4")
        s.disc(256 + side * 140, 215, 12, "#0f4f4a")
        s.line([(256, 240), (256 + side * 26, 170), (256 + side * 66, 146)], "#1a120e", 5)
    s.disc(256, 312, 15, "#1a120e", 80)
    s.text("ARTHUR KELP", 60, "neon", 54, "#f3d9a4")
    s.text("AND HIS ISLANDERS", 500, "round", 36, "#f3d9a4")
    s.box(90, 536, 332, 4, "#e4572e")
    s.text("Moths admitted free", 580, "script", 40, "#e4572e")
    s.text("THE LAGOON ROOM   9 AND 11 PM", 650, "sign", 26, "#f3d9a4")
    return s


def tarrow():
    s = Sheet("#1b1b2f")
    for i in range(10):
        s.box(0, 60 + i * 26, W, 13 + i, ["#d6336c", "#e0563f", "#f08a24"][min(i // 3, 2)])
    s.box(0, 330, W, 390, "#12121f")
    s.shape([(236, 330), (276, 330), (470, 720), (42, 720)], "#2a2a40")
    for i in range(5):
        y, k = 350 + i * i * 13, 1 + i * 0.9
        s.shape([(256 - 2 * k, y), (256 + 2 * k, y), (256 + 3.4 * k, y + 14 * k), (256 - 3.4 * k, y + 14 * k)], "#f0d060")
    s.text("THE VIC TARROW", 190, "bold", 80, "#fff0d0")
    s.text("GROUP", 262, "bold", 80, "#fff0d0")
    s.text("BOTH LANES TOUR", 34, "sign", 30, "#f08a24")
    s.text("Next stop: the next stop", 690, "serif", 24, "#f08a24")
    return s


def dial():
    s = Sheet(CREAM)
    for i, c in enumerate([RUST, ORANGE, AMBER, "#f4d69a"]):
        s.disc(256, 420, 236 - i * 46, c)
    s.disc(256, 420, 52, CREAM)
    s.box(0, 420, W, 300, CREAM)
    for i in range(27):
        s.box(36 + i * 16.5, 440, 3, 34 if i % 4 == 0 else 18, BROWN)
    s.box(480, 426, 6, 70, RUST)
    s.text("KEEP TURNING.", 84, "bold", 92, BROWN)
    s.text("When the numbers run out, there we are.", 536, "serif", 25, BROWN)
    s.text("HALFLIGHT 108.3", 606, "round", 50, RUST)
    s.text("JUST PAST THE END OF THE DIAL", 662, "sign", 26, BROWN)
    return s


def overnight():
    s = Sheet("#17120f")
    s.shape([(330, 0), (420, 0), (512, 470), (60, 470)], "#5a3a1e")
    s.shape([(345, 0), (405, 0), (440, 470), (130, 470)], "#8a5a28")
    s.box(90, 470, 332, 12, AMBER)
    s.box(226, 250, 14, 220, "#0c0908")
    s.box(196, 150, 74, 120, "#0c0908", 34)
    for i in range(6):
        s.box(204, 166 + i * 15, 58, 4, "#5a3a1e")
    s.box(300, 420, 46, 50, "#efe2c4", 6)
    s.ring(352, 442, 14, 5, "#efe2c4")
    s.text("DEL MARROW", 540, "round", 62, CREAM)
    s.text("OVERNIGHT", 602, "sign", 46, AMBER)
    s.text("Back in five.", 662, "script", 40, CREAM)
    return s


def mic():
    s = Sheet(ORANGE)
    s.disc(256, 270, 190, CREAM)
    s.box(186, 120, 140, 230, BROWN, 70)
    for i in range(9):
        s.box(200, 150 + i * 16, 112, 7, ORANGE if i == 4 else "#6a4632")
    s.box(246, 350, 20, 70, BROWN)
    s.box(196, 414, 120, 16, BROWN, 8)
    s.text("SOMEBODY", 510, "bold", 100, CREAM)
    s.text("IS LISTENING", 588, "bold", 82, BROWN)
    s.text("Speak clearly. Leave room for an answer.", 664, "serif", 24, CREAM)
    return s


def rain():
    s = Sheet("#5d6f75")
    dice = random.Random(6)
    for _ in range(170):
        x, y, n = dice.randint(-20, W), dice.randint(-20, 560), dice.randint(20, 64)
        s.line([(x, y), (x - n * 0.22, y + n)], ["#7f9197", "#8fa0a5", "#4c5c62"][dice.randrange(3)], 2.5)
    s.disc(256, 330, 9, "#f1efe6")
    for i in range(3):
        s.ring(256, 330, 42 + i * 40, 3, "#f1efe6")
    s.text("RAIN, WITH", 86, "bold", 84, "#f1efe6")
    s.text("ONE NOTE", 162, "bold", 84, "#f1efe6")
    s.box(0, 580, W, 140, "#23343a")
    s.text("FIELD RECORDINGS, VOLUME SIX", 622, "sign", 30, "#f1efe6")
    s.text("Listen for the note. It is listening for you.", 672, "serif", 23, "#aebcc0")
    return s


def newsroom():
    s = Sheet("#ddd0b0")
    s.box(0, 0, W, 180, TEAL)
    s.text("THE NEWS,", 62, "serif_bold", 74, CREAM)
    s.text("MOSTLY", 134, "serif_bold", 74, AMBER)
    for i in range(7):
        s.box(96 + i * 6, 226 + i * 6, 290, 220, "#cfc19c" if i % 2 else "#efe6cc")
        s.box(96 + i * 6, 226 + i * 6, 290, 2, "#8a7c5c")
    for i in range(8):
        s.box(156, 290 + i * 17, [230, 210, 236, 180, 226, 196, 232, 120][i], 6, BROWN)
    s.text("WEEKNIGHTS AT SIX", 560, "sign", 44, BROWN)
    s.text("We read all of it. Some of it", 624, "serif", 25, BROWN)
    s.text("happens afterward.", 656, "serif", 25, BROWN)
    return s


def tower():
    s = Sheet("#d98a3e")
    for i in range(12):
        s.box(0, i * 48, W, 24, "#e2a050")
    s.disc(256, 190, 92, "#f4dca0")
    skyline(s, 560, "#7a3a1c", 3, 60, 200)
    skyline(s, 600, "#3c1d12", 9, 40, 150)
    s.box(0, 600, W, 120, "#2c140c")
    s.shape([(256, 90), (300, 600), (212, 600)], "#2c140c")
    for i in range(9):
        y = 180 + i * 46
        half = (y - 90) * 44 / 510
        s.line([(256 - half, y), (256 + half * 1.1, y + 46)], "#d98a3e", 3)
    s.disc(256, 88, 9, "#d8261c")
    s.text("52 FLOORS UP", 640, "bold", 56, "#f4dca0")
    s.text("and carrying farther than it should", 688, "serif", 25, "#d98a3e")
    return s


def telephone():
    s = Sheet(TEAL)
    s.box(96, 200, 320, 90, CREAM, 44)
    s.box(96, 240, 90, 74, CREAM, 20)
    s.box(326, 240, 90, 74, CREAM, 20)
    s.shape([(176, 310), (336, 310), (400, 470), (112, 470)], CREAM)
    s.disc(256, 392, 62, TEAL)
    for i in range(10):
        a = math.radians(30 + i * 30)
        s.disc(256 + 42 * math.cos(a), 392 + 42 * math.sin(a), 9, ORANGE if i == 3 else CREAM)
    s.text("WE HAVE FOUR LINES", 84, "bold", 66, CREAM)
    s.text("Please call three of them.", 146, "script", 36, AMBER)
    s.text("CALL-INS ALL NIGHT", 556, "sign", 44, CREAM)
    s.text("HALFLIGHT 108.3", 620, "round", 40, AMBER)
    s.text("The operator is not required.", 672, "serif", 23, CREAM)
    return s


def foley():
    s = Sheet("#e4d3a8")
    for i in range(24):
        a, b = math.radians(i * 15), math.radians(i * 15 + 7.5)
        s.shape([(256, 300), (256 + 560 * math.cos(a), 300 + 560 * math.sin(a)), (256 + 560 * math.cos(b), 300 + 560 * math.sin(b))], "#d8b878")
    s.shape([(290, 110), (170, 330), (244, 330), (206, 500), (354, 262), (272, 262), (340, 110)], RUST)
    s.box(0, 0, W, 92, BROWN)
    s.box(0, 540, W, 180, BROWN)
    s.text("PLAYS WITHOUT PLAYERS", 47, "bold", 58, CREAM)
    s.text("LIVE RADIO DRAMA", 590, "round", 46, AMBER)
    s.text("Eight seats. Always full, says Winifred Pell.", 642, "serif", 23, CREAM)
    s.text("THURSDAYS, AND WHEN ASKED", 682, "sign", 25, AMBER)
    return s


def eye_chart():
    s = Sheet("#f0ead8")
    s.text("KNOW YOUR", 62, "bold", 66, "#c8391f")
    s.text("EQUIPMENT", 120, "bold", 66, "#c8391f")
    for i, (words, points) in enumerate((("H", 120), ("A L", 92), ("F L I", 72), ("G H T", 56), ("1 0 8 . 3", 42), ("c a n  y o u", 28), ("s t i l l  h e a r  t h i s", 18))):
        s.text(words, [220, 318, 404, 474, 530, 574, 608][i], "sign", points, "#1d1d1b")
    s.box(40, 640, 432, 3, "#c8391f")
    s.text("Meridian Stereo Test Record. Side One.", 674, "serif", 22, "#1d1d1b")
    return s


def sticker(paper, ink, big, small, face="round"):
    s = Sheet("#000000", 256, 128)
    s.box(0, 0, 256, 128, paper)
    s.box(6, 6, 244, 116, ink, 14)
    s.box(10, 10, 236, 108, paper, 11)
    s.text(big, 52, face, 40, ink, fit=214)
    s.text(small, 94, "sign", 20, ink, fit=214)
    return s


POSTERS = [quartet, islanders, tarrow, dial, overnight, mic, rain, newsroom, tower, telephone, foley, eye_chart]
STICKERS = [(CREAM, RUST, "108.3", "HALFLIGHT"), (ORANGE, CREAM, "STAY UP", "HALFLIGHT 108.3"), (TEAL, AMBER, "LINE 4", "I NEVER CALLED"),
            (BROWN, AMBER, "DEAD AIR", "0 DAYS WITHOUT"), (AMBER, BROWN, "FAR OUT", "PAST THE END OF THE DIAL"),
            (NIGHT, CREAM, "IVY WAS", "ALREADY HERE"), (RUST, CREAM, "LOUDER", "NO, QUIETER"), (CREAM, TEAL, "MOTHS", "ADMITTED FREE")]


def main():
    whole = Image.new("RGB", (4 * W, 3 * H + 128))
    for i, make in enumerate(POSTERS):
        whole.paste(make().image.resize((W, H), Image.LANCZOS), (i % 4 * W, i // 4 * H))
    for i, about in enumerate(STICKERS):
        whole.paste(sticker(*about).image.resize((256, 128), Image.LANCZOS), (i * 256, 3 * H))
    whole.save(OUT, quality=86, method=6)
    print(OUT, OUT.stat().st_size // 1024, "KB")


main()
