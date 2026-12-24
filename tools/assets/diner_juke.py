#!/usr/bin/env python3
"""Pictures for the diner's juke room: five photographs of dances, and the picture sleeves of ten records.

  python3 tools/assets/diner_juke.py photos sleeves

The photographs are by the Farm Security Administration and the Office of War Information (Library of Congress, in the
public domain), from some years before the diner says they are. Ivy, at the edge of each, is painted in here.
"""
import io
import json
import math
import random
import sys
import urllib.request
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/diner_juke"
CACHE = Path.home() / ".cache/skyrise-tools/juke/photos"
FONTS = ROOT / "art/fonts"
# Library of Congress item, crop [left, top, right, bottom] as parts of the picture, where Ivy's feet are and how tall she is
PHOTOS = [
    ("2017852477", (0.25, 0.33, 0.85, 0.93), (0.055, 0.88, 0.6), 0),
    ("2017844404", (0.04, 0.07, 0.96, 0.95), (0.95, 0.80, 0.40), 1),
    ("2017817816", (0.03, 0.05, 0.97, 0.80), (0.05, 0.83, 0.50), 0),
    ("2017844423", (0.03, 0.05, 0.96, 0.95), (0.93, 0.80, 0.50), 1),
    ("2017852476", (0.03, 0.05, 0.97, 0.93), (0.955, 0.93, 0.62), 1),
]
SIZE = (640, 480)


def get(address):
    return urllib.request.urlopen(urllib.request.Request(address, headers={"User-Agent": "skyrise-assets/1.0"}), timeout=60).read()


def photograph(item):
    CACHE.mkdir(parents=True, exist_ok=True)
    kept = CACHE / f"{item}.jpg"
    if not kept.exists():
        about = json.loads(get(f"https://www.loc.gov/item/{item}/?fo=json"))
        files = [f for resource in about["resources"] for group in resource["files"] for f in group if f.get("mimetype") == "image/jpeg"]
        best = max(files, key=lambda f: int(f.get("width") or 0))
        kept.write_bytes(get(best["url"]))
    return ImageOps.grayscale(Image.open(kept))


def ivy(high, faces_left):
    """A girl in a pale full-skirted dress with her back to us, one hand on her other elbow. Lit from the front of the hall."""
    s = 4
    h = high * s
    w = int(h * 0.62)
    figure, mask = Image.new("L", (w, h), 150), Image.new("L", (w, h), 0)
    pen, cut = ImageDraw.Draw(figure), ImageDraw.Draw(mask)
    X = lambda x: w / 2 + x * h
    Y = lambda y: h - y * h

    def shape(points, tone):
        flat = [(X(x), Y(y)) for x, y in points]
        pen.polygon(flat, fill=tone)
        cut.polygon(flat, fill=255)

    def oval(x, y, rx, ry, tone):
        box = [X(x - rx), Y(y + ry), X(x + rx), Y(y - ry)]
        pen.ellipse(box, fill=tone)
        cut.ellipse(box, fill=255)

    for x in (-0.035, 0.03): # Legs, socks and flat shoes
        shape([(x - 0.018, 0.30), (x + 0.02, 0.30), (x + 0.014, 0.06), (x - 0.012, 0.06)], 150)
        shape([(x - 0.015, 0.09), (x + 0.017, 0.09), (x + 0.017, 0.025), (x - 0.015, 0.025)], 220)
        oval(x + 0.002, 0.018, 0.024, 0.018, 45)
    shape([(-0.052, 0.60), (0.052, 0.60), (0.12, 0.45), (0.175, 0.265), (0.10, 0.245), (0.0, 0.252), (-0.10, 0.245), (-0.175, 0.265), (-0.12, 0.45)], 205)
    for i in range(9): # Folds
        x = -0.16 + i * 0.04
        pen.line([(X(x * 0.33), Y(0.59)), (X(x), Y(0.262))], fill=160 + (i % 3) * 24, width=max(1, int(h * 0.011)))
    shape([(-0.07, 0.80), (0.07, 0.80), (0.086, 0.775), (0.055, 0.60), (-0.055, 0.60), (-0.086, 0.775)], 212)
    shape([(-0.056, 0.612), (0.056, 0.612), (0.056, 0.588), (-0.056, 0.588)], 92) # A sash with a bow
    oval(-0.022, 0.592, 0.024, 0.016, 80)
    oval(0.022, 0.592, 0.024, 0.016, 80)
    shape([(-0.088, 0.78), (-0.062, 0.78), (-0.078, 0.62), (-0.04, 0.655), (-0.036, 0.63), (-0.09, 0.59), (-0.108, 0.62)], 172)
    shape([(0.088, 0.78), (0.062, 0.78), (0.088, 0.60), (0.082, 0.46), (0.104, 0.46), (0.112, 0.61)], 165)
    shape([(-0.022, 0.84), (0.022, 0.84), (0.026, 0.79), (-0.026, 0.79)], 160)
    oval(0.004, 0.905, 0.052, 0.062, 42) # Dark hair to the neck, turned under
    oval(0.0, 0.862, 0.058, 0.036, 38)
    oval(-0.012, 0.93, 0.026, 0.02, 74)
    shade = Image.linear_gradient("L").rotate(90).resize((w, h))
    figure = ImageChops.multiply(figure, shade.point(lambda v: 150 + v * 105 // 255))
    if faces_left:
        figure, mask = ImageOps.mirror(figure), ImageOps.mirror(mask)
    small = (w // s, h // s)
    return figure.resize(small, Image.LANCZOS), mask.resize(small, Image.LANCZOS)


def photos():
    dice = random.Random(57)
    sheet = Image.new("RGB", (SIZE[0] * 3, SIZE[1] * 2), (60, 48, 40))
    for i, (item, crop, (x, y, tall), left) in enumerate(PHOTOS):
        picture = photograph(item)
        w, h = picture.size
        picture = picture.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))
        picture = ImageOps.autocontrast(ImageOps.fit(picture, (SIZE[0] * 2, SIZE[1] * 2), Image.LANCZOS), cutoff=0.5)
        figure, mask = ivy(int(tall * SIZE[1] * 2), left)
        figure = figure.filter(ImageFilter.GaussianBlur(1.6))
        mask = mask.filter(ImageFilter.GaussianBlur(1.8))
        at = (int(x * SIZE[0] * 2 - figure.width / 2), int(y * SIZE[1] * 2 - figure.height))
        shadow = Image.new("L", picture.size, 0)
        ImageDraw.Draw(shadow).ellipse([at[0] + figure.width * 0.2, at[1] + figure.height * 0.965, at[0] + figure.width * 0.95, at[1] + figure.height * 1.01], fill=130)
        picture = Image.composite(Image.new("L", picture.size, 15), picture, shadow.filter(ImageFilter.GaussianBlur(7)))
        picture.paste(figure, at, mask)
        grain = Image.effect_noise(picture.size, 26)
        picture = ImageChops.add(picture, grain, 1, -128).resize(SIZE, Image.LANCZOS)
        toned = ImageOps.colorize(picture, (24, 18, 14), (244, 236, 218), (138, 124, 106))
        sheet.paste(toned, (i % 3 * SIZE[0], i // 3 * SIZE[1]))
    save(sheet, "photos", 86)


# Picture sleeves

S = 1024
CREAM, INK, RED, SEA, BUTTER, NIGHT, PINK, ORANGE, GREEN = "#f6ead0", "#231f20", "#c4202b", "#2aa39b", "#f3c95a", "#1d2a4d", "#ee9ab0", "#e0662a", "#1f6b52"


def font(id, size):
    return ImageFont.truetype(str(FONTS / f"{id}.ttf"), size)


def fit(pen, text, id, size, wide):
    while pen.textlength(text, font=font(id, size)) > wide:
        size -= 2
    return font(id, size)


def line(pen, text, id, size, y, color, x=S / 2, wide=S * 0.88, anchor="mm", back=None):
    face = fit(pen, text, id, size, wide)
    if back:
        pen.text((x + 7, y + 7), text, font=face, fill=back, anchor=anchor)
    pen.text((x, y), text, font=face, fill=color, anchor=anchor)


def star(pen, x, y, far, near, color, n=5, turn=-90):
    pen.polygon([(x + (far if k % 2 == 0 else near) * math.cos(math.radians(turn + 180 * k / n)), y + (far if k % 2 == 0 else near) * math.sin(math.radians(turn + 180 * k / n))) for k in range(2 * n)], fill=color)


def rays(pen, x, y, n, color, far=1500, half=None):
    half = half or 90 / n
    for k in range(n):
        a = 360 * k / n
        pen.polygon([(x, y), *[(x + far * math.cos(math.radians(a + d)), y + far * math.sin(math.radians(a + d))) for d in (-half, half)]], fill=color)


def comet(pen):
    pen.rectangle([0, 0, S, S], fill=RED)
    for i, c in enumerate((BUTTER, CREAM, SEA)):
        pen.polygon([(0, 700 + i * 95), (0, 760 + i * 95), (700, 390 + i * 22), (690, 372 + i * 22)], fill=c)
    star(pen, 740, 350, 230, 100, CREAM)
    star(pen, 740, 350, 150, 66, INK)
    line(pen, "Comet Hop", "script", 190, 150, CREAM, back=INK)
    line(pen, "THE TAILFINS", "sign", 76, 905, CREAM, 640, 660)


def moon(pen):
    pen.rectangle([0, 0, S, S], fill=NIGHT)
    pen.ellipse([330, 250, 960, 880], fill="#f3dfae")
    pen.ellipse([470, 170, 1080, 790], fill=NIGHT)
    for i in range(5): # Five singers in a row
        x = 170 + i * 105
        pen.ellipse([x - 34, 560, x + 34, 640], fill="#5a7fb8" if i % 2 else PINK)
        pen.polygon([(x - 54, 880), (x - 40, 665), (x + 40, 665), (x + 54, 880)], fill="#5a7fb8" if i % 2 else PINK)
    for x, y, r in ((120, 330, 26), (250, 420, 16), (640, 330, 20), (820, 180, 24), (900, 420, 15), (560, 470, 13)):
        star(pen, x, y, r, r * 0.35, CREAM, 4)
    line(pen, "Stay for One", "script", 160, 120, CREAM)
    line(pen, "More Song", "script", 160, 250, CREAM, 420, 640)
    line(pen, "THE VELVETEENS", "sign", 62, 980, "#f3dfae", 512, 600, "ms")


def nickel(pen):
    pen.rectangle([0, 0, S, S], fill=BUTTER)
    for i in range(14): # A keyboard, bent like a grin
        a, b = math.radians(200 - i * 10), math.radians(200 - (i + 1) * 10 + 1)
        p = lambda t, r: (512 + r * math.cos(t), 700 + r * 0.8 * -math.sin(t))
        pen.polygon([p(a, 520), p(b, 520), p(b, 300), p(a, 300)], fill=CREAM, outline=INK)
        if i % 7 not in (2, 6):
            c = b
            pen.polygon([p(c + 0.05, 520), p(c - 0.05, 520), p(c - 0.05, 390), p(c + 0.05, 390)], fill=INK)
    pen.ellipse([392, 560, 632, 800], fill="#b0b4b8", outline=INK, width=8)
    line(pen, "10¢", "bold", 130, 680, INK)
    line(pen, "Ten Cents a Tune", "round", 120, 110, RED)
    line(pen, "DUTCH HAVERKAMP AT THE PIANO", "sign", 60, 930, INK)


def plate(pen):
    pen.rectangle([0, 0, S, S], fill=GREEN)
    for x in range(0, S, 128):
        pen.rectangle([x, 0, x + 64, S], fill="#247a5e")
    pen.ellipse([180, 260, 844, 924], fill="#4f86c6")
    pen.ellipse([250, 330, 774, 854], fill="#6fa3da")
    pen.line([(420, 740), (470, 640), (600, 520), (640, 410)], fill=BUTTER, width=54, joint="curve") # A saxophone for supper
    pen.arc([330, 600, 520, 800], 0, 190, fill=BUTTER, width=60)
    pen.polygon([(300, 700), (395, 700), (420, 560), (250, 560)], fill=BUTTER)
    pen.line([(640, 415), (560, 385)], fill=INK, width=22)
    for i in range(5):
        x, y = 505 + i * 27, 640 - i * 42
        pen.ellipse([x - 16, y - 16, x + 16, y + 16], fill=CREAM, outline=INK, width=4)
    line(pen, "Blue Plate Special", "script", 150, 130, CREAM, back=INK)
    line(pen, "BIG LESTER QUILL", "sign", 68, 975, CREAM, anchor="ms")


def papaya(pen):
    pen.rectangle([0, 0, S, S], fill=ORANGE)
    rays(pen, 512, 1024, 24, "#f08a3c")
    for x, tilt in ((330, -1), (690, 1)): # Maracas
        pen.line([(x, 560), (x - tilt * 90, 860)], fill="#7a3a18", width=34)
        pen.ellipse([x - 120 + tilt * 30, 300, x + 120 + tilt * 30, 590], fill=(RED if tilt < 0 else SEA))
        for k in range(3):
            pen.arc([x - 150 + tilt * 30, 340 + k * 60, x + 150 + tilt * 30, 440 + k * 60], 25, 155, fill=CREAM, width=12)
    line(pen, "Cha-Cha", "script", 200, 120, CREAM, back="#7a3a18")
    line(pen, "in the Parking Lot", "round", 84, 250, CREAM)
    line(pen, "RAFAEL LINDO AND HIS ORCHESTRA", "sign", 58, 945, CREAM)


def lantern(pen):
    pen.rectangle([0, 0, S, S], fill="#5a2a4c")
    pen.polygon([(512, 330), (60, 90), (964, 90)], fill="#8a4a74")
    pen.rounded_rectangle([110, 90, 914, 420], 12, fill="#ead6de")
    for i in range(3): # Cars from behind, and one far off
        x = [80, 370, 760][i]
        pen.rounded_rectangle([x, 720 - (i == 2) * 60, x + (240 if i < 2 else 170), 860 - (i == 2) * 60], 44, fill="#2c1526")
        pen.rounded_rectangle([x + 34, 650 - (i == 2) * 60, x + (206 if i < 2 else 136), 760 - (i == 2) * 60], 40, fill="#2c1526")
        for d in (14, (240 if i < 2 else 170) - 40):
            pen.ellipse([x + d, 770 - (i == 2) * 60, x + d + 26, 796 - (i == 2) * 60], fill=RED)
    line(pen, "Last Space", "script", 150, 200, "#5a2a4c")
    line(pen, "in the Back Row", "script", 100, 330, "#5a2a4c")
    line(pen, "JOHNNY ORRIN AND CHOIR", "sign", 62, 950, "#f2d9e4")


def apogee(pen):
    pen.rectangle([0, 0, S, S], fill="#22262c")
    for k in range(70):
        dice = random.Random(k)
        x, y, r = dice.randrange(S), dice.randrange(S), dice.choice((2, 3, 5))
        pen.ellipse([x - r, y - r, x + r, y + r], fill="#8ff0e6" if k % 5 == 0 else CREAM)
    pen.arc([-300, 560, 1324, 2200], 180, 360, fill="#8ff0e6", width=14)
    pen.pieslice([-280, 580, 1304, 2180], 180, 360, fill="#2f6f74")
    for a in (25, 40, 140, 155): # The satellite
        pen.line([(560, 430), (560 - 460 * math.cos(math.radians(a - 60)), 430 + 460 * math.sin(math.radians(a - 60)) * 0.9)], fill="#d8dce0", width=9)
    pen.ellipse([450, 320, 670, 540], fill="#d8dce0")
    pen.ellipse([490, 350, 570, 430], fill="#ffffff")
    line(pen, "Satellite, Satellite", "neon", 140, 150, "#8ff0e6")
    line(pen, "THE BEEPERS", "sign", 80, 900, CREAM)


def surf(pen):
    pen.rectangle([0, 0, S, S], fill="#f4c27a")
    pen.ellipse([600, 220, 880, 500], fill=RED)
    for i, c in enumerate(("#8ad0cc", "#4aaab0", "#1c7f8c", "#125c68")):
        pts = [(x, 520 + i * 110 + 46 * math.sin(x / 90 + i * 1.7)) for x in range(0, S + 16, 16)]
        pen.polygon(pts + [(S, S), (0, S)], fill=c)
    pen.polygon([(180, 760), (560, 620), (600, 640), (230, 800)], fill=CREAM) # A guitar for a board
    pen.line([(590, 632), (820, 545)], fill="#7a3a18", width=26)
    pen.line([(230, 775), (560, 645)], fill=RED, width=14)
    line(pen, "Undertow", "script", 220, 140, "#125c68")
    line(pen, "THE SANDBARS", "sign", 84, 930, CREAM)


def service(pen):
    pen.rectangle([0, 0, S, S], fill=CREAM)
    for i in range(7):
        pen.rectangle([0, 300 + i * 66, S, 333 + i * 66], fill="#39507f" if i % 2 else RED)
    pen.ellipse([232, 232, 792, 792], fill="#39507f", outline=CREAM, width=16)
    star(pen, 512, 512, 230, 92, CREAM)
    pen.ellipse([452, 452, 572, 572], fill=RED)
    line(pen, "Turkey in the Straw", "masthead", 130, 130, "#39507f")
    line(pen, "UNITED STATES AIR FORCE BAND", "sign", 62, 900, "#39507f")


def honker(pen):
    pen.rectangle([0, 0, S, S], fill="#e8b84a")
    for i in range(5): # Footprints down a street
        x, y = 260 + (i % 2) * 150 + i * 40, 830 - i * 95
        r = 74 - i * 8
        pen.ellipse([x - r * 0.55, y - r, x + r * 0.55, y + r * 0.5], fill=GREEN)
        pen.ellipse([x - r * 0.4, y + r * 0.55, x + r * 0.4, y + r * 1.15], fill=GREEN)
    for i in range(4):
        pen.rectangle([720 + i * 80, 420 - i * 60, 790 + i * 80, S], fill=("#1f6b52", "#c4202b")[i % 2])
        for y in range(460 - i * 60, S, 70):
            pen.rectangle([740 + i * 80, y, 765 + i * 80, y + 36], fill="#e8b84a")
    line(pen, "Slow Walk", "script", 190, 130, "#1f6b52")
    line(pen, "Down Main", "script", 150, 290, "#1f6b52", 400, 640)
    line(pen, "BIG LESTER QUILL", "sign", 60, 975, INK, 390, 600, "ms")


def sleeves():
    sheet = Image.new("RGB", (2560, 1024))
    for i, draw in enumerate((comet, moon, nickel, plate, papaya, lantern, apogee, surf, service, honker)):
        page = Image.new("RGB", (S, S))
        draw(ImageDraw.Draw(page))
        dice = random.Random(i)
        worn = Image.new("L", (S, S), 0) # A ring where the record has rubbed, and tired corners
        pen = ImageDraw.Draw(worn)
        pen.ellipse([60, 60, S - 60, S - 60], outline=60, width=10)
        for x in (0, S):
            for y in (0, S):
                r = dice.randrange(30, 80)
                pen.ellipse([x - r, y - r, x + r, y + r], fill=120)
        pen.rectangle([0, 0, S - 1, S - 1], outline=110, width=8)
        worn = ImageChops.multiply(worn.filter(ImageFilter.GaussianBlur(5)), Image.effect_noise((S, S), 90))
        page = Image.composite(Image.new("RGB", (S, S), "#efe6d2"), page, worn)
        sheet.paste(page.resize((512, 512), Image.LANCZOS), (i % 5 * 512, i // 5 * 512))
    save(sheet, "sleeves", 88)


def save(picture, name, quality):
    OUT.mkdir(parents=True, exist_ok=True)
    picture.save(OUT / f"{name}.webp", quality=quality, method=6)
    print("wrote", OUT / f"{name}.webp", picture.size)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["photos", "sleeves"]:
        {"photos": photos, "sleeves": sleeves}[name]()
