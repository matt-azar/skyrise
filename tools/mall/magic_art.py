#!/usr/bin/env python3
"""Paints the posters, boxes, cards and backdrops of the magic shop and the mall's grotto.

  tools/mall/magic_art.py      Writes art/textures/mall_magic_*.jpg

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures"
PLUM, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK = "#4a2246", "#eaa888", "#f3e2c8", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24"
RED, NAVY, GREEN, WHITE, GOLD = "#a8282c", "#1b2348", "#2c6a48", "#fbf6ea", "#d8a848"
dice = random.Random(5)


class Pad:
    """A picture `wide` x `tall` units, painted big and shrunk."""

    def __init__(self, wide, tall, scale, ground):
        self.w, self.h, self.k = wide, tall, scale
        self.im = Image.new("RGB", (round(wide * scale), round(tall * scale)), ground)
        self.d = ImageDraw.Draw(self.im)

    def p(self, points):
        return [(x * self.k, y * self.k) for x, y in points]

    def poly(self, points, fill):
        self.d.polygon(self.p(points), fill=fill)

    def box(self, x, y, w, h, fill=None, r=0, line=None, thick=1):
        self.d.rounded_rectangle([x * self.k, y * self.k, (x + w) * self.k, (y + h) * self.k], r * self.k, fill=fill, outline=line, width=round(thick * self.k))

    def oval(self, x, y, rx, ry=None, fill=None, line=None, thick=1):
        ry = ry or rx
        self.d.ellipse([(x - rx) * self.k, (y - ry) * self.k, (x + rx) * self.k, (y + ry) * self.k], fill=fill, outline=line, width=round(thick * self.k))

    def line(self, points, fill, thick=1):
        self.d.line(self.p(points), fill=fill, width=round(thick * self.k), joint="curve")
        for x, y in points:
            self.oval(x, y, thick / 2, fill=fill)

    def arc(self, x, y, r, a, b, fill, thick=1, ry=None):
        self.line([(x + r * math.cos(math.radians(a + (b - a) * i / 24)), y + (ry or r) * math.sin(math.radians(a + (b - a) * i / 24))) for i in range(25)], fill, thick)

    def rays(self, x, y, colors, count=24):
        reach = self.w + self.h
        for i in range(count):
            a, b = math.tau * i / count, math.tau * (i + 1.02) / count
            self.poly([(x, y), (x + reach * math.cos(a), y + reach * math.sin(a)), (x + reach * math.cos(b), y + reach * math.sin(b))], colors[i % len(colors)])

    def star(self, x, y, r, fill, points=5, inner=0.42, turn=0.0):
        self.poly([(x + (r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / points + turn), y - (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / points + turn)) for i in range(points * 2)], fill)

    def text(self, words, x, y, size, fill, font="deco", fit=0, turn=0, shade=None, anchor="mm"):
        """Words around a middle. `fit` shrinks them to that width."""
        face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), round(size * self.k))
        if fit:
            wide = max(self.d.textlength(line, font=face) for line in words.split("\n"))
            if wide > fit * self.k:
                face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), int(size * self.k * fit * self.k / wide))
        if turn:
            box = self.d.multiline_textbbox((0, 0), words, font=face)
            mask = Image.new("L", (box[2] + 40, box[3] + 40), 0)
            ImageDraw.Draw(mask).multiline_text((20, 20), words, font=face, fill=255, align="center")
            mask = mask.rotate(turn, expand=True, resample=Image.BICUBIC)
            self.im.paste(Image.new("RGB", mask.size, fill), (round(x * self.k - mask.width / 2), round(y * self.k - mask.height / 2)), mask)
            return
        if shade:
            self.d.multiline_text(((x + size * 0.05) * self.k, (y + size * 0.05) * self.k), words, font=face, fill=shade, anchor=anchor, align="center", spacing=size * self.k * 0.2)
        self.d.multiline_text((x * self.k, y * self.k), words, font=face, fill=fill, anchor=anchor, align="center", spacing=size * self.k * 0.2)

    def age(self, amount=5):
        speck = Image.effect_noise(self.im.size, 60).convert("RGB")
        self.im = Image.blend(self.im, speck, amount / 255 * 2)
        self.d = ImageDraw.Draw(self.im)


# Things that turn up on more than one picture.

def hat(c, x, y, s, fill=DARK, ribbon=RED):
    c.oval(x, y, 1.5 * s, 0.32 * s, fill=fill)
    c.poly([(x - 0.92 * s, y - 1.75 * s), (x + 0.92 * s, y - 1.75 * s), (x + 0.8 * s, y), (x - 0.8 * s, y)], fill)
    c.oval(x, y, 0.8 * s, 0.18 * s, fill=fill)
    c.poly([(x - 0.835 * s, y - 0.5 * s), (x + 0.835 * s, y - 0.5 * s), (x + 0.8 * s, y - 0.05 * s), (x - 0.8 * s, y - 0.05 * s)], ribbon)
    c.oval(x, y - 1.75 * s, 0.92 * s, 0.2 * s, fill="#34363e")


def hat_up(c, x, y, s, fill=DARK, ribbon=RED):
    """A hat standing on its crown, brim up."""
    c.poly([(x - 0.8 * s, y - 1.7 * s), (x + 0.8 * s, y - 1.7 * s), (x + 0.92 * s, y), (x - 0.92 * s, y)], fill)
    c.oval(x, y, 0.92 * s, 0.18 * s, fill=fill)
    c.poly([(x - 0.8 * s, y - 1.62 * s), (x + 0.8 * s, y - 1.62 * s), (x + 0.83 * s, y - 1.2 * s), (x - 0.83 * s, y - 1.2 * s)], ribbon)
    c.oval(x, y - 1.7 * s, 1.5 * s, 0.34 * s, fill=fill)
    c.oval(x, y - 1.7 * s, 0.8 * s, 0.17 * s, fill="#4a4c56")


def ears(c, x, y, s, fur=WHITE, inside=PINK):
    for side in (-1, 1):
        c.oval(x + side * 0.28 * s, y - 0.8 * s, 0.2 * s, 0.85 * s, fill=fur)
        c.oval(x + side * 0.28 * s, y - 0.75 * s, 0.1 * s, 0.62 * s, fill=inside)


def rabbit(c, x, y, s, fur=WHITE):
    ears(c, x, y - 0.5 * s, s, fur)
    c.oval(x, y, 0.72 * s, 0.62 * s, fill=fur)
    for side in (-1, 1):
        c.oval(x + side * 0.28 * s, y - 0.1 * s, 0.09 * s, 0.12 * s, fill=DARK)
        c.line([(x + side * 0.2 * s, y + 0.2 * s), (x + side * 0.85 * s, y + 0.1 * s)], "#c8c0b8", 0.03 * s)
        c.line([(x + side * 0.2 * s, y + 0.26 * s), (x + side * 0.85 * s, y + 0.3 * s)], "#c8c0b8", 0.03 * s)
    c.oval(x, y + 0.12 * s, 0.09 * s, 0.06 * s, fill=PINK)


def glove(c, x, y, s, turn=0.0, fill=WHITE, edge="#8a8494"):
    def at(px, py):
        a = math.radians(turn)
        return x + s * (px * math.cos(a) - py * math.sin(a)), y + s * (px * math.sin(a) + py * math.cos(a))
    for grow, tint in ((0.05, edge), (0, fill)):
        for i, (dx, up) in enumerate(((-0.36, 0.95), (-0.12, 1.12), (0.12, 1.08), (0.36, 0.88))):
            c.line([at(dx * 0.8, -0.2), at(dx * 1.25, -up)], tint, (0.2 + grow * 2) * s)
        c.line([at(0.3, 0.3), at(0.82, -0.22)], tint, (0.22 + grow * 2) * s)
        c.poly([at(-0.42 - grow, -0.35), at(0.42 + grow, -0.35), at(0.34 + grow, 0.55 + grow), at(-0.34 - grow, 0.55 + grow)], tint)
    c.poly([at(-0.42, 0.55), at(0.42, 0.55), at(0.46, 0.8), at(-0.46, 0.8)], fill)
    for dx in (-0.12, 0.02, 0.16):
        c.line([at(dx, -0.18), at(dx * 0.8, 0.2)], edge, 0.03 * s)


def suit(c, x, y, s, which, fill):
    if which == 0:  # Heart
        c.oval(x - 0.25 * s, y - 0.17 * s, 0.27 * s, fill=fill)
        c.oval(x + 0.25 * s, y - 0.17 * s, 0.27 * s, fill=fill)
        c.poly([(x - 0.49 * s, y - 0.05 * s), (x + 0.49 * s, y - 0.05 * s), (x, y + 0.55 * s)], fill)
    elif which == 1:  # Diamond
        c.poly([(x, y - 0.55 * s), (x + 0.4 * s, y), (x, y + 0.55 * s), (x - 0.4 * s, y)], fill)
    elif which == 2:  # Club
        for dx, dy in ((0, -0.27), (-0.26, 0.1), (0.26, 0.1)):
            c.oval(x + dx * s, y + dy * s, 0.24 * s, fill=fill)
        c.poly([(x, y - 0.1 * s), (x + 0.2 * s, y + 0.52 * s), (x - 0.2 * s, y + 0.52 * s)], fill)
    else:  # Spade
        c.oval(x - 0.24 * s, y + 0.12 * s, 0.26 * s, fill=fill)
        c.oval(x + 0.24 * s, y + 0.12 * s, 0.26 * s, fill=fill)
        c.poly([(x - 0.47 * s, y + 0.02 * s), (x + 0.47 * s, y + 0.02 * s), (x, y - 0.55 * s)], fill)
        c.poly([(x, y), (x + 0.2 * s, y + 0.52 * s), (x - 0.2 * s, y + 0.52 * s)], fill)


def card(c, x, y, s, words, which, turn=0):
    k = c.k
    im = Pad(10, 14, s * k / 10, WHITE)
    red = which < 2
    im.text(words, 2, 2.2, 3, RED if red else DARK, "serif_bold")
    suit(im, 5, 7.6, 5, which, RED if red else DARK)
    mask = Image.new("L", im.im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, im.im.width - 1, im.im.height - 1], im.im.width // 9, fill=255)
    a, m = im.im.rotate(turn, expand=True, resample=Image.BICUBIC), mask.rotate(turn, expand=True, resample=Image.BICUBIC)
    c.im.paste(a, (round(x * k - a.width / 2), round(y * k - a.height / 2)), m)


def frame(c, color, inset=3, thick=0.8):
    c.box(inset, inset, c.w - 2 * inset, c.h - 2 * inset, r=2, line=color, thick=thick)


def poster(ground):
    return Pad(100, 150, 10, ground)


def sheet(name, cells, columns, size, side=1024):
    """Lays pictures out in a grid that fills a square."""
    rows = math.ceil(len(cells) / columns)
    whole = Image.new("RGB", (side, side), DARK)
    for i, cell in enumerate(cells):
        x0, y0 = side * (i % columns) // columns, side * (i // columns) // rows
        x1, y1 = side * (i % columns + 1) // columns, side * (i // columns + 1) // rows
        whole.paste(cell.im.resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    save(name, whole)


def save(name, im, quality=88):
    im.save(OUT / f"mall_magic_{name}.jpg", quality=quality)
    print(name, im.size)


# The stage posters.

def perhaps():
    c = poster("#7a1c30")
    c.rays(50, 62, ("#8e2236", "#701828"))
    c.oval(50, 64, 30, fill=AMBER)
    c.poly([(28, 118), (36, 88), (50, 96), (64, 88), (72, 118)], DARK)
    c.poly([(42, 90), (50, 97), (58, 90), (55, 108), (50, 101), (45, 108)], WHITE)
    c.poly([(43, 97), (50, 100), (43, 104)], RED)
    c.poly([(57, 97), (50, 100), (57, 104)], RED)
    hat(c, 50, 54, 14)
    for side in (-1, 1):  # Nobody under the hat, only the moustache.
        c.line([(50, 74), (50 + side * 8, 77), (50 + side * 15, 72)], DARK, 3)
        c.oval(50 + side * 7, 64, 4, fill=WHITE)
        c.oval(50 + side * 7, 64, 1.6, fill=DARK)
    glove(c, 18, 104, 11, -18)
    glove(c, 82, 104, 11, 18)
    c.text("THE GREAT", 50, 15, 10, CREAM, "deco", 80)
    c.text("PERHAPS", 50, 29, 19, AMBER, "deco", 84, shade=DARK)
    c.box(0, 122, 100, 28, fill=DARK)
    c.text("He might.", 50, 131, 11, CREAM, "script")
    c.text("TWICE NIGHTLY, POSSIBLY", 50, 142, 5.5, AMBER, "sign", 84)
    frame(c, AMBER)
    return c


def vanish():
    c = poster("#16365a")
    c.rays(50, 80, ("#1a3e66", "#143152"))
    for i in range(40):
        c.star(dice.uniform(4, 96), dice.uniform(30, 118), dice.uniform(0.5, 1.4), CREAM, 4, 0.3)
    c.box(26, 44, 48, 74, fill="#a8282c", r=2)
    c.box(22, 40, 56, 6, fill=GOLD, r=1)
    c.box(22, 116, 56, 6, fill=GOLD, r=1)
    c.box(31, 50, 38, 62, fill="#0a0d18")
    c.poly([(31, 50), (16, 46), (16, 120), (31, 112)], "#c23a3c")
    c.line([(20, 82), (20, 86)], GOLD, 1.6)
    for r, tint in ((13, "#1e2c50"), (9, "#2c4478"), (5, "#5a86c0"), (2, WHITE)):
        c.oval(50, 80, r, r * 1.5, fill=tint)
    c.text("THE VANISHING", 50, 14, 11, CREAM, "deco", 86)
    c.text("CABINET", 50, 28, 17, AMBER, "deco", 86, shade=DARK)
    c.text("Step in. Step out. Elsewhere.", 50, 136, 8, CREAM, "script", 86)
    frame(c, CREAM)
    return c


def cups():
    c = poster(TEAL)
    c.rays(50, 100, ("#1f8a86", "#1a7a78"))
    c.poly([(0, 104), (100, 104), (100, 126), (0, 126)], PLUM)
    for i, x in enumerate((22, 50, 78)):
        up = 16 if i == 1 else 0
        c.poly([(x - 8, 78 - up), (x + 8, 78 - up), (x + 12, 108 - up), (x - 12, 108 - up)], GOLD)
        c.box(x - 13, 106 - up, 26, 4, fill="#f0c870", r=2)
        c.box(x - 10, 88 - up, 20, 2, fill="#a87a28")
    c.text("?", 50, 107, 14, AMBER, "serif_bold")
    glove(c, 50, 68, 12, 180)
    c.text("CUPS", 50, 20, 24, CREAM, "deco", 84, shade=DARK)
    c.text("& BALL", 50, 40, 15, AMBER, "deco", 84, shade=DARK)
    c.text("It is under one of them. Usually.", 50, 138, 7.5, CREAM, "script", 86)
    frame(c, CREAM)
    return c


def saw():
    c = poster(AMBER)
    c.rays(50, 80, ("#f0b040", "#eaa232"))
    for side, x in ((-1, 6), (1, 54)):
        c.box(x, 74, 40, 24, fill=RED, r=1)
        c.box(x + 2, 76, 36, 20, r=1, line=GOLD, thick=1)
        c.star(x + 20, 86, 6, GOLD)
        for leg in (6, 32):
            c.box(x + leg, 98, 2.6, 16, fill=DARK)
            c.oval(x + leg + 1.3, 116, 2.4, fill=DARK)
    for y in (80, 90):  # Two shoes, still waving.
        c.box(93, y - 2, 5, 4, fill="#d8d0c0")
        c.poly([(96, y + 3), (96, y - 8), (100, y - 8), (100, y + 3)], DARK)
    c.poly([(47, 60), (52, 60), (52, 102), (47, 98)], "#b8bcc4")
    for i in range(10):
        c.poly([(47, 60 + i * 4), (45, 62 + i * 4), (47, 64 + i * 4)], "#b8bcc4")
    c.box(44, 48, 11, 13, r=4, line="#6a3a1c", thick=3)
    c.text("SAWN IN HALF", 50, 18, 16, PLUM, "deco", 88)
    c.text("and none the worse", 50, 34, 10, RED, "script", 80)
    c.box(0, 124, 100, 26, fill=PLUM)
    c.text("NO ASSISTANT REQUIRED", 50, 133, 9, CREAM, "bold", 86)
    c.text("One will be found", 50, 143, 6.5, AMBER, "script", 86)
    frame(c, PLUM)
    return c


def floats():
    c = poster("#2a1a40")
    for r in range(48, 4, -4):
        c.oval(50, 74, r, r, fill="#%02x%02x%02x" % (42 + (48 - r), 26 + (48 - r), 64 + (48 - r) * 2))
    c.oval(50, 116, 24, 4, fill="#150d22")
    c.oval(50, 78, 24, 7, fill=WHITE)
    for i in range(6):
        x = 28 + i * 8.8
        c.poly([(x, 78), (x + 8.8, 78), (x + 4.4, 98 + (i % 2) * 6)], WHITE if i % 2 else "#e4dcd0")
    c.line([(50, 84), (50, 104)], GOLD, 2)
    c.line([(42, 107), (50, 102), (58, 107)], GOLD, 2)
    c.box(48.6, 60, 2.8, 14, fill=CREAM)
    c.poly([(50, 50), (53, 57), (50, 60), (47, 57)], AMBER)
    glove(c, 14, 74, 10, 60)
    glove(c, 86, 74, 10, -60)
    c.text("THE FLOATING", 50, 16, 12, CREAM, "deco", 86)
    c.text("TABLE", 50, 30, 18, PINK, "deco", 80, shade=DARK)
    c.text("Now with less floor", 50, 134, 10, AMBER, "script", 86)
    frame(c, PINK)
    return c


def wanted():
    c = poster(CREAM)
    c.age(6)
    c.box(6, 6, 88, 138, line=DARK, thick=1.6)
    c.box(9, 9, 82, 132, line=DARK, thick=0.6)
    c.text("RABBIT", 50, 24, 23, DARK, "serif_bold", 74)
    c.text("WANTED", 50, 42, 17, RED, "serif_bold", 74)
    hat_up(c, 50, 104, 17, DARK, RED)
    c.oval(50, 76, 9, 6, fill="#e8e0d0", line=DARK, thick=0.6)
    c.text("(your ears here)", 50, 65, 6.5, "#6a6258", "hand", 60)
    c.text("Must like the dark.\nHours vary. So do you.", 50, 121, 8, DARK, "serif", 72)
    c.text("APPLY WITHIN THE HAT", 50, 135, 6, RED, "sign", 72)
    return c


# The joke counter.

def specs():
    c = poster("#ec7a4a")
    c.rays(50, 70, ("#f08a58", "#ea743f"))
    c.box(8, 58, 84, 9, fill=WHITE, r=3)
    for x, tint in ((29, RED), (71, "#2a62a8")):
        c.box(x - 19, 52, 38, 28, fill=WHITE, r=6)
        for r, t in ((12, tint), (9, WHITE), (6, tint), (3, WHITE)):
            c.oval(x, 66, r, fill=t)
    c.text("X-RAY", 50, 20, 25, WHITE, "bold", 84, shade=DARK)
    c.text("SPECS", 50, 40, 18, DARK, "bold", 84)
    c.text("See what isn't there!", 50, 98, 11, WHITE, "script", 86, shade=DARK)
    c.text("ONE SIZE FITS\nMOST HEADS", 50, 122, 9, DARK, "sign", 84)
    c.star(82, 112, 12, AMBER, 12, 0.75)
    c.text("NEW", 82, 112, 6, RED, "bold")
    return c


def buzzer():
    c = poster(NAVY)
    c.rays(50, 82, ("#20295a", "#1b2348"), 18)
    glove(c, 28, 86, 20, 78, CREAM)
    glove(c, 74, 92, 20, -98, PINK)
    for a in range(0, 360, 30):
        r = 22 if a % 60 else 28
        x, y = 51 + r * math.cos(math.radians(a)), 72 + r * math.sin(math.radians(a))
        c.line([(51 + 12 * math.cos(math.radians(a)), 72 + 12 * math.sin(math.radians(a))), (x, y)], AMBER, 1.6)
    c.text("PUT IT", 50, 18, 17, CREAM, "round", 80)
    c.text("THERE!", 50, 34, 19, AMBER, "round", 84)
    c.text("The Hearty Handshake", 50, 126, 9, CREAM, "script", 86)
    c.text("HAND BUZZER, WINDS UP, NO BATTERIES", 50, 138, 5, CYAN, "sign", 84)
    return c


def nuts():
    c = poster(PINK)
    c.rays(50, 110, ("#d86c9c", "#e080aa"))
    c.box(32, 92, 36, 40, fill="#e8c050", r=2)
    c.box(32, 100, 36, 20, fill=RED)
    c.text("NUTS", 50, 110, 13, WHITE, "bold", 32)
    for k, (dx, tint) in enumerate(((-18, GREEN), (2, TEAL), (20, "#e8662c"))):
        pts = [(50 + dx * t / 40 + 4 * math.sin(t * 0.55 + k), 92 - t * 1.15) for t in range(41)]
        c.line(pts, tint, 6)
        c.line(pts[::2], WHITE, 1.4)
        c.oval(pts[-1][0], pts[-1][1], 4.6, fill=tint)
        c.oval(pts[-1][0] - 1.6, pts[-1][1] - 1.4, 1, fill=WHITE)
        c.oval(pts[-1][0] + 1.6, pts[-1][1] - 1.4, 1, fill=WHITE)
    c.text("PREMIUM MIXED", 50, 16, 12, WHITE, "round", 84)
    c.text("SURPRISES", 50, 29, 15, DARK, "round", 84)
    c.text("May contain nuts. Doesn't.", 50, 141, 7, WHITE, "script", 84)
    return c


def whoopee():
    c = poster("#8ab84a")
    c.rays(50, 76, ("#92c052", "#82b042"))
    c.oval(50, 80, 30, 26, fill="#d85a68")
    c.oval(50, 78, 25, 20, fill="#e87884")
    c.poly([(44, 54), (40, 42), (60, 42), (56, 54)], "#d85a68")
    c.text("PFFT", 50, 78, 15, WHITE, "round", 40)
    c.text("THE CUSHION", 50, 16, 14, DARK, "bold", 84)
    c.text("that started it all", 50, 30, 9, WHITE, "script", 84)
    c.text("SELF-INFLATING. SELF-RESPECTING.", 50, 118, 6, DARK, "sign", 84)
    c.text("Ask for it by sound", 50, 132, 9, WHITE, "script", 84)
    return c


def showtimes():
    c = poster(PLUM)
    c.box(0, 0, 100, 40, fill=RED)
    for i in range(11):
        c.oval(i * 10, 40, 5.2, fill=RED)
        c.line([(i * 10 + 5, 0), (i * 10 + 5, 39)], "#7e1c22", 1)
    c.text("Today's Show", 50, 18, 15, CREAM, "script", 84)
    for i, (hour, what) in enumerate((("2:00", "Vanished"), ("4:00", "Vanished"), ("6:00", "Vanished"), ("8:00", "You're on"))):
        y = 62 + i * 17
        c.text(hour, 28, y, 13, AMBER, "bold")
        c.text(what, 66, y, 10, CREAM if i < 3 else CYAN, "script", 50)
        if i < 3:
            c.line([(14, y + 1), (42, y - 1)], RED, 1.6)
    c.text("ALL SEATS FREE. ALL SEATS EMPTY.", 50, 136, 5.5, CORAL, "sign", 84)
    frame(c, AMBER)
    return c


def eye():
    c = poster(DARK)
    for r in range(70, 10, -6):
        c.oval(50, 66, r * 1.05, r * 0.7, fill=(PINK, DARK)[(r // 6) % 2])
    c.poly([(16, 66), (30, 52), (50, 46), (70, 52), (84, 66), (70, 80), (50, 86), (30, 80)], WHITE)
    c.oval(50, 66, 17, fill=TEAL)
    c.oval(50, 66, 9, fill=DARK)
    c.oval(56, 60, 3.4, fill=WHITE)
    c.box(0, 0, 100, 36, fill=DARK)
    c.text("THE HAND IS QUICKER", 50, 16, 11, CREAM, "deco", 88)
    c.text("than the eye", 50, 28, 10, PINK, "script", 80)
    c.text("The eye is paid better.", 50, 126, 9.5, AMBER, "script", 86)
    c.text("ILLUSIONS THIS WAY", 50, 139, 6, CREAM, "sign", 84)
    return c


# Boxes on the shelves.

BOXES = [("FLOATING\nCORK", TEAL, "cork"), ("LOCKED\nBOX", RED, "lock"), ("ENDLESS\nSCARF", PINK, "scarf"), ("RISING\nCARD", NAVY, "card"),
         ("MULTIPLYING\nBALLS", AMBER, "balls"), ("OBLIGING\nDECK", GREEN, "deck"), ("COIN\nEATER", PLUM, "coin"), ("RABBIT\nPOWDER", CORAL, "rabbit"),
         ("LINKING\nRINGS", "#30589a", "rings"), ("INVISIBLE\nTHREAD", DARK, "none"), ("SPIRIT\nBELL", "#6a4aa0", "bell"), ("WAND\nPOLISH", "#c8842c", "wand"),
         ("EGG\nBAG", "#5a9a50", "egg"), ("GIANT\nDICE", RED, "dice"), ("BEGINNER'S\nGLOVES", CREAM, "glove"), ("MYSTERY\nBOX", "#38284e", "query")]


def carton(words, ground, what):
    c = Pad(100, 100, 8, ground)
    ink = DARK if ground in (AMBER, CORAL, CREAM, "#c8842c") else WHITE
    c.rays(50, 64, (ground, ground if what == "none" else ImageColorMix(ground, "#ffffff", 0.14)), 16)
    c.box(0, 0, 100, 36, fill=ImageColorMix(ground, "#000000", 0.35))
    c.text(words, 50, 18, 13, WHITE, "bold", 88)
    y = 67
    if what == "cork":
        c.poly([(42, 54), (58, 54), (56, 76), (44, 76)], "#c89a60")
        c.oval(50, 88, 16, 3, fill=DARK)
    elif what == "lock":
        c.box(34, 60, 32, 26, fill=GOLD, r=3)
        c.arc(50, 60, 10, 180, 360, "#c8c8d0", 4)
        c.oval(50, 71, 3.4, fill=DARK)
    elif what == "scarf":
        for i, t in enumerate((RED, AMBER, GREEN, "#30589a", PLUM)):
            c.poly([(8 + i * 17, 62 + 8 * (i % 2)), (25 + i * 17, 70 - 8 * (i % 2)), (20 + i * 17, 84), (10 + i * 17, 80)], t)
    elif what == "card":
        card(c, 50, 70, 30, "7", 0, 8)
    elif what == "balls":
        for x, yy in ((30, 76), (50, 76), (70, 76), (40, 60), (60, 60), (50, 46)):
            c.oval(x, yy, 9, fill=RED)
            c.oval(x - 3, yy - 3, 2.4, fill="#f08a80")
    elif what == "deck":
        for i, a in enumerate((28, 9, -10, -28)):
            card(c, 34 + i * 11, 68 + abs(i - 1.5) * 3, 24, "KQJA"[i], i, a)
    elif what == "coin":
        for r, t in ((20, GOLD), (16, "#f0cc78")):
            c.oval(50, y, r, fill=t)
        c.star(50, y, 11, GOLD)
    elif what == "rabbit":
        rabbit(c, 50, 78, 19)
    elif what == "rings":
        for x, yy in ((36, 74), (64, 74), (50, 58)):
            c.oval(x, yy, 17, line="#dfe6ee", thick=3)
    elif what == "none":
        c.text("(shown actual size)", 50, 90, 7, "#8a8c94", "sign", 80)
    elif what == "bell":
        c.poly([(34, 82), (40, 58), (50, 50), (60, 58), (66, 82)], GOLD)
        c.oval(50, 85, 4, fill=GOLD)
    elif what == "wand":
        c.line([(24, 86), (76, 50)], DARK, 6)
        c.line([(24, 86), (31, 81)], WHITE, 6)
        c.line([(69, 55), (76, 50)], WHITE, 6)
    elif what == "egg":
        c.oval(50, y, 13, 17, fill=CREAM)
    elif what == "dice":
        c.poly([(50, 44), (74, 55), (50, 66), (26, 55)], WHITE)
        c.poly([(26, 55), (50, 66), (50, 92), (26, 80)], "#d8d0c8")
        c.poly([(74, 55), (50, 66), (50, 92), (74, 80)], "#b8b0a8")
        for x, yy in ((50, 55), (33, 66), (43, 80), (62, 73)):
            c.oval(x, yy, 2.8, fill=RED)
    elif what == "glove":
        glove(c, 50, 74, 18, 0)
    else:
        c.text("?", 50, 68, 44, AMBER, "serif_bold")
    c.box(1, 1, 98, 98, line=ink, thick=1)
    return c


def ImageColorMix(a, b, part):
    from PIL import ImageColor
    x, y = ImageColor.getrgb(a), ImageColor.getrgb(b)
    return "#%02x%02x%02x" % tuple(round(p + (q - p) * part) for p, q in zip(x, y))


# Playing cards: hearts, diamonds, clubs, spades by rows of eight, then the back.

PLACES = {1: [(5, 7)], 2: [(5, 3), (5, 11)], 3: [(5, 3), (5, 7), (5, 11)], 4: [(3.3, 3), (6.7, 3), (3.3, 11), (6.7, 11)]}
PLACES[5] = PLACES[4] + [(5, 7)]
PLACES[6] = PLACES[4] + [(3.3, 7), (6.7, 7)]
PLACES[7] = PLACES[6] + [(5, 5)]
PLACES[8] = PLACES[7] + [(5, 9)]
PLACES[9] = [(x, y) for x in (3.3, 6.7) for y in (2.8, 5.6, 8.4, 11.2)] + [(5, 7)]
PLACES[10] = PLACES[9][:8] + [(5, 4.2), (5, 9.8)]


def playing_card(number):
    c = Pad(10, 14, 40, WHITE)
    if number >= 52:
        c.box(0.5, 0.5, 9, 13, fill="#7a1c3c", r=0.5)
        c.box(0.9, 0.9, 8.2, 12.2, r=0.4, line=CORAL, thick=0.12)
        for i in range(9):
            for j in range(13):
                if (i + j) % 2 == 0:
                    suit(c, 1.4 + i * 0.9, 1.5 + j * 0.92, 0.55, (i + 2 * j) % 4, "#a83a5c")
        c.oval(5, 7, 1.9, fill="#7a1c3c", line=CORAL, thick=0.12)
        glove(c, 5, 7.2, 1.15)
        return c
    kind, rank = number // 13, number % 13 + 1
    ink = RED if kind < 2 else DARK
    name = {1: "A", 11: "J", 12: "Q", 13: "K"}.get(rank, str(rank))
    if rank <= 10:
        for x, y in PLACES[rank]:
            suit(c, x, y, 3.6 if rank == 1 else 1.75, kind, ink)
    else:  # The court are a glove, a rabbit and a hat.
        c.box(2, 2, 6, 10, r=0.3, line=ink, thick=0.1)
        c.rays_in = None
        if rank == 11:
            glove(c, 5, 7.4, 2.4, 0, "#f6d8c8" if kind < 2 else "#d4dce8", ink)
        elif rank == 12:
            rabbit(c, 5, 8.6, 2.6, "#f0d8d8" if kind < 2 else "#d8d8e4")
        else:
            hat(c, 5, 9, 2, ink, AMBER)
        suit(c, 2.9, 3.1, 1.1, kind, ink)
        suit(c, 7.1, 10.8, 1.1, kind, ink)
    c.text(name, 1.15, 1.35, 1.9, ink, "serif_bold", 1.7)
    suit(c, 1.15, 2.9, 0.95, kind, ink)
    top = c.im.crop((0, 0, 80, 150)).rotate(180)
    c.im.paste(top, (320, 410))
    c.box(0, 0, 10, 14, r=0.5, line="#c8c0b0", thick=0.08)
    return c


# The mall's own walls.

def see_it():
    c = poster(CREAM)
    c.box(0, 0, 100, 46, fill=TEAL)
    c.text("SEE SOMETHING?", 50, 18, 14, CREAM, "bold", 86)
    c.text("WRITE IT DOWN.", 50, 34, 14, AMBER, "bold", 86)
    c.box(24, 60, 44, 58, fill=WHITE, r=2, line=DARK, thick=1)
    for i in range(6):
        c.line([(30, 74 + i * 7), (62 - (i % 3) * 6, 74 + i * 7)], "#8a94a8", 1.2)
    c.box(38, 56, 16, 7, fill=DARK, r=2)
    c.line([(80, 60), (62, 104)], PINK, 5)
    c.poly([(59.5, 103), (64.5, 105), (60, 111)], DARK)
    c.text("Saw nothing? Write that down too.", 50, 134, 7, PLUM, "sign", 86)
    return c


def escalators():
    c = poster(AMBER)
    c.poly([(0, 118), (100, 50), (100, 118)], PLUM)
    for i in range(10):
        c.poly([(i * 10, 118 - i * 6.8), (i * 10 + 10, 118 - i * 6.8), (i * 10 + 10, 111 - i * 6.8)], "#6a3a62")
    c.line([(0, 88), (100, 20)], DARK, 4)
    c.oval(52, 38, 5, fill=DARK)
    c.line([(52, 46), (52, 62)], DARK, 9)
    c.line([(50, 66), (49, 80)], DARK, 4.4)
    c.line([(55, 66), (57, 78)], DARK, 4.4)
    c.line([(52, 47), (64, 52)], DARK, 3.6)
    c.box(0, 0, 100, 22, fill=DARK)
    c.text("RIDE SAFELY", 50, 11, 14, AMBER, "bold", 86)
    c.text("Hold the rail. Face forward.", 50, 129, 8, DARK, "sign", 88)
    c.text("Do not count the steps. It changes.", 50, 141, 6.5, RED, "sign", 88)
    return c


def loss():
    c = poster(NAVY)
    c.text("LOSS\nPREVENTION", 50, 28, 17, CREAM, "bold", 84)
    for i, x in enumerate((24, 50, 76)):
        c.box(x - 10, 66, 20, 26, fill=(CORAL, CORAL, NAVY)[i], r=2, line=CORAL, thick=1)
    c.text("?", 76, 79, 16, CORAL, "bold")
    c.line([(8, 94), (92, 94)], AMBER, 2)
    c.text("If it was here yesterday,\nit has somewhere to be.", 50, 116, 9, AMBER, "sign", 86)
    c.text("COUNT EVERYTHING. TWICE. THEN GO HOME.", 50, 138, 5, CREAM, "sign", 84)
    return c


def santa():
    c = poster("#a8282c")
    for i in range(70):
        c.oval(dice.uniform(0, 100), dice.uniform(0, 150), dice.uniform(0.5, 1.4), fill="#d86a68")
    c.text("Visit Santa", 50, 18, 17, WHITE, "script", 86)
    c.text("LEVEL 17, BEHIND THE OFFICE", 50, 32, 6.5, AMBER, "sign", 84)
    c.oval(50, 74, 21, 22, fill=WHITE)  # Beard, hat and glasses, and nobody in between.
    c.oval(50, 70, 14, 12, fill="#8e2024")
    c.poly([(30, 62), (70, 62), (78, 42), (50, 38)], "#d03a38")
    c.box(28, 58, 44, 8, fill=WHITE, r=4)
    c.oval(79, 45, 5, fill=WHITE)
    for x in (44, 56):
        c.oval(x, 72, 5, line=GOLD, thick=1.2)
    c.line([(49, 72), (51, 72)], GOLD, 1.2)
    c.line([(38, 82), (50, 79), (62, 82)], WHITE, 4)
    c.text("He is somewhere in the building", 50, 112, 8.5, WHITE, "script", 86)
    c.box(14, 122, 72, 16, fill=GREEN, r=3)
    c.text("PHOTOS WHILE YOU WAIT", 50, 130, 7, WHITE, "sign", 64)
    frame(c, WHITE)
    return c


def floors_map():
    c = poster("#f6ead8")
    c.box(0, 0, 100, 22, fill=PLUM)
    c.text("YOU ARE HERE", 50, 11, 13, CREAM, "bold", 84)
    for i, (label, tint) in enumerate((("17", PINK), ("16", CORAL), ("15", AMBER), ("14", CYAN))):
        y = 44 + i * 25
        c.poly([(24, y), (92, y), (80, y + 15), (12, y + 15)], tint)
        c.poly([(44, y + 4), (64, y + 4), (60, y + 11), (40, y + 11)], "#f6ead8")
        c.text(label, 9, y + 4, 8, DARK, "bold")
    c.line([(24, 32), (92, 32)], "#c8bca8", 0.8)
    c.line([(12, 41), (24, 32)], "#c8bca8", 0.8)
    c.oval(70, 48, 3, fill=RED)
    c.oval(28, 104, 3, fill=RED)
    c.text("and here", 40, 104, 6, RED, "hand")
    c.text("Perpetua Galleria: 4 floors of it", 50, 143, 6.5, PLUM, "sign", 86)
    return c


def month():
    c = poster("#7a5236")
    c.box(8, 6, 84, 14, fill=GOLD, r=2)
    c.text("EMPLOYEE OF THE MONTH", 50, 13, 7, DARK, "sign", 78)
    names = ["Dale", "Ruth", "Dale", "The mop", "The mop", "Sal", "Up", "Down", "Ruth?", "Vent 4", "Nobody", "Nobody"]
    for i, name in enumerate(names):
        x, y = 8 + (i % 3) * 29, 24 + (i // 3) * 31
        c.box(x, y, 26, 28, fill=GOLD, r=1)
        c.box(x + 1.5, y + 1.5, 23, 19, fill=("#c8d4d8", "#e4d4c0", "#d8c8d8")[i % 3])
        mx, my = x + 13, y + 12
        if name in ("Dale", "Ruth", "Sal", "Ruth?"):  # All three had their backs to the camera.
            c.oval(mx, my - 2, 4.4, 5, fill={"D": "#4a3222", "R": "#a85a2a", "S": "#26262a"}[name[0]])
            c.poly([(mx - 8, y + 20.5), (mx - 6, my + 4), (mx + 6, my + 4), (mx + 8, y + 20.5)], TEAL)
        elif name == "The mop":
            c.line([(mx + 5, y + 3), (mx - 1, my + 3)], "#a87a48", 1.4)
            for k in range(5):
                c.line([(mx - 1, my + 3), (mx - 5 + k * 2, my + 7.5)], WHITE, 1.4)
        elif name in ("Up", "Down"):
            d = 1 if name == "Up" else -1
            c.poly([(mx - 9 * d, my + 7), (mx + 9 * d, my - 6), (mx + 9 * d, my + 7)], PLUM)
            c.line([(mx - 9 * d, my + 2), (mx + 9 * d, my - 10)], DARK, 1.4)
        elif name == "Vent 4":
            for k in range(4):
                c.box(mx - 7, my - 6 + k * 3.4, 14, 1.8, fill="#707880")
        c.text(name, x + 13, y + 24.2, 5, DARK, "sign", 22)
    return c


# The grotto.

def village():
    """A snowy town at night, for the wall behind the throne."""
    c = Pad(200, 100, 10, NAVY)
    for i in range(100):
        v = i / 100
        c.box(0, i, 200, 1.2, fill="#%02x%02x%02x" % (int(18 + 60 * v), int(26 + 58 * v), int(66 + 74 * v)))
    for i in range(170):
        x, y = dice.uniform(0, 200), dice.uniform(0, 62)
        c.oval(x, y, dice.choice((0.15, 0.2, 0.32)), fill="#e8ecff")
    c.star(150, 14, 3.4, "#fff2c0", 4, 0.22)
    c.oval(40, 20, 8, fill="#f6eed0")
    c.oval(37.4, 18.6, 7.4, fill="#26305c")
    for base, tint, rough in ((62, "#4a5a8e", 9), (70, "#6474a6", 6)):
        pts = [(0, 100)] + [(x, base - rough * math.sin(x * 0.045 + base) - 3 * math.sin(x * 0.12)) for x in range(0, 202, 2)] + [(200, 100)]
        c.poly(pts, tint)
    for i in range(46):
        x, y = dice.uniform(0, 200), dice.uniform(64, 74)
        s = dice.uniform(2.4, 4.6)
        for k in range(3):
            c.poly([(x, y - s * (2.1 - k * 0.55)), (x - s * (0.4 + k * 0.2), y - s * (1.1 - k * 0.5)), (x + s * (0.4 + k * 0.2), y - s * (1.1 - k * 0.5))], "#26425a")
        c.poly([(x, y - s * 2.1), (x - s * 0.18, y - s * 1.65), (x + s * 0.18, y - s * 1.65)], "#dfe8f6")
    x = 8
    while x < 190:
        w, h = dice.uniform(9, 14), dice.uniform(9, 15)
        y = 86 - 3 * math.sin(x * 0.05)
        wall = dice.choice(("#7a3a3e", "#8a5a3a", "#5a4a72", "#3e6468", "#a87858"))
        c.box(x, y - h, w, h + 4, fill=wall)
        c.poly([(x - 1.4, y - h), (x + w / 2, y - h - 7), (x + w + 1.4, y - h)], "#eef3fb")
        c.box(x + w * 0.72, y - h - 7.5, 1.8, 5, fill=wall)
        for r in range(2):
            for q in range(2):
                if dice.random() < 0.85:
                    c.box(x + 1.8 + q * (w - 6), y - h + 2 + r * 5, 2.6, 3, fill="#ffd27a")
        x += w + dice.uniform(1, 7)
    c.poly([(0, 100)] + [(x, 88 + 2.5 * math.sin(x * 0.06)) for x in range(0, 202, 2)] + [(200, 100)], "#dbe6f6")
    im = c.im
    glow = im.filter(ImageFilter.GaussianBlur(14))
    from PIL import ImageChops
    im = ImageChops.screen(im, glow.point(lambda v: int(v * 0.35)))
    return im.resize((1024, 512), Image.LANCZOS)


SMALL = ["star", "bell", "drum", "cane", "tree", "mitten", "bird", "candle", "house", "boot", "sock", "rabbit", "ball", "train", "bear", "moon", "gift", "snow", "holly", "horn", "kite", "duck", "key", "door"]


def advent():
    """Top half: the closed calendar. Bottom half: what is behind its 24 doors, 8 across."""
    front = village().resize((1024, 512))
    whole = Image.new("RGB", (1024, 1024))
    whole.paste(front, (0, 0))
    k = Pad(128, 64, 8, NAVY)
    k.im = front.resize((1024, 512))
    k.d = ImageDraw.Draw(k.im)
    order = list(range(24))
    random.Random(24).shuffle(order)
    order.remove(23)
    order.insert(11, 23)
    for i in range(24):
        x, y = 16 * (i % 8), 64 / 3 * (i // 8)
        k.box(x + 1.6, y + 2.4, 12.8, 16.5, r=0.6, line="#ffffff", thick=0.18)
        k.oval(x + 8, y + 10.6, 5, fill=("#a8282c", "#2c6a48")[i % 2])
        k.text(str(order[i] + 1), x + 8, y + 10.6, 7, WHITE, "serif_bold", shade=NAVY)
    whole.paste(k.im, (0, 0))
    c = Pad(128, 64, 24, "#6a2a30")
    for i in range(24):
        n = order[i]
        x, y = 16 * (i % 8), 64 / 3 * (i // 8)
        c.box(x + 0.2, y + 0.2, 15.6, 21, fill=("#8a2c34", "#2c5a48", "#2a3a6a", "#a86a2c")[n % 4])
        small(c, SMALL[n], x + 8, y + 10.6)
    whole.paste(c.im.resize((1024, 512), Image.LANCZOS), (0, 512))
    print("advent order", [n + 1 for n in order])
    return whole


def small(c, what, x, y):
    choc = "#5a3420"
    c.oval(x, y, 5.4, 5.8, fill="#7a4a2c")
    c.oval(x, y - 0.3, 5, 5.4, fill="#6a3e24")
    lit = "#a87248"
    if what == "star":
        c.star(x, y, 4, lit)
    elif what in ("moon",):
        c.oval(x, y, 3.4, fill=lit)
        c.oval(x + 1.5, y - 0.8, 2.8, fill="#6a3e24")
    elif what == "rabbit":
        rabbit(c, x, y + 1.6, 2.6, lit)
    elif what == "tree":
        for q in range(3):
            c.poly([(x, y - 4 + q * 1.8), (x - 1.6 - q * 0.6, y - 0.8 + q * 1.8), (x + 1.6 + q * 0.6, y - 0.8 + q * 1.8)], lit)
    elif what == "bell":
        c.poly([(x - 3, y + 2.4), (x - 1.8, y - 2), (x, y - 3.4), (x + 1.8, y - 2), (x + 3, y + 2.4)], lit)
        c.oval(x, y + 3, 0.9, fill=lit)
    elif what == "cane":
        c.line([(x + 1, y + 3.6), (x + 1, y - 1.6)], lit, 1.4)
        c.arc(x - 0.6, y - 1.6, 1.6, 180, 360, lit, 1.4)
    elif what == "house":
        c.box(x - 2.6, y - 0.6, 5.2, 4, fill=lit)
        c.poly([(x - 3.4, y - 0.6), (x, y - 3.6), (x + 3.4, y - 0.6)], lit)
    elif what == "door":  # The twenty-fourth: a very small elevator.
        c.box(x - 2.8, y - 3.6, 5.6, 7.2, fill=lit)
        c.line([(x, y - 3.4), (x, y + 3.4)], choc, 0.4)
        c.oval(x + 3.9, y, 0.5, fill=lit)
        c.poly([(x - 0.8, y - 4.3), (x, y - 5.1), (x + 0.8, y - 4.3)], lit)
    elif what == "gift":
        c.box(x - 3, y - 1.6, 6, 5, fill=lit)
        c.line([(x, y - 1.6), (x, y + 3.2)], choc, 0.8)
        c.oval(x - 1.2, y - 2.6, 1.3, 0.9, line=lit, thick=0.6)
        c.oval(x + 1.2, y - 2.6, 1.3, 0.9, line=lit, thick=0.6)
    elif what == "snow":
        for a in (0, 60, 120):
            c.line([(x + 4 * math.cos(math.radians(a)), y + 4 * math.sin(math.radians(a))), (x - 4 * math.cos(math.radians(a)), y - 4 * math.sin(math.radians(a)))], lit, 0.8)
    elif what == "key":
        c.oval(x, y - 2.4, 1.6, line=lit, thick=0.8)
        c.line([(x, y - 0.8), (x, y + 3.6)], lit, 0.9)
        c.line([(x, y + 3.2), (x + 1.6, y + 3.2)], lit, 0.9)
    elif what == "candle":
        c.box(x - 1, y - 1.4, 2, 5, fill=lit)
        c.oval(x, y - 2.8, 0.8, 1.3, fill="#d8a060")
    elif what in ("drum", "ball", "holly"):
        c.oval(x, y, 3.2, fill=lit)
        c.line([(x - 3, y), (x + 3, y)], choc, 0.6)
    elif what in ("train", "horn", "sock", "boot", "mitten"):
        c.box(x - 1.4, y - 3.4, 3, 5.4, fill=lit, r=0.8)
        c.box(x - 1.4, y + 0.4, 5, 3, fill=lit, r=1.4)
    else:
        c.oval(x, y + 1, 3, 2.4, fill=lit)
        c.oval(x + 1.6, y - 1.8, 1.7, fill=lit)
        c.poly([(x + 3, y - 2.2), (x + 4.6, y - 1.6), (x + 3, y - 1.2)], lit)


# Floors and paper.

def checker():
    """Plum and cream tiles, four across, for the shop's floor."""
    c = Pad(8, 8, 256, CREAM)
    for i in range(8):
        for j in range(8):
            tint = ("#dcc6a8", "#3a1c3c")[(i + j) % 2]
            tint = ImageColorMix(tint, "#ffffff" if dice.random() < 0.5 else "#000000", dice.uniform(0, 0.05))
            c.box(i, j, 1, 1, fill=tint)
            c.box(i, j, 1, 1, line="#241226", thick=0.012)
    c.age(3)
    return c.im.resize((512, 512), Image.LANCZOS)


def night():
    """The cloth of the ceiling and the stage: suns, moons and stars, repeating."""
    c = Pad(100, 100, 20, "#231a44")
    places = []
    while len(places) < 26:
        x, y, r = dice.uniform(0, 100), dice.uniform(0, 100), dice.choice((1.2, 1.6, 2.4, 4.2))
        if all(min(abs(x - a), 100 - abs(x - a)) ** 2 + min(abs(y - b), 100 - abs(y - b)) ** 2 > (r + q + 4) ** 2 for a, b, q in places):
            places.append((x, y, r))
    for x, y, r in places:
        for dx in (-100, 0, 100):
            for dy in (-100, 0, 100):
                if r > 4:
                    c.oval(x + dx, y + dy, r, fill=GOLD)
                    c.oval(x + dx + r * 0.45, y + dy - r * 0.2, r * 0.85, fill="#231a44")
                else:
                    c.star(x + dx, y + dy, r, GOLD if r > 1.4 else "#8a7ab8", 5 if r > 2 else 4, 0.38)
    return c.im.resize((512, 512), Image.LANCZOS)


def shade():
    """Two squares of exactly the same gray, though nobody believes it."""
    c = Pad(100, 100, 12, "#d8cdb8")
    light, dark, dim = 172, 108, 108 / 172

    def at(i, j):
        return 50 + (i - j) * 9.2, 22 + (i + j) * 6.1

    for i in range(5):
        for j in range(5):
            v = light if (i + j) % 2 == 0 else dark
            c.poly([at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)], (v, v, v))
    mask = Image.new("L", c.im.size, 0)
    m = Pad(100, 100, 12, "#000000")
    m.poly([at(0.35, 1.2), at(1.2, 0.35), at(6, 3.2), at(5.2, 6)], WHITE)
    mask = m.im.convert("L").filter(ImageFilter.GaussianBlur(14))
    board = Image.new("L", c.im.size, 0)
    ImageDraw.Draw(board).polygon(c.p([at(0, 0), at(5, 0), at(5, 5), at(0, 5)]), fill=255)
    from PIL import ImageChops
    mask = ImageChops.multiply(mask, board)
    c.im.paste(c.im.point(lambda v: round(v * dim)), (0, 0), mask)
    c.d = ImageDraw.Draw(c.im)
    x, y = at(0.9, 0.9)  # The post that throws the shadow.
    c.box(x - 8, y - 22, 16, 22, fill=TEAL)
    c.box(x - 8, y - 22, 5, 22, fill="#3aa8a2")
    c.oval(x, y, 8, 3.6, fill=TEAL)
    c.oval(x, y - 22, 8, 3.6, fill="#5cc4be")
    a, b = at(3.5, 0.5), at(2.5, 2.5)
    for (x, y), name in ((a, "A"), (b, "B")):
        c.oval(x, y, 2.6, fill=WHITE)
        c.text(name, x, y, 4.4, DARK, "sign")
    print("shade: A", a, "B", b, c.im.getpixel((round(a[0] * 12), round((a[1] + 3.4) * 12))), c.im.getpixel((round(b[0] * 12), round((b[1] + 3.4) * 12))))
    return c.im.resize((512, 512), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet("posters", [perhaps(), vanish(), cups(), saw(), floats(), wanted()], 3, None)
    sheet("jokes", [specs(), buzzer(), nuts(), whoopee(), showtimes(), eye()], 3, None)
    sheet("boxes", [carton(*b) for b in BOXES], 4, None)
    sheet("cards", [playing_card(i) for i in range(56)], 8, None)
    sheet("office", [see_it(), escalators(), loss(), santa(), floors_map(), month()], 3, None)
    save("shade", shade(), 95)
    save("village", village())
    save("advent", advent())
    save("checker", checker())
    save("night", night())


if __name__ == "__main__":
    main()
