#!/usr/bin/env python3
"""Draws everything on paper at Harrow Pond Elementary: children's drawings, notices, the
filmstrip, transparencies, wall maps, microscope slides and picture books.

  tools/school/pictures.py            All of them
  tools/school/pictures.py film maps  Only these

Each sheet is a grid of equal pictures. data/school/pictures.json says what is on them and
where. Needs numpy, scipy and Pillow.
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "pictures" / "school"
INDEX = ROOT / "data" / "school" / "pictures.json"
FONTS = ROOT / "art" / "fonts"
dice = random.Random(42)
grain = np.random.default_rng(42)


def font(name, size):
    return ImageFont.truetype(str(FONTS / f"{name}.ttf"), size)


def paper(size, color="#f3eedd", rough=5):
    w, h = size
    body = np.ones((h, w, 3)) * [int(color[i:i + 2], 16) for i in (1, 3, 5)]
    body += gaussian_filter(grain.standard_normal((h, w)), 1.2)[..., None] * rough * 2.2
    return Image.fromarray(np.clip(body, 0, 255).astype(np.uint8))


def sheet(name, cells, size, columns):
    """Lays pictures out in a grid and writes where each went."""
    rows = math.ceil(len(cells) / columns)
    whole = Image.new("RGB", (size[0] * columns, size[1] * rows), "#efe8d6")
    index = json.loads(INDEX.read_text()) if INDEX.exists() else {}
    index = {k: v for k, v in index.items() if v["sheet"] != name}
    for i, (key, (picture, words)) in enumerate(cells.items()):
        x, y = i % columns, i // columns
        whole.paste(picture.convert("RGB").resize(size, Image.LANCZOS), (x * size[0], y * size[1]))
        index[key] = {"sheet": name, "at": [x / columns, y / rows, 1 / columns, 1 / rows], "shape": round(size[0] / size[1], 4), "says": words}
    OUT.mkdir(parents=True, exist_ok=True)
    whole.save(OUT / f"{name}.webp", quality=84, method=5)
    INDEX.parent.mkdir(parents=True, exist_ok=True)
    INDEX.write_text("{\n" + ",\n".join(f'  "{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in index.items()) + "\n}\n", encoding="utf-8")


# --- Crayon, pencil and paint

class Kid:
    """A sheet of paper and an unsteady hand."""

    def __init__(self, seed, size=(1024, 768), color="#f4efe0", shaky=5.0):
        self.dice = random.Random(seed)
        self.size, self.shaky = size, shaky
        self.page = paper(size, color)
        tooth = gaussian_filter(np.random.default_rng(list(str(seed).encode())).standard_normal((size[1], size[0])), 1.1)
        self.tooth = tooth / tooth.std()

    def _lay(self, mask, color, wax):
        m = np.asarray(mask, float) / 255
        cover = np.clip(m * wax + 0.42 * self.tooth * m - 0.12, 0, 1) if wax < 2 else m
        self.page.paste(Image.new("RGB", self.size, color), (0, 0), Image.fromarray((cover * 235).astype(np.uint8)))

    def wander(self, points, step=26):
        out, drift = [], [0.0, 0.0]
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            n = max(1, int(math.hypot(bx - ax, by - ay) / step))
            for i in range(n):
                drift = [d * 0.7 + self.dice.gauss(0, self.shaky * 0.45) for d in drift]
                out.append((ax + (bx - ax) * i / n + drift[0], ay + (by - ay) * i / n + drift[1]))
        return out + [points[-1]]

    def line(self, points, color, width=9, wax=0.92):
        mask = Image.new("L", self.size, 0)
        pen = ImageDraw.Draw(mask)
        pts = self.wander(points)
        pen.line(pts, 255, width, joint="curve")
        for x, y in pts:
            r = width / 2
            pen.ellipse((x - r, y - r, x + r, y + r), 255)
        self._lay(mask, color, wax)

    def shape(self, points, color, width=8, outline=None, dense=1.0, wax=0.75):
        """Colors something in, back and forth, not quite inside the lines."""
        edge = Image.new("L", self.size, 0)
        ImageDraw.Draw(edge).polygon(points, 255)
        edge = edge.filter(ImageFilter.MaxFilter(9))
        xs, ys = [p[0] for p in points], [p[1] for p in points]
        scribble = Image.new("L", self.size, 0)
        pen = ImageDraw.Draw(scribble)
        angle = self.dice.uniform(-0.9, 0.9)
        cx, cy, reach = sum(xs) / len(xs), sum(ys) / len(ys), math.hypot(max(xs) - min(xs), max(ys) - min(ys)) / 2 + 20
        t, side, pts = -reach, 1, []
        while t < reach:
            t += width * self.dice.uniform(0.45, 0.95) / dense
            a = angle + self.dice.gauss(0, 0.03)
            ca, sa = math.cos(a), math.sin(a)
            pts.append((cx + side * reach * ca - t * sa, cy + side * reach * sa + t * ca))
            side = -side
        pen.line(pts, 235, width, joint="curve")
        self._lay(ImageChops.multiply(scribble, edge), color, wax)
        if outline:
            self.line(list(points) + [points[0]], outline, 7)

    def ring(self, x, y, rx, ry, color, width=8, fill=None):
        pts = [(x + rx * math.cos(a / 14 * math.tau), y + ry * math.sin(a / 14 * math.tau)) for a in range(15)]
        if fill:
            self.shape(pts[:-1], fill)
        self.line(pts, color, width)

    def person(self, x, foot, tall, shirt, hair="#4a3320", smile=True, long_hair=False):
        head, waist = tall * 0.17, foot - tall * 0.42
        neck = foot - tall + head * 2
        self.line([(x, waist), (x - tall * 0.12, foot)], "#33404f", 9)
        self.line([(x, waist), (x + tall * 0.12, foot)], "#33404f", 9)
        self.shape([(x - tall * 0.09, neck), (x + tall * 0.09, neck), (x + tall * 0.15, waist), (x - tall * 0.15, waist)], shirt, 7, shirt)
        self.line([(x - tall * 0.09, neck + 12), (x - tall * 0.27, neck + tall * 0.2)], "#c98a62", 8)
        self.line([(x + tall * 0.09, neck + 12), (x + tall * 0.27, neck + tall * 0.17)], "#c98a62", 8)
        self.ring(x, neck - head, head, head, "#5b3a28", 6, "#e9b98d")
        for i in range(7):
            a = math.pi * (1.05 + 0.9 * i / 6)
            self.line([(x + head * math.cos(a), neck - head + head * math.sin(a)), (x + head * 1.3 * math.cos(a), neck - head + head * (1.3 if not long_hair else 0.4) * math.sin(a))], hair, 9)
        for side in (-1, 1):
            r = 4
            ImageDraw.Draw(self.page).ellipse((x + side * head * 0.4 - r, neck - head * 1.15 - r, x + side * head * 0.4 + r, neck - head * 1.15 + r), "#2b2320")
        if smile:
            self.line([(x - head * 0.45, neck - head * 0.75), (x, neck - head * 0.5), (x + head * 0.45, neck - head * 0.75)], "#a5382e", 5)
        else:
            self.line([(x - head * 0.35, neck - head * 0.6), (x + head * 0.35, neck - head * 0.6)], "#a5382e", 5)

    def words(self, text, x, y, size=54, color="#2d3a63"):
        """Printed letters, each on its own idea of the line."""
        face = font("hand", size)
        for letter in text:
            layer = Image.new("L", self.size, 0)
            ImageDraw.Draw(layer).text((x, y + self.dice.gauss(0, size * 0.05)), letter, 255, face, stroke_width=1)
            self.page.paste(Image.new("RGB", self.size, color), (0, 0), layer)
            x += face.getlength(letter) + self.dice.uniform(1, 4)

    def hallway(self, vx=512, vy=330, lockers="#d8a02c", floor="#5e8f78", wall="#9fc4b2", door="#c0392b", lamps=3, end=70, colored=True):
        """The hall outside, as everyone draws it."""
        w, h = self.size
        left, right, top, foot = vx - end * 0.8, vx + end * 0.8, vy - end, vy + end
        near = [(40, 60), (w - 40, 60), (w - 40, h - 110), (40, h - 110)]
        far = [(left, top), (right, top), (right, foot), (left, foot)]
        def on(a, b, t):
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        if colored:
            self.shape([near[3], near[2], far[2], far[3]], floor, 11, dense=0.75)
            self.shape([near[0], near[3], far[3], far[0]], wall, 12, dense=0.55, wax=0.6)
            self.shape([near[1], near[2], far[2], far[1]], wall, 12, dense=0.55, wax=0.6)
        for side in (0, 1):
            a, b, c, d = near[side], near[3 - side], far[3 - side], far[side]
            cuts = [0.0, 0.3, 0.52, 0.68, 0.8, 0.9]
            for t0, t1 in zip(cuts, cuts[1:]):
                hi0, lo0 = on(a, d, t0), on(b, c, t0)
                hi1, lo1 = on(a, d, t1), on(b, c, t1)
                quad = [on(lo0, hi0, 0.62), on(lo1, hi1, 0.62), lo1, lo0]
                if colored:
                    self.shape(quad, lockers, 10, dense=0.95)
                self.line(quad + [quad[0]], "#4b3a26", 6)
                m = on(on(quad[0], quad[3], 0.45), on(quad[1], quad[2], 0.45), 0.8)
                self.ring(m[0], m[1], 5, 5, "#4b3a26", 5)
        for corner in range(4):
            self.line([near[corner], far[corner]], "#3b332b", 7)
        self.line(far + [far[0]], "#3b332b", 7)
        for i in range(lamps):
            t = [0.12, 0.45, 0.7, 0.84][i]
            y = 60 + (top - 60) * t
            half = (w / 2 - 40) * (1 - t) * 0.2 + 8
            x = 512 + (vx - 512) * t
            self.shape([(x - half, y), (x + half, y), (x + half * 0.8, y + 26 * (1 - t) + 5), (x - half * 0.8, y + 26 * (1 - t) + 5)], "#f2cf3a", 8, "#c79a1e")
        dw = end * 0.42
        self.shape([(vx - dw, foot), (vx - dw, vy - end * 0.55), (vx + dw, vy - end * 0.55), (vx + dw, foot)], door, 7, "#5b1d17", 1.3)


def drawings():
    cells = {}

    def add(key, title, by, extra, says, shaky=5.0, color="#f4efe0", **hall):
        kid = Kid(key, shaky=shaky, color=color)
        kid.hallway(**hall)
        extra(kid)
        kid.words(title, 60, 672, 58)
        kid.words(by, 1024 - 60 - 24 * len(by), 684, 44, "#7a4a3a")
        cells["draw_" + key] = (kid.page, says)

    def sun(k, x=880, y=130):
        k.ring(x, y, 46, 46, "#e08a1c", 8, "#f5c72e")
        for i in range(9):
            a = i / 9 * math.tau
            k.line([(x + 62 * math.cos(a), y + 62 * math.sin(a)), (x + 100 * math.cos(a), y + 100 * math.sin(a))], "#f0a823", 8)

    def beach(k):
        sun(k)
        k.shape([(380, 640), (400, 560), (640, 560), (660, 640)], "#3f7fb8", 9, "#2f5f94")
        k.shape([(700, 640), (760, 560), (820, 640)], "#d6463a", 8, "#8f2b22")

    def family(k):
        k.person(330, 640, 250, "#c0503f"); k.person(450, 640, 280, "#3f6fae", "#20180f")
        k.person(570, 640, 170, "#e0a030", long_hair=True); k.person(670, 640, 120, "#7a55a0")

    def dog(k):
        k.shape([(420, 540), (600, 540), (610, 610), (410, 610)], "#a06a3a", 8, "#5b3a20")
        k.ring(640, 520, 42, 38, "#5b3a20", 7, "#a06a3a")
        for x in (430, 470, 560, 595):
            k.line([(x, 610), (x, 655)], "#5b3a20", 11)
        k.line([(412, 550), (370, 500)], "#5b3a20", 11)

    def moon(k):
        k.ring(840, 150, 60, 60, "#8a8a92", 8, "#e6e3d2")
        for x, y in ((180, 130), (300, 90), (650, 110), (760, 250)):
            k.line([(x - 16, y), (x + 16, y)], "#e0b52a", 7); k.line([(x, y - 16), (x, y + 16)], "#e0b52a", 7)
        k.person(512, 640, 210, "#c8ccd4")

    def rainbow(k):
        for i, c in enumerate(("#c93c31", "#e08a2a", "#ead03c", "#4f9a52", "#3a70b5", "#75489a")):
            r = 330 - i * 20
            k.line([(512 + r * math.cos(math.pi + a / 16 * math.pi), 420 + r * 0.9 * math.sin(math.pi + a / 16 * math.pi)) for a in range(17)], c, 15)

    def boat(k):
        k.shape([(360, 560), (680, 560), (620, 640), (410, 640)], "#a2453a", 9, "#5b1d17")
        k.line([(520, 560), (520, 380)], "#5b3a20", 10)
        k.shape([(535, 390), (650, 540), (535, 540)], "#f0ead8", 9, "#7d7566")

    def nurse(k):
        k.person(512, 645, 330, "#f1efe6", "#7d3a1e", long_hair=True)
        k.line([(512, 415), (512, 465)], "#c0392b", 11); k.line([(487, 440), (537, 440)], "#c0392b", 11)

    def nobody(k):
        pass

    def fish(k):
        for x, y, c in ((300, 250, "#e08a2a"), (640, 200, "#3a70b5"), (520, 600, "#c93c31"), (780, 480, "#4f9a52")):
            k.ring(x, y, 46, 24, c, 8, c); k.shape([(x + 46, y), (x + 86, y - 28), (x + 86, y + 28)], c, 7, c)

    def cake(k):
        k.shape([(390, 640), (390, 540), (640, 540), (640, 640)], "#e6a0ad", 9, "#a04a60")
        for i in range(8):
            k.line([(410 + i * 30, 540), (410 + i * 30, 500)], "#3a70b5", 7); k.line([(410 + i * 30, 492), (410 + i * 30, 482)], "#eaa020", 8)

    def tree(k):
        k.shape([(480, 640), (490, 420), (540, 420), (550, 640)], "#7a5230", 9, "#4a2f18")
        k.ring(512, 340, 150, 110, "#2f6b3a", 10, "#4f9a52")

    def seats(k):
        for i in range(5):
            for j in range(2):
                x, y = 250 + i * 125 + j * 30, 520 + j * 95
                k.line([(x - 34, y), (x + 34, y)], "#8a5a30", 10); k.line([(x - 28, y), (x - 28, y + 42)], "#6b6b70", 6); k.line([(x + 28, y), (x + 28, y + 42)], "#6b6b70", 6)

    add("beach", "My Summer at the Beach", "Dana", beach, "\"My Summer at the Beach,\" by Dana.")
    add("family", "My Family", "Rudy", family, "\"My Family,\" by Rudy.", lockers="#cc8f2a")
    add("dog", "My Dog Pickle", "Joanne", dog, "\"My Dog Pickle,\" by Joanne.", shaky=8, vx=540)
    add("moon", "On the Moon", "Theo", moon, "\"On the Moon,\" by Theo.", color="#d9dbe2", wall="#6f7fa0")
    add("rainbow", "A Rainbow I Saw", "Marisol", rainbow, "\"A Rainbow I Saw,\" by Marisol.", vy=350)
    add("boat", "Grandpa's Boat", "Peter", boat, "\"Grandpa's Boat,\" by Peter.", shaky=7)
    add("nurse", "When I Grow Up", "Colette", nurse, "\"When I Grow Up,\" by Colette.")
    add("house", "My House", "Sam", nobody, "\"My House,\" by Sam.", door="#c0392b", lamps=4)
    add("fish", "Under the Sea", "Anouk", fish, "\"Under the Sea,\" by Anouk.", floor="#3f7fb8", color="#dfe9ec")
    add("cake", "My Birthday", "Wendell", cake, "\"My Birthday,\" by Wendell. Eight candles.", lockers="#e0ab3c")
    add("tree", "The Woods", "Bea", tree, "\"The Woods,\" by Bea.", shaky=7, vx=490)
    add("class", "Our Class", "Oscar", seats, "\"Our Class,\" by Oscar.", vy=310)
    # The same hall from people who couldn't have compared notes.
    def crowd(k):
        for i in range(9):
            k.person(180 + i * 84, 650 - (i % 2) * 26, 190 + (i * 37) % 50, ("#c0503f", "#3f6fae", "#e0a030", "#4f8a5a", "#7a55a0")[i % 5], ("#4a3320", "#20180f", "#b0742c")[i % 3], long_hair=i % 3 == 1)
    add("bus", "Field Trip", "Lionel", crowd, "\"Field Trip,\" by Lionel.")
    def night(k):
        k.person(512, 520, 90, "#5b5f70", smile=False)
    add("dream", "What I Dreamed", "Nell", night, "\"What I Dreamed,\" by Nell.", wall="#4c5a78", floor="#3a4a5a", color="#c9cbd8", lamps=1)
    def sums(k):
        for i in range(27):
            x = 190 + (i % 9) * 80; k.line([(x, 520 + i // 9 * 48), (x + 4, 552 + i // 9 * 48)], "#7a55a0", 8)
    add("count", "All the Doors", "Ira", sums, "\"All the Doors,\" by Ira.")
    def small(k):
        k.person(512, 560, 110, "#e0a030", smile=True)
    add("me", "Me", "", small, "\"Me.\" It has no name on it.")
    sheet("drawings", cells, (512, 384), 4)


def friends():
    """The one drawing that isn't of the hall. It is taped up in Room 27 at the end."""
    k = Kid("friends", shaky=5.5)
    k.shape([(40, 480), (984, 480), (984, 650), (40, 650)], "#c9a25c", 12, dense=0.7)
    k.line([(40, 480), (984, 480)], "#3b332b", 8)
    k.shape([(90, 120), (330, 120), (330, 330), (90, 330)], "#f2b84a", 11, "#4b3a26")
    k.line([(210, 120), (210, 330)], "#4b3a26", 7); k.line([(90, 225), (330, 225)], "#4b3a26", 7)
    k.shape([(690, 170), (930, 170), (930, 320), (690, 320)], "#3f6f58", 11, "#7a5230")
    for i, (x, y) in enumerate(((420, 90), (520, 170), (610, 80), (400, 260), (640, 240), (760, 90), (880, 110), (500, 300), (60, 70), (590, 370), (960, 400), (240, 400), (760, 400), (90, 420), (330, 60))):
        spikes = [(x + (30 if n % 2 == 0 else 12) * math.sin(n / 10 * math.tau), y - (30 if n % 2 == 0 else 12) * math.cos(n / 10 * math.tau)) for n in range(10)]
        k.shape(spikes, ("#c93c31", "#3a70b5", "#e0a030", "#4f9a52", "#75489a")[i % 5], 8, dense=1.4)
    k.person(330, 640, 200, "#3f6fae", "#20180f"); k.person(500, 640, 200, "#e0a030", long_hair=True); k.person(670, 640, 210, "#c0503f", "#b0742c")
    k.shape([(480, 652), (544, 652), (544, 600), (480, 600)], "#8a8a92", 7, "#3b332b")
    k.words("Us", 60, 672, 58)
    k.words("Marisol", 1024 - 60 - 24 * 7, 684, 44, "#7a4a3a")
    sheet("friends", {"draw_us": (k.page, "\"Us,\" by Marisol.")}, (512, 384), 1)


# --- Notices

def lines(pen, x, y, rows, face, color, gap=1.25, center=None):
    for row in rows:
        if center is not None:
            pen.text((center, y), row, color, face, anchor="ma")
        else:
            pen.text((x, y), row, color, face)
        y += face.size * gap
    return y


def heron(pen, x, y, s, color):
    """The school's bird, standing."""
    def at(px, py):
        return x + px * s, y + py * s
    pen.polygon([at(-30, 0), at(-8, -22), at(26, -20), at(48, 14), at(20, 12), at(-14, 16)], color)
    pen.line([at(-24, -4), at(-44, -34), at(-30, -62), at(-44, -88)], color, int(9 * s), joint="curve")
    pen.ellipse((*at(-54, -100), *at(-34, -80)), color)
    pen.polygon([at(-52, -94), at(-96, -84), at(-52, -84)], color)
    pen.line([at(-40, -96), at(-14, -106)], color, max(1, int(3 * s)))
    pen.line([at(0, 14), at(2, 78), at(-14, 80)], color, int(4 * s))
    pen.line([at(10, 12), at(26, 40), at(4, 46)], color, int(4 * s))


def notices():
    cells, size = {}, (768, 1024)
    TEAL, RED, INK = "#24594a", "#b23a2c", "#2b2924"

    def page(color="#f5f0df"):
        p = paper(size, color, 3)
        return p, ImageDraw.Draw(p)

    p, d = page("#f4ecd2")
    d.rectangle((24, 24, 744, 1000), outline=TEAL, width=8)
    d.text((384, 60), "HARROW POND", TEAL, font("bold", 104), anchor="ma")
    d.text((384, 170), "ELEMENTARY SCHOOL", TEAL, font("bold", 58), anchor="ma")
    heron(d, 400, 560, 3.1, TEAL)
    d.text((384, 850), "Home of the Herons", RED, font("serif_bold", 56), anchor="ma")
    d.text((384, 925), "Kindergarten to Grade 6", INK, font("serif", 38), anchor="ma")
    cells["note_school"] = (p, "Harrow Pond Elementary School. Home of the Herons.")

    p, d = page()
    d.text((384, 40), "BELLS", TEAL, font("bold", 120), anchor="ma")
    y = 200
    for a, b in (("8:05", "Come in"), ("8:15", "First period"), ("9:05", "Second period"), ("9:55", "Recess"), ("10:15", "Third period"), ("11:05", "Lunch"), ("11:50", "Fourth period"), ("12:40", "Fifth period"), ("1:30", "Sixth period"), ("2:20", "Seventh period"), ("3:05", "Go home"), ("3:06", "Buses leave")):
        d.text((90, y), a, INK, font("typed", 44)); d.text((290, y), b, INK, font("typed", 44)); y += 62
    cells["note_bells"] = (p, "Bells. School ends at 3:05 and the buses leave at 3:06.")

    p, d = page("#fbf6e6")
    d.rectangle((0, 0, 768, 150), RED)
    d.text((384, 30), "HALL RULES", "#fbf3dc", font("bold", 104), anchor="ma")
    y = 200
    for i, row in enumerate((("Walk.",), ("Keep to the right.",), ("One hand on the wall if", "the lights are off."), ("Carry the hall pass", "during class."), ("In the North Hall,", "walk backward."))):
        d.text((60, y), f"{i + 1}.", RED, font("bold", 70))
        y = lines(d, 130, y + 6, row, font("sign", 54), INK, 1.15) + 40
    d.text((384, 940), "The North Hall is on the second floor.", "#7a7466", font("sign_light", 34), anchor="ma")
    cells["note_rules"] = (p, "Hall rules. Number five: In the North Hall, walk backward.")

    p, d = page("#f7f3e4")
    d.text((384, 40), "LUNCH", RED, font("round", 110), anchor="ma")
    d.text((384, 170), "Week of June 15", INK, font("serif", 46), anchor="ma")
    y = 270
    for day, food in (("Mon", "Pizza, green beans, pears"), ("Tue", "Soup, crackers, pears"), ("Wed", "Turkey, rice, pears"), ("Thu", "Breakfast for lunch"), ("Fri", "Hot dogs, ice cream cups")):
        d.text((60, y), day, TEAL, font("bold", 56)); d.text((210, y + 6), food, INK, font("serif", 42)); y += 126
    d.text((384, 955), "Milk is 25 cents.", "#7a7466", font("serif", 36), anchor="ma")
    cells["note_lunch"] = (p, "Lunch, week of June 15. Friday is hot dogs and ice cream cups.")

    p, d = page("#f6e9a6")
    d.text((384, 60), "FOUND", RED, font("bold", 190), anchor="ma")
    d.ellipse((230, 330, 540, 560), "#b98a52"); d.ellipse((430, 290, 600, 440), "#c79a62")
    for ex in (455, 555):
        d.ellipse((ex - 28, 262, ex + 28, 318), "#a87842")
    d.ellipse((545, 345, 565, 365), "#1d1712"); d.ellipse((592, 372, 610, 388), "#c0605a")
    lines(d, 0, 620, ["BISCUIT", "Class pet, Room 26"], font("sign", 60), INK, center=384)
    lines(d, 0, 790, ["He was in the art room.", "He is back in his tank."], font("sign_light", 44), INK, center=384)
    cells["note_biscuit"] = (p, "Found: Biscuit, class pet, Room 26. He is back in his tank.")

    p, d = page("#fdf8ea")
    d.text((384, 46), "DAYS LEFT", TEAL, font("bold", 110), anchor="ma")
    d.text((384, 170), "UNTIL SUMMER", TEAL, font("bold", 78), anchor="ma")
    for i in range(35):
        x, y = 92 + (i % 7) * 98, 320 + (i // 7) * 104
        d.rectangle((x - 40, y - 42, x + 40, y + 42), outline="#b9ae90", width=3)
        if i < 34:
            d.line((x - 26, y - 26, x + 26, y + 26), RED, 7); d.line((x - 26, y + 26, x + 26, y - 26), RED, 7)
    d.text((92 + 6 * 98, 320 + 4 * 104), "1", RED, font("hand", 90), anchor="mm")
    d.text((384, 920), "Last day of school", "#2d3a63", font("hand", 72), anchor="ma")
    cells["note_days"] = (p, "One day left until summer.")

    p, d = page("#e8efe4")
    d.text((384, 40), "WEEKLY", TEAL, font("serif_bold", 100), anchor="ma"); d.text((384, 145), "ATTENDANCE", TEAL, font("serif_bold", 84), anchor="ma")
    names = ("Dana", "Rudy", "Joanne", "Theo", "Marisol", "Peter", "Colette", "Sam")
    for r, name in enumerate(names):
        y = 300 + r * 78
        d.text((56, y), name, "#2d3a63", font("hand", 58))
        for c in range(9):
            if (r * 5 + c * 3) % 7:
                cx, cy, big = 290 + c * 50, y + 32, 21
                pts = [(cx + (big if k % 2 == 0 else big * 0.42) * math.sin(k / 10 * math.tau), cy - (big if k % 2 == 0 else big * 0.42) * math.cos(k / 10 * math.tau)) for k in range(10)]
                d.polygon(pts, "#d9a21f")
    cells["note_stars"] = (p, "Attendance. One star for each week without an absence.")

    p, d = page("#f2ead2")
    d.text((384, 50), "SPELLING", RED, font("bold", 110), anchor="ma")
    d.text((384, 170), "List 27", INK, font("serif", 54), anchor="ma")
    lines(d, 120, 270, ["1.  corridor", "2.  evening", "3.  excused", "4.  familiar", "5.  patient", "6.  rehearse", "7.  threshold", "8.  tomorrow", "9.  vacation"], font("typed", 54), INK, 1.35)
    cells["note_spelling"] = (p, "Spelling, list 27.")

    p, d = page("#f7f2e2")
    d.text((384, 40), "IN CASE OF FIRE", RED, font("bold", 92), anchor="ma")
    d.rectangle((80, 200, 688, 640), outline=INK, width=6)
    for x in (230, 384, 538):
        d.line((x, 200, x, 360), INK, 5); d.line((x, 480, x, 640), INK, 5)
    d.line((80, 360, 688, 360), INK, 5); d.line((80, 480, 688, 480), INK, 5)
    for a, b in (((150, 300), (150, 420)), ((150, 420), (640, 420)), ((640, 420), (640, 280)), ((640, 280), (460, 280)), ((460, 280), (460, 420))):
        d.line((*a, *b), RED, 9)
    d.polygon([(440, 414), (480, 414), (460, 446)], RED)
    d.ellipse((132, 282, 168, 318), RED)
    d.text((190, 262), "YOU", RED, font("sign", 38))
    lines(d, 0, 700, ["Line up. Follow the arrow.", "Leave everything at your desk.", "Meet at the flagpole."], font("sign", 48), INK, center=384)
    cells["note_fire"] = (p, "In case of fire, line up and follow the arrow. Meet at the flagpole.")

    p, d = page("#efe7f0")
    d.text((384, 50), "HELPERS", "#5b3f78", font("round", 100), anchor="ma")
    y = 220
    for a, b in (("Line leader", "Oscar"), ("Door holder", "Bea"), ("Erasers", "Ira"), ("Biscuit", "Nell"), ("Lights", "Sam"), ("Caboose", "Rudy")):
        d.rounded_rectangle((60, y, 708, y + 104), 20, "#fbf6e6", "#b7a3c6", 4)
        d.text((90, y + 24), a, "#5b3f78", font("sign", 50)); d.text((670, y + 18), b, "#2d3a63", font("hand", 64), anchor="ra"); y += 124
    cells["note_helpers"] = (p, "This week's helpers.")

    p, d = page("#e6ecf2")
    d.text((384, 40), "ROOM 23", "#2f4f7a", font("bold", 130), anchor="ma")
    lines(d, 0, 230, ["Please knock and wait", "for the teacher to", "open the door."], font("sign", 66), INK, center=384)
    d.text((384, 620), "Thank you!", RED, font("hand", 120), anchor="ma")
    cells["note_knock"] = (p, "\"Please knock and wait for the teacher to open the door.\"")

    p, d = page("#fbf6e6")
    rows = [("E", 250), ("F P", 170), ("T O Z", 124), ("L P E D", 92), ("P E C F D", 66), ("E D F C Z P", 46), ("F E L O P Z D", 30), ("D E F P O T E C", 21)]
    y = 40
    for text, big in rows:
        d.text((384, y), text, "#16140f", font("bold", big), anchor="ma"); y += big * 0.98 + 26
    d.line((100, 640, 668, 640), RED, 6)
    cells["eye_chart"] = (p, "")

    p, d = page("#cfe0d2")
    d.text((384, 46), "FIELD DAY", TEAL, font("bold", 120), anchor="ma")
    d.text((384, 180), "Sign up below", INK, font("serif", 48), anchor="ma")
    y = 290
    for a, b in (("Sack race", "Theo, Marisol"), ("Three-legged race", "Peter"), ("Egg and spoon", "Dana, Nell"), ("Tug of war", "Rudy"), ("Relay", "Oscar, Bea, Sam")):
        d.text((60, y), a, TEAL, font("sign", 48)); d.text((80, y + 54), b, "#2d3a63", font("hand", 58)); d.line((60, y + 118, 708, y + 118), "#8ba896", 3); y += 134
    cells["note_field"] = (p, "The sign-up sheet for Field Day.")

    p, d = page("#2f5a46")
    d.text((384, 60), "READ", "#f0e6c8", font("bold", 260), anchor="ma")
    d.polygon([(130, 520), (384, 580), (384, 900), (130, 840)], "#f0e6c8"); d.polygon([(638, 520), (384, 580), (384, 900), (638, 840)], "#dccfa8")
    for i in range(7):
        d.line((165, 585 + i * 38, 350, 628 + i * 38), "#8a8168", 5); d.line((418, 628 + i * 38, 603, 585 + i * 38), "#8a8168", 5)
    d.text((384, 940), "VISIT THE LIBRARY", "#f0e6c8", font("sign", 40), anchor="ma")
    cells["note_read"] = (p, "\"Read. Visit the library.\"")

    p, d = page("#f3ecd8")
    d.text((384, 46), "WASH YOUR HANDS", "#2f4f7a", font("bold", 88), anchor="ma")
    for i, row in enumerate(("Wet your hands.", "Use soap.", "Rub for twenty seconds.", "Rinse.", "Dry with a paper towel.", "Turn off the water.")):
        d.ellipse((60, 200 + i * 120, 140, 280 + i * 120), "#2f4f7a"); d.text((100, 240 + i * 120), str(i + 1), "#f3ecd8", font("bold", 56), anchor="mm")
        d.text((170, 212 + i * 120), row, INK, font("sign", 48))
    cells["note_wash"] = (p, "How to wash your hands, in six steps.")

    p, d = page("#f8f3e2")
    d.text((384, 46), "2 0   Q U E S T I O N S", TEAL, font("sign", 48), anchor="ma")
    lines(d, 70, 150, ["1. Is it bigger than a desk?", "2. Is it in the room?", "3. Is it made of wood?", "4. Can you sit on it?", "5. Does it make a sound?", "6. Is it the piano?"], font("hand", 58), "#2d3a63", 1.5)
    d.text((384, 760), "Yes!", RED, font("hand", 66), anchor="ma")
    d.text((384, 840), "Six questions. Well done.", RED, font("hand", 66), anchor="ma")
    cells["note_questions"] = (p, "Twenty questions. The class guessed the piano in six.")
    sheet("notices", cells, (384, 512), 4)


# --- The filmstrip, in flat colors that have started to turn pink

FILM = {"ink": "#40342c", "wall": "#e6cf9c", "low": "#7fa58c", "floor": "#c9a66b", "door": "#b8583c", "locker": "#d8973a", "lamp": "#fff3cc", "tim": "#3f6d8c", "skin": "#e8b98c", "dark": "#2c3340"}


def film_hall(d, w, h, vx, vy, end, lit=9, doors=None, wall=None):
    F = FILM
    far = (vx - end, vy - end * 0.8, vx + end, vy + end * 0.9)
    d.rectangle((0, 0, w, h), wall or F["wall"])
    d.polygon([(0, 0), (w, 0), (far[2], far[1]), (far[0], far[1])], "#f0dfb6")
    d.polygon([(0, h), (w, h), (far[2], far[3]), (far[0], far[3])], F["floor"])
    for side in (0, 1):
        X = (0, far[0]) if side == 0 else (w, far[2])
        def at(t, up):
            t = 1 - (1 - t) ** 1.9
            x = X[0] + (X[1] - X[0]) * t
            top, foot = far[1] * t, h + (far[3] - h) * t
            return x, foot + (top - foot) * up
        d.polygon([at(0, 0), at(0, 0.42), at(1, 0.42), at(1, 0)], F["low"])
        for i in range(7):
            a, b = i / 7 + 0.02, i / 7 + 0.1
            color = F["door"] if (i % 2 == side) else F["locker"]
            d.polygon([at(a, 0), at(a, 0.72), at(b, 0.72), at(b, 0)], color, F["ink"])
    d.rectangle(far, "#d9c08c")
    for i in range(6):
        t = 1 - (1 - i / 6) ** 1.9
        y, half = far[1] * t + 8 * (1 - t), w * 0.12 * (1 - t) + 4
        x = w / 2 + (vx - w / 2) * t
        d.polygon([(x - half, y), (x + half, y), (x + half * 0.85, y + 16 * (1 - t) + 2), (x - half * 0.85, y + 16 * (1 - t) + 2)], F["lamp"] if i < lit else "#a8976a")
    return far


def film_tim(d, x, foot, s, coat=None, back=False):
    F = FILM
    d.rounded_rectangle((x - 20 * s, foot - 60 * s, x - 3 * s, foot), 5 * s, F["ink"]); d.rounded_rectangle((x + 3 * s, foot - 60 * s, x + 20 * s, foot), 5 * s, F["ink"])
    d.rounded_rectangle((x - 29 * s, foot - 125 * s, x + 29 * s, foot - 52 * s), 14 * s, coat or F["tim"])
    d.rounded_rectangle((x - 41 * s, foot - 120 * s, x - 28 * s, foot - 62 * s), 6 * s, coat or F["tim"]); d.rounded_rectangle((x + 28 * s, foot - 120 * s, x + 41 * s, foot - 62 * s), 6 * s, coat or F["tim"])
    d.ellipse((x - 27 * s, foot - 180 * s, x + 27 * s, foot - 122 * s), F["skin"])
    d.pieslice((x - 30 * s, foot - 188 * s, x + 30 * s, foot - 126 * s), 0 if back else 180, 360, "#6b4326")
    if back:
        d.pieslice((x - 30 * s, foot - 188 * s, x + 30 * s, foot - 126 * s), 0, 360, "#6b4326")
        return
    for side in (-1, 1):
        d.ellipse((x + side * 11 * s - 3 * s, foot - 154 * s, x + side * 11 * s + 3 * s, foot - 148 * s), F["ink"])
    d.arc((x - 11 * s, foot - 148 * s, x + 11 * s, foot - 132 * s), 20, 160, F["ink"], max(1, int(3 * s)))


def film():
    cells, W, H, F = {}, 1024, 768, FILM

    def frame(key, draw, lit=9, hall=(512, 330, 70), wall=None, plain=None):
        p = Image.new("RGB", (W, H), plain or F["wall"])
        d = ImageDraw.Draw(p)
        far = None if plain else film_hall(d, W, H, *hall, lit=lit, wall=wall)
        draw(d, far)
        a = np.asarray(p, float) * [1.04, 0.93, 0.86] + [6, 2, 4]
        a += grain.standard_normal((H, W))[..., None] * 5
        yy, xx = np.mgrid[0:H, 0:W]
        a *= (1.06 - 0.34 * (((xx / W - 0.5) ** 2 + (yy / H - 0.5) ** 2) * 2))[..., None]
        p = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        s = ImageDraw.Draw(p)
        for _ in range(9):
            x, y = dice.randrange(W), dice.randrange(H)
            s.line((x, y, x + dice.randint(-9, 9), y + dice.randint(6, 40)), "#d8c6a8", 1)
        cells["film_" + key] = (p, "")

    def title(d, _):
        for i in range(9):
            r = 420 - i * 42
            d.ellipse((512 - r, 700 - r, 512 + r, 700 + r), ("#d8973a", "#e6b060", "#b8583c")[i % 3])
        d.text((512, 90), "SAFETY IN", F["ink"], font("round", 88), anchor="ma"); d.text((512, 190), "THE HALLWAY", F["ink"], font("round", 116), anchor="ma")
        d.text((512, 700), "SUNDIAL CLASSROOM FILMS    No. 27", "#f3e4c0", font("sign", 34), anchor="ma")
    frame("title", title, plain="#ead39e")
    frame("tim", lambda d, f: film_tim(d, 512, 690, 1.9))
    def leaving(d, f):
        film_tim(d, 380, 640, 1.3, back=True); film_tim(d, 640, 600, 1.05, "#b8583c", True); film_tim(d, 520, 520, 0.7, "#4f7a56", True)
    frame("leaving", leaving)
    frame("waits", lambda d, f: None, hall=(512, 350, 46))
    def counting(d, f):
        for i, (x, y) in enumerate(((95, 230), (240, 262), (330, 290), (930, 230), (785, 262), (695, 290), (512, 330))):
            d.ellipse((x - 34, y - 34, x + 34, y + 34), "#f7ecd0", F["ink"], 4); d.text((x, y), str(i + 1), F["door"], font("bold", 50), anchor="mm")
        film_tim(d, 512, 740, 1.2, back=True)
    frame("count", counting)
    def bedtime(d, f):
        film_tim(d, 512, 720, 1.0, back=True)
    frame("bedtime", bedtime, lit=2, wall="#a8976a")
    def door(d, f):
        d.rectangle((300, 60, 724, 768), F["door"], F["ink"], 6); d.rectangle((420, 150, 604, 360), "#fff0c4", F["ink"], 6)
        d.ellipse((640, 420, 680, 460), "#e0b85a", F["ink"], 3); d.text((512, 90), "23", "#f7ecd0", font("bold", 60), anchor="ma")
        for x in (450, 500, 552):
            d.pieslice((x - 26, 310, x + 26, 410), 180, 360, F["ink"])
        d.rectangle((400, 362, 624, 420), F["door"])
        film_tim(d, 860, 740, 1.7)
    frame("door", door, plain="#7fa58c")
    def still(d, f):
        film_tim(d, 512, 560, 1.0)
        d.ellipse((400, 550, 624, 585), None, F["door"], 6)
    frame("still", still, hall=(512, 330, 60))
    def coat(d, f):
        for i in range(7):
            x = 110 + i * 134
            d.line((x, 210, x, 250), F["ink"], 8)
            d.polygon([(x - 46, 270), (x + 46, 270), (x + 58, 480), (x - 58, 480)], F["tim"] if i == 3 else "#c9b27c", F["ink"])
            d.text((x, 520), ("ANN", "SUE", "BOB", "TIM", "KAY", "JOE", "MAY")[i], F["ink"], font("bold", 46), anchor="ma")
        d.rectangle((40, 196, 984, 214), "#8a5a32")
        film_tim(d, 512, 760, 0.9, back=True)
    frame("coat", coat, plain="#e6cf9c")
    def later(d, f):
        film_tim(d, 512, 690, 1.9, "#7a6a58")
    frame("later", later, wall="#d3b684", lit=4)
    def last(d, f):
        for i in range(12):
            x, y = 150 + (i % 4) * 190, 150 + (i // 4) * 170
            d.rectangle((x, y, x + 150, y + 130), "#f7ecd0", F["ink"], 4); d.rectangle((x, y, x + 150, y + 34), F["door"])
            d.text((x + 75, y + 82), str((14, 9, 22, 12, 6, 20, 17, 11, 25, 8, 16, 19)[i]), F["ink"], font("bold", 72), anchor="mm")
    frame("last", last, plain="#7fa58c")
    def talk(d, f):
        d.text((512, 60), "THINGS TO TALK ABOUT", F["door"], font("round", 58), anchor="ma")
        lines(d, 90, 190, ["Which side do we walk on?", "What if the lights go out?", "What if you are lost?", "Where do we go in a fire?"], font("serif", 58), F["ink"], 1.9)
    frame("talk", talk, plain="#efe0b8")
    frame("tim_far", lambda d, f: film_tim(d, 512, 392, 0.32), hall=(512, 330, 70))
    def end(d, f):
        d.text((512, 220), "THE END", F["ink"], font("round", 150), anchor="ma")
        d.text((512, 470), "Please rewind for the next class.", F["ink"], font("serif", 48), anchor="ma")
    frame("end", end, plain="#ead39e")
    frame("white", lambda d, f: None, plain="#fff6e0")
    sheet("film", cells, (512, 384), 4)


# --- Clear sheets for the overhead projector. Dark where light is kept back.

def clears():
    cells, size = {}, (768, 768)

    def clear():
        p = Image.new("RGB", size, "#ffffff")
        return p, ImageDraw.Draw(p)
    INK = "#26232e"

    p, d = clear()
    vx, vy = 384, 330
    for a in ((40, 60), (728, 60), (728, 640), (40, 640)):
        d.line((*a, vx + (a[0] - vx) * 0.13, vy + (a[1] - vy) * 0.17), INK, 6)
    d.rectangle((vx - 45, vy - 46, vx + 45, vy + 53), outline=INK, width=5)
    d.text((40, 690), "1.  One-point perspective", INK, font("hand", 48))
    cells["clear_hall"] = (p, "One-point perspective: a hall.")

    p, d = clear()
    for side in (-1, 1):
        for i in range(8):
            t0, t1 = 1 - (1 - i / 8) ** 1.8, 1 - (1 - (i + 0.86) / 8) ** 1.8
            def at(t, up):
                x = vx + side * (344 + (45 - 344) * t); top, foot = 60 + (vy - 46 - 60) * t, 640 + (vy + 53 - 640) * t
                return x, foot + (top - foot) * up
            d.polygon([at(t0, 0.0), at(t0, 0.66), at(t1, 0.66), at(t1, 0.0)], None, "#b4541e", 4)
            a, b = at(t0 * 0.2 + t1 * 0.8, 0.36), at(t0 * 0.2 + t1 * 0.8, 0.3)
            d.line((*a, *b), "#b4541e", 4)
    d.text((40, 690), "2.  Lockers", "#b4541e", font("hand", 48))
    cells["clear_lockers"] = (p, "Lockers, to lay over a hall.")

    p, d = clear()
    d.rectangle((vx - 22, vy - 20, vx + 22, vy + 53), outline="#1f6b4a", width=4); d.rectangle((vx - 7, vy - 12, vx + 9, vy + 10), "#ffe27a", "#1f6b4a", 2)
    d.polygon([(vx - 7, vy + 53), (vx + 9, vy + 53), (vx + 190, 640), (vx - 170, 640)], "#fff0a8")
    d.text((40, 690), "3.  A door, for interest", "#1f6b4a", font("hand", 48))
    cells["clear_door"] = (p, "A door at the end, for interest.")

    p, d = clear()
    x, foot = vx, vy + 58
    d.ellipse((x - 7, foot - 48, x + 7, foot - 34), "#3c3c78"); d.polygon([(x - 8, foot - 33), (x + 8, foot - 33), (x + 9, foot - 14), (x - 9, foot - 14)], "#3c3c78")
    d.line((x - 4, foot - 14, x - 5, foot), "#3c3c78", 4); d.line((x + 4, foot - 14, x + 5, foot), "#3c3c78", 4)
    d.line((x + 90, foot - 60, x + 24, foot - 30), "#3c3c78", 3); d.polygon([(x + 18, foot - 27), (x + 34, foot - 28), (x + 28, foot - 40)], "#3c3c78")
    d.text((x + 100, foot - 86), "5 ft", "#3c3c78", font("hand", 54))
    d.text((40, 690), "4.  A person, for scale", "#3c3c78", font("hand", 48))
    cells["clear_you"] = (p, "A small person, for scale.")

    p, d = clear()
    d.ellipse((264, 100, 504, 260), None, INK, 6); d.ellipse((224, 240, 544, 560), None, INK, 6)
    for e in (300, 468):
        d.ellipse((e - 34, 70, e + 34, 138), "#ffffff", INK, 6); d.ellipse((e - 10, 94, e + 10, 114), INK)
    for a, b, c, t in ((384, 330, 640, "heart"), (330, 420, 90, "stomach"), (430, 480, 640, "liver"), (384, 180, 90, "brain")):
        d.ellipse((a - 26, b - 20, a + 26, b + 20), "#e8a0a0", INK, 4); d.line((a, b, c, b - 20), INK, 3); d.text((c, b - 26), t, INK, font("hand", 44), anchor="mb")
    for side in (-1, 1):
        d.line([(384 + side * 150, 480), (384 + side * 260, 560), (384 + side * 170, 640), (384 + side * 280, 650)], INK, 7, joint="curve")
    d.text((40, 690), "The Frog", INK, font("hand", 54))
    cells["clear_frog"] = (p, "The parts of a frog.")

    p, d = clear()
    for i in range(1, 8):
        for j in range(1, 8):
            v = i * j
            d.text((40 + j * 90, 30 + i * 78), str(v), INK, font("typed", 40), anchor="mm")
    d.line((86, 40, 86, 640), INK, 3)
    d.text((40, 690), "Times table", INK, font("hand", 48))
    cells["clear_times"] = (p, "A times table.")
    sheet("clears", cells, (512, 512), 3)


# --- Pull-down maps

def coast(seed, cx, cy, r, rough=0.35, n=220):
    q = np.random.default_rng(seed)
    a = np.linspace(0, math.tau, n, endpoint=False)
    k = 1 + sum(q.normal(0, rough / f ** 0.9) * np.sin(a * f + q.uniform(0, 6)) for f in range(2, 26)) * 0.5
    return [(cx + r * m * math.cos(t) * 1.25, cy + r * m * math.sin(t)) for t, m in zip(a, k)]


def maps():
    cells, W, H = {}, 1536, 1024

    def base(title, sea="#a9c8cc"):
        p = paper((W, H), sea, 3); d = ImageDraw.Draw(p)
        for x in range(0, W, 128):
            d.line((x, 0, x, H), "#8fb3b8", 2)
        for y in range(0, H, 128):
            d.line((0, y, W, y), "#8fb3b8", 2)
        d.rectangle((14, 14, W - 14, H - 14), outline="#4a3d2a", width=8)
        d.rectangle((60, H - 170, 620, H - 60), "#f4ead0", "#4a3d2a", 4)
        d.text((340, H - 152), title, "#4a3d2a", font("serif_bold", 50), anchor="ma")
        d.text((340, H - 96), "Tillinghast School Map Co.", "#4a3d2a", font("serif", 26), anchor="ma")
        return p, d

    def land(p, pts, color, name=None, size=40, dx=0, dy=0):
        mask = Image.new("L", (W, H), 0); ImageDraw.Draw(mask).polygon(pts, 255)
        halo = mask.filter(ImageFilter.GaussianBlur(9)); p.paste("#7fa9b0", (0, 0), halo.point(lambda v: int(v * 0.5)))
        p.paste(color, (0, 0), mask)
        d = ImageDraw.Draw(p); d.line(pts + [pts[0]], "#5b4a32", 3)
        if name:
            cx, cy = sum(q[0] for q in pts) / len(pts), sum(q[1] for q in pts) / len(pts)
            d.text((cx + dx, cy + dy), name, "#3a2f20", font("serif_bold", size), anchor="mm")
    TINT = ["#e3c98a", "#d9a98c", "#b9c98f", "#cdb0c0", "#e6d9a8", "#c7b98f", "#a9bfa0"]

    # The world, and Osmere.
    p, d = base("THE WORLD")
    earth(p, (30, 30, W - 30, H - 190), 30)
    cells["map_world"] = (p, "The World.")

    p, d = base("OSMERE", "#b4cdd0")
    land(p, coast(27, 760, 480, 330), "#e3c98a")
    d = ImageDraw.Draw(p)
    for (x, y, n, big) in ((620, 330, "Harrow", 30), (900, 300, "Lesser Harrow", 26), (760, 480, "OSMERE CITY", 38), (560, 560, "Millpond", 30), (980, 520, "Eastport", 30), (800, 690, "Port Anne", 30), (690, 610, "Selwick", 26)):
        d.ellipse((x - 7, y - 7, x + 7, y + 7), "#8f2b22"); d.text((x + 16, y - 4), n, "#3a2f20", font("serif_bold" if big > 30 else "serif", big), anchor="lm")
    d.line([(620, 330), (760, 480), (560, 560)], "#8f2b22", 4); d.line([(760, 480), (980, 520), (800, 690)], "#8f2b22", 4)
    d.rectangle((1130, 700, 1480, 960), "#f4ead0", "#4a3d2a", 4)
    lines(d, 1155, 720, ["Capital: Osmere City", "Population: 260,000", "Exports: chalk, wax", "Money: the crown", "Highest point: 912 m"], font("serif", 34), "#3a2f20", 1.35)
    cells["map_osmere"] = (p, "Osmere. Capital: Osmere City. Exports: chalk, wax.")

    p, d = base("OUR SCHOOL", "#e8dfc4")
    d.rectangle((160, 160, 1376, 820), "#f6efd9", "#4a3d2a", 8)
    d.rectangle((160, 440, 1376, 540), "#c9dccb", "#4a3d2a", 5)
    for i, x in enumerate(range(160, 1376, 152)):
        d.line((x, 160, x, 440), "#4a3d2a", 5); d.line((x, 540, x, 820), "#4a3d2a", 5)
        d.text((x + 76, 300), str(12 + i), "#4a3d2a", font("bold", 54), anchor="mm"); d.text((x + 76, 680), str(20 + i), "#4a3d2a", font("bold", 54), anchor="mm")
    d.ellipse((740, 470, 780, 510), "#c8553d"); d.text((800, 490), "WE ARE HERE", "#c8553d", font("sign", 36), anchor="lm")
    d.line((1376, 440, 1530, 440), "#4a3d2a", 5); d.line((1376, 540, 1530, 540), "#4a3d2a", 5)
    cells["map_school"] = (p, "A map of our school. A red dot marks where we are.")
    sheet("maps", cells, (1024, 683), 2)
    globe()


def earth(p, box, size):
    """Real coasts, from NASA's photograph in the museum, painted like a school map."""
    w, h = box[2] - box[0], box[3] - box[1]
    photo = np.asarray(Image.open(ROOT / "art/textures/museum_blue_marble/color.jpg").convert("RGB").resize((w, h), Image.LANCZOS), float)
    land = (photo[..., 2] < photo[..., 0] * 1.25 + 14) | (photo.sum(axis=2) > 560)
    land = gaussian_filter(land.astype(float), 1.4) > 0.5
    xx, yy = np.mgrid[0:w, 0:h][0].T / w * 360 - 180, 90 - np.mgrid[0:w, 0:h][1].T / h * 180
    zones = [("NORTH AMERICA", "#e3c98a", (xx < -30) & (yy > 12), -100, 44), ("SOUTH AMERICA", "#d9a98c", (xx < -30) & (yy <= 12), -58, -12),
             ("AFRICA", "#cdb0c0", (xx > -20) & (xx < 52) & (yy < 36) & (yy > -40) & ~((xx > 34) & (yy > 12 + (43 - xx) * 1.6)), 20, 6),
             ("EUROPE", "#b9c98f", (xx > -30) & (xx < 50) & (yy >= 36), 22, 52), ("AUSTRALIA", "#c7b98f", (xx > 110) & (yy < -10), 134, -25), ("ASIA", "#e6d9a8", (xx > 30), 92, 46)]
    a = np.asarray(p, float).copy()
    part = a[box[1]:box[3], box[0]:box[2]]
    taken = np.zeros_like(land)
    ice = (yy < -60) | (yy > 83) | ((xx > -58) & (xx < -18) & (yy > 60))
    for name, tint, zone, _, _ in [("", "#eef0ea", ice, 0, 0)] + zones:
        here = land & zone & ~taken
        taken |= here
        part[here] = [int(tint[i:i + 2], 16) for i in (1, 3, 5)]
    shore = gaussian_filter(land.astype(float), 4)
    part[~land] *= (1 - 0.35 * shore[~land])[..., None]
    edge = land ^ (gaussian_filter(land.astype(float), 1.0) > 0.8)
    part[edge & land] = (91, 74, 50)
    a[box[1]:box[3], box[0]:box[2]] = part
    p.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))
    d = ImageDraw.Draw(p)

    def at(lon, lat):
        return box[0] + (lon + 180) / 360 * w, box[1] + (90 - lat) / 180 * h
    for name, _, _, lon, lat in zones:
        d.text(at(lon, lat), name, "#3a2f20", font("serif_bold", size), anchor="mm")
    x, y = at(-31, 24)
    pts = coast(27, x, y, w * 0.022)
    d.polygon(pts, "#c8553d"); d.line(pts + [pts[0]], "#5b4a32", 3)
    d.text((x, y + w * 0.032), "OSMERE", "#3a2f20", font("serif_bold", round(size * 0.85)), anchor="mm")


def globe():
    W, H = 2048, 1024
    p = Image.new("RGB", (W, H), "#7fa9bd")
    d = ImageDraw.Draw(p)
    for x in range(0, W, 128):
        d.line((x, 0, x, H), "#6d98ad", 2)
    for y in range(0, H, 128):
        d.line((0, y, W, y), "#6d98ad", 2)
    earth(p, (0, 0, W, H), 34)
    p.save(OUT / "globe.webp", quality=84)


# --- What the microscope shows

def slides():
    cells, S = {}, 768

    def field(color):
        a = np.ones((S, S, 3)) * [int(color[i:i + 2], 16) for i in (1, 3, 5)]
        a += gaussian_filter(grain.standard_normal((S, S)), 30)[..., None] * 500
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    p = field("#e9d3dd"); d = ImageDraw.Draw(p)
    for r in range(-1, 12):
        for c in range(-1, 7):
            x, y = c * 128 + (r % 2) * 64, r * 70
            d.rounded_rectangle((x + 3, y + 3, x + 125, y + 67), 14, None, "#8a4a70", 4)
            q = random.Random(r * 9 + c)
            nx, ny = x + q.randint(20, 95), y + q.randint(16, 44); d.ellipse((nx - 9, ny - 9, nx + 9, ny + 9), "#7a2f60")
    cells["slide_onion"] = (p, "Onion skin.")
    p = field("#dfe6cf"); d = ImageDraw.Draw(p)
    for i in range(40):
        q = random.Random(i); x, y, r = q.randint(0, S), q.randint(0, S), q.randint(10, 44)
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), "#8fb06a", "#3f6a35", 3); d.ellipse((x - r * .3, y - r * .3, x + r * .2, y + r * .2), "#4f7f3f")
        if i % 4 == 0:
            d.line([(x + r, y), (x + r + 30, y - 12), (x + r + 58, y + 8)], "#3f6a35", 3)
    cells["slide_pond"] = (p, "Harrow Pond, one drop.")
    p = field("#efe6d2"); d = ImageDraw.Draw(p)
    d.line([(-20, 520), (260, 420), (520, 380), (800, 210)], "#4a3020", 70, joint="curve"); d.line([(-20, 510), (260, 410), (520, 370), (800, 200)], "#7a5234", 34, joint="curve")
    cells["slide_hair"] = (p, "A hair.")
    p = field("#e8e3d6"); d = ImageDraw.Draw(p)
    for i in range(130):
        q = random.Random(i + 60); x, y, r = q.randint(0, S), q.randint(0, S), q.randint(5, 20)
        k = q.randint(5, 8); a0 = q.random() * 6
        d.polygon([(x + r * q.uniform(.6, 1.1) * math.cos(a0 + j / k * math.tau), y + r * q.uniform(.6, 1.1) * math.sin(a0 + j / k * math.tau)) for j in range(k)], "#fbfaf4", "#a59f8c")
    cells["slide_chalk"] = (p, "Chalk dust. It is made of tiny shells.")
    # Wax, from the floor. It has the hall in it.
    p = field("#e9d9a6"); d = ImageDraw.Draw(p)
    for i in range(9):
        q = random.Random(i + 5); pts = [(q.randint(0, S), 0), (q.randint(0, S), S // 2), (q.randint(0, S), S)]; d.line(pts, "#d2bd80", 5)
    kid = Kid("wax", (768, 768), "#e9d9a6", 1.5); kid.hallway(vx=384, vy=360, end=40, colored=False)
    small = kid.page.crop((40, 40, 728, 680)).resize((300, 280), Image.LANCZOS)
    m = Image.new("L", (300, 280), 0); ImageDraw.Draw(m).ellipse((20, 20, 280, 260), 170); p.paste(small, (234, 244), m.filter(ImageFilter.GaussianBlur(16)))
    cells["slide_wax"] = (p, "Floor wax from the second floor.")
    p = field("#d6dce4"); d = ImageDraw.Draw(p)
    for i in range(6):
        q = random.Random(i + 31); x, y = 130 + (i % 3) * 250, 230 + (i // 3) * 300
        for k in range(6):
            a = k / 6 * math.tau; d.line((x, y, x + 100 * math.cos(a), y + 100 * math.sin(a)), "#f8fbff", 9)
            for t in (0.45, 0.7):
                for side in (-1, 1):
                    bx, by = x + 100 * t * math.cos(a), y + 100 * t * math.sin(a); d.line((bx, by, bx + 30 * math.cos(a + side * 0.9), by + 30 * math.sin(a + side * 0.9)), "#f8fbff", 6)
    cells["slide_snow"] = (p, "Snowflakes, set in glue in January.")
    cells = {k: (v[0].filter(ImageFilter.GaussianBlur(0.8)), v[1]) for k, v in cells.items()}
    sheet("slides", cells, (512, 512), 3)


# --- A picture book from the library

def book():
    cells = {}
    text = [("THE LONG HALL", "", 3), ("One day Wren left Room 12", "to get a drink of water.", 3), ("She walked past the lockers.", "She walked past the art room.", 3), ("\"This hall is too long,\" said Wren.", "The fountain was still far away.", 4), ("Wren turned around.", "She walked backward down the hall.", 3), ("Soon she came to the fountain.", "The water was cold.", 3), ("Then she went back to Room 12.", "Her class had saved her a seat.", 2), ("THE END", "", 1)]
    for i, (a, b, lamps) in enumerate(text):
        full = Kid(f"page{i}", (1024, 768), "#f8f2de", 2.5)
        full.hallway(lamps=lamps, end=70 - i * 3, wall=("#9fc4b2", "#9fc4b2", "#9fc4b2", "#8fb3a8", "#7f9fa0", "#9fc4b2", "#6f8494", "#e6cf9c")[i])
        if i not in (0, 7):
            full.person(512, (640, 560, 480, 560, 640, 600)[i - 1], (240, 180, 120, 180, 240, 200)[i - 1], "#c0503f", "#20180f", long_hair=True)
        if i == 5:
            full.shape([(700, 640), (700, 500), (800, 500), (800, 640)], "#c8ccd0", 9, "#6b6f74")
        page = paper((900, 900), "#f8f2de", 3)
        page.paste(full.page.crop((30, 40, 994, 668)).resize((820, 534), Image.LANCZOS), (40, 60))
        d = ImageDraw.Draw(page)
        face = font("serif_bold" if i in (0, 7) else "serif", 78 if i in (0, 7) else 46)
        d.text((450, 670), a, "#2b2924", face, anchor="ma"); d.text((450, 770), b, "#2b2924", font("serif", 46), anchor="ma")
        cells[f"book_{i}"] = (page, a.capitalize() if i in (0, 7) else f"{a} {b}")
    sheet("book", cells, (512, 512), 4)


# --- Signs, and what was left on the chalkboards

def signs():
    cells, S = {}, 512
    p = Image.new("RGB", (S, S), "#f4f1e6"); d = ImageDraw.Draw(p)
    d.ellipse((6, 6, 506, 506), "#f6f3e8", "#2b2924", 5)
    for i in range(60):
        a = i / 60 * math.tau; r = 226 if i % 5 == 0 else 236
        d.line((256 + r * math.sin(a), 256 - r * math.cos(a), 256 + 246 * math.sin(a), 256 - 246 * math.cos(a)), "#2b2924", 8 if i % 5 == 0 else 3)
    for i in range(1, 13):
        a = i / 12 * math.tau; d.text((256 + 188 * math.sin(a), 256 - 188 * math.cos(a)), str(i), "#1d1b17", font("sign", 66), anchor="mm")
    d.text((256, 340), "HARROW", "#7a7466", font("sign", 22), anchor="mm")
    cells["sign_clock"] = (p, "")
    p = Image.new("RGB", (S, S), "#2a0d0a"); d = ImageDraw.Draw(p)
    d.rectangle((0, 128, S, 384), "#c22a1c"); d.text((256, 262), "EXIT", "#ffe9dc", font("bold", 236), anchor="mm")
    cells["sign_exit"] = (p, "")
    p = Image.new("RGB", (S, S), "#f1e9d0"); d = ImageDraw.Draw(p)
    for i in range(9):
        y = 480 - i * 56; d.line((0, y, 200, y), "#24594a", 8); d.text((230, y), f"{3 + i // 3} ft" if i % 3 == 0 else "", "#24594a", font("bold", 56), anchor="lm")
    for name, y in (("Dana", 316), ("Theo", 264), ("Oscar", 212), ("Bea", 160), ("Colette", 108)):
        d.line((300, y, 360, y), "#b23a2c", 5); d.text((370, y), name, "#2d3a63", font("hand", 44), anchor="lm")
    cells["sign_height"] = (p, "")
    p = Image.new("RGB", (S, S), "#c9975a"); d = ImageDraw.Draw(p)
    for y in range(0, S, 7):
        d.line((0, y, S, y + dice.randint(-3, 3)), "#bd8a4e", 2)
    lines(d, 0, 60, ["HALL", "PASS"], font("bold", 170), "#3a2414", 1.0, center=256); d.text((256, 420), "Room 12", "#3a2414", font("bold", 80), anchor="ma")
    cells["sign_pass"] = (p, "")
    p = Image.new("RGB", (S, S), "#e9ddc0"); d = ImageDraw.Draw(p)
    d.text((256, 40), "LOST", "#b23a2c", font("bold", 150), anchor="ma"); d.text((256, 190), "AND", "#2b2924", font("bold", 80), anchor="ma"); d.text((256, 280), "FOUND", "#24594a", font("bold", 150), anchor="ma")
    cells["sign_lost"] = (p, "")
    p = Image.new("RGB", (S, S), "#f4efe0"); d = ImageDraw.Draw(p)
    d.text((256, 30), "DATE DUE", "#7a2a22", font("typed", 54), anchor="ma")
    for i in range(7):
        d.line((30, 150 + i * 52, 482, 150 + i * 52), "#a8b4c4", 3)
    d.line((256, 100, 256, 480), "#a8b4c4", 3)
    cells["sign_due"] = (p, "")
    p = Image.new("RGB", (S, S), "#24594a"); d = ImageDraw.Draw(p)
    heron(d, 270, 280, 2.1, "#f0e6c8")
    cells["sign_heron"] = (p, "")
    sheet("signs", cells, (S, S), 4)

    # Hopscotch, painted on the tiles. Clear where there is no paint.
    p = Image.new("RGBA", (512, 1280), (0, 0, 0, 0)); d = ImageDraw.Draw(p)
    spots = [(1, 176, 1120), (2, 176, 960), (3, 176, 800), (4, 96, 640), (5, 256, 640), (6, 176, 480), (7, 96, 320), (8, 256, 320), (9, 176, 160)]
    for n, x, y in spots:
        d.rectangle((x, y, x + 160, y + 160), None, "#f3d15a", 9); d.text((x + 80, y + 84), str(n), "#f3efe0", font("bold", 110), anchor="mm")
    d.pieslice((96, 0, 416, 320), 180, 360, None, "#f3d15a", 9); d.text((256, 96), "HOME", "#f3efe0", font("bold", 84), anchor="mm")
    a = np.asarray(p, float).copy(); worn = gaussian_filter(grain.standard_normal((1280, 512)), 3); a[..., 3] *= np.clip(1.15 - np.clip(worn * 14, 0, 0.8), 0, 1)
    Image.fromarray(a.astype(np.uint8)).save(OUT / "hopscotch.webp", quality=88)


def chalk():
    """Boards as they were left. 300 dots to the meter, white on clear."""
    W, H = 1080, 360

    def board(name, items):
        p = Image.new("L", (W, H), 0); d = ImageDraw.Draw(p)
        for x, y, text, size in items:
            d.text((x, y), text, 235, font("hand", size), stroke_width=1)
        tooth = grain.random((H, W))
        a = np.asarray(p, float) * np.where(tooth > 0.22, 1.0, 0.35)
        smear = np.clip(gaussian_filter(grain.standard_normal((H, W)), (7, 40)) * 260 + 6, 0, 26)
        Image.fromarray(np.clip(np.maximum(a, smear), 0, 255).astype(np.uint8)).save(OUT / f"chalk_{name}.png", optimize=True)
    board("12", [(40, 20, "Friday, June 19", 54), (40, 100, "Last Day!", 96), (520, 30, "Today:", 54), (560, 95, "1. Clean desks", 48), (560, 150, "2. Chairs up", 48), (560, 205, "3. Line up", 48), (560, 260, "4. Report cards", 48), (60, 235, "Have a good summer.", 50)])
    board("11", [(40, 20, "Friday, June 19", 54), (60, 110, "Theo - 132.  36, 5, 10", 60), (60, 180, "Write it DOWN this time", 46), (640, 40, "Things we learned", 52), (660, 110, "- volcanoes", 46), (660, 160, "- long division", 46), (660, 210, "- the water cycle", 46)])
    board("21", [(40, 20, "Friday, June 19", 54), (60, 110, "Capitals", 60), (60, 190, "France .......... Paris", 50), (60, 250, "Osmere ....... Osmere City", 50), (620, 60, "Paper airplanes:", 54), (620, 130, "farthest wins", 48), (620, 190, "(Oscar: end of hall)", 48)])
    board("22", [(40, 20, "Friday, June 19", 54), (60, 130, "FILM TODAY", 110), (660, 90, "Lights: Sam", 50), (660, 150, "Knob: Nell", 50)])
    board("23", [(40, 20, "Friday, June 19", 54), *[(80 + i // 3 * 330, 110 + i % 3 * 74, t, 60) for i, t in enumerate(("7 x 1 = 7", "7 x 2 = 14", "7 x 3 = 21", "7 x 4 = 28", "7 x 5 = 35", "7 x 6 = 42"))], (760, 170, "Well done!", 60)])
    board("27", [(330, 60, "Room 27", 110), (300, 220, "Have a good summer.", 50)])


ALL = {"drawings": drawings, "friends": friends, "notices": notices, "film": film, "clears": clears, "maps": maps, "slides": slides, "book": book, "signs": signs, "chalk": chalk}
for name, make in ALL.items():
    if len(sys.argv) < 2 or name in sys.argv[1:]:
        make()
        print("drew", name)
