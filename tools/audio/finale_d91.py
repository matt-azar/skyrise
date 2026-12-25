#!/usr/bin/env python3
"""Makes the sounds of Mars, level 91: many strings whose hymn can't be made out, and what answers them.

  tools/audio/finale_d91.py [NAME...]
"""
import sys

from synth import *

OPEN = [38, 45, 50, 52, 54, 57, 59, 62, 64, 66, 69, 71, 74, 76, 78, 81] # D, with an added sixth and ninth.


def pluck(note, seconds, soft=1.0):
    """A gut string, by its partials, which die sooner the higher they are."""
    f, t = hertz(note), times(seconds)
    x = sum(np.sin(2 * np.pi * f * k * (1 + 0.00012 * k * k) * t + dice.uniform(0, 6)) * np.sin(np.pi * k * 0.19) / k ** (1.1 + 0.3 * soft) * np.exp(-t * (1.1 + 0.55 * k) * (f / 300) ** 0.35) for k in range(1, 9))
    return x * np.minimum(t / 0.004, 1)


def bowed(note, seconds, bright=1.0):
    f, t = hertz(note), times(seconds)
    x = sum(np.sin(2 * np.pi * f * d * k * t + dice.uniform(0, 6)) / k ** (1.7 - 0.3 * bright) for d in (0.996, 1, 1.0035) for k in range(1, 7))
    return x / 3


def loop_d91_strings():
    long, over = 27.0, 3.0
    out = silence(long + over)
    for note in (38, 45, 50, 57):
        t = times(long + over)
        out += bowed(note, long + over, 0.2) * 0.05 * (0.6 + 0.4 * np.sin(2 * np.pi * t / 9 + note))
    at = 0.0
    while at < long + over - 3:
        cluster = dice.integers(2, 6)
        low = dice.integers(3, len(OPEN) - 5)
        for k in range(cluster): # They cross each other, some up and some down.
            note = OPEN[min(low + (k if dice.random() < 0.6 else -k) % 6, len(OPEN) - 1)]
            out += mix(long + over, (at + k * dice.uniform(0.07, 0.19), pluck(note + 12 * (dice.random() < 0.25), 2.8), dice.uniform(0.05, 0.16)))
        at += dice.uniform(0.25, 1.1)
    return seamless(room(out, 3.2, 0.5, 3600, False), over), 0.5


def d91_run():
    """A star that runs from one end to the foot."""
    x = silence(5.0)
    for i in range(38):
        s = i / 37
        note = OPEN[int(15 - 9 * s + dice.uniform(-1, 1)) % 16] + 12
        x += mix(5.0, (0.1 + 3.2 * s ** 0.85, pluck(note, 1.3), 0.14 * (0.4 + s)))
    air = band(noise(5.0), 900, 5200) * np.interp(times(5.0), [0, 1.5, 3.2, 4.2, 5], [0, 0.03, 0.09, 0, 0])
    return room(x + air, 2.6, 0.45, 4200, False), 0.5


def d91_own():
    x = mix(3.6, (0.0, pluck(62, 3), 0.5), (0.22, pluck(69, 3), 0.4), (0.5, pluck(74, 3), 0.35)) + bowed(50, 3.6) * 0.12 * np.sin(np.pi * times(3.6) / 3.6) ** 2
    return room(x, 2.2, 0.4, 3000, False), 0.4


def d91_join():
    """Two lights turn about each other, run out, and everything answers."""
    long = 17.0
    t = times(long)
    x = silence(long)
    for i in range(16): # One about the other, closer and closer.
        s = i / 15
        x += mix(long, (0.2 + 2.9 * s ** 0.7, pluck([62, 69][i % 2] + 12 * (i > 9), 1.6), 0.25 + 0.2 * s))
    swell = lambda a, b, c: np.interp(t, [0, a, b, c], [0, 0, 1, 0]) ** 1.6
    for note, start in ((38, 2.6), (45, 2.8), (50, 3.0), (57, 3.2), (62, 3.6), (66, 4.0), (69, 4.4), (74, 4.9), (78, 5.4), (81, 6.0)):
        x += bowed(note, long, 1.0) * swell(start, start + 3.0, 16.5) * (0.42 if note < 60 else 0.24)
    for i in range(120):
        s = dice.uniform(0, 1) ** 1.3
        x += mix(long, (3.3 + 10 * s, pluck(OPEN[dice.integers(5, 16)] + 12 * (dice.random() < 0.4), 1.8), dice.uniform(0.05, 0.2) * (1 - 0.6 * s)))
    low = sine(slide(55, 36.7, 3.0, 0.5), 3.0)
    x += mix(long, (3.25, decay(low, 2.6, 0.05), 0.8))
    x += band(noise(long), 300, 3000) * swell(3.2, 5.2, 13) * 0.10
    return shape(room(x, 4.0, 0.45, 4200, False), 0.02, 1.5), 0.75


def d91_lift():
    long = 10.0
    t = times(long)
    x = silence(long)
    for i, note in enumerate((50, 57, 62, 66, 69, 74, 76, 78, 81)):
        x += bowed(note, long) * np.interp(t, [0, i * 0.8, i * 0.8 + 2, 10], [0, 0, 1, 0]) ** 1.5 * 0.2
    x += band(noise(long), 250, 1600) * np.sin(np.pi * t / long) ** 2 * 0.12
    return shape(room(x, 3.0, 0.4, 3600, False), 0.1, 1.2), 0.45


def d91_horn():
    """An ivory horn, blown twice over a wide land, and its echo."""
    def blow(f, seconds):
        t = times(seconds)
        rise = f * (1 - 0.06 * np.exp(-t * 14)) * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * t) * np.clip(t - 0.4, 0, 1))
        turn = 2 * np.pi * np.cumsum(rise) / RATE
        loud = np.interp(t, [0, 0.09, 0.5, seconds - 0.35, seconds], [0, 0.7, 1, 0.85, 0])
        x = sum(np.sin(turn * k + k) * loud ** (1 + 0.35 * k) / k ** 0.85 for k in range(1, 10))
        return x + band(noise(seconds), 400, 2400) * loud * 0.12
    one = mix(6.8, (0.0, blow(196.0, 0.9), 0.8), (0.95, blow(293.7, 2.6), 1.0))
    one = band(one, 120, 2900)
    x = one + mix(6.8, (0.62, band(one, 150, 1300), 0.28), (1.25, band(one, 150, 800), 0.16))
    return shape(room(x, 3.6, 0.4, 2400, False), 0.005, 1.2), 0.7


def d91_sword():
    x = ring(587.3, [(1, 1, 4.2), (1.004, 0.7, 4.0), (2.76, 0.6, 2.6), (5.40, 0.4, 1.5), (8.93, 0.25, 0.7), (13.3, 0.12, 0.3)], 6.0)
    return shape(room(x, 2.4, 0.3, 5200, False), 0.001, 1.0), 0.45


def d91_bell():
    """A small bell that strikes three times, for the third hour."""
    one = ring(880, [(0.5, 0.35, 2.2), (1, 1, 1.9), (1.19, 0.5, 1.4), (1.5, 0.3, 1.1), (2, 0.5, 0.9), (2.7, 0.3, 0.5), (4.1, 0.15, 0.2)], 3.0)
    return shape(room(mix(7.0, (0, one, 1), (1.5, one, 0.95), (3.0, one, 1)), 1.6, 0.25, 4200, False), 0.001, 0.8), 0.5


def d91_name():
    x = mix(5.5, (0, pluck(50, 4), 0.7), (0.06, pluck(57, 4), 0.6), (0.12, pluck(62, 4), 0.6)) + bowed(50, 5.5, 1.0) * np.interp(times(5.5), [0, 0.2, 5.5], [0, 0.35, 0]) ** 1.5
    for i in range(12):
        x += mix(5.5, (0.8 + i * 0.16, pluck(OPEN[4 + i], 1.6), 0.16))
    return shape(room(x, 2.6, 0.4, 3600, False), 0.005, 1.0), 0.55


if __name__ == "__main__":
    for make in (loop_d91_strings, d91_run, d91_own, d91_join, d91_lift, d91_horn, d91_sword, d91_bell, d91_name):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            x, peak = make()
            save(make.__name__, x, peak, 3)
            print(make.__name__)
