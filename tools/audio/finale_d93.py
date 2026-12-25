#!/usr/bin/env python3
"""Makes the few sounds of Saturn, 93: hands on rungs, a spring, and air at the edge of hearing.

  tools/audio/finale_d93.py [NAME...]
"""
import sys

from synth import *


def rung(f, rub):
    """A palm closes on gold, and the bar takes the weight."""
    long = 0.7
    skin = shape(band(noise(0.16), 500, 2600), 0.03, 0.10) * 0.30 * rub
    thud = decay(sine(slide(f, f * 0.9, 0.3), 0.3), 0.07, 0.004) * 0.8
    bar = ring(f * 4.1, [(1, 1, 0.2), (2.76, 0.3, 0.12), (5.4, 0.08, 0.06)], 0.5) * 0.05
    return room(mix(long, (0.0, skin, 1.0), (0.06, thud, 1.0), (0.06, bar, 1.0)), 1.6, 0.22, 2600), 0.5


def d93_rung_0():
    return rung(104, 1.0)


def d93_rung_1():
    return rung(98, 0.8)


def d93_rung_2():
    return rung(109, 0.9)


def d93_rung_3():
    return rung(95, 1.1)


def d93_grip():
    return rung(88, 1.6)


def drops(long, count, low, high):
    x = silence(long)
    for _ in range(count):
        n = dice.uniform(0.03, 0.09)
        f = dice.uniform(low, high)
        x += mix(long, (dice.uniform(0, long - n - 0.02), decay(sine(slide(f, f * dice.uniform(1.2, 1.7), n), n), n * 0.35, 0.002), dice.uniform(0.1, 0.8) ** 2))
    return x


def d93_fill():
    long = 1.6
    t = times(long)
    x = drops(long, 90, 500, 1500) * 0.5 + band(noise(long), 700, 2600) * 0.05
    return room(shape(x * (0.6 + 0.4 * t / long), 0.05, 0.4), 1.2, 0.25, 4000), 0.5


def d93_drink():
    long = 1.4
    x = mix(long, *[(at, decay(sine(slide(170, 120, 0.12), 0.12), 0.05, 0.01), 0.8) for at in (0.15, 0.55, 0.95)])
    x += mix(long, *[(at, shape(band(noise(0.1), 500, 1800), 0.03, 0.06), 0.12) for at in (0.1, 0.5, 0.9)])
    return room(x, 0.6, 0.15, 2500), 0.35


def loop_d93_water():
    long = 8.0
    return seamless(room(drops(long, 420, 480, 1700) * 0.45 + band(noise(long), 900, 3200) * 0.02, 1.4, 0.35, 3800, False), 1.0), 0.4


def loop_d93_air():
    """Something very large that breathes in its sleep."""
    long = 24.0
    t = times(long)
    breath = 0.5 - 0.5 * np.cos(2 * np.pi * t / 8.0)
    x = band(noise(long), 180, 620) * (0.12 + 0.88 * breath ** 2) + band(noise(long), 700, 1700) * 0.16 * breath ** 3
    return seamless(room(x, 3.5, 0.5, 1800, False), 2.0), 0.35


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "d93_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
