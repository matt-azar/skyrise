#!/usr/bin/env python3
"""Fetches the bookplates on the Lanthorn Library's notice board: tools/assets/lib_desk.py

They are real ones, CC0, from the Cleveland Museum of Art's open access collection. Writes
art/grand_library/desk/*.webp, data/grand_library/desk_prints.json (size, place on the wall and
caption) and their lines in docs/assets.csv. Then run tools/assets/compress.py on the folder.
Needs Pillow and numpy.
"""
import io
import json
import time
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/grand_library/desk"
API = "https://openaccess-api.clevelandart.org/api/artworks/%d"
PLATES = { # What the museum calls it, and what to say when it is looked at
    "eisendrath": (100990, "Bookplate of Joseph and Rose Eisendrath, before 1920. She has stopped at a good part."),
    "hinkley": (101009, "Bookplate of Charles W. Hinkley. A fire, a shelf, and nobody in the chair."),
    "hermits": (101008, "Bookplate of The Hermits, after 1904. A club, which is odd for hermits."),
    "truesdell": (101077, "Bookplate of Amy Ivers Truesdell, 1901."),
    "deane": (100986, "Bookplate of Ruthven Deane, 1901. He kept birds and books, and mostly books about birds."),
    "anderle": (100969, "Bookplate of Anna Anderle, by Alfred Roller, Vienna. She has put the house in, so that a book can find it."),
    "gillette": (100998, "Bookplate of Lucia Sill Gillette, before 1920."),
    "brooks": (100977, "Bookplate of Arthur DeWitt Brooks, before 1920. In full sail for the shelf."),
    "davidson": (100983, "Bookplate of Alice Reed Davidson, before 1920."),
    "marvin": (101032, "Bookplate of Dwight Edwards Marvin, before 1920."),
}
COLUMNS, X, STEP, ROWS, WIDE, TALL = 5, -4.03, .224, (2.58, 2.16), .2, .33


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=60) as reply:
        return reply.read()


def trimmed(im):
    """Cuts away the gray board the plate was photographed on."""
    a = np.asarray(im, float)
    back = np.median(np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3)]), axis=0)
    paper = np.abs(a - back).max(2) > 14
    rows, cols = np.where(paper.mean(1) > .5)[0], np.where(paper.mean(0) > .5)[0]
    if len(rows) < 50 or len(cols) < 50: return im
    return im.crop((cols[0] + 5, rows[0] + 5, cols[-1] - 5, rows[-1] - 5))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    prints, lines = {}, []
    for n, (id, (number, caption)) in enumerate(PLATES.items()):
        about = json.loads(get(API % number))["data"]
        assert about["share_license_status"] == "CC0", id
        im = trimmed(Image.open(io.BytesIO(get(about["images"]["web"]["url"]))).convert("RGB"))
        im.save(OUT / f"{id}.webp", quality=88)
        w = min(WIDE, TALL * im.width / im.height); h = w * im.height / im.width
        prints[id] = {"what": "bookplate", "size": [round(w, 4), round(h, 4)], "at": [round(X + n % COLUMNS * STEP + (.006 if n % 3 else -.006), 4), round(ROWS[n // COLUMNS] + (.012 if n % 2 else -.01), 4), 1.4372], "caption": caption}
        who = about["creators"][0]["description"] if about["creators"] else "Unknown"
        lines.append(f'art/grand_library/desk/{id}.webp,"{about["title"]}, {about["creation_date"]} (tools/assets/lib_desk.py)",{about["url"]},"{who}",CC0')
        time.sleep(.5)
    (ROOT / "data/grand_library/desk_prints.json").write_text(json.dumps(prints, ensure_ascii=False, indent=1) + "\n")
    path = ROOT / "docs/assets.csv"
    text = path.read_text()
    path.write_text(text + "".join(l + "\n" for l in lines if l.split(",")[0] not in text))


if __name__ == "__main__":
    main()
