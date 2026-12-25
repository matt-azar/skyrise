#!/usr/bin/env python3
"""Fetches the leaves in the cathedral library's chained books, and the scribe's lettering.

  tools/cathedral/school_manuscripts.py

The leaves are from the Cleveland Museum of Art, whose open access pictures are CC0. Every one is
checked again here. Each is trimmed to its page and written to art/pictures/cathedral_school_leaves/.
Needs Pillow and numpy.
"""
import io
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_school_leaves"
FONT = "https://raw.githubusercontent.com/google/fonts/main/ofl/unifrakturmaguntia/"
HIGH = 1024
# By book: how wide a page is for its height, then its leaves
BOOKS = {
    "creatures": (0.80, ["2022.101.b", "2022.101.a", "1999.136.b", "1999.136.a", "2011.67.b", "2011.67.a"]),
    "hours": (0.68, ["2011.65.b", "2011.65.a", "2006.13.b", "2006.10", "2014.21.b", "2005.205"]),
    "chant": (0.68, ["2022.134.b", "2022.134.a", "1999.132.b", "1953.285.b", "2014.25.b", "1927.425.2.b"]),
    "oldest": (0.70, ["1933.446.b", "1933.446.a", "1924.429", "1952.88"]),
}


def read(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def trim(picture):
    """Cuts away the photographer's table, whose color is that of the corners."""
    small = picture.copy()
    small.thumbnail((400, 400))
    a = np.asarray(small, float)
    edge = np.median(np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3), a[:, :4].reshape(-1, 3), a[:, -4:].reshape(-1, 3)]), axis=0)
    page = np.abs(a - edge).max(axis=2) > 14
    rows, columns = np.where(page.mean(axis=1) > 0.55)[0], np.where(page.mean(axis=0) > 0.55)[0]
    if not len(rows) or not len(columns) or len(rows) < 200:
        return picture
    k, inset = picture.width / small.width, 3
    return picture.crop((int((columns[0] + inset) * k), int((rows[0] + inset) * k), int((columns[-1] - inset) * k), int((rows[-1] - inset) * k)))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    facts = {}
    for book, (wide, leaves) in BOOKS.items():
        for number, leaf in enumerate(leaves):
            data = json.loads(read(f"https://openaccess-api.clevelandart.org/api/artworks/{leaf}"))["data"]
            assert data["share_license_status"] == "CC0", leaf
            picture = trim(Image.open(io.BytesIO(read(data["images"]["print"]["url"]))).convert("RGB"))
            # A little of the margins goes, so that all the leaves of a book are one shape.
            w, h = picture.size
            if w / h > wide:
                cut = (w - h * wide) / 2
                picture = picture.crop((int(cut), 0, int(w - cut), h))
            else:
                cut = h - w / wide
                picture = picture.crop((0, int(cut * 0.4), w, int(h - cut * 0.6)))
            picture.resize((round(HIGH * wide), HIGH), Image.LANCZOS).save(OUT / f"{book}_{number}.jpg", quality=86)
            facts[f"{book}_{number}"] = {"from": f"{(data.get('culture') or [''])[0]}, {data['creation_date']}", "title": data["title"], "number": leaf, "url": data["url"]}
            print(book, number, w, h, data["title"])
    (ROOT / "data/cathedral/school_leaves.json").write_text(json.dumps(facts, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    (ROOT / "art/fonts/cathedral_school_black.ttf").write_bytes(read(FONT + "UnifrakturMaguntia-Book.ttf"))
    (ROOT / "art/fonts/licenses/cathedral_school_black.txt").write_bytes(read(FONT + "OFL.txt"))


main()
