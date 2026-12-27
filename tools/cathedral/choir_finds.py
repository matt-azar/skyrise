#!/usr/bin/env python3
"""Packs scanned sculpture for the cathedral's choir into two light model files.

  python3 tools/cathedral/choir_finds.py [KIT ...] [--look FILE]

`cathedral_choir_figures` is the great crucifix over the screen and the two apostles beside the altar, in their
own colors. `cathedral_choir_carvings` is what is carved under the sixteen seats: scans flattened to a relief,
as a carver would have done it, and given the color of oak. All are CC0 scans by museums and heritage groups,
found by tools/assets/find_model.py. roof_finds.py and tools/rome/finds.py do the work.
Rows for docs/assets.csv are printed, not written.
"""
import csv
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import roof_finds
from roof_finds import finds

OAK = (0.50, 0.335, 0.195)
POLY_HAVEN = {"bronze_whale_statue": "Tina", "carved_wooden_elephant": "Greg Zaal"}
WIDE, HIGH, DEEP = 0.30, 0.185, 0.062 # The room for a carving under its ledge
# name: (id in Objaverse or name, longest side in meters, triangles, more)
KITS = {
    "cathedral_choir_figures": (3, None, 1024, {
        "crucifix": ("d2404e52b2d144e18f0621903c98c06a", 2.5, 7000, {}),
        "peter": ("9e6b4da152f64fa1b4b0613a57318751", 1.5, 4600, {"turn": [0, -90, 0]}),
        "paul": ("2195c3c0b9a140628e938ddb146d00ca", 1.5, 4600, {}),
    }),
    "cathedral_choir_carvings": (4, OAK, 320, {
        "pelican": ("2dacd4859d1541a298b8e2ec0f227fbc", 1, 1700, {}),
        "dove": ("cc36e7c5445a4270b301f7ef938e671a", 1, 1500, {}),
        "raven": ("ec9c0ac738fd4495af334ea2092e8d89", 1, 1600, {}),
        "eagle": ("dd0552b1f93b441cbdd626a5b2abebbf", 1, 1700, {}),
        "lion": ("96becab79a604f3a97cbb0a70e55f9b1", 1, 1700, {}),
        "ox": ("6433df4aee6944b68769f8f407683205", 1, 1700, {}),
        "angel": ("090a6b6300d54fb688814c1c4ed04d75", 1, 1700, {}),
        "whale": ("ph:bronze_whale_statue", 1, 1700, {"turn": [0, 90, 0], "low": 0.30}),
        "fish": ("e1c73c6804604c19bb5de01a0d8cec62", 1, 1700, {}),
        "hart": ("41f0bbfbb0e34b9e853239a6d2d16716", 1, 1700, {"turn": [0, 90, 0]}),
        "elephant": ("ph:carved_wooden_elephant", 1, 1600, {}),
        "cherub": ("a4d8226a7bb24dffa1a8cabff861068a", 1, 1500, {"turn": [0, -40, 0], "low": 0.28}),
        "cherub_wings": ("9f856f8c2b06423d8d4f7313dbb856b1", 1, 1500, {}),
        "david": ("Sculpture “King David”?", 1, 1700, {"low": 0.72, "turn": [0, -65, 0]}),
        "leaves": ("Relief with a Floral Decoration, c. 1700", 1, 1700, {}),
        "baptist": ("7e47e2cff08f48ef95dd36bde2f1d812", 1, 1700, {}),
    }),
}


def flatten(made):
    """Fits a carving into its place: facing +Z, its back on z = 0 and its middle at the origin."""
    name, spots, normal, uv, faces, picture = made
    low, high = spots.min(0), spots.max(0)
    by = min(WIDE / (high - low)[0], HIGH / (high - low)[1])
    k = np.array([by, by, min(by, DEEP / (high - low)[2])])
    spots = (spots - [(low[0] + high[0]) / 2, (low[1] + high[1]) / 2, low[2]]) * k
    normal = np.nan_to_num(normal) / k + [0, 0, 1e-6]
    return name, spots, normal / np.linalg.norm(normal, axis=1, keepdims=True), uv, faces, picture


if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = args.pop(args.index("--look") + 1) if "--look" in args else ""
    every, rows = roof_finds.known(), []
    for kit in [a for a in args if a != "--look"] or KITS:
        across, paint, side, things = KITS[kit]
        finds.SIDE = side
        jobs = []
        for name, (key, size, count, more) in things.items():
            if key.startswith("ph:"):
                jobs.append((paint, name, key, size, count, more))
                rows.append([f"art/models/{kit}/#{name}", key[3:], "https://polyhaven.com/a/" + key[3:], POLY_HAVEN[key[3:]], "CC0"])
                continue
            m = roof_finds.about(key, every)
            jobs.append((paint, name, m["path"].removeprefix("glbs/").removesuffix(".glb"), size, count, more))
            rows.append([f"art/models/{kit}/#{name}", m["name"], "https://sketchfab.com/3d-models/" + m["id"][3:], m["author"], "CC0"])
        with Pool(2) as pool:
            made = pool.map(roof_finds.make, jobs, chunksize=1)
        if paint is not None:
            made = [flatten(q) for q in made]
        finds.write(kit, across, made)
        if sheet:
            roof_finds.look(made, sheet.replace(".jpg", f"_{kit.split('_')[-1]}.jpg"))
    csv.writer(sys.stdout, lineterminator="\n").writerows(rows)
