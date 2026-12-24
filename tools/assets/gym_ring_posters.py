#!/usr/bin/env python3
"""Draws the boxing room's fight cards and the studio's posters. Needs Pillow."""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/gym_ring"
W, H, S = 600, 900, 3
WHITE, INK, ORANGE, SKY, COBALT, YELLOW = "#f1ece0", "#1c2b4a", "#e4572e", "#7fb9e0", "#1f57b8", "#f2b632"


class Sheet:
    def __init__(self, paper):
        self.image = Image.new("RGB", (W * S, H * S), paper)
        self.pen = ImageDraw.Draw(self.image)

    def rect(self, x0, y0, x1, y1, color):
        self.pen.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=color)

    def disc(self, x, y, r, color):
        self.pen.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=color)

    def arc(self, x, y, r, width, a0, a1, color):
        """A band whose outside radius is r. Degrees run clockwise from east."""
        self.pen.arc([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], a0, a1, fill=color, width=round(width * S))

    def bar(self, points, width, color):
        """A thick line with round joints and ends."""
        self.pen.line([(x * S, y * S) for x, y in points], fill=color, width=round(width * S), joint="curve")
        for x, y in points:
            self.disc(x, y, width / 2, color)

    def shape(self, points, color):
        self.pen.polygon([(x * S, y * S) for x, y in points], fill=color)

    def text(self, words, x, y, size, color, font="round", widest=None, anchor="lm"):
        face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), round(size * S))
        while widest and face.getlength(words) > widest * S:
            size -= 1
            face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), round(size * S))
        self.pen.text((x * S, y * S), words, font=face, fill=color, anchor=anchor)

    def save(self, name):
        OUT.mkdir(parents=True, exist_ok=True)
        self.image.resize((W, H), Image.LANCZOS).save(OUT / f"{name}.jpg", quality=90)


def stairs():
    p = Sheet(ORANGE)
    for i in range(7): # A flight that leaves the paper.
        p.rect(60 + i * 80, 700 - i * 74, W, 774 - i * 74, INK)
    p.disc(172, 414, 62, WHITE)
    p.bar([(172, 504), (172, 594)], 58, WHITE)
    p.bar([(200, 520), (272, 484)], 34, WHITE)
    p.disc(288, 474, 32, YELLOW)
    p.text("KEHOE", 40, 82, 118, WHITE, widest=520)
    p.text("vs. THE STAIRS", 42, 176, 62, INK, widest=516)
    p.rect(0, 774, W, H, WHITE)
    p.text("20 FLOORS. 1 KNEE. NO ELEVATOR.", 40, 816, 28, INK, "bold", 520)
    p.text("Saturday, March 9, 1974    Lapwing Athletic Club", 40, 858, 22, INK, "sign", 520)
    p.save("fight_stairs")


def gerald():
    p = Sheet(INK)
    for i, color in enumerate((ORANGE, YELLOW, WHITE)):
        p.arc(300, 470, 290 - i * 44, 32, 180, 360, color)
    p.disc(300, 420, 82, WHITE)
    p.shape([(190, 540), (410, 540), (372, 760), (228, 760)], WHITE)
    p.bar([(204, 566), (110, 610), (128, 520)], 40, WHITE)
    p.bar([(396, 566), (490, 610), (472, 520)], 40, WHITE)
    p.disc(128, 504, 46, ORANGE)
    p.disc(472, 504, 46, ORANGE)
    p.bar([(270, 414), (284, 414)], 7, INK)
    p.bar([(316, 414), (330, 414)], 7, INK)
    p.bar([(282, 454), (318, 454)], 7, INK)
    p.rect(0, 754, W, H, ORANGE)
    p.text("GERALD", 40, 82, 118, WHITE, widest=520)
    p.text("vs. EVERYBODY", 42, 814, 66, WHITE, widest=516)
    p.text("Nightly. Never lost. Never left.", 44, 868, 25, INK, "bold", 516)
    p.save("fight_gerald")


def tuesday():
    p = Sheet(WHITE)
    p.rect(0, 0, W, 250, ORANGE)
    p.text("TUESDAY", 40, 84, 110, WHITE, widest=520)
    p.text("FIGHT CARD", 42, 182, 74, INK, widest=516)
    rows = [("MARROW", "OKORO", "3 rounds, then dinner"), ("FENN", "KEHOE", "She floats. He does not."),
            ("BELL", "MR. ABEL", "Arm wrestling. Seated."), ("NO. 0064", "TO BE FOUND", "Bring your own light.")]
    for i, (left, right, note) in enumerate(rows):
        y = 316 + i * 128
        p.text(left, 44, y, 44, INK, "bold", 220)
        p.text(right, 556, y, 44, INK, "bold", 220, "rm")
        p.disc(300, y, 27, ORANGE)
        p.text("vs", 300, y, 27, WHITE, "round", anchor="mm")
        p.text(note, 300, y + 48, 25, COBALT, "sign", anchor="mm")
        if i < 3:
            p.rect(44, y + 78, 556, y + 82, INK)
    p.rect(0, 830, W, H, INK)
    p.text("BELL AT 8:00. LIGHTS OUT AT 10:00.", 300, 866, 26, WHITE, "bold", 520, "mm")
    p.save("fight_tuesday")


def breathe():
    p = Sheet(WHITE)
    for i, color in enumerate((SKY, WHITE, SKY, WHITE, SKY, WHITE, COBALT)):
        p.disc(300, 420, 264 - i * 38, color)
    p.text("in", 300, 420, 40, WHITE, "round", anchor="mm")
    p.text("BREATHE", 300, 770, 100, INK, "round", 500, "mm")
    p.text("The rest of it can wait.", 300, 838, 27, COBALT, "sign", anchor="mm")
    p.save("studio_breathe")


def bend():
    p = Sheet(SKY)
    p.disc(420, 236, 132, YELLOW)
    # Somebody folded over their own feet.
    p.bar([(150, 690), (212, 470), (268, 408)], 66, WHITE)
    p.bar([(268, 408), (350, 398), (420, 470), (436, 566)], 66, WHITE)
    p.disc(440, 626, 46, WHITE)
    p.bar([(398, 470), (330, 600), (222, 690)], 30, WHITE)
    p.rect(0, 716, W, H, INK)
    p.text("BEND", 40, 790, 118, WHITE, widest=340)
    p.text("a little.", 372, 800, 46, SKY, "round", 200)
    p.text("Studio, level 18. Shoes stay outside.", 42, 862, 24, WHITE, "sign", 516)
    p.save("studio_bend")


for draw in (stairs, gerald, tuesday, breathe, bend):
    draw()
