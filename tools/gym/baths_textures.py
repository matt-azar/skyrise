#!/usr/bin/env python3
"""Draws the textures of the club's baths into art/textures/gym_baths/. All of them repeat.

  waves.png     Two soft cloud fields (red, green) and a height field (blue)
  caustics.png  The net of light at the bottom of a pool
  digits.png    0 to 9 in a row, for the plates on the lockers
  foot.png      A bare left footprint
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/gym_baths"
dice = np.random.default_rng(64)


def clouds(size, power, low=1, high=64):
    """Noise that repeats, stronger in its large shapes."""
    fx, fy = np.meshgrid(np.fft.fftfreq(size) * size, np.fft.fftfreq(size) * size)
    far = np.hypot(fx, fy)
    weight = np.where((far >= low) & (far <= high), 1.0 / np.maximum(far, 1) ** power, 0)
    field = np.fft.ifft2(np.fft.fft2(dice.normal(size=(size, size))) * weight).real
    order = field.argsort(axis=None).argsort().reshape(size, size) / size ** 2
    return order * 0.5 + 0.5 * np.clip((field - field.mean()) / field.std() * 0.2 + 0.5, 0, 1)


def caustics(size=512, across=7):
    step = size / across
    points = np.array([((i + 0.5 + dice.uniform(-0.36, 0.36)) * step, (j + 0.5 + dice.uniform(-0.36, 0.36)) * step) for i in range(across) for j in range(across)])
    y, x = np.mgrid[0:size, 0:size]
    bend = clouds(size, 1.6, 1, 10)
    x = x + (bend - 0.5) * 60
    y = y + (np.roll(bend, 131, 0) - 0.5) * 60
    first = np.full((size, size), 1e9)
    second = first.copy()
    for px, py in points:
        dx = (x - px + size / 2) % size - size / 2
        dy = (y - py + size / 2) % size - size / 2
        far = np.hypot(dx, dy)
        second = np.where(far < first, first, np.minimum(second, far))
        first = np.minimum(first, far)
    edge = second - first
    return np.clip(np.exp(-edge / 5.0) + 0.35 * np.exp(-edge / 18.0), 0, 1)


def picture(name, *layers):
    data = np.stack([np.clip(q * 255, 0, 255).astype(np.uint8) for q in layers], -1)
    Image.fromarray(data[..., 0] if len(layers) == 1 else data).save(OUT / name, optimize=True)


def digits():
    sheet = Image.new("L", (1280, 128), 0)
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(ROOT / "art/fonts/round.ttf"), 118)
    for i in range(10):
        box = draw.textbbox((0, 0), str(i), font=font)
        draw.text((i * 128 + 64 - (box[0] + box[2]) / 2, 64 - (box[1] + box[3]) / 2), str(i), 255, font)
    sheet.save(OUT / "digits.png", optimize=True)


def foot():
    big = Image.new("L", (512, 1024), 0)
    draw = ImageDraw.Draw(big)
    draw.ellipse([150, 700, 350, 960], fill=255)  # Heel
    draw.polygon([(165, 800), (120, 560), (105, 420), (250, 460), (262, 600), (335, 800)], fill=255)
    draw.ellipse([90, 250, 425, 530], fill=255)  # Ball
    for x, y, r in ((352, 150, 62), (258, 118, 40), (190, 142, 35), (135, 186, 31), (90, 244, 27)):
        draw.ellipse([x - r, y - r * 1.2, x + r, y + r * 1.2], fill=255)
    soft = np.asarray(big.filter(ImageFilter.GaussianBlur(16)).resize((128, 256)), float) / 255
    grain = np.asarray(Image.fromarray((clouds(256, 0.9) * 255).astype(np.uint8)).crop((0, 0, 128, 256)), float) / 255
    picture("foot.png", np.clip((soft - 0.32 - (grain - 0.5) * 0.35) * 4, 0, 1))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    picture("waves.png", clouds(256, 1.7), clouds(256, 1.5), clouds(256, 2.2, 2, 24))
    picture("caustics.png", caustics())
    digits()
    foot()
