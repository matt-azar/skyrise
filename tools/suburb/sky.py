#!/usr/bin/env python3
"""Paints the sky and the land around Evening Acres, floor `suburb`.

  tools/suburb/sky.py

The picture goes all the way round, as seen from just inside the elevator doors. From
there the painted road carries on where the real one stops; from anywhere else it doesn't.
game/props/suburb/sky.gdshader uses the same eye and angles, so keep EYE, LOW and HIGH alike.

  land.webp   Color, and how much of the sky it hides
  clouds.webp Red how thick, green how bright, blue the pencil lines, alpha the windows
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates, sobel, zoom

OUT = Path(__file__).resolve().parents[2] / "art/textures/suburb_sky"
EYE = (0.0, 1.67, 1.6)
WIDE, LOW, LAND_HIGH, HIGH = 8192, -20.0, 14.0, 90.0
S = 2 # Painted larger, then shrunk.
W = WIDE * S
PER = W / 360.0
H = round((LAND_HIGH - LOW) * PER)
dice = np.random.default_rng(70)
WALLS = ["#e8d9a0", "#a9cdb8", "#e3b7ae", "#b3c6dc", "#ded6c8"]


def road(z):
    """The middle of the road at each z. ground.gdshader has the same line."""
    return 3.0 * (1 + 0.05 * (z - 9.0)) * np.sin((z - 9.0) * 0.15)


def height(d):
    t = np.clip((np.asarray(d, float) - 20) / 110, 0, 1)
    return 8.0 * t * t * (3 - 2 * t)


def tiled(size, octaves=6, start=4):
    """Soft noise from 0 to 1 that repeats."""
    total = np.zeros((size, size))
    loud = 1.0
    for i in range(octaves):
        n = start * 2 ** i
        grid = dice.random((n, n))
        k = size / n
        ys, xs = np.mgrid[0:size, 0:size] / k
        total += map_coordinates(grid, [ys, xs], order=3, mode="grid-wrap") * loud
        loud *= 0.5
    total -= total.min()
    return total / total.max()


def look(field, x, y):
    n = field.shape[0]
    return map_coordinates(field, [np.mod(y, 1) * n, np.mod(x, 1) * n], order=1, mode="grid-wrap")


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


def project(p):
    x, y, z = p[0] - EYE[0], p[1] - EYE[1], p[2] - EYE[2]
    d = math.hypot(x, z)
    return ((math.degrees(math.atan2(x, z)) + 180) * PER, (LAND_HIGH - math.degrees(math.atan2(y, d))) * PER)


def paint_land():
    noise = tiled(1024)
    fine = tiled(1024, 5, 32)
    color = np.zeros((H, W, 3), np.float32)
    cover = np.zeros((H, W), np.float32)
    angle = np.radians(np.arange(W) / PER - 180)
    rise = LAND_HIGH - np.arange(H) / PER
    # Far hills, each paler than the last because more sky shows through.
    for k, (base, tall, tone, shows) in enumerate([(5.0, 3.2, "#7d95a5", 0.45), (3.6, 2.6, "#7c9a8c", 0.62), (2.6, 1.7, "#6f9170", 0.8)]):
        ridge = base + tall * (look(noise, angle / math.tau * 3 + k * 0.3, np.full(W, 0.13 + 0.31 * k)) - 0.5) * 2
        ridge = ridge + 0.35 * (look(fine, angle / math.tau * 14, np.full(W, 0.2 + 0.3 * k)) - 0.5)
        for row in range(H):
            here = rise[row] < ridge
            color[row, here] = rgb(tone) * (0.92 + 0.12 * (ridge[here, None] - rise[row]) / 3)
            cover[row, here] = shows
    # The ground, a row at a time: with land that rises evenly all round, a row is one distance.
    far = np.concatenate([np.arange(5, 60, 0.02), np.arange(60, 170, 0.1)])
    seen = np.degrees(np.arctan2(height(far) - EYE[1], far))
    crest = seen.argmax()
    for row in range(H):
        if rise[row] >= seen[crest]:
            continue
        d = float(np.interp(rise[row], seen[:crest], far[:crest]))
        x, z = EYE[0] + d * np.sin(angle), EYE[2] + d * np.cos(angle)
        stripe = np.where(np.mod(x * 0.94 + z * 0.33, 2.4) < 1.2, 1.05, 0.95)
        soft = (look(noise, x / 40, z / 40) - 0.5) * 0.25 + (look(fine, x / 9, z / 9) - 0.5) * 0.3
        here = rgb("#5f9a44")[None] * (stripe + soft)[:, None]
        slope = np.gradient(road(np.arange(0, 200, 0.5)), 0.5)
        lean = np.sqrt(1 + np.interp(z, np.arange(0, 200, 0.5), slope) ** 2)
        off = np.abs(x - road(z)) / lean
        on = z > 12
        here = np.where((on & (off < 3.35) & (off > 2.3))[:, None], rgb("#c9c4b8") * (1 + soft * 0.4)[:, None], here)
        here = np.where((on & (off < 2.3) & (off > 2.1))[:, None], rgb("#dcd8cd")[None], here)
        here = np.where((on & (off < 2.1))[:, None], rgb("#55565c") * (1 + soft * 0.7)[:, None], here)
        color[row] = here
        cover[row] = 1 - 0.55 * min(d / 170, 1)
    return color, cover


def houses():
    """Every house is the same house. Only the paint changes."""
    placed = []
    for i in range(12): # Along the road.
        z = 30.0 + i * 11.0
        for side in (-1, 1):
            x = float(road(z)) + side * (12.5 + 0.02 * z)
            placed.append((x, z, -side * math.pi / 2, i * 2 + (side > 0)))
    for ring, r in enumerate((27, 40, 56, 76, 100)):
        count = int(math.tau * r / 12.5)
        for i in range(count):
            a = math.tau * (i + 0.5 * (ring % 2)) / count
            x, z = EYE[0] + r * math.sin(a), EYE[2] + r * math.cos(a)
            if z > 12 and abs(x - float(road(z))) < 21:
                continue
            placed.append((x, z, a + math.pi, i + ring * 2))
    return sorted(placed, key=lambda h: -math.hypot(h[0], h[1] - EYE[2]))


def paint_houses(color, cover):
    glow = Image.new("L", (W, H), 0)
    lit = ImageDraw.Draw(glow)
    layer = Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8))
    mask = Image.fromarray((cover * 255).astype(np.uint8))
    draw, hide = ImageDraw.Draw(layer), ImageDraw.Draw(mask)
    sun = np.array([-0.86, 0.42, 0.28])

    def face(points, tone, veil, window=None):
        flat = []
        for i, p in enumerate(points):
            q = points[(i + 1) % len(points)]
            flat += [project([p[k] + (q[k] - p[k]) * t / 4 for k in range(3)]) for t in range(4)]
        if max(f[0] for f in flat) - min(f[0] for f in flat) > W / 3:
            return
        draw.polygon(flat, fill=tuple(int(max(0, min(1, c)) * 255) for c in tone))
        hide.polygon(flat, fill=int(veil * 255))
        lit.polygon(flat, fill=window or 0)

    for x, z, turn, number in houses():
        d = math.hypot(x - EYE[0], z - EYE[2])
        y = float(height(d))
        veil = 1 - 0.55 * min(d / 170, 1)
        fx, fz = math.sin(turn), math.cos(turn) # The way the front faces.
        rx, rz = fz, -fx

        def at(u, v, w): # u along the front, v up, w out toward the street.
            return (x + rx * u + fx * w, y + v, z + rz * u + fz * w)

        def light(nu, nv, nw):
            n = np.array([rx * nu + fx * nw, nv, rz * nu + fz * nw])
            return 0.66 + 0.4 * max(0.0, float(n @ sun))

        wall, trim, roof = rgb(WALLS[number % 5]), rgb("#f4f1e8"), rgb("#6d6a72")
        a, b, e, top = 4.3, 3.4, 4.9, 7.0
        # A tree stands beside each, always the same one. Its shape is a ball on a stick.
        tx, tz = -6.4, 6.0
        for tall, wide, tone in ((2.0, 0.12, "#5e4a3a"),):
            face([at(tx - wide, 0, tz), at(tx + wide, 0, tz), at(tx + wide, tall, tz), at(tx - wide, tall, tz)], rgb(tone), veil)
        for size, shift, tone in ((1.5, 0.0, "#40703a"), (1.15, -0.3, "#54874a"), (0.7, -0.55, "#6b9c58")):
            cx, cz = tx + shift * (1 if rx < 0 else -1), tz
            face([at(cx + size * math.cos(k * math.tau / 14), 3.2 + size * 1.1 * math.sin(k * math.tau / 14) - shift * 0.3, cz) for k in range(14)], rgb(tone), veil)
        toward = (EYE[0] - x, EYE[2] - z)
        for side in (-1, 1): # Gable ends that face the eye.
            if (rx * toward[0] + rz * toward[1]) * side > a:
                face([at(side * a, 0, b), at(side * a, 0, -b), at(side * a, e, -b), at(side * a, top, 0), at(side * a, e, b)], wall * light(side, 0, 0), veil)
        shade = light(0, 0, 1)
        if fx * toward[0] + fz * toward[1] < b:
            continue
        face([at(-a, 0, b), at(a, 0, b), at(a, e, b), at(-a, e, b)], wall * shade, veil)
        for k in range(1, 9): # Siding.
            v = e * k / 9
            face([at(-a, v, b), at(a, v, b), at(a, v + 0.05, b), at(-a, v + 0.05, b)], wall * shade * 0.9, veil)
        face([at(-a - 0.3, e, b + 0.4), at(a + 0.3, e, b + 0.4), at(a + 0.3, top, 0), at(-a - 0.3, top, 0)], roof * light(0, 0.85, 0.5), veil)
        face([at(-a - 0.3, e - 0.2, b + 0.4), at(a + 0.3, e - 0.2, b + 0.4), at(a + 0.3, e, b + 0.4), at(-a - 0.3, e, b + 0.4)], trim * shade, veil)
        panes = [(-2.9, 0.7), (2.9, 0.7), (-2.9, 3.2), (0, 3.2), (2.9, 3.2)]
        order = dice.permutation(5)
        for n, (u, v) in enumerate(panes):
            face([at(u - 0.72, v - 0.12, b), at(u + 0.72, v - 0.12, b), at(u + 0.72, v + 1.42, b), at(u - 0.72, v + 1.42, b)], trim * shade, veil)
            glows = int(60 + 190 * ((number * 0.618 + order[n] * 0.27) % 1))
            face([at(u - 0.58, v, b), at(u + 0.58, v, b), at(u + 0.58, v + 1.3, b), at(u - 0.58, v + 1.3, b)], rgb("#5c6b80") * shade, veil, glows)
            for bar in (-0.03,):
                face([at(u - 0.03, v, b), at(u + 0.03, v, b), at(u + 0.03, v + 1.3, b), at(u - 0.03, v + 1.3, b)], trim * shade, veil)
                face([at(u - 0.58, v + 0.62, b), at(u + 0.58, v + 0.62, b), at(u + 0.58, v + 0.68, b), at(u - 0.58, v + 0.68, b)], trim * shade, veil)
        face([at(-0.75, 0, b), at(0.75, 0, b), at(0.75, 2.4, b), at(-0.75, 2.4, b)], trim * shade, veil)
        face([at(-0.5, 0, b), at(0.5, 0, b), at(0.5, 2.1, b), at(-0.5, 2.1, b)], rgb("#7e3b36") * shade, veil)
    return np.asarray(layer, np.float32) / 255, np.asarray(mask, np.float32) / 255, glow


def brush(color):
    """Pushes the paint about a little, so nothing has a ruled edge."""
    h, w = color.shape[:2]
    a, b = (zoom(tiled(512, 5, 8), (h / 512, h / 512), order=1) for _ in range(2))
    reps = math.ceil(w / a.shape[1])
    dx, dy = (np.tile(f, (1, reps))[:h, :w] - 0.5 for f in (a, b))
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    where = [ys + dy * 9, xs + dx * 9]
    return lambda layer: map_coordinates(layer, where, order=1, mode="nearest")


def paint_clouds():
    w, h = WIDE // 2, round((HIGH - LOW) * WIDE / 2 / 360)
    noise = tiled(1024, 7, 3)
    lumps = tiled(1024, 5, 12)
    angle = np.radians(np.arange(w) * 360 / w - 180)[None]
    rise = np.radians(HIGH - np.arange(h) * (HIGH - LOW) / h)[:, None]
    out = np.cos(rise) / (np.maximum(np.sin(rise), 0) + 0.16)
    x, z = out * np.sin(angle), out * np.cos(angle)

    def thick(px, pz):
        return look(noise, px / 3.7 + 0.21, pz / 3.7 + 0.4) + (look(lumps, px / 2.1, pz / 2.1) - 0.5) * 0.22

    raw = thick(x, z)
    least, most = np.percentile(raw[: h * 3 // 4], (64, 90)) # About a third of the sky.
    dense = np.clip((raw - least) / (most - least), 0, 1)
    toward = np.clip((thick(x - 0.16, z - 0.03) - least) / (most - least), 0, 1) # The side the lamps are on.
    bright = np.clip(0.62 + (dense - toward) * 0.75 - dense * 0.2, 0, 1)
    dense *= np.clip(np.degrees(rise) / 3.5, 0, 1)
    return gaussian_filter(dense, 0.7), gaussian_filter(bright, 0.8)


def main():
    color, cover = paint_land()
    color, cover, glow = paint_houses(color, cover)
    push = brush(color)
    color = np.stack([push(color[..., c]) for c in range(3)], -1)
    cover = push(cover)
    streaks = gaussian_filter(dice.normal(0, 1, (H, W)), (1.2, 9))
    color = np.clip(color * (1 + streaks / streaks.std() * 0.035)[..., None], 0, 1)
    size = (WIDE, H // S)
    land = Image.merge("RGBA", (*Image.fromarray((color * 255).astype(np.uint8)).resize(size, Image.LANCZOS).split(),
        Image.fromarray((np.clip(cover, 0, 1) * 255).astype(np.uint8)).resize(size, Image.LANCZOS)))
    # As tall as the angles say, rounded to blocks of four for the graphics card.
    land.resize((WIDE, H // S // 4 * 4), Image.LANCZOS).save(OUT / "land.webp", quality=90, method=5)

    dense, bright = paint_clouds()
    h, w = dense.shape
    grey = np.asarray(land.convert("L").resize((w, land.height // 2)), np.float32) / 255
    top = round((HIGH - LAND_HIGH) * WIDE / 2 / 360)
    whole = np.zeros((h, w), np.float32)
    whole[top:top + grey.shape[0]] = grey[:h - top]
    whole = gaussian_filter(whole, 0.7) + 0.25 * np.round(dense * 2) / 2
    pencil = np.hypot(sobel(whole, 0), sobel(whole, 1))
    pencil = np.clip(pencil * 2.2, 0, 1)
    windows = np.zeros((h, w), np.uint8)
    small = np.asarray(glow.resize((w, land.height // 2), Image.BOX))
    windows[top:top + small.shape[0]] = small[:h - top]
    Image.merge("RGBA", [Image.fromarray(p) for p in ((dense * 255).astype(np.uint8), (bright * 255).astype(np.uint8), (pencil * 255).astype(np.uint8), windows)]).resize((w, h // 4 * 4)).save(OUT / "clouds.webp", quality=88, method=5, exact=True)
    print(land.size, (w, h // 4 * 4), [p.stat().st_size // 1024 for p in OUT.glob("*.webp")])


main()
