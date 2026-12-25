#!/usr/bin/env python3
"""Fetches and trims the two old prints in the crypt's treasury. Both are CC0 from the Cleveland Museum of Art.

  python3 -I tools/cathedral/crypt_prints.py FOLDER      FOLDER holds the downloads, outside the repository
"""
import sys
import urllib.request
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures/cathedral_crypt_prints"
# Name, address, and what to keep, as shares of the picture: left, top, right, bottom
PRINTS = {
    "coast": ("https://openaccess-cdn.clevelandart.org/2022.249/2022.249_print.jpg", (0.145, 0.165, 0.865, 0.835)),
    "wind": ("https://openaccess-cdn.clevelandart.org/2024.151/2024.151_print.jpg", (0.025, 0.03, 0.972, 0.945)),
}

if __name__ == "__main__":
    folder = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (address, keep) in PRINTS.items():
        raw = folder / address.rsplit("/", 1)[1]
        if not raw.exists():
            raw.write_bytes(urllib.request.urlopen(urllib.request.Request(address, headers={"User-Agent": "asset-fetch/1.0"}), timeout=90).read())
        picture = Image.open(raw).convert("RGB")
        w, h = picture.size
        picture = picture.crop((round(w * keep[0]), round(h * keep[1]), round(w * keep[2]), round(h * keep[3])))
        picture.resize((1024, 1024), Image.LANCZOS).save(OUT / f"{name}.jpg", quality=88)
        print(name, "shape", round(picture.size[0] / picture.size[1], 3))
