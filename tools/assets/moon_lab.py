#!/usr/bin/env python3
"""Makes the pictures of the moon base's laboratory, in art/textures/moon_lab/.

  pip install numpy scipy pillow; tools/assets/moon_lab.py [FOLDER]

FOLDER keeps the downloads (default /tmp/moonlab_dl). It fetches real lunar charts of the 1960s (US Air
Force and US Geological Survey) and photographs of the time (NASA), all public domain, which needs
pdftoppm. Dr. Calloway's sketch map comes from the ground itself, data/moon/near.bin, so run this again
after changing the ground or the hints. The chalkboards are drawn here.
"""
import csv
import io
import json
import math
import subprocess
import sys
import urllib.request
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps
from scipy import ndimage

R = Path(__file__).resolve().parents[2]
OUT = R / "art/textures/moon_lab"
KEEP = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/moonlab_dl")
LPI, USGS = "https://www.lpi.usra.edu/resources/mapcatalog/LAC/", "https://pubs.usgs.gov/imap/"
CHARTS = { # name: page, what to fetch, what it is, who made it, longest side
    "chart_copernicus": (LPI + "lac58/", LPI + "lac58/72dpi.jpg", "Lunar Chart LAC 58, Copernicus, 1964", "Aeronautical Chart and Information Center, US Air Force"),
    "chart_tycho": (LPI + "lac112/", LPI + "lac112/72dpi.jpg", "Lunar Chart LAC 112, Tycho, 1967", "Aeronautical Chart and Information Center, US Air Force"),
    "map_copernicus": ("https://pubs.usgs.gov/publication/i515", USGS + "0515/plate-1.pdf", "Geologic map of the Copernicus quadrangle of the Moon, I-515, 1967", "H. H. Schmitt, N. J. Trask and E. M. Shoemaker, US Geological Survey"),
    "map_kepler": ("https://pubs.usgs.gov/publication/i355", USGS + "0355/plate-1.pdf", "Geologic map of the Kepler region of the Moon, I-355, 1962", "R. J. Hackman, US Geological Survey"),
}
PHOTOS = {
    "photo_copernicus": ("LRC-1967-B701_P-01194", "Inside the crater Copernicus, Lunar Orbiter II, 1966"),
    "photo_kepler": ("LRC-1967-B701_P-04028", "The Moon from Lunar Orbiter III, 1967"),
    "photo_moon": ("as08-14-2506", "The Moon from Apollo 8, 1968"),
    "photo_tsiolkovsky": ("as08-12-2196", "The crater Tsiolkovsky from Apollo 8, 1968"),
}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url.replace("http:", "https:").replace(" ", "%20"), headers={"User-Agent": "asset-fetcher/1.0"}), timeout=120).read()


def kept(name, url):
    KEEP.mkdir(parents=True, exist_ok=True)
    path = KEEP / name
    if not path.exists():
        path.write_bytes(get(url() if callable(url) else url))
    return path


def record(rows):
    table = R / "docs/assets.csv"
    lines = table.read_text().splitlines()
    for path, about, source, author, licence in rows:
        text = io.StringIO()
        csv.writer(text, lineterminator="").writerow([path, about, source, author, licence])
        lines = [q for q in lines if not q.startswith(path + ",")] + [text.getvalue()]
    table.write_text("\n".join(lines) + "\n")


def save(image, name, longest, quality=84):
    image = image.convert("RGB")
    image.thumbnail((longest, longest), Image.LANCZOS)
    image.save(OUT / f"{name}.jpg", quality=quality, optimize=True)
    print(name, image.size)


def charts():
    rows = []
    Image.MAX_IMAGE_PIXELS = None
    for name, (page, url, about, author) in CHARTS.items():
        path = kept(name + Path(url).suffix, url)
        if path.suffix == ".pdf":
            sheet = path.with_suffix(".png")
            if not sheet.exists():
                subprocess.run(["pdftoppm", "-r", "50", "-png", "-singlefile", str(path), str(sheet.with_suffix(""))], check=True)
            path = sheet
        save(Image.open(path), name, 1024)
        rows.append((f"art/textures/moon_lab/{name}.jpg", about, page, author, "Public domain"))
    for name, (nasa, about) in PHOTOS.items():
        def find():
            links = [q["href"] for q in json.loads(get("https://images-api.nasa.gov/asset/" + nasa))["collection"]["items"]]
            return next(q for q in links if "~medium" in q)
        save(ImageOps.autocontrast(Image.open(kept(name + ".jpg", find)).convert("L"), cutoff=0.3), name, 640)
        rows.append((f"art/textures/moon_lab/{name}.jpg", about, "https://images.nasa.gov/details/" + nasa, "NASA", "Public domain"))
    rows.append(("art/textures/moon_lab/", "Sketch map and chalkboards drawn by tools/assets/moon_lab.py", "Made for Skyrise", "Skyrise", "Own work"))
    record(rows)


def font(name, size):
    return ImageFont.truetype(str(R / f"art/fonts/{name}.ttf"), size)


def wobble(points, dice, amount):
    """Hand drawn: the line wanders a little."""
    points = np.array(points, float)
    drift = ndimage.gaussian_filter1d(dice.normal(size=points.shape), 3, axis=0, mode="nearest") * amount * 3
    return [tuple(q) for q in points + drift]


def sketch_map():
    """Dr. Calloway's map: pencil on graph paper, craters hatched, a few hints in ink."""
    size, half, dice = 1024, 262.0, np.random.default_rng(7)
    px = lambda x, z: ((x + half) / (2 * half) * size, (z + half) / (2 * half) * size)
    sheet = Image.new("RGB", (size * 2, size * 2), "#e9e3cf")
    pen = ImageDraw.Draw(sheet)
    for i in range(0, size * 2, 32):
        c = "#cfd6c6" if i % 160 else "#b3c0ae"
        pen.line([(i, 0), (i, size * 2)], fill=c, width=2)
        pen.line([(0, i), (size * 2, i)], fill=c, width=2)
    n = 1025
    land = np.frombuffer(zlib.decompress((R / "data/moon/near.bin").read_bytes()), "<f4").reshape(n, n)
    k = int(half / 0.6)
    land = ndimage.gaussian_filter(land[n // 2 - k:n // 2 + k, n // 2 - k:n // 2 + k], 2.2)
    land = ndimage.zoom(land, size * 2 / land.shape[0], order=1)
    gz, gx = np.gradient(ndimage.gaussian_filter(land, 3))
    steep = np.hypot(gx, gz) * land.shape[0] / (2 * half)
    # Hatching down the slopes, thicker where it is steeper.
    for _ in range(26000):
        x, y = dice.integers(20, size * 2 - 20, 2)
        s = steep[y, x]
        if s < 0.16 or dice.random() > min((s - 0.12) * 2.6, 1):
            continue
        way = np.array([gx[y, x], gz[y, x]]) / max(np.hypot(gx[y, x], gz[y, x]), 1e-6)
        long = dice.uniform(7, 16)
        shade = int(150 - min(s, 0.8) * 70 + dice.integers(-12, 12))
        pen.line([(x - way[0] * long, y - way[1] * long), (x + way[0] * long, y + way[1] * long)], fill=(shade, shade - 4, shade - 8), width=2)
    ink, red = "#26345e", "#a8371f"
    hand = lambda s: font("hand", s)

    def ring(x, z, r, color=red):
        a = np.linspace(0.3, 0.3 + math.tau * 1.04, 40)
        cx, cy = (2 * q for q in px(x, z))
        r = r / half * size
        pen.line(wobble([(cx + r * math.cos(t), cy + r * 0.9 * math.sin(t)) for t in a], dice, 2.5), fill=color, width=6, joint="curve")

    def note(x, z, text, s=54, color=ink):
        cx, cy = (2 * q for q in px(x, z))
        box = pen.multiline_textbbox((cx, cy), text, font=hand(s), spacing=0)
        soft = Image.new("L", sheet.size, 0)
        ImageDraw.Draw(soft).rounded_rectangle([box[0] - 8, box[1] - 6, box[2] + 8, box[3] + 6], 20, fill=190)
        sheet.paste("#e9e3cf", (0, 0), soft.filter(ImageFilter.GaussianBlur(9)))
        ImageDraw.Draw(sheet).multiline_text((cx, cy), text, font=hand(s), fill=color, spacing=0)
    # What everybody knows
    x0, y0 = px(-18, -12)
    x1, y1 = px(18, 10)
    pen.rounded_rectangle([x0 * 2, y0 * 2, x1 * 2, y1 * 2], 10, outline=ink, width=7)
    note(-15, -8, "HOME", 44)
    note(12, 128, "Supper Hill", 62)
    note(-210, -238, "the long canyon", 66)
    note(-84, 32, "Katydid", 48)
    note(104, 44, "Prospector", 48)
    note(118, 96, "never any sun\nin here", 52)
    note(46, -118, "House Rock", 52)
    # Hints. They must agree with ROCKS in tools/floors/moon_lab.py.
    for x, z, r, tx, tz, text in ((186, -30, 22, 112, -76, "something WHITE\non this rim"), (61, 24, 11, 30, 2, "orange?? (tired?)"),
            (147, 74, 12, 172, 58, "HEAVY.\ntake a lamp"), (44, -189, 16, 66, -204, "black & shiny,\nat the bottom"),
            (66, -93, 9, 84, -88, "green one"), (-28, 116, 14, -118, 86, "bubbles!"), (-203, -62, 18, -236, -40, "tracks? not ours"), (141, -118, 13, 158, -112, "do NOT tell Theo")):
        ring(x, z, r)
        note(tx, tz, text, 50, red)
    note(-250, 222, "I. Calloway.  14 kinds so far. I marked the\neasy ones. For the rest you will just have to walk.", 58)
    pen = ImageDraw.Draw(sheet)
    pen.line([(1880, 240), (1880, 90)], fill=ink, width=8)
    pen.line([(1850, 135), (1880, 85), (1910, 135)], fill=ink, width=8, joint="curve")
    pen.text((1855, 245), "N", font=hand(76), fill=ink)
    a, c = px(150, 236), px(200, 236)
    pen.line([(a[0] * 2, a[1] * 2), (c[0] * 2, c[1] * 2)], fill=ink, width=7)
    pen.text((a[0] * 2 + 20, a[1] * 2 + 4), "50 meters", font=hand(50), fill=ink)
    # Folded twice, and a ring from a coffee mug.
    shade = np.asarray(sheet, float)
    for fold in (683, 1365):
        d = np.abs(np.arange(size * 2) - fold)
        shade *= (1 - 0.10 * np.exp(-d / 5))[None, :, None]
    Y, X = np.mgrid[0:size * 2, 0:size * 2]
    mug = np.exp(-((np.hypot(X - 330, Y - 1560) - 128) / 7) ** 2) * (0.6 + 0.4 * np.sin(np.arctan2(Y - 1560, X - 330) * 1.5))
    shade = shade * (1 - mug[..., None] * np.array([0.12, 0.22, 0.36]))
    save(Image.fromarray(np.clip(shade, 0, 255).astype(np.uint8)), "sketch_map", 1024, 86)


class Chalk:
    """Draws with chalk: lines that wander and break up over the board's grain."""

    def __init__(self, seed):
        self.dice = np.random.default_rng(seed)
        self.size = (2048, 1152)
        self.layer = Image.new("RGB", self.size, 0)
        self.pen = ImageDraw.Draw(self.layer)

    def line(self, points, color="#e9ece4", width=8, amount=1.6):
        dense = []
        for a, b in zip(points, points[1:]):
            steps = max(int(math.dist(a, b) / 14), 1)
            dense += [(a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps) for i in range(steps)]
        self.pen.line(wobble(dense + [points[-1]], self.dice, amount), fill=color, width=width, joint="curve")

    def arc(self, x, y, rx, ry, a, b, **k):
        self.line([(x + rx * math.cos(t), y + ry * math.sin(t)) for t in np.linspace(math.radians(a), math.radians(b), 40)], **k)

    def text(self, x, y, words, size=80, color="#e9ece4"):
        self.pen.multiline_text((x, y), words, font=font("hand", size), fill=color, spacing=4)

    def finish(self, name):
        w, h = self.size
        grain = ndimage.gaussian_filter(self.dice.random((h, w)), 1.4)
        grain = np.clip((grain - 0.42) * 9, 0.25, 1)
        smear = ndimage.gaussian_filter(self.dice.random((h // 16, w // 16)), (2, 9))
        smear = ndimage.zoom((smear - smear.min()) / np.ptp(smear), 16, order=1)
        board = np.array([44, 62, 54]) * (0.86 + 0.42 * smear[..., None])
        chalk = np.asarray(self.layer, float)
        ghost = ndimage.gaussian_filter(np.roll(chalk, 60, 1), (6, 26, 0)) * 0.05
        dust = np.asarray(self.layer.filter(ImageFilter.GaussianBlur(5)), float) * 0.12
        cover = (chalk.max(-1) / 255 * grain)[..., None]
        out = (board + ghost + dust) * (1 - cover * 0.9) + chalk * cover
        save(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)), name, 1024, 86)


def boards():
    yellow, pink, blue, white = "#efd98a", "#eba79b", "#a9cfe0", "#e9ece4"
    # Dr. Calloway's: what the Moon may be like inside, and why it rings.
    c = Chalk(1)
    c.text(90, 50, "WHY DOES IT RING?", 110, yellow)
    c.arc(560, 650, 400, 400, 0, 361, width=11)
    c.arc(560, 650, 366, 366, 0, 361, width=5)
    c.arc(560, 650, 120, 120, 0, 361, color=pink, width=7)
    c.text(500, 612, "warm?", 66, pink)
    c.text(360, 320, "dry. cracked. cold.", 66)
    c.line([(560, 250), (640, 470), (820, 560), (926, 780)], blue, 6)
    c.line([(560, 250), (380, 560), (420, 830), (640, 1016)], blue, 6)
    c.text(620, 180, "thump", 62, blue)
    xs = np.linspace(1080, 1960, 260)
    c.line([(x, 420 + 130 * math.exp(-(x - 1100) / 330) * math.sin((x - 1080) * 0.33) * (x > 1100)) for x in xs], white, 5, 0.6)
    c.text(1080, 220, "Here: still going after 50 minutes", 66)
    c.line([(x, 720 + 130 * math.exp(-(x - 1100) / 40) * math.sin((x - 1080) * 0.33) * (x > 1100)) for x in xs], white, 5, 0.6)
    c.text(1080, 590, "Texas: over in 1", 66)
    c.text(1080, 880, "No water to swallow it.\nThe whole place is a bell.", 74, yellow)
    c.finish("chalk_ring")
    # Theo Lamb's: how far a golf ball goes.
    c = Chalk(2)
    c.text(90, 50, "GOLF, by T. Lamb", 110, yellow)
    c.line([(120, 900), (1940, 900)], white, 8)
    c.line([(200 + 1500 * t, 900 - 4 * 480 * t * (1 - t)) for t in np.linspace(0, 1, 60)], pink, 7)
    c.line([(200 + 250 * t, 900 - 4 * 80 * t * (1 - t)) for t in np.linspace(0, 1, 20)], blue, 7)
    c.arc(200, 640, 26, 26, 0, 361, width=6)
    c.line([(200, 668), (196, 790), (150, 896)], white, 6)
    c.line([(196, 790), (240, 896)], white, 6)
    c.line([(198, 700), (262, 740), (330, 880)], white, 6)
    c.text(300, 930, "Houston", 70, blue)
    c.text(1480, 930, "HERE", 90, pink)
    c.text(760, 180, "R = v² sin 2a / g      g is 1/6\nso everything is 6 x as far", 84)
    c.text(640, 600, "no air: no slice, no hook,\nno excuses", 80, yellow)
    c.finish("chalk_golf")
    # Everybody's: tonight.
    c = Chalk(3)
    c.text(90, 50, "TONIGHT", 120, yellow)
    c.line([(100, 860), (520, 780), (900, 560), (1200, 540), (1500, 700), (1950, 820)], white, 9)
    c.arc(1420, 330, 110, 110, 0, 361, color=blue, width=9)
    c.arc(1400, 310, 60, 40, 20, 200, color=blue, width=6)
    c.arc(1450, 370, 40, 26, 180, 380, color=blue, width=6)
    for i in range(7): # Seven chairs.
        x = 850 + i * 54
        y = 560 - 14 * math.sin(i / 6 * math.pi)
        c.line([(x, y - 60), (x + 4, y - 24), (x + 32, y - 24), (x + 34, y)], pink if i < 6 else white, 6, 0.5)
        c.line([(x + 4, y - 24), (x, y)], pink if i < 6 else white, 6, 0.5)
    c.text(120, 250, "9:30  boots on\n10:00  up the hill\nthermos: Sam\nblanket: Peg", 78)
    c.text(860, 900, "back by supper", 92, yellow)
    c.finish("chalk_tonight")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    charts()
    sketch_map()
    boards()
