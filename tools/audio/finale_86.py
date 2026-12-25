#!/usr/bin/env python3
"""Makes the sounds of 86: the wall of fire, the stillness in it, and the garden at sunrise.

  tools/audio/finale_86.py [NAME...]
"""
import sys

from finale import circle, hill, swell
from synth import *


def crackle(seconds, count, low, high, seed):
    own = np.random.default_rng(seed)
    x = silence(seconds)
    for _ in range(count):
        n = own.uniform(0.004, 0.05)
        f = own.uniform(low, high)
        x += mix(seconds, (own.uniform(0, seconds - n - 0.01), decay(band(noise(n), f * 0.6, f * 1.6), n * 0.5, 0.0008), own.uniform(0.1, 1.0) ** 3))
    return x


def loop_p86_fire():
    """A fire as high as a house: breath, flapping and cracks."""
    long = 16.0
    breath = circle(long, hill(90, 520, 1), 1) * swell(long, 0.55, 2, 9) + circle(long, hill(500, 1900, 1), 3) * 0.34 * swell(long, 0.3, 4, 14)
    t = times(long)
    flap = circle(long, hill(40, 160, 2), 5) * np.clip(np.sin(2 * np.pi * 6.5 * t + 3 * np.sin(2 * np.pi * 0.375 * t)), 0, 1) ** 2 * swell(long, 0.1, 6, 12)
    return breath + flap * 1.3 + crackle(long, 420, 900, 5200, 7) * 2.6, 0.7


def loop_p86_deep():
    """What is felt of it more than heard."""
    long = 12.0
    return circle(long, hill(28, 85, 2), 8) * swell(long, 0.6, 9, 7) + circle(long, hill(110, 230, 2), 10) * 0.2, 0.75


def loop_p86_glass():
    """Inside: nothing but a very high, very soft ringing, as of glass that a finger strokes."""
    long = 20.0
    t = times(long)
    x = silence(long)
    for i, k in enumerate((9900, 13220, 14840, 19800, 22240, 26440)): # Whole turns, so that it repeats.
        x += np.sin(2 * np.pi * k / 20.0 * t + i) * (0.5 + 0.5 * np.sin(2 * np.pi * (1 + i % 3) * t / long + i * 1.7)) / (1 + i * 0.7)
    return x * 0.5 + circle(long, hill(500, 1500, 1), 11) * 0.05, 0.3


def bird(kind, own):
    """One song: whistles that slide, trill or stutter."""
    if kind == 0: # A blackbird's few slow flutes.
        parts, at = [], 0.0
        for _ in range(own.integers(3, 6)):
            n = own.uniform(0.14, 0.34)
            f = own.uniform(1700, 2700)
            tone = np.sin(2 * np.pi * np.cumsum(slide(f, f * own.uniform(0.82, 1.2), n) * (1 + 0.012 * np.sin(2 * np.pi * 24 * times(n)))) / RATE)
            parts.append((at, shape(tone, 0.025, 0.06), own.uniform(0.6, 1)))
            at += n + own.uniform(0.02, 0.09)
        n = 0.3
        parts.append((at, shape(np.sin(2 * np.pi * np.cumsum(4300 + 900 * np.sin(2 * np.pi * 31 * times(n))) / RATE), 0.02, 0.1), 0.25))
        return mix(at + n + 0.05, *parts)
    if kind == 1: # A finch that runs down the scale.
        parts, at = [], 0.0
        for i in range(own.integers(9, 15)):
            n = 0.055 + 0.003 * i
            f = 5200 - 190 * i
            parts.append((at, shape(np.sin(2 * np.pi * np.cumsum(slide(f * 1.15, f * 0.85, n)) / RATE), 0.006, 0.02), 0.5 + 0.03 * i))
            at += n + 0.022
        return mix(at + 0.05, *parts)
    if kind == 2: # Two notes, over and over, high.
        parts, at = [], 0.0
        for i in range(own.integers(3, 6)):
            for f in (4600, 3650):
                parts.append((at, shape(np.sin(2 * np.pi * f * times(0.12)), 0.01, 0.05), 0.6))
                at += 0.15
        return mix(at + 0.05, *parts)
    parts, at = [], 0.0 # A lark, without a rest.
    for i in range(own.integers(22, 36)):
        n = own.uniform(0.03, 0.08)
        f = own.uniform(2900, 5600)
        parts.append((at, shape(np.sin(2 * np.pi * np.cumsum(slide(f, f * own.uniform(0.75, 1.3), n)) / RATE), 0.006, 0.02), own.uniform(0.3, 0.8)))
        at += n + own.uniform(0.005, 0.03)
    return mix(at + 0.05, *parts)


def loop_p86_birds():
    """The little birds that sing in the tops while the leaves keep the burden."""
    long = 38.0
    own = np.random.default_rng(28)
    x = silence(long)
    for _ in range(46):
        song = bird(int(own.choice(4, p=[0.34, 0.24, 0.22, 0.20])), own)
        far = own.uniform(0.12, 1.0)
        x += mix(long, (own.uniform(0, long - len(song) / RATE - 0.1), band(song, 800, 9000 * (0.4 + 0.6 * far)), far ** 1.4))
    return room(x, 1.9, 0.38, 5200, False), 0.5


def loop_p86_leaves():
    """The gentle wind in a pine wood, which never changes."""
    long = 22.0
    return circle(long, hill(350, 1500, 1), 12) * swell(long, 0.5, 13, 5) + circle(long, hill(1800, 5200, 1), 14) * 0.22 * swell(long, 0.35, 15, 8), 0.45


def loop_p86_stream():
    """Clear water over pebbles."""
    long = 14.0
    own = np.random.default_rng(16)
    x = circle(long, hill(500, 2200, 1), 17) * 0.12
    for _ in range(900):
        n = own.uniform(0.02, 0.09)
        f = own.uniform(420, 1900)
        x += mix(long, (own.uniform(0, long - n - 0.01), shape(np.sin(2 * np.pi * np.cumsum(slide(f, f * own.uniform(1.1, 1.7), n)) / RATE), 0.004, n * 0.6), own.uniform(0.05, 0.5) ** 1.5))
    return seamless(room(x, 0.6, 0.2, 5000, False), 0.8), 0.45


CHORD = [50, 57, 62, 66, 69, 74, 78, 81]


def p86_sunrise():
    """An open chord that grows as the light does."""
    long = 24.0
    t = times(long)
    x = silence(long)
    for i, note in enumerate(CHORD):
        f = hertz(note)
        start = 1.0 + i * 1.7
        loud = np.clip((t - start) / 5.0, 0, 1) ** 1.5 * np.clip((long - t) / 6.0, 0, 1)
        voice = sum(np.sin(2 * np.pi * f * d * k * t + k * d * 9) / k ** (1.7 + 0.1 * i) for d in (0.9975, 1.0, 1.0028) for k in (1, 2, 3, 4, 5))
        x += voice * loud / (1 + 0.28 * i)
    return room(x, 4.5, 0.5, 5000, False), 0.55


def p86_blossom():
    """Buds that open, one upon another, up a whole tree."""
    long = 9.0
    own = np.random.default_rng(32)
    x = silence(long)
    for i in range(210):
        at = 6.0 * own.random() ** 0.8
        note = own.choice([62, 66, 69, 74, 78, 81, 86, 90]) + 12 * (own.random() < 0.3)
        n = own.uniform(0.5, 1.6)
        x += mix(long, (at, decay(sine(hertz(note), n) + 0.3 * sine(hertz(note) * 3.01, n), n * 0.7, 0.012), 0.05 + 0.12 * own.random()))
        x += mix(long, (at, decay(band(noise(0.05), 1500, 6000), 0.03), 0.05 * own.random()))
    return room(x, 3.5, 0.5, 6000, False), 0.6


def p86_water():
    """A hand in the water, and drops that fall back."""
    long = 2.4
    own = np.random.default_rng(33)
    x = mix(long, (0.05, shape(band(noise(0.4), 300, 2600), 0.08, 0.25), 0.5))
    for i in range(16):
        f = own.uniform(600, 1700)
        x += mix(long, (0.25 + 1.6 * own.random() ** 1.5, shape(np.sin(2 * np.pi * np.cumsum(slide(f, f * 1.7, 0.06)) / RATE), 0.003, 0.04), own.uniform(0.1, 0.5)))
    return room(x, 0.8, 0.2, 5000), 0.55


def p86_flower():
    """A stalk that breaks."""
    x = mix(0.4, (0.01, decay(band(noise(0.12), 900, 5000), 0.05), 0.6), (0.05, decay(band(noise(0.2), 300, 1500), 0.08), 0.4))
    return x, 0.35


def p86_dance():
    """Seven small bells in a round."""
    long = 13.0
    x = silence(long)
    for turn in range(4):
        for i, note in enumerate([74, 78, 81, 86, 81, 78]):
            x += mix(long, (0.1 + turn * 2.7 + i * 0.45, ring(hertz(note), [(1, 1, 1.4), (2.76, 0.4, 0.7), (5.4, 0.18, 0.35)], 1.6), 0.5 if i else 0.75))
    return room(x, 2.6, 0.4, 6000, False), 0.4


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "p86_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s", flush=True)
