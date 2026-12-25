#!/usr/bin/env python3
"""The mixing desk's panel and meter, and the photographs of the booth and the arranger's room.

  tools/jazz_club/booth_art.py          Draws the panel and the meter
  tools/jazz_club/booth_art.py photos   Also downloads the photographs again

The photographs are William P. Gottlieb's, from the Library of Congress, in the public domain
since 2010. Then run tools/assets/compress.py on both folders. Needs Pillow.
"""
import io
import math
import sys
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT, DESK = ROOT / "art/textures/jazz_booth", ROOT / "art/textures/jazz_desk"
PARTS = ["PIANO", "BASS", "DRUMS", "GUITAR", "TRUMPET", "TENOR", "CLARINET", "TROMBONE"]
CREAM, COPPER = (234, 222, 190), (199, 122, 85)
# Name, scan, and how much of the film's edge to cut off: left, top, right, bottom.
PHOTOS = [(OUT, "studio", "05171:0001", (0.09, 0.05, 0.07, 0.06)), (OUT, "singers", "05531-001:0001", (0.06, 0.05, 0.05, 0.05)), (OUT, "accordion", "06361:0001", (0.05, 0.05, 0.05, 0.04)),
          (DESK, "manuscript", "08231:0001", (0.04, 0.04, 0.06, 0.05)), (DESK, "pencil", "08211-001:0001", (0.06, 0.06, 0.05, 0.05)), (DESK, "minton", "06201-001:0001", (0.08, 0.06, 0.05, 0.06))]


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def panel():
    """1.48 by 0.37 m, with a scale round each of eight knobs 0.178 m apart."""
    k = 1384 # Pixels to a meter.
    w, h = 2048, 512
    im = Image.new("RGB", (w, h), (38, 48, 80))
    grain = Image.effect_noise((w, h), 26).convert("L").filter(ImageFilter.GaussianBlur(1.1))
    im = Image.blend(im, ImageOps.colorize(grain, (22, 28, 50), (62, 74, 112)), 0.35)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((10, 10, w - 10, h - 10), 18, outline=COPPER, width=4)
    for i, name in enumerate(PARTS):
        x, y = w / 2 + (i - 3.5) * 0.178 * k, h / 2 + 0.03 * k
        for v in range(0, 21):
            a = math.radians(-140 + 14 * v)
            major = v % 2 == 0
            r1, r2 = 0.0605 * k, (0.069 if major else 0.065) * k
            hot = v > 16
            d.line((x + math.sin(a) * r1, y - math.cos(a) * r1, x + math.sin(a) * r2, y - math.cos(a) * r2), fill=(226, 96, 66) if hot else CREAM, width=4 if major else 2)
            if major and v % 4 == 0:
                r3 = 0.0775 * k
                d.text((x + math.sin(a) * r3, y - math.cos(a) * r3), str(v // 2), font=font("sign", 21), fill=(226, 96, 66) if hot else CREAM, anchor="mm")
        d.text((x, h - 44), name, font=font("deco", 34), fill=CREAM, anchor="mm")
        d.ellipse((x - 17, y - 0.118 * k - 17, x + 17, y - 0.118 * k + 17), outline=COPPER, width=3)
        if i:
            q = x - 0.089 * k
            d.line((q, 40, q, h - 24), fill=(88, 72, 84), width=2)
    im.save(OUT / "panel.png")


def meter():
    w, h = 1024, 512
    im = Image.new("RGB", (w, h), (246, 218, 160))
    glow = Image.new("L", (w, h), 0)
    ImageDraw.Draw(glow).ellipse((-140, -330, w + 140, h + 120), fill=255)
    im = Image.composite(im, Image.new("RGB", (w, h), (206, 156, 92)), glow.filter(ImageFilter.GaussianBlur(90)))
    d = ImageDraw.Draw(im)
    cx, cy, k = w / 2, h / 2 + 0.078 / 0.19 * h, h / 0.19 # Where the needle turns.
    red, ink = (186, 44, 28), (36, 26, 20)
    def at(t, r):
        a = math.radians(-48 + 96 * t)
        return cx + math.sin(a) * r * k, cy - math.cos(a) * r * k
    r = 0.133
    box = (cx - r * k, cy - r * k, cx + r * k, cy + r * k)
    d.arc(box, 270 - 48, 270 - 48 + 96 * 0.8, fill=ink, width=5)
    d.arc(box, 270 - 48 + 96 * 0.8, 270 + 48, fill=red, width=17)
    marks = [(0.0, "20"), (0.13, "10"), (0.27, "7"), (0.42, "5"), (0.55, "3"), (0.68, "1"), (0.8, "0"), (0.89, "1"), (1.0, "3")]
    for t, text in marks:
        c = red if t >= 0.8 else ink
        d.line((*at(t, r), *at(t, r + 0.011)), fill=c, width=6)
        d.text(at(t, r + 0.021), text, font=font("sign", 34), fill=c, anchor="mm")
    for i in range(41):
        d.line((*at(i / 40, r), *at(i / 40, r + 0.005)), fill=red if i >= 32 else ink, width=2)
    d.text((cx, cy - 0.074 * k), "LEVEL", font=font("deco", 56), fill=ink, anchor="mm")
    d.text((cx, cy - 0.052 * k), "ARDMORE RECORDING CO.", font=font("sign", 20), fill=ink, anchor="mm")
    im.save(OUT / "meter.png")


def photos():
    for folder, name, scan, cut in PHOTOS:
        url = f"https://tile.loc.gov/image-services/iiif/public:music:musgottlieb-{scan}/full/1100,/0/default.jpg"
        ask = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (compatible; picture-fetch)"})
        im = Image.open(io.BytesIO(urllib.request.urlopen(ask, timeout=60).read())).convert("L")
        w, h = im.size
        im = im.crop((int(w * cut[0]), int(h * cut[1]), int(w * (1 - cut[2])), int(h * (1 - cut[3]))))
        im = ImageOps.colorize(ImageOps.autocontrast(im, cutoff=0.5), (18, 14, 12), (240, 230, 210)) # As an old print has it.
        im.thumbnail((768, 768), Image.LANCZOS)
        im.save(folder / f"{name}.jpg", quality=90)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    DESK.mkdir(parents=True, exist_ok=True)
    panel()
    meter()
    if "photos" in sys.argv[1:]:
        photos()
