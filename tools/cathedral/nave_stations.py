#!/usr/bin/env python3
"""Fetches the cathedral's fourteen Stations of the Cross and writes what stands under each.

  python3 tools/cathedral/nave_stations.py [FOLDER]

The pictures are Giovanni Domenico Tiepolo's etchings Via Crucis, Venice 1749, from the Rijksmuseum (public domain),
cut to the picture without its margins and Italian verses. FOLDER keeps the downloads. It writes
art/pictures/cathedral_nave_stations/<number>.jpg and data/cathedral/nave_stations.json, whose verses are taken
word for word from data/cathedral/bible.json.gz. Run tools/assets/compress.py on the pictures afterward.
"""
import gzip
import io
import json
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FOLDER = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".cache/skyrise-tools/stations"
SIZE = (720, 840)
# The picture at iiif.micr.io, its number in the museum, the title, and the verse with where it starts and ends.
STATIONS = [
    ("nTpNU", 500, "Jesus is condemned to death", "Mark 15:15", "And so Pilate", "to be crucified."),
    ("VfnfR", 501, "Jesus takes up his cross", "John 19:17", "And he bearing", "Golgotha:"),
    ("kxBEO", 502, "Jesus falls the first time", "Isaiah 53:4", "Surely he hath", "our sorrows:"),
    ("agPKg", 503, "Jesus meets his mother", "Luke 2:35", "Yea, a sword", "own soul also"),
    ("DXWbw", 504, "Simon of Cyrene helps to carry the cross", "Luke 23:26", "they laid hold", "after Jesus."),
    ("zzSMk", 505, "Veronica wipes the face of Jesus", "Isaiah 53:3", "He is despised", "acquainted with grief:"),
    ("wovKx", 506, "Jesus falls the second time", "Isaiah 53:5", "But he was wounded", "for our iniquities:"),
    ("BkQRw", 507, "Jesus speaks to the women of Jerusalem", "Luke 23:28", "Daughters of Jerusalem", "for your children."),
    ("OArrZ", 508, "Jesus falls the third time", "Isaiah 53:7", "He was oppressed", "opened not his mouth:"),
    ("SuGVe", 509, "Jesus is stripped of his garments", "Matthew 27:35", "And they crucified", "casting lots:"),
    ("cQLBM", 510, "Jesus is nailed to the cross", "Luke 23:33", "And when they", "crucified him,"),
    ("qXnrv", 511, "Jesus dies on the cross", "Luke 23:46", "And when Jesus", "gave up the ghost."),
    ("wnAVv", 512, "Jesus is taken down from the cross", "John 19:38", "Pilate gave him", "body of Jesus."),
    ("WbQhm", 513, "Jesus is laid in the tomb", "Luke 23:53", "And he took it down", "was laid."),
]


def etching(code):
    kept = FOLDER / f"{code}.jpg"
    if not kept.exists():
        FOLDER.mkdir(parents=True, exist_ok=True)
        kept.write_bytes(urllib.request.urlopen(urllib.request.Request(f"https://iiif.micr.io/{code}/full/!1800,1800/0/default.jpg", headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read())
    return Image.open(kept).convert("L")


def cropped(picture, lowest=.93):
    """Only the scene: the lines below it are centered, so the outer strips show where the scene ends."""
    a = np.asarray(picture).astype(float)
    h, w = a.shape
    strips = np.minimum(a[:, int(.06 * w):int(.14 * w)].mean(1), a[:, int(.86 * w):int(.94 * w)].mean(1))
    rows = np.where(strips < 205)[0]
    bottom = rows[rows < lowest * h].max()
    inside = a[int(.45 * h):int(.75 * h)]
    columns = np.where(inside.mean(0) < 215)[0]
    left, right = columns.min(), columns.max()
    top = np.where(a[:, int(.1 * w):int(.9 * w)].mean(1) < 236)[0].min()
    edge = int(.012 * w)
    left, right, top, bottom = left + edge, right - edge, top + edge, bottom - edge
    high = min(bottom - top, (right - left) * SIZE[1] / SIZE[0])
    wide = high * SIZE[0] / SIZE[1]
    middle = (left + right) / 2
    return picture.crop((round(middle - wide / 2), round(bottom - high), round(middle + wide / 2), bottom)).resize(SIZE, Image.LANCZOS)


def toned(picture):
    """Black ink on warm rag paper."""
    x = np.asarray(picture).astype(float)[..., None] / 255
    ink, paper = np.array([0.10, 0.085, 0.075]), np.array([0.90, 0.845, 0.725])
    x = np.clip((x - .12) / .80, 0, 1)
    return Image.fromarray(((ink + (paper - ink) * x) * 255).astype(np.uint8))


def verse(chapters, where, start, end):
    """The words of a verse from `start` to `end`, without the marks for italics and paragraphs."""
    chapter, number = where.split(":")
    line = next(q for q in chapters[chapter] if q.startswith(number + " "))
    text = line[len(number) + 1:].replace("_", "").replace("¶", "").strip()
    a = text.index(start)
    return text[a:text.index(end, a) + len(end)]


if __name__ == "__main__":
    out = ROOT / "art/pictures/cathedral_nave_stations"
    out.mkdir(parents=True, exist_ok=True)
    for n, (code, *_) in enumerate(STATIONS):
        toned(cropped(etching(code), .77 if n == 12 else .93)).save(out / f"{n + 1:02}.jpg", quality=74, optimize=True)
    chapters = {c["title"]: c["paragraphs"] for c in json.loads(gzip.open(ROOT / "data/cathedral/bible.json.gz").read())["chapters"]}
    made = [{"title": title, "verse": verse(chapters, where, start, end).rstrip(":,"), "from": where} for _, _, title, where, start, end in STATIONS]
    (ROOT / "data/cathedral/nave_stations.json").write_text(json.dumps({"stations": made}, indent=1, ensure_ascii=False) + "\n")
    for n, (_, number, title, *_) in enumerate(STATIONS):
        print(f"art/pictures/cathedral_nave_stations/{n + 1:02}.jpg,\"Via Crucis, station {n + 1}: {title}, etching, 1749\",https://www.rijksmuseum.nl/en/collection/RP-P-1950-{number},Giovanni Domenico Tiepolo,Public domain")
