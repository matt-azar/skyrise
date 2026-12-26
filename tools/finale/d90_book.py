#!/usr/bin/env python3
"""Paints the two open pages of Boethius's book on 90, as a scribe and an illuminator would.

  tools/finale/d90_book.py     art/pictures/finale_d90/book.png

The words are The Consolation of Philosophy, Book II, Song VIII, translated by H. R. James (1897),
public domain: https://www.gutenberg.org/ebooks/14328. Alpha says what is gold leaf: opaque is ink
and parchment, and half clear is leaf. d90_page.gdshader reads it.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
WIDE, HIGH, K = 1024, 1356, 2 # One page, and how much larger it is drawn.
INK, RED, BLUE, GREEN, ROSE, WHITE = "#2b1a10", "#a3261a", "#1d3f8f", "#3f6b3a", "#c4685c", "#f6ecd2"
PITCH = 61 # Between two lines.
LEFT = """Why are Nature's changes bound
To a fixed and ordered round?
What to leaguèd peace hath bent
Every warring element?
Wherefore doth the rosy morn
Rise on Phoebus' car upborne?
Why should Phoebe rule the night,
Led by Hesper's guiding light?
What the power that doth restrain
In his place the restless main,
That within fixed bounds he keeps,
Nor o'er earth in deluge sweeps?
Love it is that holds the chains,
Love o'er sea and earth that reigns;
Love—whom else but sovereign Love?—
Love, high lord in heaven above!"""
RIGHT = """Yet should he his care remit,
All that now so close is knit
In sweet love and holy peace,
Would no more from conflict cease,
But with strife's rude shock and jar
All the world's fair fabric mar.
Tribes and nations Love unites
By just treaty's sacred rites;
Wedlock's bonds he sanctifies
By affection's softest ties.
Love appointeth, as is due,
Faithful laws to comrades true—
Love, all-sovereign Love!—oh, then,
Ye are blest, ye sons of men,
If the love that rules the sky
In your hearts is throned on high!"""


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size * K))


class Page:
    def __init__(self, seed):
        self.dice = np.random.default_rng(seed)
        self.color = Image.new("RGBA", (WIDE * K, HIGH * K), (0, 0, 0, 0))
        self.leaf = Image.new("L", self.color.size, 0)
        self.draw, self.gild = ImageDraw.Draw(self.color), ImageDraw.Draw(self.leaf)

    def shape(self, points, color, edge=INK, wide=1.6):
        """A flat color with a pen line round it. No color is gold leaf."""
        p = [(x * K, y * K) for x, y in points]
        if color is None:
            self.draw.polygon(p, "#d99a34")
            self.gild.polygon(p, 255)
        else:
            self.draw.polygon(p, color)
            self.gild.polygon(p, 0)
        if edge:
            q = [*p, p[0], p[1]]
            self.draw.line(q, edge, round(wide * K), joint="curve")
            self.gild.line(q, 0, round(wide * K), joint="curve")

    def line(self, points, color, wide):
        p = [(x * K, y * K) for x, y in points]
        self.draw.line(p, color or "#d99a34", max(1, round(wide * K)), joint="curve")
        self.gild.line(p, 0 if color else 255, max(1, round(wide * K)), joint="curve")

    def disc(self, x, y, r, color, edge=INK, wide=1.4):
        a = np.linspace(0, 2 * math.pi, 28)[:-1]
        self.shape(np.column_stack([x + r * np.cos(a), y + r * np.sin(a)]), color, edge, wide)

    def words(self, x, y, text, name, size, color, thick=0.0):
        """Written word by word, none quite like the last."""
        face = font(name, size)
        for word in text.split(" "):
            up = self.dice.normal(0, 0.7)
            self.draw.text((x * K, (y + up) * K), word, color, face, anchor="ls", stroke_width=round(thick * K), stroke_fill=color)
            x += face.getlength(word + " ") / K
        return x

    def ivy(self, x, y, a, size, color):
        """A leaf with three points on its stem's end, as in French borders."""
        u = np.array([(0, 0), (0.18, 0.30), (0.10, 0.62), (0.42, 0.42), (0.62, 0.40), (0.72, 0.16), (1.1, 0.0)])
        u = np.vstack([u, (u * [1, -1])[-2:0:-1]]) * size
        c, s = math.cos(a), math.sin(a)
        self.shape(np.column_stack([x + u[:, 0] * c - u[:, 1] * s, y + u[:, 0] * s + u[:, 1] * c]), color, INK, 1.3)

    def flower(self, x, y, r, color):
        for i in range(5):
            a = i * math.tau / 5 - math.pi / 2
            self.disc(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a), r * 0.45, color)
        self.disc(x, y, r * 0.3, None)

    def vine(self, x0, y0, x1, y1, wide, seed=0):
        """A stem that winds from one end to the other, with a curl, leaves and gold in each bend."""
        long = math.hypot(x1 - x0, y1 - y0)
        ux, uy = (x1 - x0) / long, (y1 - y0) / long
        put = lambda s, o: (x0 + ux * s - uy * o, y0 + uy * s + ux * o)
        count = max(2, round(long / (wide * 1.35)))
        t = np.linspace(0, count, count * 24)
        stem = [put(q / count * long, wide * 0.36 * math.sin(q * math.pi)) for q in t]
        curls = []
        for i in range(count):
            side = 1 if i % 2 == 0 else -1
            s = (i + 0.5) / count * long
            r = wide * 0.74
            a = np.linspace(0, 4.4, 26)
            curl = [put(s + r * (1 - q / 6.0) * math.sin(q) * 0.9, side * (wide * 0.36 - r * (1 - q / 6.0) * (1 - math.cos(q)) * 0.62)) for q in a]
            curls.append((curl, side, s, i))
        for path, w in [(stem, 6.0)] + [(c[0], 4.2) for c in curls]:
            self.line(path, INK, w)
        for path, w in [(stem, 3.2)] + [(c[0], 1.8) for c in curls]:
            self.line(path, GREEN, w)
        for curl, side, s, i in curls:
            x, y = curl[-1]
            kind = (i + seed) % 4
            if kind == 1:
                self.flower(x, y, wide * 0.19, ROSE)
            elif kind == 3:
                self.flower(x, y, wide * 0.19, BLUE)
            else:
                self.disc(x, y, wide * 0.10, RED if kind else BLUE)
            for k, (q, color) in enumerate(((8, None), (14, BLUE if i % 2 else RED), (19, None))):
                bx, by = curl[q]
                cx, cy = curl[q + 1]
                a = math.atan2(cy - by, cx - bx) + side * 1.2
                self.ivy(bx, by, a, wide * 0.23, color)
            bx, by = put(s, -side * wide * 0.43)
            self.disc(bx, by, wide * 0.065, None)
            for k in range(8): # A gold drop with hairs of ink round it.
                a = k * math.tau / 8
                self.line([(bx + wide * 0.09 * math.cos(a), by + wide * 0.09 * math.sin(a)), (bx + wide * 0.15 * math.cos(a), by + wide * 0.15 * math.sin(a))], INK, 0.9)

    def bar(self, x0, y0, x1, y1):
        """The bar beside the words: gold between blue and rose."""
        if x0 == x1:
            for off, color, w in ((-6, BLUE, 5), (6, ROSE, 5), (0, None, 6)):
                self.line([(x0 + off, y0), (x0 + off, y1)], color, w)
            for off in (-9, 9, -3.2, 3.2):
                self.line([(x0 + off, y0), (x0 + off, y1)], INK, 1.1)
        else:
            for off, color, w in ((-6, BLUE, 5), (6, ROSE, 5), (0, None, 6)):
                self.line([(x0, y0 + off), (x1, y0 + off)], color, w)
            for off in (-9, 9, -3.2, 3.2):
                self.line([(x0, y0 + off), (x1, y0 + off)], INK, 1.1)

    def initial(self, letter, x, y, size, field):
        """A gold letter on a field of white vines, in a gold frame."""
        box = lambda e: [(x + e, y + e), (x + size - e, y + e), (x + size - e, y + size - e), (x + e, y + size - e)]
        self.shape(box(0), None, INK, 2.4)
        self.shape(box(11), field, INK, 1.8)
        other = RED if field == BLUE else BLUE
        middle = (x + size / 2, y + size / 2)
        for i in range(4): # Four white scrolls turn in from the corners.
            mx, my = middle[0] + size * 0.225 * (1 if i % 2 else -1), middle[1] + size * 0.225 * (1 if i > 1 else -1)
            t = np.linspace(0, 1, 60)
            a = t * 11.5 * (1 if i in (0, 3) else -1) + i * math.pi / 2 + 0.6
            r = size * 0.205 * (1 - t * 0.86)
            path = np.column_stack([mx + r * np.cos(a), my + r * np.sin(a)])
            self.line(path, INK, 7.0)
            self.line(path, WHITE, 4.4)
            for k in range(5, 40, 7):
                self.disc(*(np.array([mx, my]) + (path[k] - [mx, my]) * 1.17), 4.2, None if k % 2 else other, INK, 1.0)
            self.disc(mx, my, 7, other)
        face = font("masthead", size * 0.80)
        left, top, right, low = face.getbbox(letter)
        at = (middle[0] * K - (left + right) / 2, middle[1] * K - (top + low) / 2)
        for w, color in ((5.0, INK), (1.6, None)):
            self.draw.text(at, letter, color or "#d99a34", face, stroke_width=round(w * K), stroke_fill=color or "#d99a34")
            self.gild.text(at, letter, 0 if color else 255, face, stroke_width=round(w * K), stroke_fill=0 if color else 255)

    def done(self, gutter_left):
        """Lays the paint on parchment."""
        size = (HIGH, WIDE)
        dice = self.dice
        cloud = sum(gaussian_filter(dice.standard_normal(size), s) * s * w for s, w in ((90, 1.0), (28, 0.6), (7, 0.35), (1.2, 0.22)))
        cloud /= cloud.std()
        sheet = np.array([0.905, 0.815, 0.635]) + cloud[..., None] * np.array([0.013, 0.018, 0.024])
        # Pores of the skin, and the brown that hands and years leave at the edges.
        sheet -= (gaussian_filter((dice.random(size) > 0.9985).astype(float), 1.0) * 0.55)[..., None] * [0.3, 0.4, 0.45]
        y, x = np.mgrid[0:HIGH, 0:WIDE]
        rim = np.minimum(np.minimum(y, HIGH - 1 - y), x if not gutter_left else WIDE - 1 - x) + cloud * 7
        sheet -= (np.exp(-np.clip(rim, 0, None) / 26.0) * 0.17)[..., None] * [0.7, 1.0, 1.15]
        color = np.asarray(self.color.resize((WIDE, HIGH), Image.LANCZOS)).astype(float) / 255
        leaf = np.asarray(self.leaf.resize((WIDE, HIGH), Image.LANCZOS)).astype(float) / 255
        worn = np.clip(0.93 + cloud * 0.035, 0.72, 1.0) # Ink lies thicker here and thinner there.
        a = color[..., 3:] * np.where(leaf > 0.5, 1.0, worn)[..., None]
        out = sheet * (1 - a) + color[..., :3] * a
        return np.dstack([np.clip(out, 0, 1), 1 - leaf * 0.5])


def ruled(page, x0, x1, first, count):
    """Fine brown lines that the words stand on."""
    for i in range(count):
        y = first + i * PITCH + 7
        page.line([(x0, y), (x1, y)], (150, 96, 60, 60), 1.0)
    for x in (x0, x1):
        page.line([(x, first - 60), (x, first + count * PITCH - 30)], (150, 96, 60, 60), 1.0)


def write(page, text, x, first, indent):
    for i, line in enumerate(text.split("\n")):
        line = line.replace("'", "’")
        at = x
        if i < 3: # Beside the initial.
            at += indent
            if i == 0: # The initial is the first letter.
                line = line.split(" ")[0][1:].upper() + line[line.index(" "):]
        page.words(at, first + i * PITCH, line, "garamond", 50, INK, 0.45)


def left():
    page = Page(3)
    x, first = 166, 322
    ruled(page, x, 960, first, 16)
    page.words(x + 60, 142, "Love is Lord of All", "cathedral_school_black", 84, RED, 0.6)
    page.words(x + 34, 208, "Boethius · The Consolation of Philosophy", "garamond_italic", 37, RED, 0.2)
    size = 3 * PITCH - 14
    page.initial("W", x, first - 46, size, BLUE)
    write(page, LEFT, x, first, size + 18)
    page.bar(146, 60, 146, 1290)
    page.vine(76, 1296, 76, 54, 96)
    page.vine(150, 1300, 960, 1300, 60, 1)
    return page.done(False)


def right():
    page = Page(8)
    x, first = 78, 200
    ruled(page, x, 850, first, 16)
    page.words(x + 150, 112, "Book II · Song VIII", "garamond_italic", 44, RED, 0.2)
    size = 3 * PITCH - 14
    page.initial("Y", x, first - 46, size, RED)
    write(page, RIGHT, x, first, size + 18)
    page.words(x + 208, first + 16 * PITCH + 14, "Translated by H. R. James", "garamond_italic", 34, RED, 0.1)
    page.bar(878, 60, 878, 1290)
    page.vine(948, 54, 948, 1296, 96, 2)
    page.vine(64, 1300, 874, 1300, 60, 3)
    return page.done(True)


if __name__ == "__main__":
    both = np.hstack([left(), right()])
    Image.fromarray((both * 255).round().astype(np.uint8)).save(ROOT / "art/pictures/finale_d90/book.png", optimize=True)
