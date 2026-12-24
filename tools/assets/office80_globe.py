#!/usr/bin/env python3
"""Draws the 1986 globe in Brandt's office from Natural Earth's countries (public domain).

  tools/assets/office80_globe.py ne_110m_admin_0_countries.geojson

It writes the picture for the globe and data/office80/globe.json, which says what is where:
one row for each degree of latitude from the north, as [width, name number] runs.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, FINE = 2048, 1024, 2
SOVIET = "Russia Ukraine Belarus Kazakhstan Uzbekistan Turkmenistan Kyrgyzstan Tajikistan Moldova Lithuania Latvia Estonia Armenia Azerbaijan Georgia".split()
THEN = {**{n: "Soviet Union" for n in SOVIET}, "Czechia": "Czechoslovakia", "Slovakia": "Czechoslovakia",
        **{n: "Yugoslavia" for n in ("Slovenia", "Croatia", "Bosnia and Herz.", "Serbia", "Montenegro", "Kosovo", "North Macedonia")},
        "Dem. Rep. Congo": "Zaire", "Myanmar": "Burma", "Namibia": "South West Africa", "eSwatini": "Swaziland", "S. Sudan": "Sudan",
        "Eritrea": "Ethiopia", "Somaliland": "Somalia", "N. Cyprus": "Cyprus", "Palestine": "West Bank", "Timor-Leste": "Timor",
        "W. Sahara": "Western Sahara", "Côte d'Ivoire": "Ivory Coast", "Germany": "West Germany", "Dominican Rep.": "Dominican Republic",
        "Central African Rep.": "Central African Republic", "Eq. Guinea": "Equatorial Guinea", "Solomon Is.": "Solomon Islands",
        "Falkland Is.": "Falkland Islands", "Fr. S. Antarctic Lands": "Kerguelen Islands", "United States of America": "United States"}
EAST = [(10.9, 53.95), (11.6, 53.1), (10.6, 52.4), (11.0, 51.5), (9.95, 50.8), (10.6, 50.3), (12.1, 50.3), (12.5, 50.4), (15.1, 50.9), (14.8, 52.6), (14.4, 53.9), (13.4, 54.8), (12, 54.6)]
PAINTS = ["#d9b36c", "#c98a63", "#a9b479", "#d8c98d", "#b9877e", "#8fa889", "#d4a08a", "#c2b06a", "#9db3a5", "#cfa35c"]
ISLAND = (-17.0, -26.07)  # 26 South, 17 West. Nothing is there.


def rings(shape):
    many = shape["coordinates"] if shape["type"] == "MultiPolygon" else [shape["coordinates"]]
    return [polygon[0] for polygon in many]


def main():
    places = {}
    for feature in json.load(open(sys.argv[1], encoding="utf-8"))["features"]:
        name = feature["properties"]["NAME"]
        places.setdefault(THEN.get(name, name), []).extend(rings(feature["geometry"]))
    names = ["", "an island"] + sorted(places) + ["East Germany"]
    width, height = W * FINE, H * FINE
    here = Image.new("L", (width, height))
    pen = ImageDraw.Draw(here)
    spot = lambda p: ((p[0] + 180) / 360 * width, (90 - p[1]) / 180 * height)
    for name, shapes in places.items():
        for shape in shapes:
            pen.polygon([spot(p) for p in shape], fill=names.index(name))
    east = Image.new("L", (width, height))
    ImageDraw.Draw(east).polygon([spot(p) for p in EAST], fill=1)
    index = np.array(here)
    index[(np.array(east) == 1) & (index == names.index("West Germany"))] = names.index("East Germany")
    here = Image.fromarray(index)
    pen = ImageDraw.Draw(here)
    shore = [(-1.1, .2), (-.7, .75), (-.1, .6), (.3, .95), (.9, .5), (.75, -.1), (1.15, -.5), (.4, -.8), (0, -.55), (-.6, -.85), (-.95, -.3)]
    pen.polygon([spot((ISLAND[0] + x, ISLAND[1] + y)) for x, y in shore], fill=1)
    index = np.array(here)

    # The picture: paper colors, a darker shore, borders and lines every 15 degrees.
    sea = np.array([126, 152, 150], float)
    picture = np.tile(sea, (height, width, 1))
    for number, name in enumerate(names):
        if number:
            paint = PAINTS[(number * 7 + number // 10) % len(PAINTS)]
            picture[index == number] = [int(paint[i:i + 2], 16) for i in (1, 3, 5)]
    land = Image.fromarray(((index > 0) * 255).astype("uint8"))
    near = np.array(land.filter(ImageFilter.GaussianBlur(16)), float) / 255
    picture -= ((near * (index == 0)) * 60)[..., None]
    edge = np.zeros(index.shape, bool)
    edge[1:] |= index[1:] != index[:-1]
    edge[:, 1:] |= index[:, 1:] != index[:, :-1]
    edge = np.array(Image.fromarray((edge * 255).astype("uint8")).filter(ImageFilter.MaxFilter(3))) > 0
    picture[edge] = picture[edge] * 0.45 + np.array([40, 26, 14])
    out = Image.fromarray(np.clip(picture, 0, 255).astype("uint8"))
    pen = ImageDraw.Draw(out, "RGBA")
    for degrees in range(-180, 180, 15):
        x = (degrees + 180) / 360 * width
        pen.line([(x, 0), (x, height)], fill=(60, 50, 35, 70), width=2)
    for degrees in range(-75, 90, 15):
        y = (90 - degrees) / 180 * height
        pen.line([(0, y), (width, y)], fill=(60, 50, 35, 160 if degrees == 0 else 70), width=5 if degrees == 0 else 2)

    def write(text, lon, lat, points, ink, font="serif", stretch=0):
        face = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), points * FINE)
        gap = stretch * FINE
        long = sum(pen.textlength(c, font=face) + gap for c in text) - gap
        x, y = spot((lon, lat))
        x -= long / 2
        for letter in text:
            pen.text((x, y), letter, font=face, fill=ink, anchor="lm")
            x += pen.textlength(letter, font=face) + gap
    blue = (34, 58, 66, 230)
    for text, lon, lat, points, stretch in (("NORTH ATLANTIC", -42, 33, 15, 3), ("OCEAN", -42, 28.5, 15, 5), ("SOUTH ATLANTIC", -14, -16, 14, 2), ("OCEAN", -14, -20, 14, 4),
            ("NORTH PACIFIC OCEAN", -160, 24, 16, 5), ("SOUTH PACIFIC OCEAN", -125, -32, 16, 5), ("INDIAN OCEAN", 78, -22, 16, 5), ("ARCTIC OCEAN", 0, 80, 11, 6), ("SOUTHERN OCEAN", 60, -60, 12, 6)):
        write(text, lon, lat, points, blue, "serif", stretch)
    ink = (48, 30, 16, 235)
    for text, lon, lat, points, stretch in (("CANADA", -105, 58, 15, 9), ("UNITED STATES", -98, 40, 13, 3), ("BRAZIL", -52, -10, 14, 6), ("SOVIET UNION", 95, 62, 17, 14), ("CHINA", 102, 35, 14, 7),
            ("AUSTRALIA", 134, -25, 14, 6), ("INDIA", 79, 22, 9, 3), ("ANTARCTICA", 40, -80, 12, 12), ("GREENLAND", -41, 74, 9, 4), ("ARGENTINA", -65, -36, 7, 1), ("ALGERIA", 3, 28, 8, 2),
            ("SUDAN", 30, 14, 8, 2), ("ZAIRE", 23, -3, 9, 3), ("SAUDI ARABIA", 45, 24, 7, 0), ("IRAN", 54, 33, 8, 2), ("MEXICO", -102, 24, 8, 1), ("MONGOLIA", 104, 47, 8, 2), ("LIBYA", 17, 27, 8, 2)):
        write(text, lon, lat, points, ink, "serif_bold", stretch)
    write("I. V.", ISLAND[0] + 4.2, ISLAND[1] - .1, 6, (90, 24, 20, 255), "serif")
    # Age: mottled varnish.
    out = out.resize((W, H), Image.LANCZOS)
    dice = np.random.default_rng(4)
    stain = np.array(Image.fromarray(dice.integers(0, 255, (16, 32)).astype("uint8")).resize((W, H), Image.BICUBIC), float) / 255 - .5
    aged = np.array(out, float) * np.array([1.0, .95, .82]) + stain[..., None] * 22 + dice.normal(0, 2, (H, W, 1))
    Image.fromarray(np.clip(aged, 0, 255).astype("uint8")).save(ROOT / "art/textures/office80_brandt/globe.jpg", quality=86)

    rows = []
    for degree in range(180):
        y = int((degree + .5) / 180 * height)
        line = [int(index[y, int((x + .5) / 360 * width)]) for x in range(360)]
        runs = []
        for number in line:
            if runs and runs[-1][1] == number:
                runs[-1][0] += 1
            else:
                runs.append([1, number])
        rows.append(runs)
    lines = ",\n".join("    " + json.dumps(row, separators=(",", ":")) for row in rows)
    text = '{\n  "names": %s,\n  "rows": [\n%s\n  ]\n}\n' % (json.dumps(names, ensure_ascii=False), lines)
    (ROOT / "data/office80/globe.json").write_text(text, encoding="utf-8")


main()
