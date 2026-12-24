#!/usr/bin/env python3
"""Makes the pictures in the Pequod's library:

  tools/assets/moby_library.py [prints] [plates] [globe] [chart] [spines] [flags]

prints  fetches the old prints and paintings of whales, all CC0 or in the public domain
plates  engraves the fourteen whales of chapter 32
globe, chart, spines and flags draw the rest. Land is from Natural Earth (public domain).
Needs numpy, scipy and Pillow.
"""
import csv
import io
import json
import math
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_library"
PRINTS = "art/pictures/moby_library"
LAND = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson"
LONGEST = 860
# Name: museum, its number, and what to cut from the left, top, right and bottom.
PICTURES = {
    "angel": ("met", 453683, (0.012, 0.012, 0.012, 0.012)), "initial": ("cma", 135735, (0.09, 0.30, 0.42, 0.50)),
    "storm": ("met", 349348, (0.065, 0.055, 0.12, 0.12)), "zandvoort": ("met", 343569, (0.01, 0.01, 0.01, 0.01)),
    "wijk": ("met", 857626, (0.008, 0.012, 0.008, 0.012)), "berkhey": ("met", 349137, (0.01, 0.012, 0.01, 0.012)),
    "leviathan": ("met", 383509, (0.08, 0.05, 0.07, 0.05)), "greenland": ("wellcome", "qxrs79nu", (0.02, 0.23, 0.02, 0.27)),
    "common": ("wellcome", "adg22vre", (0.02, 0.03, 0.02, 0.03)), "large": ("wellcome", "butfpab8", (0.045, 0.02, 0.02, 0.03)),
    "flat": ("wellcome", "gvcfjbup", (0.01, 0.02, 0.01, 0.02)), "fountain": ("wellcome", "j5qjyv3x", (0.02, 0.03, 0.03, 0.05)),
    "blunt": ("wellcome", "zdn33wgy", (0.02, 0.04, 0.02, 0.06)),
    "huggins": ("wellcome", "pg2sz6w9", (0.015, 0.02, 0.015, 0.02)), "turner": ("met", 437854, (0.012, 0.012, 0.012, 0.012)),
    "attack": ("met", 769243, (0.065, 0.085, 0.055, 0.05)), "greenlanders": ("wellcome", "ft3y9ujt", (0.012, 0.015, 0.012, 0.02)),
    "ice": ("met", 13452, (0.012, 0.012, 0.012, 0.012)), "nets": ("met", 56412, (0.04, 0.05, 0.04, 0.06)),
    "rorqual": ("wellcome", "xaf5ke9n", (0.03, 0.04, 0.03, 0.06)),
}


def get(url):
    for tries in range(4):
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=120).read()
        except OSError:
            if tries == 3:
                raise
            time.sleep(3)


def font(size, name="serif"):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def record(rows):
    """Adds lines to docs/assets.csv, or replaces them."""
    table = ROOT / "docs/assets.csv"
    known = {row["path"]: row for row in csv.DictReader(table.open())}
    for path, description, source, author, licence in rows:
        known[path] = dict(path=path, description=description, source=source, author=author, licence=licence)
    with table.open("w", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(known.values())


def own(name, what):
    record([(f"art/textures/moby_library/{name}", f"{what} (tools/assets/moby_library.py)", "Made for Skyrise", "Skyrise", "Own work")])


# Prints.

def look_up(museum, number):
    if museum == "met":
        found = json.loads(get(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{number}"))
        assert found["isPublicDomain"], number
        return found["title"], found["artistDisplayName"] or "Unknown", found["primaryImage"], found["objectURL"], "CC0"
    if museum == "cma":
        found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
        assert found["share_license_status"] == "CC0", number
        return found["title"], "Unknown", found["images"]["print"]["url"], found["url"], "CC0"
    found = json.loads(get(f"https://api.wellcomecollection.org/catalogue/v2/works/{number}?include=items,contributors"))
    place = [where for item in found["items"] for where in item["locations"] if "iiif" in where.get("url", "")][0]
    assert place["license"]["id"] in ("pdm", "cc-0"), number
    makers = [who["agent"]["label"] for who in found["contributors"]]
    return found["title"], ", ".join(makers) or "Unknown", place["url"].replace("info.json", "full/900,/0/default.jpg"), f"https://wellcomecollection.org/works/{number}", "Public domain"


def prints():
    (ROOT / PRINTS).mkdir(parents=True, exist_ok=True)
    rows, shapes = [], {}
    for name, (museum, number, edges) in PICTURES.items():
        title, artist, image, page, licence = look_up(museum, number)
        picture = Image.open(io.BytesIO(get(urllib.parse.quote(image, safe=":/,"))))
        picture.draft("RGB", (LONGEST * 3, LONGEST * 3))
        picture = picture.convert("RGB")
        w, h = picture.size
        picture = picture.crop((round(w * edges[0]), round(h * edges[1]), round(w * (1 - edges[2])), round(h * (1 - edges[3]))))
        picture.thumbnail((LONGEST, LONGEST), Image.LANCZOS)
        picture.save(ROOT / PRINTS / f"{name}.jpg", quality=80)
        shapes[name] = round(picture.width / picture.height, 4)
        rows.append((f"{PRINTS}/{name}.jpg", " ".join(title.split()), page, artist, licence))
        print(name, picture.size)
    record(rows)
    path = ROOT / "data/moby_dick/library_prints.json"
    known = json.loads(path.read_text()) if path.exists() else {}
    path.write_text(json.dumps({name: {**known.get(name, {}), "shape": shape} for name, shape in shapes.items()}, indent=1, ensure_ascii=False) + "\n")


# The fourteen whales. Outlines run from the nose (0) to the root of the tail (1), as
# {place: height} for the back and the belly. Heights are parts of the length.
CELL = (640, 300)
WHALES = {
    "sperm": dict(back={0: .09, .012: .125, .06: .14, .2: .138, .3: .125, .42: .13, .6: .115, .66: .125, .7: .1, .78: .08, .84: .07, .92: .035, 1: .02},
        belly={0: .0, .012: -.02, .05: -.035, .27: -.05, .4: -.1, .6: -.095, .75: -.06, .9: -.02, 1: -.012},
        mouth=[(.055, -.03), (.16, -.045), (.29, -.03)], jaw=[(.07, -.045), (.18, -.068), (.29, -.052)], eye=(.315, -.012), flipper=(.38, -.055, .1, .055, 25),
        tone=.75, wrinkles=(.36, .92), tail=.15, tint=(92, 88, 86)),
    "right": dict(back={0: .02, .03: .055, .07: .062, .14: .085, .24: .1, .32: .085, .45: .125, .65: .115, .8: .07, .92: .032, 1: .018},
        belly={0: -.0, .03: -.05, .1: -.125, .22: -.15, .32: -.13, .5: -.135, .7: -.085, .88: -.025, 1: -.012},
        mouth=[(.012, .02), (.08, .04), (.18, .055), (.26, .02), (.285, -.045)], eye=(.292, -.055), flipper=(.35, -.09, .13, .085, 32),
        bonnet=[(.055, .062), (.085, .07), (.2, .098), (.23, .1)], tone=.95, tail=.17, tint=(70, 70, 74), chin=(.1, .3)),
    "fin": dict(back={0: -.005, .05: .016, .15: .035, .28: .055, .5: .068, .7: .058, .85: .035, 1: .014},
        belly={0: -.012, .05: -.04, .15: -.07, .3: -.082, .5: -.07, .7: -.045, .87: -.018, 1: -.01},
        mouth=[(.004, -.005), (.1, .008), (.18, .0), (.21, -.025)], eye=(.218, -.012), flipper=(.29, -.045, .085, .025, 22),
        fin=[(.71, .055), (.755, .1), (.77, .102), (.765, .075), (.79, .045)], grooves=(.03, .5), pale=.45, tone=.7, tail=.13, tint=(112, 112, 96)),
    "hump": dict(back={0: -.005, .05: .03, .14: .055, .28: .085, .45: .105, .6: .1, .66: .105, .8: .062, .92: .028, 1: .018},
        belly={0: -.02, .05: -.06, .16: -.115, .32: -.13, .5: -.115, .7: -.07, .88: -.022, 1: -.012},
        mouth=[(.005, -.008), (.1, .012), (.19, .01), (.235, -.03)], eye=(.243, -.012), flipper=(.31, -.05, .3, .05, 38),
        fin=[(.6, .098), (.635, .124), (.665, .128), (.675, .11), (.7, .09)], grooves=(.03, .52), knobs=[(.04, .034), (.08, .046), (.12, .056), (.16, .065), (.07, .02), (.12, .032)], pale=.3, tone=.9, tail=.18, tint=(72, 74, 80)),
    "razor": dict(back={0: -.01, .06: .008, .2: .035, .4: .06, .55: .078, .7: .062, .85: .036, 1: .014},
        belly={0: -.016, .1: -.05, .3: -.07, .5: -.062, .7: -.042, .87: -.018, 1: -.01}, mouth=[(.004, -.01), (.1, .0), (.19, -.02)], eye=(.2, -.004),
        flipper=(.28, -.04, .08, .025, 22), fin=[(.3, .046), (.45, .082), (.56, .094), (.7, .078), (.84, .036)], sea=.02, tone=.9, tail=.12, tint=(86, 92, 98)),
    "sulphur": dict(back={0: .0, .06: .022, .18: .042, .32: .058, .5: .068, .7: .056, .85: .034, 1: .014},
        belly={0: -.012, .05: -.05, .16: -.095, .32: -.105, .5: -.085, .7: -.048, .87: -.018, 1: -.01}, mouth=[(.004, .0), (.1, .012), (.19, .006), (.225, -.03)], eye=(.232, -.014),
        flipper=(.3, -.05, .1, .03, 25), fin=[(.8, .044), (.82, .058), (.83, .056), (.84, .036)], grooves=(.03, .56), pale=.35, belly_tint=(206, 176, 84), tone=.6, tail=.15, tint=(112, 126, 136)),
    "grampus": dict(back={0: .04, .02: .085, .08: .115, .2: .13, .4: .145, .6: .125, .8: .075, .92: .036, 1: .022},
        belly={0: .0, .02: -.03, .1: -.065, .3: -.105, .5: -.1, .7: -.065, .87: -.025, 1: -.014}, mouth=[(.012, -.01), (.07, -.005), (.13, .012)], eye=(.155, .032),
        flipper=(.24, -.05, .19, .05, 35), fin=[(.42, .143), (.5, .235), (.525, .238), (.52, .18), (.56, .13)], scars=True, tone=.55, tail=.17, tint=(128, 128, 128)),
    "black": dict(back={0: .045, .015: .09, .06: .12, .14: .12, .3: .13, .5: .12, .7: .085, .88: .04, 1: .02},
        belly={0: .02, .02: -.03, .08: -.055, .25: -.095, .45: -.095, .7: -.06, .87: -.024, 1: -.013}, mouth=[(.014, -.012), (.06, -.022), (.12, .0), (.145, .028)], eye=(.155, .045),
        flipper=(.22, -.05, .2, .045, 38), fin=[(.27, .128), (.34, .185), (.41, .2), (.43, .185), (.42, .15), (.45, .118)], tone=1.15, tail=.17, tint=(52, 50, 54)),
    "narwhale": dict(back={0: .03, .02: .07, .08: .1, .25: .12, .45: .125, .65: .105, .85: .055, 1: .02},
        belly={0: .0, .03: -.035, .12: -.07, .3: -.1, .5: -.1, .7: -.065, .88: -.024, 1: -.012}, mouth=[(.012, .005), (.05, .005), (.075, .018)], eye=(.095, .03),
        flipper=(.2, -.06, .09, .045, 30), horn=.42, spots=True, tone=.25, tail=.14, tint=(214, 206, 186)),
    "killer": dict(back={0: .015, .04: .05, .12: .085, .28: .115, .45: .125, .65: .1, .85: .05, 1: .022},
        belly={0: -.0, .04: -.035, .15: -.08, .35: -.115, .55: -.1, .75: -.058, .9: -.022, 1: -.013}, mouth=[(.012, .0), (.07, -.006), (.13, .012)], eye=(.15, .025),
        flipper=(.24, -.06, .14, .085, 30), fin=[(.4, .122), (.465, .29), (.485, .295), (.5, .2), (.53, .115)], patch=True, tone=1.1, tail=.18, tint=(48, 48, 52)),
    "thrasher": dict(back={0: .0, .05: .04, .15: .075, .3: .1, .5: .1, .7: .075, .85: .045, 1: .03},
        belly={0: -.012, .05: -.045, .18: -.085, .35: -.1, .55: -.082, .75: -.05, .9: -.026, 1: -.02}, mouth=[(.01, -.008), (.07, -.006), (.12, -.022)], eye=(.13, .016),
        flipper=(.24, -.055, .15, .045, 28), fin=[(.42, .1), (.5, .165), (.52, .165), (.52, .13), (.56, .096)], tone=.85, tail=.34, up=True, tint=(84, 90, 98)),
    "huzza": dict(back={0: .02, .03: .06, .1: .098, .25: .135, .42: .142, .6: .115, .8: .065, 1: .024},
        belly={0: -.0, .04: -.045, .12: -.085, .3: -.125, .5: -.115, .7: -.07, .88: -.026, 1: -.014}, mouth=[(.012, .0), (.06, -.008), (.1, .012)], eye=(.13, .032),
        flipper=(.23, -.06, .12, .05, 34), fin=[(.42, .14), (.52, .2), (.535, .198), (.56, .125)], pale=.38, tone=.8, tail=.18, tint=(86, 88, 98)),
    "algerine": dict(back={0: .0, .06: .012, .1: .02, .14: .062, .25: .1, .42: .118, .6: .1, .8: .056, 1: .022},
        belly={0: -.016, .08: -.03, .14: -.055, .3: -.095, .5: -.09, .7: -.06, .88: -.024, 1: -.013}, mouth=[(.004, -.006), (.09, -.004), (.16, .006)], eye=(.19, .026),
        flipper=(.27, -.05, .14, .045, 34), fin=[(.42, .115), (.51, .2), (.535, .202), (.53, .155), (.57, .1)], tone=1.0, tail=.17, tint=(72, 66, 62)),
    "mealy": dict(back={0: .0, .06: .014, .1: .022, .15: .052, .28: .078, .45: .085, .65: .07, .85: .036, 1: .016},
        belly={0: -.014, .08: -.026, .15: -.044, .3: -.068, .5: -.064, .7: -.042, .88: -.018, 1: -.01}, mouth=[(.004, -.006), (.09, -.003), (.15, .004)], eye=(.18, .02),
        flipper=(.27, -.03, .12, .035, 30), waist=True, tone=1.1, tail=.15, tint=(50, 50, 56)),
}


def curve(points, xs):
    return PchipInterpolator(list(points), list(points.values()))(xs)


def smooth_polygon(points, steps=10):
    """Rounds the corners of an outline, closed."""
    p = np.array(points, float)
    out = []
    for i in range(len(p)):
        a, b, c, d = (p[(i + k) % len(p)] for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, steps, endpoint=False):
            out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def engrave(name, spec, dice):
    up = 4 # Drawn large, then made small.
    w, h = CELL[0] * up, CELL[1] * up
    long = w * (0.6 if "horn" in spec else 0.74 if not spec.get("up") else 0.66)
    left, mid = w * (0.3 if "horn" in spec else 0.09), h * (0.5 if not spec.get("up") else 0.6)
    def at(x, y): return (left + x * long, mid - y * long)
    xs = np.arange(w)
    u = np.clip((xs - left) / long, 0, 1)
    top, bottom = mid - curve(spec["back"], u) * long, mid - curve(spec["belly"], u) * long
    ys = np.arange(h)[:, None]
    body = (ys >= top) & (ys <= bottom) & (xs >= left) & (xs <= left + long)
    v = np.clip((ys - top) / np.maximum(bottom - top, 1), 0, 1) # 0 on the back, 1 under the belly
    dark = np.where(body, 0.62 * np.exp(-((v - 0.16) / 0.3) ** 2) + 0.75 * np.clip((v - 0.62) / 0.38, 0, 1) ** 1.6 + 0.12, 0) * spec["tone"]
    if "pale" in spec:
        dark *= 1 - 0.75 * np.clip((v - 0.62) / 0.12, 0, 1)
    tint = np.ones((h, w, 3)) * 255.0
    color = np.array(spec["tint"], float)
    tint[body] = color
    under = np.array(spec.get("belly_tint", (224, 214, 190)), float)
    if "pale" in spec or "belly_tint" in spec:
        mix = np.clip((v - 0.62) / 0.14, 0, 1)[..., None]
        tint = np.where(body[..., None], tint * (1 - mix) + under * mix, tint)
    if spec.get("waist"): # Black above, white below, with a line like the mark in a ship's hull.
        line = 0.56 + 0.1 * np.clip((u - 0.3) / 0.5, 0, 1) - 0.75 * np.clip((0.17 - u) / 0.06, 0, 1)
        white = body & (v > line)
        dark = np.where(white, dark * 0.16, dark)
        tint[white] = (238, 230, 208)
    if "chin" in spec:
        a, b = spec["chin"]
        blot = np.exp(-(((u - (a + b) / 2) / ((b - a) / 2.6)) ** 2 + ((v - 1.0) / 0.24) ** 2))
        dark = dark * (1 - 0.8 * (blot > 0.5))
        tint[body & (blot > 0.5)] = (226, 216, 192)

    parts = [] # (outline, darkness, direction of its hatching)
    fx, fy, size, broad, angle = spec["flipper"]
    a = math.radians(angle)
    along, across = np.array([math.cos(a), -math.sin(a)]), np.array([math.sin(a), math.cos(a)])
    base = np.array([fx, fy])
    flipper = [base - along * size * 0.05, base + along * size * 0.45 + across * broad * 0.42, base + along * size * 0.85 + across * broad * 0.2,
               base + along * size, base + along * size * 0.8 - across * broad * 0.42, base + along * size * 0.35 - across * broad * 0.55]
    if "fin" in spec:
        parts.append((spec["fin"], 0.85 * spec["tone"], 0.5))
    t = spec["tail"]
    if spec.get("up"): # Raised to strike.
        flukes = [(0.965, .028), (1.02, .1), (1.03, t * .62), (1.0, t * .95), (1.06, t * .86), (1.1, t * .7), (1.2, t * .78), (1.29, t * .7), (1.17, t * .5), (1.08, .1), (1.03, -.012), (.98, -.02)]
    else:
        flukes = [(0.965, .018), (1.02, .03), (1.0 + t * .55, t * .62), (1.0 + t * .82, t * .74), (1.0 + t * .72, t * .4), (1.0 + t * .52, t * .1), (1.0 + t * .78, -t * .12), (1.0 + t * .9, -t * .34), (1.0 + t * .6, -t * .3), (1.02, -.022), (.97, -.012)]
    parts.append((flukes, 0.8 * spec["tone"], 0.35))
    parts.append(([tuple(p) for p in flipper], 0.8 * spec["tone"], 0.2))
    phase = v * 1.0
    whole = body.copy()
    outline = Image.new("L", (w, h), 0)
    pen = ImageDraw.Draw(outline)
    for points, tone, way in parts:
        shape = Image.new("L", (w, h), 0)
        poly = [tuple(at(*p)) for p in smooth_polygon(points)]
        ImageDraw.Draw(shape).polygon(poly, fill=255)
        mask = np.array(shape) > 0
        inside = distance_transform_edt(mask) if mask.any() else mask
        depth = np.clip(inside / max(inside.max(), 1), 0, 1)
        dark = np.where(mask, tone * (1.05 - 0.75 * depth), dark)
        tint[mask] = color * 0.94 if name != "narwhale" else color
        if name == "killer" and way == 0.2 or name == "hump" and way == 0.2:
            tint[mask] = color if name == "killer" else (206, 200, 186)
            dark = np.where(mask, dark * (0.45 if name == "hump" else 1), dark)
        phase = np.where(mask, (ys * 0.8 + xs * way) / 170, phase)
        whole |= mask
        pen.line(poly + [poly[0]], fill=255, width=6)
    if "horn" in spec:
        tip, root = at(-spec["horn"], .085), at(.02, .045)
        for i in range(-7, 8):
            pen.line([(tip[0], tip[1]), (root[0], root[1] + i)], fill=90 if abs(i) < 6 else 255, width=2)
        horn = Image.new("L", (w, h), 0)
        ImageDraw.Draw(horn).polygon([tip, (root[0], root[1] - 9), (root[0], root[1] + 9)], fill=255)
        mask = np.array(horn) > 0
        tint[mask] = (236, 226, 200)
        whole |= mask
        phase = np.where(mask, (xs * 1.0 + ys * 1.6) / 420, phase) # A twist
        dark = np.where(mask, 0.35, dark)
        outline.paste(0, None, horn)
    if spec.get("spots"):
        blots = gaussian_filter(dice.normal(size=(h // 4, w // 4)), 3.4)
        blots = np.array(Image.fromarray(blots / blots.std()).resize((w, h), Image.BICUBIC))
        spots = body & (blots > 0.72 + 1.1 * np.clip(v - 0.55, 0, 1))
        dark = np.where(spots, 1.15, dark)
        tint[spots] = (60, 54, 50)
    if spec.get("patch"):
        for cx, cy, rx, ry in ((.19, .06, .035, .016), (.33, -.095, .3, .045), (.62, -.045, .09, .032)):
            ex, ey = at(cx, cy)
            blot = body & ((((xs - ex) / (rx * long)) ** 2 + ((ys - ey) / (ry * long)) ** 2) < 1)
            dark = np.where(blot, dark * 0.12, dark)
            tint[blot] = (240, 232, 212)
    if "belly" and "grooves" in spec:
        a, b = spec["grooves"]
        fold = body & (u > a) & (u < b - 0.12 * (1 - v) - 0.05 * np.sin(v * 2 * math.pi * 17 * 0.5) ** 2) & (v > 0.55)
        dark = np.where(fold, np.where(np.sin(v * 2 * math.pi * 17) > 0.45, 0.95, dark * 0.6), dark)
    if "wrinkles" in spec:
        a, b = spec["wrinkles"]
        wave = np.sin((v * 13 + 0.6 * np.sin(u * 60) + 0.8 * np.sin(u * 23 + v * 5)) * 2 * math.pi)
        dark += np.where(body & (u > a) & (u < b), 0.14 * wave, 0)
    # Lines cut along the body, thicker where it is darker.
    count = 24
    cut = (np.abs(((phase * count + 0.18 * np.sin(u * 34)) % 1) - 0.5) * 2) < np.clip(dark, 0, 1.3) * 0.72
    cross = (np.abs((((xs - ys * 0.5) / 17.0) % 1) - 0.5) * 2) < np.clip(dark - 0.62, 0, 1) * 0.95
    ink = np.where(whole & (cut | cross), 1.0, 0.0)
    pen.line([(x, t_) for x, t_ in zip(xs[int(left):int(left + long)], top[int(left):int(left + long)])], fill=255, width=6)
    pen.line([(x, t_) for x, t_ in zip(xs[int(left):int(left + long)], bottom[int(left):int(left + long)])], fill=255, width=8)
    pen.line([at(0, list(spec["back"].values())[0]), at(0, list(spec["belly"].values())[0])], fill=255, width=6)
    mark = lambda points, width: pen.line([tuple(at(*p)) for p in points], fill=255, width=width, joint="curve")
    for key, width in (("mouth", 9), ("jaw", 6)):
        if key in spec:
            pts = spec[key]
            fine = np.linspace(pts[0][0], pts[-1][0], 40)
            mark(list(zip(fine, PchipInterpolator([p[0] for p in pts], [p[1] for p in pts])(fine))), width)
    if name == "sperm": # Teeth in the lower jaw
        for x in np.linspace(.075, .25, 14):
            y = np.interp(x, [.055, .16, .29], [-.03, -.045, -.03])
            pen.polygon([at(x - .004, y - .002), at(x + .004, y - .002), at(x, y - .014)], fill=0, outline=255)
    for x, y in spec.get("bonnet", []) + spec.get("knobs", []):
        r = long * (0.013 if "bonnet" in spec else 0.0065)
        cx, cy = at(x, y)
        for _ in range(9 if "bonnet" in spec else 1):
            dx, dy = (dice.normal(0, r * 0.7), dice.normal(0, r * 0.4)) if "bonnet" in spec else (0, 0)
            pen.ellipse([cx + dx - r * .5, cy + dy - r * .5, cx + dx + r * .5, cy + dy + r * .5], outline=255, width=4)
    if spec.get("scars"):
        for _ in range(26):
            x, y = dice.uniform(.08, .8), dice.uniform(-.05, .1)
            d = dice.uniform(.02, .07)
            p = [at(x, y), at(x + d, y + dice.uniform(-.03, .03))]
            ImageDraw.Draw(outline).line(p, fill=0, width=5)
            ink[int(min(p[0][1], h - 1)), int(min(p[0][0], w - 1))] = 0
    ex, ey = at(*spec["eye"])
    r = long * 0.0075
    pen.ellipse([ex - r * 2, ey - r * 1.5, ex + r * 2, ey + r * 1.5], outline=255, width=4)
    pen.ellipse([ex - r, ey - r, ex + r, ey + r], fill=255)
    ink = np.maximum(ink, np.array(outline) / 255.0)
    if "sea" in spec: # All that anybody has seen of him is his back.
        level = mid - spec["sea"] * long
        hide = np.broadcast_to(ys > level, (h, w))
        ink = np.where(hide, 0, ink)
        whole &= ~hide
        waves = Image.new("L", (w, h), 0)
        p = ImageDraw.Draw(waves)
        for i in range(12):
            y = level + 14 * i ** 1.25
            shift = dice.uniform(0, 6)
            reach = w * (0.47 - 0.016 * i)
            line = [(x, y + 10 * math.sin(x / 41 + shift) + 5 * math.sin(x / 17 + shift * 2)) for x in range(int(w / 2 - reach), int(w / 2 + reach), 8)]
            p.line(line, fill=255, width=6)
        ink = np.maximum(ink, np.array(waves) / 255.0)
    tint = np.where(whole[..., None], tint, 255.0)
    ink = np.array(Image.fromarray((ink * 255).astype(np.uint8)).resize(CELL, Image.LANCZOS), float) / 255
    tint = np.array(Image.fromarray(tint.astype(np.uint8)).resize(CELL, Image.LANCZOS), float) / 255
    return ink, 1 - (1 - tint) * 0.42


def paper(w, h, dice, tone=(233, 221, 192), spots=20):
    def cloud(size):
        x = gaussian_filter(dice.normal(size=(h, w)), size, mode="wrap")
        return x / np.abs(x).max()
    sheet = np.array(tone, float)[None, None] * (1 + 0.045 * (0.6 * cloud(60) + 0.3 * cloud(16) + 0.2 * cloud(0.8)))[..., None]
    y, x = np.mgrid[0:h, 0:w]
    fox = np.zeros((h, w))
    for _ in range(spots):
        r = dice.uniform(1.5, 6)
        fox += np.exp(-((x - dice.uniform(0, w)) ** 2 + (y - dice.uniform(0, h)) ** 2) / (2 * r * r)) * dice.uniform(0.05, 0.2)
    return sheet * (1 - fox[..., None] * np.array([0.25, 0.5, 0.9]))


def plates():
    dice = np.random.default_rng(32)
    columns, rows = 2, 7
    sheet = paper(CELL[0] * columns, CELL[1] * rows, dice, spots=60)
    for i, (name, spec) in enumerate(WHALES.items()):
        ink, tint = engrave(name, spec, dice)
        y, x = i // columns * CELL[1], i % columns * CELL[0]
        cell = sheet[y:y + CELL[1], x:x + CELL[0]]
        cell *= tint
        cell *= 1 - ink[..., None] * np.array([0.84, 0.87, 0.88])
    Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8)).save(OUT / "plates.jpg", quality=86)
    own("plates.jpg", "The fourteen whales of chapter 32, engraved")


# Maps.

def land():
    return [[(float(x), float(y)) for x, y in ring] for f in json.loads(get(LAND))["features"] for ring in ([f["geometry"]["coordinates"][0]] if f["geometry"]["type"] == "Polygon" else [p[0] for p in f["geometry"]["coordinates"]])]


# Where sperm whales went, as the book tells it and the old whaling grounds have it: [longitude, latitude]
ROADS = [
    [(-41, 36), (-30, 38), (-24, 20), (-22, 4), (-28, -14), (-38, -26), (-46, -36), (-52, -45), (-66, -57), (-80, -50), (-84, -35), (-90, -10), (-105, 0), (-130, 1), (-155, 0), (-175, 2)],
    [(-22, 4), (-6, -14), (5, -26), (18, -37), (38, -40), (51, -46), (72, -38), (92, -22), (104, -8), (106, -5), (112, 5), (119, 12), (121, 20), (132, 28), (145, 34), (160, 36), (179, 34)],
    [(145, 34), (158, 22), (170, 8), (179, 1)], [(-179, 34), (-168, 26), (-157, 18), (-140, 8), (-120, 2), (-105, 0)], [(-179, 1), (-170, 0), (-155, 0)],
    [(51, -46), (56, -26), (62, -8), (66, 6), (64, 16)],
]
NAMES = [(-160, -9, "ON THE LINE", 30), (-22, 41, "Azores", 24), (-36, -31, "Brazil Banks", 26), (56, -53, "The Crozetts", 24), (148, 41, "Off Japan", 28), (108, -15, "Straits of Sunda", 24), (-70, -63, "Cape Horn", 24),
         (22, -44, "Good Hope", 24), (-70, 38, "Nantucket", 26), (-6, -20, "St. Helena", 24), (-150, 12, "Sandwich Islands", 22), (0, 78, "Spitzbergen", 24), (-92, -7, "Gallipagos", 22)]


def globe():
    w, h = 2048, 1024
    dice = np.random.default_rng(44)
    base = paper(w, h, dice, (214, 200, 164), 60)
    up = 2
    mask = Image.new("L", (w * up, h * up), 0)
    pen = ImageDraw.Draw(mask)
    spot = lambda x, y: ((x + 180) / 360 * w * up, (90 - y) / 180 * h * up)
    rings = land()
    for ring in rings:
        pen.polygon([spot(*p) for p in ring], fill=255)
    solid = np.array(mask.resize((w, h), Image.LANCZOS), float) / 255
    away = distance_transform_edt(solid < 0.5)
    shade = np.where((solid < 0.5) & (away < 16) & (np.arange(h)[:, None] % 4 < 2), 0.5 * (1 - away / 16), 0) # Lines along the coast
    base = base * (1 - solid[..., None] * np.array([0.10, 0.2, 0.36]))
    base = base * (1 - shade[..., None] * np.array([0.7, 0.6, 0.5]))
    picture = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).resize((w * up, h * up), Image.BICUBIC)
    pen = ImageDraw.Draw(picture)
    for lon in range(-180, 181, 15):
        pen.line([spot(lon, 90), spot(lon, -90)], fill=(150, 130, 96), width=2)
    for lat in range(-75, 76, 15):
        pen.line([spot(-180, lat), spot(180, lat)], fill=(150, 130, 96) if lat else (120, 50, 36), width=2 if lat else 6)
    for ring in rings:
        pen.line([spot(*p) for p in ring] + [spot(*ring[0])], fill=(70, 52, 34), width=4)
    for road in ROADS:
        xs, ys = np.array(road, float).T
        t = np.arange(len(xs))
        fine = np.linspace(0, len(xs) - 1, len(xs) * 26)
        px, py = PchipInterpolator(t, xs)(fine), PchipInterpolator(t, ys)(fine)
        for i in range(0, len(fine) - 5, 7):
            pen.line([spot(px[j], py[j]) for j in range(i, i + 5)], fill=(122, 42, 28), width=8, joint="curve")
    for x, y, name, size in NAMES:
        pen.text(spot(x, y), name, font=font(size * 2, "serif_italic"), fill=(56, 38, 24), anchor="mm")
    pen.text(spot(-25, -72), "A GLOBE of WHALE-ROADS", font=font(68, "serif"), fill=(56, 38, 24), anchor="mm")
    picture.resize((w, h), Image.LANCZOS).save(OUT / "globe.jpg", quality=84)
    own("globe.jpg", "A globe of whale roads. Land from Natural Earth")


def chart():
    """The North Atlantic and more, in districts of five degrees, as chapter 44's note describes."""
    w, h, up = 1400, 940, 2
    dice = np.random.default_rng(16)
    base = paper(w, h, dice, (226, 213, 180), 70)
    for x in (w // 3, 2 * w // 3): # Folds
        base[:, x - 1:x + 2] *= 0.9
    base[h // 2 - 1:h // 2 + 2] *= 0.9
    picture = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).resize((w * up, h * up), Image.BICUBIC)
    pen = ImageDraw.Draw(picture)
    west, east, north, south = -95, 20, 50, -20
    x0, y0, x1, y1 = 90, 100, w * up - 90, h * up - 90
    spot = lambda x, y: (x0 + (x - west) / (east - west) * (x1 - x0), y0 + (north - y) / (north - south) * (y1 - y0))
    rings = land()
    wet = Image.new("L", picture.size, 255)
    for ring in rings:
        ImageDraw.Draw(wet).polygon([spot(*p) for p in ring], fill=0)
    wet = np.array(wet)
    ink, red = (62, 46, 32), (128, 44, 30)
    for lon in range(west, east + 1, 5):
        pen.line([spot(lon, north), spot(lon, south)], fill=(140, 118, 86), width=2)
    for lat in range(south, north + 1, 5):
        pen.line([spot(west, lat), spot(east, lat)], fill=(140, 118, 86) if lat else red, width=2 if lat else 5)
    for lon in range(west, east, 5):
        for lat in range(south, north, 5):
            cx, cy = spot(lon + 2.5, lat + 2.5)
            if wet[int(cy), int(cx)] == 0:
                continue
            l, t = spot(lon, lat + 5)
            r, b = spot(lon + 5, lat)
            step = (r - l) / 12
            for month in range(12): # Twelve columns, and three lines in each
                for line in range(3):
                    if dice.random() < 0.34:
                        x, y = l + step * (month + 0.5), t + (b - t) * (line + 0.5) / 3
                        pen.line([(x, y - 9), (x, y + 9)], fill=ink if line == 0 else red if line == 1 else (60, 78, 84), width=2)
    pen = ImageDraw.Draw(picture)
    for ring in rings:
        points = [spot(*p) for p in ring]
        pen.polygon(points, fill=(198, 180, 138))
        pen.line(points + points[:1], fill=ink, width=5)
    frame = [(0, 0, x0, picture.height), (x1, 0, picture.width, picture.height), (0, 0, picture.width, y0), (0, y1, picture.width, picture.height)]
    plain = Image.fromarray(np.clip(paper(w, h, dice, (226, 213, 180), 0), 0, 255).astype(np.uint8)).resize(picture.size)
    for box in frame:
        picture.paste(plain.crop(box), box[:2])
    pen = ImageDraw.Draw(picture)
    pen.rectangle([x0, y0, x1, y1], outline=ink, width=8)
    pen.rectangle([x0 - 16, y0 - 16, x1 + 16, y1 + 16], outline=ink, width=3)
    pen.rectangle([1980, 380, 2560, 720], fill=(228, 216, 184), outline=ink, width=4)
    for y, text, size, face in ((440, "WHALE CHART", 66, "serif"), (510, "of the Atlantic Ocean", 44, "serif_italic"), (574, "in districts of five degrees", 38, "serif_italic"),
                                (640, "Days spent.  Whales seen.", 34, "serif"), (684, "Whales that saw us first.", 34, "serif_italic")):
        pen.text((2270, y), text, font=font(size, face), fill=ink, anchor="mm")
    picture.resize((w, h), Image.LANCZOS).save(OUT / "chart.jpg", quality=82)
    own("chart.jpg", "A whale chart in districts of five degrees. Land from Natural Earth")


# Books. The gilding is in the alpha channel, so that the cloth can be any color.
SPINES = ["CETOLOGY", "SCORESBY", "BEALE", "BENNETT", "CUVIER", "LACEPEDE", "PLINY", "ALDROVANDI", "HACKLUYT", "PURCHAS", "HARRIS", "RAY", "LINNAEUS", "RONDELETIUS", "WILLOUGHBY", "GESNER",
          "ARTEDI", "SIBBALD", "BRISSON", "HUNTER", "OWEN", "BROWNE", "COLNETT", "MACY", "CHEEVER", "JONAH", "JOB", "FISHES", "OIL", "LEXICON", "VOYAGES", "SERMONS"]


def spines():
    cw, ch = 64, 256
    dice = np.random.default_rng(9)
    sheet = np.zeros((ch * 4, cw * 8, 4))
    for i, title in enumerate(SPINES):
        grain = gaussian_filter(dice.normal(size=(ch, cw)), 0.8)
        worn = gaussian_filter(dice.normal(size=(ch, cw)), 6)
        shade = 0.82 + 0.05 * grain / grain.std() + 0.05 * worn / worn.std()
        gilt = Image.new("L", (cw * 4, ch * 4), 0)
        pen = ImageDraw.Draw(gilt)
        style = i % 4
        if style == 0: # Raised bands
            for y in (0.16, 0.36, 0.62, 0.84):
                band = np.exp(-((np.arange(ch) / ch - y) / 0.011) ** 2)
                shade = shade * (1 + 0.25 * band[:, None]) * (1 - 0.35 * np.exp(-((np.arange(ch) / ch - y - 0.022) / 0.01) ** 2))[:, None]
                pen.line([(0, (y - 0.02) * ch * 4), (cw * 4, (y - 0.02) * ch * 4)], fill=200, width=4)
        elif style == 1:
            for y in (0.05, 0.07, 0.93, 0.95):
                pen.line([(0, y * ch * 4), (cw * 4, y * ch * 4)], fill=220, width=6)
        elif style == 2: # A paper label
            pen.rectangle([0, 0.03 * ch * 4, cw * 4, 0.05 * ch * 4], fill=150)
        label = Image.new("L", (int(ch * 4 * 0.42), cw * 4), 0)
        size = 150
        while font(size, "serif_bold").getlength(title) > label.width - 20:
            size -= 6
        ImageDraw.Draw(label).text((label.width / 2, label.height / 2), title, font=font(size, "serif_bold"), fill=255, anchor="mm")
        gilt.paste(255, (0, int(ch * 4 * 0.14)), label.rotate(-90, expand=True)) if style != 0 else gilt.paste(255, (0, int(ch * 4 * 0.38)), label.rotate(-90, expand=True).resize((cw * 4, int(ch * 4 * 0.22))))
        mask = np.array(gilt.resize((cw, ch), Image.LANCZOS), float) / 255 * (0.55 + 0.45 * (worn > -worn.std()))
        edge = np.linspace(-1, 1, cw)
        shade = shade * (1 - 0.35 * np.abs(edge) ** 3)
        shade[-6:] *= 0.8
        y, x = i // 8 * ch, i % 8 * cw
        sheet[y:y + ch, x:x + cw, :3] = np.clip(shade, 0, 1)[..., None] * 255
        sheet[y:y + ch, x:x + cw, 3] = np.clip(mask, 0, 1) * 255
    # Half of it is enough: spines are small.
    Image.fromarray(sheet.astype(np.uint8), "RGBA").save(OUT / "spines.png", optimize=True)
    own("spines.png", "The backs of thirty-two books")


def flags():
    """The usher's handkerchief. The flags are cheerful and mostly wrong, as on the best souvenirs."""
    cell, columns, rows = 84, 7, 7
    side = cell * columns + 52
    picture = Image.new("RGB", (side, side), (196, 60, 48))
    pen = ImageDraw.Draw(picture)
    pen.rectangle([14, 14, side - 15, side - 15], fill=(226, 214, 186))
    dice = np.random.default_rng(49)
    inks = [(176, 52, 44), (40, 62, 108), (228, 218, 194), (206, 164, 62), (58, 104, 74), (32, 32, 36), (108, 156, 176)]
    for i in range(columns * rows):
        x, y = 30 + i % columns * cell, 34 + i // columns * cell
        w, h = cell - 10, 54
        a, b, c = (inks[j] for j in dice.permutation(len(inks))[:3])
        kind = i % 6
        if kind == 0:
            for j, ink in enumerate((a, b, c)): pen.rectangle([x, y + h * j // 3, x + w, y + h * (j + 1) // 3], fill=ink)
        elif kind == 1:
            for j, ink in enumerate((a, b, c)): pen.rectangle([x + w * j // 3, y, x + w * (j + 1) // 3, y + h], fill=ink)
        elif kind == 2:
            pen.rectangle([x, y, x + w, y + h], fill=a)
            pen.rectangle([x + 20, y, x + 30, y + h], fill=b); pen.rectangle([x, y + 22, x + w, y + 32], fill=b)
        elif kind == 3:
            pen.rectangle([x, y, x + w, y + h], fill=a); pen.ellipse([x + w / 2 - 16, y + h / 2 - 16, x + w / 2 + 16, y + h / 2 + 16], fill=b)
        elif kind == 4:
            for j in range(7): pen.rectangle([x, y + h * j // 7, x + w, y + h * (j + 1) // 7], fill=a if j % 2 == 0 else c)
            pen.rectangle([x, y, x + w * 0.42, y + h * 4 // 7], fill=b)
        else:
            pen.rectangle([x, y, x + w, y + h], fill=a); pen.line([x, y, x + w, y + h], fill=b, width=10); pen.line([x, y + h, x + w, y], fill=b, width=10)
        pen.rectangle([x, y, x + w, y + h], outline=(70, 52, 40), width=1)
    weave = 1 + 0.05 * dice.normal(size=(side, side, 1))
    worn = gaussian_filter(dice.normal(size=(side, side)), 30)
    faded = np.array(picture, float) * weave * 0.86 + 24 + 12 * (worn / np.abs(worn).max())[..., None]
    Image.fromarray(np.clip(faded, 0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(OUT / "flags.jpg", quality=84)
    own("flags.jpg", "A handkerchief of flags")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for job in sys.argv[1:] or ["prints", "plates", "globe", "chart", "spines", "flags"]:
        globals()[job]()
