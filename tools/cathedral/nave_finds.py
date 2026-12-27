#!/usr/bin/env python3
"""Packs scanned sculpture into two light model files for the cathedral's nave.

  python3 tools/cathedral/nave_finds.py [KIT ...] [--look FILE]

`cathedral_nave_marble` holds the Virgin and Child and the Pieta, in white marble, and `cathedral_nave_painted` the
painted ones in their own colors: Saint Anne, Saint Veronica and a clay Nativity from Estremoz in Portugal. All are CC0
scans, found by tools/assets/find_model.py. roof_finds.py does the work. Rows for docs/assets.csv are printed.
"""
import csv
import sys
from multiprocessing import Pool
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/rome"), str(ROOT / "tools/cathedral")]
import finds
import roof_finds

finds.SIDE = 1024
MARBLE = (0.69, 0.66, 0.60)
KITS = { # name: (id in Objaverse, longest side in meters, triangles, more)
    "cathedral_nave_marble": (2, MARBLE, {
        "madonna": ("ff801815f0b2497ab0ca475a2ba273cc", 1.45, 5000, {}),
        "pieta": ("1e3b55b9180a4cc0873978c4a45f7e33", 1.35, 5000, {}),
    }),
    "cathedral_nave_painted": (2, None, {
        "nativity": ("52d0a8d7107f45dd998749d344a2ddeb", 1.15, 8000, {}),
        "anne": ("09420c027ba24b9084de7631a39941f8", 1.4, 3500, {}),
        "veronica": ("404e75841ed3456aacae757a9fcd085e", 1.4, 3500, {}),
    }),
}

if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = args.pop(args.index("--look") + 1) if "--look" in args else None
    every, rows = roof_finds.known(), []
    for kit in [a for a in args if a != "--look"] or KITS:
        across, paint, things = KITS[kit]
        jobs = []
        for name, (key, size, count, more) in things.items():
            m = roof_finds.about(key, every)
            jobs.append((paint, name, m["path"].removeprefix("glbs/").removesuffix(".glb"), size, count, more))
            rows.append([f"art/models/{kit}/#{name}", m["name"], "https://sketchfab.com/3d-models/" + m["id"][3:], m["author"], "CC0"])
        with Pool(2) as pool:
            made = pool.map(roof_finds.make, jobs, chunksize=1)
        finds.write(kit, across, made)
        if sheet:
            roof_finds.look(made, sheet.replace(".jpg", f"_{kit.split('_')[-1]}.jpg"))
    csv.writer(sys.stdout, lineterminator="\n").writerows(rows)
