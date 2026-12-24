#!/usr/bin/env python3
"""Draws the Capitol's floor medallion, the lantern's men on fire and the pictures in the book of portents.

  tools/rome/capitol_pictures.py      into art/textures/rome_capitol/

Then run tools/assets/compress.py art/textures/rome_capitol.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/rome_capitol"
dice = np.random.default_rng(44)


def turn(points, angle, middle=(0, 0)):
    c, s = math.cos(angle), math.sin(angle)
    return [(middle[0] + x * c - y * s, middle[1] + x * s + y * c) for x, y in points]


# --- The medallion: a star in small stones, 4.4 m across, 2048 dots

def medallion():
    n = 2048
    r = lambda x: x * n / 2
    plan = Image.new("RGB", (n, n), "#cfc0a2")
    d = ImageDraw.Draw(plan)
    ring = lambda a, color: d.ellipse([n / 2 - r(a), n / 2 - r(a), n / 2 + r(a), n / 2 + r(a)], fill=color)
    dark, red, ochre, pale, blue = "#2a2726", "#7b2f27", "#b58a45", "#d8cbb0", "#3b4a58"
    ring(1.0, dark), ring(0.97, pale), ring(0.9, red), ring(0.875, pale)
    for i in range(48): # A running wave
        a = i / 48 * math.tau
        d.polygon(turn([(r(0.72), -r(0.044)), (r(0.86), -r(0.03)), (r(0.835), r(0.02)), (r(0.79), r(0.012)), (r(0.8), r(0.05)), (r(0.72), r(0.055))], a, (n / 2, n / 2)), fill=dark)
    ring(0.72, dark), ring(0.7, blue)
    for i in range(150): # Unnumbered sparks, and one that holds its place
        a, q, s = dice.uniform(0, math.tau), r(math.sqrt(dice.uniform(0.02, 0.46))), dice.uniform(3, 7)
        x, y = n / 2 + math.cos(a) * q, n / 2 + math.sin(a) * q
        d.ellipse([x - s, y - s, x + s, y + s], fill=pale if i % 3 else ochre)
    for count, long, wide, light, shade, off in ((8, 0.42, 0.07, "#a98a56", "#6b5637", math.pi / 8), (8, 0.62, 0.1, pale, red, 0)):
        for i in range(count):
            a = off + i / count * math.tau
            size = long * (1 if i % 2 == 0 or off else 0.8)
            for side, color in ((-1, light), (1, shade)):
                d.polygon(turn([(0, 0), (r(size) * 0.28, side * r(wide)), (r(size), 0)], a, (n / 2, n / 2)), fill=color)
    ring(0.075, dark), ring(0.06, ochre)
    # Laid in stones of 14 mm, in rings, each stone one color
    img = np.asarray(plan).astype(float)
    y, x = np.mgrid[0:n, 0:n] - n / 2 + 0.5
    q, a = np.hypot(x, y), np.arctan2(y, x)
    stone = 7.0
    band = np.floor(q / stone)
    count = np.maximum(np.round(math.tau * (band + 0.5)), 6)
    along = (a / math.tau + 0.5) * count + (band * 0.618) % 1
    cell = np.floor(along)
    qm, am = (band + 0.5) * stone, ((cell + 0.5 - (band * 0.618) % 1) / count - 0.5) * math.tau
    px, py = np.clip(n / 2 + qm * np.cos(am), 0, n - 1).astype(int), np.clip(n / 2 + qm * np.sin(am), 0, n - 1).astype(int)
    noise = np.sin(band * 127.1 + cell * 311.7) * 43758.5453
    tint = 0.84 + 0.3 * (noise - np.floor(noise))
    edge = np.minimum(np.minimum(q / stone - band, band + 1 - q / stone) * stone, np.minimum(along - cell, cell + 1 - along) * stone)
    joint = np.clip((edge - 0.35) / 0.9, 0, 1)[..., None]
    out = img[py, px] * tint[..., None]
    out = out * joint + np.array([92, 84, 72]) * (1 - joint)
    wear = np.asarray(Image.fromarray((dice.random((24, 24)) * 255).astype("uint8")).resize((n, n), Image.BICUBIC)).astype(float) / 255
    out *= (0.82 + 0.26 * wear)[..., None]
    Image.fromarray(np.clip(out, 0, 255).astype("uint8")).resize((1024 * 2, 1024 * 2)).save(OUT / "medallion.jpg", quality=86)


# --- Men on fire, walking: a strip that goes round a drum. White is where the light comes through.

def limb(d, a, b, wide, fill=255):
    d.line([a, b], fill=fill, width=round(wide))
    for p, q in ((a, wide / 2), (b, wide / 2)):
        d.ellipse([p[0] - q, p[1] - q, p[0] + q, p[1] + q], fill=fill)


def man(d, x, foot, tall, phase, fill=255):
    """One walking figure with no face, in outline, and flames for hair."""
    u = tall / 8
    hip, neck = (x, foot - 4 * u), (x + 0.45 * u, foot - 6.6 * u)
    for side in (0, math.pi):
        swing = math.sin(phase + side) * 0.5
        knee = (hip[0] + math.sin(swing + 0.12) * 2 * u, hip[1] + math.cos(swing) * 2 * u)
        bend = swing - max(0.0, math.cos(phase + side)) * 0.8 - 0.05
        ankle = (knee[0] + math.sin(bend) * 1.95 * u, min(foot, knee[1] + math.cos(bend) * 1.95 * u))
        limb(d, hip, knee, 0.85 * u, fill), limb(d, knee, ankle, 0.6 * u, fill), limb(d, ankle, (ankle[0] + 0.6 * u, ankle[1]), 0.35 * u, fill)
        elbow = (neck[0] - math.sin(swing) * 1.3 * u, neck[1] + 1.4 * u)
        limb(d, (neck[0], neck[1] + 0.3 * u), elbow, 0.5 * u, fill), limb(d, elbow, (elbow[0] + 1.0 * u, elbow[1] + 0.4 * u - math.sin(swing) * u), 0.42 * u, fill)
    d.polygon([(neck[0] - 0.75 * u, neck[1] + 0.1 * u), (neck[0] + 0.7 * u, neck[1] + 0.1 * u), (hip[0] + 0.75 * u, hip[1] + 0.9 * u), (hip[0] - 0.95 * u, hip[1] + 1.0 * u)], fill=fill)
    d.ellipse([neck[0] - 0.3 * u, neck[1] - 1.15 * u, neck[0] + 0.7 * u, neck[1] + 0.02 * u], fill=fill)
    for i, (fx, lift) in enumerate(((-0.75, 1.3), (-0.35, 1.9), (0.1, 2.4), (0.5, 1.7), (-1.0, 0.7))): # Flames
        bx, by = neck[0] + fx * u, neck[1] - 0.5 * u
        lean = -0.5 * u * (1 + math.sin(phase * 2 + i))
        d.polygon([(bx - 0.26 * u, by), (bx + 0.3 * u, by), (bx + 0.1 * u + lean * 0.5, by - lift * 0.55 * u), (bx + lean, by - lift * u)], fill=fill)


def lantern():
    w, h = 2048, 512
    img = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(img)
    for i in range(7):
        man(d, (i + 0.5) * w * 2 / 7, h * 2 * 0.83, h * 2 * 0.56, i * math.tau / 7 * 2)
    for i in range(56): # Punched holes along both edges
        x = (i + 0.5) * w * 2 / 56
        for y, q in ((h * 2 * 0.055, 9), (h * 2 * 0.945, 9)):
            d.ellipse([x - q, y - q, x + q, y + q], fill=255)
    img.resize((w // 2, h // 2), Image.LANCZOS).save(OUT / "men.png")


# --- The book of portents: pen drawings, dark ink on nothing

class Pen:
    def __init__(self):
        self.n = 1024
        self.image = Image.new("L", (self.n, self.n), 0)
        self.d = ImageDraw.Draw(self.image)

    def line(self, points, wide=7, close=False):
        """A pen line that swells in its middle, through a smooth curve."""
        p = np.array(points, float)
        if close:
            p = np.vstack([p, p[:1]])
        if len(p) > 2:
            t = np.linspace(0, len(p) - 1, len(p) * 14)
            i = np.clip(t.astype(int), 0, len(p) - 2)
            f = (t - i)[:, None]
            g = lambda k: p[np.clip(i + k, 0, len(p) - 1)] if not close else p[(i + k) % (len(p) - 1)]
            a, b, c, e = g(-1), g(0), g(1), g(2)
            p = 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - e) * f ** 2 + (3 * b - a - 3 * c + e) * f ** 3)
        p = p + np.cumsum(dice.normal(0, 0.16, p.shape), 0) * 0.5
        for k in range(len(p) - 1):
            w = wide * (0.55 + 0.6 * math.sin(math.pi * (k + 1) / len(p)))
            self.d.line([tuple(p[k]), tuple(p[k + 1])], fill=235, width=max(2, round(w)))

    def hatch(self, x0, y0, x1, y1, inside, gap=13, slope=0.6, wide=3):
        """Strokes of shading where `inside(x, y)` is true."""
        for c in np.arange(y0 - (x1 - x0) * slope, y1 + (x1 - x0) * slope, gap):
            run = []
            for x in np.arange(x0, x1, 5):
                y = c + (x - x0) * slope
                if y0 < y < y1 and inside(x, y):
                    run.append((x, y))
                elif len(run) > 2:
                    self.line(run[:: max(1, len(run) // 4)] + [run[-1]], wide)
                    run = []
                else:
                    run = []

    def blot(self, x, y, r):
        self.d.ellipse([x - r, y - r, x + r, y + r], fill=240)

    def save(self, name):
        alpha = self.image.filter(ImageFilter.GaussianBlur(0.8)).resize((512, 512), Image.LANCZOS)
        ink = Image.new("RGBA", (512, 512), (38, 28, 22, 0))
        ink.putalpha(alpha)
        ink.save(OUT / f"portent_{name}.png")


def flame(p, x, y, tall, wide=5):
    p.line([(x - tall * 0.2, y), (x - tall * 0.28, y - tall * 0.3), (x - tall * 0.04, y - tall * 0.62), (x + tall * 0.05, y - tall), (x + tall * 0.16, y - tall * 0.55), (x + tall * 0.25, y - tall * 0.25), (x + tall * 0.14, y)], wide)
    p.line([(x - tall * 0.05, y - tall * 0.05), (x, y - tall * 0.4), (x + tall * 0.07, y - tall * 0.08)], wide * 0.6)


def portents():
    p = Pen() # The lion, going surly by
    p.line([(438, 438), (480, 432), (560, 440), (720, 420), (800, 470), (815, 560)], 9)
    p.line([(400, 652), (470, 668), (640, 650), (740, 640)], 8)
    for x, y, bend in ((300, 620, -26), (400, 660, 22), (720, 620, 34), (790, 560, -10)):
        p.line([(x, y), (x + bend, y + 90), (x + bend * 0.3, y + 170), (x + 6, 850), (x - 42, 858)], 8)
        p.line([(x + 60, y + 10), (x + 60 + bend, y + 100), (x + 48, 850), (x + 4, 858)], 7)
    p.line([(812, 480), (880, 520), (900, 620), (868, 700), (900, 760)], 7), p.line([(880, 740), (930, 780), (910, 820), (870, 790), (890, 745)], 7)
    for ring, count in ((92, 17), (138, 23), (178, 27)):
        for i in range(count):
            a = i / count * math.tau
            x, y = 250 + math.cos(a) * ring, 420 + math.sin(a) * ring * 1.08
            p.line([(x, y), (x + math.cos(a + 0.5) * 38, y + math.sin(a + 0.5) * 38), (x + math.cos(a + 0.9) * 66, y + math.sin(a + 0.9) * 66)], 6)
    p.line([(180, 330), (165, 280), (205, 275), (225, 320)], 7), p.line([(290, 320), (310, 272), (345, 290), (325, 335)], 7)
    p.line([(196, 400), (218, 384), (240, 402)], 8), p.line([(268, 402), (292, 384), (314, 400)], 8), p.blot(220, 408, 9), p.blot(290, 408, 9)
    p.line([(236, 420), (226, 470), (254, 486), (282, 470), (272, 420)], 6), p.line([(210, 510), (252, 492), (300, 512)], 7), p.blot(254, 474, 11)
    p.line([(120, 862), (400, 872), (700, 866), (960, 874)], 5), p.hatch(330, 560, 760, 660, lambda x, y: y > 585, 15)
    p.save("lion")

    p = Pen() # The bird of night, at noon
    p.line([(420, 300), (372, 420), (366, 560), (420, 690), (512, 742), (604, 690), (658, 560), (652, 420), (604, 300)], 9)
    p.line([(420, 300), (392, 196), (456, 246), (512, 250), (568, 246), (632, 196), (604, 300)], 9)
    for x in (452, 572):
        p.line(turn([(58 * math.cos(a / 9 * math.tau), 58 * math.sin(a / 9 * math.tau)) for a in range(9)], 0, (x, 330)), 7, True), p.blot(x, 330, 25)
    p.line([(498, 352), (512, 402), (526, 352)], 8)
    for row in range(6):
        for i in range(5):
            x, y = 432 + i * 40 + (row % 2) * 18, 450 + row * 42
            if abs(x - 512) < 110:
                p.line([(x - 15, y), (x, y + 17), (x + 15, y)], 4)
    p.line([(380, 420), (330, 560), (372, 700), (430, 760)], 8), p.line([(644, 420), (694, 560), (652, 700), (594, 760)], 8)
    p.line([(462, 742), (456, 782)], 8), p.line([(560, 742), (566, 782)], 8)
    p.line([(250, 790), (512, 780), (780, 792)], 8), p.line([(268, 842), (512, 832), (764, 844)], 6), p.hatch(262, 792, 770, 842, lambda x, y: True, 18)
    p.line(turn([(72 * math.cos(a / 10 * math.tau), 72 * math.sin(a / 10 * math.tau)) for a in range(10)], 0, (820, 170)), 7, True)
    for i in range(14):
        a = i / 14 * math.tau
        p.line([(820 + math.cos(a) * 92, 170 + math.sin(a) * 92), (820 + math.cos(a) * (132 + 18 * (i % 2)), 170 + math.sin(a) * (132 + 18 * (i % 2)))], 5)
    p.save("owl")

    p = Pen() # The slave's left hand: the thumb is on the right, seen from its back
    p.line([(400, 1000), (408, 860), (372, 740), (352, 620)], 9), p.line([(620, 1000), (612, 880), (640, 800), (700, 720), (770, 600), (800, 560), (776, 530), (730, 556), (668, 640), (640, 640)], 9)
    tips = []
    for x, top, lean in ((372, 400, -26), (452, 330, -10), (532, 312, 6), (610, 360, 22)):
        p.line([(x - 34, 640), (x - 34 + lean * 0.5, 520), (x - 30 + lean, top + 20), (x + lean, top - 12), (x + 30 + lean, top + 20), (x + 34 + lean * 0.5, 520), (x + 34, 640)], 8)
        p.line([(x - 18 + lean * 0.4, 540), (x + lean * 0.4, 548), (x + 18 + lean * 0.4, 540)], 4), p.line([(x - 13 + lean, top + 24), (x + lean, top + 8), (x + 13 + lean, top + 24)], 4)
        tips.append((x + lean, top - 26))
    tips.append((800, 530))
    for i, (x, y) in enumerate(tips):
        flame(p, x, y, 190 + 30 * (i % 2)), flame(p, x - 46, y + 30, 110, 4), flame(p, x + 48, y + 34, 100, 4)
    p.hatch(380, 680, 620, 980, lambda x, y: x > 540, 16)
    p.save("hand")

    p = Pen() # Men, all in fire
    for x, tall, phase in ((210, 420, 0.4), (520, 520, 2.0), (820, 440, 3.7)):
        sheet = Image.new("L", (p.n, p.n), 0)
        man(ImageDraw.Draw(sheet), x, 850, tall, phase)
        solid = np.asarray(sheet) > 100
        edge = np.asarray(sheet.filter(ImageFilter.MaxFilter(9))).astype(int) - np.asarray(sheet).astype(int)
        p.image.paste(235, mask=Image.fromarray(np.clip(edge, 0, 255).astype("uint8")))
        p.d = ImageDraw.Draw(p.image)
        p.hatch(x - 170, 300, x + 170, 850, lambda a, b: solid[int(b), int(min(a, 1023))], 15, 0.8)
        for i in range(5):
            flame(p, x - 100 + i * 48, 850 - tall * (0.62 + 0.12 * math.sin(i * 2.1)), 100, 4)
    p.line([(80, 868), (500, 878), (950, 866)], 6)
    p.save("men")

    p = Pen() # A tempest dropping fire, and one person standing under it
    for row, (y, x0, x1) in enumerate(((150, 120, 900), (215, 200, 820))):
        for i in range(7 - row):
            x = x0 + (x1 - x0) * i / (6 - row)
            p.line([(x - 70, y + 30), (x - 50, y - 40), (x + 10, y - 60), (x + 60, y - 20), (x + 66, y + 34)], 8)
    p.line([(560, 250), (480, 420), (552, 410), (470, 560), (536, 552), (506, 660)], 13)
    for x, y in ((180, 380), (300, 520), (760, 400), (860, 560), (680, 640), (210, 700)):
        flame(p, x, y, 90, 5), p.line([(x + 10, y - 100), (x + 34, y - 180)], 3)
    p.line([(506, 700), (478, 716), (480, 752), (506, 766), (532, 752), (534, 716)], 7, True) # Seen from behind, arms wide
    p.line([(480, 776), (400, 770), (330, 720), (290, 690)], 9), p.line([(532, 776), (612, 770), (682, 720), (722, 690)], 9)
    p.line([(480, 776), (440, 880), (420, 990)], 9), p.line([(532, 776), (572, 880), (592, 990)], 9), p.line([(330, 720), (380, 850), (430, 940)], 7), p.line([(682, 720), (632, 850), (584, 940)], 7)
    p.hatch(440, 800, 580, 985, lambda x, y: True, 18), p.line([(250, 996), (510, 1004), (770, 996)], 6)
    p.save("thunder")


OUT.mkdir(parents=True, exist_ok=True)
medallion(), lantern(), portents()
