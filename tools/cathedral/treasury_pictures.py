#!/usr/bin/env python3
"""Fetches the paintings, music leaves and book leaves of the treasury and the Chapel of the Resurrection.

  python3 tools/cathedral/treasury_pictures.py [NAME...]

Everything is CC0: the National Gallery of Art in Washington, the Art Institute of Chicago and the Cleveland
Museum of Art. The sizes for the frames are in tools/floors/cathedral_treasury.py. Afterwards run
tools/assets/compress.py art/pictures/cathedral_treasury once Godot has imported them.
"""
import io
import json
import sys
import urllib.request
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/pictures/cathedral_treasury"
# Name: where from, longest side in dots, part to keep as shares of the picture (left, top, right, bottom)
WHOLE = (0, 0, 1, 1)
PICTURES = {
    "resurrection": ("nga:f1218b9a-8b6d-4936-9fd9-3066f1951443", 1400, WHOLE),
    "disciples": ("aic:46ff0699-8905-a7d7-92f3-5210c2cc5e51", 1000, WHOLE),
    "magdalene": ("aic:6a125563-8405-85c1-42a7-8a6818a442d0", 843, (.052, .062, .949, .935)),
    "emmaus": ("cma:1931.245", 1200, WHOLE),
    "galilee": ("nga:5ff9987b-cec6-41ec-bc6f-8732e0c6ca68", 1300, WHOLE),
    "easter_introit": ("cma:1954.145.a", 900, (.02, .015, .975, .985)),
    "easter_marys": ("cma:1955.78", 900, WHOLE),
    "embroidery": ("cma:1929.904", 900, (.028, .035, .97, .97)),
    "psalter_choir": ("cma:2011.70", 900, WHOLE),
    "hours_nativity": ("cma:2001.75", 760, (.02, .012, .955, .99)),
    "hours_visitation": ("cma:1953.366.1", 760, (.035, .025, .96, .975)),
    "bible_paul": ("cma:2011.53", 760, (.03, .025, .97, .985)),
}


def get(url: str) -> bytes:
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=180).read()


def fetch(source: str) -> Image.Image:
    museum, key = source.split(":", 1)
    if museum == "nga":
        data = get(f"https://api.nga.gov/iiif/{key}/full/!2000,2000/0/default.jpg")
    elif museum == "aic":
        data = get(f"https://www.artic.edu/iiif/2/{key}/full/1686,/0/default.jpg")
    else:
        about = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{key}"))["data"]
        assert about["share_license_status"] == "CC0", key
        data = get(about["images"]["print"]["url"])
    return Image.open(io.BytesIO(data)).convert("RGB")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (source, longest, keep) in PICTURES.items():
        if len(sys.argv) > 1 and name not in sys.argv[1:]:
            continue
        picture = fetch(source)
        w, h = picture.size
        picture = picture.crop((round(w * keep[0]), round(h * keep[1]), round(w * keep[2]), round(h * keep[3])))
        picture.thumbnail((longest, longest), Image.LANCZOS)
        picture.save(OUT / f"{name}.jpg", quality=82, optimize=True)
        print(name, picture.size, (OUT / f"{name}.jpg").stat().st_size // 1024, "KB")
