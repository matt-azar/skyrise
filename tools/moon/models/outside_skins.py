#!/usr/bin/env python3
"""Draws the surfaces of the moon base's outside, for surface_paint.gdshader.

  python3 tools/moon/models/outside_skins.py

Each picture in art/textures/moon_outside/ tiles, and holds the slope along u and v in red and
green (0.5 is level) and in blue how much lighter or darker the paint is (0.5 is as it is).
  panel    2 m: aluminum sheets over the hull, against small meteorites, with their rivets
  quilt    1.2 m: a blanket of beta cloth, stitched in squares
  foil     0.6 m: crumpled foil
  ribbed   1 m: corrugated metal, in lapped sheets
  worn     1 m: scratches, scuffs and smears on anything else
stencil.webp has the words and numbers painted on the hull, in white on black.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

R = Path(__file__).resolve().parents[3]
OUT = R / "art/textures/moon_outside"
dice = np.random.default_rng(1966)


def soft(n, sigma, seed=None):
    """Tiling noise around 0, about 1 high."""
    a = ndimage.gaussian_filter(dice.standard_normal((n, n)), sigma, mode="wrap")
    return a / a.std()


def store(name, h, tone, size, strength=1.0):
    """`h` in meters. The first axis is v, which runs down the picture."""
    n = h.shape[0]
    cell = size / n
    gu = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * cell) * strength
    gv = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * cell) * strength
    up = 1 / np.sqrt(1 + gu * gu + gv * gv)
    out = np.stack([-gu * up * .5 + .5, -gv * up * .5 + .5, tone], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype(np.uint8), "RGB").save(OUT / f"{name}.webp", quality=93, method=6)


def streaks(n, down, wide, count, reach):
    """Soft dark runs down from random places."""
    a = np.zeros((n, n))
    for _ in range(count):
        a[dice.integers(n), dice.integers(n)] = dice.uniform(.4, 1)
    a = ndimage.gaussian_filter1d(a, wide, axis=1, mode="wrap")
    tail = np.exp(-np.arange(n) / reach) if down else np.ones(1)
    a = np.real(np.fft.ifft(np.fft.fft(a, axis=0) * np.fft.fft(tail)[:, None], axis=0))
    return a / a.max()


def panel():
    n, size = 1024, 2.0
    px = n / size
    h, tone = np.zeros((n, n)), np.full((n, n), .5)
    y, x = np.mgrid[0:n, 0:n] / px
    rows = [(0.0, .62), (.62, .76), (1.38, .62)]
    for k, (top, high) in enumerate(rows):
        shift = .5 if k == 1 else 0.0
        for col in range(2):
            wide = 1.0
            cx, cy = (shift + col + .5) % 2, top + high / 2
            dx = np.abs((x - cx + 1) % 2 - 1) - (wide / 2)
            dy = np.abs((y - cy + 1) % 2 - 1) - (high / 2)
            r = .028
            qx, qy = dx + r, dy + r
            edge = np.minimum(np.maximum(qx, qy), 0) + np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - r # Below 0 inside
            inside = edge < -.0045
            h += np.where(inside, .0035 * np.clip((-edge - .0045) / .006, 0, 1), 0)
            # A sheet is never quite flat between its rivets.
            bow = np.clip(1 - ((x - cx + 1) % 2 - 1) ** 2 / .25, 0, 1) * np.clip(1 - ((y - cy + 1) % 2 - 1) ** 2 / (high / 2) ** 2, 0, 1)
            h += np.where(inside, bow * dice.uniform(-.004, .006), 0)
            tone += np.where(inside, dice.uniform(-.035, .035), 0)
            tone -= np.where(~inside & (edge < .001), .22, 0)
            # Rivets, 28 mm in from the edge.
            for ex in np.arange(-.45, .4501, .075):
                for ey in (-high / 2 + .028, high / 2 - .028): rivet(h, tone, px, cx + ex, cy + ey)
            for ey in np.arange(-high / 2 + .028 + .07, high / 2 - .06, .07):
                for ex in (-.472, .472): rivet(h, tone, px, cx + ex, cy + ey)
    # One hatch for the pipes behind, with its four turning screws.
    cx, cy = .5, 1.69
    d = np.maximum(np.abs(x - cx) - .15, np.abs(y - cy) - .11)
    h += np.where(np.abs(d) < .003, -.003, 0) + np.where(d < -.003, .001, 0)
    tone -= np.where(np.abs(d) < .003, .2, 0)
    for sx in (-1, 1):
        for sy in (-1, 1): rivet(h, tone, px, cx + sx * .125, cy + sy * .085, .010)
    h += soft(n, 60) * .0009 + soft(n, 16) * .00012
    tone += soft(n, 40) * .014 + soft(n, 5) * .007 + soft(n, 1.2) * .006
    tone -= streaks(n, True, 3, 260, 70) * .11 + streaks(n, True, 14, 30, 200) * .06
    store("panel", h, tone, size)


def rivet(h, tone, px, x, y, r=.0062):
    n = h.shape[0]
    k = int(r * px * 1.8) + 2
    ii, jj = np.arange(int(y * px) - k, int(y * px) + k + 1), np.arange(int(x * px) - k, int(x * px) + k + 1)
    d = np.hypot(*np.meshgrid(jj / px - x, ii / px - y)) / r
    at = np.ix_(ii % n, jj % n)
    h[at] += .0022 * np.sqrt(np.clip(1 - d * d, 0, 1))
    tone[at] -= .10 * np.exp(-((d - 1.15) / .3) ** 2)


def quilt():
    n, size = 1024, 1.2
    y, x = np.mgrid[0:n, 0:n] / n * size
    a, b = .30, .20
    warp = soft(n, 70) * .0035
    u, v = np.abs(((x + warp) / a) % 1 - .5) * 2, np.abs(((y + warp.T) / b) % 1 - .5) * 2 # 0 in the middle of a square, 1 at its stitches
    puff = (1 - u ** 3.2) * (1 - v ** 3.2)
    h = .017 * puff ** .55
    # Creases run out from the stitches.
    crease = np.abs(soft(n, (5, 22))) + np.abs(soft(n, (22, 5)))
    h -= .0011 * crease * (1 - puff * .6) + .0008 * np.abs(soft(n, 9))
    h += soft(n, 120) * .003
    seam = np.exp(-((1 - np.maximum(u * 1.0, v)) / .035) ** 2)
    thread = .5 + .5 * np.sin(np.where(u > v, y, x) * math.tau / .012)
    tone = .5 - seam * (.10 + .09 * thread) + (puff - .6) * .05 + soft(n, 90) * .016 + soft(n, 7) * .010
    weave = np.sin(x * math.tau / .0047) * np.sin(y * math.tau / .0047)
    tone += weave * .012
    tone -= streaks(n, True, 10, 60, 120) * .05
    # A flap laid over each second row, with its snaps.
    flap = np.abs(((y / (b * 3)) % 1) - .06)
    h += np.where(flap < .055, .004, 0)
    tone -= np.where(np.abs(flap - .055) < .006, .13, 0)
    store("quilt", h, tone, size)


def foil():
    n, size = 512, .6
    y, x = np.mgrid[0:n, 0:n] / n
    gu, gv, fold = np.zeros((n, n)), np.zeros((n, n)), np.zeros((n, n))
    for count, by in ((60, .26), (260, .30), (900, .22)):
        spots, slopes = dice.random((count, 2)), dice.normal(0, by, (count, 2))
        first, second, who = np.full((n, n), 9.), np.full((n, n), 9.), np.zeros((n, n), int)
        px, py = x + soft(n, 14) * .006, y + soft(n, 14) * .006
        for i, (sx, sy) in enumerate(spots):
            d = np.hypot((px - sx + .5) % 1 - .5, ((py - sy + .5) % 1 - .5) * 1.0)
            near = d < first
            second = np.where(near, first, np.minimum(second, d))
            who, first = np.where(near, i, who), np.where(near, d, first)
        gu += slopes[who, 0]; gv += slopes[who, 1]
        fold += np.exp(-((second - first) * math.sqrt(count) / .06) ** 2) * by
    gu, gv = [ndimage.gaussian_filter(g, .8, mode="wrap") for g in (gu, gv)]
    up = 1 / np.sqrt(1 + gu * gu + gv * gv)
    tone = .5 + ndimage.gaussian_filter(fold, .7, mode="wrap") * .12 - .04 + soft(n, 20) * .02
    out = np.stack([gu * up * .5 + .5, gv * up * .5 + .5, tone], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype(np.uint8), "RGB").save(OUT / "foil.webp", quality=93, method=6)


def ribbed():
    n, size = 512, 1.0
    y, x = np.mgrid[0:n, 0:n] / n
    h = .0045 * np.sin(x * math.tau * 12) # The ribs run around the hull
    lap = np.clip(1 - np.abs(y - .5) / .004, 0, 1)
    h += np.where(y > .5, .0022, 0) * np.clip((1 - y) / .02, 0, 1)
    tone = .5 + .035 * np.sin(x * math.tau * 12) - lap * .2 + soft(n, 30) * .02 + soft(n, 3) * .012
    for i in range(12):
        for v in (.475, .985):
            rivet(h, tone, n, (i + .25) / 12, v, .007)
    tone -= streaks(n, True, 4, 120, 60) * .10
    store("ribbed", h, tone, size)


def worn():
    n, size = 512, 1.0
    h, tone = soft(n, 24) * .0007 + soft(n, 7) * .00016, .5 + soft(n, 30) * .022 + soft(n, 9) * .012 + soft(n, 1) * .008
    img = Image.new("L", (n * 3, n * 3))
    pen = ImageDraw.Draw(img)
    for _ in range(240):
        x, y, a, long = *dice.uniform(0, n, 2), dice.normal(.3, .5), dice.exponential(26) + 5
        for ox in (0, n, 2 * n):
            for oy in (0, n, 2 * n):
                pen.line([(x + ox, y + oy), (x + ox + math.cos(a) * long, y + oy + math.sin(a) * long)], fill=int(dice.uniform(60, 255)))
    cut = ndimage.gaussian_filter(np.asarray(img)[n:2 * n, n:2 * n] / 255, .6)
    h -= cut * .0006
    tone += cut * .10 - np.clip(soft(n, 6) - 1.7, 0, 1) * .12
    tone -= streaks(n, True, 4, 40, 50) * .07
    store("worn", h, tone, size)


def stencil():
    """Words, one below the other. outside_words.json beside this says where each is: [u0, v0, u1, v1, wide for its height]."""
    W, H = 1024, 1024
    img, pen, where = Image.new("L", (W, H)), None, {}
    pen = ImageDraw.Draw(img)
    face = lambda px: ImageFont.truetype(str(R / "art/fonts/sign.ttf"), px)
    y, x, row = 4, 4, 0
    lines = [("STILLWATER STATION", 100), ("STILLWATER", 110), ("69", 220), ("1", 110), ("2", 110), ("3", 110), ("4", 110), ("5", 110), ("6", 110), ("7", 110), ("8", 110),
             ("GALLEY", 60), ("BUNKS", 60), ("SUIT ROOM", 60), ("LABORATORY", 60), ("CONTROL", 60), ("WORKS", 60), ("OBSERVATORY", 60), ("AIRLOCK", 60),
             ("NO STEP", 46), ("LIFT HERE", 46), ("PRESSURE VESSEL", 46), ("RESCUE", 60), ("LIQUID OXYGEN", 56), ("LIQUID HYDROGEN", 56), ("WATER", 56), ("FILTERS", 56), ("FOOD", 56), ("SPARES", 56), ("CABLE", 56), ("SAMPLES", 56),
             ("KEEP CLEAR", 56), ("U.S. LUNAR STATION", 46), ("DO NOT DIG", 46), ("HIGH VOLTAGE", 56)]
    for text, px in lines:
        f = face(px)
        l, t, r, b = f.getbbox(text)
        wide, high = r - l + 12, b - t + 12
        if x + wide > W:
            x, y, row = 4, y + row + 4, 0
        pen.text((x + 6 - l, y + 6 - t), text, font=f, fill=255)
        where[text] = [x / W, y / H, (x + wide) / W, (y + high) / H, round(wide / high, 4)]
        x += wide + 4
        row = max(row, high)
    # The station's mark: a circle over three level lines. The circle is put on apart, in orange.
    for name, size in (("mark_circle", 190), ("mark_lines", 190), ("arrow", 90), ("band", 90)):
        if x + size + 8 > W: x, y, row = 4, y + row + 4, 0
        if name == "mark_circle": pen.ellipse([x + 6, y + 6, x + size - 6, y + size - 6], fill=255)
        if name == "mark_lines":
            for i in range(3):
                w = size * (.5 - .105 * i)
                pen.rounded_rectangle([x + size / 2 - w, y + 30 + i * 52, x + size / 2 + w, y + 52 + i * 52], 6, fill=255)
        if name == "arrow": pen.polygon([(x + 5, y + size / 2), (x + size / 2, y + 5), (x + size / 2, y + 30), (x + size - 5, y + 30), (x + size - 5, y + size - 30), (x + size / 2, y + size - 30), (x + size / 2, y + size - 5)], fill=255)
        if name == "band":
            for i in range(-3, 6): pen.polygon([(x + i * 30, y + size), (x + i * 30 + 15, y + size), (x + i * 30 + 15 + size * .6, y), (x + i * 30 + size * .6, y)], fill=255)
            pen.rectangle([x + size, y, x + size * 3, y + size], fill=0)
        where[name] = [x / W, y / H, (x + size) / W, (y + size) / H, 1]
        x += size + (size if name == "band" else 0) + 4
        row = max(row, size)
    assert y + row < H, y + row
    # Paint through a stencil is never quite even.
    a = np.asarray(img, float) / 255
    grain = soft(W, 2.2) * .5 + soft(W, .8) * .3
    a *= np.clip(1.25 + grain * .35 - np.clip(soft(W, 9) - 1.5, 0, 1) * .7, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8), "L").save(OUT / "stencil.webp", quality=93, method=6)
    (Path(__file__).with_name("outside_words.json")).write_text(json.dumps({k: [round(q, 5) for q in v] for k, v in where.items()}))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for one in (panel, quilt, foil, ribbed, worn, stencil): one()
