#!/usr/bin/env python3
"""Draws a square meter of heaped coins for B13: art/textures/inferno_coins/color, normal and orm.jpg.

  tools/inferno/coins.py

Every coin is laid into the picture as a tilted disk with a rim and a stamped face, each over the ones below
it, so that the bumps, the shade between coins and the outline of every coin belong together. In orm.jpg red is
how open a place is, green how rough and blue how high, which the shader uses to end a drift along whole coins.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/inferno_coins"
SIZE, FINAL = 2048, 1024 # Dots for a meter, drawn and kept.
STAMP = 128
dice = np.random.default_rng(1931)


def stamps():
    """Faces of coins, as heights from 0 to 1 within a circle."""
    faces = []
    font = lambda size: ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), size)
    c = STAMP * 2
    for kind in range(8):
        im = Image.new("L", (c * 2, c * 2), 70)
        d = ImageDraw.Draw(im)
        ring = lambda r, w, v: d.ellipse([c - r, c - r, c + r, c + r], outline=v, width=w)
        for i in range(44): # Beads inside the rim.
            a = math.tau * i / 44
            x, y = c + math.cos(a) * c * .83, c + math.sin(a) * c * .83
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=180)
        def star(points, out, inner, turn=0.0, v=200):
            d.polygon([(c + math.sin(math.pi * i / points + turn) * c * (inner if i % 2 else out), c - math.cos(math.pi * i / points + turn) * c * (inner if i % 2 else out)) for i in range(points * 2)], fill=v)
        if kind == 0:
            star(5, .58, .23)
        elif kind == 1:
            star(16, .68, .32, v=165)
            d.ellipse([c - 70, c - 70, c + 70, c + 70], fill=215)
        elif kind in (2, 3):
            words = "20" if kind == 2 else "10"
            d.text((c, c), words, font=font(210), fill=205, anchor="mm")
        elif kind in (4, 5): # A head from the side.
            s = 1 if kind == 4 else -1
            p = [(-.05, -.52), (.18, -.45), (.27, -.26), (.26, -.16), (.36, 0), (.27, .05), (.28, .14), (.23, .26), (.06, .28), (.07, .42), (.25, .56), (-.35, .56), (-.2, .3), (-.34, .08), (-.36, -.22), (-.25, -.43)]
            d.polygon([(c + s * x * c, c + y * c) for x, y in p], fill=205)
            d.line([(c + s * -.3 * c, c - .2 * c), (c + s * .2 * c, c - .34 * c)], fill=120, width=14)
        elif kind == 6: # A wheel.
            ring(c * .6, 24, 200)
            for i in range(8):
                a = math.tau * i / 8
                d.line([(c, c), (c + math.cos(a) * c * .58, c + math.sin(a) * c * .58)], fill=195, width=20)
            d.ellipse([c - 44, c - 44, c + 44, c + 44], fill=220)
        else: # A wreath with a crown of leaves.
            for i in range(18):
                a = math.tau * (i + 1.4) / 20.8 - math.pi / 2
                for r in (.5, .64):
                    x, y = c + math.cos(a) * c * r, c + math.sin(a) * c * r
                    d.ellipse([x - 21, y - 21, x + 21, y + 21], fill=185)
            star(5, .3, .12)
        ring(c, 34, 235)
        im = im.filter(ImageFilter.GaussianBlur(5)).resize((STAMP, STAMP), Image.LANCZOS)
        faces.append(np.asarray(im, float) / 255)
    return faces


def main():
    faces = stamps()
    grads = [np.gradient(gaussian_filter(f, .6)) for f in faces]
    high = np.full((SIZE, SIZE), -1.0)
    color = np.zeros((SIZE, SIZE, 3))
    normal = np.zeros((SIZE, SIZE, 3))
    normal[..., 2] = 1
    rough = np.full((SIZE, SIZE), .6)
    metals = [((.74, .47, .145), .60), ((.62, .36, .10), .2), ((.42, .25, .08), .10), ((.45, .20, .09), .05), ((.46, .43, .37), .05)]
    odds = np.array([m[1] for m in metals]) / sum(m[1] for m in metals)
    count = 7600
    for n in range(count):
        level = n / count * .020 # They lie higher and higher.
        r = dice.choice([.0145, .017, .0195], p=[.3, .45, .25])
        cx, cy = dice.random(2)
        steep = abs(dice.normal(0, .21)) + (.5 * dice.random() if dice.random() < .10 else 0)
        toward, spin = dice.random(2) * math.tau
        nx, ny = math.sin(steep) * math.cos(toward), math.sin(steep) * math.sin(toward)
        nz = math.cos(steep)
        reach = int(r * SIZE) + 3
        px, py = int(cx * SIZE), int(cy * SIZE)
        gy, gx = np.mgrid[-reach:reach + 1, -reach:reach + 1]
        dx, dy = (gx + px - cx * SIZE) / SIZE, (gy + py - cy * SIZE) / SIZE
        lift = -(nx * dx + ny * dy) / nz
        # Into the coin's own plane.
        away = np.sqrt(dx * dx + dy * dy + lift * lift) / r
        inside = away < 1
        u, v = (dx * math.cos(spin) + dy * math.sin(spin)) / r, (-dx * math.sin(spin) + dy * math.cos(spin)) / r
        k = int(dice.integers(len(faces)))
        ui = np.clip(((u * .5 + .5) * (STAMP - 1)).astype(int), 0, STAMP - 1)
        vi = np.clip(((v * .5 + .5) * (STAMP - 1)).astype(int), 0, STAMP - 1)
        stamp = faces[k][vi, ui]
        z = level + lift + stamp * .0009
        ys, xs = (gy + py) % SIZE, (gx + px) % SIZE
        over = inside & (z > high[ys, xs])
        if not over.any():
            continue
        yy, xx = ys[over], xs[over]
        high[yy, xx] = z[over]
        worn = dice.uniform(.35, 1.0)
        gv, gu = grads[k][0][vi, ui][over] * 2.6 * worn, grads[k][1][vi, ui][over] * 2.6 * worn
        # The stamp's slope, turned back with the coin, and the edge rounding off.
        sx, sy = gu * math.cos(spin) - gv * math.sin(spin), gu * math.sin(spin) + gv * math.cos(spin)
        edge = np.clip((away[over] - .93) / .07, 0, 1) * .8
        ox, oy = dx[over] / r, dy[over] / r
        normal[yy, xx] = np.stack([nx - sx + ox * edge, ny - sy + oy * edge, np.full(len(yy), nz)], -1)
        tone = np.array(metals[dice.choice(len(metals), p=odds)][0]) * dice.uniform(.45, 1.15)
        dirt = np.clip(1 - (stamp[over] - .27) * 3.0, 0, 1) * dice.uniform(.2, .75)
        color[yy, xx] = tone * (1 - .55 * dirt[:, None])
        rough[yy, xx] = dice.uniform(.24, .46) + dirt * .22
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    # Shade where neighbors stand higher.
    open_ = np.ones_like(high)
    for reach, much in ((5, 70), (14, 55), (34, 24)):
        open_ -= np.clip(gaussian_filter(high, reach, mode="wrap") - high, 0, 1) * much
    open_ = np.clip(open_, .06, 1)
    up = np.clip((high - .006) / .017, 0, 1)
    OUT.mkdir(parents=True, exist_ok=True)

    def keep(name, picture):
        im = Image.fromarray((np.clip(picture, 0, 1) * 255 + .5).astype(np.uint8))
        im.resize((FINAL, FINAL), Image.LANCZOS).save(OUT / name, quality=91, subsampling=0)
    srgb = np.where(color <= .0031, color * 12.92, 1.055 * np.maximum(color, 1e-6) ** (1 / 2.4) - .055)
    keep("color.jpg", srgb * (.16 + .84 * open_[..., None]))
    keep("normal.jpg", np.stack([normal[..., 0] * .5 + .5, -normal[..., 1] * .5 + .5, normal[..., 2] * .5 + .5], -1))
    keep("orm.jpg", np.stack([open_, rough, up], -1))


main()
