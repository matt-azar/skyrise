#!/usr/bin/env python3
"""Makes the sounds of the diner's signs and restroom.

  tools/audio/diner_signs.py              Make whatever is missing
  tools/audio/diner_signs.py knock coin   Make these again (names without "diner_signs_")
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from synth import *  # noqa: E402,F403


def thud(low, seconds, loud=1.0, high=900):
    return decay(band(noise(seconds + 0.05), low, high), seconds) * loud


def ratchet():
    """Seven teeth of a clock's wheel going by."""
    tooth = mix(0.05, (0, thud(1800, 0.01, high=8000), 0.8), (0, ring(1750, METAL, 0.04), 0.3))
    return mix(0.6, *[(0.05 + i * 0.062, tooth, 0.7 + 0.04 * i) for i in range(7)])


def knock():
    """Two knuckles on a painted steel door."""
    one = mix(0.3, (0, thud(140, 0.05, high=1100), 1.2), (0, ring(262, METAL, 0.22), 0.3), (0, thud(1200, 0.01, high=5000), 0.3))
    return room(mix(0.8, (0.01, one, 1), (0.27, one, 0.85)), 0.6, 0.25, 3000)


def latch():
    return mix(0.35, (0, shape(band(noise(0.09), 900, 5000), 0.02, 0.03), 0.35), (0.09, thud(400, 0.02, high=3500), 1), (0.09, ring(840, METAL, 0.12), 0.25))


def stall():
    """A steel door on dry hinges."""
    t = times(0.5)
    creak = band(np.sign(np.sin(2 * np.pi * np.cumsum(70 + 60 * np.sin(t * 6)) / RATE)) * (0.4 + noise(0.5) * 0.2), 500, 3200)
    return room(mix(0.8, (0, shape(creak, 0.08, 0.15), 0.35), (0.46, thud(110, 0.07, high=900), 0.9), (0.46, ring(240, METAL, 0.25), 0.2)), 0.6, 0.2, 3000)


def towel():
    """Cloth pulled down off a roller that clicks."""
    cloth = shape(band(noise(0.5), 300, 2600), 0.08, 0.2)
    click = thud(1500, 0.012, high=6000)
    return mix(0.7, (0, cloth, 0.6), *[(0.06 + i * 0.055, click, 0.35) for i in range(6)], (0.42, thud(120, 0.05, high=700), 0.8))


def coin():
    return room(mix(0.8, (0, ring(4100, METAL, 0.25), 0.5), (0.07, ring(3600, METAL, 0.2), 0.35), (0.17, thud(700, 0.02, high=5000), 0.6), (0.29, ring(2900, METAL, 0.2), 0.4), (0.4, thud(200, 0.05, high=1500), 0.8)), 0.4, 0.15, 5000)


def drop():
    return mix(0.45, (0, thud(180, 0.05, high=1500), 1), (0.02, ring(420, METAL, 0.2), 0.2), (0.11, thud(900, 0.02, high=4000), 0.5), (0.17, thud(900, 0.015, high=4000), 0.25))


def comb():
    """Two strokes of a fine comb."""
    t = times(0.34)
    teeth = band(noise(0.34), 2200, 8500) * (0.6 + 0.4 * np.sin(2 * np.pi * 170 * t))
    return mix(1.0, (0, shape(teeth, 0.08, 0.14), 0.7), (0.5, shape(teeth, 0.06, 0.16), 0.6))


def board():
    """An old plank turning on one nail."""
    t = times(0.7)
    creak = band(np.sign(np.sin(2 * np.pi * np.cumsum(48 + 34 * np.sin(t * 5.0)) / RATE)) * (0.5 + 0.3 * noise(0.7)), 350, 2400)
    return room(mix(1.1, (0, shape(creak, 0.1, 0.2), 0.45), (0.66, thud(120, 0.06, high=1000), 1.0), (0.66, ring(310, WOOD, 0.12), 0.4)), 0.5, 0.15, 2500)


SOUNDS = [ratchet, knock, latch, stall, towel, coin, drop, comb, board]

if __name__ == "__main__":
    for make in SOUNDS:
        name = "diner_signs_" + make.__name__
        if make.__name__ in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            made = make()
            save(name, made)
            print(f"{name}: {len(made) / RATE:.2f} s")
