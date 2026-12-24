#!/usr/bin/env python3
"""Fetches the pictures that hang by the bar and packs them in one sheet, art/textures/jazz_bar/pictures.jpg.

  python3 tools/jazz_club/bar_pictures.py

Six across. The top row hangs on an ordinary night: William P. Gottlieb's photographs of 52nd Street, in the public
domain since 2010. The row below is on the back of the same frames, for a raid: posters the WPA printed for libraries,
work of the United States government. Both come from the Library of Congress.
"""
import io
import subprocess
import time
from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps

OUT = Path(__file__).resolve().parents[2] / "art" / "textures" / "jazz_bar"
WIDE, TALL = 340, 494
PHOTO = "https://tile.loc.gov/image-services/iiif/public:music:musgottlieb-{}:0001/full/pct:14/0/default.jpg"
POSTER = "https://tile.loc.gov/storage-services/service/pnp/{}v.jpg"
PHOTOS = ["11241", "11271", "11411", "11341", "02771", "11321"]
POSTERS = ["cph/3f00000/3f05000/3f05100/3f05175", "ppmsca/31200/31267", "cph/3f00000/3f05000/3f05100/3f05186",
           "cph/3f00000/3f05000/3f05100/3f05199", "cph/3f00000/3f05000/3f05200/3f05223", "cph/3f00000/3f05000/3f05500/3f05555"]


def fetch(address):
    for wait in (0, 20, 60):
        time.sleep(wait + 1)
        got = subprocess.run(["curl", "-s", "-f", "-m", "90", "-A", "skyrise-assets/1.0", address], capture_output=True)
        if got.returncode == 0:
            return Image.open(io.BytesIO(got.stdout)).convert("RGB")
    raise SystemExit("Could not fetch " + address)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (WIDE * 6, TALL * 2))
    for i, number in enumerate(PHOTOS):
        one = ImageOps.fit(ImageOps.crop(fetch(PHOTO.format(number)), 100 if number == "02771" else 26), (WIDE, TALL), Image.LANCZOS, centering=(0.5, 0.4))
        sheet.paste(ImageEnhance.Contrast(one).enhance(1.05), (i * WIDE, 0))
    for i, path in enumerate(POSTERS):
        one = fetch(POSTER.format(path))
        across, down = (1, 1) if "31267" in path else (0.045, 0.03) # Off the black edge of the film.
        if across < 1:
            one = one.crop((int(one.width * across), int(one.height * down), int(one.width * (1 - across)), int(one.height * (1 - down))))
        sheet.paste(one.resize((WIDE, TALL), Image.LANCZOS), (i * WIDE, TALL)) # Within a few hundredths of its shape.
    sheet.save(OUT / "pictures.jpg", quality=86)


main()
