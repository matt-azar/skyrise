#!/usr/bin/env python3
"""Fetches the framed pictures of the song school, the library and the high passages.

  python3 -I tools/cathedral/school_pictures.py

They are prints and paintings from the Cleveland Museum of Art and the National Gallery of Art, all CC0. Each is
checked at its source, trimmed and written to art/pictures/cathedral_school_prints/, with its label in
data/cathedral/school_pictures.json. Needs Pillow and numpy.
"""
import csv
import io
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_school_prints"
LONG = 900
# id: museum number, label, what is said of it
PRINTS = {
    "antwerp": ("1965.67", "Antwerp Cathedral. Wenceslaus Hollar, 1649."),
    "salisbury": ("2014.226", "Salisbury Cathedral. David Lucas, after John Constable."),
    "paris": ("1954.895", "Notre-Dame de Paris, from the east. Charles Meryon, 1854."),
    "reims": ("1942.746", "Reims Cathedral. Auguste Lepère, 1911."),
    "vienna": ("1998.8", "Saint Stephen's Cathedral, Vienna. Karl Friedrich Schinkel."),
    "wells": ("2014.268", "Wells Cathedral. Herbert Gordon Warlow."),
    "canterbury": ("2014.266", "Canterbury Cathedral. Herbert Gordon Warlow."),
    "lincoln": ("1958.153", "Lincoln Cathedral. Herbert Gordon Warlow."),
    "jerome": ("1972.29", "Saint Jerome in His Study. Albrecht Dürer, 1514."),
    "gradual": ("1928.652", "Mary as Queen of Heaven, in the first letter of a chant. A leaf from a gradual, about 1425."),
    "nativity": ("1958.320", "The Nativity. Gerard David, about 1485."),
    "david": ("1923.774", "David Playing the Harp before Saul. Lucas van Leyden, about 1508."),
}
# id: picture's id at the National Gallery of Art, object's id, museum number, title and date, painter, label
PAINTINGS = {
    "cecilia": ("d8d0df0b-2006-41f0-b111-b3981ac66be5", "46172-saint-cecilia-and-angel", "1961.9.73", "Saint Cecilia and an Angel, c. 1617/1618 and c. 1621/1627", "Orazio Gentileschi and Giovanni Lanfranco", "Saint Cecilia, the patron saint of church music, with an angel. Orazio Gentileschi and Giovanni Lanfranco, about 1620."),
    "rome": ("f71f90d6-c2ce-49d8-b95a-153d3ce250cc", "50884-interior-saint-peters-rome", "1968.13.2", "Interior of Saint Peter's, Rome, c. 1754", "Giovanni Paolo Panini", "The inside of Saint Peter's Basilica, Rome. Giovanni Paolo Panini, about 1754."),
    "neeffs": ("8781a9cd-14ad-4647-9c76-497c5a84ecfb", "46053-antwerp-cathedral", "1960.6.29", "Antwerp Cathedral, c. 1650/1655", "Peeter Neeffs the Elder", "The inside of Antwerp Cathedral. Peeter Neeffs the Elder, about 1650."),
}


def read(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()


def trim(im):
    """Cuts away the sheet's margins, down to where the picture itself is."""
    small = im.convert("L")
    small.thumbnail((500, 500))
    a = np.asarray(small, float)
    edge = np.median(np.concatenate([a[:6].ravel(), a[-6:].ravel(), a[:, :6].ravel(), a[:, -6:].ravel()]))
    ink = np.abs(a - edge) > 26
    rows, columns = np.where(ink.mean(1) > 0.25)[0], np.where(ink.mean(0) > 0.25)[0]
    if len(rows) < 120 or len(columns) < 120:
        return im
    k = im.width / small.width
    return im.crop((int(columns[0] * k), int(rows[0] * k), int((columns[-1] + 1) * k), int((rows[-1] + 1) * k)))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    labels, rows = {}, []
    def keep(id, im, label):
        im.thumbnail((LONG, LONG), Image.LANCZOS)
        im.save(OUT / f"{id}.jpg", quality=76)
        labels[id] = {"about": label, "ratio": round(im.width / im.height, 4)}
    for id, (number, label) in PRINTS.items():
        data = json.loads(read(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
        assert data["share_license_status"] == "CC0", number
        keep(id, trim(Image.open(io.BytesIO(read(data["images"]["print"]["url"]))).convert("RGB")), label)
        makers = "; ".join(q["description"] for q in data["creators"][:1])
        print(id, data["title"], data["creation_date"], makers)
        rows.append([f"art/pictures/cathedral_school_prints/{id}.jpg", f"{data['title']}, {data['creation_date']}", data["url"], f"{makers}, Cleveland Museum of Art", "CC0"])
    for id, (uuid, page, number, title, painter, label) in PAINTINGS.items():
        keep(id, Image.open(io.BytesIO(read(f"https://api.nga.gov/iiif/{uuid}/full/!1200,1200/0/default.jpg"))).convert("RGB"), label)
        rows.append([f"art/pictures/cathedral_school_prints/{id}.jpg", title, f"https://www.nga.gov/artworks/{page}", f"{painter}, National Gallery of Art {number}", "CC0"])
    (ROOT / "data/cathedral/school_pictures.json").write_text(json.dumps(labels, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows(rows)
    print(out.getvalue())


main()
