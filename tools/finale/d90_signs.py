#!/usr/bin/env python3
"""Draws what is engraved in the great clock on 90, as distances to the line, so that it stays sharp close up.

  tools/finale/d90_signs.py     art/pictures/finale_d90/{rows,signs}.png and room.jpg

rows.png has bands of letters that run once round a ring: hours, months, zodiac, stars, and the lines
on the walls. signs.png has 8 by 6 squares, the 24 signs of the wise, 12 constellations and 12
signs of the zodiac, and below them the 24 names. room.jpg is what the gold mirrors: the hall itself.
A gray of 0.5 is the edge of a line, and lighter is inside.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/finale_d90"
FONT = str(ROOT / "art/fonts/%s.ttf")
STAR = "✶"

HOURS = "I II III IIII V VI VII VIII IX X XI XII".split()
MONTHS = "IANVARIVS FEBRVARIVS MARTIVS APRILIS MAIVS IVNIVS IVLIVS AVGVSTVS SEPTEMBER OCTOBER NOVEMBER DECEMBER".split()
ZODIAC = "ARIES TAVRVS GEMINI CANCER LEO VIRGO LIBRA SCORPIVS SAGITTARIVS CAPRICORNVS AQVARIVS PISCES".split()
STARS = "ALDEBARAN RIGEL CAPELLA SIRIVS PROCYON REGVLVS SPICA ARCTVRVS VEGA ALTAIR DENEB FOMALHAVT".split()
WALL = ["LIGHTS MANY SAW I, VIVID AND TRIUMPHANT, MAKE US A CENTRE AND THEMSELVES A CIRCLE", "THUS I BEHELD THE GLORIOUS WHEEL MOVE ROUND, AND RENDER VOICE TO VOICE"]
NAMES = ["Thomas Aquinas", "Albert of Cologne", "Gratian", "Peter Lombard", "Solomon", "Dionysius", "Orosius", "Boethius", "Isidore", "Bede", "Richard of St Victor", "Siger",
         "Bonaventure", "Illuminato", "Augustine", "Hugh of St Victor", "Peter Mangiadore", "Peter of Spain", "Nathan", "Chrysostom", "Anselm", "Donatus", "Rabanus", "Joachim"]

# Right ascension in hours and declination in degrees of the main stars, and the lines between them.
SKY = [
    ([(2.12, 23.46), (1.91, 20.8), (1.89, 19.3), (2.83, 27.26)], [(3, 0), (0, 1), (1, 2)]),
    ([(4.60, 16.5), (5.44, 28.6), (5.63, 21.1), (4.33, 15.6), (4.38, 17.5), (4.48, 19.2), (4.01, 12.5), (3.79, 24.1), (3.41, 9.0)], [(0, 2), (0, 3), (3, 4), (4, 5), (5, 1), (3, 6), (6, 8), (4, 7)]),
    ([(7.58, 31.9), (7.76, 28.0), (6.63, 16.4), (6.73, 25.1), (6.38, 22.5), (7.34, 22.0), (7.07, 20.6), (7.43, 27.8), (7.19, 30.2), (7.74, 24.4), (7.30, 16.5), (6.75, 12.9), (6.88, 34.0)], [(0, 8), (8, 3), (3, 4), (8, 12), (8, 7), (7, 1), (7, 5), (5, 6), (6, 2), (5, 10), (10, 11), (7, 9)]),
    ([(8.97, 11.9), (8.74, 18.15), (8.72, 21.5), (8.78, 28.8), (8.28, 9.2)], [(3, 2), (2, 1), (1, 0), (1, 4)]),
    ([(10.14, 11.97), (10.12, 16.8), (10.33, 19.8), (10.28, 23.4), (9.88, 26.0), (9.76, 23.8), (11.24, 20.5), (11.24, 15.4), (11.82, 14.6)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (2, 6), (6, 8), (8, 7), (7, 6), (7, 0)]),
    ([(13.42, -11.2), (12.69, -1.45), (12.93, 3.4), (13.04, 10.96), (12.33, -0.67), (11.84, 1.76), (13.58, -0.6), (14.03, 1.5), (13.17, -5.5), (14.27, -6.0), (14.72, -5.66)], [(5, 4), (4, 1), (1, 2), (2, 3), (2, 6), (6, 7), (1, 8), (8, 0), (0, 6), (0, 9), (9, 10)]),
    ([(14.85, -16.0), (15.28, -9.4), (15.59, -14.8), (15.07, -25.3), (15.62, -28.1), (15.64, -29.8)], [(0, 1), (1, 2), (0, 2), (0, 3), (2, 4), (4, 5)]),
    ([(16.49, -26.4), (16.35, -25.6), (16.60, -28.2), (16.09, -19.8), (16.0, -22.6), (15.98, -26.1), (16.84, -34.3), (16.87, -38.0), (16.9, -42.4), (17.2, -43.2), (17.62, -43.0), (17.79, -40.1), (17.71, -39.0), (17.56, -37.1)], [(1, 3), (1, 4), (1, 5), (1, 0), (0, 2), (2, 6), (6, 7), (7, 8), (8, 9), (9, 10), (10, 11), (11, 12), (12, 13)]),
    ([(18.40, -34.4), (18.35, -29.8), (18.47, -25.4), (18.76, -27.0), (18.92, -26.3), (19.12, -27.7), (19.04, -29.9), (18.10, -30.4), (18.23, -21.06)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3), (6, 0), (1, 7), (7, 0), (1, 3), (2, 8)]),
    ([(20.30, -12.5), (20.35, -14.8), (20.77, -25.3), (20.86, -26.9), (21.44, -22.4), (21.78, -16.1), (21.67, -16.7), (21.37, -16.8), (21.10, -17.2)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 0)]),
    ([(21.53, -5.6), (22.10, -0.32), (22.36, -1.4), (22.48, -0.02), (22.59, -0.12), (20.79, -9.5), (22.28, -7.8), (22.88, -7.6), (22.91, -15.8), (23.16, -21.2)], [(5, 0), (0, 1), (1, 2), (2, 3), (3, 4), (1, 6), (4, 7), (7, 8), (8, 9)]),
    ([(26.03, 2.76), (25.52, 15.3), (25.76, 9.2), (25.05, 7.9), (24.81, 7.6), (23.99, 6.86), (23.67, 5.6), (23.47, 6.4), (23.29, 3.3), (23.45, 1.26), (23.70, 1.78), (25.32, 27.3), (25.19, 30.1)], [(12, 11), (11, 1), (1, 2), (2, 0), (0, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 9), (9, 10), (10, 6)]),
]


def distances(ink, reach):
    """Gray 0.5 at the edge, and `reach` pixels to white or black."""
    d = distance_transform_edt(ink) - distance_transform_edt(~ink)
    return np.clip(0.5 + d / reach / 2, 0, 1)


def band(words, long, high, even=True, font="garamond", letter=0.6, thick=0.0):
    """A strip `long` by `high` meters. Even words each stand in the middle of their share."""
    dots = 110
    canvas = Image.new("L", (round(long * dots), round(high * dots)), 0)
    draw = ImageDraw.Draw(canvas)
    type_ = ImageFont.truetype(FONT % font, round(high * dots * letter / 0.65))
    mark = ImageFont.truetype(FONT % "symbols", round(high * dots * 0.42))
    w, h = canvas.size
    if even:
        for i, word in enumerate(words):
            draw.text(((i + 0.5) * w / len(words), h * 0.52), word, 255, type_, anchor="mm", stroke_width=round(thick * dots))
            x, r = i * w / len(words), h * 0.17
            draw.polygon([(x + 1 + r * k * np.cos(a), h / 2 + r * k * np.sin(a)) for j in range(16) for a, k in [(j * np.pi / 8, 1.0 if j % 4 == 0 else 0.7 if j % 2 == 0 else 0.3)]], 255)
            if i == 0:
                draw.polygon([(w + r * k * np.cos(a), h / 2 + r * k * np.sin(a)) for j in range(16) for a, k in [(j * np.pi / 8, 1.0 if j % 4 == 0 else 0.7 if j % 2 == 0 else 0.3)]], 255)
    else:
        text = ("   " + STAR + "   ").join(words)
        size = draw.textlength(text.replace(STAR, " "), type_)
        share = w / len(words)
        for i, word in enumerate(words):
            draw.text(((i + 0.5) * share, h * 0.52), word, 255, type_, anchor="mm", stroke_width=round(thick * dots))
            print(word[:20], draw.textlength(word, type_) / share)
            draw.text((max(i * share, h * 0.3), h * 0.5), "*", 255, type_, anchor="mm")
    ink = np.array(canvas) > 127
    gray = distances(ink, high * dots * 0.07)
    return np.array(Image.fromarray((gray * 255).astype(np.uint8)).resize((8192, 160), Image.LANCZOS))


N = 1536


class Sign:
    """A square from -1 to 1, y up, drawn with thick lines."""

    def __init__(self):
        self.canvas = Image.new("L", (N, N), 0)
        self.draw = ImageDraw.Draw(self.canvas)

    def at(self, p):
        return [((x * 0.5 + 0.5) * N, (0.5 - y * 0.5) * N) for x, y in p]

    def line(self, p, wide=0.05, ink=255):
        q = self.at(p)
        w = wide * N / 2
        self.draw.line(q, ink, round(w), joint="curve")
        for x, y in (q[0], q[-1]):
            self.draw.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), ink)
        return self

    def fill(self, p, ink=255):
        self.draw.polygon(self.at(p), ink)
        return self

    def ring(self, x, y, r, wide=0.05, a=0.0, b=360.0, ink=255):
        return self.line([(x + r * np.cos(t), y + r * np.sin(t)) for t in np.radians(np.linspace(a, b, 97))], wide, ink)

    def dot(self, x, y, r, ink=255):
        return self.fill([(x + r * np.cos(t), y + r * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 48)], ink)

    def star(self, x, y, r, points=8, inner=0.38, turn=0.0, ink=255):
        return self.fill([(x + r * k * np.sin(a + turn), y + r * k * np.cos(a + turn)) for j in range(points * 2) for a, k in [(j * np.pi / points, 1.0 if j % 2 == 0 else inner)]], ink)

    def leaf(self, a, b, wide, ink=255, vein=0.02):
        a, b = np.array(a, float), np.array(b, float)
        side = np.array([-(b - a)[1], (b - a)[0]])
        t = np.linspace(0, 1, 24)
        curve = np.sin(np.pi * t ** 0.8)[:, None] * wide / 2
        self.fill([*(a + (b - a) * t[:, None] + side * curve), *(a + (b - a) * t[::-1, None] - side * curve[::-1])], ink)
        if vein:
            self.line([a + (b - a) * 0.1, a + (b - a) * 0.86], vein, 0)
        return self

    def text(self, word, x, y, size, font="garamond", ink=255):
        self.draw.text(self.at([(x, y)])[0], word, ink, ImageFont.truetype(FONT % font, round(size * N / 2)), anchor="mm")
        return self


def book(s, y=0.0, k=1.0):
    for side in (-1, 1):
        s.fill([(0, y - 0.32 * k), (side * 0.3 * k, y - 0.24 * k), (side * 0.72 * k, y - 0.3 * k), (side * 0.72 * k, y + 0.28 * k), (side * 0.3 * k, y + 0.34 * k), (0, y + 0.25 * k)])
        s.line([(0, y - 0.3 * k), (0, y + 0.24 * k)], 0.03, 0)
        for i in range(4):
            h = y + (0.17 - i * 0.115) * k
            s.line([(side * 0.12 * k, h), (side * 0.34 * k, h + 0.045 * k), (side * 0.6 * k, h + 0.015 * k)], 0.026 * k, 0)
    s.line([(-0.76 * k, y - 0.36 * k), (0, y - 0.38 * k), (0.76 * k, y - 0.36 * k)], 0.035)
    return s


def signs():
    s = [Sign() for _ in range(24)]
    s[0].dot(0, 0, 0.34).ring(0, 0, 0.2, 0.03, ink=0)                                    # Thomas: a sun.
    for i in range(16):
        a = i * np.pi / 8
        s[0].leaf((0.4 * np.cos(a), 0.4 * np.sin(a)), ((0.86 if i % 2 == 0 else 0.66) * np.cos(a), (0.86 if i % 2 == 0 else 0.66) * np.sin(a)), 0.32, vein=0)
    s[1].line([(0, -0.85), (0.02, -0.2), (0, 0.5)], 0.05).leaf((0, 0.3), (0, 0.9), 0.5)  # Albert: a plant, for his herbal.
    for side in (-1, 1):
        for y, r in ((-0.45, 0.62), (-0.12, 0.6), (0.2, 0.46)):
            s[1].leaf((0, y), (side * r, y + 0.34), 0.42)
    s[2].line([(0, -0.7), (0, 0.72)], 0.055).line([(-0.62, 0.5), (0.62, 0.5)], 0.055).line([(-0.3, -0.72), (0.3, -0.72)], 0.08).dot(0, 0.74, 0.07) # Gratian: scales, for both the courts.
    for side in (-1, 1):
        s[2].line([(side * 0.62, 0.5), (side * 0.62 - 0.24, -0.12)], 0.022).line([(side * 0.62, 0.5), (side * 0.62 + 0.24, -0.12)], 0.022)
        s[2].fill([(side * 0.62 + 0.28 * np.cos(t), -0.12 + 0.24 * np.sin(t)) for t in np.linspace(np.pi, 2 * np.pi, 24)])
    for x, y in ((-0.34, 0.06), (0.34, -0.06)):                                          # Lombard: the widow's two mites.
        s[3].dot(x, y, 0.42).ring(x, y, 0.33, 0.025, ink=0).line([(x - 0.18, y), (x + 0.18, y)], 0.05, 0).line([(x, y - 0.18), (x, y + 0.18)], 0.05, 0)
    s[3].ring(0.34, -0.06, 0.45, 0.03, ink=0)
    s[4].ring(0, 0, 0.8, 0.05)                                                           # Solomon: the seal of his ring.
    for turn in (0, np.pi):
        p = [(0.76 * np.sin(turn + k * 2 * np.pi / 3), 0.76 * np.cos(turn + k * 2 * np.pi / 3)) for k in (0, 1, 2, 0)]
        s[4].line(p, 0.07)
    s[4].dot(0, 0, 0.1)
    s[5].dot(0, 0, 0.07)                                                                 # Dionysius: nine orders of angels.
    for i in range(9):
        s[5].ring(0, 0, 0.16 + i * 0.085, 0.034 if i % 3 != 2 else 0.05)
    s[6].ring(0, 0, 0.76, 0.07).line([(-0.76, 0.0), (0.76, 0.0)], 0.06).line([(0, 0), (0, -0.76)], 0.06).line([(0, 0.76), (0, 1.0)], 0.05).line([(-0.1, 0.9), (0.1, 0.9)], 0.05) # Orosius: the round world in three parts.
    s[6].text("A", 0, 0.36, 0.5).text("E", -0.34, -0.3, 0.42).text("AF", 0.33, -0.3, 0.36)
    s[7].ring(0, 0, 0.74, 0.07).ring(0, 0, 0.2, 0.05).dot(0, 0, 0.07)                    # Boethius: the wheel of Fortune.
    for i in range(8):
        a = i * np.pi / 4
        s[7].line([(0.2 * np.cos(a), 0.2 * np.sin(a)), (0.74 * np.cos(a), 0.74 * np.sin(a))], 0.05).dot(0.88 * np.cos(a), 0.88 * np.sin(a), 0.055)
    book(s[8], -0.24, 1.0).text("A B C", 0, 0.5, 0.5)                                     # Isidore: the origins of words.
    s[9].line([(-0.42, 0.78), (0.42, 0.78)], 0.09).line([(-0.42, -0.78), (0.42, -0.78)], 0.09) # Bede: an hourglass, for the reckoning of time.
    s[9].line([(-0.34, 0.74), (-0.32, 0.4), (-0.05, 0.03), (-0.05, -0.03), (-0.32, -0.4), (-0.34, -0.74)], 0.045).line([(0.34, 0.74), (0.32, 0.4), (0.05, 0.03), (0.05, -0.03), (0.32, -0.4), (0.34, -0.74)], 0.045)
    s[9].fill([(-0.22, 0.34), (0.22, 0.34), (0.03, 0.06), (-0.03, 0.06)]).fill([(-0.29, -0.7), (0.29, -0.7), (0.12, -0.42), (0, -0.34), (-0.12, -0.42)]).line([(0, 0.05), (0, -0.4)], 0.025)
    t = np.linspace(-1, 1, 40)                                                           # Richard: the eye of contemplation.
    s[10].line([(x * 0.86, 0.42 * (1 - x * x)) for x in t], 0.06).line([(x * 0.86, -0.42 * (1 - x * x)) for x in t], 0.06).ring(0, 0, 0.27, 0.06).dot(0, 0, 0.13)
    for i in range(9):
        a = np.radians(20 + i * 17.5)
        s[10].line([(0.62 * np.cos(a) * 1.1, 0.58 * np.sin(a)), (0.84 * np.cos(a) * 1.1, 0.84 * np.sin(a))], 0.035)
    for i in range(-4, 5):                                                               # Siger: a sheaf, for the Street of Straw.
        s[11].line([(i * 0.055, -0.8), (i * 0.03, -0.1), (i * 0.12, 0.42)], 0.032).leaf((i * 0.115, 0.36), (i * 0.165, 0.86 - abs(i) * 0.035), 0.36, vein=0.012)
    s[11].line([(-0.24, -0.16), (0.24, -0.16)], 0.11).line([(-0.22, -0.16), (0.22, -0.16)], 0.02, 0)
    s[12].line([(0, -0.88), (0, 0.7)], 0.07)                                             # Bonaventure: the tree of life.
    for i, y in enumerate((-0.35, -0.05, 0.25)):
        for side in (-1, 1):
            r = 0.66 - i * 0.13
            s[12].line([(0, y), (side * r * 0.6, y + 0.06), (side * r, y + 0.26)], 0.04).dot(side * r, y + 0.33, 0.105).dot(side * r, y + 0.33, 0.045, 0)
    s[12].dot(0, 0.76, 0.13).dot(0, 0.76, 0.055, 0).line([(-0.3, -0.88), (0.3, -0.88)], 0.06)
    u = np.linspace(0, 1, 90)                                                            # Illuminato: the cord with three knots.
    s[13].line([(0.34 * np.sin(q * 7.0) * (1 - q * 0.5), 0.86 - 1.72 * q) for q in u], 0.085)
    for q in (0.5, 0.68, 0.86):
        x, y = 0.34 * np.sin(q * 7.0) * (1 - q * 0.5), 0.86 - 1.72 * q
        s[13].dot(x, y, 0.13).line([(x - 0.1, y - 0.05), (x + 0.1, y + 0.05)], 0.025, 0)
    s[14].fill([(-0.6, 0.72), (0.6, 0.72), (0.56, 0.42), (0.14, 0.5), (0.12, -0.6), (0.24, -0.8), (-0.24, -0.8), (-0.12, -0.6), (-0.14, 0.5), (-0.56, 0.42)]).line([(0, 0.56), (0, -0.66)], 0.025, 0) # Augustine, a brother of Francis: the tau.
    s[15].fill([(-0.82, -0.12), (0.82, -0.12), (0.56, -0.56), (-0.56, -0.56)]).line([(-0.66, -0.3), (0.66, -0.3)], 0.025, 0).fill([(-0.42, -0.06), (0.42, -0.06), (0.42, 0.3), (0, 0.6), (-0.42, 0.3)]) # Hugh: the ark he drew.
    s[15].fill([(-0.09, -0.04), (0.09, -0.04), (0.09, 0.2), (-0.09, 0.2)], 0)
    s[15].line([(x, -0.74 + 0.05 * np.sin(x * 14)) for x in np.linspace(-0.9, 0.9, 60)], 0.045)
    book(s[16], 0.0, 1.12)                                                               # Peter Mangiadore, who devoured books.
    s[17].line([(-0.6, -0.6), (0.6, -0.6), (0.6, 0.6), (-0.6, 0.6), (-0.6, -0.6)], 0.045).line([(-0.6, -0.6), (0.6, 0.6)], 0.035).line([(-0.6, 0.6), (0.6, -0.6)], 0.035) # Peter of Spain: the square of opposites.
    for x, y, w in ((-0.6, 0.6, "A"), (0.6, 0.6, "E"), (-0.6, -0.6, "I"), (0.6, -0.6, "O")):
        s[17].dot(x, y, 0.21).text(w, x, y + 0.01, 0.34, ink=0)
    s[18].line([(-0.02, -0.85), (-0.02, 0.4), (0.02, 0.62), (0.18, 0.78), (0.38, 0.72), (0.46, 0.52), (0.36, 0.36)], 0.085) # Nathan: a shepherd's crook, for the lamb.
    s[18].star(-0.44, 0.36, 0.2, 8).star(-0.46, -0.3, 0.13, 8).star(0.42, -0.2, 0.15, 8)
    s[19].leaf((0, 0.1), (0, -0.72), 0.62, vein=0)                                       # Chrysostom, the golden mouth: a bee.
    for y in (-0.1, -0.28, -0.46):
        s[19].line([(-0.27, y + 0.03), (0, y - 0.03), (0.27, y + 0.03)], 0.055, 0)
    s[19].dot(0, 0.2, 0.17).dot(0, 0.45, 0.115).line([(-0.04, 0.52), (-0.2, 0.8)], 0.028).line([(0.04, 0.52), (0.2, 0.8)], 0.028)
    for side in (-1, 1):
        s[19].leaf((side * 0.12, 0.24), (side * 0.86, 0.5), 0.4).leaf((side * 0.12, 0.12), (side * 0.72, -0.12), 0.36)
    for r, k in ((0.86, 0.05), (0.58, 0.045), (0.34, 0.04)):                             # Anselm: that than which no greater can be thought.
        s[20].line([(r * np.sin(q * 2 * np.pi / 3), r * np.cos(q * 2 * np.pi / 3) - 0.1) for q in range(4)], k)
    s[20].star(0, -0.1, 0.13, 8)
    s[21].text("A", 0, 0.02, 1.7)                                                        # Donatus: the first letter of the first art.
    for i in range(-3, 4):                                                               # Rabanus: his poems in the shape of a cross.
        for j in range(-3, 4):
            if abs(i) <= 1 or abs(j) <= 1:
                s[22].dot(i * 0.24, j * 0.24, 0.085)
    s[22].line([(-0.36, 0.86), (0.36, 0.86), (0.36, 0.36), (0.86, 0.36), (0.86, -0.36), (0.36, -0.36), (0.36, -0.86), (-0.36, -0.86), (-0.36, -0.36), (-0.86, -0.36), (-0.86, 0.36), (-0.36, 0.36), (-0.36, 0.86)], 0.035)
    for i, x in enumerate((-0.42, 0.0, 0.42)):                                           # Joachim: his three circles.
        s[23].ring(x, 0, 0.44, 0.03, ink=0) if i else None
        s[23].ring(x, 0, 0.4, 0.075)
    for stars, lines in SKY:
        q = Sign()
        p = np.array(stars)
        p[:, 0] *= -15 * np.cos(np.radians(p[:, 1].mean()))
        p -= (p.min(0) + p.max(0)) / 2
        p *= 0.72 / np.abs(p).max()
        for a, b in lines:
            way = p[b] - p[a]
            off = way / np.linalg.norm(way) * 0.12
            if np.linalg.norm(way) > 0.26:
                q.line([p[a] + off, p[b] - off], 0.02)
        for i, (x, y) in enumerate(p):
            q.star(x, y, 0.15 if i == 0 else 0.10, 8, 0.36)
        s.append(q)
    for i in range(12):
        s.append(Sign().text(chr(0x2648 + i), 0, 0.08, 1.3, "symbols"))
    return s


def room():
    """The lit hall as the gold sees it, all round. Left to right is the angle, top to bottom from zenith to nadir."""
    w, h = 1024, 512
    u, v = np.meshgrid((np.arange(w) + 0.5) / w * 2 * np.pi, 90 - (np.arange(h) + 0.5) / h * 180)
    lapis, gold, cream = np.array([0.03, 0.06, 0.25]), np.array([1.0, 0.66, 0.22]), np.array([1.0, 0.93, 0.78])
    picture = np.zeros((h, w, 3))
    rib = np.clip(1 - np.abs((u / (2 * np.pi) * 24 + 0.5) % 1 - 0.5) / 0.08, 0, 1)
    up = np.clip(v / 90, 0, 1)
    vault = lapis * (0.7 + 0.5 * (1 - up))[..., None] + gold * (rib * 0.8)[..., None]
    for ring, wide in ((48, 1.6), (62, 1.8), (80, 5)):
        vault += gold * np.exp(-((v - ring) / wide) ** 2)[..., None] * 1.1
    bay = np.abs((u / (2 * np.pi) * 24) % 1 - 0.5) * 2
    arch = (bay < 0.6) & (v > 1) & (v < 20 - 7 * (bay / 0.6) ** 2)
    wall = np.where(arch[..., None], gold * 0.16, gold * 0.75) * (0.75 + 0.5 * (np.sin(v * 2.4) > 0.3))[..., None]
    ground = np.where((np.sin(np.abs(v) ** 0.9 * 1.1) > 0)[..., None], gold * 0.55, lapis * 0.9)
    picture = np.where((v > 26)[..., None], vault, np.where((v > 0)[..., None], wall, ground))
    dial = np.hypot((u - np.pi) * 57.3, v - 16)
    picture = np.where((dial < 14)[..., None], cream * (0.8 + 0.6 * np.cos(dial * 1.6))[..., None], picture)
    for i in range(24):
        for e, off in ((7, 0.0), (13, 0.13)):
            far = np.hypot(((u - (i + 0.5) / 24 * 2 * np.pi - off + np.pi) % (2 * np.pi) - np.pi) * 57.3, v - e)
            picture += cream * (1.6 * np.exp(-(far / 1.6) ** 2) + 0.35 * np.exp(-far / 4))[..., None]
    for k in range(3):
        picture[..., k] = gaussian_filter(picture[..., k], (3.0, 3.5), mode=("nearest", "wrap"))
    return np.clip(picture / 2.0, 0, 1) ** (1 / 2.2)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    rows = [band(HOURS * 2, 58.1, 1.15, letter=0.54, font="serif_bold"), band(MONTHS, 102, 1.05, letter=0.56), band(ZODIAC, 132, 1.25, letter=0.56), band(STARS, 81, 1.2, letter=0.46),
            band(WALL, 83.4, 0.95, even=False, letter=0.6)]
    sheet = np.zeros((1024, 8192), np.uint8)
    for i, row in enumerate(rows):
        sheet[i * 160:i * 160 + 160] = row
    Image.fromarray(sheet).save(OUT / "rows.png", optimize=True)
    sheet = np.zeros((4096, 4096), np.uint8)
    for i, one in enumerate(signs()):
        gray = distances(np.array(one.canvas) > 127, 24)
        small = np.array(Image.fromarray((gray * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS))
        sheet[i // 8 * 512:i // 8 * 512 + 512, i % 8 * 512:i % 8 * 512 + 512] = small
    for i, name in enumerate(NAMES):
        k = 3
        canvas = Image.new("L", (1024 * k, 128 * k), 0)
        size = 92 * k
        while ImageFont.truetype(FONT % "garamond", size).getlength(name.upper()) > 940 * k:
            size -= 2
        ImageDraw.Draw(canvas).text((512 * k, 66 * k), name.upper(), 255, ImageFont.truetype(FONT % "garamond", size), anchor="mm", stroke_width=9)
        gray = distances(np.array(canvas) > 127, 8 * k)
        small = np.array(Image.fromarray((gray * 255).astype(np.uint8)).resize((1024, 128), Image.LANCZOS))
        y = 3072 + i // 4 * 128
        sheet[y:y + 128, i % 4 * 1024:i % 4 * 1024 + 1024] = small
    Image.fromarray(sheet).save(OUT / "signs.png", optimize=True)
    Image.fromarray((room() * 255).astype(np.uint8)).save(OUT / "room.jpg", quality=93)
