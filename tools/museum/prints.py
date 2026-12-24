"""Prepares the pictures on the museum's walls. tools/museum/prints.py PROJECT_FOLDER CACHE_FOLDER

Fetches old prints that are free to share, trims them, draws a caption card for each, and packs them
with the posters into a few sheets: art/textures/museum_prints/*.webp. Where each one landed goes in
data/museum/prints.json, for game/props/museum/print.gd. Sources and licenses go in docs/assets.csv.
"""
import csv, io, json, sys, time, urllib.request
import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).parent))
import posters
Image.MAX_IMAGE_PIXELS = None
ROOT, CACHE = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
SIZE = 2048 # Pixels along a sheet.
CARD = (.34, .13) # Meters.
CARD_DENSITY = 1350 # Pixels in a meter, so that small words stay sharp.
PAD = 8

def cma(id): return {"id": id, "from": "cma"}
def aic(id): return {"id": id, "from": "aic"}
def book(item, page): return {"id": item, "page": page, "from": "book"}
HAECKEL = lambda page: book("kunstformenderna00haec", page)
SOWERBY = lambda page: book("britishmineralog02sowe", page)
BUCKLAND = lambda page: book("geologymineralog02buckuoft", page)
# Books at the Internet Archive: title, author, year and why each may be shared.
BOOKS = {
    "kunstformenderna00haec": ("Kunstformen der Natur", "Ernst Haeckel", 1904, "Public domain (published 1904, author died 1919)"),
    "britishmineralog02sowe": ("British Mineralogy, volume 2", "James Sowerby", 1806, "Public domain (published about 1806, author died 1822)"),
    "geologymineralog02buckuoft": ("Geology and Mineralogy, volume 2", "William Buckland", 1837, "Public domain (published 1837, author died 1856)"),
}
# Name: sheet (up to nine pictures seen near each other), width in meters, source, trim, and three lines for the card. Trim is left, top, right and
# bottom as parts of the scan, after "turn"; four corners straighten a crooked page.
PRINTS = {
 "elephant": ("hall", .86, cma(109031), (.012, .015, .988, .985), "An Elephant", "Martin Schongauer, engraving, about 1485", "Few people in Europe had ever met one."),
 "rhinoceros": ("hall", .98, cma(157205), (.004, .004, .996, .996), "The Rhinoceros", "Albrecht Dürer, woodcut, 1515", "He never saw one. He worked from a letter and a sketch."),
 "deer": ("hall", .84, aic(104328), (.03, .035, .97, .965), "White-tailed Deer", "John Woodhouse Audubon, lithograph, 1848", "It was Cervus virginianus then. The name has changed."),
 "antelopes": ("wildlife", .5, HAECKEL(494), (.02, .04, .97, .965), "Antelopes", "Ernst Haeckel, Art Forms in Nature, 1904", "The last of one hundred plates."),
 "bats": ("wildlife", .5, HAECKEL(330), (.02, .04, .955, .965), "Bats", "Ernst Haeckel, Art Forms in Nature, 1904", "About one in five kinds of mammal is a bat."),
 "duck": ("wildlife", .8, aic(183041), (.08, .11, .92, .94), "Harlequin Duck", "Robert Havell after John James Audubon, 1826-39", "It nests by fast rivers and winters on rocky coasts."),
 "hummingbirds": ("wildlife", .52, HAECKEL(490), ((.032, .057), (.945, .052), (.945, .897), (.03, .9)), "Hummingbirds", "Ernst Haeckel, Art Forms in Nature, 1904", "They live in the Americas and nowhere else."),
 "jay": ("wildlife", .52, aic(18878), (.08, .15, .93, .885), "Florida Scrub-Jay", "Robert Havell after John James Audubon, 1830", "It lives only in Florida."),
 "crystal": ("earth", .46, SOWERBY(81), (.03, .11, .955, .88), "Rock Crystal", "James Sowerby, British Mineralogy, about 1805", "The green is another mineral, chlorite."),
 "coal": ("earth", 1.0, {**BUCKLAND(288), "turn": -90}, (.012, 0, .868, .966), "Three Coal Basins", "William Buckland, Geology and Mineralogy, 1837", "Bent rock, cut through and seen from the side."),
 "calcite": ("earth", .46, SOWERBY(195), (.06, .2, .91, .82), "Calcite", "James Sowerby, British Mineralogy, about 1805", "Yellow pieces were once called sugar candy spar."),
 "vesuvius": ("earth", .8, cma(135760), (.05, .045, .945, .972), "Vesuvius in 1769", "Thomas Sutherland, aquatint, 1808", "It last erupted in 1944."),
 "pepper": ("wildlife", .52, cma(132861), (.03, .02, .97, .98), "Pepper and Hawk Moth", "Maria Sibylla Merian, 1771 edition", "She sailed to Suriname in 1699 to see insects alive."),
 "insects": ("wildlife", .74, cma(164600), (.03, .04, .975, .955), "A Moth, Butterflies and Beetles", "Wenceslaus Hollar, etching, 1646", "Large eyespots can startle a hungry bird."),
 "bindweed": ("wildlife", .66, cma(329329), (.036, .045, .955, .955), "Life of a Hawk Moth", "Maria Sibylla Merian, watercolor, about 1670-90", "Caterpillar, pupa and moth, on the plant it eats."),
 "radiolaria": ("wildlife", .5, {**HAECKEL(14), "darker": 2.4}, (.025, .04, .965, .97), "Phaeodaria", "Ernst Haeckel, Art Forms in Nature, 1904", "Each one is a single cell, adrift in the sea."),
 "ammonites": ("earth", .56, HAECKEL(212), ((.012, .072), (.9, .057), (.92, .884), (.032, .898)), "Ammonites", "Ernst Haeckel, Art Forms in Nature, 1904", "Relatives of the squid. Gone 66 million years."),
 "trilobites": ("earth", .56, HAECKEL(226), ((.024, .063), (.92, .063), (.92, .897), (.024, .897)), "Trilobites and Neighbors", "Ernst Haeckel, Art Forms in Nature, 1904", "The horseshoe crabs in the middle are still here."),
 "plesiosaur": ("earth", 1.0, {**BUCKLAND(162), "turn": -90}, (.03, .06, .97, .9), "Plesiosaur", "William Buckland, Geology and Mineralogy, 1837", "Mary Anning found a whole one in 1823."),
 "sea_lily": ("earth", .48, BUCKLAND(258), (.012, .02, .955, .945), "Sea Lily", "William Buckland, Geology and Mineralogy, 1837", "An animal, not a flower. It hung from floating logs."),
 "shell": ("earth", .66, cma(155929), (.02, .02, .985, .96), "Miter Shell", "Wenceslaus Hollar, etching, about 1645", "A sea snail from the Indian and Pacific Oceans."),
 "north_sky": ("hall", .72, aic(106550), (.062, .02, .955, .85), "The Northern Sky", "Albrecht Dürer, woodcut, 1515", "One of the first star maps printed in Europe."),
 "south_sky": ("hall", .72, aic(106549), (.045, .02, .955, .85), "The Southern Sky", "Albrecht Dürer, woodcut, 1515", "The empty part had not been mapped yet."),
 "world": ("hall", .84, aic(152509), (.14, .1, .82, .945), "The World as a Heart", "After John Paul Cimerlin, 1566, printed 1889", "One way to lay a round world flat."),
 "winds": ("hall", .98, aic(31867), (.06, .035, .93, .965), "The World and Its Winds", "Bernardus Sylvanus, 1511, printed 1889", "The faces around the edge are the winds."),
 "rose": ("hall", .5, cma(122875), (.02, .015, .975, .985), "China Rose", "Pierre-Joseph Redouté, 1817-24", "Most modern garden roses descend from it."),
}
POSTERS = {name: ("posters", .78 if name == "comet" else .66) for name in posters.ALL}


def get(url):
    time.sleep(1) # These are free services. Go gently.
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=90).read()

def fetch(name, source):
    """The scan, and its line for docs/assets.csv. Stops if a museum doesn't say it is free."""
    CACHE.mkdir(parents=True, exist_ok=True); scan, note = CACHE / f"{name}.jpg", CACHE / f"{name}.json"
    if not note.exists():
        id = source["id"]
        if source["from"] == "cma":
            d = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{id}"))["data"]; assert d["share_license_status"] == "CC0", d
            row = [f"{d['title']} ({d['creation_date']}), Cleveland Museum of Art", d["url"], "; ".join(c["description"] for c in d["creators"]), "CC0"]; url = d["images"]["print"]["url"]
        elif source["from"] == "aic":
            d = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{id}?fields=id,title,artist_display,date_display,is_public_domain,image_id"))["data"]; assert d["is_public_domain"], d
            row = [f"{d['title']} ({d['date_display']}), Art Institute of Chicago", f"https://www.artic.edu/artworks/{id}", d["artist_display"].replace("\n", ", "), "CC0 (public domain)"]; url = f"https://www.artic.edu/iiif/2/{d['image_id']}/full/1686,/0/default.jpg"
        else:
            title, author, year, why = BOOKS[id]; row = [f"{title} ({year}), page image {source['page']}", f"https://archive.org/details/{id}", author, why]; url = f"https://archive.org/download/{id}/page/n{source['page']}_w1500.jpg"
        scan.write_bytes(get(url)); note.write_text(json.dumps(row))
    im = Image.open(scan).convert("RGB")
    if source["from"] == "book": im = im.convert("RGB", (.95, 0, 0, 0, 0, .915, 0, 0, 0, 0, .95, 0)) # The scans made old paper greenish.
    return im, json.loads(note.read_text())

def trim(im, source, by):
    if "darker" in source: im = im.point([round(255 * (v / 255) ** source["darker"]) for v in range(256)] * 3) # A pale plate.
    if "turn" in source: im = im.rotate(source["turn"], expand=True)
    w, h = im.size
    if isinstance(by[0], tuple):
        (ax, ay), (bx, by_), (cx, cy), (dx, dy) = [(x * w, y * h) for x, y in by]
        wide, tall = round((bx - ax + cx - dx) / 2), round((dy - ay + cy - by_) / 2)
        return im.transform((wide, tall), Image.QUAD, (ax, ay, dx, dy, cx, cy, bx, by_), Image.BICUBIC)
    return im.crop((round(by[0] * w), round(by[1] * h), round(by[2] * w), round(by[3] * h)))

def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)

def card(title, by, line):
    w, h = round(CARD[0] * CARD_DENSITY), round(CARD[1] * CARD_DENSITY); im = Image.new("RGB", (w * 2, h * 2), "#e9e1cc"); d = ImageDraw.Draw(im)
    d.rectangle([5, 5, w * 2 - 6, h * 2 - 6], outline="#b9ac8b", width=3)
    for text, y, size, face, ink in ((title, 76, 72, "serif_bold", "#3a1c12"), (by, 174, 44, "serif", "#17130e"), (line, 264, 44, "serif", "#17130e")):
        f = font(face, size)
        while f.getlength(text) > w * 2 - 60: size -= 1; f = font(face, size)
        assert size > 28, text; d.text((w, y), text, font=f, fill=ink, anchor="mm", stroke_width=0 if face == "serif_bold" else 1, stroke_fill=ink)
    return im.resize((w, h), Image.LANCZOS)

def wood():
    """Walnut for the frames, with its grain along the strip."""
    from scipy.ndimage import gaussian_filter
    a = gaussian_filter(np.random.default_rng(7).random((48, 512)), (1.1, 60), mode="wrap"); a = (a - a.mean()) / a.std()
    return Image.fromarray(np.clip(np.array([78, 47, 29]) * (1 + .16 * a[..., None]), 0, 255).astype(np.uint8))

def pack(boxes):
    """Puts boxes (name, w, h) on one sheet, or returns None. Maximal rectangles, best short side."""
    free, placed = [(0, 0, SIZE, SIZE)], {}
    for name, w, h in sorted(boxes, key=lambda q: -max(q[1], q[2])):
        fits = [(min(fw - w, fh - h), y, x) for x, y, fw, fh in free if fw >= w and fh >= h]
        if not fits: return None
        _, y, x = min(fits); placed[name] = (x, y); rest = []
        for fx, fy, fw, fh in free:
            if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy: rest.append((fx, fy, fw, fh)); continue
            if x > fx: rest.append((fx, fy, x - fx, fh))
            if x + w < fx + fw: rest.append((x + w, fy, fx + fw - x - w, fh))
            if y > fy: rest.append((fx, fy, fw, y - fy))
            if y + h < fy + fh: rest.append((fx, y + h, fw, fy + fh - y - h))
        rest = list(dict.fromkeys(rest))
        free = [a for a in rest if not any(a != b and a[0] >= b[0] and a[1] >= b[1] and a[0] + a[2] <= b[0] + b[2] and a[1] + a[3] <= b[1] + b[3] for b in rest)]
    return placed


def main():
    pictures, cards, sheet_of, wide, rows, names = {}, {}, {}, {}, {}, {}
    for name, (sheet, w, source, by, *words) in PRINTS.items():
        im, rows[name] = fetch(name, source); pictures[name] = trim(im, source, by); cards[name] = card(*words); sheet_of[name] = sheet; wide[name] = w; names[name] = words[0]
    for name, (sheet, w) in POSTERS.items():
        pictures[name] = posters.ALL[name](); sheet_of[name] = sheet; wide[name] = w; names[name] = name
    out = ROOT / "art/textures/museum_prints"; out.mkdir(exist_ok=True); index = {}; made = []
    for sheet in dict.fromkeys(sheet_of.values()):
        mine = [n for n in pictures if sheet_of[n] == sheet]; strip = wood()
        def boxes(density):
            o = [("wood", strip.width + 2 * PAD, strip.height + 2 * PAD), ("paper", 32 + 2 * PAD, 32 + 2 * PAD)]
            for n in mine:
                w = round(wide[n] * density); o.append((n, w + 2 * PAD, round(w * pictures[n].height / pictures[n].width) + 2 * PAD))
                if n in cards: o.append((n + ".card", cards[n].width + 2 * PAD, cards[n].height + 2 * PAD))
            return o
        density = next(d for d in range(1300, 300, -5) if pack(boxes(d))); placed = pack(boxes(density)); full = Image.new("RGB", (SIZE, SIZE), "#6b5a48"); at = {}
        for n, w, h in boxes(density):
            im = {"wood": strip, "paper": Image.new("RGB", (32, 32), "#e6dfcd")}.get(n) or (cards[n[:-5]] if n.endswith(".card") else pictures[n])
            im = im.resize((w - 2 * PAD, h - 2 * PAD), Image.LANCZOS); x, y = placed[n]
            full.paste(Image.fromarray(np.pad(np.asarray(im), ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x, y)); at[n] = [x + PAD, y + PAD, w - 2 * PAD, h - 2 * PAD]
        full.save(out / f"{sheet}.webp", quality=88, method=6); print(sheet, len(mine), "pictures,", density, "pixels in a meter,", (out / f"{sheet}.webp").stat().st_size // 1024, "KB")
        index[sheet] = {"wood": at["wood"], "paper": at["paper"], "pictures": {n: {"size": [wide[n], round(wide[n] * at[n][3] / at[n][2], 4)], "at": at[n], **({"card": at[n + ".card"]} if n in cards else {})} for n in mine}}
        for n in mine: made.append([f"art/textures/museum_prints/{sheet}.webp ({n})", *(rows[n] if n in rows else [f"Poster for an invented exhibition, painted by tools/museum/posters.py", "Made for Skyrise", "Skyrise", "Own work"])])
    text = ",\n".join(f'  "{s}": {{ "wood": {json.dumps(v["wood"])}, "paper": {json.dumps(v["paper"])}, "pictures": {{\n' + ",\n".join(f'    "{n}": {json.dumps(p)}' for n, p in v["pictures"].items()) + "\n  }}" for s, v in index.items())
    (ROOT / "data/museum/prints.json").write_text("{\n" + text + "\n}\n")
    table = ROOT / "docs/assets.csv"; old = table.read_text(); keep = [l for l in old.splitlines(True) if not l.startswith("art/textures/museum_prints/") and not l.startswith('"art/textures/museum_prints/')]
    new = io.StringIO(); csv.writer(new, lineterminator="\n").writerows(made); table.write_text("".join(keep) + new.getvalue())

if __name__ == "__main__": main()
