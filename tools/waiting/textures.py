#!/usr/bin/env python3
"""Draws the Bureau's vinyl tile, ceiling, laminate, carpet and painted plaster into art/textures. Needs Pillow and numpy.

  tools/waiting/textures.py && tools/assets/compress.py art/textures/waiting_tile ...
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "art/textures"
SIZE = 1024
dice = np.random.default_rng(74)


def grain(spread, across=0.0, down=None):
    """Noise that repeats at the edges, blurred by these many pixels."""
    down = across if down is None else down
    noise = dice.normal(0, 1, (SIZE, SIZE))
    way = np.fft.fftfreq(SIZE)
    fall = np.exp(-((way[None, :] * across) ** 2 + (way[:, None] * down) ** 2) * np.pi ** 2 * 2)
    noise = np.fft.ifft2(np.fft.fft2(noise) * fall).real
    return noise / noise.std() * spread


def store(name, colors, height=None, strength=1.0):
    folder = OUT / name
    folder.mkdir(exist_ok=True)
    if colors is not None:
        Image.fromarray(np.clip(colors, 0, 255).astype(np.uint8)).save(folder / "color.jpg", quality=85)
    if height is None:
        return
    across = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    down = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    normal = np.dstack([-across, down, np.ones_like(across)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    Image.fromarray(((normal * 0.5 + 0.5) * 255).astype(np.uint8)).save(folder / "normal.jpg", quality=85)


def color(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)], float)


def tile():
    """Four by four vinyl tiles, 0.3 m each, turned by turns. One was replaced from another batch."""
    colors, height = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE))
    step = SIZE // 4
    streaks, flecks = grain(1, 26, 3), grain(1, 1.6)
    other = grain(1, 2.2)
    for row in range(4):
        for column in range(4):
            cut = np.s_[row * step:(row + 1) * step, column * step:(column + 1) * step]
            turned = (row + column) % 2
            base = color("#c9bb9c") * (1.0 if turned else 0.965) * (1 + dice.uniform(-0.015, 0.015))
            if (row, column) == (2, 1):
                base = color("#c4b08c")
            line = streaks[cut] if turned else streaks[cut].T
            shade = 1 + 0.03 * line + 0.012 * flecks[cut]
            part = base * shade[..., None]
            part[flecks[cut] > 1.9] = color("#8f7d60")
            part[other[cut] > 2.15] = color("#e6dcc4")
            colors[cut] = part
            height[cut] = dice.uniform(-0.1, 0.1)
    edge = np.zeros((SIZE, SIZE), bool)
    for i in range(4):
        edge[(i * step - 1) % SIZE] = edge[i * step] = True
        edge[:, (i * step - 1) % SIZE] = edge[:, i * step] = True
    colors[edge] *= 0.72
    height[edge] -= 0.6
    colors *= (1 + grain(0.018, 70))[..., None]
    store("waiting_tile", colors, height + 0.05 * grain(1, 20), 0.7)


def ceiling():
    """Two by two mineral tiles, 0.6 m each, in a white grid."""
    speck, fine = grain(1, 1.4), grain(1, 3.0)
    colors = np.ones((SIZE, SIZE, 3)) * color("#ddd6c4")
    pits = (speck > 1.75) | (fine > 2.1)
    height = np.where(pits, -1.0, 0.0) + 0.1 * speck
    colors[pits] *= 0.72
    colors *= (1 + 0.012 * speck + grain(0.01, 60))[..., None]
    half, bar = SIZE // 2, 11
    for i in range(2):
        for cut in (np.s_[i * half:i * half + bar], np.s_[:, i * half:i * half + bar]):
            colors[cut] = color("#e6e1d3")
            height[cut] = 1.0
        for cut in (np.s_[i * half + bar:i * half + bar + 3], np.s_[:, i * half + bar:i * half + bar + 3]):
            colors[cut] *= 0.66
    # One old stain, the shape of nothing much.
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    ring = np.hypot(x - 760, (y - 250) * 1.25) + 16 * grain(1, 40)
    stain = np.exp(-((ring - 92) / 13) ** 2) * 0.035 + (ring < 92) * 0.014
    colors *= 1 - stain[..., None] * np.array([0.4, 0.8, 1.5])
    store("waiting_ceiling", colors, height, 0.8)


def laminate():
    """A photograph of wood, printed on plastic, printed again. The grain runs up."""
    y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    bend = 0.018 * grain(1, 60, 260)
    planks = 0
    for wave, loud in ((9, 0.5), (23, 0.3), (61, 0.2)):
        planks = planks + loud * np.sin(2 * np.pi * (wave * (x + bend)) + wave)
    pores = grain(1, 1.0, 46)
    shade = 0.5 + 0.3 * planks + 0.12 * pores
    dark, light = color("#5a3a22"), color("#96683e")
    colors = dark + (light - dark) * np.clip(shade, 0, 1)[..., None]
    colors[pores > 2.0] *= 0.78
    store("waiting_laminate", colors)


def carpet():
    """Short brown loops, trodden pale. The pattern was chosen to hide what falls on it."""
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    step = 8
    tuft = np.abs(np.sin(np.pi * rows / step) * np.sin(np.pi * columns / step))
    cells = SIZE // step
    mix = dice.random((cells, cells))
    base = np.where(mix[..., None] < 0.62, color("#6b5a48"), np.where(mix[..., None] < 0.86, color("#60503f"), color("#7c6b55")))
    base[mix > 0.985] = color("#8d6242")
    colors = np.repeat(np.repeat(base, step, 0), step, 1) * (0.86 + 0.16 * tuft + grain(0.05, 1) + grain(0.03, 50))[..., None]
    store("waiting_carpet", colors, tuft, 1.2)


def luminous():
    """An egg-crate diffuser, for the part of the ceiling that glows."""
    y, x = np.mgrid[0:SIZE, 0:SIZE]
    cell = SIZE // 32
    glow = np.ones((SIZE, SIZE)) * 0.97
    near = np.minimum(np.minimum(x % cell, cell - x % cell), np.minimum(y % cell, cell - y % cell))
    glow *= 0.80 + 0.2 * np.clip(near / 7.0, 0, 1)
    tubes = 0.93 + 0.07 * np.cos(2 * np.pi * y / (SIZE / 4))
    colors = np.ones((SIZE, SIZE, 3)) * color("#fff6e2") * (glow * tubes)[..., None]
    for i in range(2):
        colors[i * SIZE // 2:i * SIZE // 2 + 12] = color("#b8b09c")
        colors[:, i * SIZE // 2:i * SIZE // 2 + 12] = color("#b8b09c")
    store("waiting_luminous", colors)


def plaster():
    """Plaster under many coats of paint, put on with a roller, on a skin that was troweled by hand.
    It is 1.2 m wide, which the corridor's bays can be divided by. The paint is the material's color."""
    stipple = grain(1, 1.5) + 0.7 * grain(1, 3.2)
    trowel = grain(1, 34, 11) + 0.8 * grain(1, 12, 40)
    sags = grain(1, 95)
    shade = 0.93 + 0.006 * trowel + 0.008 * sags + 0.012 * np.clip(stipple, -2, 2)
    rubbed = np.clip(grain(1, 30, 60) - 1.7, 0, 1) * 0.02
    colors = np.ones((SIZE, SIZE, 3)) * 255 * (shade + rubbed)[..., None]
    colors *= 1 - np.array([0.0, 0.25, 0.7]) * np.clip(-sags, 0, 2)[..., None] * 0.016
    store("waiting_plaster", colors, 0.3 * stipple + 0.5 * trowel, 0.55)


def pores():
    """The laminate's sheen: pressed pores that follow the printed grain."""
    print_ = np.asarray(Image.open(OUT / "waiting_laminate/color.jpg").convert("L").resize((SIZE, SIZE)), float) / 255
    fine = grain(1, 1.0, 30)
    height = 5.0 * print_ - 0.6 * (fine > 1.7) + 0.05 * grain(1, 2.0)
    store("waiting_laminate", None, height, 0.6)


for draw in (tile, ceiling, laminate, carpet, luminous, plaster, pores):
    draw()
