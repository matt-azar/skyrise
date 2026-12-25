#!/usr/bin/env python3
"""Fetches the real vintage posters on the casino's walls from the Library of Congress, which knows
of no restrictions on any of them, into art/textures/casino_posters/. Needs Pillow.

  tools/casino/posters.py && python3 tools/assets/compress.py art/textures/casino_posters

Each entry: item at loc.gov, picture path at tile.loc.gov, title, year, and the part of the scan to keep
(left, top, right, bottom, as shares).
"""
import csv
import io
import sys
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino_posters"
ALL = (0, 0, 1, 1)
VAR, CPH, MS = "storage-services/{}/pnp/var/", "storage-services/service/pnp/cph/", "storage-services/service/pnp/ppmsca/"
POSTERS = {
    "high_rollers_1": ("2014635643", CPH + "3g00000/3g01000/3g01700/3g01706v.jpg", "The High Rollers Extravaganza Co.", 1899, (0.118, 0.045, 0.897, 0.965)),
    "high_rollers_2": ("2014635642", CPH + "3g00000/3g01000/3g01700/3g01707v.jpg", "The High Rollers Extravaganza Co.", 1899, (0.07, 0.045, 0.925, 0.965)),
    "high_rollers_3": ("2014635645", CPH + "3g00000/3g01000/3g01700/3g01714v.jpg", "The High Rollers Extravaganza Co.", 1900, (0.06, 0.115, 0.963, 0.88)),
    "high_rollers_4": ("2014635647", VAR.format("master") + "0300/0302/0302r.jpg", "The High Rollers Extravaganza Co.", 1899, (0.02, 0.01, 0.98, 0.99)),
    "hurly_burly": ("2014635696", VAR.format("service") + "0300/0350/0350r.jpg", "Hurly-Burly Extravaganza and Refined Vaudeville", 1899, ALL),
    "may_howard": ("2014635655", CPH + "3g00000/3g08000/3g08200/3g08224v.jpg", "May Howard Extravaganza", 1898, (0.12, 0.185, 0.91, 0.84)),
    "kellar_1": ("2014635608", CPH + "3g00000/3g08000/3g08000/3g08000v.jpg", "Kellar", 1894, (0.15, 0.1, 0.85, 0.865)),
    "kellar_2": ("2014636918", CPH + "3g10000/3g13000/3g13400/3g13485v.jpg", "Kellar", 1899, (0.195, 0.11, 0.765, 0.83)),
    "kellar_3": ("2014636919", CPH + "3g10000/3g12000/3g12700/3g12751v.jpg", "Kellar", 1900, (0.17, 0.09, 0.835, 0.905)),
    "thurston_1": ("2014636956", CPH + "3g10000/3g12000/3g12700/3g12758v.jpg", "Thurston the Great Magician", 1914, (0.175, 0.16, 0.825, 0.845)),
    "thurston_3": ("2014636957", CPH + "3g10000/3g13000/3g13400/3g13473v.jpg", "Thurston, Master Magician", 1898, (0.31, 0.09, 0.61, 0.885)),
    "zan_zig": ("2014636961", VAR.format("master") + "1600/1679/1679r.jpg", "Zan Zig", 1899, (0.075, 0.055, 0.92, 0.9)),
    "sandow": ("2014635569", CPH + "3g00000/3g06000/3g06000/3g06075v.jpg", "The Sandow Trocadero Vaudevilles", 1894, (0.17, 0.135, 0.84, 0.86)),
    "wallenda": ("2019635331", MS + "55100/55112v.jpg", "Troupe Wallenda", 1905, (0.08, 0.05, 0.95, 0.95)),
    "sporting_life": ("2014637205", VAR.format("master") + "2000/2029/2029r.jpg", "Sporting Life", 1898, (0.01, 0.015, 0.99, 0.975)),
    "grand_canyon": ("2007676131", MS + "13300/13397v.jpg", "Grand Canyon National Park", 1938, (0.02, 0.015, 0.98, 0.985)),
    "zion": ("2007676134", MS + "13400/13400v.jpg", "Zion National Park", 1939, (0.02, 0.015, 0.98, 0.985)),
    "see_america": ("96503136", "storage-services/service/pnp/ds/08200/08249v.jpg", "See America. Welcome to Montana", 1936, (0.012, 0.012, 0.988, 0.98)),
    "swim_health": ("98518824", MS + "57400/57441v.jpg", "Swim for Health", 1940, (0.015, 0.012, 0.985, 0.985)),
    "learn_swim": ("98516763", MS + "41900/41975v.jpg", "Learn to Swim Campaign", 1936, (0.015, 0.012, 0.985, 0.988)),
    "vaudeville": ("98516896", CPH + "3f00000/3f05000/3f05400/3f05470v.jpg", "10 Acts All Star Vaudeville", 1938, (0.08, 0.075, 0.93, 0.935)),
    "varieties": ("98516887", CPH + "3f00000/3f05000/3f05400/3f05464v.jpg", "Federal Varieties", 1937, (0.1, 0.05, 0.935, 0.9)),
    "sing_supper": ("98516611", MS + "31100/31186v.jpg", "Sing for Your Supper", 1936, (0.015, 0.012, 0.985, 0.985)),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    table = ROOT / "docs/assets.csv"
    listed = table.read_text(encoding="utf-8")
    with table.open("a", newline="", encoding="utf-8") as file:
        rows = csv.writer(file, lineterminator="\n")
        for name, (item, path, title, year, part) in POSTERS.items():
            out = OUT / f"{name}.jpg"
            if not out.exists() or name in sys.argv[1:]:
                asked = urllib.request.Request(f"https://tile.loc.gov/{path}", headers={"User-Agent": "asset-fetcher/1.0"})
                with urllib.request.urlopen(asked, timeout=60) as answer:
                    scan = Image.open(io.BytesIO(answer.read())).convert("RGB")
                w, h = scan.size
                scan = scan.crop((round(part[0] * w), round(part[1] * h), round(part[2] * w), round(part[3] * h)))
                scale = min(1, 1024 / max(scan.size))
                scan.resize([round(side * scale / 4) * 4 for side in scan.size], Image.LANCZOS).save(out, quality=88)
            if f"casino_posters/{name}.jpg" not in listed:
                rows.writerow([f"art/textures/casino_posters/{name}.jpg", f"{title}, poster, {year}", f"https://www.loc.gov/item/{item}/", "Library of Congress", "Public domain (no known restrictions)"])


if __name__ == "__main__":
    main()
