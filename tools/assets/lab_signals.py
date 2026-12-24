#!/usr/bin/env python3
"""Draws what is printed in the secret lab's signals room, and writes the pictures its messages hold.

  tools/assets/lab_signals.py

  art/textures/lab_signals/panels.webp   every engraved panel, on one sheet. Where each one is on it
                                         goes to data/secret_lab/signals_panels.json, in meters.
  art/textures/lab_signals/chart.webp    the southern sky at ten at night on November 14 from New York
  art/textures/lab_signals/globe.webp    the whole sky, for the globe
  art/textures/lab_signals/board.webp    the blackboard
  art/textures/lab_signals/poster.webp, photo.webp, strip.webp, plates.webp
                                         the way a signal goes, the antenna at night, a long chart, two plates of the same stars
  data/secret_lab/signals.json           what is in the sky, and what its messages show

The places of knobs and windows on the panels are repeated in tools/floors/lab_signals.py and in
the scripts, so change them together. Then run tools/assets/compress.py art/textures/lab_signals.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_signals"
FONTS = ROOT / "art/fonts"
DOTS = 1000 # to a meter, on the panels
FINE = 2 # Drawn this many times larger, then made smaller
IVORY, SAND, INK, WINE, DARK = "#ded8c4", "#b9a681", "#2b2822", "#8f1f5c", "#1c1d1e"
ALUMINUM = "#b4b6b4"
SCALE = 1.36 # Letters, against their size in meters
dice = random.Random(51)


def font(name, size): return ImageFont.truetype(str(FONTS / f"{name}.ttf"), int(size))


class Panel:
    """A panel in meters, with its middle at 0, 0 and y upward."""

    def __init__(self, w, h, color=IVORY, screws=True):
        self.w, self.h, self.k = w, h, DOTS * FINE
        self.image = Image.new("RGB", (round(w * self.k), round(h * self.k)), color)
        self.draw = ImageDraw.Draw(self.image)
        self.color = color
        self.wear()
        if screws:
            for x in (-w / 2 + 0.014, w / 2 - 0.014):
                for y in (-h / 2 + 0.014, h / 2 - 0.014):
                    self.screw(x, y)

    def at(self, x, y): return ((x + self.w / 2) * self.k, (self.h / 2 - y) * self.k)

    def wear(self):
        """Fine speckle, and grime toward the edges."""
        small = (max(self.image.width // 8, 1), max(self.image.height // 8, 1))
        shade = Image.effect_noise(small, 9).resize(self.image.size, Image.BICUBIC)
        dark = Image.new("RGB", self.image.size, "#6d6553")
        edge = Image.new("L", self.image.size, 60)
        ImageDraw.Draw(edge).rectangle([28, 28, self.image.width - 28, self.image.height - 28], fill=0)
        edge = edge.filter(ImageFilter.GaussianBlur(20))
        self.image.paste(dark, (0, 0), edge)
        self.image.paste(dark, (0, 0), shade.point(lambda v: max(0, v - 128) // 2))
        self.draw = ImageDraw.Draw(self.image)

    def screw(self, x, y, r=0.0055):
        self.disc(x, y, r + 0.0012, "#6f6a5c")
        self.disc(x, y, r, ALUMINUM)
        a = dice.uniform(0, math.pi)
        self.line([(x - r * 0.8 * math.cos(a), y - r * 0.8 * math.sin(a)), (x + r * 0.8 * math.cos(a), y + r * 0.8 * math.sin(a))], 0.0014, "#4a4a46")

    def disc(self, x, y, r, color=None, line=None, width=0.0015):
        px, py = self.at(x, y)
        r *= self.k
        self.draw.ellipse([px - r, py - r, px + r, py + r], fill=color, outline=line, width=max(1, round(width * self.k)) if line else 0)

    def line(self, points, width=0.0016, color=INK):
        self.draw.line([self.at(*p) for p in points], fill=color, width=max(1, round(width * self.k)))

    def box(self, x, y, w, h, color=None, line=INK, width=0.0016, r=0.006):
        a, b = self.at(x - w / 2, y + h / 2), self.at(x + w / 2, y - h / 2)
        self.draw.rounded_rectangle([*a, *b], r * self.k, fill=color, outline=line, width=max(1, round(width * self.k)) if line else 0)

    def text(self, x, y, words, size=0.014, color=INK, face="sign", anchor="mm", turn=0):
        f = font(face, size * self.k * SCALE)
        if turn:
            box = f.getbbox(words)
            patch = Image.new("L", (box[2] + 20, box[3] + 20))
            ImageDraw.Draw(patch).text((10, 10), words, font=f, fill=255)
            patch = patch.rotate(turn, expand=True, resample=Image.BICUBIC)
            px, py = self.at(x, y)
            self.image.paste(Image.new("RGB", patch.size, color), (round(px - patch.width / 2), round(py - patch.height / 2)), patch)
        else:
            self.draw.text(self.at(x, y), words, font=f, fill=color, anchor=anchor)

    def ring(self, x, y, r, marks, start, sweep, long=0.012, labels=None, size=0.011, minor=0):
        """Marks round a dial. Angles run clockwise from the top, in degrees."""
        for i in range(marks * max(minor, 1) + 1 if sweep < 360 else marks * max(minor, 1)):
            part = i / (marks * max(minor, 1))
            a = math.radians(start + sweep * part)
            major = minor < 2 or i % minor == 0
            out = r + (long if major else long * 0.55)
            self.line([(x + r * math.sin(a), y + r * math.cos(a)), (x + out * math.sin(a), y + out * math.cos(a))], 0.0018 if major else 0.001)
        for i, words in enumerate(labels or []):
            a = math.radians(start + sweep * i / (len(labels) - (0 if sweep >= 360 else 1)))
            self.text(x + (r + long + size * 1.0) * math.sin(a), y + (r + long + size * 1.0) * math.cos(a), str(words), size)

    def group(self, x, y, w, h, title):
        """A ruled border with its name set into the top."""
        self.box(x, y, w, h, None, INK, 0.0014)
        long = font("sign", 0.012 * self.k * SCALE).getlength(title) / self.k + 0.02
        a, b = self.at(x - long / 2, y + h / 2 + 0.01), self.at(x + long / 2, y + h / 2 - 0.01)
        self.draw.rectangle([*a, *b], fill=self.color)
        self.text(x, y + h / 2, title, 0.012)

    def plate(self, x, y, w, h, words, size=0.014, color="#26282a", ink="#e4dfcd"):
        self.box(x, y, w, h, color, "#8b8a80", 0.0012, 0.003)
        self.text(x, y, words, size, ink)

    def done(self): return self.image.resize((round(self.w * DOTS), round(self.h * DOTS)), Image.LANCZOS)


def panels():
    made = {}
    # The antenna's controls
    p = made["antenna_slope"] = Panel(1.46, 0.44)
    p.text(0, 0.19, "ROOF ANTENNA   60 FT   REMOTE STEERING", 0.015)
    for x, name, labels in ((-0.44, "BEARING", [180 + i * 15 for i in range(24)]), (0.44, "HEIGHT", [0, 15, 30, 45, 60, 75, 90])):
        if name == "BEARING":
            labels = [f"{(v - 0) % 360:03d}" for v in labels][::2]
            p.ring(x, -0.025, 0.118, 36, 0, 360, 0.012, labels, 0.0115, 5)
        else:
            p.ring(x, -0.025, 0.118, 18, -135, 270, 0.012, labels, 0.013, 5)
        p.disc(x, -0.025, 0.112, "#8d8b80", INK)
        p.text(x + (0.215 if x < 0 else -0.215), -0.19, name, 0.018)
    p.box(0, 0.09, 0.42, 0.11, "#26282a", "#8b8a80", 0.0025)
    p.text(-0.1, 0.13, "BEARING", 0.011, "#e4dfcd"), p.text(0.1, 0.13, "HEIGHT", 0.011, "#e4dfcd")
    p.group(0, -0.09, 0.3, 0.15, "MAST")
    p.text(0, -0.145, "STOW", 0.013)
    p.text(0, -0.2, "180 IS SOUTH.  0 IS THE HORIZON.  90 IS STRAIGHT UP.", 0.0095)
    # The receiver
    p = made["receiver_upright"] = Panel(1.56, 0.42, SAND)
    p.text(-0.42, 0.185, "PANORAMA", 0.015), p.text(0.17, 0.185, "WAVEFORM", 0.015), p.text(0.565, 0.185, "SIGNAL", 0.015)
    p.box(-0.42, 0.005, 0.63, 0.325, "#2b2c2b", "#77756b", 0.003, 0.02), p.box(0.17, 0.005, 0.43, 0.325, "#2b2c2b", "#77756b", 0.003, 0.02)
    p.text(0.565, -0.09, "HEARD", 0.012), p.text(0.565, -0.185, "TYPE 11 RECEIVER", 0.012)
    p.text(-0.42, -0.185, "LOWER                    THE BRACKET IS WHAT YOU HEAR                    HIGHER", 0.0095)
    p = made["receiver_slope"] = Panel(1.56, 0.44)
    p.text(-0.5, 0.19, "CHART RECORDER", 0.014)
    p.box(-0.5, 0.0, 0.5, 0.32, "#2b2c2b", "#77756b", 0.003, 0.012)
    p.text(0.0, 0.195, "FREQUENCY   MEGACYCLES", 0.012)
    p.box(0, 0.152, 0.27, 0.062, "#26282a", "#8b8a80", 0.0025)
    p.ring(0, -0.05, 0.088, 50, 0, 360, 0.01, None, 0.01, 2)
    p.disc(0, -0.05, 0.083, "#8d8b80", INK)
    p.text(-0.155, -0.195, "LOWER", 0.012), p.text(0.155, -0.195, "HIGHER", 0.012)
    p.group(0.39, 0.02, 0.29, 0.3, "BANDWIDTH   KILOCYCLES")
    p.ring(0.39, -0.005, 0.054, 5, -120, 240, 0.012, [1000, 500, 250, 100, 50, 20], 0.0135)
    p.text(0.39, -0.112, "WIDE: FIND IT     NARROW: LIFT IT OUT", 0.0088)
    p.group(0.655, 0.02, 0.17, 0.3, "LOUDSPEAKER")
    p.ring(0.655, 0.07, 0.032, 10, -135, 270, 0.008)
    p.text(0.655, 0.005, "VOLUME", 0.011), p.text(0.655, -0.03, "ON", 0.011), p.text(0.655, -0.115, "OFF", 0.011)
    p.text(0.39, -0.195, "TAPE", 0.013, anchor="rm"), p.text(0.445, -0.195, "RECORD", 0.013, WINE, anchor="lm")
    # The tape recorder
    p = made["recorder_upright"] = Panel(0.76, 0.42, SAND)
    p.text(0, 0.193, "INSTRUMENT TAPE   30 IN/SEC", 0.013)
    for x in (-0.19, 0.19):
        p.disc(x, 0.03, 0.15, "#8d8b80", INK)
    p.box(0, -0.155, 0.3, 0.07, "#8d8b80", INK)
    p.text(-0.27, -0.185, "SUPPLY", 0.011), p.text(0.27, -0.185, "TAKE-UP", 0.011)
    p = made["recorder_slope"] = Panel(0.76, 0.44)
    p.group(0, 0.06, 0.62, 0.17, "TRANSPORT")
    p.text(-0.2, 0.005, "RECORD", 0.014, WINE), p.text(0, 0.005, "REWIND", 0.014), p.text(0.2, 0.005, "TAPE RUNS", 0.014)
    p.plate(0, -0.075, 0.62, 0.05, "ONE SIGNAL TO A REEL.  WRITE IT ON THE BOX.", 0.0135)
    p.text(0, -0.14, "THE FINISHED REEL GOES ON DRIVE 1 OF THE COMPUTER.", 0.011), p.text(0, -0.165, "THE COMPUTER WILL DRAW WHAT IS ON IT.", 0.011)
    # The answer panel
    p = made["answer_slope"] = Panel(1.16, 0.44)
    p.box(-0.165, 0.005, 0.67, 0.375, "#c9c2ab", INK, 0.0014)
    for c in range(8):
        p.text(-0.4385 + c * 0.078, 0.2, str(c + 1), 0.013)
    for r, name in enumerate(("HIGH", "", "", "", "LOW")):
        p.text(-0.54, 0.142 - r * 0.069, name, 0.0125)
        p.line([(-0.49, 0.142 - r * 0.069), (0.16, 0.142 - r * 0.069)], 0.001, "#8a8370")
    for c in range(8):
        p.line([(-0.4385 + c * 0.078, 0.18), (-0.4385 + c * 0.078, -0.17)], 0.001, "#8a8370")
    p.text(0.29, 0.2, "HEAR IT", 0.013), p.text(0.48, 0.2, "CLEAR", 0.013)
    p.text(0.385, -0.185, "SEND", 0.022, WINE)
    p.text(-0.165, -0.203, "EACH LAMP IS A TONE.  LEFT TO RIGHT, AS YOU READ.", 0.0105)
    p = made["answer_upright"] = Panel(1.16, 0.42, SAND)
    p.text(-0.36, 0.175, "TRANSMITTER", 0.016)
    p.text(0.26, 0.175, "ANSWERS TO DATE", 0.014)
    for x, name in ((0.13, "SENT"), (0.4, "RECEIVED")):
        p.box(x, 0.095, 0.2, 0.08, "#26282a", "#8b8a80", 0.0025)
        p.text(x, 0.035, name, 0.013)
    p.plate(0.26, -0.105, 0.52, 0.15, "", 0.013)
    for i, words in enumerate(("IT GOES WHERE THE ANTENNA POINTS.", "THERE IS NO WRONG ANSWER.", "PLEASE BE POLITE.")):
        p.text(0.26, -0.065 - i * 0.04, words, 0.0125, "#e4dfcd")
    # The computer
    p = made["desk_upright"] = Panel(2.1, 0.5, SAND)
    p.text(-0.83, 0.222, "HALVERSON 60", 0.024, WINE), p.text(-0.38, 0.222, "AUTOMATIC CALCULATOR   OPERATOR'S CONSOLE", 0.0125)
    p.box(-0.5, -0.01, 0.98, 0.4, "#2b2c2b", "#77756b", 0.003, 0.012)
    p.box(0.52, 0.0, 0.54, 0.49, "#2b2c2b", "#77756b", 0.003, 0.03)
    p.text(0.91, 0.19, "PICTURE", 0.016), p.text(0.91, 0.165, "TUBE", 0.016)
    for i, words in enumerate(("Every pulse on", "the tape is one", "dot. The dots go", "left to right, in", "rows. Nobody has", "said how long", "a row is.")):
        p.text(0.91, 0.095 - i * 0.028, words, 0.0115, face="typed")
    p = made["desk_slope"] = Panel(2.1, 0.44)
    p.group(-0.62, 0.01, 0.8, 0.3, "SWITCH REGISTER")
    for i in range(8):
        x = -0.95 + i * 0.094
        p.text(x, 0.1, str(2 ** (7 - i)), 0.015)
        p.line([(x, 0.085), (x, 0.055)], 0.001)
    p.text(-0.85, -0.12, "ADD", 0.014), p.text(-0.62, -0.12, "CLEAR", 0.014), p.text(-0.39, -0.12, "LAMP TEST", 0.014)
    p.box(-0.05, 0.05, 0.27, 0.085, "#26282a", "#8b8a80", 0.0025), p.text(-0.05, 0.115, "TOTAL", 0.014)
    p.group(0.55, 0.01, 0.8, 0.37, "PICTURE CONTROL")
    for x, name in ((0.27, "PULSES"), (0.55, "WIDTH"), (0.83, "LEFT OVER")):
        p.box(x, 0.105, 0.2, 0.07, "#26282a", "#8b8a80", 0.0025), p.text(x, 0.158, name, 0.014)
    p.ring(0.55, -0.055, 0.076, 32, -150, 300, 0.01, [8, 16, 24, 32, 40], 0.012, 1)
    p.disc(0.55, -0.055, 0.072, "#8d8b80", INK)
    p.text(0.83, -0.12, "PRINT", 0.014), p.text(0.27, -0.02, "WHEN THE", 0.0105), p.text(0.27, -0.042, "WIDTH IS RIGHT,", 0.0105), p.text(0.27, -0.064, "THE LEFT EDGE", 0.0105), p.text(0.27, -0.086, "STANDS UP.", 0.0105)
    # Smaller plates
    p = made["meter"] = Panel(0.24, 0.17, "#f0ead8", False)
    for i in range(11):
        a = math.radians(-50 + i * 10)
        for r, out in ((0.105, 0.12 if i % 5 else 0.126),):
            p.line([(r * math.sin(a), -0.055 + r * math.cos(a)), (out * math.sin(a), -0.055 + out * math.cos(a))], 0.002, WINE if i > 7 else INK)
        if i % 2 == 0:
            p.text(0.139 * math.sin(a), -0.055 + 0.137 * math.cos(a), str(i), 0.0125)
    p.text(0, -0.012, "LOUDER THAN THE SKY", 0.0085)
    p = made["halverson"] = Panel(0.62, 0.1, "#26282a")
    p.text(-0.1, 0, "HALVERSON", 0.036, "#e4dfcd"), p.text(0.21, 0, "60", 0.044, "#e0b01c")
    p = made["drive"] = Panel(0.62, 0.09, SAND)
    p.text(-0.16, 0, "TAPE DRIVE", 0.02), p.text(0.03, 0.018, "READY", 0.0105), p.text(0.13, 0.018, "SELECT", 0.0105), p.text(0.23, 0.018, "REWIND", 0.0105)
    p = made["volts"] = Panel(0.28, 0.12, "#e0b01c")
    p.text(0, 0.03, "480 VOLTS", 0.022, WINE), p.text(0, -0.005, "WARM INSIDE", 0.016, WINE), p.text(0, -0.036, "SHUT THE DOOR AFTER YOU", 0.0105, WINE)
    p = made["reader"] = Panel(0.5, 0.07, "#26282a")
    p.text(0, 0.012, "CARD READER", 0.017, "#e4dfcd"), p.text(0, -0.016, "ONE CARD AT A TIME, ANY CARD", 0.0098, "#e4dfcd")
    p = made["printer"] = Panel(0.7, 0.08, "#26282a")
    p.text(0, 0, "LINE PRINTER   600 LINES A MINUTE", 0.017, "#e4dfcd")
    p = made["punch"] = Panel(0.5, 0.07, "#26282a")
    p.text(0, 0.012, "KEY PUNCH", 0.017, "#e4dfcd"), p.text(0, -0.016, "PLEASE TYPE.  CAPITALS ONLY.", 0.0098, "#e4dfcd")
    p = made["teleprinter"] = Panel(0.36, 0.06, "#26282a")
    p.text(0, 0, "ROOF STATION   LINE 2", 0.014, "#e4dfcd")
    p = made["dictation"] = Panel(0.2, 0.05, SAND, False)
    p.text(0, 0.008, "DICTATION", 0.0125), p.text(0, -0.012, "PLAY      NEXT", 0.0095)
    p = made["radio"] = Panel(0.24, 0.1, "#ead9ac", False)
    p.line([(-0.1, 0), (0.1, 0)], 0.0015, WINE)
    for i in range(21):
        p.line([(-0.1 + i * 0.01, 0), (-0.1 + i * 0.01, 0.012 if i % 5 == 0 else 0.007)], 0.0012)
    for i, words in enumerate((55, 70, 90, 120, 160)):
        p.text(-0.1 + i * 0.05, 0.027, str(words), 0.011)
    p.text(0, -0.025, "Lindqvist", 0.02, WINE, "script")
    p = made["globe_ring"] = Panel(0.5, 0.03, "#b18a45", False)
    for i in range(49):
        p.line([(-0.24 + i * 0.01, 0.015), (-0.24 + i * 0.01, 0.002 if i % 4 else -0.004)], 0.001)
    p = made["card"] = Panel(0.187, 0.083, "#e8dcb8", False)
    for c in range(40):
        for r in range(10):
            p.text(-0.086 + c * 0.0044, 0.022 - r * 0.0062, str(r), 0.0032, "#a08a5a")
        for r in dice.sample(range(-1, 10), dice.choice((1, 1, 2))):
            if c % 9 != 8:
                p.box(-0.086 + c * 0.0044, 0.022 - r * 0.0062, 0.0024, 0.0048, "#4a4030", None, r=0)
    p.draw.polygon([p.at(-0.0935, 0.0415), p.at(-0.082, 0.0415), p.at(-0.0935, 0.022)], fill="#4a4030")
    p = made["clock"] = Panel(0.34, 0.34, "#f0ead8", False)
    p.disc(0, 0, 0.165, "#f0ead8", INK, 0.003)
    p.ring(0, 0, 0.145, 24, 0, 360, 0.012, None, 0.012, 4)
    for i in range(24):
        a = math.radians(i * 15)
        p.text(0.124 * math.sin(a), 0.124 * math.cos(a), str(i), 0.0135 if i % 2 == 0 else 0.0095)
    p.text(0, 0.055, "STAR TIME", 0.013), p.text(0, -0.055, "GAINS 4 MINUTES A DAY", 0.0075), p.text(0, -0.07, "ON EVERYONE", 0.0075)
    p = made["library"] = Panel(1.04, 0.07, "#26282a")
    p.text(0, 0, "TAPE LIBRARY   THINGS HEARD ONCE", 0.02, "#e4dfcd")
    p = made["beam"] = Panel(0.24, 0.17, "#f0ead8", False)
    p.text(0, 0.05, "ANTENNA", 0.014), p.text(0, -0.052, "MOVING      ON", 0.0105)
    p.text(0, -0.07, "TARGET LAMP IS A GUESS", 0.0075)
    pack(made)


def pack(made):
    wide = 2112
    x = y = tall = 0
    places = {}
    order = sorted(made.items(), key=lambda item: -item[1].h)
    images = {}
    for name, panel in order:
        image = images[name] = panel.done()
        w, h = image.width + 8, image.height + 8
        if x + w > wide:
            x, y, tall = 0, y + tall, 0
        places[name] = (x + 4, y + 4)
        x, tall = x + w, max(tall, h)
    high = math.ceil((y + tall) / 4) * 4
    sheet = Image.new("RGB", (wide, high), IVORY)
    for name, image in images.items():
        px, py = places[name]
        sheet.paste(image.resize((image.width + 8, image.height + 8)), (px - 4, py - 4)) # So that smaller copies don't bleed
        sheet.paste(image, (px, py))
    sheet.save(OUT / "panels.webp", quality=90, method=6)
    table = {name: {"size": [made[name].w, made[name].h],
                    "from": [round(places[name][0] / wide, 6), round(places[name][1] / high, 6)],
                    "to": [round((places[name][0] + images[name].width) / wide, 6), round((places[name][1] + images[name].height) / high, 6)]} for name in sorted(made)}
    (ROOT / "data/secret_lab/signals_panels.json").write_text(json.dumps(table, indent=1) + "\n")
    print("panels", sheet.size)


# Hours, degrees and brightness. Positions are good to about a tenth of a degree.
STARS = {
    "Betelgeuse": (5.919, 7.41, 0.5), "Rigel": (5.242, -8.2, 0.1), "Bellatrix": (5.419, 6.35, 1.6), "Mintaka": (5.533, -0.3, 2.2), "Alnilam": (5.604, -1.2, 1.7), "Alnitak": (5.679, -1.94, 1.8), "Saiph": (5.796, -9.67, 2.1),
    "Meissa": (5.585, 9.93, 3.5), "Aldebaran": (4.599, 16.51, 0.9), "Elnath": (5.438, 28.61, 1.7), "ZetaTau": (5.627, 21.14, 3.0), "Ain": (4.477, 19.18, 3.5), "GammaTau": (4.33, 15.63, 3.6), "LambdaTau": (4.011, 12.49, 3.4), "Alcyone": (3.791, 24.1, 2.9), "Atlas": (3.819, 24.05, 3.6), "Electra": (3.748, 24.11, 3.7), "Maia": (3.763, 24.37, 3.9), "Merope": (3.772, 23.95, 4.2),
    "Hamal": (2.12, 23.46, 2.0), "Sheratan": (1.911, 20.81, 2.6), "Mesarthim": (1.892, 19.29, 3.9), "41Ari": (2.833, 27.26, 3.6), "Mothallah": (1.885, 29.58, 3.4), "BetaTri": (2.159, 34.99, 3.0), "GammaTri": (2.289, 33.85, 4.0),
    "Menkar": (3.038, 4.09, 2.5), "GammaCet": (2.722, 3.24, 3.5), "DeltaCet": (2.658, 0.33, 4.1), "Mira": (2.322, -2.98, 3.0), "ZetaCet": (1.858, -10.34, 3.7), "TauCet": (1.734, -15.94, 3.5), "EtaCet": (1.143, -10.18, 3.4), "ThetaCet": (1.4, -8.18, 3.6), "Diphda": (0.726, -17.99, 2.0), "IotaCet": (0.324, -8.82, 3.6),
    "AlphaPsc": (2.034, 2.76, 3.8), "EtaPsc": (1.525, 15.35, 3.6), "OmicronPsc": (1.757, 9.16, 4.3), "EpsilonPsc": (1.049, 7.89, 4.3), "DeltaPsc": (0.811, 7.59, 4.4), "OmegaPsc": (23.988, 6.86, 4.0), "IotaPsc": (23.666, 5.63, 4.1), "GammaPsc": (23.286, 3.28, 3.7), "NuPsc": (1.69, 5.49, 4.4),
    "Alpheratz": (0.14, 29.09, 2.1), "Scheat": (23.063, 28.08, 2.4), "Markab": (23.079, 15.21, 2.5), "Algenib": (0.221, 15.18, 2.8), "Enif": (21.736, 9.88, 2.4), "Biham": (22.17, 6.2, 3.5), "Homam": (22.691, 10.83, 3.4), "Matar": (22.717, 30.22, 2.9), "Mirach": (1.162, 35.62, 2.1), "DeltaAnd": (0.655, 30.86, 3.3), "Almach": (2.065, 42.33, 2.1),
    "SadAlMelik": (22.096, -0.32, 2.9), "SadAlSuud": (21.526, -5.57, 2.9), "Skat": (22.911, -15.82, 3.3), "ZetaAqr": (22.48, -0.02, 3.7), "GammaAqr": (22.361, -1.39, 3.8), "LambdaAqr": (22.877, -7.58, 3.7), "Albali": (20.795, -9.5, 3.8), "Fomalhaut": (22.961, -29.62, 1.2), "BetaPsA": (22.525, -32.35, 4.3), "EpsilonPsA": (22.678, -27.04, 4.2),
    "DenebAlgedi": (21.784, -16.13, 2.8), "Nashira": (21.668, -16.66, 3.7), "Dabih": (20.35, -14.78, 3.1), "Algedi": (20.301, -12.54, 3.6), "ZetaCap": (21.444, -22.41, 3.7), "PsiCap": (20.768, -25.27, 4.1), "OmegaCap": (20.863, -26.92, 4.1), "ThetaCap": (21.099, -17.23, 4.1),
    "Altair": (19.846, 8.87, 0.8), "Tarazed": (19.771, 10.61, 2.7), "Alshain": (19.922, 6.41, 3.7), "DeltaAql": (19.425, 3.11, 3.4), "ThetaAql": (20.188, -0.82, 3.2), "ZetaAql": (19.09, 13.86, 3.0), "LambdaAql": (19.104, -4.88, 3.4),
    "Deneb": (20.69, 45.28, 1.3), "Sadr": (20.37, 40.26, 2.2), "Gienah": (20.77, 33.97, 2.5), "DeltaCyg": (19.75, 45.13, 2.9), "Albireo": (19.512, 27.96, 3.1), "EtaCyg": (19.938, 35.08, 3.9), "ZetaCyg": (21.216, 30.23, 3.2), "Vega": (18.616, 38.78, 0.0), "Sulafat": (18.982, 32.69, 3.2), "Sheliak": (18.835, 33.36, 3.5),
    "Rotanev": (20.626, 14.6, 3.6), "Sualocin": (20.661, 15.91, 3.8), "GammaDel": (20.777, 16.12, 3.9), "DeltaDel": (20.724, 15.07, 4.4), "EpsilonDel": (20.553, 11.3, 4.0),
    "Cursa": (5.131, -5.09, 2.8), "NuEri": (4.605, -3.35, 3.9), "OmicronEri": (4.198, -6.84, 4.0), "Zaurak": (3.967, -13.51, 3.0), "DeltaEri": (3.721, -9.76, 3.5), "EpsilonEri": (3.549, -9.46, 3.7), "EtaEri": (2.94, -8.9, 3.9), "Tau4Eri": (3.325, -21.76, 3.7), "Acamar": (2.971, -40.3, 3.2),
    "Arneb": (5.545, -17.82, 2.6), "Nihal": (5.471, -20.76, 2.8), "EpsilonLep": (5.091, -22.37, 3.2), "MuLep": (5.216, -16.21, 3.3), "GammaLep": (5.741, -22.45, 3.6), "Ankaa": (0.438, -42.31, 2.4), "Sirius": (6.752, -16.72, -1.5), "Mirzam": (6.378, -17.96, 2.0), "Procyon": (7.655, 5.22, 0.4), "Gomeisa": (7.453, 8.29, 2.9),
    "Castor": (7.577, 31.89, 1.6), "Pollux": (7.755, 28.03, 1.1), "Alhena": (6.629, 16.4, 1.9), "Mebsuta": (6.732, 25.13, 3.0), "Tejat": (6.383, 22.51, 2.9), "Wasat": (7.335, 21.98, 3.5), "Capella": (5.278, 46.0, 0.1), "Menkalinan": (5.992, 44.95, 1.9), "ThetaAur": (5.995, 37.21, 2.6), "Hassaleh": (4.95, 33.17, 2.7),
    "Mirfak": (3.405, 49.86, 1.8), "Algol": (3.136, 40.96, 2.1), "EpsilonPer": (3.964, 40.01, 2.9), "ZetaPer": (3.902, 31.88, 2.9), "Caph": (0.153, 59.15, 2.3), "Schedar": (0.675, 56.54, 2.2), "GammaCas": (0.945, 60.72, 2.5), "Ruchbah": (1.43, 60.24, 2.7), "Segin": (1.907, 63.67, 3.4), "Polaris": (2.53, 89.26, 2.0),
    "Dubhe": (11.062, 61.75, 1.8), "Merak": (11.031, 56.38, 2.4), "Phecda": (11.897, 53.69, 2.4), "Megrez": (12.257, 57.03, 3.3), "Alioth": (12.9, 55.96, 1.8), "Mizar": (13.399, 54.93, 2.2), "Alkaid": (13.792, 49.31, 1.9), "Kochab": (14.845, 74.16, 2.1), "Regulus": (10.139, 11.97, 1.4), "Algieba": (10.333, 19.84, 2.0), "Zosma": (11.235, 20.52, 2.6), "Denebola": (11.818, 14.57, 2.1), "Chertan": (11.237, 15.43, 3.3),
    "Spica": (13.42, -11.16, 1.0), "Porrima": (12.694, -1.45, 2.7), "Arcturus": (14.261, 19.18, 0.0), "Izar": (14.75, 27.07, 2.4), "Muphrid": (13.911, 18.4, 2.7), "Alphecca": (15.578, 26.71, 2.2), "Antares": (16.49, -26.43, 1.0), "Dschubba": (16.006, -22.62, 2.3), "Graffias": (16.091, -19.81, 2.6), "Shaula": (17.56, -37.1, 1.6), "Sargas": (17.622, -43.0, 1.9), "EpsilonSco": (16.836, -34.29, 2.3), "KausAustralis": (18.403, -34.38, 1.8), "Nunki": (18.921, -26.3, 2.0), "KausMedia": (18.35, -29.83, 2.7), "Ascella": (19.043, -29.88, 2.6), "KausBorealis": (18.466, -25.42, 2.8),
    "Rasalhague": (17.582, 12.56, 2.1), "Kornephoros": (16.504, 21.49, 2.8), "ZetaHer": (16.688, 31.6, 2.8), "PiHer": (17.251, 36.81, 3.2), "Eltanin": (17.943, 51.49, 2.2), "Rastaban": (17.507, 52.3, 2.8), "Canopus": (6.399, -52.7, -0.7), "Achernar": (1.629, -57.24, 0.5), "Acrux": (12.443, -63.1, 0.8), "Gacrux": (12.519, -57.11, 1.6), "Mimosa": (12.795, -59.69, 1.3), "DeltaCru": (12.252, -58.75, 2.8), "Rigil": (14.66, -60.83, -0.3), "Hadar": (14.064, -60.37, 0.6), "Alnair": (22.137, -46.96, 1.7), "Peacock": (20.427, -56.74, 1.9), "Alphard": (9.46, -8.66, 2.0), "Gienah2": (12.263, -17.54, 2.6), "Algorab": (12.498, -16.52, 2.9), "Kraz": (12.573, -23.4, 2.6), "Minkar": (12.169, -22.62, 3.0), "Adhara": (6.977, -28.97, 1.5), "Wezen": (7.14, -26.39, 1.8),
}
LINES = """Betelgeuse-Bellatrix-Mintaka-Alnilam-Alnitak-Betelgeuse Mintaka-Rigel-Saiph-Alnitak Betelgeuse-Meissa-Bellatrix
Elnath-Ain-GammaTau-Aldebaran-ZetaTau GammaTau-LambdaTau 41Ari-Hamal-Sheratan-Mesarthim Mothallah-BetaTri-GammaTri-Mothallah
Menkar-GammaCet-DeltaCet-Mira-ZetaCet-ThetaCet-EtaCet-IotaCet ZetaCet-TauCet-Diphda-EtaCet
EtaPsc-OmicronPsc-AlphaPsc-NuPsc-EpsilonPsc-DeltaPsc-OmegaPsc-IotaPsc-GammaPsc
Alpheratz-Scheat-Markab-Algenib-Alpheratz Markab-Homam-Biham-Enif Scheat-Matar Alpheratz-DeltaAnd-Mirach-Almach
Albali-SadAlSuud-SadAlMelik-GammaAqr-ZetaAqr-LambdaAqr-Skat Fomalhaut-EpsilonPsA-BetaPsA-Fomalhaut
Algedi-Dabih-PsiCap-OmegaCap-ZetaCap-Nashira-DenebAlgedi-ThetaCap-Dabih Tarazed-Altair-Alshain ZetaAql-Altair-DeltaAql-LambdaAql Altair-ThetaAql
Deneb-Sadr-EtaCyg-Albireo DeltaCyg-Sadr-Gienah-ZetaCyg Vega-Sheliak-Sulafat-Vega EpsilonDel-Rotanev-Sualocin-GammaDel-DeltaDel-Rotanev
Cursa-NuEri-OmicronEri-Zaurak-DeltaEri-EpsilonEri-EtaEri-Tau4Eri-Acamar Arneb-Nihal-EpsilonLep-MuLep-Arneb Nihal-GammaLep Mirzam-Sirius-Wezen-Adhara Procyon-Gomeisa
Castor-Pollux-Wasat-Alhena Castor-Mebsuta-Tejat Capella-Menkalinan-ThetaAur-Elnath-Hassaleh-Capella Mirfak-Algol Mirfak-EpsilonPer-ZetaPer Caph-Schedar-GammaCas-Ruchbah-Segin
Dubhe-Merak-Phecda-Megrez-Dubhe Megrez-Alioth-Mizar-Alkaid Regulus-Algieba-Zosma-Denebola-Chertan-Regulus Spica-Porrima Muphrid-Arcturus-Izar
Graffias-Dschubba-Antares-EpsilonSco-Sargas-Shaula KausAustralis-KausMedia-KausBorealis-Nunki-Ascella-KausAustralis Kornephoros-ZetaHer-PiHer Eltanin-Rastaban Acrux-Gacrux Mimosa-DeltaCru Rigil-Hadar Gienah2-Algorab-Kraz-Minkar-Gienah2""".split()
LATITUDE, STAR_TIME = 40.75, 1.55 # Ten at night on November 14


def look(ra, dec):
    """Bearing and height in degrees."""
    h, d, f = math.radians((STAR_TIME - ra) * 15), math.radians(dec), math.radians(LATITUDE)
    height = math.asin(math.sin(f) * math.sin(d) + math.cos(f) * math.cos(d) * math.cos(h))
    bearing = math.atan2(-math.cos(d) * math.sin(h), math.sin(d) * math.cos(f) - math.cos(d) * math.cos(h) * math.sin(f))
    return math.degrees(bearing) % 360, math.degrees(height)


def chart():
    w, h, k = 2048, 1024, 2
    image = Image.new("RGB", (w * k, h * k), "#1a2b3f")
    d = ImageDraw.Draw(image)
    left, right, top, bottom = 70 * k, (w - 70) * k, 90 * k, (h - 80) * k
    def spot(bearing, height): return (left + (bearing - 90) / 180 * (right - left), bottom - height / 90 * (bottom - top))
    for v in range(90, 271, 10):
        d.line([spot(v, 0), spot(v, 90)], fill="#3d5570" if v % 30 else "#5d7894", width=k * (1 if v % 30 else 2))
        x, y = spot(v, 0)
        d.text((x, y + 12 * k), {90: "EAST 90", 180: "SOUTH 180", 270: "WEST 270"}.get(v, str(v)), font=font("sign", (26 if v % 90 == 0 else 20) * k), fill="#e4dfcd", anchor="mt")
    for v in range(0, 91, 10):
        d.line([spot(90, v), spot(270, v)], fill="#3d5570" if v % 30 else "#5d7894", width=k * (1 if v % 30 else 2))
        x, y = spot(90, v)
        d.text((x - 10 * k, y), str(v), font=font("sign", 20 * k), fill="#e4dfcd", anchor="rm")
    # The Milky Way, as a paler band
    haze = Image.new("L", image.size, 0)
    hd = ImageDraw.Draw(haze)
    for i in range(3600):
        l = math.radians(dice.uniform(0, 360))
        b = math.radians(dice.gauss(0, 6))
        # From galactic to equatorial
        ngp_ra, ngp_dec, node = math.radians(192.86), math.radians(27.13), math.radians(122.93)
        dec = math.asin(math.sin(ngp_dec) * math.sin(b) + math.cos(ngp_dec) * math.cos(b) * math.cos(node - l))
        ra = ngp_ra + math.atan2(math.cos(b) * math.sin(node - l), math.cos(ngp_dec) * math.sin(b) - math.sin(ngp_dec) * math.cos(b) * math.cos(node - l))
        az, el = look(math.degrees(ra) / 15, math.degrees(dec))
        if 90 < az < 270 and 0 < el < 88:
            x, y = spot(az, el)
            r = dice.uniform(12, 34) * k
            hd.ellipse([x - r, y - r, x + r, y + r], fill=70)
    image.paste(Image.new("RGB", image.size, "#6f87a0"), (0, 0), haze.filter(ImageFilter.GaussianBlur(26 * k)).point(lambda v: v // 2))
    d = ImageDraw.Draw(image)
    for chain in LINES:
        names = chain.split("-")
        for a, b in zip(names, names[1:]):
            (az, el), (bz, fl) = look(*STARS[a][:2]), look(*STARS[b][:2])
            if min(el, fl) > 0 and max(el, fl) < 86 and 90 < az < 270 and 90 < bz < 270 and abs(az - bz) < 60:
                d.line([spot(az, el), spot(bz, fl)], fill="#7d93a8", width=2 * k)
    for name, (ra, dec, mag) in STARS.items():
        az, el = look(ra, dec)
        if 90 < az < 270 and 0 < el < 89:
            x, y = spot(az, el)
            r = max(2.2, 7.6 - 1.5 * mag) * k
            d.ellipse([x - r, y - r, x + r, y + r], fill="#f6efda")
            if mag < 1.3 or name in ("Diphda", "Alcyone", "Hamal", "Enif", "Markab", "Menkar"):
                shown = "Pleiades" if name == "Alcyone" else name
                d.text((x + r + 7 * k, y - 4 * k), shown, font=font("serif_italic", 22 * k), fill="#cfd6d8", anchor="lb")
    # Pencil: where Dr. Halasz has heard something
    for source in SOURCES:
        if source.get("circled"):
            x, y = spot(*source["circled"])
            for i in range(3):
                r = (52 + dice.uniform(-3, 3)) * k
                d.ellipse([x - r + dice.uniform(-6, 6) * k, y - r + dice.uniform(-5, 5) * k, x + r, y + r], outline="#e0b01c", width=2 * k)
            d.text((x + 50 * k, y - 48 * k), source["letter"], font=font("hand", 74 * k), fill="#e0b01c", anchor="lm")
            if source["id"] == "tick":
                d.text((x, y + 66 * k), "ticks. a clock?", font=font("hand", 36 * k), fill="#e0b01c", anchor="mm")
    d.text((w * k // 2, 44 * k), "THE SOUTHERN SKY AT TEN O'CLOCK, NOVEMBER 14, AS SEEN FROM THE ROOF", font=font("sign", 32 * k), fill="#e4dfcd", anchor="mm")
    image.resize((w, h), Image.LANCZOS).save(OUT / "chart.webp", quality=90, method=6)


def globe():
    w, h, k = 1536, 768, 2
    image = Image.new("RGB", (w * k, h * k), "#dccfa6")
    shade = Image.effect_noise((w // 6, h // 6), 24).resize(image.size, Image.BICUBIC)
    image.paste(Image.new("RGB", image.size, "#a88f5c"), (0, 0), shade.point(lambda v: max(0, v - 118)))
    d = ImageDraw.Draw(image)
    def spot(ra, dec): return ((1 - ra / 24) * w * k, (90 - dec) / 180 * h * k) # Seen from outside
    for hour in range(24):
        d.line([spot(hour, 80), spot(hour, -80)], fill="#b39a66", width=k)
    for dec in range(-75, 76, 15):
        d.line([spot(0, dec), spot(24, dec)], fill="#8f1f5c" if dec == 0 else "#b39a66", width=k * (3 if dec == 0 else 1))
    sun = [spot(i / 10, math.degrees(math.asin(math.sin(math.radians(23.4)) * math.sin(math.radians(i * 1.5))))) for i in range(241)]
    d.line(sorted(sun), fill="#e0b01c", width=3 * k)
    for chain in LINES:
        names = chain.split("-")
        for a, b in zip(names, names[1:]):
            if abs(STARS[a][0] - STARS[b][0]) < 12:
                d.line([spot(*STARS[a][:2]), spot(*STARS[b][:2])], fill="#6b5836", width=2 * k)
    for ra, dec, mag in STARS.values():
        x, y = spot(ra, dec)
        r = max(1.8, 6.5 - 1.2 * mag) * k
        s = 1 / max(math.cos(math.radians(dec)), 0.2)
        d.ellipse([x - r * s, y - r, x + r * s, y + r], fill="#2b2822")
    image.resize((w, h), Image.LANCZOS).save(OUT / "globe.webp", quality=88, method=6)


def board():
    w, h = 1536, 896
    image = Image.new("RGB", (w, h), "#2c3a34")
    d = ImageDraw.Draw(image)
    smear = Image.effect_noise((w // 24, h // 90), 60).resize((w, h), Image.BICUBIC).point(lambda v: max(0, v - 112) // 2)
    image.paste(Image.new("RGB", (w, h), "#8a968e"), (0, 0), smear)
    chalk, pale, pink = "#e8e6da", "#aab5ab", "#e2a5c4"
    def say(x, y, words, size=58, color=chalk, anchor="lm"): d.text((x, y), words, font=font("hand", size), fill=color, anchor=anchor)
    say(60, 70, "What a message wants", 82)
    d.line([(60, 118), (700, 124)], fill=chalk, width=4)
    for i, words in enumerate(("1.  Point the antenna.", "2.  Tune.  Wide first, then narrow.", "3.  Tape it.", "4.  Let the computer draw it.", "5.  LOOK at it.  (Iwo: slowly)", "6.  Answer.")):
        say(70, 190 + i * 74, words, 58)
    say(70, 660, "437  =  19 x 23", 66), say(70, 740, "221  =  13 x 17", 66)
    d.line([(70, 785), (430, 790)], fill=pink, width=5)
    say(70, 834, "two ways to fold it.  one is right.", 48, pink)
    # The same dots folded wrongly and rightly
    def dots(x, y, rows, step, color):
        for r, row in enumerate(rows):
            for c, v in enumerate(row):
                if v == "#":
                    d.ellipse([x + c * step, y + r * step, x + c * step + step * 0.7, y + r * step + step * 0.7], fill=color)
    small = ["#.......#", "#...#...#", "#..###..#", "#.#####.#", "#...#...#", "#...#...#", "#########"]
    run = "".join(small)
    dots(880, 110, [run[i:i + 8] for i in range(0, len(run), 8)], 30, pale), dots(1200, 110, small, 30, chalk)
    say(1000, 390, "8 wide", 48, pale, "mm"), say(1335, 390, "9 wide", 48, chalk, "mm")
    d.line([(1180, 90), (1200, 340)], fill=pink, width=4)
    say(1190, 440, "the edge stands up!", 50, pink, "mm")
    say(880, 540, "Nov 14.  Everybody home by six.", 56), say(880, 615, "Set left ON.  Loudspeaker ON.", 56), say(880, 690, "Chair left OUT.", 56)
    say(880, 800, "Do we say hello first?      L.V.", 50, pale), say(880, 856, "We have been.  1,914 times.   I.H.", 50, chalk)
    image.save(OUT / "board.webp", quality=88, method=6)


def poster():
    """The way a signal goes through the room, for new people."""
    w, h = 1440, 1040
    image = Image.new("RGB", (w, h), "#e6dfc6")
    d = ImageDraw.Draw(image)
    def say(x, y, words, size, color=INK, face="bold"): d.text((x, y), words, font=font(face, size), fill=color, anchor="mm")
    d.rectangle([0, 0, w, 170], fill="#8f1f5c")
    say(w / 2, 88, "HOW A SIGNAL GETS TO THE OTHER SIDE OF THE ROOM", 58, "#e6dfc6")
    def arrow(x, y, to_x, to_y):
        d.line([(x, y), (to_x, to_y)], fill=WINE, width=9)
        a = math.atan2(to_y - y, to_x - x)
        d.polygon([(to_x + 26 * math.cos(a), to_y + 26 * math.sin(a))] + [(to_x + 20 * math.cos(a + s), to_y + 20 * math.sin(a + s)) for s in (2.0, -2.0)], fill=WINE)
    names = (("ANTENNA", "points"), ("RECEIVER", "listens"), ("RECORDER", "remembers"), ("DRIVE 1", "reads"), ("PICTURE TUBE", "draws"), ("YOU", "look"))
    for i, (name, does) in enumerate(names):
        x, y = 260 + (i % 3) * 460, 400 + (i // 3) * 405
        d.ellipse([x - 122, y - 132, x + 122, y + 112], fill="#cfc4a0", outline=INK, width=5)
        if i == 0:
            d.pieslice([x - 80, y - 110, x + 80, y + 50], 20, 200, fill="#8d8b80", outline=INK, width=5)
            d.line([(x + 5, y - 20), (x + 48, y - 88)], fill=INK, width=6), d.line([(x - 24, y + 40), (x - 40, y + 86), (x + 30, y + 86), (x, y + 44)], fill=INK, width=7)
        elif i == 1:
            d.rounded_rectangle([x - 84, y - 66, x + 84, y + 56], 12, fill="#26382e", outline=INK, width=6)
            d.line([(x - 72 + j * 4, y - 6 - 44 * math.exp(-((j - 20) / 3.2) ** 2) + dice.uniform(-4, 4) + 20) for j in range(37)], fill="#7dffa0", width=5)
        elif i == 2:
            for side in (-1, 1):
                d.ellipse([x + side * 50 - 42, y - 62, x + side * 50 + 42, y + 22], fill="#3a2620", outline=INK, width=5), d.ellipse([x + side * 50 - 14, y - 34, x + side * 50 + 14, y - 6], fill="#e6dfc6")
            d.line([(x - 82, y), (x - 40, y + 56), (x + 40, y + 56), (x + 82, y)], fill=INK, width=5)
        elif i == 3:
            d.rounded_rectangle([x - 56, y - 100, x + 56, y + 84], 8, fill="#b9a681", outline=INK, width=6)
            d.rectangle([x - 44, y - 84, x + 44, y + 10], fill="#26282a")
            for side in (-1, 1): d.ellipse([x + side * 21 - 19, y - 62, x + side * 21 + 19, y - 24], fill="#b4b6b4")
        elif i == 4:
            d.rounded_rectangle([x - 76, y - 84, x + 76, y + 62], 22, fill="#2a2413", outline=INK, width=6)
            for r, row in enumerate(("#.....#", "#..#..#", "#.###.#", "#..#..#", "#.#.#.#", "#######")):
                for c, v in enumerate(row):
                    if v == "#": d.ellipse([x - 58 + c * 17, y - 62 + r * 18, x - 45 + c * 17, y - 49 + r * 18], fill="#ffb347")
        else:
            d.ellipse([x - 88, y - 56, x + 88, y + 36], fill="#f4efdd", outline=INK, width=6), d.ellipse([x - 38, y - 48, x + 38, y + 28], fill="#5b6a5a", outline=INK, width=4), d.ellipse([x - 17, y - 27, x + 17, y + 7], fill=INK)
        say(x, y + 146, name, 40), say(x, y + 186, does, 34, WINE, "serif_italic")
        if i % 3 < 2: arrow(x + 150, y, x + 290, y)
    d.line([(1180, 606), (1180, 630), (260, 630), (260, 640)], fill=WINE, width=9)
    arrow(260, 630, 260, 642)
    image = image.filter(ImageFilter.GaussianBlur(0.6))
    image.save(OUT / "poster.webp", quality=88, method=6)


def photo():
    """The antenna on the roof with the moon behind it, as an old print."""
    w, h = 1024, 768
    image = Image.new("L", (w, h))
    d = ImageDraw.Draw(image)
    for y in range(h): d.line([(0, y), (w, y)], fill=int(22 + 88 * (y / h) ** 2.2))
    for i in range(330):
        x, y = dice.uniform(0, w), dice.uniform(0, h * 0.7)
        d.ellipse([x, y, x + dice.choice((1, 1, 2, 3)), y + 2], fill=dice.randint(90, 240))
    glow = Image.new("L", (w, h))
    ImageDraw.Draw(glow).ellipse([640, 70, 900, 330], fill=120)
    image.paste(230, (0, 0), glow.filter(ImageFilter.GaussianBlur(60)).point(lambda v: v // 2))
    d.ellipse([690, 120, 850, 280], fill=232)
    for x, y, r in ((740, 170, 22), (790, 215, 30), (760, 240, 14), (806, 165, 15), (722, 214, 12)): d.ellipse([x - r, y - r, x + r, y + r], fill=205)
    for i in range(46): # The town below
        x, tall = i * 23 - 8, dice.randint(24, 108)
        d.rectangle([x, h - 130 - tall, x + dice.randint(17, 34), h], fill=dice.randint(26, 44))
        for j in range(9):
            if dice.random() < 0.55:
                a, b = x + dice.randint(2, 15), h - 122 - tall + dice.randint(0, tall + 60)
                d.rectangle([a, b, a + 2, b + 3], fill=dice.randint(130, 225))
    d.rectangle([0, h - 92, w, h], fill=14), d.rectangle([0, h - 104, w, h - 92], fill=52)
    # The dish, looking up to the left
    cx, cy, tilt = 410, 372, math.radians(-34)
    def at(u, v): return (cx + u * math.cos(tilt) - v * math.sin(tilt), cy + u * math.sin(tilt) + v * math.cos(tilt))
    for a, b in (((-150, 665), (0, 60)), ((150, 665), (0, 60)), ((-60, 665), (20, 60)), ((60, 665), (-20, 60)), ((-120, 580), (94, 500)), ((120, 580), (-94, 500)), ((-88, 480), (60, 400)), ((88, 480), (-60, 400))):
        d.line([(cx + a[0], a[1] + 10), (cx + b[0], b[1] if b[1] > 100 else cy + b[1])], fill=10, width=9)
    d.polygon([at(230 * math.cos(math.pi * i / 40), 150 * math.sin(math.pi * i / 40)) for i in range(41)], fill=24)
    for i in range(1, 9): d.line([at(-230 + i * 51, 0), at((-230 + i * 51) * 0.12, 146)], fill=66, width=3)
    d.polygon([at(230 * math.cos(math.tau * i / 60), 52 * math.sin(math.tau * i / 60)) for i in range(60)], fill=150, outline=205)
    d.polygon([at(200 * math.cos(math.tau * i / 60) + 16, 40 * math.sin(math.tau * i / 60) + 8) for i in range(60)], fill=112)
    for u in (-190, 0, 190): d.line([at(u, 6), at(0, -190)], fill=190, width=4)
    d.ellipse([at(0, -190)[0] - 13, at(0, -190)[1] - 13, at(0, -190)[0] + 13, at(0, -190)[1] + 13], fill=210)
    x, y = 640, h - 104 # Somebody who came up to look, for size
    d.ellipse([x - 6, y - 58, x + 6, y - 45], fill=8), d.polygon([(x - 9, y - 44), (x + 9, y - 44), (x + 11, y), (x - 11, y)], fill=8)
    noise = Image.effect_noise((w, h), 26)
    image = Image.blend(image.filter(ImageFilter.GaussianBlur(0.9)), noise, 0.09)
    color = Image.merge("RGB", [image.point([min(255, int(v * k + p)) for v in range(256)]) for k, p in ((1.06, 16), (0.97, 13), (0.8, 12))])
    out = Image.new("RGB", (w + 90, h + 150), "#e9e3d0")
    out.paste(color, (45, 45))
    ImageDraw.Draw(out).text((w / 2 + 45, h + 98), "The night we turned it on. June 1952.", font=font("hand", 48), fill="#25356b", anchor="mm")
    out.save(OUT / "photo.webp", quality=86, method=6)


def strip():
    """Three meters of chart paper: a night of static, then something."""
    w, h = 2048, 200
    image = Image.new("RGB", (w, h), "#e9e5d3")
    d = ImageDraw.Draw(image)
    for x in range(0, w, 16): d.line([(x, 0), (x, h)], fill="#b9cbb4" if x % 80 else "#8fae92", width=1)
    for y in range(0, h, 16): d.line([(0, y), (w, y)], fill="#b9cbb4" if y % 80 else "#8fae92", width=1)
    points = []
    bits = "1000011000011001100001101100110110"
    for i in range(0, w - 60, 2):
        y = 132 + dice.gauss(0, 7)
        if 1050 < i < 1050 + len(bits) * 18 and bits[(i - 1050) // 18] == "1": y = 62 + dice.gauss(0, 4)
        points.append((30 + i, y))
    d.line(points, fill="#25356b", width=3)
    d.text((60, 34), "Oct 9, 10:06 p.m.", font=font("hand", 40), fill=INK, anchor="lm"), d.text((560, 34), "nothing, nothing, nothing", font=font("hand", 40), fill=INK, anchor="lm")
    d.text((1010, 170), "oh", font=font("hand", 62), fill=WINE, anchor="rm"), d.text((1960, 170), "hello.", font=font("hand", 62), fill=WINE, anchor="rm")
    image.save(OUT / "strip.webp", quality=88, method=6)


def plates():
    """The same stars on two nights, side by side. One has moved."""
    w, h = 720, 540
    image = Image.new("RGB", (w * 2, h), "#dcdcd2")
    d = ImageDraw.Draw(image)
    stars = [(dice.uniform(30, w - 30), dice.uniform(30, h - 60), dice.choice((1.6, 1.6, 2.2, 2.2, 3, 4.5, 7))) for _ in range(260)]
    for side in (0, 1):
        for x, y, r in stars + [((330, 236), (396, 214))[side] + (6.5,)]:
            d.ellipse([side * w + x - r, y - r, side * w + x + r, y + r], fill="#2a2c30")
        d.text((side * w + 30, h - 28), ("PLATE 811   NOV 7", "PLATE 812   NOV 14")[side], font=font("typed", 26), fill="#2a2c30", anchor="lm")
        d.rectangle([side * w, 0, side * w + w - 1, h - 1], outline="#77776f", width=5)
    image = image.filter(ImageFilter.GaussianBlur(0.8))
    image.save(OUT / "plates.webp", quality=90, method=6)


# What is in the sky. The first column of every picture is solid, so it leans at a wrong width.
SOURCES = [
    {"id": "count", "letter": "A", "bearing": 128.0, "height": 47.0, "frequency": 1420.4, "wide": 60, "pitch": 1.0, "circled": [129, 46], "says": "ONE, TWO, THREE, FOUR.", "replies": "FIVE.",
     "picture": """
#################
#...............#
#...............#
#...............#
#............##.#
#............##.#
#.........##.##.#
#.........##.##.#
#......##.##.##.#
#......##.##.##.#
#...##.##.##.##.#
#...##.##.##.##.#
#################""", "reply": """
###################
#.................#
#..............##.#
#..............##.#
#...........##.##.#
#...........##.##.#
#........##.##.##.#
#........##.##.##.#
#.....##.##.##.##.#
#.....##.##.##.##.#
#..##.##.##.##.##.#
#..##.##.##.##.##.#
###################"""},
    {"id": "lamp", "letter": "B", "bearing": 173.0, "height": 63.0, "frequency": 1417.25, "wide": 50, "pitch": 1.19, "circled": [171, 64], "says": "A DOOR. A LAMP OVER IT.", "replies": "THE SAME DOOR, OPEN. THE LAMP IS ON.",
     "picture": """
#..................
#..................
#........#.........
#.......###........
#......#####.......
#........#.........
#..................
#....#########.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.....#.#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#....#.......#.....
#.#############....
###################""", "reply": """
#......................
#..........#...........
#...#.....###.....#....
#....#...#####...#.....
#..........#...........
#...###.......###......
#......................
#......#########.......
#......#.....###.......
#......#.....####......
#......#.....#####.....
#......#.....######....
#......#.....######....
#......#.....######....
#......#.....######....
#......#.....#.####....
#......#.....######....
#......#.....######....
#......#.....######....
#......#.....######....
#......#.....######....
#......#......#####....
#......#.......####....
#...###########.###....
#######################"""},
    {"id": "seat", "letter": "C", "bearing": 236.0, "height": 38.0, "frequency": 1423.8, "wide": 45, "pitch": 0.84, "circled": [235, 37], "says": "A CHAIR. NOBODY IS IN IT.", "replies": "THE CHAIR. SOMEBODY IS IN IT.",
     "picture": """
#......................
#......................
#.....##...............
#.....##...............
#.....##...............
#.....##...............
#.....##...............
#.....##...............
#.....##...............
#.....##...............
#.....############.....
#.....############.....
#.....##........##.....
#.....##........##.....
#.....##........##.....
#.....##........##.....
#.....##........##.....
#.....##........##.....
#######################""", "reply": """
#......................
#.........###..........
#.....##.#####.........
#.....##.#####.........
#.....##..###..........
#.....##.####..........
#.....##.######........
#.....##.####.###......
#.....##.####...##.....
#.....##.##########....
#.....############.#...
#.....############.#...
#.....##........##.#...
#.....##........##.#...
#.....##........##.#...
#.....##........##.#...
#.....##........##.#...
#.....##........##.###.
#######################"""},
    {"id": "tower", "letter": "D", "bearing": 204.0, "height": 14.0, "frequency": 1412.7, "wide": 40, "pitch": 1.33, "says": "THIS BUILDING. ONE FLOOR IS LIT.", "replies": "THE FLOOR, SEEN CLOSE. SOMEBODY IS AT A DESK.",
     "picture": "", "reply": ""},
    {"id": "steps", "letter": "E", "bearing": 180.0, "height": 3.0, "frequency": 1426.1, "wide": 45, "pitch": 1.0, "says": "THIS ROOM. SOMEBODY WALKS ABOUT IN IT.", "replies": "THIS ROOM. TWO OF THEM.", "live": True},
    {"id": "tick", "letter": "F", "bearing": 259.0, "height": 25.0, "frequency": 1419.0, "wide": 90, "pitch": 1.0, "circled": [260, 25], "silent": True, "says": "ONE PULSE EVERY 1.3 SECONDS. NOBODY SENT IT.",
     "picture": "\n" + "\n".join(["#............"] * 23)},
]


def tower():
    """Skyrise with its setbacks, its mast and 51 of its 81 floors down to the lit one."""
    w, h = 29, 41
    grid = [["."] * w for _ in range(h)]
    foot, top = 39, 4 # Rows
    for y in range(top, foot + 1):
        up = (foot - y) / (foot - top)
        half = 7 if up < 0.38 else 6 if up < 0.66 else 4 if up < 0.86 else 3
        for x in range(15 - half, 15 + half + 1):
            edge = abs(x - 15) == half
            grid[y][x] = "#" if edge or y == top else "."
            if not edge and y % 3 == 0 and (x - 15) % 2 == 0:
                grid[y][x] = "#"
        lit = round(foot - 51 / 81 * (foot - top))
        if y == lit:
            for x in range(15 - half - 2, 15 + half + 3):
                grid[y][x] = "#"
        elif abs(y - lit) == 1:
            for x in range(15 - half + 1, 15 + half):
                grid[y][x] = "."
    for y in range(0, top):
        grid[y][15] = "#"
    for left, right, roof in ((2, 5, 31), (24, 27, 33)):
        for y in range(roof, foot + 1):
            grid[y][left] = grid[y][right] = "#"
        for x in range(left, right + 1):
            grid[roof][x] = "#"
    grid[h - 1] = ["#"] * w
    for y in range(h):
        grid[y][0] = "#"
    return "\n" + "\n".join("".join(row) for row in grid)


CLOSE = """
###############################
#..............................
#.#...#...#...#...#...#...#...#
###############################
#..............................
#.###########..................
#.#.........#.......###........
#.#.#...#...#......#####.......
#.#.........#......#####.......
#.#...#.....#.......###........
#.#.........#......#####.......
#.###########.....#######......
#................###.####......
#.#############.###..####.##...
#.#.#.#.#.#.#.####...####.##...
#.###############....########..
#.#..........#......#########..
#.#..........#......##....##...
#.#..........#......##...####..
#.#..........#......##..##..##.
###############################
#..............................
#.#...#...#...#...#...#...#...#"""


def messages():
    for source in SOURCES:
        if source["id"] == "tower":
            source["picture"], source["reply"] = tower(), CLOSE
        for key in ("picture", "reply"):
            if key in source:
                rows = source[key].strip().split("\n")
                assert len({len(row) for row in rows}) == 1, (source["id"], key, [len(row) for row in rows])
                source[key] = rows
                print(source["id"], key, len(rows[0]), "x", len(rows), "=", len(rows[0]) * len(rows))
    lines = ",\n".join("  " + json.dumps({k: v for k, v in s.items() if k != "circled"}) for s in SOURCES)
    (ROOT / "data/secret_lab/signals.json").write_text('{\n "sources": [\n' + lines + "\n ]\n}\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    panels(), chart(), globe(), board(), messages(), poster(), photo(), strip(), plates()
