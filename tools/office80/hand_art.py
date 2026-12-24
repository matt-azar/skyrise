#!/usr/bin/env python3
"""Draws art/office80/copy_hand.png and copy_other.png: hands on a copier's glass.
Needs numpy, scipy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
W, H = 600, 800
dice = np.random.default_rng(26)
Y, X = np.mgrid[0:H, 0:W].astype(float)


def capsule(a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    along = b - a
    t = np.clip(((X - a[0]) * along[0] + (Y - a[1]) * along[1]) / (along @ along), 0, 1)
    return np.hypot(X - a[0] - t * along[0], Y - a[1] - t * along[1]) - (ra + (rb - ra) * t), t


def smooth_union(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


FINGERS = [((205, 415), (150, 205), 33, 24), ((268, 392), (248, 130), 35, 26), ((332, 395), (350, 140), 34, 25), ((390, 425), (445, 225), 29, 21)]
THUMB = ((190, 590), (62, 445), 46, 30)


def hand(at, size, turn, flip, wrist=True):
    """Brightness of a hand pressed on glass."""
    global X, Y
    keep = X, Y
    c, s = np.cos(turn), np.sin(turn)
    dx, dy = (X - at[0]) / size, (Y - at[1]) / size
    X, Y = (dx * c + dy * s) * (-1 if flip else 1) + 290, -dx * s + dy * c + 480
    palm, _ = capsule((262, 470), (330, 480), 92, 88)
    low, _ = capsule((250, 585), (335, 590), 72, 70)
    body = smooth_union(palm, low, 50)
    if wrist:
        arm, _ = capsule((288, 660), (300, 1400), 68, 90)
        body = smooth_union(body, arm, 45)
    press = np.zeros_like(X)
    for a, b, ra, rb in FINGERS + [THUMB]:
        d, t = capsule(a, b, ra, rb)
        body = smooth_union(body, d, 13 if (a, b, ra, rb) != THUMB else 34)
        width = ra + (rb - ra) * t
        # Finger pads press flat; joints crease.
        pads = 0.5 + 0.5 * np.cos((t * (1.6 if ra > 40 else 3) - (0.62 if ra > 40 else 0.5)) * 2 * np.pi) * 0.5 + 0.2
        press = np.maximum(press, np.clip(-d / width * 1.5, 0, 1) * pads * (t > 0.12))
        for joint in (0.36, 0.68) if (a, b, ra, rb) != THUMB else (0.62,):
            press -= 0.55 * np.exp(-((t - joint) * 75 / 1.0) ** 2 / 9) * (d < 0)
    for x, y, r in ((225, 420, 40), (285, 408, 42), (345, 418, 40), (372, 520, 60), (225, 570, 66), (350, 590, 58)):
        press = np.maximum(press, np.clip(1.25 - np.hypot(X - x, Y - y) / r, 0, 1) * 0.95)
    for path in ([(170, 470), (240, 462), (330, 490), (395, 500)], [(180, 445), (270, 440), (350, 442), (400, 410)], [(215, 440), (238, 530), (275, 640)]):
        for a, b in zip(path, path[1:]):
            d, _ = capsule(a, b, 1.5, 1.5)
            press -= 0.6 * np.exp(-np.maximum(d, 0) ** 2 / 7) * (body < 0)
    light = np.where(body < 0, 0.34 + 0.62 * np.clip(press, -0.35, 1), 0) * np.clip(-body / 9, 0, 1)
    light = np.maximum(light, 0.22 * np.exp(-np.maximum(body, 0) / 16)) # The light spills past the edges.
    X, Y = keep
    return gaussian_filter(light, 1.6)


def printed(light):
    """Coarse, contrasty and streaked, like a tired copier."""
    grain = gaussian_filter(dice.normal(0, 1, (H, W)), 0.8) * 0.13
    blotch = zoom(dice.normal(0, 1, (11, 9)), (H / 11, W / 9), order=3)[:H, :W] * 0.035
    streaks = gaussian_filter(dice.normal(0, 1, W), 1.2)[None, :] * 0.03
    screen = np.cos(2 * np.pi * (X + Y) / 5.5) * np.cos(2 * np.pi * (X - Y) / 5.5) * 0.13
    x = np.clip((light + grain + blotch + streaks + screen - 0.12) * 1.25, 0, 1)
    edge = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y))
    x = np.where(edge < 13 + blotch * 60, 0.93, x)
    rgb = np.stack([34 + x * 194, 33 + x * 192, 32 + x * 182], -1)
    return Image.fromarray(rgb.astype(np.uint8))


printed(hand((300, 500), 0.98, 0.06, False)).quantize(24).save(ROOT / "art/office80/copy_hand.png", optimize=True)

two = np.maximum(hand((300, 430), 0.74, np.pi - 0.05, True), 0)
note = Image.new("L", (W, H), 0)
draw = ImageDraw.Draw(note)
pen = ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 33)
for i, words in enumerate(("are these", "coming out", "all right?")):
    draw.text((306, 398 + i * 31), words, 255, pen, anchor="mm")
two *= 1 - np.asarray(note.rotate(4, center=(300, 430))) / 255 * 0.85
printed(two).quantize(24).save(ROOT / "art/office80/copy_other.png", optimize=True)
