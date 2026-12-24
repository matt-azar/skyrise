#!/usr/bin/env python3
"""Makes the pictures in art/artwork and their list, game/props/artwork/works.json.

  uv run --with pillow --with numpy game/props/artwork/make_art.py fetch FOLDER   Downloads the museum works to FOLDER
  uv run --with pillow --with numpy game/props/artwork/make_art.py build FOLDER   Crops them, draws the rest, records them

Museum works are only those their museum marks CC0. The rest is drawn here.
"""
import csv
import json
import math
import random
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "art/artwork"
FONTS = ROOT / "art/fonts"
NGA = "https://api.nga.gov/iiif/%s/full/!2000,2000/0/default.jpg"
AIC = "https://www.artic.edu/iiif/2/%s/full/1686,/0/default.jpg"

# id: museum, number, image, title, artist, year, width of the real thing in meters,
# longest side in pixels, and how much to cut from the left, top, right and bottom.
MUSEUM = {
    "blue_morning": ("nga", 46557, "", "Blue Morning", "George Bellows", "1909", 1.117, 1280, (0, 0, 0, 0)),
    "lone_tenement": ("nga", 46558, "", "The Lone Tenement", "George Bellows", "1909", 1.223, 1280, (0, 0, 0, 0)),
    "rio_de_luz": ("nga", 50299, "", "El Rio de Luz (The River of Light)", "Frederic Edwin Church", "1877", 2.137, 1536, (0, 0, 0, 0)),
    "sunset_woods": ("nga", 166496, "", "Sunset in the Woods", "George Inness", "1891", 1.832, 1280, (0, 0, 0, 0)),
    "snow_new_york": ("nga", 42929, "", "Snow in New York", "Robert Henri", "1902", 0.655, 1024, (0, 0, 0, 0)),
    "in_an_elevator": ("nga", 41290, "", "In an Elevator", "George Bellows", "1916", 0.24, 640, (0.02, 0.02, 0.02, 0.02)),
    "flat_iron": ("nga", 147457, "", "The Flat Iron New York", "Joseph Pennell", "1908", 0.254, 640, (0.02, 0.02, 0.02, 0.02)),
    "statue": ("nga", 9759, "", "The Statue, New York Bay", "Joseph Pennell", "1910", 0.254, 640, (0.02, 0.02, 0.02, 0.02)),
    "from_brooklyn": ("nga", 9695, "", "New York from Brooklyn", "Joseph Pennell", "1910", 0.254, 640, (0.02, 0.02, 0.02, 0.02)),
    "concourse": ("nga", 32911, "", "Concourse, Grand Central, New York", "Joseph Pennell", "1919", 0.3, 640, (0.02, 0.02, 0.02, 0.02)),
    "marble_hall": ("nga", 32913, "", "The Marble Hall, Pennsylvania Station", "Joseph Pennell", "1919", 0.3, 640, (0.02, 0.02, 0.02, 0.02)),
    "sky_north": ("nga", 43181, "", "The Northern Celestial Hemisphere", "Albrecht Dürer", "1515", 0.429, 1024, (0, 0, 0, 0)),
    "sky_south": ("nga", 43182, "", "The Southern Celestial Hemisphere", "Albrecht Dürer", "1515", 0.433, 1024, (0, 0, 0, 0)),
    "gladiolus": ("nga", 205896, "", "Gladiolus ringens", "Pierre Joseph Redouté", "1802/1816", 0.33, 640, (0.03, 0.02, 0.03, 0.02)),
    "iris_swertii": ("nga", 205898, "", "Iris Swertii", "Pierre Joseph Redouté", "1802/1816", 0.33, 640, (0.03, 0.02, 0.03, 0.02)),
    "tradescantia": ("nga", 205902, "", "Tradescantia virginica", "Pierre Joseph Redouté", "1802/1816", 0.33, 640, (0.03, 0.02, 0.03, 0.02)),
    "iris_ochroleuca": ("nga", 227489, "", "Iris ochroleuca", "Pierre Joseph Redouté", "1802/1816", 0.33, 640, (0.03, 0.02, 0.03, 0.02)),
    "breezing_up": ("nga", 30228, "", "Breezing Up (A Fair Wind)", "Winslow Homer", "1873-1876", 0.97, 1280, (0, 0, 0, 0)),
    "tightrope": ("nga", 8106, "", "The Tight Rope Walker", "Paul Klee", "1923", 0.268, 768, (0.01, 0.01, 0.01, 0.01)),
    "take_your_choice": ("nga", 126162, "", "Take Your Choice", "John Frederick Peto", "1885", 0.768, 1024, (0, 0, 0, 0)),
    "street": ("nga", 205782, "", "Perspective View of a Street", "Lucas and Johannes van Doetechum", "1560", 0.26, 768, (0.01, 0.01, 0.01, 0.01)),
    "town_square": ("nga", 205790, "", "Town Square with a Colonnade at Left", "Lucas and Johannes van Doetechum", "1560", 0.26, 768, (0.01, 0.01, 0.01, 0.01)),
    "improvisation_30": ("aic", 8991, "b5bc6b66-9e6e-fe57-dcec-fc49e820e904", "Improvisation No. 30 (Cannons)", "Vasily Kandinsky", "1913", 1.113, 1280, (0, 0, 0, 0)),
    "green_center": ("aic", 8987, "c68f33ec-feb1-5277-334b-b71ac15ae394", "Painting with Green Center", "Vasily Kandinsky", "1913", 1.184, 1280, (0, 0, 0, 0)),
}
# Postcards, all on one sheet with the other small things pinned up in the cubicles.
CARDS = {"bridge": 147753, "arch": 147970, "hudson": 147963, "elevated": 147972, "library": 147962, "liberty": 147922}

# Thin lines on pale paper, printed darker so they carry across a room.
PALE = ("statue", "from_brooklyn", "concourse", "sky_north", "sky_south", "gladiolus", "iris_swertii", "tradescantia", "iris_ochroleuca")

NAVY, RUST, AMBER, PAPER = (29, 43, 68), (125, 74, 42), (201, 138, 43), (225, 217, 200)


def fetch(folder: Path) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    csv.field_size_limit(10**9)
    wanted = {str(w[1]): name for name, w in MUSEUM.items() if w[0] == "nga"}
    wanted |= {str(number): "card_" + name for name, number in CARDS.items()}
    url = "https://raw.githubusercontent.com/NationalGalleryOfArt/opendata/main/data/published_images.csv"
    jobs = {name: AIC % w[2] for name, w in MUSEUM.items() if w[0] == "aic"}
    rows = csv.DictReader(line.decode() for line in open_url(url))
    for row in rows:
        if row["depictstmsobjectid"] in wanted and row["viewtype"] == "primary" and row["openaccess"] == "1":
            jobs[wanted[row["depictstmsobjectid"]]] = NGA % row["uuid"]
    for name in [*MUSEUM, *("card_" + card for card in CARDS)]:
        path = folder / f"{name}.jpg"
        if name not in jobs:
            print("not open access:", name)
        elif not path.exists():
            path.write_bytes(open_url(jobs[name]).read())
            print(name, Image.open(path).size)


def open_url(url: str):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=300)


def save(picture: Image.Image, name: str, quality: int = 80) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    picture.convert("RGB").save(OUT / f"{name}.jpg", quality=quality, optimize=True, progressive=True)


def cut(picture: Image.Image, edges) -> Image.Image:
    w, h = picture.size
    return picture.crop((round(w * edges[0]), round(h * edges[1]), round(w * (1 - edges[2])), round(h * (1 - edges[3]))))


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(str(FONTS / f"{name}.ttf"), size)


# --- Screenprints by "Ilse Marquand", a printmaker who never was ---

class Print:
    """Flat inks on paper. Each is laid a hair out of line, with a dry, grainy edge."""

    def __init__(self, w: int, h: int, seed: int, paper=PAPER):
        self.rng = np.random.default_rng(seed)
        self.w, self.h = w, h
        self.sheet = np.ones((h, w, 3)) * np.array(paper, float)
        self.sheet += self._noise(9)[..., None] * 0.9

    def _noise(self, soft: float) -> np.ndarray:
        raw = Image.fromarray((self.rng.random((self.h, self.w)) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(soft))
        a = np.asarray(raw, float)
        return (a - a.mean()) / (a.std() + 1e-6)

    def ink(self, color, draw, strength=0.95) -> None:
        big = Image.new("L", (self.w * 2, self.h * 2))
        draw(ImageDraw.Draw(big), lambda *v: [x * 2 for x in v])
        mask = np.asarray(big.resize((self.w, self.h), Image.LANCZOS), float) / 255
        slip = self.rng.integers(-1, 2, 2)
        mask = np.roll(mask, slip, (0, 1))
        mask = mask * np.clip(strength + self._noise(0.7) * 0.03 + self._noise(40) * 0.012, 0, 1)
        self.sheet = self.sheet * (1 - mask[..., None]) + np.array(color, float) * mask[..., None]

    def picture(self) -> Image.Image:
        return Image.fromarray(np.clip(self.sheet, 0, 255).astype("uint8"))


def hours() -> None:
    W, H, M = 1024, 720, 56
    box = lambda d, s, a, b, c, e: d.rectangle(s(a, b, c, e), fill=255)
    disc = lambda d, s, x, y, r: d.ellipse(s(x - r, y - r, x + r, y + r), fill=255)

    p = Print(W, H, 1)  # Six in the morning: bands of dark, and an edge of sun.
    for i in range(9):
        top = M + i * 52
        p.ink(tuple(int(a + (b - a) * i / 11) for a, b in zip(NAVY, (150, 140, 135))), lambda d, s: box(d, s, M, top, W - M, top + 52 - 3 - i * 2.6))
    p.ink(RUST, lambda d, s: d.pieslice(s(360, 440, 760, 840), 180, 360, fill=255))
    p.ink(NAVY, lambda d, s: box(d, s, M, 640, W - M, H - M))
    save(p.picture(), "hour_06", 84)

    p = Print(W, H, 2)  # Nine: towers, and the sun getting up between them.
    p.ink(AMBER, lambda d, s: disc(d, s, 372, 330, 128))
    for i, (x, w, top) in enumerate([(56, 96, 360), (168, 120, 210), (304, 84, 430), (404, 150, 290), (570, 90, 120), (676, 140, 330), (832, 136, 220)]):
        p.ink(NAVY if i % 3 else RUST, lambda d, s: box(d, s, x, top, x + w, H - M))
    save(p.picture(), "hour_09", 84)

    p = Print(W, H, 3)  # Noon: one sun, sliced by blinds.
    p.ink(NAVY, lambda d, s: box(d, s, M, M, W - M, H - M))
    p.ink(AMBER, lambda d, s: disc(d, s, W / 2, H / 2, 236), 0.98)
    for i in range(15):
        x = M + 28 + i * 62
        p.ink(PAPER if i % 2 else NAVY, lambda d, s: box(d, s, x, M, x + 9 + abs(7 - i) * 3, H - M))
    save(p.picture(), "hour_12", 84)

    p = Print(W, H, 4)  # Three: long shadows.
    p.ink((216, 178, 112), lambda d, s: box(d, s, M, M, W - M, H - M))
    for i in range(5):
        x = 110 + i * 160
        p.ink(RUST if i == 3 else NAVY, lambda d, s: box(d, s, x, 180 + (i * 37) % 120, x + 64, 452))
        p.ink(RUST if i == 3 else NAVY, lambda d, s: d.polygon(s(x, 452, x + 64, 452, min(x + 150 + 64, W - M), H - M, min(x + 150, W - M), H - M), fill=255), 0.6)
    save(p.picture(), "hour_15", 84)

    p = Print(W, H, 5)  # Six: the sun goes down behind the stairs.
    p.ink(RUST, lambda d, s: box(d, s, M, M, W - M, H - M))
    p.ink(AMBER, lambda d, s: disc(d, s, 640, 400, 190), 0.98)
    for i in range(10):
        x = M + i * 91.2
        p.ink(NAVY, lambda d, s: box(d, s, x, 200 + i * 42, x + 92, H - M), 0.97)
    save(p.picture(), "hour_18", 84)

    p = Print(W, H, 6)  # Midnight: every window dark but one.
    p.ink(NAVY, lambda d, s: box(d, s, M, M, W - M, H - M), 0.98)
    for r in range(8):
        for c in range(14):
            x, y = 104 + c * 59.6, 98 + r * 67
            lit = (r, c) == (5, 9)
            p.ink(AMBER if lit else (44, 60, 88), lambda d, s: box(d, s, x, y, x + 38, y + 44), 1.0)
    save(p.picture(), "hour_24", 84)

    W, H, M = 1280, 860, 0  # The large one in reception: the building's own light, seen from across the street.
    p = Print(W, H, 7, NAVY)
    rng = random.Random(30)
    p.ink(RUST, lambda d, s: box(d, s, 0, 0, 470, H))
    p.ink((158, 92, 44), lambda d, s: box(d, s, 0, 0, 470, 300), 0.8)
    for r in range(11):
        for c in range(9):
            x, y = 540 + c * 78, 40 + r * 73
            glow = rng.random()
            color = AMBER if glow > 0.62 else (226, 190, 120) if glow > 0.52 else (43, 58, 86)
            p.ink(color, lambda d, s: box(d, s, x, y, x + 56, y + 50), 0.96)
    p.ink(PAPER, lambda d, s: disc(d, s, 236, 250, 118), 0.94)
    p.ink(NAVY, lambda d, s: box(d, s, 0, 640, 470, 652))
    save(p.picture(), "thirtieth_floor", 82)


# --- The brass map ---

def city() -> None:
    """Midtown seen from above, with the Hudson at the top and north to the right."""
    W, H = 1536, 768
    span_z, middle_x = 3900.0, -80.0  # Meters across, and the middle.
    scale = W / span_z
    flat = Image.new("L", (W * 2, H * 2), 0)
    draw = ImageDraw.Draw(flat)

    def place(points):
        pairs = zip(points[::2], points[1::2])
        return [(W - 2 * z / 10 * scale, H + 2 * (x / 10 - middle_x) * scale) for x, z in pairs]

    streets = json.loads((ROOT / "data/city/streets.json").read_text())["streets"]
    buildings = json.loads((ROOT / "data/city/buildings.json").read_text())["buildings"]
    for street in streets:
        draw.line(place(street[2]), fill=14, width=max(2, round(street[1] * scale * 1.2)))
    for _, _, height, outline in sorted(buildings, key=lambda b: b[2]):
        if len(outline) >= 6:
            draw.polygon(place(outline), fill=min(255, int(50 + 200 * min(height / 330.0, 1.0) ** 0.6)))
    height = np.asarray(flat.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.7)), float) / 255
    dy, dx = np.gradient(height)
    normal = np.dstack([-dx * 7, dy * 7, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    save(Image.fromarray(((normal * 0.5 + 0.5) * 255).astype("uint8")), "city_normal", 86)
    wide = np.asarray(Image.fromarray((height * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(7)), float) / 255
    shade = np.clip(0.52 + height * 0.62 - np.clip(wide - height, 0, 1) * 1.3, 0.2, 1.0)  # Dark where polish never reaches.
    color = shade[..., None] * np.array([214, 168, 92])
    save(Image.fromarray(np.clip(color, 0, 255).astype("uint8")), "city_color", 80)
    print("the tower is at", place([0, 0])[0][0] / 2 / W, place([0, 0])[0][1] / 2 / H)


# --- Small things pinned up in the cubicles ---

def crayon(size, seed, marks) -> Image.Image:
    rng = random.Random(seed)
    sheet = Image.new("RGB", size, (246, 243, 234))
    draw = ImageDraw.Draw(sheet)

    def line(points, color, width=5, wobble=2.0):
        path = []
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            steps = max(2, int(math.hypot(bx - ax, by - ay) / 9))
            path += [(ax + (bx - ax) * i / steps + rng.uniform(-wobble, wobble), ay + (by - ay) * i / steps + rng.uniform(-wobble, wobble)) for i in range(steps + 1)]
        draw.line(path, fill=color, width=width, joint="curve")

    marks(line, rng)
    grain = np.random.default_rng(seed).normal(0, 7, (size[1], size[0], 1))
    return Image.fromarray(np.clip(np.asarray(sheet, float) + grain, 0, 255).astype("uint8"))


def scribble(line, rng, x0, y0, x1, y1, color, gap=7):
    points, y, flip = [], y0, False
    while y < y1:
        points += [(x1 if flip else x0, y), (x0 if flip else x1, y + gap * 0.5)]
        y, flip = y + gap, not flip
    line(points, color, 5, 1.5)


def tower_drawing(line, rng):
    line([(6, 246), (330, 240)], (74, 140, 70), 9)
    line([(150, 240), (152, 24), (222, 26), (220, 240)], (60, 66, 80), 5)
    line([(186, 24), (187, 4)], (60, 66, 80), 4)
    for r in range(9):
        for c in range(3):
            x, y = 160 + c * 20, 38 + r * 22
            color = (232, 170, 40) if (r, c) == (3, 1) else (90, 120, 180)
            scribble(line, rng, x, y, x + 11, y + 11, color, 4)
    line([(268 + 26 * math.cos(a / 10 * math.tau), 50 + 26 * math.sin(a / 10 * math.tau)) for a in range(11)], (240, 180, 30), 6)
    for a in range(8):
        t = a / 8 * math.tau
        line([(268 + 34 * math.cos(t), 50 + 34 * math.sin(t)), (268 + 50 * math.cos(t), 50 + 50 * math.sin(t))], (240, 180, 30), 5)
    # A person at the bottom, nearly as tall as the door.
    line([(70, 236), (80, 206), (90, 236)], (190, 60, 50), 5)
    line([(80, 206), (80, 176)], (190, 60, 50), 5)
    line([(62, 190), (98, 186)], (190, 60, 50), 5)
    line([(80 + 13 * math.cos(a / 8 * math.tau), 163 + 13 * math.sin(a / 8 * math.tau)) for a in range(9)], (190, 60, 50), 5)


def cat_drawing(line, rng):
    scribble(line, rng, 90, 120, 230, 190, (226, 140, 60), 8)
    line([(90, 120), (230, 120), (232, 190), (92, 192), (90, 120)], (120, 70, 30), 5)
    line([(222 + 36 * math.cos(a / 12 * math.tau), 100 + 32 * math.sin(a / 12 * math.tau)) for a in range(13)], (120, 70, 30), 5)
    line([(196, 78), (200, 48), (216, 68)], (120, 70, 30), 5)
    line([(232, 68), (250, 46), (250, 78)], (120, 70, 30), 5)
    for x in (104, 130, 190, 214):
        line([(x, 192), (x, 226)], (120, 70, 30), 6)
    line([(90, 130), (50, 100), (58, 60)], (120, 70, 30), 7)
    for x in (212, 234):
        line([(x, 94), (x, 101)], (40, 40, 40), 6)
    line([(4, 232), (330, 230)], (74, 140, 70), 8)
    line([(60, 20), (110, 20)], (90, 150, 210), 7)
    line([(70, 30), (130, 30)], (90, 150, 210), 7)


def written(size, color, lines, face="hand", points=30, ink=(50, 50, 70)) -> Image.Image:
    note = Image.new("RGB", size, color)
    draw = ImageDraw.Draw(note)
    y = size[1] * 0.12
    for text in lines:
        draw.text((size[0] * 0.09, y), text, font=font(face, points), fill=ink)
        y += points * 1.12
    return note


def calendar() -> Image.Image:
    page = Image.new("RGB", (300, 340), (244, 241, 233))
    draw = ImageDraw.Draw(page)
    draw.rectangle((0, 0, 300, 62), fill=NAVY)
    draw.text((150, 31), "DECEMBER", font=font("bold", 34), fill=(240, 232, 214), anchor="mm")
    for i, day in enumerate("SMTWTFS"):
        draw.text((27 + i * 41, 82), day, font=font("bold", 18), fill=(120, 110, 100), anchor="mm")
    for day in range(1, 32):
        slot = day + 1  # The first is a Tuesday.
        x, y = 27 + slot % 7 * 41, 116 + slot // 7 * 44
        draw.text((x, y), str(day), font=font("serif", 23), fill=(50, 50, 60), anchor="mm")
        if day < 18:
            draw.line((x - 14, y + 12, x + 13, y - 13), fill=(178, 60, 46), width=3)
        if day == 24:
            draw.ellipse((x - 19, y - 18, x + 19, y + 18), outline=(178, 60, 46), width=3)
    return page


def snapshot(picture: Image.Image, size, words="") -> Image.Image:
    """A photograph with a white border, faded a little."""
    foot = 46 if words else 14
    inside = (size[0] - 28, size[1] - 14 - foot)
    scale = max(inside[0] / picture.width, inside[1] / picture.height)
    big = picture.resize((math.ceil(picture.width * scale), math.ceil(picture.height * scale)), Image.LANCZOS)
    left, top = (big.width - inside[0]) // 2, (big.height - inside[1]) // 2
    a = np.asarray(big.crop((left, top, left + inside[0], top + inside[1])).convert("RGB"), float)
    a = np.clip(a * 1.25 * 0.85 + np.array([40, 32, 22]), 0, 255)
    card = Image.new("RGB", size, (243, 239, 229))
    card.paste(Image.fromarray(a.astype("uint8")), (14, 14))
    if words:
        ImageDraw.Draw(card).text((size[0] / 2, size[1] - 24), words, font=font("hand", 28), fill=(50, 54, 84), anchor="mm")
    return card


def beach() -> Image.Image:
    a = np.zeros((300, 420, 3))
    for y in range(300):
        t = y / 300
        a[y] = np.array([150, 186, 210]) * (1 - t) + np.array([226, 214, 196]) * t if y < 130 else np.array([70, 120, 140]) if y < 175 else np.array([222, 200, 160])
    a += np.random.default_rng(5).normal(0, 6, (300, 420, 1))
    picture = Image.fromarray(np.clip(a, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.8))
    draw = ImageDraw.Draw(picture)
    for x, color in ((140, (178, 60, 46)), (236, (60, 90, 140))):  # Two deck chairs.
        draw.polygon([(x, 170), (x + 16, 170), (x + 54, 238), (x + 38, 240)], fill=color)
        draw.line([(x + 50, 176), (x + 4, 246)], fill=(120, 84, 50), width=5)
        draw.line([(x, 170), (x + 48, 246)], fill=(120, 84, 50), width=4)
    return picture


def staff() -> None:
    """Employee of the Month: a year of brass plates."""
    board = Image.new("RGB", (1024, 760), (92, 58, 36))
    grain = np.asarray(Image.fromarray((np.random.default_rng(8).random((760, 1024)) * 255).astype("uint8")).resize((1024, 6)).resize((1024, 760)).filter(ImageFilter.GaussianBlur(1)), float)
    board = Image.fromarray(np.clip(np.asarray(board, float) + (grain[..., None] - 128) * 0.12, 0, 255).astype("uint8"))
    draw = ImageDraw.Draw(board)
    draw.text((512, 72), "EMPLOYEE OF THE MONTH", font=font("sign", 58), fill=(224, 163, 58), anchor="mm")
    names = ["R. Carmody", "T. Marsh", "P. Raman", "G. Pell", "F. Doyle", "S. Voss", "W. Cho", "N. Abara", "B. Lindqvist", "C. Jessup", "R. Delgado", "M. Ellery"]
    for i, (month, name) in enumerate(zip("JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC".split(), names)):
        x, y = 44 + i % 3 * 320, 146 + i // 3 * 146
        draw.rectangle((x + 3, y + 4, x + 299, y + 120), fill=(58, 36, 22))
        draw.rectangle((x, y, x + 296, y + 116), fill=(196, 156, 84))
        draw.rectangle((x + 6, y + 6, x + 290, y + 110), outline=(150, 114, 56), width=2)
        for side in (18, 278):
            draw.ellipse((x + side - 4, y + 54, x + side + 4, y + 62), fill=(120, 88, 42))
        draw.text((x + 148, y + 34), month, font=font("bold", 26), fill=(48, 34, 18), anchor="mm")
        draw.text((x + 148, y + 76), name, font=font("serif_bold", 36), fill=(48, 34, 18), anchor="mm")
    save(board, "staff_board", 86)


def pins(folder: Path) -> dict:
    """One sheet for everything pinned up, and where each thing is on it."""
    sheet = Image.new("RGB", (1024, 1024), (235, 228, 212))
    places = {}
    x = y = row = 0

    def add(name, picture):
        nonlocal x, y, row
        if x + picture.width + 6 > 1024:
            x, y, row = 0, y + row + 6, 0
        assert y + picture.height <= 1024, name
        # Smear the edges out, so mipmaps don't mix neighbors.
        sheet.paste(picture.resize((picture.width + 6, picture.height + 6)), (x, y))
        sheet.paste(picture, (x + 3, y + 3))
        places[name] = [x + 3, y + 3, picture.width, picture.height]
        x, row = x + picture.width + 6, max(row, picture.height)

    rooms = {n: Image.open(folder / f"{n}.png").convert("RGB") for n in ("room_team", "room_chair") if (folder / f"{n}.png").exists()}
    blank = Image.new("RGB", (400, 300), (110, 110, 116))

    def card(name):
        whole = cut(Image.open(folder / f"card_{name}.jpg"), (0.035, 0.03, 0.035, 0.03)).convert("RGB")
        add("card_" + name, whole.resize((300, 190) if whole.width > whole.height else (190, 300), Image.LANCZOS))

    # Rows of things about as tall as each other.
    for name in ("arch", "hudson", "elevated", "library", "liberty"):
        card(name)
    add("calendar", calendar().resize((264, 300), Image.LANCZOS))
    add("tower", crayon((336, 256), 1, tower_drawing))
    add("cat", crayon((336, 256), 2, cat_drawing))
    card("bridge")
    add("team", snapshot(rooms.get("room_team", blank), (340, 250), "New meeting room"))
    add("beach", snapshot(beach(), (240, 190)))
    add("chair", snapshot(rooms.get("room_chair", blank), (120, 150)))
    add("note_plant", written((150, 150), (240, 214, 110), ["Water the", "fern on", "Mondays."], points=32))
    add("note_ext", written((150, 150), (240, 180, 130), ["Records", "ext. 200"], points=36))
    add("note_ivy", written((150, 150), (180, 210, 220), ["Back in 5", "minutes", "- Theo"], points=34))
    save(sheet, "pins", 84)
    return places


def build(folder: Path) -> None:
    works = {}
    for name, (museum, number, _, title, artist, year, width, longest, edges) in MUSEUM.items():
        picture = cut(Image.open(folder / f"{name}.jpg").convert("RGB"), edges)
        picture.thumbnail((longest, longest), Image.LANCZOS)
        if name in PALE:
            picture = picture.point([round(255 * (v / 255) ** 1.6) for v in range(256)] * 3)
        save(picture, name, 78)
        works[name] = {"title": title, "artist": artist, "year": year, "width": width, "shape": round(picture.width / picture.height, 4)}
    hours()
    for hour, title in (("06", "Six in the Morning"), ("09", "Nine"), ("12", "Noon"), ("15", "Three"), ("18", "Six in the Evening"), ("24", "Midnight")):
        works["hour_" + hour] = {"title": title, "artist": "Ilse Marquand", "year": "1974", "width": 1.0, "shape": round(1024 / 720, 4)}
    works["thirtieth_floor"] = {"title": "Thirtieth Floor", "artist": "Ilse Marquand", "year": "1974", "width": 1.55, "shape": round(1280 / 860, 4)}
    staff()
    works["staff_board"] = {"title": "Employee of the Month", "artist": "", "year": "", "width": 1.3, "shape": round(1024 / 760, 4)}
    city()
    data = {"works": works, "pins": pins(folder)}
    (ROOT / "game/props/artwork/works.json").write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n")
    record()
    print(sum(p.stat().st_size for p in OUT.glob("*.jpg")) // 1024, "KB")


def record() -> None:
    table = ROOT / "docs/assets.csv"
    rows = {row["path"]: row for row in csv.DictReader(table.open())}
    # Written as text, so every other row stays as it is.
    lines = []

    def add(path, description, source, author, licence):
        if path not in rows:
            lines.append((path, description, source, author, licence))

    places = {"nga": "https://www.nga.gov/artworks/%s", "aic": "https://www.artic.edu/artworks/%s"}
    owners = {"nga": "National Gallery of Art, open access", "aic": "Art Institute of Chicago, public domain"}
    for name, w in MUSEUM.items():
        add(f"art/artwork/{name}.jpg", f"{w[3]} ({w[5]})", places[w[0]] % w[1], w[4], f"CC0 ({owners[w[0]]})")
    for name, number in CARDS.items():
        add(f"art/artwork/pins.jpg#{name}", "Postcard on the sheet of pinned-up things", places["nga"] % number, "Rachael Robinson Elmer", f"CC0 ({owners['nga']})")
    add("art/artwork/pins.jpg", "The rest of that sheet, drawn by game/props/artwork/make_art.py", "Made for Skyrise", "Skyrise", "Own work")
    add("art/artwork/hour_*.jpg", "Screenprints drawn by game/props/artwork/make_art.py", "Made for Skyrise", "Skyrise", "Own work")
    add("art/artwork/thirtieth_floor.jpg", "Screenprint drawn by game/props/artwork/make_art.py", "Made for Skyrise", "Skyrise", "Own work")
    add("art/artwork/staff_board.jpg", "Drawn by game/props/artwork/make_art.py", "Made for Skyrise", "Skyrise", "Own work")
    add("art/artwork/city_*.jpg", "Relief map drawn from data/city by game/props/artwork/make_art.py", "https://data.cityofnewyork.us/d/5zhs-2jue", "City of New York; drawn for Skyrise", "Public domain")
    with table.open("a", newline="") as file:
        csv.writer(file, lineterminator="\n").writerows(lines)


if __name__ == "__main__":
    {"fetch": fetch, "build": build}[sys.argv[1]](Path(sys.argv[2]).resolve())
