#!/usr/bin/env python3
"""Draws the laboratory's dials, meters, name plates, papers and tin labels on one sheet, so that a whole
instrument needs only one more material for them.

  python3 tools/moon/lab_labels.py && tools/assets/compress.py art/textures/moon_lab_models

  art/textures/moon_lab_models/labels.webp      The sheet. Material: art/materials/moon_lab_labels.tres
  art/textures/moon_lab_models/foil_normal.png  Creased foil for what stands outdoors. Materials: moon_lab_foil_*.tres
  tools/moon/models/lab_labels.json             Where each label is on the sheet, for lab_kit.py: x, y, width, height
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moon_lab_models"
N, UP, LARGE = 1024, 3, 1.34 # Drawn three times as large, then made smaller.
INK, WHITE, RED, PAPER = "#25282a", "#ecebe2", "#a8371f", "#e8e2d0"
rng = np.random.default_rng(14)
made = {}


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size * UP))


def new(name, w, h, back):
    picture = Image.new("RGB", (w * UP, h * UP), back)
    made[name] = picture
    return ImageDraw.Draw(picture), w * UP, h * UP


def write(pen, at, text, face, size, color, anchor="mm"): pen.text((at[0] * UP, at[1] * UP), text, font=font(face, size), fill=color, anchor=anchor)


def gauge(name, unit, numbers, value, red=None, face=WHITE, ink=INK):
    """A round dial from 7 to 5 o'clock."""
    pen, w, h = new(name, 96, 96, face)
    c, r = 48 * UP, 46 * UP
    turn = lambda t: math.radians(135 + 270 * t)
    if red:
        pen.arc([c - r * .86, c - r * .86, c + r * .86, c + r * .86], 135 + 270 * red[0], 135 + 270 * red[1], fill=RED, width=4 * UP)
    steps = (len(numbers) - 1) * 5
    for i in range(steps + 1):
        a = turn(i / steps)
        inner = .74 if i % 5 == 0 else .83
        pen.line([c + math.cos(a) * r * inner, c + math.sin(a) * r * inner, c + math.cos(a) * r * .93, c + math.sin(a) * r * .93], fill=ink, width=(2 if i % 5 == 0 else 1) * UP)
    for i, n in enumerate(numbers):
        a = turn(i / (len(numbers) - 1))
        write(pen, (48 + math.cos(a) * 26, 48 + math.sin(a) * 26), n, "sign", 11, ink)
    write(pen, (48, 86), unit, "sign", 8.5, ink)
    if value is None: # The needle is a part that moves.
        return
    a = turn(value)
    x, y = math.cos(a), math.sin(a)
    pen.polygon([c - y * 2.4 * UP - x * 10 * UP, c + x * 2.4 * UP - y * 10 * UP, c + x * 38 * UP, c + y * 38 * UP, c + y * 2.4 * UP - x * 10 * UP, c - x * 2.4 * UP - y * 10 * UP], fill="#c22a1a" if face == WHITE else "#e8e2d0")
    pen.ellipse([c - 5 * UP, c - 5 * UP, c + 5 * UP, c + 5 * UP], fill=INK)


def meter(name, unit, numbers, value, back="#efe9cf"):
    """A panel meter: an arc over a black cover."""
    pen, w, h = new(name, 96, 72, back)
    cx, cy, r = 48, 74, 52
    turn = lambda t: math.radians(232 + 76 * t)
    for i in range(21):
        a, inner = turn(i / 20), .88 if i % 5 == 0 else .93
        pen.line([(cx + math.cos(a) * r * inner) * UP, (cy + math.sin(a) * r * inner) * UP, (cx + math.cos(a) * r) * UP, (cy + math.sin(a) * r) * UP], fill=INK, width=(2 if i % 5 == 0 else 1) * UP)
    for i, n in enumerate(numbers):
        a = turn(i / (len(numbers) - 1))
        write(pen, (cx + math.cos(a) * r * 1.13, cy + math.sin(a) * r * 1.13), n, "sign", 8, INK)
    write(pen, (48, 43), unit, "sign", 7.5, INK)
    a = turn(value)
    pen.line([cx * UP, cy * UP, (cx + math.cos(a) * r * .97) * UP, (cy + math.sin(a) * r * .97) * UP], fill="#c22a1a", width=2 * UP)
    pen.rectangle([0, 57 * UP, w, h], fill=INK)


def plate(name, text, back=INK, color=WHITE, size=13, face="sign", h=20, w=None):
    lines = text.split("\n")
    wide = max(font(face, size).getlength(t) for t in lines) / UP
    pen, *_ = new(name, w or round(wide + 12), h * len(lines), back)
    for i, t in enumerate(lines):
        write(pen, (made[name].width / UP / 2, h * (i + .5)), t, face, size, color)


gauge("psi", "PSI", ["0", "10", "20", "30"], .49)
gauge("n2", "N2  PSI", ["0", "1", "2", "3"], .62, (.85, 1))
gauge("bottle", "PSI X 100", ["0", "10", "20", "30"], .71)
gauge("torr", "TORR", ["-9", "-6", "-3", "0"], .22)
gauge("celsius", "DEG C", ["0", "50", "100", "150"], .17, (.8, 1))
gauge("rpm", "RPM X 100", ["0", "20", "40", "60"], 0.0)
gauge("volts", "KV", ["0", "2", "4", "6"], .55, (.8, 1), INK, WHITE)
gauge("water", "WATER", ["0", "2", "4", "6"], .4)
gauge("air_dial", "AIR", ["0", "5", "10", "15"], None)
gauge("rpm_dial", "RPM", ["0", "20", "40", "60"], None)
pen, w, h = new("kilograms", 120, 120, WHITE) # All the way round
for i in range(40):
    a = math.radians(9 * i - 90)
    inner = .82 if i % 10 == 0 else (.86 if i % 2 == 0 else .9)
    pen.line([w / 2 * (1 + math.cos(a) * inner), w / 2 * (1 + math.sin(a) * inner), w / 2 * (1 + math.cos(a) * .95), w / 2 * (1 + math.sin(a) * .95)], fill=INK, width=(2 if i % 10 == 0 else 1) * UP)
for i, n in enumerate(("0", ".5", "1", "1.5")):
    a = math.radians(90 * i - 90)
    write(pen, (60 + math.cos(a) * 40, 60 + math.sin(a) * 40), n, "sign", 13, INK)
write(pen, (60, 78), "KILOGRAMS", "sign", 7, INK)
write(pen, (60, 88), "MASS = READING X 6", "sign", 5.6, RED)
meter("ma", "MILLIAMPERES", ["0", "5", "10"], .35)
meter("db", "LEVEL", ["-20", "-10", "0"], .72)
meter("gauss", "KILOGAUSS", ["0", "5", "10"], .58)
meter("ion", "ION CURRENT", ["0", "1", "2"], .16)
meter("counts", "COUNTS / SEC", ["0", "50", "100"], .09)

# A knob's ring of numbers, a counter with four digits, and two scopes.
pen, w, h = new("ring", 72, 72, INK)
for i in range(11):
    a = math.radians(135 + 27 * i)
    pen.line([(36 + math.cos(a) * 25) * UP, (36 + math.sin(a) * 25) * UP, (36 + math.cos(a) * 29) * UP, (36 + math.sin(a) * 29) * UP], fill=WHITE, width=UP)
    if i % 2 == 0:
        write(pen, (36 + math.cos(a) * 33, 36 + math.sin(a) * 33), str(i), "sign", 6, WHITE)
for name, digits in (("digits_a", "0720"), ("digits_b", "2147"), ("digits_c", "0069")):
    pen, w, h = new(name, 88, 28, "#120d0a")
    for i, d in enumerate(digits):
        write(pen, (11 + 22 * i, 14), "8", "sign_light", 24, "#2c160d")
        write(pen, (11 + 22 * i, 14), d, "sign_light", 24, "#ff8a3c")
for name, how in (("scope_sine", lambda t: .5 + .27 * math.sin(t * 19) * math.exp(-t * .8)), ("scope_peaks", lambda t: .8 - sum(q * math.exp(-((t - at) / .012) ** 2) for at, q in ((.13, .2), (.31, .62), (.36, .3), (.58, .15), (.77, .42), (.82, .1))))):
    pen, w, h = new(name, 120, 96, "#0c1a12")
    for i in range(1, 10):
        pen.line([i * w / 10, 0, i * w / 10, h], fill="#1d3a28", width=UP)
        pen.line([0, i * h / 8, w, i * h / 8], fill="#1d3a28", width=UP)
    dots = [(w * i / 300, h * how(i / 300)) for i in range(301)]
    pen.line(dots, fill="#3f9a5c", width=4 * UP)
    pen.line(dots, fill="#c9ffd2", width=UP)

# Papers
pen, w, h = new("chart", 110, 180, "#f0ead2")
for i in range(1, 11):
    pen.line([i * w / 11, 0, i * w / 11, h], fill="#d9b9a0", width=UP)
for i in range(1, 30):
    pen.line([0, i * h / 30, w, i * h / 30], fill="#d9b9a0" if i % 5 else "#c08a6c", width=UP)
dots = []
for i in range(541):
    t = i / 540
    peak = sum(q * math.exp(-((t - at) / .008) ** 2) for at, q in ((.08, .3), (.17, .7), (.2, .4), (.33, .2), (.41, .62), (.55, .8), (.58, .35), (.7, .15), (.83, .5), (.92, .25)))
    dots.append((w * (.1 + .85 * peak + .01 * rng.normal()), h * t))
pen.line(dots, fill="#26345e", width=2 * UP)
for name, title, seed in (("page_a", "SAMPLE LOG", 1), ("page_b", "RUN 41", 5)):
    pen, w, h = new(name, 110, 146, "#ece7d6")
    dice = np.random.default_rng(seed)
    write(pen, (55, 9), title, "typed", 8, INK)
    for i in range(14):
        y = 22 + i * 8.6
        pen.line([6 * UP, (y + 3.4) * UP, 104 * UP, (y + 3.4) * UP], fill="#c9c6b4", width=UP)
        if i < 11:
            write(pen, (8, y), "  ".join(str(dice.integers(10, 999)) for _ in range(5)), "hand", 8, "#26345e", "lm")
pen, w, h = new("form", 110, 146, "#e9e4cf")
write(pen, (55, 10), "TRANSFER FORM", "typed", 8.5, INK)
for i in range(7):
    write(pen, (8, 27 + i * 16), ("Sample", "Mass, g", "From", "To", "Box", "Opened by", "Checked")[i], "typed", 6.5, INK, "lm")
    pen.line([46 * UP, (31 + i * 16) * UP, 102 * UP, (31 + i * 16) * UP], fill="#8f8a78", width=UP)
    write(pen, (48, 26 + i * 16), ("S-6", "2000", "181, -24", "Cabinet 2", "14", "I. C.", "S. A.")[i], "hand", 9, "#26345e", "lm")
pen, w, h = new("card", 150, 66, "#e6d9b4")
for i in range(26):
    for j in range(8):
        if rng.random() < .24:
            pen.rectangle([(8 + i * 5.2) * UP, (12 + j * 6.4) * UP, (10.4 + i * 5.2) * UP, (16 + j * 6.4) * UP], fill="#3a3630")
for i, (color, text) in enumerate((("#4f6256", "1966"), ("#7a2f20", "1967 I"), ("#4f6256", "1967 II"), ("#c0a458", "1968"), ("#2f3334", "CHEMISTRY"), ("#7a2f20", "MINERALS"), ("#d5cfb9", "PROCEDURES"), ("#4f6256", "OPTICS"))):
    pen, w, h = new(f"spine_{i}", 26, 120, color)
    pen.rectangle([3 * UP, 14 * UP, 23 * UP, 82 * UP], fill="#e9e3cf" if color != "#d5cfb9" else "#b9b29a")
    strip = Image.new("RGB", (68 * UP, 20 * UP), "#e9e3cf" if color != "#d5cfb9" else "#b9b29a")
    ImageDraw.Draw(strip).text((34 * UP, 10 * UP), text, font=font("typed", 10), fill=INK, anchor="mm")
    made[f"spine_{i}"].paste(strip.rotate(-90, expand=True), (3 * UP, 14 * UP))

# Tins and bottles
for i, (number, kind) in enumerate((("S-1", "BASALT"), ("S-104", "SOIL"), ("S-117", "BRECCIA"), ("S-122", "GLASS"), ("S-138", "BASALT"), ("S-140", "FINES"), ("S-151", "CORE"), ("S-163", "CHIPS"))):
    pen, w, h = new(f"tin_{i}", 72, 44, "#ece6d2")
    pen.rectangle([0, 0, w, 11 * UP], fill="#d2571e" if i % 4 == 3 else "#4f6256")
    write(pen, (36, 6), "LUNAR SAMPLE", "sign", 7.5, WHITE)
    write(pen, (36, 21), number, "typed", 13, INK)
    write(pen, (36, 36), kind, "typed", 8.5, "#a8371f")
for i, name in enumerate(("ACETONE", "ETHANOL", "HCl  10%", "DISTILLED\nWATER", "EPOXY", "LACTIC\nACID", "NITRIC\nACID", "IMMERSION\nOIL")):
    pen, w, h = new(f"bottle_{i}", 62, 46, "#f0ebda")
    pen.rectangle([2 * UP, 2 * UP, w - 3 * UP, h - 3 * UP], outline="#4f6256" if i % 3 else "#a8371f", width=2 * UP)
    lines = name.split("\n")
    for k, line in enumerate(lines):
        write(pen, (31, 23 + (k - (len(lines) - 1) / 2) * 13), line, "sign", 10, INK)

pen, w, h = new("cells", 110, 56, "#c9c5b8") # Solar cells, and a flat aerial of slots
for i in range(11):
    for j in range(5):
        c = int(rng.integers(18, 34))
        pen.rectangle([(i * 10 + .6) * UP, (j * 11.2 + .6) * UP, (i * 10 + 9.4) * UP, (j * 11.2 + 10.6) * UP], fill=(c, c - 2, c + 3))
        pen.line([(i * 10 + .6) * UP, (j * 11.2 + 5.6) * UP, (i * 10 + 9.4) * UP, (j * 11.2 + 5.6) * UP], fill="#5d5a55", width=1)
pen, w, h = new("slots", 80, 56, "#e4e3da")
for i in range(16):
    for j in range(10):
        pen.rectangle([(i * 5 + 1.6) * UP, (j * 5.6 + (1.2 if i % 2 else 2.6)) * UP, (i * 5 + 2.6) * UP, (j * 5.6 + (3.6 if i % 2 else 5)) * UP], fill="#55565a")
pen, w, h = new("hazard", 128, 14, "#d9a52c")
for i in range(-1, 10):
    x = i * 14 * UP
    pen.polygon([(x, h), (x + 7 * UP, h), (x + 21 * UP, 0), (x + 14 * UP, 0)], fill=INK)
pen, w, h = new("ruler", 200, 10, "#e3dcc2")
for i in range(1, 50):
    pen.line([i * 4 * UP, 0, i * 4 * UP, (6 if i % 5 == 0 else 3) * UP], fill=INK, width=UP)

for name, text in dict(cabinet1="CABINET 1", cabinet2="CABINET 2", vacuum="VACUUM", nitrogen="DRY NITROGEN", lights="LIGHTS", transfer="TRANSFER LOCK", spectrometer="MASS SPECTROMETER", magnet="MAGNET", source="ION SOURCE", collector="COLLECTOR",
        rough="ROUGHING PUMP", diffusion="DIFFUSION PUMP", chamber="THERMAL VACUUM", hood="FUME HOOD", blower="BLOWER", tape="TAPE 1", tape2="TAPE 2", recorder="RECORDER", counter="COUNTER", gamma="GAMMA COUNTER", power="POWER", scope="OSCILLOSCOPE",
        argon="ARGON", helium="HELIUM", oxygen="OXYGEN", n2="NITROGEN", air="AIR", gain="GAIN", zero="ZERO", range="RANGE", focus="FOCUS", carousel="SAMPLE CAROUSEL", storage="DRY STORAGE", eyewash="EYEWASH", waste="WASTE", bell="VACUUM BELL",
        off="OFF", on="ON", sieve="SIEVES", cores="CORES", centrifuge="CENTRIFUGE", saw="DIAMOND SAW", balance="BALANCE").items():
    plate(name, text)
for name, text in dict(warn_voltage="DANGER  6000 VOLTS", warn_magnet="REMOVE WATCHES AND TOOLS", warn_sash="KEEP SASH BELLOW 12 INCHES".replace("BELLOW", "BELOW"), warn_gloves="CHECK GLOVES BEFORE USE", warn_lid="WAIT UNTIL THE ROTOR STOPS").items():
    plate(name, text, "#d2571e", WHITE, 10.5, h=17)
for name, text in dict(tape_a="DO NOT MOVE", tape_b="IRIS", tape_c="CLEANED JULY 18", tape_d="LEAVE ON", tape_e="S-104", tape_f="SPARE SEALS", tape_g="RUN 41", tape_h="WASHED").items():
    plate(name, text, "#e6dcb8", INK, 11, "typed", 16)
for name, text in dict(sage_central="CENTRAL STATION", sage_seis="SEISMOMETER", sage_north="NORTH").items():
    plate(name, text, WHITE, INK, 12)

# Packed in rows, tallest first
sheet = Image.new("RGB", (N, N), "#c9c9c0")
places, x, y, row = {}, 0, 0, 0
for name, picture in sorted(made.items(), key=lambda q: (-q[1].height, q[0])):
    w, h = round(picture.width / UP * LARGE), round(picture.height / UP * LARGE)
    if x + w + 4 > N:
        x, y, row = 0, y + row, 0
    assert y + h + 4 <= N, f"The sheet is full at {name}"
    # Its edge is repeated around it, so that nothing beside it shows through from far away.
    small = picture.resize((w, h), Image.LANCZOS)
    sheet.paste(small.resize((w + 4, h + 4)), (x, y))
    sheet.paste(small, (x + 2, y + 2))
    places[name] = [x + 2, y + 2, w, h]
    x, row = x + w + 4, max(row, h + 4)
OUT.mkdir(parents=True, exist_ok=True)
sheet.save(OUT / "labels.webp", quality=90, method=6)
(ROOT / "tools/moon/models/lab_labels.json").write_text(json.dumps(places, separators=(", ", ": ")).replace("], ", "],\n") + "\n")
print(len(places), "labels, filled to", y + row)

# Foil: flat facets with sharp creases between them
size = 256
dots = rng.uniform(0, size, (150, 2))
tilt = rng.normal(0, .34, (150, 2))
fy, fx = np.mgrid[0:size, 0:size].astype(float)
bend = 5 * np.dstack([np.sin((fy + 1.7 * fx.round(-10)) * math.tau / size * 3), np.cos(fx * math.tau / size * 2)])
best, which = np.full((size, size), 1e9), np.zeros((size, size), int)
for i, (dx, dy) in enumerate(dots):
    ax, ay = (np.abs(fx + bend[..., 0] - dx) + size / 2) % size - size / 2, (np.abs(fy + bend[..., 1] - dy) + size / 2) % size - size / 2
    d = np.hypot(ax, ay)
    near = d < best
    best[near], which[near] = d[near], i
n = np.dstack([tilt[which][..., 0], tilt[which][..., 1], np.ones((size, size))])
for _ in range(2): # A little round at the creases
    n = (n * 2 + np.roll(n, 1, 0) + np.roll(n, -1, 0) + np.roll(n, 1, 1) + np.roll(n, -1, 1)) / 6
n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype(np.uint8)).save(OUT / "foil_normal.png", optimize=True)
