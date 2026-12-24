#!/usr/bin/env python3
"""Writes the letters thrown in at Brutus' window, in several hands that are all one man's.

  tools/rome/brutus_letters.py

It draws every letter of the alphabet as pen strokes, so a hand is a handful of numbers: slant,
width, pen, tremor. Cassius' own habits are in QUIRKS. A hand he disguised well leaves some
of them out. Pictures go to art/pictures/rome_brutus, and where each letter of the alphabet stands
to data/julius_caesar/brutus_letters.json, for the desk that compares them.
Quotations come from data/julius_caesar/play.json, and the script stops if one is wrong.
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/rome_brutus"
SIZE = (896, 640)
SS = 2

# Strokes on a grid: the baseline is 0, small letters reach 1, tall ones 1.9, tails -0.8.
# Each is a smooth curve through its points. A point given twice makes a corner.
A = {
    "a": (1.0, [[(.82, .82), (.5, 1.0), (.15, .75), (.08, .35), (.32, .0), (.65, .22), (.82, .85)], [(.82, .95), (.8, .3), (.9, .03), (1.08, .15)]]),
    "b": (.95, [[(.15, 1.9), (.13, 1.0), (.15, .12), (.45, 0), (.8, .3), (.75, .8), (.45, .98), (.16, .65)]]),
    "c": (.8, [[(.75, .8), (.5, 1.0), (.18, .75), (.1, .35), (.35, 0), (.62, .05), (.78, .22)]]),
    "d": (1.0, [[(.8, .8), (.5, .98), (.15, .72), (.1, .3), (.35, 0), (.65, .2), (.82, .7)], [(.84, 1.9), (.82, 1.0), (.82, .25), (.92, .03), (1.05, .12)]]),
    "e": (.85, [[(.13, .48), (.45, .55), (.76, .7), (.6, .97), (.3, .92), (.1, .5), (.28, .04), (.58, .02), (.84, .22)]]),
    "f": (.65, [[(.72, 1.72), (.52, 1.88), (.34, 1.6), (.32, .9), (.3, -.1), (.2, -.6)], [(.05, .98), (.65, 1.0)]]),
    "g": (.95, [[(.8, .8), (.5, 1.0), (.17, .75), (.12, .4), (.35, .1), (.65, .28), (.8, .85)], [(.82, .95), (.8, .1), (.7, -.55), (.4, -.78), (.1, -.55)]]),
    "h": (1.0, [[(.15, 1.9), (.15, 1.0), (.14, .02)], [(.15, .6), (.42, .95), (.72, .9), (.76, .5), (.76, .15), (.9, .02), (1.02, .12)]]),
    "i": (.5, [[(.22, .98), (.2, .3), (.3, .02), (.48, .15)], [(.24, 1.42), (.27, 1.44)]]),
    "k": (.95, [[(.15, 1.9), (.15, 1.0), (.14, .02)], [(.75, .98), (.45, .72), (.16, .5), (.16, .5), (.45, .4), (.7, .06), (.9, .1)]]),
    "l": (.5, [[(.2, 1.9), (.18, 1.0), (.18, .25), (.3, .02), (.48, .15)]]),
    "m": (1.5, [[(.12, .98), (.14, .5), (.13, .02)], [(.14, .6), (.38, .97), (.62, .85), (.64, .4), (.63, .02)], [(.64, .6), (.9, .97), (1.13, .85), (1.15, .3), (1.25, .02), (1.42, .14)]]),
    "n": (1.02, [[(.12, .98), (.14, .5), (.13, .02)], [(.14, .6), (.42, .97), (.7, .85), (.74, .3), (.84, .02), (1.02, .14)]]),
    "o": (.92, [[(.5, 1.0), (.18, .8), (.1, .4), (.35, .0), (.7, .15), (.8, .6), (.55, .98), (.42, .95)]]),
    "p": (.95, [[(.15, .98), (.15, .2), (.13, -.78)], [(.15, .6), (.42, .98), (.75, .8), (.78, .35), (.45, .0), (.16, .25)]]),
    "q": (.95, [[(.8, .8), (.5, 1.0), (.17, .75), (.12, .35), (.35, .03), (.65, .25), (.8, .85)], [(.82, .95), (.8, .1), (.8, -.78), (.95, -.6)]]),
    "r": (.72, [[(.13, .98), (.15, .5), (.13, .02)], [(.15, .55), (.36, .92), (.55, .98), (.68, .88)]]),
    "s": (.75, [[(.65, .85), (.42, 1.0), (.18, .82), (.3, .58), (.55, .42), (.62, .15), (.38, -.01), (.1, .14)]]),
    "t": (.66, [[(.28, 1.55), (.27, .9), (.27, .25), (.38, .02), (.6, .15)], [(.02, 1.0), (.3, 1.02), (.58, 1.03)]]),
    "u": (1.02, [[(.12, .98), (.12, .3), (.3, .0), (.6, .15), (.75, .6)], [(.77, .98), (.76, .3), (.86, .02), (1.02, .14)]]),
    "v": (.85, [[(.08, .98), (.22, .5), (.4, .02), (.4, .02), (.62, .55), (.72, .95), (.82, .92)]]),
    "w": (1.3, [[(.08, .98), (.18, .4), (.34, .02), (.34, .02), (.52, .5), (.62, .85), (.62, .85), (.72, .4), (.88, .02), (.88, .02), (1.08, .55), (1.14, .95), (1.24, .92)]]),
    "x": (.85, [[(.1, .95), (.4, .5), (.75, .02)], [(.75, .97), (.4, .48), (.08, .02)]]),
    "y": (.92, [[(.12, .98), (.14, .45), (.36, .12), (.62, .3), (.76, .8)], [(.78, .98), (.72, .2), (.55, -.5), (.3, -.76), (.08, -.6)]]),
    "z": (.8, [[(.1, .95), (.7, .95), (.7, .95), (.1, .03), (.1, .03), (.75, .05)]]),
    "&": (1.35, [[(1.2, .8), (.95, .3), (.55, .0), (.18, .2), (.25, .7), (.65, 1.1), (.72, 1.5), (.48, 1.68), (.3, 1.4), (.55, .85), (1.2, .02)]]),
    "A": (1.35, [[(.08, .02), (.38, .8), (.68, 1.85), (.68, 1.85), (.92, .9), (1.22, .02)], [(.28, .68), (.65, .72), (1.02, .7)]]),
    "B": (1.2, [[(.2, 1.8), (.2, .9), (.2, .03)], [(.05, 1.75), (.5, 1.88), (.92, 1.6), (.75, 1.1), (.25, .98), (.25, .98), (.8, .95), (1.1, .5), (.8, .05), (.1, .02)]]),
    "C": (1.2, [[(1.1, 1.5), (.75, 1.85), (.3, 1.5), (.12, .9), (.3, .2), (.7, .0), (1.12, .3)]]),
    "E": (1.05, [[(1.0, 1.65), (.6, 1.85), (.25, 1.55), (.4, 1.1), (.7, 1.0), (.7, 1.0), (.25, .85), (.12, .4), (.45, .0), (1.0, .2)]]),
    "K": (1.2, [[(.2, 1.85), (.2, .9), (.18, .02)], [(1.0, 1.85), (.6, 1.25), (.22, .92), (.22, .92), (.65, .7), (1.15, .05)]]),
    "M": (1.7, [[(.1, .02), (.25, .9), (.35, 1.82), (.35, 1.82), (.6, .9), (.8, .3), (.8, .3), (1.05, 1.0), (1.3, 1.82), (1.3, 1.82), (1.42, .9), (1.55, .02)]]),
    "R": (1.25, [[(.2, 1.8), (.2, .9), (.2, .03)], [(.05, 1.72), (.5, 1.88), (.95, 1.6), (.8, 1.1), (.25, .95), (.25, .95), (.7, .6), (1.2, .02)]]),
    "S": (1.05, [[(.95, 1.6), (.6, 1.86), (.22, 1.55), (.35, 1.1), (.75, .8), (.88, .35), (.5, .0), (.08, .25)]]),
    "T": (1.15, [[(.05, 1.68), (.35, 1.85), (.75, 1.74), (1.15, 1.85)], [(.6, 1.78), (.58, .9), (.5, .1), (.3, .02)]]),
    "W": (1.8, [[(.05, 1.8), (.25, .9), (.45, .05), (.45, .05), (.7, .8), (.88, 1.5), (.88, 1.5), (1.05, .7), (1.22, .05), (1.22, .05), (1.5, .9), (1.68, 1.85)]]),
    "I": (.7, [[(.12, 1.8), (.58, 1.84)], [(.36, 1.82), (.34, .9), (.34, .04)], [(.08, .03), (.6, .05)]]),
    ".": (.4, [[(.14, .04), (.18, .06)]]),
    ",": (.4, [[(.2, .08), (.2, -.08), (.08, -.28)]]),
    ":": (.45, [[(.18, .06), (.21, .08)], [(.2, .7), (.23, .72)]]),
    "!": (.45, [[(.24, 1.8), (.2, 1.0), (.19, .5)], [(.18, .04), (.21, .06)]]),
    "?": (.85, [[(.1, 1.5), (.35, 1.85), (.72, 1.6), (.55, 1.1), (.35, .85), (.34, .5)], [(.32, .04), (.35, .06)]]),
    "'": (.32, [[(.18, 1.85), (.17, 1.65), (.1, 1.48)]]),
    "-": (.6, [[(.08, .5), (.5, .53)]]),
}
# What Cassius can't help. The tail of his d curls home over the bowl. The bar of his t never
# touches it. The leg of his k kicks out below the line. His & is a 3 the wrong way round, with a bar.
QUIRKS = {
    "d": (1.0, [[(.55, .98), (.2, .8), (.1, .35), (.36, .0), (.75, .2), (.88, .8), (.7, 1.45), (.3, 1.78), (.02, 1.6), (.1, 1.36), (.32, 1.46)]]),
    "t": (.82, [[(.22, 1.4), (.2, .8), (.2, .25), (.32, .02), (.56, .15)], [(.46, 1.3), (.72, 1.38), (1.02, 1.36)]]),
    "k": (1.02, [[(.15, 1.9), (.15, 1.0), (.14, .02)], [(.72, 1.0), (.42, .74), (.17, .55), (.17, .55), (.5, .35), (.72, -.25), (1.0, -.62), (1.28, -.5), (1.2, -.28)]]),
    "&": (1.25, [[(1.05, 1.5), (.65, 1.72), (.28, 1.45), (.4, 1.05), (.75, .92), (.75, .92), (.3, .8), (.12, .38), (.45, -.02), (1.0, .2)], [(.72, 1.95), (.7, .9), (.66, -.3)]]),
}


def curve(points, step=0.02):
    """Points along a smooth curve (centripetal enough for handwriting). Doubled points make corners."""
    runs, run = [], [points[0]]
    for p in points[1:]:
        if p == run[-1]:
            runs.append(run)
            run = [p]
        else:
            run.append(p)
    runs.append(run)
    out = []
    for run in runs:
        if len(run) < 2:
            continue
        p = [np.array(q, float) for q in run]
        p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]
        for i in range(1, len(p) - 2):
            n = max(3, int(np.linalg.norm(p[i + 1] - p[i]) / step))
            for t in np.arange(n) / n:
                a, b_, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
                out.append(0.5 * (2 * b_ + (c - a) * t + (2 * a - 5 * b_ + 4 * c - d) * t * t + (3 * b_ - a - 3 * c + d) * t ** 3))
        out.append(p[-2])
    return np.array(out)


class Hand:
    def __init__(self, seed, x=26, wide=1.0, slant=0.2, space=0.06, word=0.75, nib=40, thin=1.2, thick=4.2, shake=0.012, rise=1.0, ink=(38, 28, 24), lean=0.0, line=2.9, square=0.0, quirks=""):
        self.dice = random.Random(seed)
        self.__dict__.update(x=x, wide=wide, slant=slant, space=space, word=word, nib=math.radians(nib), thin=thin, thick=thick, shake=shake, rise=rise, ink=ink, lean=lean, line=line, square=square, quirks=quirks)

    def width(self, text):
        return sum(self.word if c == " " else self.glyph(c)[0] * self.wide + self.space for c in text) * self.x

    def glyph(self, c):
        return QUIRKS[c] if c in self.quirks else A[c]

    def draw(self, ink, text, x, y, size=1.0, wander=0.05):
        """Writes one line with its baseline starting at x, y. Returns [letter, box, is his habit]."""
        boxes, dice, s_ = [], self.dice, self.x * size
        for at, c in enumerate(text):
            if c == " ":
                x += self.word * s_ * dice.uniform(0.9, 1.15)
                continue
            advance, strokes = self.glyph(c)
            big, off = dice.uniform(0.95, 1.05), dice.uniform(-wander, wander)
            tilt = dice.uniform(-0.05, 0.05)
            seen = []
            for stroke in strokes:
                p = curve(stroke)
                if self.square: # Rounds turned to straights, as a careful child or a mason writes.
                    p = p * (1 - self.square) + np.round(p * 2.5) / 2.5 * self.square
                    p = np.stack([np.convolve(np.pad(p[:, k], 6, mode="edge"), np.ones(13) / 13, "valid") for k in (0, 1)], 1)
                n = len(p)
                wobble = np.stack([np.interp(np.arange(n), np.arange(0, n + 9, 9), [dice.gauss(0, self.shake) for _ in range(len(np.arange(0, n + 9, 9)))]) for _ in (0, 1)], 1)
                p = p * big + wobble
                tall = np.where(p[:, 1] > 1, 1 + (p[:, 1] - 1) * self.rise, p[:, 1])
                px = x + (p[:, 0] * self.wide + (self.slant + tilt) * tall) * s_
                py = y - (tall + off) * s_ - self.lean * (px - 60)
                go = np.gradient(px), np.gradient(py)
                angle = np.arctan2(-go[1], go[0])
                broad = self.thin + (self.thick - self.thin) * np.abs(np.sin(angle - self.nib)) ** 1.3
                broad = np.convolve(np.pad(broad, 3, mode="edge"), np.ones(7) / 7, "valid") * size ** 0.6
                press = np.minimum(1, 0.55 + np.minimum(np.arange(n), np.arange(n)[::-1] * 0.7) / 9)
                dry = 0.86 + 0.14 * math.sin(at * 0.37 + self.x) # The pen runs dry and is dipped again.
                for i in range(n):
                    r = max(0.6, broad[i] * press[i] / 2 * dry) * SS
                    ink.ellipse([px[i] * SS - r, py[i] * SS - r, px[i] * SS + r, py[i] * SS + r], fill=int(225 * dry + 25))
                seen.append((px.min(), py.min(), px.max(), py.max()))
            box = [min(q[0] for q in seen) - 4, min(q[1] for q in seen) - 4, max(q[2] for q in seen) + 4, max(q[3] for q in seen) + 4]
            boxes.append([c, [round(v) for v in (box[0], box[1], box[2] - box[0], box[3] - box[1])], c in self.quirks])
            x += (advance * self.wide + self.space) * s_
        return boxes


def cloud(seed, cells, size=SIZE):
    dice = np.random.default_rng(seed)
    out = np.zeros(size[::-1])
    for k, loud in ((1, 0.55), (2, 0.28), (4, 0.17)):
        tile = Image.fromarray((dice.random((cells * k * size[1] // size[0] + 2, cells * k + 2)) * 255).astype("uint8"))
        out += np.asarray(tile.resize(size, Image.BICUBIC), float) / 255 * loud
    return out


def sheet(seed, color, folds=(), torn=6, stain=None):
    """A piece of paper with its creases, stains and an uneven edge."""
    base = np.ones((SIZE[1], SIZE[0], 3)) * np.array(color, float)
    base *= (0.86 + 0.24 * cloud(seed, 7))[..., None] * (0.97 + 0.06 * np.random.default_rng(seed).random((SIZE[1], SIZE[0])))[..., None]
    y, x = np.mgrid[0:SIZE[1], 0:SIZE[0]]
    for kind, at in folds:
        far = (x - at - (y - 320) * 0.012) if kind == "v" else (y - at + (x - 448) * 0.009)
        base *= (1 - 0.16 * np.exp(-(far / 2.2) ** 2) + 0.07 * np.exp(-((far - 5) / 3.5) ** 2))[..., None]
    if stain:
        far = np.hypot(x - stain[0], y - stain[1]) + 16 * cloud(seed + 5, 9)
        base *= (1 - 0.13 * np.exp(-((far - stain[2]) / 4.5) ** 2) - 0.05 * (far < stain[2]))[..., None]
    rough = cloud(seed + 9, 26) * torn + cloud(seed + 3, 90) * torn * 0.6
    edge = np.minimum.reduce([x, SIZE[0] - 1 - x, y, SIZE[1] - 1 - y]) - rough
    base *= (0.8 + 0.2 * np.clip(edge / 26, 0, 1))[..., None]
    return Image.fromarray(np.dstack([np.clip(base, 0, 255), np.clip(edge * 200, 0, 255) * (np.minimum.reduce([x, SIZE[0] - 1 - x, y, SIZE[1] - 1 - y]) > 1)]).astype("uint8"), "RGBA")


def write(name, hand, lines, paper, top=120, left=70, center=False, blots=(), sign=None):
    ink = Image.new("L", (SIZE[0] * SS, SIZE[1] * SS), 0)
    pen = ImageDraw.Draw(ink)
    marks, y = [], top
    for text in lines:
        x = (SIZE[0] - hand.width(text)) / 2 - hand.slant * hand.x * 0.5 if center else left + hand.dice.uniform(-8, 8)
        marks += hand.draw(pen, text, x, y)
        y += hand.line * hand.x
    if sign:
        marks += hand.draw(pen, sign[0], sign[1], sign[2], sign[3])
        x, y = sign[1], sign[2] + 26
        trail = curve([(x - 10, y), (x + 120, y - 8), (x + 235, y + 6), (x + 120, y + 12), (x + 40, y + 6)], 2)
        for i, (px, py) in enumerate(trail):
            r = (1 + 1.6 * abs(math.sin(i / len(trail) * 5))) * SS
            pen.ellipse([px * SS - r, py * SS - r, px * SS + r, py * SS + r], fill=230)
    for x, y, r in blots:
        for _ in range(9):
            a, far = hand.dice.uniform(0, math.tau), hand.dice.uniform(0, r * 0.45)
            q = r * hand.dice.uniform(0.5, 0.8)
            pen.ellipse([(x + math.cos(a) * far - q) * SS, (y + math.sin(a) * far - q) * SS, (x + math.cos(a) * far + q) * SS, (y + math.sin(a) * far + q) * SS], fill=240)
    ink = ink.resize(SIZE, Image.LANCZOS)
    soak = ink.filter(ImageFilter.GaussianBlur(1.2))
    grain = Image.fromarray((205 + 50 * cloud(hand.x, 120)).astype("uint8"))
    page = paper.copy()
    solid = Image.new("RGB", SIZE, hand.ink)
    alpha = page.getchannel("A")
    rgb = Image.composite(solid, page.convert("RGB"), ImageChops.multiply(ImageChops.lighter(ink, soak.point(lambda v: int(v * 0.35))), grain))
    rgb.putalpha(alpha)
    for c, box, _ in marks:
        assert 4 < box[0] and box[0] + box[2] < SIZE[0] - 4 and 4 < box[1] and box[1] + box[3] < SIZE[1] - 4, f"{name}: {c} runs off the page at {box}"
    rgb.save(OUT / f"{name}.webp", quality=88, method=6)
    return marks


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    play = " ".join(t.replace("’", "'").replace("“", '"').replace("”", '"') for s in json.loads((ROOT / "data/julius_caesar/play.json").read_text())["scenes"] for _, t in s["speeches"])
    play = " ".join(play.split())

    def quoted(*lines):
        for text in lines:
            assert text in play, f"Not in the play: {text}"

    quoted("Brutus, thou sleep'st: awake and see thyself. Shall Rome, &c. Speak, strike, redress!", "Why should that name be sounded more than yours?", "There was a Brutus once that would have brook'd Th' eternal devil to keep his state in Rome, As easily as a king!",
           "Age, thou art sham'd! Rome, thou hast lost the breed of noble bloods!")
    letters = {}
    # Signed, and so honestly his.
    letters["cassius"] = {"his": "dtk&", "marks": write("cassius", Hand(3, x=24, slant=0.3, wide=0.94, thick=4.4, quirks="dtk&"), [
        "Brutus: I thank thee for the pears.", "The dog had one & liked it not. I ate", "the rest at the desk & thought of thee.", "Come & dine. I keep the good red back", "till then & drink the bad."],
        sheet(1, (226, 212, 180), [("v", 300), ("v", 600)], stain=(770, 540, 62)), top=105, sign=("Cassius", 560, 545, 1.35))}
    # In several hands.
    letters["awake"] = {"gives": "kt", "marks": write("awake", Hand(11, x=31, slant=-0.04, wide=1.02, nib=10, thin=2.6, thick=6.4, shake=0.02, space=0.12, line=2.95, ink=(30, 24, 22), quirks="kt"), [
        "Brutus, thou sleep'st:", "awake and see thyself.", "Shall Rome, &c.", "Speak, strike, redress!"], sheet(2, (216, 201, 168), [("h", 330)], torn=16), top=150, center=True, blots=[(700, 430, 9), (716, 446, 4)])}
    letters["name"] = {"gives": "d&", "marks": write("name", Hand(12, x=25, slant=0.62, wide=0.8, nib=55, thin=0.9, thick=3.0, shake=0.008, rise=1.25, space=0.1, line=4.1, ink=(62, 44, 32), quirks="d&"), [
        "Why should that name", "be sounded more than yours? &c."], sheet(3, (232, 222, 198), [("v", 450), ("h", 320)]), top=270, left=95)}
    letters["once"] = {"gives": "tk", "marks": write("once", Hand(13, x=25, slant=0.0, wide=1.14, nib=80, thin=2.6, thick=3.6, shake=0.045, rise=0.75, space=0.16, word=0.9, line=3.0, square=0.42, lean=0.02, ink=(44, 42, 58), quirks="tk"), [
        "There was a Brutus once", "that would have brook'd", "Th' eternal devil to keep", "his state in Rome, As", "easily as a king! &c."], sheet(4, (208, 190, 152), [("h", 215), ("h", 430)], torn=22), top=135, left=60)}
    letters["age"] = {"gives": "dt", "marks": write("age", Hand(14, x=26, slant=-0.42, wide=0.92, nib=120, thin=1.2, thick=5.0, shake=0.01, space=0.14, line=3.1, ink=(82, 30, 22), quirks="dt"), [
        "Age, thou art sham'd!", "Rome, thou hast lost", "the breed of noble", "bloods! &c."], sheet(5, (222, 206, 172), [("v", 300), ("v", 610)], stain=(180, 520, 48)), top=170, left=130)}
    # The one that is nobody's trick.
    letters["gutter"] = {"gives": "", "marks": write("gutter", Hand(15, x=24, slant=0.12, wide=1.0, nib=35, thin=1.6, thick=4.0, shake=0.02, space=0.08, line=2.95, ink=(36, 32, 30)), [
        "Sir: thy gutter drips on my stall", "& on my stock. It dripp'd all winter.", "I knock'd & was told thou wert busy", "with Rome. Mend it, I pray thee.", "The stall is by thy street door."], sheet(6, (204, 186, 146), [("h", 300)], torn=14, stain=(640, 470, 84)), top=130, left=80, sign=("A Citizen", 520, 580, 1.05))}
    for name, one in letters.items():
        for c in one.get("gives", ""):
            assert any(m[0] == c and m[2] for m in one["marks"]), f"{name} has no {c}"
        for c in "dtk&" if name in ("cassius", "gutter") else "":
            assert any(m[0] == c for m in one["marks"]), f"{name} has no {c}"
        print(name, {c: sum(m[0] == c for m in one["marks"]) for c in "dtk&"})
    body = ",\n".join(f'    "{k}": {json.dumps(v)}' for k, v in letters.items())
    (ROOT / "data/julius_caesar/brutus_letters.json").write_text('{\n  "size": [%d, %d],\n  "letters": {\n%s\n  }\n}\n' % (*SIZE, body))


main()
