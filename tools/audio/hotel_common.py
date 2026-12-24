#!/usr/bin/env python3
"""Makes the sounds of the hotel's halls: tools/audio/hotel_common.py [NAME...]"""
import sys

from synth import *


def hotel_knock():
    one = mix(0.25, (0, ring(165, WOOD, 0.22), 1.0), (0, ring(290, WOOD, 0.2), 0.5), (0, decay(band(noise(0.05), 200, 2200), 0.015), 0.7))
    return room(one, 0.35, 0.12, 2500)


def hotel_knock_back():
    """The same knuckles on the far side of the door."""
    return band(room(hotel_knock(), 0.5, 0.35, 900), 60, 620)


def hotel_rattle():
    hits = [(0.03, 0.9), (0.10, 0.6), (0.24, 1.0), (0.31, 0.7), (0.37, 0.4)]
    return room(mix(0.6, *[(s, ring(dice.uniform(700, 1100), METAL, 0.12) * 0.4 + decay(band(noise(0.12), 150, 1600), 0.03), l) for s, l in hits]), 0.3, 0.12)


def hotel_letter_fall():
    x = band(noise(0.9), 600, 4200) * (0.45 + 0.55 * np.abs(sine(slide(17, 30, 0.9), 0.9)))
    ticks = [(0.08 + i * 0.11, decay(band(noise(0.04), 1500, 6000), 0.012), 0.8 - i * 0.08) for i in range(7)]
    return shape(x * 0.35, 0.12, 0.35) + mix(0.9, *ticks)


def hotel_letter_land():
    return mix(0.3, (0, decay(band(noise(0.2), 180, 1500), 0.05), 1), (0.05, decay(band(noise(0.12), 800, 5000), 0.05), 0.4))


def hotel_flap():
    return room(mix(0.4, (0, ring(1250, METAL, 0.2), 0.35), (0.13, ring(820, METAL, 0.25), 0.7), (0.13, decay(band(noise(0.06), 300, 3000), 0.02), 0.8)), 0.25, 0.1)


def hotel_curtain():
    rings = [(0.05 + 1.15 * (i / 22) ** 0.9, ring(dice.uniform(2600, 4200), METAL, 0.05), 0.25) for i in range(22)]
    cloth = shape(band(noise(1.5), 250, 2600), 0.25, 0.6) * (0.7 + 0.3 * band(noise(1.5), high=9) * 6)
    return cloth * 0.5 + mix(1.5, *rings)


def hotel_drawer():
    x = shape(band(noise(0.4), 120, 1300), 0.05, 0.15) * (0.8 + 0.2 * np.sign(sine(43, 0.4)))
    return mix(0.5, (0, x, 0.8), (0.36, ring(210, WOOD, 0.14), 0.8))


def hotel_match():
    x = band(noise(0.9), 1800, 8000)
    t = times(0.9)
    return x * (np.exp(-t * 26) + 0.9 * np.exp(-((t - 0.16) / 0.09) ** 2) + 0.12 * np.exp(-t * 3))


def loop_hotel_brushes():
    t = times(2)
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((120, .7), (240, .4), (360, .2), (27, .5)))
    return hum * 0.4 + seamless(band(noise(2.4), 900, 5200), 0.4) * (0.6 + 0.4 * np.sin(2 * np.pi * 27 * t)) * 0.8


def loop_hotel_vacuum():
    t = times(4)
    whine = sum(np.sin(2 * np.pi * f * t + 0.8 * np.sin(2 * np.pi * 0.5 * t)) * a for f, a in ((118, .8), (236, .5), (472, .35), (944, .18), (1416, .1)))
    air = seamless(band(noise(4.61), 250, 4200), 0.6)[: len(t)]
    return whine * 0.35 + air * 0.8


if __name__ == "__main__":
    for name, made in list(globals().items()):
        if callable(made) and getattr(made, "__module__", "") == "__main__" and (not sys.argv[1:] or name in sys.argv[1:]):
            save(name, made(), 0.5 if name.startswith("loop_") else 0.7, 1)
            print("made", name)
