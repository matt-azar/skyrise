#!/usr/bin/env python3
"""Makes the sounds of Cocytus, B18: the wind of six wings, ice, a giant's horn, and a brook under the stars.

  tools/audio/finale_b18.py [NAME...]
"""
import sys

from synth import *


def loop_b18_wind():
    """Wind over ice, with a dull edge of sailcloth. The game makes it rise and fall with the wings."""
    long = 16.0
    t = times(long)
    turn = lambda n, p: 0.5 + 0.5 * np.sin(2 * np.pi * n * t / long + p)
    x = band(noise(long), 40, 170) * 2.4 + band(noise(long), 170, 520) * 1.0 * (0.6 + 0.4 * turn(3, 0))
    for f, n, p in ((410, 2, 0.4), (620, 3, 2.0), (930, 5, 4.0)): # It whistles over an edge.
        x += band(noise(long), f * 0.94, f * 1.06) * 0.9 * turn(n, p) ** 3
    x += band(noise(long), 2500, 7000) * 0.14 * turn(4, 1.0) ** 2
    return seamless(room(x, 3.0, 0.3, 2500, False), 2.0), 0.8


def loop_b18_shaft():
    """In the gap: the wind far off, and ice that settles."""
    long = 12.0
    t = times(long)
    x = band(noise(long), 30, 120) * 2.2 * (0.7 + 0.3 * np.sin(2 * np.pi * t / 6))
    for at, f in ((1.7, 340), (4.9, 220), (8.2, 410), (10.1, 270)):
        x += mix(long, (at, decay(sine(slide(f, f * 0.55, 0.9, 0.4), 0.9), 0.35, 0.004), 0.12))
    return seamless(room(x, 2.5, 0.5, 2000, False), 1.5), 0.45


def _rub(seconds, low, high, grain=30):
    x = band(noise(seconds), low, high)
    rough_ = np.repeat(dice.uniform(0.2, 1, int(seconds * grain * 8) + 2), RATE // (grain * 8) + 1)[: len(x)]
    return shape(x * rough_, 0.02, seconds * 0.5)


def b18_grip():
    """A fist in coarse hair."""
    return mix(0.6, (0.0, _rub(0.28, 250, 1900), 1.0), (0.10, decay(band(noise(0.15), 80, 300), 0.05), 1.6), (0.22, _rub(0.25, 500, 2600), 0.35)), 0.5


def b18_grip_ice():
    """The same, with a boot against the ice."""
    x, _ = b18_grip()
    chips = [(0.08 + i * dice.uniform(0.02, 0.05), decay(sine(dice.uniform(2400, 5200), 0.08), 0.02, 0.0005), dice.uniform(0.05, 0.2)) for i in range(9)]
    return room(x + mix(len(x) / RATE, (0.06, _rub(0.16, 1800, 6500, 60), 0.6), *chips), 1.0, 0.2), 0.5


def b18_horn():
    """A horn as long as a house, blown by a man. It answers from the walls."""
    long = 5.0
    n = 3.0
    t = times(n)
    f = 58 * (1 + 0.03 * np.exp(-t * 5) * -1 + 0.004 * np.sin(2 * np.pi * 4.6 * t) * np.clip(t - 0.8, 0, 1))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    loud = np.clip(t / 0.35, 0, 1) ** 1.5 * np.clip((n - t) / 0.7, 0, 1)
    tone = sum(np.sin(phase * k + 0.3 * k) * np.exp(-((k - 4.0) / (2.2 + 3.5 * loud)) ** 2) for k in range(1, 18))
    tone = (np.tanh(tone * 1.1) + band(noise(n), 200, 900) * 0.10) * loud
    x = mix(long, (0, tone, 1.0), (0.75, band(tone, None, 900), 0.28), (1.6, band(tone, None, 500), 0.16))
    return room(x, 4.5, 0.55, 1800), 0.95


def b18_chains():
    """Great links that strain and fall back."""
    long = 4.0
    x = band(noise(long), 25, 90) * 3.0 * np.exp(-times(long) * 1.1)
    for _ in range(46):
        at = dice.exponential(0.7)
        if at < long - 0.8:
            f = dice.uniform(170, 720)
            clank = sum(decay(sine(f * k, 0.7), 0.22 / k ** 0.6, 0.001) * g for k, g in ((1, 1), (2.32, 0.7), (3.9, 0.5), (6.1, 0.3)))
            x += mix(long, (at, clank, dice.uniform(0.1, 0.7) * np.exp(-at * 0.6)), (at, decay(band(noise(0.1), 600, 4000), 0.015, 0.0005), 0.6 * np.exp(-at * 0.6)))
    return room(x, 4.0, 0.5, 2600), 0.85


def b18_ice_break():
    """A thin shell of ice that cracks and scatters."""
    x = mix(1.6, (0.0, decay(band(noise(0.2), 900, 7000), 0.025, 0.0005), 1.4), (0.05, decay(band(noise(0.2), 1500, 9000), 0.018, 0.0005), 0.9))
    for _ in range(26):
        x += mix(1.6, (0.05 + dice.exponential(0.22), decay(sine(dice.uniform(2600, 7800), 0.2), dice.uniform(0.02, 0.08), 0.0005), dice.uniform(0.05, 0.3)))
    return room(x, 1.4, 0.2, 6000), 0.6


def _sing(late, seconds=2.6):
    """Thick ice when it is struck: what is high runs ahead through it, so a blow comes from far off as a falling note.
    `late` is how many seconds after the blow 500 Hz arrives."""
    n = int(seconds * RATE)
    total = np.zeros(n)
    for echo, (far, loud) in enumerate(((1.0, 1.0), (2.1, 0.4), (3.4, 0.2))): # Also by way of the shores.
        f = np.maximum(np.fft.rfftfreq(n, 1 / RATE), 1.0)
        arrives = late * far * np.sqrt(500 / f)
        around = 2 * np.pi * np.concatenate([[0], np.cumsum(arrives[1:] * np.diff(f))])
        strong = np.clip((f - 130) / 150, 0, 1) * np.exp(-f / (3800 / far)) * (arrives < seconds * 0.8)
        x = np.fft.irfft(strong * np.exp(-1j * around), n)
        total += x / np.abs(x).max() * loud
    knock = decay(band(noise(0.05), 600, 5000), 0.008, 0.0004)
    return room(total + mix(seconds, (0.0, knock / np.abs(knock).max(), 0.35)), 3.0, 0.22, 5000), 0.7


def b18_sing_0():
    return _sing(0.10)


def b18_sing_1():
    return _sing(0.17)


def b18_sing_2():
    return _sing(0.27)


def loop_b18_slide():
    """A piece of ice that slides over ice."""
    long = 4.0
    x = band(noise(long), 700, 2600) + 0.5 * band(noise(long), 3000, 7000) + 1.2 * band(noise(long), 120, 330)
    return seamless(x, 0.8), 0.4


def b18_wipe():
    """A sleeve over snow and ice."""
    return mix(0.8, (0.0, _rub(0.55, 900, 5200, 40), 1.0), (0.30, _rub(0.4, 2200, 8000, 60), 0.4)), 0.4


def b18_water():
    """A hand in a brook."""
    x = silence(1.2)
    for _ in range(22):
        f = dice.uniform(420, 1500)
        n = dice.uniform(0.04, 0.13)
        x += mix(1.2, (dice.exponential(0.16), decay(sine(slide(f, f * dice.uniform(1.2, 1.9), n), n), n * 0.5, 0.004), dice.uniform(0.1, 0.5)))
    return room(x + mix(1.2, (0, _rub(0.4, 500, 3500), 0.25)), 1.6, 0.25, 4000), 0.5


def loop_b18_brook():
    """A small quick brook in a cave."""
    long = 11.0
    x = band(noise(long), 400, 1500) * 0.16 + band(noise(long), 2000, 6000) * 0.05
    for _ in range(1500):
        f = 300 * 2 ** dice.uniform(0, 2.6)
        n = dice.uniform(0.02, 0.10)
        x += mix(long, (dice.uniform(0, long - 0.12), decay(sine(slide(f, f * dice.uniform(1.1, 1.7), n), n), n * 0.5, 0.004), dice.uniform(0.03, 0.3)))
    return seamless(room(x, 1.8, 0.35, 5000, False), 1.0), 0.5


def _air(note, seconds, breath=0.02):
    """One still tone, like a glass that is rubbed."""
    t = times(seconds)
    return sum(np.sin(2 * np.pi * note * k * (1 + s) * t + k + s * 900) * g for k, g in ((1, 1.0), (2, 0.28), (3, 0.10)) for s in (-0.0012, 0.0015)) + band(noise(seconds), note * 0.97, note * 1.03) * breath * 20


def loop_b18_stars():
    """High open fifths that come and go."""
    long = 24.0
    t = times(long)
    x = silence(long)
    for i, f in enumerate((293.66, 440.0, 587.33, 880.0, 1318.5)):
        x += _air(f, long) * (0.5 + 0.5 * np.sin(2 * np.pi * (i % 3 + 1) * t / long + i * 1.9)) ** 2 / (1 + i * 0.7)
    return seamless(room(x, 4.0, 0.6, 5000, False), 3.0), 0.4


def b18_dawn():
    """The light comes: one chord that opens upward."""
    long = 9.0
    x = silence(long)
    for i, f in enumerate((146.83, 220.0, 293.66, 369.99, 440.0, 587.33, 739.99, 880.0)):
        n = long - 0.45 * i
        t = times(n)
        x += mix(long, (0.45 * i, _air(f, n, 0.01) * np.clip(t / 2.2, 0, 1) ** 1.5 * np.clip((n - t) / 3.5, 0, 1), 0.8 / (1 + i * 0.25)))
    return room(x, 4.5, 0.5, 6000), 0.6


if __name__ == "__main__":
    for name in sys.argv[1:] or [n for n in list(globals()) if "b18_" in n]:
        x, peak = globals()[name]()
        save(name, x, peak, 2)
        print(name, round(len(x) / RATE, 1), "s")
