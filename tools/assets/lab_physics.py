#!/usr/bin/env python3
"""Draws what is printed, engraved or chalked in the secret lab's physics rooms.

  tools/assets/lab_physics.py && scripts/generate

sheet.png has dials, signs, charts, spectra, a slide rule and the periodic table side by
side, so that they share one material. data/secret_lab/physics_sheet.json says where each
is, in pixels. chalk.png is Dr. Vail's blackboard. Everything is our own work.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_physics"
S = 2 # Drawn this much larger, then made smaller
INK, IVORY, YELLOW, MAGENTA = "#23211d", "#e9e4d2", "#e3b41f", "#a51d68"
where, sheet = {}, Image.new("RGB", (2048, 2048), "#1c1c1c")


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size * S))
def new(w, h, color): return Image.new("RGB", (w * S, h * S), color)


def text(d, x, y, words, face, size, fill=INK, anchor="mm", **k):
    d.multiline_text((x * S, y * S), words, font=font(face, size), fill=fill, anchor=anchor, align="center" if anchor[0] == "m" else "left", **k)


def put(name, picture, x, y):
    picture = picture.resize((picture.width // S, picture.height // S), Image.LANCZOS)
    sheet.paste(picture, (x, y))
    where[name] = [x, y, picture.width, picture.height]


# --- Dials: 256 square, needle pivot in the middle, sweep from -120 to 120 degrees unless noted

def dial(name, title, unit, marks, minor, at, red=None, dark=False):
    paper, ink = ("#1b1c1d", "#e9e4d2") if dark else (IVORY, INK)
    p = new(256, 256, paper)
    d = ImageDraw.Draw(p)
    low, high = marks[0][0], marks[-1][0]

    def way(v): return math.radians(-120 + 240 * (v - low) / (high - low))

    if red:
        a, b = (math.degrees(way(v)) - 90 for v in red)
        d.arc([28 * S, 28 * S, 228 * S, 228 * S], a, b, fill="#b5322a", width=7 * S)
    count = round((high - low) / minor)
    for i in range(count + 1):
        a, long = way(low + i * minor), 9
        d.line([(128 + math.sin(a) * 100) * S, (128 - math.cos(a) * 100) * S, (128 + math.sin(a) * (100 - long)) * S, (128 - math.cos(a) * (100 - long)) * S], fill=ink, width=int(1.3 * S))
    for v, words in marks:
        a = way(v)
        d.line([(128 + math.sin(a) * 100) * S, (128 - math.cos(a) * 100) * S, (128 + math.sin(a) * 82) * S, (128 - math.cos(a) * 82) * S], fill=ink, width=3 * S)
        text(d, 128 + math.sin(a) * 66, 128 - math.cos(a) * 66, words, "sign", 21, ink)
    text(d, 128, 172, title, "sign", 17, ink)
    text(d, 128, 193, unit, "sign_light", 13, ink)
    text(d, 128, 222, "U.S. GOV'T PROPERTY", "sign_light", 8, ink)
    put(name, p, *at)


def dials():
    n = lambda *v: [(x, str(x)) for x in v]
    spots = [(1280 + 256 * (i % 3), 256 * (i // 3)) for i in range(12)]
    dial("g", "G", "TOTAL", n(0, 1, 2, 3, 4, 5, 6), 0.2, spots[0], (5.5, 6))
    dial("rpm", "R.P.M.", "MAIN ARM", n(0, 10, 20, 30, 40, 50, 60), 2, spots[1], (52, 60))
    dial("setting", "SETTING", "SAMPLE 9", n(0, 20, 40, 60, 80, 100), 2, spots[2])
    dial("kilovolts", "KILOVOLTS", "DOME TO GROUND", n(0, 100, 200, 300, 400), 20, spots[3], (360, 400))
    dial("speed", "FEET / SEC", "TUNNEL", n(0, 20, 40, 60, 80, 100), 5, spots[4])
    dial("lift", "LIFT", "OUNCES", n(-16, -8, 0, 8, 16), 2, spots[5])
    dial("drag", "DRAG", "OUNCES", n(0, 4, 8, 12, 16), 1, spots[6])
    dial("vacuum", "VACUUM", "INCHES OF MERCURY", n(0, 10, 20, 30), 1, spots[7])
    dial("counts", "COUNTS", "PER MINUTE x 10", n(0, 10, 20, 30, 40, 50), 2, spots[8], (40, 50))
    dial("volts", "D.C. VOLTS", "SUPPLY", n(0, 50, 100, 150), 5, spots[9], dark=True)
    dial("amps", "AMPERES", "FIELD", n(0, 5, 10, 15, 20), 1, spots[10], dark=True)
    # A clock with 24 hours, for the racks
    dial("hours", "HOURS", "RUN SINCE 1951", n(0, 2, 4, 6, 8), 0.5, spots[11], dark=True)


# --- The periodic table, as of 1962

TABLE = """H1:1.008 He2:4.003 Li3:6.939 Be4:9.012 B5:10.81 C6:12.01 N7:14.01 O8:16.00 F9:19.00 Ne10:20.18 Na11:22.99 Mg12:24.31 Al13:26.98 Si14:28.09 P15:30.97 S16:32.06 Cl17:35.45 Ar18:39.95
K19:39.10 Ca20:40.08 Sc21:44.96 Ti22:47.90 V23:50.94 Cr24:52.00 Mn25:54.94 Fe26:55.85 Co27:58.93 Ni28:58.71 Cu29:63.54 Zn30:65.37 Ga31:69.72 Ge32:72.59 As33:74.92 Se34:78.96 Br35:79.91 Kr36:83.80
Rb37:85.47 Sr38:87.62 Y39:88.91 Zr40:91.22 Nb41:92.91 Mo42:95.94 Tc43:(99) Ru44:101.1 Rh45:102.9 Pd46:106.4 Ag47:107.9 Cd48:112.4 In49:114.8 Sn50:118.7 Sb51:121.8 Te52:127.6 I53:126.9 Xe54:131.3
Cs55:132.9 Ba56:137.3 La57:138.9 Ce58:140.1 Pr59:140.9 Nd60:144.2 Pm61:(147) Sm62:150.4 Eu63:152.0 Gd64:157.3 Tb65:158.9 Dy66:162.5 Ho67:164.9 Er68:167.3 Tm69:168.9 Yb70:173.0 Lu71:175.0
Hf72:178.5 Ta73:180.9 W74:183.9 Re75:186.2 Os76:190.2 Ir77:192.2 Pt78:195.1 Au79:197.0 Hg80:200.6 Tl81:204.4 Pb82:207.2 Bi83:209.0 Po84:(210) At85:(210) Rn86:(222)
Fr87:(223) Ra88:(226) Ac89:(227) Th90:232.0 Pa91:(231) U92:238.0 Np93:(237) Pu94:(242) Am95:(243) Cm96:(247) Bk97:(247) Cf98:(249) Es99:(254) Fm100:(253) Md101:(256) No102:(253) Lw103:(257)""".split()


def spot(n):
    """Column and row of an element."""
    for start, end, row, begin in ((1, 1, 0, 0), (2, 2, 0, 17), (3, 4, 1, 0), (5, 10, 1, 12), (11, 12, 2, 0), (13, 18, 2, 12), (19, 36, 3, 0), (37, 54, 4, 0), (55, 57, 5, 0), (72, 86, 5, 3), (87, 89, 6, 0),
                                   (58, 71, 7.35, 3), (90, 103, 8.35, 3)):
        if start <= n <= end:
            return begin + n - start, row


def periodic():
    p = new(1280, 800, "#ded6bd")
    d = ImageDraw.Draw(p)
    text(d, 640, 30, "PERIODIC CHART OF THE ELEMENTS", "sign", 34)
    text(d, 640, 62, "Annex Print Shop, 1962.  103 elements.  Corrections in pencil, please.", "sign_light", 17)
    w = 68.5
    tint = {0: "#d9a58c", 1: "#e0c48f", 17: "#b9bfcb", 16: "#c9cf9c"}
    for item in TABLE:
        name, weight = item.split(":")
        symbol = name.rstrip("0123456789")
        n = int(name[len(symbol):])
        c, r = spot(n)
        x, y = 23 + c * w, 86 + r * w
        color = "#b4c4ae" if r > 7 else tint.get(c, "#d3cdb8" if 2 <= c <= 11 else "#c9d2c4")
        d.rectangle([x * S, y * S, (x + w - 3) * S, (y + w - 3) * S], fill=color, outline="#4a463c", width=S)
        text(d, x + 5, y + 4, str(n), "sign_light", 13, anchor="la")
        text(d, x + w / 2 - 1, y + 36, symbol, "sign", 29)
        text(d, x + w / 2 - 1, y + 57, weight, "sign_light", 11)
    text(d, 23 + 6.9 * w, 86 + 1.0 * w, "Lightest at the top.\nHeaviest at the bottom.\nNo exceptions have been found.", "serif_italic", 21, "#4a463c")
    d.line([(23 + 4.7 * w) * S, (86 + 1.26 * w) * S, (23 + 9.1 * w) * S, (86 + 1.26 * w + 2) * S], fill="#3a4a8a", width=2 * S) # Somebody has crossed out the last line.
    put("periodic", p, 0, 0)


# --- Signs

def trefoil(d, x, y, r):
    for turn in (30, 150, 270):
        d.pieslice([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], turn - 30 + 180, turn + 30 + 180, fill=MAGENTA)
    for k, c in ((0.3, YELLOW), (0.2, MAGENTA)):
        d.ellipse([(x - r * k) * S, (y - r * k) * S, (x + r * k) * S, (y + r * k) * S], fill=c)


def border(d, w, h, color, inset=8, width=5):
    d.rounded_rectangle([inset * S, inset * S, (w - inset) * S, (h - inset) * S], 10 * S, outline=color, width=width * S)


def signs():
    p = new(256, 320, YELLOW); d = ImageDraw.Draw(p); border(d, 256, 320, MAGENTA)
    text(d, 128, 45, "CAUTION", "sign", 42, MAGENTA); trefoil(d, 128, 140, 62)
    text(d, 128, 252, "RADIATION\nAREA", "sign", 33, MAGENTA); put("radiation", p, 0, 800)
    p = new(256, 320, YELLOW); d = ImageDraw.Draw(p); border(d, 256, 320, MAGENTA)
    text(d, 128, 45, "CAUTION", "sign", 42, MAGENTA)
    for a in (90, 0, -90): # Down, sideways, up
        x, y = 128 + 40 * math.cos(math.radians(a)), 145 + 40 * math.sin(math.radians(a))
        d.line([128 * S, 145 * S, x * S, y * S], fill=MAGENTA, width=11 * S)
        l, r = math.radians(a + 90), math.radians(a)
        d.polygon([((x + 16 * math.cos(l)) * S, (y + 16 * math.sin(l)) * S), ((x - 16 * math.cos(l)) * S, (y - 16 * math.sin(l)) * S), ((x + 24 * math.cos(r)) * S, (y + 24 * math.sin(r)) * S)], fill=MAGENTA)
    text(d, 128, 256, "DOWN\nMAY VARY", "sign", 33, MAGENTA); put("down", p, 256, 800)
    p = new(256, 320, YELLOW); d = ImageDraw.Draw(p); border(d, 256, 320, MAGENTA)
    text(d, 128, 45, "CAUTION", "sign", 42, MAGENTA)
    d.polygon([(x * S, y * S) for x, y in ((142, 72), (88, 150), (124, 150), (108, 212), (170, 128), (132, 128), (156, 72))], fill=MAGENTA)
    text(d, 128, 256, "400,000\nVOLTS", "sign", 33, MAGENTA); put("volts_sign", p, 512, 800)
    p = new(256, 320, YELLOW); d = ImageDraw.Draw(p); border(d, 256, 320, MAGENTA)
    text(d, 128, 45, "CAUTION", "sign", 42, MAGENTA)
    d.arc([70 * S, 82 * S, 186 * S, 198 * S], 150, 60, fill=MAGENTA, width=11 * S)
    d.polygon([(x * S, y * S) for x, y in ((170, 206), (133, 194), (166, 168))], fill=MAGENTA)
    d.rounded_rectangle([104 * S, 116 * S, 152 * S, 164 * S], 8 * S, fill=MAGENTA)
    text(d, 128, 256, "ARM\nSWINGS", "sign", 33, MAGENTA); put("arm", p, 768, 800)
    for name, words, small, at in (("wall", "WALL", "SOMETIMES FLOOR", (0, 1120)), ("ceiling", "CEILING", "SOMETIMES FLOOR", (0, 1248)), ("floor", "FLOOR", "USUALLY", (512, 1120))):
        p = new(512, 128, IVORY); d = ImageDraw.Draw(p); border(d, 512, 128, INK, 6, 3)
        text(d, 256, 48, words, "sign", 58); text(d, 256, 98, small, "sign_light", 24); put(name, p, *at)
    # What a guest can expect of the centrifuge
    p = new(384, 320, IVORY); d = ImageDraw.Draw(p); border(d, 384, 320, INK, 6, 3)
    text(d, 192, 34, "WHAT TO EXPECT", "sign", 29)
    for i, (g, words) in enumerate((("1", "This. You are doing it now."), ("2", "Your hat is heavy."), ("3", "Your arms are heavy."), ("4", "The edges go gray."), ("5", "Your hat is very heavy."))):
        text(d, 54, 88 + i * 45, g + " G", "sign", 29, MAGENTA if i == 4 else INK); text(d, 100, 88 + i * 45, words, "sign_light", 22, anchor="lm")
    put("expect", p, 512, 1248)


# --- Charts and spectra

def charts():
    # Setting against weight. Dots go on in the game: x is log10 of kilograms from -3 to 2, y is 0 to 100.
    p = new(384, 320, "#e4dfca"); d = ImageDraw.Draw(p)
    x0, y0, w, h = 48, 28, 304, 244
    for i in range(5):
        for k in range(1, 10):
            x = x0 + (i + math.log10(k)) * w / 5
            d.line([x * S, y0 * S, x * S, (y0 + h) * S], fill="#8fb39a" if k > 1 else "#4f7f60", width=1 if k > 1 else S)
    for i in range(21):
        y = y0 + h * i / 20
        d.line([x0 * S, y * S, (x0 + w) * S, y * S], fill="#8fb39a" if i % 4 else "#4f7f60", width=1 if i % 4 else S)
    for i, words in enumerate(("1 g", "10 g", "100 g", "1 kg", "10 kg", "100 kg")):
        text(d, x0 + i * w / 5, y0 + h + 13, words, "typed", 12)
    for i in range(6):
        text(d, x0 - 18, y0 + h - i * h / 5, str(i * 20), "typed", 13)
    text(d, 208, 305, "WEIGHT", "typed", 15); text(d, 208, 14, "SETTING AT WHICH IT STOPS FALLING", "typed", 14)
    put("chart", p, 896, 1248)
    p = new(512, 256, "#101213"); d = ImageDraw.Draw(p) # Behind the tunnel's smoke
    for i in range(33):
        d.line([i * 16 * S, 0, i * 16 * S, 256 * S], fill="#2b3032" if i % 4 else "#474e50", width=S)
    for i in range(17):
        d.line([0, i * 16 * S, 512 * S, i * 16 * S], fill="#2b3032" if i % 4 else "#474e50", width=S)
    put("grid", p, 1280, 1280)


GASES = {"hydrogen": [(656.3, 1), (486.1, 0.8), (434.0, 0.5), (410.2, 0.3)],
         "helium": [(667.8, 0.5), (587.6, 1), (501.6, 0.6), (492.2, 0.3), (471.3, 0.3), (447.1, 0.6)],
         "neon": [(703.2, 0.6), (692.9, 0.5), (671.7, 0.5), (659.9, 0.7), (650.6, 0.8), (640.2, 1), (633.4, 0.8), (626.6, 0.6), (621.7, 0.5), (614.3, 1), (609.6, 0.7), (603.0, 0.5), (594.5, 0.7), (588.2, 0.6), (585.2, 1), (540.1, 0.3)],
         "sodium": [(589.0, 1), (589.6, 1), (568.8, 0.2), (498.3, 0.1)],
         "mercury": [(579.1, 0.7), (577.0, 0.7), (546.1, 1), (491.6, 0.15), (435.8, 0.9), (407.8, 0.2), (404.7, 0.5)]}


def light(nm):
    """Roughly the color of a wavelength."""
    if nm < 440: c = ((440 - nm) / 60, 0, 1)
    elif nm < 490: c = (0, (nm - 440) / 50, 1)
    elif nm < 510: c = (0, 1, (510 - nm) / 20)
    elif nm < 580: c = ((nm - 510) / 70, 1, 0)
    elif nm < 645: c = (1, (645 - nm) / 65, 0)
    else: c = (1, 0, 0)
    fade = min(1, 0.35 + 0.65 * (nm - 380) / 40, 0.35 + 0.65 * (750 - nm) / 50)
    return np.array(c) * fade


def spectra():
    """Each strip runs from 390 to 720 nanometers."""
    nm = np.linspace(390, 720, 512)
    for i, (name, found) in enumerate(GASES.items()):
        row = np.zeros((512, 3))
        for at, strong in found:
            row += np.exp(-((nm - at) / 0.75) ** 2)[:, None] * light(at) * (0.35 + 0.65 * strong)
            row += np.exp(-((nm - at) / 5) ** 2)[:, None] * light(at) * 0.12 * strong
        strip = np.repeat(row[None], 40, 0)
        strip[:3] = strip[-3:] = 0
        sheet.paste(Image.fromarray((np.clip(strip, 0, 1) * 255).astype(np.uint8)), (0, 1568 + i * 40))
        where[name] = [0, 1568 + i * 40, 512, 40]
    p = Image.new("RGB", (512, 40), "#e4dfca"); d = ImageDraw.Draw(p)
    for v in range(400, 721, 10):
        x = (v - 390) / 330 * 512
        d.line([x, 0, x, 14 if v % 50 == 0 else 7], fill=INK, width=1)
        if v % 50 == 0:
            d.text((x, 26), str(v), font=ImageFont.truetype(str(ROOT / "art/fonts/sign.ttf"), 17), fill=INK, anchor="mm")
    sheet.paste(p, (0, 1768)); where["wavelengths"] = [0, 1768, 512, 40]


# --- The slide rule. One decade is 1920 pixels, from x = 64.

def scale(d, y, up, decades, ink="#23211d", back=False):
    """Marks along y, pointing up or down, with numbers beyond them."""
    way = -1 if up else 1
    for k in range(decades):
        for i in range(100, 1000):
            v = i / 100
            if v < 2: step = 0.02 if decades == 1 else 0.05
            elif v < 5: step = 0.05 if decades == 1 else 0.1
            else: step = 0.1 if decades == 1 else 0.2
            if abs(v / step - round(v / step)) > 1e-6:
                continue
            x = 64 + 1920 * (k + math.log10(v)) / decades
            if back: x = 2048 - x
            whole, half = abs(v - round(v)) < 1e-6, abs(v * 2 - round(v * 2)) < 1e-6
            long = 24 if whole else 17 if half else 14 if abs(v * 10 - round(v * 10)) < 1e-6 and v < 2 else 9
            d.line([x * S, y * S, x * S, (y + way * long) * S], fill=ink, width=S if not whole else int(1.5 * S))
            if whole:
                text(d, x + 11, y + way * 27, str(round(v)), "sign", 19, ink)
            elif decades == 1 and v < 2 and abs(v * 10 - round(v * 10)) < 1e-6:
                text(d, x + 7, y + way * 22, str(round(v * 10) % 10), "sign_light", 13, ink)
    x = 64 + 1920
    if back: x = 64
    d.line([x * S, y * S, x * S, (y + way * 24) * S], fill=ink, width=int(1.5 * S))
    text(d, x + 11, y + way * 27, "1", "sign", 19, ink)


def rule():
    white = "#efeadb"
    p = new(2048, 60, white); d = ImageDraw.Draw(p); scale(d, 60, True, 2); text(d, 26, 40, "A", "sign", 24); text(d, 1024, 11, "ANNEX STANDARD.  LOANED TO DR. L. VAIL.  LOANED MEANS LOANED.", "sign_light", 13); put("rule_top", p, 0, 1808)
    p = new(2048, 100, white); d = ImageDraw.Draw(p); scale(d, 0, False, 2); scale(d, 100, True, 1); text(d, 26, 22, "B", "sign", 24); text(d, 26, 78, "C", "sign", 24); put("rule_slide", p, 0, 1868)
    p = new(2048, 60, white); d = ImageDraw.Draw(p); scale(d, 0, False, 1); text(d, 26, 22, "D", "sign", 24); put("rule_bottom", p, 0, 1968)


# --- The blackboard: 2.6 by 1.15 m at 300 dots a meter, white on black, brightness is chalk

def chalk():
    w, h, k = 780, 345, 3
    p = Image.new("L", (w * k, h * k)); d = ImageDraw.Draw(p)
    dice = np.random.default_rng(9)

    def say(x, y, words, size, fill=225, face="hand"):
        layer = Image.new("L", p.size); ImageDraw.Draw(layer).text((x * k, y * k), words, font=ImageFont.truetype(str(ROOT / f"art/fonts/{face}.ttf"), size * k), fill=fill, anchor="ls")
        layer = layer.rotate(dice.uniform(-0.7, 0.7), center=(x * k, y * k))
        p.paste(ImageChops.lighter(p, layer))

    def line(points, wide=2.6, fill=215):
        points = [(x + dice.uniform(-0.6, 0.6), y + dice.uniform(-0.6, 0.6)) for x, y in points]
        d.line([(x * k, y * k) for x, y in points], fill=fill, width=int(wide * k), joint="curve")

    say(24, 44, "Weight is a suggestion.", 38)
    line([(24, 54), (150, 51), (292, 55)])
    say(28, 98, "W = m g      until setting S", 29)
    say(28, 134, "S = 14 log m + 56   (kg)", 29)
    say(28, 172, "past S + 1.5:   down = east", 27)
    say(28, 208, "past S + 11:    down = up", 27)
    say(28, 262, "why east?", 36); say(170, 262, "the elevator is that way?  no.", 23, 170)
    say(170, 288, "the ocean?  no.", 23, 170)
    say(28, 326, "a = w w r     5.5 G = 49 rpm", 26, 195)
    # The straight line and the mug
    def cross(m, s): return 455 + (math.log10(m) + 3) * 58, 262 - s * 2.45

    mug = cross(0.35, 71)
    line([(440, 40), (438, 150), (441, 262)]); line([(441, 262), (590, 264), (745, 261)])
    line([cross(0.0008, 12.6), cross(0.2, 46.2), cross(60, 80.9)], 2.2)
    for x, y in (cross(m, 14 * math.log10(m) + 56) for m in (0.001, 0.0027, 0.15, 0.6, 2.3, 5, 30)):
        line([(x - 5, y - 5), (x + 5, y + 5)], 2.4, 245); line([(x - 5, y + 5), (x + 5, y - 5)], 2.4, 245)
    line([(mug[0] + 9 * math.cos(a / 10 * math.tau), mug[1] + 9 * math.sin(a / 10 * math.tau)) for a in range(12)], 2.2)
    say(mug[0] - 88, mug[1] - 8, "MUG??", 27, 245)
    say(690, 284, "log m", 23); say(404, 30, "S", 25)
    # The craft, from the side, and the only question
    line([(470, 316), (510, 303), (560, 298), (610, 303), (650, 316), (600, 325), (560, 327), (516, 325), (470, 316)], 2.2)
    line([(530, 299), (540, 288), (560, 284), (580, 288), (590, 299)], 2.2)
    say(662, 318, "11 tons,", 20, 185); say(662, 338, "mornings.", 20, 185)
    p = p.resize((w, h), Image.LANCZOS)
    a = np.asarray(p).astype(float)
    grain = dice.uniform(0.35, 1.15, a.shape)
    a = a * grain
    smear = np.asarray(p.filter(ImageFilter.GaussianBlur(9))).astype(float) * 0.13
    haze = np.asarray(Image.fromarray(dice.integers(0, 255, (9, 20)).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(float) * 0.05
    a = np.clip(np.maximum(a, smear + haze), 0, 255).astype(np.uint8)
    # White, with the chalk in the alpha, so the game can lay it straight on the slate
    Image.merge("LA", (Image.new("L", (w, h), 238), Image.fromarray(a))).convert("RGBA").save(OUT / "chalk.png", optimize=True)


OUT.mkdir(parents=True, exist_ok=True)
for draw in (dials, periodic, signs, charts, spectra, rule, chalk):
    draw()
sheet.save(OUT / "sheet.png", optimize=True)
(ROOT / "data/secret_lab").mkdir(exist_ok=True)
(ROOT / "data/secret_lab/physics_sheet.json").write_text(json.dumps(where, indent=1) + "\n")
