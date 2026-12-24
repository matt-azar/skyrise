#!/usr/bin/env python3
"""Draws the printed things of the secret lab's hangar: console faces, dials, boards, the plotting map
and the warning stripes.

  tools/assets/lab_hangar.py        (needs Pillow and numpy)

It writes four sheets to art/textures/lab_hangar/ and says where each picture is on them in
data/secret_lab/hangar_sheets.json, which game/props/secret_lab/hangar_kit.gd reads. The streets on
the map are New York's, from data/city/streets.json. Then run tools/assets/compress.py on the folder.
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_hangar"
IVORY, SAND, INK, MAGENTA, YELLOW = "#e4dfcd", "#b7a27c", "#1c1a17", "#a81f6b", "#e0b01c"
PALE, PAPER, GREENBAND = "#efe9d6", "#e6dfc9", "#4d7a52"
PER_METER = 1600 # For the consoles
dice = random.Random(51)
where = {}


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


class Sheet:
    """Pictures drawn at twice their size and placed left to right, top to bottom."""
    def __init__(self, name, size=2048):
        self.name, self.size, self.image = name, size, Image.new("RGB", (size, size), IVORY)
        self.x = self.y = self.row = 0; self.waiting = []

    def add(self, name, picture, shrink=2): self.waiting.append((name, picture, shrink))

    def save(self):
        for name, picture, shrink in sorted(self.waiting, key=lambda one: -one[1].height / one[2]):
            self.place(name, picture.width // shrink, picture.height // shrink, picture)
        self.image.save(OUT / f"{self.name}.png"); print(self.name, "filled to", self.y + self.row)

    def place(self, name, w, h, picture):
        if self.x + w > self.size: self.x, self.y, self.row = 0, self.y + self.row, 0
        assert self.x + w <= self.size and self.y + h <= self.size, f"{name} does not fit on {self.name}: {self.x + w}, {self.y + h}"
        self.image.paste(picture.convert("RGB").resize((w, h), Image.LANCZOS), (self.x, self.y))
        inset = 1.0
        where[name] = [self.name, *[round(v / self.size, 6) for v in (self.x + inset, self.y + inset, w - 2 * inset, h - 2 * inset)]]
        self.x += w; self.row = max(self.row, h)


def worn(image, amount=5, blotch=7, seed=3):
    """Uneven paint and fine grain."""
    r = np.random.default_rng(seed)
    a = np.asarray(image).astype(float)
    h, w = a.shape[:2]
    soft = Image.fromarray((r.random((h // 90 + 2, w // 90 + 2)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
    a += ((np.asarray(soft).astype(float) / 255 - .5) * blotch)[..., None] + (r.random((h, w)) - .5)[..., None] * amount
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


BIG = 1.55 # Panels' lettering, to be read from a step away


def note(d, at, words, size, *a, **k): text(d, at, words, size * BIG, *a, **k)


def text(d, at, words, size, color=INK, face="sign", anchor="mm", **k): d.text(at, words, font=font(face, size), fill=color, anchor=anchor, **k)


def polar(c, r, degrees): return c[0] + r * math.sin(math.radians(degrees)), c[1] - r * math.cos(math.radians(degrees))


def dial(d, c, r, low, high, steps, title, unit="", band=None, sweep=(-60, 60), small=4, face=PALE, shown=None, drop=.35):
    """A round meter. Needles turn about its middle, moved down by `drop` of its radius."""
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill="#17171a")
    d.ellipse([c[0] - r * .94, c[1] - r * .94, c[0] + r * .94, c[1] + r * .94], fill=face)
    hub, long = (c[0], c[1] + r * drop), r * (.98 if drop else .8)
    turn = lambda f: sweep[0] + (sweep[1] - sweep[0]) * f
    if band:
        for start, end, color in band:
            n = 24
            pts = [polar(hub, long * .98, turn(start + (end - start) * i / n)) for i in range(n + 1)] + [polar(hub, long * .88, turn(end - (end - start) * i / n)) for i in range(n + 1)]
            d.polygon(pts, fill=color)
    n = 24
    d.line([polar(hub, long * .88, turn(i / n)) for i in range(n + 1)], fill=INK, width=max(2, int(r * .012)))
    for i in range(steps * small + 1):
        f, big = i / (steps * small), i % small == 0
        d.line([polar(hub, long * .88, turn(f)), polar(hub, long * (.98 if big else .93), turn(f))], fill=INK, width=max(2, int(r * (.022 if big else .012))))
        if big:
            value = low + (high - low) * f
            text(d, polar(hub, long * .76, turn(f)), shown[i // small] if shown else f"{value:g}", r * .13, face="sign")
    text(d, (c[0], c[1] - r * (.02 if drop else -.3)), title, r * .125, face="sign")
    if unit: text(d, (c[0], c[1] + r * (.14 if drop else .45)), unit, r * .1, face="sign_light")
    d.ellipse([hub[0] - r * .1, hub[1] - r * .1, hub[0] + r * .1, hub[1] + r * .1], fill="#17171a")


def screws(d, w, h, inset=22):
    for x in (inset, w - inset):
        for y in (inset, h - inset):
            d.ellipse([x - 9, y - 9, x + 9, y + 9], fill="#8f8b7d", outline="#5a564c", width=2)
            a = dice.uniform(0, 3.1)
            d.line([x - 8 * math.cos(a), y - 8 * math.sin(a), x + 8 * math.cos(a), y + 8 * math.sin(a)], fill="#3b3831", width=3)


def plate(d, at, words, size, dark=True, pad=.5):
    """An engraved label."""
    f = font("sign", size)
    w = f.getlength(words)
    box = [at[0] - w / 2 - size * pad, at[1] - size * .72, at[0] + w / 2 + size * pad, at[1] + size * .72]
    d.rounded_rectangle(box, size * .2, fill="#1b1a18" if dark else PALE, outline=None if dark else "#7b7667", width=2)
    text(d, at, words, size, PALE if dark else INK)


def panel(wide, high, color, seed):
    w, h = int(wide * PER_METER) * 2, int(high * PER_METER) * 2
    image = worn(Image.new("RGB", (w, h), color), 5, 8, seed)
    d = ImageDraw.Draw(image)
    d.rectangle([3, 3, w - 4, h - 4], outline="#8a8372", width=4)
    screws(d, w, h)
    m = lambda x, y: (w / 2 + x * PER_METER * 2, y * PER_METER * 2) # Meters from the top middle
    return image, d, m


M = PER_METER * 2


def knob_marks(d, c, r, sweep, n, numbers=True):
    for i in range(n + 1):
        a = -sweep + 2 * sweep * i / n
        d.line([polar(c, r * 1.12, a), polar(c, r * 1.3, a)], fill=INK, width=5)
        if numbers: note(d, polar(c, r * 1.55, a), str(i), 26)


def consoles():
    a, b = Sheet("consoles_a"), Sheet("consoles_b")
    wide, slope, fascia = 1.28, .32, .2
    band = [(.6, .72, GREENBAND), (.86, 1, MAGENTA)]

    # 1. Power
    image, d, m = panel(wide, fascia, SAND, 1)
    dial(d, m(-.46, .1), .08 * M, 0, 300, 3, "BATTERY", "VOLTS")
    dial(d, m(0, .1), .085 * M, 0, 10, 5, "BUS", "KILOVOLTS", band)
    dial(d, m(.46, .1), .08 * M, 0, 800, 4, "LOAD", "AMPERES")
    for x, words in ((-.27, "BATTERY"), (.23, "BUS"), (.31, "READY")): note(d, m(x, .145), words, 22)
    a.add("power_fascia", image)
    image, d, m = panel(wide, slope, IVORY, 2)
    plate(d, m(-.0, .025), "1   POWER", 60)
    note(d, m(-.42, .045), "MAIN BREAKER", 30); note(d, m(-.545, .11), "ON", 30); note(d, m(-.545, .245), "OFF", 30)
    note(d, m(.12, .055), "EXCITER", 34)
    knob_marks(d, m(.12, .175), .062 * M, 130, 10)
    d.rounded_rectangle([*m(.33, .09), *m(.6, .27)], 14, fill=PALE, outline="#7b7667", width=3)
    for i, line in enumerate(("CLOSE THE BREAKER.", "RAISE THE EXCITER UNTIL", "THE BUS STANDS IN THE", "GREEN. DO NOT RUSH IT.", "IT KNOWS.")): note(d, (m(.345, 0)[0], m(0, .11 + i * .033)[1]), line, 27, "#25356b" if i == 4 else INK, "hand" if i == 4 else "sign_light", "lm")
    a.add("power_desk", image)

    # 2. Coils
    image, d, m = panel(wide, fascia, SAND, 3)
    c = m(-.34, .1)
    d.rounded_rectangle([*m(-.46, .008), *m(-.22, .192)], 12, fill="#20211f")
    d.ellipse([c[0] - .06 * M, c[1] - .06 * M, c[0] + .06 * M, c[1] + .06 * M], outline=PALE, width=6)
    for k in range(4):
        d.line([polar(c, .052 * M, k * 45), polar(c, .052 * M, k * 45 + 180)], fill="#77725f", width=3)
    d.ellipse([c[0] - .018 * M, c[1] - .018 * M, c[0] + .018 * M, c[1] + .018 * M], fill="#20211f", outline=PALE, width=4)
    for k in range(8): note(d, polar(c, .08 * M, k * 45), str(k + 1), 28, PALE)
    dial(d, m(.02, .1), .085 * M, -100, 100, 4, "BALANCE", "PER CENT", [(.42, .58, GREENBAND)])
    dial(d, m(.4, .1), .08 * M, 0, 8, 4, "RING CURRENT", "KILOAMPERES")
    a.add("coils_fascia", image)
    image, d, m = panel(wide, slope, IVORY, 4)
    plate(d, m(0, .025), "2   COILS", 60)
    for k in range(8):
        x = -.49 + k * .14
        plate(d, m(x, .085), str(k + 1), 56, k % 2 == 0)
        note(d, m(x, .125), "IN", 24); note(d, m(x, .235), "OUT", 24)
        d.rectangle([*m(x - .024, .14), *m(x + .024, .222)], fill="#c9c3ae", outline="#7b7667", width=3)
    note(d, m(0, .285), "CUT IN OPPOSITE PAIRS:   1 WITH 5     2 WITH 6     3 WITH 7     4 WITH 8", 34, MAGENTA)
    a.add("coils_desk", image)

    # 3. Tuning
    image, d, m = panel(wide, fascia, SAND, 5)
    dial(d, m(-.44, .1), .08 * M, -5, 5, 5, "OFF PITCH", "CYCLES", [(.46, .54, GREENBAND)])
    d.rounded_rectangle([*m(-.16, .006), *m(.16, .194)], 20, fill="#1d1e1f")
    note(d, m(.44, .03), "STANDS STILL", 26); note(d, m(.44, .17), "WHEN IN TUNE", 26)
    b.add("tuning_fascia", image)
    image, d, m = panel(wide, slope, IVORY, 6)
    plate(d, m(0, .025), "3   TUNING", 60)
    note(d, m(-.3, .06), "PITCH", 34); note(d, m(.1, .06), "PHASE", 34)
    knob_marks(d, m(-.3, .18), .062 * M, 130, 10); knob_marks(d, m(.1, .18), .05 * M, 130, 10)
    d.rounded_rectangle([*m(.31, .09), *m(.6, .27)], 14, fill=PALE, outline="#7b7667", width=3)
    for i, line in enumerate(("BRING OUR NOTE TO THE", "ARTICLE'S NOTE. LISTEN", "FOR THE BEAT TO SLOW", "DOWN AND STOP.", "It does not mind waiting.")): note(d, (m(.325, 0)[0], m(0, .11 + i * .033)[1]), line, 27 if i < 4 else 34, "#25356b" if i == 4 else INK, "hand" if i == 4 else "sign_light", "lm")
    b.add("tuning_desk", image)

    # 4. Field
    image, d, m = panel(wide, fascia, SAND, 7)
    dial(d, m(0, .1), .09 * M, 0, 100, 5, "LIFT", "PER CENT", [(.9, 1, MAGENTA)])
    for x, words in ((-.5, "POWER"), (-.38, "COILS"), (-.26, "TUNED")): note(d, m(x, .145), words, 24)
    note(d, m(.42, .03), "FIELD ON", 28)
    b.add("field_fascia", image)
    image, d, m = panel(wide, slope, IVORY, 8)
    plate(d, m(0, .025), "4   FIELD", 60)
    d.rounded_rectangle([*m(-.32, .065), *m(.12, .3)], 14, fill=PALE, outline="#7b7667", width=3)
    d.rectangle([*m(-.13, .08), *m(-.07, .285)], fill="#1a1a1a")
    for k, words in enumerate(("FULL", "TOOL CHESTS", "TOOLS", "HATS", "OFF")):
        y = .09 + k * .046
        d.line([*m(-.062, y), *m(-.035, y)], fill=INK, width=5); note(d, (m(-.028, 0)[0], m(0, y)[1]), words, 28, anchor="lm")
    for k in range(17):
        y = .09 + k * .0115
        d.line([*m(-.138, y), *m(-.15 if k % 4 else -.165, y)], fill=INK, width=4)
    note(d, m(-.235, .18), "RAISE\nSLOWLY", 32, MAGENTA, align="center")
    note(d, m(.4, .075), "QUENCH", 38, MAGENTA); note(d, m(.4, .295), "PUTS EVERYTHING DOWN", 25)
    b.add("field_desk", image)

    # Bay doors, on their own pedestal
    image, d, m = panel(.42, .4, IVORY, 9)
    plate(d, m(0, .03), "BAY DOORS", 56)
    for x, words in ((-.13, "OPEN"), (0, "STOP"), (.13, "SHUT")): note(d, m(x, .27), words, 30)
    d.rounded_rectangle([*m(-.17, .06), *m(.17, .15)], 10, fill="#20211f")
    for x, words in ((-.115, "SHUT"), (0, "MOVING"), (.115, "OPEN")): note(d, m(x, .13), words, 24, PALE)
    note(d, m(0, .335), "THIS IS THE FIFTY-FIRST FLOOR.", 24, MAGENTA); note(d, m(0, .365), "PLEASE THINK FIRST.", 24, MAGENTA)
    plate_image = image
    # Two rack faces
    for n, title in enumerate(("RECTIFIER", "RELAYS")):
        image, d, m = panel(.52, .2, SAND, 10 + n)
        if n == 0:
            for x, t, u, top in ((-.16, "ANODE", "AMPERES", 600), (0, "GRID", "VOLTS", 90), (.16, "OIL", "DEGREES F", 210)): dial(d, m(x, .1), .068 * M, 0, top, 3, t, u)
        else:
            for k in range(10):
                x = -.21 + k % 5 * .105; y = .06 + k // 5 * .08
                d.rounded_rectangle([*m(x - .042, y - .028), *m(x + .042, y + .028)], 8, fill="#2a2b2a"); note(d, m(x, y + .015), f"K-{k + 1}", 26, PALE)
        b.add(f"rack_{n}", image)
    a.save(); b.save()
    return plate_image


def things(door_plate):
    s = Sheet("things")
    s.add("door_plate", door_plate, 3)
    # The plotting map: the streets round the tower, 6 km across
    image = worn(Image.new("RGB", (1840, 1400), "#ced4c4"), 4, 8, 20)
    d = ImageDraw.Draw(image)
    scale = 1840 / 60000 # Pixels for each decimeter
    at = lambda p: (920 + p[0] * scale, 700 + p[1] * scale)
    for k in range(-4, 5):
        d.line([920 + k * 230, 0, 920 + k * 230, 1400], fill="#b9c4bd", width=2); d.line([0, 700 + k * 230, 1840, 700 + k * 230], fill="#b9c4bd", width=2)
    for street in json.loads((ROOT / "data/city/streets.json").read_text())["streets"]:
        flat = street[2]
        pts = [at(flat[i:i + 2]) for i in range(0, len(flat), 2)]
        if len(pts) > 1: d.line(pts, fill="#566863", width=6 if "AVE" in street[0] or "BROADWAY" in street[0] else 3)
    for r in (230, 460, 690): d.ellipse([920 - r, 700 - r, 920 + r, 700 + r], outline="#8c4a63", width=3)
    d.ellipse([908, 688, 932, 712], outline=INK, width=5)
    text(d, (948, 676), "HERE", 32, INK, "typed", "lm")
    d.rectangle([40, 40, 700, 200], fill=PALE, outline=INK, width=3)
    text(d, (64, 82), "PLOT 1. RECORDER, ARTICLE", 36, INK, "typed", "lm"); text(d, (64, 128), "ONE RING IS 750 METERS.", 28, INK, "typed", "lm"); text(d, (64, 168), "DO NOT TIDY.", 28, MAGENTA, "typed", "lm")
    for n, letter in enumerate("ABCDEFGH"): text(d, (115 + n * 230, 1376), letter, 30, "#5c6a66", "typed")
    s.add("map", image)

    # Crew blackboard
    image = worn(Image.new("RGB", (1840, 1000), "#2b332e"), 6, 22, 21)
    d = ImageDraw.Draw(image)
    chalk = "#dcdccf"
    text(d, (70, 70), "FLOATED TODAY", 74, chalk, "hand", "lm")
    for i, (line, marks) in enumerate((("Dell's hat", 7), ("Pie (whole)", 2), ("Pie (slices)", 9), ("Dr. Halasz's chair", 4), ("Dr. Halasz, in chair", 1), ("The floor (we think)", 1))):
        y = 160 + i * 84
        text(d, (90, y), line, 60, chalk, "hand", "lm")
        for k in range(marks):
            x = 640 + k * 24 + k // 5 * 26
            if k % 5 == 4: d.line([x - 104, y + 22, x + 2, y - 22], fill=chalk, width=5)
            else: d.line([x, y - 26, x + dice.uniform(-3, 3), y + 26], fill=chalk, width=5)
    c = (1400, 330)
    d.arc([c[0] - 330, c[1] - 90, c[0] + 330, c[1] + 130], 0, 360, fill=chalk, width=6)
    d.arc([c[0] - 120, c[1] - 150, c[0] + 120, c[1] + 60], 180, 360, fill=chalk, width=6)
    for x in (-190, 0, 190): d.line([c[0] + x, c[1] + 120, c[0] + x * 1.2, c[1] + 230], fill=chalk, width=6)
    for x in (-270, -90, 90, 270):
        d.line([c[0] + x, c[1] + 420, c[0] + x, c[1] + 300], fill="#d79bb8", width=5); d.line([c[0] + x - 16, c[1] + 325, c[0] + x, c[1] + 298, c[0] + x + 16, c[1] + 325], fill="#d79bb8", width=5)
    d.line([1020, 755, 1780, 755], fill=chalk, width=6)
    text(d, (1400, 800), "up = more up than usual", 56, chalk, "hand"); text(d, (1400, 868), "(L. Vail: please stop writing this)", 44, chalk, "hand")
    text(d, (90, 720), "Lights left on: all of them", 60, chalk, "hand", "lm"); text(d, (90, 800), "Welding near the Article: NO", 60, "#d79bb8", "hand", "lm")
    text(d, (90, 880), "Last one out: don't lock up", 60, "#e6d27c", "hand", "lm")
    image = image.filter(ImageFilter.GaussianBlur(1.1))
    s.add("blackboard", image)

    # Days without a visitor
    image = worn(Image.new("RGB", (1100, 640), PALE), 5, 8, 22)
    d = ImageDraw.Draw(image)
    d.rectangle([12, 12, 1088, 628], outline=INK, width=10); d.rectangle([12, 12, 1088, 120], fill=INK)
    text(d, (550, 66), "THIS HANGAR HAS GONE", 62, PALE); text(d, (550, 545), "DAYS WITHOUT A VISITOR", 66)
    for k in range(4): d.rounded_rectangle([208 + k * 175, 170, 366 + k * 175, 460], 14, fill="#111")
    s.add("days", image)
    # Digits for it and for the counters
    image = Image.new("RGB", (1500, 270), "#161616")
    d = ImageDraw.Draw(image)
    for k in range(10):
        text(d, (75 + k * 150, 132), str(k), 230, PALE); d.line([k * 150, 135, k * 150 + 150, 135], fill="#000", width=5)
    s.add("digits", image)
    # A truck scale's dial, in tons
    image = Image.new("RGB", (800, 800), "#17171a")
    dial(ImageDraw.Draw(image), (400, 400), 390, 0, 2, 8, "TONS", "HONEST WEIGHT", None, (-150, 150), 5, drop=0)
    s.add("scale", image)
    # Warnings
    for name, big, lines in (("sign_field", "FIELD AREA", ("ANYTHING LOOSE WILL RISE.", "IT WILL COME BACK.", "WAIT FOR IT.")), ("sign_over", "NO LOADS OVER", ("THE ARTICLE.", "NOT EVEN SMALL ONES.")), ("sign_doors", "BAY DOORS", ("STAND CLEAR WHEN THE HORN SOUNDS.", "HOLD ON TO YOUR HAT.")), ("sign_scrap", "SCRAP", ("CUT IT, BURN IT, BEND IT.", "THEN LOOK AWAY."))):
        image = worn(Image.new("RGB", (900, 640), YELLOW), 5, 8, len(name))
        d = ImageDraw.Draw(image)
        d.rounded_rectangle([14, 14, 886, 626], 26, outline=MAGENTA, width=14)
        d.rounded_rectangle([40, 40, 860, 230], 14, fill=MAGENTA)
        text(d, (450, 136), big, 108 if len(big) < 12 else 92, YELLOW)
        for i, line in enumerate(lines): text(d, (450, 330 + i * 96), line, 62 if len(line) < 26 else 45, MAGENTA)
        screws(d, 900, 640, 30)
        s.add(name, image)
    # Small plates
    image, d, m = panel(.36, .16, IVORY, 30)
    dial(d, m(-.11, .08), .06 * M, 0, 100, 2, "OIL", "LBS"); dial(d, m(.02, .08), .06 * M, 0, 30, 3, "AMPS", "")
    note(d, m(.13, .02), "LAMPS", 24); note(d, m(.13, .09), "START", 24)
    s.add("dash", image)
    image, d, m = panel(.3, .42, SAND, 31)
    plate(d, m(0, .04), "CRANE", 80)
    for i, line in enumerate(("2 TONS", "TAKE UP THE SLACK FIRST.", "TRAVEL HIGH. SET DOWN SOFT.", "KEEP CLEAR OF THE ARTICLE.")): text(d, m(0, .1 + i * .035), line, 80 if i == 0 else 50, MAGENTA if i == 3 else INK)
    s.add("crane_plate", image, 4)
    # Drawer labels
    for words in ("WRENCHES", "SOCKETS", "FILES", "FUSES", "ODD ONES", "RETURNED"):
        image = Image.new("RGB", (320, 90), PAPER)
        d = ImageDraw.Draw(image); d.rectangle([2, 2, 317, 87], outline="#6d6756", width=4); text(d, (160, 45), words, 44, INK, "typed")
        s.add("label_" + words.lower().replace(" ", "_"), image)
    # The crew's photograph of a drawing of the craft: Rourke's own plan for Article No. 2
    image = worn(Image.new("RGB", (900, 620), "#1c3f66"), 6, 12, 33)
    d = ImageDraw.Draw(image)
    white = "#dce8f2"
    for k in range(0, 900, 45): d.line([k, 0, k, 620], fill="#2a5079", width=1)
    for k in range(0, 620, 45): d.line([0, k, 900, k], fill="#2a5079", width=1)
    d.ellipse([120, 200, 780, 380], outline=white, width=4); d.arc([330, 130, 570, 330], 180, 360, fill=white, width=4)
    d.line([120, 460, 780, 460], fill=white, width=3); text(d, (450, 485), "5 FT 10 IN", 30, white)
    for (x, y, tx, ty, words) in ((450, 140, 640, 70, "MIXING BOWL"), (180, 250, 150, 110, "WASH BOILER (2)"), (700, 330, 730, 420, "RIVETS, LOTS")):
        d.line([x, y, tx, ty + 14], fill=white, width=2); text(d, (tx, ty), words, 28, white)
    text(d, (450, 575), "ARTICLE NO. 2.  P. ROURKE.  SPARE TIME ONLY.", 30, white)
    s.add("blueprint", image)
    image = worn(Image.new("RGB", (420, 260), PAPER), 5, 8, 34)
    d = ImageDraw.Draw(image)
    for i, line in enumerate(("Come right in.", "We stepped out", "so you'd have room.")): text(d, (210, 60 + i * 66), line, 58, "#25356b", "hand")
    s.add("porch_note", image)
    s.save()


def stripes():
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    on = ((x + y) % 256) < 128
    a = np.where(on[..., None], np.array([224, 176, 28]), np.array([168, 31, 107])).astype("uint8")
    image = worn(Image.fromarray(a), 8, 0, 40).filter(ImageFilter.GaussianBlur(.7))
    image.save(OUT / "hazard.png")


OUT.mkdir(parents=True, exist_ok=True)
things(consoles()); stripes()
(ROOT / "data/secret_lab/hangar_sheets.json").write_text("{\n" + ",\n".join(f'  "{k}": {json.dumps(v)}' for k, v in where.items()) + "\n}\n")
