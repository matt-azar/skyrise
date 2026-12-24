#!/usr/bin/env python3
"""Draws the bowling floor's posters, team photographs, framed shirts and lounge paintings into art/textures/bowling/.

  tools/floors/bowling_concourse_art.py            All of them
  tools/floors/bowling_concourse_art.py cosmic     Only one

Needs Pillow and numpy. Everything is drawn three times too large and shrunk.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import importlib.util
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/bowling"
BIG = 3
TEAL, TANGERINE, CREAM, MUSTARD, OXBLOOD, CHARCOAL = "#1d6b6e", "#d4622a", "#efe2c6", "#d9a030", "#5c1a1c", "#23211f"


class Sheet:
    """A drawing board measured in finished dots."""

    def __init__(self, wide, high, color):
        self.size = (wide, high)
        self.image = Image.new("RGB", (wide * BIG, high * BIG), color)
        self.pen = ImageDraw.Draw(self.image)

    def shape(self, points, color):
        self.pen.polygon([(x * BIG, y * BIG) for x, y in points], fill=color)

    def oval(self, x, y, wide, high, color):
        self.pen.ellipse([(x - wide / 2) * BIG, (y - high / 2) * BIG, (x + wide / 2) * BIG, (y + high / 2) * BIG], fill=color)

    def ring(self, x, y, r, color, width):
        self.pen.ellipse([(x - r) * BIG, (y - r) * BIG, (x + r) * BIG, (y + r) * BIG], outline=color, width=round(width * BIG))

    def box(self, x, y, wide, high, color, radius=0):
        self.pen.rounded_rectangle([x * BIG, y * BIG, (x + wide) * BIG, (y + high) * BIG], radius * BIG, fill=color)

    def line(self, points, color, width):
        self.pen.line([(x * BIG, y * BIG) for x, y in points], fill=color, width=round(width * BIG), joint="curve")
        for x, y in (points[0], points[-1]):
            self.oval(x, y, width, width, color)

    def words(self, text, x, y, high, font, color, anchor="mm", spread=0, turn=0):
        face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), round(high * BIG))
        if spread:
            total = sum(face.getlength(c) for c in text) + spread * BIG * (len(text) - 1)
            at = x * BIG - total / 2
            for c in text:
                self.pen.text((at, y * BIG), c, font=face, fill=color, anchor="lm")
                at += face.getlength(c) + spread * BIG
        elif turn:
            patch = Image.new("L", self.image.size, 0)
            ImageDraw.Draw(patch).text((x * BIG, y * BIG), text, font=face, fill=255, anchor=anchor)
            patch = patch.rotate(turn, center=(x * BIG, y * BIG), resample=Image.Resampling.BICUBIC)
            self.image.paste(Image.new("RGB", self.image.size, color), (0, 0), patch)
        else:
            self.pen.text((x * BIG, y * BIG), text, font=face, fill=color, anchor=anchor)

    def star(self, x, y, r, color, points=8, thin=0.12):
        """A starburst whose rays take turns being long and short."""
        out = []
        for i in range(points * 2):
            a = math.pi * i / points - math.pi / 2
            reach = r * thin if i % 2 else r if i % 4 == 0 else r * 0.55
            out.append((x + math.cos(a) * reach, y + math.sin(a) * reach))
        self.shape(out, color)

    def boomerang(self, x, y, r, color, turn=0):
        out = [(math.cos(a) * r, math.sin(a) * r) for a in np.linspace(math.radians(-10), math.radians(100), 24)]
        out += [(math.cos(a) * r * 0.62 + r * 0.16, math.sin(a) * r * 0.62 + r * 0.16) for a in np.linspace(math.radians(118), math.radians(-28), 24)]
        s, c = math.sin(turn), math.cos(turn)
        self.shape([(x + a * c - b * s, y + a * s + b * c) for a, b in out], color)

    def pin(self, x, y, high, color, stripe=None, turn=0.0):
        """Standing on (x, y)."""
        side = [(w / 30 * high, h / 15 * high) for h, w in shapes.smooth(shapes.PIN, 4)]
        side.append((0, high))
        s, c = math.sin(turn), math.cos(turn)
        place = lambda a, b: (x + a * c + b * s, y - b * c + a * s)
        self.shape([place(a, b) for a, b in side] + [place(-a, b) for a, b in side[::-1]], color)
        for low, top in ((0.6, 0.632), (0.662, 0.694)) if stripe else ():
            w = 0.0635 * high
            self.shape([place(-w, low * high), place(w, low * high), place(w * 0.97, top * high), place(-w * 0.97, top * high)], stripe)

    def ball(self, x, y, r, color, shine, holes):
        self.oval(x, y, r * 2, r * 2, color)
        self.pen.arc([(x - r * 0.78) * BIG, (y - r * 0.78) * BIG, (x + r * 0.78) * BIG, (y + r * 0.78) * BIG], 190, 262, fill=shine, width=round(r * 0.07 * BIG))
        for a, b, w in ((0.18, -0.38, 0.17), (0.46, -0.3, 0.17), (0.4, 0.0, 0.2)):
            self.oval(x + r * a, y + r * b, r * w, r * w * 1.1, holes)

    def bowler(self, x, y, high, color, mirror=False, skirt=False):
        """The outline of the figure on the trophies."""
        model = shapes.bowler(shapes.GOLD, skirt)
        for points, triangles in zip(model.points, model.triangles):
            flat = np.stack([points[:, 2] * (-1 if mirror else 1), -points[:, 1]], 1) / 0.122 * high + (x, y)
            whole = flat - 0
            for a, b, c in triangles - triangles.min():
                self.shape([whole[a], whole[b], whole[c]], color)

    def finish(self, name, wear=0.05, blur=0.0):
        image = self.image.resize(self.size, Image.Resampling.LANCZOS)
        if blur:
            image = image.filter(ImageFilter.GaussianBlur(blur))
        dice = np.random.default_rng(len(name))
        x = np.asarray(image).astype(float)
        grain = dice.normal(0, 1, self.size[::-1])
        cloud = Image.fromarray((dice.random((9, 7)) * 255).astype("uint8")).resize(self.size, Image.Resampling.BICUBIC)
        x *= (1 + grain[..., None] * wear * 0.5) * (1 + (np.asarray(cloud)[..., None] / 255 - 0.5) * wear * 2)
        x = x * (1 - wear * 0.8) + np.array([233, 218, 186]) * wear * 0.8 # Ink fades toward the paper.
        OUT.mkdir(parents=True, exist_ok=True)
        Image.fromarray(x.clip(0, 255).astype("uint8")).save(OUT / f"{name}.jpg", quality=88, optimize=True)
        print("drew", name)


def poster_league():
    s = Sheet(640, 960, TEAL)
    for i in range(9): # Light fanning out from the pins
        a, b = math.radians(-172 + i * 20.5), math.radians(-172 + i * 20.5 + 10)
        s.shape([(320, 640), (320 + 1300 * math.cos(a), 640 + 1300 * math.sin(a)), (320 + 1300 * math.cos(b), 640 + 1300 * math.sin(b))], "#23797b")
    s.shape([(0, 960), (0, 760), (640, 700), (640, 960)], "#e0b57c")
    for i in range(12):
        s.line([(320 + (i - 5.5) * 24, 725), (320 + (i - 5.5) * 95, 975)], "#c99a60", 2)
    for x, y, high, lean in ((210, 716, 250, 0), (430, 712, 250, 0), (320, 752, 330, 0)):
        s.pin(x + 9, y, high, "#154c50", None, lean)
        s.pin(x, y, high, CREAM, TANGERINE, lean)
    s.ball(320, 868, 78, TANGERINE, "#f0a070", "#6e2c10")
    s.words("TUESDAY", 320, 92, 118, "bold", CREAM, spread=6)
    s.words("Night Mixed", 320, 206, 100, "script", MUSTARD)
    s.star(70, 330, 44, MUSTARD)
    s.star(560, 316, 32, CREAM)
    s.words("LEAGUE BOWLING", 320, 292, 34, "sign", CREAM, spread=7)
    s.box(0, 918, 640, 42, CHARCOAL)
    s.words("SEVEN O'CLOCK   *   LEVEL 8   *   COME AS YOU ARE", 320, 939, 21, "sign", CREAM, spread=1.5)
    s.finish("poster_league")


def poster_cosmic():
    s = Sheet(640, 960, "#14182c")
    dice = random.Random(4)
    for r, tint in ((560, "#1b2140"), (430, "#232a52"), (300, "#2f3366")):
        s.oval(320, 430, r * 2, r * 2, tint)
    for _ in range(150):
        s.oval(dice.uniform(0, 640), dice.uniform(0, 760), *[dice.choice((1.6, 2.4, 3.6))] * 2, dice.choice((CREAM, "#4fe0d8", "#8f98c8")))
    for x, y, r, tint in ((92, 330, 46, "#4fe0d8"), (560, 250, 58, MUSTARD), (520, 640, 30, CREAM), (120, 600, 26, TANGERINE)):
        s.star(x, y, r, tint, 8, 0.1)
    # The lane runs off to a point behind the planet.
    s.shape([(306, 470), (334, 470), (720, 960), (-80, 960)], "#c4552a")
    s.shape([(309, 470), (331, 470), (640, 960), (0, 960)], "#efb060")
    for i in range(1, 8):
        s.line([(309 + i * 22 / 8, 470), (i * 80, 960)], "#cf8640", 2)
    for i in range(5):
        x = 320 + (i - 2) * 52
        y = 800 + abs(i - 2) * 22
        s.shape([(x, y - 26), (x + 11, y + 10), (x, y + 2), (x - 11, y + 10)], OXBLOOD)
    def band(front):
        points = []
        for a in np.linspace(0, math.pi, 60) + (0 if front else math.pi):
            u, v = math.cos(a) * 232, math.sin(a) * 58
            points.append((320 + u * 0.955 - v * 0.295, 430 + u * -0.295 + v * 0.955))
        s.line(points, "#4fe0d8", 17)
        s.line(points, "#14182c", 3)
    band(False)
    s.ball(320, 430, 142, TANGERINE, "#ffb080", "#3a1408")
    band(True)
    s.words("Cosmic", 320, 122, 118, "neon", "#4fe0d8")
    s.words("BOWLING", 320, 212, 62, "bold", CREAM, spread=22)
    s.box(120, 872, 400, 50, "#14182c", 25)
    s.words("LIGHTS OUT AT TEN. KEEP LEFT.", 320, 897, 23, "sign", "#4fe0d8", spread=1.5)
    s.finish("poster_cosmic")


def poster_lounge():
    s = Sheet(640, 960, OXBLOOD)
    s.box(26, 26, 588, 908, "#47110f", 34)
    s.oval(320, 470, 470, 470, "#7a2a22")
    s.oval(320, 470, 370, 370, TANGERINE)
    for i in [i for i in range(16) if i not in (11, 12, 13)]:
        a = math.tau * i / 16
        s.line([(320 + math.cos(a) * 246, 470 + math.sin(a) * 246), (320 + math.cos(a) * (268 + 14 * (i % 2)), 470 + math.sin(a) * (268 + 14 * (i % 2)))], MUSTARD, 4)
    s.shape([(168, 352), (472, 352), (330, 536), (330, 718), (310, 718), (310, 536)], CREAM)
    s.shape([(196, 376), (444, 376), (320, 526)], MUSTARD)
    s.shape([(196, 376), (320, 376), (320, 526)], "#e6b650")
    s.oval(320, 722, 190, 30, CREAM)
    s.line([(236, 450), (470, 298)], CHARCOAL, 5) # A pick through a ball where the olive should be
    s.ball(318, 397, 43, CHARCOAL, "#8a8276", CREAM)
    s.oval(470, 298, 20, 20, TEAL)
    s.words("The Lounge", 320, 118, 116, "script", CREAM)
    s.words("AT THE ELEVENTH FRAME", 320, 196, 26, "sign", MUSTARD, spread=6)
    s.words("ONE FLIGHT UP", 320, 800, 50, "deco", CREAM, spread=4)
    s.words("You can see the lanes from here.", 320, 860, 32, "serif", MUSTARD)
    for x in (84, 556):
        s.star(x, 730, 30, MUSTARD)
    s.finish("poster_lounge")


def poster_while():
    s = Sheet(640, 960, CREAM)
    s.oval(330, 470, 520, 520, MUSTARD)
    s.oval(330, 470, 400, 400, TANGERINE)
    for x, y, r, tint, turn in ((92, 250, 92, TEAL, 0.4), (566, 742, 104, TEAL, 3.4), (548, 206, 60, OXBLOOD, 1.9), (84, 716, 56, OXBLOOD, 5.2)):
        s.boomerang(x, y, r, tint, turn)
    s.shape([(0, 800), (640, 742), (640, 960), (0, 960)], TEAL)
    s.shape([(0, 790), (640, 732), (640, 744), (0, 802)], CHARCOAL)
    s.bowler(270, 770, 440, CHARCOAL)
    for i in range(3):
        s.line([(440 - i * 24, 598 + i * 26), (382 - i * 30, 606 + i * 27)], CREAM, 6)
    s.words("Bowl", 164, 92, 118, "script", TANGERINE)
    s.words("a while.", 446, 122, 104, "script", TEAL)
    s.words("THE ELEVENTH FRAME", 320, 874, 44, "bold", CREAM, spread=6)
    s.words("SINCE 1962. OPEN.", 320, 922, 22, "sign", MUSTARD, spread=8)
    s.finish("poster_while")


def _person(s, x, floor, high, dice, shirt, name, woman=False, seated=False, arm=None):
    """Someone in a bowling shirt, too far from the lens to have a face."""
    skin = dice.choice(("#c9a37c", "#b98f68", "#a87d58", "#d3b08a"))
    hair = dice.choice(("#3a2a1c", "#54402c", "#2a2018", "#8a7250"))
    head, top = high * 0.135, floor - high
    wide = high * (0.135 if woman else 0.155)
    neck = top + head * 1.05
    trousers = "#4b4034"
    if woman:
        s.shape([(x - wide * 0.7, floor - high * 0.47), (x + wide * 0.7, floor - high * 0.47), (x + wide * 1.1, floor - high * 0.2), (x - wide * 1.1, floor - high * 0.2)], trousers)
        for side in (-1, 1):
            s.line([(x + side * wide * 0.4, floor - high * 0.22), (x + side * wide * 0.36, floor - 6)], skin, wide * 0.3)
    else:
        for side in (-1, 1):
            s.line([(x + side * wide * 0.42, floor - high * 0.48), (x + side * wide * 0.5, floor - 8)], trousers, wide * 0.66)
    for side in (-1, 1):
        s.oval(x + side * wide * 0.5, floor - 4, wide * 0.75, 11, "#e4d8c0")
    s.box(x - head * 0.24, neck - head * 0.35, head * 0.48, head * 0.6, skin)
    chest = [(x - wide, neck + head * 0.55), (x - wide * 0.4, neck + head * 0.12), (x + wide * 0.4, neck + head * 0.12), (x + wide, neck + head * 0.55),
             (x + wide * 0.82, floor - high * 0.43), (x - wide * 0.82, floor - high * 0.43)]
    s.shape(chest, shirt)
    dark = "#6b5136"
    s.shape([(x + wide * 0.45, neck + head * 0.16), (x + wide, neck + head * 0.55), (x + wide * 0.82, floor - high * 0.43), (x + wide * 0.4, floor - high * 0.43)], dark)
    s.shape([(x - wide * 0.45, neck + head * 0.16), (x - wide, neck + head * 0.55), (x - wide * 0.82, floor - high * 0.43), (x - wide * 0.4, floor - high * 0.43)], dark)
    s.shape([(x - head * 0.42, neck + head * 0.02), (x, neck + head * 0.62), (x + head * 0.42, neck + head * 0.02), (x + head * 0.2, neck), (x, neck + head * 0.3), (x - head * 0.2, neck)], "#f2e6cc")
    s.line([(x, neck + head * 0.6), (x, floor - high * 0.44)], dark, 1.5)
    s.words(name, x + wide * 0.02, neck + head * 1.25, head * 0.42, "script", "#4a3422")
    for side in (-1, 1):
        shoulder = (x + side * wide * 0.88, neck + head * 0.62)
        reach = arm if arm and arm[0] == side else None
        if reach: # Round the shoulders of whoever is next, or should be.
            elbow, hand = (x + side * wide * 1.9, neck + head * 0.75), (x + side * wide * 2.9, neck + head * 0.62)
        else:
            elbow, hand = (x + side * wide * 1.22, neck + head * 2.2), (x + side * wide * 0.98, neck + head * 3.5)
        s.line([elbow, hand], skin, wide * 0.24)
        s.line([shoulder, elbow], shirt, wide * 0.42)
        s.oval(*hand, wide * 0.32, wide * 0.32, skin)
    if woman:
        s.oval(x, top + head * 0.52, head * 1.12, head * 1.16, hair)
    s.oval(x, top + head * 0.56, head * 0.8, head * 1.02, skin)
    s.pen.pieslice([(x - head * 0.44) * BIG, (top - head * 0.02) * BIG, (x + head * 0.44) * BIG, (top + head * 0.86) * BIG], 180, 360, fill=hair)


def _team(name, title, year, people, seed):
    """`people` are (place, height, name, woman, arm). A None is somebody missing."""
    s = Sheet(600, 440, "#9a8260")
    dice = random.Random(seed)
    s.box(0, 0, 600, 90, "#7d6849")
    for i in range(4): # The mask above the pins, and the lanes in front of it
        s.box(24 + i * 144, 58, 120, 54, "#e0cfa8", 6)
        for j in range(4):
            s.pin(54 + i * 144 + j * 20, 146, 27, "#f0e4c8")
    s.shape([(0, 150), (600, 150), (600, 440), (0, 440)], "#c4a878")
    for i in range(24):
        s.line([(300 + (i - 11.5) * 26, 150), (300 + (i - 11.5) * 62, 440)], "#b0946a", 1.4)
    for person in people:
        if person:
            x, high, label, woman, arm = person
            s.oval(x + 8, 392, high * 0.42, 16, "#9c8058")
            _person(s, x, 394, high, dice, dice.choice(("#d8c49c", "#cdb78c")), label, woman, arm=arm)
    s.ball(300, 398, 19, "#33281c", "#9a8260", "#c4a878")
    picture = s.image.resize((600, 440), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(1.1))
    grey = np.asarray(picture.convert("L")).astype(float) / 255
    y, x = np.mgrid[0:440, 0:600]
    grey = (grey - 0.5) * 1.1 + 0.52
    grey *= 1 - 0.5 * (((x - 300) / 420) ** 2 + ((y - 210) / 320) ** 2) ** 1.4
    grey += np.random.default_rng(seed).normal(0, 0.028, grey.shape)
    dark, light = np.array([44, 28, 17]), np.array([240, 220, 180])
    image = Image.fromarray((dark + (light - dark) * grey.clip(0, 1)[..., None]).astype("uint8"))
    page = Image.new("RGB", (640, 520), "#e9dcc0")
    page.paste(image, (20, 20))
    pen = ImageDraw.Draw(page)
    pen.text((28, 488), title, font=ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 42), fill="#3a3550", anchor="lm")
    pen.text((612, 488), year, font=ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 38), fill="#3a3550", anchor="rm")
    OUT.mkdir(parents=True, exist_ok=True)
    page.save(OUT / f"{name}.jpg", quality=86, optimize=True)
    print("drew", name)


def photo_gutter_balls():
    _team("photo_gutter_balls", "The Gutter Balls. Last again.", "1964", [(112, 270, "Gus", False, None), (240, 246, "Bea", True, None), (366, 282, "Len", False, None), (492, 238, "Fay", True, None)], 3)


def photo_third_shift():
    _team("photo_third_shift", "Third Shift. We came from work.", "1968", [(108, 280, "Ray", False, None), (236, 262, "Ed", False, None), (366, 288, "Otto", False, None), (494, 266, "Lou", False, None)], 8)


def photo_pin_pals():
    _team("photo_pin_pals", "Pin Pals, first place", "1971", [(110, 246, "Ruth", True, None), (236, 254, "June", True, None), (364, 240, "Dot", True, None), (490, 252, "Pat", True, None)], 5)


def photo_late_elevator():
    _team("photo_late_elevator", "Late Elevator. All four of us.", "1974", [(104, 276, "Walt", False, None), (226, 284, "Sal", False, (1, 1)), None, (498, 264, "Lew", False, (-1, 1))], 11)


def photo_night_1962():
    _team("photo_night_1962", "Opening night", "1962", [(96, 280, "Pell", False, None), (206, 262, "Walt", False, None), (312, 244, "Dot", True, None), (412, 278, "Sal", False, None), (524, 240, "Ivy", True, None)], 21)


def photo_night_1969():
    _team("photo_night_1969", "Tuesday", "1969", [(112, 270, "Gus", False, None), (240, 262, "Ed", False, None), (368, 246, "June", True, None), (524, 240, "Ivy", True, None)], 22)


def photo_night_1976():
    _team("photo_night_1976", "Tuesday", "1976", [(118, 276, "Walt", False, None), (262, 244, "Dot", True, None), None, (524, 240, "Ivy", True, None)], 23)


def photo_night_1983():
    _team("photo_night_1983", "Tuesday", "1983", [None, None, None, (524, 240, "Ivy", True, None)], 24)


def poster_pell():
    s = Sheet(640, 960, MUSTARD)
    s.shape([(0, 960), (640, 380), (640, 960)], TANGERINE)
    s.boomerang(110, 300, 120, CREAM, 0.7)
    s.boomerang(548, 806, 96, CREAM, 3.7)
    s.oval(338, 742, 380, 40, "#a8481c")
    s.ball(320, 520, 222, TEAL, "#7fc0bd", "#0e3638")
    s.star(178, 372, 66, CREAM)
    s.words("The Pell", 320, 118, 130, "script", OXBLOOD)
    s.words("NUMBER SIX", 320, 218, 48, "bold", CHARCOAL, spread=12)
    s.words("SIXTEEN POUNDS OF GOOD COMPANY", 320, 846, 28, "sign", CREAM, spread=2)
    s.words("It comes back.", 320, 902, 42, "serif", CREAM)
    s.finish("poster_pell")


def poster_highball():
    s = Sheet(640, 960, TEAL)
    s.oval(320, 500, 540, 540, "#2c8285")
    for i in range(12):
        a = math.tau * i / 12
        s.line([(320 + math.cos(a) * 284, 500 + math.sin(a) * 284), (320 + math.cos(a) * 302, 500 + math.sin(a) * 302)], MUSTARD, 5)
    s.shape([(214, 300), (426, 300), (404, 736), (236, 736)], "#bfe0d8")
    s.shape([(221, 372), (419, 372), (402, 722), (238, 722)], TANGERINE)
    for x, y, turn in ((282, 440, 0.3), (356, 500, -0.4), (292, 566, 0.7)):
        side = [(x + math.cos(turn + math.pi / 4 + k * math.pi / 2) * 46, y + math.sin(turn + math.pi / 4 + k * math.pi / 2) * 46) for k in range(4)]
        s.shape(side, "#eb8a52")
    s.line([(352, 700), (452, 214)], CREAM, 9)
    s.ball(236, 296, 62, OXBLOOD, "#c07070", CREAM)
    s.words("Highball", 320, 120, 128, "script", CREAM)
    s.words("SAL POURS TILL THE LAST FRAME", 320, 842, 29, "sign", CREAM, spread=2)
    s.words("There is always one more.", 320, 896, 34, "serif", MUSTARD)
    s.finish("poster_highball")


def poster_dance():
    s = Sheet(640, 960, CHARCOAL)
    s.oval(320, 520, 520, 520, "#121110")
    for r in range(110, 256, 13):
        s.ring(320, 520, r, "#34302c", 1.5)
    s.shape([(320, 520), (560, 380), (590, 470)], "#2f2b28")
    s.shape([(320, 520), (80, 660), (50, 570)], "#2f2b28")
    s.oval(320, 520, 190, 190, TANGERINE)
    s.oval(320, 520, 18, 18, CHARCOAL)
    s.words("SIDE B", 320, 478, 26, "sign", CREAM, spread=3)
    s.words("The Late Set", 320, 562, 28, "script", CREAM)
    for x, y, r, tint in ((92, 262, 58, MUSTARD), (560, 786, 66, "#4fe0d8"), (548, 246, 34, CREAM), (90, 792, 30, TANGERINE)):
        s.star(x, y, r, tint)
    s.words("Dancing", 320, 132, 132, "script", MUSTARD)
    s.words("UPSTAIRS. EVERY NIGHT BUT TUESDAY.", 320, 866, 27, "sign", CREAM, spread=1.5)
    s.words("BRING SOMEONE", 320, 914, 30, "bold", TANGERINE, spread=8)
    s.finish("poster_dance")


def poster_eight():
    s = Sheet(640, 960, "#1f5a44")
    s.box(0, 0, 640, 46, "#5a3420")
    s.box(0, 914, 640, 46, "#5a3420")
    for i in range(3):
        for y in (23, 937):
            s.shape([(160 + i * 160, y - 9), (166 + i * 160, y), (160 + i * 160, y + 9), (154 + i * 160, y)], CREAM)
    s.oval(338, 672, 330, 52, "#164435")
    s.oval(320, 500, 360, 360, "#171615")
    s.oval(320, 480, 168, 168, CREAM)
    s.words("8", 320, 482, 150, "bold", "#171615")
    s.pen.arc([170 * BIG, 350 * BIG, 470 * BIG, 650 * BIG], 195, 250, fill="#6d6a66", width=9 * BIG)
    s.words("BILLIARDS", 320, 148, 104, "deco", CREAM, spread=4)
    s.words("BY THE HOUR", 320, 232, 34, "sign", MUSTARD, spread=9)
    s.words("Leave the last ball", 320, 768, 50, "script", CREAM)
    s.words("for whoever is next.", 320, 830, 50, "script", CREAM)
    s.finish("poster_eight")


def poster_perfect():
    s = Sheet(640, 960, CREAM)
    s.box(26, 26, 588, 908, OXBLOOD)
    s.box(38, 38, 564, 884, CREAM)
    s.words("300", 320, 196, 250, "bold", TANGERINE)
    s.words("THE PERFECT GAME", 320, 336, 42, "sign", CHARCOAL, spread=6)
    for i in range(12): # Nine are filled in.
        x, y = 104 + (i % 4) * 110, 392 + (i // 4) * 122
        s.box(x, y, 102, 112, CHARCOAL)
        s.box(x + 4, y + 4, 94, 104, "#f7eed8")
        if i < 9:
            s.line([(x + 26, y + 30), (x + 76, y + 84)], TEAL, 9)
            s.line([(x + 76, y + 30), (x + 26, y + 84)], TEAL, 9)
    s.words("Twelve in a row.", 320, 806, 54, "serif", CHARCOAL)
    s.words("Nobody yet.", 320, 868, 48, "script", OXBLOOD)
    s.finish("poster_perfect")


def _shirt(name, body, trim, words, year):
    """The back of a league shirt, pinned out on linen."""
    s = Sheet(600, 660, "#d9ccb0")
    for i in range(0, 660, 6):
        s.line([(0, i), (600, i)], "#d3c5a7", 1)
    dark = "#b9aa8a"
    whole = [(232, 92), (368, 92), (470, 130), (566, 262), (490, 318), (448, 270), (452, 586), (148, 586), (152, 270), (110, 318), (34, 262), (130, 130)]
    s.shape([(x + 7, y + 9) for x, y in whole], dark)
    s.shape(whole, body)
    s.shape([(232, 92), (368, 92), (470, 130), (460, 152), (300, 176), (140, 152), (130, 130)], trim)
    for side in (-1, 1): # Cuffs and side panels
        at = lambda x: 300 + side * (x - 300)
        s.shape([(at(566), 262), (at(490), 318), (at(481), 306), (at(556), 248)], trim)
        s.shape([(at(449), 300), (at(452), 586), (at(420), 586), (at(434), 330)], trim)
    s.shape([(232, 92), (368, 92), (346, 116), (254, 116)], CREAM)
    s.words(words[0], 300, 262, 74, "script", CREAM)
    s.words(words[1], 300, 338, 74, "script", CREAM)
    s.line([(196, 388), (404, 380)], CREAM, 5)
    s.pin(270, 520, 104, CREAM, TANGERINE, -0.2)
    s.pin(334, 520, 104, CREAM, TANGERINE, 0.2)
    s.words(year, 300, 556, 26, "sign", CREAM, spread=5)
    for x, y in ((40, 262), (560, 262), (154, 580), (446, 580), (236, 96), (364, 96)):
        s.oval(x, y, 9, 9, "#c9a24a")
    s.finish(name, wear=0.07)


def shirt_pin_pals():
    _shirt("shirt_pin_pals", TANGERINE, OXBLOOD, ("Pin", "Pals"), "1971")


def shirt_late_elevator():
    _shirt("shirt_late_elevator", TEAL, CHARCOAL, ("Late", "Elevator"), "1974")


def art_kites():
    s = Sheet(960, 480, "#e6d3ac")
    dice = random.Random(12)
    s.shape([(0, 480), (0, 330), (960, 250), (960, 480)], "#cfa866")
    spots = [(150, 220, 118, TEAL), (330, 296, 78, TANGERINE), (470, 170, 132, OXBLOOD), (640, 300, 92, MUSTARD), (800, 190, 116, TEAL)]
    s.line([(x, y) for x, y, _, _ in spots], CHARCOAL, 2.5)
    for x, y, r, tint in spots:
        lean = dice.uniform(-0.5, 0.5)
        tip = [(0, -r), (r * 0.42, 0), (0, r * 0.8), (-r * 0.42, 0)]
        points = [(x + a * math.cos(lean) - b * math.sin(lean), y + a * math.sin(lean) + b * math.cos(lean)) for a, b in tip]
        s.shape(points, tint)
        s.line([points[0], points[2]], CHARCOAL, 2.5)
        s.line([points[1], points[3]], CHARCOAL, 2.5)
    s.finish("art_kites", wear=0.09)


def art_moons():
    s = Sheet(960, 480, "#243f46")
    s.shape([(0, 480), (0, 360), (300, 312), (620, 372), (960, 300), (960, 480)], "#172a30")
    for i in range(7): # The moon goes across, and one of them has finger holes.
        x, y = 120 + i * 120, 230 - 92 * math.sin(math.pi * i / 6)
        if i == 4:
            s.ball(x, y, 46, CREAM, "#fffaf0", "#243f46")
        else:
            s.oval(x, y, 84, 84, MUSTARD)
            s.oval(x + (i - 3) * 14, y - 3, 80, 80, "#243f46") if i != 3 else None
    s.line([(60, 418), (900, 418)], TANGERINE, 4)
    s.finish("art_moons", wear=0.09)


def art_skyline():
    s = Sheet(960, 480, "#c65a2c")
    s.oval(690, 210, 250, 250, MUSTARD)
    dice = random.Random(9)
    for tint, base, top in (("#8a3420", 330, 150), (OXBLOOD, 390, 120), (CHARCOAL, 480, 150)):
        x = -10
        while x < 960:
            wide = dice.randint(34, 86)
            high = base - dice.randint(20, top)
            s.box(x, high, wide, 480 - high, tint)
            if tint == CHARCOAL:
                for _ in range(2):
                    s.box(x + dice.randint(6, wide - 14), high + dice.randint(12, 60), 7, 11, MUSTARD)
            x += wide + dice.randint(0, 5)
    s.box(452, 60, 56, 420, CHARCOAL) # This building, with one floor lit
    s.line([(480, 62), (480, 18)], CHARCOAL, 4)
    s.box(452, 392, 56, 9, "#4fe0d8")
    s.finish("art_skyline", wear=0.09)


def main():
    global shapes
    spec = importlib.util.spec_from_file_location("shapes", Path(__file__).with_name("bowling_concourse_meshes.py"))
    shapes = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(shapes)
    for name, draw in list(globals().items()):
        if name.startswith(("poster_", "photo_", "shirt_", "art_")) and (len(sys.argv) < 2 or any(word in name for word in sys.argv[1:])):
            draw()


main()
