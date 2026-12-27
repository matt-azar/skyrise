#!/usr/bin/env python3
"""Draws the rover's chart of the land around the moon base, and lays out its flagged course.

  tools/assets/moon_rover.py && tools/assets/compress.py art/textures/moon_rover

It writes art/textures/moon_rover/chart.png, from the heights that tools/moon/terrain.py made, panel.png,
the face of the instrument panel, whose dots MoonRoverPanel counts in, and
wear.png, wire.png, web_normal.png and quilt_normal.png for the
materials in art/materials/moon_rover_*.tres, and data/moon/moon_rover.json: the course's gates, each [x, z, x and z of the way through].
"""
import json
import math
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

R = Path(__file__).resolve().parents[2]
N, CELL = 1025, 0.6
SIZE = 1024 # Dots across the chart, which shows 600 m.
SPAN = 600.0
# Where the course goes, past rims and rocks and once through a crater. It ends where it begins.
WAY = [(-6, 36), (20.7, 38.8), (37.1, 28.4), (50, 17.4), (54.7, 9.8), (63, 3.7), (85.2, -1), (95.1, -14.1), (102.9, -36.4), (105.2, -57.1), (98.8, -72), (81.3, -81), (66.7, -81.8), (48.1, -83), (22.5, -79.3), (6, -84.5), (-14, -91), (-40.9, -92.3),
    (-67.5, -83.4), (-79, -54.5), (-64.3, -24.7), (-57.3, 6), (-31.3, 21.7)]
GATE_EVERY = 33.0
NAMES = {"base": "BASE", "home_pad": "HOME PAD", "far_pad": "FAR PAD", "rim_pad": "RIM PAD", "probe": "PROSPECTOR 4", "chairs": "SUPPER HILL", "house_rock": "HOUSE ROCK",
         "well": "THE WELL", "instruments": "INSTRUMENTS", "golf_tee": "TEE", "earth_set": "NW CRATER", "array": "ARRAY"}


def course():
    """A smooth loop through WAY, as points 1 m apart."""
    p, out = np.array(WAY, float), []
    for i in range(len(p)):
        a, b, c, d = (p[(i + k - 1) % len(p)] for k in range(4))
        for t in np.linspace(0, 1, 60, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    out = np.array(out + [out[0]])
    along = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(out, axis=0).T))])
    even = np.arange(0, along[-1], 1.0)
    return np.stack([np.interp(even, along, out[:, k]) for k in (0, 1)], 1)


def to_dots(x, z):
    return (x / SPAN + 0.5) * SIZE, (z / SPAN + 0.5) * SIZE


def chart(h, path, gates):
    """In the manner of the Air Force's lunar charts: tinted land shaded from the west, with contours."""
    a = (np.arange(SIZE) + 0.5) / SIZE * SPAN - SPAN / 2
    I, J = np.meshgrid(a / CELL + N // 2, a / CELL + N // 2, indexing="ij")
    land = ndimage.map_coordinates(ndimage.gaussian_filter(h, 0.8), [I, J], order=1)
    gz, gx = np.gradient(land, SPAN / SIZE)
    shade = np.clip((0.55 - gx * -0.75 - gz * -0.35) / np.sqrt(1 + gx * gx + gz * gz) / 0.72, 0, 1.45)
    low, high = np.array([0.60, 0.62, 0.55]), np.array([0.93, 0.89, 0.77])
    k = np.clip((land + 12) / 24, 0, 1)[..., None]
    rgb = (low * (1 - k) + high * k) * (0.35 + 0.65 * shade[..., None])
    for step, dark in ((2, 0.16), (10, 0.34)):
        level = land / step
        slope = np.hypot(*np.gradient(level)) + 1e-6
        line = np.clip(1.1 - np.abs(level - np.round(level)) / slope, 0, 1) * (slope > 0.004)
        rgb = rgb * (1 - dark * line[..., None]) + np.array([0.45, 0.27, 0.15]) * dark * line[..., None]
    img = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
    pen = ImageDraw.Draw(img)
    for v in range(-300, 301, 50):
        for seg in ((v, -300, v, 300), (-300, v, 300, v)):
            pen.line([to_dots(*seg[:2]), to_dots(*seg[2:])], fill=(94, 112, 100), width=1)
    cx, cz = to_dots(0, 0)
    for r, color in ((289, (190, 74, 26)),):
        q = r / SPAN * SIZE
        pen.ellipse([cx - q, cz - q, cx + q, cz + q], outline=color, width=4)
    dots = [to_dots(*q) for q in path]
    for i in range(0, len(dots), 8):
        pen.line(dots[i:i + 5], fill=(200, 78, 24), width=4)
    base = [(-18, -11), (-6, -11), (-6, -12), (6, -12), (6, -11), (18, -11), (18, 7), (1.7, 7), (1.7, 10.5), (-1.7, 10.5), (-1.7, 7), (-18, 7)]
    pen.polygon([to_dots(*q) for q in base], fill=(38, 44, 42))
    font = ImageFont.truetype(str(R / "art/fonts/sign.ttf"), 23)
    places = json.loads((R / "data/moon/rocks.json").read_text())["places"]
    for id, name in NAMES.items():
        x, z = to_dots(places[id][0], places[id][2])
        if id != "base":
            pen.ellipse([x - 6, z - 6, x + 6, z + 6], fill=(30, 34, 33), outline=(240, 235, 215), width=2)
        wide = pen.textlength(name, font=font)
        left = min(max(x - wide / 2, 8), SIZE - wide - 8)
        pen.text((left, z - 34 if id != "base" else z - 48), name, font=font, fill=(22, 26, 25), stroke_width=3, stroke_fill=(232, 227, 205))
    out = R / "art/textures/moon_rover/chart.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)


def panel():
    """Enamel, dials and engraved words. Needles and numbers are added in the game."""
    k = 2 # Drawn larger, then made smaller, which smooths it.
    w, h = 1280, 816
    img = Image.new("RGB", (w * k, h * k), (143, 163, 146))
    pen = ImageDraw.Draw(img)
    ink, cream, orange, dark = (24, 30, 28), (240, 236, 218), (214, 88, 30), (18, 21, 20)
    font = lambda size, id="sign": ImageFont.truetype(str(R / f"art/fonts/{id}.ttf"), size * k)
    box = lambda x0, y0, x1, y1, r, fill, line=None, wide=0: pen.rounded_rectangle([x0 * k, y0 * k, x1 * k, y1 * k], r * k, fill, line, wide * k)
    say = lambda x, y, text, size, fill=ink, anchor="mm": pen.text((x * k, y * k), text, font=font(size), fill=fill, anchor=anchor)
    box(8, 8, w - 8, h - 8, 26, None, (110, 128, 113), 4)
    for x in (34, w - 34):
        for y in (34, h - 34):
            pen.ellipse([(x - 13) * k, (y - 13) * k, (x + 13) * k, (y + 13) * k], fill=(180, 185, 187), outline=(90, 95, 95), width=2 * k)
            pen.line([(x - 8) * k, (y - 6) * k, (x + 8) * k, (y + 6) * k], fill=(70, 74, 74), width=3 * k)
    say(80, 48, "BUTTERCUP", 44, anchor="lm")
    say(690, 48, "STILLWATER STATION", 24, anchor="rm")
    box(30, 84, 690, 744, 14, dark, (74, 86, 78), 5) # Behind the map
    for cx, title in ((850, "KM / H"), (1110, "BEACON")):
        cy = 226
        pen.ellipse([(cx - 126) * k, (cy - 126) * k, (cx + 126) * k, (cy + 126) * k], fill=(180, 185, 187))
        pen.ellipse([(cx - 116) * k, (cy - 116) * k, (cx + 116) * k, (cy + 116) * k], fill=dark)
        say(cx, 76, title, 26)
        if cx == 850:
            for i in range(0, 41, 2):
                a = math.radians(-225 + 270 * i / 40)
                inner = 86 if i % 10 == 0 else 98
                pen.line([((cx + math.cos(a) * r) * k, (cy + math.sin(a) * r) * k) for r in (inner, 110)], fill=orange if i > 32 else cream, width=(6 if i % 10 == 0 else 3) * k)
                if i % 10 == 0:
                    say(cx + math.cos(a) * 64, cy + math.sin(a) * 64, str(i), 30, cream)
        else:
            for i in range(0, 360, 10):
                a = math.radians(i - 90)
                pen.line([((cx + math.cos(a) * r) * k, (cy + math.sin(a) * r) * k) for r in (90 if i % 30 == 0 else 100, 110)], fill=cream, width=(5 if i % 90 == 0 else 3) * k)
            say(cx - 66, cy, "L", 30, cream), say(cx + 66, cy, "R", 30, cream), say(cx, cy + 68, "BACK", 20, cream)
            pen.polygon([(cx * k, (cy - 84) * k), ((cx - 12) * k, (cy - 60) * k), ((cx + 12) * k, (cy - 60) * k)], fill=orange)
    for x0, y0, x1, title in ((730, 392, 1230, ""), (730, 484, 972, "TO GO, METERS"), (988, 484, 1230, "COURSE CLOCK"), (730, 594, 972, "KILOMETERS"), (988, 594, 1230, "LAST JUMP, METERS")):
        box(x0, y0, x1, y0 + 68, 8, (12, 15, 13), (92, 106, 96), 4)
        if title:
            say((x0 + x1) / 2, y0 + 84, title, 20)
    for x, title in ((800, "LAMPS"), (980, "BEACON"), (1150, "MAP")):
        say(x, 782, title, 22)
    say(360, 774, "CONNECT THE CHARGING CABLE AFTER EACH TRIP", 20)
    img.resize((w, h), Image.LANCZOS).save(R / "art/textures/moon_rover/panel.png")


def leaning(high, strength):
    """A normal map of a repeating height, as red and green from 0 to 1."""
    dx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * strength
    dy = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * strength
    long = np.sqrt(dx * dx + dy * dy + 1)
    return -dx / long * 0.5 + 0.5, dy / long * 0.5 + 0.5, 1 / long * 0.5 + 0.5


def surfaces():
    """Smudged paint, woven wire, webbing and quilted cloth. All repeat."""
    n = 512
    dice = np.random.default_rng(69)
    y, x = np.mgrid[0:n, 0:n] / n
    out = R / "art/textures/moon_rover"
    save = lambda name, *parts: Image.fromarray((np.clip(np.stack(parts, -1), 0, 1) * 255).astype(np.uint8)).save(out / name, optimize=True)
    def cloudy(size):
        q = ndimage.gaussian_filter(dice.standard_normal((n, n)), size, mode="wrap")
        return q / q.std()
    smudge = 0.5 + 0.13 * cloudy(28) + 0.10 * cloudy(9) + 0.05 * cloudy(2.5)
    grain = 0.5 + 0.12 * cloudy(1.0) + 0.14 * cloudy(16)
    scratches = np.zeros((n, n))
    for _ in range(150):
        a, long = dice.uniform(0, 2 * np.pi), int(dice.uniform(12, 90))
        at = dice.uniform(0, n, 2)[:, None] + np.outer((np.sin(a), np.cos(a)), np.arange(0, long, 0.5)) + np.sin(np.arange(0, long, 0.5) / 30) * 2
        scratches[at[0].astype(int) % n, at[1].astype(int) % n] = dice.uniform(0.3, 1)
    save("wear.png", smudge, grain, ndimage.gaussian_filter(scratches, 0.6, mode="wrap") * 1.6)
    # Wire at 45 degrees both ways, over and under. A repeat is 8 wires.
    k = 8
    a, b = (x + y) * k, (x - y) * k
    da, db = np.abs((a + 0.5) % 1 - 0.5), np.abs((b + 0.5) % 1 - 0.5)
    wide = 0.17
    over = np.where((np.floor(a + 0.5) + np.floor(b + 0.5)) % 2 == 0, 1, -1)
    round_ = lambda d: np.sqrt(np.clip(1 - (d / wide) ** 2, 0, 1))
    high_a, high_b = np.where(da < wide, round_(da) + 0.35 * over * np.cos(np.pi * db), 0), np.where(db < wide, round_(db) - 0.35 * over * np.cos(np.pi * db * 0), 0)
    high = np.maximum(high_a, high_b)
    near = np.clip(1 - np.minimum(da, db) / wide * 0.55, 0, 1)
    red, green, _ = leaning(ndimage.gaussian_filter(high, 0.8, mode="wrap"), 4.0)
    save("wire.png", red, green, near)
    # Webbing: a herringbone of thick thread.
    zig = np.abs((x * 4) % 1 - 0.5) * 2
    thread = 0.5 + 0.5 * np.sin(2 * np.pi * (y * 24 + zig * 3))
    save("web_normal.png", *leaning(ndimage.gaussian_filter(thread, 1.2, mode="wrap") + 0.05 * cloudy(1.2), 2.2))
    # Quilting: squares sewn through, with cloth between that never lies quite flat.
    u, v = np.abs((x * 4) % 1 - 0.5) * 2, np.abs((y * 4) % 1 - 0.5) * 2
    puff = (1 - u ** 6) ** 0.5 * (1 - v ** 6) ** 0.5
    stitch = np.where((np.maximum(u, v) > 0.965) & ((np.sin((x + y) * 2 * np.pi * 40)) > -0.3), -0.10, 0)
    creased = 0.045 * cloudy(5) * (0.4 + np.maximum(u, v)) + 0.02 * cloudy(2)
    knit = 0.012 * np.sin(2 * np.pi * x * 128) * np.sin(2 * np.pi * y * 128)
    save("quilt_normal.png", *leaning(ndimage.gaussian_filter(puff + stitch + creased, 1.0, mode="wrap") + knit, 6.5))


def main():
    h = np.frombuffer(zlib.decompress((R / "data/moon/near.bin").read_bytes()), "<f4").reshape(N, N)
    path = course()
    count = round(len(path) / GATE_EVERY)
    gates = []
    for i in range(count):
        k = round(i * len(path) / count)
        way = path[(k + 2) % len(path)] - path[k - 2]
        way /= math.hypot(*way)
        gates.append([round(float(v), 3) for v in (*path[k], *way)])
    (R / "data/moon/moon_rover.json").write_text('{\n  "meters": %d,\n  "gates": [\n    %s\n  ]\n}\n' % (len(path), ",\n    ".join(map(json.dumps, gates))))
    chart(h, path, gates)
    panel()
    surfaces()
    rocks = json.loads((R / "data/moon/rocks.json").read_text())["rocks"]
    near = [(q[:3], round(float(np.min(np.hypot(*(path - q[:2]).T))), 1)) for q in rocks if q[2] > 0.45 and np.min(np.hypot(*(path - q[:2]).T)) < 3]
    y = ndimage.map_coordinates(h, [path[:, 1] / CELL + N // 2, path[:, 0] / CELL + N // 2], order=1)
    fall = np.abs(np.diff(ndimage.uniform_filter1d(y, 3)))
    print("steep:", [(int(i), [round(float(v)) for v in path[i]], round(float(fall[i]), 2)) for i in range(1, len(fall) - 1) if fall[i] > 0.3 and fall[i] == max(fall[max(i - 6, 0):i + 7])])
    print(len(path), "m", len(gates), "gates; rocks in the way:", near, "steepest", round(float(np.max(np.abs(np.diff(y)))), 2), "low", y.min(), "high", y.max())


if __name__ == "__main__":
    main()
