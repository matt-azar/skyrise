#!/usr/bin/env python3
"""Makes the sounds of the boiler hall on B16: steam in a wood of pipes, slag in its channel, iron that takes up heat.

  tools/audio/inferno_b16.py [NAME...]
"""
import sys

from synth import *


def slow(seconds, low, high, points):
    return np.interp(times(seconds), np.linspace(0, seconds, points), dice.uniform(low, high, points))


def loop_inferno_b16_wood():
    """Steam that goes through many pipes at once, as wind goes through trees. Joints creak."""
    long = 26.0
    x = band(noise(long), 50, 190) * 0.5 * slow(long, 0.5, 1.0, 14) + band(noise(long), 380, 1500) * 0.10 * slow(long, 0.1, 1.0, 13) ** 2 + band(noise(long), 2200, 5200) * 0.016 * slow(long, 0.0, 1.0, 16) ** 2
    for f, a in ((73.4, 0.02), (110.4, 0.012), (146.2, 0.007)):
        x += sine(f, long) * a * slow(long, 0.2, 1.0, 9)
    for _ in range(6): # A long creak of iron.
        n = dice.uniform(0.8, 1.7)
        s = times(n)
        f = dice.uniform(150, 260) * (1 + 0.12 * np.sin(2 * np.pi * 0.5 * s))
        rub = np.sin(2 * np.pi * np.cumsum(f) / RATE) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(f / 9) / RATE)) ** 3
        x += mix(long, (dice.uniform(0, long - n), shape(band(rub, 120, 1300), n * 0.3, n * 0.5), 0.045))
    return seamless(room(x, 3.2, 0.45, 2600, False), 2.0), 0.45


def loop_inferno_b16_slag():
    """Heavy stuff that hardly runs, blisters and cracks as its crust cools."""
    long = 16.0
    x = band(noise(long), 30, 120) * 0.8 * slow(long, 0.5, 1.0, 22)
    for _ in range(34):
        p, n = dice.uniform(70, 190), dice.uniform(0.07, 0.18)
        x += mix(long, (dice.uniform(0, long - 0.4), shape(sine(slide(p, p * 1.7, n, 1.8), n), 0.01, n * 0.4), dice.uniform(0.08, 0.3)))
    for _ in range(60):
        x += mix(long, (dice.uniform(0, long - 0.2), decay(band(noise(0.08), 1500, 6000), 0.012, 0.001), dice.uniform(0.02, 0.12)))
    return seamless(room(x, 1.8, 0.3, 2400, False), 1.5), 0.45


def inferno_b16_tick():
    """A pipe knocks as it grows with the heat."""
    long = 3.0
    x = mix(long, *[(0.02 + i * dice.uniform(0.18, 0.3), ring(dice.uniform(410, 460), [(1, 1, 0.7), (2.7, 0.5, 0.4), (5.2, 0.3, 0.25), (8.4, 0.15, 0.15)], 1.0), 0.6 * 0.72 ** i) for i in range(4)])
    return room(x, 3.0, 0.45, 3000), 0.5


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "inferno_b16_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s, loudness", round(20 * np.log10(np.sqrt(np.mean(np.square(x))) / np.max(np.abs(x)) * peak), 1), "dB")
