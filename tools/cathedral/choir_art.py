#!/usr/bin/env python3
"""Makes the choir's pictures in art/textures/cathedral_choir/: the altarpiece, the altar's frontal and the
pages of the choir's books.

  python3 tools/cathedral/choir_art.py [altarpiece] [frontal] [page] && python3 tools/assets/compress.py art/textures/cathedral_choir

The altarpiece and the frontal are photographs of real ones in the Cleveland Museum of Art, both CC0. They are
downloaded to ~/.cache/skyrise-tools. choir_models.py gives the altarpiece its carved frame.
"""
import json
import math
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/cathedral_choir"
dice = np.random.default_rng(12)
CACHE = Path.home() / ".cache/skyrise-tools/cleveland"


def cleveland(number):
    """A photograph from the Cleveland Museum of Art."""
    path = CACHE / f"{number}.jpg"
    if not path.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        subprocess.run(["curl", "-sf", "-A", "asset-fetch/1.0", "-o", str(path), f"https://openaccess-cdn.clevelandart.org/{number}/{number}_print.jpg"], check=True)
    return Image.open(path).convert("RGB")


def altarpiece():
    """Virgin and Child with Saints, by Ugolino di Nerio, about 1320. Cut to the box round its frame; the model is cut to its gables."""
    im = cleveland("1961.40")
    k = im.width / 1600 # DOTS in choir_models.py counts in a picture 1600 wide.
    im.crop([round(q * k) for q in (20, 14, 1582, 1008)]).resize((2048, 1304), Image.LANCZOS).save(OUT / "altarpiece.webp", quality=84)


def frontal():
    """An embroidered front of an altar, of the 1600s or 1700s, in silk and gold on white satin. The altar here is longer, so its
    side borders are there twice."""
    im = cleveland("1916.901")
    k = im.width / 495 # Measured on a small copy
    whole = im.crop([round(q * k) for q in (11, 10, 487, 251)])
    side = round(whole.width * 0.137)
    left, right = whole.crop((0, 0, side, whole.height)), whole.crop((whole.width - side, 0, whole.width, whole.height))
    wide = Image.new("RGB", (whole.width + 2 * side, whole.height))
    for at, part in ((0, left), (side, whole), (side + whole.width, right)):
        wide.paste(part, (at, 0))
    wide.resize((2048, 754), Image.LANCZOS).save(OUT / "frontal.webp", quality=86)


def page():
    """An open book of the Canon: the notes are the ones the choir sings."""
    w, h = 1024, 720
    paper = np.array([222, 209, 176], float) * (1 + dice.normal(0, 0.012, (h, w, 1)))
    gutter = 1 - 0.35 * np.exp(-np.abs(np.arange(w) - w / 2) / 26)
    im = Image.fromarray(np.clip(paper * gutter[None, :, None], 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    ink = (44, 34, 28)
    piece = json.loads((ROOT / "data/cathedral/choir_pieces.json").read_text())["pieces"]["canon"]
    font = ImageFont.truetype(str(ROOT / "art/fonts/serif.ttf"), 19)
    step = {0: 0, 2: 1, 4: 2, 5: 3, 6: 3, 7: 4, 9: 5, 11: 6}
    place = lambda midi: step[midi % 12] + 7 * (midi // 12 - 5)
    for line in range(4):
        x0, y0 = (46 if line < 2 else 548), 90 + (line % 2) * 300
        for staff, (parts, low) in enumerate(((("treble", "alto"), 2), (("tenor", "bass"), -10))):
            y = y0 + staff * 128
            for k in range(5):
                d.line([(x0, y + k * 11), (x0 + 430, y + k * 11)], fill=(120, 98, 78), width=1)
            for part, up in zip(parts, (1, -1)):
                for n in piece["parts"][part]["notes"]:
                    if line * 8 <= n[0] < line * 8 + 8:
                        x = x0 + 40 + (n[0] - line * 8) * 49
                        q = y + 44 - (place(n[2]) - low) * 5.5
                        d.ellipse((x - 7, q - 5, x + 7, q + 5), fill=ink)
                        d.line([(x + 6 * up, q), (x + 6 * up, q - 32 * up)], fill=ink, width=2)
            for bar in (1, 5):
                d.line([(x0 + 15 + bar * 49, y), (x0 + 15 + bar * 49, y + 44)], fill=ink, width=2)
        for beat, word in piece["syllables"]:
            if line * 8 <= beat < line * 8 + 8:
                d.text((x0 + 40 + (beat - line * 8) * 49, y0 + 87), word, fill=ink, font=font, anchor="mm")
        d.line([(x0, y0), (x0, y0 + 172)], fill=ink, width=2)
    d.text((w / 4, 40), "Tallis’s Canon", fill=(125, 29, 42), font=ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), 30), anchor="mm")
    d.arc((700, 610, 860, 660), 190, 350, fill=(60, 66, 130), width=3) # Somebody's pencil
    d.text((780, 672), "slower", fill=(60, 66, 130), font=ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 34), anchor="mm")
    im.save(OUT / "page.webp", quality=86)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for make in [globals()[name] for name in sys.argv[1:]] or [altarpiece, frontal, page]:
        make()
