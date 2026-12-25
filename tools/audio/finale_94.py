#!/usr/bin/env python3
"""The sounds of 94, the Fixed Stars. Writes art/sounds/d94_*.ogg and loop_d94_*.ogg.

  tools/audio/finale_94.py [NAME...]
"""
import sys

from finale import circle, hill, swell
from synth import *


def glass(pitch, seconds, loud=1.0):
    """A glass bowl touched with a soft mallet."""
    return ring(pitch, [(1, 1, seconds), (2.76, 0.22, seconds * 0.45), (5.40, 0.07, seconds * 0.2)], seconds, 0.002) * loud


def breath(pitch, seconds, seed=0):
    """A held tone with a slow edge, like many voices far away."""
    t = times(seconds)
    own = np.random.default_rng(seed)
    x = 0
    for d in (-0.0021, 0, 0.0018):
        for k, w in ((1, 1), (2, 0.30), (3, 0.12), (4, 0.05)):
            x = x + w * np.sin(2 * np.pi * pitch * k * (1 + d) * t + own.random() * 6.28)
    return x


def d94_window():
    """A window lights: a small warm bell. The game plays it higher from floor to floor."""
    x = mix(2.6, (0.0, glass(587.33, 2.2), 0.8), (0.0, glass(1174.7, 1.0), 0.16), (0.0, decay(band(noise(0.1), 600, 2600), 0.03), 0.10))
    return room(shape(x, 0.004, 0.4), 2.4, 0.35, 5000, False), 0.55


def d94_begin():
    """A hand is held out: a low fifth opens."""
    t = times(4.5)
    x = (breath(146.83, 4.5, 1) + 0.7 * breath(220.0, 4.5, 2)) * np.sin(np.pi * np.clip(t / 4.5, 0, 1) ** 0.6) ** 2
    return room(x, 2.8, 0.4, 3000, False), 0.4


def d94_answer():
    """The sky answers: a chord that rises from the ground to the highest star, and stays a while."""
    long = 11.0
    t = times(long)
    x = silence(long)
    for i, pitch in enumerate((73.42, 146.83, 220.0, 293.66, 369.99, 440.0, 587.33, 739.99, 880.0)):
        start = i * 0.28
        rise = np.clip((t - start) / 1.6, 0, 1) ** 1.5 * np.exp(-np.clip(t - start - 2.6, 0, None) * 0.42)
        x += breath(pitch, long, i) * rise / (1 + i * 0.35)
    for i, pitch in enumerate((587.33, 739.99, 880.0, 1174.7, 1480.0, 1760.0)):
        x += mix(long, (0.7 + i * 0.30, glass(pitch, 3.4), 0.55 / (1 + i * 0.3)))
    return room(shape(x, 0.05, 2.0), 4.0, 0.45, 5000, False), 0.8


def d94_push():
    """A hand on a globe of metal: a soft knock and its hum."""
    x = mix(1.8, (0, decay(band(noise(0.2), 120, 900), 0.06, 0.004), 0.8), (0.01, ring(196, [(1, 0.5, 1.4), (2.3, 0.25, 0.8), (4.1, 0.1, 0.4)], 1.7), 0.5))
    return room(x, 1.2, 0.25, 3000, False), 0.5


def d94_light():
    """One of the three lights leaves its place."""
    t = times(6.0)
    x = breath(440, 6.0, 9) * np.sin(np.pi * np.clip(t / 6, 0, 1) ** 0.5) ** 2 * (1 + 0.25 * np.sin(2 * np.pi * 0.5 * t)) * 0.35
    x += mix(6.0, (0, glass(880, 3.0), 0.6), (0.18, glass(1320, 2.4), 0.3))
    return room(x, 3.0, 0.4, 5000, False), 0.5


def loop_d94_turning():
    """The sphere of the stars turns on its axis: air and a very low wheel."""
    long = 8.0
    x = circle(long, hill(50, 170), 3) * swell(long, 0.6, 4) + 0.14 * circle(long, hill(500, 1400), 5) * swell(long, 0.3, 6)
    return x, 0.6


def loop_d94_heaven():
    """The eighth sphere: a fifth that never moves, and now and then one glass note from far away."""
    long = 48.0
    t = times(long)
    turns = lambda f: round(f * long) / long # So that it closes on itself.
    x = 0.05 * circle(long, hill(90, 260), 11) * swell(long, 0.5, 12)
    for i, (f, w) in enumerate(((73.42, 0.5), (110.0, 0.40), (146.83, 0.32), (220.0, 0.20), (293.66, 0.10), (440.0, 0.05))):
        for d in (-1, 1):
            x += w * np.sin(2 * np.pi * turns(f + d * 0.06) * t + i) * swell(long, 0.25, 20 + i, 4)
    own = np.random.default_rng(94)
    far = silence(long)
    for i in range(13):
        start = i * 3.6 + own.uniform(0, 1.4)
        note = glass(own.choice([587.33, 739.99, 880.0, 1174.7, 1318.5]), 3.0) * own.uniform(0.05, 0.12)
        at = int(start * RATE)
        idx = (at + np.arange(len(note))) % len(far)
        far[idx] += note
    return x + echo_loop(far, 4.0, 0.7, 5000), 0.5


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "d94_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 3)
        print(name, round(len(x) / RATE, 1), "s")
