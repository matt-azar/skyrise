#!/usr/bin/env python3
"""Fetches the suit room's photographs from NASA into art/textures/moon_suits/. All are public domain.

  tools/assets/moon_suits_photos.py     Needs Pillow. Then run compress.py on the folder.
"""
import io
import json
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageOps

OUT = Path(__file__).resolve().parents[2] / "art/textures/moon_suits"
# Name: NASA's id and the part to keep (left, top, right, bottom)
PHOTOS = {
    "walk_1964": ("LRC-1964-B701_P-01367", (0.16, 0.12, 0.92, 0.88)),
    "walk_1965": ("LRC-1965-B701_P-06577", (0.0, 0.0, 0.94, 0.94)),
    "ranger_1964": ("PIA02975", (0.03, 0.02, 0.90, 0.90)),
}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetcher/1.0"}), timeout=60).read()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (id_, part) in PHOTOS.items():
        links = [q["href"] for q in json.loads(get("https://images-api.nasa.gov/asset/" + id_))["collection"]["items"]]
        link = next(q for size in ("~large.jpg", "~medium.jpg", "~orig.jpg") for q in links if q.endswith(size))
        picture = Image.open(io.BytesIO(get(urllib.parse.quote(link.replace("http:", "https:"), safe=":/~")))).convert("L").convert("RGB") # Only the Earth is blue here.
        w, h = picture.size
        picture = ImageOps.autocontrast(picture.crop((int(part[0] * w), int(part[1] * h), int(part[2] * w), int(part[3] * h))), cutoff=0.5)
        picture.thumbnail((768, 768))
        picture.save(OUT / f"{name}.jpg", quality=86)
        print(name, picture.size)


main()
