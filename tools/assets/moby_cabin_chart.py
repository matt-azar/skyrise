#!/usr/bin/env python3
"""Draws Ahab's chart of the world: currents, sea names and the haunts of the sperm whale, engraved
in the manner of the 1840s. Coasts and rivers are Natural Earth's (public domain).

  tools/assets/moby_cabin_chart.py [FOLDER]     FOLDER holds Natural Earth's GeoJSON files

Fetches what is missing into FOLDER, then writes art/textures/moby_cabin/chart.jpg and
chart_wrinkles.png. The lettering uses Old Standard Italic (SIL OFL). The projection must match
game/props/moby/cabin_chart_sheet.gd: Mercator, 20 E at the left edge, 72 N at the top.
"""
import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_cabin"
HOME = Path(sys.argv[1] if len(sys.argv) > 1 else Path.home() / ".cache/skyrise-tools/natural_earth")
NE = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/"
FILES = {"ne_50m_land.geojson": NE, "ne_50m_lakes.geojson": NE, "ne_50m_rivers_lake_centerlines.geojson": NE,
         "ne_50m_geography_regions_polys.geojson": NE,
         "OldStandard-Italic.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/oldstandardtt/"}

W, H = 3072, 1664 # The finished picture
MARGIN = 72 # Between its edge and the map
LEFT, NORTH = 20.0, 72.0
S = 2 # Drawn this much larger
dice = np.random.default_rng(1841)


def fetch():
    HOME.mkdir(parents=True, exist_ok=True)
    for name, base in FILES.items():
        if not (HOME / name).exists():
            subprocess.run(["curl", "-sSfL", "-A", "Mozilla/5.0", "-o", str(HOME / name), base + name], check=True)


def northing(lat): return math.log(math.tan(math.pi / 4 + math.radians(lat) / 2))


SCALE = (W - 2 * MARGIN) / (2 * math.pi) * S


def at(lon, lat):
    """Where a place is on the large drawing. Longitudes run on from 20 E to 380 E."""
    return (MARGIN * S + math.radians(lon - LEFT) * SCALE, MARGIN * S + (northing(NORTH) - northing(lat)) * SCALE)


def place(lon, lat):
    return at(lon + 360 if lon < LEFT else lon, lat)


X0, Y0, X1, Y1 = MARGIN * S, MARGIN * S, (W - MARGIN) * S, (H - MARGIN) * S
SIZE = (W * S, H * S)


def rings(name):
    for feature in json.loads((HOME / name).read_text())["features"]:
        shape = feature["geometry"]
        if shape["type"] == "Polygon":
            yield feature["properties"], shape["coordinates"]
        elif shape["type"] == "MultiPolygon":
            for part in shape["coordinates"]:
                yield feature["properties"], part


def mask(name, keep=lambda p: True):
    sheet = Image.new("L", SIZE, 0)
    draw = ImageDraw.Draw(sheet)
    for about, part in rings(name):
        if not keep(about):
            continue
        for i, ring in enumerate(part):
            for turn in (0, 360): # Everything is drawn twice, once round the world.
                points = [at(lon + turn, max(min(lat, 84), -84)) for lon, lat in ring]
                if max(p[0] for p in points) > 0 and min(p[0] for p in points) < SIZE[0] and len(points) > 2:
                    draw.polygon(points, fill=0 if i else 255)
    return np.asarray(sheet) > 127


class Ink:
    """A sheet of ink, from 0 to 1, that is drawn on in lines."""

    def __init__(self):
        self.sheet = Image.new("L", SIZE, 0)
        self.draw = ImageDraw.Draw(self.sheet)

    def line(self, points, width=2.0, dark=255):
        self.draw.line([tuple(p) for p in points], fill=int(dark), width=max(1, round(width)), joint="curve")

    def array(self):
        return np.asarray(self.sheet, dtype=np.float32) / 255


def spline(points, step=6.0):
    p = np.array(points, dtype=float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        n = max(int(np.hypot(*(p[i + 1] - p[i])) / step), 2)
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2
                          + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return np.vstack(out + [p[-2:-1]])


FACES = {"plain": str(ROOT / "art/fonts/serif.ttf"), "bold": str(ROOT / "art/fonts/serif_bold.ttf"), "italic": str(HOME / "OldStandard-Italic.ttf")}


def write(ink, text, lon, lat, size, face="italic", turn=0.0, bend=0.0, spread=0.0, dark=235, clear=None):
    """Letters along a gentle arc, their middle at a place. `bend` is degrees from end to end."""
    font = ImageFont.truetype(FACES[face], round(size * S))
    wide = [font.getlength(c) + spread * size * S for c in text]
    total = sum(wide)
    cx, cy = place(lon, lat)
    along = -total / 2
    for c, w in zip(text, wide):
        middle = (along + w / 2) / total if total else 0
        angle = math.radians(turn + bend * middle)
        # A circle through the middle of the word.
        if abs(bend) > 0.1:
            r = total / math.radians(bend)
            a = math.radians(bend) * middle
            px, py = r * math.sin(a), r * (1 - math.cos(a))
        else:
            px, py = middle * total, 0.0
        t = math.radians(turn)
        x, y = cx + px * math.cos(t) - py * math.sin(t), cy + px * math.sin(t) + py * math.cos(t)
        if c != " ":
            pad = round(size * S * 1.2)
            tile = Image.new("L", (2 * pad, 2 * pad), 0)
            ImageDraw.Draw(tile).text((pad, pad), c, font=font, fill=int(dark), anchor="mm" if False else "ms")
            tile = tile.rotate(-math.degrees(angle), resample=Image.BICUBIC, center=(pad, pad))
            spot = (round(x - pad), round(y - pad + size * S * 0.32))
            if clear is not None: # Leaves the paper bare round the letter.
                halo = Image.fromarray(((gaussian_filter(np.asarray(tile, dtype=np.float32), 5 * S) > 9) * 255).astype(np.uint8))
                clear.paste(255, spot, halo)
            ink.sheet.paste(255, spot, tile)
        along += w


def whale(ink, lon, lat, long, flip=False, turn=0.0):
    """A small sperm whale with his spout, as whalemen drew them in the margin."""
    body = [(-1.0, 0.02), (-1.0, -0.13), (-0.9, -0.2), (-0.62, -0.215), (-0.4, -0.19), (0.0, -0.2), (0.22, -0.23), (0.32, -0.17), (0.6, -0.1), (0.82, -0.05),
            (0.98, -0.16), (1.14, -0.17), (1.02, -0.05), (1.13, 0.08), (0.97, 0.05), (0.8, 0.0), (0.5, 0.06), (0.1, 0.13), (-0.3, 0.15), (-0.6, 0.12), (-0.88, 0.08)]
    cx, cy = place(lon, lat)
    t = math.radians(turn)
    size = long * S / 2

    def to(p):
        x, y = p[0] * (-1 if flip else 1) * size, p[1] * size
        return (cx + x * math.cos(t) - y * math.sin(t), cy + x * math.sin(t) + y * math.cos(t))
    ink.draw.polygon([to(p) for p in body], fill=215)
    ink.line([to(p) for p in [(-0.98, 0.05), (-0.8, 0.045), (-0.58, 0.07)]], 1.2 * S, 0)
    ink.draw.ellipse([to((-0.56, -0.01))[0] - S, to((-0.56, -0.01))[1] - S, to((-0.56, -0.01))[0] + S, to((-0.56, -0.01))[1] + S], fill=0)
    for k in (-0.34, -0.14, 0.06):
        ink.line([to((-0.95 + k * f * 0.8 - 0.22 * f, -0.2 - 0.42 * math.sin(f * 2.2))) for f in np.linspace(0, 1, 9)], 1.0 * S, 200)


CURRENTS = [ # (name, points, letters' turn)
    ("JAPAN STREAM", [(128, 24), (136, 31), (146, 36.5), (160, 40), (178, 42), (198, 43)], -8, 171, 45.5, 0),
    ("EQUATORIAL CURRENT", [(262, 7), (240, 10), (215, 11.5), (190, 12), (165, 12), (140, 13)], 0, 222, 14, 0),
    ("", [(268, -6), (245, -5), (222, -6), (200, -7), (178, -7), (160, -5)], 0, 0, 0, 0),
    ("PERU CURRENT", [(281, -44), (284, -34), (285, -24), (281, -14), (272, -6)], 0, 276, -27, -82),
    ("GULF STREAM", [(280, 26), (285, 34), (297, 39.5), (315, 43), (332, 47), (348, 52)], 0, 311, 39.6, -14),
    ("AGULHAS STREAM", [(44, -21), (36, -30), (27, -36.5), (21, -39.5)], 0, 39.5, -34.5, -57),
    ("BRAZIL CURRENT", [(326, -10), (321, -20), (313, -30), (308, -38)], 0, 323, -26, -62),
    ("DRIFT TO THE EASTWARD", [(40, -47), (80, -50), (125, -49), (165, -52), (205, -50), (240, -52), (270, -55)], 0, 105, -53.5, 0),
    ("GUINEA CURRENT", [(338, 6), (352, 3.5), (364, 3.5)], 0, 350, 0.6, 0),
    ("", [(364, -30), (367, -20), (360, -10), (345, -4), (330, -3)], 0, 0, 0, 0),
    ("", [(110, -30), (95, -20), (75, -13), (56, -11)], 0, 0, 0, 0),
    ("", [(210, 38), (228, 34), (238, 26), (242, 18)], 0, 0, 0, 0),
]
GROUNDS = [ # (name, lon, lat, degrees wide and high, whales)
    ("JAPAN GROUND", 154, 33, 15, 6, 1), ("On the Line", 0, 0, 0, 0, 0), ("OFF-SHORE GROUND", 246, -5.5, 13, 6, 1), ("MIDDLE GROUND", 161, -35, 6, 5, 1),
    ("NEW ZEALAND GROUND", 186, -31, 8, 5, 1), ("COAST OF CHILI", 279, -38, 4, 8, 0), ("SEYCHELLE GROUND", 57, -4.5, 8, 5, 1), ("CARROL GROUND", 357, -24, 7, 5, 1),
    ("ON THE PLATE", 315, -36, 6, 4, 0), ("WESTERN ISLANDS", 331, 37, 6, 4, 1), ("Off Cape de Verds", 333, 14.5, 6, 4, 0), ("DELAGOA", 38, -25.5, 3, 4, 0),
    ("GALLIPAGOS", 267, 0.5, 5, 4, 0), ("Off St. Lucas", 246, 21, 5, 3, 0),
]
SEAS = [ # (text, lon, lat, size, spread, bend, turn)
    ("NORTH  PACIFIC  OCEAN", 201, 27.6, 36, 0.36, -10, 0), ("SOUTH  PACIFIC  OCEAN", 226, -21.5, 40, 0.42, 9, 0), ("INDIAN  OCEAN", 79, -24.5, 38, 0.42, 8, 0),
    ("ATLANTIC  OCEAN", 316, 27.2, 26, 0.25, -14, -12), ("ETHIOPIC  OCEAN", 347.5, -15.5, 25, 0.22, 10, 0), ("SOUTHERN  OCEAN", 60, -56, 26, 0.6, 0, 0),
    ("Sea of Okhotsk", 149, 54.5, 17, 0.05, 0, -14), ("Sea of Kamtschatka", 180, 57.5, 18, 0.08, 0, 0), ("Bengal Bay", 88.5, 14, 18, 0.05, 0, 0), ("Arabian Sea", 64, 15, 19, 0.08, 0, 0),
    ("China Sea", 114, 14.2, 17, 0.05, 0, -58), ("Yellow Sea", 123.6, 35.2, 11, 0.0, 0, -65), ("Sooloo Sea", 120.2, 8.4, 10, 0.0, 0, 0), ("Coral Sea", 154, -17, 19, 0.1, 0, 0), ("Timor Straits", 124, -12.4, 12, 0, 0, -15),
    ("Caribbean Sea", 285, 14.8, 14, 0.05, 0, 0), ("Gulf of Mexico", 270, 25.2, 14, 0.02, 0, 0), ("Hudson's Bay", 274.5, 59.5, 17, 0.02, 0, 0), ("Baffin's Bay", 296, 70.2, 14, 0, 0, 0), ("Mozambique", 41, -18, 11, 0, 0, -72),
]
LANDS = [
    ("NEW  HOLLAND", 134, -24.5, 27, 0.25, "plain"), ("Van Diemen's Land", 146.8, -45.3, 12, 0, "italic"), ("NEW ZEALAND", 170.5, -48.8, 13, 0.05, "plain"), ("CHINA", 107, 31, 27, 0.3, "plain"),
    ("RUSSIAN  EMPIRE", 95, 61, 34, 0.55, "plain"), ("TARTARY", 88, 45.5, 22, 0.4, "plain"), ("HINDOSTAN", 78.5, 21.5, 17, 0.08, "plain"), ("PERSIA", 55, 32.5, 15, 0.1, "plain"), ("ARABIA", 45.5, 23.5, 17, 0.12, "plain"),
    ("AFRICA", 30.5, 3.5, 17, 0.12, "plain"), ("AFRICA", 366, 19.5, 28, 0.6, "plain"), ("UNITED STATES", 266.5, 38.5, 22, 0.12, "plain"), ("MEXICO", 257.5, 24.6, 13, 0.1, "plain"), ("BRITISH  AMERICA", 252, 57, 26, 0.35, "plain"),
    ("RUSSIAN AMERICA", 207, 65.5, 15, 0.05, "plain"), ("SOUTH AMERICA", 301, -9, 24, 0.12, "plain"), ("PATAGONIA", 290.6, -44, 11, 0, "plain"), ("GREENLAND", 318, 68.5, 18, 0.2, "plain"),
    ("NIPHON", 145.2, 38.2, 11, 0.02, "plain"), ("Matsmai", 143, 46, 11, 0, "italic"), ("Sikoke", 134.2, 31.4, 10, 0, "italic"), ("Formosa", 124.2, 22.9, 10, 0, "italic"), ("Bashee I.", 124.8, 20.1, 9, 0, "italic"),
    ("Volcano Bay", 147.6, 41.9, 10, 0, "italic"), ("Bonin Is.", 145.6, 27, 10, 0, "italic"), ("Ladrones", 148.5, 16.2, 11, 0, "italic"), ("CAROLINE ISLANDS", 150, 8.6, 12, 0.1, "plain"), ("Mulgrave Is.", 172.5, 6.6, 10, 0, "italic"),
    ("Kingsmill Is.", 175.5, -3.2, 10, 0, "italic"), ("Sandwich Is.", 203, 22.8, 13, 0, "italic"), ("Marquesas", 223, -9.4, 12, 0, "italic"), ("Society Is.", 210, -15.8, 12, 0, "italic"), ("Low Archipelago", 219.5, -17.6, 10, 0, "italic"),
    ("Navigator's Is.", 188.5, -12.7, 11, 0, "italic"), ("Friendly Is.", 187.5, -20.5, 11, 0, "italic"), ("Feejee Is.", 176.2, -16.2, 11, 0, "italic"), ("New Caledonia", 164.5, -23.6, 10, 0, "italic"), ("BORNEO", 114, 0.4, 12, 0.02, "plain"),
    ("SUMATRA", 102, -1.0, 11, 0, "plain"), ("JAVA", 110, -9.2, 11, 0, "plain"), ("NEW GUINEA", 141.5, -5.6, 11, 0, "plain"), ("Manilla", 118, 15.8, 10, 0, "italic"), ("Ceylon", 83.2, 6.6, 10, 0, "italic"), ("MADAGASCAR", 46.8, -20.2, 11, 0, "plain"),
    ("Mauritius", 60.5, -20.6, 10, 0, "italic"), ("Kerguelen's L.", 70, -47.6, 11, 0, "italic"), ("Crozetts", 51.5, -45.0, 11, 0, "italic"), ("St. Paul's", 80, -37.5, 10, 0, "italic"), ("Keeling Is.", 99, -13.4, 10, 0, "italic"),
    ("Cape of Good Hope, or Tormentoso", 32, -43, 12, 0, "italic"), ("Cape Horn", 293, -58, 13, 0, "italic"), ("Falkland Is.", 304, -49.8, 11, 0, "italic"), ("St. Helena", 356, -13.6, 10, 0, "italic"), ("Tristan d'Acunha", 348.5, -40, 11, 0, "italic"),
    ("Juan Fernandez", 278, -32, 10, 0, "italic"), ("Easter I.", 250.5, -29, 10, 0, "italic"), ("Pitcairn's I.", 230, -27, 10, 0, "italic"), ("Azores", 332, 41.2, 11, 0, "italic"), ("Bermuda", 297, 30.3, 10, 0, "italic"), ("Nantucket", 294.6, 41.0, 13, 0, "bold"),
    ("New York", 281.6, 41.6, 10, 0, "italic"), ("Iceland", 341, 62.8, 11, 0, "italic"), ("Kamtschatka", 158.5, 60.6, 10, 0, "italic"), ("Aleutian Is.", 186, 50.6, 11, 0, "italic"), ("Tierra del Fuego", 280.5, -54.6, 10, 0, "italic"),
]


def rose(ink, lon, lat, r):
    cx, cy = place(lon, lat)
    r *= S
    for k, w in ((1.0, 2.4), (0.94, 1), (0.62, 1.4), (0.58, 1)):
        ink.draw.ellipse([cx - r * k, cy - r * k, cx + r * k, cy + r * k], outline=230, width=round(w * S / 1.5))
    for i in range(72):
        a = math.radians(i * 5)
        ink.line([(cx + math.sin(a) * r * k, cy - math.cos(a) * r * k) for k in (0.94, 1.0)], 1.5 * S / 2)
    for tier, (count, long, wide) in enumerate(((16, 0.7, 0.05), (8, 0.86, 0.09), (4, 1.12, 0.14))):
        for i in range(count):
            a = 2 * math.pi * i / count
            if tier < 2 and i % 2 == 0:
                continue
            tip = (cx + math.sin(a) * r * long, cy - math.cos(a) * r * long)
            for side in (-1, 1):
                b = a + side * math.pi / (8 if tier else 16)
                hip = (cx + math.sin(b) * r * wide * 1.6, cy - math.cos(b) * r * wide * 1.6)
                ink.draw.polygon([(cx, cy), tip, hip], fill=230 if side > 0 else 0, outline=230)
    f = r * 0.17 # The lily for north
    top = (cx, cy - r * 1.42)
    ink.draw.polygon([(top[0], top[1] - f), (top[0] + f * 0.42, top[1]), (top[0], top[1] + f), (top[0] - f * 0.42, top[1])], fill=235)
    for side in (-1, 1):
        ink.line(spline([(top[0], top[1] + f * 0.8), (top[0] + side * f * 0.55, top[1] + f * 0.2), (top[0] + side * f * 0.95, top[1] - f * 0.35), (top[0] + side * f * 0.85, top[1] + f * 0.25)], 2), 2.2 * S)
    ink.line([(top[0] - f * 0.6, top[1] + f * 0.5), (top[0] + f * 0.6, top[1] + f * 0.5)], 2 * S)


def title(ink, clear):
    """The cartouche, in the empty sea west of Chili."""
    lon, lat = 232, -42.5
    cx, cy = place(lon, lat)
    wide, high = 590 * S / 2, 196 * S / 2
    clear.paste(255, (round(cx - wide - 8 * S), round(cy - high - 8 * S), round(cx + wide + 8 * S), round(cy + high + 8 * S)))
    for grow, w in ((0, 3), (7, 1), (-9, 1)):
        g = grow * S
        ink.draw.rounded_rectangle([cx - wide - g, cy - high - g, cx + wide + g, cy + high + g], 26 * S, outline=230, width=round(w * S * 0.8))
    for text, y, size, face, spread in (("A CHART OF THE WORLD", -58, 39, "bold", 0.06), ("on MERCATOR'S PROJECTION, shewing the", -24, 19, "italic", 0.02), ("CURRENTS OF THE FOUR OCEANS", 6, 23, "plain", 0.1),
                                        ("and the HAUNTS and SEASONS of the", 32, 19, "italic", 0.02), ("SPERMACETI WHALE", 65, 31, "bold", 0.12), ("Corrected at sea.", 88, 14, "italic", 0.02)):
        font = ImageFont.truetype(FACES[face], round(size * S))
        w = [font.getlength(c) + spread * size * S for c in text]
        x = cx - sum(w) / 2
        for c, step in zip(text, w):
            ink.draw.text((x, cy + y * S), c, font=font, fill=235, anchor="ls")
            x += step


def main():
    fetch()
    OUT.mkdir(parents=True, exist_ok=True)
    print("land")
    land = mask("ne_50m_land.geojson")
    lakes = mask("ne_50m_lakes.geojson", lambda p: p.get("scalerank", 9) <= 1)
    land &= ~lakes
    ys, xs = np.mgrid[0:SIZE[1], 0:SIZE[0]]
    inside = (xs >= X0) & (xs <= X1) & (ys >= Y0) & (ys <= Y1)
    sea_far = distance_transform_edt(~land).astype(np.float32)
    land_far = distance_transform_edt(land).astype(np.float32)
    ink = np.zeros(SIZE[::-1], dtype=np.float32)
    # The coast, and the engraver's water lines, each fainter and farther from the last
    ink = np.maximum(ink, np.clip(1.35 * S - np.abs(sea_far - land_far), 0, 1))
    for k, far in enumerate((4.5, 9.5, 15.5, 23, 32)):
        ink = np.maximum(ink, np.clip(0.95 * S - np.abs(sea_far - far * S), 0, 1) * (0.62 - 0.1 * k) * ~land)
    # Short level strokes close to the shore
    strokes = (ys % (3 * S) < S) & (sea_far < 9 * S) & ~land
    ink = np.maximum(ink, strokes * 0.3 * np.clip(1 - sea_far / (9 * S), 0, 1))

    print("lines")
    lines = Ink()
    for lon in range(20, 381, 10):
        x = at(lon, 0)[0]
        lines.line([(x, Y0), (x, Y1)], S * (0.9 if lon % 30 == 0 or True else 0.5), 105 if lon % 30 == 0 else 62)
    for lat in range(-60, 71, 10):
        y = at(20, lat)[1]
        if Y0 < y < Y1:
            lines.line([(X0, y), (X1, y)], S * 0.9, 105 if lat % 30 == 0 else 62)
    roses = [(98, -41.5, 62), (226, 47, 50)]
    for lon, lat, _ in roses: # Rhumbs
        cx, cy = place(lon, lat)
        for i in range(32):
            a = 2 * math.pi * i / 32
            lines.line([(cx + math.sin(a) * 90 * S, cy - math.cos(a) * 90 * S), (cx + math.sin(a) * 9000, cy - math.cos(a) * 9000)], S * 0.6, 48 if i % 4 else 78)
    ink = np.maximum(ink, lines.array() * ~land * np.clip(sea_far / (6 * S), 0, 1))

    dots = Ink()
    for lat in (23.45, -23.45):
        y = at(20, lat)[1]
        for x in np.arange(X0, X1, 13 * S):
            dots.line([(x, y), (x + 8 * S, y)], S, 170)
    y = at(20, 0)[1]
    for off, w in ((-2.2, 1.4), (2.2, 1.4)):
        dots.line([(X0, y + off * S), (X1, y + off * S)], w * S, 225)
    ink = np.maximum(ink, dots.array() * (0.55 + 0.45 * ~land))

    print("land inside")
    hills = Ink()
    for about, part in rings("ne_50m_geography_regions_polys.geojson"):
        if about.get("FEATURECLA") != "Range/mtn" or about.get("SCALERANK", 9) > 5:
            continue
        points = [place(lon, max(min(lat, 80), -70)) for lon, lat in part[0]]
        if max(p[0] for p in points) - min(p[0] for p in points) > SIZE[0] / 2:
            continue
        sheet = Image.new("L", SIZE, 0)
        ImageDraw.Draw(sheet).polygon(points, fill=255)
        x0, y0, x1, y1 = [int(v) for v in sheet.getbbox() or (0, 0, 0, 0)]
        inside_range = np.asarray(sheet) > 0
        for hy in np.arange(y0, y1, 8.5 * S):
            for hx in np.arange(x0, x1, 12 * S):
                px, py = hx + dice.uniform(-4, 4) * S, hy + dice.uniform(-2.5, 2.5) * S
                if not (0 <= int(py) < SIZE[1] and 0 <= int(px) < SIZE[0]) or not inside_range[int(py), int(px)] or land_far[int(py), int(px)] < 5 * S:
                    continue
                tall = dice.uniform(4.5, 7.5) * S # One small hill, shaded on its east side
                hills.line(spline([(px - 6 * S, py), (px - 2 * S, py - tall * 0.75), (px, py - tall), (px + 2.4 * S, py - tall * 0.7), (px + 6 * S, py)], 3), S * 0.9, 190)
                for k in range(4):
                    hills.line([(px + (0.6 + k * 1.3) * S, py - tall * (0.92 - k * 0.2)), (px + (2.0 + k * 1.4) * S, py)], S * 0.7, 165)
    for feature in json.loads((HOME / "ne_50m_rivers_lake_centerlines.geojson").read_text())["features"]:
        if feature["properties"]["scalerank"] > 4:
            continue
        shape = feature["geometry"]
        for part in ([shape["coordinates"]] if shape["type"] == "LineString" else shape["coordinates"]):
            for turn in (0, 360):
                points = [at(lon + turn, lat) for lon, lat in part]
                if max(p[0] for p in points) > X0 and min(p[0] for p in points) < X1:
                    hills.line(points, S * 1.1, 150)
    ink = np.maximum(ink, hills.array() * land)

    print("grounds and currents")
    haunts = np.zeros_like(ink)
    for name, lon, lat, wide, high, _ in GROUNDS:
        if not wide:
            continue
        cx, cy = place(lon, lat)
        rx, ry = math.radians(wide) * SCALE, math.radians(high) * SCALE
        wobble = 1 + 0.07 * np.sin(3 * np.arctan2(ys - cy, xs - cx) + lon) + 0.04 * np.sin(7 * np.arctan2(ys - cy, xs - cx))
        far = np.hypot((xs - cx) / rx, (ys - cy) / ry) / wobble
        slant = ((xs + ys) % (7 * S)) < 1.1 * S
        haunts = np.maximum(haunts, np.where((far < 1) & ~land, slant * (0.18 + 0.4 * np.clip(far, 0, 1) ** 3), 0))
        haunts = np.maximum(haunts, np.clip(1 - np.abs(far - 1) * rx / (1.6 * S), 0, 1) * 0.55 * ~land)
    band = np.abs(ys - at(20, 0)[1]) < math.radians(3.2) * SCALE # Along the Line
    x_from, x_to = at(168, 0)[0], at(236, 0)[0]
    ends = np.clip(np.minimum(xs - x_from, x_to - xs) / (60 * S), 0, 1)
    haunts = np.maximum(haunts, np.where(band & ~land, (((xs + ys) % (7 * S)) < 1.1 * S) * 0.42 * ends, 0))
    ink = np.maximum(ink, haunts)
    flow = Ink()
    for name, points, *_ in CURRENTS:
        path = spline([place(*p) if p[0] < 380 else at(*p) for p in points], 5 * S)
        side = np.gradient(path, axis=0)
        side = np.stack([-side[:, 1], side[:, 0]], axis=1) / np.hypot(*side.T)[:, None]
        for k in (-1.6, -0.5, 0.5, 1.6):
            wave = path + side * (k * 4.2 * S + 1.4 * S * np.sin(np.arange(len(path)) * 0.33 + k)[:, None])
            for i in range(int(abs(k) * 4), len(wave) - 7, 11): # Broken strokes, like combed water
                flow.line(wave[i:i + 9], S * 1.0, 150)
        for i in range(12, len(path) - 4, 34):
            way = path[i + 3] - path[i]
            way /= np.hypot(*way)
            across = np.array([-way[1], way[0]])
            tip = path[i] + way * 11 * S
            flow.draw.polygon([tuple(tip), tuple(path[i] + across * 5.5 * S), tuple(path[i] + way * 3 * S), tuple(path[i] - across * 5.5 * S)], fill=225)
    ink = np.maximum(ink, flow.array() * ~land)

    print("words")
    words, bare = Ink(), Image.new("L", SIZE, 0)
    for name, _, _, lon, lat, turn in CURRENTS:
        if name:
            write(words, name, lon, lat, 11.5, "italic", turn, 0, 0.12, 225, bare)
    for name, lon, lat, wide, high, whales in GROUNDS:
        if wide:
            write(words, name, lon, lat, 12.5, "italic", 0, 0, 0.06, 245, bare)
            if whales:
                whale(words, lon + wide * 0.35, lat + high * 0.55 - (0 if lat > 0 else 0), 46, lon > 200)
    write(words, "ON THE LINE", 203, 1.6, 14, "italic", 0, 0, 0.5, 245, bare)
    write(words, "T H E   L I N E", 342, -1.8, 10, "italic", 0, 0, 0.0, 215, bare)
    for lon, flip in ((196, False), (222, True)):
        whale(words, lon, -2.9, 48, flip)
    write(words, "Tropic of Cancer", 226, 21.6, 11, "italic", 0, 0, 0.04, 215, bare)
    write(words, "Tropic of Capricorn", 262, -25.2, 11, "italic", 0, 0, 0.04, 215, bare)
    for text, lon, lat, size, spread, bend, turn in SEAS:
        write(words, text, lon, lat, size, "italic", turn, bend, spread, 245, bare)
    for text, lon, lat, size, spread, face in LANDS:
        write(words, text, lon, lat, size, face, 0, 0, spread, 240, bare)
    title(words, bare)
    for lon, lat, r in roses:
        cx, cy = place(lon, lat)
        ImageDraw.Draw(bare).ellipse([cx - r * S * 1.1, cy - r * S * 1.1, cx + r * S * 1.1, cy + r * S * 1.1], fill=255)
        rose(words, lon, lat, r)
    ink *= 1 - 0.88 * gaussian_filter(np.asarray(bare, dtype=np.float32) / 255, 1.5 * S)
    ink = np.maximum(ink, words.array()) * inside

    print("border")
    edge = Ink()
    for grow, w in ((0, 1.2), (9, 1.0), (18, 1.0), (24, 4.0)):
        g = grow * S
        edge.draw.rectangle([X0 - g, Y0 - g, X1 + g, Y1 + g], outline=240, width=round(w * S))
    number = ImageFont.truetype(FACES["plain"], 19 * S)
    for lon in range(20, 380): # Degrees, black and white by turns
        a, b = at(lon, 0)[0], at(lon + 1, 0)[0]
        if lon % 2 == 0:
            for y in (Y0 - 9 * S, Y1):
                edge.draw.rectangle([a, y, b, y + 9 * S], fill=235)
        if lon % 10 == 0:
            real = lon if lon <= 180 else 360 - lon if lon < 360 else lon - 360
            for y in (Y0 - 41 * S, Y1 + 41 * S):
                edge.draw.text((a, y), "%d°" % abs(real), font=number, fill=240, anchor="mm")
            for y in (Y0 - 18 * S, Y1 + 9 * S):
                edge.draw.rectangle([a - S, y, a + S, y + 9 * S], fill=240)
    for lat in range(-60, 72):
        a, b = at(20, lat)[1], at(20, lat + 1)[1]
        if a > Y1 + 2 * S:
            continue
        if lat % 2 == 0:
            for x in (X0 - 9 * S, X1):
                edge.draw.rectangle([x, max(b, Y0), x + 9 * S, min(a, Y1)], fill=235)
        if lat % 10 == 0 and lat > -60:
            for x in (X0 - 45 * S, X1 + 45 * S):
                edge.draw.text((x, a), "%d°" % abs(lat), font=number, fill=240, anchor="mm")
            for x in (X0 - 18 * S, X1 + 9 * S):
                edge.draw.rectangle([x, a - S, x + 9 * S, a + S], fill=240)
    ink = np.maximum(ink, edge.array())

    print("paper")
    small = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((W, H), Image.LANCZOS), dtype=np.float32) / 255
    ink = small(ink)
    dry = small(land.astype(np.float32))
    shore = small(np.where(land, np.clip(1 - land_far / (13 * S), 0, 1), 0) * inside)
    cloud = sum(gaussian_filter(dice.normal(size=(H // 8 + 1, W // 8 + 1)), s) * s for s in (2, 6, 18, 40))
    cloud = np.asarray(Image.fromarray(cloud.astype(np.float32)).resize((W, H), Image.BICUBIC))
    cloud = (cloud - cloud.mean()) / cloud.std()
    grain = gaussian_filter(dice.normal(size=(H, W)), 0.8)
    paper = np.array([222, 203, 158], dtype=np.float32)[None, None] * (1 + 0.035 * cloud + 0.02 * grain)[..., None]
    Y, X = np.mgrid[0:H, 0:W]
    rim = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y)).astype(np.float32)
    rim += 22 * gaussian_filter(dice.normal(size=(H, W)), 14) * 14
    paper *= (1 - 0.34 * np.exp(-np.clip(rim, 0, None) / 46))[..., None] # Browned by hands
    for cx, cy, r, dark in ((2360, 1290, 74, 0.2), (2392, 1312, 74, 0.13)): # A mug, twice
        ring = np.abs(np.hypot(X - cx, (Y - cy) * 1.02) - r)
        paper *= (1 - dark * np.exp(-(ring / 5.5) ** 2) * (0.65 + 0.35 * np.sin(np.arctan2(Y - cy, X - cx) * 2 + cx)))[..., None]
    for _ in range(90): # Foxing
        cx, cy, r = dice.uniform(0, W), dice.uniform(0, H), dice.uniform(2, 9)
        a, b, c, d = int(max(cx - 40, 0)), int(cx + 40), int(max(cy - 40, 0)), int(cy + 40)
        spot = np.exp(-((X[c:d, a:b] - cx) ** 2 + (Y[c:d, a:b] - cy) ** 2) / r ** 2)
        paper[c:d, a:b] *= 1 - spot[..., None] * np.array([0.1, 0.2, 0.32])
    # Tinted by hand: a warm wash inside the coasts, and the faintest green in the water
    paper *= 1 - shore[..., None] * np.array([0.02, 0.16, 0.3])
    paper *= 1 - (dry * (1 - shore) * 0.05)[..., None] * np.array([0.3, 0.6, 1.2])
    wet = (1 - dry) * small(inside.astype(np.float32))
    paper *= 1 - wet[..., None] * np.array([0.045, 0.015, 0.035])
    wrinkle, light = wrinkles(W, H)
    paper *= (1 + 0.1 * light - 0.13 * np.clip(-wrinkle, 0, 1))[..., None]
    pen = np.array([44, 34, 26], dtype=np.float32)
    ink *= 0.9 + 0.08 * np.clip(cloud, -2, 1) # The plate didn't print evenly
    picture = paper * (1 - ink[..., None]) + pen * ink[..., None]
    Image.fromarray(np.clip(picture, 0, 255).astype(np.uint8)).save(OUT / "chart.jpg", quality=86)
    rise, _ = wrinkles(1024, 555)
    Image.fromarray(np.clip(rise * 90 + 128, 0, 255).astype(np.uint8)).resize((512, 278), Image.LANCZOS).save(OUT / "chart_wrinkles.png")
    print("done")


def wrinkles(w, h):
    """Creases: folds from being rolled, and long furrows over the Pacific like those on a brow."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = x / w, y / h
    dice = np.random.default_rng(118)
    rise = np.zeros((h, w), dtype=np.float32)

    def crease(points, deep, wide):
        nonlocal rise
        path = spline([(px * 1000, py * 1000 * h / w) for px, py in points], 8)
        far = np.full((h, w), 9.0, dtype=np.float32)
        px, py = x * 1000, y * 1000 * h / w
        for (ax, ay), (bx, by) in zip(path[:-1:2], path[2::2]):
            u = np.clip(((px - ax) * (bx - ax) + (py - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 + 1e-6), 0, 1)
            far = np.minimum(far, np.hypot(px - ax - u * (bx - ax), py - ay - u * (by - ay)) / 100)
        fade = np.clip(np.minimum(x - points[0][0], points[-1][0] - x) / 0.08, 0, 1) if points[0][0] < points[-1][0] else 1
        rise += fade * deep * (np.exp(-(far * 100 / wide) ** 2) * -1.0 + 0.55 * np.exp(-((far * 100 - wide * 2.0) / (wide * 1.3)) ** 2))
    for k in range(5): # The brow
        up = 0.27 + k * 0.066
        crease([(0.27 + 0.02 * k, up + 0.05), (0.4, up - 0.012), (0.5, up + 0.022), (0.6, up - 0.012), (0.76 - 0.02 * k, up + 0.05)], 0.8 - 0.09 * abs(k - 2), 2.6)
    crease([(0.488, 0.6), (0.492, 0.68), (0.486, 0.78)], 0.9, 2.4) # Between the eyes
    crease([(0.514, 0.6), (0.51, 0.68), (0.517, 0.77)], 0.8, 2.4)
    for _ in range(16):
        px, py, a, long = dice.uniform(0.05, 0.95), dice.uniform(0.05, 0.95), dice.uniform(0, math.pi), dice.uniform(0.05, 0.16)
        dx, dy = math.cos(a) * long, math.sin(a) * long * w / h
        crease([(px - dx, py - dy), (px + dice.uniform(-.02, .02), py + dice.uniform(-.02, .02)), (px + dx, py + dy)], dice.uniform(0.2, 0.55), 1.8)
    for k in (0.2, 0.41, 0.63, 0.84): # Where the roll was sat on
        crease([(k, -0.02), (k + 0.006, 0.5), (k - 0.004, 1.02)], 0.5, 2.0)
    light = np.gradient(gaussian_filter(rise, w / 1000), axis=0) * -(w / 1000) * 3.2 + np.gradient(gaussian_filter(rise, w / 1000), axis=1) * -(w / 1000) * 2.0
    return rise, np.clip(light, -1.4, 1.4)


main()
