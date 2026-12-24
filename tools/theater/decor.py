#!/usr/bin/env python3
"""Makes the pictures on the theater's walls: art/theater_decor.

Lobby cards are frames of the films in art/films, printed on card. Photographs,
portraits and the patent are public domain originals from the Library of Congress and the US patent office; each one's page is beside it below.

    uv run --with pillow tools/theater/decor.py ORIGINALS [NAME...]

ORIGINALS is a folder for the downloads, outside the repository. A NAME, such
as cards or portraits, makes only that. The Bat Whispers' frames come from the
feature, which `films.py` keeps in ~/.cache/skyrise/feature. Needs ffmpeg.
"""
import io
import math
import random
import re
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "art" / "theater_decor"
FEATURE = Path.home() / ".cache" / "skyrise" / "feature" / "the_bat_whispers.ogv"
LOC = "https://tile.loc.gov/storage-services/service/pnp/"
LARGEST = 295_000  # Bytes.
CREAM = (233, 220, 190)
INK = (38, 24, 18)

# id: picture, its page, and the part to keep (left, top, right, bottom, of 1).
PICTURES = {
    "house": (LOC + "cph/3b30000/3b30000/3b30200/3b30249r.jpg", "https://www.loc.gov/item/2002711649/", (0.012, 0.015, 0.985, 0.9)),
    "canton": (LOC + "ppmsca/73300/73356v.jpg", "https://www.loc.gov/item/2005676198/", (0.02, 0.03, 0.975, 0.965)),
    "patent": ("https://patentimages.storage.googleapis.com/2e/81/43/e0b5aa50e882eb/US707934-drawings-page-1.png",
               "https://patents.google.com/patent/US707934A/en", (0.02, 0.025, 0.895, 0.93)),
}
SEPIA = {"house", "canton"}  # Photographs, printed warm.

# Name as the Library of Congress gives it: picture, page, middle of the crop
# and its width, of the picture's own width and height.
PORTRAITS = {
    "Viola Dana": ("ggbain/35300/35395v.jpg", "2014715546", (0.50, 0.44), 0.78),
    "Valentino": ("ggbain/38800/38803v.jpg", "2014718942", (0.51, 0.345), 0.50),
    "Lillian Gish": ("ggbain/32600/32655v.jpg", "2014712807", (0.51, 0.44), 0.62),
}
FACE = (384, 512)

# film: title, year, small print, darkest and middle and lightest tone, the
# border's color, then the cards: second, caption, and patches of dye.
CARDS = {
    "moon": ("A Trip to the Moon", 1902, "Georges Méliès", ((14, 18, 44), (74, 104, 140), (250, 236, 196)), (38, 58, 104), [
        (317, "Loading the gun", [(0.66, 0.45, 0.30, (214, 160, 70))]),
        (368.6, "A direct hit", [(0.5, 0.5, 0.42, (246, 196, 92))]),
        (460, "The stars look in", [(0.42, 0.3, 0.2, (240, 150, 140)), (0.72, 0.35, 0.2, (240, 190, 90))]),
        (523, "Under the moon", [(0.2, 0.3, 0.25, (150, 190, 110)), (0.8, 0.5, 0.25, (220, 120, 90))])]),
    "usher": ("The Fall of the House of Usher", 1928, "J. S. Watson and Melville Webber", ((16, 12, 24), (104, 84, 116), (240, 226, 214)), (70, 44, 82), [
        (124, "What is under the cover?", []),
        (222, "The visitor", []),
        (403, "Which one is Madeline?", []),
        (527, "Someone on the stairs", [])]),
    "haunted_house": ("The Haunted House", 1908, "Segundo de Chomón", ((26, 16, 14), (128, 98, 60), (246, 228, 176)), (52, 84, 58), [
        (27, "The house, smiling", [(0.5, 0.6, 0.4, (236, 176, 90)), (0.2, 0.15, 0.4, (90, 130, 120))]),
        (137, "Supper is served", [(0.45, 0.75, 0.3, (236, 200, 130))]),
        (239.5, "Something in the teapot", [(0.35, 0.3, 0.4, (226, 150, 110))]),
        (346, "Good night", [(0.5, 0.45, 0.4, (150, 180, 130))])]),
    "skyscrapers": ("The Skyscrapers of New York", 1906, "F. A. Dobson", ((24, 16, 10), (132, 100, 66), (246, 230, 194)), (112, 62, 30), [
        (4.7, "Above Broadway", []), (107.6, "The foreman", []), (131, "Steel comes up", []), (187.5, "Going down to lunch", [])]),
    "subway": ("Interior New York Subway", 1905, "G. W. Bitzer", ((8, 20, 20), (66, 112, 104), (238, 232, 186)), (28, 76, 72), [
        (7.8, "Fourteenth Street", []), (101, "The train ahead", []), (287.5, "The curve", []), (350, "Forty-second Street", [])]),
    "manhatta": ("Manhatta", 1921, "Charles Sheeler and Paul Strand", ((14, 16, 26), (100, 104, 112), (244, 234, 212)), (60, 64, 76), [
        (64.7, "Coming ashore", []), (194, "Going up", []), (311.6, "The top", []), (452.7, "The bridge", [])]),
    "bat_whispers": ("The Bat Whispers", 1930, "Roland West", ((18, 6, 12), (134, 62, 40), (250, 218, 160)), (110, 18, 24), [
        (3499.5, "He keeps his word", []), (4805, "Miss Lizzie sees it first", []), (387.5, "An exit by the window", []), (4194, "Detective Anderson", [])]),
}
CARD = (512, 400)
STRIP = (3492.0, 0.46, 12)  # First second, seconds between frames, frames.


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), size)


def words(draw, text, at, name, size, ink, wide=None, anchor="mm"):
    """Text around a point, made smaller until it is no wider than `wide`."""
    face = font(name, size)
    while wide and size > 6 and draw.textlength(text, font=face) > wide:
        size -= 1
        face = font(name, size)
    draw.text(at, text, font=face, fill=ink, anchor=anchor)


def save(image, name):
    path = OUT / name
    path.parent.mkdir(parents=True, exist_ok=True)
    for quality in range(88, 50, -4):
        image.convert("RGB").save(path, quality=quality, optimize=True, progressive=False)
        if path.stat().st_size < LARGEST:
            break
    print(name, image.size, path.stat().st_size // 1000, "KB")


def original(folder, name, url):
    """A download, kept so that it is only asked for once."""
    path = folder / (re.sub("[^a-z0-9]", "", name.lower()) + Path(url).suffix)
    if not path.exists():
        request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=90).read())
        time.sleep(3)
    return Image.open(path).convert("RGB")


def frame(film, second):
    path = FEATURE if film == "bat_whispers" else ROOT / "art" / "films" / f"{film}.ogv"
    done = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(second), "-i", str(path), "-frames:v", "1", "-f", "image2pipe", "-c:v", "png", "-"],
                          check=True, capture_output=True)
    return Image.open(io.BytesIO(done.stdout)).convert("L")


def tinted(gray, tones):
    dark, middle, light = tones
    return ImageOps.colorize(gray, dark, light, middle, midpoint=118)


def grain(image, amount, seed=1):
    random.seed(seed)
    noise = Image.frombytes("L", image.size, random.randbytes(image.size[0] * image.size[1])).filter(ImageFilter.GaussianBlur(0.7))
    noise = noise.point(lambda v: int(128 + (v - 128) * amount))
    return ImageChops.overlay(image, Image.merge("RGB", [noise] * 3))


def dyed(image, patches):
    """Color laid on by hand, a little outside the lines."""
    for x, y, reach, color in patches:
        mask = Image.new("L", image.size, 0)
        w, h = image.size
        ImageDraw.Draw(mask).ellipse([(x - reach * 0.75) * w, y * h - reach * w * 0.75, (x + reach * 0.75) * w, y * h + reach * w * 0.75], fill=210)
        mask = mask.filter(ImageFilter.GaussianBlur(reach * w * 0.22))
        wash = ImageChops.multiply(ImageEnhance.Brightness(image).enhance(1.25), Image.new("RGB", image.size, color))
        image = Image.composite(ImageChops.lighter(wash, ImageEnhance.Brightness(image).enhance(0.75)), image, mask)
    return image


def card(film, number):
    title, year, maker, tones, color, frames = CARDS[film]
    second, caption, patches = frames[number]
    made = Image.new("RGB", CARD, CREAM)
    draw = ImageDraw.Draw(made)
    draw.rectangle([10, 10, 501, 389], outline=color, width=5)
    draw.rectangle([19, 19, 492, 380], outline=color, width=1)
    window = (440, 292)
    still = ImageOps.fit(ImageOps.autocontrast(frame(film, second), cutoff=(0.5, 0.6)), window, Image.LANCZOS)
    still = ImageEnhance.Contrast(still).enhance(1.08).filter(ImageFilter.UnsharpMask(1.4, 70, 2))
    made.paste(dyed(tinted(still, tones), patches), (36, 28))
    draw.rectangle([34, 26, 477, 321], outline=INK, width=2)
    for side in (-1, 1):  # Stepped corners, as on the frames.
        for step in range(3):
            x, y = 256 + side * (238 - step * 7), 380 - 1 - step * 7
            draw.rectangle([x - 3, y - 3, x + 3, y + 3], fill=color)
    words(draw, title.upper(), (256, 341), "deco", 32, color, 420)
    words(draw, f"“{caption}”", (256, 366), "serif", 15, INK, 270)
    words(draw, str(year), (72, 366), "deco", 18, INK)
    words(draw, f"No. {number + 1} of 4", (436, 366), "serif", 13, INK)
    return grain(made, 0.16, number + 3)


def cards(_folder):
    for film in CARDS:
        sheet = Image.new("RGB", (CARD[0] * 2, CARD[1] * 2))
        for i in range(4):
            sheet.paste(card(film, i), (i % 2 * CARD[0], i // 2 * CARD[1]))
        save(sheet, f"cards_{film}.jpg")


def pictures(folder):
    for name, (url, _page, keep) in PICTURES.items():
        image = original(folder, name, url)
        w, h = image.size
        image = image.crop((int(keep[0] * w), int(keep[1] * h), int(keep[2] * w), int(keep[3] * h)))
        image.thumbnail((768, 768), Image.LANCZOS)
        if name in SEPIA:
            image = tinted(ImageOps.autocontrast(image.convert("L"), cutoff=0.5), ((28, 18, 12), (138, 110, 80), (246, 232, 204)))
        elif name == "patent":
            image = tinted(image.convert("L"), ((30, 24, 34), (140, 126, 108), (236, 224, 196)))
        save(grain(image, 0.08), f"{name}.jpg")


def portraits(folder):
    """Three across, each with room to spare for an oval."""
    sheet = Image.new("RGB", (FACE[0] * 3, FACE[1]))
    for i, (name, (url, _item, middle, wide)) in enumerate(PORTRAITS.items()):
        image = original(folder, "portrait" + name, LOC + url).convert("L")
        w, h = image.size
        half = wide * w / 2
        tall = half * FACE[1] / FACE[0]
        x, y = middle[0] * w, middle[1] * h
        face = image.crop((int(x - half), int(y - tall), int(x + half), int(y + tall))).resize(FACE, Image.LANCZOS)
        face = tinted(ImageOps.autocontrast(face, cutoff=0.4), ((26, 16, 12), (142, 110, 82), (248, 234, 208)))
        sheet.paste(grain(face, 0.08, i), (i * FACE[0], 0))
    save(sheet, "portraits.jpg")


def strip(_folder):
    """Twelve frames of The Bat Whispers in three lengths of film on a lamp."""
    start, apart, count = STRIP
    w, h = 1200, 960
    sheet = Image.new("RGB", (w, h), (250, 240, 214))
    draw = ImageDraw.Draw(sheet)
    wide, tall = 350, 222  # One frame of film, with its holes.
    for i in range(count):
        x, y = 50 + i // 4 * 375, 36 + i % 4 * tall
        draw.rectangle([x, y, x + wide, y + tall], fill=(34, 24, 20))
        still = frame("bat_whispers", start + i * apart)
        nudge = 0
        while sum(still.histogram()[90:]) < 9000 and nudge < 8:  # Between two flashes of lightning.
            nudge += 1
            still = frame("bat_whispers", start + i * apart + nudge * 0.13)
        still = ImageOps.autocontrast(still, cutoff=(0, 0.2))
        still = ImageOps.fit(still, (258, 202), Image.LANCZOS)
        sheet.paste(tinted(still, ((30, 20, 18), (140, 124, 104), (252, 242, 220))), (x + 46, y + 10))
        for hole in range(4):
            for side in (14, wide - 32):
                draw.rounded_rectangle([x + side, y + 14 + hole * tall / 4, x + side + 18, y + 40 + hole * tall / 4], 5, fill=(250, 240, 214))
        words(draw, str(41 + i), (x + 38, y + tall - 14), "sign_light", 13, (220, 190, 120))
    save(sheet, "strip.jpg")


def fan(draw, x, y, radius, count, color, width=3):
    """Deco rays from a point, upward."""
    for i in range(count):
        angle = math.pi * (i + 0.5) / count
        draw.line([x, y, x - math.cos(angle) * radius, y - math.sin(angle) * radius], fill=color, width=width)


def papers(_folder):
    """Programs, a run of tickets and the ushers' rules, on one sheet.

    The rules take the left half. The right has two programs above and the
    tickets below. DecorCase and DecorPicture know the places.
    """
    red, gold = (112, 22, 26), (176, 128, 52)
    sheet = Image.new("RGB", (1024, 768), CREAM)
    draw = ImageDraw.Draw(sheet)
    draw.rectangle([14, 14, 497, 753], outline=red, width=5)
    draw.rectangle([25, 25, 486, 742], outline=gold, width=2)
    words(draw, "THE HALCYON", (256, 66), "deco", 46, red, 400)
    words(draw, "Rules for Ushers", (256, 114), "serif_bold", 28, INK, 400)
    draw.line([70, 138, 442, 138], fill=gold, width=2)
    rules = ["Shoes shined. Gloves white. Flashlight low.", "Walk. An usher who runs starts a crowd.",
             "Point with the whole hand.", "Learn the exits with your eyes shut.",
             "Wake sleepers gently, by the sleeve.", "Never sit, even in an empty house.",
             "Count the house at each reel. Write it down.", "Count it again when they have gone.",
             "If the counts differ, tell Mr. Vane.", "Row F is not to be shown to latecomers."]
    y = 172
    for i, rule in enumerate(rules):
        words(draw, str(i + 1), (62, y), "deco", 27, red)
        words(draw, rule, (90, y), "serif", 20, INK, 385, "lm")
        y += 48
    draw.line([70, 662, 442, 662], fill=gold, width=2)
    words(draw, "O. Vane, Manager", (256, 700), "script", 34, INK, 300)
    # Two programs.
    for number, (left, back, ink) in enumerate([(512, red, (240, 214, 150)), (768, (22, 34, 52), (226, 196, 128))]):
        draw.rectangle([left, 0, left + 255, 383], fill=back)
        draw.rectangle([left + 9, 9, left + 246, 374], outline=ink, width=3)
        draw.rectangle([left + 16, 16, left + 239, 367], outline=ink, width=1)
        x = left + 128
        words(draw, "THE", (x, 50), "deco", 20, ink)
        words(draw, "HALCYON", (x, 82), "deco", 44, ink, 205)
        fan(draw, x, 262, 118, 15, ink)
        draw.pieslice([x - 48, 214, x + 48, 310], 180, 360, fill=back, outline=ink, width=3)
        if number == 0:
            words(draw, "Opening Night", (x, 292), "script", 34, ink, 200)
            words(draw, "SOUVENIR PROGRAM", (x, 330), "sign_light", 15, ink, 200)
        else:
            words(draw, "Midnight Show", (x, 292), "script", 34, ink, 200)
            words(draw, "NO INTERMISSION", (x, 330), "sign_light", 15, ink, 200)
    # Eight tickets in a run, each way up.
    for i in range(8):
        x, y = 512 + i % 4 * 128, 384 + i // 4 * 192
        paper = (214, 128, 104) if i < 4 else (222, 204, 160)
        draw.rectangle([x, y, x + 127, y + 191], fill=paper)
        draw.rectangle([x + 8, y + 10, x + 119, y + 181], outline=INK, width=2)
        words(draw, "HALCYON", (x + 64, y + 34), "deco", 22, INK, 100)
        words(draw, "ADMIT", (x + 64, y + 74), "sign", 24, INK, 96)
        words(draw, "ONE", (x + 64, y + 106), "sign", 36, INK, 96)
        words(draw, "35 CENTS", (x + 64, y + 138), "sign_light", 14, INK, 96)
        words(draw, f"No. {609 if i == 5 else 604 + i}", (x + 64, y + 163), "typed", 15, red, 100)
        for hole in range(7):
            draw.ellipse([x - 3, y + 14 + hole * 27, x + 3, y + 20 + hole * 27], fill=(70, 46, 36))
    save(grain(sheet, 0.12), "papers.jpg")


def clock(_folder):
    big = 1024
    face = Image.new("RGB", (big, big), (236, 222, 188))
    draw = ImageDraw.Draw(face)
    m = big / 2
    red, gold = (104, 20, 24), (172, 124, 50)

    def spoke(angle, inner, outer, width, color):
        x, y = math.sin(angle), -math.cos(angle)
        draw.line([m + x * inner, m + y * inner, m + x * outer, m + y * outer], fill=color, width=width)
    for i in range(60):
        spoke(math.tau * i / 60, 462, 492, 8 if i % 5 else 16, INK)
    draw.ellipse([m - 452, m - 452, m + 452, m + 452], outline=gold, width=7)
    for i in range(24):  # A sunburst behind the numbers.
        a, b = math.tau * (i - 0.5) / 24, math.tau * (i + 0.5) / 24
        if i % 2 == 0:
            draw.polygon([(m, m), (m + math.sin(a) * 300, m - math.cos(a) * 300), (m + math.sin(b) * 300, m - math.cos(b) * 300)], fill=(222, 200, 152))
    draw.ellipse([m - 300, m - 300, m + 300, m + 300], outline=gold, width=5)
    for i in range(12):
        angle = math.tau * i / 12
        x, y = m + math.sin(angle) * 378, m - math.cos(angle) * 378
        words(draw, str(i or 12), (x, y), "deco", 112, red if i % 3 == 0 else INK)
    draw.ellipse([m - 118, m - 118, m + 118, m + 118], fill=red, outline=gold, width=8)
    words(draw, "THE", (m, m - 172), "deco", 38, INK)
    words(draw, "HALCYON", (m, m + 180), "deco", 58, INK, 280)
    save(face.resize((512, 512), Image.LANCZOS), "clock.jpg")


MAKERS = {"cards": cards, "pictures": pictures, "portraits": portraits, "strip": strip, "papers": papers, "clock": clock}

if __name__ == "__main__":
    originals = Path(sys.argv[1])
    originals.mkdir(parents=True, exist_ok=True)
    for wanted in sys.argv[2:] or MAKERS:
        MAKERS[wanted](originals)
