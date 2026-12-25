#!/usr/bin/env python3
"""Prepares the gallery's stereograph cards and its contact prints. Run gallery_pictures.py first.

  tools/jazz_club/gallery_viewers.py CACHE_FOLDER

The cards are old stereographs from the Library of Congress, each packed as its left and right views.
The contact prints are twelve of William Gottlieb's photographs on one sheet, with marks in red pencil.
"""
import csv, io, sys
from gallery_pictures import CACHE, ROOT, fetch, font, trim, PHOTOS
import numpy as np
from PIL import Image, ImageDraw, ImageOps

SIDE = 440
# number: where both views are on the scan, in parts of its width and height (left x2, right x2, y x2), and who made it.
CARDS = {
 2017658493: ((.090, .490, .505, .898, .124, .860), "H. C. White Co., 1907"),
 2017658270: ((.092, .491, .505, .904, .080, .855), "Stereo-Travel Co., 1909"),
 2017656909: ((.095, .496, .510, .908, .066, .862), "American Stereoscopic Co., 1904"),
 2017656882: ((.083, .496, .507, .918, .066, .885), "H. C. White Co., 1904"),
 2005686706: ((.092, .496, .515, .920, .070, .865), "Underwood & Underwood, 1904"),
 2017656112: ((.100, .496, .512, .910, .092, .864), "H. C. White Co., 1909"),
 2017649045: ((.087, .493, .510, .917, .058, .870), "Underwood & Underwood, 1904"),
 2022653554: ((.098, .494, .509, .905, .070, .876), "International Stereograph Co., 1906"),
}
CONTACT = ["street_lamp", "deuces_door", "nicks", "mintons", "dodds", "catlett", "roach", "greer", "tuesdays", "vaughan", "horne", "mister"]


def warm(im):
    g = np.asarray(ImageOps.autocontrast(im.convert("L"), cutoff=(.3, .3)), float)[..., None] / 255
    return Image.fromarray(np.uint8(np.clip(np.array([16, 11, 7]) + g * np.array([232, 214, 182]), 0, 255)))


def main():
    out = ROOT / "art/textures/jazz_gallery"; rows = []
    sheet = Image.new("RGB", (SIDE * 4, SIDE * 4))
    for i, (id, (box, maker)) in enumerate(CARDS.items()):
        im, row = fetch(id, "wpa"); w, h = im.size
        for eye in (0, 1):
            one = im.crop((round(box[eye * 2] * w), round(box[4] * h), round(box[eye * 2 + 1] * w), round(box[5] * h))).resize((SIDE, SIDE), Image.LANCZOS)
            sheet.paste(warm(one), ((i % 2 * 2 + eye) * SIDE, i // 2 * SIDE))
        rows.append([f"art/textures/jazz_gallery/stereo.webp (card {i + 1})", row[0].replace(", WPA poster", ", stereograph"), row[1], maker, "Public domain in the United States (published before 1931)"])
    sheet.save(out / "stereo.webp", quality=88, method=6)
    contact = Image.new("RGB", (1280, 1000), "#0c0b0c"); d = ImageDraw.Draw(contact)
    for i, name in enumerate(CONTACT):
        x, y = 40 + i % 4 * 304, 34 + i // 4 * 318
        if name == "tuesdays": d.rectangle([x, y, x + 288, y + 288], fill="#1b191a")
        else:
            im = trim(fetch(PHOTOS[name][0], "photo")[0], PHOTOS[name][1], "photo"); contact.paste(ImageOps.fit(im, (288, 288), Image.LANCZOS, centering=(.5, .35)), (x, y))
        d.text((x + 6, y + 290), f"{i + 9}   LULL SAFETY FILM", font=font("sign", 17), fill="#b9b2a2")
    red = "#c8352a"
    for grow in range(6): d.ellipse([40 + 304 + 10 - grow, 34 + 6 - grow, 40 + 304 + 280 + grow, 34 + 280 + grow], outline=red)
    d.line([60, 690, 310, 940], fill=red, width=6); d.line([310, 695, 64, 936], fill=red, width=6)
    d.text((196, 800), "Tues.?", font=font("hand", 74), fill=red, anchor="mm")
    contact.save(out / "contact.webp", quality=88, method=6)
    rows.append(["art/textures/jazz_gallery/contact.webp", "Contact prints of photographs listed above, laid out by tools/jazz_club/gallery_viewers.py", "https://www.loc.gov/collections/jazz-photography-of-william-p-gottlieb/", "William P. Gottlieb", "Public domain (dedicated by the photographer, February 16, 2010)"])
    table = ROOT / "docs/assets.csv"; keep = [l for l in table.read_text().splitlines(True) if not l.startswith(("art/textures/jazz_gallery/stereo", "art/textures/jazz_gallery/contact"))]
    new = io.StringIO(); csv.writer(new, lineterminator="\n").writerows(rows); table.write_text("".join(keep) + new.getvalue())


if __name__ == "__main__": main()
