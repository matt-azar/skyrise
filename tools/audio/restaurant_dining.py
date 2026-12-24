#!/usr/bin/env python3
"""Makes the sounds of the restaurant's dining room.

  tools/audio/restaurant_dining.py                          Make whatever is missing
  tools/audio/restaurant_dining.py restaurant_dining_bell   Make these again
"""
import sys

from synth import *


def restaurant_dining_bell():
    return room(mix(2.2, (0, ring(2093, BELL, 1.7), 1), (0.0, ring(2099, BELL, 1.5), 0.5), (0, decay(band(noise(0.02), 2000, 9000), 0.008), 0.6)), 0.9, 0.25)


def restaurant_dining_pluck():
    """The D string. Its script plays the others by changing the speed."""
    return room(mix(1.5, (0, pluck(62, 1.4, 0.8), 1), (0, decay(sine(293.7, 0.5), 0.12), 0.25)), 0.9, 0.3)


def restaurant_dining_cloth():
    rustle = shape(band(noise(0.42), 500, 5200), 0.05, 0.25) * (0.55 + 0.45 * np.sin(np.linspace(0, 26, int(0.42 * RATE))))
    return mix(0.6, (0, rustle, 0.8), (0.03, decay(band(noise(0.12), 120, 600), 0.05), 0.7))


def restaurant_dining_crease():
    """A thumb along a fold."""
    return mix(0.5, (0, shape(band(noise(0.26), 1400, 7000), 0.05, 0.08) * np.linspace(0.3, 1, int(0.26 * RATE)), 0.8), (0.24, decay(band(noise(0.07), 200, 1500), 0.025), 0.9))


def restaurant_dining_true():
    """A piece is where it belongs: a wet finger on a glass, far off."""
    return room(mix(0.9, (0, ring(1568, GLASS, 0.8), 0.8), (0.07, ring(2349, GLASS, 0.8), 0.5)), 0.8, 0.3)


def restaurant_dining_scrape():
    stroke = lambda: shape(band(noise(0.13), 2200, 9000), 0.02, 0.06)
    return mix(1.4, *[(0.2 * i, stroke(), 0.7) for i in range(6)], *[(0.2 * i, decay(ring(3100, METAL, 0.1), 0.05), 0.12) for i in range(6)])


def restaurant_dining_dip():
    drops = [(0.1 + 0.09 * i, decay(sine(slide(500 + 130 * (i % 4), 1100 + 160 * (i % 3), 0.07), 0.07), 0.04), 0.5) for i in range(7)]
    return room(mix(1.1, (0, decay(band(noise(0.5), 400, 2600), 0.2, 0.05), 0.5), *drops), 0.4, 0.15)


def restaurant_dining_pencil():
    return mix(0.8, *[(0.1 * i, shape(band(noise(0.07), 1800, 6500), 0.01, 0.03), 0.5 + 0.3 * (i % 2)) for i in range(6)])


for name, make in list(globals().items()):
    if name.startswith("restaurant_dining_") and callable(make):
        if name in sys.argv[1:] or (len(sys.argv) == 1 and not (OUT / f"{name}.ogg").exists()):
            save(name, make())
            print("made", name)
