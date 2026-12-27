#!/usr/bin/env python3
"""Cuts the transept's paintings to size: python3 -I tools/cathedral/transept_pictures.py FOLDER

FOLDER holds the pictures as the museums give them, named as below. Where each comes from is in docs/assets.csv.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/pictures/cathedral_transept"
# name: longest side in the game, and what to leave off the left, top, right and bottom, as shares
PICTURES = {
    "gabriel": (760, 0, 0, 0, 0), "annunciate": (760, 0, 0, 0, 0), "nicholas": (1200, .02, .012, .02, .012), "anthony": (1200, .02, .012, .02, .012),
    "perugino_l": (900, .01, 0, .01, .004), "perugino_m": (1000, .004, .003, .004, .003), "perugino_r": (900, .01, 0, .01, .004), "egypt": (900, 0, 0, 0, 0), "family": (1000, 0, 0, 0, 0),
    "galilee": (1100, 0, 0, 0, 0), "calling": (800, 0, 0, 0, 0), "catch": (900, 0, 0, 0, 0), "water": (800, .022, .022, .022, .03), "keys": (900, .006, .004, .006, .004), "denial": (840, 0, 0, 0, 0),
    "sheep": (768, 0, 0, 0, 0), "prison": (840, 0, 0, 0, 0),
}
for name, (long, left, top, right, bottom) in PICTURES.items():
    path = Path(sys.argv[1]) / f"{name}.jpg"
    if not path.exists():
        print(name, "is missing")
        continue
    image = Image.open(path).convert("RGB")
    w, h = image.size
    image = image.crop((round(left * w), round(top * h), round(w - right * w), round(h - bottom * h)))
    image.thumbnail((long, long), Image.LANCZOS)
    a = np.asarray(image).astype(float)
    if name in ("perugino_l", "perugino_r"): # The panels are round at the top. The corners are gilded, as the frame is.
        h, w = a.shape[:2]
        y, x = np.mgrid[:h, :w]
        outside = np.clip(np.hypot(x - w / 2, np.minimum(y - w * .52, 0)) - w * .492, 0, 1)[..., None] * (y < w * .55)[..., None]
        a = a * (1 - outside) + np.array([150, 108, 46]) * outside
    if name in ("denial", "prison"): # Night pieces. A transept is darker than a museum.
        a = 255 * (a / 255) ** .72
    Image.fromarray(a.clip(0, 255).astype("u1")).save(OUT / f"{name}.jpg", quality=84, optimize=True)
    print(name, image.size, (OUT / f"{name}.jpg").stat().st_size // 1024, "KB")
