#!/usr/bin/env python3
"""Makes the sounds of the hoarders and the wasters, B13: weights that roll, a blow, and gold that runs.

  tools/audio/finale_b13.py [NAME...]
"""
import sys

from synth import *


def grit(seconds, count, low, high, long=(0.015, 0.06)):
    """Small stones and coins, crushed one by one."""
    x = silence(seconds)
    for _ in range(count):
        n = dice.uniform(*long)
        f = dice.uniform(low, high)
        x += mix(seconds, (dice.uniform(0, seconds - n - 0.01), decay(band(noise(n), f * 0.7, f * 1.4), n * 0.4, 0.001), dice.uniform(0.1, 1.0) ** 2))
    return x


def ring_(f, seconds, bright=1.0):
    """One coin on another."""
    parts = [(1.0, 1.0), (2.71, 0.6 * bright), (5.13, 0.35 * bright), (7.9, 0.15 * bright)]
    return sum(decay(sine(f * k, seconds), seconds * 0.35 / k ** 0.5, 0.001) * g for k, g in parts)


def loop_b13_roll():
    """A ball of rock as high as a person, over a floor of coins."""
    long = 8.0
    t = times(long)
    turns = 0.7 + 0.3 * np.sin(2 * np.pi * t * 0.375) # It isn't round.
    x = band(noise(long), 24, 75) * 7 * turns + band(noise(long), 75, 240) * 1.9 * turns ** 2
    x += 0.5 * np.sin(2 * np.pi * 37 * t + 2.5 * np.sin(2 * np.pi * 0.375 * t)) * turns
    x += grit(long, 420, 500, 2600) * 0.45 + grit(long, 160, 2500, 6500, (0.008, 0.03)) * 0.22
    return seamless(room(x, 1.4, 0.25, 2600, False), 1.0), 0.8


def loop_b13_gold():
    """Coins running over an edge without end."""
    long = 7.0
    x = band(noise(long), 2200, 7500) * 0.10 + band(noise(long), 500, 1500) * 0.07
    for _ in range(520):
        n = dice.uniform(0.05, 0.22)
        x += mix(long, (dice.uniform(0, long - n - 0.01), ring_(dice.uniform(2100, 5200), n, 0.7), dice.uniform(0.02, 0.22) ** 1.3))
    return seamless(room(x, 1.8, 0.35, 6000, False), 0.9), 0.5


def b13_strike():
    """Two of them meet."""
    long = 5.5
    boom = decay(sine(slide(64, 24, 1.4), 1.4), 0.9, 0.003)
    crack = decay(band(noise(0.5), 300, 4200), 0.09, 0.001)
    x = mix(long, (0.02, boom, 1.5), (0.02, crack, 1.3), (0.02, decay(band(noise(1.6), 60, 420), 0.5, 0.002), 1.6), (0.16, crack, 0.6), (0.31, decay(band(noise(0.4), 200, 1800), 0.08, 0.001), 0.7))
    x += mix(long, (0.35, grit(3.2, 170, 250, 1500, (0.03, 0.14)) * np.exp(-times(3.2) * 1.3), 1.0))
    for _ in range(70):
        at = 0.15 + dice.exponential(0.8)
        if at < long - 0.5:
            x += mix(long, (at, ring_(dice.uniform(1900, 4600), 0.4), 0.10 * np.exp(-at * 0.5)))
    return room(x, 4.2, 0.5, 3200), 0.97


def b13_stair():
    """Beams of stone that sink, one after another."""
    long = 6.5
    t = times(long)
    x = band(noise(long), 30, 130) * 4 * np.clip(t / 0.4, 0, 1) * np.clip((5.6 - t) / 0.8, 0, 1)
    x += grit(long, 260, 200, 1100, (0.03, 0.12)) * 0.6 * np.clip((5.8 - t) / 1.0, 0, 1)
    for i in range(24):
        x += mix(long, (0.5 + i * 0.205, decay(band(noise(0.35), 45, 380), 0.10, 0.003), 0.9 + 0.3 * dice.uniform()))
    return room(x, 3.0, 0.45, 2200), 0.85


def loop_b13_hall():
    """The air of the hall, the wheel on its axle, and far weights that never stop."""
    long = 24.0
    t = times(long)
    x = band(noise(long), 30, 110) * 2.2 * (0.7 + 0.3 * np.sin(2 * np.pi * t / 12)) + band(noise(long), 200, 520) * 0.12 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 8 + 1))
    for at, f in ((3.0, 92), (9.5, 78), (16.2, 101), (20.4, 84)): # The axle turns in its bearing.
        n = 2.4
        groan = shape(sum(np.sin(2 * np.pi * f * k * times(n) + 1.8 * np.sin(2 * np.pi * 0.9 * times(n)) + k) / k for k in (1, 2, 3, 5)), 0.8, 1.2)
        x += mix(long, (at, groan, 0.10))
    for _ in range(14):
        x += mix(long, (dice.uniform(0, 22), ring_(dice.uniform(1500, 3200), 0.9), 0.02))
    return seamless(room(x, 3.5, 0.5, 2400, False), 2.0), 0.5


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "b13_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
