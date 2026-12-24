#!/usr/bin/env python3
"""Makes the kitchen's sounds, with the helpers in tools/audio.

  ~/.cache/skyrise-tools/venv/bin/python game/props/kitchen/sounds.py [NAME...]

These belong in tools/audio/sounds.py; each function can move there unchanged.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "tools" / "audio"))
from synth import *


def loop_microwave():
    t = times(5)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((60, .5), (120, 1), (240, .5), (360, .3), (480, .12)))
    return x * (0.92 + 0.08 * np.sin(2 * np.pi * 0.4 * t)) * 0.4 + seamless(band(noise(6), 200, 1800), 1.0) * 0.5


def loop_fridge():
    t = times(5)
    x = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((50, 1), (100, .6), (150, .3), (200, .15)))
    return x * 0.5 + seamless(band(noise(6), 80, 500), 1.0) * 0.5


def loop_coffee():
    return seamless(band(noise(3), 900, 4500) * (0.7 + 2.0 * np.abs(band(noise(3), high=16))) + band(noise(3), 150, 500) * 0.9, 0.5)


def loop_grinder():
    t = times(2)
    x = np.sign(np.sin(2 * np.pi * 110 * t)) * 0.25 + np.sin(2 * np.pi * 660 * t) * 0.15
    crunch = (dice.random(int(2.5 * RATE)) > 0.996) * 1.0
    return x + seamless(band(noise(2.5), 500, 5000) * 0.6 + band(crunch, 700, 5000) * 8, 0.5)


def loop_vend():
    t = times(1.5)
    x = band(np.sign(np.sin(2 * np.pi * 84 * t)), 100, 1400) * (0.7 + 0.3 * np.sin(2 * np.pi * 8 * t))
    return x * 0.6 + seamless(band(noise(2), 600, 3000), 0.5) * 0.25


def beep():
    return shape(sine(1050, 0.13) + 0.25 * sine(2100, 0.13), 0.004, 0.02)


def thud():
    return mix(0.5, (0, decay(sine(slide(130, 52, 0.3, 0.5), 0.3), 0.16), 1), (0, decay(band(noise(0.15), 200, 2500), 0.05), 0.7),
               (0.05, ring(210, METAL, 0.4), 0.12))


def clink():
    return mix(0.6, (0, ring(2350, GLASS, 0.45), 0.6), (0, decay(band(noise(0.04), 1500, 6000), 0.012), 0.5), (0.055, ring(2620, GLASS, 0.3), 0.2))


def rustle():
    return shape(band(noise(0.35), 1500, 8000) * np.abs(band(noise(0.35), high=30)) * 6, 0.03, 0.15)


def wrapper():
    ticks = (dice.random(int(0.6 * RATE)) > 0.996) * dice.uniform(0.2, 1, int(0.6 * RATE))
    return shape(band(ticks, 1500, 9000) * 6 + band(noise(0.6), 2500, 9000) * np.abs(band(noise(0.6), high=25)) * 5, 0.02, 0.2)


def lid():
    return mix(0.3, (0, decay(band(noise(0.08), 500, 3000), 0.03), 1), (0.01, decay(sine(slide(420, 190, 0.15), 0.15), 0.07), 0.7))


def can_open():
    return mix(1.1, (0, decay(band(noise(0.05), 1500, 8000), 0.015), 1), (0.0, ring(1900, METAL, 0.2), 0.4), (0.09, decay(band(noise(0.8), 3000, 11000), 0.5), 0.6),
               (0.13, ring(700, METAL, 0.2), 0.5))


def glug():
    return mix(0.9, *[(i * 0.17, shape(sine(slide(170 + 15 * i, 330 + 20 * i, 0.12), 0.12), 0.01, 0.05), 1 - i * 0.15) for i in range(4)])


def drawer():
    slide_noise = shape(band(noise(0.38), 250, 2200) * (0.6 + 0.4 * sine(23, 0.38)), 0.05, 0.1)
    return mix(0.55, (0, slide_noise, 0.6), (0.36, decay(sine(95, 0.15), 0.08), 1), (0.36, decay(band(noise(0.06), 400, 3000), 0.02), 0.5))


def cupboard_open():
    return mix(0.35, (0, decay(band(noise(0.08), 500, 3500), 0.02), 0.8), (0.0, ring(330, WOOD, 0.2), 0.7), (0.08, shape(band(noise(0.22), 300, 1500), 0.05, 0.12), 0.15))


def cupboard_close():
    return mix(0.6, (0.33, ring(210, WOOD, 0.22), 1), (0.33, decay(band(noise(0.08), 200, 2600), 0.025), 0.9), (0.385, ring(230, WOOD, 0.15), 0.35))


def fridge_open():
    return mix(0.7, (0, shape(band(noise(0.16), 300, 2200), 0.05, 0.08), 0.8), (0.1, decay(sine(slide(120, 70, 0.2), 0.2), 0.1), 0.9), (0.25, ring(1500, GLASS, 0.3), 0.12), (0.33, ring(1720, GLASS, 0.3), 0.08))


def fridge_close():
    return mix(0.8, (0.34, decay(sine(slide(110, 55, 0.25), 0.25), 0.13), 1), (0.34, decay(band(noise(0.12), 150, 1500), 0.05), 0.8), (0.38, ring(1450, GLASS, 0.3), 0.16), (0.44, ring(1800, GLASS, 0.25), 0.1))


QUIET = {"loop_fridge": 0.4, "loop_microwave": 0.5}

if __name__ == "__main__":
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and (not sys.argv[1:] or name in sys.argv[1:]):
            save(name, made(), QUIET.get(name, 0.7))
            print("made", name)
