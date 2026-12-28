#!/usr/bin/env python3
"""Makes the sounds of the drowned swimming hall on B14: still water in a tiled vault, the two thin falls, and what stirs.

  tools/audio/inferno_b14.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def lap(n):
    """A small wave against tile."""
    return shape(band(noise(n), 160, 900) * slow(n, 0.2, 1.0, 9), n * 0.35, n * 0.5)


def loop_inferno_b14_water():
    """The hall itself: a low hum of still air, water that laps at the walk, drops from the vault."""
    long = 28.0
    x = band(noise(long), 45, 170) * 0.22 * slow(long, 0.5, 1.0, 12)
    for f, a in ((58.3, 0.012), (87.1, 0.007), (116.9, 0.004)):
        x += sine(f, long) * a * slow(long, 0.3, 1.0, 9)
    for _ in range(17):
        n = dice.uniform(0.7, 1.5)
        x += mix(long, (dice.uniform(0, long - n), lap(n), dice.uniform(0.04, 0.13)))
    for _ in range(15):
        p = dice.uniform(700, 1900)
        n = 0.06
        drop = shape(sine(slide(p, p * 1.6, n, 1.6), n), 0.003, n * 0.6)
        x += mix(long, (dice.uniform(0, long - 0.3), drop, dice.uniform(0.02, 0.09)))
    return seamless(room(x, 4.5, 0.55, 2600, False), 2.5), 0.4


def loop_inferno_b14_pour():
    """A thin sheet of water that leaves an edge and falls a long way."""
    long = 14.0
    x = band(noise(long), 900, 5200) * 0.10 * slow(long, 0.7, 1.0, 60) + band(noise(long), 260, 900) * 0.10 * slow(long, 0.4, 1.0, 90)
    for _ in range(150):
        p = dice.uniform(420, 1500)
        n = dice.uniform(0.02, 0.05)
        x += mix(long, (dice.uniform(0, long - 0.2), shape(sine(slide(p, p * 1.7, n, 1.4), n), 0.003, n * 0.5), dice.uniform(0.01, 0.06)))
    return seamless(room(x, 3.0, 0.45, 3600, False), 1.5), 0.35


def inferno_b14_stir():
    """Something large turns over without breaking the surface."""
    long = 5.0
    x = mix(long, (0.0, shape(band(noise(3.6), 40, 260) * slow(3.6, 0.3, 1.0, 12), 1.3, 1.9), 1.2), (1.1, lap(2.2), 0.4), (2.0, lap(1.8), 0.25))
    for i in range(9):
        p = dice.uniform(140, 330)
        n = dice.uniform(0.05, 0.11)
        x += mix(long, (1.2 + i * 0.24 + dice.uniform(0, 0.1), shape(sine(slide(p, p * 1.8, n, 1.6), n), 0.006, n * 0.5), 0.16))
    return room(x, 3.5, 0.5, 1800), 0.5


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "inferno_b14_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s, loudness", round(20 * np.log10(np.sqrt(np.mean(np.square(x))) / np.max(np.abs(x)) * peak), 1), "dB")
