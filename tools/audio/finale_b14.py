#!/usr/bin/env python3
"""Makes the sounds of the Styx, B14: the marsh, the city's furnace, and what rises and sinks.

  tools/audio/finale_b14.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def bubble(low, high, n):
    p = dice.uniform(low, high)
    return shape(sine(slide(p, p * dice.uniform(1.5, 2.3), n, 1.6), n), 0.006, n * 0.4)


def loop_b14_marsh():
    """Still water, bubbles that come up in strings, reeds, and now and then a breath from below."""
    long = 26.0
    t = times(long)
    x = band(noise(long), 60, 260) * 0.16 * slow(long, 0.4, 1.0, 14) + band(noise(long), 1800, 5200) * 0.018 * slow(long, 0.0, 1.0, 22) ** 2
    for _ in range(26):
        at = dice.uniform(0, long - 1.6)
        for k in range(dice.integers(1, 7)):
            n = dice.uniform(0.03, 0.10)
            x += mix(long, (min(at + k * dice.uniform(0.07, 0.2), long - 0.2), bubble(150, 620, n), dice.uniform(0.05, 0.3)))
    for at in (4.0, 12.5, 20.0): # "This hymn do they keep gurgling in their throats."
        n = 2.8
        s = times(n)
        f = dice.uniform(82, 108) * (1 + 0.04 * np.sin(2 * np.pi * 0.6 * s))
        voice = sum(np.sin(2 * np.pi * np.cumsum(f) / RATE * k) / k ** 1.3 for k in range(1, 7)) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (7 + 3 * np.sin(2 * np.pi * 0.7 * s)) * s)))
        x += mix(long, (at, shape(band(voice, 90, 700), 0.9, 1.2), 0.06))
    return seamless(room(x, 2.6, 0.4, 2600, False), 2.0), 0.45


def loop_b14_city():
    """A furnace as large as a town, a long way inside its walls."""
    long = 16.0
    x = band(noise(long), 24, 90) * 2.4 * slow(long, 0.6, 1.0, 20) + band(noise(long), 90, 420) * 0.45 * slow(long, 0.3, 1.0, 40)
    for at, f in ((2.0, 61), (7.4, 54), (12.1, 66)):
        x += mix(long, (at, decay(ring(f, [(1, 1, 3.0), (2.4, 0.5, 1.8), (4.1, 0.3, 1.3), (6.7, 0.15, 1.0)], 3.0), 2.6, 0.01), 0.22))
    return seamless(room(x, 3.5, 0.5, 1500, False), 1.5), 0.6


def b14_answer():
    """A fire is lit a long way off."""
    long = 4.0
    x = mix(long, (0.0, shape(band(noise(1.6), 60, 500) * slide(0.2, 1, 1.6), 0.5, 0.8), 1.0), (0.5, shape(band(noise(3.0), 40, 220), 0.3, 2.2), 1.4))
    return room(x, 3.6, 0.7, 1300), 0.6


def b14_rise():
    """Somebody comes up out of the water and strikes wood."""
    long = 3.4
    x = mix(long, (0.0, shape(band(noise(1.3), 180, 2600) * slow(1.3, 0.2, 1, 16), 0.08, 0.7), 0.9), (0.55, decay(band(noise(0.3), 70, 420), 0.13, 0.002), 1.5), (0.78, decay(band(noise(0.3), 80, 480), 0.12, 0.002), 1.2))
    for _ in range(46):
        at = 0.2 + dice.exponential(0.7)
        if at < 3.0:
            x += mix(long, (at, bubble(500, 1700, dice.uniform(0.02, 0.05)), dice.uniform(0.05, 0.25)))
    return room(x, 1.8, 0.3, 3500), 0.85


def b14_sink():
    """The water closes over somebody."""
    long = 3.6
    x = mix(long, (0.0, shape(band(noise(1.1), 120, 1500) * slow(1.1, 0.3, 1, 12), 0.05, 0.7), 0.9))
    for i in range(38):
        at = 0.35 + 2.7 * (i / 38) ** 1.4 + dice.uniform(0, 0.08)
        x += mix(long, (at, bubble(130, 420, dice.uniform(0.05, 0.12)), 0.5 * (1 - i / 42)))
    return room(x, 1.8, 0.3, 2600), 0.8


def b14_touch():
    """A hand laid on the water, or something small thrown in."""
    long = 1.6
    x = mix(long, (0.0, bubble(300, 420, 0.12), 0.9), (0.03, decay(band(noise(0.4), 500, 3500), 0.12, 0.002), 0.4), (0.22, bubble(420, 700, 0.07), 0.5), (0.37, bubble(500, 800, 0.05), 0.3))
    return room(x, 1.6, 0.3, 4000), 0.6


def b14_kindle():
    """The city takes notice."""
    long = 7.0
    roar = shape(band(noise(5.5), 35, 340) * slide(0.15, 1, 5.5, 0.5), 1.2, 3.4)
    x = mix(long, (0.0, roar, 1.5), (0.7, ring(49, [(1, 1, 3.0), (2.0, 0.6, 2.0), (2.76, 0.5, 1.6), (5.4, 0.3, 1.1), (8.9, 0.15, 0.8)], 5.0), 0.55), (0.7, decay(band(noise(1.0), 50, 900), 0.35, 0.002), 1.0))
    return room(x, 4.0, 0.5, 2600), 0.95


def b14_bell():
    """A cracked bell."""
    long = 7.0
    x = mix(long, (0.0, ring(212, [(1, 1, 5.5), (0.5, 0.5, 8.3), (1.19, 0.7, 5.0), (1.23, 0.5, 4.9), (1.56, 0.4, 4.2), (2.0, 0.55, 3.6), (2.74, 0.3, 3.0), (3.8, 0.15, 2.5)], 6.0), 0.8), (0.0, decay(band(noise(0.2), 900, 5000), 0.05, 0.001), 0.5))
    return room(x, 3.6, 0.45, 3800), 0.7


def b14_boat_slide():
    """A keel over mud, and then water under it."""
    long = 3.4
    x = mix(long, (0.0, shape(band(noise(1.9), 120, 1300) * slow(1.9, 0.3, 1, 30), 0.2, 0.5), 0.9), (1.5, shape(band(noise(1.6), 200, 2600) * slow(1.6, 0.1, 1, 14), 0.1, 1.2), 0.7), (0.1, decay(band(noise(0.4), 60, 300), 0.2, 0.004), 1.0))
    return room(x, 1.6, 0.3, 3000), 0.75


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "b14_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
