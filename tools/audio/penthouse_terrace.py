#!/usr/bin/env python3
"""Makes the sounds of the penthouse's terrace, conservatory and studio.

  python3 tools/audio/penthouse_terrace.py [NAME...]
"""
import sys

import numpy as np
from synth import *


def slow(seconds, rate, low=0.0):
    """A random swell between `low` and 1."""
    x = band(noise(seconds + 1), high=rate)[RATE // 2:][: int(seconds * RATE)]
    x = (x - x.min()) / (x.max() - x.min())
    return low + (1 - low) * x


def loop_penthouse_terrace_wind():
    n = 11.5
    x = band(noise(n), 90, 420) * slow(n, 0.6, 0.25) + band(noise(n), 500, 1500) * slow(n, 0.8) ** 2 * 0.5
    whistle = band(noise(n), 610, 690, 2) * slow(n, 0.5) ** 3 * 2.2
    return seamless(x + whistle, 1.5)


def loop_penthouse_terrace_fire():
    n = 6.5
    x = band(noise(n), 60, 320) * slow(n, 3, 0.5) * 1.2
    for _ in range(38):
        at = dice.uniform(0, n - 0.1)
        x += mix(n, (at, decay(band(noise(0.06), 1200, dice.uniform(3000, 8000)), dice.uniform(0.004, 0.03), 0.0005), dice.uniform(0.1, 0.8)))
    return seamless(x, 0.5)


def drops(n, count, low, high):
    out = silence(n)
    for _ in range(count):
        f = dice.uniform(low, high)
        long = dice.uniform(0.02, 0.07)
        out += mix(n, (dice.uniform(0, n - 0.1), decay(sine(slide(f, f * 1.7, long), long), long, 0.004), dice.uniform(0.05, 0.5)))
    return out


def loop_penthouse_terrace_tub():
    n = 5.5
    return seamless(drops(n, 420, 180, 700) + band(noise(n), 200, 1500) * 0.35, 0.5)


def loop_penthouse_terrace_fountain():
    n = 5.5
    return seamless(drops(n, 260, 700, 2400) * 0.7 + band(noise(n), 1500, 7000) * 0.22 * slow(n, 3, 0.7), 0.5)


def penthouse_terrace_chime():
    return ring(740, [(1, 1, 2.4), (2.76, 0.5, 1.4), (5.4, 0.22, 0.6), (8.9, 0.08, 0.2)], 2.6)


def penthouse_terrace_coin():
    return mix(0.9, (0, ring(3100, METAL, 0.2), 0.7), (0.13, ring(2700, METAL, 0.2), 0.5), (0.3, decay(band(noise(0.1), 300, 2500), 0.05), 1),
               (0.42, ring(420, METAL, 0.4), 0.8), (0.42, decay(band(noise(0.06), 200, 1500), 0.03), 0.8))


def loop_penthouse_terrace_clockwork():
    n = 2.0
    beats = [(i * 0.2, ring(2300 if i % 2 else 1900, WOOD, 0.1), 0.7 if i % 2 else 1) for i in range(10)]
    return mix(n, *beats) + band(noise(n), 2000, 5000) * 0.004


def penthouse_terrace_throw():
    return shape(band(noise(0.45), 400, 2600) * np.hanning(int(0.45 * RATE)) ** 2, 0.02, 0.1)


def penthouse_terrace_putt():
    return mix(0.25, (0, ring(1150, WOOD, 0.2), 1), (0, decay(band(noise(0.03), 2000, 7000), 0.006), 0.5))


def penthouse_terrace_cup():
    return mix(0.9, *[(t, ring(540 + i * 30, WOOD, 0.2) + ring(1500, METAL, 0.2) * 0.2, a) for i, (t, a) in enumerate(((0, 1), (0.11, 0.7), (0.19, 0.5), (0.25, 0.35), (0.29, 0.22), (0.32, 0.15)))])


def penthouse_terrace_match():
    scratch = shape(band(noise(0.22), 2500, 9000), 0.01, 0.05) * np.linspace(0.3, 1, int(0.22 * RATE))
    flare = band(noise(1.0), 300, 5000) * np.exp(-times(1.0) * 4.5)
    return mix(1.25, (0, scratch, 0.7), (0.2, shape(flare, 0.03), 1))


def penthouse_terrace_wind_up():
    return mix(1.5, *[(i * 0.075 + (0.12 if i > 8 else 0), mix(0.08, (0, ring(1700 + i * 14, METAL, 0.07), 0.5), (0, decay(band(noise(0.03), 800, 5000), 0.01), 1)), 0.8) for i in range(17)])


def penthouse_terrace_bird():
    """A small bellows bird: three phrases, each a little flatter than it should be."""
    n = 11.0
    out = silence(n)
    at = 0.2
    phrases = [[(2900, 3500, .14), (3500, 2900, .14), (2900, 3500, .14), (3700, 3200, .5)],
               [(3200, 3900, .1)] * 6 + [(3900, 2700, .45)],
               [(2600, 3000, .2), (3000, 3400, .2), (3400, 4100, .3), (4100, 3300, .12), (3300, 4000, .12), (4000, 3200, .12), (3200, 2500, .6)]]
    for flat, phrase in enumerate(phrases + phrases[:2]):
        for low, high, long in phrase:
            pitch = slide(low, high, long) * (1 - flat * 0.012) * (1 + 0.02 * np.sin(2 * np.pi * 26 * times(long)))
            tone = sine(pitch, long) + 0.25 * sine(pitch * 2, long) + band(noise(long), 2500, 6000) * 0.12
            out += mix(n, (at, shape(tone, 0.015, 0.03), 0.8))
            at += long + 0.035
        at += 0.55
    clicks = mix(n, *[(i * 0.125, ring(1400, WOOD, 0.05), 0.05) for i in range(int(n / 0.125))])
    return shape(out + clicks, 0.01, 0.3)


def penthouse_terrace_creak():
    n = 0.9
    pitch = 210 + 60 * np.sin(np.linspace(0, 2.6, int(n * RATE)))
    saw = 2 * ((np.cumsum(pitch) / RATE) % 1) - 1
    return shape(band(saw * slow(n, 14, 0.1), 500, 2600), 0.1, 0.3)


def penthouse_terrace_pour():
    n = 1.8
    return shape(band(noise(n), 1800, 8000) * slow(n, 12, 0.6) * 0.5 + drops(n, 90, 500, 1600) * 0.8, 0.15, 0.4)


def penthouse_terrace_plop():
    return mix(0.4, (0, decay(sine(slide(300, 900, 0.09), 0.09), 0.08), 1), (0.03, decay(band(noise(0.25), 800, 4000), 0.1), 0.3))


def penthouse_terrace_stroke():
    n = 0.35
    return shape(band(noise(n), 900, 4200) * np.hanning(int(n * RATE)) * slow(n, 30, 0.4), 0.05, 0.1)


def loop_penthouse_terrace_wheel():
    n = 4.0
    t = times(n)
    hum = np.sin(2 * np.pi * 50 * t) + 0.4 * np.sin(2 * np.pi * 100 * t) + 0.2 * np.sin(2 * np.pi * 150 * t)
    rub = seamless(band(noise(n + 0.5), 150, 900), 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.5 * t))
    return hum * 0.25 + rub * 0.8


def penthouse_terrace_kiln():
    n = 2.6
    return shape(mix(n, (0, decay(band(noise(0.3), 60, 500), 0.2), 1.2), (0, ring(180, METAL, 0.6), 0.6), (0.4, band(noise(2.2), 60, 420) * 0.7, 1)), 0.005, 1.2)


QUIET = {"loop_penthouse_terrace_clockwork": 0.3, "penthouse_terrace_stroke": 0.4, "loop_penthouse_terrace_wheel": 0.4}

if __name__ == "__main__":
    for name in sys.argv[1:] or [key for key in list(globals()) if "penthouse_terrace_" in key]:
        save(name, globals()[name](), QUIET.get(name, 0.7))
        print("made", name)
