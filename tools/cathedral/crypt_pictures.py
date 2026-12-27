#!/usr/bin/env python3
"""Fetches the paintings, prints and altar frontal in the crypt. All are CC0, from the National Gallery of Art
and the Cleveland Museum of Art. docs/assets.csv has their makers.

  python3 -I tools/cathedral/crypt_pictures.py FOLDER      FOLDER holds the downloads, outside the repository
"""
import sys
import urllib.request
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/pictures/cathedral_crypt"
NGA = "https://api.nga.gov/iiif/%s/full/!2000,2000/0/default.jpg"
# Name: address, the longer side in dots, and what to keep as shares of the picture: left, top, right, bottom
PICTURES = {
    "baptism": (NGA % "66fecc33-883c-4cee-b7d3-0633dd17dfd6", 1500, None),
    "calling": (NGA % "8c36f19a-c3c2-450f-b6b7-5217d1eafc82", 1100, None),
    "draught": (NGA % "f090d0ad-5d3d-4faf-a63c-8fddd765fb23", 1300, None),
    "keys": (NGA % "51580cd6-2eae-49ac-9e16-156f3f6145fb", 1300, None),
    "prison": (NGA % "368f66a1-6efa-4047-ae32-2df290771255", 1200, None),
    "water": (NGA % "f1b41333-6cb6-4309-bd51-ff36fa65153e", 1000, None),
    "peter": (NGA % "ffb6ce80-99ab-479c-a515-48d55f2d7a31", 1300, None),
    "lazarus": (NGA % "07fbd725-cfa8-484b-b4ff-ca45d60dc2b2", 1300, None),
    "frontal": ("https://openaccess-cdn.clevelandart.org/1916.1447/1916.1447_print.jpg", 1400, (0.046, 0.03, 0.952, 0.952)),
}

if __name__ == "__main__":
    folder = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (address, side, keep) in PICTURES.items():
        raw = folder / f"{name}.jpg"
        if not raw.exists():
            raw.write_bytes(urllib.request.urlopen(urllib.request.Request(address, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read())
        picture = Image.open(raw).convert("RGB")
        w, h = picture.size
        if keep:
            picture = picture.crop((round(w * keep[0]), round(h * keep[1]), round(w * keep[2]), round(h * keep[3])))
        picture.thumbnail((side, side), Image.LANCZOS)
        picture.save(OUT / f"{name}.jpg", quality=82, optimize=True)
        print(name, picture.size, "shape", round(picture.size[0] / picture.size[1], 3), (OUT / f"{name}.jpg").stat().st_size // 1024, "KB")
