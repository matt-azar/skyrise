"""Draws the band room's blackboard: wiped slate, old chalk in its grain, and TONIGHT along the top.

    python3 tools/jazz_club/back.py
"""
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
W, H = 2048, 1144
rng = np.random.default_rng(147)


def noise(cells_x, cells_y):
    small = Image.fromarray((rng.random((cells_y, cells_x)) * 255).astype(np.uint8))
    return np.asarray(small.resize((W, H), Image.BICUBIC), float) / 255 - 0.5


def main():
    slate = np.zeros((H, W, 3)) + np.array([37, 45, 42])
    slate += (noise(7, 5) * 12 + noise(40, 22) * 5 + noise(W // 2, H // 2) * 7)[..., None]
    dust = Image.new("L", (W, H), 0)
    pen = ImageDraw.Draw(dust)
    for _ in range(46): # Where an eraser went back and forth.
        x, y = rng.uniform(0, W), rng.uniform(200, H)
        points = [(x + i * rng.uniform(26, 44), y + (26 if i % 2 else -26) + rng.normal(0, 7)) for i in range(rng.integers(5, 13))]
        pen.line(points, fill=int(rng.uniform(14, 34)), width=int(rng.uniform(60, 120)), joint="curve")
    pen.rectangle([0, H - 60, W, H], fill=26)
    dust = dust.filter(ImageFilter.GaussianBlur(20))
    slate += np.asarray(dust, float)[..., None] * (0.8 + noise(500, 60)[..., None])

    chalk = Image.new("L", (W, H), 0)
    pen = ImageDraw.Draw(chalk)
    font = ImageFont.truetype(str(ROOT / "art/fonts/deco.ttf"), 158)
    left, top, right, bottom = pen.textbbox((0, 0), "TONIGHT", font=font, spacing=0)
    x, y = (W - right + left) / 2 - left, 36 - top
    for dx, dy, f in ((0, 0, 250), (2, 1, 200)):
        pen.text((x + dx, y + dy), "TONIGHT", font=font, fill=f)
    under = 36 + bottom - top + 26
    pen.line([(W / 2 + i, under + 4 * np.sin(i / 130) + rng.normal(0, 0.8)) for i in range(-430, 431, 10)], fill=200, width=6)
    for sign in (-1, 1): # A star at each end, drawn without lifting the chalk.
        cx, cy = W / 2 + sign * 620, 104
        star = [(cx + 46 * np.sin(k * 4 * np.pi / 5) + rng.normal(0, 2), cy - 46 * np.cos(k * 4 * np.pi / 5) + rng.normal(0, 2)) for k in range(6)]
        pen.line(star, fill=190, width=6)
    grain = np.clip(0.8 + noise(W, H) * 0.9 + noise(300, 200) * 0.7, 0, 1)
    amount = (np.asarray(chalk.filter(ImageFilter.GaussianBlur(0.9)), float) / 255 * grain)[..., None]
    slate = slate * (1 - amount) + np.array([243, 238, 222]) * amount
    folder = ROOT / "art/textures/jazz_back"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(slate, 0, 255).astype(np.uint8)).save(folder / "slate.jpg", quality=90)


if __name__ == "__main__":
    main()
