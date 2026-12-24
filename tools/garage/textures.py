#!/usr/bin/env python3
"""Draws the garage's pictures: dashboards, the sheet of painted marks, grain and signs.

  tools/garage/textures.py

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/garage"
CELLS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ" # The first cells of the marks. MARKS in basement_garage_marks.py lists the rest.
dice = np.random.default_rng(11)


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def text(d, at, words, f, fill, anchor="mm"): d.text(at, words, font=f, fill=fill, anchor=anchor)


def grain():
    n = 512
    f = np.hypot(np.fft.fftfreq(n)[:, None] * n, np.fft.fftfreq(n)[None] * n)
    layers = []
    for power, low, high in ((1.1, 2, 200), (1.6, 1, 128), (0.7, 4, 256)):
        a = np.fft.fft2(dice.normal(size=(n, n))) * np.where((f >= low) & (f < high), 1 / np.maximum(f, 1) ** power, 0)
        v = np.fft.ifft2(a).real
        layers.append(np.argsort(np.argsort(v.ravel())).reshape(n, n) / (n * n - 1)) # Evenly spread.
    Image.fromarray((np.stack(layers, -1) * 255).astype("uint8")).save(OUT / "grain.webp", quality=88)
    return layers


def cluster():
    """The dials, 0.40 by 0.145 m. The needles are separate."""
    w, h = 1200, 435
    im = Image.new("RGB", (w, h), "#0b0c0d")
    d = ImageDraw.Draw(im)
    ink, dim, red = "#e9e4d0", "#8f8c7c", "#d8482a"
    def dial(cx, cy, r, count, major, label, words, top=None):
        d.ellipse((cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8), outline="#54554f", width=5)
        for i in range(count + 1):
            a = math.radians(225 - 270 * i / count)
            big = i % major == 0
            inner = r * (0.80 if big else 0.89)
            col = red if top and i >= top else ink if big else dim
            d.line([(cx + math.cos(a) * inner, cy - math.sin(a) * inner), (cx + math.cos(a) * r * 0.97, cy - math.sin(a) * r * 0.97)], fill=col, width=7 if big else 3)
            if big:
                text(d, (cx + math.cos(a) * r * 0.62, cy - math.sin(a) * r * 0.62), label(i), font("sign", int(r * 0.19)), col)
        for y, t, s in words: text(d, (cx, cy + r * y), t, font("sign", int(r * s)), dim)
    dial(400, 218, 190, 24, 4, lambda i: str(i * 5), [(0.30, "MPH", 0.13)])
    dial(830, 218, 190, 30, 5, lambda i: str(i // 5), [(0.30, "RPM x1000", 0.10)], top=25)
    for cx, a, b, name in ((120, "E", "F", "FUEL"), (1108, "C", "H", "TEMP")):
        r = 78
        cy = 235
        for i in range(9):
            q = math.radians(150 - 120 * i / 8)
            big = i % 4 == 0
            d.line([(cx + math.cos(q) * r * (0.82 if big else 0.9), cy - math.sin(q) * r * (0.82 if big else 0.9)), (cx + math.cos(q) * r, cy - math.sin(q) * r)], fill=ink if big else dim, width=6 if big else 3)
        text(d, (cx - 58, cy + 6), a, font("sign", 34), ink); text(d, (cx + 58, cy + 6), b, font("sign", 34), ink)
        text(d, (cx, cy + 62), name, font("sign", 25), dim)
    d.rectangle((345, 312, 455, 346), fill="#050505", outline="#54554f", width=2) # Miles.
    im.save(OUT / "cluster.webp", quality=90)


def radio():
    """The tuning glass, 0.18 by 0.055 m."""
    w, h = 540, 165
    im = Image.new("RGB", (w, h), "#101a14")
    d = ImageDraw.Draw(im)
    ink = "#d9dcae"
    for i in range(23):
        x = 40 + i * 21
        d.line([(x, 78), (x, 100 if i % 2 == 0 else 90)], fill=ink, width=3)
    for i, t in enumerate(("55", "60", "70", "80", "100", "120", "140", "160")): text(d, (44 + i * 65, 50), t, font("sign", 32), ink)
    text(d, (w / 2, 134), "WHISPERTONE  SOLID STATE", font("sign_light", 22), "#8b9468")
    im.save(OUT / "radio.webp", quality=90)


def marks():
    """Everything painted or spilled on the concrete, white on black, 8 by 8 cells."""
    c, n = 256, 8
    sheet = Image.new("L", (c * n, c * n), 0)
    def cell(i, im): sheet.paste(im, ((i % n) * c, (i // n) * c))
    def fresh(): im = Image.new("L", (c, c), 0); return im, ImageDraw.Draw(im)
    for i, ch in enumerate(CELLS):
        im, d = fresh()
        f = font("sign", 250)
        box = d.textbbox((0, 0), ch, font=f)
        big = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
        ImageDraw.Draw(big).text((-box[0], -box[1]), ch, font=f, fill=255)
        w = min(int(big.width * 236 / big.height), 200)
        im.paste(big.resize((w, 236), Image.LANCZOS), ((c - w) // 2, 10))
        cell(i, im)
    i = len(CELLS)
    im, d = fresh(); d.polygon([(128, 6), (214, 106), (158, 106), (158, 250), (98, 250), (98, 106), (42, 106)], fill=255); cell(i, im) # Ahead.
    im, d = fresh(); d.polygon([(8, 84), (100, 6), (100, 56), (196, 56), (196, 250), (138, 250), (138, 112), (100, 112), (100, 162)], fill=255); cell(i + 1, im); cell(i + 2, im.transpose(Image.FLIP_LEFT_RIGHT)) # Left and right.
    im, d = fresh(); d.rectangle((0, 0, c, c), fill=255); cell(i + 3, im) # Solid.
    im, d = fresh()
    for k in range(-4, 9): d.polygon([(k * 64, 0), (k * 64 + 32, 0), (k * 64 + 32 - c, c), (k * 64 - c, c)], fill=255)
    cell(i + 4, im) # Hatching.
    y, x = np.mgrid[0:c, 0:c] / (c - 1) * 2 - 1
    box = np.maximum(np.abs(x), np.abs(y))
    edge = np.clip((1 - np.maximum(np.abs(x) ** 1.0, np.abs(y))) / 0.30, 0, 1)
    round_ = np.clip((1 - (np.abs(x) ** 5 + np.abs(y) ** 5) ** 0.2) / 0.30, 0, 1)
    cell(i + 5, Image.fromarray(((round_ * round_ * (3 - 2 * round_)) * 255).astype("uint8"))) # The shade under a car.
    noise = grain()[1]
    for k in range(4): # Oil, coolant and whatever that is.
        r = np.hypot(x * (1 + 0.3 * (k % 2)), y)
        n0 = noise[k * 80: k * 80 + c, 200 - k * 40: 200 - k * 40 + c]
        v = np.clip((0.74 + (n0 - 0.5) * 0.9 - r) * (3 if k < 2 else 1.4), 0, 1) * np.clip((1 - r) * 6, 0, 1)
        if k == 1:
            for _ in range(26):
                px, py, s = dice.uniform(-0.75, 0.75), dice.uniform(-0.75, 0.75), dice.uniform(0.02, 0.09)
                v = np.maximum(v * 0.6, np.clip((s - np.hypot(x - px, y - py)) * 40, 0, 1))
        cell(i + 6 + k, Image.fromarray((v * 255).astype("uint8")))
    tread = np.clip((0.85 - np.abs(x)) * 8, 0, 1) * (0.55 + 0.45 * (np.sin(x * 26) > -0.4)) * (0.65 + 0.35 * np.sin(y * np.pi * 24))
    cell(i + 10, Image.fromarray((np.clip(tread, 0, 1) * 255).astype("uint8"))) # A tire's track.
    im, d = fresh(); d.ellipse((6, 6, 250, 250), outline=255, width=26); cell(i + 11, im) # A ring.
    drip = np.clip((np.where(x > 0, x, 0) * 0 + 1 - np.abs(x)) * 3, 0, 1) * np.clip((noise[:c, :c] - 0.25 - (y + 1) * 0.28) * 4, 0, 1)
    cell(i + 12, Image.fromarray((drip * 255).astype("uint8"))) # Water that ran down a wall.
    im, d = fresh() # A little car, for signs.
    d.rounded_rectangle((16, 118, 240, 186), 22, fill=255); d.polygon([(62, 122), (92, 72), (170, 72), (204, 122)], fill=255)
    for q in (76, 180): d.ellipse((q - 28, 158, q + 28, 214), fill=0); d.ellipse((q - 20, 166, q + 20, 206), fill=255)
    cell(i + 13, im)
    im, d = fresh() # Stairs.
    for k in range(5): d.rectangle((20 + k * 44, 206 - k * 40, 240, 246 - k * 40 + 1), fill=255)
    cell(i + 14, im)
    sheet.save(OUT / "marks.png", optimize=True)


def card(name, size, back, build):
    im = Image.new("RGB", size, back); build(ImageDraw.Draw(im), im); im.save(OUT / f"{name}.webp", quality=88)


def beam():
    """What two sealed headlamps throw, for the light's projector."""
    y, x = np.mgrid[0:256, 0:256] / 127.5 - 1
    v = sum(np.exp(-(((x - s) / 0.30) ** 2 + ((y - 0.02) / 0.16) ** 2)) for s in (-0.2, 0.2)) * 0.8
    v += 0.35 * np.exp(-((x / 0.75) ** 2 + ((y - 0.25) / 0.4) ** 2))
    v *= np.clip((0.99 - np.hypot(x, y)) * 6, 0, 1)
    v = (np.clip(v, 0, 1) * 255).astype("uint8")
    Image.fromarray(np.stack([v] * 3, -1)).save(OUT / "beam.webp", quality=90)


def chainlink():
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n
    def wire(u): # Distance to the nearest of two diagonal wires in each tile.
        d = np.abs((u * 2 + 0.5) % 1 - 0.5) / 2
        return np.clip((0.036 - d) * 60, 0, 1)
    v = np.maximum(wire(x + y), wire(x - y))
    lit = (170 + 60 * np.sin((x - y) * 8 * np.pi)).astype("uint8")
    Image.fromarray(np.dstack([lit, lit, lit, (v * 255).astype("uint8")])).save(OUT / "chainlink.png", optimize=True)


def signs():
    def raffle(d, im):
        w, h = im.size
        d.rectangle((0, 0, w, 210), fill="#b3230f"); text(d, (w / 2, 105), "WIN THIS CAR!", font("bold", 150), "#f6e7c0")
        for i, c in enumerate(("#e0a53a", "#d8782a", "#7d3b1c")): d.rectangle((0, 210 + i * 18, w, 228 + i * 18), fill=c)
        text(d, (w / 2, 345), "1971 HALCYON MERIDIAN GT", font("bold", 72), "#2a2320")
        text(d, (w / 2, 430), "One dollar a ticket. Monthly parkers only.", font("sign", 44), "#4a3c30")
        text(d, (w / 2, 520), "DRAWING DECEMBER 31, 1979", font("bold", 60), "#b3230f")
        d.line((90, 600, w - 90, 600), fill="#2a2320", width=4)
        text(d, (w / 2, 665), "THE WINNER IS", font("sign", 40), "#4a3c30")
        text(d, (w / 2, 755), "whoever has the time", font("hand", 92), "#25356b")
    card("raffle", (1100, 840), "#efe3c4", raffle)
    def rates(d, im):
        w, h = im.size
        text(d, (w / 2, 80), "TOWER PARKING", font("bold", 92), "#f2e6c6")
        for i, c in enumerate(("#e0a53a", "#d8782a", "#b3482a")): d.rectangle((0, 145 + i * 12, w, 157 + i * 12), fill=c)
        rows = [("FIRST HALF HOUR", ".95"), ("EACH HOUR AFTER", "1.40"), ("ALL DAY", "6.50"), ("OVERNIGHT", "8.00"), ("MONTHLY", "95.00"), ("SINCE BEFORE", "ASK")]
        for i, (a, b) in enumerate(rows):
            y = 240 + i * 74
            text(d, (50, y), a, font("sign", 50), "#f2e6c6", "lm"); text(d, (w - 50, y), b, font("sign", 58), "#e0a53a", "rm")
        text(d, (w / 2, 710), "Leave keys. Take ticket. Nobody walks up the ramp.", font("sign_light", 31), "#cdbf9d")
    card("rates", (820, 760), "#2b2320", rates)
    def record(d, im): # The lap board, chalked. The player's times are added in the game.
        w, h = im.size
        chalk = "#dfe3da"
        text(d, (w / 2, 70), "ONCE AROUND", font("hand", 110), chalk)
        text(d, (w / 2, 140), "bell, down, across, up, bell", font("hand", 52), "#a9b2a6")
        d.line((60, 180, w - 60, 184), fill=chalk, width=4)
        for i, (a, b) in enumerate((("Ivy", "0:24.6"), ("Sal", "0:27.9"), ("Moe", "0:31.5"), ("Big Dennis", "0:47.3"))):
            y = 240 + i * 76
            text(d, (80, y), a, font("hand", 76), chalk, "lm"); text(d, (w - 80, y), b, font("hand", 76), chalk, "rm")
        text(d, (w / 2, 545), "Who is Ivy?   Sal", font("hand", 46), "#e6c98a")
    card("laps", (760, 900), "#1d2a24", record)
    def soda(d, im):
        w, h = im.size
        for y in range(h):
            t = y / h; d.line((0, y, w, y), fill=(int(190 - 90 * t), int(70 - 30 * t), int(30 + 10 * t)))
        for r, c in ((330, "#e0a53a"), (270, "#d8782a"), (210, "#7d3b1c"), (150, "#efe3c4")): d.ellipse((w / 2 - r, 470 - r, w / 2 + r, 470 + r), fill=c)
        text(d, (w / 2, 470), "FIZZO", font("round", 100), "#b3230f")
        text(d, (w / 2, 950), "COLD ENOUGH", font("bold", 84), "#efe3c4"); text(d, (w / 2, 1040), "20 cents", font("script", 92), "#efe3c4")
    card("soda", (640, 1140), "#a03020", soda)
    def tires(d, im):
        w, h = im.size
        text(d, (w / 2, 80), "TORRENT", font("bold", 130), "#e0a53a")
        for r, c in ((250, "#111111"), (170, "#d9d7cc"), (150, "#111111"), (120, "#8b8d90"), (40, "#2b2320")): d.ellipse((w / 2 - r, 430 - r, w / 2 + r, 430 + r), fill=c)
        text(d, (w / 2, 760), "THE TIRE THAT", font("bold", 70), "#efe3c4"); text(d, (w / 2, 840), "STAYS PUT", font("bold", 96), "#efe3c4")
    card("poster_tires", (640, 920), "#27323a", tires)
    def van(d, im):
        w, h = im.size
        for i, c in enumerate(("#7d3b1c", "#b3482a", "#d8782a", "#e0a53a")): d.ellipse((w / 2 - 360 + i * 70, 220 + i * 70, w / 2 + 360 - i * 70, 940 - i * 70), fill=c)
        d.rectangle((0, 580, w, h), fill="#3a4a34")
        d.rounded_rectangle((150, 430, 500, 600), 30, fill="#efe3c4"); d.polygon([(180, 435), (215, 350), (470, 350), (495, 435)], fill="#efe3c4"); d.polygon([(210, 430), (235, 370), (335, 370), (335, 430)], fill="#27323a"); d.rectangle((352, 370, 455, 430), fill="#27323a")
        for x in (230, 420): d.ellipse((x - 42, 560, x + 42, 644), fill="#141414"); d.ellipse((x - 20, 582, x + 20, 622), fill="#9a9a94")
        text(d, (w / 2, 110), "Go. Sleep.", font("script", 120), "#efe3c4"); text(d, (w / 2, 730), "TOLLIVER CARRYALL", font("bold", 62), "#efe3c4"); text(d, (w / 2, 810), "It has a bed in it.", font("sign", 42), "#cdbf9d")
    card("poster_van", (640, 920), "#8fb0a8", van)
    def calendar(d, im):
        w, h = im.size
        d.rectangle((0, 0, w, 330), fill="#27323a"); text(d, (w / 2, 120), "SAL'S AUTO GLASS", font("bold", 62), "#e0a53a"); text(d, (w / 2, 210), "We see through you", font("script", 66), "#efe3c4")
        text(d, (w / 2, 390), "DECEMBER 1979", font("bold", 56), "#b3230f")
        for i, c in enumerate("SMTWTFS"): text(d, (70 + i * 83, 460), c, font("sign", 34), "#4a3c30")
        for k in range(1, 32):
            i = k + 5
            x, y = 70 + (i % 7) * 83, 520 + (i // 7) * 62
            text(d, (x, y), str(k), font("sign", 40), "#2a2320")
            if k < 31: d.line((x - 26, y - 20, x + 26, y + 20), fill="#b3230f", width=5)
    card("calendar", (640, 900), "#f0ead8", calendar)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    marks(); cluster(); radio(); beam(); chainlink(); signs()
    print(sum(p.stat().st_size for p in OUT.glob("*.*") if p.suffix != ".import") // 1024, "KB")
