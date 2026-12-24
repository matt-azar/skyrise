#!/usr/bin/env python3
"""Fetches and makes the pictures between the library's walls, into art/grand_library/walls/.

  tools/assets/lib_walls.py

portrait.webp   Whistler's Theodore Duret, 1883, the Metropolitan Museum of Art (13.20), CC0
city_1911.webp  New York from the Hudson, 1911, Library of Congress 2002712873, no known restrictions,
                cropped and tinted by hand like the lantern slides of its day
paper.webp      Wallpaper of lanterns and leaves, drawn here
print.webp      One shoe's print in dust, drawn here
Then run tools/assets/compress.py art/grand_library/walls. Needs numpy and Pillow.
"""
import io
import math
import time
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/grand_library/walls"
OUT.mkdir(parents=True, exist_ok=True)
DURET = "https://images.metmuseum.org/CRDImages/ad/original/DT92.jpg"
CITY = "https://commons.wikimedia.org/w/thumb.php?width=1280&f=New_York_Skyscrapers_form_Hudson_River_LCCN2002712873.jpg"


def fetch(url):
    for wait in (0, 5, 15, 40):
        time.sleep(wait)
        try:
            data = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0 (generic client)"})).read()
            return Image.open(io.BytesIO(data)).convert("RGB")
        except Exception as e:
            print(e)
    raise SystemExit("could not fetch " + url)


def portrait():
    im = fetch(DURET)
    w, h = im.size
    im = im.crop((round(w * .035), round(h * .022), round(w * .965), round(h * .975)))
    im.resize((round(1600 * im.width / im.height), 1600), Image.LANCZOS).save(OUT / "portrait.webp", quality=88)


def city():
    im = fetch(CITY).convert("L").crop((560, 210, 1262, 700))
    a = np.asarray(im.resize((1024, 715), Image.LANCZOS), np.float32) / 255
    a = np.clip((a - .16) / .74, 0, 1)
    h, w = a.shape
    y = np.linspace(0, 1, h)[:, None]
    sky, glow, sea = np.array([.35, .5, .78]), np.array([1., .74, .46]), np.array([.28, .42, .52])
    shore = .78
    tint = np.where((y < shore)[..., None], sky + (glow - sky) * np.clip((y / shore) ** 1.8, 0, 1)[..., None], sea)
    out = a[..., None] * tint * 1.12
    town = np.clip((.62 - a) * 4, 0, 1) * (y > .3) * (y < shore) # The towers keep a warm stone color.
    out = out * (1 - .5 * town[..., None]) + .5 * town[..., None] * (a[..., None] * np.array([1.0, .8, .62]) + .02)
    x = np.linspace(-1, 1, w)[None]
    out *= (1 - .35 * np.clip(np.sqrt(x ** 2 * .7 + (2 * y - 1) ** 2 * .7) - .55, 0, 1) ** 1.3)[..., None]
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT / "city_1911.webp", quality=88)


def paper():
    n = 1024
    im = Image.new("RGB", (n, n), "#33456a")
    d = ImageDraw.Draw(im)
    def leaf(x, y, a, s, c):
        pts = []
        for i in range(25):
            t = i / 24; r = math.sin(math.pi * t) ** .8 * s * .24
            pts.append((t * s, -r))
        for i in range(25):
            t = 1 - i / 24; r = math.sin(math.pi * t) ** .8 * s * .24
            pts.append((t * s, r))
        ca, sa = math.cos(a), math.sin(a)
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.polygon([(x + ox + p * ca - q * sa, y + oy + p * sa + q * ca) for p, q in pts], fill=c)
    def stem(cx, cy, flip):
        last = None
        for i in range(121):
            t = i / 120
            x, y = cx + flip * math.sin(t * math.tau) * 105, cy - 256 + t * 512
            if last:
                for ox in (-n, 0, n):
                    for oy in (-n, 0, n): d.line([(last[0] + ox, last[1] + oy), (x + ox, y + oy)], fill="#22355c", width=9)
            last = (x, y)
            if i % 12 == 6:
                side = 1 if (i // 12) % 2 else -1
                leaf(x, y, math.pi / 2 + side * .95, 78, "#4e648f")
                leaf(x, y, math.pi / 2 - side * 1.15, 58, "#5c7f73")
    def lantern(cx, cy):
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                x, y = cx + ox, cy + oy
                d.arc([x - 16, y - 92, x + 16, y - 60], 0, 360, fill="#b08c46", width=6)
                d.polygon([(x - 34, y - 40), (x + 34, y - 40), (x, y - 66)], fill="#b08c46")
                d.polygon([(x - 28, y - 36), (x + 28, y - 36), (x + 38, y + 40), (x - 38, y + 40)], fill="#e2cd92", outline="#b08c46")
                d.line([(x, y - 36), (x, y + 40)], fill="#b08c46", width=5)
                d.ellipse([x - 9, y - 8, x + 9, y + 26], fill="#d98f3f")
                d.rectangle([x - 44, y + 40, x + 44, y + 52], fill="#b08c46")
    for i in range(2):
        for j in range(2):
            stem(256 + i * 512, 256 + j * 512, 1 if i else -1)
    for cx, cy in ((0, 0), (512, 0), (256, 512), (768, 512)): lantern(cx, cy + 20)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(.8)), np.float32)
    rng = np.random.default_rng(29)
    a = a * (1 + (rng.random((n, n, 1)) - .5) * .07) * (1 + .025 * np.sin(np.arange(n) * math.tau * 128 / n))[None, :, None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((768, 768), Image.LANCZOS).save(OUT / "paper.webp", quality=88)


def shoe():
    w, h = 128, 320
    m = Image.new("L", (w * 2, h * 2)); d = ImageDraw.Draw(m)
    pts = [(math.cos(t) * (88 + 12 * math.sin(t)) + 128 + 6, 210 - math.sin(t) * 185) for t in np.linspace(0, math.pi, 30)] + [(math.cos(t) * 74 + 126, 210 - math.sin(t) * 170) for t in np.linspace(math.pi, math.tau, 30)]
    d.polygon(pts, fill=255)
    d.rounded_rectangle([64, 440, 190, 610], 58, fill=255)
    a = np.asarray(m.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255
    rng = np.random.default_rng(5)
    grain = np.asarray(Image.fromarray((rng.random((h // 4, w // 4)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255
    a *= .5 + .7 * grain
    rgb = np.zeros((h, w, 4), np.uint8); rgb[..., :3] = (196, 184, 164); rgb[..., 3] = np.clip(a * 220, 0, 255)
    Image.fromarray(rgb).save(OUT / "print.webp", lossless=True)


portrait(); city(); paper(); shoe()
