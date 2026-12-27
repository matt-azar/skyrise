#!/usr/bin/env python3
"""Cuts the transept's six brasses from the plates of an old book, for the floor and for rubbing.

  python3 -I tools/cathedral/transept_brasses.py BOOK.zip

The book is J. G. and L. A. B. Waller, A Series of Monumental Brasses, from the Thirteenth to the Sixteenth Century (London,
1840 to 1864), in the public domain. Its scanned pages are at https://archive.org/details/gri_33125008701571, as
gri_33125008701571_jp2.zip. The Wallers printed the metal in yellow and the cuts in black, so both can be read from the color.
The pictures are not for looking at: red is the metal, and green what stands proud of the cuts and takes the wax.
"""
import io
import sys
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parents[2] / "art/pictures/cathedral_transept"
SIZE = (512, 1152)
# name: page, and the plate on the page as shares of its width and height: left, top, right, bottom
PLATES = {
    "trumpington": (38, .28, .135, .585, .785),
    "nelond": (82, .15, .06, .69, .895),
    "cobham": (146, .215, .14, .63, .835),
    "wensley": (70, .27, .16, .605, .80),
    "wyvill": (90, .14, .085, .71, .832),
    "corp": (78, .08, .11, .75, .842),
}


def cut(book, name):
    page, *box = PLATES[name]
    with book.open(next(n for n in book.namelist() if n.endswith(f"_{page:04d}.jp2"))) as file:
        image = Image.open(io.BytesIO(file.read())).convert("RGB")
    w, h = image.size
    image = image.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))
    a = np.asarray(image).astype(float)
    paper = np.percentile(a.reshape(-1, 3), 92, axis=0)
    a = a / paper
    light = a.mean(2)
    yellow = ndimage.gaussian_filter(a[..., 0] - a[..., 2], 1.2)
    dark = light < 0.60
    metal = ndimage.binary_opening(yellow > 0.13, iterations=1) | dark
    metal = ndimage.binary_closing(metal, iterations=2)
    # Pinholes in the metal are filled, and specks on the paper are dropped.
    names, count = ndimage.label(metal)
    sizes = ndimage.sum(metal, names, range(1, count + 1))
    shares = ndimage.mean(~dark, names, range(1, count + 1)) # Outlines of what was lost have no yellow in them.
    metal = np.isin(names, np.flatnonzero((sizes > (4000 if name in ("cobham", "corp") else 260)) & (shares > .3)) + 1)
    proud = metal & ~dark
    rows, columns = np.flatnonzero(metal.any(1)), np.flatnonzero(metal.any(0))
    metal, proud = (m[rows[0]:rows[-1] + 1, columns[0]:columns[-1] + 1] for m in (metal, proud))
    k = min((SIZE[0] - 36) / metal.shape[1], (SIZE[1] - 44) / metal.shape[0])
    whole = np.zeros((SIZE[1], SIZE[0], 3), "u1")
    small = (round(metal.shape[1] * k), round(metal.shape[0] * k))
    x, y = (SIZE[0] - small[0]) // 2, (SIZE[1] - small[1]) // 2
    for channel, mask in ((0, metal), (1, proud)):
        whole[y:y + small[1], x:x + small[0], channel] = np.asarray(Image.fromarray(mask.astype("u1") * 255).resize(small, Image.LANCZOS))
    # Six bits a channel are plenty and pack better.
    whole = (whole // 16 * 17).astype("u1")
    Image.fromarray(whole).save(OUT / f"brass_{name}.png", optimize=True)
    print(name, small, (OUT / f"brass_{name}.png").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    with zipfile.ZipFile(sys.argv[1]) as book:
        for name in PLATES:
            cut(book, name)
