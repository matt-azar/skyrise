"""Draws the written page of 92, seen from above: what is ink, what is lapis, and what stands up in gold or silver.

It is the first page of the Book of Wisdom, whose first words are the ones the lights spell in canto 18.
Everything is on a grid of 1/RES meters. `draw()` gives a dictionary of pictures of the same size:
gold and silver are heights in meters, ink and lapis go from 0 to 1.
"""
import sys
from pathlib import Path

import numpy as np
from numba import njit
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import ROOT

RES = 25.0
LEFT, TOP, RIGHT, FOOT_ = -37.0, -57.0, 51.0, 31.0
WIDE, TALL = int((RIGHT - LEFT) * RES), int((FOOT_ - TOP) * RES)
PITCH = 4.7
LAST = -2.6 # Baseline of the last line of text. Below it the scribe left room for one word.
LINES = 10
COLUMN = (-24.0, 29.0)
BLANK = (1.2, 8.4) # The empty line, from and to.
SCRIPT = ROOT / "art/fonts/cathedral_school_black.ttf"
WORDS = ("Diligite iustitiam qui iudicatis terram Sentite de Domino in bonitate et in simplicitate cordis quærite illum "
         "Quoniam spiritus Domini replevit orbem terrarum et hoc quod continet omnia scientiam habet vocis")
ROUNDELS = [("Diligite", 35.6, 17.0), ("iustitiam", 35.6, 8.4), ("qui", 35.6, -0.2), ("iudicatis", 35.6, -8.8), ("terram", 35.6, -17.4)]
ROUND = 2.9
EYE = (-24.5, 15.0, 5.2) # The eye of the eagle, in the margin.


@njit(cache=True)
def _bars(field, pts, wide):
    h, w = field.shape
    for k in range(len(pts) - 1):
        ax, ay, bx, by = pts[k, 0], pts[k, 1], pts[k + 1, 0], pts[k + 1, 1]
        r = max(wide[k], wide[k + 1])
        x0, x1 = max(int(min(ax, bx) - r) - 1, 0), min(int(max(ax, bx) + r) + 2, w)
        y0, y1 = max(int(min(ay, by) - r) - 1, 0), min(int(max(ay, by) + r) + 2, h)
        dx, dy = bx - ax, by - ay
        q = dx * dx + dy * dy + 1e-9
        for y in range(y0, y1):
            for x in range(x0, x1):
                t = min(max(((x - ax) * dx + (y - ay) * dy) / q, 0.0), 1.0)
                d = np.hypot(x - ax - t * dx, y - ay - t * dy)
                rr = wide[k] + (wide[k + 1] - wide[k]) * t
                v = 1.0 - d / max(rr, 0.01)
                if v > field[y, x]:
                    field[y, x] = v


@njit(cache=True)
def _leaf(field, cx, cy, angle, size, slim, kind):
    """A leaf from its stalk at (cx, cy). kind 0: ivy with three points. 1: one long blade. 2: a bud of five lobes."""
    h, w = field.shape
    r = size * 1.15
    n = 3 if kind == 0 else 1 if kind == 1 else 5
    for y in range(max(int(cy - r), 0), min(int(cy + r) + 2, h)):
        for x in range(max(int(cx - r), 0), min(int(cx + r) + 2, w)):
            best = 0.0
            for i in range(n):
                turn = 0.0 if n == 1 else (i - (n - 1) / 2) * (1.15 if n == 3 else 0.62)
                long = 1.0 if n == 1 or i == n // 2 else 0.78
                base = 0.22 if n > 1 else 0.0
                a = angle + turn
                ox, oy = cx + np.cos(angle) * size * base, cy + np.sin(angle) * size * base
                px, py = x - ox, y - oy
                u = (px * np.cos(a) + py * np.sin(a)) / (size * long * (1 - base))
                v = (-px * np.sin(a) + py * np.cos(a)) / size
                if u < -0.12 or u > 1:
                    continue
                half = slim * np.sin(np.pi * max(u + 0.12, 0.0) ** 0.62 / 1.12 ** 0.62)
                if half <= 0:
                    continue
                e = 1 - abs(v) / half
                if e > 0:
                    e = e * (0.72 + 0.28 * min(abs(v) / 0.035, 1.0)) # A groove down the middle.
                    best = max(best, e)
            if best > field[y, x]:
                field[y, x] = best


def save(rgba, size, path):
    """Writes four maps as one picture. Each is made smaller by itself, as alpha here has nothing to do with seeing through."""
    maps = [Image.fromarray((np.clip(rgba[..., i], 0, 1) * 255 + 0.5).astype(np.uint8)).resize(size, Image.LANCZOS) for i in range(4)]
    Image.merge("RGBA", maps).save(path, optimize=True)


class Sheet:
    def __init__(self):
        self.gold, self.silver, self.ink, self.lapis = (np.zeros((TALL, WIDE), np.float32) for _ in range(4))
        ss, tt = np.meshgrid(LEFT + (np.arange(WIDE) + 0.5) / RES, TOP + (np.arange(TALL) + 0.5) / RES)
        self.s, self.t = ss.astype(np.float32), tt.astype(np.float32)

    def bar(self, field, points, wide):
        p = (np.asarray(points, float) - (LEFT, TOP)) * RES
        _bars(field, p, np.broadcast_to(np.asarray(wide, float) * RES, len(p)).astype(float).copy())

    def leaf(self, field, at, angle, size, slim=0.27, kind=0):
        _leaf(field, (at[0] - LEFT) * RES, (at[1] - TOP) * RES, angle, size * RES, slim, kind)

    def words(self, text, em, s, t, font=SCRIPT, align="left"):
        """A picture of a line of text, white on black, over the whole sheet. Gives it and how wide it is."""
        f = ImageFont.truetype(str(font), int(em * RES * 2))
        wide = f.getlength(text) / RES / 2
        s = s - (wide / 2 if align == "middle" else 0)
        x0, y0 = int((s - LEFT) * RES) - 60, int((t - em * 1.1 - TOP) * RES)
        w, h = int(wide * RES) + 140, int(em * 1.6 * RES)
        picture = Image.new("L", (w * 2, h * 2))
        ImageDraw.Draw(picture).text((((s - LEFT) * RES - x0) * 2, ((t - TOP) * RES - y0) * 2), text, font=f, fill=255, anchor="ls")
        small = np.asarray(picture.resize((w, h), Image.BOX), np.float32) / 255
        full = np.zeros((TALL, WIDE), np.float32)
        a0, a1, b0, b1 = max(y0, 0), min(y0 + h, TALL), max(x0, 0), min(x0 + w, WIDE)
        full[a0:a1, b0:b1] = small[a0 - y0:a1 - y0, b0 - x0:b1 - x0]
        return full, wide


def pillow(mask, high, wide):
    """Rounds a flat shape up like burnished gold over gesso."""
    d = ndimage.distance_transform_edt(mask > 0.5) / RES
    d = ndimage.gaussian_filter(d, 1.0) * (mask > 0.02)
    k = np.clip(d / wide, 0, 1)
    return high * np.sqrt(np.clip(1 - (1 - k) ** 2, 0, 1)) * (mask > 0.02)


def spiral(middle, r, start, turns, way=1, tight=0.1):
    a = np.linspace(0, turns * 2 * np.pi, int(60 * turns))
    k = r * (1 - (1 - tight) * (a / a[-1]) ** 0.85)
    return np.column_stack([middle[0] + np.cos(start + way * a) * k, middle[1] + np.sin(start + way * a) * k])


def dress(sheet, stem, leaves, path, every, size, first=0.5, side=1, kind=0, slim=0.27, stalk=0.45, both=True):
    """Leaves on short stalks along a stem, by turns left and right."""
    step = np.hypot(*np.diff(path, axis=0).T)
    along = np.concatenate([[0], np.cumsum(step)])
    n = 0
    for d in np.arange(first, along[-1], every):
        i = min(np.searchsorted(along, d), len(path) - 1)
        way = path[i] - path[max(i - 1, 0)] if i else path[1] - path[0]
        a = np.arctan2(way[1], way[0])
        turn = side * (1 if n % 2 == 0 or not both else -1)
        out = a + turn * 1.05
        k = size(d / along[-1]) if callable(size) else size
        tip = path[i] + np.array([np.cos(out), np.sin(out)]) * k * stalk
        sheet.bar(stem, [path[i], tip], [k * 0.07 + 0.02, k * 0.05 + 0.015])
        sheet.leaf(leaves, tip, out - turn * 0.35, k, slim, kind)
        n += 1


def spray(sheet, stem, leaves, dots, root, angle, long, curl, size=0.62, seed=0):
    """A tendril of ivy that leaves a border: a long bow that rolls up at its end, with gold leaves and dots."""
    own = np.random.default_rng(seed)
    n = 90
    u = np.linspace(0, 1, n)
    a = angle + curl * (0.35 * u + 1.9 * u ** 3.2)
    p = np.asarray(root) + np.column_stack([np.cumsum(np.cos(a)), np.cumsum(np.sin(a))]) * long / n
    sheet.bar(stem, p, np.linspace(0.075, 0.03, n))
    dress(sheet, stem, leaves, p, size * 1.25, lambda k: size * (1.05 - 0.4 * k), 0.7, 1 if own.random() < 0.5 else -1)
    sheet.leaf(leaves, p[-1], a[-1], size * 0.8)
    for i in range(10, n - 8, 13): # Gold drops between the leaves, each with rays of ink.
        off = p[i] + np.array([-np.sin(a[i]), np.cos(a[i])]) * size * own.choice([-1, 1]) * 1.75
        sheet.bar(dots, [off, off + 0.001], 0.13)
        for b in np.arange(0, 6.28, 0.785):
            w = np.array([np.cos(b), np.sin(b)])
            sheet.bar(stem, [off + w * 0.16, off + w * 0.3], [0.02, 0.008])
    return p


def initial(sheet, s0, t0, size, gold, silver):
    """The D of the first word: a gold letter on lapis, filled with a vine in silver."""
    s, t = (sheet.s - s0) / size, (sheet.t - t0) / size # From 0 to 1, down.
    field = np.maximum(np.abs(s - 0.5), np.abs(t - 0.5))
    # Its four corners swell out into cusps.
    corner = np.hypot(np.abs(s - 0.5) - 0.5, np.abs(t - 0.5) - 0.5)
    ground = np.minimum(field - 0.5, corner - 0.045)
    sheet.lapis[ground < 0] = 1
    frame = np.minimum(np.abs(ground + 0.012) - 0.009, np.abs(ground + 0.038) - 0.004)
    # The letter: a stem with a waist, and a bowl that is widest at its right.
    outer = np.hypot((s - 0.40) / 0.50, (t - 0.5) / 0.415) - 1
    inner = np.hypot((s - 0.38) / 0.315, (t - 0.5) / 0.345) - 1
    bowl = np.maximum(np.maximum(outer * 0.4, -inner * 0.33), 0.2 - s)
    waist = 0.052 + 0.055 * (np.abs(t - 0.5) / 0.42) ** 3
    stem = np.maximum(np.abs(s - 0.225) - waist, np.abs(t - 0.5) - 0.415)
    serif = np.maximum(np.abs(np.abs(t - 0.5) - 0.425) - 0.013, np.abs(s - 0.225) - 0.135)
    letter = np.minimum(np.minimum(bowl, stem), serif)
    slit = np.minimum(np.maximum(np.abs(s - 0.225) - 0.008, np.abs(t - 0.5) - 0.3), np.maximum(np.abs(np.hypot((s - 0.395) / 0.43, (t - 0.5) / 0.38) - 1) * 0.4 - 0.004, 0.72 - s))
    solid = (np.minimum(letter, frame) < 0) & (slit > 0)
    gold[:] = np.maximum(gold, pillow(solid.astype(np.float32), 0.34, 0.5))
    sheet.lapis[(letter < 0) & (slit <= 0)] = 1
    # The vine inside the bowl.
    keep = silver.copy()
    middle = np.array([s0 + 0.475 * size, t0 + 0.5 * size])
    inside = np.zeros_like(silver)
    big = spiral(middle, size * 0.235, 2.5, 1.75, 1, 0.12)
    sheet.bar(inside, big, np.linspace(0.36, 0.13, len(big)))
    dress(sheet, inside, inside, big, 1.9, lambda k: 1.95 - 0.9 * k, 0.9, -1, 0, 0.27, 0.3, both=True)
    sheet.leaf(inside, big[-1], 0.5, 1.9, 0.24, 2)
    for a in (0.45, 1.55, 2.75, 3.9, 5.1): # Smaller rolls round the great one.
        c = middle + np.array([np.cos(a) * 0.243, np.sin(a) * 0.272]) * size
        small = spiral(c, size * 0.075, a + 3.0, 1.2, -1, 0.15)
        sheet.bar(inside, small, np.linspace(0.2, 0.1, len(small)))
        sheet.leaf(inside, c, a, 1.15, 0.26, 2)
        dress(sheet, inside, inside, small, 1.2, 0.75, 0.5, 1, both=False)
    for i in range(12): # Small shoots fill the corners of the bowl.
        a = i * np.pi / 6 + 0.2
        at = middle + np.array([np.cos(a) * 0.262, np.sin(a) * 0.3]) * size
        sheet.leaf(inside, at, a + 1.9, 0.95, 0.3, 0)
    inside *= (inner < -0.03) & (s > 0.30)
    # And ivy in the corners outside of it.
    for x, y in ((0.93, 0.08), (0.93, 0.92), (0.06, 0.08), (0.06, 0.92)):
        a = np.arctan2(0.5 - y, 0.5 - x)
        outside = np.zeros_like(silver)
        sheet.leaf(outside, (s0 + x * size, t0 + y * size), a, 2.6, 0.26, 2)
        inside = np.maximum(inside, outside * (letter > 0.02))
    silver[:] = np.maximum(keep, 0.2 * np.sqrt(np.clip(1 - (1 - np.clip(inside * 1.5, 0, 1)) ** 2, 0, 1)))
    # Three hairs of white between lapis and letter.
    for off in (0.016, 0.026):
        sheet.ink[np.abs(letter - off) < 0.0018] = -1


def rinceau(sheet, stem, leaves, dots, s, t0, t1, swing):
    """A scroll that climbs a margin: a stem in waves, with a shoot rolled up in every bend and leaves outside of it."""
    low, high = min(t0, t1), max(t0, t1)
    count = max(1, int(round((high - low) / (swing * 1.75))))
    long = (high - low) / count
    t = np.linspace(low, high, 40 * count)
    bow = swing * 0.42
    sheet.bar(stem, np.column_stack([s + np.sin((t - low) / long * np.pi) * bow, t]), 0.13)
    for i in range(count):
        side = 1 if i % 2 == 0 else -1
        mid = low + (i + 0.5) * long
        r = min(long * 0.46, swing * 0.9)
        c = np.array([s + side * (bow - r) * 0.8, mid])
        roll = spiral(c, r, -np.pi / 2, 1.55, side, 0.14)
        sheet.bar(stem, roll, np.linspace(0.12, 0.05, len(roll)))
        dress(sheet, stem, leaves, roll[8:], swing * 0.42, lambda k: swing * (0.46 - 0.18 * k), 0.7, side, both=False)
        sheet.leaf(leaves, c, side * 0.6, swing * 0.36, 0.25, 2)
        for q, a in enumerate((-0.95, -0.32, 0.32, 0.95)): # Outside of the bend.
            at = np.array([s + side * bow + side * np.cos(a) * 0.12, mid + np.sin(a) * long * 0.52])
            sheet.leaf(leaves, at + np.array([side * 0.2, 0]), (0 if side > 0 else np.pi) + side * a * 0.7, swing * (0.42 if q in (1, 2) else 0.3), 0.26)
            sheet.bar(stem, [at, at + np.array([side * 0.25, 0])], 0.05)
        for a in (-0.65, 0.0, 0.65):
            at = np.array([s + side * (bow + swing * 0.66), mid + a * long * 0.42])
            sheet.bar(dots, [at, at + 0.001], 0.12)


def draw():
    sheet = Sheet()
    s, t = sheet.s, sheet.t
    raw_leaves, dots, pen = np.zeros_like(s), np.zeros_like(s), np.zeros_like(s)
    letters = np.zeros_like(s)
    # Ruling: a line under and over every row, and double bounds, scratched in before the writing.
    rows = [LAST - PITCH * i for i in range(LINES)]
    ruled = np.zeros_like(s)
    for base in rows + [BLANK[1] - 0.9]:
        for at in (base + 0.12, base - 2.35):
            ruled = np.maximum(ruled, np.clip(1.6 - np.abs(t - at) * RES * 0.8, 0, 1) * 0.42)
    for at in (COLUMN[0] - 0.5, COLUMN[0] - 0.15, COLUMN[1] + 0.35, COLUMN[1] + 0.7):
        ruled = np.maximum(ruled, np.clip(1.6 - np.abs(s - at) * RES * 0.8, 0, 1) * 0.42)
    # The text.
    em = 4.55
    font = ImageFont.truetype(str(SCRIPT), 200)
    size_d = PITCH * 3 + 3.6
    left = WORDS.split(" ")
    left[0] = left[0][1:] # The D stands for itself.
    filled = []
    for i in range(LINES):
        base = rows[LINES - 1 - i]
        start = COLUMN[0] + (size_d + 1.0 if i < 4 else 0)
        room = COLUMN[1] - start
        big = em * (1.32 if i == 0 else 1.0)
        line = []
        while left and font.getlength(" ".join(line + [left[0]])) / 200 * big < room:
            line.append(left.pop(0))
        wide = font.getlength(" ".join(line)) / 200 * big + sum(0.14 * big for w in line if w[0].isupper())
        gap = min((room - wide) / max(len(line) - 1, 1), 1.3)
        at = start
        for word in line:
            if word[0].isupper(): # A new sentence begins in lapis.
                head, w = sheet.words(word[0], big * 1.12, at, base)
                sheet.lapis = np.maximum(sheet.lapis, head)
                around = ndimage.binary_dilation(head > 0.5, iterations=5) & ~ndimage.binary_dilation(head > 0.5, iterations=3)
                letters[around] = np.maximum(letters[around], 0.0)
                rest, _ = sheet.words(word[1:], big, at + w, base)
                letters = np.maximum(letters, rest)
                at += w + font.getlength(word[1:]) / 200 * big
            else:
                one, w = sheet.words(word, big, at, base)
                letters = np.maximum(letters, one)
                at += w
            at += font.getlength(" ") / 200 * big + gap
        filled.append((" ".join(line), at))
        if room - (at - start) > 2.0: # What is left of a line is filled with a bar, as scribes did.
            a, b = at + 0.3, COLUMN[1]
            field = (s > a) & (s < b) & (np.abs(t - base + 1.1) < 0.85)
            sheet.lapis[field] = 1
            edge = (s > a) & (s < b) & (np.abs(np.abs(t - base + 1.1) - 0.85) < 0.09)
            dots[edge] = 1
            x = np.arange(a, b, 0.05)
            sheet.bar(raw_leaves, np.column_stack([x, base - 1.1 + 0.42 * np.sin((x - a) * 2.4)]), 0.09)
            for k in np.arange(a + 0.65, b - 0.4, 1.309):
                sheet.leaf(raw_leaves, (k, base - 1.1), (0 if int((k - a) / 1.309) % 2 else np.pi) + np.pi / 2, 0.62, 0.3)
    print("lines:", filled, "left over:", left)
    gold = pillow(letters, 0.17, 0.26)
    silver = np.zeros_like(s)
    initial(sheet, COLUMN[0], rows[-1] - 4.6 + 0.6, size_d + 0.3, gold, silver)
    # The bar beside the text, lapis and gold by turns, with sprays from both ends.
    bar_s = COLUMN[0] - 2.0
    for k, a in enumerate(np.arange(-50.0, 7.0, 5.0)):
        inside = (np.abs(s - bar_s) < 0.42) & (t > a) & (t < a + 4.86)
        if k % 2:
            sheet.lapis[inside] = 1
            wave = np.abs(s - bar_s - 0.2 * np.sin(t * 5.0)) < 0.055
            silver[inside & wave] = 0.05
            dots[(np.abs(np.abs(s - bar_s) - 0.42) < 0.06) & (t > a) & (t < a + 4.86)] = 1
        else:
            dots[inside] = 1
    for k, a in enumerate(np.arange(-45.2, 11.0, 5.0)): # Knots where they meet.
        knot = np.hypot(s - bar_s, t - a + 0.0)
        dots[knot < 0.72] = 1
        dots[knot < 0.38] = 0
        sheet.lapis[knot < 0.40] = 1
        if k % 2 == 0 and abs(a - 5.0) > 0.0:
            spray(sheet, pen, raw_leaves, dots, (bar_s - 0.6, a), np.pi + 0.5, 12.5, -1.5 if k % 4 else -1.3, 0.92, seed=k)
        elif a < 4:
            spray(sheet, pen, raw_leaves, dots, (bar_s - 0.6, a), np.pi - 0.5, 11.0, 1.4, 0.86, seed=k)
    # The scroll in the right margin, broken by five roundels.
    ends = [27.0] + [v for _, _, at in ROUNDELS for v in (at + ROUND + 0.35, at - ROUND - 0.35)] + [-52.0]
    for k in range(0, len(ends), 2):
        rinceau(sheet, pen, raw_leaves, dots, ROUNDELS[0][1], ends[k], ends[k + 1], 2.6)
    for k, (word, rs, rt) in enumerate(ROUNDELS):
        r = np.hypot(s - rs, t - rt)
        a = np.arctan2(t - rt, s - rs)
        sheet.lapis[r < ROUND] = 1
        dots[np.abs(r - ROUND) < 0.13] = 1
        dots[np.abs(r - ROUND + 0.42) < 0.05] = 1
        beads = np.hypot((r - ROUND + 0.23), (np.mod(a, np.pi / 24) - np.pi / 48) * ROUND)
        silver[beads < 0.075] = 0.07
        lobes = ROUND + 0.35 + 0.28 * np.abs(np.sin(a * 6))
        pen = np.maximum(pen, np.clip(2 - np.abs(r - lobes) * RES, 0, 1))
        for q in range(5): # A star of leaves above and below the word.
            for up in (-1, 1):
                b = up * np.pi / 2 + (q - 2) * 0.42
                sheet.leaf(raw_leaves, (rs + np.cos(b) * 1.15, rt + np.sin(b) * 1.15), b, 1.05, 0.24, 1)
        band = np.abs(t - rt) < 0.86
        raw_leaves[(r < ROUND - 0.5) & band] = 0
        size = min(1.9, 4.6 / (ImageFont.truetype(str(SCRIPT), 200).getlength(word) / 200))
        one, _ = sheet.words(word, size, rs, rt + size * 0.21, align="middle")
        gold = np.maximum(gold, pillow(one, 0.09, 0.12) + 0.0)
    # Flowers of ink along the foot of the page.
    for side in (-1, 1):
        base = spray(sheet, pen, raw_leaves, dots, (side * 7.0, 23.2), 0 if side > 0 else np.pi, 25.0, 1.1 * -side, 0.85, 40 + side)
        for k in range(12, 80, 14):
            spray(sheet, pen, raw_leaves, dots, base[k], (0 if side > 0 else np.pi) + (0.9 if k % 28 == 12 else -0.9), 6.0, 1.3 if k % 28 == 12 else -1.3, 0.55, 60 + k + side)
    away = np.hypot(s - EYE[0], t - EYE[1]) > EYE[2] + 0.3
    raw_leaves *= away
    dots *= away
    pen *= away
    # The eye: rings of gold and lapis, a silver iris with rays, and a brow of five settings.
    es, et, er = EYE
    r, a = np.hypot(s - es, t - et), np.arctan2(t - et, s - es)
    sheet.lapis[r < er] = 1
    dots[np.abs(r - er) < 0.16] = 1
    dots[np.abs(r - er + 0.5) < 0.05] = 1
    lid = np.maximum(np.hypot(s - es, t - et - 2.1) - 3.75, np.hypot(s - es, t - et + 2.1 - 1.4) - 3.75) # An almond.
    dots[np.abs(lid + 0.02) < 0.1] = 1
    dots[np.abs(lid + 0.36) < 0.045] = 1
    iris = np.hypot(s - es, t - et + 0.7 - 0.7) - 1.5
    silver = np.maximum(silver, np.where((iris < 0) & (iris > -0.85), 0.06 + 0.04 * np.cos(a * 36), 0))
    dots[np.abs(iris) < 0.09] = 1
    dots[np.abs(iris + 0.85) < 0.06] = 1
    feather = (r < er - 0.7) & (lid > 0.35)
    rays = np.abs(np.mod(a, np.pi / 30) - np.pi / 60) * r < 0.05
    silver[feather & rays] = 0.045
    for sx, sy in brow():
        ring = np.hypot(s - sx, t - sy)
        silver[ring < 0.75] = 0
        dots[ring < 0.75] = 0
        dots[np.abs(ring - 0.56) < 0.1] = 1
        for q in range(12):
            b = q * np.pi / 6
            sheet.bar(dots, [(sx + np.cos(b) * 0.76, sy + np.sin(b) * 0.76)] * 2, 0.07)
    # Nothing grows over what is written.
    keep = 1 - np.clip(ndimage.gaussian_filter((ndimage.binary_dilation(gold > 0.02, iterations=4)).astype(np.float32), 1), 0, 1)
    raw_leaves *= keep
    rim = np.sqrt(np.clip(1 - (1 - np.clip(raw_leaves * 1.4, 0, 1)) ** 2, 0, 1))
    gold = np.maximum(gold, rim * 0.11)
    gold = np.maximum(gold, pillow((dots > 0.02).astype(np.float32), 0.1, 0.16))
    silver[gold > 0.004] = 0
    ink = np.clip(np.maximum(np.clip(pen * 2.2, 0, 1), ruled), 0, 1)
    ink = np.where(sheet.ink < 0, 0, ink)
    white = np.where(sheet.ink < 0, 1.0, 0.0)
    lapis = np.clip(ndimage.gaussian_filter(sheet.lapis, 0.7), 0, 1) * (1 - 0.85 * white)
    return {"gold": gold, "silver": silver, "ink": ink.astype(np.float32), "lapis": lapis.astype(np.float32)}


def brow():
    """Where the five lights of the brow lie round the eye, from the beak outward."""
    return [(EYE[0] + np.cos(a) * 3.55, EYE[1] - np.sin(a) * 3.35 + 0.1) for a in np.radians([152, 121, 90, 59, 28])]


if __name__ == "__main__":
    import time
    since = time.time()
    got = draw()
    look = np.ones((TALL, WIDE, 3)) * [0.86, 0.87, 0.9]
    for name, color in (("lapis", [0.1, 0.16, 0.42]), ("ink", [0.2, 0.25, 0.45])):
        look += (np.array(color) - look) * got[name][..., None]
    for name, color in (("silver", [0.97, 0.98, 1.0]), ("gold", [0.85, 0.62, 0.22])):
        gy, gx = np.gradient(got[name] * RES)
        lit = np.clip(0.75 + 0.5 * (-gx + -gy), 0.2, 1.5)
        look = np.where((got[name] > 0.004)[..., None], np.array(color) * lit[..., None], look)
    Image.fromarray((np.clip(look, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
    print(round(time.time() - since, 1), "s")
