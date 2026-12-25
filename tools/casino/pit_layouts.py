#!/usr/bin/env python3
"""Draws the felts of the Desert Comet's pit and its roulette wheel, and writes where every bet
goes into data/casino/pit.json, so that the pictures and the game always agree. Needs Pillow.

  tools/casino/pit_layouts.py && tools/assets/compress.py art/textures/casino_pit
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino_pit"
FINE = 2
CREAM, GOLD, RED, BLACK, WHITE = "#efe0b8", "#dcae52", "#c23a2b", "#17161b", "#f7efdc"
GREEN, TEAL, WINE, NIGHT = "#17583c", "#10595c", "#7a1f2a", "#1a2a52"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size))


class Felt:
    """A cloth measured in metres from its middle: x to the right and z toward the player."""

    def __init__(self, wide, deep, color, dots):
        self.wide, self.deep, self.scale = wide, deep, dots * FINE / wide
        self.size = (dots, round(dots * deep / wide))
        self.ground = color
        self.image = Image.new("RGB", (self.size[0] * FINE, self.size[1] * FINE), color)
        self.draw = ImageDraw.Draw(self.image)

    def at(self, x, z):
        return (x + self.wide / 2) * self.scale, (z + self.deep / 2) * self.scale

    def box(self, rect, fill=None, line=CREAM, width=0.004, round_=0.0):
        a, b = self.at(rect[0], rect[1]), self.at(rect[2], rect[3])
        self.draw.rounded_rectangle([*a, *b], round_ * self.scale, fill=fill, outline=line, width=max(1, round(width * self.scale)))

    def line(self, points, color=CREAM, width=0.004, closed=False):
        dots = [self.at(*p) for p in points]
        self.draw.line(dots + dots[:1] if closed else dots, fill=color, width=round(width * self.scale), joint="curve")

    def shape(self, points, fill, line=None):
        self.draw.polygon([self.at(*p) for p in points], fill=fill)
        if line:
            self.line(points, line, closed=True)

    def text(self, words, x, z, tall, color=CREAM, face="sign", turn=0.0, stretch=1.0, fit=0.0):
        """Letters `tall` high, turned clockwise by degrees, squeezed to fit a width if given."""
        letters = font(face, tall * self.scale * 1.35)
        left, top, right, low = letters.getbbox(words)
        pad = 6
        image = Image.new("RGBA", (right - left + pad * 2, low - top + pad * 2), (0, 0, 0, 0))
        ImageDraw.Draw(image).text((pad - left, pad - top), words, font=letters, fill=color)
        width = image.width * stretch
        if fit:
            width = min(width, fit * self.scale)
        image = image.resize((max(1, round(width)), image.height), Image.LANCZOS)
        if turn:
            image = image.rotate(-turn, resample=Image.BICUBIC, expand=True)
        cx, cy = self.at(x, z)
        self.image.paste(image, (round(cx - image.width / 2), round(cy - image.height / 2)), image)

    def arc_text(self, words, cx, cz, radius, tall, color=CREAM, face="sign", spread=1.0):
        """Words along the lower side of a circle, read from below."""
        letters = font(face, tall * self.scale * 1.35)
        widths = [letters.getlength(c) * spread / self.scale for c in words]
        angle = -sum(widths) / radius / 2
        for c, w in zip(words, widths):
            middle = angle + w / radius / 2
            self.text_letter(c, letters, cx + radius * math.sin(middle), cz + radius * math.cos(middle), color, math.degrees(middle))
            angle += w / radius

    def text_letter(self, c, letters, x, z, color, turn):
        if c == " ":
            return
        side = round(letters.size * 2)
        image = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        ImageDraw.Draw(image).text((side / 2, side / 2), c, font=letters, fill=color, anchor="mm")
        image = image.rotate(turn, resample=Image.BICUBIC)
        cx, cy = self.at(x, z)
        self.image.paste(image, (round(cx - side / 2), round(cy - side / 2)), image)

    def star(self, x, z, radius, color, points=8, waist=0.16):
        self.shape([(x + r * math.cos(math.pi * i / points - math.pi / 2), z + r * math.sin(math.pi * i / points - math.pi / 2))
                    for i in range(points * 2) for r in [radius * (1 if i % 4 == 0 else 0.58) if i % 2 == 0 else radius * waist]], color)

    def die(self, x, z, size, face):
        self.box([x - size / 2, z - size / 2, x + size / 2, z + size / 2], RED, None, round_=size * 0.15)
        o = size * 0.27
        for a, b in PIPS[face]:
            cx, cy = self.at(x + a * o, z + b * o)
            r = size * 0.09 * self.scale
            self.draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=WHITE)

    def save(self, name, nap=5.0):
        image = self.image.resize(self.size, Image.LANCZOS)
        if nap:
            dice = np.random.default_rng(4)
            cloth = np.asarray(image, dtype=float)
            cloth += dice.normal(0, nap, cloth.shape[:2])[:, :, None]
            image = Image.fromarray(np.clip(cloth, 0, 255).astype("uint8"))
        image.save(OUT / f"{name}.jpg", quality=88)


PIPS = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
        5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)], 6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)]}

# --- Craps. One end of the table in full, the same again at the other, and the long shots between.
CRAPS_SIZE = (3.2, 1.12)
LEFT, RIGHT = -1.5, -0.34
NUMBERS = {4: "4", 5: "5", 6: "SIX", 8: "8", 9: "NINE", 10: "10"}


def craps_cells():
    cells = {
        "dont_come": [LEFT, -0.52, -1.335, -0.27],
        "come": [-1.335, -0.26, RIGHT, -0.105],
        "field": [-1.195, -0.095, RIGHT, 0.075],
        "dont_pass": [-1.195, 0.085, RIGHT, 0.185],
        "pass": [-1.36, 0.195, RIGHT, 0.315],
        "odds": [-1.36, 0.325, RIGHT, 0.42],
        "big6": [-1.36, -0.095, -1.205, 0.045],
        "big8": [-1.36, 0.045, -1.205, 0.185],
        "any7": [-0.27, -0.5, 0.27, -0.42],
        "hard6": [-0.27, -0.41, 0.0, -0.27], "hard10": [0.0, -0.41, 0.27, -0.27],
        "hard8": [-0.27, -0.27, 0.0, -0.13], "hard4": [0.0, -0.27, 0.27, -0.13],
        "aces": [-0.27, -0.12, -0.09, 0.02], "ace_deuce": [-0.09, -0.12, 0.09, 0.02], "boxcars": [0.09, -0.12, 0.27, 0.02],
        "yo": [-0.27, 0.02, 0.27, 0.15],
        "any_craps": [-0.27, 0.16, 0.27, 0.24],
    }
    wide = (RIGHT + 1.325) / 6
    for i, n in enumerate(NUMBERS):
        cells[f"place{n}"] = [-1.325 + i * wide, -0.52, -1.325 + (i + 1) * wide, -0.27]
    return {k: [round(v, 4) for v in r] for k, r in cells.items()}


def craps(cells):
    felt = Felt(*CRAPS_SIZE, GREEN, 2560)
    for side in (1, -1):
        def spot(rect):
            return rect if side == 1 else [-rect[2], rect[1], -rect[0], rect[3]]

        def middle(rect):
            r = spot(rect)
            return (r[0] + r[2]) / 2, (r[1] + r[3]) / 2

        for i, (n, name) in enumerate(NUMBERS.items()):
            source = cells[f"place{n}"] if side == 1 else cells[f"place{list(NUMBERS)[5 - i]}"]
            r = spot(source)
            felt.box(r)
            felt.box([r[0], r[1], r[2], r[1] + 0.045])
            felt.box([r[0], r[3] - 0.045, r[2], r[3]])
            felt.text(name, (r[0] + r[2]) / 2, (r[1] + r[3]) / 2, 0.075 if len(name) < 3 else 0.05, "#f0b43c" if len(name) < 3 else RED, "sign", fit=0.14)
        r = spot(cells["dont_come"])
        x, z = middle(cells["dont_come"])
        felt.box(r)
        felt.text("DON'T", x, z - 0.075, 0.028, WHITE)
        felt.text("COME", x, z - 0.03, 0.028, WHITE)
        felt.text("BAR", x, z + 0.022, 0.018, GOLD, "sign_light")
        felt.die(x - 0.024, z + 0.075, 0.04, 6)
        felt.die(x + 0.024, z + 0.075, 0.04, 6)
        r = spot(cells["come"])
        x, z = middle(cells["come"])
        felt.box(r)
        felt.text("COME", x, z, 0.1, RED, "sign", stretch=1.5)
        r = spot(cells["field"])
        x, z = middle(cells["field"])
        felt.box(r)
        felt.text("FIELD", x, z + 0.052, 0.034, WHITE, stretch=1.3)
        felt.text("3  .  4  .  9  .  10  .  11", x, z - 0.02, 0.05, "#f0b43c")
        for q, n in ((-1, "2"), (1, "12")):
            cx, cy = felt.at(x + q * 0.355, z - 0.01)
            a = 0.045 * felt.scale
            felt.draw.ellipse([cx - a, cy - a, cx + a, cy + a], outline=CREAM, width=round(0.004 * felt.scale))
            felt.text(n, x + q * 0.355, z - 0.014, 0.04, "#f0b43c")
            felt.text("PAYS DOUBLE", x + q * 0.355, z + 0.052, 0.013, CREAM, "sign_light")
        r = spot(cells["dont_pass"])
        x, z = middle(cells["dont_pass"])
        felt.box(r)
        felt.text("DON'T PASS BAR", x - 0.07, z, 0.045, WHITE)
        felt.die(x + 0.315, z, 0.052, 6)
        felt.die(x + 0.375, z, 0.052, 6)
        # The pass line runs around the corner.
        r = cells["pass"]
        corner = [(RIGHT, r[1]), (-1.37, r[1]), (-1.37, -0.26), (LEFT, -0.26), (LEFT, r[3] - 0.07), (LEFT + 0.07, r[3]), (RIGHT, r[3])]
        felt.line([(side * x, z) for x, z in corner], closed=True)
        felt.text("PASS LINE", side * -0.86, (r[1] + r[3]) / 2, 0.07, WHITE, stretch=1.25)
        felt.text("PASS LINE", side * -1.435, 0.0, 0.05, WHITE, turn=90 * side)
        r = spot(cells["odds"])
        for i in range(29):
            x = r[0] + (r[2] - r[0]) * i / 28.5
            felt.line([(x, r[3]), (min(x + 0.018, r[2]), r[3])], GOLD, 0.0025)
        felt.text("FREE ODDS BEHIND THE LINE  .  DOUBLE", (r[0] + r[2]) / 2, (r[1] + r[3]) / 2, 0.022, GOLD, "sign_light")
        for id, n in (("big6", "6"), ("big8", "8")):
            r = spot(cells[id])
            x, z = middle(cells[id])
            felt.box(r)
            felt.text("BIG", x, z - 0.045, 0.019, WHITE)
            felt.text(n, x, z + 0.015, 0.065, RED)
    # The long shots
    for id, words in (("any7", "SEVEN   4 to 1"), ("any_craps", "ANY CRAPS   7 to 1")):
        r = cells[id]
        felt.box(r)
        felt.text(words, 0, (r[1] + r[3]) / 2, 0.032, "#f0b43c" if id == "any7" else WHITE)
    for id, faces, pays in (("hard6", (3, 3), "9 to 1"), ("hard10", (5, 5), "7 to 1"), ("hard8", (4, 4), "9 to 1"), ("hard4", (2, 2), "7 to 1"),
                            ("aces", (1, 1), "30 to 1"), ("ace_deuce", (1, 2), "15 to 1"), ("boxcars", (6, 6), "30 to 1"), ("yo", (5, 6), "15 to 1")):
        r = cells[id]
        x, z = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
        felt.box(r)
        for q, face in zip((-1, 1), faces):
            felt.die(x + q * 0.032, z - 0.018, 0.052, face)
        felt.text(pays, x, z + 0.042, 0.018, CREAM, "sign_light")
    felt.text("THE DESERT COMET", 0, 0.32, 0.036, GOLD, "script")
    for x in (-0.14, 0, 0.14):
        felt.star(x, 0.42, 0.034, "#2f7a58")
    felt.save("craps")


# --- Roulette. The grid counts in half cells, so that a chip can lie on a line or a corner.
CELL = (0.1, 0.115)
ORDER = [0, 28, 9, 26, 30, 11, 7, 20, 32, 17, 5, 22, 34, 15, 3, 24, 36, 13, 1, 37, 27, 10, 25, 29, 12, 8, 19, 31, 18, 6, 21, 33, 16, 4, 23, 35, 14, 2]
REDS = {1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36}


def roulette():
    wide, deep = CELL
    felt = Felt(1.78, 0.94, TEAL, 1792)

    def cell(x, z, w, h, words, fill=None, tall=0.05, face="serif_bold", turn=0.0):
        r = [(x - 7) * wide, (z - 2.5) * deep, (x + w - 7) * wide, (z + h - 2.5) * deep]
        if fill:
            cx, cz = (r[0] + r[2]) / 2, (r[1] + r[3]) / 2
            a, b = felt.at(cx - wide * 0.4, cz - deep * 0.42), felt.at(cx + wide * 0.4, cz + deep * 0.42)
            felt.draw.ellipse([*a, *b], fill=fill)
        felt.box(r, line=CREAM, width=0.003)
        felt.text(words, (r[0] + r[2]) / 2, (r[1] + r[3]) / 2, tall, WHITE, face, turn)

    cell(0, 0, 1, 1.5, "00", "#2c8a55")
    cell(0, 1.5, 1, 1.5, "0", "#2c8a55")
    for n in range(1, 37):
        cell(1 + (n - 1) // 3, 2 - (n - 1) % 3, 1, 1, str(n), RED if n in REDS else BLACK, 0.045)
    for i in range(3):
        cell(13, i, 1, 1, "2 to 1", tall=0.022, face="sign")
        cell(1 + 4 * i, 3, 4, 1, ["1st 12", "2nd 12", "3rd 12"][i], tall=0.04, face="sign")
    for i, words in enumerate(("1 to 18", "EVEN", "", "", "ODD", "19 to 36")):
        cell(1 + 2 * i, 4, 2, 1, words, tall=0.032, face="sign")
    for i, color in ((2, RED), (3, BLACK)):
        x, z = (2 + 2 * i - 7) * wide, 2.0 * deep
        diamond = [(x - 0.075, z), (x, z - 0.042), (x + 0.075, z), (x, z + 0.042)]
        felt.shape(diamond, color, CREAM)
    felt.save("roulette")
    # The wheel, drawn flat. The numbers read from outside.
    dots = 2048
    image = Image.new("RGB", (dots, dots), "#2a1a12")
    draw, c, step = ImageDraw.Draw(image), dots / 2, 360 / 38
    disc = lambda r, fill, line=None: draw.ellipse([c - r * dots, c - r * dots, c + r * dots, c + r * dots], fill=fill, outline=line, width=8)
    disc(0.499, "#c9993f")
    for i, n in enumerate(ORDER):
        color = "#2c8a55" if n in (0, 37) else RED if n in REDS else BLACK
        r = 0.488 * dots
        draw.pieslice([c - r, c - r, c + r, c + r], -90 + (i - 0.5) * step, -90 + (i + 0.5) * step, fill=color)
        label = Image.new("RGBA", (180, 180))
        ImageDraw.Draw(label).text((90, 90), "00" if n == 37 else str(n), font=font("serif_bold", 82), fill=WHITE, anchor="mm")
        label = label.rotate(-i * step, resample=Image.BICUBIC)
        a = math.radians(-90 + i * step)
        image.paste(label, (round(c + 0.445 * dots * math.cos(a) - 90), round(c + 0.445 * dots * math.sin(a) - 90)), label)
    draw = ImageDraw.Draw(image)
    draw.ellipse([c - 0.395 * dots, c - 0.395 * dots, c + 0.395 * dots, c + 0.395 * dots], outline="#d8b060", width=10)
    for i in range(38):
        a = math.radians(-90 + (i - 0.5) * step)
        draw.line([(c + r * dots * math.cos(a), c + r * dots * math.sin(a)) for r in (0.28, 0.488)], fill="#d8b060", width=7)
    disc(0.283, "#4f2d1b", "#d8b060")
    for i in range(16):
        a, r = i * math.pi / 8, 0.27 * dots * (1 if i % 2 == 0 else 0.7)
        draw.polygon([(c, c), (c + r * 0.4 * math.cos(a - 0.2), c + r * 0.4 * math.sin(a - 0.2)), (c + r * math.cos(a), c + r * math.sin(a)),
                      (c + r * 0.4 * math.cos(a + 0.2), c + r * 0.4 * math.sin(a + 0.2))], fill="#b98a3d" if i % 2 == 0 else "#8a5a30")
    image.resize((1024, 1024), Image.LANCZOS).save(OUT / "wheel.jpg", quality=90)


# --- Blackjack. The cloth is as big as the table and the table's outline cuts it.
BLACKJACK_SIZE = (2.0, 1.12)


def blackjack(name, color, rule, limits):
    felt = Felt(*BLACKJACK_SIZE, color, 1280)
    middle = -1.05 # Of the circles the words follow.
    felt.arc_text("BLACKJACK PAYS 3 TO 2", 0, middle, 0.98, 0.052, "#f0b43c", "deco", 1.08)
    felt.arc_text(rule, 0, middle, 1.075, 0.026, CREAM, "sign_light", 1.15)
    for r in (1.115, 1.17):
        felt.line([(r * math.sin(a), middle + r * math.cos(a)) for a in np.linspace(-0.62, 0.62, 60)], CREAM, 0.003)
    felt.arc_text("INSURANCE PAYS 2 TO 1", 0, middle, 1.143, 0.026, CREAM, "sign", 1.25)
    for turn in (-0.6, -0.3, 0, 0.3, 0.6):
        x, z = 1.42 * math.sin(turn), middle + 1.42 * math.cos(turn)
        c, s = math.cos(-turn), math.sin(-turn)
        spot = lambda a, b: (x + a * c - b * s, z + a * s + b * c)
        felt.line([spot(*p) for p in ((-0.055, -0.045), (0.055, -0.045), (0.055, 0.045), (-0.055, 0.045))], "#f0b43c", 0.0035, True)
        felt.star(x, z, 0.03, CREAM)
    felt.text("DESERT COMET", 0, -0.36, 0.034, GOLD, "script")
    felt.text(limits, 0.0, -0.3, 0.02, CREAM, "sign_light")
    felt.save(f"blackjack_{name}")


# --- The birdcage: six numbers to stand a chip on
def birdcage():
    felt = Felt(0.96, 0.3, WINE, 1024)
    cells = {}
    for n in range(1, 7):
        r = [-0.45 + (n - 1) * 0.15, -0.12, -0.45 + n * 0.15, 0.09]
        cells[str(n)] = [round(v, 4) for v in r]
        felt.box(r, line=CREAM, width=0.003)
        felt.die((r[0] + r[2]) / 2, -0.05, 0.08, n)
        felt.text(str(n), (r[0] + r[2]) / 2, 0.045, 0.045, "#f0b43c", "serif_bold")
    felt.text("ONE OF THEM PAYS 1 TO 1  .  A PAIR 2 TO 1  .  ALL THREE 3 TO 1", 0, 0.12, 0.017, CREAM, "sign_light")
    felt.save("birdcage")
    return cells


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    cells = craps_cells()
    craps(cells)
    roulette()
    blackjack("long", TEAL, "THE DEALER MUST HIT A SOFT 17", "SIX DECKS     5 TO 100")
    blackjack("short", WINE, "THE DEALER MUST STAND ON ALL 17s", "ONE DECK     25 TO 500")
    blackjack("quiet", NIGHT, "THE DEALER MUST STAND ON ALL 17s", "TWO DECKS     1 TO 25")
    data = {"craps": {"size": CRAPS_SIZE, "cells": cells}, "roulette": {"cell": CELL, "order": ORDER, "reds": sorted(REDS)}, "birdcage": birdcage()}
    folder = ROOT / "data/casino"
    folder.mkdir(exist_ok=True)
    rows = ",\n".join(f'  "{key}": {json.dumps(value)}' for key, value in data.items())
    (folder / "pit.json").write_text("{\n" + rows + "\n}\n")
