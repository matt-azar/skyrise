#!/usr/bin/env python3
"""The music and sounds of 95, the last level. Writes art/sounds/finale_d95_*.ogg and loop_finale_d95_*.ogg.

  tools/audio/finale_d95.py [NAME...]    point choir touch circles window city

The choir sings four slow chords in D without words, made on a circle so that it repeats without a seam.
The single notes of the act are all from the same scale, so they fit whenever they come.
"""
import sys

from finale import circle, hill, swell
from synth import *

LONG = 40.0
D = 146.83
# Steps above D, in half tones: open and simple, each chord sharing notes with the next.
CHORDS = [(-12, 0, 7, 16, 19), (-15, -3, 9, 12, 16), (-7, 5, 9, 12, 21), (-5, 7, 11, 14, 19)]


def formants(f):
    """How loud an "ah" that is nearly an "oh" lets each frequency through."""
    return sum(a * np.exp(-((f - at) / wide) ** 2) for at, wide, a in ((520, 150, 1.0), (900, 180, 0.5), (2500, 350, 0.09), (3200, 400, 0.05))) + 0.10 * np.exp(-f / 400)


def singer(pitch, seconds, own, closed=True):
    """One voice on one note, with breath and a slow vibrato. `closed` makes its end meet its beginning."""
    t = times(seconds)
    whole = lambda f: round(f * seconds) / seconds if closed else f
    f0, shake = whole(pitch * 2 ** (own.normal(0, 4) / 1200)), whole(own.uniform(4.3, 5.4))
    bend = 0.0042 * f0 / shake * np.sin(2 * np.pi * shake * t + own.random() * 6.28) * (0.6 + 0.4 * np.sin(2 * np.pi * whole(0.1) * t + own.random() * 6.28))
    x = np.zeros_like(t)
    for h in range(1, int(4200 / f0) + 1):
        x += np.sin(2 * np.pi * h * (f0 * t + bend) + own.random() * 6.28) * formants(h * f0) / h ** 0.35
    return x


def hall(x, seconds, amount, seed=5, closed=True):
    """The echo of a very large, soft room."""
    own = np.random.default_rng(seed)
    tail = band(own.normal(0, 1, int(seconds * RATE)), 160, 2600) * np.exp(-times(seconds) * 5.5 / seconds) * np.minimum(times(seconds) / 0.08, 1)
    tail /= np.sqrt((tail ** 2).sum())
    if closed:
        wet = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(tail, len(x)), len(x))
    else:
        wet = fftconvolve(x, tail)[: len(x)]
    return x * (1 - amount) + wet * amount


def choir():
    own, t = np.random.default_rng(95), times(LONG)
    each = LONG / len(CHORDS)
    x = np.zeros_like(t)
    for i, chord in enumerate(CHORDS):
        middle = (i + 0.5) * each
        off = (t - middle + LONG / 2) % LONG - LONG / 2
        for k, step in enumerate(chord):
            late = (k - 2) * 0.35 # The voices don't all move at once.
            loud = np.clip((each / 2 + 1.6 - np.abs(off - late)) / 3.2, 0, 1)
            loud = np.sin(loud * np.pi / 2) ** 2
            pitch = D * 2 ** (step / 12)
            part = sum(singer(pitch, LONG, own) for _ in range(5)) / 5
            x += part * loud * (0.8 if k == 0 else 0.62 if k < 3 else 0.34)
    air = circle(LONG, hill(500, 1500, 1), 4) * swell(LONG, 0.3, 6) * 0.012 * np.abs(x).max()
    save("loop_finale_d95_choir", hall(x + air, 6.5, 0.62), 0.45, 3)


def point():
    """Before anything moves: a high, still tone, hardly there, over a depth."""
    t = times(LONG)
    x = np.zeros_like(t)
    own = np.random.default_rng(3)
    for pitch, loud in ((D * 8, 0.10), (D * 12, 0.05), (D * 4, 0.10), (D / 2, 0.75), (D * 0.75, 0.4)):
        for apart in (-1, 2):
            turns = round(pitch * LONG) + apart
            x += np.sin(2 * np.pi * turns * t / LONG + own.random() * 6.28) * loud * swell(LONG, 0.35, int(pitch) + apart, 3)
    save("loop_finale_d95_point", hall(x, 5.0, 0.4), 0.35, 1)


def glass(step, seconds, attack=0.02):
    t = times(seconds)
    pitch = D * 2 ** (step / 12)
    x = sum(np.sin(2 * np.pi * pitch * r * t) * a * np.exp(-t / d) for r, a, d in ((1, 1, seconds * 0.3), (2, 0.35, seconds * 0.2), (3.01, 0.12, seconds * 0.1), (5.4, 0.04, seconds * 0.05)))
    return x * np.minimum(t / attack, 1)


def touch():
    """One small clear note, and what it sets going: octaves and fifths that open downward and up."""
    notes = [(0.0, glass(36, 6), 0.32)] + [(0.5 + i * 0.42, glass(s, 9, 0.5), 0.34 - i * 0.02) for i, s in enumerate((24, 19, 12, 7, 0, -12))]
    x = mix(14.0, *notes)
    t = times(14.0)
    rush = band(np.random.default_rng(8).uniform(-1, 1, len(t)), 200, 1400) * np.sin(np.pi * np.clip(t / 12, 0, 1) ** 0.8) ** 2 * 0.16
    save("finale_d95_touch", shape(hall(x + rush, 6.0, 0.5, closed=False), 0.004, 3.0), 0.6, 3)


def circles():
    """Three notes, one for each circle, that end up as one chord."""
    x = mix(15.0, *[(1.2 + i * 2.3, sum(singer(D * 2 ** (s / 12), 9.0, np.random.default_rng(20 + i * 7 + k), False) for k in range(4)) / 4 * np.sin(np.pi * np.clip(times(9.0) / 9, 0, 1)) ** 1.3, 0.6) for i, s in enumerate((12, 19, 16))])
    save("finale_d95_circles", shape(hall(x, 6.0, 0.6, closed=False), 0.3, 3.0), 0.4, 3)


def window():
    """A light is switched on in a room far away, and a low third says that it is home."""
    click = ring(1900, [(1, 1, 0.03), (2.7, 0.4, 0.015)], 0.08)
    x = mix(9.0, (0.02, click, 0.10), (0.25, glass(0, 8, 0.25), 0.5), (0.6, glass(4, 8, 0.4), 0.32), (0.95, glass(7, 8, 0.5), 0.26))
    save("finale_d95_window", shape(hall(x, 4.0, 0.4, closed=False), 0.004, 2.0), 0.5, 3)


def city():
    """Window after window, from near to far: many small warm notes, thicker and thicker, and then quiet."""
    own, long = np.random.default_rng(31), 30.0
    notes = []
    for i in range(210):
        at = 26 * (1 - (1 - i / 210) ** 0.62) + own.uniform(0, 0.25)
        step = own.choice([-12, 0, 4, 7, 12, 16, 19, 24, 28, 31], p=[0.05, 0.12, 0.1, 0.14, 0.16, 0.13, 0.13, 0.08, 0.05, 0.04])
        notes.append((min(at, 25.5), glass(step, 3.6, own.uniform(0.01, 0.09)), own.uniform(0.02, 0.07)))
    t = times(long)
    bed = sum(singer(D * 2 ** (s / 12), long, np.random.default_rng(50 + s), False) * a for s, a in ((-12, 0.5), (0, 0.5), (7, 0.35), (16, 0.22)))
    bed *= np.sin(np.pi * np.clip(t / 28, 0, 1) ** 1.3) ** 2 * 0.35
    save("finale_d95_city", shape(hall(mix(long, *notes) + bed / np.abs(bed).max() * 0.22, 6.0, 0.5, closed=False), 0.05, 4.0), 0.5, 3)


if __name__ == "__main__":
    for make in (point, choir, touch, circles, window, city):
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
            print(make.__name__)
