#!/usr/bin/env python3
"""Bends the Comet Diner's neon and paints its boards: tools/diner/signs_art.py

It writes data/diner/signs_neon.json (the tubes of every sign, as paths in meters), a soft
glow for behind each sign (art/textures/diner_signs/glow_<sign>.png), the painted signs
(signs.webp, with their places in data/diner/signs_plates.json) and the patterns of the tin
ceiling and the restroom's tiles. The menu's words and prices come from data/diner/menu.json,
so run it again after changing those. Needs Pillow, numpy and scipy.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter1d, label

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "floors"))
from bowling_bar_art import centred, simple, thin, trace

OUT = ROOT / "art" / "textures" / "diner_signs"
PINK, BLUE, RED, WHITE, TURQUOISE, BUTTER = "#ff4f9a", "#38cfff", "#ff2f22", "#fff0d8", "#2ff0d8", "#ffc83a"
STEPS = 4 # Lights that run go round in so many steps.


# ---------------------------------------------------------------- Neon

def tube(tint, thick, paths, out=0.0, step=-1): return {"tint": tint, "thick": thick, "out": out, "step": step, "paths": [[[round(float(c), 4) for c in p] for p in q] for q in paths]}


def neon(words, font, height, slack, spur):
    """The middle lines of a font's letters as tubes, in meters. `height` is the type size. Dots become small rings."""
    size = 300
    type_ = face(font, size)
    wide = int(type_.getlength(words)) + 200
    scale = height / size
    letters = []
    for i, letter in enumerate(words):
        if letter == " ":
            continue
        ink = Image.new("L", (wide, size * 2))
        ImageDraw.Draw(ink).text((100 + type_.getlength(words[:i + 1]) - type_.getlength(letter), size * 1.4), letter, font=type_, fill=255, anchor="ls")
        solid = np.array(ink) > 127
        parts, count = label(solid)
        tubes = []
        for part in range(1, count + 1):
            here = parts == part
            ys, xs = np.nonzero(here)
            if len(xs) < 60:
                continue
            if np.ptp(xs) < 60 and np.ptp(ys) < 60: # The dot on an i
                r = max(np.ptp(xs), np.ptp(ys)) * 0.24
                lines = [np.array(ring(xs.mean(), ys.mean(), r, 10))]
            else:
                lines = []
                for path in trace(thin(here), spur):
                    p = np.array(path, float)
                    closed = path[0] == path[-1]
                    if len(p) > 12:
                        p = gaussian_filter1d(p, 6, axis=0, mode="wrap" if closed else "nearest")
                        if closed:
                            p[-1] = p[0]
                    lines.append(p)
            for p in lines:
                p = np.column_stack([(p[:, 0] - wide / 2) * scale, (size * 1.05 - p[:, 1]) * scale])
                tubes.append(simple(p, slack).tolist())
        letters.append({"letter": letter, "tubes": tubes})
    return letters


def word(text, font, high, x, y, slack=0.003, spur=22): return [t for q in centred(neon(text, font, high, slack, spur), x, y) for t in q["tubes"]]
def plate(text, font, high, x, y, paint, depth=0.1): return {"text": text, "font": font, "high": high, "at": [round(x, 4), round(y, 4)], "paint": paint, "depth": depth}
def ring(x, y, r, n=32, a=0, b=360): return [(x + r * math.cos(math.radians(a + (b - a) * i / n)), y + r * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]


def burst(x, y, near, far, rays=16, tint=WHITE, thick=0.012, running=True):
    """A starburst whose long and short rays take turns."""
    made = []
    for i in range(rays):
        a = math.tau * i / rays + math.pi / 2
        out = near + (far - near) * (1 if i % 4 == 0 else .68 if i % 2 == 0 else .42)
        made.append((i % 4 if running else -1, [(x + math.cos(a) * near, y + math.sin(a) * near), (x + math.cos(a) * out, y + math.sin(a) * out)]))
    return [tube(tint, thick, [p for s, p in made if s == step], step=step) for step in sorted({s for s, _ in made})]


def tail(points, spread, tints, thick, parts=8):
    """Three lines that sweep from the end of a comet's tail to its head, narrowing. They light in steps."""
    p = np.array(points, float)
    t = np.linspace(0, 1, 33)[:, None]
    curve = (1 - t) ** 2 * p[0] + 2 * (1 - t) * t * p[1] + t ** 2 * p[2]
    along = np.gradient(curve, axis=0)
    along /= np.hypot(*along.T)[:, None]
    across = np.column_stack([-along[:, 1], along[:, 0]])
    made = []
    for k, tint in zip((-1, 0, 1), tints):
        line = curve + across * k * spread * (1 - 0.72 * t)
        first = 0 if k == 0 else 4 # The middle line is the longest.
        for part in range(parts):
            a = first + round((32 - first) * part / parts)
            b = first + round((32 - first) * (part + 1) / parts)
            made.append((tint, part % STEPS, line[a:b + 1]))
    return [tube(tint, thick, [q for u, s, q in made if u == tint and s == step], step=step) for tint in dict.fromkeys(tints) for step in range(STEPS)]


def signs():
    made = {}
    # Along the roof: 8.4 m of script on red letters, underlined by a comet.
    made["roof"] = {"size": [9.4, 3.3], "plates": [plate("Comet Diner", "script", 1.72, 0, 1.85, "#a81420 r0.3", 0.16)],
        "tubes": [tube("#ffe2d0", 0.03, word("Comet Diner", "script", 1.72, 0, 1.85, slack=0.005, spur=36), 0.035)]
            + tail([(-4.3, 0.12), (0, 0.62), (3.75, 0.42)], 0.17, [PINK, TURQUOISE, PINK], 0.022) + burst(4.1, 0.46, 0.09, 0.52, tint=BUTTER, thick=0.02)}
    # Down the blade on the tower
    letters = [(c, 4.35 - 0.86 * i) for i, c in enumerate("COMET")]
    made["blade"] = {"size": [1.5, 5.4], "plates": [plate(c, "round", 0.92, 0, y, "#f1e7d0 r0.4", 0.08) for c, y in letters],
        "tubes": [tube(RED, 0.024, [t for c, y in letters for t in word(c, "round", 0.92, 0, y, slack=0.004, spur=30)], 0.02)]
            + burst(0, 5.02, 0.06, 0.36, tint=BUTTER, thick=0.014)
            + [tube(TURQUOISE, 0.016, [[(-0.56, 0.42), (-0.56, 4.62), (0.56, 4.62), (0.56, 0.42), (0.44, 0.24), (-0.44, 0.24), (-0.56, 0.42)]])]}
    # The big comet on the side toward the lot
    made["comet"] = {"size": [4.2, 4.0], "plates": [], "tubes": tail([(-1.95, 0.25), (-0.5, 2.55), (0.95, 2.75)], 0.42, [PINK, WHITE, BLUE], 0.026)
        + burst(1.2, 2.8, 0.14, 0.86, tint=BUTTER, thick=0.022) + [tube(RED, 0.022, [ring(1.2, 2.8, 0.13, 20)])]}
    # Bent along the edge of the tower's arrow. The bulbs in it are made in the game.
    made["arrow"] = {"size": [7.0, 2.1], "plates": [], "tubes": [tube(RED, 0.018, [ARROW + ARROW[:1]])]}
    made["eat"] = {"size": [3.2, 1.6], "plates": [plate("EAT", "round", 1.35, 0, 0.8, "#a81420 r0.3", 0.1)], "tubes": [tube(WHITE, 0.024, word("EAT", "round", 1.35, 0, 0.8, slack=0.004, spur=40), 0.02)]}
    made["open"] = {"size": [1.2, 0.6], "plates": [], "tubes": [tube(RED, 0.011, word("OPEN", "round", 0.23, 0, 0.25, slack=0.001, spur=40)), tube(BLUE, 0.008, [oval(0, 0.25, 0.5, 0.2)])]}
    made["air"] = {"size": [2.3, 0.9], "plates": [], "tubes": [tube(BLUE, 0.012, word("Air Conditioned", "script", 0.31, 0, 0.42, slack=0.0015)),
        tube(WHITE, 0.007, [q for x in (-0.95, -0.62, 0.62, 0.95) for q in flake(x, 0.78 if abs(x) < 0.8 else 0.7, 0.08)] + [q for x in (-0.3, 0, 0.3) for q in flake(x, 0.1, 0.06)])]}
    made["music"] = {"size": [2.6, 0.9], "plates": [], "tubes": [tube(PINK, 0.014, word("Music", "script", 0.62, 0, 0.45, slack=0.002))] + [tube(BUTTER, 0.011, note(x, 0.3)) for x in (-1.0, 1.0)]}
    made["pie"] = {"size": [0.9, 0.4], "plates": [], "tubes": [tube(PINK, 0.008, word("Pie", "script", 0.3, 0, 0.2, slack=0.001))]}
    made["clock"] = {"size": [1.1, 1.1], "plates": [], "tubes": [tube(PINK, 0.012, [ring(0, 0.55, 0.43, 48)]), tube(TURQUOISE, 0.009, [ring(0, 0.55, 0.385, 48)])]}
    return made


ARROW = [(-2.35, 1.72), (-1.95, 1.72)] + [(-1.38 - 0.57 * math.cos(a), 1.2 - 0.57 * math.sin(a)) for a in (math.pi / 2 * i / 6 for i in range(7))] + [
    (2.35, 0.63), (2.2, 0.98), (3.3, 0.42), (2.2, -0.14), (2.35, 0.21)] + [(-1.38 - 0.97 * math.cos(a), 1.2 - 0.99 * math.sin(a)) for a in (math.pi / 2 * i / 6 for i in range(6, -1, -1))] # It swoops down and off toward the diner.
def oval(x, y, w, h, n=36): return [(x + w * math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)), y + h * math.copysign(abs(math.sin(a)) ** 0.7, math.sin(a))) for a in (math.tau * i / n for i in range(n + 1))]
def flake(x, y, r): return [[(x - r * math.cos(a), y - r * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))] for a in (math.pi * i / 3 + math.pi / 6 for i in range(3))]
def note(x, y): return [[(x + 0.07 * math.cos(math.tau * i / 14), y + 0.05 * math.sin(math.tau * i / 14)) for i in range(15)], [(x + 0.07, y), (x + 0.07, y + 0.4), (x + 0.2, y + 0.26), (x + 0.17, y + 0.16)]]


def glow(name, size, tubes, plates):
    """A blurred picture of the tubes in their colors, for the light they throw behind them."""
    across = 256
    dots = across / size[0]
    high = max(8, round(size[1] * dots / 4) * 4)
    light = np.zeros((high, across, 3))
    for tint in {t["tint"] for t in tubes}:
        big = Image.new("L", (across * 2, high * 2))
        draw = ImageDraw.Draw(big)
        for t in tubes:
            if t["tint"] == tint:
                for path in t["paths"]:
                    draw.line([((x + size[0] / 2) * dots * 2, (size[1] - y) * dots * 2) for x, y in path], fill=255, width=4)
        near = np.array(big.filter(ImageFilter.GaussianBlur(9)).resize((across, high)), float) / 120
        far = np.array(big.filter(ImageFilter.GaussianBlur(30)).resize((across, high)), float) / 55
        color = np.array([int(tint[k:k + 2], 16) for k in (1, 3, 5)]) / 255
        light += (near * 0.5 + far * 0.4)[:, :, None] * color
    # It must be dark at the edges, or its rectangle would show.
    x = np.minimum(np.arange(across), np.arange(across)[::-1]) / 26
    y = np.minimum(np.arange(high), np.arange(high)[::-1]) / max(6, min(26, high / 5))
    light *= (np.clip(x, 0, 1)[None, :] * np.clip(y, 0, 1)[:, None])[:, :, None]
    Image.fromarray(np.uint8(np.clip(light, 0, 1) * 255)).save(OUT / f"glow_{name}.png", optimize=True)


# ---------------------------------------------------------------- Painted signs

TEAL, CREAM, CHERRY, INK, GOLD = "#2f9f98", "#f4ead2", "#b81f2b", "#1b1d22", "#f0c050"


def face(name, size): return ImageFont.truetype(str(ROOT / "art/fonts" / f"{name}.ttf"), size)


class Plate:
    """A sign being painted, at twice its size."""
    def __init__(self, w, h, paper):
        self.w, self.h = w, h
        self.image = Image.new("RGB", (w * 2, h * 2), paper)
        self.draw = ImageDraw.Draw(self.image)

    def text(self, x, y, words, font, size, ink, anchor="mm", wide=None):
        type_ = face(font, round(size * 2))
        while wide and self.draw.textlength(words, font=type_) > wide * 2 and size > 6:
            size -= 1
            type_ = face(font, round(size * 2))
        self.draw.text((x * 2, y * 2), words, font=type_, fill=ink, anchor=anchor)
        return self.draw.textlength(words, font=type_) / 2

    def box(self, x, y, w, h, ink, radius=0, line=0):
        self.draw.rounded_rectangle((x * 2, y * 2, (x + w) * 2, (y + h) * 2), radius * 2, fill=None if line else ink, outline=ink if line else None, width=line * 2)

    def line(self, points, ink, width): self.draw.line([(x * 2, y * 2) for x, y in points], fill=ink, width=round(width * 2), joint="curve")
    def shape(self, points, ink): self.draw.polygon([(x * 2, y * 2) for x, y in points], fill=ink)
    def disc(self, x, y, r, ink): self.draw.ellipse(((x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2), fill=ink)

    def star(self, x, y, r, ink, points=8):
        self.shape([(x + math.sin(math.pi * i / points) * far, y - math.cos(math.pi * i / points) * far) for i in range(points * 2) for far in [r * (0.24 if i % 2 else 1 if i % 4 == 0 else 0.6)]], ink)

    def comet(self, x, y, r, ink, stripes):
        for i, stripe in enumerate(stripes):
            self.line([(x - r * (6.4 - abs(i - 1) * 1.2), y + (i - 1) * r * 0.62 + r * 0.5), (x - r * 0.5, y + (i - 1) * r * 0.34)], stripe, r * 0.2)
        self.star(x, y, r, ink)


def money(cents): return f"{cents}¢" if cents < 100 else f"${cents // 100}.{cents % 100:02d}"


def menu(title, rows, items, tone):
    """A panel over the back bar, lit from behind."""
    p = Plate(660, 440, CREAM)
    p.box(0, 0, 660, 92, tone)
    p.comet(604, 48, 22, GOLD, [CREAM, CREAM, CREAM])
    p.text(26, 47, title, "script", 60, CREAM, "lm")
    step = 330 / len(rows)
    for i, row in enumerate(rows):
        y = 92 + step * (i + 0.5) + 4
        name, cents = (items[row]["title"], items[row]["price"]) if isinstance(row, str) else row
        wide = p.text(30, y, name, "bold", min(33, step * 0.66), INK, "lm", 470)
        price = p.text(630, y, money(cents), "bold", min(35, step * 0.7), CHERRY, "rm")
        for x in range(round(30 + wide + 14), round(630 - price - 10), 12):
            p.disc(x, y + 8, 1.6, "#a89c80")
    return p


def painted():
    items = json.loads((ROOT / "data/diner/menu.json").read_text())["items"]
    made = {
        "menu_grill": menu("From the grill", ["hamburger", "cheeseburger", "garden_burger", "comet_burger", "grilled_cheese", "eggs_on_toast", "pancakes", "hot_dog"], items, CHERRY),
        "menu_fountain": menu("At the fountain", ["cola", "cherry_cola", "root_beer_float", "chocolate_shake", "strawberry_shake", "vanilla_shake", "sundae", "banana_split"], items, TEAL),
        "menu_sides": menu("And also", ["fries", "onion_rings", "coffee", "doughnut", "cherry_pie", "apple_pie", "lemon_pie"], items, CHERRY),
    }
    assert {"hamburger", "cola", "lemon_pie"} <= set(items)
    p = made["rules"] = Plate(420, 560, CREAM)
    p.box(12, 12, 396, 536, TEAL, 14, 5)
    p.text(210, 62, "House Rules", "script", 62, CHERRY)
    for i, words in enumerate(["Wipe your feet.", "Say please.", "One jukebox, one song at a time.", "No feet on the stools.", "Horns are for ordering.", "Leave the stars on.", "Whoever is hungry, eats."]):
        p.disc(46, 130 + i * 52, 13, TEAL)
        p.text(46, 130 + i * 52, str(i + 1), "bold", 19, CREAM)
        p.text(72, 130 + i * 52, words, "sign", 27, INK, "lm", 316)
    p.line([(60, 488), (360, 488)], TEAL, 2)
    p.text(210, 516, "M. Tarrant, Prop.", "script", 32, INK)
    p = made["no_dancing"] = Plate(620, 200, CHERRY)
    p.box(9, 9, 602, 182, CREAM, 12, 4)
    p.text(310, 66, "NO DANCING", "bold", 78, CREAM, wide=560)
    p.text(310, 142, "in the aisles", "script", 66, GOLD)
    p = made["clock"] = Plate(400, 400, CREAM)
    p.disc(200, 200, 199, CREAM)
    for i in range(60):
        a = math.tau * i / 60
        near = 172 if i % 5 else 162
        p.line([(200 + math.sin(a) * near, 200 - math.cos(a) * near), (200 + math.sin(a) * 186, 200 - math.cos(a) * 186)], INK if i % 5 else CHERRY, 2 if i % 5 else 6)
        if i % 5 == 0:
            p.text(200 + math.sin(a) * 134, 200 - math.cos(a) * 134, str(i // 5 or 12), "round", 44, INK)
    p.comet(228, 128, 11, CHERRY, [TEAL, TEAL, TEAL])
    p.text(200, 262, "Comet", "script", 44, TEAL)
    p = made["speaker"] = Plate(560, 320, "#e8dcba")
    p.box(0, 0, 560, 74, CHERRY)
    p.text(280, 38, "PLEASE", "bold", 58, CREAM)
    p.text(280, 126, "REPLACE SPEAKER", "bold", 56, INK, wide=520)
    p.text(280, 190, "on its post before you drive away", "sign", 32, INK, wide=510)
    p.text(280, 258, "It is no good to you at home", "script", 42, CHERRY, wide=510)
    p = made["exit"] = Plate(420, 200, TEAL)
    p.box(8, 8, 404, 184, CREAM, 10, 4)
    p.text(148, 100, "EXIT", "bold", 104, CREAM)
    p.shape([(268, 84), (338, 84), (338, 56), (394, 100), (338, 144), (338, 116), (268, 116)], GOLD)
    p = made["lights"] = Plate(420, 260, "#e8dcba")
    p.text(210, 58, "PARKING LIGHTS", "bold", 50, CHERRY, wide=390)
    p.text(210, 118, "only, please", "script", 48, INK)
    p.text(210, 196, "5 MILES AN HOUR", "bold", 40, INK, wide=390)
    p = made["rest_room"] = Plate(300, 120, TEAL)
    p.box(6, 6, 288, 108, CREAM, 8, 3)
    p.text(150, 61, "Rest Room", "script", 54, CREAM)
    p = made["combs"] = Plate(300, 400, "#e88fa8")
    p.text(150, 52, "Look Sharp!", "script", 54, CREAM)
    p.box(26, 96, 248, 190, CREAM, 12)
    for i, tone in enumerate((INK, CHERRY, TEAL)):
        y = 128 + i * 54
        p.box(48, y - 14, 204, 13, tone, 5)
        for x in range(54, 248, 6):
            p.line([(x, y - 4), (x, y + 18)], tone, 2.4)
    p.text(150, 322, "POCKET COMBS", "bold", 34, INK, wide=260)
    p.text(150, 366, "One dime", "bold", 36, CHERRY)
    p = made["weight"] = Plate(320, 320, CREAM)
    p.disc(160, 160, 159, CREAM)
    for i in range(61):
        a = math.radians(-140 + 280 * i / 60)
        p.line([(160 + math.sin(a) * (132 if i % 5 else 122), 160 - math.cos(a) * (132 if i % 5 else 122)), (160 + math.sin(a) * 146, 160 - math.cos(a) * 146)], INK, 1.6 if i % 5 else 3.4)
        if i % 10 == 0:
            p.text(160 + math.sin(a) * 100, 160 - math.cos(a) * 100, str(i * 5), "bold", 22, INK)
    p.text(160, 262, "Honest weight", "script", 30, CHERRY)
    p = made["banner"] = Plate(1400, 250, "#8f1826")
    p.box(12, 12, 1376, 226, GOLD, 4, 5)
    p.text(700, 84, "HOMECOMING", "bold", 122, CREAM, wide=960)
    p.text(700, 178, "Saturday, October 5     Go Cats!", "script", 64, GOLD, wide=1100)
    for x in (110, 1290):
        p.star(x, 125, 76, GOLD)
    p = made["take_out"] = Plate(420, 260, CREAM)
    p.box(0, 0, 420, 14, CHERRY), p.box(0, 246, 420, 14, CHERRY)
    p.text(210, 66, "ORDERS TO GO", "bold", 50, CHERRY, wide=390)
    p.text(210, 130, "Honk once, we come running", "sign", 30, INK, wide=390)
    p.text(210, 198, "Honk twice, we come skating", "script", 36, TEAL, wide=396)
    p = made["wash"] = Plate(360, 140, CREAM)
    p.box(5, 5, 350, 130, TEAL, 8, 3)
    p.text(180, 46, "EMPLOYEES", "bold", 38, CHERRY)
    p.text(180, 94, "wash hands. So does everyone.", "sign", 24, INK, wide=330)
    return made


SIZE = 2048
GAP = 8


def pack(plates):
    """Rows, the tallest first."""
    sheet, places = Image.new("RGB", (SIZE, SIZE), "#777777"), {}
    x = y = row = 0
    for name in sorted(plates, key=lambda n: (-plates[n].h, n)):
        p = plates[name]
        if x + p.w + GAP > SIZE:
            x, y, row = 0, y + row, 0
        one = p.image.resize((p.w, p.h), Image.LANCZOS)
        sheet.paste(one.resize((p.w + GAP, p.h + GAP)), (x, y))
        sheet.paste(one, (x + GAP // 2, y + GAP // 2))
        places[name] = [x + GAP // 2, y + GAP // 2, p.w, p.h]
        x, row = x + p.w + GAP, max(row, p.h + GAP)
    assert y + row <= SIZE, (y, row)
    high = 1024 if y + row <= 1024 else SIZE
    sheet.crop((0, 0, SIZE, high)).save(OUT / "signs.webp", quality=92, method=6)
    lines = ",\n".join(f'  "{n}": {json.dumps(places[n])}' for n in plates)
    (ROOT / "data/diner/signs_plates.json").write_text(f'{{\n "size": [{SIZE}, {high}],\n "places": {{\n{lines}\n }}\n}}\n')


# ---------------------------------------------------------------- Patterns

def tin():
    """The dents of a pressed tin ceiling, as a normal map that repeats."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    u, v = np.abs(x - 0.5) * 2, np.abs(y - 0.5) * 2
    edge = np.maximum(u, v)
    far = np.hypot(x - 0.5, y - 0.5) * 2
    turn = np.arctan2(y - 0.5, x - 0.5)
    high = 0.5 * np.exp(-((edge - 0.9) / 0.03) ** 2) + 0.35 * np.exp(-((edge - 0.78) / 0.02) ** 2)
    high += np.exp(-((far - 0.56) / 0.04) ** 2) * 0.5
    high += np.clip(1 - far / 0.46, 0, 1) ** 0.6 * (0.55 + 0.45 * np.cos(turn * 8)) * 0.9 # A daisy
    high += np.exp(-(far / 0.09) ** 2) * 0.7
    corner = np.hypot(1 - u, 1 - v)
    high += np.exp(-((corner - 0.34) / 0.05) ** 2) * 0.35 * (edge < 0.76)
    slope = 26.0
    dx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * slope / 2
    dy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * slope / 2
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    Image.fromarray(np.uint8(normal * 127.5 + 127.5)).resize((256, 256), Image.LANCZOS).save(OUT / "tin_normal.png", optimize=True)


def tiles():
    """Pink wall tiles with darker joints, and a floor of small pink and black ones."""
    rng = np.random.default_rng(57)
    n, count = 512, 8
    cell = n // count
    wall, floor = Image.new("RGB", (n, n), "#c9b8b4"), Image.new("RGB", (n, n), "#b9aeb0")
    for i in range(count):
        for j in range(count):
            shade = 1 + rng.uniform(-0.035, 0.035)
            tone = tuple(int(min(255, c * shade)) for c in (232, 152, 172))
            ImageDraw.Draw(wall).rounded_rectangle((i * cell + 2, j * cell + 2, (i + 1) * cell - 3, (j + 1) * cell - 3), 4, fill=tone)
            dark = (i + j) % 2 == 0
            tone = tuple(int(c * shade) for c in ((30, 28, 32) if dark else (226, 158, 174)))
            ImageDraw.Draw(floor).rectangle((i * cell + 2, j * cell + 2, (i + 1) * cell - 2, (j + 1) * cell - 2), fill=tone)
    wall.save(OUT / "tile_pink.png", optimize=True)
    floor.save(OUT / "tile_floor.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = signs()
    lines = []
    for name, sign in made.items():
        glow(name, sign["size"], sign["tubes"], sign["plates"])
        tubes = ",\n".join("    " + json.dumps(t, separators=(",", ":")) for t in sign["tubes"])
        lines.append(f'  "{name}": {{"size": {json.dumps(sign["size"])}, "plates": {json.dumps(sign["plates"])}, "tubes": [\n{tubes}\n  ]}}')
        print(name, "points:", sum(len(q) for t in sign["tubes"] for q in t["paths"]))
    (ROOT / "data/diner/signs_neon.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
    pack(painted())
    tin()
    tiles()
