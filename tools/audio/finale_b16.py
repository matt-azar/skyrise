#!/usr/bin/env python3
"""Makes the sounds of B16: fire that falls, the boiling river, the brook over the cliff, and Geryon.

  tools/audio/finale_b16.py [NAME...]
"""
import sys

from synth import *


def swell(seconds, beats):
    """Something that comes and goes, `beats` times in all, so that it repeats."""
    t = times(seconds) / seconds * 2 * np.pi
    return sum(np.sin(t * b + dice.uniform(0, 6)) * w for b, w in beats)


def loop_b16_fire():
    """Flakes that land one by one on sand and go out."""
    long = 11.0
    x = band(noise(long), 90, 420) * 0.10 * (1 + 0.5 * swell(long, [(3, 1), (7, 0.5)]))
    for _ in range(46):
        n = dice.uniform(0.5, 1.5)
        f = dice.uniform(1400, 4200)
        hiss = band(noise(n), f * 0.6, f * 1.7) * np.minimum(times(n) / 0.05, 1) * np.exp(-times(n) * 4.2 / n)
        puff = decay(band(noise(0.3), 120, 500), 0.16, 0.02)
        at = dice.uniform(0, long - n - 0.05)
        loud = dice.uniform(0.15, 1.0) ** 2
        x += mix(long, (at, puff, loud * 0.7), (at + 0.02, hiss, loud * 0.5))
        for _ in range(dice.integers(0, 5)):
            x += mix(long, (min(at + dice.uniform(0, n), long - 0.1), decay(band(noise(0.03), 1800, 7000), 0.008, 0.0005), loud * 0.6))
    return seamless(room(x, 1.6, 0.25, 3000, False), 1.0), 0.5


def loop_b16_river():
    """Thick water that boils."""
    long = 10.0
    x = band(noise(long), 40, 160) * 0.9 * (1 + 0.3 * swell(long, [(2, 1), (5, 0.6)])) + band(noise(long), 200, 700) * 0.12
    for _ in range(330):
        n = dice.uniform(0.06, 0.24)
        f = dice.uniform(70, 330)
        bubble = decay(sine(slide(f, f * dice.uniform(1.5, 2.6), n), n), n * 0.8, 0.012)
        x += mix(long, (dice.uniform(0, long - n - 0.01), bubble, dice.uniform(0.1, 0.9) ** 1.6))
    return seamless(room(x, 1.2, 0.3, 1600, False), 1.0), 0.7


def loop_b16_fall():
    """The brook that falls so far that it can hardly be heard to land."""
    long = 9.0
    x = band(noise(long), 60, 340) * 0.9 + band(noise(long), 340, 1500) * 0.42 * (1 + 0.25 * swell(long, [(4, 1), (9, 0.7), (17, 0.5)])) + band(noise(long), 1500, 6000) * 0.10
    return seamless(room(x, 2.4, 0.35, 2200, False), 1.0), 0.75


def loop_b16_flight():
    """Wind past the ears, and the skin of him drawn through it."""
    long = 9.0
    gust = 1 + 0.35 * swell(long, [(3, 1), (5, 0.7), (11, 0.4)])
    x = band(noise(long), 110, 480) * gust + band(noise(long), 480, 1500) * 0.5 * gust ** 2 + band(noise(long), 1500, 5000) * 0.12 * gust ** 2
    t = times(long)
    beat = np.maximum(np.sin(2 * np.pi * t / 3.0), 0) ** 3 # Slow strokes.
    x += band(noise(long), 40, 150) * beat * 2.6
    return seamless(x, 1.0), 0.8


def b16_rise():
    """Something large comes up out of the depth."""
    long = 5.5
    t = times(long)
    up = np.minimum(t / 3.6, 1) ** 2 * np.exp(-np.maximum(t - 3.7, 0) * 2.2)
    x = band(noise(long), 35, 180) * 2.4 * up + band(noise(long), 180, 900) * 0.7 * up ** 2
    x += (sine(slide(31, 58, long, 1.6), long) + 0.5 * sine(slide(47, 88, long, 1.6), long)) * up * 0.9
    return room(x, 3.0, 0.5, 1500), 0.95


def b16_catch():
    """A body met by a softer, larger one."""
    x = mix(1.6, (0.0, decay(sine(slide(88, 42, 0.5), 0.5), 0.32, 0.008), 1.2), (0.0, decay(band(noise(0.7), 90, 700), 0.3, 0.01), 0.9), (0.06, decay(band(noise(1.2), 500, 2600), 0.7, 0.06), 0.25))
    return room(x, 1.4, 0.3, 1800), 0.8


def b16_land():
    x = mix(2.2, (0.0, decay(band(noise(1.0), 50, 420), 0.45, 0.01), 1.4), (0.18, decay(band(noise(0.8), 50, 420), 0.35, 0.01), 0.9))
    for _ in range(26):
        n = dice.uniform(0.02, 0.09)
        x += mix(2.2, (dice.uniform(0.02, 1.4), decay(band(noise(n), 600, 3200), n * 0.4, 0.001), dice.uniform(0.05, 0.5)))
    return room(x, 2.6, 0.45, 2400), 0.8


def b16_leave():
    """As arrow from the string."""
    long = 3.4
    t = times(long)
    past = np.exp(-((t - 0.75) / 0.42) ** 2)
    x = band(noise(long), 90, 700) * past * 1.7 + band(noise(long), 700, 3200) * past ** 2 * 0.7 + sine(slide(120, 34, long, 0.6), long) * past * 0.6
    return room(x, 3.4, 0.5, 2200), 0.9


def b16_crack():
    """The last stone lets go."""
    long = 4.6
    x = mix(long, (0.0, decay(band(noise(0.4), 250, 4200), 0.09, 0.0006), 1.5), (0.0, decay(sine(slide(110, 45, 0.6), 0.6), 0.3, 0.002), 1.0), (0.55, decay(band(noise(0.3), 300, 3000), 0.06, 0.0006), 0.8), (1.3, decay(band(noise(0.3), 200, 2500), 0.08, 0.0006), 0.7))
    grind = band(noise(2.6), 70, 520) * np.abs(np.sin(2 * np.pi * np.cumsum(slide(9, 19, 2.6)) / RATE)) * np.minimum(times(2.6), 1)
    x += mix(long, (0.4, grind, 0.9))
    for _ in range(60):
        n = dice.uniform(0.01, 0.06)
        x += mix(long, (0.2 + dice.exponential(0.9) % 3.8, decay(band(noise(n), 700, 4200), n * 0.4, 0.0008), dice.uniform(0.03, 0.4)))
    return room(x, 2.8, 0.4, 2600), 0.9


def b16_throw():
    x = band(noise(0.9), 400, 2600) * np.exp(-((times(0.9) - 0.22) / 0.12) ** 2)
    for i in range(6):
        x += mix(0.9, (0.2 + i * 0.09, decay(band(noise(0.08), 500, 1800), 0.05, 0.006), 0.5 - i * 0.06))
    return room(x, 1.2, 0.25, 2600), 0.6


def b16_sigh():
    """Air and sap from a green brand, that could be a voice."""
    long = 3.8
    t = times(long)
    breath = np.minimum(t / 0.5, 1) * np.exp(-np.maximum(t - 0.9, 0) * 1.15)
    raw = noise(long)
    pitch = slide(190, 128, long, 0.7) * (1 + 0.012 * np.sin(2 * np.pi * 5.1 * t))
    hum = sum(sine(pitch * k, long, k) / k ** 1.3 for k in range(1, 14))
    x = 0.0
    for f, wide, loud in ((620, 90, 1.0), (1080, 130, 0.55), (2450, 260, 0.22)):
        x = x + band(raw * 0.8 + hum * 0.35, f - wide, f + wide) * loud
    hiss = band(raw, 3000, 7500) * 0.16 * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * t))
    return room((x + hiss) * breath, 1.8, 0.35, 3200), 0.7


ALL = {name: make for name, make in list(globals().items()) if name.startswith(("b16_", "loop_b16_"))}

if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        x, peak = ALL[name]()
        save(name, x, peak)
        print(name)
