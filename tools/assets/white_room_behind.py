#!/usr/bin/env python3
"""Draws the papers of the white room's makers into art/white_room_behind: their plans of
the suite, the wall of questions and the labels in the stores.

  tools/assets/white_room_behind.py && tools/assets/compress.py art/white_room_behind
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/white_room_behind"
BLUE, LINE, RED = "#1e3c56", "#cfe0ea", "#f0907c"
dice = random.Random(21)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def wrap(draw, text, face, width):
    lines, line = [], ""
    for word in text.split():
        tried = f"{line} {word}".strip()
        if draw.textlength(tried, font=face) > width and line:
            lines.append(line)
            line = word
        else:
            line = tried
    return lines + [line]


class Plan:
    """A blueprint, drawn at twice the size, with polite corrections in red."""

    def __init__(self, title, number):
        self.image = Image.new("RGB", (2048, 1440), BLUE)
        self.draw = ImageDraw.Draw(self.image)
        for x in range(0, 2048, 64):
            self.draw.line([(x, 0), (x, 1440)], fill="#24465f", width=2)
        for y in range(0, 1440, 64):
            self.draw.line([(0, y), (2048, y)], fill="#24465f", width=2)
        self.draw.rectangle([40, 40, 2008, 1400], outline=LINE, width=5)
        self.draw.rectangle([1420, 1230, 2008, 1400], outline=LINE, width=5)
        self.draw.text((1450, 1246), title, font=font("sign", 58), fill=LINE)
        self.draw.text((1450, 1328), f"SHEET {number}.  FOR ONE.", font=font("sign_light", 40), fill=LINE)

    def lines(self, points, color=LINE, width=7, close=False):
        points = [tuple(p) for p in points]
        self.draw.line(points + (points[:2] if close else []), fill=color, width=width, joint="curve")

    def box(self, x, y, w, h, width=7, r=0):
        self.draw.rounded_rectangle([x, y, x + w, y + h], radius=r, outline=LINE, width=width)

    def round(self, x, y, r, width=6, ry=None):
        ry = ry or r
        self.draw.ellipse([x - r, y - ry, x + r, y + ry], outline=LINE, width=width)

    def label(self, x, y, text, to=None, size=44, width=560):
        for i, line in enumerate(wrap(self.draw, text, font("sign_light", size), width)):
            self.draw.text((x, y + i * size * 1.2), line, font=font("sign_light", size), fill=LINE)
        if to:
            self.lines([to[0], to[1]], width=3)
            self.draw.ellipse([to[1][0] - 9, to[1][1] - 9, to[1][0] + 9, to[1][1] + 9], fill=LINE)

    def pencil(self, x, y, text, size=66, width=620):
        for i, line in enumerate(wrap(self.draw, text, font("hand", size), width)):
            self.draw.text((x, y + i * size * 0.95), line, font=font("hand", size), fill=RED)

    def size(self, a, b, text):
        """A dimension line with ticks at its ends."""
        self.lines([a, b], width=3)
        for x, y in (a, b):
            self.lines([(x - 14, y + 14), (x + 14, y - 14)], width=4)
        self.draw.text(((a[0] + b[0]) / 2 + 12, (a[1] + b[1]) / 2 + 8), text, font=font("sign_light", 38), fill=LINE)

    def save(self, name):
        self.image.resize((1024, 720), Image.LANCZOS).save(OUT / f"{name}.jpg", quality=88)


def bed():
    p = Plan("THE BED", 1)
    p.box(640, 220, 640, 860, r=20)
    p.box(700, 260, 240, 170, r=50)
    p.box(980, 260, 240, 170, r=50)
    p.lines([(640, 520), (1280, 520)])
    p.lines([(640, 520), (900, 640), (1280, 560)], width=3)
    p.size((640, 1130), (1280, 1130), "2.0 m, or as wide as two")
    p.size((560, 220), (560, 1080), "")
    p.label(110, 560, "LONG ENOUGH", size=40)
    p.label(110, 250, "HEAD END", ((330, 275), (690, 330)))
    p.label(1400, 230, "SECOND HEAD, IN CASE", ((1390, 260), (1230, 340)))
    p.label(1400, 620, "COVER. KEEPS THE BED ON.", ((1390, 650), (1200, 720)))
    p.pencil(110, 760, "Sorry. The legs go underneath. We had them on top.", width=420)
    p.pencil(1400, 860, "It gets in from the side. Please do not leave a slot in the end.", width=540)
    p.save("plan_bed")


def chair():
    p = Plan("THE CHAIR", 2)
    p.lines([(700, 760), (1180, 760), (1180, 700), (700, 700)], close=True)
    p.lines([(1130, 700), (1220, 180), (1280, 190), (1190, 700)], close=True)
    for x in (720, 1150):
        p.lines([(x, 760), (x - 12, 1140), (x + 24, 1140), (x + 36, 760)])
    p.lines([(930, 760), (922, 1140), (960, 1140), (966, 760)], RED, 6)
    for y in (300, 420, 540):
        p.round(1215 + (420 - y) * 0.17, y, 26)
    p.size((610, 700), (610, 1140), "")
    p.label(150, 880, "AS HIGH AS THE LEGS", size=40)
    p.label(1420, 220, "BACK. IT HAS ONE TOO.", ((1410, 250), (1270, 260)))
    p.label(1420, 520, "BUTTONS. THESE DO NOT UNDO.", ((1410, 540), (1220, 430)))
    p.label(150, 300, "THE FOLD GOES HERE", ((500, 340), (1120, 690)))
    p.pencil(720, 1170, "The fifth leg is in case.")
    p.pencil(1420, 780, "It does not live in the chair. It visits. Make it easy to leave.", width=520)
    p.save("plan_chair")


def suite():
    p = Plan("THE ROOM", 3)
    p.box(330, 330, 1300, 720, width=16)
    p.box(1130, 830, 190, 210, r=10)
    p.round(760, 720, 90)
    for a in range(0, 360, 90):
        x, y = 760 + 150 * math.cos(math.radians(a)), 720 + 150 * math.sin(math.radians(a))
        p.box(x - 30, y - 30, 60, 60, width=5)
    p.draw.rectangle([326, 660, 340, 780], fill=BLUE)
    p.draw.arc([210, 660, 450, 900], 270, 360, fill=LINE, width=5)
    p.draw.rectangle([560, 326, 660, 344], fill=BLUE)
    p.draw.rectangle([1300, 326, 1400, 344], fill=BLUE)
    p.lines([(1636, 560), (1636, 800)], RED, 14)
    p.size((330, 240), (1630, 240), "")
    p.label(780, 150, "15.5 m. (IS THAT A LOT?)", size=40)
    p.label(520, 380, "DOOR. LEADS TO CLOTHES.", size=36, width=300)
    p.label(1240, 380, "DOOR. LEADS TO WATER.", size=36, width=300)
    p.label(90, 470, "WAY IN. ALSO WAY OUT. (CONFIRM)", size=36, width=220)
    p.label(1090, 770, "FLAT PLACE", size=34)
    p.pencil(1690, 540, "It thinks this is a mirror. Do not wave.", width=300)
    p.pencil(330, 1080, "No window. We asked for one and were sent a picture of one. We hung it straight.", width=940)
    p.label(560, 940, "WALLS: 4 (WE COUNTED)", size=36)
    p.save("plan_suite")


def supper():
    p = Plan("SUPPER", 4)
    p.round(1000, 640, 330)
    p.round(1000, 640, 230, 4)
    p.round(1000, 640, 90, ry=62)
    for x in (560, 470):
        p.lines([(x, 940), (x, 560)], width=12)
        for dx in (-24, -8, 8, 24):
            p.lines([(x + dx, 560), (x + dx, 440)], width=6)
        p.lines([(x - 24, 560), (x + 24, 560)], width=8)
    p.lines([(1450, 940), (1450, 640), (1490, 480), (1490, 640), (1450, 640)], width=8)
    p.round(1590, 520, 40, 7, 62)
    p.lines([(1590, 582), (1590, 940)], width=12)
    p.lines([(1330, 300), (1350, 200), (1510, 200), (1530, 300), (1430, 330)], close=True)
    p.lines([(1430, 330), (1430, 410)])
    p.label(90, 300, "SMALL RAKES (2). THE LEFT ONE IS SHY.", ((330, 440), (460, 500)), size=40, width=330)
    p.label(1680, 560, "CUP, ON A STICK", size=40, width=280)
    p.label(1620, 230, "THE OTHER CUP, ON THE OTHER STICK", size=40, width=330)
    p.draw.text((1000, 640), "FOOD", font=font("sign_light", 56), fill=LINE, anchor="mm")
    p.label(110, 1050, "THE MIDDLE IS THE FOOD PART", size=40)
    p.pencil(560, 1090, "It starts at the edge. It leaves some. We don't think it is a mistake, so we have not said anything.", width=820)
    p.pencil(1640, 940, "One plate. We checked twice.", width=330)
    p.save("plan_supper")


def questions():
    """Six by three cards on a gray board. The first fourteen can be answered."""
    data = json.loads((ROOT / "data/white_room_behind.json").read_text())
    asked = [q["ask"] for q in data["questions"]] + data["wall"]
    board = Image.new("RGB", (2304, 1152), "#46525a")
    speck = Image.effect_noise((2304, 1152), 26).convert("RGB")
    board = Image.blend(board, speck, 0.08)
    for i, text in enumerate(asked):
        card = Image.new("RGBA", (330, 300), dice.choice(["#e9e4d2", "#dfe6e4", "#eadfc0", "#e2e2dc"]))
        draw = ImageDraw.Draw(card)
        face = font("hand", 50 if len(text) < 40 else 43)
        lines = wrap(draw, text, face, 290)
        for j, line in enumerate(lines):
            draw.text((22, 40 + j * 47), line, font=face, fill="#25356b")
        draw.ellipse([155, 8, 175, 28], fill="#a88f58")
        turned = card.rotate(dice.uniform(-3, 3), Image.BICUBIC, expand=True)
        x, y = 20 + (i % 6) * 384, 30 + (i // 6) * 384
        shade = Image.new("RGBA", turned.size, "#0b1014")
        shade.putalpha(turned.getchannel("A").point(lambda a: a // 2))
        board.paste(shade, (x + 8, y + 12), shade.filter(ImageFilter.GaussianBlur(6)))
        board.paste(turned, (x, y), turned)
    board.save(OUT / "questions.jpg", quality=88)


def labels():
    """Six labels in a row, for boxes and tins that all hold the same thing."""
    sheet = Image.new("RGB", (1536, 384))
    for i, (name, under, back, ink) in enumerate([
            ("CEREAL", "PARTS OF BREAKFAST", "#d9a33c", "#5a1f18"), ("SOUP", "NOW WITH BOWL SHAPE", "#b8432f", "#f3ead2"),
            ("COFFEE", "FOR HOLDING", "#4a342a", "#ecd9b0"), ("BEANS", "MANY", "#4f7a5c", "#f0ead0"),
            ("PEACHES", "NOT PEARS", "#e08a5c", "#fff3df"), ("SUPPER", "ALL OF IT", "#3f5f86", "#eef0ec")]):
        label = Image.new("RGB", (512, 768), back)
        draw = ImageDraw.Draw(label)
        draw.rectangle([26, 26, 486, 742], outline=ink, width=8)
        face = font("bold", 104)
        while draw.textlength(name, font=face) > 420:
            face = font("bold", face.size - 4)
        draw.text((256, 130), name, font=face, fill=ink, anchor="mm")
        draw.text((256, 215), under, font=font("sign_light", 34), fill=ink, anchor="mm")
        draw.ellipse([116, 280, 396, 560], fill=ink)
        draw.pieslice([146, 310, 366, 530], 0, 180, fill=back) # A bowl. It was the only picture they had.
        draw.rectangle([226, 530, 286, 545], fill=back)
        draw.text((256, 625), "CONTAINS: CONTENTS", font=font("sign", 36), fill=ink, anchor="mm")
        draw.text((256, 690), "BEST BEFORE.", font=font("sign_light", 30), fill=ink, anchor="mm")
        sheet.paste(label.resize((256, 384), Image.LANCZOS), (i * 256, 0))
    sheet.save(OUT / "labels.jpg", quality=90)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for make in (bed, chair, suite, supper, questions, labels):
        make()
