#!/usr/bin/env python3
"""Fetches the bindery's pictures from old books on Project Gutenberg, all published before 1931, and prepares them:

  tools/assets/lib_bindery.py [FOLDER OF DOWNLOADS]

ornaments/<id>.webp   printers' devices and wood engravings as black ink on nothing, to print with
marble_<id>.webp      marbled papers, samples bound into Halfer's handbook of 1893
print_<id>.webp       pictures for the walls
Then run tools/assets/compress.py art/grand_library/bindery
"""
import re
import sys
import time
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/grand_library/bindery"
RAW = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/lib_bindery")
MARKS, MARBLING, FOUNDRIES, DECORATION, BOOK, INVENTION, TYPOGRAPHY, PRINTER, BEWICK = 25663, 41241, 54365, 40250, 44890, 51034, 54476, 56817, 60075
ORNAMENTS = { # id: (book, picture, what it is, who made it)
    "anchor": (MARKS, "pic220", "Device of Aldus Manutius, Venice, 1502", "Aldus Manutius"), "olive": (MARKS, "pic120", "Device of Robert Estienne, Paris, 16th century", "Robert Estienne"),
    "vine": (MARKS, "pic206", "Device of the Elzevirs, Leiden, 17th century", "Isaac Elzevir"), "compasses": (MARKS, "pic204", "Device of Christopher Plantin, Antwerp, 16th century", "Christopher Plantin"),
    "sunrise": (MARKS, "pic79", "Device of John Day, London, 16th century", "John Day"), "caxton": (MARKS, "pic55", "Device of William Caxton, Westminster, 1487", "William Caxton"),
    "time": (MARKS, "pic28", "Device of Guillaume Chaudiere, Paris, 16th century", "Guillaume Chaudiere"), "squirrel": (MARKS, "pic243b", "Device of David Nutt, London, 19th century", "David Nutt"),
    "cat": (BEWICK, "i143", "Cat under a kitchen table, wood engraving", "Thomas Bewick"), "hedgehog": (BEWICK, "i093", "Hedgehog on a map, wood engraving", "Thomas Bewick"),
    "angler": (BEWICK, "i270", "Man by a river, wood engraving", "Thomas Bewick"), "crow": (BEWICK, "i199", "Crow before a cottage, wood engraving", "Thomas Bewick"),
}
MARBLES = {"peacock": ("i181-1", "Peacock marble"), "autumn": ("i181-2", "Peacock marble in red"), "bouquet": ("i181-4", "Bouquet marble"), "american": ("i181-5", "American marble"),
    "fancy": ("i181-6", "Fancy marble"), "vein": ("i185-6", "Gray vein marble"), "garnet": ("i187-1", "Dark red marble"), "stone": ("i187-4", "Olive marble")}
PRINTS = {
    "plain": (DECORATION, "i_206", "Page of The Story of the Glittering Plain, Kelmscott Press, 1894", "William Morris and Walter Crane"),
    "title": (DECORATION, "i_305", "Title of The Story of the Glittering Plain, Kelmscott Press, 1894", "William Morris"),
    "troy": (TYPOGRAPHY, "i_066", "Title of The Recuyell of the Historyes of Troye, Kelmscott Press, 1892", "William Morris"),
    "caslon": (TYPOGRAPHY, "i_061a", "Specimen of W. Caslon and Son, 1764", "William Caslon"), "alphabet": (TYPOGRAPHY, "i_297b", "Alphabets of Caslon Oldstyle, 1917", "Edmund G. Gress"),
    "exhibition": (TYPOGRAPHY, "i_226", "Poster for an exhibition of American printing, 1916", "Frederic W. Goudy"),
    "printers": (INVENTION, "i528", "The printers, woodcut, 1564", "Jost Amman"), "press": (INVENTION, "i533", "Presswork and composition, woodcut, 1520", "Jodocus Badius"),
    "binder": (BOOK, "i_263", "The bookbinder, woodcut, 16th century", "Jost Amman"), "foundry": (FOUNDRIES, "i_i", "Caslon's type foundry, engraving, 1750", "Unknown"),
    "upper": (PRINTER, "case-american-upper", "Plan of the upper case, 1866", "Thomas MacKellar"), "lower": (PRINTER, "case-american-lower", "Plan of the lower case, 1866", "Thomas MacKellar"),
    "thumb": (BEWICK, "i344", "Thomas Bewick his mark, wood engraving", "Thomas Bewick"),
}
_pages: dict[int, str] = {}


def get(url: str) -> bytes:
    time.sleep(0.5)
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0 (generic client)"}), timeout=60).read()


def fetch(book: int, name: str) -> Image.Image:
    """The larger picture behind the one on the page, if there is one."""
    found = list(RAW.glob(f"{book}_{name}.*"))
    if not found:
        base = f"https://www.gutenberg.org/cache/epub/{book}/"
        if book not in _pages:
            _pages[book] = get(f"{base}pg{book}-images.html").decode("utf8", "replace")
        m = re.search(r'(?:<a[^>]*href="([^"]*)"[^>]*>\s*)?<img[^>]*src="([^"]*/' + re.escape(name) + r'\.\w+)"', _pages[book])
        path = m.group(1) if m.group(1) and re.search(r"\.(png|jpe?g)$", m.group(1)) else m.group(2)
        RAW.mkdir(parents=True, exist_ok=True)
        found = [RAW / f"{book}_{name}.{path.rsplit('.', 1)[1]}"]
        found[0].write_bytes(get(path if path.startswith("http") else base + path))
    return Image.open(found[0]).convert("RGBA")


def on_white(image: Image.Image) -> Image.Image:
    white = Image.new("RGBA", image.size, "white")
    white.alpha_composite(image)
    return white.convert("RGB")


def main() -> None:
    (OUT / "ornaments").mkdir(parents=True, exist_ok=True)
    lines = []
    def note(path: str, about: str, book: int, author: str) -> None:
        about = f'"{about}"' if "," in about else about
        lines.append(f"art/grand_library/bindery/{path},{about},https://www.gutenberg.org/ebooks/{book},{author},Public domain")
    for id, (book, name, about, author) in ORNAMENTS.items():
        gray = on_white(fetch(book, name)).convert("L")
        scale = 512 / max(gray.size)
        gray = gray.resize((round(gray.width * scale), round(gray.height * scale)), Image.LANCZOS)
        ink = np.clip((200 - np.asarray(gray, float)) / 130, 0, 1)
        rgba = np.zeros((*ink.shape, 4), np.uint8)
        rgba[..., :3], rgba[..., 3] = (28, 24, 22), ink * 255
        square = Image.new("RGBA", (512, 512), (28, 24, 22, 0))
        square.paste(Image.fromarray(rgba), ((512 - gray.width) // 2, 512 - gray.height))
        square.save(OUT / f"ornaments/{id}.webp", quality=88, exact=True)
        note(f"ornaments/{id}.webp", about, book, author)
    for id, (name, about) in MARBLES.items():
        a = on_white(fetch(MARBLING, name))
        a = a.crop((4, 4, a.width - 4, a.height - 4)).resize((384, 384), Image.LANCZOS)
        a.save(OUT / f"marble_{id}.webp", quality=88)
        note(f"marble_{id}.webp", f"{about}, 1893", MARBLING, "Josef Halfer")
    for id, (book, name, about, author) in PRINTS.items():
        a = on_white(fetch(book, name))
        scale = min(1024 / max(a.size), 2)
        a = a.resize((round(a.width * scale), round(a.height * scale)), Image.LANCZOS)
        paper = np.asarray(a, float) * np.array([0.93, 0.88, 0.76]) + 8 # Old paper instead of white.
        Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8)).save(OUT / f"print_{id}.webp", quality=86)
        note(f"print_{id}.webp", about, book, author)
    sheet = ROOT / "docs/assets.csv"
    known = sheet.read_text()
    sheet.write_text(known + "".join(line + "\n" for line in lines if line.split(",")[0] + "," not in known))


if __name__ == "__main__":
    main()
