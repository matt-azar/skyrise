#!/usr/bin/env python3
"""Prepares the page that the player finishes at the scribe's desk.

  python3 -I tools/cathedral/school_page.py

It is a real leaf: the opening of Psalm 1, "Beatus vir," from a choir psalter of about 1460 to 1470, in the
Cleveland Museum of Art (2011.70, CC0). Writes three pictures to art/pictures/cathedral_school_page/: the page
finished, the page with three words not inked and the letter not gilded, and the body of the letter alone, for
painting it another color. data/cathedral/school_page.json has the places where ink and gold belong.
Needs Pillow, numpy and scipy.
"""
import io
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_school_page"
SHEET, SHARP = (720, 974), 1.5 # The page in the game's own dots, and how many pixels to a dot
K = 2604 / 1532 # The places below were measured on a picture 1532 wide.
CROP = (142, 22, 1302, 1591)
BOX = (250, 200, 782, 818) # The great B's gold ground
WORDS = (306, 822, 742, 892) # "abijt in consilio"
SCENE = [(362, 330), (375, 290), (420, 250), (480, 225), (560, 222), (620, 245), (655, 290), (668, 340), (660, 400), (628, 448), (655, 475), (692, 530), (704, 590), (695, 660), (670, 720), (620, 768), (560, 785), (500, 782), (440, 750), (400, 690), (375, 620), (362, 540), (358, 430)]

LEAVES = [[(250, 700), (290, 690), (330, 715), (390, 755), (480, 790), (440, 803), (340, 775), (250, 778)], [(590, 790), (680, 745), (745, 695), (768, 740), (740, 775), (660, 808)]]


def read(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    data = json.loads(read("https://openaccess-api.clevelandart.org/api/artworks/2011.70"))["data"]
    assert data["share_license_status"] == "CC0"
    whole = Image.open(io.BytesIO(read(data["images"]["print"]["url"]))).convert("RGB")
    size = (round(SHEET[0] * SHARP), round(SHEET[1] * SHARP))
    page = whole.crop([round(v * K) for v in CROP]).resize(size, Image.LANCZOS)
    k = size[0] / (CROP[2] - CROP[0])
    spot = lambda x, y: ((x - CROP[0]) * k, (y - CROP[1]) * k)
    a = np.asarray(page, float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    light = a.mean(2)
    def inside(box):
        m = np.zeros(light.shape, bool)
        (x0, y0), (x1, y1) = spot(*box[:2]), spot(*box[2:])
        m[round(y0):round(y1), round(x0):round(x1)] = True
        return m
    scene = Image.new("L", size, 0)
    ImageDraw.Draw(scene).polygon([spot(*q) for q in SCENE], fill=255)
    scene = np.asarray(scene) > 0
    ground = inside(BOX) & ~scene
    soft = lambda m, by: np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(by)), float)[..., None] / 255
    # Gold is yellow, and the letter's body is pink.
    yellow = (np.minimum(r, g) - b) / np.maximum(light, 1)
    leaves = Image.new("L", size, 0)
    for leaf in LEAVES:
        ImageDraw.Draw(leaves).polygon([spot(*q) for q in leaf], fill=255)
    gold = ground & (np.asarray(leaves) == 0) & (yellow > 0.17) & (r >= g) & (g - b > 0.75 * (r - g)) & (r > 60)
    gold = ndimage.binary_opening(ndimage.binary_closing(gold, iterations=4) & ground, iterations=2)
    pink = ground & (r > 140) & (r - g > 14) & (yellow < 0.2) & (light > 105)
    pink = ndimage.binary_fill_holes(ndimage.binary_closing(pink, iterations=3) & ground) & ~gold & ~scene
    labels, n = ndimage.label(pink)
    sizes = ndimage.sum(pink, labels, range(1, n + 1))
    pink = np.isin(labels, 1 + np.where(sizes > 2500)[0])
    words = inside(WORDS)
    ink = words & (light < 150)
    # The page as it was left: the words only ruled in faint red, and red clay where the gold will go
    begun = a.copy()
    clean = np.array([np.median(a[words & (light > 185)][:, c]) for c in range(3)])
    grain = (light - ndimage.gaussian_filter(light, 6))[..., None]
    faint = clean * 0.86 + np.array([150, 70, 48]) * 0.14
    m = soft(ndimage.binary_dilation(ink, iterations=2), 0.8)
    begun = begun * (1 - m) + clean * m
    m = soft(ink, 0.7)
    begun = begun * (1 - m) + faint * m
    m = soft(gold, 0.7)
    begun = begun * (1 - m) + (np.array([132, 58, 38]) + (np.clip(light, 60, 190)[..., None] - 125) * 0.12) * m
    page.save(OUT / "finished.jpg", quality=86)
    Image.fromarray(np.clip(begun, 0, 255).astype("uint8")).save(OUT / "begun.jpg", quality=86)
    shade = np.clip(light * 1.28, 0, 255)
    alpha = soft(pink, 1.0)[..., 0] * 255
    x0, y0 = [round(v) for v in spot(*BOX[:2])]
    x1, y1 = [round(v) for v in spot(*BOX[2:])]
    Image.fromarray(np.stack([shade, shade, shade, alpha], 2).astype("uint8")[y0:y1, x0:x1]).save(OUT / "letter.webp", quality=84)
    def cells(mask, step, enough):
        found = []
        s = round(step * SHARP)
        for y in range(0, mask.shape[0] - s, s):
            for x in range(0, mask.shape[1] - s, s):
                if mask[y:y + s, x:x + s].mean() > enough:
                    found.append([round((x + s / 2) / SHARP, 1), round((y + s / 2) / SHARP, 1)])
        return found
    facts = {"title": data["title"], "date": data["creation_date"], "number": "2011.70", "url": data["url"],
             "initial": [round(x0 / SHARP, 2), round(y0 / SHARP, 2), round((x1 - x0) / SHARP, 2), round((y1 - y0) / SHARP, 2)],
             "ink": cells(ink, 6, 0.25), "gold": cells(gold, 12, 0.3)}
    print(len(facts["ink"]), "places for ink,", len(facts["gold"]), "for gold, initial", facts["initial"])
    (ROOT / "data/cathedral/school_page.json").write_text(json.dumps(facts, ensure_ascii=False) + "\n", encoding="utf-8")


main()
