#!/usr/bin/env python3
"""Prepares the Reading Room's painted sky, two paintings and newspapers from the originals.

  python3 -I tools/assets/lib_hall_pictures.py FOLDER_OF_ORIGINALS

What each file is and where it comes from is in docs/assets.csv.
"""
import sys
from pathlib import Path
from PIL import Image, ImageOps

Image.MAX_IMAGE_PIXELS = None
SOURCE, OUT = Path(sys.argv[1]), Path(__file__).resolve().parents[2] / "art/grand_library/hall"
# Newspapers: the original, and how much of each edge to cut away (left, top, right, bottom).
PAPERS = {}


def sky():
    """The foot of Tiepolo's painting with Apollo over it, as wide as the ceiling's panel."""
    picture = Image.open(SOURCE / "tiepolo.jpg").convert("RGB")
    w, h = picture.size
    left, right, bottom = int(w * 0.047), int(w * 0.957), int(h * 0.965)
    wide = right - left
    picture.crop((left, bottom - int(wide / 1.2407), right, bottom)).resize((2048, 1650), Image.LANCZOS).save(OUT / "sky.jpg", quality=84, optimize=True)


def painting(name, box=None):
    path = SOURCE / f"{name}.jpg"
    if path.exists():
        picture = Image.open(path).convert("RGB")
        if box:
            w, h = picture.size
            picture = picture.crop((int(w * box[0]), int(h * box[1]), int(w * box[2]), int(h * box[3])))
        picture.thumbnail((1200, 1200), Image.LANCZOS)
        picture.save(OUT / f"{name}.jpg", quality=86, optimize=True)


def paper(id, file, cut):
    page = Image.open(SOURCE / file).convert("L")
    w, h = page.size
    page = page.crop((int(w * cut[0]), int(h * cut[1]), int(w * (1 - cut[2])), int(h * (1 - cut[3]))))
    if page.height > 3000:
        page = page.resize((round(page.width * 3000 / page.height), 3000), Image.LANCZOS)
    page = ImageOps.autocontrast(page, cutoff=(1, 2))
    aged = ImageOps.colorize(page, "#231c16", "#e6dabb", mid="#8f8266")
    aged.save(OUT / "papers" / f"{id}.webp", quality=52, method=6)
    small = aged.crop((0, 0, aged.width, int(aged.width * 1.36 * 0.72))) # Folded over the stick
    small.thumbnail((420, 420), Image.LANCZOS)
    small.save(OUT / "papers" / f"{id}_small.webp", quality=75, method=6)


(OUT / "papers").mkdir(parents=True, exist_ok=True)
sky()
painting("reader")
painting("librarian")
for id, (file, cut) in PAPERS.items():
    paper(id, file, cut)
