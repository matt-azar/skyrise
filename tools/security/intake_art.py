#!/usr/bin/env python3
"""Draws the pictures of the security floor's intake, break room and lockers.

  tools/security/intake_art.py

Needs Pillow. It writes to art/textures/security/:
  intake_xray.webp    Eight bags as the X-ray sees them, 512 by 320, four to a row
  intake_prints.webp  Eight posters of 512 by 720, then sixteen signs of 512 by 152

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/security"
S = 2 # Drawn larger, then shrunk, for smooth edges.
SOFT, MIXED, METAL = (244, 170, 96), (128, 190, 120), (70, 110, 205)
PALE = (250, 216, 176)


def font(name, points):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(points * S))


class Xray:
    """A bag on white. Each thing darkens what is behind it, as in the real ones."""

    def __init__(self):
        self.image = Image.new("RGB", (512 * S, 320 * S), (255, 255, 255))

    def lay(self, draw_it, color, edge=True):
        mask = Image.new("L", self.image.size, 0)
        draw_it(ImageDraw.Draw(mask))
        if edge: # Outlines are thicker to look through, so darker.
            inner = mask.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(3))
            rim = ImageChops.subtract(mask, inner).point(lambda v: v * 0.55)
        ink = Image.composite(Image.new("RGB", self.image.size, color), Image.new("RGB", self.image.size, (255, 255, 255)), mask)
        self.image = ImageChops.multiply(self.image, ink)
        if edge:
            dark = tuple(int(c * 0.6) for c in color)
            self.image = ImageChops.multiply(self.image, Image.composite(Image.new("RGB", self.image.size, dark), Image.new("RGB", self.image.size, (255, 255, 255)), rim))

    def box(self, x, y, w, h, color, r=0): self.lay(lambda d: d.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], r * S, fill=255), color)
    def oval(self, x, y, rx, ry, color): self.lay(lambda d: d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=255), color)
    def ring(self, x, y, r, w, color): self.lay(lambda d: d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], outline=255, width=int(w * S)), color, False)
    def line(self, pts, w, color): self.lay(lambda d: d.line([(x * S, y * S) for x, y in pts], fill=255, width=int(w * S), joint="curve"), color, False)
    def shape(self, pts, color): self.lay(lambda d: d.polygon([(x * S, y * S) for x, y in pts], fill=255), color)
    def words(self, text, x, y, points, color, name="sign"): self.lay(lambda d: d.text((x * S, y * S), text, font=font(name, points), fill=255, anchor="mm"), color, False)

    def case(self, x=56, y=62, w=400, h=218, r=18, handle=True):
        self.box(x, y, w, h, PALE, r)
        self.lay(lambda d: d.rounded_rectangle([(x + 5) * S, (y + 5) * S, (x + w - 5) * S, (y + h - 5) * S], r * S, outline=255, width=3 * S), METAL, False)
        if handle:
            self.line([(x + w / 2 - 44, y), (x + w / 2 - 38, y - 22), (x + w / 2 + 38, y - 22), (x + w / 2 + 44, y)], 7, MIXED)
        for at in (0.25, 0.75):
            self.box(x + w * at - 12, y - 4, 24, 14, METAL, 2)


def weekend():
    p = Xray(); p.case()
    for i in range(3): p.box(80 + i * 6, 150 + i * 30, 170, 34, SOFT, 8)
    p.shape([(270, 236), (274, 196), (300, 192), (316, 214), (370, 222), (376, 244), (270, 246)], SOFT) # One shoe.
    p.box(272, 244, 104, 8, MIXED, 3)
    p.oval(396, 130, 34, 34, METAL); p.oval(396, 130, 26, 26, PALE) # The alarm clock.
    p.line([(396, 130), (396, 110)], 4, METAL); p.line([(396, 130), (411, 124)], 5, METAL)
    for x in (376, 416): p.oval(x, 96, 11, 9, METAL)
    p.line([(282, 110), (344, 96)], 6, MIXED); p.box(270, 98, 20, 14, MIXED, 3) # Toothbrush.
    p.line([(100, 92), (160, 84), (220, 98), (240, 120)], 5, SOFT)
    return p


def doctor():
    p = Xray(); p.shape([(70, 280), (86, 110), (150, 66), (362, 66), (426, 110), (442, 280)], PALE)
    p.box(150, 60, 212, 12, METAL, 4); p.line([(210, 60), (222, 32), (290, 32), (302, 60)], 8, MIXED)
    p.line([(140, 120), (150, 190), (180, 220), (230, 210), (250, 160), (240, 120)], 7, MIXED) # A stethoscope.
    p.oval(140, 116, 9, 9, METAL); p.oval(240, 116, 9, 9, METAL); p.line([(196, 222), (210, 256)], 7, MIXED); p.oval(214, 262, 17, 17, METAL)
    for i in range(7): # Spoons, all of them.
        x = 292 + i * 17; p.oval(x, 140 + (i % 3) * 8, 7, 12, METAL); p.line([(x, 150 + (i % 3) * 8), (x + 4, 236)], 4, METAL)
    p.oval(110, 246, 24, 23, SOFT); p.line([(110, 226), (114, 214)], 3, SOFT)
    return p


def trumpet():
    p = Xray(); p.case(40, 80, 432, 184, 40)
    p.shape([(96, 126), (112, 134), (180, 156), (180, 178), (112, 200), (96, 208), (84, 168)], METAL)
    p.line([(176, 167), (398, 167)], 11, METAL); p.line([(210, 167), (200, 200), (216, 218), (330, 218), (346, 200), (334, 167)], 10, METAL)
    for x in (246, 272, 298): p.box(x - 8, 132, 16, 92, METAL, 3); p.box(x - 10, 122, 20, 6, METAL, 2)
    p.shape([(396, 160), (420, 152), (420, 182), (396, 174)], METAL)
    p.oval(420, 226, 14, 12, SOFT); p.words("B", 90, 238, 24, MIXED)
    return p


def groceries():
    p = Xray(); p.shape([(96, 288), (84, 82), (428, 82), (416, 288)], PALE)
    for x in (180, 332): p.line([(x - 40, 82), (x - 30, 40), (x + 30, 40), (x + 40, 82)], 5, SOFT)
    p.oval(170, 206, 44, 58, SOFT) # A pineapple.
    for i in range(5): p.line([(150 + i * 20, 158), (170, 204), (140 + i * 15, 258)], 2, MIXED)
    for a in (-34, -17, 0, 17, 34): p.shape([(162, 152), (178, 152), (170 + a * 1.1, 98 + abs(a) * 0.5)], MIXED)
    p.shape([(242, 278), (242, 168), (256, 146), (256, 112), (272, 112), (272, 146), (286, 168), (286, 278)], MIXED) # A bottle.
    p.shape([(300, 214), (330, 192), (376, 196), (396, 214), (414, 194), (414, 236), (396, 216), (376, 234), (330, 236)], SOFT) # A fish.
    p.line([(316, 214), (396, 214)], 3, MIXED); [p.line([(334 + i * 12, 203), (330 + i * 12, 226)], 2, MIXED) for i in range(5)]; p.oval(318, 210, 3, 3, METAL)
    for i in range(6): p.oval(306 + (i % 3) * 32, 256 + i // 3 * 20 - 6, 13, 10, SOFT)
    return p


def briefcase():
    p = Xray(); p.case(56, 70, 400, 210, 8)
    for i, k in enumerate((0.72, 0.5, 0.33, 0.2)): # Another one inside it, and so on.
        w, h = 400 * k, 210 * k; x, y = 256 - w / 2 + i * 5, 262 - h - i * 6
        p.box(x, y, w, h, SOFT if i % 2 == 0 else PALE, 6 * k + 2)
        p.line([(x + w / 2 - 40 * k, y), (x + w / 2 - 34 * k, y - 18 * k), (x + w / 2 + 34 * k, y - 18 * k), (x + w / 2 + 40 * k, y)], 6 * k + 1, MIXED)
        for at in (0.25, 0.75): p.box(x + w * at - 10 * k, y - 3 * k, 20 * k, 12 * k, METAL, 1)
    p.box(76, 88, 90, 60, SOFT, 4); p.line([(82, 118), (160, 118)], 3, MIXED) # A sandwich.
    return p


def hatbox():
    p = Xray(); p.box(96, 74, 320, 212, PALE, 12); p.box(88, 62, 336, 32, PALE, 8)
    p.oval(256, 236, 132, 22, SOFT); p.shape([(182, 232), (194, 146), (236, 132), (256, 142), (276, 132), (318, 146), (330, 232)], SOFT); p.box(182, 212, 148, 18, MIXED, 2)
    p.line([(300, 214), (336, 150), (330, 112)], 5, SOFT)
    for i in range(7): p.line([(332 - i, 116 + i * 12), (356 - i * 2, 104 + i * 13)], 3, SOFT)
    p.oval(140, 126, 11, 11, METAL); p.line([(140, 126), (140, 112)], 2, PALE)
    return p


def tools():
    """One to search: a crowbar, bolt cutters and a flashlight."""
    p = Xray(); p.case(56, 62, 400, 218, 14)
    p.line([(92, 118), (108, 94), (128, 100), (136, 116), (400, 116), (420, 108)], 11, METAL) # The crowbar.
    p.line([(100, 252), (250, 206), (292, 196)], 11, METAL); p.line([(100, 160), (250, 194), (292, 204)], 11, METAL) # The bolt cutters.
    for y in (252, 160): p.line([(92, y + (3 if y > 200 else -2)), (156, 234 if y > 200 else 173)], 17, MIXED)
    p.oval(264, 200, 13, 13, METAL); p.shape([(286, 190), (326, 176), (350, 196), (292, 200)], METAL); p.shape([(286, 210), (326, 224), (350, 204), (292, 200)], METAL)
    p.box(330, 236, 78, 22, METAL, 4); p.shape([(326, 238), (300, 228), (300, 266), (326, 256)], MIXED) # The flashlight.
    for x in (340, 374): p.box(x, 240, 30, 14, METAL, 2)
    return p


def knives():
    """The other one to search: kitchen knives and a sharpening steel."""
    p = Xray(); p.shape([(70, 286), (62, 110), (110, 70), (402, 70), (450, 110), (442, 286)], PALE)
    p.box(110, 62, 292, 10, METAL, 3); p.line([(206, 62), (220, 34), (292, 34), (306, 62)], 9, SOFT)
    for i, (long, deep) in enumerate(((176, 30), (150, 24), (128, 17), (96, 13))):
        y = 98 + i * 38; p.box(100, y, 84, 17, MIXED, 5)
        p.shape([(184, y - 1), (184 + long * 0.75, y - 1), (184 + long, y + deep * 0.6), (184 + long * 0.9, y + deep), (184, y + deep)], METAL)
        for x in (118, 142, 166): p.oval(x, y + 8, 3, 3, METAL)
    p.box(100, 252, 74, 18, MIXED, 7); p.box(174, 247, 8, 28, METAL, 2); p.box(182, 256, 214, 10, METAL, 4) # The steel.
    return p


GREEN, DEEP, CREAM, AMBER, RUST, NIGHT, PAPER = "#5f8272", "#1f3a34", "#e6dfc8", "#e0a040", "#a8482a", "#16211f", "#d6ceb2"


class Sheet:
    def __init__(self, paper, wide=512, tall=720):
        self.wide, self.tall = wide, tall
        self.image = Image.new("RGB", (wide * S, tall * S), paper); self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, w, h, color, r=0): self.draw.rounded_rectangle([x * S, y * S, (x + w) * S, (y + h) * S], r * S, fill=color)
    def disc(self, x, y, r, color, ry=None): self.draw.ellipse([(x - r) * S, (y - (ry or r)) * S, (x + r) * S, (y + (ry or r)) * S], fill=color)
    def shape(self, pts, color): self.draw.polygon([(x * S, y * S) for x, y in pts], fill=color)
    def line(self, pts, color, w): self.draw.line([(x * S, y * S) for x, y in pts], fill=color, width=int(w * S), joint="curve")

    def text(self, words, y, points, color, name="sign", x=None, fit=None, anchor="mm"):
        fit = fit or self.wide - 56
        while font(name, points).getlength(words) > fit * S: points -= 1
        self.draw.text(((self.wide / 2 if x is None else x) * S, y * S), words, font=font(name, points), fill=color, anchor=anchor)


def foot(p, color=CREAM, ground=DEEP):
    p.box(0, 672, 512, 48, ground); p.text("BUILDING SECURITY   47", 697, 21, color)


def eye():
    p = Sheet(GREEN)
    for i in range(18):
        a = i * math.pi / 9; p.shape([(256, 270), (256 + 620 * math.cos(a), 270 + 620 * math.sin(a)), (256 + 620 * math.cos(a + 0.17), 270 + 620 * math.sin(a + 0.17))], "#6a8e7d")
    top = [(40 + i * 432 / 40, 270 - 128 * math.sin(math.pi * i / 40)) for i in range(41)]
    p.shape(top + [(x, 540 - y) for x, y in reversed(top)], CREAM)
    p.disc(256, 270, 112, DEEP); p.disc(256, 270, 92, AMBER); p.disc(256, 270, 50, NIGHT)
    for r in range(6): p.box(238, 246 + r * 9, 36, 5, AMBER if r != 2 else CREAM)
    p.disc(288, 238, 13, CREAM)
    p.box(0, 470, 512, 202, DEEP); p.text("SOMEBODY IS", 522, 66, CREAM); p.text("LOOKING", 584, 76, AMBER); p.text("AFTER YOU.", 640, 56, CREAM); foot(p, DEEP, AMBER)
    return p


def face():
    p = Sheet(PAPER)
    for i in range(9): p.box(0, 90 + i * 44, 512, 4 if i % 3 else 9, "#8c9a86")
    p.shape([(116, 210), (190, 210), (208, 178), (304, 178), (322, 210), (396, 210), (396, 402), (116, 402)], DEEP); p.disc(256, 306, 78, CREAM); p.disc(256, 306, 62, NIGHT); p.disc(256, 306, 34, AMBER); p.disc(278, 284, 9, CREAM)
    p.box(140, 228, 44, 22, AMBER, 3); p.line([(256, 402), (170, 500)], DEEP, 12); p.line([(256, 402), (342, 500)], DEEP, 12); p.line([(256, 402), (256, 500)], DEEP, 12)
    p.box(0, 500, 512, 172, RUST); p.text("HAVE YOUR", 548, 62, CREAM); p.text("PASS READY.", 616, 72, CREAM); foot(p)
    return p


def umbrella():
    p = Sheet(DEEP)
    p.shape([(256 + 190 * math.cos(math.pi + i * math.pi / 30), 300 + 176 * math.sin(math.pi + i * math.pi / 30)) for i in range(31)], AMBER)
    for i in range(4): p.disc(113 + i * 95, 302, 47.5, DEEP, 24)
    for i in (1, 2, 3): p.line([(66 + i * 95, 300), (256, 126)], "#b87c28", 3)
    p.line([(256, 110), (256, 440), (268, 462), (292, 460), (298, 438)], CREAM, 10)
    p.text("LOST SOMETHING?", 526, 56, CREAM); p.text("ASK AT THE HATCH.", 592, 50, AMBER); p.text("Ring the bell once.", 644, 22, CREAM, "typed"); foot(p, DEEP, GREEN)
    return p


def boot():
    p = Sheet("#b9562f")
    p.shape([(150, 130), (280, 130), (286, 300), (330, 344), (420, 366), (440, 420), (146, 420)], NIGHT); p.box(140, 418, 308, 26, "#3a1c10", 4); p.box(140, 440, 90, 18, "#3a1c10", 3)
    p.shape([(170, 150), (196, 150), (200, 330), (176, 330)], "#4c5a58"); p.shape([(330, 366), (404, 384), (412, 398), (340, 388)], "#8ea09c")
    for i in range(6): p.line([(276, 170 + i * 24), (300, 160 + i * 26)], CREAM, 5)
    for x, y, r in ((396, 312, 34), (208, 210, 22)): p.shape([(x, y - r), (x + r * .18, y - r * .18), (x + r, y), (x + r * .18, y + r * .18), (x, y + r), (x - r * .18, y + r * .18), (x - r, y), (x - r * .18, y - r * .18)], CREAM)
    p.text("SHINE.", 530, 104, CREAM); p.text("The polishing machine is in", 602, 23, CREAM, "typed"); p.text("the locker room.", 632, 23, CREAM, "typed"); foot(p, CREAM, NIGHT)
    return p


def cup():
    p = Sheet(CREAM)
    p.shape([(140, 230), (344, 230), (330, 432), (154, 432)], GREEN); p.disc(242, 230, 102, DEEP, 20); p.disc(242, 234, 88, "#3a2010", 14)
    p.line([(338, 270), (398, 276), (402, 350), (334, 372)], GREEN, 20); p.text("TEA", 334, 70, CREAM, x=242)
    for i, x in enumerate((196, 242, 288)): p.line([(x + 12 * math.sin(t / 3 + i), 196 - t * 6) for t in range(16)], AMBER, 7)
    p.box(0, 480, 512, 192, RUST); p.text("WASH YOUR CUP.", 540, 62, CREAM); p.text("The sink and the soap are", 594, 24, CREAM, "typed"); p.text("in the break room.", 626, 24, CREAM, "typed"); foot(p)
    return p


def line_():
    p = Sheet("#c9c2a6")
    p.shape([(206, 672), (306, 672), (278, 120), (234, 120)], AMBER); p.box(0, 0, 512, 120, GREEN)
    for i in range(6):
        y, k = 612 - i * 84, 1 - i * 0.12; x = 256 + (128 if i % 2 else -128) * k
        p.disc(x, y, 24 * k, DEEP, 40 * k); p.disc(x, y + 48 * k, 17 * k, DEEP, 19 * k)
    p.box(0, 0, 512, 176, DEEP); p.text("KEEP TO", 58, 66, CREAM); p.text("THE LINE.", 126, 76, AMBER); foot(p)
    return p


def moon():
    p = Sheet(NIGHT)
    sky = random.Random(47)
    for i in range(60): p.disc(sky.uniform(6, 506), sky.uniform(8, 400), sky.uniform(1.2, 2.8), CREAM)
    p.disc(360, 150, 74, AMBER); p.disc(330, 134, 66, NIGHT)
    for i, (x, h) in enumerate(((0, 170), (74, 236), (150, 120), (220, 330), (330, 200), (412, 260))):
        p.box(x, 470 - h, 82 if i != 3 else 104, h, "#24403a" if i % 2 else "#1c332e")
    for r in range(9): p.box(238, 158 + r * 32, 68, 9, AMBER if r == 4 else "#2f524a")
    p.box(0, 470, 512, 202, DEEP); p.text("STAY AWAKE.", 528, 72, CREAM); p.text("There is fresh coffee", 588, 27, CREAM, "typed"); p.text("in the break room.", 624, 27, CREAM, "typed"); foot(p, DEEP, AMBER)
    return p


def telephone():
    p = Sheet(AMBER)
    p.shape([(120, 420), (166, 270), (346, 270), (392, 420)], NIGHT); p.disc(256, 346, 66, CREAM); p.disc(256, 346, 24, NIGHT)
    for i in range(10): a = -1.2 + i * 0.5; p.disc(256 + 46 * math.cos(a), 346 + 46 * math.sin(a), 8, NIGHT)
    p.shape([(92, 246), (110, 190), (190, 168), (322, 168), (402, 190), (420, 246), (340, 256), (322, 220), (190, 220), (172, 256)], NIGHT)
    p.text("REPORT", 514, 82, DEEP); p.text("ANYTHING.", 582, 76, DEEP); p.text("The front desk answers all night.", 636, 24, DEEP, "typed"); foot(p)
    return p


# Enamel signs: words, a smaller line, and the colors.
SIGNS = [("VISITOR PROCESSING", "Please start here.", DEEP, CREAM), ("1  TAKE A NUMBER", "", DEEP, CREAM), ("2  FILL IN THE FORM", "Please press hard.", DEEP, CREAM), ("3  BAGS", "One at a time", DEEP, CREAM),
         ("4  WALK THROUGH", "One person at a time", DEEP, CREAM), ("5  FACE", "Stand on the footprints.", DEEP, CREAM), ("6  FINGERPRINTS", "", DEEP, CREAM), ("7  BADGE", "Please wear it on your jacket.", DEEP, CREAM),
         ("LOST PROPERTY", "Ring the bell once.", RUST, CREAM), ("FURTHER QUESTIONS", "Please wait here.", RUST, CREAM), ("BREAK ROOM", "Please leave it clean.", CREAM, DEEP), ("LOCKERS", "Guards only", CREAM, DEEP),
         ("KEYS", "Please sign for each ring.", CREAM, DEEP), ("CAPS ON", "beyond this point", AMBER, NIGHT), ("NIGHT WATCH", "The rota is below.", CREAM, DEEP), ("FLASHLIGHTS", "Please put them back.", CREAM, DEEP)]


def plate(words, small, ground, ink):
    p = Sheet(ground, 512, 152); p.draw.rounded_rectangle([10 * S, 10 * S, 502 * S, 142 * S], 8 * S, outline=ink, width=4 * S)
    p.text(words, 58 if small else 76, 58, ink, fit=450)
    if small: p.text(small, 110, 25, ink, "typed", fit=450)
    for x in (22, 490): p.disc(x, 76, 4, "#9a9684")
    return p


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    bags = Image.new("RGB", (2048, 640), "white")
    for i, make in enumerate((weekend, doctor, trumpet, groceries, briefcase, hatbox, tools, knives)):
        bags.paste(make().image.resize((512, 320), Image.LANCZOS), (i % 4 * 512, i // 4 * 320))
    bags.save(OUT / "intake_xray.webp", quality=88)
    prints = Image.new("RGB", (2048, 2048), NIGHT)
    for i, make in enumerate((eye, face, umbrella, boot, cup, line_, moon, telephone)):
        prints.paste(make().image.resize((512, 720), Image.LANCZOS), (i % 4 * 512, i // 4 * 720))
    for i, sign in enumerate(SIGNS):
        prints.paste(plate(*sign).image.resize((512, 152), Image.LANCZOS), (i % 4 * 512, 1440 + i // 4 * 152))
    prints.save(OUT / "intake_prints.webp", quality=90)


if __name__ == "__main__":
    main()
